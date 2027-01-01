#!/usr/bin/env python3
"""Fiche de saisie du PSG (lots PSG-G2, PSG-G3) : classeur Excel à remplir par le propriétaire ou le gestionnaire,
relu par le générateur (`build_psg_docx.py --answers`).

- Feuille « Saisie » (G2) : Clé | Rubrique | Question | Réponse, puis (G49) Mode dans le PSG (automatique, manuel ou
  corrigé ; vide = automatique) | Texte pour le PSG (seulement en mode corrigé). Voir redaction.py.
- Feuilles « Coupes » et « Travaux » (G3, séparées en G7b à la demande de l'utilisateur) : une ligne par coupe, une ligne
  par travaux ; listes proposées (lexique de la notice CNPF), une autre valeur reste acceptée. Une ancienne fiche avec
  une feuille « Programme » unique reste lue.
- Feuille « Stations » (G6) : unité stationnelle attribuée par le rédacteur à chaque unité de gestion.
- Feuilles « Flore » et « Sol » (G12) : observations de la visite de terrain, une ligne par espèce notée et une ligne par
  sondage à la tarière, telles qu'écrites par l'observateur (l'application ne les interprète pas).
- Feuille « Vérification guide » (G12) : relevé des tableaux d'essences du guide de stations (lecture IA), à cocher par le
  rédacteur unité par unité ; le relevé n'est tenu pour vérifié que si toutes les lignes portent « oui » sans correction.
- Feuille « Peuplements » (G17, facultative) : description de chaque type de peuplement demandée par la rubrique 4.3
  (essences, structure, âge, qualité, vigueur, état sanitaire…), strate d'inventaire correspondante et source de chaque case.

Bibliothèque standard uniquement.

  python tooling/psg/psg_form.py --manifest MANIFEST.json --out FICHE.xlsx [--prefill ANCIENNE_FICHE.xlsx]
         [--station-guide RELEVE.json]
"""
from __future__ import annotations

import argparse
import datetime
import html
import json
import os
import re
import sys
import zipfile
from xml.sax.saxutils import escape

FORM_VERSION = "psg-g12@2"
ZIP_DATE = (2026, 1, 1, 0, 0, 0)
HEADER = ["Clé", "Rubrique", "Question", "Réponse"]
HEADER_PSG = ["Mode dans le PSG", "Texte pour le PSG (mode corrigé)"]      # lot G49
PSG_MODES = ["automatique", "manuel", "corrigé"]
INTRO = ("Fiche de saisie du PSG ({version}). Remplir uniquement la colonne Réponse. Laisser vide ce qui n'est pas connu : "
         "la rubrique restera « À COMPLÉTER ». Écrire « sans objet » quand la question ne concerne pas la forêt. "
         "Ne pas modifier la colonne Clé. Les coupes et les travaux se saisissent dans les feuilles « Coupes » et « Travaux ». "
         "Colonne Mode : automatique (l'application met la réponse en forme), manuel (réponse reprise telle quelle) ou corrigé "
         "(le texte de la dernière colonne va dans le PSG).")

# Feuille « Programme » : (en-tête, largeur, champ)
PROG_COLS = [
    ("Année", 8, "year"),
    ("Parcelle ou unité de gestion", 14, "unit"),
    ("Nature de la coupe", 30, "cut"),
    ("Surface de la coupe (ha)", 11, "cut_ha"),
    ("Taux de prélèvement", 14, "rate"),
    ("Travaux", 30, "work"),
    ("Surface des travaux (ha)", 11, "work_ha"),
    ("Soumis à OLD (oui/non)", 10, "old"),
    ("Infrastructure et périmètre OLD", 24, "old_infra"),
    ("Observations", 40, "obs"),
]
CUT_COLS = [
    ("Année", 8, "year"),
    ("Parcelle ou unité de gestion", 14, "unit"),
    ("Nature de la coupe", 30, "cut"),
    ("Surface de la coupe (ha)", 11, "cut_ha"),
    ("Taux de prélèvement", 16, "rate"),
    ("Soumis à OLD (oui/non)", 10, "old"),
    ("Infrastructure et périmètre OLD", 24, "old_infra"),
    ("Observations", 40, "obs"),
]
WORK_COLS = [
    ("Année", 8, "year"),
    ("Parcelle ou unité de gestion", 14, "unit"),
    ("Nature des travaux", 30, "work"),
    ("Surface des travaux (ha)", 11, "work_ha"),
    ("Observations", 50, "obs"),
]
CUT_INTRO = ("Une ligne par coupe. Année comprise dans la période du PSG ; parcelle forestière ou unité de gestion telle "
             "qu'écrite dans le PSG (ex. 3 ou 3-T5) ; surface en hectares. Liste proposée d'après le lexique de la notice CNPF : "
             "une autre nature reste acceptée.")
WORK_INTRO = ("Une ligne par opération de travaux. Année comprise dans la période du PSG ; parcelle forestière ou unité de "
              "gestion ; surface en hectares. Liste proposée d'après le lexique de la notice CNPF : une autre nature reste acceptée.")
PROG_INTRO = ("Une ligne par intervention. Année comprise dans la période du PSG ; parcelle forestière ou unité de gestion "
              "telle qu'écrite dans le PSG (ex. 3 ou 3-T5) ; surfaces en hectares. Listes proposées d'après le lexique de la "
              "notice CNPF : une autre nature reste acceptée.")
# Lexique de la notice PSG du CNPF (2016, p. 4) et des tableaux de coupes et travaux (2026).
ST_COLS = [  # (en-tête, largeur, champ)
    ("Unité de gestion", 16, "unit"),
    ("Type de peuplement", 30, "stand"),
    ("Surface déclarée (ha)", 12, "area"),
    ("N° d'unité stationnelle du guide", 16, "station"),
    ("Objectif prépondérant", 22, "objective"),
    ("Observations (relevés qui justifient la station)", 50, "obs"),
]
OBJECTIVES = ["production ligneuse", "valeur patrimoniale"]
IT_COLS = [  # (en-tête, largeur, champ) — feuille « Itinéraires » (G8)
    ("Unité de gestion", 16, "unit"),
    ("Type de peuplement", 28, "stand"),
    ("Surface déclarée (ha)", 11, "area"),
    ("Classe SRGS du peuplement actuel", 14, "classe"),
    ("Itinéraire SRGS (n° de fiche)", 12, "itineraire"),
    ("Groupe d'essences (rotations)", 30, "groupe"),
    ("Année de la dernière coupe", 11, "derniere_coupe"),
    ("Tiges d'avenir par ha (estimation)", 12, "tiges_avenir"),
    ("Surface terrière des arbres de qualité ou de futaie (m²/ha)", 14, "g"),
    ("Observations", 40, "obs"),
    ("Justification des écarts au SRGS (reprise dans le PSG)", 50, "justif"),   # lot G112 : colonne finale facultative
]
IT_CLASSES = ["FRE", "PEU", "FIR", "MFT", "TAS/TAF", "ACC", "TNU"]
IT_ITINERARIES = ["1.1", "1.2", "1.3", "1.4", "2.1", "2.2", "2.3", "2.4", "3.1", "3.2", "3.3", "3.4", "4.1", "4.2", "4.3.1",
                  "4.3.2", "4.4", "4.5", "5.1", "5.2", "5.3", "5.4", "5.5.1", "5.5.2", "5.6", "6.1", "6.2", "6.3", "6.4",
                  "6.5", "6.6", "7.0", "8.1", "8.2", "9.0"]
