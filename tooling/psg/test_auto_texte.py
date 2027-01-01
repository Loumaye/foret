"""Tests du lot G51 : propositions de texte de l'application et synthèse des placettes du téléphone."""
import datetime
import math
import unittest

import auto_texte as at
import placettes_synthese as ps

CLIMAT = {"forest_alt_mean": None, "stations": [
    {"id": "1", "name": "LOIN", "alt": 300, "period": "1991-2020", "edited": "x", "t_mean": 10.0, "p_year": 900.0,
     "distance_km": 30.0},
    {"id": "2", "name": "PRES", "alt": 187, "period": "1991-2020", "edited": "x", "t_mean": 11.4, "p_year": 736.5,
     "distance_km": 11.6, "frost_days": 70.4, "hot_days": 20.2, "t_months": [3, 4, 7, 10, 14, 18, 20.2, 19, 16, 11, 6, 3],
     "p_months": [53, 43, 44, 58, 73, 58, 67, 57, 63, 77, 79, 59]}]}
RELIEF = {"all": {"alt_mean": 208.0, "alt_min": 206, "alt_max": 208, "slope_mean_pct": 1.2, "slope_max_pct": 4}}


class AutoTexte(unittest.TestCase):
    def test_station_la_plus_proche_et_ecart_d_altitude(self):
        p = at.climate(CLIMAT, RELIEF)
        self.assertIn("Pres, à 12 km", p["2.2-1"][0])                     # lot G99
        self.assertIn("21 m plus bas que la forêt", p["2.2-1"][0])
        self.assertIn("la plus proche", p["2.2-1"][1])
        self.assertNotIn("jours de gelée", p["2.2-2"][0])          # lot G93 : dans le tableau
        self.assertIn("février", p["2.2-2"][0])

    def test_rien_sans_donnees(self):
        self.assertEqual(at.climate(None, None), {})
        self.assertEqual(at.soils(None, [], None), {})
        self.assertEqual(at.flora([], 3), {})

    def test_sol_decrit_sans_classer(self):
        g = {"formations": [{"descr": "Sables de Bresse", "share": 1.0}]}
        rows = [{"depth": "60", "tex_top": "LS", "tex_deep": "AL", "rust_cm": "30", "grey_cm": ""},
                {"depth": "80", "tex_top": "LS", "tex_deep": "", "rust_cm": "", "grey_cm": ""}]
        t = at.soils(g, rows, RELIEF)["2.3-1"][0]
        self.assertNotIn("sables de Bresse", t)            # lot G84 : la géologie est dans le tableau BRGM de 2.3, pas répétée
        t2 = at.soils(dict(g, table_printed=False), rows, RELIEF)["2.3-1"][0]
        self.assertIn("entièrement sur la formation suivante : sables de Bresse", t2)
        self.assertIn("60 à 80 cm", t)
        self.assertIn("dans 1 sondage, dès 30 cm", t)
        self.assertIn("sans classer les sols", at.soils(g, rows, RELIEF)["2.3-1"][1])   # lot G84 : dans la source

    def test_date(self):
        self.assertEqual(at.dates(datetime.date(2026, 12, 12))["A1-1"][0], "Tableau établi le 12 décembre 2026.")


class Programme(unittest.TestCase):
    RULES = {"rules": [
        {"id": "SRGS-F12a", "applies_to": {"itineraire": ["1.1", "1.2"]}, "kind": "thinning", "status": "validated", "page": 77,
         "values": {"prelevement_max_pct": 30, "base": "V ou G", "rotation_ans": {"chênes autochtones": [6, 20]}}},
        {"id": "SRGS-F70", "applies_to": {"itineraire": ["7.0"]}, "kind": "low_intervention", "status": "validated", "page": 97,
         "values": {"surface_max_pct": 10}}]}
    UNITS = [{"code": "A", "area_declared_ha": 1.0, "stand_type_label": "Futaie"},
             {"code": "B", "area_declared_ha": 0.5, "stand_type_label": ""}]

    def test_traitement_rotation_taux_depuis_les_regles_validees(self):
        p = at.programme({"A": {"itineraire": "1.2", "groupe": "chênes autochtones"}, "B": {"itineraire": "7.0"}},
                         self.UNITS, self.RULES, None)
        self.assertIn("A (Futaie), 1,00 ha : futaie régulière", p["5.1-1"][0])
        self.assertNotIn("rotation", p["5.1-2"][0])                 # lot G72 : paragraphe « Rotation » à part
        self.assertIn("au plus 30 % (V ou G)", p["5.1-2"][0])
        self.assertIn("aucune intervention sylvicole (moindre intervention)", p["5.1-2"][0])   # limite de 10 % : contrôles
        self.assertIn("p. 77, 97", p["5.1-1"][1])

    def test_regle_candidate_ignoree(self):
        r = {"rules": [dict(self.RULES["rules"][0], status="candidate")]}
        p = at.programme({"A": {"itineraire": "1.2", "groupe": "chênes autochtones"}}, self.UNITS, r, None)
        self.assertNotIn("rotation", p.get("5.1-2", ("",))[0])
        self.assertEqual(at.programme({}, self.UNITS, self.RULES, None), {})


