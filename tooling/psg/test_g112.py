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


class EquipementTests(unittest.TestCase):
    def test_controle(self) -> None:
        ok = s.check_equipments([{"type": "Piste", "geom": "line", "l93": [[800000, 6600000], [800030, 6600040]], "note": " empierrée "},
                                 {"type": "Place de dépôt", "geom": "point", "l93": [[800010, 6600010]]}])
        self.assertEqual(ok[0]["note"], "empierrée")
        for bad in ([{"type": "Piste", "geom": "point", "l93": [[800000, 6600000]]}],               # type d'une autre forme
                    [{"type": "Piste", "geom": "line", "l93": [[800000, 6600000]]}],               # un seul point
                    [{"type": "Mare", "geom": "point", "l93": [[2.3, 48.8]]}],                     # degrés, pas Lambert-93
                    [{"type": "Mare", "geom": "point", "l93": [[800000, 6600000]], "note": "x" * 121}]):
            with self.assertRaises(s.InputError):
                s.check_equipments(bad)

    def test_annexe_3(self) -> None:
        import build_psg_docx as b
        class D:
            def __init__(self): self.out = []
            def p(self, t, **k): self.out.append(t)
            def table(self, head, rows, widths, **k): self.out.append(rows)
        d = D()
        b.equipment_table(d, [{"type": "Piste", "geom": "line", "l93": [[0, 0], [30, 40], [30, 140]], "note": "", "unit": "1-T1"},
                              {"type": "Mare", "geom": "point", "l93": [[800000.4, 6600000]], "note": "fictive"}])
        self.assertIn("ne sont pas reportés sur les plans", d.out[0])
        self.assertEqual(d.out[1][0], ["1. Piste", "", "1-T1", "tracé d'environ 150 m"])
        self.assertTrue(d.out[1][1][3].startswith("point X 800"))
        d2 = D(); b.equipment_table(d2, []); self.assertEqual(d2.out, [])
        d3 = D(); b.equipment_table(d3, [{"type": "Mare", "geom": "point", "l93": [[800000, 6600000]]}], True)
        self.assertIn("numérotés comme sur le plan", d3.out[0])

    def test_plan(self) -> None:
        import build_psg_docx as b
        items = [{"type": "Piste", "geom": "line", "l93": [[800010, 6600010], [800090, 6600050]], "note": ""}]
        units = {"features": [{"properties": {"unite": "U1"}, "geometry": {"type": "Polygon",
                 "coordinates": [[[800000, 6600000], [800100, 6600000], [800100, 6600100], [800000, 6600000]]]}}]}
        self.assertIsNone(b.equipment_plan(items, None))
        self.assertIsNone(b.equipment_plan(items, {"features": [{"properties": {"unite": "U1"}, "geometry": {"type": "Polygon",
                          "coordinates": [[[2.3, 48.8], [2.4, 48.8], [2.4, 48.9], [2.3, 48.8]]]}}]}))      # degrés : refusé
        try:
            import pymupdf  # noqa: F401
        except ImportError:
            self.skipTest("pymupdf absent")
        png = b.equipment_plan(items, units)
        self.assertTrue(png.startswith(b"\x89PNG"))


class EconomieTests(unittest.TestCase):
    def test_saisie_seulement(self) -> None:
        with tempfile.TemporaryDirectory() as d:
            se = type("Se", (), {"form": os.path.join(d, "fiche_v1.xlsx"), "placettes_synthesis": lambda self: {}})()
            srv = type("Srv", (), {"session": se})()
            r = s.eco_save(srv, {"cuts": {"1-T1|2030|coupe": {"volume": "12,5", "price": ""}, "x|1|y": {"volume": "", "price": ""}},
                                 "works": {"Dégagement": "1 000", "Vide": ""}})
            self.assertEqual(r["cuts"], {"1-T1|2030|coupe": {"volume": "12.5", "price": ""}})
            self.assertEqual(r["works"], {"Dégagement": "1000"})
            g = s.eco_get(srv)
            self.assertEqual(g["works"], {"Dégagement": "1000"})
            for bad in ({"works": {"A": "abc"}}, {"works": {"A": "-3"}}, {"cuts": {"k": {"volume": "1e9"}}}, {"cuts": []}):
                with self.assertRaises(s.InputError):
                    s.eco_save(srv, bad)


class PageTests(unittest.TestCase):
    def test_marqueurs(self) -> None:
        page = open(s.PAGE, encoding="utf-8").read()
        for m in ('data-view="souh"', 'id="view-souh"', "async function renderSouh", "async function wishGap", "function addWishGap",
                  "br.open_in_word", "/api/cadastre-ref", "S.drawn", 'data-view="stn"', "function renderStn",
                  "function autoSave", "function ckFix", "it.justif", "function progCards", "function eqPanel", "/api/equipements", "async function renderEco", "ne vont pas dans le PSG", "rl-units", "Plantes notées", "Liste à cocher du guide",
                  "Choix SRGS à justifier", "function itCards", "pl-card", "function soilCards", "rb-chaps", "Une fiche par type de peuplement"):
            self.assertIn(m, page)
        src = open(os.path.join(os.path.dirname(__file__), "build_psg_docx.py"), encoding="utf-8").read()
        self.assertIn("référence déclarée par le rédacteur", src)


if __name__ == "__main__":
    unittest.main()
