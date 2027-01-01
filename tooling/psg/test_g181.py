"""Lot G181 : un CBPS ou un RTG dans « En transition » et « En application » (suivi.json à côté du dossier)."""
import datetime
import json
import os
import tempfile
import unittest

import cbps
from test_cbps import dossier

HERE = os.path.dirname(os.path.abspath(__file__))
DAY = datetime.date(2029, 6, 1)
PROG = [{"kind": "coupe", "year": "2028", "parcel": "A 677", "nature": "Coupe d'amélioration = éclaircie", "assiette_ha": "2", "rate": "20"},
        {"kind": "travaux", "year": "2029", "parcel": "A 677", "nature": "Élagage", "assiette_ha": "1"},
        {"kind": "travaux", "year": "2029", "parcel": "A 677", "nature": "Élagage", "assiette_ha": "1"},
        {"kind": "travaux", "year": "2031", "parcel": "A 677", "nature": "Dégagement de semis", "assiette_ha": "1"}]


class PhaseCbpsTests(unittest.TestCase):
    def test_rien_de_note(self) -> None:
        p = cbps.phase(dossier(programme=PROG), {}, DAY)
        self.assertEqual([s["done"] for s in p["steps"]], [False] * 4)
        self.assertEqual((p["kind"], p["status"], p["active"], p["end"]), ("cbps", "à déposer", False, ""))
        self.assertIn("2027 à 2036", p["end_rule"])                      # années du programme, pas une date d'engagement
        self.assertEqual((p["suivi"]["planned"], p["suivi"]["late"], p["suivi"]["this_year"]), (4, 1, 2))

    def test_dix_ans_depuis_la_signature(self) -> None:
        p = cbps.phase(dossier(), {"signed": "2027-03-15", "sent": "2027-03-20", "decision": "approuve", "decision_date": "2027-06-01"}, DAY)
        self.assertEqual((p["start"], p["end"], p["active"], p["status"]), ("2027-03-15", "2037-03-15", True, "approuvé"))
        self.assertIn("1° du formulaire", p["end_rule"])
        self.assertEqual([s["done"] for s in p["steps"]], [True, True, False, True])
        self.assertEqual(cbps.phase(dossier(), {"signed": "2028-02-29"}, DAY)["end"], "2038-02-28")
        old = cbps.phase(dossier(), {"signed": "2015-01-10", "decision": "approuve"}, DAY)
        self.assertTrue(old["expired"])
        self.assertFalse(old["active"])

    def test_decision_sans_date_et_refus(self) -> None:
        p = cbps.phase(dossier(), {"sent": "2027-03-20", "decision": "refuse"}, DAY)
        self.assertEqual((p["status"], p["active"]), ("refusé", False))
        self.assertFalse(p["steps"][3]["done"])                          # décision notée sans date : pas une étape datée

    def test_suivi_du_programme(self) -> None:
        d = dossier(programme=PROG)
        keys = [ln["key"] for ln in cbps.suivi_lines(d)]
        self.assertEqual(len(set(keys)), 4)                              # deux lignes identiques gardent deux clés
        s = {"items": {keys[0]: {"state": "fait", "date": "2028-11-02", "note": "vendu"}, keys[1]: {"state": "abandonne"}}}
        su = cbps.phase(d, s, DAY)["suivi"]
        self.assertEqual((su["fait"], su["abandonne"], su["late"]), (1, 1, 0))
        self.assertEqual([ln["year"] for ln in su["next"]], [2029, 2031])


class PhaseRtgTests(unittest.TestCase):
    def test_etapes_et_duree_du_contrat(self) -> None:
        d = dossier(kind="rtg", rtg_org="COFORET", programme=PROG)
        p = cbps.phase(d, {}, DAY)
        self.assertEqual([s["id"] for s in p["steps"]], ["handed", "contract", "registered"])
        self.assertEqual((p["status"], p["active"], p["suivi"], p["lines"]), ("à remettre", False, None, []))   # pas de programme pour un RTG
        p = cbps.phase(d, {"handed": "2027-02-01", "contract": "2027-04-01"}, DAY)
        self.assertEqual((p["status"], p["active"], p["end"]), ("contrat signé", True, ""))                       # aucune durée supposée
        self.assertIn("ne donne pas de durée", p["end_rule"])
        p = cbps.phase(d, {"contract": "2027-04-01", "registered": "2027-05-01", "end": "2029-01-01"}, DAY)
        self.assertEqual((p["status"], p["active"], p["expired"]), ("engagé", False, True))


