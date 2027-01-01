"""Lot G176 : nouveau menu à l'essai dans saisie.html (six entrées, le reste en onglets), l'ancien gardé et ouvert par défaut."""
import os
import re
import unittest

HTML = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "saisie.html"), encoding="utf-8").read()


class NouveauMenuG176(unittest.TestCase):
    def setUp(self):
        i = HTML.index("function n2Def()")
        self.defn = HTML[i:HTML.index("function n2Here()", i)]

    def test_six_entrees_dans_l_ordre(self):
        names = re.findall(r'^    \["(\w+)", "([^"]+)", ', self.defn, flags=re.M)
        self.assertEqual([n for _, n in names],
                         ["Accueil", "Ma forêt", "Terrain et inventaire", "Programme", "Mon PSG", "Gestion forestière"])

    def test_aucun_ecran_de_l_ancien_menu_ne_disparait(self):
        """Chaque bouton de l'ancien second menu (data-view, data-tab) a son onglet ou son entrée dans le nouveau."""
        side = HTML[HTML.index('<nav aria-label="Écrans">'):HTML.index("</nav>", HTML.index('<nav aria-label="Écrans">'))]
        old = set(re.findall(r'data-(?:view|tab)="(\w+)"', side))
        self.assertGreaterEqual(len(old), 19)
        new = set(re.findall(r'\["(\w+)", "[^"]+", ', self.defn))
        self.assertEqual(old - new, set())
        for extra in ("units", "plan", "inv", "trans"):          # écrans qui n'étaient atteints que depuis l'accueil
            self.assertIn(extra, new)

    def test_ancien_menu_par_defaut_et_choix_garde(self):
        self.assertIn('let NAV2 = false;', HTML)
        self.assertIn('NAV2 = localStorage.getItem("psg-menu") === "nouveau"', HTML)
        self.assertIn('localStorage.setItem("psg-menu", NAV2 ? "nouveau" : "ancien")', HTML)
        self.assertIn("body.nav2 #app-frame .side { display:none; }", HTML)       # le second menu n'est que caché, jamais retiré

    def test_bouton_de_bascule_dans_les_deux_menus(self):
        self.assertEqual(HTML.count("n2Switch("), 4)          # définition, menu vert ancien, menu vert nouveau, accueil
        self.assertIn('NAV2 ? "Ancien menu" : "Nouveau menu"', HTML)
        self.assertEqual(HTML.count('{ class: "mp-main" }, frameRail('), 1)     # tous les écrans pleine page passent par mpMain


if __name__ == "__main__":
    unittest.main()
