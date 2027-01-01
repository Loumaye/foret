"""Lot G183 (01/01/2027) : le correcteur automatique ne déforme plus les termes forestiers (relecture du PSG des Combes)."""
import unittest

import correcteur as c

HAVE = c.status()["available"]


class Outils(unittest.TestCase):
    def test_squelette(self):
        self.assertEqual(c._skeleton("programés"), c._skeleton("programmés"))
        self.assertEqual(c._skeleton("erable"), c._skeleton("Érable"))
        self.assertNotEqual(c._skeleton("chalarose"), c._skeleton("chlorose"))
        self.assertNotEqual(c._skeleton("balivables"), c._skeleton("baisables"))
        self.assertNotEqual(c._skeleton("stationnelles"), c._skeleton("stationnales"))

    def test_guillemets_et_crochets(self):
        t = "la feuille « Itinéraires », puis [Populus tremula L.] et après"
        self.assertTrue(c._quoted(t, t.index("Itin")))
        self.assertTrue(c._quoted(t, t.index("tremula")))
        self.assertFalse(c._quoted(t, t.index("puis")))
        self.assertFalse(c._quoted(t, t.index("après")))

    def test_termes_forestiers_proteges_sans_grammalecte(self):
        for w, sug in (("chalarose", "chlorose"), ("balivables", "baisables"), ("stationnelles", "stationnales"),
                       ("jardinatoires", "jar dinatoires"), ("géotope", "géo tope"), ("dépérissantes", "dépérissant es"),
                       ("qualiter", "qu’aliter")):
            it = {"word": w, "kind": "orthographe", "suggestions": [sug], "start": 0, "end": len(w), "checked": True}
            self.assertIsNone(c._pick(it, w), w)
        it = {"word": "programés", "kind": "orthographe", "suggestions": ["programmes", "programmés"], "start": 0, "end": 9,
              "checked": True}
        self.assertEqual(c._pick(it, "programés"), ("programés", "programmés"))


@unittest.skipUnless(HAVE, "Grammalecte absent de ce PC")
class AvecGrammalecte(unittest.TestCase):
    def test_textes_des_combes_inchanges(self):
        for t in ("risque de chalarose sur le frêne", "certaines zones balivables", "conditions stationnelles favorables",
                  "tiges de faible valeur économique", "la feuille « Itinéraires », reprise", "coupes jardinatoires",
                  "protection de géotope", "arbres de cavités conservés", "feuillus de gros diamètre ou à cavités conservés dans les chênes adultes", "chênes sessiles et pédonculés",
                  "Peuplier tremble [Populus tremula L.]", "Nom(s) du ou des propriétaire(s)",
                  "ancien PSG (p. 18) : reprend la coupe de 2030", "Qualité qualiter D"):
            self.assertEqual(c.auto_fix(t), (t, []), t)

    def test_corrections_sures_gardees(self):
        self.assertEqual(c.auto_fix("erable plane, bois chetif")[0], "érable plane, bois chétif")
        self.assertEqual(c.auto_fix("La parcelle avais été programés.")[0], "La parcelle avait été programmés.")
        self.assertEqual(c.auto_fix("aucun enjeux sociaux.")[0], "aucun enjeu social.")
        self.assertEqual(c.auto_fix("afin de laissé place")[0], "afin de laisser place")


