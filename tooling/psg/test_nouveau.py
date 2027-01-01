"""Tests du lot PSG-G32 : écran « Nouveau PSG » et plusieurs PSG sur le PC (sans réseau : services publics simulés)."""
from __future__ import annotations

import http.client
import json
import os
import sys
import tempfile
import threading
import unittest
import urllib.parse
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import nouveau as nv  # noqa: E402
import saisie as s  # noqa: E402


def square(x0, y0, side=100.0):
    """Parcelle carrée en Lambert-93, rendue comme l'API Carto (degrés)."""
    lam = nv.lambert()
    ring = [lam.inverse(x, y) for x, y in ((x0, y0), (x0 + side, y0), (x0 + side, y0 + side), (x0, y0 + side), (x0, y0))]
    return [[[list(p) for p in ring]]]


def fc(num="0113", sec="0C", x0=824000.0, y0=6631700.0, cont=10000, dep="71", insee="71115"):
    return {"type": "FeatureCollection", "features": [{"type": "Feature", "geometry": {"type": "MultiPolygon", "coordinates": square(x0, y0)},
            "properties": {"numero": num, "section": sec, "code_dep": dep, "nom_com": "Commune d'essai", "code_com": insee[2:],
                           "com_abs": "000", "contenance": cont, "code_insee": insee}}]}


def square_l93(x0=824000.0, y0=6631700.0, side=100.0):
    return [[x0, y0], [x0 + side, y0], [x0 + side, y0 + side], [x0, y0 + side], [x0, y0]]


def parcel(**k):
    p = nv._parcel(fc(**k))
    p["wooded_ha"] = p["contenance_m2"] / 10000
    return p


def spec(**k):
    d = {"name": "Bois d'essai", "start": 2027, "end": 2046, "method": "placettes", "training": True,
         "parcels": [parcel(), parcel(num="0114", x0=824100.0)]}
    d.update(k)
    return d


class LambertTests(unittest.TestCase):
    def test_round_trip_and_reference_point(self):
        lam = nv.lambert()
        x, y = lam.forward(4.62634028142829, 46.77421190490342)       # centre de 1-T3, valeur PROJ du lot G29
        self.assertAlmostEqual(x, 824087.63, delta=0.02)
        self.assertAlmostEqual(y, 6631731.52, delta=0.02)
        lon, lat = lam.inverse(x, y)
        self.assertAlmostEqual(lon, 4.62634028142829, places=8)
        self.assertAlmostEqual(lat, 46.77421190490342, places=8)


class SearchTests(unittest.TestCase):
    def test_norm_ref(self):
        self.assertEqual(nv.norm_ref("c", "113"), ("0C", "0113"))
        self.assertEqual(nv.norm_ref("AB", "7"), ("AB", "0007"))
        for sec, num in (("", "1"), ("ABC", "1"), ("A", ""), ("A", "12345"), ("A", "1a")):
            with self.assertRaises(nv.NouveauError):
                nv.norm_ref(sec, num)

    def test_parcel_by_ref_and_at_point(self):
        urls = []

        def fetch(url):
            urls.append(url)
            return json.dumps(fc()).encode(), "application/json"
        p = nv.parcel_by_ref("71115", "c", "113", fetch)
        q = urllib.parse.parse_qs(urls[0].split("?", 1)[1])
        self.assertEqual((q["code_insee"], q["section"], q["numero"]), (["71115"], ["0C"], ["0113"]))
        self.assertEqual((p["label"], p["contenance_m2"], p["id"]), ("C 113", 10000, "71115-0C-0113"))
        xs = [pt[0] for pt in p["l93"][0][0]]
        self.assertAlmostEqual(min(xs), 824000.0, delta=0.02)
        nv.parcel_at(824050, 6631750, fetch)
        g = json.loads(urllib.parse.parse_qs(urls[1].split("?", 1)[1])["geom"][0])
        self.assertEqual(g["type"], "Point")
        with self.assertRaises(nv.NouveauError):
            nv.parcel_by_ref("", "C", "1", fetch)                       # commune d'abord
        with self.assertRaises(nv.NouveauError):
            nv.parcel_at(10, 10, fetch)                                  # hors de France
        with self.assertRaises(nv.NouveauError):
            nv.parcel_by_ref("71115", "C", "1", lambda u: (b'{"features": []}', "application/json"))

    def test_find_commune(self):
        seen = []

        def fetch(url):
            seen.append(url)
            return json.dumps([{"code": "71426", "nom": "Sainte-Hélène", "codeDepartement": "71",
                                "centre": {"type": "Point", "coordinates": [4.6263, 46.7742]}}]).encode(), "application/json"
        c = nv.find_commune("Sainte-Hél", fetch)
        self.assertEqual((c[0]["insee"], c[0]["dep"]), ("71426", "71"))
        self.assertAlmostEqual(c[0]["x"], 824085, delta=5)
        self.assertIn("nom=Sainte-H", seen[0])
        nv.find_commune("71426", fetch)
        self.assertIn("code=71426", seen[1])
        self.assertEqual(nv.find_commune("a", fetch), [])


class CreateTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = os.path.join(self.tmp.name, "data")

    def tearDown(self):
        self.tmp.cleanup()

    def test_refusals(self):
        for bad in (spec(name=""), spec(start=2046, end=2027), spec(start="x"), spec(method="?"), spec(parcels=[]),
                    spec(parcels=[parcel(), parcel()])):
            with self.assertRaises(nv.NouveauError):
                nv.check_spec(bad)
        p = parcel()
        p["wooded_ha"] = 1.5                                             # plus que la contenance (1 ha)
        with self.assertRaises(nv.NouveauError):
            nv.check_spec(spec(parcels=[p]))

    def test_create_writes_forest_and_never_overwrites(self):
        sp = spec()
        sp["parcels"][1]["wooded_ha"] = 0.6                              # déclaration : parcelle en partie boisée
        r = nv.create(sp, root=self.root)
        f = r["folder"]
        self.assertEqual(sorted(os.listdir(os.path.join(f, "parcelles"))), ["parc_71115_0C_0113.json", "parc_71115_0C_0114.json"])
        rec = json.load(open(os.path.join(f, "reconstruction.json"), encoding="utf-8"))
        self.assertEqual(rec["property"]["name"], "Bois d'essai")
        self.assertEqual((rec["property"]["psg_start"], rec["property"]["psg_end"]), ("2027-01-01", "2046-12-31"))
        self.assertEqual(rec["property"]["area_psg_declared_ha"], 1.6)
        self.assertEqual(rec["property"]["area_cadastral_declared_ha"], 2.0)
        self.assertEqual(rec["owner"], [])                                # propriétaire laissé anonyme
        self.assertEqual([(u["code"], u["stand_type_code"], u["area_declared_ha"]) for u in rec["units"]], [("1", None, 1.6)])
        self.assertEqual([c["area_wooded_declared_ha"] for c in rec["cadastral"]], [1.0, 0.6])
        uni = json.load(open(os.path.join(f, "unites_L93.geojson"), encoding="utf-8"))
        self.assertEqual(len(uni["features"]), 1)
        self.assertEqual(len(uni["features"][0]["geometry"]["coordinates"]), 2)
        decl = json.load(open(os.path.join(f, "nouveau.json"), encoding="utf-8"))
        self.assertEqual((decl["inventory_method"], decl["training"], decl["owner"]), ("placettes", True, "laissé anonyme"))
        with self.assertRaises(nv.NouveauError):
            nv.create(sp, root=self.root)

    def test_steps_without_reference_data_and_form(self):
        r = nv.create(spec(parcels=[parcel(dep="99", insee="99001")]), root=self.root)
        for step in ("geologie", "climat"):
            res = nv.run_step(r["folder"], step)
            self.assertEqual(res["status"], "a_completer")
            self.assertIn("99", res["detail"])
        res = nv.run_step(r["folder"], "fiche")
        self.assertEqual(res["status"], "fait", res)
        self.assertNotIn("Bourgogne", res["detail"])                     # département inconnu : rien à signaler
        other = nv.create(spec(name="Bois de Corrèze", parcels=[parcel(dep="19", insee="19031")]), root=os.path.join(self.root, "ailleurs"))
        res = nv.run_step(other["folder"], "fiche")
        self.assertEqual(res["status"], "fait", res)
        self.assertIn("les règles de Bourgogne-Franche-Comté ne sont pas appliquées", res["detail"])   # lot G185
        landes = nv.create(spec(name="Bois des Landes", parcels=[parcel(dep="40", insee="40060")]), root=os.path.join(self.root, "landes"))
        res = nv.run_step(landes["folder"], "fiche")                       # lot G186 : les Landes ont leur lot de règles
        self.assertEqual(res["status"], "fait", res)
        self.assertIn("non relues par le propriétaire", res["detail"])
        self.assertNotIn("ne sont pas appliquées", res["detail"])
        cfg_path = os.path.join(r["folder"], "saisie.json")
        cfg = json.load(open(cfg_path, encoding="utf-8"))
        self.assertNotIn("--inventory", cfg["build"])
        man = json.load(open(os.path.join(nv.ROOT, cfg["manifest"]), encoding="utf-8"))
        self.assertIsNone(man["inventory_run"])
        docx = os.path.join(nv.ROOT, cfg["manifest"]).replace("_manifest.json", ".docx")
        txt = zipfile.ZipFile(docx).read("word/document.xml").decode("utf-8")
        self.assertIn("Inventaire : pas encore fait", txt)
        self.assertIn("Types de peuplement : pas encore distingués", txt)
        lst = nv.load_list(os.path.join(self.root, "psg-liste.json"))
        self.assertEqual([(x["property"], x["training"]) for x in lst], [("Bois d'essai", True)])
        cwd = os.getcwd()
        os.chdir(nv.ROOT)
        try:
            st = s.open_config(os.path.relpath(cfg_path, nv.ROOT)).state()   # chemins relatifs à la racine du dépôt
        finally:
            os.chdir(cwd)
        self.assertEqual((st["property"], st["period"], [u["code"] for u in st["units"]], st["can_build"]),
                         ("Bois d'essai", [2027, 2046], ["1"], True))
        with self.assertRaises(nv.NouveauError):
            nv.run_step(r["folder"], "inconnue")


class HttpTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        import test_saisie as ts
        cls.tmp = tempfile.TemporaryDirectory()
        form, mp, build = ts.make_forest(cls.tmp.name)
        cls.data = os.path.join(cls.tmp.name, "data")
        os.makedirs(cls.data)
        cls.httpd = s.make_server(s.Session(form, mp, build), 0, "actuelle/saisie.json", cls.data)
        cls.httpd.fetch = lambda url: (json.dumps(fc()).encode(), "application/json")
        cls.httpd.RequestHandlerClass = type("Quiet", (s.Handler,), {"log_message": lambda *a: None})
        cls.port = cls.httpd.server_address[1]
        threading.Thread(target=cls.httpd.serve_forever, daemon=True).start()

    @classmethod
    def tearDownClass(cls):
        cls.httpd.shutdown()
        cls.httpd.server_close()
        cls.tmp.cleanup()

    def req(self, method, path, body=None, token=True):
        c = http.client.HTTPConnection("127.0.0.1", self.port, timeout=60)
        hd = {"Host": f"127.0.0.1:{self.port}", "Content-Type": "application/json"}
        if token:
            hd["X-Saisie-Jeton"] = self.httpd.token
        c.request(method, path, body=None if body is None else json.dumps(body), headers=hd)
        r = c.getresponse()
        data = json.loads(r.read() or b"{}")
        c.close()
        return r.status, data

    def test_routes_need_token(self):
        for path in ("/api/psg/liste", "/api/nouveau/commune?q=ab", "/api/nouveau/parcelle?insee=71115&section=C&numero=1"):
            self.assertEqual(self.req("GET", path, token=False)[0], 403, path)
        for path in ("/api/psg/ouvrir", "/api/nouveau/creer", "/api/nouveau/etape"):
            self.assertEqual(self.req("POST", path, {}, token=False)[0], 403, path)

    def test_parcel_and_refusals(self):
        st, p = self.req("GET", "/api/nouveau/parcelle?insee=71115&section=C&numero=113")
        self.assertEqual((st, p["label"]), (200, "C 113"))
        self.assertEqual(self.req("GET", "/api/nouveau/parcelle?insee=71115&section=C&numero=x")[0], 400)
        self.assertEqual(self.req("POST", "/api/nouveau/creer", {"name": ""})[0], 400)
        self.assertEqual(self.req("POST", "/api/psg/ouvrir", {"config": "../../etc/saisie.json"})[0], 400)
        for folder in ("..", "../..", "data/../..", os.path.join(self.tmp.name)):
            self.assertEqual(self.req("POST", "/api/nouveau/etape", {"folder": folder, "step": "relief"})[0], 400, folder)

    def test_create_route_and_list(self):
        sp = spec(name="Bois route")
        st, r = self.req("POST", "/api/nouveau/creer", sp)
        self.assertEqual(st, 200, r)
        self.assertTrue(os.path.exists(os.path.join(nv.ROOT, r["folder"], "nouveau.json")))
        self.assertEqual(self.req("POST", "/api/nouveau/etape", {"folder": r["folder"], "step": "?"})[0], 400)
        st, lst = self.req("GET", "/api/psg/liste")
        self.assertEqual((st, lst["psg"]), (200, []))                    # pas de fiche : pas encore dans la liste


