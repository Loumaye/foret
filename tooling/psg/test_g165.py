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


class G168Tests(unittest.TestCase):
    """Défauts trouvés par le passage automatique sur tous les boutons (31/12/2026)."""

    def test_valider_cette_proposition(self):
        import os
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "saisie.html"), encoding="utf-8") as f:
            t = f.read()
        self.assertIn("psgBlock(q, ta, r, meta)", t)                  # la fonction des étiquettes est passée au bloc
        self.assertIn("changed(); if (meta) meta(); draw();", t)
        self.assertNotIn("changed(); meta(); draw();", t)             # l'appel nu plantait : « meta is not defined »

    def test_fichier_manquant_dit_simplement(self):
        import saisie

        class H:
            out = None
            _run = saisie.Handler._run

            def _json(self, code, body):
                self.out = (code, body)

        h = H()

        def absent():
            open("Z:/dossier-qui-n-existe-pas/parcelles")

        h._run(absent)
        self.assertEqual(h.out[0], 500)
        self.assertIn("manque dans le dossier de cette forêt : parcelles", h.out[1]["error"])
        self.assertNotIn("service indisponible", h.out[1]["error"])
        self.assertNotIn("Z:", h.out[1]["error"])                     # pas de chemin complet du PC dans le message

    def test_ajouter_un_type_sans_nom_le_dit(self):
        import os
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "saisie.html"), encoding="utf-8") as f:
            t = f.read()
        i = t.index("function udAddType()")
        self.assertIn("Écrivez d'abord le nom du nouveau type de peuplement", t[i:i + 600])   # le bouton ne reste plus muet

    def test_bouton_de_relecture_suit_le_releve_des_groupes(self):
        import os
        import tempfile
        import saisie
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "saisie.html"), encoding="utf-8") as f:
            t = f.read()
        self.assertIn("(S.stations || {}).review", t)                 # la page suit ce que dit le serveur
        self.assertIn("stnHasRlx() ? h(\"button\"", t)

        class Sess:
            guide = None
            stations = {}
            man = {"units_list": []}
            station_block = saisie.Session.station_block

        s = Sess()
        s.build_args = {}
        self.assertFalse(s.station_block()["review"])                 # pas de relevé : pas de bouton
        with tempfile.TemporaryDirectory() as d:
            gp = os.path.join(d, "x-groupes-indicateurs.json")
            open(gp, "w").close()
            s.build_args = {"--groupes-indicateurs": gp}
            self.assertTrue(s.station_block()["review"])              # relevé présent, même sans clé des stations
        self.assertFalse(s.station_block()["review"])                 # fichier disparu : plus de bouton

    def test_date_qui_n_existe_pas(self):
        import saisie
        self.assertEqual(saisie._g_date("2028-02-29", "vente 1"), "2028-02-29")
        self.assertEqual(saisie._g_date("", "vente 1"), "")
        for d in ("2026-13-45", "2027-02-29", "2026-00-10"):
            with self.assertRaises(saisie.InputError) as c:
                saisie._g_date(d, "vente 1")
            self.assertIn("cette date n'existe pas", str(c.exception))

    def test_corps_qui_n_est_pas_un_objet(self):
        import os
        with open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "saisie.py"), encoding="utf-8") as f:
            t = f.read()
        i = t.index('self._json(400, {"error": "JSON illisible"})')
        j = t.index("self._run(lambda: routes[path](body))")
        self.assertIn("if not isinstance(body, dict):", t[i:j])       # refus propre avant toute route, plus d'« erreur interne »


if __name__ == "__main__":
    unittest.main()