class Placettes(unittest.TestCase):
    PLAN = {"radius_m": 10.0, "strata": [{"id": "T1", "units": ["U1"], "points": [{"id": "P1", "radius_m": 5.0}]}]}

    def test_calcul_a_l_hectare(self):
        plots = [{"n": "1", "unit": "U1", "plan": "", "counts": {"Chêne": {"40": 2}}},
                 {"n": "2", "unit": "U1", "plan": "", "counts": {"Chêne": {"40": 4}}}]
        s = ps.synthesis(plots, self.PLAN, ["U1", "U2"])
        u = s["units"]["U1"]
        a = math.pi * 100 / 10000
        self.assertAlmostEqual(u["n_ha"]["mean"], 3 / a)
        self.assertAlmostEqual(u["g_ha"]["mean"], 3 * math.pi * 0.2 ** 2 / a)
        self.assertIsNotNone(u["g_ha"]["se"])
        self.assertEqual(u["categories_g"]["BM"], 1.0)
        self.assertEqual(s["units_without_plots"], ["U2"])

    def test_rayon_de_la_placette_prevue_et_fraction(self):
        plots = [{"n": "1", "unit": "U1", "plan": "P1", "fraction": "0,5", "counts": {"Charme": {"10": 1}}}]
        u = ps.synthesis(plots, self.PLAN, ["U1"])["units"]["U1"]
        self.assertAlmostEqual(u["n_ha"]["mean"], 1 / (math.pi * 25 * 0.5 / 10000))
        self.assertIsNone(u["g_ha"]["se"])
        self.assertEqual(u["categories_g"]["P"], 1.0)

    def test_unite_inconnue_ecartee(self):
        s = ps.synthesis([{"n": "9", "unit": "X", "counts": {}}], self.PLAN, ["U1"])
        self.assertEqual(s["units"], {})
        self.assertIn("inconnue", s["rejected"][0]["reason"])

    def test_dead_absent_synthesis_identical(self):
        # lot G145 : sans bois sec (clé absente, vide ou illisible), la synthèse ne bouge pas, clé pour clé
        base = [{"n": "1", "unit": "U1", "radius": 10, "counts": {"Chêne": {"40": 2, "5": 1}}},
                {"n": "2", "unit": "U1", "radius": 10, "counts": {"Hêtre": {"20": 3}}}]
        ref = ps.synthesis(base, self.PLAN, ["U1", "U2"])
        self.assertEqual(sorted(ref["units"]["U1"]), ["categories_g", "composition_g", "dates", "dg_cm", "g_ha", "n_ha", "plot_ids", "plots", "small_stems"])  # lot G182 : dg_cm
        for dead in ({}, {"Chêne": {}}, {"Chêne": {"20": 0}}, "trois", ["x"], {"Chêne": 4}, {"Chêne": {"x": 1, "20": "beaucoup", "25": True, "30": -1}}, None):
            got = ps.synthesis([dict(base[0], dead=dead), base[1]], self.PLAN, ["U1", "U2"])
            self.assertEqual(got, ref, dead)
            self.assertEqual(got["rejected"], [])
        self.assertEqual(ps.text_43(ref, {}), ps.text_43(ps.synthesis([dict(base[0], dead={}), base[1]], self.PLAN, ["U1", "U2"]), {}))
        self.assertNotIn("Bois sec", ps.text_43(ref, {})[0])

    def test_douglas_sec_read_as_dry_douglas(self):
        """Décision de Loumaye (29/12/2026) : l'ancienne essence « Douglas sec » est lue comme du Douglas sec sur pied."""
        import reception
        p = {"n": "1", "unit": "U1", "radius": 10, "counts": {"Douglas": {"30": 2}, "Douglas sec": {"30": 1, "20": 2}}, "dead": {"Douglas": {"30": 1}, "Chêne": {"20": 1}}}
        q = reception.dry_alias(p)
        self.assertEqual(q["counts"], {"Douglas": {"30": 2}})
        self.assertEqual(q["dead"], {"Douglas": {"30": 2, "20": 2}, "Chêne": {"20": 1}})
        self.assertIn("Douglas sec", p["counts"])                       # le relevé lu n'est pas modifié
        same = {"n": "2", "counts": {"Chêne": {"40": 1}}}
        self.assertIs(reception.dry_alias(same), same)
        import terrain
        self.assertNotIn("Douglas sec", terrain.INV_SPECIES)
        s = ps.synthesis([q], self.PLAN, ["U1"])
        self.assertEqual(s["units"]["U1"]["composition_g"], {"Douglas": 1.0})
        self.assertEqual(s["units"]["U1"]["dead"]["by_species"], {"Douglas": 4, "Chêne": 1})
        t = ps.text_43(s, {})[0]
        self.assertIn("des arbres verts n'ont pas été relevés", t)
        self.assertIn("Seuls les arbres secs sur pied ont été comptés, à part.", t)

    def test_dead_reported_apart(self):
        # rayon 10 m : surface = π × 100 / 10 000 ha. Une tige sèche de classe 20 : 1 / surface = 100/π tiges/ha ;
        # G = π × (20/200)² / (π × 100 / 10 000) = 1 m²/ha exactement. Deux placettes, la seconde sans bois sec (0) :
        # moyenne = moitié, erreur type = écart type / √2 = moitié aussi.
        area = math.pi * 100 / 10000
        base = [{"n": "1", "unit": "U1", "radius": 10, "counts": {"Chêne": {"40": 2}}},
                {"n": "2", "unit": "U1", "radius": 10, "counts": {"Chêne": {"40": 4}}},
                {"n": "3", "unit": "U2", "radius": 10, "counts": {"Hêtre": {"30": 1}}}]
        ref = ps.synthesis(base, self.PLAN, ["U1", "U2"])
        plots = [dict(base[0], dead={"Chêne": {"20": 1, "zz": 3}, "Bouleau": "illisible"}), base[1], base[2]]
        s = ps.synthesis(plots, self.PLAN, ["U1", "U2"])
        u = dict(s["units"]["U1"])
        d = u.pop("dead")
        self.assertEqual(u, ref["units"]["U1"])                        # chiffres des verts inchangés
        self.assertEqual(s["units"]["U2"], ref["units"]["U2"])         # unité sans bois sec : pas de clé « dead »
        self.assertEqual(s["rejected"], [])
        self.assertEqual((d["stems"], d["by_species"]), (1, {"Chêne": 1}))
        self.assertAlmostEqual(d["n_ha"]["mean"], 1 / area / 2)
        self.assertAlmostEqual(d["n_ha"]["mean"], 50 / math.pi)
        self.assertAlmostEqual(d["n_ha"]["se"], 50 / math.pi)
        self.assertAlmostEqual(d["g_ha"]["mean"], 0.5)
        self.assertAlmostEqual(d["g_ha"]["se"], 0.5)
        self.assertNotIn("v_ha", d)                                    # jamais de volume pour le bois sec
        one = ps.synthesis([plots[0]], self.PLAN, ["U1"])["units"]["U1"]["dead"]
        self.assertAlmostEqual(one["g_ha"]["mean"], 1.0)
        self.assertIsNone(one["g_ha"]["se"])
        t = ps.text_43(s, {})[0].split("\n\n")
        self.assertIn("Bois sec sur pied relevé : 1 tige sèche comptée sur 2 placettes, soit 16 tiges/ha et 0,50 m²/ha de surface terrière, hors des chiffres ci-dessus.", t[0])
        self.assertNotIn("Bois sec", t[1])
        self.assertTrue(ps.text_43(s, {}, table=True)[0].split("\n\n")[0].endswith("hors des chiffres ci-dessus."))
        self.assertNotIn("—", ps.text_43(s, {})[0])
        # placette avec seulement du bois sec : verts à zéro, bois sec à part
        only = ps.synthesis([{"n": "1", "unit": "U1", "radius": 10, "counts": {}, "dead": {"Chêne": {"20": 2}}}], self.PLAN, ["U1"])["units"]["U1"]
        self.assertEqual((only["n_ha"]["mean"], only["g_ha"]["mean"], only["dead"]["stems"]), (0, 0, 2))
        self.assertAlmostEqual(only["dead"]["g_ha"]["mean"], 2.0)

    def test_texte_sans_qualite_inventee(self):
        plots = [{"n": "1", "unit": "U1", "counts": {"Chêne": {"75": 1}}}]
        t, src = ps.text_43(ps.synthesis(plots, self.PLAN, ["U1"]), {"U1": "Futaie"})
        self.assertIn("très gros bois (70 cm et plus) 100 %", t)
        self.assertIn("ne sont pas décrits", t)
        self.assertIn("figure 14, page 43", src)


