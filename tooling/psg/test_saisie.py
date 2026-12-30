"""Tests des écrans de saisie (lots G9a, G16, G17 et G18). Usage : cd tooling/psg && python -m unittest test_saisie"""
from __future__ import annotations

import hashlib
import http.client
import json
import os
import re
os.environ.setdefault("PSG_SANS_WORD", "1")    # lot G86 : les tests ne lancent pas Word
import sys
import tempfile
import threading
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_psg_docx as g  # noqa: E402
import psg_form as f  # noqa: E402
import saisie as s  # noqa: E402
import test_build_psg_docx as t  # noqa: E402
import test_flore_ref as tf  # noqa: E402

RULES = os.path.join(HERE, "regles_srgs_bfc_2023.json")


def sha(p: str) -> str:
    return hashlib.sha256(open(p, "rb").read()).hexdigest()


def make_forest(d: str, name: str = "fiche.xlsx") -> tuple[str, str, dict]:
    """Forêt d'essai : reconstruction, inventaire, manifeste et fiche (une réponse, une station, une coupe, une ligne de travaux)."""
    rp, db = t.write_fixture(d)
    _, man, _ = t.run_build(d, rp, db)
    mp = os.path.join(d, "manifest.json")
    json.dump(man, open(mp, "w", encoding="utf-8"), ensure_ascii=False)
    titles = {i: x for i, _, x in g.RUBRICS}
    titles["COUV"] = "Page de couverture"
    rows = [(k, titles.get(q["rubric"], q["rubric"]), q["question"], "rédacteur d'essai" if k == "COUV-2" else "")
            for k, q in man["questions"].items()]
    form = os.path.join(d, name)
    f.write_form(form, rows, "PSG — essai — fiche de saisie",
                 programme=[{"year": "2032", "unit": "1-T1", "cut": "Coupe d'éclaircie", "cut_ha": "2", "rate": "20 %"},
                            {"year": "2033", "unit": "1", "work": "Dépressage", "work_ha": "1,5"}],
                 stations=[{"unit": "1-T1", "stand": "Futaie", "area": "2,00", "station": "1", "objective": "production ligneuse", "obs": "relevé"},
                           {"unit": "1-T2", "stand": "Taillis", "area": "1,50", "station": "", "objective": "", "obs": ""}],
                 itineraries=[{"unit": "1-T1", "stand": "Futaie", "area": "2,00", "classe": "FRE", "itineraire": "1.1",
                               "groupe": "chênes autochtones", "derniere_coupe": "2020"},
                              {"unit": "1-T2", "stand": "Taillis", "area": "1,50"}])
    return form, mp, {"--reconstruction": rp, "--inventory": db, "--regles-srgs": RULES}


class Versions(unittest.TestCase):
    def test_latest_and_next(self):
        with tempfile.TemporaryDirectory() as d:
            for n in ("F_v2.xlsx", "F_v10.xlsx", "Autre_v40.xlsx", "F.xlsx"):
                open(os.path.join(d, n), "wb").close()
            self.assertEqual(os.path.basename(s.latest_version(os.path.join(d, "F_v2.xlsx"))), "F_v10.xlsx")
            self.assertEqual(os.path.basename(s.latest_version(os.path.join(d, "F.xlsx"))), "F_v10.xlsx")
            self.assertEqual(os.path.basename(s.latest_version(os.path.join(d, "G.xlsx"))), "G.xlsx")
            self.assertEqual(os.path.basename(s.next_version(os.path.join(d, "F_v10.xlsx"))), "F_v11.xlsx")
            self.assertEqual(os.path.basename(s.next_version(os.path.join(d, "F.xlsx"))), "F_v3.xlsx")   # F_v2 déjà pris


class SessionTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.d = self.tmp.name
        self.form, self.mp, self.build = make_forest(self.d)
        self.se = s.Session(self.form, self.mp, self.build)

    def tearDown(self):
        self.tmp.cleanup()

    def test_state(self):
        st = self.se.state()
        self.assertEqual([u["code"] for u in st["units"]], ["1-T1", "1-T2"])
        self.assertIsNone(st["carte"])                       # pas de contours dans la configuration : pas de carte
        self.assertEqual(st["itineraries"]["1-T1"]["itineraire"], "1.1")
        self.assertEqual(st["itineraries"]["1-T2"]["itineraire"], "")
        self.assertEqual(len(st["cuts"]), 1)
        self.assertEqual(st["works"][0]["work"], "Dépressage")
        self.assertIn("1.1", st["lists"]["itineraire"])
        self.assertEqual(st["inv"]["radius"], 17.84)                 # protocole de placette pour le téléphone (lot G29)
        self.assertNotIn("........", st["inv"]["species"])
        self.assertEqual(st["inv"]["classes"][:3], ["5", "10", "15"])
        self.assertTrue(st["can_build"])
        self.assertTrue(st["checks"]["proposals"])
        self.assertTrue(all(p["unit"] == "1-T1" for p in st["checks"]["proposals"]))

    def test_checks_follow_edits(self):
        it, cuts, works, _, _ = self.se.parse({"itineraries": self.se.itins, "cuts": self.se.cuts + [
            {"year": "2060", "unit": "1-T1", "cut": "Coupe d'éclaircie", "cut_ha": "1"},
            {"year": "", "unit": "", "cut": "", "cut_ha": ""}], "works": self.se.works})
        c = self.se.check(it, cuts, works)
        self.assertEqual([x["row"] for x in c["invalid"]], ["Coupes 2"])           # la ligne vide est ignorée
        self.assertIn("hors de la période", c["invalid"][0]["text"])
        it["1-T1"]["itineraire"] = ""
        c2 = self.se.check(it, cuts, works)
        self.assertFalse(c2["proposals"])
        with self.assertRaises(s.InputError):
            self.se.parse({"itineraries": {"9-T9": {}}, "cuts": [], "works": []})
        with self.assertRaises(s.InputError):
            self.se.parse({"itineraries": {}, "cuts": [{"year": ["x"]}], "works": []})

    def test_same_counts_as_draft(self):
        c = self.se.check(self.se.itins, self.se.cuts, self.se.works)
        out, man = os.path.join(self.d, "b.docx"), os.path.join(self.d, "b.json")
        rc = g.main(["--reconstruction", self.build["--reconstruction"], "--inventory", self.build["--inventory"],
                     "--regles-srgs", RULES, "--answers", self.form, "--out", out, "--manifest", man])
        self.assertEqual(rc, 0)
        p = json.load(open(man, encoding="utf-8"))["propositions"]
        self.assertEqual(len(c["proposals"]), p["proposals"])
        self.assertEqual(len(c["non_evaluable"]), p["non_evaluable"] + p["works"]["non_evaluable"])
        self.assertEqual(len(c["alerts"]), p["alerts"] + p["coverage"]["alerts"] + p["works"]["alerts"])
        self.assertEqual(len(c["coverage"]), p["coverage"]["units"])

    def test_save_new_version(self):
        before = sha(self.form)
        it, cuts, works, _, _ = self.se.parse({"itineraries": self.se.itins, "cuts": self.se.cuts + [
            {"year": "2040", "unit": "1-T1", "cut": "Coupe d'éclaircie", "cut_ha": "2", "rate": "20 %", "obs": "ajoutée à l'écran"}],
            "works": self.se.works})
        it["1-T2"].update(classe="TAS/TAF", itineraire="5.1", derniere_coupe="2015 au plus tard")
        r = self.se.save(it, cuts, works)
        self.assertEqual(r["form"], "fiche_v2.xlsx")
        self.assertEqual(sha(self.form), before)                                  # l'ancienne version reste intacte
        new = os.path.join(self.d, "fiche_v2.xlsx")
        self.assertEqual(self.se.form, new)
        self.assertEqual(f.read_answers(new)["COUV-2"], "rédacteur d'essai")
        self.assertEqual(f.read_stations(new)["1-T1"]["station"], "1")
        self.assertEqual(f.read_itineraries(new)["1-T2"]["itineraire"], "5.1")
        prog = f.read_programme(new)
        self.assertEqual([x["year"] for x in prog if x.get("cut")], ["2032", "2040"])
        self.assertEqual(prog[-1]["work"], "Dépressage")
        self.assertEqual(sorted(os.listdir(self.d)).count("fiche_v2.xlsx"), 1)
        self.assertFalse([n for n in os.listdir(self.d) if n.startswith("tmp")])  # pas de fichier temporaire laissé
        r2 = self.se.save(*self.se.parse({"itineraries": self.se.itins, "cuts": self.se.cuts, "works": self.se.works}))
        self.assertEqual(r2["form"], "fiche_v3.xlsx")
        self.assertEqual(s.Session(self.form, self.mp, self.build).form, os.path.join(self.d, "fiche_v3.xlsx"))  # dernière version ouverte

    def test_save_refuse_une_page_plus_ancienne(self):
        """Lot G99 : une page ouverte sur une version antérieure de la fiche ne peut plus l'écraser."""
        first = os.path.basename(self.se.form)
        self.se.check_base({"base": first})                                       # même version : accepté
        self.se.check_base({})                                                    # sans version : comme avant
        self.se.save(*self.se.parse({"itineraries": self.se.itins, "cuts": self.se.cuts, "works": self.se.works}))
        with self.assertRaises(s.InputError) as e:
            self.se.check_base({"base": first})
        self.assertIn("Rechargez la page", str(e.exception))

    def test_save_refuses_rows_the_form_would_drop(self):
        bad = self.se.cuts + [{"year": "2041", "unit": "1-T1"}]
        with self.assertRaises(s.InputError) as e:
            self.se.save(*self.se.parse({"itineraries": self.se.itins, "cuts": bad, "works": self.se.works}))
        self.assertIn("Coupes 2", str(e.exception))
        self.assertFalse(os.path.exists(os.path.join(self.d, "fiche_v2.xlsx")))

    def test_field_observations(self):
        """Lot G12 : onglets Flore et Sol ; lignes illisibles signalées ; la feuille « Vérification guide » est recopiée."""
        gd = dict(t.GUIDE, releve_sha256="c" * 64)
        rows = f.guide_check_rows(gd)
        rows[0]["ok"] = "oui"
        q = json.load(open(self.mp, encoding="utf-8"))["questions"]
        f.write_form(self.form, [(k, "r", v["question"], "rédacteur d'essai" if k == "COUV-2" else "") for k, v in q.items()],
                     "PSG — essai — fiche de saisie",
                     flora=[{"unit": "1-T1", "date": "2026-12-12", "species": "genêt", "layer": "arbustive"}],
                     guide_check={"guide": "g", "file": "g.json", "sha256": "c" * 64, "rows": rows})
        se = s.Session(self.form, self.mp, self.build)
        st = se.state()
        self.assertEqual([r["species"] for r in st["flora"]], ["genêt"])
        self.assertEqual(st["soil"], [])
        self.assertIn("dominante", st["lists"]["abundance"])
        self.assertEqual([x for _, x in st["cols"]["soil"]][:4], ["unit", "date", "observer", "sounding"])
        self.assertTrue(st["guide_check"])
        body = {"itineraries": se.itins, "cuts": se.cuts, "works": se.works,
                "flora": se.flora + [{"unit": "1-T2", "date": "12/12/2026", "species": "callune"}, {"unit": "", "species": ""}],
                "soil": [{"unit": "1-T1", "date": "2026-12-12", "sounding": "1", "depth": "beaucoup"},
                         {"unit": "1-T2 ou 1-T1", "date": "2026-12-12", "sounding": "1", "depth": "40", "rust_cm": "25"}]}
        it, cuts, works, fl, so = se.parse(body)
        c = se.check(it, cuts, works, fl, so)
        self.assertEqual([x["row"] for x in c["invalid"]], ["Flore 2", "Sol 1"])   # la ligne vide est ignorée
        self.assertIn("illisible", c["invalid"][0]["text"])
        self.assertIn("depth « beaucoup »", c["invalid"][1]["text"])
        with self.assertRaises(s.InputError):
            se.parse(dict(body, flora=[["pas", "un", "dict"]]))
        fl[1]["date"] = "2026-12-12"
        so[0]["depth"] = "50"
        r = se.save(it, cuts, works, fl, so)
        self.assertEqual((r["flora"], r["soil"]), (2, 2))
        new = os.path.join(self.d, "fiche_v2.xlsx")
        self.assertEqual([x["species"] for x in f.read_flora(new)], ["genêt", "callune"])
        self.assertEqual(f.read_soil(new)[1]["rust_cm"], "25")
        self.assertEqual(f.read_soil(new)[1]["unit"], "1-T2 ou 1-T1")       # unité incertaine acceptée, gardée telle qu'écrite
        gc = f.read_guide_check(new)
        self.assertEqual((gc["sha256"], gc["rows"]["1"]["ok"]), ("c" * 64, "oui"))
        # une requête sans observations (ancienne page) garde celles de la fiche
        r = se.save(*se.parse({"itineraries": se.itins, "cuts": se.cuts, "works": se.works}))
        self.assertEqual((r["flora"], r["soil"]), (2, 2))

    def test_build_once(self):
        r = self.se.build()
        self.assertFalse(r["already"])
        self.assertTrue(r["check_ok"], r["check"])
        self.assertTrue(os.path.exists(os.path.join(self.d, "fiche_brouillon.docx")))
        h1 = sha(os.path.join(self.d, "fiche_brouillon.docx"))
        r2 = self.se.build()
        self.assertTrue(r2["already"])
        self.assertEqual(sha(os.path.join(self.d, "fiche_brouillon.docx")), h1)