class UnitsTests(unittest.TestCase):
    """Lot PSG-G33 : découpage en unités et types dessiné dans l'appli."""
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = os.path.join(self.tmp.name, "data")
        self.folder = nv.create(spec(parcels=[parcel(dep="99", insee="99001"), parcel(num="0114", x0=824100.0, dep="99", insee="99001")]),
                                root=self.root)["folder"]
        self.assertEqual(nv.run_step(self.folder, "fiche")["status"], "fait")
        self.polys = nv.forest_polys(self.folder)

    def tearDown(self):
        self.tmp.cleanup()

    def units(self, t2="T2", l2="Taillis"):
        return [{"fp": "1", "type": "T1", "label": "Futaie de chêne", "polys": [self.polys[0]]},
                {"fp": "1", "type": t2, "label": l2, "polys": [self.polys[1]]}]

    def test_forest_area_and_refusals(self):
        self.assertAlmostEqual(nv.polys_area(self.polys), 20000, delta=1)
        m2 = nv.polys_area(self.polys)
        for bad in ([], [{"fp": "1", "type": "", "label": "x", "polys": [self.polys[0]]}],
                    self.units(t2="T1", l2="Autre libellé"),                       # un type, deux libellés
                    self.units()[:1],                                               # la moitié de la forêt manque
                    [dict(self.units()[0], fp="1/2")] + self.units()[1:],
                    [dict(self.units()[0], polys=[[[[0, 0], [1, 1]]]])] + self.units()[1:]):
            with self.assertRaises(nv.NouveauError):
                nv.check_units(bad, m2)
        same = nv.check_units(self.units(t2="T1", l2="Futaie de chêne"), m2)
        self.assertEqual([u["code"] for u in same], ["1-T1", "1-T1b"])

    def test_save_units_and_form(self):
        old = json.load(open(os.path.join(self.folder, "saisie.json"), encoding="utf-8"))
        cwd = os.getcwd()
        os.chdir(nv.ROOT)
        try:
            srv = type("Srv", (), {})()
            srv.config = os.path.relpath(os.path.join(self.folder, "saisie.json"), nv.ROOT)
            srv.session = s.open_config(srv.config)
            srv.data_root = os.path.dirname(os.path.dirname(self.folder))      # liste des PSG de l'essai (repères G39)
            got = s.units_get(srv)
            self.assertEqual([u["code"] for u in got["units"]], ["1"])
            self.assertEqual([p["label"] for p in got["parcels"]], ["C 113", "C 114"])     # « une unité par parcelle »
            r = s.units_save(srv, {"units": self.units()})
            st = srv.session.state()
            pg = s.plan_get(srv)                                            # plan d'inventaire (lot G36) sur cette forêt
            self.assertEqual([x["id"] for x in pg["strata"]], ["T1", "T2"])
            with self.assertRaises(s.InputError):
                s.plan_post(srv, {"params": {}})
            plan = s.plan_post(srv, {"params": {"T1": {"cv": 40, "e": 20}, "T2": {"cv": 40, "e": 20}}, "save": True, "seed": 5})
            self.assertEqual(s.plan_get(srv)["plan"]["total"], plan["total"])
        finally:
            os.chdir(cwd)
        self.assertEqual([u["code"] for u in r["units"]], ["1-T1", "1-T2"])
        self.assertTrue(r["form"].endswith("_v2.xlsx"))
        self.assertEqual(r["heights"], "")                                  # pas de dalles LiDAR dans l'essai
        self.assertEqual(sorted(u["code"] for u in st["units"]), ["1-T1", "1-T2"])
        rec = json.load(open(os.path.join(self.folder, "reconstruction.json"), encoding="utf-8"))
        self.assertEqual([(u["code"], u["stand_type_label"], u["area_declared_ha"]) for u in rec["units"]],
                         [("1-T1", "Futaie de chêne", 1.0), ("1-T2", "Taillis", 1.0)])
        self.assertEqual(rec["forest_parcels"][0]["mu_count"], 2)
        self.assertEqual([(c["number"], c["forest_parcels"]) for c in rec["cadastral"]], [("113", "1"), ("114", "1")])   # lot G104
        self.assertNotIn("NEW_FOREST_SINGLE_UNIT", [x["code"] for x in rec["findings"]])
        for f in ("reconstruction.1.json", "unites_L93.1.geojson", "saisie.1.json"):    # versions précédentes gardées
            self.assertTrue(os.path.exists(os.path.join(self.folder, f)), f)
        new = json.load(open(os.path.join(self.folder, "saisie.json"), encoding="utf-8"))
        self.assertNotEqual(new["manifest"], old["manifest"])
        docx = os.path.join(nv.ROOT, new["manifest"]).replace("_manifest.json", ".docx")
        self.assertIn("Futaie de chêne", zipfile.ZipFile(docx).read("word/document.xml").decode("utf-8"))

    def test_only_forests_created_in_app(self):
        srv = type("Srv", (), {})()
        srv.config = os.path.join(nv.ROOT, "absent.json")
        with self.assertRaises(s.InputError):
            s.units_get(srv)
        with self.assertRaises(nv.NouveauError):
            nv.save_units(self.tmp.name, self.units())


