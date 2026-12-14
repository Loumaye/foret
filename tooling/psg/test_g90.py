"""Lot G90 : répétitions retirées en 4.3 et 5.3 (local)."""
import unittest

import auto_texte as at
import placettes_synthese as psy


class G90(unittest.TestCase):
    def test_strates_egales_aux_types(self):
        plan = {"strata": [{"id": "T1", "units": ["1-T1"]}, {"id": "T2", "units": ["2-T2"]}]}
        units = [{"code": "1-T1", "stand_type_code": "T1"}, {"code": "2-T2", "stand_type_code": "T2"}]
        self.assertEqual(psy.text_43_link(plan, {}, units)[0],
                         "Chaque strate d'inventaire correspond à un type de peuplement (T1, T2).")
        units[1]["stand_type_code"] = "T9"
        self.assertIn("→", psy.text_43_link(plan, {}, units)[0])

    def test_phrase_sans_chiffres_du_tableau(self):
        s = {"categories_source": "x", "categories": [{"code": "BM", "label": "bois moyens"}],
             "units": {"1-T1": {"plots": 2, "n_ha": {"mean": 235, "se": 15}, "g_ha": {"mean": 26.9, "se": 4.4},
                                "composition_g": {"Chêne": 0.94}, "categories_g": {"BM": 1.0}}}}
        t = psy.text_43(s, {"1-T1": "Futaie"}, table=True)[0]
        self.assertTrue(t.startswith("1-T1 (Futaie) : Composition"))
        self.assertNotIn("tiges/ha", t)
        self.assertIn("tiges/ha", psy.text_43(s, {})[0])

    def test_souhait_deja_au_tableau_pas_repete(self):
        wl = [{"unit": "2-T2", "kind": "travaux", "nature": "Enrichissement", "start": "2028"},
              {"unit": "2-T2", "kind": "travaux", "nature": "Élagage", "start": "2033"}]
        out = at.programme({"2-T2": {"itineraire": ""}}, [], {"rules": []}, None, wish_lines=wl,
                           prog_rows=[{"unit": "2-T2", "work": "Enrichissement"}])
        self.assertNotIn("enrichissement", out.get("5.3-1", ("",))[0])
        self.assertNotIn("élagage", out.get("5.3-1", ("",))[0])            # lot G98 : souhait jamais imprimé
        self.assertEqual(out["_souhaits"][0], "2-T2 : élagage en 2033")    # il va dans les notes du rédacteur


if __name__ == "__main__":
    unittest.main()


class G91(unittest.TestCase):
    def test_55_sans_composition_repetee(self):
        units = [{"code": "2-T2"}]
        pl = {"units": {"2-T2": {"composition_g": {"Chêne": 0.88, "Charme": 0.12}}}}
        out = at.essences(units, pl, None, wishes={"2-T2": {"favour": "Merisier"}})
        txt = " ".join(v[0] for v in out.values())
        self.assertIn("essences à favoriser merisier", txt)
        self.assertNotIn("88 %", txt)


if __name__ == "__main__":
    unittest.main()


class G94(unittest.TestCase):
    def test_cantons_par_commune(self):
        import unittest.mock as m
        with m.patch.object(at, "canton", return_value={"1.3-1": ("Commune de Granges, canton de Givry.", "")}):
            self.assertEqual(at.cantons({}, "x"), {"Granges": "canton de Givry"})
        with m.patch.object(at, "canton", return_value={"1.3-1": ("Communes et cantons :\n– A, canton de B\n– C, canton-ville de D", "")}):
            self.assertEqual(at.cantons({}, "x"), {"A": "canton de B", "C": "canton-ville de D"})


if __name__ == "__main__":
    unittest.main()


