#!/usr/bin/env python3
"""Générateur de PSG (lot PSG-G1) : produit un brouillon Word (.docx) du Plan Simple de Gestion.

Trame : formulaire de PSG du CNPF, version 2026 (délégation Île-de-France – Centre-Val de Loire, seule
version disponible ; contenu obligatoire national : code forestier R.312-4, arrêté du 19 juillet 2012).
Chaque rubrique reçoit ce que l'application sait (reconstruction foncière, résultats d'inventaire 4C,
décisions enregistrées) et, sinon ou en plus, un encadré « À COMPLÉTER » listant ce qui manque.
Aucune valeur n'est inventée ; aucun texte d'un PSG existant n'est recopié.

Bibliothèque standard uniquement (zipfile + XML écrit à la main) ; sortie déterministe (horodatage zip fixe).

Usage :
  python tooling/psg/build_psg_docx.py --reconstruction EXPORT.json --inventory DB4C_DIR \
      [--decisions DC301.json] --out PSG.docx [--manifest PSG.json]
"""
from __future__ import annotations

import argparse
import csv
import datetime
import json
import math
import os
import re
import unicodedata
import struct
import sys
import zipfile
from collections import defaultdict
from seuils_psg import PSG_DUREE
from xml.sax.saxutils import escape

GENERATOR = "psg-g14@1"
MAP_WIDTH_CM = 17.0
MAX_IMAGE_H_CM = 19.0                            # hauteur maximale d'une image (page A4, marges 2 cm, place du titre et de la légende)
ZIP_DATE = (2026, 1, 1, 0, 0, 0)
STRICT_ESTIMATOR = "RATIO_SUM_N_SUM_AREA"
TODO = "À COMPLÉTER"
REASONS = {"NO_HEIGHT_DATA": "aucune hauteur mesurée", "NO_ACTIVE_TARIFF": "aucun tarif de cubage actif"}

MODEL = "CNPF-IFC-2026"
# Rubriques du formulaire CNPF de PSG, version 2026 (délégation Île-de-France – Centre-Val de Loire ; contenu
# obligatoire national : code forestier R.312-4, arrêté du 19 juillet 2012). (identifiant, niveau, titre)
RUBRICS = [
    ("SIG", 1, "Page de signature et demandes d'agrément"),
    ("I", 1, "I. Renseignements généraux"),
    ("1.1", 2, "1.1. Propriétaire(s)"),
    ("1.2", 2, "1.2. Gérant(s)"),
    ("1.3", 2, "1.3. Situation administrative"),
    ("II", 1, "II. Facteurs physiques et climatiques influençant la gestion forestière"),
    ("2.1", 2, "2.1. La région forestière"),
    ("2.2", 2, "2.2. Le climat"),
    ("2.3", 2, "2.3. Le sol"),
    ("2.4", 2, "2.4. Description de la végétation arbustive et herbacée"),
    ("2.5", 2, "2.5. Relief (complément au formulaire)"),
    ("III", 1, "III. Contexte"),
    ("3.1", 2, "3.1. Enjeux économiques"),
    ("3.2", 2, "3.2. Enjeux sociaux"),
    ("3.3", 2, "3.3. Enjeux environnementaux"),
    ("3.4", 2, "3.4. Équilibre sylvo-cynégétique"),
    ("3.5", 2, "3.5. Enjeux de défense des forêts contre les incendies"),
    ("IV", 1, "IV. Description et gestion de la forêt"),
    ("4.1", 2, "4.1. Analyse de l'application du PSG précédent"),
    ("4.2", 2, "4.2. Définition des objectifs de gestion"),
    ("4.3", 2, "4.3. Description sommaire de la forêt"),
    ("4.4", 2, "4.4. Répartition en surface des types de peuplement par parcelle"),
    ("V", 1, "V. Programme de gestion pour la période du PSG"),
    ("5.1", 2, "5.1. Traitements retenus et parcelles concernées"),
    ("5.2", 2, "5.2. Tableau des coupes et travaux"),
    ("5.3", 2, "5.3. Autres travaux d'amélioration forestière"),
    ("5.4", 2, "5.4. Libre évolution et annexes forestières"),
    ("5.5", 2, "5.5. Choix des essences par unité de gestion (complément au formulaire)"),
    ("ANX", 1, "Annexes"),
    ("A1", 2, "Annexe 1. Liste des parcelles cadastrales constituant le fonds"),
    ("A2", 2, "Annexe 2. Plan de localisation de la forêt"),
    ("A3", 2, "Annexe 3. Plan particulier de la forêt"),
    ("A4", 2, "Annexe 4. Pièces à joindre le cas échéant"),
]
# Rubriques terminales (celles qui reçoivent un contenu) : suivies d'une rubrique de niveau égal ou supérieur.
LEAVES = [r for i, r in enumerate(RUBRICS) if i + 1 == len(RUBRICS) or RUBRICS[i + 1][1] <= r[1]]


# ---------------------------------------------------------------- formatage

def fr(x: float, nd: int) -> str:
    """Nombre au format français (virgule décimale, espace insécable pour les milliers)."""
    s = f"{x:,.{nd}f}"
    return s.replace(",", " ").replace(".", ",")


def ha_fr(ha: float) -> str:
    """25.8179 → '25 ha 81 a 79 ca'."""
    ca = round(ha * 10000)
    return f"{ca // 10000} ha {(ca % 10000) // 100:02d} a {ca % 100:02d} ca"


# ---------------------------------------------------------------- document XML

SOURCES_ANNEX = "Annexe 5. Sources et vérifications"


class Doc:
    """Lot G72 : le corps se lit comme un PSG écrit par une personne. Les sources sont regroupées en fin de document
    (annexe « Sources et vérifications », par rubrique) ; les contrôles et propositions de l'application vont dans
    « Notes pour le rédacteur », hors du PSG (`with d.aside():`)."""
    def __init__(self, regroup: bool = False) -> None:
        self.regroup = regroup                     # PSG seulement ; pré-diagnostic et fiche de terrain gardent leurs sources
        self.body: list[str] = []
        self.media: list[tuple[str, bytes]] = []   # (nom, octets PNG)
        self.notes: list[str] = []
        self.srcs: list[tuple[str, str]] = []      # (rubrique, texte)
        self.section = ""
        self._aside = 0
        self.footer = ""
        self.filter = None                         # lot G86 : réécriture appliquée aux paragraphes (partie V : SRGS)                           # lot G84 : pied de page du PSG à déposer (vide = celui du brouillon)

    def meta(self, text: str, **kw) -> None:
        """Lot G84 : phrase sur l'application ou sur la méthode (pas une information du PSG) : dans le PSG à déposer, elle va
        dans les notes pour le rédacteur ; ailleurs (pré-diagnostic, fiche de terrain) elle reste dans le texte."""
        if self.regroup and not self._aside:
            with self.aside():
                self.p(text, **kw)
        else:
            self.p(text, **kw)

    def aside(self):
        import contextlib

        @contextlib.contextmanager
        def cm():
            self.body, self.notes = self.notes, self.body
            self._aside += 1
            try:
                yield
            finally:
                self._aside -= 1
                self.body, self.notes = self.notes, self.body
        return cm()

    def image(self, png: bytes, width_cm: float, descr: str) -> float:
        """Image PNG en ligne, centrée, largeur imposée, hauteur au prorata (en-tête IHDR)."""
        if png[:8] != b"\x89PNG\r\n\x1a\n":
            raise SystemExit("image : PNG attendu")
        w_px, h_px = struct.unpack(">II", png[16:24])
        n = len(self.media) + 1
        self.media.append((f"image{n}.png", png))
        cx = int(width_cm * 360000)
        cy = int(cx * h_px / w_px)
        if cy > MAX_IMAGE_H_CM * 360000:                # lot G83 : image haute réduite pour tenir sous son titre
            cy = int(MAX_IMAGE_H_CM * 360000)
            cx = int(cy * w_px / h_px)
        self._last_image_cm = cx / 360000              # largeur réellement imprimée (pour l'échelle annoncée)
        d = escape(descr, {'"': "&quot;"})
        self.body.append(
            '<w:p><w:pPr><w:keepNext/><w:jc w:val="center"/></w:pPr><w:r><w:drawing>'
            f'<wp:inline distT="0" distB="0" distL="0" distR="0"><wp:extent cx="{cx}" cy="{cy}"/>'
            f'<wp:docPr id="{n}" name="Carte {n}" descr="{d}"/>'
            '<a:graphic xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main">'
            '<a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
            '<pic:pic xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture">'
            f'<pic:nvPicPr><pic:cNvPr id="{n}" name="image{n}.png"/><pic:cNvPicPr/></pic:nvPicPr>'
            f'<pic:blipFill><a:blip r:embed="rIdImg{n}"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
            f'<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="{cx}" cy="{cy}"/></a:xfrm><a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr>'
            '</pic:pic></a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>')
        return self._last_image_cm

    @staticmethod
    def _run(text: str, bold: bool = False, italic: bool = False, color: str | None = None, size: int | None = None) -> str:
        rpr = ""
        if bold or italic or color or size:
            rpr = "<w:rPr>" + ("<w:b/>" if bold else "") + ("<w:i/>" if italic else "") + \
                  (f'<w:color w:val="{color}"/>' if color else "") + (f'<w:sz w:val="{size}"/>' if size else "") + "</w:rPr>"
        parts = text.split("\n")
        inner = "<w:br/>".join(f'<w:t xml:space="preserve">{escape(p)}</w:t>' for p in parts)
        return f"<w:r>{rpr}{inner}</w:r>"

    def p(self, text: str = "", style: str | None = None, bold: bool = False, italic: bool = False,
          color: str | None = None, size: int | None = None, align: str | None = None, page_break: bool = False) -> None:
        ppr = ""
        if style or align or page_break:
            ppr = "<w:pPr>" + (f'<w:pStyle w:val="{style}"/>' if style else "") + \
                  ("<w:pageBreakBefore/>" if page_break else "") + (f'<w:jc w:val="{align}"/>' if align else "") + "</w:pPr>"
        if self.filter and text and not self._aside:
            text = self.filter(text)
        self.body.append(f"<w:p>{ppr}{self._run(text, bold, italic, color, size) if text else ''}</w:p>")

    def heading(self, level: int, text: str, page_break: bool = False) -> None:
        if level <= 2 and not self._aside:
            self.section = text
        self.p(text.upper() if level == 1 else text, style=f"Heading{level}", page_break=page_break)

    def toc(self, entries: list[tuple[int, str]]) -> None:
        """Lot G86 : champ TOC de Word (titres de niveaux 1 et 2). Le texte des entrées est déjà écrit (lisible sans mise à
        jour) ; les numéros de page sont posés par Word à la mise à jour du champ (l'application la fait sur le PC si Word
        est installé, sinon F9 dans Word)."""
        if not entries:
            return
        begin = ('<w:r><w:fldChar w:fldCharType="begin"/></w:r><w:r><w:instrText xml:space="preserve"> TOC \\o "1-2" \\h \\z \\u </w:instrText></w:r>'
                 '<w:r><w:fldChar w:fldCharType="separate"/></w:r>')
        for i, (lvl, title) in enumerate(entries):
            runs = (begin if i == 0 else "") + self._run(title)
            if i == len(entries) - 1:
                runs += '<w:r><w:fldChar w:fldCharType="end"/></w:r>'
            self.body.append(f'<w:p><w:pPr><w:pStyle w:val="TOC{min(lvl, 2)}"/></w:pPr>{runs}</w:p>')

    def bullet(self, text: str) -> None:
        self.p("• " + text, style="ListeTiret")

    def todo(self, missing: list[str]) -> None:
        """Encadré « À COMPLÉTER » : ce qui manque pour remplir la rubrique."""
        self.p(TODO, style="AFaire", bold=True, color="9C5700")
        for m in missing:
            self.p("– " + m, style="AFaire", color="9C5700")

    def source(self, text: str) -> None:
        if self._aside or not self.regroup:
            self.p("Source : " + text, style="Source", italic=True, color="595959")
        elif (self.section, text) not in self.srcs:
            self.srcs.append((self.section, text))

    def companion(self) -> "Doc | None":
        """Lot G84 : PSG à déposer : sources et notes pour le rédacteur vont dans un second fichier (« _notes.docx »)."""
        if not self.regroup or not (self.srcs or self.notes):
            return None
        c = Doc()
        c.p("Notes et sources du plan simple de gestion", style="Title")
        c.p("Fichier de travail joint au PSG, à ne pas déposer : origine de chaque information et contrôles de l'application.",
            italic=True, align="center")
        c.srcs, c.notes, c.media = self.srcs, self.notes, []
        c.regroup = True
        self.srcs, self.notes = [], []
        c.finish(first_break=False)
        return c

    def finish(self, first_break: bool = True) -> None:
        """Annexe des sources (par rubrique) puis notes pour le rédacteur, en fin de document."""
        if self.srcs:
            self.heading(2, SOURCES_ANNEX, page_break=first_break)
            self.p("Origine de chaque information, rubrique par rubrique. Les mentions « lecture IA, non vérifiée » signalent "
                   "une lecture faite par l'assistant, à relire.", italic=True, size=18)
            last = None
            for sec, txt in self.srcs:
                if sec != last:
                    self.p(sec or "Page de garde", bold=True, size=18)
                    last = sec
                self.p("Source : " + txt, style="Source", italic=True, color="595959")
            self.srcs = []                              # lot G84 : finish() peut être rappelé à l'écriture
        if self.notes:
            self.p("NOTES POUR LE RÉDACTEUR (ne font pas partie du PSG)", style="Heading1", page_break=True)
            self.p("Contrôles et propositions de l'application, à relire avant le dépôt ; à retirer du document déposé.",
                   italic=True, size=18)
            self.body.extend(self.notes)
            self.notes = []

    def table(self, header: list[str], rows: list[list[str]], widths: list[int], total: list[str] | None = None,
              num_cols: set[int] | None = None) -> None:
        num_cols = num_cols or set()
        grid = "".join(f'<w:gridCol w:w="{w}"/>' for w in widths)

        # lot G86 : un tableau court (15 lignes au plus) n'est jamais coupé entre deux pages ; aucune ligne n'est coupée
        if self.body and self.body[-1].startswith("<w:p>") and "<w:keepNext/>" not in self.body[-1]:   # l'intro reste avec
            last = self.body[-1]
            self.body[-1] = (last.replace("<w:pPr>", "<w:pPr><w:keepNext/>", 1) if last.startswith("<w:p><w:pPr>")
                             else last.replace("<w:p>", "<w:p><w:pPr><w:keepNext/></w:pPr>", 1))
        n_rows = len(rows) + 1 + (1 if total else 0)
        whole = n_rows <= 16

        def cell(txt: str, w: int, bold: bool = False, shade: bool = False, right: bool = False, keep: bool = False) -> str:
            tcpr = f'<w:tcW w:w="{w}" w:type="dxa"/>' + ('<w:shd w:val="clear" w:color="auto" w:fill="D9E2D0"/>' if shade else "")
            jc = '<w:jc w:val="right"/>' if right else ""
            kn = "<w:keepNext/>" if keep else ""
            return (f'<w:tc><w:tcPr>{tcpr}</w:tcPr><w:p><w:pPr><w:pStyle w:val="Tableau"/>{kn}{jc}</w:pPr>'
                    f"{self._run(txt, bold=bold)}</w:p></w:tc>")

        out = ['<w:tbl><w:tblPr><w:tblStyle w:val="Grille"/><w:tblW w:w="0" w:type="auto"/></w:tblPr>',
               f"<w:tblGrid>{grid}</w:tblGrid>"]
        out.append('<w:tr><w:trPr><w:cantSplit/><w:tblHeader/></w:trPr>'
                   + "".join(cell(h, w, True, True, keep=True) for h, w in zip(header, widths)) + "</w:tr>")
        for j, r in enumerate(rows):
            keep = whole and (j < len(rows) - 1 or bool(total))
            out.append("<w:tr><w:trPr><w:cantSplit/></w:trPr>"
                       + "".join(cell(v, w, right=(i in num_cols), keep=keep) for i, (v, w) in enumerate(zip(r, widths))) + "</w:tr>")
        if total:
            out.append("<w:tr><w:trPr><w:cantSplit/></w:trPr>"
                       + "".join(cell(v, w, True, True, right=(i in num_cols)) for i, (v, w) in enumerate(zip(total, widths))) + "</w:tr>")
        out.append("</w:tbl>")
        self.body.append("".join(out))
        self.p("", style="Espace")                     # lot G83 : petit espace après un tableau, pas une ligne vide

    def xml(self) -> str:
        sect = ('<w:sectPr><w:footerReference w:type="default" r:id="rIdFooter"/>'
                '<w:pgSz w:w="11906" w:h="16838"/>'
                '<w:pgMar w:top="1134" w:right="1134" w:bottom="1134" w:left="1134" w:header="567" w:footer="567" w:gutter="0"/></w:sectPr>')
        return ('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
                '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
                'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
                'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing">'
                f"<w:body>{''.join(self.body)}{sect}</w:body></w:document>")


STYLES = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:styles xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
<w:docDefaults><w:rPrDefault><w:rPr><w:rFonts w:ascii="Calibri" w:hAnsi="Calibri" w:cs="Calibri"/><w:sz w:val="22"/><w:lang w:val="fr-FR"/></w:rPr></w:rPrDefault>
<w:pPrDefault><w:pPr><w:spacing w:after="80" w:line="252" w:lineRule="auto"/><w:jc w:val="both"/></w:pPr></w:pPrDefault></w:docDefaults>
<w:style w:type="paragraph" w:default="1" w:styleId="Normal"><w:name w:val="Normal"/></w:style>
<w:style w:type="paragraph" w:styleId="Title"><w:name w:val="Title"/><w:basedOn w:val="Normal"/><w:pPr><w:jc w:val="center"/><w:spacing w:before="1200" w:after="240"/></w:pPr><w:rPr><w:b/><w:color w:val="2E4A1F"/><w:sz w:val="56"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Heading1"><w:name w:val="heading 1"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:pPr><w:keepNext/><w:spacing w:before="320" w:after="100"/><w:outlineLvl w:val="0"/></w:pPr><w:rPr><w:b/><w:color w:val="2E4A1F"/><w:sz w:val="32"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Heading2"><w:name w:val="heading 2"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:pPr><w:keepNext/><w:spacing w:before="180" w:after="60"/><w:ind w:left="284"/><w:outlineLvl w:val="1"/></w:pPr><w:rPr><w:b/><w:color w:val="3F6B2A"/><w:sz w:val="28"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Heading3"><w:name w:val="heading 3"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:pPr><w:keepNext/><w:spacing w:before="120" w:after="40"/><w:ind w:left="567"/><w:outlineLvl w:val="2"/></w:pPr><w:rPr><w:b/><w:sz w:val="24"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="AFaire"><w:name w:val="A completer"/><w:basedOn w:val="Normal"/><w:pPr><w:shd w:val="clear" w:color="auto" w:fill="FFF2CC"/><w:spacing w:after="0"/><w:ind w:left="567" w:right="284"/></w:pPr></w:style>
<w:style w:type="paragraph" w:styleId="Source"><w:name w:val="Source"/><w:basedOn w:val="Normal"/><w:rPr><w:sz w:val="18"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="TOC1"><w:name w:val="toc 1"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:pPr><w:tabs><w:tab w:val="right" w:leader="dot" w:pos="9060"/></w:tabs><w:spacing w:before="60" w:after="0"/></w:pPr><w:rPr><w:b/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="TOC2"><w:name w:val="toc 2"/><w:basedOn w:val="Normal"/><w:next w:val="Normal"/><w:pPr><w:tabs><w:tab w:val="right" w:leader="dot" w:pos="9060"/></w:tabs><w:spacing w:after="0"/><w:ind w:left="360"/></w:pPr></w:style>
<w:style w:type="paragraph" w:styleId="TitreSommaire"><w:name w:val="Titre sommaire"/><w:basedOn w:val="Heading1"/><w:next w:val="Normal"/><w:pPr><w:outlineLvl w:val="9"/></w:pPr></w:style>
<w:style w:type="paragraph" w:styleId="Sommaire"><w:name w:val="Sommaire"/><w:basedOn w:val="Normal"/><w:pPr><w:spacing w:after="0" w:line="252" w:lineRule="auto"/><w:jc w:val="left"/></w:pPr></w:style>
<w:style w:type="paragraph" w:styleId="Espace"><w:name w:val="Espace"/><w:basedOn w:val="Normal"/><w:pPr><w:spacing w:after="0" w:line="160" w:lineRule="exact"/></w:pPr><w:rPr><w:sz w:val="8"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="ListeTiret"><w:name w:val="Liste tiret"/><w:basedOn w:val="Normal"/><w:pPr><w:spacing w:after="40"/><w:ind w:left="851" w:hanging="284"/></w:pPr></w:style>
<w:style w:type="paragraph" w:styleId="Tableau"><w:name w:val="Tableau"/><w:basedOn w:val="Normal"/><w:pPr><w:spacing w:after="0" w:line="240" w:lineRule="auto"/><w:jc w:val="left"/></w:pPr><w:rPr><w:sz w:val="18"/></w:rPr></w:style>
<w:style w:type="paragraph" w:styleId="Footer"><w:name w:val="footer"/><w:basedOn w:val="Normal"/><w:rPr><w:sz w:val="16"/><w:color w:val="7F7F7F"/></w:rPr></w:style>
<w:style w:type="table" w:styleId="Grille"><w:name w:val="Grille"/><w:tblPr><w:tblBorders>
<w:top w:val="single" w:sz="4" w:color="8FA67F"/><w:left w:val="single" w:sz="4" w:color="8FA67F"/><w:bottom w:val="single" w:sz="4" w:color="8FA67F"/>
<w:right w:val="single" w:sz="4" w:color="8FA67F"/><w:insideH w:val="single" w:sz="4" w:color="8FA67F"/><w:insideV w:val="single" w:sz="4" w:color="8FA67F"/>
</w:tblBorders><w:tblCellMar><w:left w:w="70" w:type="dxa"/><w:right w:w="70" w:type="dxa"/></w:tblCellMar></w:tblPr></w:style>
</w:styles>"""

FOOTER = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:ftr xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:p><w:pPr><w:pStyle w:val="Footer"/><w:jc w:val="center"/></w:pPr>
<w:r><w:t xml:space="preserve">{footer} · page </w:t></w:r>
<w:r><w:fldChar w:fldCharType="begin"/></w:r><w:r><w:instrText xml:space="preserve"> PAGE </w:instrText></w:r><w:r><w:fldChar w:fldCharType="separate"/></w:r><w:r><w:t>1</w:t></w:r><w:r><w:fldChar w:fldCharType="end"/></w:r>
</w:p></w:ftr>"""

CONTENT_TYPES = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">
<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>
<Default Extension="xml" ContentType="application/xml"/>
<Default Extension="png" ContentType="image/png"/>
<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>
<Override PartName="/word/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.styles+xml"/>
<Override PartName="/word/footer1.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.footer+xml"/>
</Types>"""

ROOT_RELS = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>
</Relationships>"""

DOC_RELS = """<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">
<Relationship Id="rIdStyles" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/>
<Relationship Id="rIdFooter" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/footer" Target="footer1.xml"/>
</Relationships>"""


# ---------------------------------------------------------------- données

def load_inventory(db_dir: str) -> dict:
    """Résultats d'inventaire 4C, run strict, estimateur par ratio, niveau strate."""
    runs = list(csv.DictReader(open(f"{db_dir}/db4c_runs.csv", encoding="utf-8")))
    strict = [r for r in runs if r["coverage_policy"] == "strict"]
    if len(strict) != 1:
        raise SystemExit(f"inventaire : {len(strict)} run strict (1 attendu)")
    run = strict[0]
    strata: dict[str, dict] = defaultdict(lambda: {"species": defaultdict(dict)})
    slopes: list[float] = []
    for r in csv.DictReader(open(f"{db_dir}/db4c_results.csv", encoding="utf-8")):
        if r["run_id"] != run["run_id"]:
            continue
        if r["scope"] == "plot" and r["metric_code"] == "area" and r["status"] == "COMPUTED":
            prov = json.loads(r["input_provenance"] or "{}")
            sp = (prov.get("parameters") or {}).get("slopePct")
            if sp not in (None, ""):
                slopes.append(float(sp))
            continue
        if r["scope"] != "stratum" or r["class_label"] or r["species_code"]:
            continue
        st = strata[r["stratum"]]
        if r["metric_code"] in ("hdom", "v_ha") and not r["species_label"]:
            st[r["metric_code"]] = {"status": r["status"], "reason": r["reason_code"]}
            continue
        if r["estimator"] != STRICT_ESTIMATOR:
            continue
        rec = {"status": r["status"], "value": float(r["value"]) if r["value"] else None,
               "se": float(r["standard_error"]) if r["standard_error"] else None,
               "n_plots": r["n_plots"], "reason": r["reason_code"]}
        if r["species_label"]:
            st["species"][r["species_label"]][r["metric_code"]] = rec
        else:
            st[r["metric_code"]] = rec
    for st in strata.values():                 # lot G183 : variantes d'écriture sous leur bon nom, à l'affichage seulement
        sp = st["species"]
        for lab in [x for x in sp if species_name(x) != x and species_name(x) not in sp]:
            sp[species_name(lab)] = sp.pop(lab)    # si le bon nom existe déjà dans la strate, rien n'est additionné ni renommé
    return {"run": run, "strata": dict(strata), "slopes": slopes}


