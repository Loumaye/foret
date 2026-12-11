#!/usr/bin/env python3
"""Classeur officiel des tableaux du formulaire de PSG du CNPF, version 2026 (lot PSG-G15).

Remplit une copie du classeur du CNPF (PSG-IFC-tableaux-2026.xlsx, empreinte vérifiée) avec ce que l'application sait :

- pages 10-1 à 10-3 : types de peuplement par parcelle, d'après le classement de la rubrique 4.4 (lot G14 ; classes de
  hauteur lues sur le LiDAR) ;
- tableaux de coupes et travaux (pages 14-1, 15-1, 13-2, 18-1, 19-1) et page 17 : programme saisi (feuilles « Coupes » et
  « Travaux »), rangé dans les colonnes du formulaire selon un fichier de répartition écrit par l'assistant (côté agent,
  « lecture IA ») et contrôlé ici ; feuilles de suite quand les lignes du modèle ne suffisent pas ;
- annexe 1 : parcelles cadastrales, un bloc par commune ;
- une feuille finale « À lire (application) » : sources, état de chaque partie, cases laissées vides, contrôles.

Le modèle n'est jamais modifié ; mise en forme, fusions, zones d'impression et formules du CNPF sont conservées, les
résultats des formules sont recalculés ici et Excel les recalcule à l'ouverture. Aucune valeur n'est inventée : une case
sans donnée reste vide et figure dans « À lire ». Sortie identique octet pour octet à chaque relance.

Bibliothèque standard uniquement.

  python tooling/psg/tableaux_cnpf.py --modele <PSG-IFC-tableaux-2026.xlsx> --reconstruction <export.json> \
      --answers <fiche.xlsx> --nomenclature <classement.json> --hauteurs <hauteurs_lidar.json> \
      [--repartition <repartition.json>] --out <classeur.xlsx> [--summary <resume.json>]
"""
from __future__ import annotations

import argparse
import hashlib
import io
import json
import os
import re
import sys
import zipfile
from collections import defaultdict
from xml.sax.saxutils import escape

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import nomenclature as nm  # noqa: E402

GENERATOR = "psg-g15@1"
SCHEMA = "repartition-tableaux-v1"
MAIN_NS = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"
REL_NS = "http://schemas.openxmlformats.org/officeDocument/2006/relationships"
WS_TYPE = "http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet"
WS_CT = "application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"
README = "À lire (application)"
BANNER = ("Proposition de l'assistant (lecture IA, non vérifiée), à valider par le rédacteur : {what}. Voir la feuille "
          "« " + README + " ».")


# ---------------------------------------------------------------- classeur xlsx (édition au niveau du XML)

def col_num(letters: str) -> int:
    n = 0
    for ch in letters:
        n = n * 26 + ord(ch) - 64
    return n


def col_letters(n: int) -> str:
    s = ""
    while n:
        n, r = divmod(n - 1, 26)
        s = chr(65 + r) + s
    return s


def split_ref(ref: str) -> tuple[str, int]:
    m = re.fullmatch(r"([A-Z]{1,3})(\d+)", ref)
    if not m:
        raise ValueError(f"référence de cellule « {ref} » illisible")
    return m.group(1), int(m.group(2))


def num_str(x: float) -> str:
    if abs(x - round(x)) < 1e-9:
        return str(int(round(x)))
    return f"{x:.6f}".rstrip("0").rstrip(".")


def _attrs(tag: str) -> dict[str, str]:
    return dict(re.findall(r'([\w:]+)="([^"]*)"', tag))


ROW_RE = re.compile(r"<row\b[^>]*?(?:/>|>.*?</row>)", re.S)
CELL_RE = re.compile(r"<c\b[^>]*?(?:/>|>.*?</c>)", re.S)
CTRL_RE = re.compile(r"[\x00-\x08\x0b\x0c\x0e-\x1f]")


def _cell_xml(ref: str, value, style: str | None, keep: str = "") -> str:
    """Cellule sans formule ; `keep` : contenu conservé (formule) avant la valeur."""
    s = f' s="{style}"' if style is not None else ""
    if value is None or value == "":
        return f'<c r="{ref}"{s}>{keep}</c>' if keep else f'<c r="{ref}"{s}/>'
    if isinstance(value, bool):
        raise TypeError("booléen non pris en charge")
    if isinstance(value, (int, float)):
        return f'<c r="{ref}"{s}>{keep}<v>{num_str(float(value))}</v></c>'
    txt = escape(CTRL_RE.sub("", str(value)))
    return f'<c r="{ref}"{s} t="inlineStr"><is><t xml:space="preserve">{txt}</t></is></c>'


