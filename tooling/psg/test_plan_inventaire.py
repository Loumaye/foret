"""Tests du lot PSG-G36 : plan d'inventaire statistique (méthode acceptée par François le 12/12/2026, 12 h 17)."""
from __future__ import annotations

import json
import math
import os
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import plan_inventaire as pi  # noqa: E402


def sq(x0, y0, side):
    return [[[x0, y0], [x0 + side, y0], [x0 + side, y0 + side], [x0, y0 + side], [x0, y0]]]


class StudentTests(unittest.TestCase):
    def test_quantiles_match_tables(self):
        # table usuelle de Student, 0,975 : 12,706 ; 4,303 ; 2,571 ; 2,262 ; 2,045 ; 1,962 (1 000 ddl)
        for df, t in ((1, 12.706), (2, 4.303), (5, 2.571), (9, 2.262), (29, 2.045), (1000, 1.962)):
            self.assertAlmostEqual(pi.t_quantile(0.975, df), t, places=3)

    def test_n_plots(self):
        r = pi.n_plots(40, 10, 1e12)                    # population quasi infinie : n0 = (t × 40 / 10)², t ≈ 2
        self.assertEqual(r["n"], math.ceil((pi.t_quantile(0.975, r["n"] - 1) * 4) ** 2))
        small = pi.n_plots(40, 15, 23.5)                 # 2,35 ha de placettes de 0,1 ha : correction de population finie
        self.assertLess(small["n"], (2 * 40 / 15) ** 2)
        self.assertGreaterEqual(pi.n_plots(1, 100, 10)["n"], 2)