class WorkstationTests(unittest.TestCase):
    """Lot G16 : tableau de bord, rubriques, stations, documents."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.d = self.tmp.name
        self.form, self.mp, self.build = make_forest(self.d)
        gp = os.path.join(self.d, "guide.json")
        json.dump(t.GUIDE, open(gp, "w", encoding="utf-8"), ensure_ascii=False)
        self.build["--station-guide"] = gp
        self.se = s.Session(self.form, self.mp, self.build, {"terrain": {}}, self.form)

    def tearDown(self):
        self.tmp.cleanup()

    def test_guide_check_screen(self):
        """Lot G22 : vérification du relevé du guide depuis la rubrique 5.5 ; seules les unités attribuées comptent."""
        import hashlib
        sha = hashlib.sha256(open(self.build["--station-guide"], "rb").read()).hexdigest()
        q = json.load(open(self.mp, encoding="utf-8"))["questions"]
        f.write_form(self.form, [(k, "r", v["question"], "") for k, v in q.items()], "PSG — essai — fiche de saisie",
                     stations=[{"unit": "1-T1", "station": "1"}],
                     guide_check={"guide": "g", "file": "g.json", "sha256": sha,
                                  "rows": f.guide_check_rows(dict(t.GUIDE, releve_sha256=sha))})
        se = s.Session(self.form, self.mp, self.build, {"terrain": {}}, self.form)
        st = se.state()
        self.assertTrue(st["gcheck"]["same"])                                  # même empreinte que le brouillon
        self.assertEqual([r["unit"] for r in st["gcheck"]["rows"]], ["1", "2"])
        self.assertEqual(se.guide_status(), (False, ["unité stationnelle 1 : non cochée"], ["1"]))
        base = {"itineraries": se.itins, "cuts": se.cuts, "works": se.works}
        for bad in ({"9": {"ok": "oui"}}, {"1": {"ok": "peut-être"}}, {"1": "oui"}, ["1"]):
            with self.assertRaises(s.InputError):
                se.parse_extra(dict(base, gcheck=bad))
        r = se.save(*se.parse(base), **se.parse_extra(dict(base, gcheck={"1": {"ok": "OUI", "fix": " "}})))
        self.assertEqual(r["gcheck"], 1)
        new = os.path.join(self.d, r["form"])
        gc = f.read_guide_check(new)
        self.assertEqual((gc["sha256"], gc["rows"]["1"], gc["rows"]["2"]["ok"]), (sha, {"ok": "oui", "fix": "", "row": gc["rows"]["1"]["row"]}, ""))
        se2 = s.Session(new, self.mp, self.build, {"terrain": {}}, self.form)
        self.assertEqual(se2.guide_status(), (True, [], ["1"]))                # unité 2 non attribuée : pas à vérifier
        v = next(x for x in se2.validations({}) if x["label"] == "Relevé du guide des stations")
        self.assertEqual((v["done"], v["detail"]), (True, "vérifié pour les unités stationnelles attribuées (1)"))
        # une correction écrite garde l'unité « à corriger » ; une requête sans « gcheck » garde la feuille telle quelle
        r = se2.save(*se2.parse(base), **se2.parse_extra(dict(base, gcheck={"1": {"ok": "non", "fix": "hêtre absent"}})))
        se3 = s.Session(os.path.join(self.d, r["form"]), self.mp, self.build, {"terrain": {}}, self.form)
        self.assertEqual(se3.guide_status()[1], ["unité stationnelle 1 : « non », correction demandée : hêtre absent"])
        r = se3.save(*se3.parse(base))
        self.assertEqual(f.read_guide_check(os.path.join(self.d, r["form"]))["rows"]["1"]["fix"], "hêtre absent")

    def test_dashboard(self):
        man = json.load(open(self.mp, encoding="utf-8"))
        b = self.se.dashboard()
        self.assertEqual(b["draft"], {"name": "manifest.json", "form": "fiche.xlsx", "current": True})
        self.assertEqual(b["counts"], man["counts"])
        self.assertEqual(b["total"], len(g.LEAVES))
        self.assertEqual(sum(c["total"] for c in b["chapters"]), len(g.LEAVES))
        self.assertEqual([c["id"] for c in b["chapters"]], ["I", "II", "III", "IV", "V", "ANX"])
        by = {r["id"]: r for r in b["rubrics"]}
        self.assertEqual(by["SIG"]["chapter"], "I")
        self.assertEqual({r["id"]: r["status"] for r in b["rubrics"]}, man["rubrics"])
        sig = by["SIG"]
        self.assertEqual(sig["who"], "vous")
        self.assertTrue(any(m["key"] == "SIG-1" and m["personal"] for m in sig["missing"]))
        self.assertEqual(by["5.5"]["who"], "terrain")
        self.assertTrue(any("station à choisir pour 1 unité(s) sur 2" in x for x in by["5.5"]["todo"]))
        self.assertTrue(all(r["who"] == "" for r in b["rubrics"] if r["status"] == "rempli"))
        self.assertEqual(b["programme"]["cuts"], 1)
        self.assertEqual(b["programme"]["by_year"], {"2032": 1})
        self.assertEqual(b["programme"]["cut_ha_fr"], "2,00")
        self.assertEqual([v["label"] for v in b["validations"]], ["Règles du SRGS", "Relevé du guide des stations"])
        self.assertFalse(b["validations"][1]["done"])
        self.assertEqual(set(b["coherence"]), {"items", "alerts", "to_review", "note"})   # lot G23
        self.assertEqual(b["coherence"]["alerts"] + b["coherence"]["to_review"], len(b["coherence"]["items"]))
        # sans « manifest_form » : fiche source inconnue, état signalé comme non à jour
        b2 = s.Session(self.form, self.mp, self.build).dashboard()
        self.assertEqual(b2["draft"], {"name": "manifest.json", "form": "", "current": False})
        # une réponse saisie fait passer la rubrique de « vous » à « brouillon à refaire »
        self.se.answers = dict(self.se.answers, **{k: "réponse d'essai" for k in man["questions"] if man["questions"][k]["rubric"] == "SIG"})
        self.assertFalse([m for m in {r["id"]: r for r in self.se.dashboard()["rubrics"]}["SIG"]["missing"]])

    def test_rubriques_and_state(self):
        st = self.se.state()
        ids = [r["id"] for r in st["rubriques"]]
        self.assertEqual(ids[0], "COUV")
        self.assertEqual(ids[1:], [r[0] for r in g.LEAVES])
        q = {x["key"]: x for r in st["rubriques"] for x in r["questions"]}
        self.assertEqual(set(q), set(json.load(open(self.mp, encoding="utf-8"))["questions"]))
        self.assertTrue(q["SIG-1"]["personal"] and q["1.1-1"]["personal"])
        self.assertFalse(q["COUV-2"]["personal"])
        self.assertEqual(q["COUV-2"]["answer"], "rédacteur d'essai")
        self.assertEqual([x["v"] for x in st["stations"]["guide"]], ["1", "2"])
        self.assertEqual(st["stations"]["values"]["1-T1"]["station"], "1")
        self.assertFalse(st["checks"]["stations_invalid"])
        self.assertEqual([d["kind"] for d in st["documents"]["current"]], ["brouillon", "tableaux", "terrain"])

    def test_save_answers_and_stations(self):
        before = sha(self.form)
        body = {"itineraries": self.se.itins, "cuts": self.se.cuts, "works": self.se.works,
                "answers": dict(self.se.answers, **{"1.1-1": "Nom saisi par le propriétaire\nsur deux lignes", "COUV-2": "  "}),
                "stations": {"1-T1": {"station": "1", "objective": "production ligneuse", "obs": "relevé"},
                             "1-T2": {"station": "2", "objective": "", "obs": "après la visite"}}}
        ex = self.se.parse_extra(body)
        self.assertNotIn("COUV-2", ex["answers"])                                # réponse vide : retirée
        c = self.se.check(*self.se.parse(body), stations=dict(ex["stations"], **{"1-T2": {"station": "99", "objective": "", "obs": ""}}))
        self.assertEqual([(x["unit"], x["text"]) for x in c["stations_invalid"]], [("1-T2", "unité stationnelle « 99 » absente du guide")])
        r = self.se.save(*self.se.parse(body), **ex)
        self.assertEqual((r["form"], r["stations"]), ("fiche_v2.xlsx", 2))
        self.assertEqual(sha(self.form), before)
        new = os.path.join(self.d, "fiche_v2.xlsx")
        a = f.read_answers(new)
        self.assertEqual(a["1.1-1"], "Nom saisi par le propriétaire\nsur deux lignes")
        self.assertNotIn("COUV-2", a)
        self.assertEqual(f.read_stations(new)["1-T2"]["obs"], "après la visite")
        self.assertEqual(f.read_programme(new)[0]["year"], "2032")               # le reste de la fiche ne bouge pas
        # le tableau de bord le signale : états lus dans un brouillon d'une fiche plus ancienne
        self.assertEqual(self.se.dashboard()["draft"], {"name": "manifest.json", "form": "fiche.xlsx", "current": False})
        for bad in ({"answers": {"ZZ-1": "x"}}, {"answers": {"1.1-1": 3}}, {"answers": ["x"]}, {"stations": {"9-T9": {}}},
                    {"stations": {"1-T1": "1"}}):
            with self.assertRaises(s.InputError):
                self.se.parse_extra(bad)
        self.assertEqual(self.se.parse_extra({}), {})

    def test_stand_proposals(self):
        """Lot G20 : propositions de l'ancien PSG montrées sous les cases ; rien n'est écrit dans la fiche."""
        self.assertEqual(self.se.peuplements()["props"], {})                    # pas de fichier : rien
        pp = os.path.join(self.d, "propositions-peuplements.json")
        prop = {"source": "ancien PSG, p. 8", "read_mode": "lecture IA", "verified_by_user": False,
                "types": {"T2": {"species": {"t": " chêne, 175 tiges/ha ", "p": "8"}, "quality": {"t": "faible", "p": "8"}}}}
        with open(pp, "w", encoding="utf-8") as fh:
            json.dump(prop, fh, ensure_ascii=False)
        se = s.Session(self.form, self.mp, self.build, pe_props=pp)
        p = se.peuplements()["props"]
        self.assertEqual(p["types"]["T2"]["species"], {"t": "chêne, 175 tiges/ha", "p": "8"})
        self.assertEqual((p["source"], p["verified"]), ("ancien PSG, p. 8", False))
        self.assertEqual(se.stands, {})                                          # la fiche n'est pas touchée
        for bad in ({"T9": {"species": {"t": "x"}}}, {"T2": {"stratum": {"t": "S1"}}}, {"T2": {"species": {"t": " "}}}):
            with open(pp, "w", encoding="utf-8") as fh:
                json.dump({"types": bad}, fh)
            with self.assertRaises(SystemExit):
                s.Session(self.form, self.mp, self.build, pe_props=pp)

    def test_stands(self):
        """Lot G17 : écran Peuplements, feuille « Peuplements » de la fiche, tableau 4.3 du brouillon."""
        import zipfile
        before = sha(self.form)
        self.assertIsNone(f.read_stands(self.form))                              # ancienne fiche : pas de feuille
        p = self.se.peuplements()
        self.assertEqual([t["code"] for t in p["types"]], ["T1", "T2"])
        self.assertEqual(list(p["strata"]), ["S1"])
        self.assertEqual((p["data"], p["preview"]), ({}, {}))
        self.assertEqual(s.strata_hints("D’après les strates : s1 = T1 ; Autre = T2 ; Sans strate : T3.", ["S1"]), {"T1": "S1"})
        body = {"itineraries": self.se.itins, "cuts": self.se.cuts, "works": self.se.works,
                "stands": {"T1": {"stratum": "S1", "species": "chêne sessile", "health": "quelques tiges dépérissantes",
                                  "sources": "species : ancien PSG ; health : propriétaire"},
                           "T2": {"stratum": "", "species": "  ", "sources": ""}}}
        ex = self.se.parse_extra(body)
        self.assertEqual(list(ex["stands"]), ["T1"])                             # type sans aucune case : pas de ligne
        self.assertEqual(ex["stands"]["T1"]["label"], "Futaie")
        r = self.se.save(*self.se.parse(body), **ex)
        self.assertEqual((r["form"], r["stands"]), ("fiche_v2.xlsx", 1))
        self.assertEqual(sha(self.form), before)
        new = os.path.join(self.d, "fiche_v2.xlsx")
        rs = f.read_stands(new)
        self.assertEqual((rs["T1"]["species"], rs["T1"]["stratum"], rs["T1"]["code"]), ("chêne sessile", "S1", "T1"))
        self.assertEqual(self.se.stands["T1"]["health"], "quelques tiges dépérissantes")
        self.assertEqual(f.read_programme(new)[0]["year"], "2032")               # le reste de la fiche ne bouge pas
        self.assertEqual(self.se.peuplements()["preview"]["T1"],
                         "essences principales : chêne sessile ; état sanitaire : quelques tiges dépérissantes.")
        # enregistrer autre chose garde la description ; un envoi sans « stands » ne l'efface pas
        r = self.se.save(*self.se.parse({"itineraries": self.se.itins, "cuts": self.se.cuts, "works": self.se.works}))
        self.assertEqual(f.read_stands(os.path.join(self.d, r["form"]))["T1"]["species"], "chêne sessile")
        # le brouillon imprime la description et ses sources ; sans feuille, rien de nouveau
        texts = {}
        for name, fiche in (("avec", new), ("sans", self.form)):
            out, man = os.path.join(self.d, name + ".docx"), os.path.join(self.d, name + ".json")
            self.assertEqual(g.main(["--reconstruction", self.build["--reconstruction"], "--inventory", self.build["--inventory"],
                                     "--regles-srgs", RULES, "--answers", fiche, "--out", out, "--manifest", man]), 0)
            notes = out[:-5] + "_notes.docx"                          # lot G84 : sources dans le fichier de notes joint
            texts[name] = (zipfile.ZipFile(out).read("word/document.xml").decode("utf-8")
                           + (zipfile.ZipFile(notes).read("word/document.xml").decode("utf-8") if os.path.exists(notes) else ""),
                           json.load(open(man, encoding="utf-8")))
        doc, man = texts["avec"]
        self.assertIn("Type 1 :", doc)                                  # lot G72 : un paragraphe par type
        self.assertIn("Peuplement composé de chêne sessile. État sanitaire : quelques tiges dépérissantes.", doc)  # lot G97
        self.assertRegex(doc, r"source indiquée par case : (ancien PSG, sauf \S+ état sanitaire \(propriétaire\)|"
                              r"propriétaire, sauf \S+ essences principales \(ancien PSG\))")   # lot G57 : regroupé
        self.assertEqual(man["stands_described"], ["T1"])
        self.assertNotIn("Peuplement composé de", texts["sans"][0])
        self.assertNotIn("stands_described", texts["sans"][1])
        for bad in ({"stands": {"T9": {}}}, {"stands": {"T1": {"stratum": "S9"}}}, {"stands": {"T1": "x"}}, {"stands": ["x"]},
                    {"stands": {"T1": {"species": 3.5j}}}):
            with self.assertRaises((s.InputError, TypeError)):
                self.se.parse_extra(bad)

    def test_documents_never_overwritten(self):
        # sans brouillon connu de cette fiche, pas de fiche de terrain
        se0 = s.Session(self.form, self.mp, self.build, {"terrain": {}})
        cur0 = {x["kind"]: x for x in se0.documents()["current"]}
        self.assertIn("brouillon de cette fiche", cur0["terrain"]["why_not"])
        with self.assertRaises(s.InputError):
            se0.make("terrain")
        # le brouillon de la configuration a été produit à partir de cette fiche (« manifest_form ») : il suffit
        self.assertEqual(self.se.terrain_manifest(), self.mp)
        cur = {x["kind"]: x for x in self.se.documents()["current"]}
        self.assertEqual(cur["terrain"]["why_not"], "")
        self.assertIn("--modele", cur["tableaux"]["why_not"])
        with self.assertRaises(s.InputError):
            self.se.make("rien")
        r = self.se.make("brouillon")
        self.assertTrue(r["check_ok"], r["check"])
        self.assertEqual(self.se.terrain_manifest(), os.path.join(self.d, "fiche_manifest.json"))
        b = self.se.dashboard()["draft"]
        self.assertEqual(b, {"name": "fiche_manifest.json", "form": "fiche.xlsx", "current": True})
        r = self.se.make("terrain")
        self.assertFalse(r["already"])
        out = os.path.join(self.d, "fiche_fiche_terrain.docx")
        h1 = sha(out)
        self.assertTrue(self.se.make("terrain")["already"])
        self.assertEqual(sha(out), h1)
        self.assertFalse([n for n in os.listdir(self.d) if ".en-cours-" in n])
        docs = self.se.documents()
        self.assertTrue(all(x["exists"] for x in docs["current"] if x["kind"] != "tableaux"))
        names = [x["name"] for x in docs["history"]]
        self.assertIn("fiche_brouillon.docx", names)
        self.assertIn("fiche_fiche_terrain.docx", names)
        self.assertTrue(all(x["current"] for x in docs["history"]))
        self.assertEqual({x["form"] for x in docs["history"]}, {"fiche.xlsx"})
        for bad in (-1, len(docs["history"]), True, "0", None):
            with self.assertRaises(s.InputError):
                self.se.open_doc(bad)
        # après un nouvel enregistrement, les documents de l'ancienne fiche restent dans l'historique et ne sont pas réécrits
        self.se.save(*self.se.parse({"itineraries": self.se.itins, "cuts": self.se.cuts, "works": self.se.works}))
        docs2 = self.se.documents()
        self.assertEqual([x["exists"] for x in docs2["current"]], [False, False, False])
        self.assertEqual(sorted(x["name"] for x in docs2["history"]), sorted(names))
        self.assertFalse(any(x["current"] for x in docs2["history"]))
        self.assertEqual(sha(out), h1)

    def test_doc_kind(self):
        self.assertEqual(s._doc_kind("PSG_Combes_brouillon_v23.docx"), "brouillon")
        self.assertEqual(s._doc_kind("Tableaux_CNPF_PSG_Combes_v2.pdf"), "tableaux")
        self.assertEqual(s._doc_kind("fiche_v3_tableaux_CNPF.xlsx"), "tableaux")
        self.assertEqual(s._doc_kind("Fiche_terrain_PSG_Combes_v2.docx"), "terrain")
        self.assertIsNone(s._doc_kind("fiche_v3.xlsx"))
        self.assertIsNone(s._doc_kind("Regles_SRGS_a_valider.docx"))
        self.assertIsNone(s._doc_kind("fiche_brouillon.en-cours-ab12.docx"))
        self.assertIsNone(s._doc_kind("~$fiche_brouillon.docx"))


class ReleveTests(unittest.TestCase):
    """Lot G18 : écran « Relevé de terrain » (liste de référence, liste à cocher, questions du pré-diagnostic)."""

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.d = self.tmp.name
        self.form, self.mp, self.build = make_forest(self.d)
        self.flore = tf.write_flore(self.d)
        esp, pre = os.path.join(self.d, "especes.json"), os.path.join(self.d, "prediag.json")
        with open(esp, "w", encoding="utf-8") as fh:
            json.dump({"lists": [{"source": "guide, p. 15", "names": ["houx"]},
                                 {"source": "ancien PSG, p. 8 : végétation concurrente citée", "names": ["lierre", "ronce"]}]}, fh)
        with open(pre, "w", encoding="utf-8") as fh:
            json.dump({"propositions": {"units": {"1-T1": {"observe": ["pente", "si flore acide : canche flexueuse ?"],
                                                           "possible": [8, 10], "probable": [10], "priority": "flore acide ou non"},
                                                  "1-T2": {"observe": ["sondage"]}}}}, fh)
        self.docs = {"terrain": {"--especes": esp, "--prediag": pre}}

    def tearDown(self):
        self.tmp.cleanup()

    def test_screen_data(self):
        st = s.Session(self.form, self.mp, self.build, self.docs, None, self.flore).state()
        fl = st["flore"]
        self.assertTrue(fl["available"])
        self.assertEqual(len(fl["ref"]), 5)
        self.assertEqual([g["label"] for g in fl["groups"]], ["stations d'essai", "végétation concurrente citée par l'ancien PSG"])
        self.assertEqual([(x["name"], x["latin"]) for x in fl["groups"][1]["species"]], [("lierre", "Hedera helix L."), ("ronce", "")])
        self.assertEqual(fl["hints"], {"1-T1": ["si flore acide : canche flexueuse ?"]})   # unités sans question de flore omises
        self.assertEqual(fl["prediag"], {"1-T1": {"possible": ["8", "10"], "probable": ["10"], "priority": "flore acide ou non",
                                                  "observe": ["pente", "si flore acide : canche flexueuse ?"]},
                                         "1-T2": {"possible": [], "probable": [], "priority": "", "observe": ["sondage"]}})  # G19
        self.assertIn(["Nom latin (liste de référence)", "ref"], st["cols"]["flora"])
        # fichiers absents : écran en saisie libre, sans erreur
        st = s.Session(self.form, self.mp, self.build, {"terrain": {}}, None, {k: v + ".absent" for k, v in self.flore.items()}).state()
        self.assertEqual((st["flore"]["available"], st["flore"]["ref"], st["flore"]["groups"], st["flore"]["hints"]), (False, [], [], {}))

    def test_save_keeps_latin_name(self):
        se = s.Session(self.form, self.mp, self.build, self.docs, None, self.flore)
        body = {"itineraries": se.itins, "cuts": se.cuts, "works": se.works,
                "flora": [{"unit": "1-T1", "date": "2026-05-02", "observer": "rédacteur", "layer": "herbacée",
                           "species": "Lierre terrestre", "ref": "Glechoma hederacea L.", "abundance": "abondante"},
                          {"unit": "1-T1", "date": "2026-05-02", "species": "ronce"}]}
        r = se.save(*se.parse(body))
        self.assertEqual(r["flora"], 2)
        got = f.read_flora(os.path.join(self.d, "fiche_v2.xlsx"))
        self.assertEqual([(x["species"], x["ref"]) for x in got], [("Lierre terrestre", "Glechoma hederacea L."), ("ronce", "")])
        self.assertEqual([x["ref"] for x in s.Session(self.form, self.mp, self.build).state()["flora"]], ["Glechoma hederacea L.", ""])


PHOTO = "data:image/jpeg;base64," + __import__("base64").b64encode(b"\xff\xd8\xff\xe0essai\xff\xd9").decode()


def releve(rid="2026-12-12-abcd1234", **kw):
    r = {"format": "psg-terrain-releve/1", "id": rid, "property": "Domaine", "exported": "2026-12-12T10:00:00Z",
         "placettes": [{"id": "p1", "n": "1", "date": "2026-12-12", "unit": "1-T1", "slope": "25", "tendue": "22,3",
                        "counts": {"Douglas": {"20": 4, "25": 7}, "Chêne": {"35": 1}}, "heights": [{"species": "Douglas", "cls": "25", "h": "21"}],
                        "obs": "", "gps": {"x": 824087.6, "y": 6631731.5, "acc": 6}}],
         "flora": [{"id": "f1", "unit": "1-T1", "species": "fougère aigle", "layer": "herbacée"}],
         "soil": [{"id": "s1", "unit": "1-T1", "sounding": "1", "depth": "45"}],
         "photos": [{"id": "ph1", "unit": "1-T1", "note": "lisière", "img": PHOTO}]}
    r.update(kw)
    return r


class TerrainImportTests(unittest.TestCase):
    """Relevé du téléphone (lot G29) : archivé tel quel à côté de la fiche, jamais écrasé, rien calculé."""
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        form, mp, build = make_forest(self.tmp.name)
        self.se = s.Session(form, mp, build)
        self.root = os.path.join(self.tmp.name, "releves-terrain")

    def tearDown(self):
        self.tmp.cleanup()

    def test_dead_stems_in_csv_g145(self):
        rel = releve("2026-12-13-abcd1234")
        rel["placettes"][0]["dead"] = {"Douglas": {"20": 2}, "Chêne": "illisible"}
        d = self.se.import_releve(rel)["folder"]
        rows = open(os.path.join(d, "placettes.csv"), encoding="utf-8-sig").read().splitlines()
        self.assertTrue(rows[0].endswith(";rayon (m);état (vert ou sec)"))
        self.assertEqual(len(rows), 5)                                    # 3 lignes vertes, 1 sèche
        self.assertIn("1;2026-12-12;;1-T1;;25;22,3;Douglas;20;4;824087.6;6631731.5;6;;p1;;;;vert", rows)
        self.assertIn("1;2026-12-12;;1-T1;;25;22,3;Douglas;20;2;824087.6;6631731.5;6;;p1;;;;sec", rows)
        self.assertEqual(json.load(open(os.path.join(d, "releve.json"), encoding="utf-8"))["placettes"][0]["dead"], rel["placettes"][0]["dead"])   # gardé tel quel

    def test_archive_written_once(self):
        r = self.se.import_releve(releve())
        self.assertEqual((r["already"], r["placettes"], r["flora"], r["soil"], r["photos"]), (False, 1, 1, 1, 1))
        d = os.path.join(self.root, "2026-12-12-abcd1234")
        self.assertEqual(sorted(os.listdir(d)), ["hauteurs.csv", "photo-001.jpg", "placettes.csv", "releve.json"])
        with open(os.path.join(d, "photo-001.jpg"), "rb") as fh:
            self.assertEqual(fh.read(), b"\xff\xd8\xff\xe0essai\xff\xd9")
        kept = json.load(open(os.path.join(d, "releve.json"), encoding="utf-8"))
        self.assertEqual(kept["photos"][0]["file"], "photo-001.jpg")
        self.assertNotIn("img", kept["photos"][0])                       # l'image est dans son fichier, pas en double
        rows = open(os.path.join(d, "placettes.csv"), encoding="utf-8-sig").read().splitlines()
        self.assertEqual(len(rows), 4)                                    # une ligne par essence et classe, nombres bruts
        self.assertIn("1;2026-12-12;;1-T1;;25;22,3;Douglas;25;7;824087.6;6631731.5;6;;p1;;;", rows)   # placette prévue, surface conservée, rayon : vides (G36, G41, G43)
        self.assertIn("1;1-T1;Douglas;25;21", open(os.path.join(d, "hauteurs.csv"), encoding="utf-8-sig").read())
        self.assertTrue(rows[0].endswith(";rayon (m)"))                   # lot G145 : sans bois sec, pas de colonne « état »
        before = open(os.path.join(d, "releve.json"), "rb").read()
        self.assertTrue(self.se.import_releve(releve(placettes=[]))["already"])          # même relevé : rien réécrit
        self.assertEqual(open(os.path.join(d, "releve.json"), "rb").read(), before)

    def test_refusals(self):
        for bad in ({"format": "autre"}, releve(rid="../x"), releve(rid="2026-12-12-AB"), releve(flora="x"),
                    releve(photos=[{"img": "data:text/html;base64,PGI+"}]), releve(photos=[{"img": "https://exemple.fr/a.jpg"}])):
            with self.assertRaises(s.InputError):
                self.se.import_releve(bad)
        self.assertFalse(os.path.exists(os.path.join(self.root, "..", "x")))
        os.makedirs(os.path.join(self.root, "2026-12-12-abcd1234.partiel"))                 # import interrompu : signalé
        with self.assertRaises(s.InputError):
            self.se.import_releve(releve())


class HttpTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.tmp = tempfile.TemporaryDirectory()
        form, mp, build = make_forest(cls.tmp.name)
        cls.httpd = s.make_server(s.Session(form, mp, build), 0)
        cls.httpd.RequestHandlerClass = type("Quiet", (s.Handler,), {"log_message": lambda *a: None})
        cls.port = cls.httpd.server_address[1]
        cls.th = threading.Thread(target=cls.httpd.serve_forever, daemon=True)
        cls.th.start()

    @classmethod
    def tearDownClass(cls):
        cls.httpd.shutdown()
        cls.httpd.server_close()
        cls.tmp.cleanup()

    def req(self, method, path, body=None, headers=None, host=None):
        c = http.client.HTTPConnection("127.0.0.1", self.port, timeout=30)
        hd = {"Host": host or f"127.0.0.1:{self.port}"}
        hd.update(headers or {})
        c.request(method, path, body=body, headers=hd)
        r = c.getresponse()
        data = r.read()
        c.close()
        return r.status, data, r

    def test_page_and_token(self):
        st, data, r = self.req("GET", "/")
        self.assertEqual(st, 200)
        self.assertIn(self.httpd.token.encode(), data)
        self.assertIn("default-src 'none'", r.getheader("Content-Security-Policy"))
        self.assertEqual(self.req("GET", "/api/state")[0], 403)
        self.assertEqual(self.req("GET", "/api/state", headers={"X-Saisie-Jeton": "faux"})[0], 403)
        self.assertEqual(self.req("GET", "/", host="evil.example:80")[0], 403)
        st, img, r = self.req("GET", "/img/accueil-gestion.jpg")          # lot G147 : photos des bandeaux de l'accueil, deux fichiers nommés
        self.assertEqual((st, r.getheader("Content-Type"), img[:3]), (200, "image/jpeg", b"\xff\xd8\xff"))
        self.assertEqual(self.req("GET", "/img/accueil-psg.jpg")[0], 200)
        self.assertEqual(self.req("GET", "/img/../saisie.py")[0], 404)
        self.assertEqual(self.req("GET", "/img/autre.jpg")[0], 404)
        self.assertEqual(self.req("GET", "/img/accueil-psg.jpg", host="evil.example:80")[0], 403)
        self.assertEqual(self.req("GET", "/api/state", headers={"X-Saisie-Jeton": self.httpd.token}, host="evil.example")[0], 403)
        st, data, _ = self.req("GET", "/api/state", headers={"X-Saisie-Jeton": self.httpd.token})
        self.assertEqual(st, 200)
        self.assertEqual(json.loads(data)["form"], "fiche.xlsx")

    def test_cbps_routes_g78(self):
        """Lot G78 : dossiers RTG / CBPS dans un dossier de données à part ; sans relevé des règles, dit non évaluable."""
        old = getattr(self.httpd, "data_root", None)
        with tempfile.TemporaryDirectory() as root:
            self.httpd.data_root = root
            try:
                tok = {"X-Saisie-Jeton": self.httpd.token, "Content-Type": "application/json"}
                st, data, _ = self.req("GET", "/api/cbps", headers=tok)
                j = json.loads(data)
                self.assertEqual((st, j["ref"], j["dossiers"]), (200, None, []))
                self.assertIn("absentes", j["ref_missing"])
                self.assertEqual(self.req("POST", "/api/cbps/nouveau", json.dumps({"name": "x"}), {"Content-Type": "application/json"})[0], 403)
                self.assertEqual(self.req("POST", "/api/cbps/nouveau", json.dumps({"name": "x", "psg": "autre.json"}), tok)[0], 400)
                st, data, _ = self.req("POST", "/api/cbps/nouveau", json.dumps({"name": "Bois CBPS"}), tok)
                j = json.loads(data)
                self.assertEqual((st, j["id"], j["version"]), (200, "bois-cbps", 1))
                self.assertIn("non évaluables", j["checks"][0]["text"])
                d = j["dossier"]
                d["notes"] = "n"
                st, data, _ = self.req("POST", "/api/cbps/enregistrer", json.dumps({"id": "bois-cbps", "dossier": d}), tok)
                self.assertEqual((st, json.loads(data)["version"]), (200, 2))
                self.assertEqual(self.req("POST", "/api/cbps/ouvrir", json.dumps({"id": "../x"}), tok)[0], 400)
                self.assertEqual(self.req("POST", "/api/cbps/word", json.dumps({"id": "bois-cbps"}), tok)[0], 400)   # règles absentes
                self.assertTrue(os.path.isfile(os.path.join(root, "cbps", "bois-cbps", "dossier_v2.json")))
            finally:
                self.httpd.data_root = old

    def test_corbeille_routes_g80(self):
        """Lot G80 : un PSG de la liste (pas l'ouvert) et un dossier CBPS partent dans la corbeille, puis reviennent."""
        old = getattr(self.httpd, "data_root", None)
        with tempfile.TemporaryDirectory() as root:
            self.httpd.data_root = root
            try:
                tok = {"X-Saisie-Jeton": self.httpd.token, "Content-Type": "application/json"}
                psg = os.path.join(root, "foret", "psg-2026-01-01")
                os.makedirs(psg)
                cfg = os.path.join(psg, "saisie.json").replace("\\", "/")
                with open(os.path.join(root, "psg-liste.json"), "w", encoding="utf-8") as f:
                    json.dump([{"config": cfg, "property": "Forêt d'essai"}, {"config": self.httpd.config or "ouvert", "property": "Ouverte"}], f)
                post = lambda path, b: self.req("POST", path, json.dumps(b), tok)   # noqa: E731
                self.assertEqual(post("/api/corbeille/supprimer", {"kind": "psg", "config": "inconnu.json"})[0], 400)
                if self.httpd.config:
                    self.assertEqual(post("/api/corbeille/supprimer", {"kind": "psg", "config": self.httpd.config})[0], 400)
                st, data, _ = post("/api/corbeille/supprimer", {"kind": "psg", "config": cfg})
                self.assertEqual(st, 200, data)
                self.assertFalse(os.path.exists(psg))
                with open(os.path.join(root, "psg-liste.json"), encoding="utf-8") as f:
                    self.assertNotIn(cfg, [x["config"] for x in json.load(f)])
                items = json.loads(self.req("GET", "/api/corbeille", headers=tok)[1])["items"]
                self.assertEqual([x["kind"] for x in items], ["psg"])
                st, data, _ = post("/api/cbps/nouveau", {"name": "Bois CBPS"})
                st, data, _ = post("/api/corbeille/supprimer", {"kind": "cbps", "id": "bois-cbps"})
                self.assertEqual(st, 200, data)
                self.assertFalse(os.path.exists(os.path.join(root, "cbps", "bois-cbps")))
                self.assertEqual(post("/api/corbeille/restaurer", {"id": "../x"})[0], 400)
            finally:
                self.httpd.data_root = old

    def test_fond_route(self):
        tok = {"X-Saisie-Jeton": self.httpd.token}
        self.assertEqual(self.req("GET", "/api/fond?f=ortho&z=0&t=3200_25900")[0], 403)          # jeton exigé
        for q in ("f=rien&z=0&t=1_1", "f=ortho&z=0", "f=ortho&z=x&t=1_1", "f=ortho&z=0&t=1", "f=ortho&z=12&t=1_1"):
            self.assertEqual(self.req("GET", "/api/fond?" + q, headers=tok)[0], 400, q)

    def test_terrain_import_route(self):
        tok = {"X-Saisie-Jeton": self.httpd.token, "Content-Type": "application/json"}
        body = json.dumps(releve(rid="2026-12-12-route01"))
        self.assertEqual(self.req("POST", "/api/terrain/import", body, {"Content-Type": "application/json"})[0], 403)
        st, data, _ = self.req("POST", "/api/terrain/import", body, tok)
        self.assertEqual((st, json.loads(data)["already"]), (200, False))
        self.assertTrue(json.loads(self.req("POST", "/api/terrain/import", body, tok)[1])["already"])
        big = json.dumps(releve(rid="2026-12-12-route02", photos=[{"img": PHOTO[:-4] + "A" * 6_000_000 + PHOTO[-4:]}]))
        def refused(path, hd):         # 413, ou connexion coupée par le serveur avant la lecture du corps (Windows)
            try:
                return self.req("POST", path, big, hd)[0] == 413
            except ConnectionError:
                return True
        self.assertTrue(refused("/api/check", tok))                                    # limite ordinaire ailleurs
        self.assertTrue(refused("/api/terrain/import", {"Content-Type": "application/json"}))   # sans jeton
        self.assertEqual(self.req("POST", "/api/terrain/import", big, tok)[0], 200)   # photos du téléphone acceptées

    def test_check_and_errors(self):
        tok = {"X-Saisie-Jeton": self.httpd.token}
        body = json.dumps({"itineraries": {}, "cuts": [{"year": "1999", "unit": "1-T1", "cut": "Coupe rase", "cut_ha": "1"}], "works": []})
        st, data, _ = self.req("POST", "/api/check", body, dict(tok, **{"Content-Type": "application/json"}))
        self.assertEqual(st, 200)
        self.assertEqual(json.loads(data)["invalid"][0]["row"], "Coupes 1")
        self.assertEqual(self.req("POST", "/api/check", body, dict(tok, **{"Content-Type": "text/plain"}))[0], 415)
        self.assertEqual(self.req("POST", "/api/check", body, {"Content-Type": "application/json"})[0], 403)
        self.assertEqual(self.req("POST", "/api/check", "{", dict(tok, **{"Content-Type": "application/json"}))[0], 400)
        self.assertEqual(self.req("POST", "/api/rien", body, dict(tok, **{"Content-Type": "application/json"}))[0], 404)
        st, data, _ = self.req("POST", "/api/check", json.dumps({"itineraries": {"X": {}}, "cuts": [], "works": []}),
                               dict(tok, **{"Content-Type": "application/json"}))
        self.assertEqual(st, 400)
        self.assertIn("unité inconnue", json.loads(data)["error"])

    def test_workstation_routes(self):
        tok = {"X-Saisie-Jeton": self.httpd.token, "Content-Type": "application/json"}
        st, data, _ = self.req("GET", "/api/state", headers=tok)
        j = json.loads(data)
        self.assertEqual(j["dashboard"]["total"], 27)
        self.assertIn("rubriques", j)
        self.assertEqual(self.req("POST", "/api/make", json.dumps({"kind": "rien"}), tok)[0], 400)
        self.assertEqual(self.req("POST", "/api/make", json.dumps({"kind": "brouillon"}), {"Content-Type": "application/json"})[0], 403)
        self.assertEqual(self.req("POST", "/api/documents", "{}", tok)[0], 200)
        st, data, _ = self.req("POST", "/api/open", json.dumps({"id": 999}), tok)
        self.assertEqual(st, 400)
        self.assertIn("document inconnu", json.loads(data)["error"])
        st, data, _ = self.req("POST", "/api/check", json.dumps({"itineraries": {}, "cuts": [], "works": [], "answers": {"X-9": "a"}}), tok)
        self.assertEqual(st, 400)
        self.assertIn("question inconnue", json.loads(data)["error"])


class MapTests(unittest.TestCase):
    """Écran Carte (lot G25) : contours lus tels quels, jamais inventés."""

    def _write(self, d, feats, name="u.geojson"):
        p = os.path.join(d, name)
        json.dump({"type": "FeatureCollection", "features": [
            {"type": "Feature", "properties": {"unite": u}, "geometry": {"type": t, "coordinates": c}} for u, t, c in feats]},
            open(p, "w", encoding="utf-8"))
        return p

    def test_shapes_scaled_north_up(self):
        with tempfile.TemporaryDirectory() as d:
            sq = [[[800000, 6600000], [800100, 6600000], [800100, 6600050], [800000, 6600050], [800000, 6600000]]]
            p = self._write(d, [("1-T1", "Polygon", sq), ("X-T9", "Polygon", sq)])
            m = s.map_shapes(p, ["1-T1", "1-T2"])
        self.assertEqual((m["w"], m["h"]), (1000.0, 500.0))
        self.assertEqual(m["missing"], ["1-T2"])            # pas de contour : signalé, rien de dessiné
        self.assertEqual(m["unknown"], ["X-T9"])            # contour hors PSG : ignoré et signalé
        self.assertNotIn("1-T2", m["units"])
        self.assertTrue(m["units"]["1-T1"]["d"].startswith("M0.0,500.0L1000.0,500.0"))   # nord en haut
        self.assertEqual((m["units"]["1-T1"]["x"], m["units"]["1-T1"]["y"]), (500.0, 250.0))

    def test_multipolygon_and_refusals(self):
        with tempfile.TemporaryDirectory() as d:
            a = [[[800000 + x, 6600000 + y] for x, y in [(0, 0), (10, 0), (10, 10), (0, 10), (0, 0)]]]
            b = [[[800000 + x, 6600000 + y] for x, y in [(100, 0), (140, 0), (140, 40), (100, 40), (100, 0)]]]
            m = s.map_shapes(self._write(d, [("1-T1", "MultiPolygon", [a, b])]), ["1-T1"])
            self.assertEqual(m["units"]["1-T1"]["d"].count("M"), 2)
            self.assertAlmostEqual(m["units"]["1-T1"]["x"], 120 / 140 * 1000, places=0)   # étiquette sur la grande partie
            deg = s.map_shapes(self._write(d, [("1-T1", "Polygon", [[[4.1, 47.0], [4.2, 47.0], [4.2, 47.1], [4.1, 47.0]]])], "deg.geojson"), ["1-T1"])
            self.assertIn("degrés", deg["error"])
            self.assertEqual(deg["units"], {})
            none = s.map_shapes(self._write(d, [("Z", "Polygon", a)], "z.geojson"), ["1-T1"])
            self.assertIn("aucun contour", none["error"])
        self.assertIsNone(s.map_shapes(None, ["1-T1"]))

    def test_fond_tiles_cached_and_bounded(self):
        """Fonds de carte (lot G26) : tuile demandée en Lambert-93 une seule fois, puis lue dans le cache ; bornes."""
        self.assertEqual(s.fond_bbox(0, 3200, 25900), (819200.0, 6630400.0, 819456.0, 6630656.0))
        calls = []

        def fake(url):
            calls.append(url)
            return b"\xff\xd8img", "image/jpeg"
        with tempfile.TemporaryDirectory() as d:
            data, ct = s.fond_tile("ortho", 0, 3200, 25900, d, fetch=fake)
            self.assertEqual((data, ct), (b"\xff\xd8img", "image/jpeg"))
            self.assertIn("CRS=EPSG%3A2154", calls[0])
            self.assertIn("BBOX=819200.0%2C6630400.0%2C819456.0%2C6630656.0", calls[0])
            self.assertEqual(s.fond_tile("ortho", 0, 3200, 25900, d, fetch=fake)[0], b"\xff\xd8img")
            self.assertEqual(len(calls), 1)                      # deuxième fois : cache, aucun appel réseau
            for bad in (("rien", 0, 3200, 25900), ("ortho", 9, 0, 0), ("ortho", 0, 0, 0)):
                with self.assertRaises(ValueError):
                    s.fond_tile(*bad, d, fetch=fake)
            with self.assertRaises(OSError):                     # le service renvoie un message, pas une image
                s.fond_tile("plan", 0, 3200, 25900, d, fetch=lambda u: (b"<ServiceException/>", "text/xml"))
            self.assertFalse(os.path.exists(os.path.join(d, "plan")))
            tries = []

            def flaky(url):                                      # une demande sans réponse, puis une image (lot G33b)
                tries.append(url)
                if len(tries) == 1:
                    raise TimeoutError("timed out")
                return b"\x89PNGcad", "image/png"
            self.assertEqual(s.fond_tile("cadastre", 0, 3200, 25900, d, fetch=flaky)[0], b"\x89PNGcad")
            self.assertEqual(len(tries), 2)
            self.assertEqual(os.listdir(os.path.join(d, "cadastre", "0")), ["3200_25900.png"])   # pas de fichier .part restant

    def test_shapes_give_origin_and_fonds(self):
        with tempfile.TemporaryDirectory() as d:
            sq = [[[800000, 6600000], [800100, 6600000], [800100, 6600050], [800000, 6600050], [800000, 6600000]]]
            m = s.map_shapes(self._write(d, [("1-T1", "Polygon", sq)]), ["1-T1"])
        self.assertEqual(m["origin"], [800000, 6600050])
        self.assertAlmostEqual(m["k"], 10.0)
        self.assertIn("ortho", [x[0] for x in m["fonds"]])


class PageTests(unittest.TestCase):
    def test_page_is_offline(self):
        page = open(s.PAGE, encoding="utf-8").read()
        for bad in ("http://", "https://", "//cdn", "@import", "<link", "src="):
            self.assertNotIn(bad, page)
        self.assertEqual(page.count("__JETON__"), 1)
        for v in ('data-view="home"', 'id="view-home"', 'home: "accueil"', 'let view = "home"',   # accueil (lot G24)
                  'data-view="map"', 'id="view-map"', 'map: "carte"', "function renderMap",        # carte (lot G25)
                  'class: "mp-fond"', "function loadFond", "/api/fond?f=",                               # fonds (lot G26)
                  'id="app-frame"', "function renderFrame", "function frameRail",                         # cadre (lot G27)
                  'id="view-prog"', "function renderProg", 'prog: "programme"', "Ouvrir le dernier",       # programme, documents (lot G28)
                  "function preparePhone", "function phoneFloraUnits", "function readReleve", "/api/terrain/import", "déjà ajoutée",    # téléphone (lot G29)
                  "Espace de travail", "function acArtForet", "function acArtPlan", "function acFind", 'class: "ac-side"', 'id: "ac-venir"', 'id: "ac-forets"',   # accueil refait (30/12)
                  '"Accéder à la gestion"', '"Accéder aux dossiers PSG"', '"Voir le programme"', '"Mes forêts et PSG"', "#view-home button.ac-go", 'suivi("inv")', 'suivi("interv")',
                  'data-view="dash"', 'data-view="rub"', 'data-view="docs"', 'data-view="rel"', 'data-tab="it"', 'data-tab="soil"'):
            self.assertIn(v, page)

    def test_ecrans_de_redaction_refaits(self):
        """Lot G155, 1re partie : Peuplements, Stations, tableaux, Économie, Tarifs, Mes souhaits et Calendrier dans le style validé."""
        page = open(s.PAGE, encoding="utf-8").read()
        for v in ("lot G155 (30/12), 1re partie", "function reIntro", "function reFacts", "function reEmpty", "function rePill", 'class: "card re-intro"',   # parties communes
                  "function peFacts", 'class: "rl-units re-tabs"', "Une fiche par type de peuplement", "Dans le PSG : rubrique 4.3",                      # peuplements
                  'reIntro(RE_I.stn, "Stations"', 'class: "tz-u re-u"', "Votre choix part dans la rubrique 5.5 du PSG.", "Lecture IA du guide, non vérifiée.",   # stations
                  '<div id="view-work" class="view" hidden><div class="re-work">', '<div id="work-intro"></div>', 'id="work-tog"', "function workIntroDraw", "function workRows",   # tableaux
                  "Dans le PSG : rubrique 5.2, tableau des coupes et travaux.", "Dans le PSG : rubrique 2.4", "Dans le PSG : rubrique 2.3", "Dans le PSG : rubrique 5.1",
                  'class: "re-tw"', 'class: "re-sort"', '"aria-sort"', "Module flore pas terminé : noms tels que notés, sans interprétation.", "module flore non terminé",
                  '<aside class="chk" aria-label="Contrôles du SRGS" tabindex="-1">', "Voir les contrôles du SRGS", "@container (min-width:1040px)",   # contrôles du SRGS en carte
                  'reIntro(RE_I.coin, "Économie"', "ne vont pas dans le PSG", "non évaluable : volume ou prix manquant", "non évaluable : coût manquant",   # économie
                  'reIntro(RE_I.bars, "Tarifs de cubage"', "l'application n'en contient aucun", 'class: "card dmore re-det"',                              # tarifs de cubage
                  'reIntro(RE_I.heart, "Mes souhaits"', "function souhUnits", "function souhFacts", "function wishLinesBox(code, re)", "function wishCard",   # souhaits (wishCard reste à l'écran « À vous »)
                  'reIntro(IC.prog, "Calendrier du programme"', 'class: "card re-pg"'):                                                                  # calendrier
            self.assertIn(v, page)
        for old in ("function progKpi", "function obsKpi", 'class: "pc-tog"'):      # chiffres clés et bascule repris par la carte d'en-tête et l'en-tête du tableau
            self.assertNotIn(old, page)
        # corrections de la relecture du lot G155 : comptes accordés et vrais, filtres par tableau, clavier, petits écrans
        for v in ("ls == null ? l : (n == null ? Number(v) : n) > 1 ? ls : l",                                      # reFacts : singulier et pluriel
                  '"unité concernée", "unités concernées"', '"année couverte" : "années couvertes"', '"espèce différente (nom tel que noté)"',
                  '"surface illisible, non comptée dans la somme", "surfaces illisibles, non comptées dans la somme"',       # une surface illisible est dite, pas comptée pour 0
                  '"type sans surface lisible, non compté dans la somme"', '"unité sans surface lisible, non comptée dans la somme"',
                  "const workClear = (t) => {", "if (PFILT[t]) PFILT[t] =", "if (OFILT[t]) OFILT[t] =", 'onclick: () => workClear(t)', 'onclick: () => workClear("it")',   # filtres du tableau affiché seulement
                  'class: "re-sort", "data-k": k', "#wrap button.re-sort[data-k=",                                              # le tri garde le clavier
                  "const fOn = Object.values(OFILT[t]).some((x) => x), shown = (r) => visible(r, t) && obsVisible(r, t);",   # sol en cartes : mêmes filtres que le tableau
                  "const outC = D.cuts.filter((r) => !isEmpty(r) && !r.unit).length", '" lignes chiffrées" : " ligne chiffrée"', '" chiffrées" : " chiffrée"',   # économie : des lignes, et pourquoi elles manquent
                  '"toutes les lignes non vides du programme sont comptées"', '" de travaux avec une surface illisible"', '" de travaux sans surface"', '" sans unité"', '" de travaux sans nature"',
                  '"Hors de ce tableau : "', '"Lignes non comptées"',
                  "let WG_BUSY = false;", 's.classList.add("re-wg")', "const regap = async () =>", "await wishGap(); if (me !== seq) return;", '"écart au programme : en cours de calcul"',   # souhaits : écart recalculé
                  "const souhAny = (w) => SH_LAB.some(", 'open: souhAny(w) ? "" : null', '"coupe souhaitée", "coupes souhaitées"', '"souhait pas encore au programme"',
                  "#app-frame .re-wf > span { min-width:0; max-width:100%; }", "#app-frame :is(#view-souh, #view-pe) .pe-grid { grid-template-columns:repeat(auto-fit, minmax(min(100%, 300px), 1fr)); }",
                  '#app-frame .re-det-b details.card > summary::after { content:"Ouvrir";', '#app-frame .re-det-b details.card[open] > summary::after { content:"Replier"; }',   # tarifs : les cartes repliées disent qu'elles s'ouvrent
                  '"tarif enregistré", "tarifs enregistrés"', '" non enregistré"', 'rePill("", "non enregistré")', "clsPaint(); } }))));",
                  '"Aucune coupe au programme" : "Aucun travail au programme"', '"Afficher tout"', 'class: "re-dk"', 'class: "re-ph"', "en liste par année ou par unité",   # calendrier
                  "@media (max-width:760px) { #app-frame .re-ph { display:inline; } #app-frame .re-dk { display:none; } }"):
            self.assertIn(v, page)
        for old in ('"lignes sans prix (non comptées)"', '"tout ce qui est au programme est compté"', "onclick: workClear }", "for (const k of [\"cuts\", \"works\"]) PFILT[k] =", 'rePill("n", phPl(T.tarifs.length, "tarif"))'):
            self.assertNotIn(old, page)
        css = page[page.index("lot G155 (30/12), 1re partie"):page.index("</style>")]
        for line in css.splitlines():                                               # règles nouvelles : sous « #app-frame » dès qu'elles visent un élément existant
            for rule in line.split("}"):
                sel = rule.split("{")[0].strip()
                if sel and not sel.startswith(("/*", "@", "#app-frame", ".re-", ".rd-tab table.re-wide")) and "{" in rule:
                    self.assertTrue(sel.startswith((".re-", "#app-frame")), sel)

    def test_documents_et_bilans_refaits(self):
        """Lot G155, 2e partie : onglets Documents et Bilans de la gestion dans le style du bilan annuel (présentation seulement)."""
        page = open(s.PAGE, encoding="utf-8").read()
        for v in ("lot G155 (30/12), 2e partie", "const svCard = (id, ic, title, count, kids, srcLab, src)", "const svKpi = (v, lab, sub, go)", "const svGo = (f) =>",   # parties communes
                  'class: "ba-head dc-head"', 'class: "dc-doc"', 'class: "dc-tools"', 'h("label", { for: "dc-q" }, "Chercher dans le classeur")', 'type: "search", id: "dc-q"',   # documents
                  "const applyQ = () =>", 'class: "dc-st", role: "status"', '"Effacer la recherche"', 'class: "dc-yr"', 'class: "dc-link"', '"aria-expanded": String(open)',
                  '"Rattaché à rien pour l\'instant."', '"D\'où vient cette liste : "', '"Aucun document pour l\'instant"', "Fichier introuvable", "Sans rattachement",
                  'clPick({ kind: clK && clK !== "?" ? clK : "" }', '"Ajouter des documents"', '"Documents du PSG"', 'api("/api/classeur", { docs: CL.docs })',   # même envoi, même enregistrement
                  'class: "bl-doc"', 'class: "ba-tab bl-ytab"', 'class: "bl-bar"', 'class: "bl-yb", "aria-pressed"', 'class: "bl-ya", onclick: goAnnuel(y)', '"Bilan annuel de " + bilY',   # bilans
                  'const goAnnuel = (y) => svGo(() => { baY = y; svTab = "annuel"; });', 'const src = "D\'où viennent ces chiffres";', '"Télécharger (tableur)"', '"Copier"',
                  '"volume non évaluable"', "volume du bois sec non évaluable : aucun tarif validé pour le bois sec", "Chaque barre dessine le montant écrit",
                  'h("th", { scope: "row" }, "Toute la période")', "Rien n'est estimé. Solde = ventes − dépenses réelles.",
                  ".dc-doc, .bl-doc {", "#view-suivi button.ba-kpi {", "#view-suivi .dc-doc button.dc-link, #view-suivi .bl-doc button.bl-ya {", "#view-suivi .bl-doc button.bl-yb {"):
            self.assertIn(v, page)
        # corrections de la relecture : fiche ouverte qui reste en place, recherche, comptes des rattachements et des fichiers, tableau des années
        for v in ("const clAt = new Map(), clRow = new Map();", "const reAt = async (d, sel) =>", 'reAt(d, "button.dc-ed")', 'reAt(d, "select.dc-k")', 'class: "dc-mv", role: "status"',
                  "ok = hit || clEd.has(r.d)", '"fiche ouverte gardée", "fiches ouvertes gardées"', "clK = k; clAt.clear(); re();",
                  'L.filter((d) => d.file && !d.missing).length, "fichier rangé", "fichiers rangés"', "const live = (d) => !!(d.link && refGo(d.link));",
                  '"Rattachements retirés ou inconnus" : "Rattachement retiré ou inconnu"',
                  'class: "bl-yw"', 'class: "bl-scr"', '"aria-label": "Ouvrir le bilan annuel " + y', "dans la colonne « Bilan annuel »",
                  ".bl-ytab td.bl-amt { min-width:104px; }", ".bl-ytab tbody th, .bl-ytab tfoot th, .bl-ytab thead th:first-child { position:sticky; left:0; z-index:1; }",
                  "@container (max-width:600px) { .bl-scr { display:block; } }"):
            self.assertIn(v, page)
        for old in ("L.filter((d) => d.file).length", "min-width:170px", '" sans montant écrit)"'):
            self.assertNotIn(old, page)
        docs = page[page.index("  const viewDocs = () => {"):page.index("  const viewBilan = () => {")]
        bil = page[page.index("  const viewBilan = () => {"):page.index("  const viewAnnuel = () => {")]
        self.assertNotIn("api(", docs)                         # l'onglet n'appelle rien lui-même : envoi, aperçu, ouverture et enregistrement restent ceux du lot G137
        self.assertNotIn("api(", bil)                          # les bilans viennent toujours de /api/bilan, demandé par renderSuivi
        self.assertEqual(page.count('api("/api/bilan", pay)'), 1)
        for old in ('class: "ph-tab', 'class: "ph-empty"', "cb-hero2"):   # plus de tableau gris ni de bandeau de l'ancien dessin dans ces deux onglets
            self.assertNotIn(old, docs + bil)
        for w in ("—", "vivant", "mort"):                      # ni tiret long dans les textes ajoutés aux documents, ni « vivants / morts »
            self.assertNotIn(w, docs)
        css = page[page.index("lot G155 (30/12), 2e partie"):page.index("lot G155 (30/12), 2e partie") + 6000]
        css = css[:css.index("@media (max-width:560px)")]
        for line in css.splitlines()[2:]:                      # boutons : toujours sous « #view-suivi » (« .hm:not(#app-frame) button » a la force d'un id)
            for rule in line.split("}"):
                sel = rule.split("{")[0].strip()
                if "button" in sel:
                    self.assertTrue(all(x.strip().startswith("#view-suivi ") for x in re.split(r",(?![^(]*\))", sel)), sel)

    def test_phone_package_leaves_out_protected_list(self):
        """La liste de la Flore forestière française (usage personnel) ne part pas sur le téléphone."""
        page = open(s.PAGE, encoding="utf-8").read()
        a = page.index("function phoneSpecies"), page.index("function readReleve")
        self.assertNotIn("flore.ref", page[a[0]:a[1]])
        self.assertIn("S.flore.groups", page[a[0]:a[1]])


class TerrainAppTests(unittest.TestCase):
    """Appli terrain du téléphone (lot G29) : fichiers propres, sans adresse extérieure, conversion GPS vérifiée."""
    D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "terrain_app")

    def read(self, n):
        with open(os.path.join(self.D, n), encoding="utf-8") as fh:
            return fh.read()

    def test_files_offline_and_cached(self):
        sw = self.read("sw.js")
        for n in ("index.html", "app.js", "l93.js", "manifest.webmanifest", "icone-180.png", "icone-192.png", "icone-512.png",
                  "foret.jpg", "grumes.jpg"):                                    # lot G152 : photos de l'accueil, sinon la version ne s'installe pas
            self.assertTrue(os.path.exists(os.path.join(self.D, n)), n)
            self.assertIn('"./' + n + '"', sw)                                  # gardé pour marcher sans réseau
        for n in ("index.html", "app.js", "l93.js", "sw.js"):
            txt = self.read(n).replace("http://www.w3.org/2000/svg", "")
            if n == "app.js":                      # lot G45 : une seule adresse http, celle du PC sur le réseau local
                self.assertEqual(txt.count("http://"), 1)
                self.assertIn('const LAN_HTTP = "http://";', txt)
                self.assertIn(".filter(isLan)", txt)
                txt = txt.replace('const LAN_HTTP = "http://";', "")
            self.assertNotIn("http://", txt, n)
            self.assertNotIn("https://", txt, n)
        self.assertIn("default-src 'self'", self.read("index.html"))
        self.assertEqual(json.loads(self.read("manifest.webmanifest"))["display"], "standalone")
        app = self.read("app.js")
        for v in ("psg-terrain-paquet/1", "psg-terrain-releve/1", "watchPosition", "L93.toL93", "navigator.storage.persist",
                  "function recsFor", "function openFlora", "wakeLock", "controllerchange", "flora_units",
                  "function homeView", "function openForest", "function removeForest", '"releves:" + CUR', '"paquet:" + id',
                  "function nearPlot", "P.plots.radius_m", "p.plan = tq.id", "function planDone", "Surface conservée", "function plotR", "Rayon de la placette (m)", "function guideView", "function startCompass", "webkitCompassHeading", "function gpsAverage", "Moyenne sur 30 s", "navigator.vibrate", "data-rec\": \"plan:", "function traceAdd", "trace:\" + CUR", "Effacer la trace",
                  "function renderView", "function finishPlot", "Effacement impossible pour l'instant",   # version 14 (lot G100)
                  "function loadPhotos", "const photosOut", "solbrouillon:", "function gpsStop", "function pairForm", "Annuler"):   # version 15 (G101)
            self.assertIn(v, app)
        self.assertNotIn("prompt(", app)                                    # version 15 : plus de fenêtre de saisie
        for v in ():   # placettes prévues (G36)
            self.assertIn(v, app)

    def test_lambert93_against_proj(self):
        """Points de contrôle calculés avec PROJ 9.8.1 (EPSG:4171 vers EPSG:2154) ; écart toléré 1 mm."""
        import shutil
        import subprocess
        node = shutil.which("node")
        if not node:
            self.skipTest("node absent : conversion non vérifiée ici")
        pts = [(46.5, 3, 700000.000, 6600000.000), (46.85, 4.35, 802861.590, 6639750.176), (43.3, 5.37, 892394.777, 6247424.646),
               (48.85, 2.35, 652301.565, 6861302.726), (50.95, 1.85, 619017.170, 7095479.908), (42.7, 9.45, 1228546.045, 6199420.644),
               (48.39, -4.49, 146341.347, 6836245.404), (46.8432, 4.3361, 801815.376, 6638977.034)]
        js = ("const vm=require('vm'),fs=require('fs');const c={};vm.runInNewContext(fs.readFileSync(process.argv[1],'utf8'),c);"
              "console.log(JSON.stringify(JSON.parse(process.argv[2]).map(p=>c.L93.toL93(p[0],p[1]))))")
        out = subprocess.run([node, "-e", js, os.path.join(self.D, "l93.js"), json.dumps(pts)], capture_output=True, text=True,
                             timeout=60, check=True, cwd=self.D).stdout
        for (lat, lon, x, y), (gx, gy) in zip(pts, json.loads(out)):
            self.assertAlmostEqual(gx, x, delta=0.001, msg=f"{lat},{lon}")
            self.assertAlmostEqual(gy, y, delta=0.001, msg=f"{lat},{lon}")