IT_GROUPS = ["chênes autochtones", "châtaignier, robinier, aulne, feuillus précieux, chêne rouge, hêtre",
             "douglas, mélèzes, sapin, épicéa", "pins, cèdre"]
# Lot G186 : région dont les règles viennent d'un autre schéma que celui de Bourgogne-Franche-Comté (pas de matrice)
IT_INTRO_LOT = ("Une ligne par unité de gestion (colonnes A à C préremplies). Itinéraire : liste relevée par l'application dans le "
                "schéma régional de gestion sylvicole de la région, non relue par le propriétaire ; un autre traitement peut être "
                "écrit en clair. Groupe d'essences : seulement quand la rotation en dépend (taillis, futaie irrégulière). Année de "
                "la dernière coupe : une année, « 2015 au plus tard » si seule une borne est connue, ou « jamais ». Justification : "
                "reprise dans le PSG.")
IT_INTRO = ("Une ligne par unité de gestion (colonnes A à C préremplies). Classe du peuplement actuel et itinéraire : matrice des "
            "possibilités du SRGS (p. 72-73) ; groupe d'essences : seulement pour la futaie régulière (fiches 1.1 et 1.2). "
            "Année de la dernière coupe : une année, « 2015 au plus tard » si seule une borne est connue, ou « jamais » si le "
            "peuplement n'a jamais été coupé ni éclairci. Tiges d'avenir : un nombre, ou « au moins 30 » si seul un minimum est sûr. "
            "L'application propose les coupes à partir de ces données et des règles du SRGS que vous avez validées.")
ST_INTRO = ("Une ligne par unité de gestion (colonnes A à C préremplies, ne pas les modifier). Indiquez le numéro de l'unité "
            "stationnelle du guide de stations que VOUS attribuez à l'unité (clé du guide, relevés de sol et de flore) et "
            "l'objectif prépondérant ; laissez vide si la station n'est pas encore déterminée.")

# Feuilles « Flore » et « Sol » (G12) : observations de terrain, saisies telles qu'écrites.
FL_COLS = [
    ("Unité de gestion", 14, "unit"),
    ("Date du relevé (AAAA-MM-JJ)", 13, "date"),
    ("Observateur", 18, "observer"),
    ("Strate", 13, "layer"),
    ("Espèce (nom tel qu'observé)", 32, "species"),
    ("Nom latin (liste de référence)", 30, "ref"),
    ("Abondance", 12, "abundance"),
    ("Observations", 40, "obs"),
]
# Feuille « Flore » des fiches antérieures au lot G18 (sans la colonne du nom latin) : relue, la colonne manquante restant vide.
FL_COLS_G12 = [c for c in FL_COLS if c[2] != "ref"]
FL_LAYERS = ["arborescente", "arbustive", "herbacée", "muscinale"]
FL_ABUNDANCE = ["rare", "présente", "abondante", "dominante"]
FL_INTRO = ("Une ligne par espèce notée dans une unité de gestion (si vous ne savez plus laquelle : « 1-T3 ou 2-T3 », le relevé "
            "n'est alors compté pour aucune). Date au format AAAA-MM-JJ. Nom de l'espèce tel que vous "
            "l'avez reconnu (nom français ou latin) : l'application le reprend sans le corriger ni l'interpréter. Nom latin : celui "
            "de la liste de référence quand l'espèce y a été choisie à l'écran (sinon vide). Listes de strate "
            "et d'abondance proposées, une autre valeur reste acceptée.")
SO_COLS = [
    ("Unité de gestion", 14, "unit"),
    ("Date du sondage (AAAA-MM-JJ)", 13, "date"),
    ("Observateur", 16, "observer"),
    ("N° du sondage", 9, "sounding"),
    ("Position topographique", 16, "topo"),
    ("Pente (%)", 8, "slope"),
    ("Exposition", 9, "aspect"),
    ("Profondeur atteinte (cm)", 11, "depth"),
    ("Cause de l'arrêt", 16, "stop"),
    ("Charge en cailloux", 13, "stones"),
    ("Litière et humus", 18, "litter"),
    ("Texture en surface", 16, "tex_top"),
    ("Texture en profondeur", 16, "tex_deep"),
    ("Taches ocre-rouille dès (cm)", 11, "rust_cm"),
    ("Teinte gris-bleu ou noirâtre dès (cm)", 11, "grey_cm"),
    ("Effervescence à l'acide", 13, "hcl"),
    ("Observations", 36, "obs"),
]
SO_NUMERIC = ("slope", "depth", "rust_cm", "grey_cm")
SO_TOPO = ["plateau", "haut de versant", "mi-versant", "bas de versant", "fond de vallon", "replat"]
SO_ASPECT = ["N", "NE", "E", "SE", "S", "SO", "O", "NO", "sans objet (terrain plat)"]
SO_STOP = ["roche", "cailloux", "sol compact ou sec", "longueur de la tarière"]
SO_STONES = ["nulle", "faible", "moyenne", "forte"]
SO_HCL = ["non testée", "aucune", "faible", "vive"]
SO_INTRO = ("Une ligne par sondage à la tarière (ou fosse) ; unité incertaine : « 1-T3 ou 2-T3 ». Date au format AAAA-MM-JJ ; "
            "profondeurs en centimètres depuis la "
            "surface ; laisser vide une case non observée (taches ou teinte : vide si absentes, écrire la profondeur sinon). "
            "Textures telles qu'estimées au toucher : l'application les reprend sans les classer. Listes proposées, une autre "
            "valeur reste acceptée.")
# Feuille « Vérification guide » (G12) : relevé des tableaux d'essences, lecture IA, à vérifier par le rédacteur.
GV_COLS = [
    ("Unité stationnelle", 10, "unit"),
    ("Intitulé", 28, "title"),
    ("Page imprimée", 8, "page"),
    ("Production : conseillées", 26, "cons"),
    ("Production : possibles", 22, "poss"),
    ("Production : à éviter", 20, "avoid"),
    ("Valeur patrimoniale : conseillées", 26, "patri"),
    ("Notes du tableau", 26, "notes"),
    ("Conforme au guide (oui/non)", 11, "ok"),
    ("Correction à apporter", 34, "fix"),
]
GV_INTRO = ("Relevé des tableaux de choix des essences du guide « {guide} » fait par lecture visuelle de l'assistant (lecture IA), "
            "fichier {file} sha256 {sha}. Comparez chaque ligne au guide papier ou PDF à la page indiquée et écrivez « oui » si "
            "elle est conforme, sinon « non » et la correction. Le relevé n'est tenu pour vérifié que si toutes les lignes portent "
            "« oui » sans correction. Usage personnel : ne pas diffuser cette feuille hors du poste (ouvrage protégé).")