# Variantes validées par Loumaye le 10/12/2026 ; les saisies d'inventaire ne sont pas modifiées.
SPECIES_NAMES = {"doulgas": "Douglas", "chataigner": "Châtaignier", "meurisier": "Merisier", "boulot": "Bouleau"}


def species_name(label: str) -> str:
    """Lot G183 : « Doulgas » → « Douglas », « BOULOT » → « Bouleau » ; tout autre libellé tel quel."""
    return SPECIES_NAMES.get((label or "").strip().lower(), label)


# ---------------------------------------------------------------- rédaction

UNIT_SEP = re.compile(r"\s*[,;+]\s*|\s+et\s+")


def split_units(rows: list[dict[str, str]], areas: dict[str, float]) -> tuple[list[dict], list[tuple[str, str]]]:
    """Lot G95 (Loumaye, 14/12 : « sur une même ligne de travaux, plusieurs parcelles ») : une ligne de travaux dont
    l'unité est « 2-T2, 3-T3 » devient une ligne par unité, chacune sur toute la surface de son unité. La surface écrite
    doit être vide ou égale à la somme des unités : aucune répartition n'est supposée. Les coupes restent une par ligne."""
    out, bad = [], []
    for r in rows:
        us = [u for u in UNIT_SEP.split((r.get("unit") or "").strip()) if u]
        if len(us) < 2 or not (r.get("work") or "").strip():
            out.append(r)
            continue
        if (r.get("cut") or "").strip():
            bad.append((r.get("row", "?"), "plusieurs unités sur une ligne de coupe : une ligne par unité"))
            continue
        unknown = [u for u in us if u.lower() not in areas]
        if unknown:
            bad.append((r.get("row", "?"), f"parcelle ou unité « {', '.join(unknown)} » inconnue"))
            continue
        tot = sum(areas[u.lower()] for u in us)
        raw = (r.get("work_ha") or "").strip().replace(",", ".").replace(" ", "")
        try:
            v = float(raw) if raw else None
        except ValueError:
            v = -1.0
        if v is not None and abs(v - tot) > 0.005:
            bad.append((r.get("row", "?"), f"surface {r.get('work_ha')} ha pour {len(us)} unités : laisser vide ou écrire "
                                           f"leur somme ({fr(tot, 2)} ha) ; pour une partie seulement, une ligne par unité"))
            continue
        out += [dict(r, unit=u, work_ha=fr(areas[u.lower()], 4), multi=", ".join(us)) for u in us]
    return out, bad


def validate_programme(rows: list[dict[str, str]], recon: dict, start: int, end: int) -> tuple[list[dict], list[tuple[str, str]]]:
    """Contrôle des lignes des feuilles « Coupes » et « Travaux ». Renvoie (lignes valides normalisées, [(ligne, motifs)])."""
    areas = {u["code"].lower(): u["area_declared_ha"] for u in recon["units"]}
    areas.update({f["code"].lower(): f["area_declared_ha"] for f in recon["forest_parcels"]})
    codes = {u["code"].lower(): u["code"] for u in recon["units"]}
    codes.update({f["code"].lower(): f["code"] for f in recon["forest_parcels"]})
    rows, pre_bad = split_units(rows, areas)

    def num(x: str) -> float | None:
        try:
            v = float(x.replace("\u202f", "").replace(" ", "").replace(",", "."))
        except ValueError:
            return None
        return v

    ok, bad = [], []
    for r in rows:
        why = []
        y = num(r.get("year", ""))
        if y is None or y != int(y):
            why.append(f"année « {r.get('year', '')} » illisible")
        elif not start <= int(y) <= end:
            why.append(f"année {int(y)} hors de la période {start}-{end}")
        unit = r.get("unit", "").strip()
        if unit.lower().endswith(".0"):
            unit = unit[:-2]   # parcelle saisie comme nombre dans Excel
        if unit.lower() not in codes:
            why.append(f"parcelle ou unité « {unit} » inconnue")
        rec = {"row": r.get("row", "?"), "year": int(y) if y is not None and y == int(y) else 0,
               "unit": codes.get(unit.lower(), unit), "rate": r.get("rate", ""), "obs": r.get("obs", ""),
               "old": r.get("old", "").strip().lower(), "old_infra": r.get("old_infra", "").strip()}
        if r.get("multi"):
            rec["multi"] = r["multi"]
        if not r.get("cut") and not r.get("work"):
            why.append("ni coupe ni travaux")
        for kind, label in (("cut", "coupe"), ("work", "travaux")):
            rec[kind] = r.get(kind, "").strip()
            rec[kind + "_ha"] = 0.0
            if not rec[kind]:
                if r.get(kind + "_ha"):
                    why.append(f"surface de {label} sans nature de {label}")
                continue
            v = num(r.get(kind + "_ha", ""))
            if v is None or v <= 0:
                why.append(f"surface de {label} « {r.get(kind + '_ha', '')} » absente ou invalide")
            elif unit.lower() in areas and v > areas[unit.lower()]:
                why.append(f"surface de {label} {fr(v, 2)} ha supérieure à celle de {codes[unit.lower()]} ({fr(areas[unit.lower()], 2)} ha)")
            else:
                rec[kind + "_ha"] = v
        if rec["old"] not in ("", "oui", "non"):
            why.append(f"OLD « {r.get('old')} » : oui, non ou vide attendu")
        if rec["old"] == "oui" and not rec["old_infra"]:
            why.append("OLD « oui » sans infrastructure ni périmètre")
        if why:
            bad.append((rec["row"], " ; ".join(why)))
        else:
            ok.append(rec)
    return ok, pre_bad + bad


def validate_stations(stations: dict[str, dict[str, str]], units: list[dict], guide: dict | None
                      ) -> tuple[dict[str, dict[str, str]], list[tuple[str, str]]]:
    """Stations saisies par le rédacteur : unité connue, numéro présent dans le guide, objectif reconnu."""
    known = {u["code"].upper(): u["code"] for u in units}
    numbers = {str(x["unit"]) for x in (guide or {}).get("units", [])}
    ok: dict[str, dict[str, str]] = {}
    bad: list[tuple[str, str]] = []
    for code, rec in stations.items():
        c = known.get(code.strip().upper())
        st = rec.get("station", "").strip()
        st = st[:-2] if st.endswith(".0") else st
        obj = rec.get("objective", "").strip().lower()
        if c is None:
            bad.append((code, "unité de gestion inconnue"))
        elif not st:
            continue                                   # station non encore déterminée : simplement à compléter
        elif not guide:
            bad.append((c, "guide de stations non chargé"))
        elif st not in numbers:
            bad.append((c, f"unité stationnelle « {st} » absente du guide"))
        elif obj and obj not in ("production ligneuse", "valeur patrimoniale"):
            bad.append((c, f"objectif « {rec.get('objective')} » non reconnu (production ligneuse ou valeur patrimoniale)"))
        else:
            ok[c] = {"station": st, "objective": obj, "obs": rec.get("obs", "")}
    return ok, bad


WINTER_MONTHS = (11, 12, 1, 2)
SOIL_NUMERIC = ("slope", "depth", "rust_cm", "grey_cm")     # colonnes numériques de la feuille « Sol » (psg_form.SO_NUMERIC)


def _iso_date(txt: str) -> str | None:
    """« 2026-12-11 » (ou date Excel « 46367 ») → texte ISO ; None si illisible ou impossible."""
    t = (txt or "").strip()
    if re.fullmatch(r"\d{5}(\.0)?", t):                  # numéro de série Excel
        try:
            return (datetime.date(1899, 12, 30) + datetime.timedelta(days=int(float(t)))).isoformat()
        except (OverflowError, ValueError):
            return None
    m = re.fullmatch(r"(\d{4})-(\d{2})-(\d{2})", t)
    if not m:
        return None
    try:
        return datetime.date(int(m.group(1)), int(m.group(2)), int(m.group(3))).isoformat()
    except ValueError:
        return None


def _unit_lookup(units: list[dict]) -> dict[str, str]:
    known = {u["code"].upper(): u["code"] for u in units}
    return known


ALT_UNITS = re.compile(r"\s+ou\s+|\s*/\s*", re.I)


def _resolve_unit(txt: str, known: dict[str, str]) -> tuple[str, list[str]] | None:
    """Unité de gestion d'une observation : un code connu, ou plusieurs (« 1-T3 ou 2-T3 ») quand le rédacteur ne sait plus
    laquelle ; renvoie (texte normalisé, codes possibles), None si un code est inconnu. L'application ne choisit jamais."""
    parts = [p for p in ALT_UNITS.split((txt or "").strip()) if p]
    codes = [known.get(p.upper()) for p in parts]
    if not parts or None in codes:
        return None
    order = list(known.values())
    codes = sorted(set(codes), key=order.index)  # même ordre que la liste des unités, quel que soit l'ordre écrit
    return " ou ".join(codes), codes


def validate_flora(rows: list[dict[str, str]], units: list[dict]) -> tuple[list[dict], list[tuple[str, str]]]:
    """Lignes de la feuille « Flore » : unité connue, date lisible, espèce écrite ; le reste repris tel qu'écrit."""
    known = _unit_lookup(units)
    ok, bad = [], []
    for r in rows:
        why = []
        res = _resolve_unit(r.get("unit", ""), known)
        if res is None:
            why.append(f"unité de gestion « {r.get('unit', '')} » inconnue")
        dt = _iso_date(r.get("date", ""))
        if dt is None:
            why.append(f"date « {r.get('date', '')} » illisible (AAAA-MM-JJ attendu)")
        if not r.get("species", "").strip():
            why.append("espèce non écrite")
        if why:
            bad.append((r.get("row", "?"), " ; ".join(why)))
        else:
            ok.append({**{k: (v or "").strip() for k, v in r.items()}, "unit": res[0], "date": dt,
                       "units_possible": res[1] if len(res[1]) > 1 else []})
    return ok, bad


def _num(txt: str) -> float | None:
    t = (txt or "").strip().replace(",", ".")
    try:
        x = float(t)
    except ValueError:
        return None
    return x if x >= 0 else None


def validate_soil(rows: list[dict[str, str]], units: list[dict], numeric: tuple[str, ...]) -> tuple[list[dict], list[tuple[str, str]]]:
    """Lignes de la feuille « Sol » : unité connue, date lisible, nombres positifs dans les colonnes numériques."""
    known = _unit_lookup(units)
    ok, bad = [], []
    for r in rows:
        why = []
        res = _resolve_unit(r.get("unit", ""), known)
        if res is None:
            why.append(f"unité de gestion « {r.get('unit', '')} » inconnue")
        dt = _iso_date(r.get("date", ""))
        if dt is None:
            why.append(f"date « {r.get('date', '')} » illisible (AAAA-MM-JJ attendu)")
        for f in numeric:
            if r.get(f, "").strip() and _num(r[f]) is None:
                why.append(f"{f} « {r[f]} » : nombre positif attendu")
        if why:
            bad.append((r.get("row", "?"), " ; ".join(why)))
        else:
            ok.append({**{k: (v or "").strip() for k, v in r.items()}, "unit": res[0], "date": dt,
                       "units_possible": res[1] if len(res[1]) > 1 else []})
    return ok, bad


def _num_key(x: str) -> tuple:
    """Tri des numéros d'unité stationnelle : 2 avant 10."""
    return (0, int(x)) if str(x).isdigit() else (1, str(x))


def guide_verification(guide: dict | None, check: dict | None, used: set[str] | None = None) -> tuple[bool, list[str]]:
    """Le relevé du guide est-il vérifié ? Oui s'il est marqué vérifié dans le fichier, ou si la feuille « Vérification guide »
    porte sur la même empreinte et que chaque unité du relevé y est cochée « oui » sans correction. Renvoie aussi les écarts.
    `used` (lot G22) : unités stationnelles attribuées ; seules leurs lignes sont recopiées dans le PSG, donc seules elles
    sont à vérifier (aucune attribuée : rien n'est vérifié)."""
    if not guide:
        return False, []
    if guide.get("verified_by_user"):
        return True, []
    if not check:
        return False, []
    if not check.get("sha256") or check["sha256"] != guide.get("releve_sha256"):
        return False, ["la feuille « Vérification guide » porte sur une autre version du relevé : la régénérer avec psg_form.py"]
    issues = []
    todo = [x for x in guide.get("units", []) if used is None or str(x["unit"]) in used]
    if not todo:
        return False, []
    for x in todo:
        r = check.get("rows", {}).get(str(x["unit"]))
        if r is None or not r.get("ok"):
            issues.append(f"unité stationnelle {x['unit']} : non cochée")
        elif r["ok"] != "oui":
            issues.append(f"unité stationnelle {x['unit']} : « {r['ok']} »" + (f", correction demandée : {r['fix']}" if r.get("fix") else ""))
        elif r.get("fix", "").strip():
            issues.append(f"unité stationnelle {x['unit']} : « oui » mais correction écrite : {r['fix']}")
    return not issues, issues


def srgs_checks(rules_doc: dict, itineraries: dict | None, units: list[dict], prog_ok: list[dict], start: int, end: int,
                rotations: dict | None = None) -> dict:
    """Calculs de la sous-partie 5.2 (propositions et contrôles d'après les règles validées), partagés avec les écrans de saisie
    (saisie.py) pour que l'écran et le brouillon disent la même chose."""
    import propositions as pr
    known = {u["code"].upper(): u["code"] for u in units}
    plan = {known.get(k.upper(), k): v for k, v in (itineraries or {}).items()}
    parcel_of = {u["code"]: u["fp"] for u in units if u.get("fp")}
    first_planned = {}              # lot G177 : unités dont la première coupe du programme est annoncée comme une 1re intervention
    for u in plan:
        cs = sorted((r for r in prog_ok if r.get("cut") and r.get("unit") in (u, parcel_of.get(u))), key=lambda r: r["year"])
        if cs and pr.FIRST_RE.search(pr.plain(cs[0]["cut"])):
            first_planned[u] = cs[0]["year"]
    regen_planned = {}              # lot G178 : unités dont le programme engage une régénération naturelle (année, nom de la coupe)
    for u in plan:
        cs = sorted((r for r in prog_ok if r.get("cut") and r.get("unit") in (u, parcel_of.get(u)) and pr.regen_step(r["cut"])),
                    key=lambda r: r["year"])
        if cs:
            regen_planned[u] = (cs[0]["year"], pr.regen_step(cs[0]["cut"])[1])
    res = pr.propose(plan, rules_doc, start, end, areas={u["code"]: u["area_declared_ha"] for u in units},
                     rotations={known.get(str(k).upper(), k): v for k, v in (rotations or {}).items()}, first_planned=first_planned,
                     regen_planned=regen_planned)
    checks = (pr.check_cuts(prog_ok, plan, rules_doc) + pr.check_consistency(prog_ok, plan, rules_doc)) if res["n_rules_validated"] else []
    wk = pr.works(plan, prog_ok, rules_doc, start, end, proposals=res["proposals"], parcel_of=parcel_of)
    cov, cov_sum = (pr.check_coverage(prog_ok, plan, rules_doc, start, end, parcel_of=parcel_of, first_planned=first_planned)
                    if res["n_rules_validated"] else ([], {}))
    return {"plan": plan, "res": res, "checks": checks, "parcel_of": parcel_of, "wk": wk, "cov": cov, "cov_sum": cov_sum}


def render_propositions(d: "Doc", rules_doc: dict, itineraries: dict | None, units: list[dict], prog_ok: list[dict],
                        start: int, end: int, decided: dict | None = None, rotations: dict | None = None) -> dict:
    """Sous-partie de 5.2 : propositions de coupes et contrôles d'après les règles du SRGS validées par le propriétaire.
    `decided` (lot G65) : unités dont le propriétaire a fixé les coupes ; leurs passages calculés ne sont pas proposés."""
    import propositions as pr
    k = srgs_checks(rules_doc, itineraries, units, prog_ok, start, end, rotations=rotations)
    plan, res, checks, parcel_of, wk, cov, cov_sum = (k[x] for x in ("plan", "res", "checks", "parcel_of", "wk", "cov", "cov_sum"))
    decided = {u: why for u, why in (decided or {}).items() if any(x["unit"] in (u, parcel_of.get(u)) or parcel_of.get(x["unit"]) == u
                                                                   for x in res["proposals"])}
    props = [x for x in res["proposals"] if x["unit"] not in decided and parcel_of.get(x["unit"]) not in decided]
    n_all, n_val = len(rules_doc.get("rules", [])), res["n_rules_validated"]
    if rules_doc.get("covered") is False:                  # lot G185
        d.p(rules_doc["missing"], bold=True, color="9C5700")
        return {"region_covered": False, "proposals": 0}
    d.p("Propositions de l'application d'après le SRGS", bold=True)
    src = rules_doc.get("source_document", "SRGS")
    import regions as rg
    if rules_doc.get("applied") and not rules_doc.get("reviewed"):     # lot G186 : règles d'une autre région, non relues
        import contextlib
        with (contextlib.nullcontext() if getattr(d, "_aside", 0) else d.aside()):      # toujours dans les notes du rédacteur
            d.p(rules_doc.get("review_note", ""), style="AFaire", color="9C5700")
            if rules_doc.get("advisory"):
                d.p(rules_doc["advisory"], style="AFaire", color="9C5700")
            for gap in rules_doc.get("gaps") or []:
                d.bullet("ce que l'application ne contrôle pas : " + gap)
            if (rules_doc.get("review") or {}).get("not_read"):
                d.bullet(rules_doc["review"]["not_read"])
    if not res["n_rules_validated"]:
        d.p(f"Aucune règle du {src} n'est encore validée par le propriétaire : l'application ne propose rien "
            f"({len(rules_doc.get('rules', []))} règles relevées, au statut « candidate »).")
    else:
        in_prog = {(str(r.get("year")), r.get("unit")) for r in prog_ok if r.get("cut")}
        all_in = bool(props) and all((str(x["year"]), x["unit"]) in in_prog for x in props)
        if decided:
            none = sorted(u for u, w in decided.items() if w.startswith("aucune"))
            some = sorted(u for u in decided if u not in none)
            d.p(" ; ".join(([f"Unité{'s' if len(some) > 1 else ''} {', '.join(some)} : coupes fixées par le propriétaire (programme "
                              "ci-dessus)"] if some else []) + ([f"unité{'s' if len(none) > 1 else ''} {', '.join(none)} : aucune "
                              "coupe prévue par le propriétaire"] if none else []))
                + ". Les passages calculés d'après les fiches du SRGS n'y sont pas proposés ; les contrôles ci-dessous s'appliquent.")
        if all_in:                                       # lot G57 : allègement, les passages proposés sont déjà au programme
            d.p(f"Les {len(props)} passages proposés par l'application d'après les fiches du SRGS sont tous au "
                "programme des coupes ci-dessus (même année, même unité).")
        if props and not all_in:
            d.p("Passages proposés « au plus tôt » (dès la rotation minimale de la fiche) ; fenêtre = rotation minimale à maximale ; "
                "« déjà possible » : la rotation minimale est atteinte avant le début du PSG ; « en retard » : la rotation maximale est "
                "dépassée. Proposition à accepter, modifier ou écarter dans la feuille « Coupes » : elle n'entre pas d'elle-même au programme.")
            paced = sorted({(x["unit"], x["step_wished"]) for x in props if x.get("step_wished")})
            if paced:                                    # lot G177 : rotation retenue par le gestionnaire, dans la fourchette
                d.p("Passages suivants espacés de la rotation retenue par le gestionnaire, dans la fourchette de la fiche : "
                    + " ; ".join(f"{u}, {n} ans" for u, n in paced) + ".")
            if any(x.get("last_max") for x in props):
                d.p("Fenêtre « au plus tard » : la dernière coupe n'est connue que par une borne (par exemple « 2015 au plus tard ») ; "
                    "la fenêtre est calculée depuis cette borne : si la dernière coupe est plus ancienne, la coupe est due plus tôt.")
            d.table(["Année", "Unité", "Nature (fiche)", "Fenêtre", "Taux maximal", "Règle"],
                    [[str(x["year"]) + (" (en retard)" if x.get("overdue") else " (déjà possible)" if x["late"] else ""), x["unit"],
                      f"{x['nature']} ({x['itineraire']})",
                      f"{x['window'][0]}-{x['window'][1]}" + (f" au plus tard (dernière coupe ≤ {x['last_max']})" if x.get("last_max") else ""),
                      rate_cell(x),
                      f"{x['rule']}, p. {x['page']}"] for x in sorted(props, key=lambda x: (x["year"], x["unit"]))],
                    [1000, 900, 3200, 1000, 1700, 1500])
        for unit, msg, rid, page in res["alerts"]:
            d.bullet(f"{unit} : {msg} ({rid}, p. {page})")
        for row, msg, rid, page in checks:
            d.bullet(f"programme, ligne {row} : {msg} ({rid}, p. {page})")
        for unit, msg, rid, page in res["notes"]:
            d.bullet(f"{unit} : {msg} ({rid}, p. {page})")
        for unit, why in res["non_evaluable"]:
            d.bullet(f"{unit} : NON ÉVALUABLE : {why}")
        if res["choices"]:
            d.p("Itinéraire à choisir (feuille « Itinéraires ») ; itinéraires conseillés ou possibles pour la classe saisie "
                "(matrice du SRGS, p. 72-73) :")
            for unit, opts in res["choices"]:
                d.bullet(f"{unit} : {opts}")
        if not (res["proposals"] or res["alerts"] or checks or res["non_evaluable"] or res["choices"] or res["notes"]):
            d.p("Aucun itinéraire saisi dans la feuille « Itinéraires » : rien à proposer.")
        if cov_sum:
            order = {u["code"]: i for i, u in enumerate(units)}
            d.p("Rotations du programme saisi", bold=True)
            d.p("Chaque unité doit recevoir une coupe au moins aussi souvent que le veut la rotation maximale de sa fiche, pendant "
                "la période du PSG ; toute coupe saisie sur l'unité ou sur sa parcelle compte comme un passage. « Aucun écart "
                "relevé » signifie seulement que l'application n'en a pas trouvé : ce n'est pas une validation.")
            d.table(["Unité", "Fiche", "Coupes saisies", "Constat"],
                    [[u, it, ", ".join(map(str, ys)) or "—", c] for u, (it, ys, c) in
                     sorted(cov_sum.items(), key=lambda kv: (order.get(kv[0], len(order)), kv[0]))], [1100, 800, 2600, 4800])
            for unit, msg, rid, page in cov:
                d.bullet(f"{unit} : {msg} ({rid}, p. {page})")
        if wk["n_rules_validated"]:
            render_works(d, wk, prog_ok)
        elif wk["n_rules"]:
            d.p(f"Travaux : les {wk['n_rules']} règles de travaux relevées dans les fiches ne sont pas encore validées par le "
                "propriétaire ; l'application ne propose aucun travail.")
        if n_all - n_val == 1:
            d.p(f"1 règle sur {n_all} reste au statut « candidate » : elle n'est pas appliquée tant que le propriétaire ne l'a pas "
                "validée.")
        elif n_all - n_val > 1:
            d.p(f"{n_all - n_val} règles sur {n_all} restent au statut « candidate » : elles ne sont pas appliquées tant que le "
                "propriétaire ne les a pas validées.")
    d.source(f"{src}, règles {rg.words(rules_doc)['validees']} ({res['n_rules_validated']} sur {len(rules_doc.get('rules', []))}) ; "
             "calcul par l'application, non validé")
    return {"rules_validated": n_val, "rules": n_all, "proposals": len(res["proposals"]), "alerts": len(res["alerts"]) + len(checks),
            "non_evaluable": len(res["non_evaluable"]), "itinerary_to_choose": len(res["choices"]), "notes": len(res["notes"]),
            "coverage": {"units": len(cov_sum), "alerts": len(cov),
                         "to_review": sum(1 for _, _, c in cov_sum.values() if c.startswith("à revoir"))},
            "works": {"rules_validated": wk["n_rules_validated"], "rules": wk["n_rules"], "reminders": len(wk["reminders"]),
                      "visits": len(wk["visits"]), "renewals": len(wk["renewals"]), "alerts": len(wk["alerts"]),
                      "non_evaluable": len(wk["non_evaluable"])}}


def rate_cell(x: dict) -> str:
    """Cellule « Taux maximal » d'un passage proposé ; entre parenthèses, les limites propres à la 1re intervention ou aux
    coupes avec cloisonnements (premier passage proposé de l'unité seulement)."""
    if x["rate_max_pct"] is None:
        return "—"
    cell = ("moins de " if x.get("rate_strict") else "") + f"{fr(x['rate_max_pct'], 0)} %" + (f" {x['base']}" if str(x["base"]).startswith("du ") else f" de {x['base']}" if x["base"] else "")
    alts = [f"{case} : {'moins de ' if strict else ''}{fr(pct, 0)} %" for pct, strict, case in x.get("rate_alternatives") or []]
    return cell + (f" ({' ; '.join(alts)})" if alts else "")


