"""Lot G178 : dernières coupes de natures différentes, régénération naturelle engagée au programme (01/01/2027)."""
import os
import unittest

import build_psg_docx as b
import propositions as pr

DOC = pr.load_rules(os.path.join(os.path.dirname(os.path.abspath(__file__)), "regles_srgs_bfc_2023.json"))
OAK = "chênes autochtones"
UNITS = [{"code": "A", "fp": "", "area_declared_ha": 1.0}]


def cut(year, nature, rate=""):
    return {"row": "Coupes 1", "unit": "A", "year": year, "cut": nature, "rate": rate, "cut_ha": 1.0, "work": "", "work_ha": ""}


def work(year, nature):
    return {"row": "Travaux 1", "unit": "A", "year": year, "cut": "", "rate": "", "cut_ha": "", "work": nature, "work_ha": 1.0}


class PlusieursDernieresCoupes(unittest.TestCase):
    def test_lecture(self):
        self.assertEqual(pr.last_cuts("grumes 1980 ; chauffage 2024"), [("grumes", 1980), ("chauffage", 2024)])
        self.assertEqual(pr.last_cuts("coupe de grumes en 1980 et bois de chauffage (2024)"),
                         [("coupe de grumes", 1980), ("bois de chauffage", 2024)])
        self.assertEqual(pr.last_cut("grumes 1980 ; chauffage 2024"), (2024, "multi"))
        for same in ("1980", "2015 au plus tard", "jamais", "", "≤ 2015"):
            self.assertEqual(pr.last_cuts(same), [])
        self.assertEqual(pr.last_cut("1980"), (1980, "exact"))
        self.assertEqual(pr.last_cut("2015 au plus tard"), (2015, "max"))
        self.assertEqual(pr.last_cut("jamais"), (None, "never"))
        for bad in ("1980 ; 2024", "grumes 1980 ; chauffage", "10 ans max", "grumes 1980 2024 ; chauffage 2024", "vers 1980"):
            self.assertEqual(pr.last_cut(bad), (None, "bad"), bad)

    def test_pas_de_faux_retard(self):
        plan = {"A": {"classe": "FRE", "itineraire": "1.3", "groupe": OAK, "derniere_coupe": "1980"}}
        prog = [cut(2027, "Coupe d'amélioration (conversion en futaie irrégulière)", "22 %"),
                cut(2039, "Coupe d'amélioration (conversion en futaie irrégulière)", "20 %")]
        k = b.srgs_checks(DOC, plan, UNITS, prog, 2027, 2047)
        self.assertTrue(k["res"]["proposals"][0]["overdue"])                 # une seule année : comportement inchangé
        plan["A"]["derniere_coupe"] = "grumes 1980 ; chauffage 2024"
        k = b.srgs_checks(DOC, plan, UNITS, prog, 2027, 2047)
        self.assertEqual(k["res"]["proposals"], [])
        (u, text), = k["res"]["non_evaluable"]
        self.assertIn("grumes 1980, chauffage 2024", text)
        self.assertIn("aucun retard", text)
        self.assertNotIn("illisible", text)
        self.assertEqual(k["cov"], [])
        self.assertIn("pas de retard calculé", k["cov_sum"]["A"][2])
        self.assertEqual(k["checks"], [])

    def test_coupes_du_programme_toujours_controlees(self):
        plan = {"A": {"classe": "FRE", "itineraire": "1.3", "groupe": OAK, "derniere_coupe": "grumes 1980 ; chauffage 2024"}}
        prog = [cut(2027, "Coupe d'amélioration", "40 %"), cut(2044, "Coupe d'amélioration", "20 %")]
        k = b.srgs_checks(DOC, plan, UNITS, prog, 2027, 2047)
        self.assertTrue(any("40" in t for _, t, _, _ in k["checks"]))        # taux au-delà de la limite
        self.assertTrue(any("17 ans sans coupe" in t for _, t, _, _ in k["cov"]))


