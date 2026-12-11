"""Tests du classeur officiel des tableaux du formulaire CNPF 2026 (lot PSG-G15). Bibliothèque standard uniquement.

  python -m unittest test_tableaux_cnpf      (depuis tooling/psg)

Les tests de bout en bout utilisent le classeur du CNPF (data/reference/cnpf-psg-2026/PSG-IFC-tableaux-2026.xlsx, hors
Git) quand il est présent avec la bonne empreinte ; sinon ils sont sautés et le disent.
"""
from __future__ import annotations

import contextlib
import copy
import hashlib
import io
import json
import os
import re
import sys
import tempfile
import unittest
import zipfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import nomenclature as nm  # noqa: E402
import tableaux_cnpf as tc  # noqa: E402
from test_build_psg_docx import write_fixture  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
MODEL = os.path.join(ROOT, "data", "reference", "cnpf-psg-2026", "PSG-IFC-tableaux-2026.xlsx")
HAVE_MODEL = os.path.exists(MODEL) and hashlib.sha256(open(MODEL, "rb").read()).hexdigest() == nm.FORM["sha256"]
ITINS = {"1-T1": {"classe": "FRE", "itineraire": "1.1"}, "1-T2": {"classe": "TAS/TAF", "itineraire": "5.1"}}
HEIGHTS = {"source": {}, "unites": [{"unite": "1-T1", "status": "COMPUTED", "hdom_lidar": 15.04}]}
M = "http://schemas.openxmlformats.org/spreadsheetml/2006/main"


def classement(validated: bool = True) -> dict:
    return {"schema": nm.SCHEMA, "form_sha256": nm.FORM["sha256"], "read_mode": "lecture IA, non vérifiée",
            "written_at": "2026-12-11",
            "validation": {"by": "le propriétaire", "at": "2026-12-11", "ref": "message"} if validated else None,
            "units": {"1-T1": {"row": "ff_reg", "sources": ["classe FRE déclarée"]},
                      "1-T2": {"row": "taillis_simple", "exploitable": True, "sources": ["classe TAS/TAF déclarée"]}}}


def prog_rows(n_extra: int = 0) -> list[dict]:
    rows = [{"row": "Coupes 1", "year": "2031", "unit": "1-T1", "cut": "1re éclaircie", "cut_ha": "2", "rate": "20 %",
             "old": "non"},
            {"row": "Travaux 1", "year": "2031", "unit": "1-T1", "work": "Dépressage", "work_ha": "1,5"},
            {"row": "Travaux 2", "year": "2032", "unit": "1-T1", "work": "Visite diagnostic", "work_ha": "2"},
            {"row": "Coupes 2", "year": "2033", "unit": "1-T2", "cut": "Coupe de balivage", "cut_ha": "1,5", "rate": "25 %"}]
    for i in range(n_extra):
        rows.append({"row": f"Travaux {3 + i}", "year": str(2034 + i % 15), "unit": "1-T1", "work": "Dépressage",
                     "work_ha": "0,5"})
    return rows


def repartition(**over) -> dict:
    r = {"schema": tc.SCHEMA, "form_sha256": nm.FORM["sha256"], "read_mode": "lecture IA, non vérifiée",
         "written_at": "2026-12-11", "validation": None,
         "units": {"1-T1": {"table": "page 18-1", "sources": ["itinéraire 1.1", "ligne 4.4 feuillue"]},
                   "1-T2": {"table": "page 15-1", "sources": ["itinéraire 5.1"]}},
         "colonnes": {"page 18-1": {"1re éclaircie": {"colonne": "Eclaircie", "sources": ["éclaircie"]},
                                    "Dépressage": {"colonne": "Dégagements / dépressages", "sources": ["dépressage"],
                                                   "observation": "dépressage"},
                                    "Visite diagnostic": {"colonne": None, "motif": "visite sans travaux", "sources": ["visite"]}},
                      "page 15-1": {"Coupe de balivage": {"colonne": "EPC (2)", "sources": ["balivage"]}}},
         "autres": [{"nature": "Amélioration de la desserte", "description": "Réouverture des pistes", "longueur_m": 300,
                     "sources": ["réponse 5.3-1"]}]}
    r.update(over)
    return copy.deepcopy(r)