# Feuille « Souhaits » (G59, facultative) : ce que veut le propriétaire ou le gestionnaire, unité par unité. Texte libre,
# repris tel quel dans le PSG ; l'application n'en déduit ni taux ni volume.
SH_COLS = [
    ("Unité de gestion", 14, "unit"),
    ("Objectif de l'unité", 26, "objective"),
    ("Essences à favoriser", 26, "favour"),
    ("Essences à introduire (plantation, enrichissement)", 26, "introduce"),
    ("Coupes souhaitées (nature, période, intensité)", 34, "cuts"),
    ("Travaux souhaités (séparés par « ; »)", 34, "works"),
    ("Quand faire ces travaux (années, « après chaque coupe », « l'année suivant chaque coupe »)", 26, "works_when"),
    ("À éviter, contraintes", 26, "avoid"),
    ("Observations", 30, "obs"),
    # lot G72 : colonnes ajoutées en fin de feuille, facultatives (une fiche plus ancienne reste lisible)
    ("Les interventions viseront à (buts séparés par « ; »)", 34, "aims"),
    ("Rotation souhaitée (ans)", 14, "rotation"),
    ("Diamètre d'exploitation visé (par essence)", 26, "diameters"),
]
SH_OPTIONAL = 3
SH_OBJECTIVES = ["production de bois d'œuvre", "production de bois de chauffage", "biodiversité, libre évolution", "chasse",
                 "agrément, paysage", "accueil du public", "protection des sols ou de l'eau"]
SH_WHEN = ["après chaque coupe", "l'année suivant chaque coupe"]
SH_INTRO = ("Une ligne par unité de gestion : ce que vous voulez pour cette unité. L'application le reprend tel quel dans le PSG "
            "(rubriques 4.2, 5.1, 5.5) et propose d'inscrire au programme les travaux souhaités, aux années indiquées.")

# Feuille « Souhaits programme » (G60, facultative) : coupes et travaux voulus, en lignes structurées, d'où l'application
# tire le calendrier sans interpréter de phrase. Une ligne = une nature pour une unité.
SP_COLS = [
    ("Unité de gestion", 14, "unit"),
    ("Coupe ou travaux", 12, "kind"),
    ("Nature", 30, "nature"),
    ("Première année", 10, "start"),
    ("Ou : nombre d'années après chaque coupe souhaitée", 14, "after_cut"),
    ("Pendant (années de suite)", 10, "years"),
    ("Puis tous les (années)", 10, "every"),
    ("Taux de prélèvement (%)", 10, "rate"),
    ("Observations", 30, "obs"),
]
SP_KINDS = ["coupe", "travaux"]
SP_INTRO = ("Une ligne par coupe ou par travail voulu sur une unité. Coupe : première année, puis tous les N ans si elle se "
            "répète. Travaux : première année, ou N ans après chaque coupe souhaitée de l'unité ; « pendant » = nombre "
            "d'années de suite. L'application en tire les lignes des feuilles Coupes et Travaux.")


def wish_schedule(lines: list[dict[str, str]], start: int, end: int,
                  programme_cuts: list[dict] | None = None) -> tuple[list[dict], list[dict], list[str]]:
    """Lot G60 : calendrier tiré des lignes structurées, sans interprétation. Renvoie (coupes, travaux, erreurs) ; chaque
    coupe ou travail porte unit, year, nature, rate (coupes), why. Aucune année hors de [start, end]."""
    def num(v: str, what: str, i: int, errs: list) -> int | None:
        v = (v or "").strip()
        if not v:
            return None
        if not v.isdigit():
            errs.append(f"ligne {i} : {what} « {v} » n'est pas un nombre entier")
            return None
        return int(v)
    errs: list[str] = []
    cuts, works = [], []
    for i, r in enumerate(lines, 1):
        if (r.get("kind") or "").strip() != "coupe":
            continue
        y0, ev = num(r.get("start"), "première année", i, errs), num(r.get("every"), "répétition", i, errs)
        if y0 is None:
            if not (r.get("start") or "").strip():
                errs.append(f"ligne {i} : coupe sans première année")
            continue
        ys = list(range(y0, end + 1, ev)) if ev else [y0]
        for y in ys:
            if start <= y <= end:
                cuts.append({"unit": r["unit"], "year": y, "nature": r["nature"].strip(), "rate": (r.get("rate") or "").strip(),
                             "why": "" if y == y0 else f"répétition tous les {ev} ans depuis {y0}"})
    cut_years: dict[str, list[int]] = {}
    for c in cuts:
        cut_years.setdefault(c["unit"], []).append(c["year"])
    for c in programme_cuts or []:        # G61 : sans coupe souhaitée sur l'unité, les coupes du programme servent de repère
        y = str(c.get("year") or "").strip()
        if c.get("unit") and y.isdigit() and not any(w["unit"] == c["unit"] for w in cuts):
            cut_years.setdefault(c["unit"], []).append(int(y))
    for i, r in enumerate(lines, 1):
        if (r.get("kind") or "").strip() != "travaux":
            continue
        y0, ac = num(r.get("start"), "première année", i, errs), num(r.get("after_cut"), "années après coupe", i, errs)
        n, ev = num(r.get("years"), "durée", i, errs) or 1, num(r.get("every"), "répétition", i, errs)
        if y0 is None and ac is None:
            errs.append(f"ligne {i} : travaux sans première année ni délai après coupe")
            continue
        if y0 is None and not cut_years.get(r["unit"]):
            errs.append(f"ligne {i} : « après chaque coupe » mais aucune coupe sur {r['unit']} (ni souhaitée ni au programme)")
            continue
        anchors = ([(y0, "")] + ([(y, f"répétition tous les {ev} ans") for y in range(y0 + ev, end + 1, ev)] if ev else [])
                   if y0 is not None else [(c + ac, f"{ac} an{'s' if ac > 1 else ''} après la coupe de {c}" if ac else
                                            f"année de la coupe de {c}") for c in sorted(cut_years[r["unit"]])])
        seen = set()
        for a, why in anchors:
            for k in range(n):
                y = a + k
                if start <= y <= end and y not in seen:
                    seen.add(y)
                    works.append({"unit": r["unit"], "year": y, "nature": r["nature"].strip(),
                                  "why": why + (f" (année {k + 1} sur {n})" if n > 1 else "")})
    return cuts, works, errs


# Feuille « Peuplements » (G17) : une ligne par type de peuplement ; cases en texte libre, sources écrites case par case.
PE_COLS = [
    ("Code du type", 9, "code"),
    ("Type de peuplement", 26, "label"),
    ("Strate d'inventaire", 24, "stratum"),
    ("Essences principales", 28, "species"),
    ("Accompagnement", 28, "companion"),
    ("Structure (petits, moyens, gros bois)", 20, "structure"),
    ("Âge ou stade", 16, "age"),
    ("Qualité", 16, "quality"),
    ("Vigueur", 14, "vigour"),
    ("État sanitaire", 26, "health"),
    ("Régénération", 18, "regen"),
    ("Sous-étage", 16, "understorey"),
    ("Observations", 40, "obs"),
    ("Sources des cases", 44, "sources"),
]
PE_INTRO = ("Une ligne par type de peuplement (rubrique 4.3 du formulaire : structure, richesse, âge ou stade, qualité, vigueur, "
            "état sanitaire). Texte libre ; une case non observée reste vide. Strate d'inventaire : nom exact de la strate dont les "
            "mesures décrivent ce type (vide s'il n'est pas inventorié). « Sources des cases » : « case : source » séparés par « ; » "
            "(exemple « species : ancien PSG ; understorey : propriétaire »).")

