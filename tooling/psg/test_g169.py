"""Tests du lot G169 : défauts trouvés en essayant « Nouveau PSG » jusqu'au bout et l'import des relevés du téléphone."""
import json
import os
import tempfile
import unittest
from unittest import mock

import enjeux
import nouveau as nv
import reception
import saisie
from test_reception import FakeSession, releve

HERE = os.path.dirname(os.path.abspath(__file__))


class ReleveRefuseAvantLeDisque(unittest.TestCase):
    def test_identifiant_qui_sort_du_dossier(self):
        with tempfile.TemporaryDirectory() as d:
            se = FakeSession(d)
            os.makedirs(os.path.join(d, "releves-terrain"))
            for rid in ("..", "../..", "2026-12-12-ABCD/..", ""):
                with self.assertRaises(ValueError):
                    reception.store_synced(se, releve(rid, ["p1"]))
            self.assertEqual(os.listdir(os.path.join(d, "releves-terrain")), [])       # rien déplacé, rien écrit
            self.assertTrue(os.path.isdir(d))

    def test_saisie_mal_formee_refusee_et_non_ecartee_en_silence(self):
        with tempfile.TemporaryDirectory() as d:
            se = FakeSession(d)
            for bad in (dict(releve("2026-12-12-abcd1", []), placettes=["x"]), dict(releve("2026-12-12-abcd1", []), flora="x")):
                with self.assertRaises(ValueError):
                    reception.store_synced(se, bad)
            self.assertFalse(os.path.exists(os.path.join(d, "releves-terrain", "2026-12-12-abcd1")))

    def test_meme_regle_que_l_import_par_fichier(self):
        self.assertEqual(reception.RELEVE_ID.pattern, saisie.RELEVE_ID.pattern)


class ServiceEnPanne(unittest.TestCase):
    def test_page_d_erreur_jamais_rangee_et_message_clair(self):
        with tempfile.TemporaryDirectory() as d:
            with mock.patch.object(enjeux, "_get", return_value=b"<!DOCTYPE html><title>Service temporairement indisponible</title>"):
                with self.assertRaises(SystemExit) as c:
                    enjeux.fetch({"71225-0A-0615": [[[[0, 0], [1, 0], [1, 1], [0, 0]]]]}, d)
            self.assertIn("relancez cette étape plus tard", str(c.exception))
            self.assertNotIn("JSONDecodeError", str(c.exception))
            self.assertEqual(os.listdir(d), [])

    def test_reponse_normale_rangee(self):
        with tempfile.TemporaryDirectory() as d:
            with mock.patch.object(enjeux, "_get", return_value=b'{"features": []}'):
                log = enjeux.fetch({"71225-0A-0615": [[[[0, 0], [1, 0], [1, 1], [0, 0]]]]}, d)
            self.assertEqual(log["requests"], len(enjeux.NATURE) + len(enjeux.GPU) + 2)


class RegionForestiere(unittest.TestCase):
    def test_nouveau_psg_lance_toutes_les_etapes(self):
        page = open(os.path.join(HERE, "saisie.html"), encoding="utf-8").read()
        block = page[page.index("const NW_STEPS"):page.index("const haFr")]
        self.assertEqual([k for k, _ in nv.STEPS], [k for k, _ in nv.STEPS if f'["{k}",' in block])
        pos = [block.index(f'["{k}",') for k, _ in nv.STEPS]
        self.assertEqual(pos, sorted(pos))                                        # même ordre : la fiche en dernier

    def test_region_a_completer_entre_quand_meme_dans_le_psg(self):
        with tempfile.TemporaryDirectory() as d:
            decl, cfg = os.path.join(d, "nouveau.json"), os.path.join(d, "saisie.json")
            json.dump({"steps": {}}, open(decl, "w", encoding="utf-8"))
            json.dump({"nouveau": decl, "build": {"--relief": "x"}}, open(cfg, "w", encoding="utf-8"))
            server = type("Srv", (), {})()
            server.config = cfg
            with mock.patch.object(nv, "run_step", return_value={"status": "a_completer", "detail": "région IFN à lire"}), \
                 mock.patch.object(nv, "build_args", return_value={"--region": "r.json", "--geologie": "g.json"}), \
                 mock.patch.object(saisie, "open_config", return_value="session"):
                r = saisie.step_retry(server, {"step": "region"})
            self.assertEqual(r["added"], ["--region"])
            self.assertEqual(json.load(open(cfg, encoding="utf-8"))["build"], {"--relief": "x", "--region": "r.json"})


if __name__ == "__main__":
    unittest.main()