class G95(unittest.TestCase):
    """Lot G95 : une ligne de travaux sur plusieurs unités."""

    def test_split(self):
        import build_psg_docx as g
        areas = {"2-t2": 0.6266, "3-t3": 1.3232}
        ok, bad = g.split_units([{"row": "Travaux 1", "unit": "2-T2, 3-T3", "work": "Dégagement", "work_ha": ""},
                                 {"row": "Travaux 2", "unit": "2-T2 et 3-T3", "work": "X", "work_ha": "1,95"},
                                 {"row": "Travaux 3", "unit": "2-T2, 3-T3", "work": "X", "work_ha": "1"},
                                 {"row": "Travaux 4", "unit": "2-T2, 9", "work": "X", "work_ha": ""}], areas)
        self.assertEqual([(r["row"], r["unit"], r["work_ha"], r["multi"]) for r in ok],
                         [("Travaux 1", "2-T2", "0,6266", "2-T2, 3-T3"), ("Travaux 1", "3-T3", "1,3232", "2-T2, 3-T3"),
                          ("Travaux 2", "2-T2", "0,6266", "2-T2, 3-T3"), ("Travaux 2", "3-T3", "1,3232", "2-T2, 3-T3")])
        self.assertEqual([b[0] for b in bad], ["Travaux 3", "Travaux 4"])
        self.assertIn("1,95 ha", bad[0][1])


if __name__ == "__main__":
    unittest.main()


class G96(unittest.TestCase):
    def test_point_programme_donne_annee_et_tableau(self):
        import coherence
        items = coherence.check_programme([], [{"unit": "3-T3", "year": "2029", "work": "Dégagement de plantation"},
                                               {"unit": "3-T3", "year": "2029", "work": "Dégagement de régénération"}])
        self.assertEqual((items[0]["where"], items[0]["year"], items[0]["table"]), ("3-T3", "2029", "works"))


if __name__ == "__main__":
    unittest.main()


class G97(unittest.TestCase):
    """Lot G97 : rédaction rapprochée du PSG des Combes (types en phrases, travaux par année)."""

    def test_type_en_phrases(self):
        import build_psg_docx as b
        t = b.stand_prose({"species": "Chêne sessile", "companion": "charme", "quality": "moyenne", "regen": "présente",
                           "obs": "trouées récentes"},
                          [("1-T1", {"composition_g": {"Chêne": 0.9, "Charme": 0.1}, "categories_g": {"BM": 1.0}})],
                          {"BM": "bois moyens"})
        self.assertEqual(t, "Peuplement composé de chêne sessile, accompagné de charme. Qualité moyenne. Régénération "
                            "présente. Aux placettes, la surface terrière se partage en chêne 90 %, charme 10 % ; par "
                            "grosseur : bois moyens 100 %. Trouées récentes.")

    def test_travaux_dans_l_ordre(self):
        import argumentaire as ag
        rows = [{"work": "Dégagement", "year": 2030}, {"work": "Enrichissement", "year": 2028},
                {"work": "Dégagement", "year": 2029}, {"cut": "Coupe", "year": 2027}]
        self.assertEqual(ag.works_sentence(rows),
                         "Les travaux s'enchaîneront ainsi : enrichissement (2028) et dégagement (2029-2030).")
        self.assertEqual(ag.works_sentence(rows[1:2]), "Un seul travail est prévu : enrichissement (2028).")
        self.assertEqual(ag.works_sentence(rows[3:]), "")


