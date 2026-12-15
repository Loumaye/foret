#!/usr/bin/env python3
"""Lot G105 : tarifs de cubage saisis par le gestionnaire. Toutes les valeurs de tarif ci-dessous sont FICTIVES."""
from __future__ import annotations

import json
import math
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(__file__))
import tarifs as tf  # noqa: E402
import placettes_synthese as ps  # noqa: E402
import build_psg_docx as g  # noqa: E402
from test_build_psg_docx import paragraphs, write_fixture  # noqa: E402

FICTIF = {"name": "Tarif fictif A", "nature": "volume fictif d'essai", "source": "tableau inventé pour les tests",
          "origin": "ouvrage", "classes": {"10": "0,1", "15": "0,2", "20": "0,5", "25": "1"}}


class CheckTests(unittest.TestCase):
    def test_tarif_controle(self) -> None:
        t = tf.check_tarif(FICTIF)
        self.assertEqual((t["id"], t["status"], t["classes"]), ("tarif-fictif-a", "BROUILLON", {"10": 0.1, "15": 0.2, "20": 0.5, "25": 1.0}))
        for bad, why in ((dict(FICTIF, nature=""), "nature du volume"), (dict(FICTIF, source=" "), "source"),
                         (dict(FICTIF, origin="x"), "origine"), (dict(FICTIF, classes={"10": "0,1", "20": "0,5"}), "15 cm sans volume"),
                         (dict(FICTIF, classes={"12": "1"}), "multiple de 5"), (dict(FICTIF, classes={"10": "1 m3"}), "illisible"),
                         (dict(FICTIF, classes={}), "aucun volume")):
            with self.assertRaises(tf.TarifError) as e:
                tf.check_tarif(bad)
            self.assertIn(why, str(e.exception))
        self.assertTrue(tf.check_tarif(dict(FICTIF, classes={"10": "1", "15": "0,5"}))["warnings"])

    def test_enregistrement_hors_git(self) -> None:
        self.assertIn(os.path.join("data", "tarifs-gestionnaire"), tf.STORE)        # data/ reste hors Git
        with tempfile.TemporaryDirectory() as d:
            p = os.path.join(d, "t", "tarifs.json")
            tf.save([FICTIF], p)
            tf.save([FICTIF, dict(FICTIF, name="Tarif fictif B")], p)
            self.assertEqual([t["name"] for t in tf.load(p)], ["Tarif fictif A", "Tarif fictif B"])
            self.assertTrue(os.path.exists(os.path.join(d, "t", "tarifs.1.json")))      # version précédente gardée
            with self.assertRaises(tf.TarifError):
                tf.save([FICTIF, FICTIF], p)
            tl = tf.load(p)
            self.assertEqual(tf.save_choice(d, {"U1": {"*": "tarif-fictif-a", "Hêtre": ""}}, ["U1"], tl), {"U1": {"*": "tarif-fictif-a"}})
            self.assertEqual(tf.load_choice(d), {"U1": {"*": "tarif-fictif-a"}})
            for bad in ({"U9": {"*": "tarif-fictif-a"}}, {"U1": {"*": "inconnu"}}):
                with self.assertRaises(tf.TarifError):
                    tf.save_choice(d, bad, ["U1"], tl)


