"""Lot G112 (15/12/2026) : souhaits pas au programme, PSG ouvert dans Word, référence d'une parcelle dessinée."""
import json
import os
import tempfile
import unittest

import saisie as s


class WordLockTests(unittest.TestCase):
    def test_fichier_verrou_de_word(self) -> None:
        with tempfile.TemporaryDirectory() as d:
            p = os.path.join(d, "Fiche_essai_v1_brouillon.docx")
            open(p, "wb").close()
            self.assertFalse(s.word_lock(p))
            open(os.path.join(d, "~$che_essai_v1_brouillon.docx"), "wb").close()
            self.assertTrue(s.word_lock(p))


class CadastreRefTests(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        d = self.tmp.name
        self.rec = os.path.join(d, "reconstruction.json")
        json.dump({"cadastral": [{"section": "A", "number": "1"}, {"section": "", "number": "Tracé 1", "lieu_dit": None}]},
                  open(self.rec, "w", encoding="utf-8"))
        self.cfg = os.path.join(d, "saisie.json")
        json.dump({"build": {"--reconstruction": self.rec}}, open(self.cfg, "w", encoding="utf-8"))
        self.old = s.open_config
        s.open_config = lambda path: "rechargée"
        self.server = type("Srv", (), {"config": self.cfg, "session": None})()

    def tearDown(self) -> None:
        s.open_config = self.old
        self.tmp.cleanup()

    def test_reference_declaree_puis_refus(self) -> None:
        r = s.cadastre_ref(self.server, {"label": "Tracé 1", "section": "zb", "numero": "12", "lieu_dit": "Les Prés"})
        self.assertEqual((r["section"], r["numero"]), ("ZB", "12"))
        c = json.load(open(self.rec, encoding="utf-8"))["cadastral"][1]
        self.assertEqual((c["section"], c["declared_section"], c["declared_number"], c["lieu_dit"]), ("", "ZB", "12", "Les Prés"))
        self.assertTrue(os.path.exists(self.rec[:-5] + ".1.json"))                     # version précédente gardée
        self.assertEqual(self.server.session, "rechargée")
        for bad in ({"label": "Tracé 1", "section": "A", "numero": "12x"}, {"label": "Tracé 9", "section": "A", "numero": "1"},
                    {"label": "Tracé 1", "section": "ABC", "numero": "1"}):
            with self.assertRaises(s.InputError):
                s.cadastre_ref(self.server, bad)


class JustificationTests(unittest.TestCase):
    def test_reprise_dans_l_argumentaire(self) -> None:
        import argumentaire as ag
        import propositions as pr
        here = os.path.dirname(os.path.abspath(__file__))
        doc = json.load(open(os.path.join(here, "regles_srgs_bfc_2023.json"), encoding="utf-8"))
        rules = pr.validated(doc)
        it = {"classe": "FRE", "itineraire": "6.1", "groupe": "chênes autochtones"}
        txt0, al0, _ = ag.unit_text("U", "", 1.0, it, doc, rules, None, None, None, None, [], 0)
        txt1, al1, _ = ag.unit_text("U", "", 1.0, dict(it, justif="Texte fictif du rédacteur"), doc, rules, None, None, None, None, [], 0)
        self.assertNotIn("Justification du choix", txt0)
        self.assertIn("Justification du choix : texte fictif du rédacteur.", txt1)
        if any("matrice" in a for a in al0):
            self.assertTrue(any("justification saisie" in a for a in al1))

    def test_colonne_facultative(self) -> None:
        import psg_form as f
        self.assertEqual(f.IT_COLS[-1][2], "justif")


class PageTests(unittest.TestCase):
    def test_marqueurs(self) -> None:
        page = open(s.PAGE, encoding="utf-8").read()
        for m in ('data-view="souh"', 'id="view-souh"', "async function renderSouh", "async function wishGap", "function addWishGap",
                  "br.open_in_word", "/api/cadastre-ref", "S.drawn", 'data-view="stn"', "function renderStn",
                  "function autoSave", "function ckFix", "it.justif"):
            self.assertIn(m, page)
        src = open(os.path.join(os.path.dirname(__file__), "build_psg_docx.py"), encoding="utf-8").read()
        self.assertIn("référence déclarée par le rédacteur", src)


if __name__ == "__main__":
    unittest.main()
