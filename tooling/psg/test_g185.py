"""Lot G185 : forêt hors de Bourgogne-Franche-Comté (règles écartées, incendie, services publics). Sans réseau."""
import json
import os
import tempfile
import unittest
from unittest import mock

import auto_texte
import climat
import enjeux
import hauteurs_lidar
import regions as rg

BFC = {"schema": 1, "corpus_lot": rg.BFC_LOT, "rules": [{"id": "x"}], "matrix": {"status": "validated"}, "renvois": {"a": 1}}


class Regions(unittest.TestCase):
    def test_couverture(self):
        self.assertTrue(rg.covered("71"))
        self.assertTrue(rg.covered("99"))          # département inconnu : rien ne dit que la forêt est ailleurs
        self.assertFalse(rg.covered("40"))
        self.assertFalse(rg.covered("19"))
        self.assertFalse(rg.covered("71, 03"))
        self.assertFalse(rg.covered("974"))

    def test_regles_ecartees_hors_bfc(self):
        self.assertIs(rg.effective_rules(BFC, "71"), BFC)
        r = rg.effective_rules(BFC, "19")             # lot G186 : les Landes ont leur lot de règles, pas la Corrèze
        self.assertEqual((r["rules"], r["matrix"], r["renvois"], r["covered"]), ([], {}, {}, False))
        self.assertIn("Limousin", r["applicable"])
        self.assertIn("Aquitaine (2005)", rg.applicable_text("40"))
        self.assertIn("ne sont pas appliquées", r["missing"])
        self.assertIn("SRGS d'Occitanie", rg.effective_rules(BFC, "31")["applicable"])

    def test_numero_de_fiche_ecarte_traitement_ecrit_garde(self):
        itins = {"a": {"itineraire": "1.1"}, "b": {"itineraire": "Futaie régulière de pin maritime"}}
        got = rg.effective_itineraries(itins, "40")
        self.assertEqual(got["a"]["itineraire"], "")
        self.assertEqual(got["b"], itins["b"])
        self.assertIs(rg.effective_itineraries(itins, "71"), itins)

    def test_incendie(self):
        self.assertIsNone(rg.fire("71"))
        f = rg.fire("40")
        self.assertIn("L.133-1", f["text"])
        self.assertIn("AP2025-1076", f["orders"][0])
        self.assertEqual(rg.fire("13")["orders"], [])


class Essences(unittest.TestCase):
    UNITS = [{"code": "1-T1"}]
    PL = {"units": {"1-T1": {"composition_g": {"Chêne": 0.7, "Aulne": 0.3}}}}

    def test_hors_region_le_traitement_est_dit_sans_fiche(self):
        t = auto_texte.essences(self.UNITS, self.PL, {"1-T1": {"itineraire": "Libre évolution"}},
                                regional=False)["5.5-auto"][0]
        self.assertIn("traitement retenu : Libre évolution", t)
        self.assertNotIn("SRGS", t)
        self.assertIn("accompagnée d'aulne", t)


class Services(unittest.TestCase):
    def test_grand_contour_envoye_dans_le_corps(self):
        small = [[[[0, 44], [0.1, 44], [0.1, 44.1], [0, 44]]]]
        self.assertIsInstance(enjeux._apicarto("https://exemple.test/x", small), str)
        big = [[[[i / 10000, 44 + (i % 7) / 10000] for i in range(600)]]]
        req = enjeux._apicarto("https://exemple.test/x", big)
        self.assertEqual(req.get_method(), "POST")
        self.assertEqual(json.loads(req.data)["geom"]["type"], "MultiPolygon")

    def test_georisques_en_panne_les_autres_zonages_restent(self):
        def answer(url, service):
            if "Géorisques" in service:
                raise SystemExit("Le service Géorisques ne répond pas")
            return b'{"features": []}'
        parcels = {"40085-000-0F-0029": [[[[0, 44], [0.1, 44], [0.1, 44.1], [0, 44]]]]}
        with tempfile.TemporaryDirectory() as d, mock.patch.object(enjeux, "_get_json", answer):
            enjeux.fetch(parcels, d)
            res = enjeux.summarize(parcels, d)
        self.assertTrue(res["georisques_indisponible"])
        self.assertEqual(res["communes"], {})
        self.assertEqual(res["zones"], [])

    def test_longitude_ouest(self):
        head = 'LUXEY (40)  Indicatif : 40167001, alt : 90m, lat : 44°13\'24"N, lon : 0°31\'36"O'
        self.assertEqual(climat.HEAD.match(head).group("lo_h"), "O")

    def test_fiches_du_departement(self):
        urls = [f"https://exemple.test/FICHECLIM_{n}.data" for n in ("40001001", "33001001", "20004002")]
        cat = {"resources": [{"url": u} for u in urls]}
        self.assertEqual(climat.department_urls(cat, "40"), urls[:1])
        self.assertEqual(climat.department_urls(cat, "2A"), urls[2:])
        read = lambda u: json.dumps(cat).encode() if u == climat.CATALOGUE else b"fiche"
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(climat.fetch("40", os.path.join(d, "f"), read), 1)
            self.assertEqual(os.listdir(os.path.join(d, "f", "raw")), ["FICHECLIM_40001001.data"])
            with self.assertRaises(SystemExit):
                climat.fetch("75", os.path.join(d, "g"), read)
            self.assertFalse(os.path.exists(os.path.join(d, "g")))

    def test_carreaux_du_lidar(self):
        w = hauteurs_lidar.windows({"w": 4500, "h": 2100}, 2000)
        self.assertEqual(sum(a * b for _, _, a, b in w), 4500 * 2100)
        self.assertEqual(max(max(a, b) for _, _, a, b in w), 2000)
        self.assertEqual(len(w), 6)


if __name__ == "__main__":
    unittest.main()