class CadastreLinkTests(unittest.TestCase):
    """Lot G104 : annexe 1, parcelle(s) forestière(s) de chaque parcelle cadastrale déduites des contours des unités."""

    def sq(self, x0, y0, x1, y1):
        return [[[[x0, y0], [x1, y0], [x1, y1], [x0, y1], [x0, y0]]]]

    def test_parcelles_forestieres_d_une_parcelle_cadastrale(self) -> None:
        cad = self.sq(800000, 6600000, 800100, 6600100)                 # 1 ha
        units = [{"fp": "1", "polys": self.sq(800000, 6600000, 800060, 6600100)},
                 {"fp": "2", "polys": self.sq(800060, 6600000, 800100, 6600100)},
                 {"fp": "3", "polys": self.sq(800100, 6600000, 800200, 6600100)}]   # à côté : pas sur la parcelle
        self.assertEqual(nv.forest_parcels_of(cad, units), ["1", "2"])
        # un débord de tracé de moins de 1 % n'est pas une partie de la parcelle
        units[1]["polys"] = self.sq(800099.5, 6600000, 800200, 6600100)
        units[0]["polys"] = self.sq(800000, 6600000, 800099.5, 6600100)
        self.assertEqual(nv.forest_parcels_of(cad, units), ["1"])
        self.assertEqual(nv.forest_parcels_of(cad, []), [])