class RegenerationEngagee(unittest.TestCase):
    PLAN = {"A": {"classe": "FRE", "itineraire": "1.1", "groupe": OAK, "derniere_coupe": "1980"}}

    def test_plus_d_eclaircie_proposee(self):
        k = b.srgs_checks(DOC, self.PLAN, UNITS, [cut(2027, "Coupe d'ensemencement", "50 %"), cut(2033, "Coupe définitive")], 2027, 2047)
        self.assertEqual(k["res"]["proposals"], [])
        (u, text, rule, page), = [n for n in k["res"]["notes"] if n[0] == "A"]
        self.assertIn("coupe d'ensemencement en 2027", text)
        self.assertIn("2 à 6 ans", text)
        self.assertEqual((rule, page), ("SRGS-F11", "76"))

    def test_sans_coupe_de_regeneration_rien_ne_change(self):
        k = b.srgs_checks(DOC, self.PLAN, UNITS, [cut(2027, "Éclaircie", "20 %")], 2027, 2047)
        self.assertTrue(k["res"]["proposals"])
        self.assertFalse([n for n in k["res"]["notes"] if "régénération naturelle engagée" in n[1]])

    def test_renouvellement_avant_la_coupe_definitive(self):
        cuts = [cut(2027, "Coupe d'ensemencement", "50 %"), cut(2033, "Coupe définitive")]
        k = b.srgs_checks(DOC, self.PLAN, UNITS, cuts + [work(2028, "Enrichissement")], 2027, 2047)
        self.assertFalse([a for a in k["wk"]["alerts"] if a[2] == "SRGS-F12r"])
        self.assertEqual([(r["cut_year"], r["work_year"]) for r in k["wk"]["renewals"]], [(2033, 2028)])
        k = b.srgs_checks(DOC, self.PLAN, UNITS, cuts, 2027, 2047)            # aucun travail de renouvellement : toujours signalé
        self.assertTrue([a for a in k["wk"]["alerts"] if a[2] == "SRGS-F12r"])
        k = b.srgs_checks(DOC, self.PLAN, UNITS, [cut(2033, "Coupe rase"), work(2028, "Plantation")], 2027, 2047)
        self.assertTrue([a for a in k["wk"]["alerts"] if a[2] == "SRGS-F12r"])  # coupe rase : travaux attendus APRÈS la coupe


class ReservesG179(unittest.TestCase):
    """Lot G179 : des arbres gardés en réserves, écrits en justification, ne font pas réclamer de coupe définitive."""
    CUTS = [cut(2027, "Coupe d'ensemencement", "50 %")]

    def plan(self, justif):
        return {"A": {"classe": "FRE", "itineraire": "1.1", "groupe": OAK, "derniere_coupe": "1980", "justif": justif}}

    def test_sans_justification_la_suite_est_reclamee(self):
        for justif in ("", "choix du gestionnaire"):
            k = b.srgs_checks(DOC, self.plan(justif), UNITS, self.CUTS, 2027, 2047)
            self.assertTrue([t for _, t, _, _ in k["checks"] if "sans coupe définitive" in t], justif)
            self.assertFalse([n for n in k["res"]["notes"] if "réserves" in n[1]])

    def test_reserves_ecrites(self):
        for justif in ("les arbres laissés sont gardés comme réserves", "Sur-réserves de chêne conservées"):
            k = b.srgs_checks(DOC, self.plan(justif), UNITS, self.CUTS, 2027, 2047)
            self.assertEqual(k["checks"], [], justif)
            (u, text, rule, page), = [n for n in k["res"]["notes"] if "réserves d'après" in n[1]]
            self.assertIn("à argumenter", text)
            self.assertEqual((rule, page), ("SRGS-F11", "76"))

    def test_le_taux_reste_controle(self):
        k = b.srgs_checks(DOC, self.plan("réserves"), UNITS, [cut(2027, "Coupe d'ensemencement", "70 %")], 2027, 2047)
        self.assertTrue(k["checks"])


if __name__ == "__main__":
    unittest.main()
