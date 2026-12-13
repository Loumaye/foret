"""Tests du lot PSG-G80 : corbeille (supprimer sans effacer, restaurer), travaux par familles, contours et carte du CBPS."""
import datetime as dt
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import cbps  # noqa: E402
import corbeille as cb  # noqa: E402


class CorbeilleG80(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.data = os.path.join(self.tmp.name, "data")
        self.src = os.path.join(self.data, "foret", "psg-2026-01-01")
        os.makedirs(self.src)
        with open(os.path.join(self.src, "saisie.json"), "w", encoding="utf-8") as f:
            f.write("{}")
        self.old = cb.ROOT
        cb.ROOT = self.tmp.name

    def tearDown(self):
        cb.ROOT = self.old
        self.tmp.cleanup()

    def test_put_list_restore(self):
        lf = os.path.join(self.data, "psg-liste.json")
        entry = {"config": "data/foret/psg-2026-01-01/saisie.json", "property": "Forêt d'essai"}
        with open(lf, "w", encoding="utf-8") as f:
            json.dump([], f)
        ident = cb.put(self.data, self.src, "psg", "Forêt d'essai", entry, now=dt.datetime(2026, 12, 13, 22, 0, 0))
        self.assertEqual(ident, "20261213-220000-psg-foret-d-essai")
        self.assertFalse(os.path.exists(self.src))
        self.assertTrue(os.path.isfile(os.path.join(self.data, "corbeille", ident, "contenu", "saisie.json")))
        it = cb.listing(self.data)
        self.assertEqual([(x["id"], x["kind"], x["origin"]) for x in it], [(ident, "psg", "data/foret/psg-2026-01-01")])
        r = cb.restore(self.data, ident, lf)
        self.assertEqual(r["origin"], "data/foret/psg-2026-01-01")
        self.assertTrue(os.path.isfile(os.path.join(self.src, "saisie.json")))
        with open(lf, encoding="utf-8") as f:
            self.assertEqual(json.load(f), [entry])
        self.assertEqual(cb.listing(self.data), [])

    def test_refusals(self):
        with self.assertRaises(cb.CorbeilleError):
            cb.put(self.data, self.tmp.name, "psg", "x")                 # hors de data/
        with self.assertRaises(cb.CorbeilleError):
            cb.put(self.data, self.src, "autre", "x")
        with self.assertRaises(cb.CorbeilleError):
            cb.restore(self.data, "../x")
        ident = cb.put(self.data, self.src, "cbps", "Bois")
        os.makedirs(self.src)                                            # l'emplacement d'origine est repris : rien n'est écrasé
        with self.assertRaises(cb.CorbeilleError):
            cb.restore(self.data, ident)
        self.assertTrue(os.path.isdir(os.path.join(self.data, "corbeille", ident, "contenu")))


try:
    import PIL  # noqa: F401
    HAS_PIL = True
except ImportError:                                  # conteneur Docker sans Pillow : la carte n'est pas produite
    HAS_PIL = False


class TravauxEtCarteG80(unittest.TestCase):
    REF = {"works": ["Élagage"], "works_groups": [{"group": "g", "items": [["Regarni", "s"], ["Élagage", "s"]]}],
           "stand_types": [{"id": "FI", "label": "Futaie irrégulière", "fiches": ["3.1"]}]}

    def test_all_works(self):
        self.assertEqual(cbps.all_works(self.REF), ["Élagage", "Regarni"])

    def test_geom_and_map(self):
        ps = [{"section": "A", "numero": "677", "stand_type": "FI", "fiche": "3.1"}, {"section": "A", "numero": "9"}]
        sq = [[[[0, 0], [100, 0], [100, 80], [0, 80], [0, 0]]]]
        self.assertEqual(cbps.attach_geom(ps, [{"label": "A 677", "polys": sq}]), 1)
        self.assertEqual(ps[0]["geom"][0][0][2], [100, 80])
        self.assertNotIn("geom", ps[1])
        d = cbps.blank("Bois")
        d["parcels"] = ps
        cbps.validate(d)
        png = cbps.map_png(d, self.REF, 900)
        if HAS_PIL:
            self.assertEqual(png[:8], b"\x89PNG\r\n\x1a\n")
        else:
            self.assertIsNone(png)                         # sans Pillow : pas de carte, rien d'inventé
        self.assertIsNone(cbps.map_png(cbps.blank("Vide"), self.REF))
        d["parcels"][0]["geom"] = [["pas un anneau"]]
        with self.assertRaises(cbps.DossierError):
            cbps.validate(d)


if __name__ == "__main__":
    unittest.main()
