"""Lot G50 : correcteur Grammalecte hors ligne (tests sautés si Grammalecte n'est pas installé sur le PC)."""
from __future__ import annotations

import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import correcteur as c  # noqa: E402
import saisie as s  # noqa: E402

HAVE = c.status()["available"]


class ApplyTests(unittest.TestCase):
    def test_apply_checks_the_text_did_not_move(self):
        t = "Les arbre sont grand."
        self.assertEqual(c.apply(t, [{"start": 4, "end": 9, "word": "arbre", "replace": "arbres"},
                                     {"start": 15, "end": 20, "word": "grand", "replace": "grands"}]), "Les arbres sont grands.")
        with self.assertRaises(ValueError):
            c.apply(t, [{"start": 0, "end": 3, "word": "Des", "replace": "Ces"}])

    def test_endpoint_input(self):
        for bad in (None, {"text": 3}, {"text": "x" * 20001}):
            with self.assertRaises(s.InputError):
                s.corriger(bad)


@unittest.skipUnless(HAVE, "Grammalecte absent de ce PC")
class GrammalecteTests(unittest.TestCase):
    def test_grammar_checked_spelling_and_typography_not(self):
        t = "Il faut laissé place a la parcelle 1-T1.\nLes arbre sont grand, Coupe de 60%."
        r = c.check(t)
        got = {(i["word"], i["kind"], i["checked"]) for i in r["items"]}
        self.assertIn(("laissé", "grammaire", True), got)
        self.assertIn(("arbre", "grammaire", True), got)
        self.assertFalse(any(i["word"] in ("60%", "1-T1", "T1") for i in r["items"]))     # typographie, codes : ignorés
        for i in r["items"]:
            self.assertEqual(t[i["start"]:i["end"]], i["word"])                          # positions dans le texte entier
        fixed = c.apply(t, [dict(i, replace=i["suggestions"][0]) for i in r["items"] if i["checked"]])
        self.assertIn("laisser place", fixed)
        self.assertIn("Les arbres sont grands", fixed)

    def test_paired_agreement_only_one_checked(self):
        r = c.check("La parcelle est laissée en libre évolutions.")
        self.assertEqual([(i["word"], i["checked"]) for i in r["items"]], [("libre", False), ("évolutions", True)])


class MissingTests(unittest.TestCase):
    def test_missing_install_is_said(self):
        old = (os.environ.get("PSG_GRAMMALECTE"), c._checker, c._error)
        try:
            os.environ["PSG_GRAMMALECTE"] = os.path.join(HERE, "dossier-inexistant")
            c._checker, c._error = None, ""
            r = c.check("texte")
            self.assertFalse(r["available"])
            self.assertIn("n'est pas installé", r["error"])
        finally:
            if old[0] is None:
                os.environ.pop("PSG_GRAMMALECTE", None)
            else:
                os.environ["PSG_GRAMMALECTE"] = old[0]
            c._checker, c._error = old[1], old[2]


if __name__ == "__main__":
    unittest.main()
