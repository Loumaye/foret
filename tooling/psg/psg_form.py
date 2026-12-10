#!/usr/bin/env python3
"""Fiche de saisie du PSG (lot PSG-G2) : fichier Excel des questions du brouillon, à remplir par le propriétaire
ou le gestionnaire, relu par le générateur (`build_psg_docx.py --answers`).

Feuille « Saisie » : Clé | Rubrique | Question | Réponse. Seule la colonne Réponse est à remplir ; la clé relie la
réponse à la question (ne pas la modifier). Bibliothèque standard uniquement.

  python tooling/psg/psg_form.py --manifest MANIFEST.json --out FICHE.xlsx [--prefill ANCIENNE_FICHE.xlsx]
"""
from __future__ import annotations

import argparse
import html
import json
import os
import re
import sys
import zipfile
from xml.sax.saxutils import escape

FORM_VERSION = "psg-g2@1"
ZIP_DATE = (2026, 1, 1, 0, 0, 0)
HEADER = ["Clé", "Rubrique", "Question", "Réponse"]
INTRO = ("Fiche de saisie du PSG ({version}). Remplir uniquement la colonne Réponse. Laisser vide ce qui n'est pas connu : "
         "la rubrique restera « À COMPLÉTER ». Écrire « sans objet » quand la question ne concerne pas la forêt. "
         "Ne pas modifier la colonne Clé.")


def col(i: int) -> str:
    return "ABCDEFGHIJ"[i]


def write_form(path: str, rows: list[tuple[str, str, str, str]], title: str) -> None:
    """rows : (clé, rubrique, question, réponse)."""
    def cell(ref: str, text: str, style: int) -> str:
        if text == "":
            return f'<c r="{ref}" s="{style}"/>'
        return f'<c r="{ref}" s="{style}" t="inlineStr"><is><t xml:space="preserve">{escape(text)}</t></is></c>'

    out = [f'<row r="1">{cell("A1", title, 1)}</row>',
           f'<row r="2" ht="45" customHeight="1">{cell("A2", INTRO.format(version=FORM_VERSION), 2)}</row>',
           '<row r="3">' + "".join(cell(f"{col(i)}3", h, 3) for i, h in enumerate(HEADER)) + "</row>"]
    for n, (k, rub, q, a) in enumerate(rows, start=4):
        out.append(f'<row r="{n}">' + cell(f"A{n}", k, 4) + cell(f"B{n}", rub, 2) + cell(f"C{n}", q, 2) + cell(f"D{n}", a, 5) + "</row>")
    last = 3 + len(rows)
    sheet = ('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
             '<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
             'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
             '<sheetViews><sheetView workbookViewId="0"><pane ySplit="3" topLeftCell="A4" activePane="bottomLeft" state="frozen"/>'
             '</sheetView></sheetViews>'
             '<cols><col min="1" max="1" width="8" customWidth="1"/><col min="2" max="2" width="30" customWidth="1"/>'
             '<col min="3" max="3" width="60" customWidth="1"/><col min="4" max="4" width="70" customWidth="1"/></cols>'
             f'<sheetData>{"".join(out)}</sheetData>'
             f'<autoFilter ref="A3:D{last}"/>'
             '<mergeCells count="2"><mergeCell ref="A1:D1"/><mergeCell ref="A2:D2"/></mergeCells>'
             '</worksheet>')
    styles = ('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n'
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
              '<xf fontId="1" fillId="2" borderId="1" applyFont="1" applyFill="1" applyBorder="1"/>'
              '<xf fontId="0" borderId="1" applyBorder="1" applyAlignment="1" applyProtection="1"><alignment vertical="top"/><protection locked="1"/></xf>'
              '<xf fillId="3" borderId="1" applyFill="1" applyBorder="1" applyAlignment="1"><alignment wrapText="1" vertical="top"/></xf>'
              '</cellXfs></styleSheet>')
    parts = {
        "[Content_Types].xml": '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/><Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/></Types>',
        "_rels/.rels": '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/></Relationships>',
        "xl/workbook.xml": '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets><sheet name="Saisie" sheetId="1" r:id="rId1"/></sheets>'
        f'<definedNames><definedName name="_xlnm._FilterDatabase" localSheetId="0" hidden="1">Saisie!$A$3:$D${last}</definedName></definedNames></workbook>',
        "xl/_rels/workbook.xml.rels": '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet1.xml"/>'
        '<Relationship Id="rId2" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" Target="styles.xml"/></Relationships>',
        "xl/worksheets/sheet1.xml": sheet,
        "xl/styles.xml": styles,
    }
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED) as z:
        for name, data in parts.items():
            info = zipfile.ZipInfo(name, ZIP_DATE)
            info.compress_type = zipfile.ZIP_DEFLATED
            z.writestr(info, data.encode("utf-8"))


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


def read_answers(path: str) -> dict[str, str]:
    """Réponses par clé (colonne A → colonne D) de la feuille « Saisie », après enregistrement par Excel ou non."""
    with zipfile.ZipFile(path) as z:
        names = z.namelist()
        shared = []
        if "xl/sharedStrings.xml" in names:
            x = z.read("xl/sharedStrings.xml").decode("utf-8")
            shared = [html.unescape("".join(re.findall(r"<t[^>]*>([^<]*)</t>", si))) for si in re.findall(r"<si>(.*?)</si>", x, re.S)]
        wb = z.read("xl/workbook.xml").decode("utf-8")
        m = re.search(r'<sheet [^>]*name="Saisie"[^>]*r:id="([^"]+)"', wb) or re.search(r'<sheet [^>]*r:id="([^"]+)"[^>]*name="Saisie"', wb)
        if m is None:
            raise SystemExit("fiche de saisie : feuille « Saisie » absente")
        rels = z.read("xl/_rels/workbook.xml.rels").decode("utf-8")
        tgt = re.search(r'<Relationship [^>]*Id="%s"[^>]*Target="([^"]+)"' % m.group(1), rels) or \
            re.search(r'<Relationship [^>]*Target="([^"]+)"[^>]*Id="%s"' % m.group(1), rels)
        sheet = z.read("xl/" + tgt.group(1).lstrip("/").replace("xl/", "", 1)).decode("utf-8")
    out: dict[str, str] = {}
    header_seen = False
    for _, body in re.findall(r'<row [^>]*r="(\d+)"[^>]*>(.*?)</row>', sheet, re.S):
        cells = {}
        for c in re.finditer(r'<c r="([A-Z]+)\d+"([^>]*?)(?:/>|>(.*?)</c>)', body, re.S):
            cells[c.group(1)] = _cell_text(c.group(3) or "", c.group(2), shared)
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


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--manifest", required=True, help="manifeste produit par build_psg_docx.py")
    ap.add_argument("--out", required=True)
    ap.add_argument("--prefill", help="ancienne fiche : ses réponses sont recopiées (même clé)")
    a = ap.parse_args(argv)
    man = json.load(open(a.manifest, encoding="utf-8"))
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    from build_psg_docx import RUBRICS  # noqa: E402
    titles = {i: t for i, _, t in RUBRICS}
    titles["COUV"] = "Page de couverture"
    prev = read_answers(a.prefill) if a.prefill else {}
    rows = [(k, titles.get(q["rubric"], q["rubric"]), q["question"], prev.get(k, "")) for k, q in man["questions"].items()]
    write_form(a.out, rows, f"PSG — {man['property']} ({man['period']}) — fiche de saisie")
    print(f"{len(rows)} questions, {sum(1 for r in rows if r[3])} réponses reprises")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