class WorkDoubles(unittest.TestCase):
    def test_g67_doublons_de_travaux(self) -> None:
        """Lot G67 : un seul signalement par ligne générale ; natures distinctes non signalées."""
        rows = [{"row": "Travaux 1", "unit": "2-T2", "year": 2029, "work": "Dégagement"},
                {"row": "Travaux 2", "unit": "2-T2", "year": 2029, "work": "Dégagement de plantation"},
                {"row": "Travaux 3", "unit": "2-T2", "year": 2029, "work": "Dégagement de régénération"},
                {"row": "Travaux 4", "unit": "2-T2", "year": 2030, "work": "Dégagement"},
                {"row": "Travaux 5", "unit": "3-T3", "year": 2029, "work": "Dégagement"},
                {"row": "Travaux 6", "unit": "2-T2", "year": 2028, "work": "Dégagements régénération naturelle"},
                {"row": "Travaux 7", "unit": "2-T2", "year": 2028, "work": "Dégagement de régénération"}]
        got = dict(s.work_doubles(rows))
        self.assertEqual(sorted(got), ["Travaux 1", "Travaux 7"])
        self.assertIn("Travaux 2", got["Travaux 1"])
        self.assertIn("Travaux 3", got["Travaux 1"])


if __name__ == "__main__":
    unittest.main()