class StoreTests(unittest.TestCase):
    def test_suivi_a_cote_du_dossier(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            ident = cbps.create(tmp, dossier(programme=PROG))
            folder = os.path.join(cbps.root(tmp), ident)
            before = open(os.path.join(folder, "dossier_v1.json"), "rb").read()
            self.assertEqual(cbps.load_suivi(tmp, ident), {})
            key = cbps.suivi_lines(cbps.load(tmp, ident)[0])[0]["key"]
            s = cbps.save_suivi(tmp, ident, {"signed": "2027-03-15", "decision": "approuve", "items": {key: {"state": "fait", "date": "2028-10-01"}},
                                             "inconnu": "ignoré"})
            self.assertEqual(sorted(os.listdir(folder)), ["dossier_v1.json", "suivi.json"])      # aucune nouvelle version du dossier
            self.assertEqual(open(os.path.join(folder, "dossier_v1.json"), "rb").read(), before)
            self.assertNotIn("inconnu", s)
            self.assertEqual(cbps.load_suivi(tmp, ident)["items"][key]["state"], "fait")
            self.assertEqual(cbps.load(tmp, ident)[1], 1)
            got = cbps.phases(tmp, DAY)
            self.assertEqual([(x["id"], x["kind"], x["status"], x["suivi"]["fait"]) for x in got], [(ident, "cbps", "approuvé", 1)])

    def test_refus(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            ident = cbps.create(tmp, dossier())
            for bad in ({"signed": "15/03/2027"}, {"decision": "agree"}, {"mode": "pigeon"}, {"items": {"k": {"state": "peut-être"}}},
                        {"notes": "x" * 2001}, {"items": []}, "texte"):
                with self.assertRaises(cbps.DossierError, msg=str(bad)[:40]):
                    cbps.save_suivi(tmp, ident, bad)
            self.assertFalse(os.path.exists(os.path.join(cbps.root(tmp), ident, "suivi.json")))
            with self.assertRaises(cbps.DossierError):
                cbps.save_suivi(tmp, "../ailleurs", {})

    def test_dossier_illisible_signale(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            ident = cbps.create(tmp, dossier())
            open(os.path.join(cbps.root(tmp), ident, "suivi.json"), "w").write("{pas du json")
            got = cbps.phases(tmp, DAY)
            self.assertIn("illisible", got[0]["error"])


class ServerTests(unittest.TestCase):
    def test_routes(self) -> None:
        import saisie

        class Server:
            pass
        with tempfile.TemporaryDirectory() as tmp:
            srv = Server()
            srv.data_root = tmp
            ident = cbps.create(tmp, dossier(kind="rtg", rtg_org="CFBL"))
            r = saisie.cbps_suivi_get(srv, {"id": ident})
            self.assertEqual((r["data"], r["phase"]["kind"], r["version"]), ({}, "rtg", 1))
            r = saisie.cbps_suivi_save(srv, {"id": ident, "data": {"handed": "2027-02-01"}})
            self.assertEqual(r["phase"]["status"], "tableau remis")
            with self.assertRaises(cbps.DossierError):
                saisie.cbps_suivi_save(srv, {"id": "inconnu", "data": {}})


class PageTests(unittest.TestCase):
    def test_marqueurs(self) -> None:
        html = open(os.path.join(HERE, "saisie.html"), encoding="utf-8").read()
        for want in ("/api/cbps/suivi/lire", "phdSection(k, DOS, now)", "CBPS et RTG (", 'PHD.k === "trans"', 'PHD.k === "suivi"'):
            self.assertIn(want, html)
        py = open(os.path.join(HERE, "saisie.py"), encoding="utf-8").read()
        self.assertIn('"/api/cbps/suivi": lambda b: cbps_suivi_save', py)


if __name__ == "__main__":
    unittest.main()