CUT_TYPES = ["Coupe rase de taillis", "Éclaircie de taillis", "Coupe de balivage", "Coupe de balivage intensif",
             "Éclaircie préparatoire à la conversion (EPC)", "Coupe jardinatoire", "Coupe d'éclaircie",
             "Coupe de régénération", "Coupe de transformation", "Coupe dans la réserve", "Coupe rase"]
WORK_TYPES = ["Plantation en plein", "Enrichissement", "Complément de régénération", "Regarni",
              "Dégagement de régénération", "Dégagement de plantation", "Dépressage", "Taille de formation et/ou élagage",
              "Débroussaillement (OLD)"]


def col(i: int) -> str:
    return "ABCDEFGHIJKLMNOPQRSTUVWXYZ"[i]


def _cell(ref: str, text: str, style: int) -> str:
    if text == "":
        return f'<c r="{ref}" s="{style}"/>'
    return f'<c r="{ref}" s="{style}" t="inlineStr"><is><t xml:space="preserve">{escape(text)}</t></is></c>'


def _sheet(widths: list[int], rows_xml: list[str], ncols: int, header_row: int, last_row: int, extra: str = "") -> str:
    lastc = col(ncols - 1)
    cols = "".join(f'<col min="{i + 1}" max="{i + 1}" width="{w}" customWidth="1"/>' for i, w in enumerate(widths))
    return ('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
            '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
            'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
            f'<sheetViews><sheetView workbookViewId="0"><pane ySplit="{header_row}" topLeftCell="A{header_row + 1}" '
            'activePane="bottomLeft" state="frozen"/></sheetView></sheetViews>'
            f'<cols>{cols}</cols><sheetData>{"".join(rows_xml)}</sheetData>'
            f'<autoFilter ref="A{header_row}:{lastc}{last_row}"/>'
            f'<mergeCells count="2"><mergeCell ref="A1:{lastc}1"/><mergeCell ref="A2:{lastc}2"/></mergeCells>'
            f'{extra}</worksheet>')


STYLES = ('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
          '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
          '<fonts count="3"><font><sz val="10"/><name val="Calibri"/></font><font><b/><sz val="10"/><name val="Calibri"/></font>'
          '<font><b/><sz val="13"/><color rgb="FF2E4A1F"/><name val="Calibri"/></font></fonts>'
          '<fills count="4"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill>'
          '<fill><patternFill patternType="solid"><fgColor rgb="FFD9E2D0"/></patternFill></fill>'
          '<fill><patternFill patternType="solid"><fgColor rgb="FFFFF2CC"/></patternFill></fill></fills>'
          '<borders count="2"><border/><border><left style="thin"><color rgb="FF8FA67F"/></left><right style="thin"><color rgb="FF8FA67F"/></right>'
          '<top style="thin"><color rgb="FF8FA67F"/></top><bottom style="thin"><color rgb="FF8FA67F"/></bottom></border></borders>'
          '<cellStyleXfs count="1"><xf/></cellStyleXfs><cellXfs count="6">'
          '<xf/>'
          '<xf fontId="2" applyFont="1"/>'
          '<xf borderId="1" applyBorder="1" applyAlignment="1"><alignment wrapText="1" vertical="top"/></xf>'
          '<xf fontId="1" fillId="2" borderId="1" applyFont="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment wrapText="1" vertical="top"/></xf>'
          '<xf fontId="0" borderId="1" applyBorder="1" applyAlignment="1"><alignment vertical="top"/></xf>'
          '<xf fillId="3" borderId="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment wrapText="1" vertical="top"/></xf>'
          '</cellXfs></styleSheet>')


def _list_validation(sqref: str, values: list[str]) -> str:
    # Liste proposée sans blocage (errorStyle="information" : une autre valeur reste acceptée).
    formula = '"' + ",".join(v.replace('"', "") for v in values) + '"'
    return (f'<dataValidation type="list" errorStyle="information" allowBlank="1" showErrorMessage="1" sqref="{sqref}">'
            f"<formula1>{escape(formula)}</formula1></dataValidation>")


def _table_sheet(title: str, intro: str, cols: list, recs: list[dict[str, str]], nblank: int, lists: dict[str, list[str]]
                 ) -> tuple[str, int]:
    nrows = max(len(recs) + 20, nblank)
    out = [f'<row r="1">{_cell("A1", title, 1)}</row>',
           f'<row r="2" ht="30" customHeight="1">{_cell("A2", intro, 2)}</row>',
           '<row r="3" ht="30" customHeight="1">' + "".join(_cell(f"{col(i)}3", h, 3) for i, (h, _, _) in enumerate(cols)) + "</row>"]
    for n in range(4, 4 + nrows):
        rec = recs[n - 4] if n - 4 < len(recs) else {}
        out.append(f'<row r="{n}">' + "".join(_cell(f"{col(i)}{n}", rec.get(f, ""), 5) for i, (_, _, f) in enumerate(cols)) + "</row>")
    last = 3 + nrows
    ci = {f: col(i) for i, (_, _, f) in enumerate(cols)}
    dvs = [_list_validation(f"{ci[f]}4:{ci[f]}{last}", vals) for f, vals in lists.items()]
    return _sheet([w for _, w, _ in cols], out, len(cols), 3, last,
                  f'<dataValidations count="{len(dvs)}">' + "".join(dvs) + "</dataValidations>" if dvs else ""), last