class Book:
    """Classeur xlsx ouvert au niveau des parties du paquet ; les feuilles sont éditées sur leur XML (chaînes)."""

    def __init__(self, data: bytes) -> None:
        z = zipfile.ZipFile(io.BytesIO(data))
        self.order = [i.filename for i in z.infolist()]
        self.parts: dict[str, bytes] = {n: z.read(n) for n in self.order}
        self.sheets: list[dict] = []          # {name, sheet_id, rid, path}
        wb = self.text("xl/workbook.xml")
        rels = {a["Id"]: a for a in (_attrs(t) for t in re.findall(r"<Relationship\b[^>]*/>", self.text("xl/_rels/workbook.xml.rels")))}
        for tag in re.findall(r"<sheet\b[^>]*/>", wb):
            a = _attrs(tag)
            tgt = rels[a["r:id"]]["Target"]
            self.sheets.append({"name": a["name"], "sheet_id": int(a["sheetId"]), "rid": a["r:id"],
                                "path": tgt.lstrip("/") if tgt.startswith("/") else "xl/" + tgt})
        self.xml: dict[str, str] = {s["name"]: self.text(s["path"]) for s in self.sheets}
        ss = self.parts.get("xl/sharedStrings.xml")
        self.shared = ([re.sub(r"<[^>]+>", "", re.sub(r"<rPh\b.*?</rPh>", "", si, flags=re.S))
                        for si in re.findall(r"<si>(.*?)</si>", ss.decode("utf-8"), re.S)] if ss else [])
        self.shared = [s.replace("&lt;", "<").replace("&gt;", ">").replace("&quot;", '"').replace("&apos;", "'")
                       .replace("&amp;", "&") for s in self.shared]

    def text(self, part: str) -> str:
        return self.parts[part].decode("utf-8")

    def names(self) -> list[str]:
        return [s["name"] for s in self.sheets]

    # -- lecture
    def _row(self, sheet: str, r: int) -> re.Match | None:
        for m in ROW_RE.finditer(self.xml[sheet]):
            if _attrs(m.group(0)[:m.group(0).index(">")]).get("r") == str(r):
                return m
        return None

    def _cell(self, row_xml: str, ref: str) -> re.Match | None:
        for m in CELL_RE.finditer(row_xml):
            if _attrs(m.group(0)[:m.group(0).index(">")]).get("r") == ref:
                return m
        return None

    def get(self, sheet: str, ref: str):
        """Valeur affichée (chaîne partagée ou en ligne, nombre, résultat en cache d'une formule) ou None."""
        row = self._row(sheet, split_ref(ref)[1])
        if not row:
            return None
        c = self._cell(row.group(0), ref)
        if not c:
            return None
        cx = c.group(0)
        a = _attrs(cx[:cx.index(">")])
        if a.get("t") == "inlineStr":
            return re.sub(r"<[^>]+>", "", re.search(r"<is>(.*?)</is>", cx, re.S).group(1)).replace("&lt;", "<") \
                .replace("&gt;", ">").replace("&amp;", "&")
        v = re.search(r"<v>(.*?)</v>", cx, re.S)
        if not v:
            return None
        if a.get("t") == "s":
            return self.shared[int(v.group(1))]
        if a.get("t") in ("str", "e"):
            return v.group(1)
        return float(v.group(1))

    # -- écriture
    def set(self, sheet: str, ref: str, value, keep_style: bool = True) -> None:
        """Écrit une valeur (nombre, texte, ou None pour vider) en gardant le style de la cellule (sauf `keep_style`
        faux : style par défaut) ; refuse une cellule à formule. Crée la cellule ou la ligne absente, à sa place."""
        letters, r = split_ref(ref)
        x = self.xml[sheet]
        row = self._row(sheet, r)
        if row is None:
            new_row = f'<row r="{r}">{_cell_xml(ref, value, None)}</row>'
            pos = None
            for m in ROW_RE.finditer(x):
                if int(_attrs(m.group(0)[:m.group(0).index(">")])["r"]) > r:
                    pos = m.start()
                    break
            if pos is None:
                if "<sheetData/>" in x:
                    x = x.replace("<sheetData/>", f"<sheetData>{new_row}</sheetData>")
                else:
                    pos = x.index("</sheetData>")
            if pos is not None:
                x = x[:pos] + new_row + x[pos:]
            self.xml[sheet] = x
            return
        rx = row.group(0)
        open_tag = rx[:rx.index(">") + 1]
        if open_tag.endswith("/>"):
            open_tag, body = open_tag[:-2] + ">", ""
        else:
            body = rx[len(open_tag):-len("</row>")]
        c = self._cell(body, ref)
        if c is not None:
            cx = c.group(0)
            if "<f" in cx:
                raise ValueError(f"{sheet}!{ref} : cellule à formule, non modifiable")
            style = _attrs(cx[:cx.index(">")]).get("s") if keep_style else None
            new_body = body[:c.start()] + _cell_xml(ref, value, style) + body[c.end():]
        else:
            pos = len(body)
            for m in CELL_RE.finditer(body):
                if col_num(split_ref(_attrs(m.group(0)[:m.group(0).index(">")])["r"])[0]) > col_num(letters):
                    pos = m.start()
                    break
            new_body = body[:pos] + _cell_xml(ref, value, None) + body[pos:]
        spans = _attrs(open_tag).get("spans")
        if spans:
            lo, hi = (int(v) for v in spans.split(":"))
            k = col_num(letters)
            if not lo <= k <= hi:
                open_tag = open_tag.replace(f'spans="{spans}"', f'spans="{min(lo, k)}:{max(hi, k)}"')
        self.xml[sheet] = x[:row.start()] + open_tag + new_body + "</row>" + x[row.end():]

    def style_of(self, sheet: str, ref: str) -> str | None:
        row = self._row(sheet, split_ref(ref)[1])
        c = self._cell(row.group(0), ref) if row else None
        return _attrs(c.group(0)[:c.group(0).index(">")]).get("s") if c else None

    def wrap_style(self, style: str | None) -> str:
        """Style identique avec retour à la ligne automatique (ajouté une fois à la fin de cellXfs)."""
        self._wraps = getattr(self, "_wraps", {})
        key = style or "0"
        if key in self._wraps:
            return self._wraps[key]
        st = self.text("xl/styles.xml")
        m = re.search(r"<cellXfs count=\"(\d+)\">(.*?)</cellXfs>", st, re.S)
        xfs = re.findall(r"<xf\b[^>]*?(?:/>|>.*?</xf>)", m.group(2), re.S)
        xf = xfs[int(key)]
        if xf.endswith("/>"):
            xf = xf[:-2] + "></xf>"
        head, body = xf[:xf.index(">") + 1], xf[xf.index(">") + 1:-len("</xf>")]
        if "applyAlignment" not in head:
            head = head[:-1] + ' applyAlignment="1">'
        if "<alignment" in body:
            body = re.sub(r"<alignment\b([^>]*?)/>", lambda a: "<alignment" + re.sub(r'\swrapText="[^"]*"', "", a.group(1))
                          + ' wrapText="1"/>', body)
        else:
            body = '<alignment vertical="center" wrapText="1"/>' + body
        new_id = str(len(xfs))
        st = st[:m.start()] + f'<cellXfs count="{len(xfs) + 1}">' + m.group(2) + head + body + "</xf></cellXfs>" + st[m.end():]
        self.parts["xl/styles.xml"] = st.encode("utf-8")
        self._wraps[key] = new_id
        return new_id

    def set_wrapped(self, sheet: str, ref: str, value) -> None:
        """Texte avec retour à la ligne, dans le style de la cellule."""
        st = self.wrap_style(self.style_of(sheet, ref))
        self.set(sheet, ref, value)
        row = self._row(sheet, split_ref(ref)[1])
        c = self._cell(row.group(0), ref)
        cx = c.group(0)
        head = cx[:cx.index(">")]
        new_head = re.sub(r'\ss="[^"]*"', "", head).replace(f'<c r="{ref}"', f'<c r="{ref}" s="{st}"', 1)
        new = new_head + cx[len(head):]
        x, rx = self.xml[sheet], row.group(0)
        self.xml[sheet] = x[:row.start()] + rx[:c.start()] + new + rx[c.end():] + x[row.end():]
        self.fit_row_height(sheet, ref, str(value))

    def col_width(self, sheet: str, col: str) -> float:
        n = col_num(col)
        x = self.xml[sheet]
        for m in re.finditer(r"<col\b[^>]*/>", x):
            a = _attrs(m.group(0))
            if int(a["min"]) <= n <= int(a["max"]) and a.get("width"):
                return float(a["width"])
        d = re.search(r'<sheetFormatPr\b[^>]*defaultColWidth="([\d.]+)"', x)
        return float(d.group(1)) if d else 8.43

    def fit_row_height(self, sheet: str, ref: str, text: str, line_pt: float = 14.0) -> None:
        """Hauteur de ligne agrandie (jamais réduite) pour un texte à retour à la ligne : nombre de lignes estimé d'après
        la largeur de la colonne (environ 1,1 caractère par unité de largeur), 14 points par ligne (police de 11 points)."""
        import textwrap
        col, r = split_ref(ref)
        per = max(int(self.col_width(sheet, col) * 1.1), 6)
        need = round(line_pt * max(len(textwrap.wrap(text, per)), 1) + 3, 2)
        row = self._row(sheet, r)
        rx = row.group(0)
        end = rx.index(">")
        tag = rx[:end].rstrip("/")
        cur = float(_attrs(tag).get("ht") or 0) or float((re.search(r'defaultRowHeight="([\d.]+)"', self.xml[sheet]) or
                                                          re.match(r"()", "")).group(1) or 15)
        if need <= cur:
            return
        new_tag = re.sub(r'\s(?:ht|customHeight)="[^"]*"', "", tag).replace(f'<row r="{r}"', f'<row r="{r}" ht="{num_str(need)}" '
                                                                             'customHeight="1"', 1)
        x = self.xml[sheet]
        self.xml[sheet] = x[:row.start()] + new_tag + rx[len(tag):] + x[row.end():]

    def set_formula(self, sheet: str, ref: str, formula: str) -> None:
        """Remplace la formule d'une cellule (correction documentée d'un modèle) ; le résultat est recalculé ensuite."""
        row = self._row(sheet, split_ref(ref)[1])
        c = self._cell(row.group(0), ref) if row else None
        if c is None or "<f" not in c.group(0):
            raise ValueError(f"{sheet}!{ref} : pas de formule à corriger")
        cx = c.group(0)
        style = _attrs(cx[:cx.index(">")]).get("s")
        new = f'<c r="{ref}"' + (f' s="{style}"' if style else "") + f"><f>{escape(formula)}</f><v>0</v></c>"
        rx = row.group(0)
        rx2 = rx[:c.start()] + new + rx[c.end():]
        x = self.xml[sheet]
        self.xml[sheet] = x[:row.start()] + rx2 + x[row.end():]

    # -- formules
    def formulas(self, sheet: str) -> dict[str, str]:
        """Formules de la feuille, formules partagées traduites pour chaque cellule."""
        out, masters = {}, {}
        x = self.xml[sheet]
        cells = [(m.group(0), _attrs(m.group(0)[:m.group(0).index(">")])["r"]) for m in CELL_RE.finditer(x) if "<f" in m.group(0)]
        for cx, ref in cells:
            fm = re.search(r"<f\b([^>]*?)(?:/>|>(.*?)</f>)", cx, re.S)
            fa = _attrs(fm.group(1))
            if fa.get("t") == "shared" and fm.group(2):
                masters[fa["si"]] = (ref, fm.group(2))
        for cx, ref in cells:
            fm = re.search(r"<f\b([^>]*?)(?:/>|>(.*?)</f>)", cx, re.S)
            fa = _attrs(fm.group(1))
            text = fm.group(2) or ""
            if fa.get("t") == "shared" and not text:
                mref, mtext = masters[fa["si"]]
                (ml, mr), (cl, cr) = split_ref(mref), split_ref(ref)
                text = shift_formula(mtext, cr - mr, col_num(cl) - col_num(ml))
            out[ref] = text.replace("&amp;", "&").replace("&apos;", "'").replace("&quot;", '"')
        return out

    def _numbers(self, sheet: str) -> dict[str, float]:
        """Nombres saisis (hors formules) de la feuille, par référence."""
        out = {}
        for m in CELL_RE.finditer(self.xml[sheet]):
            cx = m.group(0)
            a = _attrs(cx[:cx.index(">")])
            if "<f" in cx or a.get("t") in ("s", "inlineStr", "str", "e", "b"):
                continue
            v = re.search(r"<v>(.*?)</v>", cx, re.S)
            if v:
                out[a["r"]] = float(v.group(1))
        return out

    def recalc(self) -> None:
        """Recalcule les résultats en cache des formules (sommes du modèle) et demande le recalcul à l'ouverture."""
        forms = {s: self.formulas(s) for s in self.names()}
        base = {s: self._numbers(s) for s in self.names()}
        values: dict[tuple[str, str], float] = {}

        def val(sheet: str, ref: str) -> float:
            if (sheet, ref) in values:
                return values[(sheet, ref)]
            return base.get(sheet, {}).get(ref, 0.0)

        for _ in range(12):
            changed = False
            for s, fs in forms.items():
                for ref, f in fs.items():
                    v = eval_formula(f, s, val)
                    if abs(values.get((s, ref), float("nan")) - v) > 1e-12 or (s, ref) not in values:
                        values[(s, ref)] = v
                        changed = True
            if not changed:
                break
        else:
            raise SystemExit("recalcul des formules du classeur : pas de point fixe")
        for (s, ref), v in values.items():
            row = self._row(s, split_ref(ref)[1])
            c = self._cell(row.group(0), ref)
            cx = c.group(0)
            body = re.sub(r"<v>.*?</v>", "", cx[cx.index(">") + 1:-len("</c>")], flags=re.S)
            head = re.sub(r'\st="[^"]*"', "", cx[:cx.index(">")])
            new = f"{head}>{body}<v>{num_str(v)}</v></c>"
            rx = row.group(0)
            x = self.xml[s]
            self.xml[s] = x[:row.start()] + rx[:c.start()] + new + rx[c.end():] + x[row.end():]
        wb = self.text("xl/workbook.xml")
        wb = re.sub(r"<calcPr\b([^>]*?)/>", lambda m: "<calcPr" + re.sub(r'\sfullCalcOnLoad="[^"]*"', "", m.group(1))
                    + ' fullCalcOnLoad="1"/>', wb)
        self.parts["xl/workbook.xml"] = wb.encode("utf-8")
        self._drop_calc_chain()

    def _drop_calc_chain(self) -> None:
        if "xl/calcChain.xml" not in self.parts:
            return
        del self.parts["xl/calcChain.xml"]
        self.order.remove("xl/calcChain.xml")
        rels = self.text("xl/_rels/workbook.xml.rels")
        rels = re.sub(r'<Relationship\b[^>]*Target="calcChain\.xml"[^>]*/>', "", rels)
        self.parts["xl/_rels/workbook.xml.rels"] = rels.encode("utf-8")
        ct = self.text("[Content_Types].xml")
        ct = re.sub(r'<Override PartName="/xl/calcChain\.xml"[^>]*/>', "", ct)
        self.parts["[Content_Types].xml"] = ct.encode("utf-8")

    # -- feuilles
    def _register_sheet(self, name: str, xml: str, index: int) -> None:
        if len(name) > 31 or name in self.names():
            raise ValueError(f"nom de feuille « {name} » invalide ou déjà pris")
        nums = [int(m) for m in re.findall(r"xl/worksheets/sheet(\d+)\.xml", " ".join(self.parts))]
        path = f"xl/worksheets/sheet{max(nums) + 1}.xml"
        rels = self.text("xl/_rels/workbook.xml.rels")
        rid = "rId" + str(max(int(i) for i in re.findall(r'Id="rId(\d+)"', rels)) + 1)
        rels = rels.replace("</Relationships>", f'<Relationship Id="{rid}" Type="{WS_TYPE}" '
                                                f'Target="worksheets/{os.path.basename(path)}"/></Relationships>')
        self.parts["xl/_rels/workbook.xml.rels"] = rels.encode("utf-8")
        ct = self.text("[Content_Types].xml").replace("</Types>", f'<Override PartName="/{path}" ContentType="{WS_CT}"/></Types>')
        self.parts["[Content_Types].xml"] = ct.encode("utf-8")
        sid = max(s["sheet_id"] for s in self.sheets) + 1
        wb = self.text("xl/workbook.xml")
        tags = re.findall(r"<sheet\b[^>]*/>", wb)
        safe = escape(name, {'"': "&quot;"})
        new_tag = f'<sheet name="{safe}" sheetId="{sid}" r:id="{rid}"/>'
        if index >= len(tags):
            wb = wb.replace(tags[-1], tags[-1] + new_tag, 1)
        else:
            wb = wb.replace(tags[index], new_tag + tags[index], 1)
        wb = re.sub(r'localSheetId="(\d+)"', lambda m: f'localSheetId="{int(m.group(1)) + (int(m.group(1)) >= index)}"', wb)
        self.parts["xl/workbook.xml"] = wb.encode("utf-8")
        self.sheets.insert(index, {"name": name, "sheet_id": sid, "rid": rid, "path": path})
        self.xml[name] = xml
        self.order.append(path)
        self.parts[path] = b""
        app = self.parts.get("docProps/app.xml")
        if app:
            a = app.decode("utf-8")
            a = re.sub(r"(<vt:lpstr>Feuilles de calcul</vt:lpstr></vt:variant><vt:variant><vt:i4>)(\d+)",
                       lambda m: m.group(1) + str(int(m.group(2)) + 1), a)
            m = re.search(r'<TitlesOfParts><vt:vector size="(\d+)" baseType="lpstr">(.*?)</vt:vector>', a, re.S)
            if m:
                items = re.findall(r"<vt:lpstr>.*?</vt:lpstr>", m.group(2))
                items.insert(index, f"<vt:lpstr>{escape(name)}</vt:lpstr>")
                a = a[:m.start()] + f'<TitlesOfParts><vt:vector size="{len(items)}" baseType="lpstr">{"".join(items)}</vt:vector>' \
                    + a[m.end():]
            self.parts["docProps/app.xml"] = a.encode("utf-8")

    def extend_print_area(self, sheets: list[str], last_row: int) -> None:
        """Zone d'impression étendue jusqu'à `last_row` (mention ajoutée sous le tableau)."""
        wb = self.text("xl/workbook.xml")
        for s in sheets:
            wb = re.sub(rf"('{re.escape(s)}'!\$A\$1:\$[A-Z]+\$)(\d+)",
                        lambda m: m.group(1) + str(max(int(m.group(2)), last_row)), wb)
        self.parts["xl/workbook.xml"] = wb.encode("utf-8")

    def clone(self, src: str, name: str) -> None:
        """Feuille de suite : copie de `src` placée juste après elle (et après ses suites déjà créées)."""
        x = self.xml[src]
        x = re.sub(r'(<pageSetup\b[^>]*?)\s+r:id="[^"]*"', r"\1", x)
        x = re.sub(r'\stabSelected="1"', "", x)
        idx = self.names().index(src) + 1
        while idx < len(self.sheets) and self.sheets[idx]["name"].startswith(src + " ("):
            idx += 1
        self._register_sheet(name, x, idx)

    def add_text_sheet(self, name: str, lines: list[str], width: int = 130) -> None:
        """Feuille simple à une colonne de texte, ajoutée en dernier ; lignes coupées à `width` caractères, impression
        tenant en largeur sur une page."""
        import textwrap
        out: list[str] = []
        for t in lines:
            if not t:
                out.append("")
                continue
            lead = re.match(r"\s*(?:- )?", t).group(0)
            out += textwrap.wrap(t, width, subsequent_indent=" " * (len(lead) + 2), break_long_words=False) or [""]
        rows = "".join(f'<row r="{i}">{_cell_xml(f"A{i}", t, None)}</row>' for i, t in enumerate(out, start=1) if t)
        xml = ('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
               f'<worksheet xmlns="{MAIN_NS}" xmlns:r="{REL_NS}"><sheetPr><pageSetUpPr fitToPage="1"/></sheetPr>'
               '<sheetViews><sheetView workbookViewId="0"/></sheetViews>'
               f'<sheetFormatPr defaultRowHeight="15"/><cols><col min="1" max="1" width="{width + 10}" customWidth="1"/></cols>'
               f"<sheetData>{rows}</sheetData>"
               '<pageMargins left="0.4" right="0.4" top="0.4" bottom="0.4" header="0.3" footer="0.3"/>'
               '<pageSetup paperSize="9" orientation="landscape" fitToWidth="1" fitToHeight="0"/></worksheet>')
        self._register_sheet(name, xml, len(self.sheets))

    def save(self) -> bytes:
        for s in self.sheets:
            x = self.xml[s["name"]]
            refs = [split_ref(r) for r in re.findall(r'<c r="([A-Z]{1,3}\d+)"', x)]
            if refs:
                dim = f"A1:{col_letters(max(col_num(c) for c, _ in refs))}{max(r for _, r in refs)}"
                x = re.sub(r'<dimension ref="[^"]*"/>', f'<dimension ref="{dim}"/>', x, count=1)
            self.parts[s["path"]] = x.encode("utf-8")
        buf = io.BytesIO()
        with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as z:
            for n in self.order:
                zi = zipfile.ZipInfo(n, date_time=(1980, 1, 1, 0, 0, 0))
                zi.compress_type = zipfile.ZIP_DEFLATED
                z.writestr(zi, self.parts[n])
        return buf.getvalue()


