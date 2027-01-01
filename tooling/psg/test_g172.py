"""Lot G172 (01/01/2027) : trois derniers petits défauts d'écran de la visite du 31/12/2026 (g5-30, g5-19, g3-29)."""
import os
import unittest

import tarifs

HERE = os.path.dirname(os.path.abspath(__file__))
PAGE = open(os.path.join(HERE, "saisie.html"), encoding="utf-8").read()


class DerniersDetails(unittest.TestCase):
    def test_montant_illisible_dit_sur_les_ventes_et_les_depenses(self):
        self.assertIn("const badNum = (o, pairs) =>", PAGE)
        self.assertIn('badNum(r, [["amount", "montant"], ["volume", "volume"]])', PAGE)   # vente
        self.assertIn('badNum(r, [["amount", "montant"]])', PAGE)                         # dépense
        self.assertIn("écrivez un nombre", PAGE)

    def test_plus_de_nom_de_fichier_dans_la_legende_de_la_carte(self):
        self.assertNotIn('"Contours : " + M.source', PAGE)

    def test_origine_du_tarif_nom_court_et_phrase_entiere(self):
        self.assertIn("const ORG_SHORT = {", PAGE)
        for k in tarifs.ORIGINS:                          # chaque origine connue a son nom court
            self.assertIn(f"{k}: \"", PAGE.split("const ORG_SHORT = {", 1)[1].split("}", 1)[0])
        self.assertEqual(tarifs.ORIGINS["ouvrage"], "ouvrage protégé acquis (usage interne, non diffusable)")   # sens inchangé


if __name__ == "__main__":
    unittest.main()