def write_form(path: str, rows: list[tuple[str, str, str, str]], title: str,
               programme: list[dict[str, str]] | None = None, blank_programme_rows: int = 60,
               stations: list[dict[str, str]] | None = None, station_numbers: list[str] | None = None,
               itineraries: list[dict[str, str]] | None = None, flora: list[dict[str, str]] | None = None,
               soil: list[dict[str, str]] | None = None, unit_codes: list[str] | None = None,
               guide_check: dict | None = None, stands: list[dict[str, str]] | None = None,
               wishes: list[dict[str, str]] | None = None, wish_lines: list[dict[str, str]] | None = None,
               itin_choices: list[str] | None = None, group_choices: list[str] | None = None) -> None:
    """rows : (clé, rubrique, question, réponse) ; programme : coupes et travaux déjà saisis (champs de CUT_COLS / WORK_COLS) ;
    une ligne portant à la fois une coupe et des travaux (ancienne feuille « Programme ») est répartie sur les deux feuilles.
    flora / soil : observations de terrain déjà saisies (champs de FL_COLS / SO_COLS) ; unit_codes : codes proposés en liste ;
    guide_check : {"guide", "file", "sha256", "rows": [champs de GV_COLS]} pour la feuille « Vérification guide » (absente sinon) ;
    stands : lignes de la feuille « Peuplements » (champs de PE_COLS), écrite seulement si au moins une ligne est donnée."""
    # Feuille Saisie
    out = [f'<row r="1">{_cell("A1", title, 1)}</row>',
           f'<row r="2" ht="45" customHeight="1">{_cell("A2", INTRO.format(version=FORM_VERSION), 2)}</row>',
           '<row r="3">' + "".join(_cell(f"{col(i)}3", h, 3) for i, h in enumerate(HEADER + HEADER_PSG)) + "</row>"]
    for n, r in enumerate(rows, start=4):
        k, rub, q, a = r[:4]
        mode, txt = (tuple(r[4:6]) + ("", ""))[:2]
        out.append(f'<row r="{n}">' + _cell(f"A{n}", k, 4) + _cell(f"B{n}", rub, 2) + _cell(f"C{n}", q, 2) + _cell(f"D{n}", a, 5)
                   + _cell(f"E{n}", mode, 2) + _cell(f"F{n}", txt, 5) + "</row>")
    s1 = _sheet([8, 30, 60, 70, 16, 70], out, 6, 3, 3 + len(rows),
                f'<dataValidations count="1">{_list_validation(f"E4:E{3 + len(rows)}", PSG_MODES)}</dataValidations>')
    prog = list(programme or [])
    cuts = [{f: r.get(f, "") for _, _, f in CUT_COLS} for r in prog if r.get("cut") or r.get("cut_ha")]
    works = [{f: r.get(f, "") for _, _, f in WORK_COLS} for r in prog if r.get("work") or r.get("work_ha")]
    s2, last_c = _table_sheet(title + " — coupes", CUT_INTRO, CUT_COLS, cuts, blank_programme_rows,
                              {"cut": CUT_TYPES, "old": ["oui", "non"]})
    s4, last_w = _table_sheet(title + " — travaux", WORK_INTRO, WORK_COLS, works, blank_programme_rows, {"work": WORK_TYPES})

    # Feuille Stations (une ligne par unité de gestion)
    st = list(stations or [])
    out = [f'<row r="1">{_cell("A1", title + " — stations attribuées par le rédacteur", 1)}</row>',
           f'<row r="2" ht="45" customHeight="1">{_cell("A2", ST_INTRO, 2)}</row>',
           '<row r="3" ht="30" customHeight="1">' + "".join(_cell(f"{col(i)}3", h, 3) for i, (h, _, _) in enumerate(ST_COLS)) + "</row>"]
    for n, rec in enumerate(st, start=4):
        out.append(f'<row r="{n}">' + "".join(_cell(f"{col(i)}{n}", rec.get(f, ""), 4 if f in ("unit", "stand", "area") else 5)
                                              for i, (_, _, f) in enumerate(ST_COLS)) + "</row>")
    st_last = 3 + max(len(st), 1)
    si = {f: col(i) for i, (_, _, f) in enumerate(ST_COLS)}
    dvs = [_list_validation(f"{si['objective']}4:{si['objective']}{st_last}", OBJECTIVES)]
    if station_numbers:
        dvs.append(_list_validation(f"{si['station']}4:{si['station']}{st_last}", station_numbers))
    s3 = _sheet([w for _, w, _ in ST_COLS], out, len(ST_COLS), 3, st_last,
                f'<dataValidations count="{len(dvs)}">' + "".join(dvs) + "</dataValidations>")

    # Feuille Itinéraires (une ligne par unité de gestion)
    it = list(itineraries or [])
    out = [f'<row r="1">{_cell("A1", title + " — itinéraires sylvicoles (SRGS)", 1)}</row>',
           f'<row r="2" ht="45" customHeight="1">{_cell("A2", IT_INTRO_LOT if itin_choices else IT_INTRO, 2)}</row>',
           '<row r="3" ht="45" customHeight="1">' + "".join(_cell(f"{col(i)}3", h, 3) for i, (h, _, _) in enumerate(IT_COLS)) + "</row>"]
    for n, rec in enumerate(it, start=4):
        out.append(f'<row r="{n}">' + "".join(_cell(f"{col(i)}{n}", rec.get(f, ""), 4 if f in ("unit", "stand", "area") else 5)
                                              for i, (_, _, f) in enumerate(IT_COLS)) + "</row>")
    it_last = 3 + max(len(it), 1)
    ii = {f: col(i) for i, (_, _, f) in enumerate(IT_COLS)}
    dvi = [_list_validation(f"{ii[f]}4:{ii[f]}{it_last}", vals)
           for f, vals in (("classe", IT_CLASSES), ("itineraire", itin_choices or IT_ITINERARIES),
                           ("groupe", group_choices or IT_GROUPS))]       # lot G186 : listes du lot de règles de la région
    s5 = _sheet([w for _, w, _ in IT_COLS], out, len(IT_COLS), 3, it_last,
                f'<dataValidations count="{len(dvi)}">' + "".join(dvi) + "</dataValidations>")

    # Feuilles Flore et Sol (observations de terrain)
    ulist = {"unit": unit_codes} if unit_codes and len(",".join(unit_codes)) < 250 else {}
    fl = [{f: r.get(f, "") for _, _, f in FL_COLS} for r in (flora or [])]
    s6, last_f = _table_sheet(title + " — flore observée", FL_INTRO, FL_COLS, fl, 150,
                              {**ulist, "layer": FL_LAYERS, "abundance": FL_ABUNDANCE})
    so = [{f: r.get(f, "") for _, _, f in SO_COLS} for r in (soil or [])]
    s7, last_s = _table_sheet(title + " — sondages de sol", SO_INTRO, SO_COLS, so, 60,
                              {**ulist, "topo": SO_TOPO, "aspect": SO_ASPECT, "stop": SO_STOP, "stones": SO_STONES, "hcl": SO_HCL})
    sheets = [("Saisie", s1), ("Coupes", s2), ("Travaux", s4), ("Stations", s3), ("Itinéraires", s5), ("Flore", s6), ("Sol", s7)]
    filters = {"Saisie": f"$A$3:$F${3 + len(rows)}", "Coupes": f"$A$3:${col(len(CUT_COLS) - 1)}${last_c}",
               "Travaux": f"$A$3:${col(len(WORK_COLS) - 1)}${last_w}", "Flore": f"$A$3:${col(len(FL_COLS) - 1)}${last_f}",
               "Sol": f"$A$3:${col(len(SO_COLS) - 1)}${last_s}"}

    # Feuille Vérification guide (relevé des tableaux d'essences, à cocher par le rédacteur)
    if guide_check:
        gv = guide_check.get("rows", [])
        out = [f'<row r="1">{_cell("A1", title + " — vérification du relevé du guide de stations", 1)}</row>',
               f'<row r="2" ht="60" customHeight="1">{_cell("A2", guide_check.get("intro") or GV_INTRO.format(guide=guide_check.get("guide", "?"), file=guide_check.get("file", "?"), sha=guide_check.get("sha256", "?")), 2)}</row>',
               '<row r="3" ht="30" customHeight="1">' + "".join(_cell(f"{col(i)}3", h, 3) for i, (h, _, _) in enumerate(GV_COLS)) + "</row>"]
        for n, rec in enumerate(gv, start=4):
            out.append(f'<row r="{n}">' + "".join(_cell(f"{col(i)}{n}", rec.get(f, ""), 5 if f in ("ok", "fix") else 2)
                                                  for i, (_, _, f) in enumerate(GV_COLS)) + "</row>")
        gv_last = 3 + max(len(gv), 1)
        gi = {f: col(i) for i, (_, _, f) in enumerate(GV_COLS)}
        s8 = _sheet([w for _, w, _ in GV_COLS], out, len(GV_COLS), 3, gv_last,
                    '<dataValidations count="1">' + _list_validation(f"{gi['ok']}4:{gi['ok']}{gv_last}", ["oui", "non"])
                    + "</dataValidations>")
        sheets.append(("Vérification guide", s8))

    # Feuille Peuplements (G17)
    if stands:
        pe = [{f: r.get(f, "") for _, _, f in PE_COLS} for r in stands]
        s9, last_p = _table_sheet(title + " — description des peuplements", PE_INTRO, PE_COLS, pe, 0, {})
        sheets.append(("Peuplements", s9))
        filters["Peuplements"] = f"$A$3:${col(len(PE_COLS) - 1)}${last_p}"

    # Feuille Souhaits (G59)
    if wishes:
        sh = [{f: r.get(f, "") for _, _, f in SH_COLS} for r in wishes]
        s10, last_s = _table_sheet(title + " — souhaits du gestionnaire", SH_INTRO, SH_COLS, sh, 0, {})
        sheets.append(("Souhaits", s10))
        filters["Souhaits"] = f"$A$3:${col(len(SH_COLS) - 1)}${last_s}"
    if wish_lines:                                          # G60
        sp = [{f: r.get(f, "") for _, _, f in SP_COLS} for r in wish_lines]
        s11, last_l = _table_sheet(title + " — coupes et travaux souhaités", SP_INTRO, SP_COLS, sp, 0, {})
        sheets.append(("Souhaits programme", s11))
        filters["Souhaits programme"] = f"$A$3:${col(len(SP_COLS) - 1)}${last_l}"

    ct = "application/vnd.openxmlformats-officedocument.spreadsheetml"
    rel = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
    n = len(sheets)
    parts = {
        "[Content_Types].xml": '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/>'
        f'<Override PartName="/xl/workbook.xml" ContentType="{ct}.sheet.main+xml"/>'
        + "".join(f'<Override PartName="/xl/worksheets/sheet{i}.xml" ContentType="{ct}.worksheet+xml"/>' for i in range(1, n + 1))
        + f'<Override PartName="/xl/styles.xml" ContentType="{ct}.styles+xml"/></Types>',
        "_rels/.rels": '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        f'<Relationship Id="rId1" Type="{rel}/officeDocument" Target="xl/workbook.xml"/></Relationships>',
        "xl/workbook.xml": '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        f'xmlns:r="{rel}"><sheets>'
        + "".join(f'<sheet name="{escape(nm)}" sheetId="{i}" r:id="rIdS{i}"/>' for i, (nm, _) in enumerate(sheets, start=1))
        + '</sheets><definedNames>'
        + "".join(f'<definedName name="_xlnm._FilterDatabase" localSheetId="{i}" hidden="1">{nm}!{filters[nm]}</definedName>'
                  for i, (nm, _) in enumerate(sheets) if nm in filters)
        + '</definedNames></workbook>',
        "xl/_rels/workbook.xml.rels": '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        + "".join(f'<Relationship Id="rIdS{i}" Type="{rel}/worksheet" Target="worksheets/sheet{i}.xml"/>' for i in range(1, n + 1))
        + f'<Relationship Id="rIdStyles" Type="{rel}/styles" Target="styles.xml"/></Relationships>',
        "xl/styles.xml": STYLES,
    }
    for i, (_, xml) in enumerate(sheets, start=1):
        parts[f"xl/worksheets/sheet{i}.xml"] = xml
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        for name, data in parts.items():
            info = zipfile.ZipInfo(name, ZIP_DATE)
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, data.encode("utf-8"))