REF_TOKEN = re.compile(r"((?:'[^']+'|[A-Za-z_][\w.]*)!)?(\$?)([A-Z]{1,3})(\$?)(\d+)(?![\d(])")


def shift_formula(text: str, drow: int, dcol: int) -> str:
    def rep(m: re.Match) -> str:
        sheet, cabs, letters, rabs, row = m.groups()
        c = letters if cabs else col_letters(col_num(letters) + dcol)
        r = row if rabs else str(int(row) + drow)
        return f"{sheet or ''}{cabs}{c}{rabs}{r}"
    return REF_TOKEN.sub(rep, text)


def eval_formula(text: str, sheet: str, val) -> float:
    """Sommes du modèle : SUM(plages et cellules séparées par « , » ou « + »), ou cellules additionnées."""
    t = text.strip().lstrip("=")
    m = re.fullmatch(r"SUM\((.*)\)", t, re.S)
    inner = m.group(1) if m else t
    total = 0.0
    rest = inner
    for part in re.split(r"[,+]", inner):
        part = part.strip()
        if not part:
            continue
        mm = re.fullmatch(r"((?:'([^']+)'|([A-Za-z_][\w.]*))!)?\$?([A-Z]{1,3})\$?(\d+)(?::\$?([A-Z]{1,3})\$?(\d+))?", part)
        if not mm:
            raise SystemExit(f"formule « {text} » non prise en charge (feuille {sheet})")
        sh = mm.group(2) or mm.group(3) or sheet
        c1, r1 = col_num(mm.group(4)), int(mm.group(5))
        c2, r2 = (col_num(mm.group(6)), int(mm.group(7))) if mm.group(6) else (c1, r1)
        for rr in range(min(r1, r2), max(r1, r2) + 1):
            for cc in range(min(c1, c2), max(c1, c2) + 1):
                total += val(sh, f"{col_letters(cc)}{rr}")
        rest = rest.replace(part, "", 1)
    if re.sub(r"[\s,+]", "", rest):
        raise SystemExit(f"formule « {text} » non prise en charge (feuille {sheet})")
    return total


