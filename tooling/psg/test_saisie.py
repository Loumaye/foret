"""Tests des écrans de saisie (lot G9a). Usage : cd tooling/psg && python -m unittest test_saisie"""
from __future__ import annotations

import hashlib
import http.client
import json
import os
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
        self.assertEqual(st["itineraries"]["1-T1"]["itineraire"], "1.1")
        self.assertEqual(st["itineraries"]["1-T2"]["itineraire"], "")
        self.assertEqual(len(st["cuts"]), 1)
        self.assertEqual(st["works"][0]["work"], "Dépressage")
        self.assertIn("1.1", st["lists"]["itineraire"])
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
        self.assertEqual(self.req("GET", "/api/state", headers={"X-Saisie-Jeton": self.httpd.token}, host="evil.example")[0], 403)
        st, data, _ = self.req("GET", "/api/state", headers={"X-Saisie-Jeton": self.httpd.token})
        self.assertEqual(st, 200)
        self.assertEqual(json.loads(data)["form"], "fiche.xlsx")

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


class PageTests(unittest.TestCase):
    def test_page_is_offline(self):
        page = open(s.PAGE, encoding="utf-8").read()
        for bad in ("http://", "https://", "//cdn", "@import", "<link", "src="):
            self.assertNotIn(bad, page)
        self.assertEqual(page.count("__JETON__"), 1)


if __name__ == "__main__":
    unittest.main()