# ---------------------------------------------------------------- lecture

def _cell_text(inner: str, attrs: str, shared: list[str]) -> str:
    t = re.search(r'\bt="(\w+)"', attrs)
    kind = t.group(1) if t else ""
    if kind == "inlineStr":
        return html.unescape("".join(re.findall(r"<t[^>]*>([^<]*)</t>", inner)))
    v = re.search(r"<v>([^<]*)</v>", inner)
    if v is None:
        return ""
    if kind == "s":
        return shared[int(v.group(1))]
    return html.unescape(v.group(1))


def _read_sheet(path: str, name: str, required: bool = True) -> list[tuple[int, dict[str, str]]] | None:
    """Lignes (numéro, {colonne: texte}) d'une feuille, que le fichier ait été enregistré par Excel ou non."""
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        shared = []
        if "xl/sharedStrings.xml" in names:
            x = z.read("xl/sharedStrings.xml").decode("utf-8")
            shared = [html.unescape("".join(re.findall(r"<t[^>]*>([^<]*)</t>", si))) for si in re.findall(r"<si>(.*?)</si>", x, re.S)]
        wb = z.read("xl/workbook.xml").decode("utf-8")
        m = None
        for tag in re.findall(r"<sheet [^>]*/>", wb):
            nm = re.search(r'name="([^"]*)"', tag)
            if nm and html.unescape(nm.group(1)) == name:
                m = re.search(r'r:id="([^"]+)"', tag)
        if m is None:
            if required:
                raise SystemExit(f"fiche de saisie : feuille « {name} » absente")
            return None
        rels = z.read("xl/_rels/workbook.xml.rels").decode("utf-8")
        tgt = None
        for tag in re.findall(r"<Relationship [^>]*/>", rels):
            if re.search(r'Id="%s"' % re.escape(m.group(1)), tag):
                tgt = re.search(r'Target="([^"]+)"', tag).group(1)
        sheet = z.read("xl/" + tgt.lstrip("/").replace("xl/", "", 1)).decode("utf-8")
    out = []
    for rn, body in re.findall(r'<row [^>]*r="(\d+)"[^>]*>(.*?)</row>', sheet, re.S):
        cells = {}
        for c in re.finditer(r'<c r="([A-Z]+)\d+"([^>]*?)(?:/>|>(.*?)</c>)', body, re.S):
            cells[c.group(1)] = _cell_text(c.group(3) or "", c.group(2), shared)
        out.append((int(rn), cells))
    return out


def read_answers(path: str) -> dict[str, str]:
    """Réponses par clé (colonne A → colonne D) de la feuille « Saisie »."""
    out: dict[str, str] = {}
    header_seen = False
    for _, cells in _read_sheet(path, "Saisie"):
        if not header_seen:
            header_seen = [cells.get(col(i), "") for i in range(4)] == HEADER
            continue
        key, ans = cells.get("A", "").strip(), cells.get("D", "").strip()
        if key and ans:
            if key in out:
                raise SystemExit(f"fiche de saisie : clé {key} en double")
            out[key] = ans
    if not header_seen:
        raise SystemExit("fiche de saisie : ligne d'en-tête « Clé | Rubrique | Question | Réponse » introuvable")
    return out