# Unités des cellules du modèle : surfaces des pages 10, des tableaux de coupes et travaux et de la page 17 au format
# « #0"ha" 00"a" » (nombre en ares) ; surfaces de l'annexe 1 au format « #0"ha" 00"a" 00"ca" » (nombre en centiares) ;
# taux de prélèvement au format « 0% » (fraction). 1 ha = 100 a = 10 000 ca (définition des unités, sans arrondi).
def ares(ha: float) -> float:
    return round(ha * 100, 6)


def centiares(ha: float) -> float:
    return round(ha * 10000, 4)


def pct(rate: str):
    """« 20 % » → 0,2 (cellule au format pourcentage) ; tout autre texte est gardé tel quel."""
    m = re.fullmatch(r"\s*(\d+(?:[.,]\d+)?)\s*%\s*", rate or "")
    return round(float(m.group(1).replace(",", ".")) / 100, 6) if m else rate


def norm(s) -> str:
    return re.sub(r"\s+", " ", str(s or "")).strip()


# ---------------------------------------------------------------- disposition du formulaire (classeur 2026)

P10 = (("page 10-1", "CDEFGHI"), ("page 10-2", "CDEFGHI"), ("page 10-3", "CDEFGH"))
P10_BANNER_ROW = 37
# (ligne du formulaire, sous-ligne) → ligne du classeur
P10_ROWS = {("taillis_simple", "exploitable"): 3, ("taillis_simple", "non exploitable"): 4,
            ("mft", "taillis exploitable"): 5, ("mft", "taillis non exploitable"): 6,
            ("conv_reg", ""): 7, ("conv_irr", ""): 8, ("ff_irr", ""): 9,
            ("ff_reg", "moins de 10 m de hauteur totale"): 10, ("ff_reg", "10 à 15 m de hauteur totale"): 11,
            ("ff_reg", "plus de 15 m de hauteur totale"): 12,
            ("fr_reg", "moins de 10 m de hauteur totale"): 13, ("fr_reg", "10 à 15 m de hauteur totale"): 14,
            ("fr_reg", "plus de 15 m de hauteur totale"): 15,
            ("fr_irr", ""): 16, ("mixte", ""): 17, ("peupleraie", ""): 18, ("noyeraie", ""): 19,
            ("accrus", ""): 29, ("etang", ""): 30, ("gibier", ""): 31, ("chemins", ""): 32, ("landes", ""): 33}
# Libellés attendus dans le modèle (colonne A ou B) pour vérifier qu'il s'agit bien du classeur 2026
P10_CHECK = {3: ("B", "Exploitable *"), 5: ("B", "Taillis exploitable *"), 8: ("A", "Peuplement en conversion vers la futaie irrégulière"),
             12: ("B", "+ de 15 m de hauteur totale"), 15: ("B", "+ de 15 m de hauteur totale"), 17: ("A", "Peuplement mixte"),
             29: ("A", "Accrus"), 33: ("A", "Landes, tourbières, …")}

