"""Tests du lot G45 : échanges téléphone ↔ PC par le Wi-Fi (reception.py)."""
import json
import os
import tempfile
import threading
import unittest
import urllib.error
import urllib.parse
import urllib.request

import reception
import saisie


class FakeSession:
    import_releve = saisie.Session.import_releve

    def __init__(self, folder, name="Bois test"):
        self.form = os.path.join(folder, "fiche.xlsx")
        self.recon = {"property": {"name": name}}


def releve(rid, plots, flora=()):
    return {"format": saisie.RELEVE_FORMAT, "id": rid, "property": "Bois test", "exported": "2026-12-12T16:00:00Z",
            "placettes": [{"id": p, "n": str(i + 1), "unit": "1-T1", "counts": {"Chêne": {"30": 2}}} for i, p in enumerate(plots)],
            "flora": [{"id": f, "species": "Houx", "unit": "1-T1"} for f in flora], "soil": [], "photos": []}


class PairingTests(unittest.TestCase):
    def test_code_created_once_and_kept(self):
        with tempfile.TemporaryDirectory() as d:
            a = reception.pairing(d)["code"]
            self.assertGreaterEqual(len(a), 16)
            self.assertEqual(reception.pairing(d)["code"], a)

    def test_addresses_are_not_loopback(self):
        self.assertTrue(all(not a.startswith("127.") for a in reception.local_addresses()))


class StoreTests(unittest.TestCase):
    def test_resend_replaces_and_keeps_old_copy(self):
        with tempfile.TemporaryDirectory() as d:
            se = FakeSession(d)
            r1 = reception.store_synced(se, releve("2026-12-12-abcd1", ["p1"]))
            self.assertEqual((r1["placettes"], r1["skipped"], r1["replaced"]), (1, 0, False))
            self.assertTrue(reception.store_synced(se, releve("2026-12-12-abcd1", ["p1"]))["already"])     # rien de neuf
            r3 = reception.store_synced(se, releve("2026-12-12-abcd1", ["p1", "p2"], ["f1"]))
            self.assertEqual((r3["placettes"], r3["flora"], r3["replaced"]), (2, 1, True))
            base = os.path.join(d, "releves-terrain")
            self.assertEqual(len(os.listdir(os.path.join(base, ".anciens"))), 1)                    # ancienne copie gardée
            self.assertTrue(os.path.isfile(os.path.join(base, "2026-12-12-abcd1", "recu-wifi.json")))
            got = reception.received(se)
            self.assertEqual([(x["id"], x["placettes"], x["wifi"]) for x in got], [("2026-12-12-abcd1", 2, True)])
            self.assertEqual(len(reception.read_received(se, "2026-12-12-abcd1")["rel"]["placettes"]), 2)

    def test_pending_flora_until_added_to_the_form(self):
        """Lot G82 : une espèce reçue reste « à ajouter » tant que la fiche n'a pas sa ligne (réf. téléphone)."""
        with tempfile.TemporaryDirectory() as d:
            se = FakeSession(d)
            reception.store_synced(se, releve("2026-12-14-flor1", [], ["f1", "f2"]))
            x = reception.received(se)[0]
            self.assertEqual((x["pending_flora"], x["pending_soil"]), (2, 0))
            se.flora = [{"species": "Houx", "obs": "GPS 1 ; 2 ; réf. téléphone f1"}]
            self.assertEqual(reception.received(se)[0]["pending_flora"], 1)

    def test_plots_listed_once_as_entered(self):
        with tempfile.TemporaryDirectory() as d:
            se = FakeSession(d)
            se.import_releve(releve("2026-12-12-fich1", ["p1"]))
            reception.store_synced(se, releve("2026-12-12-wifi1", ["p1", "p2"]))
            got = reception.plots(se)
            self.assertEqual(sorted(p["id"] for p in got["plots"]), ["p1", "p2"])          # p1 une seule fois
            self.assertEqual(got["plots"][0]["counts"], {"Chêne": {"30": 2}})                 # tel que saisi
            self.assertEqual(got["releves"], 2)

    def test_items_already_imported_by_file_are_not_doubled(self):
        with tempfile.TemporaryDirectory() as d:
            se = FakeSession(d)
            se.import_releve(releve("2026-12-12-fich1", ["p1", "p2"]))                       # import par fichier
            r = reception.store_synced(se, releve("2026-12-12-wifi1", ["p1", "p2", "p3"]))
            self.assertEqual((r["placettes"], r["skipped"]), (1, 2))
            self.assertEqual(sorted(x["id"] for x in reception.received(se)), ["2026-12-12-fich1", "2026-12-12-wifi1"])