class GuideIndicatifG77(unittest.TestCase):
    def test_indicative_guide_said_in_2_1(self):
        g = {"citation": "X, Catalogue", "indicative": True, "indicative_reason": "la forêt est en bordure de son aire"}
        t = at.guide(g)["2.1-2"][0]
        self.assertIn("à titre indicatif seulement : X, Catalogue.", t)
        self.assertNotIn("bordure", t)                    # lot G89 : le motif va dans la source
        self.assertIn("la forêt est en bordure de son aire", at.guide(g)["2.1-2"][1])
        self.assertEqual(at.guide({"citation": "X"})["2.1-2"][0], "Guide de stations retenu : X.")


if __name__ == "__main__":
    unittest.main()


class Classement(unittest.TestCase):
    REF = {"species": [{"french_name": "Chêne sessile", "species_group": "broadleaf"},
                       {"french_name": "Chêne pédonculé", "species_group": "broadleaf"},
                       {"french_name": "Douglas", "species_group": "conifer"}]}
    UNITS = [{"code": "A", "area_declared_ha": 1.0, "stand_type_label": "Futaie de chênes"},
             {"code": "B", "area_declared_ha": 1.0, "stand_type_label": ""}]

    def test_futaie_feuillue_et_taillis_exploitable(self):
        import nomenclature as nm
        c, why = nm.auto(self.UNITS, {"A": {"classe": "FRE", "itineraire": "1.2"}, "B": {"classe": "TAS/TAF", "itineraire": "5.5.1"}},
                         None, [{"unit": "B", "year": 2030, "nature": "furetage"}], self.REF, 2027, 2047)
        self.assertEqual(why, {})
        self.assertEqual(c["units"]["A"]["row"], "ff_reg")
        self.assertEqual(c["units"]["B"], dict(c["units"]["B"], row="taillis_simple", exploitable=True))
        self.assertEqual(nm.check(c, self.UNITS, {"A": {"classe": "FRE"}, "B": {"classe": "TAS/TAF"}}), [])

    def test_melange_feuillus_resineux_non_classe(self):
        import nomenclature as nm
        pl = {"units": {"A": {"composition_g": {"Chêne": 0.6, "Douglas": 0.4}}}}
        c, why = nm.auto(self.UNITS[:1], {"A": {"classe": "FIR", "itineraire": "3.1"}}, pl, [], self.REF, 2027, 2047)
        self.assertIsNone(c)
        self.assertIn("aucun seuil écrit", why["A"])