# Tableaux de coupes et travaux : lignes de saisie, colonnes (lettre → en-tête du modèle, espaces normalisés)
TABLES = {
    "page 14-1": {"title": "Taillis simple et/ou mélange futaie taillis", "rows": (7, 30), "rate": None, "obs": "K",
                  "cut": {"E": "rase de taillis", "F": "balivage", "G": "Coupe dans la réserve", "H": "Eclaircie de taillis"},
                  "work": {"I": "Enrichissements", "J": "Dégagements de régénération"}},
    "page 15-1": {"title": "Conversion en futaie régulière à partir d'un mélange futaie taillis", "rows": (7, 38), "rate": "E",
                  "obs": "M", "cut": {"F": "Eclaircie de taillis", "G": "EPC (2)", "H": "Régénération + coupe rase"},
                  "work": {"I": "Plantation en plein", "J": "Enrichissements, compléments de régénération",
                           "K": "Dégagements ou dépressages", "L": "Taille et/ou élagage"}},
    "page 13-2": {"title": "Futaie irrégulière et conversion en futaie irrégulière", "rows": (7, 34), "rate": "E", "obs": "K",
                  "cut": {"F": "Jardinatoire dans la futaie", "G": "Eclaircie dans le taillis et les petits bois"},
                  "work": {"H": "Enrichissements compléments de régénération", "I": "Dégagements de régénération",
                           "J": "Taille et/ou Elagage"}},
    "page 18-1": {"title": "Futaie feuillue régulière", "rows": (7, 38), "rate": "E", "obs": "M",
                  "cut": {"F": "Eclaircie", "G": "Régénération naturelle", "H": "Coupe rase"},
                  "work": {"I": "Plantation en plein", "J": "Enrichissements Compléments de régénération",
                           "K": "Dégagements / dépressages", "L": "Taille et/ou élagage"}},
    "Page 19-1": {"title": "Futaie résineuse et futaie mixte", "rows": (7, 38), "rate": "E", "obs": "L",
                  "cut": {"F": "Eclaircie", "G": "Régénération Transformation"},
                  "work": {"H": "Plantation en plein", "I": "Regarnis, enrichissement", "J": "Dégagements dépressages",
                           "K": "Elagage"}},
}
TABLE_HEADER_ROW = 6
# Traitement de la fiche itinéraire (en-têtes de la matrice du SRGS BFC 2023, p. 72-73, cf. propositions.TRAITEMENT) →
# tableaux possibles (titres de traitement du formulaire, pages 14 à 19) : correspondance de libellés, aucune valeur.
TABLE_FOR = {"taillis simple ou fureté": {"page 14-1"}, "mélange futaie-taillis": {"page 14-1"},
             "conversion en futaie régulière": {"page 15-1"},
             "futaie irrégulière": {"page 13-2"}, "conversion en futaie irrégulière": {"page 13-2"},
             "futaie régulière, régénération naturelle": {"page 18-1", "Page 19-1"},
             "futaie régulière, (re)boisement et transformation": {"page 18-1", "Page 19-1"}}
# Futaie régulière en place : feuillue → page 18-1, résineuse ou mixte → page 19-1 (ligne 4.4 du classement)
TABLE_FOR_ROW = {"ff_reg": "page 18-1", "ff_irr": "page 18-1", "fr_reg": "Page 19-1", "fr_irr": "Page 19-1", "mixte": "Page 19-1"}
P17 = {"Entretien et matérialisation du parcellaire": 5, "Amélioration de la desserte": 6, "Boisement de terrain nu": 7,
       "Fossés à créer ou à reprofiler": 8, "Pare-feu": 9, "Aménagements cynégétiques": 10, "Aménagements pour le public": 11,
       "Autres": 12}
ANNEXES = (("Annexe 1", 8, 39), ("Annexe 1(2)", 8, 22))   # blocs : feuille, première et dernière ligne de saisie
# Correction documentée du modèle : total du second bloc de l'annexe 1(2) qui somme D16:D44 (lignes du premier bloc et
# son total compris) au lieu des lignes du second bloc (30 à 44).
ANNEX_FIXES = (("Annexe 1(2)", "D45", "SUM(D16:D44)", "SUM(D30:D44)"), ("Annexe 1(2)", "E45", "SUM(E16:E44)", "SUM(E30:E44)"))


def check_template(book: Book) -> list[str]:
    err = []
    expected = [n for n, _ in P10] + list(TABLES) + ["Page 17"] + [a for a, _, _ in ANNEXES]
    for n in expected:
        if n not in book.names():
            err.append(f"feuille « {n} » absente du modèle")
    if err:
        return err
    for n, _ in P10:
        for r, (c, lab) in P10_CHECK.items():
            if norm(book.get(n, f"{c}{r}")) != norm(lab):
                err.append(f"{n}!{c}{r} : « {norm(book.get(n, f'{c}{r}'))} » au lieu de « {lab} »")
    for n, t in TABLES.items():
        for c, lab in {**t["cut"], **t["work"]}.items():
            if norm(book.get(n, f"{c}{TABLE_HEADER_ROW}")) != lab:
                err.append(f"{n}!{c}{TABLE_HEADER_ROW} : « {norm(book.get(n, f'{c}{TABLE_HEADER_ROW}'))} » au lieu de « {lab} »")
    for lab, r in P17.items():
        if norm(book.get("Page 17", f"A{r}")) != lab:
            err.append(f"Page 17!A{r} : « {norm(book.get('Page 17', f'A{r}'))} » au lieu de « {lab} »")
    forms = book.formulas("Annexe 1(2)")
    for sh, ref, old, _ in ANNEX_FIXES:
        if forms.get(ref) not in (old,):
            err.append(f"{sh}!{ref} : formule « {forms.get(ref)} » inattendue")
    return err


# ---------------------------------------------------------------- fichier de répartition (côté agent)

def check_repartition(rep: dict, prog: list[dict], units: list[dict], itins: dict[str, dict], nom: dict | None) -> list[str]:
    """Contrôles du fichier de répartition des coupes et travaux dans les tableaux du formulaire. Liste vide = conforme."""
    from propositions import TRAITEMENT
    err = []
    if rep.get("schema") != SCHEMA:
        err.append(f"schéma « {rep.get('schema')} » (attendu {SCHEMA})")
    if "lecture IA" not in (rep.get("read_mode") or ""):
        err.append("le fichier doit être marqué « lecture IA » (proposition de l'assistant)")
    if rep.get("form_sha256") != nm.FORM["sha256"]:
        err.append("empreinte du formulaire différente de celle du classeur de référence")
    val = rep.get("validation")
    if val is not None and not all((val or {}).get(k) for k in ("by", "at", "ref")):
        err.append("validation incomplète : personne, date et référence de l'accord écrit obligatoires")
    ok_src = lambda p: bool(p.get("sources")) and all(isinstance(s, str) and s.strip() for s in p["sources"])  # noqa: E731
    known = {u["code"] for u in units}
    rows = {u["code"]: (nom or {}).get("units", {}).get(u["code"], {}).get("row") for u in units}
    tables = rep.get("units") or {}
    used = sorted({r["unit"] for r in prog}, key=lambda c: [u["code"] for u in units].index(c) if c in known else 999)
    for c in used:
        p = tables.get(c)
        if not p:
            err.append(f"{c} : unité du programme sans tableau du formulaire")
            continue
        t = p.get("table")
        if t not in TABLES:
            err.append(f"{c} : tableau « {t} » hors de la liste ({', '.join(TABLES)})")
            continue
        if not ok_src(p):
            err.append(f"{c} : source du choix du tableau absente")
        it = (itins.get(c) or {}).get("itineraire", "")
        if c in known:
            tr = TRAITEMENT.get(it)
            if not tr:
                err.append(f"{c} : itinéraire SRGS « {it} » absent ou inconnu (feuille « Itinéraires »)")
            elif tr not in TABLE_FOR:
                err.append(f"{c} : traitement « {tr} » (itinéraire {it}) sans tableau de coupes et travaux dans le formulaire")
            elif t not in TABLE_FOR[tr]:
                err.append(f"{c} : tableau « {t} » incohérent avec le traitement « {tr} » de l'itinéraire {it}")
            elif tr == "futaie régulière, régénération naturelle" and rows.get(c) in TABLE_FOR_ROW \
                    and TABLE_FOR_ROW[rows[c]] != t:
                err.append(f"{c} : tableau « {t} » incohérent avec la ligne 4.4 « {nm.ROW[rows[c]][0]} »")
    for c in tables:
        if c not in used:
            err.append(f"{c} : unité sans ligne au programme")
    cols = rep.get("colonnes") or {}
    need = sorted({(tables[r["unit"]]["table"], k, r[k]) for r in prog for k in ("cut", "work")
                   if r.get(k) and tables.get(r["unit"], {}).get("table") in TABLES})
    for t, kind, lab in need:
        p = (cols.get(t) or {}).get(lab)
        what = "coupe" if kind == "cut" else "travaux"
        if p is None:
            err.append(f"{t} : libellé de {what} « {lab} » sans colonne")
            continue
        if not ok_src(p):
            err.append(f"{t} : « {lab} » : source absente")
        if "observation" in p and not (isinstance(p["observation"], str) and p["observation"].strip()):
            err.append(f"{t} : « {lab} » : observation vide")
        col = p.get("colonne")
        if col is None:
            if not (p.get("motif") or "").strip():
                err.append(f"{t} : « {lab} » en observation seule sans motif")
        elif col not in TABLES[t][kind].values():
            other = "travaux" if kind == "cut" else "coupe"
            err.append(f"{t} : « {lab} » : colonne « {col} » " + (f"est une colonne de {other}" if col in TABLES[t]["cut" if kind == "work" else "work"].values()
                                                                   else "absente du tableau"))
    for t, labs in cols.items():
        for lab in labs:
            if not any(t == tt and lab == ll for tt, _, ll in need):
                err.append(f"{t} : libellé « {lab} » absent du programme rangé dans ce tableau")
    old = rep.get("old_defaut")
    if old is not None and (old.get("value") not in ("oui", "non") or not ok_src(old)):
        err.append("OLD par défaut : « oui » ou « non » et source obligatoires")
    for i, a in enumerate(rep.get("autres") or [], start=1):
        if a.get("nature") not in P17:
            err.append(f"autres travaux {i} : nature « {a.get('nature')} » hors de la liste de la page 17")
        if not ok_src(a):
            err.append(f"autres travaux {i} : source absente")
        for k in ("surface_ha", "longueur_m"):
            if a.get(k) is not None and not (isinstance(a[k], (int, float)) and not isinstance(a[k], bool) and a[k] > 0):
                err.append(f"autres travaux {i} : {k} doit être un nombre positif")
    natures = [a.get("nature") for a in rep.get("autres") or []]
    for n in sorted({n for n in natures if natures.count(n) > 1}):
        err.append(f"autres travaux : nature « {n} » donnée plusieurs fois (une ligne par nature dans le formulaire)")
    return err


