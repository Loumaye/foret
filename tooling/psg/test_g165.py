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


if __name__ == "__main__":
    unittest.main()