def read_redaction(path: str) -> dict[str, dict[str, str]]:
    """Mode de chaque réponse dans le PSG et texte corrigé (colonnes E et F de « Saisie », lot G49) ; une ancienne fiche
    sans ces colonnes donne {} (toutes les réponses en mode automatique)."""
    out: dict[str, dict[str, str]] = {}
    header_seen = False
    for _, cells in _read_sheet(path, "Saisie"):
        if not header_seen:
            header_seen = [cells.get(col(i), "") for i in range(4)] == HEADER
            continue
        key, mode, txt = cells.get("A", "").strip(), cells.get("E", "").strip().lower(), cells.get("F", "").strip()
        if mode == "corrige":
            mode = "corrigé"
        if key and (mode in ("manuel", "corrigé") or txt):
            out[key] = {"mode": mode if mode in PSG_MODES else "automatique", "text": txt}
    return out


def _read_table(path: str, name: str, cols: list, optional: int = 0) -> list[dict[str, str]] | None:
    rows = _read_sheet(path, name, required=False)
    if rows is None:
        return None
    want = [h for h, _, _ in cols]
    header_seen = False
    out = []
    for rn, cells in rows:
        if not header_seen:
            got = [cells.get(col(i), "") for i in range(len(cols))]
            header_seen = any(got[:len(want) - k] == want[:len(want) - k] and not any(got[len(want) - k:])
                              for k in range(optional + 1))       # lot G72 : colonnes finales facultatives absentes
            continue
        rec = {f: cells.get(col(i), "").strip() for i, (_, _, f) in enumerate(cols)}
        if any(rec.values()):
            rec["row"] = f"{name} {rn}"
            out.append(rec)
    if not header_seen:
        raise SystemExit(f"fiche de saisie : en-tête de la feuille « {name} » introuvable ou modifié")
    return out


def read_programme(path: str) -> list[dict[str, str]] | None:
    """Coupes et travaux saisis : lignes des feuilles « Coupes » puis « Travaux » (champ 'row' = « Feuille n° ») ;
    à défaut, lignes de l'ancienne feuille « Programme » ; None si aucune de ces feuilles n'existe."""
    cuts = _read_table(path, "Coupes", CUT_COLS)
    works = _read_table(path, "Travaux", WORK_COLS)
    if cuts is not None or works is not None:
        return (cuts or []) + (works or [])
    return _read_table(path, "Programme", PROG_COLS)


def read_stations(path: str) -> dict[str, dict[str, str]] | None:
    """{code d'unité : {station, objective, obs, row}} pour les lignes où une station ou un objectif est saisi ;
    None si la feuille est absente."""
    rows = _read_sheet(path, "Stations", required=False)
    if rows is None:
        return None
    want = [h for h, _, _ in ST_COLS]
    header_seen = False
    out: dict[str, dict[str, str]] = {}
    for rn, cells in rows:
        if not header_seen:
            header_seen = [cells.get(col(i), "") for i in range(len(ST_COLS))] == want
            continue
        rec = {f: cells.get(col(i), "").strip() for i, (_, _, f) in enumerate(ST_COLS)}
        if rec["unit"] and (rec["station"] or rec["objective"] or rec["obs"]):
            out[rec["unit"]] = {"station": rec["station"], "objective": rec["objective"], "obs": rec["obs"], "row": str(rn)}
    if not header_seen:
        raise SystemExit("fiche de saisie : en-tête de la feuille « Stations » introuvable ou modifié")
    return out


def read_itineraries(path: str) -> dict[str, dict[str, str]] | None:
    """{code d'unité : champs de IT_COLS + row} pour les lignes où au moins une donnée est saisie ; None si la feuille est absente."""
    rows = _read_table(path, "Itinéraires", IT_COLS, 1)
    if rows is None:
        return None
    keep = [f for _, _, f in IT_COLS if f not in ("unit", "stand", "area")]
    return {r["unit"]: r for r in rows if r["unit"] and any(r.get(f) for f in keep)}


def read_wishes(path: str) -> dict[str, dict[str, str]]:
    """{code d'unité : champs de SH_COLS + row} (lot G59) ; {} si la feuille « Souhaits » est absente."""
    rows = _read_table(path, "Souhaits", SH_COLS, SH_OPTIONAL) or []
    keep = [f for _, _, f in SH_COLS if f != "unit"]
    out = {}
    for r in rows:
        if r["unit"] and any(r.get(f) for f in keep):
            if r["unit"] in out:
                raise SystemExit(f"fiche de saisie : unité {r['unit']} en double dans la feuille « Souhaits »")
            out[r["unit"]] = r
    return out


def read_wish_lines(path: str) -> list[dict[str, str]]:
    """Lignes de la feuille « Souhaits programme » (lot G60) ; [] si elle est absente."""
    return [r for r in (_read_table(path, "Souhaits programme", SP_COLS) or []) if r.get("unit") and r.get("nature")]


def read_stands(path: str) -> dict[str, dict[str, str]] | None:
    """{code du type : champs de PE_COLS + row} ; None si la feuille « Peuplements » est absente."""
    rows = _read_table(path, "Peuplements", PE_COLS)
    if rows is None:
        return None
    out: dict[str, dict[str, str]] = {}
    for r in rows:
        if not r["code"]:
            raise SystemExit(f"fiche de saisie : {r['row']} sans code de type")
        if r["code"] in out:
            raise SystemExit(f"fiche de saisie : type {r['code']} en double dans la feuille « Peuplements »")
        out[r["code"]] = r
    return out


def _excel_dates(rows: list[dict[str, str]] | None) -> list[dict[str, str]] | None:
    """Une date tapée dans Excel est enregistrée comme un numéro de série (« 46367 ») : rendue en AAAA-MM-JJ."""
    for r in rows or []:
        if re.fullmatch(r"\d{5}(\.0)?", r.get("date", "")):
            r["date"] = (datetime.date(1899, 12, 30) + datetime.timedelta(days=int(float(r["date"])))).isoformat()
    return rows


def read_flora(path: str) -> list[dict[str, str]] | None:
    """Lignes saisies de la feuille « Flore » (champs de FL_COLS + row) ; None si la feuille est absente. Une feuille
    antérieure au lot G18 (sans colonne « Nom latin ») se relit aussi, avec un nom latin vide."""
    try:
        rows = _read_table(path, "Flore", FL_COLS)
    except SystemExit:
        rows = _read_table(path, "Flore", FL_COLS_G12)
        for r in rows or []:
            r["ref"] = ""
    return _excel_dates(rows)


def read_soil(path: str) -> list[dict[str, str]] | None:
    """Lignes saisies de la feuille « Sol » (champs de SO_COLS + row) ; None si la feuille est absente."""
    return _excel_dates(_read_table(path, "Sol", SO_COLS))


