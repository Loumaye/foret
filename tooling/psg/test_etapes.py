"""Tests du lot G47 : relance des étapes de préparation d'une forêt créée dans l'appli."""
import json
import os
import tempfile
import unittest
from unittest import mock

import nouveau as nv
import saisie


class StepRetryTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        d = self.tmp.name
        self.decl = os.path.join(d, "nouveau.json")
        json.dump({"steps": {"relief": {"status": "fait", "detail": "IGN"}, "geologie": {"status": "a_completer", "detail": "absente"}}},
                  open(self.decl, "w", encoding="utf-8"))
        self.cfg = os.path.join(d, "saisie.json")
        json.dump({"nouveau": self.decl, "build": {"--relief": "x"}}, open(self.cfg, "w", encoding="utf-8"))
        self.server = type("Srv", (), {})()
        self.server.config = self.cfg

    def tearDown(self):
        self.tmp.cleanup()

    def test_steps_listed_with_status(self):
        st = {x["id"]: x["status"] for x in saisie.steps_get(self.server)["steps"]}
        self.assertEqual((st["relief"], st["geologie"], st["climat"]), ("fait", "a_completer", "a_faire"))
        self.server.config = ""
        self.assertEqual(saisie.steps_get(self.server), {"steps": []})          # forêt non créée dans l'appli

    def test_done_step_and_form_never_rerun(self):
        with mock.patch.object(nv, "run_step") as run:
            for step in ("relief", "fiche", "inconnue"):
                with self.assertRaises(saisie.InputError):
                    saisie.step_retry(self.server, {"step": step})
            run.assert_not_called()

    def test_retry_adds_new_file_to_config_and_keeps_old(self):
        with mock.patch.object(nv, "run_step", return_value={"status": "fait", "detail": "BRGM"}), \
             mock.patch.object(nv, "build_args", return_value={"--relief": "autre", "--geologie": "g.json"}), \
             mock.patch.object(saisie, "open_config", return_value="session"):
            r = saisie.step_retry(self.server, {"step": "geologie"})
        self.assertEqual(r["added"], ["--geologie"])
        cfg = json.load(open(self.cfg, encoding="utf-8"))
        self.assertEqual(cfg["build"], {"--relief": "x", "--geologie": "g.json"})     # rien d'existant remplacé
        self.assertTrue(os.path.exists(os.path.join(self.tmp.name, "saisie.1.json")))   # ancienne configuration gardée
        self.assertEqual(self.server.session, "session")

    def test_failed_retry_changes_nothing(self):
        with mock.patch.object(nv, "run_step", return_value={"status": "a_completer", "detail": "non fait : réseau"}):
            r = saisie.step_retry(self.server, {"step": "geologie"})
        self.assertEqual(r["added"], [])
        self.assertFalse(os.path.exists(os.path.join(self.tmp.name, "saisie.1.json")))

    def test_page_wired(self):
        page = open(os.path.join(os.path.dirname(__file__), "saisie.html"), encoding="utf-8").read()
        for m in ("function prepCard", "/api/nouveau/relancer", "/api/nouveau/etapes", "Données du milieu", 'HI(IC.plot, 20), "Placettes"'):
            self.assertIn(m, page)
        self.assertNotIn('soon("plot"', page)


class PrediagRefreshTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        d = self.tmp.name
        self.pd = os.path.join(d, "pd")
        os.makedirs(self.pd)
        json.dump({"sources": {}}, open(os.path.join(self.pd, "prediag.json"), "w", encoding="utf-8"))
        self.cfg = os.path.join(d, "saisie.json")
        json.dump({"documents": {"terrain": {"--prediag": os.path.join(self.pd, "prediag.json")}}}, open(self.cfg, "w", encoding="utf-8"))
        self.server = type("Srv", (), {})()
        self.server.config, self.server.data_root = self.cfg, d

    def tearDown(self):
        self.tmp.cleanup()

    def test_refused_without_propositions_or_inputs(self):
        with self.assertRaisesRegex(saisie.InputError, "propositions"):
            saisie.prediag_refresh(self.server)
        json.dump({}, open(os.path.join(self.pd, "propositions.json"), "w", encoding="utf-8"))
        with self.assertRaisesRegex(saisie.InputError, "fichiers absents"):
            saisie.prediag_refresh(self.server)
        self.assertEqual(sorted(os.listdir(self.pd)), ["prediag.json", "propositions.json"])     # rien d'écrit

    def test_no_prediag_no_button(self):
        json.dump({}, open(self.cfg, "w", encoding="utf-8"))
        with self.assertRaisesRegex(saisie.InputError, "pas de pré-diagnostic"):
            saisie.prediag_refresh(self.server)

    def test_page_wired(self):
        page = open(os.path.join(os.path.dirname(__file__), "saisie.html"), encoding="utf-8").read()
        for m in ("function prediagCard", '"/api/prediag"', "lecture IA, à relire", "Mettre à jour avec la fiche actuelle"):
            self.assertIn(m, page)


if __name__ == "__main__":
    unittest.main()