class PlanTests(unittest.TestCase):
    def units(self):
        return [{"code": "1-T1", "type": "T1", "label": "Futaie de chêne", "polys": [sq(800000, 6600000, 200)]},
                {"code": "2-T2", "type": "T2", "label": "Taillis", "polys": [sq(800300, 6600000, 100)]}]

    def test_strata_and_refusals(self):
        self.assertEqual([s["id"] for s in pi.strata_of(self.units())], ["T1", "T2"])
        bare = [dict(u, type="", label="") for u in self.units()]
        self.assertEqual([s["id"] for s in pi.strata_of(bare)], ["foret"])
        for bad in ({}, {"T1": {"cv": 30, "e": 10}}, {"T1": {"cv": 0, "e": 10}, "T2": {"cv": 30, "e": 10}},
                    {"T1": {"cv": "x", "e": 10}, "T2": {"cv": 30, "e": 10}}):
            with self.assertRaises(pi.PlanError):
                pi.compute(self.units(), bad, 17.84, seed=1)

    def test_grid_inside_units_and_reproducible(self):
        params = {"T1": {"cv": 40, "e": 15}, "T2": {"cv": 50, "e": 20}}
        a = pi.compute(self.units(), params, 17.84, seed=7)
        b = pi.compute(self.units(), params, 17.84, seed=7)
        self.assertEqual(a["strata"], b["strata"])                     # même graine, même grille
        for s in a["strata"]:
            self.assertTrue(len(s["points"]) >= s["n"] or s["spacing_m"] * 0.97 < 2 * 17.84)   # placettes sans chevauchement (G42)
            u = {x["code"]: x for x in self.units()}
            for p in s["points"]:
                self.assertTrue(pi.inside(p["x"], p["y"], u[p["unit"]]["polys"]))
        self.assertEqual([p["id"] for s in a["strata"] for p in s["points"]][:2], ["P1", "P2"])
        self.assertEqual(a["total"], sum(len(s["points"]) for s in a["strata"]))
        self.assertIn("accept", a["approval"])

    def test_forest_mode_one_grid(self):
        """Lot G38 : précision sur toute la forêt, une seule grille, placettes à proportion de la surface."""
        a = pi.compute(self.units(), {"foret": {"cv": 40, "e": 15}}, 17.84, seed=4)
        per = pi.compute(self.units(), {"T1": {"cv": 40, "e": 15}, "T2": {"cv": 40, "e": 15}}, 17.84, seed=4)
        self.assertEqual(a["mode"], "foret")
        area = (200 * 200 + 100 * 100) / (math.pi * 17.84 ** 2)
        self.assertEqual(a["forest"]["n"], pi.n_plots(40, 15, area)["n"])
        self.assertGreaterEqual(a["total"], a["forest"]["n"])
        self.assertLess(a["total"], per["total"])                       # moins qu'une précision par strate
        self.assertEqual(a["total"], sum(s["n"] for s in a["strata"]))
        self.assertEqual(len({s["spacing_m"] for s in a["strata"]}), 1)  # une seule maille
        self.assertEqual([p["id"] for s in a["strata"] for p in s["points"]][:1], ["P1"])
        with self.assertRaises(pi.PlanError):
            pi.compute(self.units(), {"foret": {"cv": 40}}, 17.84, seed=4)

    def test_edge_share(self):
        """Lot G41 : part du cercle dans l'unité et dans la forêt."""
        half = [[[[0, -50], [50, -50], [50, 50], [0, 50], [0, -50]]]]
        self.assertEqual(pi.in_unit_share(25, 0, 10, half), 1.0)              # loin du bord : calcul court
        self.assertAlmostEqual(pi.in_unit_share(0, 0, 10, half), 0.5, delta=0.02)
        self.assertAlmostEqual(pi.in_unit_share(50, 50, 10, half), 0.25, delta=0.02)
        a = pi.compute(self.units(), {"foret": {"cv": 40, "e": 15}}, 17.84, seed=4)
        for q in (q for s in a["strata"] for q in s["points"]):
            self.assertTrue(0 < q["in_unit"] <= q["in_forest"] <= 1)

    def test_inner_plots_never_overflow_nor_overlap(self):
        """Lot G42 : avec « inner », chaque cercle tient dans son unité et deux cercles ne se chevauchent pas."""
        for params in ({"foret": {"cv": 40, "e": 15}}, {"T1": {"cv": 40, "e": 15}, "T2": {"cv": 40, "e": 15}}):
            a = pi.compute(self.units(), params, 17.84, seed=4, inner=True)
            pts = [q for s in a["strata"] for q in s["points"]]
            self.assertTrue(a["inner"] and pts)
            self.assertTrue(all(q["in_unit"] == 1.0 for q in pts))
            self.assertTrue(all(math.hypot(p["x"] - q["x"], p["y"] - q["y"]) >= 2 * 17.84 - 0.01
                                for i, p in enumerate(pts) for q in pts[i + 1:]))
        self.assertAlmostEqual(pi.precision_of(40, 9, 1e12), round(pi.t_quantile(0.975, 8) * 40 / 3, 1))
        self.assertIsNone(pi.precision_of(40, 1, 100))
        thin = [{"code": "1", "type": "", "label": "", "polys": [[[[0, 0], [300, 0], [300, 30], [0, 30], [0, 0]]]]}]
        self.assertEqual(pi.compute(thin, {"foret": {"cv": 40, "e": 15}}, 17.84, seed=1, inner=True)["total"], 0)   # bande de 30 m

    def test_reduced_radius_fits_unit(self):
        """Lot G43 : rayon réduit en bordure, jamais sous le minimum donné, cercle toujours dans l'unité, surface exacte."""
        a = pi.compute(self.units(), {"foret": {"cv": 40, "e": 10}}, 17.84, seed=4, min_r=10)
        pts = [q for s in a["strata"] for q in s["points"]]
        self.assertTrue(pts and a["inner"] and a["min_radius_m"] == 10)
        self.assertTrue(all(10 <= q["radius_m"] <= 17.84 and q["in_unit"] == 1.0 for q in pts))
        self.assertTrue(all(abs(q["area_m2"] - math.pi * q["radius_m"] ** 2) < 0.1 for q in pts))
        self.assertEqual(a["forest"]["reduced"], sum(q["radius_m"] < 17.84 for q in pts))
        full = pi.compute(self.units(), {"foret": {"cv": 40, "e": 10}}, 17.84, seed=4, inner=True)
        self.assertGreaterEqual(a["total"], full["total"])
        for bad in (0, 20, "x"):
            with self.assertRaises(pi.PlanError):
                pi.compute(self.units(), {"foret": {"cv": 40, "e": 10}}, 17.84, seed=4, min_r=bad)
        thin = [{"code": "1", "type": "", "label": "", "polys": [[[[0, 0], [300, 0], [300, 30], [0, 30], [0, 0]]]]}]
        b = pi.compute(thin, {"foret": {"cv": 40, "e": 15}}, 17.84, seed=1, min_r=12)   # bande de 30 m : rayon ≤ 15 m
        self.assertTrue(b["total"] > 0 and all(q["radius_m"] <= 15 for s in b["strata"] for q in s["points"]))

    def test_save_keeps_previous(self):
        plan = pi.compute(self.units(), {"T1": {"cv": 40, "e": 15}, "T2": {"cv": 50, "e": 20}}, 17.84, seed=3)
        with tempfile.TemporaryDirectory() as d:
            pi.save(d, plan)
            pi.save(d, plan)
            self.assertEqual(sorted(os.listdir(os.path.join(d, "inventaire"))),
                             ["placettes_L93.geojson", "plan_placettes.1.json", "plan_placettes.json"])
            self.assertEqual(pi.load(d)["total"], plan["total"])
            g = json.load(open(os.path.join(d, "inventaire", "placettes_L93.geojson"), encoding="utf-8"))
            self.assertEqual(len(g["features"]), plan["total"])


