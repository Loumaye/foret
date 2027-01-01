"""Lot G177 : propositions de coupes et travaux relues sur les Combes et le bois d'entraînement (01/01/2027)."""
import os
import unittest

import build_psg_docx as b
import propositions as pr

DOC = pr.load_rules(os.path.join(os.path.dirname(os.path.abspath(__file__)), "regles_srgs_bfc_2023.json"))
OAK = "chênes autochtones"
ROB = "châtaignier, robinier, aulne, feuillus précieux, chêne rouge, hêtre"


def cut(unit, year, nature, rate="", n=1):
    return {"row": f"Coupes {n}", "unit": unit, "year": year, "cut": nature, "rate": rate, "cut_ha": 1.0, "work": ""}


class RegenerationNaturelle(unittest.TestCase):
    """Fiche 1.1, p. 76 : ensemencement 25 à 50 %, secondaires 30 à 50 %, définitive ; pas la limite des éclaircies."""
    PLAN = {"2-T2": {"classe": "FRE", "itineraire": "1.1", "groupe": OAK, "derniere_coupe": "1980"}}

    def test_coupes_progressives_acceptees(self):
        cuts = [cut("2-T2", 2027, "Coupe d'ensemencement", "50 %", 1), cut("2-T2", 2031, "Coupe secondaire", "40 %", 2),
                cut("2-T2", 2035, "Coupe définitive", "100 %", 3)]
        self.assertEqual(pr.check_cuts(cuts, self.PLAN, DOC), [])

    def test_taux_hors_fourchette(self):
        al = pr.check_cuts([cut("2-T2", 2027, "Coupe d'ensemencement", "60 %"), cut("2-T2", 2031, "Coupe définitive", "", 2)],
                           self.PLAN, DOC)
        self.assertEqual([(row, rid, page) for row, _, rid, page in al], [("Coupes 1", "SRGS-F11", "76")])
        self.assertIn("hors de la fourchette de 25 à 50 % d'une coupe d'ensemencement", al[0][1])

    def test_delai_entre_coupes_de_regeneration(self):
        al = pr.check_cuts([cut("2-T2", 2027, "Coupe d'ensemencement", "40 %"), cut("2-T2", 2040, "Coupe définitive", "", 2)],
                           self.PLAN, DOC)
        self.assertEqual(len(al), 1)
        self.assertIn("13 ans après la coupe de régénération de 2027", al[0][1])
        self.assertIn("2 à 6 ans", al[0][1])

    def test_ensemencement_sans_suite(self):
        al = pr.check_cuts([cut("2-T2", 2027, "Coupe d'ensemencement", "50 %")], self.PLAN, DOC)
        self.assertEqual(len(al), 1)
        self.assertIn("sans coupe définitive au programme après la coupe de 2027", al[0][1])

    def test_eclaircie_toujours_limitee(self):
        al = pr.check_cuts([cut("2-T2", 2027, "Coupe d'éclaircie", "50 %")], self.PLAN, DOC)
        self.assertTrue(any("supérieur au maximum de 30 %" in m for _, m, _, _ in al))

    def test_fiche_sans_renvoi_vers_la_1_1(self):
        plan = {"3-T3": {"classe": "FRE", "itineraire": "1.3", "derniere_coupe": "2015"}}
        al = pr.check_cuts([cut("3-T3", 2027, "Coupe d'ensemencement", "50 %")], plan, DOC)
        self.assertTrue(any("supérieur au maximum de 25 %" in m for _, m, _, _ in al))

    def test_apres_coupe_definitive_pas_de_rotation_reclamee(self):
        plan = {"5-T9": {"classe": "FRE", "itineraire": "1.1", "groupe": ROB, "derniere_coupe": "2020"}}
        rows = [cut("5-T9", 2028, "Coupe d'ensemencement", "40 %"), cut("5-T9", 2032, "Coupe définitive", "", 2)]
        al, summary = pr.check_coverage(rows, plan, DOC, 2027, 2047)
        self.assertEqual(al, [])
        late = pr.check_coverage([cut("5-T9", 2028, "Coupe d'éclaircie", "20 %")], plan, DOC, 2027, 2047)[0]
        self.assertTrue(any("aucune coupe saisie après 2028" in m for _, m, _, _ in late))


class PremiereIntervention(unittest.TestCase):
    """Rotation = temps entre deux coupes de même nature (glossaire, annexe 9) : une 1re éclaircie n'en a pas avant elle."""
    PLAN = {"5-T8": {"classe": "FRE", "itineraire": "1.2", "groupe": ROB, "derniere_coupe": "2015"}}
    UNITS = [{"code": "5-T8", "fp": "5", "area_declared_ha": 0.34}]

    def test_pas_de_coupe_due_ni_de_passage_en_retard(self):
        k = b.srgs_checks(DOC, self.PLAN, self.UNITS, [cut("5-T8", 2038, "1re éclaircie", "20 %")], 2026, 2045)
        self.assertEqual(k["res"]["proposals"], [])
        self.assertEqual(k["cov"], [])
        self.assertIn("1re intervention annoncée au programme", k["cov_sum"]["5-T8"][2])
        ne = dict(k["res"]["non_evaluable"])["5-T8"]
        self.assertIn("le programme annonce une 1re intervention en 2038", ne)
        self.assertIn("la coupe de 2015", ne)

    def test_coupe_ordinaire_toujours_controlee(self):
        k = b.srgs_checks(DOC, self.PLAN, self.UNITS, [cut("5-T8", 2038, "Coupe d'éclaircie", "20 %")], 2026, 2045)
        self.assertTrue(k["res"]["proposals"])
        self.assertTrue(any("coupe due au plus tard en 2027" in m for _, m, _, _ in k["cov"]))


