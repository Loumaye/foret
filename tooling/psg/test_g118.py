"""Lot G118 (demande de Loumaye du 15/12/2026) : RTG / CBPS. Reprise d'un PSG, rotation écrite des fiches, calendrier,
enregistrement automatique, relecture des règles par l'utilisateur, formulaire officiel du CNPF rempli."""
import json
import os
import tempfile
import unittest

import cbps
from test_cbps import REF, dossier

HERE = os.path.dirname(os.path.abspath(__file__))
FORM = os.path.join(HERE, "..", "..", "data", "corpus", "fr-bfc-cbps-2026", "cbps_formulaire_2023-04.pdf")
RECON = {"property": {"name": "Bois test"},
         "units": [{"code": "1-T1", "fp": "1", "stand_type_label": "Futaie irrégulière de chênes"},
                   {"code": "2-T2", "fp": "2", "stand_type_label": "futaie régulière de chênes"},
                   {"code": "2-T3", "fp": "2", "stand_type_label": "taillis simple"}],
         "cadastral": [{"commune_name": "Granges", "insee_code": "71225", "section": "A", "number": "676", "forest_parcels": "1",
                        "area_wooded_declared_ha": 0.4},
                       {"commune_name": "Granges", "insee_code": "71225", "section": "A", "number": "682", "forest_parcels": "2",
                        "area_wooded_declared_ha": 0.6},
                       {"commune_name": "Granges", "insee_code": "71225", "section": "", "number": "Tracé 1", "forest_parcels": "1",
                        "declared_section": "OA", "declared_number": "0677", "area_wooded_declared_ha": 1.3}]}
PROG = [{"year": "2027", "unit": "1-T1", "cut": "Coupe jardinatoire (de futaie irrégulière)", "cut_ha": "0.4", "rate": "20 %", "obs": ""},
        {"year": "2028", "unit": "2-T2", "work": "Dégagement de semis", "work_ha": "0,6", "obs": "(année 1 sur 2)"},
        {"year": "2045", "unit": "2-T2", "work": "Élagage", "work_ha": "0,6", "obs": ""}]
WISHES = {"1-T1": {"unit": "1-T1", "objective": "biodiversité, libre évolution"},
          "2-T2": {"unit": "2-T2", "objective": "production de bois d'œuvre"}}


class FromPsgTests(unittest.TestCase):
    def test_reprise(self) -> None:
        d = cbps.blank("Bois test", year=2027)
        d["parcels"] = cbps.parcels_from_recon(RECON)
        self.assertEqual([(p["section"], p["numero"]) for p in d["parcels"]], [("A", "676"), ("A", "682"), ("OA", "0677")])
        self.assertEqual(d["parcels"][2]["trace"], "Tracé 1")
        got = cbps.from_psg(d, RECON, PROG, WISHES, REF)
        self.assertEqual(got, {"types": 2, "fiches": 0, "objectives": ["Protection - Biodiversité", "Production de bois"], "rows": 2, "outside": 1, "natura": 0})
        a676, a682, oa = d["parcels"]
        self.assertEqual((a676["stand_type"], a676["fiche"]), ("FI", ""))      # deux fiches possibles : à choisir
        self.assertEqual(a682["stand_type"], "")                                # deux types différents : rien n'est choisi
        self.assertEqual(a682["commentaire"], "futaie régulière de chênes; taillis simple")
        self.assertEqual(oa["unites_psg"], "1-T1")
        cut = d["programme"][0]
        self.assertEqual((cut["kind"], cut["parcel"], cut["rate"], cut["assiette_ha"]), ("coupe", "A 676 ou OA 0677", "20", "0,4"))
        self.assertEqual(d["programme"][1]["parcel"], "A 682")
        self.assertIn("repris du PSG, à relire", d["notes"])
        # parcelle « A 676 ou OA 0677 » absente : signalée, jamais choisie à la place de l'utilisateur
        self.assertTrue(any("absente des parcelles" in x["text"] for x in cbps.check(d, REF)))
        r = cbps.blank("Bois test", "rtg", 2027)
        r["parcels"] = cbps.parcels_from_recon(RECON)
        self.assertEqual(cbps.from_psg(r, RECON, PROG, WISHES, REF)["rows"], 0)          # lot G119 : pas de programme dans un RTG


class RotationTests(unittest.TestCase):
    def test_rotation_ecrite(self) -> None:
        self.assertEqual(cbps.rotation(REF["fiches"][0]), (5, 12))
        self.assertIsNone(cbps.rotation(REF["fiches"][1]))
        d = dossier(programme=[{"kind": "coupe", "year": str(y), "parcel": "A 677", "nature": "Coupe jardinatoire (de futaie irrégulière)",
                                "assiette_ha": "1", "rate": "20"} for y in (2027, 2030)]
                    + [{"kind": "coupe", "year": "2031", "parcel": "A 677", "nature": "Coupe sanitaire (et extraction)", "assiette_ha": "1", "rate": ""}])
        msgs = [x["text"] for x in cbps.check(d, REF) if "rotation" in x["text"]]
        self.assertEqual(msgs, ["programme, ligne 2 : coupe 3 ans après la précédente sur A 677, la fiche 3.1 écrit une rotation de 5 à 12 ans "
                                "(CBPS, page 8)"])

    def test_calendrier(self) -> None:
        d = dossier(programme=[{"kind": "travaux", "year": "2029", "parcel": "A 677", "nature": "Élagage", "assiette_ha": "1"}])
        cal = cbps.calendar(d)
        self.assertEqual([c["year"] for c in cal], list(range(2027, 2037)))
        self.assertEqual(cal[2]["items"][0]["nature"], "Élagage")
        self.assertTrue(cal[-1]["end"])