class DrawnParcelTests(unittest.TestCase):
    """Lot PSG-G34 : parcelle découpée ou tracée à la main (maquette 9)."""
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.root = os.path.join(self.tmp.name, "data")

    def tearDown(self):
        self.tmp.cleanup()

    def specs(self):
        cut = parcel(dep="99", insee="99001")
        r = cut["l93"][0][0]
        x0, y0 = min(p[0] for p in r), min(p[1] for p in r)
        cut.update(kind="decoupe", l93=[[[[x0, y0], [x0 + 40, y0], [x0 + 40, y0 + 100], [x0, y0 + 100], [x0, y0]]]], wooded_ha=0.4)
        tr = {"kind": "trace", "label": "Bois du voisin", "insee": "99001", "commune": "Commune d'essai", "dep": "99", "wooded_ha": 0.5,
              "l93": [[[[x0 + 300, y0], [x0 + 400, y0], [x0 + 400, y0 + 50], [x0 + 300, y0 + 50], [x0 + 300, y0]]]]}
        return cut, tr

    def test_refusals(self):
        cut, tr = self.specs()
        for bad in (dict(cut, wooded_ha=0.5),                                          # plus que la partie gardée (0,4 ha)
                    dict(cut, l93=[[[[0, 0], [1, 1]]]]),
                    dict(cut, l93=[[[[x - 500, y] for x, y in cut["l93"][0][0]]]] + [[[[x + 500, y] for x, y in square_l93()]]]),
                    dict(tr, label=""), dict(tr, insee="x"), dict(tr, kind="autre")):
            with self.assertRaises(nv.NouveauError):
                nv.check_spec(spec(parcels=[bad]))

    def test_create_with_drawn_parcels(self):
        cut, tr = self.specs()
        f = nv.create(spec(parcels=[cut, tr]), root=self.root)["folder"]
        self.assertEqual(sorted(os.listdir(os.path.join(f, "parcelles"))), ["parc_99001_0C_0113.json", "parc_99001_TR_0001.json"])
        self.assertEqual(os.listdir(os.path.join(f, "parcelles-ign")), ["parc_99001_0C_0113.json"])   # contour IGN d'origine gardé
        rec = json.load(open(os.path.join(f, "reconstruction.json"), encoding="utf-8"))
        self.assertEqual([(c["section"], c["number"], c["area_cadastral_m2"], c["geometry_status"]) for c in rec["cadastral"]],
                         [("C", "113", 10000, "decoupe_utilisateur"), ("", "Bois du voisin", None, "trace_utilisateur")])
        self.assertEqual([round(c["area_drawn_m2"]) for c in rec["cadastral"]], [4000, 5000])
        self.assertEqual(rec["property"]["area_cadastral_declared_ha"], 1.0)              # la parcelle tracée n'a pas de contenance
        self.assertEqual(rec["property"]["area_psg_declared_ha"], 0.9)
        self.assertEqual(rec["findings"][0]["code"], "PARCELS_DRAWN_BY_USER")
        self.assertAlmostEqual(nv.polys_area(nv.forest_polys(f)), 9000, delta=1)          # contours dessinés, pas ceux du cadastre
        self.assertEqual(nv.run_step(f, "fiche")["status"], "fait")


