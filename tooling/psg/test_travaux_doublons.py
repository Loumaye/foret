"""Lot G88 : travaux probablement écrits deux fois (proposition, jamais de retrait automatique)."""
import unittest

import travaux_doublons as td


def w(year, unit, work, obs=""):
    return {"year": year, "unit": unit, "work": work, "obs": obs}


class Doublons(unittest.TestCase):
    def test_plus_precis_garde(self):
        rows = [w("2029", "2", "Dégagement"), w("2029", "2", "Dégagement de plantation", "(année 1 sur 3)")]
        self.assertEqual([x["index"] for x in td.propose(rows)], [0])

    def test_pluriel_et_naturel(self):
        rows = [w("2028", "2", "Dégagements régénération naturel"), w("2028", "2", "Dégagement de régénération", "(année 1 sur 4)")]
        self.assertEqual([x["index"] for x in td.propose(rows)], [0])

    def test_a_plus_b(self):
        rows = [w("2028", "3", "Enrichissement plus dégagement"), w("2028", "3", "Enrichissement"),
                w("2028", "3", "Dégagement de régénération")]
        out = td.propose(rows)
        self.assertEqual([x["index"] for x in out], [0])
        self.assertEqual(out[0]["reason"], "chaque partie est déjà une ligne")

    def test_rien_si_autre_annee_ou_unite_ou_travail(self):
        rows = [w("2029", "2", "Dégagement"), w("2030", "2", "Dégagement de plantation"),
                w("2029", "3", "Dégagement de plantation"), w("2029", "2", "Élagage")]
        self.assertEqual(td.propose(rows), [])

    def test_deux_lignes_identiques_une_seule_proposee(self):
        rows = [w("2029", "2", "Élagage"), w("2029", "2", "Élagage")]
        self.assertEqual([x["index"] for x in td.propose(rows)], [1])


if __name__ == "__main__":
    unittest.main()


class DoublonsMultiG95(unittest.TestCase):
    def test_ligne_a_plusieurs_unites_couvre_sans_etre_retiree(self):
        rows = [w("2029", "2", "Dégagement"), w("2029", "2, 3", "Dégagement de plantation"), w("2029", "3", "Dégagement")]
        self.assertEqual([x["index"] for x in td.propose(rows)], [0, 2])


if __name__ == "__main__":
    unittest.main()
