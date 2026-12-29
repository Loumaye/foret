"""Lot G120 (demande de Loumaye du 16/12/2026) : « En application », suivi des coupes et travaux déclarés réalisés."""
import json
import os
import tempfile
import types
import unittest

import saisie

HERE = os.path.dirname(os.path.abspath(__file__))


def server(folder):
    return types.SimpleNamespace(session=types.SimpleNamespace(form=os.path.join(folder, "fiche_v1.xlsx")))


class TransitionTests(unittest.TestCase):
    """Lot G121 : « En transition »."""
    def test_enregistre(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            self.assertEqual(saisie.transition_get(sv)["data"], {})
            d = {"sent": "2027-01-10", "mode": "courrier", "to": "CNPF", "requests": [{"date": "2027-02-01", "what": "préciser 3-T3"}],
                 "decision": "agree", "decision_date": "2027-06-01", "checked": {"Brouillon du PSG": True}}
            out = saisie.transition_save(sv, {"data": d})["data"]
            self.assertEqual((out["decision"], out["requests"][0]["answered"], out["checked"]), ("agree", "", {"Brouillon du PSG": True}))
            self.assertEqual(saisie.transition_get(sv)["data"], out)

    def test_refus(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            for bad in ({"decision": "peut-être"}, {"mode": "pigeon"}, {"sent": "janvier"}, {"requests": "x"}, {"notes": "x" * 2001}):
                with self.assertRaises(saisie.InputError):
                    saisie.transition_save(server(tmp), {"data": bad})
            self.assertFalse(os.path.exists(os.path.join(tmp, "transition.json")))


def mini_xlsx(path, sheets):
    """Classeur minimal (chaînes en ligne) : {nom de feuille: [[cellules de la ligne 1], …]}."""
    import zipfile
    from xml.sax.saxutils import escape
    with zipfile.ZipFile(path, "w") as z:
        z.writestr("xl/workbook.xml", "<workbook><sheets>" + "".join(
            f'<sheet name="{escape(n)}" sheetId="{i + 1}" r:id="rId{i + 1}"/>' for i, n in enumerate(sheets)) + "</sheets></workbook>")
        z.writestr("xl/_rels/workbook.xml.rels", "<Relationships>" + "".join(
            f'<Relationship Id="rId{i + 1}" Target="worksheets/sheet{i + 1}.xml"/>' for i in range(len(sheets))) + "</Relationships>")
        for i, rows in enumerate(sheets.values()):
            body = "".join(f'<row r="{r + 1}">' + "".join(f'<c r="{chr(65 + c)}{r + 1}" t="inlineStr"><is><t>{escape(v)}</t></is></c>'
                                                        for c, v in enumerate(row) if v) + "</row>" for r, row in enumerate(rows))
            z.writestr(f"xl/worksheets/sheet{i + 1}.xml", f"<worksheet><sheetData>{body}</sheetData></worksheet>")


class ChangementsTests(unittest.TestCase):
    """Lot G124 : ce qui a changé dans la fiche."""
    def test_diff(self) -> None:
        head = ["Clé", "Rubrique", "Question", "Réponse"]
        cut = ["Année", "Unité", "Nature", "Surface"]
        with tempfile.TemporaryDirectory() as tmp:
            a, b = os.path.join(tmp, "F_v1.xlsx"), os.path.join(tmp, "F_v2.xlsx")
            mini_xlsx(a, {"Saisie": [["titre"], head, ["1.1", "1", "Nom ?", "Bois A"], ["2.1", "2", "Sol ?", "argile"]],
                          "Coupes": [["titre"], cut, ["2027", "1-T1", "Éclaircie", "1"], ["2030", "2-T2", "Coupe rase", "2"], ["2031", "3-T3", "Balivage", "1"]]})
            mini_xlsx(b, {"Saisie": [["titre"], head, ["1.1", "1", "Nom ?", "Bois B"], ["2.1", "2", "Sol ?", "argile"], ["3.1", "3", "Chasse ?", "non"]],
                          "Coupes": [["titre"], cut, ["2027", "1-T1", "Éclaircie", "1"], ["2030", "2-T2", "Coupe de transformation", "2"], ["2040", "1-T1", "Éclaircie", "1"]]})
            r = {x["sheet"]: x["items"] for x in saisie.fiche_changes(a, b)}
            self.assertEqual([(i["what"], i["old"], i["new"]) for i in r["Saisie"]], [("modifié", "Bois A", "Bois B"), ("ajouté", "", "non")])
            self.assertEqual(sorted(i["what"] for i in r["Coupes"]), ["ajouté", "modifié", "retiré"])
            mod = next(i for i in r["Coupes"] if i["what"] == "modifié")
            self.assertEqual(mod["changes"], [{"field": "Nature", "old": "Coupe rase", "new": "Coupe de transformation"}])
            self.assertEqual(saisie.fiche_changes(a, a), [])
            sv = types.SimpleNamespace(session=types.SimpleNamespace(form=a))
            self.assertEqual(saisie.changes_since(sv, {"from": "1"})["to"], "v2")
            for bad in ("x", "9"):
                with self.assertRaises(saisie.InputError):
                    saisie.changes_since(sv, {"from": bad})


class SauvegardeTests(unittest.TestCase):
    """Lot G123 : sauvegarde du dossier d'une forêt."""
    def test_essentiel_et_complet(self) -> None:
        import zipfile
        with tempfile.TemporaryDirectory() as tmp:
            folder = os.path.join(tmp, "data", "foret-x", "psg")
            os.makedirs(os.path.join(folder, "milieu"))
            names = ["Fiche_x_v1.xlsx", "Fiche_x_v2.xlsx", "Fiche_x_v3.xlsx", "Fiche_x_v2_brouillon.docx", "Fiche_x_v3_brouillon.docx",
                     "Fiche_x_v3_brouillon_avant-20261216-1200.docx", "suivi.json", "suivi.1.json", "milieu/relief.json"]
            for n in names:
                with open(os.path.join(folder, n), "w", encoding="utf-8") as fh:
                    fh.write(n)
            cfg = os.path.join(folder, "saisie.json")
            with open(cfg, "w", encoding="utf-8") as fh:
                json.dump({"form": os.path.join(folder, "Fiche_x_v1.xlsx")}, fh)
            sv = types.SimpleNamespace(session=types.SimpleNamespace(form=os.path.join(folder, "Fiche_x_v3.xlsx"), build_args={}),
                                       data_root=os.path.join(tmp, "data"), config=cfg)
            r = saisie.backup_make(sv, {"mode": "essentiel"})
            with zipfile.ZipFile(os.path.join(tmp, "data", "sauvegardes", r["name"])) as z:
                got = sorted(n.split("foret-x/psg/")[-1] for n in z.namelist() if n != "LISEZMOI.txt")
            self.assertEqual(got, ["Fiche_x_v1.xlsx", "Fiche_x_v3.xlsx", "Fiche_x_v3_brouillon.docx", "milieu/relief.json", "saisie.json", "suivi.json"])
            r2 = saisie.backup_make(sv, {"mode": "complet"})
            self.assertEqual(r2["files"], len(names) + 1)
            self.assertNotEqual(r["name"], r2["name"])
            self.assertEqual(len(saisie.backup_list(sv)["list"]), 2)
            self.assertEqual(sorted(os.listdir(folder)), sorted(["milieu", "saisie.json"] + [n for n in names if "/" not in n]))  # rien d'effacé


class GestionTests(unittest.TestCase):
    """Lot G130 : registres des ventes de bois et des dépenses."""
    def test_enregistre(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            self.assertEqual(saisie.gestion_get(sv)["sales"], [])
            r = saisie.gestion_save(sv, {"sales": [{"id": "a", "date": "2027-04-02", "buyer": "Scierie", "volume": "85,5", "vol_unit": "m³", "amount": "9 350", "mode": "sur pied"},
                                                    {"id": "b"}],
                                          "expenses": [{"id": "c", "date": "2028-02-10", "kind": "travaux", "amount": "1200", "status": "facture"}]})
            self.assertEqual(len(r["sales"]), 1)                       # ligne vide non gardée
            self.assertEqual((r["sales"][0]["volume"], r["sales"][0]["amount"]), ("85.5", "9350"))
            self.assertEqual(saisie.gestion_get(sv)["expenses"][0]["status"], "facture")

    def test_refus(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            for bad in ({"sales": [{"date": "avril"}]}, {"sales": [{"mode": "aux enchères truquées"}]}, {"sales": [{"amount": "beaucoup"}]},
                        {"expenses": [{"status": "peut-être"}]}, {"expenses": [{"kind": "x"}]}, {"sales": "x"}):
                with self.assertRaises(saisie.InputError):
                    saisie.gestion_save(server(tmp), bad)
            self.assertFalse(os.path.exists(os.path.join(tmp, "gestion.json")))


class CarnetTests(unittest.TestCase):
    """Lot G131 : carnet de la forêt (observations et photos)."""
    def test_observation_et_photo(self) -> None:
        import base64
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            jpg = "data:image/jpeg;base64," + base64.b64encode(b"\xff\xd8\xff\xe0" + b"0" * 20).decode()
            name = saisie.carnet_photo_put(sv, {"data": jpg})["name"]
            self.assertTrue(os.path.exists(os.path.join(tmp, "carnet", name)))
            self.assertEqual(saisie.carnet_photo_get(sv, {"name": name})["data"], jpg)
            r = saisie.gestion_save(sv, {"journal": [{"id": "a", "date": "2027-10-02", "unit": "3-T3", "kind": "dégâts de gibier", "text": "abroutissement", "photos": [name]},
                                                      {"id": "b", "photos": []}]})
            self.assertEqual(len(r["journal"]), 1)
            self.assertEqual(saisie.gestion_get(sv)["journal"][0]["photos"], [name])

    def test_refus(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            for bad in ({"data": "data:image/gif;base64,R0lG"}, {"data": "data:image/jpeg;base64," + "QUJD"}, {}):
                with self.assertRaises(saisie.InputError):
                    saisie.carnet_photo_put(sv, bad)
            for bad in ({"name": "../saisie.json"}, {"name": "x.jpg"}):
                with self.assertRaises(saisie.InputError):
                    saisie.carnet_photo_get(sv, bad)
            for bad in ({"journal": [{"kind": "ovni"}]}, {"journal": [{"photos": ["../../a.jpg"]}]}, {"journal": "x"}):
                with self.assertRaises(saisie.InputError):
                    saisie.gestion_save(sv, bad)


class MartelageTests(unittest.TestCase):
    """Lot G132 : martelage (arbres comptés par essence et classe) et onglet inventaire."""
    def test_enregistre_et_calcule(self) -> None:
        import math
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            m = {"id": "a", "date": "2027-01-10", "unit": "", "rows": [{"sp": "Chêne", "d": 40, "n": 2}, {"sp": "Charme", "d": 5, "n": 1}, {"sp": "Chêne", "d": 45, "n": 0}]}
            r = saisie.gestion_save(sv, {"marks": [m]})
            self.assertEqual(len(r["marks"][0]["rows"]), 2)                 # ligne à 0 tige non gardée
            c = saisie.martelage_calc(sv, {"mark": m})
            self.assertEqual((c["total"], c["small_stems"]), (3, 1))
            self.assertAlmostEqual(c["g_m2"], 2 * math.pi * 0.2 ** 2 + math.pi * 0.025 ** 2)
            self.assertEqual(c["volume"]["status"], "NON_EVALUABLE")         # sans unité : pas de tarif, pas de volume inventé
            self.assertIn("unité", c["volume"]["reason"])

    def test_vivants_et_morts_g145(self) -> None:
        import math
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            live = [{"sp": "Chêne", "d": 40, "n": 2}, {"sp": "Charme", "d": 5, "n": 1}]
            m = {"id": "a", "date": "2027-01-10", "unit": "", "rows": live + [{"sp": "Chêne", "d": 40, "n": 3, "dead": True}, {"sp": "Hêtre", "d": 20, "n": 1, "dead": True},
                                                                           {"sp": "Frêne", "d": 30, "n": 4, "dead": False}]}
            r = saisie.gestion_save(sv, {"marks": [m]})
            self.assertEqual(r["marks"][0]["rows"], live + [{"sp": "Chêne", "d": 40, "n": 3, "dead": True}, {"sp": "Hêtre", "d": 20, "n": 1, "dead": True},
                                                            {"sp": "Frêne", "d": 30, "n": 4}])       # « dead » gardé seulement quand il est vrai
            self.assertEqual(saisie.gestion_get(sv)["marks"][0]["rows"], r["marks"][0]["rows"])
            ref = saisie.martelage_calc(sv, {"mark": dict(m, rows=live + [{"sp": "Frêne", "d": 30, "n": 4}])})
            self.assertNotIn("dead", ref)
            self.assertEqual(ref["marked"], ref["total"])
            c = saisie.martelage_calc(sv, {"mark": m})
            d = c.pop("dead")
            self.assertEqual(c.pop("marked"), 11)                           # tiges martelées : 7 vertes et 4 sèches
            ref.pop("marked")
            self.assertEqual(c, ref)                                        # résultats des verts : exactement ceux d'avant
            self.assertEqual((d["stems"], d["total"]), ({"Chêne": 3, "Hêtre": 1}, 4))
            self.assertAlmostEqual(d["g_m2"], 3 * math.pi * 0.2 ** 2 + math.pi * 0.1 ** 2)
            self.assertEqual(d["volume"], {"status": "NON_EVALUABLE", "reason": "aucun tarif validé pour le bois sec"})
            only = saisie.martelage_calc(sv, {"mark": dict(m, unit="1-T1", rows=[{"sp": "Chêne", "d": 40, "n": 3, "dead": True}])})
            self.assertEqual((only["total"], only["g_m2"], only["marked"], only["volume"]), (0, 0.0, 3, {"status": "NON_EVALUABLE", "reason": "aucun arbre vert compté"}))
            for bad in ("oui", 1, 0, None, "true", []):
                with self.assertRaises(saisie.InputError) as e:
                    saisie._mark_check({"rows": [{"sp": "Chêne", "d": 40, "n": 1, "dead": bad}]}, 2)
                self.assertIn("martelage 3", str(e.exception))
            # bilans et accueil : les tiges martelées comptent vertes et sèches, les sèches sont dites à côté
            b = saisie.bilan_calc(sv, {"marks": [m]})["total"]["marks"]
            self.assertEqual((b["n"], b["stems"], b["dead"]), (1, 11, 4))
            self.assertAlmostEqual(b["g_m2"], ref["g_m2"])
            self.assertAlmostEqual(b["dead_g_m2"], d["g_m2"])
            bu = saisie.bilan_calc(sv, {"marks": [m, dict(m, id="m9", unit="2-T2", rows=live)]})["units"]      # lot G146 : dont secs, par unité
            self.assertEqual([(x["unit"], x["stems"], x["dead"]) for x in bu], [("", 11, 4), ("2-T2", 3, 0)])
            b0 = saisie.bilan_calc(sv, {"marks": [dict(m, rows=live)]})["total"]["marks"]
            self.assertEqual((b0["stems"], b0["dead"], b0["dead_g_m2"]), (3, 0, 0.0))
            g = saisie._phase_gestion({"marks": r["marks"]})
            self.assertEqual((g["marked"], g["marked_dead"]), (11, 4))
            self.assertEqual(saisie._phase_gestion({"marks": [{"date": "2027-02-01", "rows": [{"n": 3}]}]})["marked_dead"], 0)

    def test_refus(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            for bad in ({"marks": [{"rows": [{"sp": "Chêne", "d": 42, "n": 1}]}]}, {"marks": [{"rows": [{"sp": "Chêne", "d": 40, "n": -1}]}]},
                        {"marks": [{"rows": [{"sp": "Chêne", "d": "40", "n": 1}]}]}, {"marks": "x"}):
                with self.assertRaises(saisie.InputError):
                    saisie.gestion_save(sv, bad)
            self.assertFalse(os.path.exists(os.path.join(tmp, "gestion.json")))


class RappelsTests(unittest.TestCase):
    """Lot G144 : ce que l'accueil rappelle, lu dans les registres sans rien y ajouter."""
    def test_devis_en_attente(self) -> None:
        g = saisie._phase_gestion({"expenses": [{"status": "devis", "date": "2026-05-02", "amount": "1 200,50"}, {"status": "devis", "date": "2026-03-10", "amount": ""},
                                                {"status": "devis", "amount": "300"}, {"status": "facture", "date": "2026-01-01", "amount": "50"},
                                                {"status": "payé", "date": "2026-02-01", "amount": "70"}]})
        self.assertEqual((g["n_devis"], g["devis_oldest"], g["devis_no_amount"]), (3, "2026-03-10", 1))
        self.assertAlmostEqual(g["devis"], 1500.5)
        self.assertAlmostEqual(g["exp"], 120.0)                         # les devis ne comptent toujours pas dans les dépenses
        g = saisie._phase_gestion({})
        self.assertEqual((g["n_devis"], g["devis"], g["devis_oldest"], g["devis_no_amount"]), (0, 0.0, "", 0))

    def test_recu_du_telephone_pour_la_foret_ouverte(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            tel = TelephoneTests()
            saisie.Session.import_releve(sv.session, tel.releve("2026-12-20-tel01", ["j1", "j2"], ["m1"]))
            _, pj, pm = saisie._phone_pending(sv)
            self.assertEqual((len(pj), len(pm)), (2, 1))
            saisie.gestion_phone_add(sv, {"journal": ["j1"], "ignore": ["j2"]})
            _, pj, pm = saisie._phone_pending(sv)
            self.assertEqual((len(pj), len(pm)), (0, 1))


class TelephoneTests(unittest.TestCase):
    """Lot G143 : observations et martelages reçus du téléphone, repris dans gestion.json au choix du propriétaire."""
    JPG = "data:image/jpeg;base64,/9j/4DAwMDAwMDAw"

    def releve(self, rid, obs, marks, exported="2026-12-20T10:00:00Z", **over):
        return {"format": saisie.RELEVE_FORMAT, "id": rid, "property": "Bois test", "exported": exported, "placettes": [], "flora": [], "soil": [], "photos": [],
                "journal": [dict({"id": j, "date": "2026-12-20", "unit": "1-T1", "kind": "état sanitaire", "text": "frênes dépérissants " + j, "gps": None,
                                  "created": "2026-12-20T10:00:00Z", "imgs": [self.JPG, self.JPG]}, **over.get(j, {})) for j in obs],
                "marks": [dict({"id": m, "date": "2026-12-21", "unit": "1-T1", "who": "F.", "note": "éclaircie", "created": "2026-12-21T09:00:00Z",
                                "rows": [{"sp": "Chêne", "d": 40, "n": 3}, {"sp": "Charme", "d": 25, "n": 2}]}, **over.get(m, {})) for m in marks]}

    NONE = {"journal": [], "marks": [], "ignored": {"journal": [], "marks": []}}

    def test_ecarte_puis_repropose_g146(self) -> None:
        """Lot G146 : ce qui est écarté (« Ne pas reprendre ») est listé dans « ignored » et peut redevenir en attente."""
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            saisie.Session.import_releve(sv.session, self.releve("2026-12-20-tel01", ["j1", "j2"], ["m1", "m2"]))
            saisie.Session.import_releve(sv.session, self.releve("2026-12-22-tel02", ["j2", "j3"], ["m2"], exported="2026-12-22T10:00:00Z"))
            self.assertEqual(saisie.gestion_phone_get(sv)["ignored"], {"journal": [], "marks": []})
            r = saisie.gestion_phone_add(sv, {"journal": ["j1"], "ignore": ["j2", "j3", "m2"]})
            ids = lambda p: ([x["id"] for x in p["journal"]], [x["id"] for x in p["marks"]])      # noqa: E731
            self.assertEqual((ids(r["pending"]), ids(r["pending"]["ignored"]), r["restored"]), (([], ["m1"]), (["j2", "j3"], ["m2"]), 0))   # relevé le plus récent d'abord, une fois par identifiant
            ig = r["pending"]["ignored"]
            self.assertEqual((ig["journal"][0]["releve"], ig["journal"][0]["n_photos"], ig["journal"][0]["changed"], ig["marks"][0]["stems"], ig["marks"][0]["dead"]),
                             ("2026-12-22-tel02", 2, False, 5, 0))                                 # même forme que ce qui attend
            self.assertEqual(sorted(ig["marks"][0]), sorted(saisie.gestion_phone_get(sv)["marks"][0]))
            with open(os.path.join(tmp, "gestion.json"), encoding="utf-8") as fh:
                before = fh.read()
            # reproposer une saisie reprise (j1), en attente (m1), inconnue ou hors forme : rien ne change, rien n'est écrit
            r = saisie.gestion_phone_add(sv, {"restore": ["j1", "m1", "inconnu", "../x"]})
            self.assertEqual((r["restored"], r["added"], ids(r["pending"]), ids(r["pending"]["ignored"])), (0, {"journal": 0, "marks": 0}, ([], ["m1"]), (["j2", "j3"], ["m2"])))
            with open(os.path.join(tmp, "gestion.json"), encoding="utf-8") as fh:
                self.assertEqual(fh.read(), before)
            r = saisie.gestion_phone_add(sv, {"restore": ["j3", "m2"]})                            # une requête qui ne fait que reproposer
            self.assertEqual((r["restored"], ids(r["pending"]), ids(r["pending"]["ignored"])), (2, (["j3"], ["m2", "m1"]), (["j2"], [])))
            self.assertEqual([x["changed"] for x in r["pending"]["journal"] + r["pending"]["marks"]], [False, False, False])
            self.assertEqual([x["id"] for x in r["journal"]], ["j1"])                              # le carnet n'a pas bougé
            with open(os.path.join(tmp, "gestion.json"), encoding="utf-8") as fh:
                d = json.load(fh)
            self.assertEqual((d["phone_seen"], sorted(d["phone_fp"])), (["j1", "j2"], ["j1", "j2"]))
            saisie.gestion_save(sv, saisie.gestion_get(sv))                                        # l'enregistrement de la page continue de marcher
            p = saisie.gestion_phone_get(sv)
            self.assertEqual((ids(p), ids(p["ignored"])), ((["j3"], ["m2", "m1"]), (["j2"], [])))
            r = saisie.gestion_phone_add(sv, {"journal": ["j3"], "restore": ["j2"], "ignore": ["m1"]})   # reprise, écart et retour dans la même requête
            self.assertEqual((r["added"], r["restored"], ids(r["pending"]), ids(r["pending"]["ignored"])), ({"journal": 1, "marks": 0}, 1, (["j2"], ["m2"]), ([], ["m1"])))
            # une saisie écartée puis modifiée au téléphone revient en attente (« modifiée »), pas dans les écartées
            saisie.Session.import_releve(sv.session, self.releve("2026-12-24-tel03", [], ["m1"], exported="2026-12-24T10:00:00Z", m1={"note": "revu"}))
            p = saisie.gestion_phone_get(sv)
            self.assertEqual(([(x["id"], x["changed"]) for x in p["marks"]], p["ignored"]["marks"]), ([("m1", True), ("m2", False)], []))
            for bad in ({"restore": "j2"}, {"restore": [1]}):
                with self.assertRaises(saisie.InputError):
                    saisie.gestion_phone_add(sv, bad)

    def test_martelage_avec_arbres_morts_g145(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            rows = [{"sp": "Chêne", "d": 40, "n": 3}, {"sp": "Chêne", "d": 40, "n": 2, "dead": True}, {"sp": "Frêne", "d": 25, "n": 1, "dead": True}]
            saisie.Session.import_releve(sv.session, self.releve("2026-12-20-tel01", [], ["m1", "m2"], m1={"rows": rows}, m2={"rows": [{"sp": "Chêne", "d": 40, "n": 1, "dead": "oui"}]}))
            p = saisie.gestion_phone_get(sv)
            self.assertEqual([(x["id"], x["stems"], x["dead"]) for x in p["marks"]], [("m1", 6, 3), ("m2", 1, 0)])
            with self.assertRaises(saisie.InputError):                      # « dead » qui n'est pas un booléen : rien n'est repris
                saisie.gestion_phone_add(sv, {"marks": ["m2"]})
            r = saisie.gestion_phone_add(sv, {"marks": ["m1"]})
            self.assertEqual(r["marks"][0]["rows"], rows)                   # la même (essence, classe) une fois verte, une fois sèche

    def test_modifie_au_telephone_apres_reprise(self) -> None:
        """Revue G143 : une saisie reprise (ou écartée) puis modifiée au téléphone est proposée de nouveau et remplace l'ancienne."""
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            saisie.Session.import_releve(sv.session, self.releve("2026-12-20-tel01", ["j1", "j2"], ["m1"]))
            saisie.gestion_phone_add(sv, {"journal": ["j1"], "marks": ["m1"], "ignore": ["j2"]})
            wait = lambda p: {k: p[k] for k in ("journal", "marks")}       # noqa: E731 — ce qui attend, sans les écartées (lot G146)
            self.assertEqual(wait(saisie.gestion_phone_get(sv)), {"journal": [], "marks": []})
            saisie.gestion_save(sv, saisie.gestion_get(sv))                                    # l'enregistrement de la page garde les empreintes
            self.assertEqual(wait(saisie.gestion_phone_get(sv)), {"journal": [], "marks": []})
            self.assertEqual([x["id"] for x in saisie.gestion_phone_get(sv)["ignored"]["journal"]], ["j2"])
            saisie.Session.import_releve(sv.session, self.releve("2026-12-23-tel02", ["j1", "j2"], ["m1"], exported="2026-12-23T10:00:00Z",
                                                                  j1={"text": "suite de la visite"}, m1={"rows": [{"sp": "Chêne", "d": 40, "n": 9}]}))
            p = saisie.gestion_phone_get(sv)
            self.assertEqual([(x["id"], x["changed"]) for x in p["journal"]], [("j1", True)])   # j2, écartée et inchangée, ne revient pas
            self.assertEqual([(x["id"], x["changed"], x["stems"]) for x in p["marks"]], [("m1", True, 9)])
            r = saisie.gestion_phone_add(sv, {"journal": ["j1"], "marks": ["m1"]})
            self.assertEqual([(x["id"], x["text"]) for x in r["journal"]], [("j1", "suite de la visite")])   # remplacée, pas doublée
            self.assertEqual([(x["id"], x["rows"][0]["n"]) for x in r["marks"]], [("m1", 9)])
            self.assertEqual(wait(r["pending"]), {"journal": [], "marks": []})

    def test_identifiant_hors_forme_jamais_propose(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            saisie.Session.import_releve(sv.session, self.releve("2026-12-20-tel01", [" j9 ", "../x", "ok1"], []))
            self.assertEqual([x["id"] for x in saisie.gestion_phone_get(sv)["journal"]], ["ok1"])

    def test_reprise(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            self.assertEqual(saisie.gestion_phone_get(sv), self.NONE)
            saisie.gestion_save(sv, {"sales": [{"id": "v1", "date": "2027-04-02", "amount": "100"}], "journal": [{"id": "pc1", "date": "2026-11-01", "kind": "visite", "text": "tour"}]})
            saisie.Session.import_releve(sv.session, self.releve("2026-12-20-tel01", ["j1", "j2"], ["m1"]))
            saisie.Session.import_releve(sv.session, self.releve("2026-12-22-tel02", ["j1", "j3"], ["m1", "m2"], exported="2026-12-22T10:00:00Z",
                                                                  j1={"text": "version la plus récente"}))
            p = saisie.gestion_phone_get(sv)
            self.assertEqual([(x["id"], x["releve"], x["n_photos"]) for x in p["journal"]],
                             [("j1", "2026-12-22-tel02", 2), ("j3", "2026-12-22-tel02", 2), ("j2", "2026-12-20-tel01", 2)])   # relevé le plus récent d'abord, une fois par identifiant
            self.assertEqual(p["journal"][0]["text"], "version la plus récente")
            self.assertEqual([(x["id"], x["stems"], x["who"]) for x in p["marks"]], [("m1", 5, "F."), ("m2", 5, "F.")])
            self.assertEqual([x["dead"] for x in p["marks"]], [0, 0])       # lot G145 : aucune ligne « dead » : rien de sec
            r = saisie.gestion_phone_add(sv, {"journal": ["j1", "inconnu"], "marks": ["m2"], "ignore": ["j2"]})
            self.assertEqual(r["added"], {"journal": 1, "marks": 1})
            self.assertEqual([x["id"] for x in r["journal"]], ["pc1", "j1"])                 # ce qui était là est gardé
            self.assertEqual(r["sales"][0]["id"], "v1")
            self.assertEqual(([x["id"] for x in r["pending"]["journal"]], [x["id"] for x in r["pending"]["marks"]]), (["j3"], ["m1"]))
            j1 = r["journal"][1]
            self.assertEqual((j1["kind"], j1["text"], j1["unit"], len(j1["photos"])), ("état sanitaire", "version la plus récente", "1-T1", 2))
            self.assertEqual(len(set(j1["photos"])), 2)
            for n in j1["photos"]:
                self.assertTrue(saisie.PHOTO_NAME.match(n))
                self.assertTrue(saisie.carnet_photo_get(sv, {"name": n})["data"].startswith("data:image/jpeg;base64,/9j/"))
            self.assertEqual(r["marks"][0]["rows"], [{"sp": "Chêne", "d": 40, "n": 3}, {"sp": "Charme", "d": 25, "n": 2}])
            with open(os.path.join(tmp, "gestion.json"), encoding="utf-8") as fh:
                self.assertEqual(json.load(fh)["phone_seen"], ["j1", "m2", "j2"])
            self.assertTrue(os.path.exists(os.path.join(tmp, "releves-terrain", "2026-12-22-tel02", "carnet-001-01.jpg")))   # le relevé reste entier
            # l'enregistrement habituel de la page garde la liste ; une observation retirée du carnet n'est pas reproposée
            saisie.gestion_save(sv, {"sales": r["sales"], "expenses": r["expenses"], "journal": r["journal"][:1], "marks": r["marks"]})
            with open(os.path.join(tmp, "gestion.json"), encoding="utf-8") as fh:
                self.assertEqual(json.load(fh)["phone_seen"], ["j1", "m2", "j2"])
            self.assertEqual([x["id"] for x in saisie.gestion_phone_get(sv)["journal"]], ["j3"])
            self.assertEqual(saisie.gestion_phone_add(sv, {"journal": ["j1"]})["added"], {"journal": 0, "marks": 0})   # déjà traité : rien en double
            self.assertEqual(len(saisie.gestion_get(sv)["journal"]), 1)

    def test_refus_sans_rien_ecrire(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            saisie.Session.import_releve(sv.session, self.releve("2026-12-20-tel01", ["j1", "j2", "j3", "j4"], ["m1", "m2", "m3"],
                                                                  j2={"kind": "ovni"}, j3={"text": "x" * 4001}, j4={"date": "hier"},
                                                                  m2={"rows": [{"sp": "Chêne", "d": 42, "n": 1}]}, m3={"rows": [{"sp": "Chêne", "d": 40, "n": 0}]}))
            for bad in ({"journal": ["j1", "j2"]}, {"journal": ["j3"]}, {"journal": ["j4"]}, {"marks": ["m1", "m2"]}, {"marks": ["m3"]},
                        {"journal": "j1"}, {"ignore": [1]}, "x"):
                with self.assertRaises(saisie.InputError):
                    saisie.gestion_phone_add(sv, bad)
            self.assertFalse(os.path.exists(os.path.join(tmp, "gestion.json")))       # rien écrit, pas même la saisie valide du même envoi
            self.assertFalse(os.path.exists(os.path.join(tmp, "carnet")))
            with self.assertRaises(saisie.InputError) as cm:
                saisie.gestion_phone_add(sv, {"journal": ["j2"]})
            self.assertIn("observation du téléphone du 2026-12-20", str(cm.exception))
            self.assertEqual(len(saisie.gestion_phone_get(sv)["journal"]), 4)          # toujours en attente
            os.remove(os.path.join(tmp, "releves-terrain", "2026-12-20-tel01", "carnet-001-02.jpg"))
            with self.assertRaises(saisie.InputError):                                  # photo manquante : dite, jamais une observation amputée
                saisie.gestion_phone_add(sv, {"journal": ["j1"]})
            self.assertFalse(os.path.exists(os.path.join(tmp, "gestion.json")))
            self.assertEqual(saisie.gestion_phone_add(sv, {"marks": ["m1"]})["added"], {"journal": 0, "marks": 1})


class ClasseurTests(unittest.TestCase):
    """Lot G137 : classeur de la forêt (pièces PDF, JPEG, PNG rangées dans classeur/ à côté de la fiche)."""
    def test_piece_et_registre(self) -> None:
        import base64
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            self.assertEqual(saisie.classeur_get(sv)["docs"], [])
            pdf = "data:application/pdf;base64," + base64.b64encode(b"%PDF-1.4 essai").decode()
            png = "data:image/png;base64," + base64.b64encode(b"\x89PNG\r\n\x1a\n" + b"0" * 20).decode()
            a, b = saisie.classeur_file_put(sv, {"data": pdf}), saisie.classeur_file_put(sv, {"data": png})
            self.assertEqual((a["size"], a["name"][-4:], b["name"][-4:]), (14, ".pdf", ".png"))
            self.assertTrue(os.path.exists(os.path.join(tmp, "classeur", a["name"])))
            self.assertEqual(saisie.classeur_file_see(sv, {"name": b["name"]})["data"], png)
            with self.assertRaises(saisie.InputError):                      # pas d'aperçu d'un PDF : il s'ouvre sur le PC
                saisie.classeur_file_see(sv, {"name": a["name"]})
            r = saisie.classeur_save(sv, {"docs": [{"id": "a", "date": "2027-03-01", "kind": "vente de bois", "title": "Contrat", "link": "sale:x1", "file": a["name"], "size": a["size"]},
                                                    {"id": "b", "file": "20270101000000abcdef.pdf"}, {"id": "c"}]})
            self.assertEqual(len(r["docs"]), 2)                              # ligne vide non gardée
            got = saisie.classeur_get(sv)["docs"]
            self.assertEqual([d["missing"] for d in got], [False, True])    # fichier absent : dit, jamais inventé
            self.assertEqual(got[0]["link"], "sale:x1")
            with self.assertRaises(saisie.InputError):                      # caractère incomplet : refus clair, registre intact
                saisie.classeur_save(sv, {"docs": [{"id": "z", "title": "\ud83d"}]})
            self.assertEqual(len(saisie.classeur_get(sv)["docs"]), 2)
            self.assertFalse(os.path.exists(os.path.join(tmp, "classeur.json.partiel")))
            saisie.classeur_save(sv, {"docs": []})                           # retirer du registre n'efface aucun fichier
            self.assertTrue(os.path.exists(os.path.join(tmp, "classeur", a["name"])))

    def test_refus(self) -> None:
        import base64
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            b64 = lambda raw: base64.b64encode(raw).decode()  # noqa: E731
            for bad in ({"data": "data:application/pdf;base64," + b64(b"MZ pas un PDF")}, {"data": "data:image/png;base64," + b64(b"%PDF-1.4")},
                        {"data": "data:application/msword;base64," + b64(b"%PDF-1.4")}, {"data": "data:application/pdf;base64,%%%"}, {}, "x"):
                with self.assertRaises(saisie.InputError):
                    saisie.classeur_file_put(sv, bad)
            self.assertFalse(os.path.exists(os.path.join(tmp, "classeur")))
            os.makedirs(os.path.join(tmp, "classeur"))
            with open(os.path.join(tmp, "classeur", "20270101000000abcdef.pdf"), "wb") as fh:
                fh.write(b"MZ executable deguise")
            for bad in ("../saisie.json", "x.pdf", "20270101000000abcdef.exe", "20270101000000abcdee.pdf", "20270101000000abcdef.pdf"):
                with self.assertRaises(saisie.InputError):                   # chemin, nom libre, type inconnu, absent, contenu qui ne correspond pas
                    saisie._classeur_file(sv.session, bad)
                with self.assertRaises(saisie.InputError):
                    saisie.classeur_file_open(sv, {"name": bad})
            for bad in ({"docs": [{"kind": "secret"}]}, {"docs": [{"file": "../a.pdf"}]}, {"docs": [{"date": "mars"}]}, {"docs": [{"title": "x", "size": -1}]},
                        {"docs": [{"title": "x" * 201}]}, {"docs": "x"}, {}):
                with self.assertRaises(saisie.InputError):
                    saisie.classeur_save(sv, bad)
            self.assertFalse(os.path.exists(os.path.join(tmp, "classeur.json")))


class BilanTests(unittest.TestCase):
    """Lot G137 : bilans par année, uniquement des additions de ce qui est déclaré."""
    def test_annees(self) -> None:
        import math
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            k1, k2, k3 = "cuts|1|2027|éclaircie|1", "works|2|2027|dégagement|1", "works|3|2028|plantation|1"
            b = saisie.bilan_calc(sv, {
                "lines": [{"key": k1, "t": "cuts", "unit": "1", "y": 2027, "nat": "Éclaircie", "ha": "2,5"}, {"key": k2, "t": "works", "unit": "2", "y": 2027, "nat": "Dégagement", "ha": ""},
                          {"key": k3, "t": "works", "unit": "3", "y": 2028, "nat": "Plantation", "ha": "1"}, {"key": "works||nan|x|1", "t": "works", "unit": "", "y": None, "nat": "x", "ha": ""}],
                "items": {k1: {"state": "fait", "date": "2028-01-15", "ha": "2"}, k2: {"state": "reporte", "to_year": "2029"}, k3: {"state": "fait", "date": "2028-06-01", "ha": ""}},
                "sales": [{"date": "2028-02-01", "amount": "9 350", "volume": "85,5", "vol_unit": "m³", "unit": "1", "buyer": "Scierie", "mode": "sur pied"},
                          {"date": "2028-09-01", "amount": "600", "volume": "30", "vol_unit": "stère", "unit": "1", "buyer": "Scierie"},
                          {"date": "2028-10-01", "volume": "10", "vol_unit": "m³"}, {"date": "", "amount": "100"}],
                "expenses": [{"date": "2028-03-01", "amount": "1200", "status": "facture", "kind": "travaux", "unit": "3"}, {"date": "2028-03-01", "amount": "900", "status": "devis"},
                             {"date": "2027-05-01", "amount": "50", "status": "payé", "kind": "frais de gestion"}],
                "journal": [{"date": "2028-05-01", "kind": "visite", "photos": 2, "unit": "1"}, {"date": "2028-06-01", "kind": "visite", "photos": 0}],
                "marks": [{"id": "m", "date": "2028-01-10", "unit": "", "rows": [{"sp": "Chêne", "d": 40, "n": 2}]}]})
            y27, y28, tot = b["years"]["2027"], b["years"]["2028"], b["total"]
            self.assertEqual((y27["prog"]["n"], y27["prog"]["fait"], y27["prog"]["reporte"], y27["prog"]["ha_cuts"], y27["prog"]["ha_unknown"]), (2, 1, 1, 2.5, 1))
            self.assertEqual((y27["done"]["n"], y27["exp"]["amount"], y27["balance"]), (0, 50, -50))        # réalisé rangé à la date « fait le », pas à l'année du programme
            self.assertEqual(b["years"]["2029"]["reporte_in"], 1)
            self.assertEqual((y28["done"]["n"], y28["done"]["ha_cuts"], y28["done"]["ha_works"], y28["done"]["ha_missing"]), (2, 2, 0, 1))   # surface prévue jamais mise à la place
            self.assertEqual([r["ha_planned"] for r in y28["done"]["list"]], [2.5, 1.0])
            self.assertEqual((y28["sales"]["n"], y28["sales"]["amount"], y28["sales"]["no_amount"]), (3, 9950, 1))
            self.assertEqual(y28["sales"]["volumes"], {"m³": 95.5, "stère": 30})                            # aucune conversion entre unités de volume
            self.assertEqual(y28["sales"]["priced"]["m³"], {"amount": 9350, "volume": 85.5, "n": 1})       # prix moyen : seulement les ventes ayant montant et volume
            self.assertEqual(y28["sales"]["by_buyer"]["Scierie"], 9950)
            self.assertEqual((y28["exp"]["n"], y28["exp"]["amount"], y28["exp"]["devis_n"], y28["exp"]["devis"]), (1, 1200, 1, 900))   # un devis n'est pas une dépense réelle
            self.assertEqual(y28["balance"], 9950 - 1200)
            self.assertEqual((y28["journal"]["n"], y28["journal"]["photos"], y28["journal"]["by_kind"]), (2, 2, {"visite": 2}))
            self.assertEqual((y28["marks"]["n"], y28["marks"]["stems"]), (1, 2))
            self.assertAlmostEqual(y28["marks"]["g_m2"], 2 * math.pi * 0.2 ** 2)
            self.assertEqual(y28["marks"]["volume"]["status"], "NON_EVALUABLE")                             # pas de tarif choisi : pas de volume inventé
            self.assertEqual((b["years"][""]["sales"]["amount"], b["years"][""]["prog"]["n"]), (100, 1))    # sans date ou sans année : à part, jamais perdu
            self.assertEqual((tot["sales"]["amount"], tot["exp"]["amount"], tot["balance"], tot["prog"]["n"], tot["done"]["n"]), (10050, 1250, 8800, 4, 2))
            u = {x["unit"]: x for x in b["units"]}
            self.assertEqual((u["1"]["sales"], u["1"]["fait"], u["1"]["obs"], u["3"]["exp"], u[""]["stems"]), (9950, 1, 1, 1200, 2))
            self.assertEqual((b["empty"]["balance"], b["empty"]["marks"]["volume"]), (0, None))
            self.assertEqual(sorted(os.listdir(tmp)), [])                                                   # un bilan n'écrit rien

    def test_martelages_et_cas_limites(self) -> None:
        calc = {"a": {"total": 10, "g_m2": 1.0, "volume": {"status": "COMPUTED", "m3": 4.2, "nature": "bois fort tige", "below": 3}},
                "b": {"total": 5, "g_m2": 0.1, "volume": {"status": "COMPUTED", "m3": 0.0, "nature": "", "below": 5}},
                "c": {"total": 0, "g_m2": 0.0, "volume": {"status": "NON_EVALUABLE", "reason": "aucun arbre compté"}},
                "d": {"total": 1, "g_m2": 0.1, "volume": {"status": "COMPUTED", "m3": 1.0, "nature": "volume total", "below": 0}}}
        run = lambda ids, **g: saisie._bilan(g.pop("lines", []), g.pop("items", {}), dict(g, marks=[{"id": i, "date": "2028-01-01"} for i in ids]), lambda m: calc[m["id"]])  # noqa: E731
        v = run("ab")["years"]["2028"]["marks"]
        self.assertEqual((v["stems"], v["volume"]), (15, {"status": "COMPUTED", "m3": 4.2, "nature": "bois fort tige", "below": 8}))   # tiges sous le tarif dites, nature vide ignorée
        v = run("ac")["total"]["marks"]["volume"]
        self.assertEqual(v["status"], "NON_EVALUABLE")
        self.assertIn("aucun arbre compté", v["reason"])                                                  # le vrai motif, pas un texte générique
        self.assertIn("natures de volume différentes", run("ad")["total"]["marks"]["volume"]["reason"])
        # revue G145 : un martelage de bois sec seul n'a rien à cuber en vert ; il ne rend pas non évaluable le volume des verts
        calc["e"] = {"total": 0, "g_m2": 0.0, "volume": {"status": "NON_EVALUABLE", "reason": "aucun arbre vert compté"},
                     "dead": {"total": 2, "g_m2": 0.14, "stems": {"Frêne": 2}, "volume": {"status": "NON_EVALUABLE", "reason": "aucun tarif validé pour le bois sec"}}}
        v = run("ae")["total"]["marks"]
        self.assertEqual((v["stems"], v["dead"], v["volume"]["status"], v["volume"]["m3"]), (12, 2, "COMPUTED", 4.2))
        self.assertEqual(run("e")["total"]["marks"]["volume"], None)
        b = run("", expenses=[{"date": "2028-03-01", "amount": "900", "status": "devis"}, {"date": "2028-04-01", "amount": "", "status": "devis"}],
                sales=[{"date": "0202-05-01", "amount": "100"}], lines=[{"key": "k", "t": "cuts", "y": 2027}], items={"k": {"state": "reporte", "to_year": "²"}})
        e = b["years"]["2028"]["exp"]
        self.assertEqual((e["devis_n"], e["devis"], e["devis_no_amount"], e["n"]), (2, 900, 1, 0))           # un devis sans montant n'est pas compté pour 0 € en silence
        self.assertEqual((b["years"][""]["sales"]["amount"], sorted(b["years"])), (100, ["", "2027", "2028"]))   # année illisible : sans date ; report illisible : ignoré

    def test_refus(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            for bad in ({"sales": "x"}, {"lines": ["x"]}, {"items": []}, {"marks": [{"rows": [{"sp": "Chêne", "d": 42, "n": 1}]}]}, "x"):
                with self.assertRaises(saisie.InputError):
                    saisie.bilan_calc(server(tmp), bad)
            vide = saisie.bilan_calc(server(tmp), {})
            self.assertEqual((vide["years"], vide["units"], vide["total"]["balance"]), ({}, [], 0))


class PagesEntreeTests(unittest.TestCase):
    """16/12 : pages d'entrée En application / En transition plus riches (prochaines interventions, retards, registres)."""
    def test_programme(self) -> None:
        import datetime
        now = datetime.date.today().year
        prog = [{"year": str(now - 1), "unit": "1", "cut": "Coupe A", "cut_ha": "2", "row": "Coupes 1"},
                {"year": str(now + 1), "unit": "2", "work": "Dégagement", "work_ha": "1", "row": "Travaux 1"},
                {"year": str(now - 2), "unit": "3", "work": "Plantation", "row": "Travaux 2"}, {"row": "Travaux 3"}]
        x = saisie._phase_prog(prog, {"works|3|%d|plantation|1" % (now - 2): {"state": "fait"}})
        self.assertEqual((x["late"], x["cuts"], x["works"]), (1, 1, 2))
        self.assertEqual([i["nat"] for i in x["next"]], ["Dégagement"])

    def test_registres(self) -> None:
        import datetime
        y = str(datetime.date.today().year)
        g = saisie._phase_gestion({"sales": [{"date": y + "-01-02", "amount": "1000"}, {"date": "2000-01-01", "amount": "500"}],
                                   "expenses": [{"date": y + "-02-01", "amount": "300", "status": "facture"}, {"date": y + "-02-01", "amount": "900", "status": "devis"}],
                                   "journal": [{"date": "2027-01-01", "text": "vu"}], "marks": [{"date": "2027-02-01", "rows": [{"n": 3}]}]})
        self.assertEqual((g["sales"], g["sales_year"], g["exp"], g["marked"]), (1500, 1000, 300, 3))
        self.assertEqual(saisie._phase_gestion({})["last_obs"], None)


class CleStationsTests(unittest.TestCase):
    """Lot G134 : clé des types de stations du guide, pas à pas ; réponses du rédacteur seulement."""
    def test_reponses(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            sv.session.units = [{"code": "2-T2"}]
            self.assertEqual(saisie.cle_get(sv)["answers"], {})
            r = saisie.cle_save(sv, {"answers": {"2-T2": {"G1": "non", "S1_5": "oui", "TR1": "R_MAD"}}})
            self.assertEqual(saisie.cle_get(sv)["answers"]["2-T2"]["TR1"], "R_MAD")
            for bad in ({"answers": {"9-X": {"G1": "oui"}}}, {"answers": {"2-T2": {"G1": "peut-être"}}}, {"answers": {"2-T2": {"../x": "oui"}}}, {"answers": "x"}):
                with self.assertRaises(saisie.InputError):
                    saisie.cle_save(sv, bad)
            self.assertEqual(r["answers"], saisie.cle_get(sv)["answers"])

    def test_cle_voisine(self) -> None:
        import json
        import flore_ref
        with tempfile.TemporaryDirectory() as tmp:
            gp = os.path.join(tmp, "x-groupes-indicateurs.json")
            self.assertIsNone(flore_ref.station_key_for_screen(gp, []))
            json.dump({"entry": "G1", "steps": [{"id": "G1", "species": ["Molinie bleue"], "lists": [], "soil": [], "look": []}],
                       "lists": {"a": {"label": "A", "species": ["Ronce bleue"]}}, "types": {}}, open(gp.replace("-groupes-indicateurs", "-cle-stations"), "w", encoding="utf-8"))
            k = flore_ref.station_key_for_screen(gp, [])
            self.assertEqual(k["steps"][0]["species"], [{"name": "Molinie bleue", "latin": ""}])
            self.assertEqual(k["lists"]["a"]["species"][0]["name"], "Ronce bleue")


class RelectureTests(unittest.TestCase):
    """Lot G135 : relecture des lectures IA du guide ; seules les coches du rédacteur, datées, à côté du relevé."""
    def _sv(self, tmp):
        import json
        gp = os.path.join(tmp, "g-groupes-indicateurs.json")
        json.dump({"file": os.path.join(tmp, "absent.pdf"), "groups": [{"label": "Calcicoles", "printed_page": 43, "other": ["Cormier"], "latin_as_printed": ["Sorbus domestica L."]}],
                   "trophic_key": {"steps": [{"id": "Q1", "text": "au moins une", "yes": "R_A", "no": "Q2"}], "results": {"R_A": "ACIDE"}, "groups": {}}},
                  open(gp, "w", encoding="utf-8"))
        sv = server(tmp)
        sv.session.build_args = {"--groupes-indicateurs": gp}
        return sv, gp

    def test_coches(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv, gp = self._sv(tmp)
            r = saisie.relecture_get(sv)
            self.assertEqual([x["id"] for x in r["items"]], ["GR1", "TK_Q1"])
            self.assertEqual(r["items"][0]["page"], 46)                      # p. 43 imprimée = page 46 du fichier
            self.assertFalse(r["pdf_ok"])
            out = saisie.relecture_save(sv, {"reviews": {"GR1": {"status": "ok"}, "TK_Q1": {"status": "corriger", "note": "non : Q3"}}})
            self.assertEqual(out["reviews"]["TK_Q1"]["note"], "non : Q3")
            self.assertTrue(os.path.exists(gp.replace(".json", ".relecture.json")))
            self.assertNotIn("verified", open(gp, encoding="utf-8").read())   # le relevé n'est pas touché
            for bad in ({"reviews": {"XX": {"status": "ok"}}}, {"reviews": {"GR1": {"status": "vérifié par l'IA"}}}, {"reviews": []}):
                with self.assertRaises(saisie.InputError):
                    saisie.relecture_save(sv, bad)
            with self.assertRaises(saisie.InputError):
                saisie.relecture_page(sv, {"page": 1})                      # page non relevée


class CheminCleTests(unittest.TestCase):
    """Lot G135 : chemin de la clé repris des réponses du rédacteur pour les notes du brouillon (2.4)."""
    def test_chemin(self) -> None:
        import json
        import flore_ref
        with tempfile.TemporaryDirectory() as tmp:
            gp = os.path.join(tmp, "x-groupes-indicateurs.json")
            json.dump({"trophic_key": {"results": {"R_MAD": "MÉSOACIDIPHILE"}}}, open(gp, "w", encoding="utf-8"))
            json.dump({"entry": "G1", "source": "S", "read_mode": "lecture IA",
                       "steps": [{"id": "G1", "series": "Clé (p. 48)", "text": "Série 2 ? molinie", "yes": "T9", "no": "TR1"},
                                 {"id": "TR1", "series": "Série 1", "text": "Niveau", "trophic": [["R_MAD", "T1113"]]}],
                       "types": {"T1113": {"code": "1113", "page": "p. 61"}, "T9": {"code": "2000", "page": "p. 1"}}},
                      open(gp.replace("-groupes-indicateurs", "-cle-stations"), "w", encoding="utf-8"))
            ap = os.path.join(tmp, "cle_stations.json")
            self.assertEqual(flore_ref.station_key_walk(gp, ap), {})
            json.dump({"answers": {"1": {"G1": "non", "TR1": "R_MAD"}, "2": {"G1": "non"}}}, open(ap, "w", encoding="utf-8"))
            w = flore_ref.station_key_walk(gp, ap)
            self.assertEqual((w["1"]["type"], w["1"]["steps"][-1][2]), ("1113", "MÉSOACIDIPHILE"))
            self.assertEqual((w["2"]["type"], w["2"]["open"]), ("", "TR1"))


class PhasesTests(unittest.TestCase):
    """Liste de tous les PSG du PC pour « En transition » et « En application » (demande de Loumaye, 16/12)."""
    def test_liste(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            folder = os.path.join(tmp, "f")
            os.makedirs(folder)
            form = os.path.join(folder, "F_v1.xlsx")
            open(form, "w").close()
            with open(os.path.join(folder, "transition.json"), "w", encoding="utf-8") as fh:
                json.dump({"sent": "2027-01-10", "decision": "", "requests": [{"date": "2027-02-01", "answered": ""}]}, fh)
            with open(os.path.join(folder, "suivi.json"), "w", encoding="utf-8") as fh:
                json.dump({"items": {"a": {"state": "fait"}, "b": {"state": "reporte"}}}, fh)
            cfg = os.path.join(folder, "saisie.json")
            with open(cfg, "w", encoding="utf-8") as fh:
                json.dump({"form": form}, fh)
            entry = {"config": cfg, "property": "Bois X", "training": False, "current": True, "error": ""}
            old_list, old_prog = saisie.psg_list, saisie.f.read_programme
            saisie.psg_list = lambda server: {"psg": [entry]}
            saisie.f.read_programme = lambda path: [{"year": "2027", "row": "Coupes 4"}, {"year": "", "row": "Coupes 5"}, {"year": "2030", "row": "Travaux 4"}]
            try:
                x = saisie.phases_list(types.SimpleNamespace())["psg"][0]
            finally:
                saisie.psg_list, saisie.f.read_programme = old_list, old_prog
            self.assertEqual((x["transition"]["sent"], x["transition"]["open"]), ("2027-01-10", 1))
            self.assertEqual((x["gestion"]["n_devis"], x["gestion"]["devis_oldest"]), (0, ""))      # lot G144
            self.assertNotIn("phone", x)                                                         # pas de séance : rien n'est lu
            self.assertEqual({k: x["suivi"][k] for k in ("planned", "fait", "reporte", "abandonne")}, {"planned": 2, "fait": 1, "reporte": 1, "abandonne": 0})


class SuiviTests(unittest.TestCase):
    def test_enregistre_et_relit(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            self.assertEqual(saisie.suivi_get(sv)["items"], {})
            items = {"cuts|3-T3|2027|coupe de transformation|1": {"state": "fait", "date": "2027-03-01", "ha": "1,3", "note": "ETF"},
                     "works|2-T2|2028|enrichissement|1": {"state": "reporte", "to_year": "2029"},
                     "works|2-T2|2029|dépressage|1": {"state": "", "note": ""}}
            out = saisie.suivi_save(sv, {"items": items})["items"]
            self.assertEqual(sorted(out), sorted(list(items)[:2]))            # ligne vide : non gardée
            self.assertEqual(out["cuts|3-T3|2027|coupe de transformation|1"]["ha"], "1.3")
            self.assertEqual(saisie.suivi_get(sv)["items"], out)
            saisie.suivi_save(sv, {"items": {}})
            self.assertEqual(len([f for f in os.listdir(tmp) if f.startswith("suivi")]), 1)   # pas de fichier avant la séance : rien à copier
            sv2 = server(tmp)                                                                    # nouvelle séance : une copie de l'état d'avant
            saisie.suivi_save(sv2, {"items": items})
            saisie.suivi_save(sv2, {"items": items})
            self.assertEqual(sorted(f for f in os.listdir(tmp) if f.startswith("suivi")), ["suivi.1.json", "suivi.json"])

    def test_refus(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            for bad in ({"state": "peut-être"}, {"state": "fait", "date": "1er mars"}, {"state": "reporte", "to_year": "l'an prochain"},
                        {"state": "fait", "ha": "beaucoup"}, {"note": "x" * 401}):
                with self.assertRaises(saisie.InputError):
                    saisie.suivi_save(server(tmp), {"items": {"k": bad}})
            self.assertFalse(os.path.exists(os.path.join(tmp, "suivi.json")))

    def test_page(self) -> None:
        with open(os.path.join(HERE, "saisie.html"), encoding="utf-8") as fh:
            page = fh.read()
        # demande de Loumaye (16/12) : transition et application hors du menu de rédaction, pages à part
        self.assertNotIn('data-view="trans"', page)
        self.assertNotIn('data-view="suivi"', page)
        self.assertIn('<div id="view-trans" class="hm mp"', page)
        self.assertIn("function phasePage", page)
        for m in ("function phaseList", "tous mes PSG", "/api/phases", "openPhase(\"trans\")", "openPhase(\"suivi\")"):
            self.assertIn(m, page)
        for m in ("function renderSuivi", 'id="view-suivi"', "Suivi du PSG", "en retard", "Bilan par unité", "function renderTrans", "function bkCard", "Sauvegarder mon dossier", "function chgCard", "/api/changements", "function parcoursCard", "Mon parcours", "function phFold", "ph-tl", "Tous mes PSG", "Ventes de bois", "Dépenses réelles", "/api/gestion", "Prévu et réel, année par année", "Carnet de la forêt", "/api/carnet/photo", "/api/martelage/calcul", "/api/inventaire", "Compter les arbres marqués", "À faire prochainement", "function stnWalk", "/api/cle-stations", "function rlxOpen", "Plantes à chercher", "Ouvrir la gestion de cette forêt", "lp-steps", "const viewDocs", "const viewBilan", "/api/classeur/fichier", "/api/classeur/ouvrir", "/api/bilan", "function clAdd", "Classeur vide",
                  "Joindre une pièce", "gp-nav", "gp-card", "Vue d'ensemble", "Derniers mouvements", "du programme déclaré fait", "Où en est le dossier", "Carte de la gestion", "function homeRappels", "Rappels de gestion", "devis en attente", "gc-fond", "gc-zoom", "Voir toute la forêt", "Fond : aucun", "gc-fiche", "/api/gestion/telephone", "function gsFlush", "const telPanel", "tel-recu", "Ajouter au carnet", "Ajouter aux martelages", "Ne pas reprendre", " du téléphone · ", "tout est déclaré fait", "au programme, année non écrite", "unitsOf(x.r.unit).includes(c)", '"prog:" + x.key', "Étapes de la transition", "Télécharger (tableur)", "Solde = ventes − dépenses réelles", "Un devis n'est pas une dépense réelle", '["docs", "Documents", PH_I.folder], ["bilan", "Bilans", PH_I.pie]', 'v === "cbps" || v === "trans" || v === "suivi");'):
            self.assertIn(m, page)
        # lot G145 : arbres verts ou secs au martelage, bois sec à part à l'inventaire et sur les placettes reçues
        for m in ("mkDead = false", '"Arbres verts"', '"Arbres secs"', "const mkDeadN", '", dont " + mkMortes(n)', '" · dont " + mkMortes(x.dead)', "Arbres secs marqués",
                  "volume du bois sec", "cd.volume.reason", "const telIgn", "tel-ign", '"Reproposer"', "restore: [x.id]", 'telIgn("journal")', 'telIgn("marks")', '"écartées ou supprimées"', '"écartés ou supprimés"',
                  "const uDead = BIL.units.some((u) => u.dead > 0)", '["dont sèches"]', '", dont tiges sèches"', ".ph-seg button.on { color:#fff !important; }", ".ph-seg button.sec.on { background:#5b4636;", "ph-seg sm duo", '"sec on" : "sec"', "tiges sèches / ha", "m² / ha de bois sec", "aucun tarif validé pour le bois sec", "Bois sec sur pied, à part : ",
                  "dont tiges sèches", "dead: true }"):
            self.assertIn(m, page)


if __name__ == "__main__":
    unittest.main()