def mini_xlsx() -> bytes:
    """Classeur minimal : deux feuilles, ligne vide auto-fermante, formule partagée, renvoi entre feuilles, calcChain."""
    sheet1 = (f'<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<worksheet xmlns="{M}" '
              'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><dimension ref="A1:C4"/>'
              '<sheetData><row r="1" spans="1:3"><c r="A1" s="3"/><c r="C1" s="4"><v>5</v></c></row>'
              '<row r="2" spans="1:3"/>'
              '<row r="4" spans="1:3"><c r="A4" s="2"><f>SUM(A1:A3)</f><v>0</v></c>'
              '<c r="B4" s="2"><f t="shared" ref="B4:C4" si="0">SUM(B1:B3)</f><v>0</v></c>'
              '<c r="C4" s="2"><f t="shared" si="0"/><v>0</v></c></row></sheetData>'
              '<pageSetup paperSize="9" r:id="rId1"/></worksheet>')
    sheet2 = (f'<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<worksheet xmlns="{M}"><sheetData>'
              "<row r=\"1\"><c r=\"A1\"><f>SUM('Feuille un'!A4+'Feuille un'!C4)</f><v>0</v></c></row></sheetData></worksheet>")
    wb = (f'<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<workbook xmlns="{M}" '
          'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets>'
          '<sheet name="Feuille un" sheetId="1" r:id="rId1"/><sheet name="Feuille deux" sheetId="2" r:id="rId2"/></sheets>'
          '<definedNames><definedName name="_xlnm.Print_Area" localSheetId="1">\'Feuille deux\'!$A$1:$B$2</definedName>'
          '</definedNames><calcPr calcId="1"/></workbook>')
    rels = ('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<Relationships xmlns="http://schemas.openxmlformats.org/'
            'package/2006/relationships"><Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/'
            'relationships/worksheet" Target="worksheets/sheet1.xml"/><Relationship Id="rId2" Type="http://schemas.openxmlformats.'
            'org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet2.xml"/><Relationship Id="rId3" '
            'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/calcChain" Target="calcChain.xml"/>'
            '<Relationship Id="rId4" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" '
            'Target="styles.xml"/></Relationships>')
    ct = ('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<Types xmlns="http://schemas.openxmlformats.org/package/2006/'
          'content-types"><Override PartName="/xl/worksheets/sheet1.xml" ContentType="x"/><Override PartName="/xl/worksheets/'
          'sheet2.xml" ContentType="x"/><Override PartName="/xl/calcChain.xml" ContentType="y"/></Types>')
    styles = (f'<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n<styleSheet xmlns="{M}"><cellXfs count="5">'
              '<xf numFmtId="0"/><xf numFmtId="0"/><xf numFmtId="0"/><xf numFmtId="0"><alignment vertical="center"/></xf>'
              '<xf numFmtId="9"/></cellXfs></styleSheet>')
    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w") as z:
        for n, t in (("[Content_Types].xml", ct), ("xl/workbook.xml", wb), ("xl/_rels/workbook.xml.rels", rels),
                     ("xl/worksheets/sheet1.xml", sheet1), ("xl/worksheets/sheet2.xml", sheet2),
                     ("xl/calcChain.xml", '<calcChain xmlns="x"/>'), ("xl/styles.xml", styles)):
            z.writestr(n, t)
    return buf.getvalue()


