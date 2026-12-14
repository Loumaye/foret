"""Lot G92 : « Refaire » le brouillon : l'ancien est mis de côté, jamais effacé ; tout ou rien si un fichier est ouvert."""
import os
import tempfile
import types
import unittest
from unittest import mock

os.environ.setdefault("PSG_SANS_WORD", "1")
import saisie  # noqa: E402


def stub(folder):
    s = types.SimpleNamespace(produced=set())
    out = os.path.join(folder, "F_v3_brouillon.docx")
    s.draft_paths = lambda: (out, os.path.join(folder, "F_v3_manifest.json"))
    s.build = lambda: (open(out, "w").write("neuf"), {"already": False, "docx": os.path.basename(out)})[1]
    return s, out


class Refaire(unittest.TestCase):
    def test_ancien_garde(self):
        with tempfile.TemporaryDirectory() as d:
            s, out = stub(d)
            for n in ("F_v3_brouillon.docx", "F_v3_brouillon_notes.docx", "F_v3_manifest.json"):
                open(os.path.join(d, n), "w").write("vieux")
            r = saisie.Session.redo_draft(s)
            self.assertEqual(len(r["set_aside"]), 3)
            self.assertTrue(all("_avant-" in x for x in r["set_aside"]))
            self.assertEqual(open(out).read(), "neuf")
            self.assertEqual(len(os.listdir(d)), 4)

    def test_fichier_ouvert_rien_ne_bouge(self):
        with tempfile.TemporaryDirectory() as d:
            s, out = stub(d)
            for n in ("F_v3_brouillon.docx", "F_v3_manifest.json"):
                open(os.path.join(d, n), "w").write("vieux")
            real = os.rename
            def rename(a, b):
                if a.endswith("_manifest.json"):
                    raise PermissionError("occupé")
                return real(a, b)
            with mock.patch("os.rename", side_effect=rename):
                with self.assertRaises(saisie.InputError):
                    saisie.Session.redo_draft(s)
            self.assertEqual(sorted(os.listdir(d)), ["F_v3_brouillon.docx", "F_v3_manifest.json"])


if __name__ == "__main__":
    unittest.main()