class SouhaitsFeuilleG59(unittest.TestCase):
    def test_aller_retour_feuille_souhaits(self):
        import psg_form as pf
        d = tempfile.mkdtemp()
        try:
            p = os.path.join(d, "f.xlsx")
            pf.write_form(p, [], "essai", wishes=[{"unit": "A", "works": "dégagement", "works_when": "2030"}])
            self.assertEqual(pf.read_wishes(p)["A"]["works_when"], "2030")
            q = os.path.join(d, "g.xlsx")
            pf.write_form(q, [], "essai")
            self.assertEqual(pf.read_wishes(q), {})
            r = os.path.join(d, "h.xlsx")                                  # lot G72 : colonnes finales ajoutées
            pf.write_form(r, [], "essai", wishes=[{"unit": "A", "aims": "favoriser le chêne", "rotation": "8 à 10",
                                                   "diameters": "chêne 60 cm"}])
            self.assertEqual({k: pf.read_wishes(r)["A"][k] for k in ("aims", "rotation", "diameters")},
                             {"aims": "favoriser le chêne", "rotation": "8 à 10", "diameters": "chêne 60 cm"})
            old = pf.SH_COLS                                               # fiche d'avant G72 : toujours lisible
            try:
                pf.SH_COLS = old[:-pf.SH_OPTIONAL]
                t = os.path.join(d, "old.xlsx")
                pf.write_form(t, [], "essai", wishes=[{"unit": "A", "works": "dégagement"}])
            finally:
                pf.SH_COLS = old
            self.assertEqual(pf.read_wishes(t)["A"]["works"], "dégagement")
            self.assertEqual(pf.read_wishes(t)["A"]["aims"], "")
        finally:
            __import__("shutil").rmtree(d)