class RelaisTests(unittest.TestCase):
    APP = "https://loumaye.github.io/foret/"

    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        main = type("Main", (), {})()
        main.lock, main.session = threading.Lock(), FakeSession(self.tmp.name)
        self.main = main
        self.httpd = reception.start(main, self.tmp.name, 0)
        self.base = f"http://127.0.0.1:{self.httpd.server_address[1]}"
        self.code = main.relais["code"]

    def tearDown(self):
        self.httpd.shutdown()
        self.httpd.server_close()
        self.tmp.cleanup()

    def post(self, path, **fields):
        fields.setdefault("code", self.code)
        fields.setdefault("retour", self.APP)
        req = urllib.request.Request(self.base + path, data=urllib.parse.urlencode(fields).encode("utf-8"),
                                     headers={"Content-Type": "application/x-www-form-urlencoded"})
        try:
            with urllib.request.urlopen(req, timeout=10) as r:
                return r.status, r.read().decode("utf-8"), r.headers.get("Content-Security-Policy", "")
        except urllib.error.HTTPError as e:
            return e.code, e.read().decode("utf-8"), e.headers.get("Content-Security-Policy", "")

    def test_releve_received_and_phone_sent_back(self):
        st, page, _ = self.post("/recevoir", foret="bois-test", releve=json.dumps(releve("2026-12-12-abcd1", ["p1"])))
        self.assertEqual(st, 200)
        self.assertIn(self.APP + "#recu=bois-test&amp;p=1", page)                    # retour à l'appli avec le résultat
        self.assertNotIn(self.tmp.name, page)                                        # le chemin du PC ne part pas au téléphone
        self.assertEqual(self.main.inbox_seq, 1)
        st, page, _ = self.post("/recevoir", foret="bois-test", releve=json.dumps(releve("2026-12-12-abcd1", ["p1"])))
        self.assertIn("deja=1", page)

    def test_refusals(self):
        st, page, _ = self.post("/recevoir", code="faux", releve="{}")
        self.assertEqual(st, 403)
        self.assertIn("#refus=", page)
        other = dict(releve("2026-12-12-abcd2", ["p9"]), property="Autre forêt")
        self.assertEqual(self.post("/recevoir", releve=json.dumps(other))[0], 409)
        st, page, _ = self.post("/recevoir", retour="javascript:alert(1)", releve="x")
        self.assertNotIn("javascript:", page)                                        # retour douteux : pas de lien

    def test_refusals_get(self):
        try:
            urllib.request.urlopen(self.base + "/api/state", timeout=10)
            self.fail("404 attendu")
        except urllib.error.HTTPError as e:
            self.assertEqual(e.code, 404)

    def test_package_sent_to_app_service_worker(self):
        self.assertEqual(self.post("/envoyer-foret")[0], 404)                           # pas encore préparé
        with open(os.path.join(self.tmp.name, reception.PAQUET), "w", encoding="utf-8") as fh:
            json.dump({"format": "psg-terrain-paquet/1", "property": "Bois test", "x": "<b>&"}, fh)
        self.assertEqual(self.post("/envoyer-foret", code="faux")[0], 403)
        self.assertEqual(self.post("/envoyer-foret", attendu="Autre")[0], 409)
        self.assertEqual(self.post("/envoyer-foret", retour="http://exemple.fr/")[0], 400)
        st, page, csp = self.post("/envoyer-foret", attendu="Bois test")
        self.assertEqual(st, 200)
        self.assertIn('action="https://loumaye.github.io/foret/recevoir-paquet"', page)
        self.assertIn("form-action https://loumaye.github.io", csp)
        self.assertIn("&lt;b&gt;&amp;", page)                                         # paquet échappé dans la page