class CoupesRapprochees(unittest.TestCase):
    """Deux coupes de natures différentes à moins de la rotation minimale, taux cumulés au-delà de la limite d'un passage."""
    def test_signalees_une_fois_par_unite(self):
        plan = {"3-T6": {"classe": "FRE", "itineraire": "1.3", "derniere_coupe": "2016"}}
        cuts = [cut("3-T6", 2026, "Coupe de conversion en futaie irrégulière", "20 %", 1), cut("3-T6", 2030, "Coupe de bois énergie", "25 %", 2),
                cut("3-T6", 2033, "Coupe de conversion en futaie irrégulière", "20 %", 3)]
        al = pr.check_cuts(cuts, plan, DOC)
        self.assertEqual([(row, rid) for row, _, rid, _ in al], [("Coupes 1", "SRGS-F13")])
        self.assertIn("2026 et 2030 (20 % + 25 %) ; 2030 et 2033 (25 % + 20 %)", al[0][1])
        self.assertIn("à vérifier", al[0][1])

    def test_espacees_ou_sous_la_limite(self):
        plan = {"3-T6": {"classe": "FRE", "itineraire": "1.3", "derniere_coupe": "2016"}}
        self.assertEqual(pr.check_cuts([cut("3-T6", 2026, "Coupe de conversion", "20 %"), cut("3-T6", 2031, "Coupe de bois énergie", "25 %", 2)],
                                       plan, DOC), [])
        self.assertEqual(pr.check_cuts([cut("3-T6", 2026, "Coupe de conversion", "10 %"), cut("3-T6", 2029, "Coupe de bois énergie", "15 %", 2)],
                                       plan, DOC), [])

    def test_futaie_et_taillis_limites_a_part(self):
        plan = {"1-T3": {"classe": "MFT", "itineraire": "4.2", "derniere_coupe": "2015 au plus tard", "tiges_avenir": "au moins 30"}}
        cuts = [cut("1-T3", 2026, "Coupe de conversion en futaie irrégulière", "20 %"), cut("1-T3", 2029, "Coupe de bois de chauffage", "20 %", 2)]
        self.assertEqual(pr.check_cuts(cuts, plan, DOC), [])


class TransformationEtMatrice(unittest.TestCase):
    def test_transformation_sans_donnee(self):
        def ne(**kw):
            return pr.propose({"9-T11": dict({"classe": "TAS/TAF", "itineraire": "5.2"}, **kw)}, DOC, 2026, 2045)["non_evaluable"]
        self.assertIn("surface terrière des arbres de qualité non saisie", ne()[0][1])
        self.assertEqual(ne(g="4"), [])
        self.assertEqual(ne(tiges_avenir="10"), [])
        self.assertEqual(len(ne(tiges_avenir="au moins 30")), 1)
        plant = pr.propose({"3-T5": {"classe": "FRE", "itineraire": "1.2", "groupe": ROB, "derniere_coupe": "2020"}}, DOC, 2026, 2045)
        self.assertEqual(plant["non_evaluable"], [])                 # 1.2 sur une futaie régulière : pas une transformation

    def test_fiche_d_une_autre_classe(self):
        res = pr.propose({"2-T2": {"classe": "FRE", "itineraire": "6.1", "g": "8"}, "3-T3": {"classe": "FIR", "itineraire": "2.4",
                                                                                              "derniere_coupe": "2020"}}, DOC, 2027, 2047)
        al = {u: m for u, m, rid, _ in res["alerts"] if rid == "SRGS-M"}
        self.assertIn("non prévu par la matrice pour cette classe ; pour la classe FRE, le même traitement", al["2-T2"])
        self.assertIn("est la fiche 1.2", al["2-T2"])
        self.assertIn("itinéraires de la matrice pour la classe FIR : ", al["3-T3"])
        self.assertIn("3.1 futaie irrégulière (conseillé)", al["3-T3"])


class RotationSouhaitee(unittest.TestCase):
    PLAN = {"3-T3": {"classe": "FIR", "itineraire": "3.1", "derniere_coupe": "2020"}}

    def test_dans_la_fourchette(self):
        res = pr.propose(self.PLAN, DOC, 2027, 2047, rotations={"3-T3": "12"})
        self.assertEqual([x["year"] for x in res["proposals"]], [2027, 2039])
        self.assertEqual({x["step_wished"] for x in res["proposals"]}, {12})
        base = pr.propose(self.PLAN, DOC, 2027, 2047)
        self.assertEqual([x["year"] for x in base["proposals"]], [2027, 2032, 2037, 2042, 2047])
        self.assertEqual({x["step_wished"] for x in base["proposals"]}, {None})

    def test_hors_fourchette(self):
        res = pr.propose(self.PLAN, DOC, 2027, 2047, rotations={"3-T3": "20"})
        self.assertEqual([x["year"] for x in res["proposals"]], [2027, 2032, 2037, 2042, 2047])
        self.assertTrue(any("rotation souhaitée de 20 ans hors de la fourchette de 5 à 12 ans" in m for _, m, _, _ in res["alerts"]))


if __name__ == "__main__":
    unittest.main()