class ObservedTests(unittest.TestCase):
    """Lot G37 : CV mesuré à partir des valeurs par placette du calcul d'inventaire (run strict)."""
    HEAD = ["run_id", "scope", "plot_locator", "stratum", "metric_code", "species_label", "class_label", "status", "value"]

    def write(self, d, rows, runs=(("r1", "strict"), ("r0", "lenient"))):
        import csv
        with open(os.path.join(d, "db4c_runs.csv"), "w", encoding="utf-8", newline="") as fh:
            w = csv.writer(fh); w.writerow(["run_id", "coverage_policy"]); w.writerows(runs)
        with open(os.path.join(d, "db4c_results.csv"), "w", encoding="utf-8", newline="") as fh:
            w = csv.writer(fh); w.writerow(self.HEAD); w.writerows(rows)

    def test_cv_from_plot_values(self):
        rows = [["r1", "plot", f"p{i}", "Futaie de chêne", "g_ha", "", "", "COMPUTED", v] for i, v in enumerate((20, 30, 25, 25))]
        rows += [["r1", "plot", "p0", "Futaie de chêne", "g_ha", "Chêne", "", "COMPUTED", 99],     # par essence : ignoré
                 ["r0", "plot", "p9", "Futaie de chêne", "g_ha", "", "", "COMPUTED", 99],          # autre calcul : ignoré
                 ["r1", "plot", "p0", "Futaie de chêne", "n_ha", "", "", "COMPUTED", 300],
                 ["r1", "plot", "q0", "Aulnaie", "g_ha", "", "", "NOT_COMPUTABLE", ""]]
        with tempfile.TemporaryDirectory() as d:
            self.write(d, rows)
            o = pi.observed(d)
        g = o["strata"]["Futaie de chêne"]["g_ha"]
        self.assertEqual((g["status"], g["n"], g["mean"]), ("COMPUTED", 4, 25.0))
        self.assertAlmostEqual(g["cv"], round(100 * math.sqrt(50 / 3) / 25, 1))
        self.assertEqual(o["strata"]["Futaie de chêne"]["n_ha"]["status"], "NON_EVALUABLE")      # une seule placette
        self.assertNotIn("Aulnaie", o["strata"])
        self.assertEqual(o["all"]["g_ha"]["n"], 4)                       # toutes strates confondues (G38)

    def test_missing_or_ambiguous_inventory(self):
        self.assertEqual(pi.observed(None)["status"], "NON_EVALUABLE")
        with tempfile.TemporaryDirectory() as d:
            self.write(d, [], runs=(("a", "strict"), ("b", "strict")))
            self.assertEqual(pi.observed(d)["status"], "NON_EVALUABLE")

    def test_match(self):
        obs = {"strata": {"Haut-perchis de robinier": {}, "Aulnaie": {}}}
        st = [{"id": "T8", "units": [{"label": "Haut perchis de Robinier"}]},
              {"id": "T12", "units": [{"label": "Taillis d’Aulne"}]}, {"id": "T1", "units": [{"label": "Robinier"}]}]
        self.assertEqual(pi.match_observed(st, obs), {"T8": "Haut-perchis de robinier", "T12": None, "T1": None})
        self.assertEqual(pi.match_observed(st, obs, {"T12": "Aulnaie", "T1": "inconnue"})["T12"], "Aulnaie")


