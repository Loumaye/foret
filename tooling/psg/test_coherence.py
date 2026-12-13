#!/usr/bin/env python3
"""Tests du lot G23 : contrôles de cohérence (coherence.py). Données inventées pour le test, aucune donnée réelle."""
from __future__ import annotations

import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import coherence as co  # noqa: E402

GUIDE = {"units": [
    {"unit": "10", "production": {"conseillees": ["chêne sessile", "hêtre¹"], "possibles": ["érable sycomore²", "résineux"],
                                  "a_eviter": ["frêne (gras)", "douglas"]},
     "patrimoniale": {"conseillees": ["chêne sessile", "tilleuls"]}},
    {"unit": "4", "production": {"conseillees": ["chêne pédonculé", "chêne sessile"], "possibles": [], "a_eviter": []},
     "patrimoniale": {"conseillees": []}},
]}
UNITS = [{"code": "1-T3", "fp": "1", "stand_type_code": "T3"}, {"code": "2-T5", "fp": "2", "stand_type_code": "T5"},
         {"code": "3-T3", "fp": "3", "stand_type_code": "T3"}]
FIELDS = {"species": "Essences principales", "companion": "Accompagnement"}


def comp(v):
    return {"status": "COMPUTED", "value": v}


INV = {"strata": {"Chênaie": {"n_ha": comp(400.4), "species": {"Chêne": {"n_ha": comp(250.2)}, "Hêtre": {"n_ha": comp(150.2)}}}}}


class Species(unittest.TestCase):
    def setUp(self):
        self.voc = co.vocabulary(GUIDE, ["Chêne", "Hêtre"], ["Cèdre de l'Atlas", "Tilleul à petites feuilles", "Douglas"])

    def run_on(self, work, station="10", objective="production ligneuse", unit="1-T3"):
        st = {unit: {"station": station, "objective": objective}}
        return co.check_species(UNITS, st, GUIDE, [{"unit": unit, "year": "2030", "work": work, "obs": "", "row": "Travaux 2"}],
                                self.voc)

    def test_guide_names_cleaned_and_categories_skipped(self):
        self.assertEqual(co.clean_guide_name("érable sycomore² hors sol engorgé"), "érable sycomore")
        self.assertEqual(co.clean_guide_name("chêne pédondulé [sic] (gras)"), "chêne pédondulé")
        self.assertNotIn("resineux", self.voc)

    def test_avoid_is_an_alert(self):
        r = self.run_on("plantation de douglas")
        self.assertEqual([x["level"] for x in r], ["alerte"])
        self.assertIn("« à éviter »", r[0]["text"])

    def test_absent_cites_categories_without_mapping(self):
        r = self.run_on("enrichissement en cèdres")
        self.assertEqual(len(r), 1)
        self.assertEqual(r[0]["level"], "a_relire")
        self.assertIn("absente du tableau", r[0]["text"])
        self.assertIn("résineux", r[0]["text"])

    def test_listed_species_is_silent(self):
        self.assertEqual(self.run_on("plantation de chêne sessile et d'érable sycomore"), [])
        self.assertEqual(self.run_on("plantation de hêtres"), [])

    def test_genus_only_asks_to_specify(self):
        r = self.run_on("plantation de chênes", station="4")
        self.assertEqual(len(r), 1)
        self.assertIn("préciser l'essence", r[0]["text"])

    def test_patrimonial_objective_uses_patrimonial_list(self):
        self.assertEqual(self.run_on("plantation de tilleul à petites feuilles", objective="valeur patrimoniale"), [])
        r = self.run_on("plantation de hêtre", objective="valeur patrimoniale")
        self.assertIn("absente", r[0]["text"])

    def test_patrimonial_objective_without_list_in_guide(self):
        """G74 : guide à liste unique (Bailly 1995) : rien n'est comparé, et on le dit."""
        g = {"units": [{"unit": "1123", "production": {"conseillees": ["hêtre"], "possibles": [], "a_eviter": ["douglas"]}}]}
        st = {"1-T3": {"station": "1123", "objective": "valeur patrimoniale"}}
        r = co.check_species(UNITS, st, g, [{"unit": "1-T3", "year": "2030", "work": "plantation de douglas", "obs": "",
                                             "row": "Travaux 2"}], self.voc)
        self.assertEqual(len(r), 1)
        self.assertIn("ne donne pas de liste pour l'objectif « valeur patrimoniale »", r[0]["text"])

    def test_no_station_or_guide_no_check(self):
        self.assertEqual(self.run_on("plantation de douglas", station="99"), [])
        self.assertEqual(co.check_species(UNITS, {}, None, [], self.voc), [])