class VolumeTests(unittest.TestCase):
    def setUp(self) -> None:
        self.t = tf.check_tarif(FICTIF)
        self.pick = tf.chooser({"U1": {"*": self.t["id"]}}, [self.t])

    def test_placette(self) -> None:
        r = tf.plot_volume("U1", {"Chêne": {"5": 3, "10": 2, "20": 1}}, 0.05, self.pick)
        self.assertAlmostEqual(r["v_ha"], (2 * 0.1 + 1 * 0.5) / 0.05)
        self.assertEqual(r["below"], 3)                                                   # 5 cm : sous le tarif
        self.assertIn("hors du tarif", tf.plot_volume("U1", {"Chêne": {"30": 1}}, 0.05, self.pick)["reason"])
        self.assertIn("aucun tarif", tf.plot_volume("U2", {"Chêne": {"10": 1}}, 0.05, self.pick)["reason"])

    def test_unite(self) -> None:
        a = tf.plot_volume("U1", {"Chêne": {"10": 1}}, 0.05, self.pick)
        b = tf.plot_volume("U1", {"Chêne": {"20": 1}}, 0.05, self.pick)
        u = tf.unit_volume([a, b])
        self.assertEqual(u["status"], "COMPUTED")
        self.assertAlmostEqual(u["mean"], 6.0)
        self.assertAlmostEqual(u["se"], math.sqrt(32) / math.sqrt(2))
        self.assertEqual(tf.unit_volume([a, {"reason": "x"}])["status"], "NON_EVALUABLE")
        self.assertIn("natures de volume différentes", tf.unit_volume([a, dict(b, natures=["autre"])])["reason"])

    def test_synthese_et_psg(self) -> None:
        plan = {"defaults": {"radius_m": 10}}
        plots = [{"n": "1", "unit": "U1", "radius": 10, "counts": {"Chêne": {"10": 2, "20": 1}}},
                 {"n": "2", "unit": "U1", "radius": 10, "counts": {"Chêne": {"25": 1}}}]
        self.assertNotIn("v_ha", ps.synthesis(plots, plan, ["U1"])["units"]["U1"])          # sans tarif : pas de volume
        s = ps.synthesis(plots, plan, ["U1"], self.pick)
        self.assertEqual(s["units"]["U1"]["v_ha"]["status"], "COMPUTED")
        with tempfile.TemporaryDirectory() as d:
            rp, db = write_fixture(d)
            recon = json.load(open(rp, encoding="utf-8"))
            code = recon["units"][0]["code"]
            s = ps.synthesis([dict(p, unit=code) for p in plots], plan, [code], tf.chooser({code: {"*": self.t["id"]}}, [self.t]))
            doc, man = g.build(recon, None, [], {}, placettes=s)
            out = os.path.join(d, "v.docx")
            g.write_docx(doc, out)
            text = [t for _, t in paragraphs(out)]
            self.assertIn("Volume (m³/ha)", text)
            joined = "\n".join(text)
            self.assertIn("volume fictif d'essai, d'après le tarif du gestionnaire Tarif fictif A", joined)
            self.assertIn("non validés (brouillon)", joined)



class ChaudeTests(unittest.TestCase):
    """Table de décroissance FICTIVE (ni la vraie table Chaudé ni celle du gestionnaire)."""
    T = {"kind": "chaude", "name": "Décroissance fictive", "nature": "volume fictif", "source": "essai", "origin": "ouvrage",
         "numbers": [7, 8], "table": [[50, [1, 2]], [100, [3, 4]]]}

    def test_formule_de_la_fiche(self) -> None:
        t = tf.check_tarif(self.T)
        c = math.floor(math.pi * 40 + 0.5)                                    # 126 cm : ligne 100
        self.assertAlmostEqual(tf.chaude_volume(t, 8, 40, 10), 10 * (c - 4 * (10 / 2 - 1)) ** 2 / (math.pi * 40000))
        self.assertIsNone(tf.chaude_volume(t, 7, 10, 10))                    # 31 cm : sous la première ligne
        with self.assertRaises(tf.TarifError):
            tf.check_tarif(dict(self.T, table=[[100, [1, 2]], [50, [1, 2]]]))
        with self.assertRaises(tf.TarifError):
            tf.check_tarif(dict(self.T, nature=""))

    def test_unite_avec_numero_et_hauteur(self) -> None:
        t = tf.check_tarif(self.T)
        counts = {"Chêne": {"40": 1, "10": 2}}
        self.assertIn("numéro Chaudé", tf.plot_volume("U1", counts, 0.1, tf.chooser({"U1": {"*": t["id"]}}, [t]))["reason"])
        self.assertIn("hauteur", tf.plot_volume("U1", counts, 0.1, tf.chooser({"U1": {"*": t["id"], "_num": "8"}}, [t]))["reason"])
        r = tf.plot_volume("U1", counts, 0.1, tf.chooser({"U1": {"*": t["id"], "_num": "8", "_h": "10"}}, [t]))
        self.assertAlmostEqual(r["v_ha"], tf.chaude_volume(t, 8, 40, 10) / 0.1)
        self.assertEqual(r["below"], 2)
        self.assertEqual(r["tarifs"], ["Décroissance fictive, Chaudé 8, hauteur 10 m"])
        with tempfile.TemporaryDirectory() as d:
            with self.assertRaises(tf.TarifError):
                tf.save_choice(d, {"U1": {"*": t["id"], "_h": "abc"}}, ["U1"], [t])
            self.assertEqual(tf.save_choice(d, {"U1": {"*": t["id"], "_num": "8", "_h": "12.5"}}, ["U1"], [t])["U1"]["_h"], "12.5")


class PageTests(unittest.TestCase):
    def test_ecran_tarifs(self) -> None:
        page = open(os.path.join(os.path.dirname(__file__), "saisie.html"), encoding="utf-8").read()
        for marker in ('data-view="tar"', 'id="view-tar"', "async function renderTar", '"/api/tarifs"', "l'application n'en contient aucun"):
            self.assertIn(marker, page)
        src = open(os.path.join(os.path.dirname(__file__), "saisie.py"), encoding="utf-8").read()
        self.assertIn('"/api/tarifs": lambda b: tarifs_post(self.server, b)', src)

if __name__ == "__main__":
    unittest.main()
