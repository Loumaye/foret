"""Lot G85 : argumentaire des choix sylvicoles rédigé à partir des données déjà saisies et des règles validées."""
import json
import os
import unittest

import argumentaire as ag
import propositions as pr

HERE = os.path.dirname(os.path.abspath(__file__))
DOC = json.load(open(os.path.join(HERE, "regles_srgs_bfc_2023.json"), encoding="utf-8"))
RULES = pr.validated(DOC)
COMP = {"plots": 5, "n_ha": {"mean": 342}, "g_ha": {"mean": 22.0}, "composition_g": {"Chêne": 0.61, "Charme": 0.39},
        "categories_g": {"PB": 0.2, "BM": 0.39, "GB": 0.3, "TGB": 0.11}}


class Argumentaire(unittest.TestCase):
    def test_conversion_irreguliere(self):
        rows = [{"unit": "3-T3", "year": 2027, "cut": "Coupe de transformation", "rate": "25 %"},
                {"unit": "3-T3", "year": 2039, "cut": "Coupe de transformation", "rate": "20 %"}]
        txt, alerts, pages = ag.unit_text("3-T3", "Futaie", 1.32, {"itineraire": "1.3", "groupe": "chênes autochtones"},
                                          DOC, RULES, COMP, {"status": "COMPUTED", "hdom_lidar": 25.6},
                                          {"quality": "moyenne", "health": ""}, {"favour": "chêne sessile", "introduce": "aucune"},
                                          rows, 2.34)
        self.assertIn("342 tiges/ha et 22,0 m²/ha", txt)
        self.assertIn("vise une surface terrière de 12 à 18 m²/ha", txt)
        self.assertIn("au-dessus de cette fourchette : les coupes prélèveront donc plus que l'accroissement", txt)
        self.assertIn("prélèvera 25 %, le maximum permis par la fiche 1.3", txt)
        self.assertIn("en deçà du maximum de 25 %", txt)
        self.assertIn("respecte la rotation de 5 à 12 ans", txt)
        self.assertIn("Essences à favoriser : chêne sessile.", txt)
        self.assertNotIn("introduire", txt)                       # « aucune » n'est pas une essence
        self.assertEqual(alerts, [])
        self.assertIn(78, pages)

    def test_ecarts_rendus_au_redacteur(self):
        rows = [{"unit": "A", "year": 2027, "cut": "Coupe", "rate": "40 %"},
                {"unit": "A", "year": 2030, "cut": "Coupe", "rate": "20 %"}]
        txt, alerts, _ = ag.unit_text("A", "", 1.0, {"itineraire": "1.3", "groupe": "chênes autochtones"}, DOC, RULES,
                                      COMP, None, None, None, rows, 2.0)
        self.assertNotIn("40 %, le maximum", txt)
        self.assertTrue(any("au-dessus du maximum de 25 %" in a for a in alerts))
        self.assertTrue(any("hors de la rotation de 5 à 12 ans" in a for a in alerts))

    def test_rien_sans_donnees(self):
        txt, alerts, _ = ag.unit_text("B", "", 1.0, {"itineraire": "7.0"}, DOC, RULES, None, None, None, None, [], 0)
        self.assertNotIn("inventaire", txt.lower())
        self.assertNotIn("LiDAR", txt)
        self.assertIn("fiche 7.0", txt)