# ---------------------------------------------------------------- remplissage

def fill_p10(book: Book, nom: dict, units: list[dict], heights: dict | None, height_class, fps: list[str]) -> dict:
    entries = nm.classify(nom, units, heights, height_class)
    if len(fps) > sum(len(c) for _, c in P10):
        raise SystemExit(f"{len(fps)} parcelles : les pages 10-1 à 10-3 du formulaire n'en prévoient que "
                         f"{sum(len(c) for _, c in P10)}")
    slots = [(s, c) for s, cols in P10 for c in cols]
    where = dict(zip(fps, slots))
    grid: dict = defaultdict(float)
    placed, not_placed = 0.0, []
    for u, e in zip(units, entries):
        key = (e["row"], e["sub"])
        if e["motif"] or key not in P10_ROWS:
            not_placed.append((u["code"], u["area_declared_ha"], e["motif"] or "ligne du formulaire non prévue"))
            continue
        grid[(u["fp"], P10_ROWS[key])] += u["area_declared_ha"]
        placed += u["area_declared_ha"]
    for fp, (s, c) in where.items():
        book.set(s, f"{c}2", fp)
    for (fp, r), v in sorted(grid.items(), key=lambda kv: (fps.index(kv[0][0]), kv[0][1])):
        s, c = where[fp]
        book.set(s, f"{c}{r}", ares(v))
    if not nom.get("validation"):
        for s, _ in P10:
            book.set(s, f"A{P10_BANNER_ROW}", BANNER.format(what="classement des unités dans les types du formulaire"),
                     keep_style=False)
        book.extend_print_area([s for s, _ in P10], P10_BANNER_ROW)
    return {"parcels": len(fps), "placed_ha": round(placed, 4), "not_placed": not_placed,
            "validated": bool(nom.get("validation")), "validation": nom.get("validation") or {}}


def build_lines(rep: dict, prog: list[dict], unit_order: dict[str, int]) -> dict[str, list[dict]]:
    """Lignes de chaque tableau : une par année et par unité ; coupe et travaux réunis s'ils vont dans des colonnes
    différentes (une seule coupe par ligne, pour son taux de prélèvement et ses OLD, qui ne concernent que les coupes)."""
    lines: dict[str, list[dict]] = defaultdict(list)
    old_def = rep.get("old_defaut") or {}
    for i, r in sorted(enumerate(prog), key=lambda ir: (ir[1]["year"], unit_order.get(ir[1]["unit"], 999), ir[0])):
        t = rep["units"][r["unit"]]["table"]
        for kind in ("cut", "work"):
            lab = r.get(kind)
            if not lab:
                continue
            m = rep["colonnes"][t][lab]
            col = next((k for k, v in TABLES[t][kind].items() if v == m.get("colonne")), None)
            ha = r[kind + "_ha"]
            old = (r.get("old") or old_def.get("value") or "") if kind == "cut" else ""
            line = None
            for ln in lines[t]:
                if (ln["year"], ln["unit"]) != (r["year"], r["unit"]):
                    continue
                if col and col in ln["cells"]:
                    continue
                if kind == "cut" and ln["has_cut"]:
                    continue
                line = ln
                break
            if line is None:
                line = {"year": r["year"], "unit": r["unit"], "cells": {}, "rate": "", "obs": [], "has_cut": False,
                        "old": old, "old_infra": r.get("old_infra") or "", "old_default": not r.get("old")}
                lines[t].append(line)
            note = (m.get("observation") or "").strip()
            if col:
                line["cells"][col] = ha
                if note:
                    line["obs"].append(note)
            else:
                line["obs"].append(f"{note or lab} ({num_str(round(ha, 2)).replace('.', ',')} ha)")
            if kind == "cut":
                line["has_cut"] = True
                line["rate"] = r.get("rate") or ""
                line["old"], line["old_infra"] = old, r.get("old_infra") or ""
                line["old_default"] = not r.get("old")
            line.setdefault("labels", []).append((kind, lab, col, ha))
    return lines


