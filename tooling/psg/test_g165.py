"""Lot G165 (31/12) : forme des phrases qui partent dans le PSG Word (dates, points doublés)."""
import unittest

import acces_eau
import build_psg_docx as b


class FormeTests(unittest.TestCase):
    def test_dates(self):
        for f in (b.djma, acces_eau._djma):
            self.assertEqual(f("2026-12-14T10:00:00Z"), "14/12/2026")
            self.assertEqual(f(None), "?")
            self.assertEqual(f("hiver 2026"), "hiver 2026")

    def test_point_final(self):
        self.assertEqual(b.sans_point(" peu de sous-étage. "), "peu de sous-étage")
        self.assertEqual(b.sans_point("à voir..."), "à voir...")
        r = b.describe_stands({"T1": {"species": "chênes.", "obs": "à revoir."}}, {})
        self.assertNotIn("..", r[0][2])
        self.assertIn("chênes ; ", r[0][2])


class G166Tests(unittest.TestCase):
    def test_ordre_des_especes_stable(self):
        """Rubrique 2.4 : l'ordre suit le relevé ; il changeait d'une production à l'autre (parcours d'un ensemble)."""
        import auto_texte as at
        rows = [{"unit": u, "species": s, "ref": r} for u, s, r in (
            ("A", "Muguet", "m"), ("A", "Lierre grimpant", "l"), ("A", "Houx", "h"), ("B", "Lierre", "l"), ("B", "Muguet", "m"),
            ("B", "Houx", "h"), ("B", "Houx", "h"), ("C", "Lierre", "l"))]
        txt = at.flora(rows, 3)["2.4-1"][0]
        self.assertIn("Présentes dans plusieurs unités : lierre grimpant, muguet, houx.", txt)
        self.assertTrue(txt.startswith("3 espèces"))

    def test_page(self):
        import os
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "saisie.html"), encoding="utf-8") as f:
            t = f.read()
        for x in ("const sansRedite", "n'attendent que le nouveau brouillon", "Station retenue (modifiable)", 'e.key === "Escape"'):
            self.assertIn(x, t)


class G167Tests(unittest.TestCase):
    def test_ventes_par_essence(self):
        """L'essence est celle que le propriétaire écrit ; une vente sans essence est rangée sous un nom vide, sans rien deviner."""
        import tempfile
        import saisie
        import test_g120
        with tempfile.TemporaryDirectory() as tmp:
            b = saisie.bilan_calc(test_g120.server(tmp), {"lines": [], "items": {}, "expenses": [], "journal": [], "marks": [], "sales": [
                {"date": "2028-02-01", "amount": "900", "species": "Chêne"}, {"date": "2028-03-01", "amount": "100", "species": " Chêne "},
                {"date": "2028-04-01", "amount": "50"}, {"date": "2028-05-01", "species": "Hêtre"}]})
        self.assertEqual(b["years"]["2028"]["sales"]["by_species"], {"Chêne": 1000, "": 50})

    def test_page(self):
        import os
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "saisie.html"), encoding="utf-8") as f:
            t = f.read()
        for x in ("function floraCards()", 'rb-chaps" + (mini ? " mini" : "")', 'tin(r, "species"', 'brk("Par essence"', 'suivi("cal")', '"Infrastructure OLD", "1 1 170px"'):
            self.assertIn(x, t)
        self.assertNotIn('["Documents", PH_I.folder, () => show("docs")]', t)


if __name__ == "__main__":
    unittest.main()