class EcartSurface(unittest.TestCase):
    def test_explication_quand_les_unites_sont_dessinees(self):
        rec = {"units": [{"area_declared_ha": 2.3436, "geometry_status": "dessin_utilisateur"}],
               "cadastral": [{"section": "A", "number": "682", "area_cadastral_m2": 6280},
                             {"section": "", "number": "Tracé 1", "area_drawn_m2": 13231.5}]}
        t, src = at.area_gap(rec, 2.3532)["4.4-1"]
        self.assertEqual(t, "Surfaces des types mesurées sur le plan des unités (2,34 ha) ; surfaces cadastrales en annexe 1 (2,3532 ha).")
        t = src                                          # lot G84 : le détail du calcul est dans la source
        self.assertIn("contenances cadastrales de A 682", t)
        self.assertIn("surface dessinée de Tracé 1", t)
        self.assertIn("96 m²", t)
        self.assertEqual(at.area_gap(rec, 2.3436), {})


class Canton(unittest.TestCase):
    def test_canton_lu_dans_le_cog(self):
        import os
        import tempfile
        d = tempfile.mkdtemp()
        open(os.path.join(d, "v_commune_2025.csv"), "w", encoding="utf-8").write(
            '"TYPECOM","COM","CAN","LIBELLE"\n"COM","71225","7117","Granges"\n"COMD","71225","","Granges"\n')
        open(os.path.join(d, "v_canton_2025.csv"), "w", encoding="utf-8").write(
            '"CAN","TYPECT","LIBELLE"\n"7117","C","Givry"\n')
        rec = {"cadastral": [{"insee_code": "71225"}]}
        self.assertEqual(at.canton(rec, d)["1.3-1"][0], "Commune de Granges, canton de Givry.")
        self.assertEqual(at.canton({"cadastral": [{"insee_code": "99999"}]}, d), {})
        self.assertEqual(at.canton(rec, None), {})