class PageTests(unittest.TestCase):
    def test_page_markers(self):
        page = open(os.path.join(HERE, "saisie.html"), encoding="utf-8").read()
        for m in ("function startNew", "function renderNew", "/api/nouveau/creer", "/api/nouveau/etape", "/api/nouveau/point",
                  "w=nouveau", "/api/psg/liste", "function startUnits", "function fondLoad", "fond-st", "function nwCut", "function nwCloseDraw", "function udPerParcel", "Tracer une parcelle à la main", "function udCut", "/api/unites", 'id="view-units"', "/api/psg/ouvrir", 'id="view-new"', "jamais inventé"):
            self.assertIn(m, page, m)

    def test_units_screen_guidance(self):
        """Écran « Découper en unités » refait autour de la carte : guidage ajouté, gestes et envoi inchangés."""
        page = open(os.path.join(HERE, "saisie.html"), encoding="utf-8").read()
        a, b = page.index("const UD_I = "), page.index("function udFit()")
        blk = page[a:b]
        for m in ('reIntro(UD_I.units, "Découper en unités"', '"Comment faire"', "function udSteps", "function udWhy", "function udNext", "function udHa",
                  '"aria-current": s.cur ? "step" : null', '"aria-pressed": key.toggle ? String(!!on) : null', "outil actif",
                  'id: "ud-live", role: "status"', '"Avant d\'enregistrer"', "Ce que fera l'enregistrement :", "surface non calculable",
                  "Tracer une limite", "Annuler le tracé", "Couper ici", "Fusionner avec…", "Annuler la fusion", "Une unité par parcelle",
                  "Annuler la dernière action", "Enregistrer le découpage", 'e.key !== "Escape"',
                  # le bouton d'enregistrement garde ses deux conditions, et la carte ne dit que celles-là
                  'disabled: UD.busy || !ok', "const ok = UD.units.every((x) => x.type && x.fp)"):
            self.assertIn(m, blk, m)
        for bad in ("\u2014", "vérifié", "validé"):
            self.assertNotIn(bad, blk, bad)
        # corrections de la relecture du 30/12 : une coupe non faite se dit près de la carte, un refus de l'enregistrement dans sa carte, chacun sous son nom
        for m in ('cutErr ? h("p", { class: "ud-err", role: "alert" }, "Coupe non faite : " + cutErr) : null',
                  'UD.saveErr ? h("p", { class: "ud-err", role: "alert" }, "Enregistrement refusé. Raison donnée par l\'application : " + UD.saveErr) : null',
                  'const udCutErr = () => UD.mode === "cut" && UD.err && UD.err !== UD.saveErr && !UD_ERR_OFF ? UD.err : "";',
                  # étape 2 : un compte, jamais « fait » ; étape 3 et pastille : la parcelle doit être de celles que le serveur accepte
                  'k: "n", w: nT ? udPl(nT, "type nommé", "types nommés") : "à faire : aucun type"', "full = UD.units.filter((x) => x.type && udFpOk(x.fp)).length",
                  "parcelle à corriger : chiffres ou lettres, 6 au plus", "bouton actif, refus annoncé", "function udRefus()", "L'application refusera cet enregistrement tel quel",
                  # « undefined » n'est jamais montré ; le calcul des codes (udCodes) n'est pas touché
                  'return n > 25 ? "code non attribué" : c;', "code non attribué : plus de 26 unités du type ",
                  # Échap depuis un champ ne redessine pas l'écran
                  "/^(SELECT|INPUT|TEXTAREA)$/.test(e.target.tagName"):
            self.assertIn(m, blk, m)
        for bad in ('"fait : " + udPl(nT', "UD.err ? h(", "la raison s'affiche ici"):
            self.assertNotIn(bad, blk, bad)
        # les conditions annoncées sont celles du serveur, lues dans son code : parcelle, nombre d'unités, 26 codes par parcelle et par type
        src = open(os.path.join(HERE, "nouveau.py"), encoding="utf-8").read()
        chk = src[src.index("def check_units("):src.index("def save_units(")]
        for a, b in (('re.fullmatch(r"[0-9A-Za-z]{1,6}", fp)', "const udFpOk = (fp) => /^[0-9A-Za-z]{1,6}$/.test(String(fp || \"\").trim());"),
                     ("len(units) > 200", "if (n > 200) out.push("), ("if any(seen[b] > 26 for b in seen)", "filter((x) => x.n > 26)"),
                     ('"abcdefghijklmnopqrstuvwxyz"[n]', '"abcdefghijklmnopqrstuvwxyz"[n]')):
            self.assertIn(a, chk, a)
            self.assertIn(b, page, b)
        self.assertEqual(page.count('UD.units.map((u) => { if (!u.type) return "?"; const b = u.fp + "-" + u.type, n = seen[b] || 0; seen[b] = n + 1; return n ? b + "abcdefghijklmnopqrstuvwxyz"[n] : b; });'), 1)
        # ce qui est envoyé à l'enregistrement et les confirmations d'origine ne changent pas
        for m in ('await api("/api/unites", { units: UD.units.map((u) => ({ fp: u.fp, type: u.type, label: UD.types[u.type], polys: u.polys })) })',
                  'confirm("Enregistrer ce découpage en " + phPl(UD.units.length, "unité") + " ? Une nouvelle version de la fiche sera créée ; les réponses déjà écrites sont reprises.")',
                  "« Annuler la dernière action » le rétablit.", "if (UD.undo.length > 30) UD.undo.shift();",
                  "#view-units #ud-map { height:clamp(320px,", "@media (min-width:1280px) {\n  .ud-work {"):
            self.assertIn(m, page, m)


if __name__ == "__main__":
    unittest.main()