class SouhaitsLignesG60(unittest.TestCase):
    def test_calendrier_sans_interpretation(self):
        import psg_form as pf
        L = [{"unit": "A", "kind": "coupe", "nature": "Coupe de régénération", "start": "2027", "rate": "60"},
             {"unit": "A", "kind": "travaux", "nature": "Dégagement de régénération", "after_cut": "1", "years": "3"},
             {"unit": "B", "kind": "coupe", "nature": "Coupe jardinatoire", "start": "2027", "every": "11"},
             {"unit": "B", "kind": "travaux", "nature": "Enrichissement", "start": "2028"},
             {"unit": "C", "kind": "travaux", "nature": "Dépressage", "after_cut": "2"}]
        cuts, works, errs = pf.wish_schedule(L, 2027, 2047)
        self.assertEqual([(c["unit"], c["year"]) for c in cuts], [("A", 2027), ("B", 2027), ("B", 2038)])
        self.assertEqual([w["year"] for w in works if w["unit"] == "A"], [2028, 2029, 2030])
        self.assertEqual([w["year"] for w in works if w["unit"] == "B"], [2028])
        self.assertEqual(errs, ["ligne 5 : « après chaque coupe » mais aucune coupe sur C (ni souhaitée ni au programme)"])
        _, w2, e3 = pf.wish_schedule(L[4:], 2027, 2047, [{"unit": "C", "year": "2030"}])     # G61 : coupes du programme
        self.assertEqual(([w["year"] for w in w2], e3), ([2032], []))
        _, _, e2 = pf.wish_schedule([{"unit": "A", "kind": "coupe", "nature": "x", "start": "vers 2030"}], 2027, 2047)
        self.assertIn("n'est pas un nombre entier", e2[0])

    def test_feuille_aller_retour(self):
        import psg_form as pf
        d = tempfile.mkdtemp()
        try:
            p = os.path.join(d, "f.xlsx")
            pf.write_form(p, [], "essai", wish_lines=[{"unit": "A", "kind": "coupe", "nature": "Coupe rase", "start": "2030"}])
            self.assertEqual(pf.read_wish_lines(p)[0]["start"], "2030")
        finally:
            __import__("shutil").rmtree(d)
