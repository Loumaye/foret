"""Lot G49 : rédaction des réponses (automatique, manuel, corrigé), fiche, écran et rubrique 2.1 rédigée par l'application."""
from __future__ import annotations

import json
import os
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import psg_form as f  # noqa: E402
import redaction as rd  # noqa: E402
import region_forestiere as rf  # noqa: E402
import saisie as s  # noqa: E402
import srgs_communes as sc  # noqa: E402
from test_saisie import make_forest  # noqa: E402


class WriteTests(unittest.TestCase):
    def test_negative_answers_become_sentences(self):
        self.assertEqual(rd.write("3.4-2", "aucun"), "Aucun dégât de gibier n'est constaté.")
        self.assertEqual(rd.write("1.2-1", "Sans objet."), "La forêt n'a ni gérant, ni mandataire, ni représentant.")
        self.assertEqual(rd.write("ZZ-9", "aucun"), "Aucun.")                     # question inconnue : mise en forme seule

    def test_short_answer_gets_a_lead_and_typography(self):
        self.assertEqual(rd.write("3.4-1", "chevreuil 3 bracelets ,sanglier 2"), "Plan de chasse : chevreuil 3 bracelets, sanglier 2.")
        self.assertEqual(rd.write("COUV-1", "2,34ha"), "Surface pour agrément : 2,34 ha.")
        self.assertEqual(rd.write("4.2-1", "bois d oeuvre. ensuite la chasse;biodiversité"),
                         "Objectifs de gestion : bois d'œuvre. Ensuite la chasse ; biodiversité.")

    def test_lists_and_paragraphs(self):
        self.assertEqual(rd.write("3.1-3", "- chemin rural au nord\n- piste interne de 400 m"),
                         "Accès et desserte :\n– Chemin rural au nord.\n– Piste interne de 400 m.")
        long = ("Le chêne se vend bien en bois d'oeuvre auprès des scieries locales, le charme part en bois de chauffage "
                "et la demande reste forte depuis plusieurs années.\n\nles grumes sortent par la piste du nord")
        self.assertEqual(rd.write("3.1-1", long).split("\n\n"),
                         ["Le chêne se vend bien en bois d'œuvre auprès des scieries locales, le charme part en bois de chauffage "
                          "et la demande reste forte depuis plusieurs années.", "Les grumes sortent par la piste du nord."])

    def test_nothing_added_nothing_removed(self):
        """Les mots de la réponse restent tous, dans l'ordre (seule l'introduction de la question est ajoutée)."""
        import re
        for key, ans in [("2.3-1", "sols bruns acides sur granite, profonds de 60 à 80 cm"), ("3.2-1", "Pas de fréquentation"),
                         ("5.1-2", "Futaie irrégulière : rotation 8 ans, prélèvement 20 %")]:
            words = lambda t: [w.lower() for w in re.findall(r"[\wœ%]+", t)]  # noqa: E731
            out = words(rd.write(key, ans))
            self.assertEqual(out[-len(words(ans)):], words(ans), key)

    def test_final_text_by_mode(self):
        self.assertEqual(rd.final_text("3.4-2", " aucun ", "manuel"), "aucun")
        self.assertEqual(rd.final_text("3.4-2", "aucun", "corrigé", "Aucun dégât observé en 2026."), "Aucun dégât observé en 2026.")
        self.assertEqual(rd.final_text("3.4-2", "aucun", "corrigé", " "), "Aucun dégât de gibier n'est constaté.")
        self.assertEqual(rd.final_text("3.4-2", "", ""), "")


class FormTests(unittest.TestCase):
    def test_mode_columns_round_trip_and_old_forms(self):
        with tempfile.TemporaryDirectory() as d:
            p = os.path.join(d, "f.xlsx")
            f.write_form(p, [("3.4-2", "3.4", "dégâts", "aucun", "corrigé", "Pas de dégât.\nVu en 2026."),
                             ("3.4-1", "3.4", "plan", "non", "manuel", ""), ("3.4-3", "3.4", "mesures", "x", "", "")], "t")
            self.assertEqual(f.read_redaction(p), {"3.4-2": {"mode": "corrigé", "text": "Pas de dégât.\nVu en 2026."},
                                                   "3.4-1": {"mode": "manuel", "text": ""}})
            self.assertEqual(f.read_answers(p), {"3.4-2": "aucun", "3.4-1": "non", "3.4-3": "x"})
            f.write_form(p, [("3.4-2", "3.4", "dégâts", "aucun")], "t")              # ancienne forme des lignes
            self.assertEqual(f.read_redaction(p), {})


class SessionTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.d = self.tmp.name
        self.form, self.mp, self.build = make_forest(self.d)
        self.se = s.Session(self.form, self.mp, self.build, {"terrain": {}}, self.form)

    def tearDown(self):
        self.tmp.cleanup()

    def test_save_modes_in_new_form_version(self):
        k = next(iter(self.se.man["questions"]))
        body = {"itineraries": self.se.itins, "cuts": self.se.cuts, "works": self.se.works,
                "answers": dict(self.se.answers, **{k: "aucun"}),
                "redaction": {k: {"mode": "corrigé", "text": "Texte relu.\r\nDeuxième ligne."}}}
        ex = self.se.parse_extra(body)
        self.assertEqual(ex["redaction"], {k: {"mode": "corrigé", "text": "Texte relu.\nDeuxième ligne."}})
        r = self.se.save(*self.se.parse(body), **ex)
        new = os.path.join(self.d, r["form"])
        self.assertEqual(f.read_redaction(new), {k: {"mode": "corrigé", "text": "Texte relu.\nDeuxième ligne."}})
        self.assertEqual(self.se.state()["redaction"], f.read_redaction(new))
        body["redaction"] = {k: {"mode": "automatique", "text": "ignoré"}}       # retour au mode automatique : rien n'est gardé
        self.assertEqual(self.se.parse_extra(body)["redaction"], {})
        for bad in ({"redaction": {"ZZ-1": {"mode": "manuel"}}}, {"redaction": {k: {"mode": "magique"}}},
                    {"redaction": {k: "manuel"}}, {"redaction": {k: {"mode": "corrigé", "text": "  "}}}, {"redaction": []}):
            with self.assertRaises(s.InputError):
                self.se.parse_extra(bad)

    def test_rediger_endpoint(self):
        self.assertEqual(s.rediger({"answers": {"3.4-2": "aucun"}}), {"texts": {"3.4-2": "Aucun dégât de gibier n'est constaté."}})
        for bad in (None, {"answers": ["x"]}, {"answers": {"3.4-2": 1}}):
            with self.assertRaises(s.InputError):
                s.rediger(bad)


ANNEX_PAGE = """                                                         Vosges                               Massif central                   Massif central

Liste des communes par Grandes régions écologiques  Dpt              Commune             Dpt            Commune           Dpt            Commune

                                                     70                  BELONCHAMP       71                 AUTUN        71            CHATEL-MORON
                                                     70                                   71                               71
                                                     70        BETONCOURT-ST-PANCRAS      71       ST-LEGER-DU-BOIS         SAINTE-HELENE
"""


class RegionTests(unittest.TestCase):
    def test_annex_page_parsing(self):
        got = sc.parse_page(ANNEX_PAGE)
        self.assertIn(("Vosges", "70", "BETONCOURT-ST-PANCRAS"), got)
        self.assertIn(("Massif central", "71", "CHATEL-MORON"), got)
        self.assertIn(("Massif central", "71", "SAINTE-HELENE"), got)        # nom sans département : celui de la colonne
        table = {"communes": {"71": {"CHATEL-MORON": ["Massif central"], "SAINTE-HELENE": ["Massif central"],
                                     "ST-LEGER-DU-BOIS": ["Massif central"]}}}
        self.assertEqual(sc.lookup(table, "71", "Châtel-Moron"), ["Massif central"])
        self.assertEqual(sc.lookup(table, "71", "Sainte-Hélène"), ["Massif central"])
        self.assertEqual(sc.lookup(table, "71", "Saint-Léger-du-Bois"), ["Massif central"])
        self.assertEqual(sc.lookup(table, "71", "Granges"), [])

    def test_shipped_table(self):
        t = json.load(open(rf.TABLE, encoding="utf-8"))
        self.assertEqual(sc.lookup(t, "71", "Granges"), ["Domaine semi-continental"])
        self.assertEqual(sc.lookup(t, "71", "Châtel-Moron"), ["Massif central"])
        self.assertGreater(sum(len(v) for v in t["communes"].values()), 3500)

    def test_text_with_and_without_localisation(self):
        table = {"file": "a11.pdf", "sha256": "0" * 64, "communes": {"71": {"GRANGES": ["Domaine semi-continental"]}}}
        recon = {"property": {"department_code": "71"}, "cadastral": [{"commune_name": "Granges"}]}
        r = rf.write(recon, None, table)
        self.assertIn("relève de la grande région écologique (GRECO) « Domaine semi-continental »", r["paragraphs"][0])
        self.assertTrue(any("sylvoécorégion (SER)" in x for x in r["todo"]))
        self.assertTrue(any("région forestière nationale" in x for x in r["todo"]))
        r = rf.write(recon, {"ser": "c51", "ser_method": "lecture", "date": "2026-12-12"}, table)
        self.assertIn("sylvoécorégion C51 « Saône, Bresse et Dombes »", r["paragraphs"][1])
        self.assertIn("Le fossé bressan", r["paragraphs"][2])
        self.assertTrue(any("lecture IA" in x for x in r["sources"]))
        r = rf.write(recon, {"ser": "G23"}, table)                              # SER d'une autre grande région : signalé
        self.assertTrue(any("cohérence" in x for x in r["todo"]))
        r = rf.write({"property": {"department_code": "71"}, "cadastral": [{"commune_name": "Inconnue"}]}, None, table)
        self.assertTrue(any("Inconnue introuvable" in x for x in r["todo"]))
        self.assertEqual(len(r["paragraphs"]), 1)

    def test_docx_prints_region(self):
        import build_psg_docx as g
        from test_build_psg_docx import paragraphs, write_fixture
        with tempfile.TemporaryDirectory() as d:
            rp, db = write_fixture(d)
            region = {"paragraphs": ["La forêt est située sur la commune d'Alpha."], "sources": ["SRGS, annexe 11"], "todo": []}
            doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, "fiche", region=region)
            out = os.path.join(d, "p.docx")
            g.write_docx(doc, out)
            text = [t for _, t in paragraphs(out)]
            self.assertIn("La forêt est située sur la commune d'Alpha.", text)
            i = text.index("La forêt est située sur la commune d'Alpha.")
            self.assertNotIn("– sylvoécorégion et région forestière (source officielle)", text)
            self.assertIn("Aucun guide de stations n'est retenu : l'application n'en a pas de chargé pour cette forêt.",
                          text[i:i + 6])                              # lot G56 : proposition au lieu de la question


if __name__ == "__main__":
    unittest.main()
