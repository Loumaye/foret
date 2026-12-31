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


if __name__ == "__main__":
    unittest.main()