class Objectives(unittest.TestCase):
    def test_patrimonial_with_cut_or_planting(self):
        st = {"1-T3": {"station": "10", "objective": "valeur patrimoniale"}}
        cuts = [{"unit": "1-T3", "year": "2028", "cut": "Coupe d'amélioration", "row": "Coupes 3"}]
        works = [{"unit": "1", "year": "2031", "work": "Plantation", "row": "Travaux 4"},
                 {"unit": "1-T3", "year": "2031", "work": "Entretien de lisière", "row": "Travaux 5"}]
        r = co.check_objectives(UNITS, st, {}, cuts, works)
        self.assertEqual(len(r), 2)
        self.assertTrue(all("valeur patrimoniale" in x["text"] for x in r))

    def test_production_with_minimal_intervention(self):
        st = {"2-T5": {"station": "10", "objective": "production ligneuse"}}
        r = co.check_objectives(UNITS, st, {"2-T5": {"itineraire": "7.0"}}, [], [])
        self.assertEqual(len(r), 1)
        self.assertIn("7.0", r[0]["text"])
        self.assertEqual(co.check_objectives(UNITS, st, {"2-T5": {"itineraire": "1.2"}}, [], []), [])


class Densities(unittest.TestCase):
    def run_on(self, text):
        voc = co.vocabulary(GUIDE, ["Chêne", "Hêtre"], [])
        stands = {"T3": {"stratum": "Chênaie", "species": text}}
        return co.check_densities(stands, INV, FIELDS, {"T3": "Chênaie"}, voc)

    def test_species_figure_against_species(self):
        r = self.run_on("chêne sessile 280 tiges/ha")
        self.assertEqual(len(r), 1)
        self.assertIn("Chêne : 250 tiges/ha", r[0]["text"])
        self.assertIn("« Essences principales »", r[0]["text"])

    def test_equal_figure_is_silent(self):
        self.assertEqual(self.run_on("chêne 250 tiges/ha ; hêtre 150 tiges/ha"), [])

    def test_total_when_no_species(self):
        r = self.run_on("peuplement dense, 1 200 tiges/ha")
        self.assertIn("toutes essences : 400 tiges/ha", r[0]["text"])

    def test_skipped_when_several_species_or_diameter_classes(self):
        self.assertEqual(self.run_on("chêne et hêtre, 900 tiges/ha"), [])
        self.assertEqual(self.run_on("chêne 90 tiges/ha à partir de 20 cm"), [])

    def test_unknown_stratum_is_silent(self):
        self.assertEqual(co.check_densities({"T3": {"stratum": "", "species": "500 tiges/ha"}}, INV, FIELDS, {}, {}), [])


class Run(unittest.TestCase):
    def test_counts(self):
        st = {"1-T3": {"station": "10", "objective": "production ligneuse"}}
        works = [{"unit": "1-T3", "year": "2030", "work": "plantation de douglas", "obs": "", "row": "Travaux 2"}]
        r = co.run(UNITS, st, GUIDE, {}, [], works, {"T3": {"stratum": "Chênaie", "species": "chêne 300 tiges/ha"}}, INV, [],
                   FIELDS, {})
        self.assertEqual((r["alerts"], r["to_review"]), (1, 1))
        self.assertIn("ne corrige rien", r["note"])


if __name__ == "__main__":
    unittest.main()