class G98(unittest.TestCase):
    """Lot G98 : correcteur plus efficace (locutions figées, accents, accord du mot suivant)."""

    def test_locutions_sans_grammalecte(self):
        import correcteur
        txt, fx = correcteur.auto_fix("Gardée de part son intérêt ; quand t'a elle, toute fois, bois d'œuvres en foret.")
        self.assertEqual(txt, "Gardée de par son intérêt ; quant à elle, toutefois, bois d'œuvre en forêt.")
        self.assertIn(("de part ", "de par ", "locution"), fx)
        self.assertEqual(correcteur.auto_fix("de part et d'autre")[0], "de part et d'autre")

    def test_grammalecte(self):
        import correcteur
        if not correcteur.status()["available"]:
            self.skipTest("Grammalecte n'est pas installé sur ce PC")
        self.assertEqual(correcteur.auto_fix("erable plane, alisier torminal")[0], "érable plane, alisier torminal")
        self.assertEqual(correcteur.auto_fix("Erable plane; alisier torminal ; Erable champêtre")[0],
                         "Érable plane; alisier torminal ; Érable champêtre")
        self.assertEqual(correcteur.auto_fix("Emile Martin, tél.")[0], "Emile Martin, tél.")   # lot G99 : prénom jamais touché
        self.assertEqual(correcteur.auto_fix("aucun enjeux sociaux.")[0], "aucun enjeu social.")
        self.assertEqual(correcteur.auto_fix("afin de laissé place")[0], "afin de laisser place")
        self.assertIn("par troué", correcteur.auto_fix("Une coupe par troué dans la parcelle.")[0])

    def test_rappel_des_fiches_seulement_sans_travaux_dates(self):
        chk = {"wk": {"reminders": [{"units": ["1-T1", "2-T2"], "itineraire": "1.2", "page": 50, "travaux": ["dégagements"]}]}}
        out = at.programme({"2-T2": {"itineraire": ""}}, [], {"rules": []}, chk, wish_lines=[],
                           prog_rows=[{"unit": "2-T2", "work": "Dégagement"}])
        self.assertIn("1-T1 (fiche 1.2, p. 50) : dégagements", out["5.3-1"][0])
        self.assertNotIn("2-T2", out["5.3-1"][0])
        out = at.programme({"2-T2": {"itineraire": ""}}, [], {"rules": []}, chk, wish_lines=[],
                           prog_rows=[{"unit": "2-T2", "work": "Dégagement"}, {"unit": "1-T1", "work": "Dégagement"}])
        self.assertNotIn("Travaux prévus par les fiches", (out.get("5.3-1") or ("",))[0])

    def test_textures_regroupees(self):
        rows = [{"depth": "70", "tex_top": "Grumeleuses", "tex_deep": "Grumeleux"},
                {"depth": "60", "tex_top": "Limoneuse", "tex_deep": "limoneux"}]
        t = " ".join(v[0] for v in at.soils(None, rows, None).values())
        self.assertIn("textures notées : grumeleux (2), limoneux (2)", t)
        t = " ".join(v[0] for v in at.soils(None, [{"depth": "70", "tex_top": "LSA", "tex_deep": "AL"}], None).values())
        self.assertIn("textures notées : LSA (1), AL (1)", t)               # codes gardés en capitales


class G99(unittest.TestCase):
    """Lot G99 : 5.1 sans liste répétée, noms de stations en minuscules."""

    def test_station(self):
        self.assertEqual(at.station_label("ST-MAURICE-LES-COUCHES_SAPC"), "St-Maurice-les-Couches (SAPC)")
        self.assertEqual(at.station_label("CHALON-CHAMPFO"), "Chalon-Champfo")
        self.assertEqual(at.station_label("Mâcon"), "Mâcon")

    def test_51_sans_liste_quand_paragraphes(self):
        rules = {"rules": [{"id": "SRGS-F70", "applies_to": {"itineraire": ["7.0"]}, "kind": "low_intervention",
                            "status": "validated", "page": 97, "values": {"surface_max_pct": 10}}]}
        units = [{"code": "A", "area_declared_ha": 1.0, "stand_type_label": "Futaie"}]
        p = at.programme({"A": {"itineraire": "7.0"}}, units, rules, None, prog_rows=[])
        self.assertNotIn("5.1-1", p)
        self.assertIn("A (Futaie), 1,00 ha :", p["5.1-2"][0])
        self.assertIn("5.1-1", at.programme({"A": {"itineraire": "7.0"}}, units, rules, None))