class Redaction(unittest.TestCase):
    """Relecture du PSG des Combes : phrases de la rubrique 4.3 et nom du propriétaire."""

    def test_peuplement_elision_libelles_espace(self):
        import build_psg_docx as g
        t = g.stand_prose({"species": "essences feuillues variées", "quality": "majorité de tiges de faible qualité"}, [], {})
        self.assertIn("Peuplement composé d'essences feuillues variées.", t)
        self.assertIn("Qualité : majorité de tiges de faible qualité.", t)
        t = g.stand_prose({"species": "aulne, 264tiges/ha", "quality": "moyenne", "vigour": "très bonne",
                           "health": "satisfaisant"}, [], {})
        self.assertIn("composé d'aulne, 264 tiges/ha.", t)
        self.assertIn("Qualité moyenne, vigueur très bonne, état sanitaire satisfaisant.", t)
        t = g.stand_prose({"species": "hêtre", "quality": "bonne conformité, bonne rectitude", "health": "moyen",
                           "regen": "déficit de semis"}, [], {})
        self.assertIn("composé de hêtre.", t)
        self.assertIn("Qualité : bonne conformité, bonne rectitude ; état sanitaire moyen.", t)
        self.assertIn("Régénération : déficit de semis.", t)

    def test_variantes_d_essences_sous_leur_bon_nom(self):
        import build_psg_docx as g
        self.assertEqual([g.species_name(x) for x in ("Doulgas", "Chataigner", "Meurisier", "BOULOT", "Douglas sec", "Chêne")],
                         ["Douglas", "Châtaignier", "Merisier", "Bouleau", "Douglas sec", "Chêne"])
        t = g.stand_prose({}, [("1-T1", {"composition_g": {"Doulgas": 0.5, "Douglas": 0.3, "Chataigner": 0.2}})], {})
        self.assertIn("douglas 80 %, châtaignier 20 %", t)
        self.assertNotIn("oulgas", t)

    def test_duree_du_psg_d_apres_le_cnpf(self):
        import build_psg_docx as g
        from seuils_psg import PSG_DUREE
        self.assertEqual((PSG_DUREE["min_ans"], PSG_DUREE["max_ans"]), (10, 20))
        self.assertIn("CNPF", PSG_DUREE["source"])
        self.assertIs(g.PSG_DUREE, PSG_DUREE)

    def test_observations_utiles_gardees_historique_en_notes(self):
        import build_psg_docx as g
        k, h = g.split_history("nommée « coupe de transformation » jusqu'à la version 73 ; fiche 1.1, p. 76 (gestionnaire, "
                               "01/01/2027) ; les arbres conservés deviennent des réserves (gestionnaire, 01/01/2027)")
        self.assertEqual(k, "fiche 1.1, p. 76 ; les arbres conservés deviennent des réserves")
        self.assertIn("jusqu'à la version 73", h)
        self.assertIn("(gestionnaire, 01/01/2027)", h)
        k, h = g.split_history("taux ramené de 25 à 22 % pour rester sous 5 m²/ha prélevés (G mesuré 22,0 m²/ha)")
        self.assertEqual((k, h), ("taux ramené de 25 à 22 % pour rester sous 5 m²/ha prélevés (G mesuré 22,0 m²/ha)", ""))
        k, h = g.split_history("ancien PSG p. 18, ligne de 7,56 ha ; avancée de 2028 à 2026 pour respecter la rotation "
                               "(7-T3 : dernière coupe en 2000 ; 7-T2 : due au plus tard en 2027)")
        self.assertEqual(k, "")                       # le « ; » entre parenthèses ne coupe pas le morceau
        self.assertTrue(h.endswith("en 2027)"))
        self.assertEqual(g.split_history("proposition de l'application : après la coupe de 2027 (SRGS-T13, p. 78)")[0], "")
        self.assertEqual(g.split_history("1re éclaircie"), ("1re éclaircie", ""))
        self.assertEqual(g.split_history(""), ("", ""))

    def test_nom_du_proprietaire_sans_date_de_naissance(self):
        import build_psg_docx as g
        self.assertEqual(g.owner_from_answer("Jeanne Exemple 05/08/1959"), "Jeanne Exemple")
        self.assertEqual(g.owner_from_answer("Propriétaire : Jeanne Exemple, née le 05/08/1959, 0600000000"), "Jeanne Exemple")
        self.assertEqual(g.owner_from_answer("Jeanne Exemple née le 05/08/1959"), "Jeanne Exemple")
        self.assertEqual(g.owner_from_answer("Jeanne Exemple 0600000000"), "Jeanne Exemple")


if __name__ == "__main__":
    unittest.main()