class AccesEau(unittest.TestCase):
    def test_mesure_et_texte(self):
        import acces_eau as ae
        rings = [[(0, 0), (100, 0), (100, 100), (0, 100), (0, 0)]]
        d, inside = ae.measure({"type": "LineString", "coordinates": [[-50, 50], [150, 50]]}, rings)
        self.assertEqual(d, 0.0)
        self.assertAlmostEqual(inside, 100, delta=4)
        d, inside = ae.measure({"type": "LineString", "coordinates": [[0, 120], [100, 120]]}, rings)
        self.assertAlmostEqual(d, 20, delta=0.01)
        self.assertEqual(inside, 0)
        s = {"near_m": 50, "source": "IGN, BD TOPO", "fetched": "2026-12-12",
             "routes": [{"nature": "Route empierrée", "nom": "", "distance_m": 22.9, "longueur_dans_foret_m": 0}],
             "cours_eau": [{"nature": "Ecoulement naturel", "nom": "", "persistance": "Intermittent", "distance_m": 0,
                            "longueur_dans_foret_m": 120}], "plans_eau": []}
        t = ae.text_a3(s)["A3-1"][0]
        self.assertIn("route empierrée à 23 m de la limite", t)
        self.assertIn("cours d'eau intermittent traversant la forêt sur environ 120 m", t)
        self.assertIn("Plans d'eau : aucun.", t)
        self.assertEqual(ae.text_a3(None), {})


class Essences(unittest.TestCase):
    def test_essence_principale_en_place(self):
        units = [{"code": "A"}, {"code": "B"}]
        pl = {"units": {"A": {"composition_g": {"Chêne": 0.7, "Charme": 0.27, "Érable": 0.03}}}}
        t = at.essences(units, pl, {"A": {"itineraire": "1.2"}}, "C51")["5.5-auto"][0]
        self.assertIn("A : essence objectif chêne (70 %", t)
        self.assertIn("accompagnée de charme (27 %)", t)
        self.assertNotIn("érable", t)
        self.assertIn("Unités sans placette, non traitées : B.", t)
        self.assertEqual(at.essences(units, None, None), {})
        self.assertIn("(SFFC", at.guide_absent("C51", ["« X » (SFFC, 1998, scan)"])["2.1-2"][0])
        # G74 : guide chargé, aucune station attribuée : même texte, sans dire « aucun guide chargé »
        t, src = at.essences(units, pl, None, "C51", guide_loaded=True)["5.5-auto"]
        self.assertTrue(src.startswith("aucune unité stationnelle encore attribuée (guide de stations chargé)"))   # lot G84
        self.assertNotIn("Aucun guide", t + src)


class SouhaitsG59(unittest.TestCase):
    def test_souhaits_servent_a_rediger(self):
        units = [{"code": "A"}]
        pl = {"units": {"A": {"composition_g": {"Chêne": 0.9, "Charme": 0.1}}}}
        w = {"A": {"favour": "chêne sessile", "introduce": "alisier ; cormier"}}
        t = at.essences(units, pl, None, "C51", w)["5.5-auto"][0]
        self.assertIn("essences à favoriser chêne sessile", t)
        self.assertIn("essences à introduire (plantation ou enrichissement) : alisier, cormier", t)
        self.assertNotIn("souhait", t.lower())


class LignesG60(unittest.TestCase):
    def test_travaux_retenus_depuis_les_lignes(self):
        out = at.programme({"A": {"itineraire": "1.2"}}, [{"code": "A", "area_declared_ha": 1.0}], {"rules": []}, {},
                           wish_lines=[{"unit": "A", "kind": "travaux", "nature": "Dégagement de régénération",
                                        "after_cut": "1", "years": "3"}])
        self.assertIn("A : dégagement de régénération 1 an après chaque coupe, pendant 3 ans", out["5.3-1"][0])