AGREEMENT_RE = re.compile(r"\s*[;,]?\s*accord du propriétaire du \d{1,2}/\d{1,2}(?:/\d{2,4})?(?:\s*\(\d{1,2} h(?: \d{2})?\))?")


def split_agreement(obs: str) -> tuple[str, list[str]]:
    """Lot G175 : « accord du propriétaire du 10/12 (23 h 15) » est une trace de travail, pas une observation du PSG : elle
    sort du texte imprimé (elle reste dans la fiche de saisie et est rappelée dans les notes pour le rédacteur)."""
    found = [m.group(0).lstrip(" ;,") for m in AGREEMENT_RE.finditer(obs or "")]
    return (AGREEMENT_RE.sub("", obs or "").strip(" ;,") if found else (obs or "")), found


# Lot G184 (Loumaye, 01/01/2027 : « la partie observation dans le tableau des coupes et travaux n'est pas utile ») : ce qui
# raconte l'histoire d'une ligne (ancien PSG, ancien nom, année d'avant, qui l'a proposée, renvoi de règle) n'est pas une
# observation pour le lecteur du PSG : cela va dans les notes du rédacteur. Le reste de l'observation est gardé tel quel.
OBS_HISTORY = re.compile(
    r"ancien PSG|PSG \d{4}-\d{4},? p\.|jusqu'à la version|auparavant|\b(?:avancée?|déplacée?|reportée?|retardée?) de \d{4}"
    r"|\brecalée?\b|\brenommée?\b|\bajoutée? :|\bsupprimée?\b|reprises? de la ligne|somme des unités|taux non écrit"
    r"|confirmée? par le gestionnaire|proposition de l'application|à préciser par le rédacteur|SRGS-[A-Z]+\d+|ligne de [\d,]+ ha|\bp\. \d+ cite\b", re.I)
OBS_WHO = re.compile(r"\s*\((?:gestionnaire|propriétaire|rédacteur), \d{1,2}/\d{1,2}/\d{4}\)")


def split_history(obs: str) -> tuple[str, str]:
    """Lot G184 : (observation imprimée dans le tableau, historique pour les notes du rédacteur). L'observation est lue
    morceau par morceau (séparés par « ; ») ; un morceau d'historique part entier dans les notes ; d'un morceau gardé, seule
    la mention « (gestionnaire, 01/01/2027) » est retirée. Aucun mot n'est réécrit."""
    kept, hist, parts, depth, cur = [], [], [], 0, ""
    for ch in (obs or "").strip():                     # « ; » entre parenthèses ou entre guillemets : pas une séparation
        depth += ch in "(«"
        depth -= ch in ")»" and depth > 0
        if ch == ";" and depth == 0:
            parts.append(cur)
            cur = ""
        else:
            cur += ch
    for part in (x.strip() for x in parts + [cur]):
        if not part:
            continue
        if OBS_HISTORY.search(part):
            hist.append(part)
        else:
            kept.append(OBS_WHO.sub("", part).strip())
            if OBS_WHO.search(part):
                hist.append(part)
    return " ; ".join(x for x in kept if x), " ; ".join(hist)


