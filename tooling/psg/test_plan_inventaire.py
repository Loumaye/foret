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
            self.assertGreaterEqual(len(s["points"]), s["n"])
            u = {x["code"]: x for x in self.units()}
            for p in s["points"]:
                self.assertTrue(pi.inside(p["x"], p["y"], u[p["unit"]]["polys"]))
        self.assertEqual([p["id"] for s in a["strata"] for p in s["points"]][:2], ["P1", "P2"])
        self.assertEqual(a["total"], sum(len(s["points"]) for s in a["strata"]))
        self.assertIn("accept", a["approval"])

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


class PageTests(unittest.TestCase):
    def test_page_markers(self):
        page = open(os.path.join(HERE, "saisie.html"), encoding="utf-8").read()
        for m in ("function startPlan", "function plCompute", 'id="view-plan"', "/api/plan", "plots };", "l'appli n'en propose aucune"):
            self.assertIn(m, page, m)


if __name__ == "__main__":
    unittest.main()
