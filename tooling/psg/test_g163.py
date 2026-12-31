"""Lot G163 (31/12) : défauts gênants relevés par la visite des écrans."""
import os
import re
import shutil
import subprocess
import tempfile
import unittest

PAGE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "saisie.html")


class PageTests(unittest.TestCase):
    def setUp(self) -> None:
        with open(PAGE, encoding="utf-8") as f:
            self.t = f.read()

    @unittest.skipUnless(shutil.which("node"), "node absent de ce PC")
    def test_syntaxe_du_script(self):
        """Une parenthèse de trop empêche toute la page de se charger : aucun autre test ne le voyait."""
        js = "\n".join(re.findall(r"<script[^>]*>(.*?)</script>", self.t, re.S))
        self.assertGreater(len(js), 100000)
        with tempfile.TemporaryDirectory() as d:
            p = os.path.join(d, "page.js")
            with open(p, "w", encoding="utf-8") as f:
                f.write(js)
            r = subprocess.run(["node", "--check", p], capture_output=True, text=True, encoding="utf-8", timeout=60)
        self.assertEqual(r.returncode, 0, r.stderr[:800])

    def test_matrice_81_82(self):
        self.assertIn('(m || {})["8.1/8.2"]', self.t)
        self.assertNotIn("m[r.itineraire]", self.t)

    def test_textes(self):
        for x in ("Aucune ligne de cette unité ne correspond au filtre", "n'est pas sur ce PC", "recherche non faite, aucune liste chargée",
                  "La réception par le Wi-Fi est coupée", "Pour calculer, donnez la variabilité et la précision de chaque strate."):
            self.assertIn(x, self.t)
        self.assertNotIn("--sans-telephone", self.t)
        self.assertEqual(self.t.count("rubOldBanner()"), 3)      # définition, tableau de bord, rubriques

    def test_g164_ecritures(self):
        """Lot G164 : ni tiret long affiché seul, ni pluriel entre parenthèses collé à un nombre."""
        for x in ('"—"', '"— ', "PSG — ", "psg_form.py"):
            self.assertNotIn(x, self.t)
        self.assertIsNone(re.search(r' \+ " [^\W\d_]+\(s\)', self.t))

    def test_g164_dates_et_accords(self):
        import saisie
        self.assertEqual(saisie._fr("2026-12-10T08:00"), "10/12/2026")
        self.assertEqual(saisie._fr("à la main"), "à la main")
        self.assertEqual((saisie._pl(1, "unité"), saisie._pl(3, "unité"), saisie._pl(0, "unité")), ("1 unité", "3 unités", "0 unité"))


if __name__ == "__main__":
    unittest.main()