def fold_rows(header: list[str], rows: list[list[str]], widths: list[int], blocks: int = 2) -> tuple[list[str], list[list[str]], list[int]]:
    """Lot G175 : un tableau long et étroit est imprimé en `blocks` blocs côte à côte (lecture de haut en bas, puis bloc
    suivant) ; aucune ligne n'est retirée."""
    per = -(-len(rows) // blocks)
    out = []
    for i in range(per):
        line: list[str] = []
        for b in range(blocks):
            j = b * per + i
            line += rows[j] if j < len(rows) else [""] * len(header)
        out.append(line)
    return header * blocks, out, widths * blocks


def obs_noter(all_obs: list[str], notes: dict[str, int], min_rep: int = 3, min_len: int = 60, long_len: int | None = None):
    """Lot G58 : une observation longue qui revient au moins 3 fois devient « note n » dans le tableau, écrite une seule fois
    sous les tableaux ; le texte n'est ni coupé ni réécrit. Renvoie la fonction qui remplit la cellule.
    Lot G175 : avec `long_len`, une observation d'au moins cette longueur devient aussi une note, même écrite une seule fois
    (une colonne étroite la rendait sur dix lignes)."""
    from collections import Counter
    rep = {o for o, k in Counter(o for o in all_obs if o).items()
           if (k >= min_rep and len(o) >= min_len) or (long_len is not None and len(o) >= long_len)}

    def cell(o: str) -> str:
        if o not in rep:
            return o
        notes.setdefault(o, len(notes) + 1)
        return f"note {notes[o]}"
    return cell


def stand_sources_short(stand_rows: list) -> str:
    """Lot G57 : sources par case regroupées (source la plus fréquente, puis les exceptions) au lieu de la liste case par case."""
    cells = [(r[0].split(" ")[0], lab.strip(), src) for r in stand_rows if r[3]
             for lab, src in re.findall(r"([^,()]+?) \(([^)]+)\)", r[3])]
    if not cells:
        return ""
    from collections import Counter
    main = Counter(src for *_, src in cells).most_common(1)[0][0]
    other = [f"{t} {lab} ({src})" for t, lab, src in cells if src != main]
    return f" ; source indiquée par case : {main}" + (f", sauf {', '.join(other)}" if other else "")


def render_works(d: "Doc", wk: dict, prog_ok: list[dict] | None = None) -> None:
    """Travaux d'après les fiches du SRGS : rappels par fiche, visites à inscrire au programme, contrôles du programme."""
    d.p("Travaux d'après les fiches du SRGS", bold=True)
    if wk["reminders"]:
        d.p("Travaux que la fiche de chaque itinéraire demande de prévoir. Le SRGS n'en fixe pas les dates : elles se choisissent "
            "dans la feuille « Travaux ».")
        rows = []
        for x in sorted(wk["reminders"], key=lambda x: ([int(n) if n.isdigit() else 0 for n in re.split(r"[./]", x["itineraire"])],
                                                        x["via"], x["rule"])):
            what = ([f"cas : {x['condition']}"] if x["condition"] else []) + list(x["travaux"])
            if x["a_preciser"]:
                what.append("travaux à préciser par le rédacteur du document de gestion")
            if x["visites"]:
                what.append("visites diagnostic après chaque coupe et à mi-rotation, à inscrire au programme des travaux")
            if x["reconstitution"]:
                what.append("dans un PSG, les travaux de reconstitution sont obligatoires")
            if x.get("a_prevoir"):                       # lot G186
                what.append(f"reconstitution à prévoir dans un délai de {x['a_prevoir']} ans après la coupe définitive")
            if x["recommandes"]:
                what.append("recommandé : " + ", ".join(x["recommandes"]))
            if x["objectif"]:
                what.append("objectif : " + x["objectif"])
            rows.append([x["itineraire"] + (f" (voir fiche {x['via']})" if x["via"] else ""), ", ".join(x["units"]),
                         " ; ".join(what), f"{x['rule']}, p. {x['page']}"])
        d.table(["Fiche", "Unités", "Travaux demandés par la fiche", "Règle"], rows, [1300, 2300, 4500, 1500])
    vis_in = {(str(r.get("year")), r.get("unit")) for r in (prog_ok or []) if r.get("work")
              and re.search(r"visite|diagnostic|passage", r["work"], re.I)}
    vis_all = bool(wk["visits"]) and all((str(y), x["unit"]) in vis_in for x in wk["visits"]
                                         for y in list(x["after"]) + [m.split("-")[0] for m in x["mid"]])
    if vis_all:                                          # lot G57 : allègement
        d.p("Les visites demandées par les fiches (après chaque coupe et à mi-rotation) sont toutes au programme des travaux "
            "ci-dessus.")
    if wk["visits"] and not vis_all:
        d.p("Visites et passages à inscrire au programme des travaux : après chaque coupe, et à mi-rotation entre deux coupes de "
            "même nature. Les années viennent des coupes saisies, à défaut des passages proposés ci-dessus.")
        d.table(["Unité", "À inscrire", "Après les coupes de", "À mi-rotation", "Années d'après", "Règle"],
                [[x["unit"], x["kind"], ", ".join(map(str, x["after"])) or "—", ", ".join(x["mid"]) or "—", x["basis"],
                  f"{x['rule']}, p. {x['page']}"] for x in wk["visits"]],
                [1000, 1700, 2100, 1900, 1500, 1400])
    for x in wk["renewals"]:
        d.bullet(f"{x['unit']} : {x['cut'].lower()} de {x['cut_year']} suivie de « {x['work']} » en {x['work_year']}, dans le délai de "
                 f"renouvellement ({x['rule']}, p. {x['page']})")
    for unit, msg, rid, page in wk["alerts"]:
        d.bullet(f"{unit} : {msg} ({rid}, p. {page})")
    for unit, why in wk["non_evaluable"]:
        d.bullet(f"{unit} : NON ÉVALUABLE : {why}")


SUP_CODES = {"AC1": "monument historique", "AC2": "site inscrit ou classé", "AC4": "site patrimonial remarquable",
             "AS1": "captage d'eau potable"}


def djma(iso) -> str:
    """Lot G165 : « 2026-12-14T… » écrit 14/12/2026 ; date absente : « ? » ; tout autre texte est rendu tel quel."""
    m = re.match(r"(\d{4})-(\d\d)-(\d\d)", str(iso or ""))
    return f"{m[3]}/{m[2]}/{m[1]}" if m else str(iso or "?")


def render_enjeux(d: "Doc", e: dict, n_cad: int, declared: str | None = None) -> None:
    """Rubrique 3.3 : tableau des zonages du formulaire CNPF, d'après les services publics interrogés. `declared` : réponse
    du rédacteur à la question 3.3-1 (forêt de protection, arrêté de biotope, réglementation des boisements), reprise pour
    ces trois lignes que l'application n'interroge pas (lot G104) ; sans réponse, elles restent « à vérifier »."""
    date = djma(e.get("fetched"))
    zones = e["zones"]
    sup = e["urbanisme"]["servitudes"]
    com = list(e["communes"].values())
    no_risks = bool(e.get("georisques_indisponible"))      # lot G185 : service en panne le jour de l'interrogation

    def zone_txt(*kinds: str) -> str:
        found = [z for z in zones if z["kind"] in kinds]
        return "; ".join(f"{z['name']} ({z['id']}, {len(z['parcels'])}/{n_cad} parcelles)" for z in found) or "aucun recensé"

    def sup_txt(code: str) -> str:
        found = [k for k in sup if k.startswith(code)]
        return "; ".join(f"{k} ({len(sup[k])} parcelle{'s' if len(sup[k]) > 1 else ''})" for k in found) or "aucune servitude publiée"

    nature = f"INPN / DREAL via IGN API Carto, {date}"
    gpu = f"Géoportail de l'urbanisme via IGN API Carto, {date}"
    if declared:
        own = (declared[0].lower() + declared[1:] if len(declared) <= 60 else "voir ci-dessous") + " (déclaré par le rédacteur)"
        decl = [own, "déclaration du rédacteur (fiche de saisie, question 3.3-1)"]
    else:
        decl = ["à vérifier", "—"]
    rows = [
        ["Forêt de protection", *decl],
        ["Site inscrit ou classé", sup_txt("AC2"), gpu],
        ["Périmètre de protection d'un monument historique", sup_txt("AC1"), gpu],
        ["Site patrimonial remarquable", sup_txt("AC4"), gpu],
        ["Réserve naturelle", zone_txt("rnn", "rnc"), nature],
        ["Arrêté de protection de biotope", *decl],
        ["Natura 2000", zone_txt("natura-habitat", "natura-oiseaux"), nature],
        ["Périmètre de protection de captage d'eau", sup_txt("AS1"), gpu],
        ["Plan de prévention des risques naturels",
         "à vérifier (service Géorisques indisponible)" if no_risks else
         "; ".join(f"{c['name']} : {', '.join(c['pprn']) if c['pprn'] else 'aucun PPRN'}" for c in com),
         "—" if no_risks else f"Géorisques (GASPAR), {date}"],
        ["Réglementation des boisements", *decl],
        ["ZNIEFF (type 1 et 2)", zone_txt("znieff1", "znieff2"), nature],
        ["Parc national ou régional", zone_txt("pn", "pnr"), nature],
    ]
    # lot G175 : le tableau ne garde que les zonages qui concernent la forêt (ou à vérifier) ; les autres, tous cités, tiennent
    # en une phrase. Les douze lignes du formulaire restent nommées.
    def negative(r: list[str]) -> bool:
        if r[1].endswith("(déclaré par le rédacteur)"):
            return re.sub(r"[ .]+$", "", r[1][:-len("(déclaré par le rédacteur)")]).strip() in ("aucun", "aucune", "non", "néant")
        if r[0].startswith("Plan de prévention"):
            return not no_risks and not any(c["pprn"] for c in com)
        return r[1] in ("aucun recensé", "aucune servitude publiée")

    def low(lab: str) -> str:
        return lab if lab.startswith(("Natura", "ZNIEFF")) else lab[0].lower() + lab[1:]
    pos = [r for r in rows if not negative(r)]
    neg = [low(r[0]) + (" (d'après le rédacteur)" if "déclaré" in r[1] else "") for r in rows if negative(r)]
    if pos:
        d.p("Zonages réglementaires et d'inventaire sur les parcelles de la forêt :")      # lot G72 : sources en annexe 5
        d.table(["Zonage", "Résultat"], [r[:2] for r in pos], [3600, 6000])
        if neg:
            d.p("Aucun périmètre recensé pour : " + ", ".join(neg) + ".")
    else:
        d.p("La forêt n'est concernée par aucun des zonages du formulaire : " + ", ".join(neg) + ".")
    d.source("zonages : " + " ; ".join(f"{r[0]} : {r[2]}" for r in rows if r[2] != "—")
             + ". L'absence d'un zonage dans une source publique ne prouve pas son absence en droit ; "
             + ("forêt de protection, arrêté de biotope et réglementation des boisements : non interrogés par l'application, "
                "repris de la déclaration du rédacteur." if declared else
                "les lignes « à vérifier » n'ont pas été interrogées par l'application."))
    for z in zones:                                  # lot G175 : l'adresse de la fiche est une source, pas une ligne du PSG
        if z.get("url"):
            d.source(f"{z['label']} « {z['name']} » : fiche {z['url']}")
    urb = e["urbanisme"]
    if urb["documents"]:
        d.p("Urbanisme : " + ", ".join(sorted({x['type'] or '?' for x in urb['documents']})) + " applicable ; zonage des parcelles : "
            + " ; ".join(f"{_zone(k)} sur {len(v)} parcelle{'s' if len(v) > 1 else ''}" for k, v in urb["zonage"].items()) + ".")
        for k, v in urb["prescriptions"].items():
            d.bullet(f"Prescription « {k} » : parcelle{'s' if len(v) > 1 else ''} {', '.join(x.split('-', 1)[1].replace('-', ' ') for x in v)}")
        if not any("boise" in unicodedata.normalize("NFKD", k).encode("ascii", "ignore").decode().lower() for k in urb["prescriptions"]):
            d.p("Aucun espace boisé classé publié sur les parcelles.")
    # lot G175 : le formulaire ne demande que les plans de prévention (ligne du tableau) ; la liste des risques de la commune
    # (radon, séisme…) ne touche pas la gestion forestière : elle va dans les notes pour le rédacteur
    d.meta("Rubrique 3.3 : risques signalés par Géorisques pour les communes (non imprimés dans le PSG) : "
           + ("service indisponible le jour de l'interrogation ; relancer l'étape « Enjeux réglementaires »." if no_risks else
              " ; ".join(f"{c['name']} : {', '.join(c['naturels'] + c['technologiques']) or 'aucun'}" for c in com) + "."))
    d.source(f"IGN API Carto (modules nature et GPU){'' if no_risks else ', Géorisques'} ; interrogés le {date} ; réponses conservées "
             f"(empreinte {e.get('cache_sha256', '?')[:12]}) ; recherche par l'application")


HEIGHT_CLASSES = ("moins de 10 m", "10 à 15 m", "plus de 15 m")   # classes de hauteur totale du formulaire (futaie régulière)


def height_class(h: float) -> str:
    """Classe du formulaire pour une hauteur arrondie au décimètre : < 10 m ; 10 à 15 m (bornes comprises) ; > 15 m."""
    h = round(h, 1)
    return HEIGHT_CLASSES[0] if h < 10 else HEIGHT_CLASSES[1] if h <= 15 else HEIGHT_CLASSES[2]


MONTHS = ("janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre", "décembre")


def date_fr(iso: str) -> str:
    """'2025-03-07' → '7 mars 2025'."""
    y, m, dd = iso[:10].split("-")
    return f"{int(dd)}{'er' if dd == '01' else ''} {MONTHS[int(m) - 1]} {y}"


def render_heights(d: "Doc", heights: dict, units: list[dict]) -> dict:
    """Tableau des hauteurs LiDAR par unité (hauteurs_lidar.py) ; renvoie le résumé du manifeste."""
    meas = {r["unite"]: r for r in heights.get("unites", [])}
    src = heights.get("source", {})
    tiles = src.get("dalles") or []
    days = sorted({(t.get(k) or "")[:10] for t in tiles for k in ("debut_acquisition", "fin_acquisition")} - {""})
    when = (("vol du " + date_fr(days[0]) if len(days) == 1 else f"vols du {date_fr(days[0])} au {date_fr(days[-1])}")
            if days else "date de vol non fournie")
    procs = sorted({t.get("classement") or "" for t in tiles} - {""})
    d.p("Hauteurs des peuplements mesurées par LiDAR, par unité de gestion :")
    with d.aside():
        d.heading(2, "Hauteurs LiDAR (rubrique 4.4)")
        d.p("La hauteur dominante approchée est la moyenne, sur les carrés de 10 m pris dans l'unité, de la hauteur la plus "
            "grande du carré (un arbre par are) ; la médiane est donnée en information. La classe de hauteur totale du formulaire "
            "est lue sur la hauteur dominante approchée ; elle ne vaut que pour les unités classées en futaie régulière.")
    rows, counts, missing = [], {c: 0 for c in HEIGHT_CLASSES}, []
    for u in units:
        r = meas.get(u["code"])
        base = [u["code"], u.get("stand_type_label") or "", fr(u["area_declared_ha"], 2)]
        if r is None or r.get("status") != "COMPUTED":
            why = "contour absent" if r is None else (r.get("motif") or "donnée absente")
            missing.append(u["code"])
            rows.append(base + ["", f"non mesurée ({why})", "", "", ""])
            continue
        hd = r.get("hdom_lidar")
        cls = height_class(hd) if hd is not None else ""
        if cls:
            counts[cls] += 1
        rows.append(base + [fr(r["surface_ha"], 2),
                            fr(hd, 1) if hd is not None else f"non calculable ({r.get('hdom_motif') or 'donnée absente'})",
                            str(r.get("carres_10m", "")), fr(r["mediane"], 1), cls])
    hrows = [[r[0], r[4], r[7]] for r in rows]                                      # lot G91 : type et surface sont en 4.3
    if len(hrows) > 12:                                                             # lot G175 : deux blocs côte à côte
        hh, hr, hw = fold_rows(["Unité", "Hauteur dominante (m)", "Classe de hauteur"], hrows, [1100, 1700, 2000])
        d.table(hh, hr, hw, num_cols={1, 4})
    else:
        d.table(["Unité", "Hauteur dominante (m)", "Classe de hauteur (formulaire)"], hrows, [2400, 3300, 3900], num_cols={1})
    with d.aside():
        d.table(["Unité", "Surface PSG (ha)", "Surface mesurée (ha)", "Hauteur dominante approchée (m)", "Carrés de 10 m",
                 "Médiane (m)"], [[r[0], r[2], r[3], r[4], r[5], r[6]] for r in rows], [1100, 1300, 1400, 1900, 1300, 1300],
                num_cols={1, 2, 3, 4, 5})
    extra = sorted(set(meas) - {u["code"] for u in units})
    if extra:
        d.p("Contours mesurés sans unité correspondante dans la reconstruction : " + ", ".join(extra) + ".", bold=True,
            color="9C5700")
    with d.aside():
        for res in heights.get("reserves", []):
            d.p("Réserve : " + res, italic=True)
    d.source(f"IGN, LiDAR HD, modèle numérique de hauteur 0,5 m ({when}"
             + (f", classement {', '.join(procs)}" if procs else "") + f") ; contours {src.get('unites', '?')} "
             f"(sha256 {(src.get('sha256_unites') or '')[:12]}) ; calcul tooling/psg/hauteurs_lidar.py")
    return {"measured": len(units) - len(missing), "missing": missing, "extra": extra, "classes": counts, "when": when}


def render_nomenclature(d: "Doc", nom: dict, units: list[dict], itins: dict | None, heights: dict | None, fps: list[str],
                        answers_source: str) -> dict:
    """Rubrique 4.4 : répartition dans la nomenclature du formulaire (lot G14) ; refuse un classement non conforme."""
    import nomenclature as nm
    errs = nm.check(nom, units, itins or {})
    if errs:
        raise SystemExit("classement dans la nomenclature du formulaire refusé :\n- " + "\n- ".join(errs))
    entries = nm.classify(nom, units, heights, height_class)
    val = nom.get("validation")
    d.p("Répartition dans la nomenclature du formulaire (tableau de la page 10)", bold=True)
    if val:
        d.p(f"Classement validé par {val['by']} le {date_fr(val['at'])}.")
        d.meta(f"Rubrique 4.4 : validation du classement dans la nomenclature : {val['ref']}.", italic=True)   # lot G175
    elif "proposition de l'application" in (nom.get("read_mode") or ""):
        d.meta("Classement proposé par l'application, à valider : la ligne de chaque unité suit la classe SRGS du peuplement "
            "actuel déclarée dans la feuille « Itinéraires », les essences relevées (feuillues ou résineuses) et le traitement "
            "de la fiche choisie ; la classe de hauteur de la futaie régulière est lue sur le LiDAR ci-dessus.", bold=True,
            color="9C5700")
    else:
        d.meta("Proposition de classement de l'assistant (lecture IA, non vérifiée), à valider par le rédacteur. La ligne de chaque "
            "unité doit rester cohérente avec la classe SRGS du peuplement actuel déclarée dans la feuille « Itinéraires » ; la "
            "classe de hauteur de la futaie régulière est lue sur la hauteur dominante approchée LiDAR ci-dessus, elle n'est pas "
            "choisie.", bold=True, color="9C5700")
    order = {k: i for i, (k, _, _) in enumerate(nm.ROWS)}
    sub_order = {s: i for i, s in enumerate(["exploitable", "non exploitable", "taillis exploitable", "taillis non exploitable"]
                                            + [h + " de hauteur totale" for h in HEIGHT_CLASSES])}
    grid: dict = defaultdict(float)
    for u, e in zip(units, entries):
        grid[((e["row"], e["sub"] or ("classe de hauteur non évaluable" if e["motif"] else "")), u["fp"])] += u["area_declared_ha"]
    keys = sorted({k for k, _ in grid}, key=lambda k: (order[k[0]], sub_order.get(k[1], 99), k[1]))
    rows = [[nm.ROW[r][0] + (f", {sb}" if sb else "")] + [fr(grid[((r, sb), fp)], 2) if grid.get(((r, sb), fp)) else "" for fp in fps]
            + [fr(sum(grid.get(((r, sb), fp), 0) for fp in fps), 2)] for r, sb in keys]
    tot = [sum(v for (k, fp), v in grid.items() if fp == f) for f in fps]
    w_type = 2600
    w_col = max(450, (9600 - w_type - 800) // max(1, len(fps)))
    d.table(["Type (formulaire) \\ parcelle"] + fps + ["Total"], rows, [w_type] + [w_col] * len(fps) + [800],
            total=["Total"] + [fr(x, 2) for x in tot] + [fr(sum(tot), 2)], num_cols=set(range(1, len(fps) + 2)))
    used = {r for r, _ in keys}
    empty = ", ".join(lab for k, lab, _ in nm.ROWS if k not in used)
    with d.aside():
      d.heading(2, "Classement dans la nomenclature du formulaire (rubrique 4.4)")
      d.p(f"Même total que le tableau des types ({fr(sum(tot), 2)} ha). Les autres lignes du formulaire, dont celles "
          "de la typologie des peuplements à chênes prépondérants (non utilisée ici), restent sans surface.")
      d.table(["Unité", "Type", "Classe SRGS (fiche)", "Ligne du formulaire", "Sources du classement"],
            [[u["code"], u.get("stand_type_label") or "", ((itins or {}).get(u["code"]) or {}).get("classe", ""),
              e["label"] + (f", {e['sub']}" if e["sub"] else "") + (f" ({e['motif']})" if e["motif"] else ""),
              " ; ".join(e["sources"]) + (f" ; {e['note']}" if e["note"] else "")] for u, e in zip(units, entries)],
            [950, 1900, 1000, 2600, 3150])
    d.source(f"formulaire de PSG du CNPF 2026, tableau de la page 10-1 ({nm.FORM['file']}, sha256 {nm.FORM['sha256'][:12]}) ; "
             f"classe SRGS du peuplement actuel : feuille « Itinéraires » ({answers_source}) ; classes de hauteur : LiDAR "
             f"ci-dessus ; classement : {nom.get('_file', 'fichier de classement')}"
             + (f" (sha256 {nom['_sha256'][:12]}, {nom.get('read_mode')}, {nom.get('written_at', '?')})" if nom.get("_sha256")
                else f" ({nom.get('read_mode')})"))
    return {"validated": bool(val), "validation": val or {}, "units": len(entries),
            "rows": {nm.ROW[r][0] + (f", {sb}" if sb else ""): round(sum(grid.get(((r, sb), fp), 0) for fp in fps), 4)
                     for r, sb in keys},
            "not_evaluable": [e["code"] for e in entries if e["motif"]], "total_ha": round(sum(tot), 4)}


def dep_name(codes: str) -> str:
    """« 71 » → « Saône-et-Loire (71) » d'après le code officiel géographique de l'Insee (lot G72) ; code seul sinon."""
    p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "data", "corpus", "fr-cog-2026", "v_departement_2026.csv")
    try:
        names = {r["DEP"]: r["LIBELLE"] for r in csv.DictReader(open(p, encoding="utf-8"))}
    except OSError:
        return codes
    return ", ".join(f"{names[c]} ({c})" if c in names else c for c in (x.strip() for x in str(codes).split(",")))


def _years(ys: list[int]) -> str:
    ys = sorted(set(ys))
    return "en " + (", ".join(map(str, ys[:-1])) + " et " + str(ys[-1]) if len(ys) > 1 else str(ys[0]))


def year_span(ys: list[int]) -> str:
    """Lot G84 : années en périodes : [2029, 2030, 2031, 2045] → « 2029-2031, 2045 »."""
    ys = sorted(set(ys))
    out, i = [], 0
    while i < len(ys):
        j = i
        while j + 1 < len(ys) and ys[j + 1] == ys[j] + 1:
            j += 1
        out.append(str(ys[i]) if i == j else f"{ys[i]}-{ys[j]}")
        i = j + 1
    return ", ".join(out)


def once_srgs(text: str) -> str:
    """Lot G86 (Loumaye, 14/12 : « le SRGS est stipulé tout le temps ») : dans un paragraphe, après la première mention,
    « le SRGS » devient « il »."""
    i = text.find("SRGS")
    if i < 0:
        return text
    j = i + 4
    return text[:j] + re.sub(r"\b([Ll])e SRGS\b", lambda m: "Il" if m.group(1) == "L" else "il", text[j:])


def compact_region(paras: list[str]) -> list[str]:
    """Lot G89 (Loumaye, 14/12 : 2.1 trop longue comparée à son PSG des Combes) : la commune, la GRECO, la SER et la
    région IFN en une phrase ; les renvois de pages du SRGS restent dans les sources. Si une phrase n'a pas la forme
    attendue, les paragraphes sont rendus tels quels."""
    out, where, ser, ifn, greco = [], None, None, None, None
    for p in paras:
        m = re.match(r"(La forêt est située sur (?:la commune|les communes) de .+?)\. D'après la liste des communes .+? "
                     r"de la grande région écologique \(GRECO\) (.+)\.$", p)
        if m:
            where, greco = m.group(1), m.group(2)
            continue
        m = re.match(r"La forêt se trouve dans la (sylvoécorégion [^()]+? de l'IGN)\.$", p)
        if m:
            ser = m.group(1)
            continue
        m = re.match(r"Sa (région forestière nationale) \(IFN\) est (« [^»]+ »)(\s*\(.*\))?\.$", p)
        if m:                                    # la parenthèse (lecture IA de la carte) partira dans les sources
            ifn = f"dans la {m.group(1)} {m.group(2)}" + (m.group(3) or "")
            continue
        p = re.sub(r"\s*\((?:§ [^()]*?, )?pages? \d+(?: et \d+)?\)", "", p)
        out.append(p.replace("Le SRGS présente", "Le schéma régional de gestion sylvicole (SRGS) présente", 1))
    if not where:
        return paras
    parts = [x for x in (ser and "dans la " + ser, ifn, greco and "dans la grande région écologique " + greco) if x]
    head = where + (", " + ", ".join(parts[:-1]) + (" et " if len(parts) > 1 else "") + parts[-1] if parts else "") + "."
    return [head] + out


def no_srgs(text: str) -> str:
    """Lot G86 : partie V : le SRGS est nommé une fois en tête ; ensuite « fiche 1.3 » suffit."""
    t = re.sub(r"\b(fiches?) ((?:[\d.]+)(?:(?:, | et | ou )[\d.]+)*) du SRGS", r"\1 \2", text)
    return t.replace("les fiches du SRGS", "les fiches").replace("des fiches du SRGS", "des fiches")


def _zone(k: str) -> str:
    """Lot G86 : « A (A) » → « zone A » ; « Nf (naturelle forestière) » reste tel quel."""
    m = re.fullmatch(r"\s*(.+?)\s*\((.+)\)\s*", k)
    return ("zone " + m.group(1)) if m and m.group(1) == m.group(2) else ("zone " + k)


def _and(xs: list[str]) -> str:
    return ", ".join(xs[:-1]) + " et " + xs[-1] if len(xs) > 1 else (xs[0] if xs else "")


def render_culture(d: "Doc", units: list[dict], itins: dict, prog_ok: list[dict], wishes: dict | None = None,
                   sylv_rules: dict | None = None, argued: bool | str = False) -> None:
    """Lot G72 : « Règles de culture » par type de peuplement, comme le PSG des Combes (II.4.b) : traitement de la fiche
    choisie puis coupes et travaux du programme saisi, en phrases. Rien n'est ajouté au programme ni aux fiches."""
    import propositions as pr
    by_type: dict = defaultdict(list)
    for u in units:
        if u.get("stand_type_code"):
            by_type[(u["stand_type_code"], u.get("stand_type_label") or "")].append(u)
    wishes = wishes or {}
    if not by_type or not (prog_ok or any((w.get("aims") or "").strip() for w in wishes.values())):
        return
    if not argued:
        d.p("Règles de culture par type de peuplement", style="Heading3")
    rot_lines, dia_lines = [], []
    for (code, label), us in sorted(by_type.items(), key=lambda kv: (int(kv[0][0][1:]) if re.fullmatch(r"T\d+", kv[0][0]) else 999, kv[0][0])):
        codes = {u["code"] for u in us}
        rows = [r for r in prog_ok if r["unit"] in codes]
        num = code[1:] if re.fullmatch(r"T\d+", code) else code
        area = sum(u["area_declared_ha"] for u in us)
        fps = sorted({str(u.get("fp") or "") for u in us} - {""}, key=lambda x: (len(x), x))
        if not argued:
            d.p(f"Type {num} : {label} ({fr(area, 2)} ha" + (f", parcelle{'s' if len(fps) > 1 else ''} {_and(fps)}" if fps else "") + ")",
                bold=True)
        its = sorted({(itins.get(c) or {}).get("itineraire", "").strip() for c in codes} - {""})
        # lot G85 : le traitement et ses raisons sont rédigés en 5.1 (argumentaire), pas répétés ici
        ws = [wishes.get(c) or {} for c in sorted(codes)]
        aims = list(dict.fromkeys(x.strip().rstrip(".").strip() for w in ws
                                  for x in re.split(r"[;\n]", w.get("aims") or "") if x.strip()))
        if aims and not argued:                                       # buts écrits par le gestionnaire (feuille Souhaits)
            d.p("Les interventions viseront à :")
            for x in aims:
                d.bullet(x[0].lower() + x[1:] if x[:2] != x[:2].upper() else x)
        head = f"Type {num} ({label})" if label else f"Type {num}"
        rot = sorted({(w.get("rotation") or "").strip() for w in ws} - {""})
        if rot:
            rot_lines.append(f"{head} : " + " ou ".join(r + ("" if "an" in r else " ans") for r in rot) + ".")
        elif sylv_rules and its:
            import regions as rg
            rules = pr.validated(sylv_rules)
            got = set()
            for c in codes:
                it = (itins.get(c) or {}).get("itineraire", "").strip()
                if it:
                    _, rr, _, _ = pr.timing_for(sylv_rules, rules, it, (itins.get(c) or {}).get("groupe", "").strip())
                    if rr:
                        got.add((rr[0], rr[1], it))
            if got:
                rot_lines.append(f"{head} : " + " ; ".join(f"de {a} à {b} ans (fiche {rg.fiche(it)} du SRGS)" for a, b, it in sorted(got)) + ".")
        dia = sorted({(w.get("diameters") or "").strip().rstrip(".") for w in ws} - {""})
        if dia:                                       # lot G184 : « 65 » seul s'écrit « 65 cm »
            dia_lines.append(f"{head} : " + " ; ".join(x + " cm" if re.fullmatch(r"\d+(?:[.,]\d+)?", x) else x for x in dia) + ".")
        if argued:                                    # lot G86 : coupes et raisons dans l'argumentaire 5.1, détail en 5.2
            continue
        if not rows:
            d.p("Aucune coupe ni aucun travail prévu sur la période.")
            continue
        cuts: dict = defaultdict(list)
        works: dict = defaultdict(list)
        for r in rows:
            if r.get("cut"):
                cuts[(r["cut"].strip(), (r.get("rate") or "").strip())].append(r["year"])
            if r.get("work"):
                works[r["work"].strip()].append(r["year"])
        lines = [(min(ys), f"{nat[0].lower() + nat[1:]} {_years(ys)}" + (f" (prélèvement de {rate} au plus)" if rate else ""))
                 for (nat, rate), ys in cuts.items()]
        if lines:
            d.p("Coupes prévues :")
            for _, t in sorted(lines):
                d.bullet(t[0].upper() + t[1:] + ".")
        if works:                                     # lot G84 : le détail est dans le tableau 5.2, pas répété ici
            yrs = [y for ys in works.values() for y in ys]
            d.p(f"Travaux prévus : {len(works)} nature{'s' if len(works) > 1 else ''} de travaux "
                + (f"en {min(yrs)} " if min(yrs) == max(yrs) else f"de {min(yrs)} à {max(yrs)} ") +
                "(détail au tableau des coupes et travaux, 5.2).")
    if dia_lines:                                                      # lot G72 : comme le PSG des Combes (II.5)
        d.p("Diamètres d'exploitation", style="Heading3")
        for t in dia_lines:
            d.bullet(t)
    else:
        with d.aside():
            d.p("Diamètres d'exploitation : aucun n'est donné. Pour un paragraphe sur ce sujet, remplir la "
                "case « Diamètre d'exploitation visé » de chaque unité (écran Rubriques, liste « À vous », carte « Vos "
                "souhaits, unité par unité »).")
    if isinstance(argued, str):                    # lot G94 : rotation déjà dite dans l'argumentaire de 5.1 : pas répétée
        rot_lines = [t for t in rot_lines if not all(m in argued for m in re.findall(r"de \d+ à \d+ ans", t))
                     or not re.findall(r"de \d+ à \d+ ans", t)]
    if rot_lines:
        d.p("Rotation", style="Heading3")
        for t in rot_lines:
            d.bullet(t)
    d.source("programme des coupes et travaux et feuille « Itinéraires » de la fiche de saisie, regroupés par type de "
             "peuplement par l'application")


STAND_FIELDS = [("species", "essences principales"), ("companion", "accompagnement"), ("structure", "structure"),
                ("age", "âge ou stade"), ("quality", "qualité"), ("vigour", "vigueur"), ("health", "état sanitaire"),
                ("regen", "régénération"), ("understorey", "sous-étage"), ("obs", "observations")]
STAND_LABEL = dict(STAND_FIELDS)
ADVERBES = {"très", "assez", "plutôt", "bien", "peu", "moyennement", "globalement", "plus", "moins", "trop"}


def stand_prose(parts: dict[str, str], plots: list[tuple[str, dict]], cat_labels: dict[str, str]) -> str:
    """Lot G97 (Loumaye, 14/12 : « ressembler au PSG des Combes ») : la description d'un type en phrases, à partir des
    cases de la feuille « Peuplements » telles qu'écrites et des chiffres des placettes de ses unités. Rien n'est ajouté :
    seules les étiquettes deviennent des phrases."""
    low = lambda t: t[:1].lower() + t[1:] if t[1:2].islower() or len(t) < 2 else t   # noqa: E731
    det = re.compile(r"(quelques?|des|de|du|d'|peu|beaucoup|nombreu\w*|aucune?|pas|une?|la|le|les|l'|plusieurs|certaine?s?)\b",
                     re.I)                           # « état sanitaire : quelques tiges… » mais « état sanitaire moyen »

    def lv(lab: str, v: str) -> str:
        """Lot G183 : « qualité moyenne », « vigueur très bonne » en une expression ; tout autre texte (« bonne conformité,
        bonne rectitude », « mortalité de certaines tiges ») après deux-points, au lieu de « Qualité bonne conformité »."""
        w = v.split()
        court = (len(w) == 1 or (len(w) == 2 and w[0].lower() in ADVERBES)) and re.fullmatch(r"[^\W\d_ -]+(?: [^\W\d_-]+)?", v)
        return f"{lab} {low(v)}" if court and not det.match(v) else f"{lab} : {low(v)}"

    de = lambda t: ("d'" if re.match(r"[aàâeéèêiîoôuûhœ]", t, re.I) and not re.match(r"h[êe]tre|houx|haut", t, re.I)   # noqa: E731
                    else "de ") + t
    out = []
    if parts.get("species"):
        out.append(f"Peuplement composé {de(low(parts['species']))}"
                   + (f", accompagné de {low(parts['companion'])}" if parts.get("companion") else "") + ".")
    elif parts.get("companion"):
        out.append(f"Essences d'accompagnement : {low(parts['companion'])}.")
    sa = [f"structure : {low(parts['structure'])}" if parts.get("structure") else "",
          f"âge ou stade : {low(parts['age'])}" if parts.get("age") else ""]
    if any(sa):
        t = " ; ".join(x for x in sa if x)
        out.append(t[:1].upper() + t[1:] + ".")
    q = [lv(lab, parts[k]) for k, lab in (("quality", "qualité"), ("vigour", "vigueur"), ("health", "état sanitaire"))
         if parts.get(k)]
    if q:
        t = (" ; " if any(" : " in x or "," in x for x in q) else ", ").join(q)
        out.append(t[:1].upper() + t[1:] + ".")
    if parts.get("regen"):
        out.append(lv("Régénération", parts["regen"]) + ".")
    if parts.get("understorey"):
        out.append(f"Sous-étage : {low(parts['understorey'])}.")
    for unit, x in plots:
        parts_g: dict[str, float] = defaultdict(float)      # lot G183 : « Doulgas » et « Douglas » : une seule part, bon nom
        for sp, v in x.get("composition_g", {}).items():
            parts_g[species_name(sp)] += v
        comp = [f"{sp.lower()} {fr(100 * v, 0)} %" for sp, v in sorted(parts_g.items(), key=lambda kv: (-kv[1], kv[0]))
                if v >= 0.05]
        cats = [f"{cat_labels.get(c, c)} {fr(100 * v, 0)} %" for c, v in sorted(x.get("categories_g", {}).items(),
                                                                               key=lambda kv: -kv[1]) if v > 0]
        if comp or cats:
            out.append((f"Placettes de {unit} : " if len(plots) > 1 else "Aux placettes, ")
                       + ("la surface terrière se partage en " + ", ".join(comp) if comp else "")
                       + (" ; par grosseur : " if comp and cats else "par grosseur : " if cats else "") + ", ".join(cats)
                       + (f" ; diamètre moyen quadratique des tiges de 10 cm et plus : {fr(x['dg_cm'], 0)} cm"   # lot G182
                          if x.get("dg_cm") else "") + ".")
    if parts.get("obs"):
        out.append(parts["obs"][:1].upper() + parts["obs"][1:] + ".")
    return re.sub(r"(\d)(tiges?/ha)", r"\1 \2", " ".join(out))     # lot G183 : « 560tiges/ha » → « 560 tiges/ha »


def sans_point(t: str) -> str:
    """Lot G165 : une case qui finit par un point ne donne pas deux points de suite (« … » et « ... » sont gardés)."""
    t = t.strip()
    return t[:-1] if t.endswith(".") and not t.endswith("..") else t


def describe_stands(stands: dict[str, dict[str, str]] | None, types: dict) -> list[list[str]]:
    """Lignes [type, strate, description, sources] des types décrits dans la feuille « Peuplements », dans l'ordre des
    codes ; un type sans aucune case de description remplie n'est pas imprimé. Rien n'est interprété ni complété."""
    labels = {c: lab for (c, lab) in types}
    out = []
    for code in sorted(stands or {}, key=lambda c: (int(c[1:]) if re.fullmatch(r"T\d+", c) else 999, c)):
        r = stands[code]
        parts = [f"{lab} : {sans_point(r[k])}" for k, lab in STAND_FIELDS if (r.get(k) or "").strip()]
        if not parts:
            continue
        src = []
        for item in (r.get("sources") or "").split(";"):
            k, _, v = item.partition(":")
            if k.strip() in STAND_LABEL and v.strip():
                src.append(f"{STAND_LABEL[k.strip()]} ({v.strip()})")
        out.append([f"{code} {labels.get(code, r.get('label') or '')}".strip(), r.get("stratum") or "non inventorié",
                    " ; ".join(parts) + ".", ", ".join(src)])
    return out


def equipment_plan(items: list, units: dict | None, width: int = 900, height: int = 700) -> bytes | None:
    """Lot G115 : plan des équipements en Lambert-93 (mise à l'échelle seule, nord en haut) : contours des unités, équipements
    numérotés comme dans le tableau, flèche du nord et échelle graphique. None sans contours ou sans moteur de rendu."""
    from xml.sax.saxutils import escape
    if not items or not units:
        return None
    polys = []
    for ft in units.get("features") or []:
        g, code = ft.get("geometry") or {}, str((ft.get("properties") or {}).get("unite") or "")
        parts = [g["coordinates"]] if g.get("type") == "Polygon" else g.get("coordinates") or [] if g.get("type") == "MultiPolygon" else []
        polys += [(code, p) for p in parts]
    pts = [(x, y) for _, p in polys for r in p for x, y, *_ in r] + [tuple(q) for it in items for q in it["l93"]]
    if not pts or not all(1e5 < x < 1.3e6 and 6e6 < y < 7.2e6 for x, y in pts):
        return None
    x0, x1 = min(p[0] for p in pts), max(p[0] for p in pts)
    y0, y1 = min(p[1] for p in pts), max(p[1] for p in pts)
    m, band = 40, 30 + 22 * ((len(items) + 1) // 2)
    k = min((width - 2 * m) / max(x1 - x0, 1), (height - 2 * m) / max(y1 - y0, 1))
    ox, oy = m + ((width - 2 * m) - (x1 - x0) * k) / 2, m + ((height - 2 * m) - (y1 - y0) * k) / 2
    xy = lambda p: (ox + (p[0] - x0) * k, oy + (y1 - p[1]) * k)  # noqa: E731
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" width="{width}" height="{height + band}" viewBox="0 0 {width} {height + band}">',
           f'<rect width="{width}" height="{height + band}" fill="#ffffff"/>']
    for code, p in polys:
        d_ = " ".join("M " + " L ".join("%.1f,%.1f" % xy(q) for q in r) + " Z" for r in p)
        out.append(f'<path d="{d_}" fill="#cfe5c8" stroke="#2f6b3c" stroke-width="1.5" fill-rule="evenodd"/>')
    for code, p in polys:
        r = [xy(q) for q in p[0]]
        cx, cy = sum(a for a, _ in r) / len(r), sum(b for _, b in r) / len(r)
        out.append(f'<text x="{cx:.1f}" y="{cy:.1f}" font-family="Arial" font-size="14" font-weight="bold" fill="#1d4a2a" '
                   f'text-anchor="middle">{escape(code)}</text>')
    for n, it in enumerate(items, 1):
        q = [xy(p) for p in it["l93"]]
        if it["geom"] == "line":
            out.append('<polyline points="' + " ".join("%.1f,%.1f" % a for a in q) + '" fill="none" stroke="#d9480f" stroke-width="4" '
                       'stroke-dasharray="10 6"/>')
            lx, ly = q[len(q) // 2]
        else:
            lx, ly = q[0]
            out.append(f'<circle cx="{lx:.1f}" cy="{ly:.1f}" r="7" fill="#d9480f" stroke="#ffffff" stroke-width="2"/>')
        common = f'x="{lx + 10:.1f}" y="{ly - 8:.1f}" font-family="Arial" font-size="15" font-weight="bold"'
        out.append(f'<text {common} fill="#ffffff" stroke="#ffffff" stroke-width="4">{n}</text><text {common} fill="#000000">{n}</text>')
    import cartes
    L = cartes.nice_length((width / 4) / k)
    out.append(f'<rect x="{m}" y="{height - 26}" width="{L * k:.1f}" height="6" fill="#000000"/>'
               f'<text x="{m}" y="{height - 32}" font-family="Arial" font-size="12">{fr(L, 0)} m</text>'
               f'<path d="M {width - 40} {m + 30} L {width - 30} {m} L {width - 20} {m + 30} L {width - 30} {m + 22} Z" fill="#000000"/>'
               f'<text x="{width - 30}" y="{m + 46}" font-family="Arial" font-size="12" text-anchor="middle">N</text>'
               f'<rect x="0" y="{height}" width="{width}" height="{band}" fill="#ffffff" stroke="#dddddd"/>'
               f'<text x="12" y="{height + 19}" font-family="Arial" font-size="13" font-weight="bold">Équipements</text>')
    rows = (len(items) + 1) // 2
    for n, it in enumerate(items, 1):
        x, y = 12 + ((n - 1) // rows) * (width // 2), height + 38 + ((n - 1) % rows) * 22
        out.append(f'<text x="{x}" y="{y}" font-family="Arial" font-size="12">{n}. {escape(it["type"])}'
                   f'{" : " + escape(it["note"]) if it.get("note") else ""}</text>')
    out.append("</svg>")
    try:
        import pymupdf
    except ImportError:
        return None
    doc = pymupdf.open("svg", "\n".join(out).encode("utf-8"))
    pdf = pymupdf.open("pdf", doc.convert_to_pdf())
    return pdf[0].get_pixmap(matrix=pymupdf.Matrix(2, 2)).tobytes("png")


def equipment_table(d: "Doc", items: list | None, on_plan: bool = False) -> None:
    """Lot G112 : équipements dessinés par le rédacteur sur la carte de l'application, listés en annexe 3 (longueur des tracés
    calculée en Lambert-93) ; ils ne figurent pas sur les plans ci-dessus."""
    if not items:
        return
    rows = []
    for it in items:
        pts = it["l93"]
        if it["geom"] == "line":
            m = sum(math.hypot(b[0] - a[0], b[1] - a[1]) for a, b in zip(pts, pts[1:]))
            where = f"tracé d'environ {fr(m, 0)} m"
        else:
            where = f"point X {fr(pts[0][0], 0)}, Y {fr(pts[0][1], 0)}"
        rows.append([f"{len(rows) + 1}. {it['type']}", it.get("note") or "", it.get("unit") or "", where])
    d.p("Équipements relevés par le rédacteur sur la carte de l'application (coordonnées Lambert-93), numérotés comme sur le plan "
        "des équipements ci-dessus :" if on_plan else "Équipements relevés par le rédacteur sur la carte de l'application "
        "(coordonnées Lambert-93) ; ils ne sont pas reportés sur les plans ci-dessus :")
    d.table(["Équipement", "Précision", "Unité", "Emplacement"], rows, [2200, 3200, 1100, 2900])


def build(recon: dict, inv: dict, decisions: list[dict], answers: dict[str, str] | None = None,
          answers_source: str = "fiche de saisie", programme: list[dict[str, str]] | None = None,
          relief: dict | None = None, geologie: dict | None = None, climat: dict | None = None,
          cartes: dict | None = None, stations: dict[str, dict[str, str]] | None = None,
          station_guide: dict | None = None, enjeux: dict | None = None, sylv_rules: dict | None = None,
          itineraries: dict[str, dict[str, str]] | None = None,
          heights: dict | None = None, flora: list[dict[str, str]] | None = None,
          soil: list[dict[str, str]] | None = None, guide_check: dict | None = None,
          classement: dict | None = None, stands: dict[str, dict[str, str]] | None = None,
          woody_names: list[str] | None = None, redaction: dict[str, dict[str, str]] | None = None,
          region: dict | None = None, auto_props: bool = True, today=None, autocorrect: bool = False,
          placettes: dict | None = None, acces: dict | None = None, wishes: dict | None = None,
          wish_lines: list | None = None, indicator_groups: dict | None = None, equipements: list | None = None, station_walk: dict | None = None,
          equip_units: dict | None = None) -> tuple[Doc, dict]:
    """Rédige le brouillon. `answers` : réponses de la fiche de saisie, par clé de question (« 3.4-2 »…) ; `flora`, `soil` :
    observations de terrain (feuilles « Flore » et « Sol ») ; `guide_check` : feuille « Vérification guide » ; `classement` :
    classement des unités dans la nomenclature du formulaire (lot G14) ; `stands` : feuille « Peuplements » (lot G17),
    description de chaque type de peuplement, imprimée telle qu'écrite en 4.3 ; `woody_names` : noms français des ligneux de la
    liste de référence (lecture IA), pour reconnaître les essences dans les contrôles de cohérence (lot G23)."""
    d = Doc(regroup=True)
    import auto_texte as at                    # lot G51 : propositions de texte tirées des données
    import redaction as rd                     # lot G49 : rédaction des réponses (automatique, manuel ou corrigé)
    redaction = redaction or {}
    prop = recon["property"]
    import regions as rg                       # lot G185 : hors Bourgogne-Franche-Comté, aucune règle de Bourgogne
    dep_codes = prop.get("department_code", "")
    sylv_rules = rg.effective_rules(sylv_rules, dep_codes)
    itineraries = rg.effective_itineraries(itineraries, dep_codes)
    rules_missing = bool(sylv_rules) and sylv_rules.get("covered") is False
    answers = {k: v.strip() for k, v in (answers or {}).items() if v and v.strip()}
    questions: dict[str, tuple[str, str]] = {}   # clé → (rubrique, question)
    data_in: set[str] = set()                    # rubriques recevant des données de l'application
    asked: dict[str, list[int]] = defaultdict(lambda: [0, 0])   # rubrique → [répondues, manquantes]
    start, end = prop["psg_start"][:4], prop["psg_end"][:4]
    cad = recon["cadastral"]
    units = recon["units"]
    for u in units:                              # lot G86 : libellés des types avec une majuscule, partout pareil
        if u.get("stand_type_label"):
            u["stand_type_label"] = u["stand_type_label"][:1].upper() + u["stand_type_label"][1:]
    unit_order = {u["code"]: i for i, u in enumerate(units)}
    group_key = lambda c: (unit_order.get(c.split(" ou ")[0], 999), c)  # noqa: E731  (« 1-T3 ou 2-T3 » après 1-T3)
    uncertain_note = lambda rows, what: (  # noqa: E731
        f"{what} : unité exacte non retrouvée par le rédacteur pour "
        + ", ".join(f"« {g} »" for g in sorted({r['unit'] for r in rows if r.get('units_possible')}, key=group_key))
        + " ; le relevé est rattaché à ces unités possibles et n'est compté pour aucune d'elles.")
    communes = sorted({c["commune_name"] for c in cad})
    area = prop["area_psg_declared_ha"]
    owner = recon["owner"][0]["display_name"] if recon.get("owner") else None
    owner = owner or owner_from_answer((answers or {}).get("1.1-1"))     # lot G84 : nom repris de la réponse 1.1, sans téléphone
    src = prop.get("declared_area_source") or "reconstruction foncière"
    inv_src = (f"inventaire, run {inv['run']['run_id'][:8]} ({inv['run']['engine_version']}), politique de couverture stricte"
               if inv else "")

    def h(rid: str, page_break: bool = False) -> None:
        lvl, title = next((l, t) for i, l, t in RUBRICS if i == rid)
        d.heading(lvl, title, page_break=page_break)

    modes: set[str] = set()

    cited: list[str] = []                        # lot G72 : renvois retirés du texte, gardés dans l'annexe des sources

    def unref(t: str) -> str:
        """Le texte du PSG se lit sans renvois entre parenthèses (« (PSG 2026-2045, p. 6) », « (propriétaire, 10/12) »,
        « (rubrique 3.3) ») : ils vont dans l'annexe des sources de la rubrique."""
        pat = re.compile(r"\s*\((?:[^()]*\bp\.\s?\d+[^()]*|(?:précision du |indication du )?propriétaire(?:,| le)[^()]*|rubriques? [\d., et]+)\)")
        for m in pat.finditer(t):
            ref = m.group(0).strip()[1:-1]
            if ref not in cited:
                cited.append(ref)
        t = pat.sub("", t)
        t = re.sub(r"\s+([.,])", r"\1", t)
        t = re.sub(r"\s*;\s*\.", ".", t)
        return re.sub(r"(\S)\s*([;:])(\s)", r"\1 \2\3", re.sub(r"  +", " ", t))

    def put_text(text: str) -> None:
        """Texte rédigé : une ligne vide sépare les paragraphes ; une ligne commençant par « – » est un élément de liste."""
        text = unref(text)
        for para in text.split("\n\n"):
            for line in para.split("\n"):
                if line.startswith("– "):
                    d.bullet(line[2:])
                elif line.strip():
                    d.p(line)

    proposed: dict[str, str] = {}                # lot G51 : propositions de l'application imprimées (clé → texte)
    autofixes: list[tuple[str, str, str, str]] = []    # lot G84 : (question, avant, après, nature)
    if autocorrect and wishes:                     # lot G98 : souhaits corrigés aussi, puisqu'ils servent à rédiger (5.1, 5.5)
        import correcteur  # noqa: PLC0415
        wishes = {u: dict(w) for u, w in wishes.items()}
        for u, w in sorted(wishes.items()):
            for k, v in w.items():
                if isinstance(v, str) and v.strip() and k not in ("rotation", "unit", "row"):
                    w[k], fx = correcteur.auto_fix(v)
                    autofixes.extend((f"souhaits {u} ({k})", *x) for x in fx)

    def ask(rid: str, items: list[str], print_answers: bool = True, satisfied: bool = False,
            props: dict[str, tuple[str, str]] | None = None) -> list[str | None]:
        """Questions de la rubrique : réponses de la fiche imprimées, le reste listé « À COMPLÉTER » ; `satisfied` : la
        rubrique est déjà remplie par des données (une réponse absente n'est alors ni comptée ni listée)."""
        missing, got = [], []
        for item in items:
            key = f"{rid}-{sum(1 for k in questions if k.startswith(rid + '-')) + 1}"
            questions[key] = (rid, item)
            ans = answers.get(key)
            got.append(ans)
            if ans is None and props and key in props and print_answers and auto_props:
                ptxt, psrc = props[key]
                r = redaction.get(key) or {}
                put_text(r["text"] if r.get("mode") == "corrigé" and r.get("text") else ptxt)
                d.source(f"proposition rédigée par l'application, à valider ({psrc})")
                proposed[key] = ptxt
                asked[rid][0] += 1
                continue
            if ans is None and satisfied:
                continue
            if ans is None:
                missing.append(item)
                asked[rid][1] += 1
                continue
            asked[rid][0] += 1
            if key == "3.3-1" and enjeux and rd.NEGATIVE.match(ans) and not (redaction.get(key) or {}).get("text"):
                modes.add("automatique")
                continue       # lot G184 : « aucune » est déjà écrit par le tableau des zonages (« d'après le rédacteur ») : pas redit
            if print_answers:
                r = redaction.get(key) or {}
                modes.add(r.get("mode") or "automatique")
                txt = rd.final_text(key, ans, r.get("mode", ""), r.get("text", ""))
                if (r.get("mode") or "automatique") == "automatique" and autocorrect:     # lot G84 : orthographe corrigée seule
                    import correcteur  # noqa: PLC0415
                    txt, fx = correcteur.auto_fix(txt)
                    autofixes.extend((key, *x) for x in fx)
                put_text(txt)
        if print_answers and any(x is not None for x in got):
            how = {"automatique": "mise en forme par l'application", "manuel": "reprise telle quelle",
                   "corrigé": "texte corrigé par le rédacteur"}
            d.source(f"déclaration du propriétaire ou du gestionnaire ({answers_source}), "
                     + ", ".join(how[m] for m in sorted(modes)) + ", non vérifiée par l'application"
                     + (" ; renvois du texte : " + " ; ".join(cited) if cited else ""))
            modes.clear()
        cited.clear()
        if missing and print_answers:
            d.todo(missing)
        return got

    # ---- page de couverture
    d.p("Plan simple de gestion", style="Title")
    d.p(f"{start}-{end}", align="center", size=36, color="2E4A1F")       # lot G72 : page de garde comme le PSG des Combes
    d.p("")
    d.p(prop["name"], align="center", size=44, bold=True, color="2E4A1F")
    d.p("")
    years = int(end) - int(start) + 1
    surf_agr, redacteur = ask("COUV", ["surface pour agrément (ha)", "établi par (rédacteur du PSG)"], print_answers=False)
    agr = (surf_agr or "").split("(")[0].strip()
    m_agr = re.fullmatch(r"(\d+(?:[.,]\d+)?)\s*(?:ha|hectares?)?\.?", agr, re.I)     # lot G84 : « 2.24ha » → « 2,24 hectares »
    if m_agr:
        agr = fr(float(m_agr.group(1).replace(",", ".")), len((m_agr.group(1).replace(",", ".").split(".") + [""])[1])) + " hectares"
    d.footer = f"Plan simple de gestion {start}-{end} · {prop['name']}"
    for k, v in [("Département", dep_name(prop["department_code"])), ("Commune" + ("s" if len(communes) > 1 else ""), ", ".join(communes)),
                 ("Surface totale", f"{fr(area, 4)} hectares"),
                 ("Surface pour agrément", None if agr.replace(".", ",") == fr(area, 4) else (agr or TODO)),
                 ("Propriétaire", owner or TODO),
                 ("Période d'application", f"{start} - {end} ({years} ans)"),
                 ("Établi par", redacteur or TODO)]:
        if v is not None:
            d.p(f"{k} : {v}", align="center")
    d.p("")
    d.p("Fait à : ……………………………        Le : ……………………", align="center")
    with d.aside():
        d.p(f"Trame : formulaire de PSG du CNPF, version 2026 ({MODEL}). Brouillon généré par l'application à partir des "
            f"données enregistrées. Les rubriques marquées « {TODO} » attendent une saisie ou une décision du propriétaire "
            "ou du gestionnaire. Aucun chiffre n'est inventé ; ce document n'a fait l'objet d'aucune validation.", italic=True)

    # ---- sommaire
    d.p("SOMMAIRE", style="TitreSommaire", page_break=True)   # lot G86 : hors du sommaire lui-même
    d.toc([(lvl, title) for _, lvl, title in RUBRICS])   # lot G86 : vrai sommaire Word (pages mises à jour par Word)
    # lot G84 : l'annexe des sources est dans le fichier de notes joint, plus dans le PSG

    # ---- signature
    h("SIG", page_break=True)
    signature_block(d, owner, answers.get("SIG-2"))      # lot G84
    sig_items = ["demande d'agrément au titre du code forestier : date, lieu, nom, qualité et signature du ou des propriétaires",
                 "demande d'agrément au titre des articles L.122-7/8 : réglementations concernées (Natura 2000, sites, monuments, "
                 "captages…), à déterminer d'après les zonages officiels (rubrique 3.3)"]
    sig_got = ask("SIG", sig_items, print_answers=False)          # lot G84 : réponses remplacées par le bloc du formulaire
    if any(x is None for x in sig_got):
        d.todo([it for it, x in zip(sig_items, sig_got) if x is None])

    # ---- I
    h("I", page_break=True)                    # la page de signature reste seule ; ensuite tout s'enchaîne (lot G83)
    h("1.1")
    if recon.get("owner"):
        right = recon["owner"][0]["right"]
        regime = "pleine propriété" if right == "full" else right
        if re.search(r"non identifié|anonymis", owner or "", re.I) and (answers or {}).get("1.1-1"):
            d.p(f"Régime de propriété : {regime}.")   # lot G183 : identité donnée dessous par le rédacteur : plus de « non identifié » contradictoire
        else:
            d.p(f"{owner} : {regime}.")
        d.source(src)
        ask("1.1", ["nom, prénom, date de naissance, adresse, téléphone, courriel et qualité de chaque propriétaire "
                "(identité anonymisée dans la source)"])
        data_in.add("1.1")
    else:
        ask("1.1", ["identité et coordonnées de chaque propriétaire"])

    h("1.2")
    ask("1.2", ["gérant, mandataire ou représentant, le cas échéant ; sinon « sans objet »"])

    h("1.3")
    by_commune: dict[str, float] = defaultdict(float)
    for c in cad:
        by_commune[c["commune_name"]] += c["area_wooded_declared_ha"]
    tot_wood = sum(by_commune.values())
    cog = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", *at.COG_DIR)
    can = at.cantons(recon, cog) if answers.get("1.3-1") is None else {}      # lot G94 : canton dans le tableau
    if can and all(k in can for k in by_commune):
        d.table(["Commune", "Canton", "Superficie boisée (ha)"],
                [[k, can[k][:1].upper() + can[k][1:], fr(v, 4)] for k, v in sorted(by_commune.items())], [3200, 3400, 3000],
                total=["Total", "", fr(tot_wood, 4)], num_cols={2})
    else:
        can = {}
        d.table(["Commune", "Superficie boisée (ha)"],
                [[k, fr(v, 4)] for k, v in sorted(by_commune.items())], [5000, 3000],
                total=["Total", fr(tot_wood, 4)], num_cols={1})
    d.p(f"Le détail des {len(cad)} parcelles cadastrales figure à l'annexe 1.")
    d.source(src)
    data_in.add("1.3")
    if can:
        d.source("canton : INSEE, Code officiel géographique 2025 (v_commune_2025.csv, v_canton_2025.csv)")
    ask("1.3", ["canton de chaque commune"], satisfied=bool(can), props=None if can else at.canton(recon, cog))

    # ---- II
    h("II")                                     # lot G83 : à la suite, sans saut de page
    h("2.1")
    if region and region.get("paragraphs"):       # lot G49 : rubrique rédigée par l'application, sources citées
        for para in compact_region(region["paragraphs"]):
            # lot G84 : une parenthèse qui cite la carte et la lecture IA va dans les sources, pas dans le texte
            for m in re.finditer(r"\s*\((?:[^()]|\([^()]*\))*lecture IA(?:[^()]|\([^()]*\))*\)", para):
                d.source(m.group(0).strip()[1:-1])
            para = re.sub(r"\s*\((?:[^()]|\([^()]*\))*lecture IA(?:[^()]|\([^()]*\))*\)", "", para)
            d.p(once_srgs(re.sub(r"\s+([.,;])", r"\1", para)))
        for src_txt in region.get("sources", []):
            d.source(src_txt)
        if region.get("todo") and not answers.get("2.1-1"):
            d.todo(region["todo"])
        data_in.add("2.1")
    guide = next((x for x in decisions if x.get("rule_code") == "COMBES_GUIDE_STATIONS" and not x.get("superseded")), None)
    if guide:
        stm = guide["statement"]                      # lot G175 : la limite (« hors de son aire de validité ») est dans la
        m1 = re.match(r"(.+?[^A-Z]\.)\s+(?=[A-ZÉ«])", stm)   # première phrase ; le reste est une consigne de travail
        if m1 and "aire de validité" in m1.group(1):
            d.p(re.sub(r"\s*\(lot [^()]*\)", "", m1.group(1)))
            d.meta("Rubrique 2.1 : décision enregistrée sur le guide de stations, texte entier : " + stm, italic=True)
        else:
            d.p(stm)
        d.source(f"décision enregistrée {guide['rule_code']} v{guide['version']} du {guide['effective_from']} ({guide['normative_force']})")
        ask("2.1", ["région forestière nationale (IFN) et présentation de la sylvoécorégion, d'après une source officielle citée"],
            satisfied=bool(region and region.get("paragraphs")))
        data_in.add("2.1")
    else:
        ask("2.1", ["sylvoécorégion et région forestière (source officielle)"],
            satisfied=bool(region and region.get("paragraphs")))
        ask("2.1", ["guide de stations retenu"], props=at.guide(station_guide) or (
            at.guide_absent((region or {}).get("ser", ""), ["« Le choix des essences en plaine de Saône » (SFFC, 1998, scan)"]
                            if (region or {}).get("ser") == "C51" else None) if not station_guide else {}))
    if region and region.get("todo") and not answers.get("2.1-1"):
        asked["2.1"][1] += 1          # lot G56 : un point de la région forestière reste à compléter (région IFN…)

    h("2.2")
    clim_q = "hauteur moyenne annuelle des précipitations (mm) et température moyenne annuelle (°C), d'une source citée"
    if climat and climat.get("stations"):
        sts = climat["stations"]
        d.p(f"Stations Météo-France les plus proches du centre de la forêt disposant d'une fiche précipitations-températures "
            f"(statistiques {sts[0].get('period') or '?'}), telles que publiées, sans correction d'altitude :")
        fa = climat.get("forest_alt_mean")
        rows = []
        for st in sts:                                # lot G99 : noms de stations en minuscules (at.station_label)
            gap = f" ({'+' if st['alt_gap_m'] > 0 else ''}{fr(st['alt_gap_m'], 0)})" if st.get("alt_gap_m") is not None else ""
            rows.append([at.station_label(st["name"]), fr(st["distance_km"], 0), f"{st['alt']}{gap}", fr(st["t_mean"], 1),
                         fr(st["p_year"], 0),
                         fr(st["frost_days"], 0) if st.get("frost_days") is not None else "—",
                         fr(st["hot_days"], 0) if st.get("hot_days") is not None else "—"])
        d.table(["Station", "Distance (km)", "Altitude (m)" + (f" (écart à {fr(fa, 0)} m)" if fa is not None else ""),
                 "Température moyenne annuelle (°C)", "Précipitations annuelles (mm)", "Jours de gelée (Tn ≤ 0 °C)",
                 "Jours chauds (Tx ≥ 30 °C)"], rows, [2000, 1000, 1500, 1200, 1300, 1100, 1000], num_cols={1, 2, 3, 4, 5, 6})
        d.source("Météo-France, fiches climatologiques (data.gouv.fr, jeu « Fiches climatologiques », fiches "
                 + ", ".join(f"{st['id']} éditée le {st.get('edited') or '?'}" for st in sts)
                 + ") ; distance calculée par l'application depuis le centre des parcelles (IGN, API Carto cadastre)")
        data_in.add("2.2")
        clim_q = ("station météorologique de référence retenue (ou autre source citée), en tenant compte de l'écart "
                  "d'altitude avec la forêt")
        d.meta("Rubrique 2.2 : l'application ne choisit pas la station de référence et ne corrige pas l'écart d'altitude.",
               italic=True)                  # lot G170 : la limite de l'application va aux notes, pas dans la question
    ask("2.2", [clim_q,
                 "éléments défavorables du climat (vents violents, gelées tardives, sécheresse…)"], props=at.climate(climat, relief))

    h("2.3")
    if geologie and geologie.get("formations"):
        d.p("Roche-mère d'après la carte géologique harmonisée au 1/50 000 du BRGM, sur l'emprise cadastrale des parcelles "
            f"(grille de {fr(geologie['step_m'], 0)} m, {geologie['n_points']} points) :")
        d.table(["Formation géologique (description du BRGM)", "Part de l'emprise (%)"],
                [[fo["descr"], fr(100 * fo["share"], 0)] for fo in geologie["formations"]], [7200, 1800], num_cols={1})
        if geologie.get("n_points_sans_formation"):
            d.p(f"{geologie['n_points_sans_formation']} point{'s' if geologie['n_points_sans_formation'] > 1 else ''} hors de toute formation cartographiée.")
        d.source("BRGM, BD Charm-50 (carte géologique harmonisée au 1/50 000, couche "
                 f"{geologie['source'].get('layer', '?')}, licence ouverte) ; contours : IGN, API Carto cadastre ; recoupement "
                 "par l'application. La carte géologique décrit le sous-sol, pas le sol : elle ne remplace pas les relevés de sol.")
        data_in.add("2.3")
    soil_ok, soil_bad = validate_soil(soil or [], units, SOIL_NUMERIC)
    obs_src = lambda rows: (f"relevés de terrain ({', '.join(sorted({r.get('observer') or 'observateur non indiqué' for r in rows}))} ; "  # noqa: E731
                            f"{', '.join(sorted({date_fr(r['date']) for r in rows}))}), {answers_source} ; observations reprises "
                            "telles qu'écrites, non interprétées par l'application")
    # lot G117 (demande de Loumaye, 15/12) : plus de tableau des sondages dans le PSG ; ils y sont résumés en quelques phrases
    # (texte proposé de la rubrique 2.3, ci-dessous) et leur détail va dans les notes du rédacteur
    if soil_ok:
      with d.aside():
        d.p("Sondages à la tarière relevés lors de la visite de terrain (profondeurs en centimètres depuis la surface) :")
        d.meta("Rubrique 2.3 : sondages repris tels qu'écrits par l'observateur ; l'application ne classe pas les textures et "
               "n'en tire aucune conclusion.", italic=True)
        rows = []
        for r in sorted(soil_ok, key=lambda r: (group_key(r["unit"]), r["date"], r.get("sounding", ""))):
            stop = r.get("depth", "") + (f" ({r['stop']})" if r.get("stop") else "")
            texture = " / ".join(x for x in (r.get("tex_top", ""), r.get("tex_deep", "")) if x)
            water = " ; ".join(x for x in ((f"ocre-rouille dès {r['rust_cm']}" if r.get("rust_cm") else ""),
                                            (f"gris-bleu ou noirâtre dès {r['grey_cm']}" if r.get("grey_cm") else "")) if x)
            rows.append([r["unit"], r.get("sounding", ""), r.get("topo", ""), stop, r.get("stones", ""), texture,
                         water or "aucune tache notée", r.get("hcl", "")])
        heads = ["Unité", "Sondage", "Position", "Profondeur atteinte (cm)", "Cailloux", "Texture surface / profondeur",
                 "Excès d'eau (cm)", "Acide"]
        widths = [800, 800, 1300, 1300, 900, 1900, 1700, 900]
        if not any(r[-1] for r in rows):          # lot G90 : colonne « Acide » vide partout : retirée
            heads, widths, rows = heads[:-1], [800, 800, 1300, 1400, 1000, 2100, 1900], [r[:-1] for r in rows]
        d.table(heads, rows, widths)
        if any(r.get("units_possible") for r in soil_ok):
            d.p(uncertain_note(soil_ok, "Sondages"), italic=True)
        d.source(obs_src(soil_ok))
    if soil_ok:
        data_in.add("2.3")
    for row, why in soil_bad:
        d.bullet(f"sondage écarté ({row}) : {why}")
    d.meta("Rubrique 2.3 : les méthodes pédologiques dont les droits d'usage ne sont pas acquis (Bruand, RP 2008) ne sont pas "
           "appliquées par l'application.", italic=True)                             # lot G170
    ask("2.3", ["nature des sols (texture, structure, profondeur, calcaire, fonctionnement de l'eau) et principales contraintes, "
                 "d'après les relevés de sol"],
        props=at.soils(geologie, soil_ok, None if relief else relief))   # lot G86 : la pente est en 2.5, pas répétée

    h("2.4")
    flora_ok, flora_bad = validate_flora(flora or [], units)
    flora_units = {r["unit"] for r in flora_ok if not r.get("units_possible")}
    no_flora = [u["code"] for u in units if u["code"] not in flora_units]
    winter = sorted({r["date"] for r in flora_ok if int(r["date"][5:7]) in WINTER_MONTHS})
    if flora_ok:
        d.p("Espèces notées lors de la visite de terrain, par unité de gestion (abondance entre parenthèses) :")
        d.meta("Rubrique 2.4 : espèces reprises telles qu'écrites par l'observateur ; l'application ne les interprète pas : le "
               "module flore est très loin d'être terminé.", italic=True)
        rows = []
        for code in sorted({r["unit"] for r in flora_ok}, key=group_key):
            recs = [r for r in flora_ok if r["unit"] == code]
            # lot G175 : une espèce notée deux fois dans la même strate (deux visites) est écrite une fois, avec ses abondances
            seen: dict[str, dict[str, list]] = defaultdict(dict)
            for r in recs:
                lay = r.get("layer") or "strate non indiquée"
                k = (r.get("ref") or r["species"]).strip().lower()
                e = seen[lay].setdefault(k, [r["species"] + (f" [{r['ref']}]" if r.get("ref") and r["ref"] != r["species"] else ""), []])
                if r.get("abundance") and r["abundance"] not in e[1]:
                    e[1].append(r["abundance"])
            by_layer = {lay: [n + (f" ({', '.join(ab)})" if ab else "") for n, ab in sp.values()] for lay, sp in seen.items()}
            free = by_layer.pop("strate non indiquée", [])     # lot G94 : sans strate d'abord, sans étiquette
            txt = " ; ".join(([", ".join(free)] if free else []) + [f"{lay} : {', '.join(sp)}" for lay, sp in by_layer.items()])
            rows.append([code, ", ".join(sorted({date_fr(r["date"]) for r in recs})), txt])
        same: dict[tuple, list[str]] = {}                       # lot G175 : même date et mêmes espèces : une seule ligne
        for code, when, txt in rows:
            same.setdefault((when, txt), []).append(code)
        grouped = len(same) < len(rows)
        rows = [[", ".join(codes), when, txt] for (when, txt), codes in same.items()]
        d.table(["Unité" + ("s" if grouped else ""), "Date du relevé", "Espèces notées par strate"], rows,
                [2300, 1400, 5900] if grouped else [900, 1500, 7200])
        if any(r.get("ref") for r in flora_ok):
            d.p("Entre crochets : nom latin.", italic=True)
            d.meta("Rubrique 2.4 : nom latin choisi à la saisie dans la liste de référence de l'application (noms relevés dans la "
                   "Flore forestière française, tome 1, par lecture IA non vérifiée) ; il ne remplace pas le nom noté et ne vaut "
                   "pas détermination.", italic=True)
        if any(r.get("units_possible") for r in flora_ok):
            d.p(uncertain_note(flora_ok, "Flore"), italic=True)
        if winter:
            d.p(f"Relevé hivernal ({', '.join(date_fr(x) for x in winter)}) : entre novembre et février, une grande partie de la "
                "strate herbacée n'est pas visible ; la liste est incomplète et un relevé de printemps est à prévoir.",
                italic=True, color="9C5700")
        d.source(obs_src(flora_ok))
        data_in.add("2.4")
        if indicator_groups:                                                       # lot G75 : aide de lecture
            import flore_ref as fref
            prof = fref.group_profile(indicator_groups, [r for r in flora_ok if not r.get("units_possible")])
            with d.aside():
                d.p("Groupes d'espèces indicatrices du guide représentés par les espèces notées (aide de lecture pour attribuer "
                    "la station ; pas un diagnostic, le module flore ne le fait pas) :", italic=True)
                for code in sorted(prof, key=group_key):
                    d.bullet(f"{code} : " + " ; ".join(f"{lab} ({', '.join(sp)})" for lab, sp in prof[code]))
                d.source(f"{indicator_groups.get('source', 'groupes indicateurs du guide')} ; "
                         f"{indicator_groups.get('read_mode', 'lecture IA, non vérifiée')}")
    if station_walk:                                                               # lot G135 : notes pour le rédacteur seulement
        with d.aside():
            d.p("Clé des types de stations du guide, telle que vous l'avez suivie dans l'écran Stations (vos réponses ; "
                "la clé est une lecture IA non vérifiée, l'application ne répond à aucune question) :", italic=True)
            for code in sorted(station_walk, key=group_key):
                sw = station_walk[code]
                where = (f"type {sw['type']} ({sw['page']})" if sw["type"] else "aucune question n'a reçu « oui »" if sw["none"]
                         else f"en cours, question {sw['open']} sans réponse")
                d.bullet(f"{code} : {where} ; " + " → ".join(f"{q} : {v}" for _, q, v in sw["steps"]))
            d.source(next(iter(station_walk.values()))["source"] + " ; " + next(iter(station_walk.values()))["read_mode"])
    for row, why in flora_bad:
        d.bullet(f"ligne de flore écartée ({row}) : {why}")
    ask("2.4", ["espèces végétales caractéristiques, en référence au guide de stations"],
        satisfied=bool(flora_ok) and not no_flora, props=at.flora(flora_ok, len(units)))
    if flora_ok and no_flora:
        d.todo([f"relevé de flore à faire pour {len(no_flora)} unité{'s' if len(no_flora) > 1 else ''} sur {len(units)} : {', '.join(no_flora[:15])}"
                f"{'…' if len(no_flora) > 15 else ''}"])
        asked["2.4"][1] += 1

    h("2.5")
    if relief and relief["all"].get("n_points"):
        al = relief["all"]
        nha = al["n_points"] * relief["step_m"] ** 2 / 10000
        d.p(f"Sur l'emprise cadastrale des {len(relief['parcels'])} parcelles (grille de {fr(relief['step_m'], 0)} m, "
            f"{al['n_points']} points, environ {fr(nha, 1)} ha, parties non boisées comprises) : altitude de "
            f"{fr(al['alt_min'], 0)} à {fr(al['alt_max'], 0)} m, moyenne {fr(al['alt_mean'], 0)} m ; pente moyenne "
            f"{fr(al['slope_mean_pct'], 0)} %, maximale {fr(al['slope_max_pct'], 0)} % à l'échelle de la grille.")
        tot = sum(al["aspect_counts"].values())
        d.table(["Exposition"] + list(al["aspect_counts"]), [["Part des points (%)"] +
                [fr(100 * v / tot, 0) for v in al["aspect_counts"].values()]], [1800] + [900] * 8, num_cols=set(range(1, 9)))
        src_r = relief.get("source", {})
        d.source(f"IGN, RGE ALTI® (service d'altimétrie de la Géoplateforme, ressource {src_r.get('resource', '?')}, "
                 f"interrogé le {djma(src_r.get('fetched'))}) ; contours : IGN, API Carto cadastre ; calcul de l'application "
                 "(exposition = sens de la descente, 8 secteurs de 45°)")
        data_in.add("2.5")
    sl = inv["slopes"] if inv else []
    if sl:
        d.p(f"Pentes relevées sur les placettes d'inventaire : de {fr(min(sl), 0)} à {fr(max(sl), 0)} % "
            f"({len(sl)} placette{'s' if len(sl) > 1 else ''} avec une pente renseignée).")
        d.source(inv_src)
        data_in.add("2.5")
    if not (relief and relief["all"].get("n_points")):
        ask("2.5", ["altitudes, pentes et expositions (relief IGN)"])

    # ---- III
    h("III")                                     # lot G83 : à la suite, sans saut de page
    h("3.1")
    strata = inv["strata"] if inv else {}
    ess: dict[str, int] = defaultdict(int)
    for st in strata.values():
        for lab, m in st["species"].items():
            v = m.get("share_g", {})
            if v.get("status") == "COMPUTED" and v.get("value") is not None and v["value"] >= 0.05:
                ess[lab] += 1
    if ess:
        # lot G175 : même information que le tableau des strates de 4.3 ; imprimée ici seulement sans réponse du rédacteur
        (d.meta if answers.get("3.1-1") else d.p)(
            "Essences représentant au moins 5 % de la surface terrière d'au moins une strate d'inventaire : "
            + ", ".join(f"{k} ({v} strate{'s' if v > 1 else ''})" for k, v in sorted(ess.items(), key=lambda kv: (-kv[1], kv[0]))) + ".")
        d.source(inv_src)
        data_in.add("3.1")
    ask("3.1", ["qualité et facilité de commercialisation par essence (bois d'œuvre, bois d'industrie, bois de feu)",
                 "main-d'œuvre, autres ressources (location de la chasse, champignons, loisirs…)",
                 "accès au massif, desserte interne, places de dépôt, réseau de fossés et projets"])

    for rid, miss in [
        ("3.2", ["fréquentation du public, mesures d'accueil ou de dissuasion, convention d'ouverture (article L.122-9)"]),
        ("3.3", (["zonages officiels : forêt de protection, sites inscrits ou classés, monuments historiques, réserve naturelle, "
                  "arrêté de biotope, Natura 2000, captages, PPR, réglementation des boisements, ZNIEFF, zones humides"]
                 if not enjeux else
                 ["forêt de protection, arrêté de protection de biotope, réglementation des boisements : à vérifier "
                  "auprès de la DDT ou de la préfecture"])
                + ["prise en compte dans la gestion ; charte ou contrat Natura 2000 ; certification (PEFC…)"]),
        ("3.4", ["plan de chasse (demandeur, espèces, attributions, évolution souhaitée), GIC, parc à gibier",
                 "dégâts constatés (aucun, rares, disséminés, généralisés ; nature), surfaces d'alimentation et surfaces sensibles en fin de PSG",
                 "mesures de prévention et de protection"]),
        ("3.5", [("documents de planification de la défense des forêts contre l'incendie" if rg.fire(dep_codes) else
                  "classement du massif à risque d'incendie (article L.132-1 ; obligatoire) et documents de planification"),
                 "équipements DFCI officiellement référencés (obligatoire s'il y en a)",
                 "obligations légales de débroussaillement incombant au propriétaire : parcelles, infrastructures, engagement sur les rémanents"]),
    ]:
        h(rid)
        if rid == "3.3" and enjeux:
            render_enjeux(d, enjeux, len(cad), answers.get("3.3-1"))
            data_in.add("3.3")
        if rid == "3.5" and rg.fire(dep_codes):   # lot G185 : classement incendie, d'après l'arrêté, sans rien demander
            fire = rg.fire(dep_codes)
            d.p(fire["text"])
            for order in fire["orders"]:
                d.p(f"Les modalités du débroussaillement sont fixées par l'{order}.")
            d.source(fire["source"])
            data_in.add("3.5")
        if rid == "3.5" and enjeux and enjeux["communes"]:
            com = enjeux["communes"].values()
            d.p("Risque « feu de forêt » dans le rapport de risques Géorisques des communes : "
                + " ; ".join(f"{c['name']} : {'signalé' if c['feu_foret'] else 'non signalé'}" for c in com)
                + ". Ce rapport ne remplace pas l'arrêté de classement des massifs (article L.132-1).")
            d.source(f"Géorisques, rapport de risques par commune ({', '.join(c['url'] or '' for c in com)}), interrogé le "
                     f"{djma(enjeux.get('fetched'))}")
            data_in.add("3.5")
        ask(rid, miss)

    # ---- IV
    h("IV")                                     # lot G83 : à la suite, sans saut de page
    h("4.1")
    ask("4.1", ["numéro et date d'agrément du PSG précédent, modifications de surface",
                 "coupes et travaux prévus et non réalisés (obligatoire) ; commentaire sur la réalisation"])
    h("4.2")
    ask("4.2", ["objectifs numérotés par priorité : production (bois d'œuvre, d'industrie, énergie), chasse, biodiversité, "
                 "agrément, accueil du public, autre ; commentaires"])

    h("4.3")
    tot_mu = sum(u["area_declared_ha"] for u in units)
    types = defaultdict(float)
    for u in units:
        if u.get("stand_type_code"):      # forêt créée dans l'appli (lot G32) : unité pas encore typée
            types[(u["stand_type_code"], u["stand_type_label"])] += u["area_declared_ha"]
    if types:
        d.p(f"{len(types)} types de peuplement sont distingués sur la forêt :")
        d.table(["Code", "Type de peuplement", "Surface (ha)", "Part (%)"],
                [[c, l, fr(a, 2), fr(100 * a / tot_mu, 1)] for (c, l), a in sorted(types.items(), key=lambda kv: int(kv[0][0][1:]))],
                [900, 4600, 1600, 1400], total=["", "Total", fr(tot_mu, 2), "100,0"], num_cols={2, 3})
        d.source(src)
    else:
        d.p("Types de peuplement : pas encore distingués (forêt créée dans l'appli avec une seule unité de gestion).", italic=True)

    import placettes_synthese as psy
    props43: dict = {}
    if not inv and placettes and placettes.get("units"):     # lot G51 : placettes relevées au téléphone
        pu = placettes["units"]
        d.p("Placettes relevées au téléphone : tiges et surface terrière à l'hectare par unité de gestion (moyenne des "
            "placettes, erreur type entre parenthèses quand il y a au moins deux placettes).")
        with_v = any("v_ha" in x for x in pu.values())          # lot G105 : tarifs saisis par le gestionnaire

        def vol(x: dict) -> str:
            v = x.get("v_ha")
            if not v:
                return "pas de tarif choisi"
            if v["status"] != "COMPUTED":
                return f"non calculable ({v['reason']})"
            return fr(v["mean"], 0) + (f" (± {fr(v['se'], 0)})" if v["se"] is not None else "")
        u_area = {u["code"]: u["area_declared_ha"] for u in units}

        def vtot(u: str, x: dict) -> str:           # lot G111 : volume total de l'unité = volume/ha × surface de l'unité
            v = x.get("v_ha")
            if not v or v["status"] != "COMPUTED" or u not in u_area:
                return "–"
            a = u_area[u]
            return fr(v["mean"] * a, 0) + (f" (± {fr(v['se'] * a, 0)})" if v["se"] is not None else "")
        with_d = any(x.get("dead") for x in pu.values())        # lot G146 : bois sec sur pied relevé dans au moins une unité

        def sec(x: dict) -> str:                    # tiges/ha et m²/ha du bois sec, mêmes arrondis que le texte 4.3 ; jamais de volume
            dd = x.get("dead")
            if not dd:
                return "—"
            nm = dd["n_ha"]["mean"]
            return fr(nm, 0 if nm >= 10 else 1) + " ; " + fr(dd["g_ha"]["mean"], 2)
        d.table(["Unité", "Placettes", "Tiges/ha", "Surface terrière (m²/ha)"] + (["Volume (m³/ha)", "Volume de l'unité (m³)"] if with_v else [])
                + (["Bois sec sur pied (tiges/ha ; m²/ha)"] if with_d else []),
                [[u, str(x["plots"]), fr(x["n_ha"]["mean"], 0) + (f" (± {fr(x['n_ha']['se'], 0)})" if x["n_ha"]["se"] is not None else ""),
                  fr(x["g_ha"]["mean"], 1) + (f" (± {fr(x['g_ha']['se'], 1)})" if x["g_ha"]["se"] is not None else "")]
                 + ([vol(x), vtot(u, x)] if with_v else []) + ([sec(x)] if with_d else [])
                 for u, x in sorted(pu.items(), key=lambda kv: group_key(kv[0]))],
                ([1100, 900, 1300, 1500, 1500, 1500, 1800] if with_v else [1900, 1200, 2000, 2300, 2200]) if with_d else
                [1300, 1000, 1700, 1900, 1800, 1900] if with_v else [2200, 1400, 2600, 3400],
                num_cols=({1, 2, 3, 4, 5, 6} if with_v else {1, 2, 3, 4}) if with_d else {1, 2, 3, 4, 5} if with_v else {1, 2, 3})
        if with_d:                                  # revue G146 : dit ce que la colonne donne, pour ne pas laisser croire à un chiffre sans incertitude
            d.p("Bois sec sur pied : compté à part, hors des chiffres des arbres verts ; moyenne des placettes de l'unité, donnée "
                "sans erreur type. Aucun volume n'est calculé pour le bois sec (aucun tarif validé).")
        vs = [x["v_ha"] for x in pu.values() if x.get("v_ha", {}).get("status") == "COMPUTED"]
        if vs:
            nat = sorted({v["nature"] for v in vs if v["nature"]})
            below = sum(v["below"] for v in vs)
            hts: dict = {}                       # lot G111 : « Chaudé 14 : hauteur 8 m en 1-T1, 10 m en 2-T2 et 3-T3 »
            for u, x in sorted(pu.items(), key=lambda kv: group_key(kv[0])):
                for t in (x.get("v_ha") or {}).get("tarifs", []) if (x.get("v_ha") or {}).get("status") == "COMPUTED" else []:
                    m = re.match(r"(.*), hauteur (.+) m$", t)
                    hts.setdefault(m.group(1) if m else t, {}).setdefault(m.group(2) if m else "", []).append(u)
            tar = [k + (" : hauteur " + ", ".join(h + " m en " + _and(us) for h, us in by.items()) if "" not in by else "")
                   for k, by in sorted(hts.items())]
            d.p("Volume : " + (" ; ".join(nat) or "nature non déclarée") + ", d'après le" + ("s" if len(tar) > 1 else "")
                + " tarif" + ("s" if len(tar) > 1 else "") + " du gestionnaire " + _and(tar)
                + (f" ; {below} tige{'s' if below > 1 else ''} plus petite{'s' if below > 1 else ''} que la première classe du tarif, non cubée{'s' if below > 1 else ''}" if below else "")
                + ". Tarifs du gestionnaire, non validés (brouillon) ; volume de l'unité = volume à l'hectare × surface de l'unité.", italic=True)
        d.source("placettes relevées au téléphone (relevés gardés sur le PC), calcul de l'application : surface de la placette "
                 "= π × rayon² × fraction conservée ; G = Σ π × (d/200)² ; "
                 + ("volume = Σ n × volume unitaire de la classe (tarif choisi par le gestionnaire pour l'unité et l'essence), "
                    "sans interpolation ; aucune hauteur dominante" if with_v else
                    "aucun volume ni hauteur dominante (pas de tarif validé)"))
        data_in.add("4.3")
        t2 = psy.text_43(placettes, {u["code"]: u.get("stand_type_label") or "" for u in units}, table=True)
        t1 = psy.text_43_link(placettes.get("plan"), placettes, units)
        props43 = {k: v for k, v in (("4.3-1", t1), ("4.3-2", t2)) if v}
    elif not inv:      # forêt créée dans l'appli (lot G32) : pas encore d'inventaire
        d.p("Inventaire : pas encore fait ; les résultats viendront des placettes, du comptage ou de la description prévus.",
            italic=True)
    else:
        d.p(f"Inventaire au compas ({len(strata)} strate{'s' if len(strata) > 1 else ''}) : densité, surface terrière, diamètres "
            "et composition par strate (estimateur par ratio, erreur type entre parenthèses).")
        srows = []
        for name in sorted(strata):
            st = strata[name]
            n, g, dg, dm = (st.get(k, {}) for k in ("n_ha", "g_ha", "dg", "dm"))

            def val(m: dict, nd: int, se: bool = False) -> str:
                if m.get("status") != "COMPUTED" or m.get("value") is None:
                    return f"non calculable ({m.get('reason') or 'donnée absente'})"
                s = fr(m["value"], nd)
                return s + (f" (± {fr(m['se'], nd)})" if se and m.get("se") is not None else "")
            sp = st["species"]                            # lot G175 : la composition dans le même tableau (dernière colonne)
            parts = sorted(((lab, m["share_g"]["value"]) for lab, m in sp.items()
                            if m.get("share_g", {}).get("status") == "COMPUTED" and m["share_g"]["value"] is not None),
                           key=lambda x: (-x[1], x[0]))
            main = [f"{lab} {fr(100 * v, 0)} %" for lab, v in parts if v >= 0.05]
            srows.append([name, str(n.get("n_plots", "")), val(n, 0, True), val(g, 1, True), val(dg, 1), val(dm, 1),
                          ", ".join(main) if main else "non calculable"])
        d.table(["Strate", "Placettes", "Tiges/ha", "Surface terrière (m²/ha)", "Dg (cm)", "Dm (cm)",
                 "Essences principales (part de la surface terrière, 5 % et plus)"], srows,
                [2000, 800, 1200, 1300, 700, 700, 2900], num_cols={1, 2, 3, 4, 5})

        hv = {k: sorted({strata[s].get(k, {}).get("reason") or "" for s in strata} - {""}) for k in ("hdom", "v_ha")}
        lab = lambda codes: ", ".join(REASONS.get(c, c) for c in codes) or "aucun motif enregistré"
        d.meta("Rubrique 4.3 : motifs enregistrés par le moteur d'inventaire : hauteur "
               + (", ".join(hv["hdom"]) or "—") + " ; volume " + (", ".join(hv["v_ha"]) or "—") + ".", italic=True)
        d.p(f"Hauteur dominante et volume : non calculés. Hauteur : {lab(hv['hdom'])} ; volume : {lab(hv['v_ha'])}."
            + (" Hauteurs du couvert mesurées par LiDAR, par unité : rubrique 4.4." if heights else ""), italic=True)
        d.source(inv_src)
    # lot G99 : la correspondance strates ↔ types avant la description des types
    ask("4.3", ["correspondance entre strates d'inventaire et types de peuplement"], props=props43)
    stand_rows = describe_stands(stands, types)
    plotted: set = set()
    if stand_rows:                     # lot G72 : un paragraphe par type, « Type 1 : … (0,57 ha) », comme le PSG des Combes
        area_t = {c: a for (c, _), a in types.items()}
        for code in sorted(stands or {}, key=lambda c: (int(c[1:]) if re.fullmatch(r"T\d+", c) else 999, c)):
            r = stands[code]
            parts = [(lab, unref(r[k].strip()).rstrip(".")) for k, lab in STAND_FIELDS if (r.get(k) or "").strip()]
            if not parts:
                continue
            if autocorrect:                          # lot G86 : descriptions des types corrigées comme les réponses
                import correcteur  # noqa: PLC0415
                fixed = []
                for l, v in parts:
                    v2, fx = correcteur.auto_fix(v)
                    autofixes.extend((f"4.3 {code} ({l})", *x) for x in fx)
                    fixed.append((l, v2))
                parts = fixed
            lab = next((l for (c, l) in types if c == code), r.get("label") or "")
            num = code[1:] if re.fullmatch(r"T\d+", code) else code
            d.p(f"Type {num} : {lab}" + (f" ({fr(area_t[code], 2)} ha)" if code in area_t else ""), style="Heading3")
            pu = (placettes or {}).get("units") or {} if not inv else {}
            plots = [(u["code"], pu[u["code"]]) for u in units if u.get("stand_type_code") == code and u["code"] in pu]
            plotted.update(u for u, _ in plots)
            key = {lab_: k for k, lab_ in STAND_FIELDS}
            d.p(stand_prose({key[l]: v for l, v in parts}, plots,
                            {c["code"]: c["label"] for c in (placettes or {}).get("categories", [])}))   # lot G97
        d.source(answers_source + stand_sources_short(stand_rows))
    all_in = bool(plotted) and plotted >= set(((placettes or {}).get("units") or {}))   # lot G97 : chiffres dans les types
    if not all_in:                     # lot G170 : la limite de l'application va aux notes, pas dans la question
        d.meta("Rubrique 4.3 : l'application ne pose pas de diagnostic de vigueur ni d'état sanitaire (aucun seuil sourcé).",
               italic=True)
    ask("4.3", ["pour chaque type : structure (petits, moyens, gros bois), richesse, âge ou stade, qualité, vigueur et état "
                "sanitaire"], satisfied=all_in,
        props=None if all_in else props43)
    data_in.add("4.3")

    h("4.4")
    fps = [f["code"] for f in recon["forest_parcels"]]
    grid = defaultdict(float)
    for u in units:
        grid[(u["stand_type_code"], u["fp"])] += u["area_declared_ha"]
    codes = sorted(types, key=lambda kv: int(kv[0][1:]))
    rows = [[f"{c} {l}"] + [fr(grid[(c, fp)], 2) if grid.get((c, fp)) else "" for fp in fps] + [fr(types[(c, l)], 2)]
            for c, l in codes]
    tot_fp = [sum(grid.get((c, fp), 0) for c, _ in codes) for fp in fps]
    w_type = 2600
    w_col = max(450, (9600 - w_type - 800) // max(1, len(fps)))
    fpa = [(f["code"], f["area_declared_ha"]) for f in recon["forest_parcels"] if f.get("area_declared_ha")]
    if len(fpa) > 1:                               # lot G97 : parcellaire résumé comme dans le PSG des Combes
        lo, hi = min(fpa, key=lambda x: x[1]), max(fpa, key=lambda x: x[1])
        d.p(f"La forêt est divisée en {len(fpa)} parcelles forestières, de {fr(lo[1], 2)} ha (parcelle {lo[0]}) à "
            f"{fr(hi[1], 2)} ha (parcelle {hi[0]}), soit {fr(sum(a for _, a in fpa) / len(fpa), 2)} ha en moyenne.")
    elif fpa:
        d.p(f"La forêt forme une seule parcelle forestière de {fr(fpa[0][1], 2)} ha.")
    cad_of = defaultdict(list)
    for c in cad:
        for fp in (x for x in re.split(r"\s*[,;+/]\s*|\s+et\s+", (c.get("forest_parcels") or "").strip()) if x):
            cad_of[fp].append(f"{c['section']} {c['number']}" if c.get("section") else
                              f"{c['declared_section']} {c['declared_number']} (contour dessiné)" if c.get("declared_section") else "parcelle dessinée")
    if len(fpa) > 1 and all(cad_of.get(fp) for fp, _ in fpa):
        d.table(["Parcelle forestière", "Parcelles cadastrales", "Surface (ha)"],
                [[fp, _and(cad_of[fp]), fr(a, 4)] for fp, a in fpa], [2200, 5400, 2000],
                total=["Total", "", fr(sum(a for _, a in fpa), 4)], num_cols={2})
    elif len(fpa) > 1:
        with d.aside():
            d.p("Tableau « parcelle forestière → parcelles cadastrales » non imprimé : "
                + "parcelle" + ("s" if sum(1 for fp, _ in fpa if not cad_of.get(fp)) > 1 else "") + " forestière"
                + ("s" if sum(1 for fp, _ in fpa if not cad_of.get(fp)) > 1 else "") + " "
                + _and([fp for fp, _ in fpa if not cad_of.get(fp)]) + " sans parcelle cadastrale dans la colonne "
                "« Parcelle(s) forestière(s) » de l'annexe 1 (feuille « Parcelles cadastrales » de la fiche).")
    one_each = all(sum(1 for c, _ in codes if grid.get((c, fp))) <= 1 for fp in fps) and \
        all(sum(1 for fp in fps if grid.get((c, fp))) <= 1 for c, _ in codes)
    if codes and one_each:                         # lot G94 : une parcelle = un type : le tableau de 4.3 suffit
        d.p("Chaque parcelle forestière porte un seul type de peuplement : "
            + " ; ".join(f"parcelle {fp} : {c}" for fp in fps for c, _ in codes if grid.get((c, fp))) + ".")
    elif codes:
        d.table(["Type \\ parcelle"] + fps + ["Total"], rows, [w_type] + [w_col] * len(fps) + [800],
                total=["Total"] + [fr(x, 2) for x in tot_fp] + [fr(tot_mu, 2)], num_cols=set(range(1, len(fps) + 2)))
    else:
        d.p("Répartition par type de peuplement : à faire quand les types seront distingués.", italic=True)
    checks = [("parcelles cadastrales (annexe 1)", tot_wood), ("types de peuplement", tot_mu),
              ("parcelles forestières", sum(f["area_declared_ha"] for f in recon["forest_parcels"]))]
    gaps = [(k, v) for k, v in checks if abs(v - area) >= 0.00005]
    nomenclature = ("classement des types dans la nomenclature du formulaire (taillis simple, mélange futaie-taillis, conversion, "
                    "futaie feuillue ou résineuse régulière par hauteur totale : moins de 10 m, 10 à 15 m, plus de 15 m…)")
    with d.aside():
        d.heading(2, "Surfaces (rubrique 4.4)")
        if gaps:
            d.p("Contrôle de la notice CNPF (les totaux doivent égaler la surface de la forêt, " + f"{fr(area, 4)} ha) : écart sur "
                + " ; ".join(f"{k} {fr(v, 4)} ha (écart {fr(v - area, 4)} ha)" for k, v in gaps) + ".", bold=True, color="9C5700")
        else:
            d.p("Contrôle de la notice CNPF : les totaux par parcelle, par type et de l'annexe 1 égalent la surface de la forêt.")
    hsum = None
    if heights:
        d.source(src)
        hsum = render_heights(d, heights, units)
        nomenclature = ("classement des types dans la nomenclature du formulaire (taillis simple, mélange futaie-taillis, conversion, "
                        "futaie feuillue ou résineuse régulière) ; pour la futaie régulière, classe de hauteur totale à confirmer "
                        "(proposée dans la rubrique 4.4 d'après le LiDAR)")
    nsum = None
    auto_why: dict = {}
    gap_props = at.area_gap(recon, area) if gaps else {}                    # lot G53
    if classement is None and itineraries and auto_props:      # lot G53 : classement calculé par l'application
        import nomenclature as nm
        ref_p = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", nm.SPECIES_REF)
        if os.path.exists(ref_p):
            props_cut = (srgs_checks(sylv_rules, itineraries, units, [], int(start), int(end))["res"]["proposals"]
                         if sylv_rules else [])
            classement, auto_why = nm.auto(units, itineraries, placettes, props_cut,
                                           json.load(open(ref_p, encoding="utf-8")), int(start), int(end))
    if classement is not None:   # lot G14 : classement dans la nomenclature du formulaire
        if not heights:
            d.source(src)
        nsum = render_nomenclature(d, classement, units, itineraries, heights, fps, answers_source)
        nomenclature_q = (None if nsum["validated"] or "proposition de l'application" in (classement.get("read_mode") or "") else
                          "valider le classement proposé ci-dessus dans la nomenclature du formulaire (proposition de "
                          "l'assistant, lecture IA, non vérifiée)")
        ask("4.4", (["résoudre les écarts de surface de la rubrique 4.4 (explication ou surfaces corrigées)"] if gaps else [])
            + ([nomenclature_q] if nomenclature_q else []), props=gap_props)
    else:
        if auto_why:
            d.p("Classement automatique impossible pour : " + " ; ".join(f"{k} ({v})" for k, v in auto_why.items()) + ".",
                italic=True)
        ask("4.4", (["résoudre les écarts de surface de la rubrique 4.4 (explication ou surfaces corrigées)"] if gaps else []) + [nomenclature],
            props=gap_props)
        if not heights:
            d.source(src)
    data_in.add("4.4")

    # ---- V
    h("V")                                     # lot G83 : à la suite, sans saut de page
    d.p(f"Le présent plan est prévu pour {years} ans, de {start} à {end} inclus.")     # lot G97 : comme le PSG des Combes (II.1)
    if not PSG_DUREE["min_ans"] <= years <= PSG_DUREE["max_ans"]:      # lot G184 : note du rédacteur, jamais dans le texte du PSG
        with d.aside():
            d.p(f"alerte : durée du plan de {years} ans ({start} à {end} inclus) ; la durée d'un PSG doit être comprise entre "
                f"{PSG_DUREE['min_ans']} et {PSG_DUREE['max_ans']} ans ({PSG_DUREE['source']}). Corriger les années du plan à "
                "l'écran « Forêt », ou vérifier auprès du CNPF.", style="AFaire", color="9C5700")
    h("5.1")
    if rules_missing:                            # lot G185 : le schéma applicable est nommé, son contenu n'est pas affirmé
        d.p(sylv_rules["applicable"])
        with d.aside():
            d.p(sylv_rules["missing"] + " Les traitements, coupes et travaux sont à rédiger et à vérifier par le rédacteur "
                "d'après ce schéma.", style="AFaire", color="9C5700")
    elif sylv_rules and itineraries:             # lot G86 : le SRGS nommé une fois pour toute la partie V
        sd = (sylv_rules.get("source_document") or "schéma régional de gestion sylvicole").strip()
        sd = sd[:1].lower() + sd[1:]
        sd = re.sub(r"^schéma régional de gestion sylvicole", "schéma régional de gestion sylvicole (SRGS)", sd)
        d.p(f"Les traitements, coupes et travaux suivent le {sd} ; les fiches citées ci-dessous sont les siennes.")
        d.filter = no_srgs
    prog_ok, prog_bad = validate_programme(programme or [], recon, int(start), int(end))
    prog_props = (at.programme(itineraries, units, sylv_rules,
                               srgs_checks(sylv_rules, itineraries, units, [], int(start), int(end)), placettes, wishes, wish_lines,
                               prog_rows=prog_ok, heights=heights, stands=stands)
                  if sylv_rules and itineraries and not rules_missing else {})        # lot G52 ; G85 : argumentaire
    if rules_missing:                            # lot G185 : le traitement saisi par le gestionnaire est écrit tel quel
        chosen = []
        for u in sorted(units, key=lambda u: group_key(u["code"])):
            rec = (itineraries or {}).get(u["code"]) or {}
            trt = (rec.get("itineraire") or "").strip().rstrip(".")
            if trt:
                why = (rec.get("justif") or "").strip().rstrip(".")
                chosen.append(f"{u['code']} ({fr(u['area_declared_ha'], 2)} ha) : {trt}." + (f" {why}." if why else ""))
        if chosen:
            prog_props["5.1-1"] = ("Traitement retenu par unité de gestion :\n– " + "\n– ".join(chosen),
                                   "traitements saisis par le gestionnaire (fiche de saisie, feuille « Itinéraires »)")
    arg_alerts = prog_props.pop("_alertes", ("", ""))[0]
    wish_left = prog_props.pop("_souhaits", ("", ""))[0]
    ask("5.1", ["traitement retenu pour chaque parcelle ou unité, conforme au SRGS de la région (fiches SRGS régionales)",
                 "pour chaque traitement : nature et proportion des essences, dimension de récolte, rotation, taux de prélèvement, "
                 "modalités de conduite des coupes et des travaux"], props=prog_props,
        satisfied="5.1-2" in prog_props and "5.1-1" not in prog_props)       # lot G99 : traitement dit dans chaque paragraphe
    # lot G170 : la proposition ne parle que des unités qui ont un itinéraire ; les autres étaient tues. Elles sont dites.
    if any(k in proposed for k in ("5.1-1", "5.1-2")):
        no_it = [u["code"] for u in sorted(units, key=lambda u: group_key(u["code"]))
                 if not ((itineraries or {}).get(u["code"]) or {}).get("itineraire", "").strip()]
        if no_it:
            d.todo([f"traitement à choisir pour {len(no_it)} unité{'s' if len(no_it) > 1 else ''} sur {len(units)} : "
                    f"{', '.join(no_it[:15])}{'…' if len(no_it) > 15 else ''}"])
            asked["5.1"][1] += 1
    if arg_alerts:                               # lot G85 : ce que l'argumentaire n'a pas pu écrire, pour le rédacteur
        with d.aside():
            d.heading(2, "Argumentaire du programme (rubrique 5.1) : points à reprendre")
            for x in arg_alerts.split("\n"):
                d.p("– " + x, style="AFaire", color="9C5700")
    render_culture(d, units, itineraries or {}, prog_ok, wishes, sylv_rules,
                   argued=prog_props["5.1-2"][0] if "5.1-2" in prog_props else False)          # lot G72 ; G86 ; G94
    h("5.2")
    if prog_ok:
        data_in.add("5.2")
        d.p(f"{len(prog_ok)} intervention{'s' if len(prog_ok) > 1 else ''} programmée{'s' if len(prog_ok) > 1 else ''} "
            f"de {min(r['year'] for r in prog_ok)} à {max(r['year'] for r in prog_ok)} :")
        key = lambda r: (r["year"], len(r["unit"]), r["unit"], r["row"])  # noqa: E731
        cuts = sorted((r for r in prog_ok if r["cut"]), key=key)
        works = sorted((r for r in prog_ok if r["work"]), key=key)
        notes: dict[str, int] = {}
        agreed: list[str] = []                       # lot G175 : « accord du propriétaire du … » sort du texte imprimé
        cuts, works = [dict(r) for r in cuts], [dict(r) for r in works]      # copies : la fiche et le manifeste gardent tout
        history: dict[str, list[str]] = {}           # lot G184 : historique des lignes, pour les notes du rédacteur
        for r in cuts + works:
            r["obs"], found = split_agreement(r["obs"])
            agreed += found
            full = r["obs"]
            r["obs"], hist = split_history(r["obs"])
            if r["cut"] and not r["work"] and r["obs"]:   # Loumaye, 01/01/2027 : pas de colonne Observations pour les coupes ;
                r["obs"], hist = "", full                 # l'observation entière va dans les notes du rédacteur
            if hist:
                history.setdefault(hist, []).append(f"{r['year']} {r['unit']}")
        with_obs_c, with_obs_w = False, any(r["obs"] for r in works)          # travaux : colonne vide, pas de colonne
        obs_cell = obs_noter([r["obs"] for r in cuts + works], notes, min_rep=2, long_len=90)
        d.p(f"Coupes ({len(cuts)}) :", bold=True)
        if cuts:
            # lot G98 : taux écrits pareil (« 50% » → « 50 % »)
            # lot G184 (Loumaye, 01/01/2027 : « ça sert à quoi OLD ») : la colonne OLD (obligations légales de
            # débroussaillement) n'est imprimée que si une coupe est concernée.
            with_old = any(r["old"] == "oui" for r in cuts)
            keep = [True] * 5 + [with_old, with_obs_c]
            pick = lambda row: [x for x, k in zip(row, keep) if k]  # noqa: E731
            widths = pick([700, 900, 2300, 900, 1300, 1600, 1900])
            widths[2] += 9600 - sum(widths)             # la largeur libérée va à « Nature de la coupe »
            d.table(pick(["Année", "Parcelle", "Nature de la coupe", "Surface (ha)", "Taux de prélèvement",
                          "OLD incombant au propriétaire", "Observations"]),
                    [pick([str(r["year"]), r["unit"], r["cut"], fr(r["cut_ha"], 2), re.sub(r"(\d)\s*%", r"\1 %", r["rate"] or ""),
                           r["old"] + (f" : {r['old_infra']}" if r["old_infra"] else ""), obs_cell(r["obs"])]) for r in cuts],
                    widths)
            # Loumaye, 01/01/2027 : hors région concernée, rien n'est écrit sur les OLD ici (la rubrique 3.5 le dit déjà)
        else:
            d.p("aucune coupe saisie")
        n_lines = len({(r.get("multi") or r["unit"], r["work"].strip()) for r in works})
        d.p(f"Travaux ({len(works)}) :" if n_lines == len(works) else
            f"Travaux ({len(works)} interventions, regroupées en lignes quand le même travail revient plusieurs années) :", bold=True)
        if works:                                     # lot G84 : même travail sur la même parcelle : une ligne, années en périodes
            grp: dict = {}
            acc: dict = {}
            for r in works:
                ob = re.sub(r"\s*\(année \d+ sur \d+\)", "", r["obs"] or "").strip()      # rang de l'année : dit par la période
                k0 = (r.get("multi") or r["unit"], r["work"].strip(), obs_cell(ob) if ob else "")   # lot G95 : une ligne à
                per = acc.setdefault((k0, r["year"]), {})                                         # plusieurs unités reste une ligne
                per[r["unit"]] = max(per.get(r["unit"], 0.0), r["work_ha"])
            for (k0, y), per in acc.items():
                grp.setdefault((k0[0], k0[1], round(sum(per.values()), 4), k0[2]), []).append(y)
            lines = sorted(((min(ys), len(k[0]), k[0], k[1]), year_span(ys), k) for k, ys in grp.items())
            d.table(["Années", "Parcelle", "Nature des travaux", "Surface (ha)", "Observations"][:5 if with_obs_w else 4],
                    [[span, k[0], k[1], fr(k[2], 2), k[3]][:5 if with_obs_w else 4] for _, span, k in lines],
                    [1100, 900, 3000, 900, 3700] if with_obs_w else [1600, 1200, 5400, 1400])
        else:
            d.p("aucun travaux saisi")
        if notes:                                        # lot G58 : observations répétées, écrites une seule fois
            d.p("Notes des tableaux :", bold=True, size=20)            # lot G175 : répétées ou longues, écrites une fois
            for txt, n in sorted(notes.items(), key=lambda kv: kv[1]):
                d.bullet(f"note {n} : {txt}")
        if history:                                      # lot G184 : rien n'est perdu, tout est dans les notes du rédacteur
            with d.aside():
                d.heading(2, "Coupes et travaux (rubrique 5.2) : historique des lignes, retiré des observations imprimées")
                d.p("Origine, ancien nom, déplacement ou auteur de chaque ligne : utile au rédacteur, pas au lecteur du PSG. "
                    "Ces mentions restent dans la fiche de saisie.")
                for txt, where in history.items():
                    d.bullet(", ".join(dict.fromkeys(where)) + " : " + txt)
        if agreed:
            from collections import Counter
            d.meta("Rubrique 5.2 : mentions d'accord retirées des observations imprimées (elles restent dans la fiche de "
                   "saisie) : " + " ; ".join(f"{k} ({n} ligne{'s' if n > 1 else ''})" for k, n in Counter(agreed).items()) + ".",
                   italic=True)
        tc = sum(r["cut_ha"] for r in cuts)
        tw = sum(r["work_ha"] for r in works)
        d.p(f"Surfaces cumulées sur la période : coupes {fr(tc, 2)} ha ; travaux {fr(tw, 2)} ha.")
        d.source(f"programme saisi par le propriétaire ou le gestionnaire ({answers_source}), contrôlé par l'application "
                 "(années, parcelles, surfaces), non validé")
    if prog_bad:
        d.p(f"{len(prog_bad)} ligne{'s' if len(prog_bad) > 1 else ''} des feuilles « Coupes » et « Travaux » non reprise{'s' if len(prog_bad) > 1 else ''} :",
            bold=True, color="9C5700")
        for rn, why in prog_bad:
            d.bullet(f"ligne {rn} : {why}")
    from psg_form import decided_units
    if sylv_rules:
        with d.aside():
            d.heading(2, "Programme : propositions et contrôles d'après le SRGS")
            prop_summary = render_propositions(d, sylv_rules, itineraries, units, prog_ok, int(start), int(end),
                                               decided=decided_units(wishes, wish_lines),
                                               rotations={u: (w or {}).get("rotation", "") for u, w in (wishes or {}).items()})
    else:
        prop_summary = None
    if prog_bad or not prog_ok:
        asked["5.2"][1] += 1
        d.todo([f"corriger dans les feuilles « Coupes » et « Travaux » {'les ' + str(len(prog_bad)) + ' lignes non reprises' if len(prog_bad) > 1 else 'la ligne non reprise'} (liste ci-dessus)" if prog_bad else
                f"programme des coupes et travaux par année et par parcelle ({start}-{end}), y compris les parcelles concernées "
                "par des OLD : feuilles « Coupes » et « Travaux » de la fiche de saisie"])
    h("5.3")
    ask("5.3", ["entretien du parcellaire, desserte, boisement de terrain nu, fossés, pare-feu, aménagements cynégétiques "
                 "(nature, date, parcelle, surface ou longueur)"], props=prog_props)
    if wish_left:                                # lot G98 : souhaits de travaux pas encore au programme, pour le rédacteur
        with d.aside():
            d.heading(2, "Travaux voulus par le gestionnaire, pas encore inscrits au programme (rubrique 5.2)")
            d.p("Ils ne sont pas imprimés dans le PSG. Pour les y mettre, les inscrire dans Programme > Travaux "
                "(l'application les propose aux années indiquées).")
            for x in wish_left.split("\n"):
                d.p("– " + x, style="AFaire", color="9C5700")
    h("5.4")
    ask("5.4", ["parcelles en libre évolution (10 % au plus de la surface forestière)",
                 "surface des annexes forestières : landes, cultures à gibier, mares, étangs (10 % au plus)"])

    h("5.5")
    st_ok, st_bad = validate_stations(stations or {}, units, station_guide)
    g_used = {r["station"] for r in st_ok.values()} if station_guide else set()
    g_verified, g_issues = guide_verification(station_guide, guide_check, g_used)
    if station_guide and st_ok:                       # lot G74 : sans station attribuée, l'intro va dans les notes
        gu = station_guide
        d.p(f"Essences du guide de stations de référence ({gu.get('guide', '?')}) pour l'unité stationnelle que le rédacteur a "
            "attribuée à chaque unité de gestion, telles qu'écrites dans le guide (« conseillées », « possibles », « à éviter » pour "
            + ("l'objectif de production ligneuse ; « conseillées » pour l'objectif de valeur patrimoniale). "
               if any(x.get("patrimoniale") for x in gu.get("units", [])) else
               "l'objectif de production ligneuse ; ce guide ne donne pas de liste distincte pour la valeur patrimoniale). ")
            + "")
        d.meta("Rubrique 5.5 : l'application ne détermine pas la station et ne choisit pas les essences.", italic=True)
        if gu.get("scope_warning"):
            d.p(gu["scope_warning"], italic=True)
    if st_ok:
        gunits = {str(x["unit"]): x for x in station_guide["units"]}
        rows = []
        for code, rec in sorted(st_ok.items(), key=lambda kv: kv[0]):
            su = gunits[rec["station"]]
            obj = rec["objective"]
            if obj == "valeur patrimoniale":
                # G74 : certains guides (Bailly 1995) n'ont qu'une liste par type, sans objectif de valeur patrimoniale
                cons = (su["patrimoniale"]["conseillees"] if su.get("patrimoniale")
                        else ["le guide ne donne pas de liste pour cet objectif"])
                poss, avoid = [], []
            else:
                cons, poss, avoid = (su["production"][k] for k in ("conseillees", "possibles", "a_eviter"))
            rows.append([code, f"{su['unit']} : {su['title']}", obj or "production ligneuse (par défaut, objectif non saisi)",
                         ", ".join(cons) or "—", ", ".join(poss) or "—", ", ".join(avoid) or "—"])
        same5: dict[tuple, list[str]] = {}                 # lot G175 : même station, même objectif : une seule ligne
        for r in rows:
            same5.setdefault(tuple(r[1:]), []).append(r[0])
        grouped5 = len(same5) < len(rows)
        rows = sorted(([", ".join(sorted(codes, key=group_key)), *k] for k, codes in same5.items()),
                      key=lambda r: group_key(r[0].split(", ")[0]))
        d.table(["Unité" + ("s" if grouped5 else ""), "Unité stationnelle attribuée", "Objectif", "Essences conseillées",
                 "Possibles", "À éviter"], rows, [1300, 1900, 1200, 1900, 1600, 1200] if grouped5 else [900, 2000, 1300, 1900, 1700, 1300])
        notes = sorted({(gunits[r["station"]]["unit"], k, v) for r in st_ok.values() for k, v in gunits[r["station"]]["notes"].items()})
        for un, k, v in notes:
            d.bullet(f"Unité stationnelle {un}, note {k} : {v}")
        pages = sorted({gunits[r["station"]]["printed_page"] for r in st_ok.values()})
        vtxt = ("" if station_guide.get("verified_by_user") else
                f", vérifié par le rédacteur pour les unités stationnelles attribuées ({answers_source})" if g_verified else ", NON VÉRIFIÉ par le rédacteur")
        d.source(f"{station_guide.get('citation', station_guide.get('guide', '?'))}, p. {', '.join(map(str, pages))} ; relevé par "
                 f"lecture visuelle de l'assistant (lecture IA){vtxt} ; "
                 f"stations attribuées par le rédacteur ({answers_source})")
        data_in.add("5.5")
        # lot G182 : les essences que le gestionnaire veut favoriser ou introduire, retrouvées dans les listes du guide
        import essences_guide as eg
        e_psg, e_notes = [], []
        for code, rec in sorted(st_ok.items(), key=lambda kv: group_key(kv[0])):
            a, b = eg.check(code, (wishes or {}).get(code) or {}, gunits[rec["station"]], rec["objective"],
                            [r for r in soil_ok if r["unit"] == code])
            e_psg += a
            e_notes += b
        if e_psg:
            d.p("Essences retenues par le gestionnaire :")
            for x in e_psg:
                d.bullet(x)
            d.source(f"souhaits du gestionnaire ({answers_source})")
        if e_notes:
            with d.aside():
                d.heading(2, "Choix des essences (rubrique 5.5) : essences du gestionnaire face au guide de stations")
                for x in e_notes:
                    d.p("– " + x, style="AFaire", color="9C5700")
                d.p("Recherche par le nom dans les listes du guide (lecture IA, non vérifiée), sans accents ni pluriels ; "
                    "l'application ne choisit pas les essences.", italic=True)
    for code, why in st_bad:
        d.bullet(f"unité {code} : {why}")
    # rappel des observations de terrain, pour relire la station attribuée (aucune déduction)
    obs_units = [u["code"] for u in units if u["code"] in flora_units or any(r["unit"] == u["code"] for r in soil_ok)]
    obs_units += sorted({r["unit"] for r in flora_ok + soil_ok if r.get("units_possible")}, key=group_key)
    if obs_units:
      with d.aside():                            # lot G84 : répète 2.3 et 2.4 : dans les notes pour le rédacteur
        d.p("Observations de terrain saisies, rappelées pour relire la station attribuée avec la clé du guide (l'application n'en "
            "déduit aucune station) :", bold=True, size=20)
        rows = []
        for code in obs_units:
            ss = [r for r in soil_ok if r["unit"] == code]
            depth = ", ".join(r["depth"] for r in ss if r.get("depth")) or "—"
            water = ", ".join(x for r in ss for x in ((f"ocre-rouille {r['rust_cm']}" if r.get("rust_cm") else ""),
                                                     (f"gris-bleu ou noirâtre {r['grey_cm']}" if r.get("grey_cm") else "")) if x) or "—"
            sp = sorted({r["species"] for r in flora_ok if r["unit"] == code})
            station_txt = "—" if " ou " in code else (st_ok.get(code) or {}).get("station", "") or "non attribuée"
            rows.append([code, station_txt, str(len(ss)), depth, water,
                         (", ".join(sp[:12]) + ("…" if len(sp) > 12 else "")) or "—"])
        d.table(["Unité", "Station attribuée", "Sondages", "Profondeur atteinte (cm)", "Excès d'eau dès (cm)", "Espèces notées"],
                rows, [800, 1200, 900, 1300, 1700, 3700])
    for iss in g_issues:
        d.bullet("vérification du relevé : " + iss)
    missing_units = [u["code"] for u in units if u["code"] not in st_ok]
    items = []
    if not station_guide:
        items.append("guide de stations de référence : tableaux de choix des essences non chargés")
    if missing_units or st_bad:
        items.append(f"unité stationnelle à attribuer (feuille « Stations ») pour {len(missing_units)} unité{'s' if len(missing_units) > 1 else ''} sur {len(units)}"
                     + (f" : {', '.join(missing_units[:12])}{'…' if len(missing_units) > 12 else ''}" if missing_units else ""))
    if station_guide and not g_verified:
        items.append("vérifier le relevé des tableaux du guide (lecture IA) pour les unités stationnelles attribuées"
                     + (f" ({', '.join(sorted(g_used, key=_num_key))})" if g_used else "")
                     + " : rubrique 5.5 de l'écran Rubriques, ou feuille « Vérification guide » de la fiche de saisie")
    # lot G74 : guide chargé mais aucune station attribuée : on garde le texte G56 (essences en place, souhaits)
    ess = (at.essences(units, placettes, itineraries, (region or {}).get("ser", ""), wishes, guide_loaded=bool(station_guide),
                        regional=not rules_missing)
           if not st_ok and auto_props else {})
    if ess and not st_ok:                                                              # lot G56
        ptxt, psrc = ess["5.5-auto"]
        r55 = redaction.get("5.5-auto") or {}
        put_text(r55["text"] if r55.get("mode") == "corrigé" and r55.get("text") else ptxt)
        d.source(f"proposition rédigée par l'application, à valider ({psrc})")
        proposed["5.5-auto"] = ptxt
        data_in.add("5.5")
        if station_guide:                                                              # lot G74 : rappel hors du texte
            with d.aside():
                d.p("Choix des essences : " + "; ".join(i for i in items if i.startswith(("unité stationnelle", "vérifier le relevé")))
                    + ". Une fois les stations attribuées, la rubrique reprend les essences du guide.", italic=True)
                if station_guide.get("scope_warning"):
                    d.p(station_guide["scope_warning"], italic=True)
        items = [x for x in items if not x.startswith("guide de stations de référence") and not x.startswith("unité stationnelle")
                 and not (station_guide and x.startswith("vérifier le relevé"))]
    ifn = rg.essences_ifn(sylv_rules, (region or {}).get("region_ifn", ""))      # lot G186 : essences citées par le schéma
    if ifn:
        d.p(f"Pour la région forestière « {region['region_ifn']} », le schéma régional cite comme "
            + ("essence majoritaire : " if len(ifn["majoritaires"]) == 1 else "essences majoritaires : ") + ", ".join(ifn["majoritaires"])
            + (" ; comme autres essences présentant un intérêt particulier : " + ", ".join(ifn["autres"]) if ifn.get("autres") else "")
            + ".")
        d.source(ifn["source"] + " ; relevé par l'assistant (lecture IA, non vérifiée)")
        data_in.add("5.5")
    asked["5.5"] = [len(units) if "5.5-auto" in proposed else len(st_ok), len(items)]
    if items:
        d.todo(items)

    # ---- contrôles de cohérence (lot G23) : à relire, hors du contenu du PSG, sans effet sur l'état des rubriques
    if autofixes:                                # lot G84 : corrections faites seules par l'application, listées pour relecture
        with d.aside():
            d.heading(2, "Corrections d'orthographe et de grammaire faites par l'application")
            d.p("Faites par le correcteur Grammalecte (hors ligne) sur les réponses de la fiche en mode « automatique ». Le "
                "correcteur peut se tromper : pour garder une réponse telle quelle, choisir le mode « manuel » à l'écran Rubriques.",
                italic=True, size=18)
            d.table(["Question", "Écrit", "Corrigé en", "Nature"], [list(x) for x in autofixes], [1400, 3000, 3000, 1600])
    import coherence as coh
    from psg_form import PE_COLS
    coh_res = coh.run(units, st_ok, station_guide, itineraries or {}, [r for r in prog_ok if r.get("cut")],
                      [r for r in prog_ok if r.get("work")], stands or {}, inv, woody_names or [],
                      {k: lab for lab, _, k in PE_COLS if k not in ("code", "label", "stratum", "sources")},
                      {u["stand_type_code"]: u.get("stand_type_label") or "" for u in units if u.get("stand_type_code")})
    if coh_res["items"]:
        with d.aside():
            d.p("CONTRÔLES DE COHÉRENCE (à relire ; ne fait pas partie du PSG)", style="AFaire", bold=True, color="9C5700")
            d.p(coh_res["note"], style="AFaire", italic=True, color="9C5700")
            for x in coh_res["items"]:
                d.p(("alerte : " if x["level"] == "alerte" else "– ") + x["text"], style="AFaire", color="9C5700")

    # ---- annexes
    d.filter = None
    h("ANX", page_break=True)
    h("A1")
    d.p(f"Propriétaire : {owner or TODO}.")
    for com in communes:
        rows = [[c["section"], c["number"], c["lieu_dit"] or "", fr(c["area_wooded_declared_ha"], 4), c.get("forest_parcels") or ""]
                if c.get("section") else
                [c["declared_section"], c["declared_number"], (c["lieu_dit"] + " ; " if c.get("lieu_dit") else "")    # lot G112
                 + "contour dessiné sur la carte, référence déclarée par le rédacteur", fr(c["area_wooded_declared_ha"], 4), c.get("forest_parcels") or ""]
                if c.get("declared_section") else                   # lot G94 : parcelle dessinée, sans référence cadastrale
                ["–", "–", (c.get("number") or "") + (f", {c['lieu_dit']}" if c.get("lieu_dit") else "")
                 + " : parcelle dessinée sur la carte, référence cadastrale à compléter",
                 fr(c["area_wooded_declared_ha"], 4), c.get("forest_parcels") or ""]
                for c in cad if c["commune_name"] == com]
        d.p(f"Commune : {com}", bold=True)
        d.table(["Section", "Numéro", "Lieu-dit", "Surface boisée (ha)", "Parcelle(s) forestière(s)"],
                rows, [1000, 1000, 3200, 1800, 2400], total=["Total", "", "", fr(by_commune[com], 4), ""], num_cols={3})
    d.source(src)
    data_in.add("A1")
    ask("A1", props=at.dates(today), items=["date d'établissement du tableau", "date du dernier engagement DEFI souscrit, ou « aucun »",
               "engagements fiscaux en cours par parcelle (Monichon, IFI…) et date du certificat de la DDT, ou « aucun »"])

    def put_map(name: str) -> dict | None:
        mp = (cartes or {}).get("maps", {}).get(name)
        if not mp or not mp.get("png"):
            return None
        w_cm = d.image(mp["png"], MAP_WIDTH_CM, mp.get("source", ""))
        ground_m = mp["width"] * mp["m_per_px"]
        d.p(f"Échelle graphique sur la carte ; à l'impression sur {fr(w_cm, 1 if round(w_cm, 1) != round(w_cm) else 0)} cm de large, environ 1/"
            f"{fr(round(ground_m / (w_cm / 100), -2), 0)}.", italic=True, align="center")
        d.source(f"IGN, {mp.get('source', '?')} (Géoplateforme, flux WMTS, niveau {mp.get('zoom')}) ; contours : "
                 f"{mp.get('contours') or 'IGN, API Carto cadastre'}"
                 + (f" (sha256 {mp['sha256_unites'][:12]})" if mp.get("sha256_unites") else "")
                 + f" ; composition par l'application le {djma(cartes.get('generated'))}")
        return mp

    h("A2")
    if put_map("localisation"):
        d.p("Contour de la propriété : réunion des parcelles cadastrales de l'annexe 1 (en rouge).")
        data_in.add("A2")
    else:
        ask("A2", ["plan de localisation : chef-lieu des communes, voies d'accès, contour de la propriété (aucune géométrie enregistrée)"])
    h("A3")
    if put_map("parcellaire"):
        d.p("Parcelles cadastrales de l'annexe 1 (section et numéro) sur orthophotographie.")
        data_in.add("A3")
        stands = put_map("peuplements")
        if stands:
            d.p("Parcelles forestières (contour blanc, numéro et surface du PSG) et unités de gestion colorées par type de "
                "peuplement ; surfaces par unité : rubrique 4.4.")
            lack = [f"{k.replace('_', ' ')} : {', '.join(stands[k])}" for k in ("unites_sans_contour", "contours_sans_unite",
                                                                                 "parcelles_sans_contour") if stands.get(k)]
            if lack:
                d.p("Contrôle des contours : " + " ; ".join(lack) + ".", bold=True, color="9C5700")
            import acces_eau as ae
            ask("A3", ["accès, cours et plans d'eau, équipements (à reporter sur le plan ou à décrire)"],
                props=ae.text_a3(acces))                                                   # lot G55
        else:
            ask("A3", ["parcelles forestières ou unités de gestion avec leurs surfaces, carte des peuplements, accès, cours et "
                        "plans d'eau, équipements (contours des unités non enregistrés)"])
    else:
        ask("A3", ["plan particulier au 1/10 000 au moins : nord, limites, accès, cours et plans d'eau, équipements, parcellaire "
                    "avec surfaces, carte des peuplements (contours géoréférencés des unités non enregistrés)"])
    if equipements:
        png = equipment_plan(equipements, equip_units)   # lot G115 : plan des équipements (contours des unités, sans fond)
        if png:
            d.image(png, MAP_WIDTH_CM, "Plan des équipements")
            d.source("contours des unités : fichier de la carte de l'application (Lambert-93) ; équipements dessinés par le rédacteur "
                     "dans l'application ; composition par l'application")
        equipment_table(d, equipements, bool(png))       # lot G112
        data_in.add("A3")
    h("A4")
    ask("A4", ["convention d'ouverture au public, contrat Natura 2000, document nommant le représentant légal, mandat : "
                "à joindre le cas échéant, ou « sans objet »"])

    filled: dict[str, str] = {}
    for rid, _, _ in LEAVES:
        if rid not in data_in and rid not in asked:
            raise SystemExit(f"rubrique sans contenu : {rid}")
        ok, miss = asked[rid] if rid in asked else (0, 0)
        filled[rid] = "rempli" if miss == 0 else ("partiel" if rid in data_in or ok else "a_completer")
    manifest = {
        "proposed": proposed,
        "generator": GENERATOR, "model": MODEL, "property": prop["name"], "period": f"{start}-{end}",
        "inventory_run": inv["run"]["run_id"] if inv else None, "engine_version": inv["run"]["engine_version"] if inv else None,
        "rubrics": {r[0]: filled[r[0]] for r in LEAVES},
        "counts": {s: sum(1 for v in filled.values() if v == s) for s in ("rempli", "partiel", "a_completer")},
        "cadastral_rows": len(cad), "total_wooded_ha": round(tot_wood, 4), "units": len(units),
        "area_checks": {k: round(v, 4) for k, v in checks}, "area_declared_ha": area,
        "strata": sorted(strata),
        "questions": {k: {"rubric": r, "question": q, "answered": k in answers} for k, (r, q) in questions.items()},
        "unknown_answer_keys": sorted(set(answers) - set(questions)),
        "programme": {"rows_ok": len(prog_ok), "rows_rejected": [{"row": r, "reasons": w} for r, w in prog_bad]},
        "propositions": prop_summary,
        **({"srgs_lot": {"itineraires": sylv_rules.get("itineraires") or [], "groupes": sylv_rules.get("groupes") or [],
                         "source": sylv_rules.get("source_document", ""), "reviewed": bool(sylv_rules.get("reviewed"))}}
           if sylv_rules and sylv_rules.get("applied") else {}),     # lot G186 : listes de la fiche de saisie hors Bourgogne
        "heights_lidar": hsum or {},
        "nomenclature": nsum or {},
        **({"stands_described": [r[0].split(" ")[0] for r in stand_rows]} if stand_rows else {}),
        "units_list": [{"code": u["code"], "stand": u.get("stand_type_label") or "", "area": fr(u["area_declared_ha"], 2)} for u in units],
        "stations": {"assigned": len(st_ok), "rejected": [{"unit": c, "reason": w} for c, w in st_bad]},
        "station_guide": ({"guide": station_guide.get("guide"), "units": [str(x["unit"]) for x in station_guide["units"]],
                           "verified_by_user": g_verified, "verified_units": sorted(g_used, key=_num_key) if g_verified else [],
                           "verified_in_file": bool(station_guide.get("verified_by_user")),
                           "releve_sha256": station_guide.get("releve_sha256"),
                           "verification_issues": g_issues} if station_guide else {}),
        "flora": {"rows_ok": len(flora_ok), "rows_rejected": [{"row": r, "reason": w} for r, w in flora_bad],
                  "units_covered": sorted(flora_units, key=lambda c: unit_order.get(c, 999)), "units_missing": no_flora,
                  "rows_uncertain_unit": sum(1 for r in flora_ok if r.get("units_possible")),
                  "winter_dates": winter,
                  **({"rows_with_latin_name": n_ref} if (n_ref := sum(1 for r in flora_ok if r.get("ref"))) else {})},
        "coherence": {"alerts": coh_res["alerts"], "to_review": coh_res["to_review"],
                      "by_kind": {k: sum(1 for x in coh_res["items"] if x["kind"] == k) for k in ("essence", "objectif", "densite", "programme")}},
        "soil": {"rows_ok": len(soil_ok), "rows_rejected": [{"row": r, "reason": w} for r, w in soil_bad],
                 "units_covered": sorted({r["unit"] for r in soil_ok if not r.get("units_possible")}, key=lambda c: unit_order.get(c, 999)),
                 "rows_uncertain_unit": sum(1 for r in soil_ok if r.get("units_possible"))},
    }
    return d, manifest


def owner_from_answer(ans: str | None) -> str | None:
    """Lot G84 : nom du propriétaire pour la page de garde, d'après la réponse 1.1 (« Prénom Nom 0600000000 » →
    « Prénom Nom ») : on retire seulement téléphone, courriel et ce qui suit une virgule ou un point-virgule."""
    if not ans or not ans.strip():
        return None
    t = re.split(r"[,;\n]", ans.strip())[0]
    t = re.sub(r"\S+@\S+", "", t)
    t = re.sub(r"(?:\+33|0)[\d .]{8,}", "", t)
    t = re.sub(r"(?:,?\s*n[ée]e?\s+le)?\s*\b\d{1,2}/\d{1,2}/\d{4}\b.*$", "", t)   # lot G183 : date de naissance retirée du nom
    t = re.sub(r"^propriétaires?\s*:\s*", "", t.strip(), flags=re.I)
    t = t.strip(" .-—:")
    return t or None


CNPF_SIGNATURE = [           # formulaire de PSG du CNPF, version 2026 (data/reference/cnpf-psg-2026, textes.txt, l. 53-67)
    "Je demande l'agrément de ce plan simple de gestion au titre du Code Forestier",
    "Je demande qu'une copie de l'agrément soit envoyée au gestionnaire qui a établi le PSG",
]
CNPF_L122 = [
    "Natura 2000 (code de l'environnement, article L.414-4 et suivants)",
    "Forêt de protection (code forestier, articles L.141-1 et suivants)",
    "Site inscrit (code de l'environnement, article L.341-1)",
    "Site classé (code de l'environnement, articles L.341-2 et suivants)",
    "Monument historique classé, inscrit et périmètre de protection d'un monument historique (code du patrimoine, articles L.621-1 et suivants)",
    "Site patrimonial remarquable (code du patrimoine, articles L.631-1 et suivants)",
    "Réserve naturelle (code de l'environnement, articles L.332-1 et suivants)",
    "Arrêté préfectoral de protection de biotopes (code de l'environnement, articles L.411-1 et suivants)",
]


def signature_block(d: "Doc", owner: str | None, l122_answer: str | None) -> None:
    """Lot G84 : page de signature reprenant le texte du formulaire du CNPF (2026). Les cases sont à cocher à la main,
    sauf L.122-7/8 laissées vides quand la fiche répond « aucun / pas d'agrément »."""
    d.p("☐ " + CNPF_SIGNATURE[0] + ".")
    d.p("☐ " + CNPF_SIGNATURE[1] + ".")
    d.p("Ma forêt étant concernée par des réglementations spécifiques, je demande également l'agrément de ce plan simple de "
        "gestion au titre des articles L.122-7/8 du code forestier pour la ou les réglementation(s) suivante(s) :")
    for x in CNPF_L122:
        d.p("☐ " + x, style="ListeTiret")
    d.p("Le : ……………………………………………   À : ……………………………………………")
    d.p("Nom(s), prénom(s), signature(s) et qualité du ou des propriétaire(s)* ou du représentant légal (joindre le document "
        "nommant le représentant légal ou l'extrait K-bis), ou du mandataire (joindre le mandat) :")
    d.p(owner or "", bold=True)
    for _ in range(4):
        d.p("", style="Espace")
    d.p("* En cas d'indivision et en absence d'un mandataire, le PSG doit être signé par les indivisaires représentant au "
        "moins les 2/3 des biens indivis. En cas de nue-propriété/usufruit et en absence d'un mandataire, le PSG doit être "
        "signé par chaque usufruitier et nu-propriétaire.", italic=True, size=18)
    d.source("formulaire de PSG du CNPF, version 2026, page de signature")


def notes_path(path: str) -> str:
    """Lot G84 : fichier des sources et notes du PSG, à côté du PSG (« …_brouillon.docx » → « …_brouillon_notes.docx »)."""
    return path[:-5] + "_notes.docx" if path.lower().endswith(".docx") else path + "_notes.docx"


def write_docx(doc: Doc, path: str) -> None:
    comp = doc.companion()
    if comp is not None:
        _write_one(comp, notes_path(path))
    _write_one(doc, path)


def _write_one(doc: Doc, path: str) -> None:
    doc.finish()
    footer = escape(doc.footer) if doc.footer else f"BROUILLON généré par l'application ({GENERATOR}), non validé"
    img_rels = "".join(f'<Relationship Id="rIdImg{i}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" '
                       f'Target="media/{name}"/>' for i, (name, _) in enumerate(doc.media, 1))
    parts = [("[Content_Types].xml", CONTENT_TYPES), ("_rels/.rels", ROOT_RELS),
             ("word/_rels/document.xml.rels", DOC_RELS.replace("</Relationships>", img_rels + "</Relationships>")),
             ("word/document.xml", doc.xml()),
             ("word/styles.xml", STYLES), ("word/footer1.xml", FOOTER.replace("{footer}", footer))]
    parts += [(f"word/media/{name}", data) for name, data in doc.media]
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        for name, data in parts:
            info = zipfile.ZipInfo(name, ZIP_DATE)
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, data if isinstance(data, bytes) else data.encode("utf-8"))


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--reconstruction", required=True)
    ap.add_argument("--inventory", help="dossier contenant db4c_runs.csv et db4c_results.csv (absent : forêt sans inventaire)")
    ap.add_argument("--decisions", help="dc301.json (décisions enregistrées)")
    ap.add_argument("--out", required=True)
    ap.add_argument("--manifest")
    ap.add_argument("--answers", help="fiche de saisie remplie (psg_form.py)")
    ap.add_argument("--relief", help="relief.json produit par relief.py summarize")
    ap.add_argument("--geologie", help="geologie.json produit par geologie.py")
    ap.add_argument("--climat", help="climat.json produit par climat.py")
    ap.add_argument("--cartes", help="dossier produit par cartes.py (cartes.json et PNG)")
    ap.add_argument("--enjeux", help="enjeux.json produit par enjeux.py summarize")
    ap.add_argument("--regles-srgs", help="règles du SRGS (JSON, tooling/psg/regles_srgs_bfc_2023.json)")
    ap.add_argument("--station-guide", help="relevé des tableaux de choix des essences du guide de stations (JSON, hors Git)")
    ap.add_argument("--groupes-indicateurs", help="groupes d'espèces indicatrices du guide de stations (JSON, hors Git ; lot G75)")
    ap.add_argument("--hauteurs", help="hauteurs LiDAR par unité (JSON produit par hauteurs_lidar.py summarize)")
    ap.add_argument("--correction-auto", action="store_true",
                    help="lot G84 : corriger seul l'orthographe des réponses en mode automatique (Grammalecte, s'il est installé)")
    ap.add_argument("--placettes", help="synthèse des placettes du téléphone (placettes_synthese.py, lot G51, hors Git)")
    ap.add_argument("--equip-unites", help="contours des unités en Lambert-93 (GeoJSON, propriété « unite ») pour le plan des "
                    "équipements (lot G115)")
    ap.add_argument("--equipements", help="équipements dessinés dans l'application (equipements.json, lot G112, hors Git)")
    ap.add_argument("--acces", help="accès et cours d'eau de la BD TOPO (acces_eau.py, lot G55, hors Git)")
    ap.add_argument("--region", help="rubrique 2.1 rédigée par region_forestiere.py (JSON, lot G49, hors Git)")
    ap.add_argument("--nomenclature", help="classement des unités dans la nomenclature du formulaire (JSON, lot G14, hors Git)")
    a = ap.parse_args(argv)
    recon = json.load(open(a.reconstruction, encoding="utf-8"))
    inv = load_inventory(a.inventory) if a.inventory else None
    decisions = json.load(open(a.decisions, encoding="utf-8")).get("decisions", []) if a.decisions else []
    answers, asrc, programme, stations, itins = {}, "fiche de saisie", None, None, None
    redaction = {}
    flora = soil = gcheck = stands = wishes = wish_lines = None
    if a.answers:
        import hashlib
        from psg_form import (read_answers, read_flora, read_guide_check, read_itineraries, read_programme, read_soil,
                              read_stands, read_stations)
        answers = read_answers(a.answers)
        from psg_form import read_redaction
        redaction = read_redaction(a.answers)
        programme = read_programme(a.answers)
        stations = read_stations(a.answers)
        itins = read_itineraries(a.answers)
        flora, soil, gcheck = read_flora(a.answers), read_soil(a.answers), read_guide_check(a.answers)
        stands = read_stands(a.answers)
        from psg_form import read_wishes
        wishes = read_wishes(a.answers)        # lot G59 : sert à rédiger, jamais imprimé tel quel
        from psg_form import read_wish_lines
        wish_lines = read_wish_lines(a.answers)
        asrc = f"fiche de saisie {os.path.basename(a.answers)}, sha256 {hashlib.sha256(open(a.answers, 'rb').read()).hexdigest()[:12]}"
    relief = json.load(open(a.relief, encoding="utf-8")) if a.relief else None
    geol = json.load(open(a.geologie, encoding="utf-8")) if a.geologie else None
    clim = json.load(open(a.climat, encoding="utf-8")) if a.climat else None
    maps = None
    if a.cartes:
        maps = json.load(open(os.path.join(a.cartes, "cartes.json"), encoding="utf-8"))
        for mp in maps["maps"].values():
            mp["png"] = open(os.path.join(a.cartes, mp["file"]), "rb").read()
    sguide = None
    if a.station_guide:
        import hashlib
        raw = open(a.station_guide, "rb").read()
        sguide = json.loads(raw.decode("utf-8"))
        sguide["releve_sha256"] = hashlib.sha256(raw).hexdigest()
    if sguide:
        sguide.setdefault("citation", "Parc naturel régional du Morvan, guide pour l'identification des stations et le choix des "
                          "essences dans le Morvan (2015)" if sguide.get("guide") == "fr-stations-morvan-2015" else sguide.get("guide"))
        if sguide.get("guide") == "fr-stations-morvan-2015":
            sguide.setdefault("scope_warning", "« hors aire de validité du guide (analogie, décision DC3-01 du 2026-12-10) » : "
                              "Châtel-Moron et Sainte-Hélène ne figurent pas dans la liste de communes du guide.")
    enj = json.load(open(a.enjeux, encoding="utf-8")) if a.enjeux else None
    srules = json.load(open(a.regles_srgs, encoding="utf-8")) if a.regles_srgs else None
    hts = json.load(open(a.hauteurs, encoding="utf-8")) if a.hauteurs else None
    nom = None
    if a.nomenclature:
        import hashlib
        raw = open(a.nomenclature, "rb").read()
        nom = json.loads(raw.decode("utf-8"))
        nom["_file"], nom["_sha256"] = os.path.basename(a.nomenclature), hashlib.sha256(raw).hexdigest()
    woody = []
    try:
        import flore_ref
        woody = [next((n for n in e["fr"] if not n.startswith("[")), "") for e in flore_ref.load_reference(None)
                 if e["part"] != "herbacées"]
    except (OSError, ValueError, KeyError):
        woody = []
    doc, manifest = build(recon, inv, decisions, answers, asrc, programme, relief, geol, clim, maps, stations, sguide, enj,
                          srules, itins, hts, flora, soil, gcheck, nom, stands, woody, redaction,
                          json.load(open(a.region, encoding="utf-8")) if a.region else None,
                          placettes=json.load(open(a.placettes, encoding="utf-8")) if a.placettes else None,
                          acces=json.load(open(a.acces, encoding="utf-8")) if a.acces else None,
                          equipements=(json.load(open(a.equipements, encoding="utf-8")).get("items") or []) if a.equipements else None,
                          equip_units=json.load(open(a.equip_unites, encoding="utf-8")) if a.equip_unites else None, wishes=wishes, wish_lines=wish_lines,
                          indicator_groups=(json.load(open(a.groupes_indicateurs, encoding="utf-8"))
                                            if a.groupes_indicateurs else None), autocorrect=a.correction_auto,
                          station_walk=(__import__("flore_ref").station_key_walk(a.groupes_indicateurs, os.path.join(
                              os.path.dirname(os.path.abspath(a.answers)), "cle_stations.json")) if a.groupes_indicateurs and a.answers else None))
    if manifest["unknown_answer_keys"]:
        raise SystemExit(f"fiche de saisie : clés inconnues {manifest['unknown_answer_keys']} (fiche d'une autre version ?)")
    write_docx(doc, a.out)
    if a.manifest:
        json.dump(manifest, open(a.manifest, "w", encoding="utf-8"), ensure_ascii=False, indent=2)
    print(json.dumps(manifest["counts"], ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