def read_guide_check(path: str) -> dict | None:
    """Feuille « Vérification guide » : {"sha256": empreinte du relevé citée dans l'en-tête, "rows": {unité: {ok, fix, row}},
    "intro": texte d'en-tête, "table": lignes complètes (pour recopier la feuille telle quelle)} ; None si la feuille est absente."""
    rows = _read_sheet(path, "Vérification guide", required=False)
    if rows is None:
        return None
    sha, intro = None, ""
    for rn, cells in rows[:3]:
        m = re.search(r"sha256 ([0-9a-f]{64})", cells.get("A", ""))
        if m:
            sha, intro = m.group(1), cells.get("A", "")
    recs = _read_table(path, "Vérification guide", GV_COLS) or []
    out = {}
    for r in recs:
        u = r["unit"][:-2] if r["unit"].endswith(".0") else r["unit"]
        if u:
            out[u] = {"ok": r["ok"].strip().lower(), "fix": r["fix"], "row": r["row"]}
    return {"sha256": sha, "rows": out, "intro": intro, "table": [{k: v for k, v in r.items() if k != "row"} for r in recs]}


def guide_check_rows(guide: dict, previous: dict | None = None) -> list[dict[str, str]]:
    """Lignes de la feuille « Vérification guide » tirées du relevé ; reprend les coches d'une fiche précédente portant sur la
    même empreinte de relevé (sinon cases vides)."""
    same = previous and previous.get("sha256") and previous.get("sha256") == guide.get("releve_sha256")
    out = []
    for x in guide.get("units", []):
        u = str(x["unit"])
        prod, pat = x.get("production", {}), x.get("patrimoniale", {})
        old = (previous or {}).get("rows", {}).get(u, {}) if same else {}
        out.append({"unit": u, "title": x.get("title", ""), "page": str(x.get("printed_page", "")),
                    "cons": ", ".join(prod.get("conseillees", [])), "poss": ", ".join(prod.get("possibles", [])),
                    "avoid": ", ".join(prod.get("a_eviter", [])), "patri": ", ".join(pat.get("conseillees", [])),
                    "notes": " ; ".join(f"{k} : {v}" for k, v in sorted(x.get("notes", {}).items())),
                    "ok": old.get("ok", ""), "fix": old.get("fix", "")})
    return out


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--manifest", required=True, help="manifeste produit par build_psg_docx.py")
    ap.add_argument("--out", required=True)
    ap.add_argument("--prefill", help="ancienne fiche : réponses (même clé) et programme recopiés")
    ap.add_argument("--station-guide", help="relevé des tableaux d'essences du guide (JSON) : ajoute la feuille « Vérification guide »")
    a = ap.parse_args(argv)
    man = json.load(open(a.manifest, encoding="utf-8"))
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from build_psg_docx import RUBRICS  # noqa: E402
    titles = {i: t for i, _, t in RUBRICS}
    titles["COUV"] = "Page de couverture"
    prev = read_answers(a.prefill) if a.prefill else {}
    prev_rd = read_redaction(a.prefill) if a.prefill else {}
    prog = (read_programme(a.prefill) or []) if a.prefill else []
    rows = [(k, titles.get(q["rubric"], q["rubric"]), q["question"], prev.get(k, ""), (prev_rd.get(k) or {}).get("mode", ""),
             (prev_rd.get(k) or {}).get("text", "")) for k, q in man["questions"].items()]
    prev_st = (read_stations(a.prefill) or {}) if a.prefill else {}
    st_rows = []
    for u in man.get("units_list", []):
        old = prev_st.get(u["code"], {})
        st_rows.append({"unit": u["code"], "stand": u.get("stand") or "", "area": u.get("area") or "",
                        "station": old.get("station", ""), "objective": old.get("objective", ""), "obs": old.get("obs", "")})
    prev_it = (read_itineraries(a.prefill) or {}) if a.prefill else {}
    it_rows = []
    for u in man.get("units_list", []):
        old = prev_it.get(u["code"], {})
        it_rows.append({"unit": u["code"], "stand": u.get("stand") or "", "area": u.get("area") or "",
                        **{f: old.get(f, "") for _, _, f in IT_COLS if f not in ("unit", "stand", "area")}})
    flora = [{k: v for k, v in r.items() if k != "row"} for r in ((read_flora(a.prefill) or []) if a.prefill else [])]
    soil = [{k: v for k, v in r.items() if k != "row"} for r in ((read_soil(a.prefill) or []) if a.prefill else [])]
    gcheck = None
    if a.station_guide:
        import hashlib
        raw = open(a.station_guide, "rb").read()
        guide = json.loads(raw.decode("utf-8"))
        guide["releve_sha256"] = hashlib.sha256(raw).hexdigest()
        prev_gc = read_guide_check(a.prefill) if a.prefill else None
        gcheck = {"guide": guide.get("guide", "?"), "file": os.path.basename(a.station_guide), "sha256": guide["releve_sha256"],
                  "rows": guide_check_rows(guide, prev_gc)}
    elif a.prefill and read_guide_check(a.prefill):          # sans --station-guide : la feuille est recopiée telle quelle
        prev_gc = read_guide_check(a.prefill)
        gcheck = {"intro": prev_gc["intro"], "rows": prev_gc["table"]}
    write_form(a.out, rows, f"PSG — {man['property']} ({man['period']}) — fiche de saisie", programme=prog,
               stations=st_rows, station_numbers=man.get("station_guide", {}).get("units"), itineraries=it_rows,
               flora=flora, soil=soil, unit_codes=[u["code"] for u in man.get("units_list", [])], guide_check=gcheck,
               itin_choices=(man.get("srgs_lot") or {}).get("itineraires") or None,
               group_choices=(man.get("srgs_lot") or {}).get("groupes") or None)
    print(f"{len(rows)} questions, {sum(1 for r in rows if r[3])} réponses reprises, {len(prog)} lignes de programme reprises, "
          f"{sum(1 for r in st_rows if r['station'])} stations reprises sur {len(st_rows)} unités, {len(flora)} lignes de flore, "
          f"{len(soil)} sondages" + (f", vérification du guide : {sum(1 for r in gcheck['rows'] if r['ok'])} lignes cochées reprises"
                                    if gcheck else ""))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))


def decided_units(wishes: dict | None, wish_lines: list | None) -> dict[str, str]:
    """Lot G65 : unités dont le gestionnaire a fixé lui-même les coupes (lignes « coupe » souhaitées, ou « aucune » coupe) :
    {unité : motif court}. Les passages calculés d'après la fiche ne lui sont alors plus proposés comme à ajouter."""
    out: dict[str, str] = {}
    for r in wish_lines or []:
        if r.get("unit") and r.get("kind") == "coupe" and r.get("nature"):
            out.setdefault(r["unit"], "vos coupes souhaitées")
    for u, w in (wishes or {}).items():
        if u not in out and re.fullmatch(r"\s*(aucune?|pas de coupes?|néant)\s*\.?\s*", (w or {}).get("cuts", ""), re.I):
            out[u] = "aucune coupe souhaitée"
    return out