class FolderTests(unittest.TestCase):
    """Lot G70 : relevés déposés dans un dossier partagé (OneDrive), repris seuls par le PC."""
    def test_folder_import_newest_kept_other_forest_waits(self):
        with tempfile.TemporaryDirectory() as d:
            main = type("Main", (), {})()
            main.lock, main.session = threading.Lock(), FakeSession(d)
            fold = os.path.join(d, "Relevés PSG")
            os.makedirs(fold)
            w = lambda name, rel: json.dump(rel, open(os.path.join(fold, name), "w", encoding="utf-8"))
            new = dict(releve("2026-12-13-sync1", ["p1", "p2"]), exported="2026-12-13T15:00:00Z")
            old = dict(releve("2026-12-13-sync1", ["p1"]), exported="2026-12-13T14:00:00Z")
            w("b-new.json", new)
            w("c-autre.json", dict(new, property="Autre bois"))
            open(os.path.join(fold, "d-note.json"), "w").write("pas du json")
            ev = {x["file"]: x for x in reception.scan_folder(main, fold)}
            self.assertEqual(ev["b-new.json"]["status"], "importé")
            self.assertIn("2 placette(s)", ev["b-new.json"]["text"])
            self.assertEqual((ev["c-autre.json"]["status"], ev["d-note.json"]["status"]), ("attente", "illisible"))
            self.assertTrue(os.path.isfile(os.path.join(fold, "importés", "b-new.json")))   # rangé, jamais effacé
            self.assertTrue(os.path.isfile(os.path.join(fold, "c-autre.json")))
            w("a-old.json", old)                                  # copie plus ancienne arrivée après : rangée sans être reprise
            ev2 = {x["file"]: x for x in reception.scan_folder(main, fold)}
            self.assertIn("plus ancienne", ev2["a-old.json"]["text"])
            self.assertNotIn("c-autre.json", ev2)                 # signalé une seule fois
            self.assertEqual(reception.received(main.session)[0]["placettes"], 2)
            self.assertEqual(main.inbox_seq, 1)
            json.dump(dict(new, exported="2026-12-13T16:00:00Z", placettes=new["placettes"] + [dict(new["placettes"][0], id="p3")]),
                      open(os.path.join(d, "releve-bois-test-x.json"), "w", encoding="utf-8"))     # posé à la racine par erreur
            open(os.path.join(d, "autre.json"), "w").write("{}")                              # autre fichier de la racine : ignoré
            ev3 = {x["file"]: x for x in reception.scan_folder(main, fold, (d,))}
            self.assertEqual(ev3["releve-bois-test-x.json"]["status"], "importé")
            self.assertNotIn("autre.json", ev3)
            self.assertTrue(os.path.isfile(os.path.join(fold, "importés", "releve-bois-test-x.json")))


class PageMarkers(unittest.TestCase):
    def test_pages_wired(self):
        page = open(os.path.join(os.path.dirname(__file__), "saisie.html"), encoding="utf-8").read()
        for m in ("/api/terrain/reception", "/api/terrain/paquet", "function receptionBox", "function reviewReleve", "Réception par le Wi-Fi", "function renderPlc", "/api/terrain/placettes", 'data-view="plc"', "Placettes relevées", "Placette à zéro tige"):
            self.assertIn(m, page)
        app = open(os.path.join(os.path.dirname(__file__), "terrain_app", "app.js"), encoding="utf-8").read()
        for m in ("function postToPC", "Envoyer au PC par le Wi-Fi", "function pairPC", "R.syncId", "Mettre à jour cette forêt depuis le PC (Wi-Fi)",
                  "function backFromPC", "function paquetFromPC", '"/recevoir"', '"/envoyer-foret"', "Fichier à envoyer : environ", "Déjà notées sur le téléphone dans",
                  "function planCount", "function netText", "Continuer dans cette forêt", "tout voir ("):   # version 17 (G103)
            self.assertIn(m, app)
        sw = open(os.path.join(os.path.dirname(__file__), "terrain_app", "sw.js"), encoding="utf-8").read()
        for m in ('"/recevoir-paquet"', '"psg-recu"', "Response.redirect", "psg-terrain-v17"):
            self.assertIn(m, sw)


if __name__ == "__main__":
    unittest.main()