class AutoSaveTests(unittest.TestCase):
    def test_une_version_par_seance(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            ident = cbps.create(tmp, dossier())
            self.assertEqual(cbps.save(tmp, ident, dossier(), auto=True), 2)
            self.assertEqual(cbps.save(tmp, ident, dossier(notes="a"), auto=True), 2)     # remplace l'enregistrement automatique
            self.assertEqual(cbps.save(tmp, ident, dossier(notes="b")), 3)                # version figée
            self.assertEqual(cbps.save(tmp, ident, dossier(notes="c"), auto=True), 4)     # la version figée reste intacte
            d, n = cbps.load(tmp, ident)
            self.assertEqual((n, d["notes"], d["_auto"]), (4, "c", True))
            self.assertNotIn("_auto", cbps.load.__globals__["_read"](os.path.join(cbps._dir(tmp, ident), "dossier_v3.json")))
            self.assertEqual(cbps.listing(tmp)[0]["this_year"], 0)


class VerifTests(unittest.TestCase):
    def test_relecture(self) -> None:
        rules = cbps.rule_list(REF)
        ids = [r["id"] for r in rules]
        self.assertIn("limits/0", ids)
        self.assertIn("fiche/3.1/plafonds", ids)
        with tempfile.TemporaryDirectory() as tmp:
            os.makedirs(os.path.join(tmp, "reglementaire-lecture-ia"))
            self.assertEqual(cbps.load_verif(tmp), {})                       # rien n'est coché d'avance
            v = cbps.set_verif(tmp, REF, "limits/0", "faux", "dit autre chose")
            self.assertEqual((v["limits/0"]["state"], v["limits/0"]["note"]), ("faux", "dit autre chose"))
            self.assertEqual(cbps.set_verif(tmp, REF, "limits/0", "").get("limits/0"), None)
            with self.assertRaises(cbps.DossierError):
                cbps.set_verif(tmp, REF, "inventee/1", "ok")
            with self.assertRaises(cbps.DossierError):
                cbps.set_verif(tmp, REF, "limits/0", "peut-être")


class FormTests(unittest.TestCase):
    def test_lignes(self) -> None:
        d = dossier(programme=[{"kind": "coupe", "year": "2028", "parcel": "A 677", "nature": "c"},
                               {"kind": "travaux", "year": "2028", "parcel": "A 677", "nature": "t"},
                               {"kind": "travaux", "year": "2028", "parcel": "A 677", "nature": "t2"}])
        ls = cbps.prog_lines(d)
        self.assertEqual([(x["cut"] or {}).get("nature") for x in ls], ["c", None])
        self.assertEqual([x["work"]["nature"] for x in ls], ["t", "t2"])

    def test_formulaire(self) -> None:
        try:
            import pymupdf
        except ImportError:
            self.skipTest("pymupdf absent")
        with tempfile.TemporaryDirectory() as tmp:
            other = os.path.join(tmp, "autre.pdf")
            doc = pymupdf.open()
            doc.new_page()
            doc.save(other)
            with self.assertRaises(cbps.DossierError):                      # autre formulaire : rien n'est écrit
                cbps.fill_form(dossier(), other, os.path.join(tmp, "x.pdf"))
            if not os.path.isfile(FORM):
                self.skipTest("formulaire du CNPF absent (data/ hors Git)")
            d = dossier(programme=[{"kind": "coupe", "year": "2028", "parcel": "A 677", "nature": "Coupe jardinatoire (de futaie irrégulière)",
                                    "assiette_ha": "1", "rate": "20"}])
            d["adherent"]["nom"] = "ESSAI"
            out = os.path.join(tmp, "f.pdf")
            r = cbps.fill_form(d, FORM, out)
            self.assertEqual((r["lines"], r["lines_over"], r["parcels_over"]), (1, 0, 0))
            txt = " ".join(p.get_text() for p in pymupdf.open(out))
            for want in ("ESSAI", "677", "2028", "Coupe jardinatoire", "20 % du volume"):
                self.assertIn(want, txt)


class PageTests(unittest.TestCase):
    def test_marqueurs(self) -> None:
        with open(os.path.join(HERE, "saisie.html"), encoding="utf-8") as fh:
            page = fh.read()
        for m in ("function cbFromPsg", "function cbFicheHelp", "function cbCalendar", "function cbRules", "function cbAutoSave",
                  "/api/cbps/formulaire", "Formulaire du CNPF", "Rien n'est coché d'avance",
                  "function cbParcelCard", "function cbHero", "cb-fold", "function cbFicheHelpFor"):
            self.assertIn(m, page)


if __name__ == "__main__":
    unittest.main()