class ReferenceTests(unittest.TestCase):
    """Lot G39 : repères des documents fournis (cités tels quels, non activés) et des autres forêts."""

    def test_references_are_quoted_not_activated(self):
        refs = pi.references()
        self.assertTrue(refs, "relevés sources/corpus/inventory absents")
        keys = {e["key"] for d in refs for e in d["entries"]}
        self.assertTrue({"ECH-01", "IFA-02", "IFA-04"} <= keys)
        for d in refs:
            self.assertEqual(d["activation"], "NONE")
            self.assertNotEqual(d["review"], "REVIEWED")
            self.assertTrue(all(e["excerpt"] for e in d["entries"]))

    def test_other_forests(self):
        with tempfile.TemporaryDirectory() as d:
            inv = os.path.join(d, "inv"); os.makedirs(inv)
            ObservedTests().write(inv, [["r1", "plot", f"p{i}", "Futaie", "g_ha", "", "", "COMPUTED", v] for i, v in enumerate((20, 30))])
            a, b = os.path.join(d, "a.json"), os.path.join(d, "b.json")
            json.dump({"build": {"--inventory": inv}}, open(a, "w", encoding="utf-8"))
            json.dump({"build": {}}, open(b, "w", encoding="utf-8"))
            got = pi.other_forests([{"config": a, "property": "A"}, {"config": b, "property": "B"}], b)
            self.assertEqual([x["property"] for x in got], ["A"])
            self.assertEqual(got[0]["all"]["g_ha"]["n"], 2)
            self.assertEqual(pi.other_forests([{"config": a, "property": "A"}], a), [])   # pas la forêt ouverte


class DoneTests(unittest.TestCase):
    """Lot G40 : placettes prévues faites, d'après les relevés importés."""

    def test_done_by_link_then_gps(self):
        plan = {"radius_m": 17.84, "strata": [{"points": [{"id": "P1", "x": 0, "y": 0}, {"id": "P2", "x": 100, "y": 0},
                                                          {"id": "P3", "x": 200, "y": 0}]}]}
        with tempfile.TemporaryDirectory() as d:
            os.makedirs(os.path.join(d, "r1"))
            json.dump({"placettes": [{"n": "1", "plan": "P2", "gps": {"x": 0, "y": 0}},      # désignée : P2, pas P1
                                     {"n": "2", "gps": {"x": 195, "y": 10}},                  # dans le cercle de P3
                                     {"n": "3", "gps": {"x": 50, "y": 0}},                    # hors de tout cercle
                                     {"n": "4", "plan": "P9"}]},                              # inconnue : ignorée
                      open(os.path.join(d, "r1", "releve.json"), "w", encoding="utf-8"))
            got = pi.done_plots(d, plan)
        self.assertEqual({k: v["how"] for k, v in got.items()}, {"P2": "désignée", "P3": "position GPS"})
        self.assertEqual(pi.done_plots("/absent", plan), {})


class PageTests(unittest.TestCase):
    def test_page_markers(self):
        page = open(os.path.join(HERE, "saisie.html"), encoding="utf-8").read()
        for m in ("function startPlan", "function plCompute", 'id="view-plan"', "/api/plan", "plots };", "l'appli n'en propose aucune",
                  "Strate d'inventaire mesurée", "obs_link", "à faire",
                  "Précision sur toute la forêt", "params.foret",
                  "Repères : vos autres forêts et les documents fournis", "Densité du plan",
                  "Sur le terrain : ", "done: Object.keys(r.done", "Lisière : ", "in_forest: q.in_forest", "Cercles entiers dans l'unité", "Rayon réduit en bordure", "min_radius_m: PL.shape", "radius_m: q.radius_m"):
            self.assertIn(m, page, m)


if __name__ == "__main__":
    unittest.main()
