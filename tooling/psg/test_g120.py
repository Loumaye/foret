"""Lot G120 (demande de François du 16/12/2026) : « En application », suivi des coupes et travaux déclarés réalisés."""
import json
import os
import tempfile
import types
import unittest

import saisie

HERE = os.path.dirname(os.path.abspath(__file__))


def server(folder):
    return types.SimpleNamespace(session=types.SimpleNamespace(form=os.path.join(folder, "fiche_v1.xlsx")))


class TransitionTests(unittest.TestCase):
    """Lot G121 : « En transition »."""
    def test_enregistre(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            self.assertEqual(saisie.transition_get(sv)["data"], {})
            d = {"sent": "2027-01-10", "mode": "courrier", "to": "CNPF", "requests": [{"date": "2027-02-01", "what": "préciser 3-T3"}],
                 "decision": "agree", "decision_date": "2027-06-01", "checked": {"Brouillon du PSG": True}}
            out = saisie.transition_save(sv, {"data": d})["data"]
            self.assertEqual((out["decision"], out["requests"][0]["answered"], out["checked"]), ("agree", "", {"Brouillon du PSG": True}))
            self.assertEqual(saisie.transition_get(sv)["data"], out)

    def test_refus(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            for bad in ({"decision": "peut-être"}, {"mode": "pigeon"}, {"sent": "janvier"}, {"requests": "x"}, {"notes": "x" * 2001}):
                with self.assertRaises(saisie.InputError):
                    saisie.transition_save(server(tmp), {"data": bad})
            self.assertFalse(os.path.exists(os.path.join(tmp, "transition.json")))


class SuiviTests(unittest.TestCase):
    def test_enregistre_et_relit(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            self.assertEqual(saisie.suivi_get(sv)["items"], {})
            items = {"cuts|3-T3|2027|coupe de transformation|1": {"state": "fait", "date": "2027-03-01", "ha": "1,3", "note": "ETF"},
                     "works|2-T2|2028|enrichissement|1": {"state": "reporte", "to_year": "2029"},
                     "works|2-T2|2029|dépressage|1": {"state": "", "note": ""}}
            out = saisie.suivi_save(sv, {"items": items})["items"]
            self.assertEqual(sorted(out), sorted(list(items)[:2]))            # ligne vide : non gardée
            self.assertEqual(out["cuts|3-T3|2027|coupe de transformation|1"]["ha"], "1.3")
            self.assertEqual(saisie.suivi_get(sv)["items"], out)
            saisie.suivi_save(sv, {"items": {}})
            self.assertEqual(len([f for f in os.listdir(tmp) if f.startswith("suivi")]), 1)   # pas de fichier avant la séance : rien à copier
            sv2 = server(tmp)                                                                    # nouvelle séance : une copie de l'état d'avant
            saisie.suivi_save(sv2, {"items": items})
            saisie.suivi_save(sv2, {"items": items})
            self.assertEqual(sorted(f for f in os.listdir(tmp) if f.startswith("suivi")), ["suivi.1.json", "suivi.json"])

    def test_refus(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            for bad in ({"state": "peut-être"}, {"state": "fait", "date": "1er mars"}, {"state": "reporte", "to_year": "l'an prochain"},
                        {"state": "fait", "ha": "beaucoup"}, {"note": "x" * 401}):
                with self.assertRaises(saisie.InputError):
                    saisie.suivi_save(server(tmp), {"items": {"k": bad}})
            self.assertFalse(os.path.exists(os.path.join(tmp, "suivi.json")))

    def test_page(self) -> None:
        with open(os.path.join(HERE, "saisie.html"), encoding="utf-8") as fh:
            page = fh.read()
        for m in ("function renderSuivi", 'id="view-suivi"', "Suivi du PSG", "en retard", "Bilan par unité", 'show("suivi")', "function renderTrans", 'id="view-trans"', 'show("trans")'):
            self.assertIn(m, page)


if __name__ == "__main__":
    unittest.main()