class PsgG15(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.d = self.tmp.name
        rp, _ = write_fixture(self.d)
        self.recon = json.load(open(rp, encoding="utf-8"))
        self.units = self.recon["units"]

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def prog_ok(self, rows: list[dict] | None = None) -> list[dict]:
        import build_psg_docx as g
        ok, bad = g.validate_programme(rows or prog_rows(), self.recon, 2030, 2049)
        self.assertEqual(bad, [])
        return ok

    def test_pg60_ecriture_des_cellules_et_recalcul(self) -> None:
        b = tc.Book(mini_xlsx())
        b.set("Feuille un", "A1", 2.5)                       # case vide : style gardé
        b.set("Feuille un", "B1", "texte & <signe>")         # case absente : insérée entre A1 et C1
        b.set("Feuille un", "A2", 1)                         # ligne auto-fermante
        b.set("Feuille un", "B3", 4)                         # ligne absente : insérée entre 2 et 4
        b.set("Feuille un", "E1", 1)                         # hors de spans : spans élargi
        x = b.xml["Feuille un"]
        self.assertIn('<c r="A1" s="3"><v>2.5</v></c><c r="B1" t="inlineStr"><is><t xml:space="preserve">texte &amp; '
                      '&lt;signe&gt;</t></is></c><c r="C1" s="4">', x)
        self.assertIn('<row r="2" spans="1:3"><c r="A2"><v>1</v></c></row><row r="3"><c r="B3"><v>4</v></c></row><row r="4"', x)
        self.assertIn('spans="1:5"', x)
        with self.assertRaises(ValueError):
            b.set("Feuille un", "A4", 1)
        self.assertEqual(b.get("Feuille un", "B1"), "texte & <signe>")
        self.assertEqual(b.formulas("Feuille un")["C4"], "SUM(C1:C3)")
        b.recalc()
        self.assertEqual((b.get("Feuille un", "A4"), b.get("Feuille un", "B4"), b.get("Feuille un", "C4")), (3.5, 4.0, 5.0))
        self.assertEqual(b.get("Feuille deux", "A1"), 8.5)
        self.assertIn('fullCalcOnLoad="1"', b.text("xl/workbook.xml"))
        self.assertNotIn("calcChain", b.text("xl/_rels/workbook.xml.rels") + b.text("[Content_Types].xml"))
        self.assertNotIn("xl/calcChain.xml", b.order)
        b.set_wrapped("Feuille un", "C1", "long texte")
        self.assertIn('<xf numFmtId="9" applyAlignment="1"><alignment vertical="center" wrapText="1"/></xf></cellXfs>',
                      b.text("xl/styles.xml"))
        self.assertIn('<cellXfs count="6">', b.text("xl/styles.xml"))
        self.assertIn('<c r="C1" s="5" t="inlineStr">', b.xml["Feuille un"])
        self.assertIn('<row r="1" ht="31" customHeight="1" spans="1:5">', b.xml["Feuille un"])   # deux lignes de texte
        b.set_wrapped("Feuille un", "B1", "court")
        self.assertIn('<row r="1" ht="31" customHeight="1" spans="1:5">', b.xml["Feuille un"])   # jamais réduite
        b.clone("Feuille un", "Feuille un (2)")
        b.add_text_sheet("Notes", ["ligne une", "", "ligne " + "très longue " * 20])
        self.assertEqual(b.names(), ["Feuille un", "Feuille un (2)", "Feuille deux", "Notes"])
        wb = b.text("xl/workbook.xml")
        self.assertIn('localSheetId="2"', wb)                # zone d'impression de « Feuille deux » décalée
        self.assertNotIn('r:id="rId1"', b.xml["Feuille un (2)"].split("<pageSetup")[1])
        self.assertEqual(b.text("[Content_Types].xml").count("worksheet+xml"), 2)
        data1, data2 = b.save(), b.save()
        self.assertEqual(data1, data2)
        z = zipfile.ZipFile(io.BytesIO(data1))
        self.assertEqual(sorted(n for n in z.namelist() if n.startswith("xl/worksheets/")),
                         ["xl/worksheets/sheet1.xml", "xl/worksheets/sheet2.xml", "xl/worksheets/sheet3.xml",
                          "xl/worksheets/sheet4.xml"])
        notes = z.read("xl/worksheets/sheet4.xml").decode()
        self.assertEqual(len(re.findall(r"<row ", notes)), 3)     # ligne vide sautée, ligne longue coupée en deux
        self.assertIn('<dimension ref="A1:E4"/>', z.read("xl/worksheets/sheet1.xml").decode())

    def test_pg61_formules(self) -> None:
        self.assertEqual(tc.shift_formula("SUM(C3:I3)+$A$1+'p 1'!B2", 2, 1), "SUM(D5:J5)+$A$1+'p 1'!C4")
        vals = {("s", "A1"): 1.0, ("s", "A2"): 2.0, ("t", "B1"): 4.0}
        f = lambda sh, ref: vals.get((sh, ref), 0.0)  # noqa: E731
        self.assertEqual(tc.eval_formula("SUM(A1:A2)", "s", f), 3.0)
        self.assertEqual(tc.eval_formula("SUM(A1+'t'!B1+t!B1)", "s", f), 9.0)
        for bad in ("A1*2", "AVERAGE(A1:A2)", "SUM(A1)-A2"):
            with self.assertRaises(SystemExit):
                tc.eval_formula(bad, "s", f)
        self.assertEqual((tc.ares(2.02), tc.centiares(0.486), tc.pct("20 %"), tc.pct("12,5%"), tc.pct("1/3")),
                         (202.0, 4860.0, 0.2, 0.125, "1/3"))
        self.assertEqual((tc.header_value("Aucun en cours : rien"), tc.header_value("12/03/2027"), tc.header_value("")),
                         ("aucun", "12/03/2027", None))

    def test_pg62_repartition_refusee(self) -> None:
        prog, nom = self.prog_ok(), classement()
        self.assertEqual(tc.check_repartition(repartition(), prog, self.units, ITINS, nom), [])

        def errs(mut, itins=ITINS) -> list[str]:
            r = repartition()
            mut(r)
            return tc.check_repartition(r, prog, self.units, itins, nom)

        def has(text: str, es: list[str]) -> None:
            self.assertTrue(any(text in e for e in es), es)

        has("1-T2 : unité du programme sans tableau", errs(lambda r: r["units"].pop("1-T2")))
        has("tableau « page 99 » hors de la liste", errs(lambda r: r["units"]["1-T2"].update(table="page 99")))
        has("1-T2 : tableau « page 13-2 » incohérent avec le traitement « conversion en futaie régulière »",
            errs(lambda r: r["units"]["1-T2"].update(table="page 13-2")))
        has("1-T1 : tableau « Page 19-1 » incohérent avec la ligne 4.4 « Futaie feuillue régulière »",
            errs(lambda r: r["units"]["1-T1"].update(table="Page 19-1")))
        has("itinéraire SRGS «  » absent ou inconnu", errs(lambda r: None, {**ITINS, "1-T1": {"classe": "FRE"}}))
        has("traitement « moindre intervention » (itinéraire 7.0) sans tableau",
            errs(lambda r: None, {**ITINS, "1-T1": {"classe": "FRE", "itineraire": "7.0"}}))
        has("page 18-1 : libellé de coupe « 1re éclaircie » sans colonne",
            errs(lambda r: r["colonnes"]["page 18-1"].pop("1re éclaircie")))
        has("colonne « Plantation en plein » est une colonne de travaux",
            errs(lambda r: r["colonnes"]["page 18-1"]["1re éclaircie"].update(colonne="Plantation en plein")))
        has("colonne « Jardinatoire dans la futaie » absente du tableau",
            errs(lambda r: r["colonnes"]["page 18-1"]["1re éclaircie"].update(colonne="Jardinatoire dans la futaie")))
        has("« Visite diagnostic » en observation seule sans motif",
            errs(lambda r: r["colonnes"]["page 18-1"]["Visite diagnostic"].pop("motif")))
        has("« Coupe de balivage » : source absente", errs(lambda r: r["colonnes"]["page 15-1"]["Coupe de balivage"].update(sources=[])))
        has("1-T1 : source du choix du tableau absente", errs(lambda r: r["units"]["1-T1"].update(sources=[" "])))
        has("observation vide", errs(lambda r: r["colonnes"]["page 18-1"]["Dépressage"].update(observation=" ")))
        has("libellé « Élagage » absent du programme", errs(lambda r: r["colonnes"]["page 18-1"].update(
            {"Élagage": {"colonne": "Taille et/ou élagage", "sources": ["x"]}})))
        has("9-T9 : unité sans ligne au programme", errs(lambda r: r["units"].update({"9-T9": {"table": "page 18-1", "sources": ["x"]}})))
        has("marqué « lecture IA »", errs(lambda r: r.update(read_mode="relu")))
        has("validation incomplète", errs(lambda r: r.update(validation={"by": "x", "at": "2026-12-11"})))
        has("nature « Route » hors de la liste", errs(lambda r: r["autres"].append({"nature": "Route", "sources": ["x"]})))
        has("donnée plusieurs fois", errs(lambda r: r["autres"].append(dict(r["autres"][0]))))
        has("longueur_m doit être un nombre positif", errs(lambda r: r["autres"][0].update(longueur_m="300 m")))
        has("OLD par défaut", errs(lambda r: r.update(old_defaut={"value": "peut-être", "sources": ["x"]})))

    @unittest.skipUnless(HAVE_MODEL, "classeur du CNPF absent (data/reference, hors Git) : test de bout en bout sauté")
    def test_pg63_classeur_rempli(self) -> None:
        model = open(MODEL, "rb").read()
        answers = {"A1-2": "Aucun engagement DEFI", "A1-3": "Aucun"}
        args = (model, self.recon, answers, prog_rows(), ITINS, classement(validated=False), HEIGHTS, repartition(), ["essai"])
        data, summ = tc.build_book(*args)
        self.assertEqual(data, tc.build_book(*args)[0])                     # identique à la relance
        b = tc.Book(data)
        self.assertEqual(b.names()[-1], tc.README)
        self.assertEqual(b.names()[:-1], [n for n in tc.Book(model).names()])
        # pages 10 : 1-T1 (2 ha, 15,0 m arrondi → 10 à 15 m) et 1-T2 (1,5 ha, taillis exploitable), en ares
        self.assertEqual((b.get("page 10-1", "C2"), b.get("page 10-1", "C11"), b.get("page 10-1", "C3")), ("1", 200.0, 150.0))
        self.assertEqual((b.get("page 10-1", "J35"), b.get("page 10-3", "J35"), b.get("page 10-3", "J11")), (350.0, 350.0, 200.0))
        self.assertIn("Proposition de l'assistant", b.get("page 10-1", "A37"))
        self.assertIn("'page 10-1'!$A$1:$J$37", b.text("xl/workbook.xml"))
        # coupes et travaux : coupe et travaux de 2031 réunis, taux en pourcentage, visite en observation seule
        self.assertEqual([b.get("page 18-1", f"{c}7") for c in "ABCEFK"], [2031.0, "1-T1", "non", 0.2, 200.0, 150.0])
        self.assertIsNone(b.get("page 18-1", "C8"))                         # OLD : coupes seulement
        self.assertEqual(b.get("page 18-1", "M7"), "dépressage")
        self.assertEqual((b.get("page 18-1", "A8"), b.get("page 18-1", "M8")), (2032.0, "Visite diagnostic (2 ha)"))
        self.assertEqual((b.get("page 18-1", "F39"), b.get("page 18-1", "K39")), (200.0, 150.0))
        self.assertEqual((b.get("page 15-1", "B7"), b.get("page 15-1", "E7"), b.get("page 15-1", "G7")), ("1-T2", 0.25, 150.0))
        self.assertIn("Proposition de l'assistant", b.get("page 18-1", "A3"))
        self.assertIsNone(b.get("page 13-2", "A3"))                         # tableau vide : pas de mention
        self.assertEqual((b.get("Page 17", "E6"), b.get("Page 17", "F6")), (300.0, "Réouverture des pistes"))
        # annexe 1 : une commune par bloc, surfaces en centiares, total corrigé du second bloc
        self.assertEqual((b.get("Annexe 1", "A6"), b.get("Annexe 1", "D8"), b.get("Annexe 1", "D40")),
                         ("Commune : Alpha", 20000.0, 20000.0))
        self.assertEqual((b.get("Annexe 1(2)", "A6"), b.get("Annexe 1(2)", "D23"), b.get("Annexe 1(2)", "D45")),
                         ("Commune : Beta", 15000.0, 0.0))
        self.assertEqual(b.formulas("Annexe 1(2)")["D45"], "SUM(D30:D44)")
        self.assertEqual(b.get("Annexe 1", "A5"), "Date du dernier engagement DEFI souscrit le cas échéant : aucun")
        self.assertEqual(summ["programme"]["cut_ha"], 3.5)
        self.assertEqual((summ["programme"]["cut_cols_ha"], summ["programme"]["work_cols_ha"]), (3.5, 1.5))
        self.assertEqual(summ["tables"]["page 18-1"]["obs_only_ha"], {"Visite diagnostic": 2.0})
        readme = re.sub(r"\s+", " ", " ".join(str(b.get(tc.README, f"A{i}") or "") for i in range(1, 120)))
        for txt in ("proposé par l'assistant (lecture IA), NON VALIDÉ", "Répartition proposée par l'assistant",
                    "« Visite diagnostic » → observation seule", "1-T1 → page 18-1", "Correction du modèle",
                    "nom du propriétaire", "1 ha = 100 a = 10 000 ca"):
            self.assertIn(txt, readme)
        # sans répartition : tableaux de coupes vides, signalés
        data2, summ2 = tc.build_book(model, self.recon, answers, prog_rows(), ITINS, classement(), HEIGHTS, None, ["essai"])
        b2 = tc.Book(data2)
        self.assertIsNone(b2.get("page 18-1", "A7"))
        self.assertIsNone(b2.get("page 10-1", "A37"))
        self.assertIn("NON REMPLIS", "\n".join(str(b2.get(tc.README, f"A{i}") or "") for i in range(1, 60)))

    @unittest.skipUnless(HAVE_MODEL, "classeur du CNPF absent (data/reference, hors Git) : test de bout en bout sauté")
    def test_pg64_feuilles_de_suite_et_refus(self) -> None:
        model = open(MODEL, "rb").read()
        data, summ = tc.build_book(model, self.recon, {}, prog_rows(n_extra=40), ITINS, classement(), HEIGHTS, repartition(),
                                   ["essai"])
        b = tc.Book(data)
        names = b.names()
        self.assertEqual(names[names.index("page 18-1") + 1], "page 18-1 (2)")
        self.assertEqual(summ["tables"]["page 18-1"]["sheets"], ["page 18-1", "page 18-1 (2)"])
        self.assertEqual(b.get("page 18-1 (2)", "F39"), 0.0)
        self.assertEqual(sum(b.get(s, "K39") for s in ("page 18-1", "page 18-1 (2)")), 150.0 + 40 * 50.0)
        wb = b.text("xl/workbook.xml")
        for sheet in ("Annexe 1", "Annexe 1(2)", "page 10-1"):
            lid = re.search(rf"localSheetId=\"(\d+)\">'{re.escape(sheet)}'!", wb).group(1)
            self.assertEqual(int(lid), names.index(sheet), sheet)
        bad = bytearray(model)
        bad[-1] ^= 1
        with self.assertRaises(SystemExit):
            tc.build_book(bytes(bad), self.recon, {}, prog_rows(), ITINS, classement(), HEIGHTS, None, [])
        rec = copy.deepcopy(self.recon)
        rec["forest_parcels"] = [{"code": str(i), "area_declared_ha": 1} for i in range(21)]
        with self.assertRaises(SystemExit):
            tc.fill_p10(tc.Book(model), classement(), self.units, HEIGHTS, lambda h: "10 à 15 m",
                        [f["code"] for f in rec["forest_parcels"]])
        rec = copy.deepcopy(self.recon)
        rec["cadastral"] = rec["cadastral"] + [dict(rec["cadastral"][1], number=str(n)) for n in range(3, 40)]
        with self.assertRaises(SystemExit):
            tc.fill_annex(tc.Book(model), rec["cadastral"], {})
        r = repartition()
        r["units"]["1-T1"]["table"] = "page 13-2"
        with self.assertRaises(SystemExit):
            tc.build_book(model, self.recon, {}, prog_rows(), ITINS, classement(), HEIGHTS, r, [])

    @unittest.skipUnless(HAVE_MODEL, "classeur du CNPF absent (data/reference, hors Git) : test de bout en bout sauté")
    def test_pg65_ligne_de_commande(self) -> None:
        import psg_form as f
        fiche = os.path.join(self.d, "fiche.xlsx")
        f.write_form(fiche, [("A1-2", "r", "q", "Aucun")], "essai", programme=prog_rows(),
                     itineraries=[{"unit": c, "classe": v["classe"], "itineraire": v["itineraire"]} for c, v in ITINS.items()])
        paths = {}
        for k, v in (("nom", classement()), ("rep", repartition()), ("h", HEIGHTS)):
            paths[k] = os.path.join(self.d, k + ".json")
            with open(paths[k], "w", encoding="utf-8") as fh:
                json.dump(v, fh, ensure_ascii=False)
        out, summ = os.path.join(self.d, "t.xlsx"), os.path.join(self.d, "t.json")
        argv = ["--modele", MODEL, "--reconstruction", os.path.join(self.d, "export.json"), "--answers", fiche,
                "--nomenclature", paths["nom"], "--hauteurs", paths["h"], "--repartition", paths["rep"], "--out", out,
                "--summary", summ]
        with contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(tc.main(argv), 0)
        first = open(out, "rb").read()
        s = json.load(open(summ, encoding="utf-8"))
        self.assertEqual(s["out_sha256"], hashlib.sha256(first).hexdigest())
        self.assertEqual((s["programme"]["rows"], s["programme"]["cut_cols_ha"]), (4, 3.5))
        self.assertEqual(s["tables"]["page 15-1"]["lines"], 1)
        readme = "\n".join(str(tc.Book(first).get(tc.README, f"A{i}") or "") for i in range(1, 30))
        self.assertIn("répartition des coupes et travaux : rep.json (sha256", readme)
        with contextlib.redirect_stdout(io.StringIO()):
            tc.main(argv)
        self.assertEqual(open(out, "rb").read(), first)                   # identique à la relance

if __name__ == "__main__":
    unittest.main()