def fill_tables(book: Book, rep: dict, lines: dict[str, list[dict]]) -> dict:
    out = {}
    banner = None if rep.get("validation") else BANNER.format(what="répartition des coupes et travaux dans les colonnes du "
                                                                    "formulaire")
    for t, spec in TABLES.items():
        ls = lines.get(t, [])
        lo, hi = spec["rows"]
        cap = hi - lo + 1
        sheets = [t]
        for k in range(1, (len(ls) + cap - 1) // cap if ls else 1):
            name = f"{t} ({k + 1})"
            book.clone(t, name)
            sheets.append(name)
        for k, ln in enumerate(ls):
            s = sheets[k // cap]
            r = lo + k % cap
            book.set(s, f"A{r}", ln["year"])
            book.set(s, f"B{r}", ln["unit"])
            book.set(s, f"C{r}", ln["old"] or None)
            book.set(s, f"D{r}", ln["old_infra"] or None)
            for c, ha in ln["cells"].items():
                book.set(s, f"{c}{r}", ares(ha))
            obs = list(ln["obs"])
            if ln["rate"]:
                if spec["rate"]:
                    book.set(s, f"{spec['rate']}{r}", pct(ln["rate"]))
                else:
                    obs.append(f"taux de prélèvement {ln['rate']}")
            if obs:
                book.set_wrapped(s, f"{spec['obs']}{r}", " ; ".join(obs))
        if banner and ls:
            for s in sheets:
                book.set(s, "A3", banner, keep_style=False)
        cut_ha = sum(ha for ln in ls for kind, _, col, ha in ln["labels"] if kind == "cut" and col)
        work_ha = sum(ha for ln in ls for kind, _, col, ha in ln["labels"] if kind == "work" and col)
        obs_only: dict[str, float] = defaultdict(float)
        for ln in ls:
            for kind, lab, col, ha in ln["labels"]:
                if not col:
                    obs_only[lab] += ha
        out[t] = {"lines": len(ls), "sheets": sheets, "cut_ha": round(cut_ha, 4), "work_ha": round(work_ha, 4),
                  "obs_only_ha": {k: round(v, 4) for k, v in sorted(obs_only.items())},
                  "old_default_lines": sum(1 for ln in ls if ln["old_default"] and ln["old"])}
    return out


def fill_p17(book: Book, rep: dict) -> list[str]:
    done = []
    for a in rep.get("autres") or []:
        r = P17[a["nature"]]
        book.set("Page 17", f"B{r}", a.get("date") or None)
        book.set("Page 17", f"C{r}", a.get("parcelles") or None)
        book.set("Page 17", f"D{r}", ares(a["surface_ha"]) if a.get("surface_ha") else None)
        book.set("Page 17", f"E{r}", a.get("longueur_m"))
        if a.get("description"):
            book.set_wrapped("Page 17", f"F{r}", a["description"])
        done.append(a["nature"])
    if done and not rep.get("validation"):
        book.set("Page 17", "A2", BANNER.format(what="autres travaux d'amélioration"), keep_style=False)
    return done


def header_value(ans: str | None) -> str | None:
    """Réponse courte pour une ligne d'en-tête de l'annexe 1 : « aucun » si la réponse commence ainsi (la question de la
    fiche demande une date ou « aucun »), la réponse si elle tient sur la ligne, sinon renvoi à la feuille « À lire »."""
    a = (ans or "").strip()
    if not a:
        return None
    if re.match(r"(?i)aucun\b", a):
        return "aucun"
    return a if len(a) <= 40 else "voir la feuille « " + README + " »"


def fill_annex(book: Book, cad: list[dict], answers: dict[str, str]) -> dict:
    count = defaultdict(int)
    for c in cad:
        count[c["commune_name"]] += 1
    communes = sorted(count, key=lambda n: (-count[n], n))   # la commune la plus grande dans le bloc le plus long
    blocks = list(ANNEXES)
    if len(communes) > len(blocks):
        raise SystemExit(f"{len(communes)} communes : l'annexe 1 du modèle n'a que {len(blocks)} blocs utilisables")
    for com, (sheet, lo, hi) in zip(communes, blocks):
        if count[com] > hi - lo + 1:
            raise SystemExit(f"{com} : {count[com]} parcelles cadastrales pour {hi - lo + 1} lignes dans « {sheet} »")
    out = []
    for com, (sheet, lo, hi) in zip(communes, blocks):
        rows = [c for c in cad if c["commune_name"] == com]
        insee = next((c.get("insee_code") for c in rows if c.get("insee_code")), None)
        book.set(sheet, "A6", f"Commune : {com}" + (f" ({insee})" if insee else ""))
        for k, c in enumerate(rows):
            r = lo + k
            book.set(sheet, f"A{r}", ((c.get("prefix") or "") + " " + c["section"]).strip())
            book.set(sheet, f"B{r}", c["number"])
            book.set(sheet, f"C{r}", c.get("lieu_dit") or None)
            book.set(sheet, f"D{r}", centiares(c["area_wooded_declared_ha"]))
            book.set(sheet, f"G{r}", c.get("forest_parcels") or None)
        for ref, key, label in (("A4", "A1-1", "Date d'établissement : "),
                                ("A5", "A1-2", "Date du dernier engagement DEFI souscrit le cas échéant : ")):
            v = header_value(answers.get(key))
            if v:
                book.set(sheet, ref, label + v)
        out.append({"commune": com, "sheet": sheet, "rows": len(rows), "surface_ha": round(sum(c["area_wooded_declared_ha"] for c in rows), 4),
                    "contenance_ha": round(sum((c.get("area_cadastral_m2") or 0) for c in rows) / 1e4, 4)})
    for sh, ref, old, new in ANNEX_FIXES:
        book.set_formula(sh, ref, new)
    return {"communes": out}


def fr2(x: float) -> str:
    return f"{x:.2f}".replace(".", ",")


def readme_lines(info: dict) -> list[str]:
    L = ["À LIRE — feuille ajoutée par l'application (Appli PSG, " + GENERATOR + "). À supprimer avant le dépôt si le CNPF ne "
         "la demande pas.",
         "Classeur rempli à partir du modèle du CNPF " + nm.FORM["file"] + " (version 2026, sha256 " + nm.FORM["sha256"][:12]
         + "…). Brouillon : aucune validation par le CNPF ni par l'administration.",
         "Unités imposées par les formats du modèle : surfaces des pages 10, des tableaux de coupes et travaux et de la page 17 "
         "en ares (affichées « ha a »), surfaces de l'annexe 1 en centiares (affichées « ha a ca »), taux en pourcentage ; "
         "1\u00a0ha = 100\u00a0a = 10\u00a0000\u00a0ca, sans arrondi.", "",
         "SOURCES"]
    L += ["- " + s for s in info["sources"]]
    L += ["", "TYPES DE PEUPLEMENT (pages 10-1 à 10-3)"]
    p = info["p10"]
    L.append(f"- {p['parcels']} parcelles forestières ; surface placée {fr2(p['placed_ha'])} ha pour une surface déclarée de "
             f"{fr2(info['area_declared_ha'])} ha.")
    L.append("- Classement " + (f"validé par {p['validation']['by']} le {p['validation']['at']} ({p['validation']['ref']})."
                                if p["validated"] else "proposé par l'assistant (lecture IA), NON VALIDÉ : à valider par le rédacteur."))
    for code, ha, why in p["not_placed"]:
        L.append(f"- NON PLACÉE : {code} ({fr2(ha)} ha) : {why}.")
    L.append("- Lignes de la typologie (types .1 à .9) non remplies : typologie non utilisée.")
    L += ["", "COUPES ET TRAVAUX (pages 14-1, 15-1, 13-2, 18-1, 19-1)"]
    t = info.get("tables")
    if t is None:
        L.append("- NON REMPLIS : aucun fichier de répartition des coupes et travaux dans les colonnes du formulaire.")
    else:
        rep = info["repartition"]
        L.append("- Répartition " + (f"validée par {rep['validation']['by']} le {rep['validation']['at']} ({rep['validation']['ref']})."
                                     if rep["validated"] else "proposée par l'assistant (lecture IA), NON VALIDÉE : à valider par le "
                                     "rédacteur."))
        for name, x in t.items():
            if not x["lines"]:
                continue
            L.append(f"- {name} : {x['lines']} lignes sur {len(x['sheets'])} feuille(s) ({', '.join(x['sheets'])}) ; coupes "
                     f"{fr2(x['cut_ha'])} ha, travaux {fr2(x['work_ha'])} ha en colonnes.")
            for lab, ha in x["obs_only_ha"].items():
                L.append(f"    « {lab} » : {fr2(ha)} ha en observation seule (aucune colonne du formulaire).")
        g = info["programme"]
        L.append(f"- Programme saisi : coupes {fr2(g['cut_ha'])} ha, travaux {fr2(g['work_ha'])} ha ; dans les colonnes : coupes "
                 f"{fr2(g['cut_cols_ha'])} ha, travaux {fr2(g['work_cols_ha'])} ha ; l'écart correspond aux lignes en "
                 "observation seule ci-dessus.")
        if g["rejected"]:
            L.append(f"- {len(g['rejected'])} ligne(s) du programme écartée(s) par les contrôles : "
                     + " ; ".join(f"{r} ({w})" for r, w in g["rejected"]))
        if rep.get("old_defaut"):
            L.append(f"- OLD : « {rep['old_defaut']['value']} » sur les lignes sans indication, d'après "
                     + " ; ".join(rep["old_defaut"]["sources"]) + ".")
        L.append("- Colonne « N° parcelle » : code de l'unité de gestion (parcelle et type de peuplement, par exemple 1-T3).")
        L.append("- Rappel du formulaire : toute coupe prévue au PSG peut être avancée ou retardée de 4 ans au plus "
                 "(article L.312-5 du code forestier).")
        L += ["", "CORRESPONDANCE DES LIBELLÉS DU PROGRAMME ET DES COLONNES DU FORMULAIRE (à valider)"]
        for name, labs in rep["colonnes"].items():
            for lab, m in labs.items():
                L.append(f"- {name} : « {lab} » → " + (f"colonne « {m['colonne']} »" if m.get("colonne") else
                                                      f"observation seule ({m.get('motif')})")
                         + " ; " + " ; ".join(m["sources"]))
        L += ["", "UNITÉS ET TABLEAUX (à valider)"]
        for code, u in rep["units"].items():
            L.append(f"- {code} → {u['table']} : " + " ; ".join(u["sources"]))
        L += ["", "AUTRES TRAVAUX (page 17)"]
        L.append("- " + (", ".join(info["p17"]) if info["p17"] else "aucune ligne") + ".")
    a = info["annex"]
    L += ["", "PARCELLES CADASTRALES (annexe 1)"]
    for c in a["communes"]:
        L.append(f"- {c['commune']} : {c['rows']} parcelles dans « {c['sheet']} » ; surface comprise dans le PSG "
                 f"{fr2(c['surface_ha'])} ha (contenance cadastrale {fr2(c['contenance_ha'])} ha).")
    L.append("- Colonne « Surface » : surface boisée comprise dans le PSG pour chaque parcelle, comme dans l'ancien PSG ; "
             "la contenance cadastrale entière figure ci-dessus pour comparaison.")
    L.append("- Correction du modèle : dans « Annexe 1(2) », les totaux du second bloc (D45 et E45) sommaient D16:D44 et "
             "E16:E44 (lignes et total du premier bloc compris) ; ils somment maintenant D30:D44 et E30:E44.")
    for key, what in (("A1-1", "date d'établissement"), ("A1-2", "dernier engagement DEFI")):
        if info["answers"].get(key):
            L.append(f"- En-tête « {what} » : réponse {key} de la fiche : « {info['answers'][key]} ».")
    L += ["", "CASES LAISSÉES VIDES (données absentes, à compléter par le rédacteur)"]
    L += ["- " + s for s in info["blanks"]]
    return L


def build_book(model: bytes, recon: dict, answers: dict[str, str], programme: list[dict], itins: dict[str, dict],
               nom: dict, heights: dict | None, rep: dict | None, sources: list[str]) -> tuple[bytes, dict]:
    import build_psg_docx as g
    if hashlib.sha256(model).hexdigest() != nm.FORM["sha256"]:
        raise SystemExit("modèle : empreinte différente de celle du classeur de référence du CNPF (version 2026)")
    book = Book(model)
    errs = check_template(book)
    if errs:
        raise SystemExit("modèle non reconnu :\n- " + "\n- ".join(errs))
    units = recon["units"]
    errs = nm.check(nom, units, itins)
    if errs:
        raise SystemExit("classement dans la nomenclature du formulaire refusé :\n- " + "\n- ".join(errs))
    prop = recon["property"]
    fps = [f["code"] for f in recon["forest_parcels"]]
    info: dict = {"sources": sources, "area_declared_ha": prop["area_psg_declared_ha"],
                  "answers": {k: v for k, v in answers.items() if k in ("A1-1", "A1-2")}}
    info["p10"] = fill_p10(book, nom, units, heights, g.height_class, fps)
    prog_ok, prog_bad = g.validate_programme(programme or [], recon, int(prop["psg_start"][:4]), int(prop["psg_end"][:4]))
    info["programme"] = {"cut_ha": round(sum(r["cut_ha"] for r in prog_ok), 4), "work_ha": round(sum(r["work_ha"] for r in prog_ok), 4),
                         "rejected": prog_bad, "rows": len(prog_ok)}
    info["p17"] = []
    if rep is not None:
        errs = check_repartition(rep, prog_ok, units, itins, nom)
        if errs:
            raise SystemExit("répartition des coupes et travaux refusée :\n- " + "\n- ".join(errs))
        lines = build_lines(rep, prog_ok, {u["code"]: i for i, u in enumerate(units)})
        info["tables"] = fill_tables(book, rep, lines)
        info["p17"] = fill_p17(book, rep)
        info["repartition"] = {"validated": bool(rep.get("validation")), "validation": rep.get("validation") or {},
                               "old_defaut": rep.get("old_defaut"), "colonnes": rep["colonnes"], "units": rep["units"]}
        info["programme"]["cut_cols_ha"] = round(sum(x["cut_ha"] for x in info["tables"].values()), 4)
        info["programme"]["work_cols_ha"] = round(sum(x["work_ha"] for x in info["tables"].values()), 4)
    info["annex"] = fill_annex(book, recon["cadastral"], answers)
    blanks = []
    if not answers.get("1.1-1"):
        blanks.append("annexe 1 : nom du propriétaire (rubrique 1.1 de la fiche sans réponse)")
    else:
        blanks.append("annexe 1 : nom du propriétaire, à reporter depuis la rubrique 1.1 (l'application ne recopie pas les "
                      "données personnelles)")
    if not answers.get("A1-1"):
        blanks.append("annexe 1 : date d'établissement (question A1-1 de la fiche sans réponse)")
    if not answers.get("A1-2"):
        blanks.append("annexe 1 : date du dernier engagement DEFI (question A1-2 sans réponse)")
    blanks.append("annexe 1 : surfaces soumises aux engagements fiscaux et date du certificat de la DDT, par parcelle"
                  + (f" (réponse A1-3 : « {answers['A1-3']} »)" if answers.get("A1-3") else " (question A1-3 sans réponse)"))
    if rep is not None and not any(r.get("old") for r in prog_ok) and not rep.get("old_defaut"):
        blanks.append("coupes et travaux : colonnes OLD (aucune indication au programme"
                      + (f" ; réponse 3.5-3 : « {answers['3.5-3']} »)" if answers.get("3.5-3") else ")"))
    if rep is not None:
        no_rate = sorted({r["unit"] for r in prog_ok if r.get("cut") and not r.get("rate")},
                         key=lambda c: [u["code"] for u in units].index(c) if c in {u["code"] for u in units} else 999)
        if no_rate:
            blanks.append(f"coupes et travaux : taux de prélèvement absent du programme pour {sum(1 for r in prog_ok if r.get('cut') and not r.get('rate'))} "
                          f"coupe(s) ({', '.join(no_rate)})")
    info["blanks"] = blanks
    book.add_text_sheet(README, readme_lines(info))
    book.recalc()
    data = book.save()
    summary = {"generator": GENERATOR, "model_sha256": nm.FORM["sha256"], "sheets": book.names(),
               "p10": {k: v for k, v in info["p10"].items()}, "tables": info.get("tables"), "p17": info["p17"],
               "annex": info["annex"], "programme": info["programme"], "blanks": blanks,
               "repartition": info.get("repartition"), "out_sha256": hashlib.sha256(data).hexdigest()}
    return data, summary


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--modele", required=True, help="classeur du CNPF PSG-IFC-tableaux-2026.xlsx (non modifié)")
    ap.add_argument("--reconstruction", required=True)
    ap.add_argument("--answers", required=True, help="fiche de saisie (programme, itinéraires, réponses A1)")
    ap.add_argument("--nomenclature", required=True, help="classement 4.4 (JSON, lot G14)")
    ap.add_argument("--hauteurs", help="hauteurs LiDAR par unité (JSON, lot G10)")
    ap.add_argument("--repartition", help="répartition des coupes et travaux dans les colonnes du formulaire (JSON, côté agent)")
    ap.add_argument("--out", required=True)
    ap.add_argument("--summary")
    a = ap.parse_args(argv)
    from psg_form import read_answers, read_itineraries, read_programme

    def load(path: str) -> tuple[dict, str]:
        raw = open(path, "rb").read()
        return json.loads(raw.decode("utf-8")), hashlib.sha256(raw).hexdigest()

    def sha(path: str) -> str:
        return hashlib.sha256(open(path, "rb").read()).hexdigest()

    recon, rsha = load(a.reconstruction)
    nom, nsha = load(a.nomenclature)
    heights, hsha = load(a.hauteurs) if a.hauteurs else (None, "")
    rep, psha = load(a.repartition) if a.repartition else (None, "")
    sources = [f"reconstruction foncière : {os.path.basename(a.reconstruction)} (sha256 {rsha[:12]})",
               f"fiche de saisie : {os.path.basename(a.answers)} (sha256 {sha(a.answers)[:12]}) : programme des coupes et "
               "travaux, itinéraires, réponses A1",
               f"classement 4.4 : {os.path.basename(a.nomenclature)} (sha256 {nsha[:12]}, {nom.get('read_mode')})"]
    if heights is not None:
        sources.append(f"hauteurs LiDAR : {os.path.basename(a.hauteurs)} (sha256 {hsha[:12]})")
    if rep is not None:
        sources.append(f"répartition des coupes et travaux : {os.path.basename(a.repartition)} (sha256 {psha[:12]}, "
                       f"{rep.get('read_mode')}, {rep.get('written_at', '?')})")
    data, summary = build_book(open(a.modele, "rb").read(), recon, read_answers(a.answers), read_programme(a.answers),
                               read_itineraries(a.answers), nom, heights, rep, sources)
    with open(a.out, "wb") as fh:
        fh.write(data)
    if a.summary:
        with open(a.summary, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(summary, fh, ensure_ascii=False, indent=1)
            fh.write("\n")
    print(json.dumps({"feuilles": len(summary["sheets"]), "sha256": summary["out_sha256"][:12]}, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
