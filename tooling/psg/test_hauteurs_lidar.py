#!/usr/bin/env python3
"""Tests du lot PSG-G10 (hauteurs LiDAR par unité) : données synthétiques, sans réseau.

  cd tooling/psg && python -m unittest test_hauteurs_lidar
"""
from __future__ import annotations

import array
import hashlib
import json
import os
import random
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hauteurs_lidar as hl  # noqa: E402

X0, Y0 = 1000.25, 2000.25          # bords de pixels en x,25 comme les dalles IGN
W = H = 100                        # 50 m × 50 m


def grid() -> dict:
    return {"bbox": [X0, Y0, X0 + W * 0.5, Y0 + H * 0.5], "w": W, "h": H, "res": 0.5}


def square(xa: float, ya: float, xb: float, yb: float) -> list:
    return [[[xa, ya], [xb, ya], [xb, yb], [xa, yb], [xa, ya]]]


def heights(fill: float = 0.0) -> array.array:
    return array.array("f", [fill] * (W * H))


def px(x: float, y: float) -> int:
    """Indice du pixel contenant (x, y)."""
    c = int((x - X0) / 0.5)
    r = int((Y0 + H * 0.5 - y) / 0.5)
    return r * W + c


class PsgG10(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.d = self.tmp.name

    def tearDown(self) -> None:
        self.tmp.cleanup()

    # ---------------------------------------------------------------- rattachement et statistiques
    def test_ph01_centre_du_pixel_et_comptage(self) -> None:
        # carré de 20 m calé sur les bords de pixels : exactement 40 × 40 pixels
        units = [("1-T1", [square(1005.25, 2005.25, 1025.25, 2025.25)])]
        lab, ov = hl.assign(units, grid())
        self.assertEqual((sum(1 for v in lab if v == 1), ov), (1600, 0))
        # décalé d'un quart de pixel : les centres restent dedans ou dehors sans ambiguïté, toujours 1 600 pixels
        units = [("1-T1", [square(1005.4, 2005.4, 1025.4, 2025.4)])]
        lab, _ = hl.assign(units, grid())
        self.assertEqual(sum(1 for v in lab if v == 1), 1600)

    def test_ph02_centiles_comme_l_interpolation_lineaire(self) -> None:
        rnd = random.Random(7)
        v = sorted(rnd.uniform(0, 30) for _ in range(1001))
        self.assertAlmostEqual(hl.percentile(v, 50), v[500])
        self.assertAlmostEqual(hl.percentile(v, 95), v[950])
        w = [1.0, 2.0, 3.0, 4.0]
        self.assertAlmostEqual(hl.percentile(w, 50), 2.5)     # (n - 1) × p, interpolation linéaire
        self.assertAlmostEqual(hl.percentile(w, 10), 1.3)
        self.assertEqual(hl.percentile([5.0], 95), 5.0)

    def test_ph03_hauteur_dominante_sur_les_carres_remplis(self) -> None:
        # unité de 40 × 40 pixels à cheval sur la grille des carrés de 10 m (20 px) : un seul carré entier (colonnes et lignes 20-39)
        units = [("1-T1", [square(1005.25, 2005.25, 1025.25, 2025.25)])]
        h = heights(20.0)
        h[px(1015.0, 2015.0)] = 30.0      # dans le carré entier
        h[px(1006.0, 2006.0)] = 45.0      # dans un carré rempli à 25 % seulement : ignoré pour la dominante
        rows, ctrl = hl.summarize(units, grid(), h)
        r = rows[0]
        self.assertEqual((r["status"], r["carres_10m"], r["hdom_lidar"]), ("COMPUTED", 1, 30.0))
        self.assertEqual((r["max"], r["mediane"], r["pixels"], r["surface_ha"]), (45.0, 20.0, 1600, 0.04))
        self.assertEqual(ctrl, {"pixels_en_recouvrement": 0, "pixels_au_bord_de_la_grille": 0})

    def test_ph04_seuil_de_75_pour_cent(self) -> None:
        # 20 colonnes × 15 lignes d'un carré (75 %) : retenu ; 20 × 14 (70 %) : écarté, dominante non calculable
        g = grid()
        y_top = Y0 + H * 0.5 - 20 * 0.5          # haut du deuxième rang de carrés
        keep = [("A", [square(1010.25, y_top - 15 * 0.5, 1020.25, y_top)])]
        drop = [("B", [square(1010.25, y_top - 14 * 0.5, 1020.25, y_top)])]
        h = heights(12.0)
        ra, _ = hl.summarize(keep, g, h)
        rb, _ = hl.summarize(drop, g, h)
        self.assertEqual((ra[0]["carres_10m"], ra[0]["hdom_lidar"]), (1, 12.0))
        self.assertEqual((rb[0]["carres_10m"], rb[0]["hdom_lidar"]), (0, None))
        self.assertIn("75 %", rb[0]["hdom_motif"])

    def test_ph05_parts_par_classe_du_formulaire(self) -> None:
        units = [("1-T1", [square(1005.25, 2005.25, 1010.25, 2010.25)])]      # 10 × 10 pixels
        h = heights(0.0)
        vals = [9.99] * 25 + [10.0] * 25 + [15.0] * 25 + [15.01] * 25
        k = 0
        for r in range(H):
            for c in range(W):
                x, y = X0 + (c + 0.5) * 0.5, Y0 + H * 0.5 - (r + 0.5) * 0.5
                if 1005.25 < x < 1010.25 and 2005.25 < y < 2010.25:
                    h[r * W + c] = vals[k]
                    k += 1
        self.assertEqual(k, 100)
        rows, _ = hl.summarize(units, grid(), h)
        self.assertEqual(rows[0]["parts_pct"], {"lt10": 25.0, "10_15": 50.0, "gt15": 25.0})

    def test_ph06_recouvrement_premier_polygone_et_unite_hors_grille(self) -> None:
        units = [("A", [square(1005.25, 2005.25, 1015.25, 2015.25)]),
                 ("B", [square(1010.25, 2005.25, 1020.25, 2015.25)]),      # recouvre A sur 10 × 20 pixels
                 ("C", [square(5000.0, 5000.0, 5010.0, 5010.0)])]
        rows, ctrl = hl.summarize(units, grid(), heights(8.0))
        by = {r["unite"]: r for r in rows}
        self.assertEqual(ctrl["pixels_en_recouvrement"], 200)
        self.assertEqual((by["A"]["pixels"], by["B"]["pixels"]), (400, 200))
        self.assertEqual((by["C"]["status"], by["C"]["motif"]), ("NON_EVALUABLE", "aucun pixel du MNH dans le polygone"))

    def test_ph07_trou_dans_un_polygone(self) -> None:
        outer = square(1005.25, 2005.25, 1025.25, 2025.25)[0]
        hole = square(1010.25, 2010.25, 1015.25, 2015.25)[0][::-1]
        lab, _ = hl.assign([("A", [[outer, hole]])], grid())
        self.assertEqual(sum(1 for v in lab if v == 1), 1600 - 100)

    # ---------------------------------------------------------------- entrées
    def test_ph08_grille_calee_sur_les_dalles_ign(self) -> None:
        g = hl.grid_for([("A", [square(824000.1, 6631000.3, 824100.7, 6631050.9)])])
        for v in g["bbox"]:
            self.assertAlmostEqual((v - 0.25) % 0.5, 0.0)
        self.assertEqual(g["w"], round((g["bbox"][2] - g["bbox"][0]) / 0.5))
        self.assertLessEqual(g["bbox"][0], 824000.1 - 30)
        self.assertGreaterEqual(g["bbox"][3], 6631050.9 + 30)

    def test_ph09_geojson_refuse_hors_lambert93_et_doublons(self) -> None:
        p = os.path.join(self.d, "u.geojson")
        feat = {"type": "Feature", "properties": {"unite": "1-T1"}, "geometry": {"type": "Polygon", "coordinates": square(0, 0, 1, 1)}}
        json.dump({"type": "FeatureCollection", "crs": {"type": "name", "properties": {"name": "urn:ogc:def:crs:OGC:1.3:CRS84"}},
                   "features": [feat]}, open(p, "w"))
        with self.assertRaises(SystemExit):
            hl.load_units(p)
        json.dump({"type": "FeatureCollection", "features": [feat, feat]}, open(p, "w"))
        with self.assertRaises(SystemExit):
            hl.load_units(p)
        json.dump({"type": "FeatureCollection", "features": [feat]}, open(p, "w"))
        self.assertEqual(hl.load_units(p)[0][0], "1-T1")

    def test_ph10_lecture_bil_et_taille(self) -> None:
        p = os.path.join(self.d, "m.bil")
        a = array.array("f", [1.5, -0.25, 42.0, 0.0])
        if sys.byteorder != "little":
            a.byteswap()
        open(p, "wb").write(a.tobytes())
        self.assertEqual(list(hl.read_bil(p, {"w": 2, "h": 2})), [1.5, -0.25, 42.0, 0.0])
        with self.assertRaises(SystemExit):
            hl.read_bil(p, {"w": 3, "h": 2})

    # ---------------------------------------------------------------- ligne de commande
    def _cli_files(self, units: list) -> tuple[str, str]:
        mdir = os.path.join(self.d, "mnh")
        os.makedirs(mdir)
        h = heights(18.0)
        if sys.byteorder != "little":
            h.byteswap()
        data = h.tobytes()
        open(os.path.join(mdir, "mnh.bil"), "wb").write(data)
        g = grid()
        g.update({"sha256_mnh": hashlib.sha256(data).hexdigest(),
                  "dalles": [{"dalle": "0001-0002", "debut_acquisition": "2025-03-07Z", "fin_acquisition": "2025-03-07Z",
                              "classement": "IGN_AUTO_V5"}]})
        json.dump(g, open(os.path.join(mdir, "mnh_emprise.json"), "w"))
        up = os.path.join(self.d, "u.geojson")
        json.dump({"type": "FeatureCollection", "crs": {"type": "name", "properties": {"name": "urn:ogc:def:crs:EPSG::2154"}},
                   "features": [{"type": "Feature", "properties": {"unite": u},
                                 "geometry": {"type": "Polygon", "coordinates": c}} for u, c in units]}, open(up, "w"))
        return up, mdir

    def test_ph11_summarize_de_bout_en_bout(self) -> None:
        up, mdir = self._cli_files([("1-T1", square(1005.25, 2005.25, 1025.25, 2025.25))])
        out = os.path.join(self.d, "h.json")
        self.assertEqual(hl.main(["summarize", "--unites", up, "--dir", mdir, "--out", out, "--reserve", "réserve d'essai"]), 0)
        res = json.load(open(out, encoding="utf-8"))
        self.assertEqual(res["reserves"], ["réserve d'essai"])
        self.assertEqual(res["source"]["dalles"][0]["debut_acquisition"], "2025-03-07Z")
        self.assertEqual(res["source"]["sha256_unites"], hashlib.sha256(open(up, "rb").read()).hexdigest())
        r = res["unites"][0]
        self.assertEqual((r["unite"], r["hdom_lidar"], r["mediane"], r["carres_10m"]), ("1-T1", 18.0, 18.0, 1))
        self.assertEqual(res["methode"]["classes_formulaire"], ["moins de 10 m", "10 à 15 m", "plus de 15 m"])

    def test_ph12_mnh_modifie_ou_unite_au_bord_refuses(self) -> None:
        up, mdir = self._cli_files([("1-T1", square(1005.25, 2005.25, 1025.25, 2025.25))])
        with open(os.path.join(mdir, "mnh.bil"), "r+b") as fh:
            fh.write(b"\x00\x00\x80\x3f")
        with self.assertRaises(SystemExit):
            hl.main(["summarize", "--unites", up, "--dir", mdir, "--out", os.path.join(self.d, "h.json")])
        tmp2 = tempfile.mkdtemp(dir=self.d)
        self.d, keep = tmp2, self.d
        try:
            up2, mdir2 = self._cli_files([("1-T1", square(X0, 2005.25, 1010.25, 2015.25))])     # touche le bord ouest
            with self.assertRaises(SystemExit):
                hl.main(["summarize", "--unites", up2, "--dir", mdir2, "--out", os.path.join(tmp2, "h.json")])
        finally:
            self.d = keep


if __name__ == "__main__":
    unittest.main(verbosity=2)
