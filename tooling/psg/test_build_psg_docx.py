#!/usr/bin/env python3
"""Contrôles du générateur de PSG (lot PSG-G1), sur des données d'essai minimales (aucune donnée réelle).

  python tooling/psg/test_build_psg_docx.py            # tests sur données d'essai
  python tooling/psg/test_build_psg_docx.py DOCX MANIFEST   # contrôle d'un brouillon produit
"""
from __future__ import annotations

import csv
import hashlib
import json
import os
import sys
import tempfile
import unittest
import zipfile
import xml.etree.ElementTree as ET

sys.path.insert(0, os.path.dirname(__file__))
import build_psg_docx as g  # noqa: E402
import psg_form as f  # noqa: E402
import relief as rl  # noqa: E402
import geologie as geo  # noqa: E402
import climat as cl  # noqa: E402
import cartes as ca  # noqa: E402
import enjeux as ej  # noqa: E402
import propositions as pr  # noqa: E402

W = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"


def paragraphs(docx: str) -> list[tuple[str, str]]:
    """(style, texte) de chaque paragraphe du corps ; lève une erreur si un XML est mal formé. Lot G84 : le fichier de
    notes joint (« _notes.docx ») est lu à la suite, comme s'il terminait le document."""
    out = _paragraphs(docx)
    if os.path.exists(g.notes_path(docx)):
        out += _paragraphs(g.notes_path(docx))
    return out


def _paragraphs(docx: str) -> list[tuple[str, str]]:
    with zipfile.ZipFile(docx) as z:
        for n in z.namelist():
            if n.endswith(".xml") or n.endswith(".rels"):
                ET.fromstring(z.read(n))
        root = ET.fromstring(z.read("word/document.xml"))
    out = []
    for p in root.iter(W + "p"):
        st = p.find(f"{W}pPr/{W}pStyle")
        out.append((st.get(W + "val") if st is not None else "", "".join(t.text or "" for t in p.iter(W + "t"))))
    return out


def check_docx(docx: str, manifest: dict) -> list[str]:
    """Contrôles structurels ; renvoie la liste des anomalies (vide = conforme)."""
    errs = []
    ps = paragraphs(docx)
    body = ps[:next((i for i, (_, t) in enumerate(ps) if t.startswith("NOTES POUR LE RÉDACTEUR")), len(ps))]   # lot G72
    heads = [t for s, t in body if s in ("Heading1", "Heading2") and t not in ("SOMMAIRE", g.SOURCES_ANNEX)]
    want = [t.upper() if lvl == 1 else t for _, lvl, t in g.RUBRICS]
    if heads != want:
        errs.append(f"titres : {len(heads)} trouvés, ordre ou libellés différents du sommaire")
    text = "\n".join(t for _, t in ps)
    for bad in ("None", "nan", "{", "}"):
        if bad in text.split() or (bad in "{}" and bad in text):
            errs.append(f"texte suspect : {bad!r}")
    # chaque rubrique terminale : contenu, et « À COMPLÉTER » si et seulement si elle n'est pas remplie
    idx = [i for i, (s, _) in enumerate(ps) if s.startswith("Heading")]
    for rid, lvl, title in g.LEAVES:
        t = title.upper() if lvl == 1 else title
        i = next(i for i in idx if ps[i][1] == t)
        nxt = next((j for j in idx if j > i), len(ps))
        body = [x for x in ps[i + 1:nxt] if x[1].strip()]
        has_todo = any(x[1] == g.TODO for x in body)
        status = manifest["rubrics"][rid]
        if not body:
            errs.append(f"{rid} : vide")
        if (status != "rempli") != has_todo:
            errs.append(f"{rid} : statut {status} incohérent avec la présence de « {g.TODO} »")
    c = manifest["counts"]
    if c["rempli"] + c["partiel"] + c["a_completer"] != len(g.LEAVES):
        errs.append("décompte des rubriques incohérent")
    return errs


def write_fixture(d: str, strict_runs: int = 1, slope: str = "12") -> tuple[str, str]:
    recon = {
        "property": {"name": "Forêt d'essai", "department_code": "99", "psg_start": "2030-01-01", "psg_end": "2049-12-31",
                     "area_psg_declared_ha": 3.5, "area_wooded_declared_ha": 3.5, "declared_area_source": "essai"},
        "owner": [{"display_name": "Propriétaire d'essai", "kind": "natural_person", "right": "full"}],
        "cadastral": [
            {"commune_name": "Alpha", "lieu_dit": "Le bois", "section": "A", "number": "1", "area_cadastral_m2": 20000,
             "area_wooded_declared_ha": 2.0, "cadastral_nature": "Bois"},
            {"commune_name": "Beta", "lieu_dit": None, "section": "B", "number": "2", "area_cadastral_m2": 15000,
             "area_wooded_declared_ha": 1.5, "cadastral_nature": None}],
        "forest_parcels": [{"code": "1", "area_declared_ha": 3.5}],
        "units": [{"fp": "1", "code": "1-T1", "area_declared_ha": 2.0, "stand_type_code": "T1", "stand_type_label": "Futaie"},
                  {"fp": "1", "code": "1-T2", "area_declared_ha": 1.5, "stand_type_code": "T2", "stand_type_label": "Taillis"}],
        "declared_gap": {"mu_minus_psg_ha": 0},
    }
    rp = os.path.join(d, "export.json")
    json.dump(recon, open(rp, "w", encoding="utf-8"))
    db = os.path.join(d, "db")
    os.makedirs(db)
    with open(os.path.join(db, "db4c_runs.csv"), "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["run_id", "coverage_policy", "engine_version"])
        for i in range(strict_runs):
            w.writerow([f"run{i}", "strict", "essai@1"])
        w.writerow(["runX", "usable_plots_only", "essai@1"])
    cols = ["run_id", "scope", "stratum", "metric_code", "estimator", "species_label", "class_label", "species_code",
            "status", "value", "standard_error", "n_plots", "reason_code", "input_provenance"]
    rows = [
        ["run0", "plot", "S1", "area", "", "", "", "", "COMPUTED", "0.1", "", "1", "", json.dumps({"parameters": {"slopePct": slope}})],
        ["run0", "stratum", "S1", "n_ha", g.STRICT_ESTIMATOR, "", "", "", "COMPUTED", "400", "50", "3", "", ""],
        ["run0", "stratum", "S1", "g_ha", g.STRICT_ESTIMATOR, "", "", "", "COMPUTED", "20.5", "2", "3", "", ""],
        ["run0", "stratum", "S1", "dg", g.STRICT_ESTIMATOR, "", "", "", "COMPUTED", "25.5", "", "3", "", ""],
        ["run0", "stratum", "S1", "dm", g.STRICT_ESTIMATOR, "", "", "", "NOT_COMPUTABLE", "", "", "3", "NO_DATA", ""],
        ["run0", "stratum", "S1", "share_g", g.STRICT_ESTIMATOR, "Chêne", "", "", "COMPUTED", "0.9", "", "3", "", ""],
        ["run0", "stratum", "S1", "share_g", g.STRICT_ESTIMATOR, "Hêtre", "", "", "COMPUTED", "0.04", "", "3", "", ""],
        ["run0", "stratum", "S1", "hdom", "", "", "", "", "NOT_COMPUTABLE", "", "", "3", "NO_HEIGHT_DATA", ""],
        ["run0", "stratum", "S1", "v_ha", "", "", "", "", "NOT_COMPUTABLE", "", "", "3", "NO_ACTIVE_TARIFF", ""],
        ["runX", "stratum", "S1", "n_ha", g.STRICT_ESTIMATOR, "", "", "", "COMPUTED", "999", "1", "3", "", ""],
    ]
    with open(os.path.join(db, "db4c_results.csv"), "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(cols)
        w.writerows(rows)
    return rp, db


def run_build(d: str, rp: str, db: str, decisions: list | None = None) -> tuple[str, dict, str]:
    out = os.path.join(d, "psg.docx")
    doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), decisions or [])
    g.write_docx(doc, out)
    return out, man, hashlib.sha256(open(out, "rb").read()).hexdigest()


PRJ93 = ('PROJCS["RGF93_Lambert_93",GEOGCS["GCS_RGF_1993",DATUM["D_RGF_1993",SPHEROID["GRS_1980",6378137.0,298.257222101]],'
         'PRIMEM["Greenwich",0.0],UNIT["Degree",0.0174532925199433]],PROJECTION["Lambert_Conformal_Conic"],'
         'PARAMETER["False_Easting",700000.0],PARAMETER["False_Northing",6600000.0],PARAMETER["Central_Meridian",3.0],'
         'PARAMETER["Standard_Parallel_1",44.0],PARAMETER["Standard_Parallel_2",49.0],PARAMETER["Latitude_Of_Origin",46.5],UNIT["Meter",1.0]]')
GUIDE = {"guide": "guide-essai", "citation": "Guide d'essai", "verified_by_user": False, "units": [
    {"unit": 1, "title": "Station une", "printed_page": 22,
     "production": {"conseillees": ["chêne sessile", "hêtre¹"], "possibles": ["douglas"], "a_eviter": ["peupliers"]},
     "patrimoniale": {"conseillees": ["chêne sessile (gras)", "charme"]}, "notes": {"1": "hors sol engorgé"}},
    {"unit": 2, "title": "Station deux", "printed_page": 23,
     "production": {"conseillees": [], "possibles": ["essences existantes"], "a_eviter": ["résineux"]},
     "patrimoniale": {"conseillees": ["aulne glutineux (gras)"]}, "notes": {}}]}
XL93, YL93 = 824720.44990208, 6631812.75472927   # IGN WFS, parcelle 71426 0H 0013, EPSG:2154, 2026-12-10


class PsgG1(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.d = self.tmp.name

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def test_pg01_structure_complete(self) -> None:
        out, man, _ = run_build(self.d, *write_fixture(self.d))
        ps = paragraphs(out)
        first_heading = next(i for i, (st, _) in enumerate(ps) if st.startswith("Heading"))
        self.assertNotIn(g.TODO, [t for _, t in ps[:first_heading]])   # pas d'encadré sur la page de couverture
        self.assertEqual(check_docx(out, man), [])
        self.assertEqual(len(man["rubrics"]), 27)
        self.assertEqual(man["model"], "CNPF-IFC-2026")

    def test_pg02_deterministe(self) -> None:
        rp, db = write_fixture(self.d)
        _, _, h1 = run_build(self.d, rp, db)
        _, _, h2 = run_build(self.d, rp, db)
        self.assertEqual(h1, h2)

    def test_pg03_valeurs_reprises_sans_invention(self) -> None:
        out, man, _ = run_build(self.d, *write_fixture(self.d))
        text = "\n".join(t for _, t in paragraphs(out))
        self.assertIn("400 (± 50)", text)                # densité et erreur type du run strict
        self.assertNotIn("999", text)                    # run non strict ignoré
        self.assertIn("20,5 (± 2,0)", text)
        self.assertIn("non calculable (NO_DATA)", text)  # motif repris tel quel
        self.assertIn("Chêne 90 %", text)
        self.assertNotIn("Hêtre", text)                  # sous le seuil d'affichage de 5 %
        self.assertIn("volume : aucun tarif de cubage actif.", text)          # lot G175 : sans le code du moteur
        self.assertNotIn("(NO_ACTIVE_TARIFF)", text)          # le code reste dans la note sur les motifs du moteur
        self.assertIn("de 12 à 12 %", text)
        self.assertIn("Période d'application : 2030 - 2049 (20 ans)", text)     # lot G72 : page de garde du PSG des Combes
        self.assertIn("Chêne (1 strate)", text)            # essences principales, rubrique 3.1
        self.assertIn("les totaux par parcelle, par type et de l'annexe 1 égalent la surface", text)
        self.assertEqual(man["counts"], {"rempli": 0, "partiel": 8, "a_completer": 19})   # lot G56 : 2.1-2 proposé

    def test_pg04_decision_guide_reprise(self) -> None:
        dec = [{"rule_code": "COMBES_GUIDE_STATIONS", "superseded": False, "statement": "Guide X retenu.", "version": 1,
                "effective_from": "2030-01-01", "normative_force": "manager_choice"}]
        out, man, _ = run_build(self.d, *write_fixture(self.d), decisions=dec)
        self.assertIn("Guide X retenu.", [t for _, t in paragraphs(out)])
        self.assertEqual(man["rubrics"]["2.1"], "partiel")
        dec[0]["superseded"] = True
        b = os.path.join(self.d, "b")
        os.makedirs(b)
        _, man2, _ = run_build(b, *write_fixture(b), decisions=dec)
        self.assertEqual(man2["rubrics"]["2.1"], "partiel")       # lot G56 : « aucun guide retenu » proposé

    def test_pg05_run_strict_ambigu_refuse(self) -> None:
        rp, db = write_fixture(self.d, strict_runs=2)
        with self.assertRaises(SystemExit):
            g.load_inventory(db)

    def test_pg06_sans_pente(self) -> None:
        out, man, _ = run_build(self.d, *write_fixture(self.d, slope=""))
        self.assertNotIn("Pentes relevées", "\n".join(t for _, t in paragraphs(out)))
        self.assertEqual(check_docx(out, man), [])

    def test_pg08_ecart_de_surface_signale(self) -> None:
        rp, db = write_fixture(self.d)
        recon = json.load(open(rp, encoding="utf-8"))
        recon["units"][1]["area_declared_ha"] = 1.49   # mutation : somme des types 3,49 ha pour 3,5 ha
        json.dump(recon, open(rp, "w", encoding="utf-8"))
        out, man, _ = run_build(self.d, rp, db)
        text = "\n".join(t for _, t in paragraphs(out))
        self.assertIn("types de peuplement 3,4900 ha (écart -0,0100 ha)", text)
        self.assertEqual(man["area_checks"]["types de peuplement"], 3.49)
        self.assertEqual(check_docx(out, man), [])

    def test_pg07_controle_detecte_une_rubrique_vide(self) -> None:
        out, man, _ = run_build(self.d, *write_fixture(self.d))
        man = json.loads(json.dumps(man))
        man["rubrics"]["5.2"] = "rempli"   # mutation : statut faux
        self.assertTrue(any("5.2" in e for e in check_docx(out, man)))

    def test_pg09_fiche_aller_retour(self) -> None:
        rp, db = write_fixture(self.d)
        _, man, _ = run_build(self.d, rp, db)
        qs = man["questions"]
        self.assertIn("4.2-1", qs)
        form = os.path.join(self.d, "fiche.xlsx")
        rows = [(k, q["rubric"], q["question"], "Production de bois d'œuvre de chêne <priorité 1> & chasse" if k == "4.2-1" else "")
                for k, q in qs.items()]
        f.write_form(form, rows, "essai")
        ans = f.read_answers(form)
        self.assertEqual(ans, {"4.2-1": "Production de bois d'œuvre de chêne <priorité 1> & chasse"})
        doc, man2 = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], ans, "fiche essai")
        out = os.path.join(self.d, "psg2.docx")
        g.write_docx(doc, out)
        text = [t for _, t in paragraphs(out)]
        # lot G49 : mode automatique par défaut, la réponse est reprise en phrase sous une introduction tirée de la question
        self.assertIn("Objectifs de gestion : Production de bois d'œuvre de chêne <priorité 1> & chasse.", text)
        self.assertTrue(any("déclaration du propriétaire ou du gestionnaire (fiche essai), mise en forme par l'application" in t
                            for t in text))
        self.assertEqual(man2["rubrics"]["4.2"], "rempli")
        self.assertEqual(check_docx(out, man2), [])
        # mode manuel : réponse telle qu'écrite ; mode corrigé : texte du rédacteur
        rows = [r + (("manuel", "") if r[0] == "4.2-1" else ("", "")) for r in rows]
        f.write_form(form, rows, "essai")
        red = f.read_redaction(form)
        self.assertEqual(red, {"4.2-1": {"mode": "manuel", "text": ""}})
        doc, _ = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], ans, "fiche essai", redaction=red)
        g.write_docx(doc, out)
        self.assertIn("Production de bois d'œuvre de chêne <priorité 1> & chasse", [t for _, t in paragraphs(out)])
        doc, _ = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], ans, "fiche essai",
                         redaction={"4.2-1": {"mode": "corrigé", "text": "Premier objectif : produire du chêne de qualité.\n\nSecond : la chasse."}})
        g.write_docx(doc, out)
        text = [t for _, t in paragraphs(out)]
        self.assertIn("Premier objectif : produire du chêne de qualité.", text)
        self.assertIn("Second : la chasse.", text)
        self.assertTrue(any("texte corrigé par le rédacteur" in t for t in text))

    def test_pg10_toutes_reponses_toutes_rubriques_remplies(self) -> None:
        rp, db = write_fixture(self.d)
        _, man, _ = run_build(self.d, rp, db)
        ans = {k: "réponse " + k for k in man["questions"]}
        prog = [{"row": "4", "year": "2031", "unit": "1-T1", "cut": "Coupe d'éclaircie", "cut_ha": "2"}]
        guide = dict(GUIDE, verified_by_user=True)
        sts = {"1-T1": {"station": "1", "objective": ""}, "1-T2": {"station": "2", "objective": "valeur patrimoniale"}}
        doc, man2 = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], ans, programme=prog,
                            stations=sts, station_guide=guide)
        out = os.path.join(self.d, "psg3.docx")
        g.write_docx(doc, out)
        self.assertEqual(man2["counts"]["rempli"], len(g.LEAVES))
        self.assertEqual(check_docx(out, man2), [])
        self.assertNotIn(g.TODO, [t for _, t in paragraphs(out)])

    def test_pg11_cle_inconnue_signalee(self) -> None:
        rp, db = write_fixture(self.d)
        _, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {"9.9-1": "x"})
        self.assertEqual(man["unknown_answer_keys"], ["9.9-1"])

    def test_pg12_fiche_mal_formee_refusee(self) -> None:
        form = os.path.join(self.d, "fiche.xlsx")
        f.write_form(form, [("4.2-1", "r", "q", "a"), ("4.2-1", "r", "q", "b")], "essai")
        with self.assertRaises(SystemExit):
            f.read_answers(form)

    def test_pg13_programme_repris_trie(self) -> None:
        rp, db = write_fixture(self.d)
        prog = [{"row": "5", "year": "2035", "unit": "1", "work": "Dégagement de régénération", "work_ha": "0,5"},
                {"row": "4", "year": "2031.0", "unit": "1-t1", "cut": "Coupe d'éclaircie", "cut_ha": "2", "rate": "25 % de G",
                 "old": "Oui", "old_infra": "route départementale, 50 m"}]
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, programme=prog)
        out = os.path.join(self.d, "p.docx")
        g.write_docx(doc, out)
        text = [t for _, t in paragraphs(out)]
        i, j = text.index("2031"), text.index("2035")
        self.assertLess(i, j)                                  # coupes puis travaux
        self.assertEqual(text[i + 1], "1-T1")                  # code normalisé
        self.assertIn("Coupe d'éclaircie", text)
        self.assertLess(text.index("Coupes (1) :"), text.index("Travaux (1) :"))   # deux tableaux distincts
        self.assertEqual(text[j + 2:j + 4], ["Dégagement de régénération", "0,50"])
        self.assertIn("oui : route départementale, 50 m", text)
        self.assertIn("Surfaces cumulées sur la période : coupes 2,00 ha ; travaux 0,50 ha.", text)
        self.assertEqual(man["rubrics"]["5.2"], "rempli")
        self.assertEqual(man["programme"], {"rows_ok": 2, "rows_rejected": []})
        self.assertEqual(check_docx(out, man), [])

    def test_pg14_programme_lignes_refusees(self) -> None:
        rp, db = write_fixture(self.d)
        prog = [{"row": "4", "year": "2029", "unit": "1-T1", "cut": "Coupe rase", "cut_ha": "1"},       # hors période
                {"row": "5", "year": "2031", "unit": "9", "cut": "Coupe rase", "cut_ha": "1"},          # parcelle inconnue
                {"row": "6", "year": "2031", "unit": "1-T2", "cut": "Coupe rase", "cut_ha": "1,6"},     # > 1,5 ha
                {"row": "7", "year": "2031", "unit": "1", "obs": "rien"},                                # ni coupe ni travaux
                {"row": "8", "year": "2031", "unit": "1", "work": "Dépressage", "old": "oui"},          # surface, OLD
                {"row": "9", "year": "2031", "unit": "1.0", "work": "Dépressage", "work_ha": "1"}]      # valide
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, programme=prog)
        out = os.path.join(self.d, "p.docx")
        g.write_docx(doc, out)
        rej = {r["row"]: r["reasons"] for r in man["programme"]["rows_rejected"]}
        self.assertEqual(sorted(rej), ["4", "5", "6", "7", "8"])
        self.assertIn("hors de la période 2030-2049", rej["4"])
        self.assertIn("« 9 » inconnue", rej["5"])
        self.assertIn("supérieure à celle de 1-T2 (1,50 ha)", rej["6"])
        self.assertIn("ni coupe ni travaux", rej["7"])
        self.assertIn("absente ou invalide", rej["8"])
        self.assertIn("OLD « oui » sans infrastructure", rej["8"])
        self.assertEqual(man["programme"]["rows_ok"], 1)
        self.assertEqual(man["rubrics"]["5.2"], "partiel")
        self.assertEqual(check_docx(out, man), [])

    def test_pg15_feuille_programme_aller_retour(self) -> None:
        form = os.path.join(self.d, "fiche.xlsx")
        prog = [{"year": "2031", "unit": "1-T1", "cut": "Coupe d'éclaircie", "cut_ha": "2", "obs": "a & <b>"}]
        f.write_form(form, [("4.2-1", "r", "q", "")], "essai", programme=prog)
        got = f.read_programme(form)
        self.assertEqual(len(got), 1)
        self.assertEqual((got[0]["year"], got[0]["unit"], got[0]["cut"], got[0]["obs"], got[0]["row"]),
                         ("2031", "1-T1", "Coupe d'éclaircie", "a & <b>", "Coupes 4"))
        # ligne mixte d'une ancienne feuille « Programme » : répartie sur les deux feuilles
        mixed = [{"year": "2032", "unit": "1", "cut": "Balivage", "cut_ha": "1", "work": "Dépressage", "work_ha": "1", "obs": "x"}]
        f.write_form(form, [("4.2-1", "r", "q", "")], "essai", programme=mixed)
        got = f.read_programme(form)
        self.assertEqual([(r["row"], r.get("cut"), r.get("work")) for r in got],
                         [("Coupes 4", "Balivage", None), ("Travaux 4", None, "Dépressage")])
        rp, db = write_fixture(self.d)
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, programme=got)
        self.assertEqual(man["programme"], {"rows_ok": 2, "rows_rejected": []})
        self.assertEqual(f.read_answers(form), {})

    def test_pg16_relief_plan_incline_vers_le_sud(self) -> None:
        # Carré de 200 m ; altitude croissante vers le nord de 10 m pour 100 m : pente 10 %, exposition S.
        lat0, lon0 = 46.77, 4.62
        dlat, dlon = 200 / 110540, 200 / (111320 * __import__("math").cos(__import__("math").radians(lat0)))
        sq = [[[lon0, lat0], [lon0 + dlon, lat0], [lon0 + dlon, lat0 + dlat], [lon0, lat0 + dlat], [lon0, lat0]]]
        parcels = {"P": [sq]}
        grid = rl.make_grid(parcels, 25)
        grid["z"] = [400 + 0.1 * (j * grid["dlat"] * grid["my"]) for j in range(grid["ny"]) for i in range(grid["nx"])]
        res = rl.summarize(parcels, grid)
        a = res["all"]
        self.assertGreater(a["n_points"], 40)
        self.assertAlmostEqual(a["slope_mean_pct"], 10.0, places=6)
        self.assertEqual(a["aspect_counts"]["S"], a["n_points"])
        # trou : un anneau intérieur exclut ses points
        hole = [[lon0 + dlon / 4, lat0 + dlat / 4], [lon0 + 3 * dlon / 4, lat0 + dlat / 4], [lon0 + 3 * dlon / 4, lat0 + 3 * dlat / 4],
                [lon0 + dlon / 4, lat0 + 3 * dlat / 4], [lon0 + dlon / 4, lat0 + dlat / 4]]
        res2 = rl.summarize({"P": [[sq[0], hole]]}, grid)
        self.assertLess(res2["all"]["n_points"], a["n_points"])
        # point sans donnée exclu, ses voisins perdent pente et exposition
        grid["z"][(grid["ny"] // 2) * grid["nx"] + grid["nx"] // 2] = rl.NODATA
        res3 = rl.summarize(parcels, grid)
        self.assertEqual(res3["all"]["n_points"], a["n_points"] - 1)
        self.assertEqual(res3["all"]["n_aspect"], a["n_points"] - 5)

    def test_pg17_relief_dans_le_psg(self) -> None:
        rp, db = write_fixture(self.d)
        relief = {"step_m": 25.0, "parcels": {"a": {}, "b": {}}, "source": {"resource": "ign_rge_alti_wld", "fetched": "2026-12-10T17:00:00Z"},
                  "all": {"n_points": 56, "alt_min": 401.0, "alt_max": 497.3, "alt_mean": 456.4, "slope_mean_pct": 18.4,
                          "slope_max_pct": 53.6, "n_aspect": 56, "aspect_counts": {"N": 0, "NE": 0, "E": 7, "SE": 14, "S": 14, "SO": 7, "O": 14, "NO": 0}}}
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, relief=relief)
        out = os.path.join(self.d, "r.docx")
        g.write_docx(doc, out)
        text = "\n".join(t for _, t in paragraphs(out))
        self.assertIn("altitude de 401 à 497 m, moyenne 456 m ; pente moyenne 18 %, maximale 54 %", text)
        self.assertIn("environ 3,5 ha", text)
        self.assertIn("RGE ALTI", text)
        self.assertEqual(man["rubrics"]["2.5"], "rempli")
        self.assertNotIn("2.5-1", man["questions"])
        self.assertEqual(check_docx(out, man), [])

    def test_pg18_projection_lambert93(self) -> None:
        prj = os.path.join(self.d, "c.prj")
        open(prj, "w").write('PROJCS["RGF93_Lambert_93",GEOGCS["GCS_RGF_1993",DATUM["D_RGF_1993",SPHEROID["GRS_1980",6378137.0,'
                             '298.257222101]],PRIMEM["Greenwich",0.0],UNIT["Degree",0.0174532925199433]],PROJECTION["Lambert_Conformal_Conic"],'
                             'PARAMETER["False_Easting",700000.0],PARAMETER["False_Northing",6600000.0],PARAMETER["Central_Meridian",3.0],'
                             'PARAMETER["Standard_Parallel_1",44.0],PARAMETER["Standard_Parallel_2",49.0],PARAMETER["Latitude_Of_Origin",46.5],'
                             'UNIT["Meter",1.0]]')
        lam = geo.Lambert(geo.read_prj(prj))
        x, y = lam.forward(3.0, 46.5)
        self.assertAlmostEqual(x, 700000.0, places=3)
        self.assertAlmostEqual(y, 6600000.0, places=3)
        # sommet de la parcelle 71426 H 13 : coordonnées Lambert-93 publiées par le service WFS de l'IGN (2026-12-10)
        x, y = lam.forward(4.63465399, 46.77482554)
        self.assertLess(abs(x - XL93) + abs(y - YL93), 0.02)

    def test_pg19_shapefile_et_geologie(self) -> None:
        # Couche synthétique : deux carrés Lambert-93 côte à côte, le second troué.
        import struct
        base = os.path.join(self.d, "geol")
        open(base + ".prj", "w").write(PRJ93)
        lam = geo.Lambert(geo.read_prj(base + ".prj"))
        x0, y0 = lam.forward(4.62, 46.77)
        sq = lambda a, b, w: [(a, b), (a, b + w), (a + w, b + w), (a + w, b), (a, b)]  # sens horaire
        polys = [[sq(x0, y0, 200)], [sq(x0 + 200, y0, 200), list(reversed(sq(x0 + 250, y0 + 50, 100)))]]
        recs = b""
        for k, rings in enumerate(polys, 1):
            pts = [p for r in rings for p in r]
            xs, ys = [p[0] for p in pts], [p[1] for p in pts]
            body = struct.pack("<i4dii", 5, min(xs), min(ys), max(xs), max(ys), len(rings), len(pts))
            o = 0
            for r in rings:
                body += struct.pack("<i", o); o += len(r)
            body += b"".join(struct.pack("<2d", *p) for p in pts)
            recs += struct.pack(">ii", k, len(body) // 2) + body
        open(base + ".shp", "wb").write(b"\0" * 100 + recs)
        flds = [("NOTATION", 10), ("DESCR", 40), ("CARTE", 4)]
        hdr = struct.pack("<B3BIHH20x", 3, 126, 12, 10, 2, 32 + 32 * len(flds) + 1, 1 + sum(n for _, n in flds))
        for name, n in flds:
            hdr += name.encode().ljust(11, b"\0") + b"C" + b"\0" * 4 + bytes([n]) + b"\0" * 15
        hdr += b"\r"
        rows = [("A", "Granite d'essai", "1"), ("B", "Gneiss d'essai é", "1")]
        body = b"".join(b" " + b"".join(v.encode("cp1252").ljust(n) for v, (_, n) in zip(r, flds)) for r in rows)
        open(base + ".dbf", "wb").write(hdr + body)
        # parcelle WGS 84 couvrant les deux carrés (400 m × 200 m) via la projection inverse approchée
        dlon = 400 / (111320 * __import__("math").cos(__import__("math").radians(46.77)))
        dlat = 200 / 110540
        parcel = {"P": [[[[4.62, 46.77], [4.62 + dlon, 46.77], [4.62 + dlon, 46.77 + dlat], [4.62, 46.77 + dlat], [4.62, 46.77]]]]}
        res = geo.summarize(parcel, base, 10)
        sh = {f["notation"]: f["share"] for f in res["formations"]}
        self.assertEqual(set(sh), {"A", "B"})
        self.assertGreater(res["n_points_sans_formation"], 0)     # trou + débord éventuel
        self.assertGreater(sh["A"], sh["B"])                       # B amputé de son trou
        self.assertEqual(res["formations"][1]["descr"], "Gneiss d'essai é")

    def test_pg20_geologie_dans_le_psg(self) -> None:
        rp, db = write_fixture(self.d)
        geol = {"step_m": 10.0, "n_points": 100, "n_points_sans_formation": 0, "source": {"layer": "GEO050K_HARM_071_S_FGEOL_2154"},
                "formations": [{"notation": "x", "descr": "Leucogranites d'essai", "share": 0.706, "n": 71, "cartes": ["1"]},
                               {"notation": "y", "descr": "Paragneiss d'essai", "share": 0.294, "n": 29, "cartes": ["1"]}]}
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, geologie=geol)
        out = os.path.join(self.d, "g.docx")
        g.write_docx(doc, out)
        text = [t for _, t in paragraphs(out)]
        self.assertIn("Leucogranites d'essai", text)
        self.assertEqual(text[text.index("Leucogranites d'essai") + 1], "71")
        self.assertIn("BD Charm-50", "\n".join(text))
        self.assertEqual(man["rubrics"]["2.3"], "rempli")        # lot G51 : proposition de l'application (à valider)
        self.assertIn("2.3-1", man["proposed"])
        self.assertEqual(check_docx(out, man), [])

    def _fiche(self, folder: str, sid: str, name: str, lat: str, lon: str, alt: int, t: str, p: str, temp: bool = True) -> None:
        os.makedirs(folder, exist_ok=True)
        rows = ["FICHE CLIMATOLOGIQUE;", ";", "Statistiques  1991-2020  et  records;",
                f"{name} (71)      Indicatif : {sid}, alt : {alt}m, lat : {lat}, lon : {lon};",
                "Edité le : 06/12/2026 dans l'état de la base;", "", ""]
        if temp:
            rows += ["Température moyenne (Moyenne en °C);", "            ;" + ";".join(["5"] * 12) + f";{t};", "", "",
                     "Nombre moyen de jours avec;", "Tx >=  30°C ;" + ";".join(["."] * 12) + ";12.5;",
                     "Tn <=   0°C ;" + ";".join(["."] * 12) + ";61.0;"]
        rows += ["Précipitations : Hauteur moyenne mensuelle (mm);", "            ;" + ";".join(["60"] * 12) + f";{p};",
                 "Ces statistiques sont établies sur la période 1991-2020 sauf pour les paramètres suivants :  ETP (2001-2020);"]
        open(os.path.join(folder, f"FICHECLIM_{sid}.data"), "w", encoding="utf-8").write("\n".join(rows) + "\n")

    def test_pg21_fiches_climatologiques(self) -> None:
        fd = os.path.join(self.d, "fiches")
        self._fiche(fd, "71000001", "PRES", "46°46'00\"N", "4°38'00\"E", 300, "11.5", "803.5")
        self._fiche(fd, "71000002", "LOIN", "46°17'40\"N", "4°47'39\"E", 219, "12.1", "850.0")
        self._fiche(fd, "71000003", "PLUIE SEULE", "46°46'10\"N", "4°37'50\"E", 400, "", "900.0", temp=False)
        st = cl.parse_fiche(os.path.join(fd, "FICHECLIM_71000001.data"))
        self.assertEqual((st["t_mean"], st["p_year"], st["frost_days"], st["hot_days"], st["alt"], st["period"]),
                         (11.5, 803.5, 61.0, 12.5, 300, "1991-2020"))
        self.assertAlmostEqual(st["lat"], 46 + 46 / 60, places=6)
        self.assertIn("ETP (2001-2020)", st["exceptions"])
        parcels = {"P": [[[[4.62, 46.77], [4.63, 46.77], [4.63, 46.78], [4.62, 46.77]]]]}
        res = cl.summarize(parcels, fd, 3, 456.0)
        self.assertEqual([s["name"] for s in res["stations"]], ["PRES", "LOIN"])   # fiche sans température écartée
        self.assertEqual(res["stations"][0]["alt_gap_m"], -156.0)
        self.assertLess(res["stations"][0]["distance_km"], 2)
        self.assertAlmostEqual(cl.distance_km(4.0, 46.0, 4.0, 47.0), 111.19, places=1)

    def test_pg22_climat_dans_le_psg(self) -> None:
        rp, db = write_fixture(self.d)
        clim = {"forest_alt_mean": 456.4, "stations": [
            {"id": "71464001", "name": "ST-MAURICE", "distance_km": 12.3, "alt": 300, "alt_gap_m": -156.4, "t_mean": 11.5,
             "p_year": 803.5, "frost_days": 60.7, "hot_days": 23.5, "period": "1991-2020", "edited": "06/12/2026"}]}
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, climat=clim)
        out = os.path.join(self.d, "c.docx")
        g.write_docx(doc, out)
        text = [t for _, t in paragraphs(out)]
        i = text.index("St-Maurice")                                    # lot G99 : minuscules
        self.assertEqual(text[i + 1:i + 7], ["12", "300 (-156)", "11,5", "804", "61", "24"])
        self.assertIn("sans correction d'altitude", "\n".join(text))
        self.assertEqual(man["rubrics"]["2.2"], "rempli")        # lot G51 : station la plus proche proposée
        self.assertIn("2.2-1", man["proposed"])
        self.assertIn("station météorologique de référence", json.dumps(man["questions"]["2.2-1"], ensure_ascii=False))
        self.assertEqual(check_docx(out, man), [])

    def test_pg23_cartes_dans_le_psg(self) -> None:
        import struct
        import zlib
        rp, db = write_fixture(self.d)

        def png(w: int, h: int) -> bytes:
            raw = b"".join(b"\0" + b"\x80\x80\x80" * w for _ in range(h))
            chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
            return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + \
                chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
        maps = {"generated": "2026-12-10T17:40:00Z", "maps": {
            "localisation": {"png": png(90, 64), "width": 900, "m_per_px": 26.2, "zoom": 12, "source": "Plan IGN v2"},
            "parcellaire": {"png": png(90, 100), "width": 900, "m_per_px": 1.637, "zoom": 16, "source": "BD ORTHO"}}}
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, cartes=maps)
        out = os.path.join(self.d, "m.docx")
        g.write_docx(doc, out)
        with zipfile.ZipFile(out) as z:
            names = z.namelist()
            rels = z.read("word/_rels/document.xml.rels").decode()
            xml = z.read("word/document.xml").decode()
        self.assertIn("word/media/image1.png", names)
        self.assertIn("word/media/image2.png", names)
        self.assertIn('Target="media/image2.png"', rels)
        self.assertIn('<wp:extent cx="6120000" cy="6800000"/>', xml)      # 17 cm, rapport 100/90
        text = "\n".join(t for _, t in paragraphs(out))
        self.assertRegex(text, r"environ 1/8\D?700")                       # 900 × 1,637 m sur 17 cm
        self.assertEqual(man["rubrics"]["A2"], "rempli")
        self.assertEqual(man["rubrics"]["A3"], "partiel")
        self.assertEqual(check_docx(out, man), [])

    def test_pg24_outils_cartographiques(self) -> None:
        x, y = ca.lonlat_to_px(0.0, 0.0, 0)
        self.assertAlmostEqual(x, 128.0)
        self.assertAlmostEqual(y, 128.0)
        x, y = ca.lonlat_to_px(180.0, 0.0, 1)
        self.assertAlmostEqual(x, 512.0)
        self.assertEqual(ca.nice_length(370), 200)
        self.assertEqual(ca.nice_length(5300), 5000)
        self.assertEqual(ca.nice_length(1000), 1000)

    def test_pg25_essences_par_unite(self) -> None:
        rp, db = write_fixture(self.d)
        sts = {"1-t1": {"station": "1.0", "objective": ""},              # casse et « 1.0 » d'Excel acceptés
               "9-T9": {"station": "1", "objective": ""},                # unité inconnue
               "1-T2": {"station": "7", "objective": ""}}                # station absente du guide
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, stations=sts, station_guide=GUIDE)
        out = os.path.join(self.d, "e.docx")
        g.write_docx(doc, out)
        text = [t for _, t in paragraphs(out)]
        i = text.index("1-T1")
        self.assertEqual(text[i + 1:i + 6], ["1 : Station une", "production ligneuse (par défaut, objectif non saisi)",
                                             "chêne sessile, hêtre¹", "douglas", "peupliers"])
        joined = "\n".join(text)
        self.assertIn("Unité stationnelle 1, note 1 : hors sol engorgé", joined)
        self.assertIn("NON VÉRIFIÉ par le rédacteur", joined)
        self.assertIn("unité 9-T9 : unité de gestion inconnue", joined)
        self.assertIn("unité 1-T2 : unité stationnelle « 7 » absente du guide", joined)
        self.assertIn("application ne détermine pas la station", joined)      # lot G84 : dans le fichier de notes
        self.assertEqual(man["rubrics"]["5.5"], "partiel")
        self.assertEqual(man["stations"]["assigned"], 1)
        self.assertEqual(man["station_guide"]["units"], ["1", "2"])
        self.assertEqual(check_docx(out, man), [])
        # sans guide ni station : à compléter, aucune essence affichée
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {})
        self.assertEqual(man["rubrics"]["5.5"], "a_completer")

    def test_pg26_feuille_stations_aller_retour(self) -> None:
        form = os.path.join(self.d, "fiche.xlsx")
        st = [{"unit": "1-T1", "stand": "Futaie", "area": "2,00", "station": "8", "objective": "production ligneuse", "obs": "a & b"},
              {"unit": "1-T2", "stand": "Taillis", "area": "1,50"}]
        f.write_form(form, [("4.2-1", "r", "q", "")], "essai", stations=st, station_numbers=["1", "2", "8"])
        got = f.read_stations(form)
        self.assertEqual(got, {"1-T1": {"station": "8", "objective": "production ligneuse", "obs": "a & b", "row": "4"}})
        self.assertEqual(f.read_programme(form), [])

    def test_pg27_enjeux_depuis_le_cache(self) -> None:
        cache = os.path.join(self.d, "cache")
        os.makedirs(cache)
        parcels = {"71426-0H-0001": [], "71426-0H-0002": [], "71115-0C-0113": []}
        empty = {"type": "FeatureCollection", "features": []}
        for code in parcels:
            for ep in list(ej.NATURE) + list(ej.GPU):
                mod = "nature" if ep in ej.NATURE else "gpu"
                data = empty
                if ep == "znieff1" and code != "71115-0C-0113":
                    data = {"features": [{"properties": {"id_mnhn": "260030180", "nom": "BOISEMENTS", "url": "https://inpn.mnhn.fr/zone/znieff/260030180"}}]}
                if ep == "assiette-sup-s" and code == "71426-0H-0002":
                    data = {"features": [{"properties": {"suptype": "ac1", "nomsuplitt": "Église"}}]}
                if ep == "prescription-surf" and code == "71426-0H-0001":
                    data = {"features": [{"properties": {"libelle": "Zone humide", "typepsc": "31"}}]}
                json.dump(data, open(os.path.join(cache, ej._cache_name(f"{mod}-{ep}", code)), "w"))
        for insee, feu in (("71426", False), ("71115", True)):
            json.dump({"commune": {"libelle": "C" + insee}, "url": "https://x/" + insee,
                       "risquesNaturels": {"seisme": {"present": True, "libelle": "Séisme"}, "feuForet": {"present": feu, "libelle": "Feu de forêt"}},
                       "risquesTechnologiques": {}}, open(os.path.join(cache, ej._cache_name("georisques-rapport", insee)), "w"))
            json.dump({"totalElements": 0, "content": []}, open(os.path.join(cache, ej._cache_name("georisques-pprn", insee)), "w"))
        json.dump({"fetched": "2026-12-10T18:00:00Z"}, open(os.path.join(cache, "fetch.json"), "w"))
        res = ej.summarize(parcels, cache)
        self.assertEqual([(z["kind"], z["id"], z["parcels"]) for z in res["zones"]],
                         [("znieff1", "260030180", ["71426-0H-0001", "71426-0H-0002"])])
        self.assertEqual(res["urbanisme"]["servitudes"], {"AC1 — Église": ["71426-0H-0002"]})
        self.assertEqual(res["communes"]["71115"]["feu_foret"], True)
        self.assertEqual(res["communes"]["71426"]["naturels"], ["Séisme"])
        # rendu dans le PSG
        rp, db = write_fixture(self.d)
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, enjeux=res)
        out = os.path.join(self.d, "z.docx")
        g.write_docx(doc, out)
        text = [t for _, t in paragraphs(out)]
        i = text.index("Périmètre de protection d'un monument historique")
        self.assertEqual(text[i + 1], "AC1 — Église (1 parcelle)")
        i = text.index("ZNIEFF (type 1 et 2)")
        self.assertEqual(text[i + 1], "BOISEMENTS (260030180, 2/2 parcelles)")
        joined = "\n".join(text)
        # lot G175 : un zonage sans périmètre n'a plus sa ligne de tableau ; il reste nommé dans la phrase qui suit
        self.assertNotIn("Natura 2000", text)
        neg = next(t for t in text if t.startswith("Aucun périmètre recensé pour : "))
        for lab in ("Natura 2000", "réserve naturelle", "site inscrit ou classé", "parc national ou régional"):
            self.assertIn(lab, neg)
        self.assertIn("risques signalés par Géorisques pour les communes (non imprimés dans le PSG)", joined)
        self.assertIn("ne prouve pas son absence en droit", joined)
        self.assertIn("C71115 : signalé", joined)
        self.assertEqual(man["rubrics"]["3.3"], "partiel")
        self.assertEqual(man["rubrics"]["3.5"], "partiel")
        self.assertIn("forêt de protection, arrêté de protection de biotope", json.dumps(man["questions"], ensure_ascii=False))
        self.assertEqual(check_docx(out, man), [])
        i = text.index("Forêt de protection")
        self.assertEqual(text[i + 1], "à vérifier")
        # lot G104 : la réponse 3.3-1 du rédacteur remplace « à vérifier » sur les trois lignes non interrogées
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {"3.3-1": "Aucune"}, enjeux=res)
        g.write_docx(doc, out)
        text = [t for _, t in paragraphs(out)]
        neg = next(t for t in text if t.startswith("Aucun périmètre recensé pour : "))     # lot G175 : dits dans la phrase
        for row in ("forêt de protection", "arrêté de protection de biotope", "réglementation des boisements"):
            self.assertIn(row + " (d'après le rédacteur)", neg)
            self.assertNotIn(row[0].upper() + row[1:], text)
        self.assertNotIn("à vérifier", text)
        self.assertIn("repris de la déclaration du rédacteur", "\n".join(text))
        self.assertEqual(check_docx(out, man), [])

    def _rules(self, validate: bool, works: bool | None = None) -> dict:
        """Relevé dont tous les statuts sont forcés (essai, pas une validation). works : statut des règles de travaux et des renvois."""
        doc = json.load(open(os.path.join(os.path.dirname(__file__), "regles_srgs_bfc_2023.json"), encoding="utf-8"))
        for r in doc["rules"] + [doc["matrix"], doc["renvois"]]:
            ok = validate if works is None or not (r.get("kind") == "works" or r is doc["renvois"]) else works
            r["status"] = "validated" if ok else "candidate"
        return doc

    def test_pg28_regles_candidates_jamais_appliquees(self) -> None:
        plan = {"1-T1": {"classe": "FRE", "itineraire": "1.2", "groupe": "chênes autochtones", "derniere_coupe": "2025", "g": "3"}}
        res = pr.propose(plan, self._rules(False), 2030, 2049)
        self.assertEqual((res["n_rules_validated"], res["proposals"], res["alerts"]), (0, [], []))
        rp, db = write_fixture(self.d)
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {},
                           sylv_rules=self._rules(False), itineraries=plan)
        out = os.path.join(self.d, "r.docx")
        g.write_docx(doc, out)
        joined = "\n".join(t for _, t in paragraphs(out))
        n = len(self._rules(False)["rules"])
        self.assertGreaterEqual(n, 21)
        self.assertIn(f"ne propose rien ({n} règles relevées, au statut « candidate »)", joined)
        self.assertNotIn("Travaux d'après les fiches du SRGS", joined)
        self.assertEqual(man["propositions"]["rules_validated"], 0)
        self.assertEqual(check_docx(out, man), [])

    def test_pg29_propositions_et_alertes(self) -> None:
        rules = self._rules(True)
        plan = {"1-T1": {"classe": "FRE", "itineraire": "1.2", "groupe": "chênes autochtones", "derniere_coupe": "2022", "g": "14"},
                "1-T2": {"classe": "TAS/TAF", "itineraire": "5.1", "derniere_coupe": "2010", "tiges_avenir": "20", "g": "4"},
                "1-T3": {"classe": "MFT", "itineraire": "4.3.1"},
                "1-T4": {"classe": "FRE", "itineraire": "1.1"}}
        res = pr.propose(plan, rules, 2030, 2049)
        t1 = [(x["year"], x["window"]) for x in res["proposals"] if x["unit"] == "1-T1"]
        self.assertEqual(t1, [(2030, [2028, 2042]), (2036, [2036, 2050]), (2042, [2042, 2056]), (2048, [2048, 2062])])
        self.assertTrue([x for x in res["proposals"] if x["unit"] == "1-T1"][0]["late"])
        self.assertEqual({x["rate_max_pct"] for x in res["proposals"] if x["unit"] == "1-T1"}, {30})
        t2 = [x["year"] for x in res["proposals"] if x["unit"] == "1-T2"]
        self.assertEqual(t2, [2030, 2034, 2038, 2042, 2046])           # rotation 4-15 ans (fiche 5.1)
        alerts = {(u, rid) for u, _, rid, _ in res["alerts"]}
        self.assertIn(("1-T2", "SRGS-G03"), alerts)                    # G = 4 : ruiné
        self.assertIn(("1-T2", "SRGS-F51"), alerts)                    # 20 tiges d'avenir < 30
        self.assertIn(("1-T1", "SRGS-G02"), alerts)                    # transformation (1.2) avec G = 14 > 10
        self.assertIn(("1-T3", "SRGS-M"), alerts)                      # 4.3.1 : à argumenter
        ne = dict(res["non_evaluable"])
        self.assertIn("année de la dernière coupe non saisie", ne["1-T3"])
        self.assertIn("groupe d'essences non saisi", ne["1-T4"])
        dg = pr.propose({"1-T6": {"classe": "FRE", "itineraire": "1.2", "groupe": "douglas, mélèzes, sapin, épicéa", "derniere_coupe": "2025"}},
                        rules, 2030, 2049)["proposals"]
        self.assertEqual((dg[0]["rule"], dg[0]["rate_max_pct"], dg[0]["window"]), ("SRGS-F12b", 35, [2029, 2040]))  # résineux
        ch = pr.propose({"1-T5": {"classe": "MFT"}}, rules, 2030, 2049)["choices"]
        self.assertEqual(ch[0][0], "1-T5")
        self.assertIn("4.1 conversion en futaie régulière (conseillé)", ch[0][1])
        self.assertNotIn("4.4", ch[0][1])                              # « à argumenter » : pas dans la liste conseillée
        low = {"6-T13": {"classe": "ACC", "itineraire": "7.0"}}
        mi = pr.propose(low, rules, 2030, 2049, areas={"6-T13": 1.0, "1-T1": 19.0})
        self.assertEqual([(u, rid) for u, _, rid, _ in mi["alerts"]], [("6-T13", "SRGS-M")])  # 7.0 : jaune p. 73, à argumenter
        self.assertIn("possible, à argumenter", mi["alerts"][0][1])
        self.assertEqual((mi["proposals"], mi["non_evaluable"]), ([], []))  # aucune coupe proposée en moindre intervention
        self.assertEqual(mi["notes"], [("6-T13", "moindre intervention sur 1,00 ha, soit 5,0 % de la surface forestière (limite : 10 %)", "SRGS-F70", "97")])
        big = pr.propose(low, rules, 2030, 2049, areas={"6-T13": 3.0, "1-T1": 17.0})      # 15 % : au-delà de 10 % (p. 97)
        self.assertIn(("6-T13", "SRGS-F70"), {(u, rid) for u, _, rid, _ in big["alerts"]})
        edge = pr.propose(low, rules, 2030, 2049, areas={"6-T13": 2.0, "1-T1": 18.0})     # 10 % : « dans la limite de »
        self.assertNotIn("SRGS-F70", {rid for _, _, rid, _ in edge["alerts"]})
        self.assertIn("surface des unités inconnue", pr.propose(low, rules, 2030, 2049)["non_evaluable"][0][1])

    def test_pg30_controle_des_coupes_saisies(self) -> None:
        rules = self._rules(True)
        plan = {"1-T1": {"classe": "FRE", "itineraire": "1.2", "groupe": "chênes autochtones", "derniere_coupe": "2028"}}
        cuts = [{"row": "Coupes 4", "year": 2031, "unit": "1-T1", "cut": "Coupe d'éclaircie", "cut_ha": 2.0, "rate": "35 % de G"},
                {"row": "Coupes 5", "year": 2040, "unit": "1-T1", "cut": "Coupe rase", "cut_ha": 12.0, "rate": ""}]
        al = pr.check_cuts(cuts, plan, rules)
        msgs = [(row, rid) for row, _, rid, _ in al]
        self.assertIn(("Coupes 4", "SRGS-F12a"), msgs)                 # 35 % > 30 % et 3 ans < 6 ans
        self.assertEqual(sum(1 for m in msgs if m == ("Coupes 4", "SRGS-F12a")), 2)
        self.assertIn(("Coupes 5", "SRGS-G01"), msgs)                  # coupe rase > 10 ha
        self.assertEqual(pr.check_cuts(cuts, plan, self._rules(False)), [])
        other = [{"row": "Coupes 6", "year": 2029, "unit": "1-T1", "cut": "Coupe de bois de chauffage", "cut_ha": 2.0, "rate": ""},
                 {"row": "Coupes 7", "year": 2032, "unit": "1-T1", "cut": "Coupe de bois de chauffage", "cut_ha": 2.0, "rate": ""}]
        rows = [row for row, _, _, _ in pr.check_cuts(other, {"1-T1": dict(plan["1-T1"], derniere_coupe="")}, rules)]
        self.assertEqual(rows, ["Coupes 7"])                           # même nature, 3 ans < 6 ; natures différentes non comparées

    def test_pg65_souhaits_et_propositions(self) -> None:
        """Lot G65 : coupe de renouvellement au-delà du taux de l'itinéraire, unités dont le propriétaire a fixé les coupes."""
        from psg_form import decided_units
        rules = self._rules(True)
        plan = {"1-T1": {"classe": "FRE", "itineraire": "1.2", "groupe": "chênes autochtones", "derniere_coupe": "2015"}}
        rase = [{"row": "Coupes 1", "year": 2031, "unit": "1-T1", "cut": "Coupe rase", "cut_ha": 2.0, "rate": "60 %"}]
        msg = [m for _, m, rid, _ in pr.check_cuts(rase, plan, rules) if "60 %" in m][0]
        self.assertIn("coupe de renouvellement", msg)
        self.assertIn("1.1 futaie régulière, régénération naturelle (conseillé)", msg)
        self.assertNotIn("1.2 futaie", msg)                            # l'itinéraire actuel n'est pas reproposé
        ecl = [dict(rase[0], cut="Coupe d'éclaircie")]
        self.assertNotIn("renouvellement", " ".join(m for _, m, _, _ in pr.check_cuts(ecl, plan, rules)))
        lines = [{"unit": "1-T1", "kind": "coupe", "nature": "Coupe rase"}, {"unit": "1-T2", "kind": "travaux", "nature": "Dégagement"}]
        self.assertEqual(decided_units({"1-T3": {"cuts": "aucune"}, "1-T4": {"cuts": "Utiliser les cloisonnements"}}, lines),
                         {"1-T1": "vos coupes souhaitées", "1-T3": "aucune coupe souhaitée"})
        rp, db = write_fixture(self.d)
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, sylv_rules=rules, itineraries=plan,
                           wish_lines=lines)
        out = os.path.join(self.d, "s.docx")
        g.write_docx(doc, out)
        joined = "\n".join(t for _, t in paragraphs(out))
        self.assertIn("Unité 1-T1 : coupes fixées par le propriétaire", joined)
        self.assertNotIn("Passages proposés « au plus tôt »", joined)
        self.assertNotIn("souhaits", joined.lower())                   # les souhaits ne sont jamais imprimés

    def test_pg31_feuille_itineraires_aller_retour(self) -> None:
        form = os.path.join(self.d, "fiche.xlsx")
        it = [{"unit": "1-T1", "stand": "Futaie", "area": "2", "classe": "FRE", "itineraire": "1.2", "groupe": "chênes autochtones",
               "derniere_coupe": "2022", "tiges_avenir": "", "g": "14", "obs": ""},
              {"unit": "1-T2", "stand": "Taillis", "area": "1,5"}]
        f.write_form(form, [("4.2-1", "r", "q", "")], "essai", itineraries=it)
        got = f.read_itineraries(form)
        self.assertEqual(list(got), ["1-T1"])
        self.assertEqual((got["1-T1"]["itineraire"], got["1-T1"]["derniere_coupe"], got["1-T1"]["row"]), ("1.2", "2022", "Itinéraires 4"))

    def test_pg32_limites_strictes_du_srgs(self) -> None:
        """« < », « moins de » : la valeur limite est exclue ; « ≤ », « maximal », « jusqu'à » : elle est admise."""
        rules = self._rules(True)
        by_id = {r["id"]: r for r in rules["rules"]}
        self.assertEqual({i for i, r in by_id.items() if pr.rate_strict(r)},
                         {"SRGS-G04", "SRGS-F41", "SRGS-F42", "SRGS-F51", "SRGS-F551", "SRGS-F62", "SRGS-F53"})
        self.assertTrue(by_id["SRGS-F42"]["values"]["taillis"]["suivantes_strict"])      # p. 86
        self.assertTrue(by_id["SRGS-F53"]["values"]["suivantes_strict"])                 # p. 90
        self.assertTrue(by_id["SRGS-F51"]["values"]["avec_cloisonnements_strict"])       # p. 89
        self.assertEqual(by_id["SRGS-F12r"]["applies_to"], {"itineraire": ["1.1", "1.2"]})  # 5.5.2 ne donne pas ces densités
        self.assertIn("ni les éclaircies", by_id["SRGS-D"]["note"])                      # p. 104-105
        plan = {"1-T2": {"classe": "TAS/TAF", "itineraire": "5.1", "derniere_coupe": "2010", "tiges_avenir": "40"},
                "1-T1": {"classe": "FRE", "itineraire": "1.2", "groupe": "chênes autochtones", "derniere_coupe": "2010"},
                "1-T3": {"classe": "MFT", "itineraire": "4.2", "derniere_coupe": "2010", "tiges_avenir": "40"}}
        res = pr.propose(plan, rules, 2030, 2049)
        got = {x["unit"]: (x["rate_max_pct"], x["rate_strict"]) for x in res["proposals"]}
        self.assertEqual(got, {"1-T2": (30, True), "1-T1": (30, False), "1-T3": (25, True)})

        def cut(row: int, year: int, unit: str, rate: str) -> dict:
            return {"row": f"Coupes {row}", "year": year, "unit": unit, "cut": "Coupe d'amélioration", "cut_ha": 1.0, "rate": rate}
        cuts = [cut(4, 2030, "1-T2", "30 % de G"), cut(5, 2040, "1-T2", "29 % de G"),      # 5.1 : < 30 %
                cut(6, 2030, "1-T1", "30 % de G"), cut(7, 2040, "1-T1", "31 % de G"),      # 1.2 feuillus : ≤ 30 %
                cut(8, 2030, "1-T3", "25 % de V"), cut(9, 2040, "1-T3", "24,5 % de V")]    # 4.2 futaie : < 25 %
        al = pr.check_cuts(cuts, plan, rules)
        self.assertEqual([(row, rid) for row, _, rid, _ in al],
                         [("Coupes 4", "SRGS-F51"), ("Coupes 7", "SRGS-F12a"), ("Coupes 8", "SRGS-F42")])
        self.assertIn("demande moins de 30 %", al[0][1])
        self.assertIn("supérieur au maximum de 30 %", al[1][1])
        self.assertIn("demande moins de 25 %", al[2][1])
        rp, db = write_fixture(self.d)
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, sylv_rules=rules, itineraries=plan)
        out = os.path.join(self.d, "s.docx")
        g.write_docx(doc, out)
        cells = [t for _, t in paragraphs(out)]
        self.assertIn("moins de 30 % de V ou G total", cells)                            # 5.1, p. 89
        self.assertIn("30 % de V ou G", cells)                                           # 1.2 feuillus, p. 77
        self.assertIn("moins de 25 % de V ou G de la futaie", cells)                     # 4.2 : limite sur la futaie, p. 86
        self.assertEqual(check_docx(out, man), [])

    def test_pg33_renvois_entre_fiches(self) -> None:
        """« Règles à respecter : voir fiche … » : suivi seulement une fois les renvois validés."""
        plan = {"4-T1": {"classe": "PEU", "itineraire": "2.4", "derniere_coupe": "2026"},
                "4-T2": {"classe": "ACC", "itineraire": "6.3", "derniere_coupe": "2026"},
                "4-T3": {"classe": "ACC", "itineraire": "6.2", "derniere_coupe": "2026", "tiges_avenir": "40"},
                "4-T4": {"classe": "PEU", "itineraire": "2.1"},
                "4-T5": {"classe": "FIR", "itineraire": "8.2", "derniere_coupe": "2026"},
                "4-T6": {"classe": "TAS/TAF", "itineraire": "5.2"},
                "4-T7": {"classe": "FIR", "itineraire": "3.2", "groupe": "chênes autochtones", "derniere_coupe": "2026"},
                "4-T8": {"classe": "MFT", "itineraire": "4.1", "derniere_coupe": "2026", "tiges_avenir": "40"}}
        off = pr.propose(plan, self._rules(True, works=False), 2030, 2049)            # renvois au statut « candidate »
        self.assertIn(("4-T6", "aucune règle validée de rotation pour l'itinéraire 5.2"), off["non_evaluable"])
        self.assertIn(("4-T1", "aucune règle validée de rotation pour l'itinéraire 2.4"), off["non_evaluable"])
        rules = self._rules(True)
        res = pr.propose(plan, rules, 2030, 2049)
        first = {}
        for x in res["proposals"]:
            first.setdefault(x["unit"], (x["rule"], x["window"], x["rate_max_pct"], x["rate_strict"], x["nature"]))
        self.assertEqual(first["4-T1"][:3], ("SRGS-F13", [2031, 2038], 25))               # 2.4 → fiche 1.3 (p. 81)
        self.assertEqual(first["4-T2"], ("SRGS-F31", [2031, 2038], 25, False, "coupe jardinatoire"))   # 6.3 → fiche 3.1 (p. 94)
        self.assertEqual(first["4-T3"][:4], ("SRGS-F62", [2030, 2041], 20, True))         # 6.2 : < 20 %, 4 à 15 ans (p. 94)
        self.assertEqual(first["4-T5"][0], "SRGS-F31")                                    # 8.2 → fiche 3.1 (p. 100)
        self.assertEqual(first["4-T7"][:3], ("SRGS-F12a", [2032, 2046], 30))              # 3.2 → éclaircies des fiches 1.1/1.2 (p. 84)
        self.assertEqual(first["4-T8"][0], "SRGS-F41")                                    # 4.1 garde ses propres coupes (p. 86)
        notes = {u: (msg, rid, page) for u, msg, rid, page in res["notes"]}
        self.assertEqual(notes["4-T6"][1:], ("SRGS-R", "90"))
        self.assertIn("transformation (fiche 5.2) : récolte par coupe rase puis renouvellement par plantation", notes["4-T6"][0])
        self.assertIn("règles de la fiche 1.2 ; aucun passage périodique à proposer", notes["4-T6"][0])
        self.assertEqual(notes["4-T4"][1:], ("SRGS-F21", "80"))
        self.assertIn("éclaircies sans objet ; récolte par coupe rase, le plus souvent entre 15 et 20 ans", notes["4-T4"][0])
        # lot G177 : transformation (5.2) sans surface terrière de qualité ni tiges d'avenir saisies : condition non vérifiable
        self.assertEqual([u for u, _ in res["non_evaluable"]], ["4-T6"])
        self.assertIn("surface terrière des arbres de qualité non saisie", res["non_evaluable"][0][1])
        self.assertIn(("4-T7", "aucune règle validée de rotation pour l'itinéraire 3.2"), off["non_evaluable"])
        self.assertNotIn(("4-T5", "SRGS-M"), {(u, rid) for u, _, rid, _ in res["alerts"]})   # 8.2 : colonne « 8.1/8.2 » de la matrice
        cuts = [{"row": "Coupes 4", "year": 2032, "unit": "4-T3", "cut": "Coupe de balivage", "cut_ha": 1.0, "rate": "20 %"},
                {"row": "Coupes 5", "year": 2032, "unit": "4-T6", "cut": "Coupe rase", "cut_ha": 1.0, "rate": "100 %"}]
        al = pr.check_cuts(cuts, plan, rules)
        self.assertEqual([(row, rid) for row, _, rid, _ in al], [("Coupes 4", "SRGS-F62")])  # 20 % : « < 20 % » ; coupe rase de 5.2 non jugée
        self.assertIn("demande moins de 20 %", al[0][1])

    def test_pg34_travaux_d_apres_les_fiches(self) -> None:
        plan = {"1-T1": {"classe": "FRE", "itineraire": "1.3"},          # visites diagnostic (p. 78)
                "1-T2": {"classe": "TAS/TAF", "itineraire": "5.1"},      # travaux à préciser par le rédacteur (p. 89)
                "2-T1": {"classe": "TAS/TAF", "itineraire": "5.2"},      # transformation : règles de la fiche 1.2 (p. 90)
                "2-T2": {"classe": "ACC", "itineraire": "6.1"},          # idem (p. 93)
                "3-T1": {"classe": "MFT", "itineraire": "4.3.1"},        # passage à mi-période (p. 87)
                "3-T2": {"classe": "TAS/TAF", "itineraire": "5.5.2"},    # taillis simple : pas de délai de 5 ans
                "3-T3": {"classe": "FRE", "itineraire": "1.3"},          # aucune coupe : dates non évaluables
                "3-T4": {"classe": "ACC", "itineraire": "7.0"},          # attente : suivi du recru (p. 97)
                "3-T5": {"classe": "FRE", "itineraire": "1.1"}}          # coupe unique : renouvellement sous 5 ans

        def row(n: int, year: int, unit: str, cut: str = "", work: str = "") -> dict:
            return {"row": f"{'Coupes' if cut else 'Travaux'} {n}", "year": year, "unit": unit, "cut": cut, "work": work,
                    "cut_ha": 1.0 if cut else 0.0, "work_ha": 0.0 if cut else 1.0, "rate": "", "obs": ""}
        conv = "Coupe de conversion en futaie irrégulière"
        rows = [row(4, 2030, "1-T1", cut=conv), row(5, 2037, "1-T1", cut=conv), row(6, 2033, "1-T1", cut="Coupe de bois de chauffage"),
                row(7, 2032, "1-T1", work="Travaux d'irrégularisation"),
                row(8, 2030, "2-T1", cut="Coupe rase"), row(9, 2031, "2-T1", work="Potet travaillé et plantation"),
                row(10, 2046, "2-T2", cut="Coupe rase"), row(11, 2040, "2-T2", work="Dégagement de plantation"),
                row(12, 2031, "3-T1", cut="Coupe de taillis sous futaie"), row(13, 2045, "3-T1", cut="Coupe de taillis sous futaie"),
                row(14, 2035, "3-T2", cut="Coupe rase de taillis"),
                row(15, 2034, "3-T5", cut="Coupe unique"), row(16, 2040, "3-T5", work="Regarnis")]
        off = pr.works(plan, rows, self._rules(True, works=False), 2030, 2049)        # règles de travaux « candidate »
        self.assertEqual((off["n_rules_validated"], off["reminders"], off["visits"], off["alerts"]), (0, [], [], []))
        self.assertGreaterEqual(off["n_rules"], 12)
        wk = pr.works(plan, rows, self._rules(True), 2030, 2049)
        vis = {x["unit"]: x for x in wk["visits"]}
        self.assertEqual((vis["1-T1"]["kind"], vis["1-T1"]["after"], vis["1-T1"]["mid"], vis["1-T1"]["basis"], vis["1-T1"]["rule"]),
                         ("visites diagnostic", [2030, 2033, 2037], ["2033-2034"], "programme des coupes", "SRGS-T13"))
        self.assertEqual((vis["3-T1"]["kind"], vis["3-T1"]["after"], vis["3-T1"]["mid"]), ("passage à mi-période", [], ["2038"]))
        alerts = {(u, rid): msg for u, msg, rid, _ in wk["alerts"]}
        self.assertEqual(set(alerts), {("1-T1", "SRGS-T13"), ("3-T3", "SRGS-T13"), ("1-T2", "SRGS-T51"), ("2-T2", "SRGS-F12r"),
                                       ("3-T5", "SRGS-F12r")})
        self.assertIn("coupe unique de 2034 (ligne Coupes 15) sans travaux de renouvellement repérés au programme d'ici 2039",
                      alerts[("3-T5", "SRGS-F12r")])                                  # regarnis de 2040 : hors du délai de 5 ans
        self.assertIn("aucune visite diagnostic au programme des travaux", alerts[("1-T1", "SRGS-T13")])
        self.assertIn("demande au rédacteur de préciser les travaux", alerts[("1-T2", "SRGS-T51")])
        self.assertIn("coupe rase de 2046 (ligne Coupes 10) sans travaux de renouvellement", alerts[("2-T2", "SRGS-F12r")])
        self.assertIn("à prévoir au plus tard en 2051", alerts[("2-T2", "SRGS-F12r")])   # délai de 5 ans au-delà de la fin du PSG
        self.assertEqual([(x["unit"], x["cut_year"], x["work_year"], x["work"]) for x in wk["renewals"]],
                         [("2-T1", 2030, 2031, "Potet travaillé et plantation")])
        self.assertEqual([u for u, _ in wk["non_evaluable"]], ["3-T3"])
        rem = {(x["rule"], x["itineraire"], x["via"]): x for x in wk["reminders"]}
        self.assertEqual(set(rem), {("SRGS-T13", "1.3", ""), ("SRGS-T51", "5.1", ""), ("SRGS-T11", "5.1", "1.1"),
                                    ("SRGS-T12", "5.2", "1.2"), ("SRGS-T12", "6.1", "1.2"), ("SRGS-T431", "4.3.1", ""),
                                    ("SRGS-T552", "5.5.2", ""), ("SRGS-T70", "7.0", ""), ("SRGS-T11", "1.1", "")})
        self.assertIn("recru naturel", rem[("SRGS-T70", "7.0", "")]["condition"])
        self.assertEqual(rem[("SRGS-T13", "1.3", "")]["units"], ["1-T1", "3-T3"])
        self.assertTrue(rem[("SRGS-T12", "5.2", "1.2")]["reconstitution"])
        # une proposition de passage sert de date quand aucune coupe n'est saisie
        prop = [{"unit": "3-T3", "year": 2031, "nature": "coupe"}, {"unit": "3-T3", "year": 2036, "nature": "coupe"}]
        v2 = {x["unit"]: x for x in pr.works(plan, rows, self._rules(True), 2030, 2049, proposals=prop)["visits"]}
        self.assertEqual((v2["3-T3"]["after"], v2["3-T3"]["mid"], v2["3-T3"]["basis"]), ([2031, 2036], ["2033-2034"], "passages proposés"))
        # dans le brouillon ; une ligne de travaux saisie sur la parcelle vaut pour ses unités
        rp, db = write_fixture(self.d)
        prog = [{"row": "4", "year": "2030", "unit": "1-T1", "cut": conv, "cut_ha": "2", "rate": "20 %"},
                {"row": "5", "year": "2037", "unit": "1-T1", "cut": conv, "cut_ha": "2", "rate": "20 %"},
                {"row": "4", "year": "2032", "unit": "1", "work": "Dégagement", "work_ha": "1"}]
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, programme=prog, sylv_rules=self._rules(True),
                           itineraries={"1-T1": plan["1-T1"], "1-T2": plan["1-T2"]})
        out = os.path.join(self.d, "w.docx")
        g.write_docx(doc, out)
        cells = [t for _, t in paragraphs(out)]
        self.assertIn("Travaux d'après les fiches du SRGS", cells)
        i = cells.index("visites diagnostic")
        self.assertEqual(cells[i - 1:i + 5], ["1-T1", "visites diagnostic", "2030, 2037", "2033-2034", "programme des coupes", "SRGS-T13, p. 78"])
        joined = "\n".join(cells)
        self.assertIn("1-T1 : aucune visite diagnostic au programme des travaux", joined)
        self.assertNotIn("1-T2 : aucun travail au programme", joined)
        self.assertEqual(man["propositions"]["works"], {"rules_validated": off["n_rules"], "rules": off["n_rules"], "reminders": 3,
                                                        "visits": 1, "renewals": 0, "alerts": 1, "non_evaluable": 0})
        self.assertEqual(check_docx(out, man), [])

    def test_pg35_premiere_intervention_et_cloisonnements(self) -> None:
        """1re intervention « ≤ 45 % » (p. 77) et « jusqu'à 50 % » (p. 90) ; avec cloisonnements « < 50 % » (p. 89)."""
        rules = self._rules(True)
        plan = {u: {"classe": c, "itineraire": i, "groupe": "chênes autochtones" if i == "1.2" else "", "derniere_coupe": "2000",
                    "tiges_avenir": "40"} for u, c, i in
                (("1-T1", "FRE", "1.2"), ("1-T2", "FRE", "1.2"), ("1-T3", "FRE", "1.2"), ("1-T4", "FRE", "1.2"),
                 ("2-T1", "TAS/TAF", "5.1"), ("2-T2", "TAS/TAF", "5.1"), ("2-T3", "TAS/TAF", "5.1"),
                 ("3-T1", "TAS/TAF", "5.3"), ("3-T2", "TAS/TAF", "5.3"), ("3-T3", "TAS/TAF", "5.3"), ("3-T4", "TAS/TAF", "5.3"))}

        def cut(row: int, unit: str, label: str, rate: str) -> dict:
            return {"row": f"Coupes {row}", "year": 2030, "unit": unit, "cut": label, "cut_ha": 1.0, "rate": rate}
        cuts = [cut(4, "1-T1", "1re éclaircie", "45 %"),                       # ≤ 45 % : admis
                cut(5, "1-T2", "Première éclaircie", "46 %"),                  # au-delà de 45 %
                cut(6, "1-T3", "Éclaircie", "40 %"),                           # 30 % hors 1re intervention
                cut(7, "1-T4", "Éclaircie", "30 %"),                           # ≤ 30 % : admis
                cut(8, "2-T1", "Balivage et ouverture des cloisonnements", "49 %"),   # < 50 % : admis
                cut(9, "2-T2", "Balivage avec cloisonnements", "50 %"),        # 50 % : exclu
                cut(10, "2-T3", "Balivage", "35 %"),                           # < 30 % sans cloisonnements
                cut(11, "3-T1", "1re intervention", "50 %"),                   # jusqu'à 50 % : admis
                cut(12, "3-T2", "1ère intervention", "51 %"),
                cut(13, "3-T3", "Coupe d'amélioration", "25 %"),               # suivantes : moins de 25 %
                cut(14, "3-T4", "Coupe d'amélioration", "24 %")]
        al = {row: msg for row, msg, _, _ in pr.check_cuts(cuts, plan, rules)}
        self.assertEqual(sorted(al, key=lambda x: int(x.split()[1])), ["Coupes 5", "Coupes 6", "Coupes 9", "Coupes 10", "Coupes 12", "Coupes 13"])
        self.assertIn("supérieur au maximum de 45 % de l'itinéraire 1.2 (1re intervention)", al["Coupes 5"])
        self.assertIn("supérieur au maximum de 30 %", al["Coupes 6"])
        self.assertIn("si c'est la 1re intervention, la limite est de 45 %", al["Coupes 6"])
        self.assertIn("demande moins de 50 % (avec cloisonnements)", al["Coupes 9"])
        self.assertIn("avec cloisonnements, la limite est de moins de 50 %", al["Coupes 10"])
        self.assertIn("supérieur au maximum de 50 % de l'itinéraire 5.3 (1re intervention)", al["Coupes 12"])
        self.assertIn("demande moins de 25 % ; si c'est la 1re intervention, la limite est de 50 %", al["Coupes 13"])
        res = pr.propose({"3-T1": plan["3-T1"], "1-T1": plan["1-T1"]}, rules, 2030, 2049)
        first = {}
        for x in res["proposals"]:
            first.setdefault(x["unit"], []).append((x["rate_max_pct"], x["rate_strict"], x["rate_alternatives"]))
        self.assertEqual(first["3-T1"][0], (25, True, [(50, False, "1re intervention")]))   # 5.3 : suivantes < 25 % (p. 90)
        self.assertEqual(first["3-T1"][1][2], [])                                            # seulement au premier passage
        self.assertEqual(g.rate_cell({"rate_max_pct": 30, "rate_strict": False, "base": "V ou G",
                                      "rate_alternatives": [(45, False, "1re intervention")]}), "30 % de V ou G (1re intervention : 45 %)")
        self.assertEqual(g.rate_cell({"rate_max_pct": 30, "rate_strict": True, "base": "V ou G total",
                                      "rate_alternatives": [(50, True, "avec cloisonnements")]}),
                         "moins de 30 % de V ou G total (avec cloisonnements : moins de 50 %)")

    def test_pg36_coherence_nature_et_itineraire(self) -> None:
        plan = {"7-T1": {"classe": "FRE", "itineraire": "1.1"}, "7-T2": {"classe": "FRE", "itineraire": "1.3"},
                "7-T3": {"classe": "MFT", "itineraire": "4.2"}, "8-T1": {"classe": "FRE", "itineraire": "8.2"}}
        rows = [{"row": "Coupes 37", "year": 2040, "unit": "7-T1", "cut": "Coupe de conversion en futaie irrégulière", "work": ""},
                {"row": "Travaux 5", "year": 2032, "unit": "7-T1", "cut": "", "work": "Travaux d'irrégularisation"},
                {"row": "Coupes 38", "year": 2040, "unit": "7-T2", "cut": "Coupe de conversion en futaie irrégulière", "work": ""},
                {"row": "Coupes 39", "year": 2040, "unit": "7-T3", "cut": "Coupe jardinatoire", "work": ""},
                {"row": "Coupes 40", "year": 2041, "unit": "8-T1", "cut": "Coupe de jardinage", "work": ""},
                {"row": "Coupes 41", "year": 2041, "unit": "7", "cut": "Coupe de conversion en futaie irrégulière", "work": ""}]
        self.assertEqual(pr.check_consistency(rows, plan, self._rules(False)), [])          # matrice non validée : rien
        al = pr.check_consistency(rows, plan, self._rules(True))
        self.assertEqual([(row, rid) for row, _, rid, _ in al], [("Travaux 5", "SRGS-M"), ("Coupes 37", "SRGS-M")])
        self.assertIn("7-T1 2040 : « Coupe de conversion en futaie irrégulière » cite la futaie irrégulière, alors que l'itinéraire 1.1 "
                      "vise : futaie régulière, régénération naturelle ; à vérifier", al[1][1])

    def test_pg37_derniere_coupe_au_plus_tard_ou_jamais(self) -> None:
        lc = pr.last_cut
        self.assertEqual([lc(x) for x in ("2015", " 2015 au plus tard", "≤ 2015", "<=2015", "au plus tard en 2015", "Jamais",
                                          "aucune coupe", "", None, "2015 (?)", "15")],
                         [(2015, "exact"), (2015, "max"), (2015, "max"), (2015, "max"), (2015, "max"), (None, "never"),
                          (None, "never"), (None, ""), (None, ""), (None, "bad"), (None, "bad")])
        rules = self._rules(True)
        base = {"classe": "FRE", "itineraire": "1.2", "groupe": "chênes autochtones"}
        plan = {"1-T1": dict(base, derniere_coupe="2015 au plus tard"), "1-T2": dict(base, derniere_coupe="jamais"),
                "1-T3": dict(base, derniere_coupe="vers 2015"), "1-T4": dict(base, derniere_coupe="2015")}
        res = pr.propose(plan, rules, 2026, 2045)
        t1 = [x for x in res["proposals"] if x["unit"] == "1-T1"]
        t4 = [x for x in res["proposals"] if x["unit"] == "1-T4"]
        self.assertEqual([(x["year"], x["window"], x["late"]) for x in t1], [(x["year"], x["window"], x["late"]) for x in t4])
        self.assertEqual((t1[0]["year"], t1[0]["window"], t1[0]["last_max"], t1[1]["last_max"]), (2026, [2021, 2035], 2015, None))
        self.assertIsNone(t4[0]["last_max"])
        self.assertEqual((t1[0]["late"], t1[0]["overdue"]), (True, False))   # fenêtre 2021-2035 ouverte en 2026 : déjà possible
        old = pr.propose({"1-T5": dict(base, derniere_coupe="2000")}, rules, 2026, 2045)["proposals"][0]
        self.assertEqual((old["window"], old["late"], old["overdue"]), ([2006, 2020], True, True))  # rotation maximale dépassée
        ne = dict(res["non_evaluable"])
        self.assertIn("aucune coupe passée (« jamais ») : la 1re intervention se date d'après le stade du peuplement", ne["1-T2"])
        self.assertIn("année de la dernière coupe illisible (« vers 2015 »", ne["1-T3"])
        # une borne ne donne pas la coupe précédente : pas de contrôle de rotation minimale sur la 1re coupe saisie
        cut = [{"row": "Coupes 4", "year": 2018, "unit": "1-T1", "cut": "Coupe d'éclaircie", "cut_ha": 1.0, "rate": "20 %"}]
        self.assertEqual(pr.check_cuts(cut, {"1-T1": plan["1-T1"]}, rules), [])
        self.assertEqual(len(pr.check_cuts(cut, {"1-T1": plan["1-T4"]}, rules)), 1)
        rp, db = write_fixture(self.d)
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, sylv_rules=rules,
                           itineraries={"1-T1": dict(base, derniere_coupe="2015 au plus tard")})
        out = os.path.join(self.d, "r37.docx")
        g.write_docx(doc, out)
        joined = "\n".join(t for _, t in paragraphs(out))
        self.assertIn("Fenêtre « au plus tard » : la dernière coupe n'est connue que par une borne", joined)
        self.assertIn("2021-2035 au plus tard (dernière coupe ≤ 2015)", joined)
        self.assertIn("2030 (déjà possible)", joined)
        self.assertNotIn("(en retard)", joined)
        self.assertEqual(check_docx(out, man), [])

    def test_pg38_transformation_selon_les_fiches_de_g02(self) -> None:
        rules = self._rules(True)
        plan = {u: {"classe": c, "itineraire": i, "g": "14"} for u, c, i in
                (("1-T1", "FRE", "1.2"), ("1-T2", "PEU", "2.2"), ("1-T3", "FIR", "3.3"), ("1-T4", "TAS/TAF", "5.2"), ("1-T5", "FRE", "1.1"))}
        al = {u: m for u, m, rid, _ in pr.propose(plan, rules, 2026, 2045)["alerts"] if rid == "SRGS-G02"}
        self.assertEqual(sorted(al), ["1-T1", "1-T4"])          # fiches de la règle validée : 1.2, 4.4, 5.2, 6.1 (extension refusée)
        self.assertTrue(al["1-T1"].endswith("(G saisi 14), sauf cas particulier argumenté"))
        g02 = next(r for r in rules["rules"] if r["id"] == "SRGS-G02")    # la nuance « change d'essence » ne vient que du relevé
        g02["values"]["transformation_si_changement_essence"] = ["1.2"]
        al = {u: m for u, m, rid, _ in pr.propose(plan, rules, 2026, 2045)["alerts"] if rid == "SRGS-G02"}
        self.assertIn("(G saisi 14) si le reboisement change d'essence, sauf cas particulier argumenté", al["1-T1"])
        # relevé réel : toutes les règles et les renvois validés par le propriétaire, avec leur référence ; G02 dans son état du 20:17
        doc = json.load(open(os.path.join(os.path.dirname(__file__), "regles_srgs_bfc_2023.json"), encoding="utf-8"))
        self.assertEqual({r["status"] for r in doc["rules"]} | {doc["renvois"]["status"], doc["matrix"]["status"]}, {"validated"})
        self.assertTrue(all(r.get("validated_by") and r.get("validation_ref") for r in doc["rules"] + [doc["renvois"]]))
        g02 = next(r for r in doc["rules"] if r["id"] == "SRGS-G02")
        self.assertEqual((g02["applies_to"]["itineraire"], "corrections" in g02), (["1.2", "4.4", "5.2", "6.1"], False))

    def test_pg39_tiges_d_avenir_au_moins(self) -> None:
        self.assertEqual([pr.at_least(x) for x in ("au moins 30", "≥ 30", "30 au moins", "au moins 30/ha", "30", "", "beaucoup")],
                         [(30, True), (30, True), (30, True), (30, True), (30, False), (None, False), (None, False)])
        rules = self._rules(True)
        base = {"classe": "TAS/TAF", "itineraire": "5.1", "derniere_coupe": "2015"}
        plan = {"1-T1": dict(base, tiges_avenir="au moins 30"), "1-T2": dict(base, tiges_avenir="au moins 20"),
                "1-T3": dict(base, tiges_avenir="20"), "1-T4": dict(base, tiges_avenir="")}
        res = pr.propose(plan, rules, 2026, 2045)
        ne, al = dict(res["non_evaluable"]), {u for u, _, rid, _ in res["alerts"] if rid == "SRGS-F51"}
        self.assertNotIn("1-T1", ne)
        self.assertEqual(al, {"1-T3"})
        self.assertIn("au moins 20 tiges d'avenir/ha saisies : à préciser (minimum 30", ne["1-T2"])
        self.assertIn("tiges d'avenir/ha non saisies", ne["1-T4"])
        self.assertTrue([x for x in res["proposals"] if x["unit"] == "1-T1"])

    def test_pg40_rotation_maximale_du_programme(self) -> None:
        rules = self._rules(True)
        fre = {"classe": "FRE", "itineraire": "1.2", "groupe": "chênes autochtones"}      # rotation 6-20 ans (SRGS-F12a)
        tas = {"classe": "TAS/TAF", "itineraire": "5.1"}                                   # rotation 4-15 ans (SRGS-F51)
        plan = {"1-T1": dict(fre, derniere_coupe="2000"), "1-T2": dict(fre, derniere_coupe="2015 au plus tard"),
                "1-T3": dict(fre, derniere_coupe="2015"), "1-T4": dict(tas, derniere_coupe="jamais"),
                "1-T5": dict(tas, derniere_coupe="2015"), "1-T6": {"classe": "ACC", "itineraire": "7.0"},
                "1-T7": dict(tas, derniere_coupe="2015"), "1-T8": dict(tas, derniere_coupe="jamais"), "1-T9": dict(tas, derniere_coupe="")}
        cuts = [{"row": f"Coupes {i}", "year": y, "unit": u, "cut": "Coupe d'amélioration"} for i, (u, y) in enumerate(
            [("1-T1", 2030), ("1-T2", 2036), ("1-T3", 2030), ("1-T4", 2026), ("1-T4", 2043), ("1-T5", 2026), ("1", 2028), ("1", 2040),
             ("1-T9", 2030)])] + [{"row": "Travaux 1", "year": 2027, "unit": "1-T5", "cut": "", "work": "Dégagement"}]
        self.assertEqual(pr.check_coverage(cuts, plan, self._rules(False), 2026, 2045), ([], {}))
        al, sm = pr.check_coverage(cuts, plan, rules, 2026, 2045, parcel_of={"1-T7": "1"})
        msg = {u: m for u, m, _, _ in al}
        self.assertEqual(sorted(msg), ["1-T1", "1-T2", "1-T4", "1-T5"])
        self.assertEqual(msg["1-T1"], "rotation maximale de 20 ans dépassée depuis 2020 (dernière coupe en 2000) ; première coupe saisie en 2030")
        self.assertEqual(msg["1-T2"], "coupe due au plus tard en 2035 (dernière coupe au plus tard en 2015, rotation maximale 20 ans) ; "
                                      "première coupe saisie en 2036")
        self.assertEqual(msg["1-T4"], "17 ans sans coupe entre 2026 et 2043, au-delà de la rotation maximale de 15 ans")
        self.assertIn("aucune coupe saisie après 2026 : la suivante est due au plus tard en 2041", msg["1-T5"])
        self.assertEqual((sm["1-T3"][2], sm["1-T7"][1], sm["1-T7"][2]), ("aucun écart relevé", [2028, 2040], "aucun écart relevé"))
        self.assertEqual(sm["1-T6"][2], "moindre intervention : aucune coupe attendue")
        self.assertIn("1re intervention à dater d'après le stade", sm["1-T8"][2])
        self.assertIn("dernière coupe inconnue, début non contrôlé", sm["1-T9"][2])
        self.assertEqual(sm["1-T1"][2], "à revoir (1 écart)")
        al2, _ = pr.check_coverage(cuts, plan, rules, 2026, 2045)                     # sans la parcelle : 1-T7 sans coupe
        self.assertIn("aucune coupe saisie pendant le PSG", dict((u, m) for u, m, _, _ in al2)["1-T7"])
        rp, db = write_fixture(self.d)
        doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, sylv_rules=rules,
                           itineraries={"1-T1": dict(tas, derniere_coupe="2015")})
        out = os.path.join(self.d, "r40.docx")
        g.write_docx(doc, out)
        joined = "\n".join(t for _, t in paragraphs(out))
        self.assertIn("Rotations du programme saisi", joined)
        self.assertIn("aucune coupe saisie pendant le PSG", joined)
        self.assertEqual(man["propositions"]["coverage"], {"units": 1, "alerts": 1, "to_review": 1})
        self.assertEqual(check_docx(out, man), [])

    def test_pg41_hauteurs_lidar_par_unite(self) -> None:
        self.assertEqual([g.height_class(h) for h in (9.9, 9.96, 10.0, 15.0, 15.04, 15.1)],
                         ["moins de 10 m", "10 à 15 m", "10 à 15 m", "10 à 15 m", "10 à 15 m", "plus de 15 m"])
        self.assertEqual((g.date_fr("2025-03-07Z"), g.date_fr("2024-01-01")), ("7 mars 2025", "1er janvier 2024"))
        rp, db = write_fixture(self.d)
        recon = json.load(open(rp, encoding="utf-8"))
        base = g.build(recon, g.load_inventory(db), [], {})[1]
        hts = {"source": {"unites": "u.geojson", "sha256_unites": "ab" * 32,
                          "dalles": [{"debut_acquisition": "2025-03-07Z", "fin_acquisition": "2025-03-07Z", "classement": "IGN_AUTO_V5"}]},
               "reserves": ["vol hors feuillaison (réserve d'essai)"],
               "unites": [{"unite": "1-T1", "status": "COMPUTED", "surface_ha": 2.01, "hdom_lidar": 15.04, "carres_10m": 180,
                           "mediane": 11.26},
                          {"unite": "1-T2", "status": "COMPUTED", "surface_ha": 1.49, "hdom_lidar": None, "carres_10m": 0,
                           "hdom_motif": "aucun carré de 10 m rempli à 75 % par l'unité", "mediane": 6.0},
                          {"unite": "9-T9", "status": "NON_EVALUABLE", "motif": "aucun pixel du MNH dans le polygone"}]}
        doc, man = g.build(recon, g.load_inventory(db), [], {}, heights=hts)
        out = os.path.join(self.d, "r41.docx")
        g.write_docx(doc, out)
        ps = paragraphs(out)
        joined = "\n".join(t for _, t in ps)
        cells = [t for st, t in ps if st == "Tableau"]
        i = cells.index("1-T1", cells.index("Classe de hauteur (formulaire)"))
        self.assertEqual(cells[i:i + 3], ["1-T1", "15,0", "10 à 15 m"])          # lot G91 : type et surface sont en 4.3
        j = cells.index("1-T1", cells.index("Médiane (m)"))                                          # détail : notes au rédacteur
        self.assertEqual(cells[j:j + 6], ["1-T1", "2,00", "2,01", "15,0", "180", "11,3"])
        k = cells.index("1-T2", i)
        self.assertEqual(cells[k + 1:k + 3], ["non calculable (aucun carré de 10 m rempli à 75 % par l'unité)", ""])
        k = cells.index("1-T2", j)
        self.assertEqual(cells[k + 3:k + 6], ["non calculable (aucun carré de 10 m rempli à 75 % par l'unité)", "0", "6,0"])
        self.assertIn("Contours mesurés sans unité correspondante dans la reconstruction : 9-T9.", joined)
        self.assertIn("Réserve : vol hors feuillaison (réserve d'essai)", joined)
        self.assertIn("vol du 7 mars 2025, classement IGN_AUTO_V5", joined)
        self.assertIn("Hauteurs du couvert mesurées par LiDAR, par unité : rubrique 4.4.", joined)
        self.assertEqual(man["heights_lidar"], {"measured": 2, "missing": [], "extra": ["9-T9"],
                                                "classes": {"moins de 10 m": 0, "10 à 15 m": 1, "plus de 15 m": 0},
                                                "when": "vol du 7 mars 2025"})
        self.assertIn("classe de hauteur totale à confirmer", man["questions"]["4.4-1"]["question"])
        self.assertEqual(man["rubrics"]["4.4"], "partiel")
        self.assertEqual(check_docx(out, man), [])
        # unité sans contour : signalée, pas de valeur
        hts["unites"] = hts["unites"][:1]
        doc2, man2 = g.build(recon, g.load_inventory(db), [], {}, heights=hts)
        out2 = os.path.join(self.d, "r41b.docx")
        g.write_docx(doc2, out2)
        self.assertIn("non mesurée (contour absent)", [t for _, t in paragraphs(out2)])
        self.assertEqual(man2["heights_lidar"]["missing"], ["1-T2"])
        # sans hauteurs : brouillon inchangé
        self.assertEqual(base["heights_lidar"], {})
        self.assertNotIn("LiDAR", json.dumps(base["questions"], ensure_ascii=False))

    def test_pg42_carte_des_peuplements_en_annexe_3(self) -> None:
        import struct
        import zlib
        rp, db = write_fixture(self.d)

        def png(w: int, h: int) -> bytes:
            raw = b"".join(b"\0" + b"\x80\x80\x80" * w for _ in range(h))
            chunk = lambda t, d: struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))  # noqa: E731
            return b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0)) + \
                chunk(b"IDAT", zlib.compress(raw)) + chunk(b"IEND", b"")
        base = {"localisation": {"png": png(90, 64), "width": 900, "m_per_px": 26.2, "zoom": 12, "source": "Plan IGN v2"},
                "parcellaire": {"png": png(90, 100), "width": 900, "m_per_px": 1.637, "zoom": 16, "source": "BD ORTHO"}}
        stands = {"png": png(90, 110), "width": 900, "m_per_px": 1.637, "zoom": 16, "source": "BD ORTHO",
                  "contours": "carte d'essai du propriétaire", "sha256_unites": "cd" * 32,
                  "unites_sans_contour": ["1-T2"], "contours_sans_unite": [], "parcelles_sans_contour": []}
        recon = json.load(open(rp, encoding="utf-8"))
        doc, man = g.build(recon, g.load_inventory(db), [], {},
                           cartes={"generated": "2026-12-11T01:00:00Z", "maps": dict(base, peuplements=stands)})
        out = os.path.join(self.d, "m42.docx")
        g.write_docx(doc, out)
        with zipfile.ZipFile(out) as z:
            self.assertIn("word/media/image3.png", z.namelist())
        ps = [t for _, t in paragraphs(out)]
        self.assertIn("Parcelles forestières (contour blanc, numéro et surface du PSG) et unités de gestion colorées par type "
                      "de peuplement ; surfaces par unité : rubrique 4.4.", ps)
        self.assertIn("Contrôle des contours : unites sans contour : 1-T2.", ps)
        self.assertIn("Source : IGN, BD ORTHO (Géoplateforme, flux WMTS, niveau 16) ; contours : carte d'essai du propriétaire "
                      "(sha256 cdcdcdcdcdcd) ; composition par l'application le 11/12/2026", ps)
        self.assertEqual(man["questions"]["A3-1"]["question"],
                         "accès, cours et plans d'eau, équipements (à reporter sur le plan ou à décrire)")
        self.assertEqual(man["rubrics"]["A3"], "partiel")
        self.assertEqual(check_docx(out, man), [])
        # sans carte des peuplements : annexe 3 inchangée (question et source du cadastre)
        doc0, man0 = g.build(recon, g.load_inventory(db), [], {}, cartes={"generated": "2026-12-11T01:00:00Z", "maps": base})
        self.assertIn("contours des unités non enregistrés", man0["questions"]["A3-1"]["question"])

    def test_pg43_outils_de_la_carte_des_peuplements(self) -> None:
        lam = geo.Lambert(ca.L93)
        for lon, lat in ((4.63465399, 46.77482554), (-4.5, 48.4), (7.7, 43.8), (3.0, 46.5)):
            lo, la = lam.inverse(*lam.forward(lon, lat))
            self.assertLess(abs(lo - lon) + abs(la - lat), 1e-9)
        lo, la = lam.inverse(XL93, YL93)                       # sommet de la parcelle H 13 publié par l'IGN
        self.assertLess(abs(lo - 4.63465399) + abs(la - 46.77482554), 1e-6)
        self.assertEqual(sorted(["T10", "T2", "T1", "10A", "9"], key=ca.type_key), ["9", "10A", "T1", "T2", "T10"])
        # point d'étiquette dans un polygone en C (le barycentre des sommets tombe dehors)
        c_shape = [[(0, 0), (100, 0), (100, 20), (20, 20), (20, 80), (100, 80), (100, 100), (0, 100)]]
        x, y = ca.label_point(c_shape)
        self.assertTrue(rl._in_ring(x, y, c_shape[0]))
        self.assertFalse(rl._in_ring(52.5, 50, c_shape[0]))
        # GeoJSON : Lambert-93 exigé, clés uniques, propriété présente
        sq = lambda x0, y0, s: [[[x0, y0], [x0 + s, y0], [x0 + s, y0 + s], [x0, y0 + s], [x0, y0]]]  # noqa: E731
        def gj(feats, crs="urn:ogc:def:crs:EPSG::2154"):
            path = os.path.join(self.d, f"g{len(os.listdir(self.d))}.geojson")
            json.dump({"type": "FeatureCollection", "crs": {"type": "name", "properties": {"name": crs}},
                       "features": [{"type": "Feature", "properties": pr_, "geometry": {"type": "Polygon", "coordinates": c}}
                                    for pr_, c in feats]}, open(path, "w", encoding="utf-8"))
            return path
        X, Y = 824500.0, 6631800.0
        ok = gj([({"unite": "1-T2", "type": "T2"}, sq(X, Y, 100)), ({"unite": "1-T10", "type": "T10"}, sq(X + 100, Y, 100)),
                 ({"unite": "2-T1", "type": "T1"}, sq(X, Y + 100, 200))])
        shapes, props = ca.load_l93(ok, "unite")
        self.assertEqual(sorted(shapes), ["1-T10", "1-T2", "2-T1"])
        self.assertLess(abs(shapes["1-T2"][0][0][0][0] - lam.inverse(X, Y)[0]), 1e-12)
        for bad in (gj([({"unite": "a"}, sq(X, Y, 10))], crs="urn:ogc:def:crs:OGC:1.3:CRS84"),
                    gj([({"unite": "a"}, sq(X, Y, 10)), ({"unite": "a"}, sq(X, Y, 10))]),
                    gj([({"type": "T1"}, sq(X, Y, 10))])):
            with self.assertRaises(SystemExit):
                ca.load_l93(bad, "unite")
        forest, _ = ca.load_l93(gj([({"parcelle": "1"}, sq(X, Y, 200)), ({"parcelle": "2"}, sq(X, Y + 100, 200))]), "parcelle")
        real = ca.get_tile
        ca.get_tile = lambda *a: b"\x89PNG fictif"
        try:
            svg, info = ca.compose_stands(forest, shapes, {k: v["type"] for k, v in props.items()}, 17, 400, 400, self.d,
                                          "Essai", {"T1": "Jeune futaie & Chêne, 0,57 ha"}, {"1": "3,18 ha"})
        finally:
            ca.get_tile = real
        self.assertEqual(info["colors"], {"T1": ca.PALETTE[0], "T2": ca.PALETTE[1], "T10": ca.PALETTE[2]})
        self.assertEqual((info["units"], info["parcels"], info["legend_px"]), (3, 2, 30 + 24 * 2))
        self.assertIn("T1 — Jeune futaie &amp; Chêne, 0,57 ha</text>", svg)
        self.assertIn('height="478" viewBox="0 0 400 478"', svg)
        self.assertIn(">3,18 ha</text>", svg)
        self.assertEqual(svg.count('stroke="#ffffff" stroke-width="2.5"'), 2)


    # ---- lot G12 : visite de terrain (flore, sol, vérification du relevé du guide, fiche de terrain)
    def _g12_guide(self) -> dict:
        return dict(GUIDE, releve_sha256="a" * 64)

    def test_pg44_feuilles_flore_sol_verification_aller_retour(self) -> None:
        form = os.path.join(self.d, "fiche.xlsx")
        fl = [{"unit": "1-T1", "date": "2026-12-12", "observer": "rédacteur", "layer": "arbustive", "species": "genêt & ronce?",
               "abundance": "abondante", "obs": "lisière <nord>"}]
        so = [{"unit": "1-T2", "date": "2026-12-12", "observer": "rédacteur", "sounding": "1", "topo": "mi-versant", "slope": "12",
               "depth": "45", "stop": "cailloux", "stones": "abondante", "tex_top": "sablo-limoneux", "rust_cm": "30", "hcl": "aucune"}]
        gc = {"guide": "guide-essai", "file": "g.json", "sha256": "a" * 64, "rows": f.guide_check_rows(self._g12_guide())}
        gc["rows"][0].update(ok="oui")
        f.write_form(form, [("2.4-1", "r", "q", "")], "essai", flora=fl, soil=so, unit_codes=["1-T1", "1-T2"], guide_check=gc)
        got = f.read_flora(form)
        self.assertEqual([{k: v for k, v in r.items() if k != "row"} for r in got], [dict({k: "" for _, _, k in f.FL_COLS}, **fl[0])])
        got = f.read_soil(form)
        self.assertEqual({k: v for k, v in got[0].items() if k != "row" and v}, so[0])
        chk = f.read_guide_check(form)
        self.assertEqual(chk["sha256"], "a" * 64)
        self.assertEqual(chk["rows"]["1"]["ok"], "oui")
        self.assertEqual(chk["rows"]["2"]["ok"], "")
        self.assertIn("Usage personnel", chk["intro"])
        self.assertEqual(len(chk["table"]), 2)
        # la feuille se recopie telle quelle (écrans de saisie) et une nouvelle fiche reprend les coches de la même empreinte
        form2 = os.path.join(self.d, "fiche2.xlsx")
        f.write_form(form2, [("2.4-1", "r", "q", "")], "essai", guide_check={"intro": chk["intro"], "rows": chk["table"]})
        self.assertEqual(f.read_guide_check(form2)["table"], chk["table"])
        self.assertEqual(f.read_guide_check(form2)["sha256"], "a" * 64)
        self.assertEqual(f.guide_check_rows(self._g12_guide(), chk)[0]["ok"], "oui")
        self.assertEqual(f.guide_check_rows(dict(GUIDE, releve_sha256="b" * 64), chk)[0]["ok"], "")   # relevé modifié : coches perdues
        # sans ces feuilles (fiche ancienne) : None, et une date Excel (numéro de série) est rendue en AAAA-MM-JJ
        old = os.path.join(self.d, "ancienne.xlsx")
        f.write_form(old, [("2.4-1", "r", "q", "")], "essai")
        self.assertIsNone(f.read_guide_check(old))
        self.assertEqual(f.read_flora(old), [])
        f.write_form(old, [("2.4-1", "r", "q", "")], "essai", flora=[dict(fl[0], date="46367")])
        self.assertEqual(f.read_flora(old)[0]["date"], "2026-12-11")
        self.assertEqual(f.FORM_VERSION, "psg-g12@2")

    def test_pg45_lignes_de_flore_et_de_sol_refusees(self) -> None:
        units = [{"code": "1-T1"}, {"code": "1-T2"}]
        ok, bad = g.validate_flora([{"unit": "1-t1", "date": "2026-05-02", "species": "myrtille", "row": "5"},
                                    {"unit": "9-T9", "date": "02/05/2026", "species": "", "row": "6"},
                                    {"unit": "1-T2", "date": "2026-02-30", "species": "callune", "row": "7"}], units)
        self.assertEqual([(r["unit"], r["date"]) for r in ok], [("1-T1", "2026-05-02")])
        self.assertEqual([r for r, _ in bad], ["6", "7"])
        self.assertIn("unité de gestion « 9-T9 » inconnue", bad[0][1])
        self.assertIn("date « 02/05/2026 » illisible", bad[0][1])
        self.assertIn("espèce non écrite", bad[0][1])
        self.assertIn("2026-02-30", bad[1][1])
        ok, bad = g.validate_soil([{"unit": "1-T1", "date": "46367", "depth": "45,5", "row": "5"},
                                   {"unit": "1-T1", "date": "2026-12-11", "depth": "-3", "rust_cm": "beaucoup", "row": "6"}],
                                  units, g.SOIL_NUMERIC)
        self.assertEqual([r["date"] for r in ok], ["2026-12-11"])
        self.assertIn("depth « -3 »", bad[0][1])
        self.assertIn("rust_cm « beaucoup »", bad[0][1])

    def _g12_build(self, **kw) -> tuple[list[str], dict, str]:
        sub = os.path.join(self.d, f"g12_{len(os.listdir(self.d))}")
        os.makedirs(sub)
        rp, db = write_fixture(sub)
        with open(rp, encoding="utf-8") as fh:
            recon = json.load(fh)
        doc, man = g.build(recon, g.load_inventory(db), [], {}, **kw)
        out = os.path.join(sub, "psg.docx")
        g.write_docx(doc, out)
        return [t for _, t in paragraphs(out)], man, out

    FL = [{"unit": "1-T1", "date": "2026-12-12", "observer": "rédacteur", "layer": "arbustive", "species": "genêt", "abundance": "dominante", "row": "5"},
          {"unit": "1-T1", "date": "2026-12-12", "observer": "rédacteur", "layer": "herbacée", "species": "fougère aigle", "row": "6"},
          {"unit": "1-T2", "date": "2027-04-20", "observer": "rédacteur", "layer": "herbacée", "species": "jacinthe des bois", "row": "7"},
          {"unit": "1-T9", "date": "2027-04-20", "species": "callune", "row": "8"}]
    SO = [{"unit": "1-T1", "date": "2026-12-12", "observer": "rédacteur", "sounding": "1", "topo": "mi-versant", "depth": "45",
           "stop": "cailloux", "stones": "abondante", "tex_top": "sableux", "rust_cm": "30", "row": "5"}]

    def test_g75_groupes_indicateurs_en_note(self) -> None:
        """Lot G75 : groupes indicateurs du guide représentés par les espèces notées, en note pour le rédacteur."""
        grp = {"source": "Guide d'essai, groupes", "read_mode": "lecture IA, non vérifiée", "groups": [
            {"n": 1, "label": "Acidiphiles à large amplitude", "frequent": [], "other": ["Fougère aigle"],
             "latin_as_printed": ["Pteridium aquilinum (L.) Kuhn"]}]}
        text, man, out = self._g12_build(flora=self.FL[:3], indicator_groups=grp)
        joined = "\n".join(text)
        self.assertIn("1-T1 : Acidiphiles à large amplitude (fougère aigle) ; hors groupe (genêt)", joined)
        self.assertIn("1-T2 : hors groupe (jacinthe des bois)", joined)
        self.assertIn("pas un diagnostic", joined)
        i_note = next(i for i, x in enumerate(text) if "1-T1 : Acidiphiles" in x)
        self.assertLess(next(i for i, x in enumerate(text) if x.startswith("NOTES POUR LE RÉDACTEUR")), i_note)
        self.assertEqual(check_docx(out, man), [])
        text, _, _ = self._g12_build(flora=self.FL[:3])
        self.assertFalse(any("Groupes d'espèces indicatrices du guide" in x for x in text))

    def test_g18_nom_latin_de_la_liste_de_reference(self) -> None:
        """Lot G18 : nom latin choisi à l'écran, repris entre crochets en 2.4 ; fiche antérieure (sans la colonne) relue."""
        fl = [dict(self.FL[0], ref="Cytisus scoparius (L.) Link"), dict(self.FL[1], ref="fougère aigle"), self.FL[2]]
        text, man, out = self._g12_build(flora=fl)
        i = text.index("Espèces notées par strate")
        self.assertEqual(text[i + 3], "arbustive : genêt [Cytisus scoparius (L.) Link] (dominante) ; herbacée : fougère aigle")
        joined = "\n".join(text)
        self.assertIn("Entre crochets : nom latin.", joined)
        self.assertIn("nom latin choisi à la saisie", joined)                 # lot G84 : précision dans le fichier de notes
        self.assertIn("ne vaut pas détermination", joined)
        self.assertEqual(man["flora"]["rows_with_latin_name"], 2)
        self.assertEqual(check_docx(out, man), [])
        text, man, _ = self._g12_build(flora=self.FL[:3])
        self.assertNotIn("rows_with_latin_name", man["flora"])
        self.assertFalse(any(x.startswith("Entre crochets") for x in text))
        # fiche écrite avant le lot G18 : feuille Flore sans colonne « Nom latin », relue avec un nom latin vide
        old = os.path.join(self.d, "fiche_g12.xlsx")
        cols, f.FL_COLS = f.FL_COLS, f.FL_COLS_G12
        try:
            f.write_form(old, [("2.4-1", "r", "q", "")], "essai", flora=[{k: v for k, v in self.FL[0].items() if k != "row"}])
        finally:
            f.FL_COLS = cols
        got = f.read_flora(old)
        self.assertEqual((got[0]["species"], got[0]["ref"], got[0]["abundance"]), ("genêt", "", "dominante"))

    def test_pg46_vegetation_et_sol_repris_des_releves(self) -> None:
        text, man, out = self._g12_build(flora=self.FL, soil=self.SO)
        joined = "\n".join(text)
        i = text.index("Espèces notées par strate")
        self.assertEqual(text[i + 1:i + 4], ["1-T1", "12 décembre 2026", "arbustive : genêt (dominante) ; herbacée : fougère aigle"])
        self.assertIn("ligne de flore écartée (8) : unité de gestion « 1-T9 » inconnue", joined)
        self.assertIn("Relevé hivernal (12 décembre 2026)", joined)
        self.assertIn("module flore est très loin d'être terminé", joined)
        self.assertIn("non interprétées par l'application", joined)
        self.assertEqual(man["rubrics"]["2.4"], "rempli")                      # toutes les unités ont un relevé
        self.assertEqual(man["flora"], {"rows_ok": 3, "rows_rejected": [{"row": "8", "reason": "unité de gestion « 1-T9 » inconnue"}],
                                        "units_covered": ["1-T1", "1-T2"], "units_missing": [], "rows_uncertain_unit": 0, "winter_dates": ["2026-12-12"]})
        self.assertIn("45 (cailloux)", text)
        self.assertIn("ocre-rouille dès 30", text)
        self.assertEqual(man["soil"]["rows_ok"], 1)
        self.assertEqual(man["rubrics"]["2.3"], "rempli")                       # lot G51 : sondages résumés, sans classer
        self.assertIn("à la tarière", man["proposed"]["2.3-1"])     # lot G84 : « sans classer » est dans la source
        self.assertEqual(check_docx(out, man), [])
        # couverture partielle : la rubrique reste partielle, les unités manquantes sont listées
        text, man, out = self._g12_build(flora=self.FL[:2])
        self.assertEqual(man["rubrics"]["2.4"], "partiel")
        self.assertIn("relevé de flore à faire pour 1 unité sur 2 : 1-T2", "\n".join(text))
        self.assertEqual(check_docx(out, man), [])
        # printemps seulement : pas de mention hivernale
        text, man, _ = self._g12_build(flora=[dict(r, date="2027-04-20") for r in self.FL[:3]])
        self.assertNotIn("Relevé hivernal", "\n".join(text))
        # sans relevé : comportement antérieur
        text, man, _ = self._g12_build()
        self.assertEqual(man["rubrics"]["2.4"], "a_completer")
        self.assertEqual(man["flora"]["rows_ok"], 0)

    def test_pg47_verification_du_releve_du_guide(self) -> None:
        gd = self._g12_guide()
        ok_rows = {"1": {"ok": "oui", "fix": ""}, "2": {"ok": "oui", "fix": ""}}
        self.assertEqual(g.guide_verification(gd, None), (False, []))
        self.assertEqual(g.guide_verification(gd, {"sha256": "a" * 64, "rows": ok_rows}), (True, []))
        v, iss = g.guide_verification(gd, {"sha256": "b" * 64, "rows": ok_rows})
        self.assertFalse(v)
        self.assertIn("autre version du relevé", iss[0])
        v, iss = g.guide_verification(gd, {"sha256": "a" * 64, "rows": {"1": {"ok": "non", "fix": "douglas à éviter"}}})
        self.assertFalse(v)
        self.assertEqual(iss, ["unité stationnelle 1 : « non », correction demandée : douglas à éviter", "unité stationnelle 2 : non cochée"])
        v, iss = g.guide_verification(gd, {"sha256": "a" * 64, "rows": {"1": {"ok": "oui", "fix": "p. 21"}, "2": {"ok": "oui", "fix": ""}}})
        self.assertEqual((v, iss), (False, ["unité stationnelle 1 : « oui » mais correction écrite : p. 21"]))
        self.assertEqual(g.guide_verification(dict(gd, verified_by_user=True), None), (True, []))
        # G22 : seules les unités stationnelles attribuées sont à vérifier ; aucune attribuée : rien n'est vérifié
        only1 = {"sha256": "a" * 64, "rows": {"1": {"ok": "oui", "fix": ""}}}
        self.assertEqual(g.guide_verification(gd, only1), (False, ["unité stationnelle 2 : non cochée"]))
        self.assertEqual(g.guide_verification(gd, only1, {"1"}), (True, []))
        self.assertEqual(g.guide_verification(gd, only1, {"2"}), (False, ["unité stationnelle 2 : non cochée"]))
        self.assertEqual(g.guide_verification(gd, only1, set()), (False, []))

    def test_pg48_station_relue_avec_les_observations(self) -> None:
        sts = {"1-T1": {"station": "1", "objective": ""}}
        gd = self._g12_guide()
        text, man, out = self._g12_build(flora=self.FL[:3], soil=self.SO, stations=sts, station_guide=gd)
        joined = "\n".join(text)
        self.assertIn("l'application n'en déduit aucune station", joined)
        i = text.index("Espèces notées")
        self.assertEqual(text[i + 1:i + 7], ["1-T1", "1", "1", "45", "ocre-rouille 30", "fougère aigle, genêt"])
        self.assertIn("NON VÉRIFIÉ par le rédacteur", joined)
        self.assertIn("feuille « Vérification guide »", joined)
        self.assertFalse(man["station_guide"]["verified_by_user"])
        self.assertEqual(check_docx(out, man), [])
        # relevé vérifié ligne à ligne dans la fiche : la source le dit, la demande de vérification disparaît
        ok = {"sha256": "a" * 64, "rows": {"1": {"ok": "oui", "fix": ""}, "2": {"ok": "oui", "fix": ""}}}
        text, man, out = self._g12_build(stations=sts, station_guide=gd, guide_check=ok)
        joined = "\n".join(text)
        self.assertIn("vérifié par le rédacteur pour les unités stationnelles attribuées", joined)
        self.assertNotIn("NON VÉRIFIÉ", joined)
        self.assertNotIn("Vérification guide", joined)
        self.assertTrue(man["station_guide"]["verified_by_user"])
        self.assertFalse(man["station_guide"]["verified_in_file"])
        self.assertEqual(check_docx(out, man), [])
        # une ligne « non » : écart listé, toujours non vérifié
        bad = {"sha256": "a" * 64, "rows": {"1": {"ok": "non", "fix": "x"}, "2": {"ok": "oui", "fix": ""}}}
        text, man, _ = self._g12_build(stations=sts, station_guide=gd, guide_check=bad)
        self.assertIn("vérification du relevé : unité stationnelle 1 : « non », correction demandée : x", "\n".join(text))
        self.assertEqual(man["station_guide"]["verification_issues"], ["unité stationnelle 1 : « non », correction demandée : x"])

    def test_pg50_unite_incertaine(self) -> None:
        # « 1-T2 ou 1-T1 » : l'observateur ne sait plus laquelle ; l'application garde les deux, ne choisit pas, ne compte pour aucune
        units = [{"code": "1-T1"}, {"code": "1-T2"}]
        ok, bad = g.validate_flora([{"unit": "1-T2 ou 1-T1", "date": "2024-03-30", "species": "chêne", "row": "5"},
                                    {"unit": "1-t1 / 1-T2", "date": "2024-03-30", "species": "merisier", "row": "6"},
                                    {"unit": "1-T1 ou 1-t1", "date": "2024-03-30", "species": "frêne", "row": "7"},
                                    {"unit": "1-T1 ou 9-T9", "date": "2024-03-30", "species": "charme", "row": "8"}], units)
        self.assertEqual([(r["unit"], r["units_possible"]) for r in ok],
                         [("1-T1 ou 1-T2", ["1-T1", "1-T2"]), ("1-T1 ou 1-T2", ["1-T1", "1-T2"]), ("1-T1", [])])
        self.assertEqual(bad, [("8", "unité de gestion « 1-T1 ou 9-T9 » inconnue")])
        fl = [self.FL[0], {"unit": "1-T1 ou 1-T2", "date": "2024-03-30", "observer": "rédacteur", "layer": "arbustive",
                           "species": "chêne", "abundance": "95 %", "row": "6"}]
        so = [dict(self.SO[0], unit="1-T2 ou 1-T1", sounding="placette 17", rust_cm="55", grey_cm="55", depth="100", stop="")]
        sts = {"1-T1": {"station": "1", "objective": ""}}
        text, man, out = self._g12_build(flora=fl, soil=so, stations=sts, station_guide=self._g12_guide())
        joined = "\n".join(text)
        self.assertEqual(man["flora"]["units_covered"], ["1-T1"])                # le relevé incertain ne couvre aucune unité
        self.assertEqual(man["flora"]["units_missing"], ["1-T2"])
        self.assertEqual(man["flora"]["rows_uncertain_unit"], 1)
        self.assertEqual(man["rubrics"]["2.4"], "partiel")
        self.assertEqual(man["soil"], {"rows_ok": 1, "rows_rejected": [], "units_covered": [], "rows_uncertain_unit": 1})
        self.assertIn("Sondages : unité exacte non retrouvée par le rédacteur pour « 1-T1 ou 1-T2 »", joined)
        self.assertIn("Flore : unité exacte non retrouvée par le rédacteur pour « 1-T1 ou 1-T2 »", joined)
        self.assertIn("ocre-rouille dès 55 ; gris-bleu ou noirâtre dès 55", text)
        i = text.index("Espèces notées")
        self.assertEqual(text[i + 1:i + 13], ["1-T1", "1", "0", "—", "—", "genêt",
                                              "1-T1 ou 1-T2", "—", "1", "100", "ocre-rouille 55, gris-bleu ou noirâtre 55", "chêne"])
        self.assertEqual(check_docx(out, man), [])

    def test_pg49_fiche_de_terrain(self) -> None:
        import terrain as te
        man = {"property": "Forêt d'essai", "period": "2026-2045",
               "units_list": [{"code": "1-T1", "stand": "Futaie", "area": "2,00"}, {"code": "1-T2", "stand": "Taillis", "area": "1,50"}]}
        heights = {"unites": [{"unite": "1-T1", "status": "COMPUTED", "hdom_lidar": 21.37},
                              {"unite": "1-T2", "status": "NON_EVALUABLE", "hdom_lidar": None}]}
        species = {"lists": [{"source": "guide d'essai, p. 15", "names": ["myrtille", "callune", "fougère aigle", "houlque molle"]},
                             {"source": "ancien PSG, p. 8", "names": ["genêt", "callune"]}]}
        doc, summary = te.build_sheets(man, heights, None, species, {"1-T1": {"station": "3"}})
        out = os.path.join(self.d, "terrain.docx")
        g.write_docx(doc, out)
        text = [t for _, t in paragraphs(out)]
        joined = "\n".join(text)
        self.assertEqual(summary, {"units": ["1-T1", "1-T2"], "species": 5, "species_sources": ["guide d'essai, p. 15", "ancien PSG, p. 8"],
                                   "heights": 1, "map": False, "stations_reminded": 1, "prediag_units": 0, "stand_pages": 0,
                                   "plot_sheets": 0})
        self.assertIn("UNITÉ 1-T1 — FUTAIE", text)
        self.assertIn("UNITÉ 1-T2 — TAILLIS", text)
        self.assertIn("Surface déclarée : 2,00 ha ; hauteur dominante approchée (LiDAR) : 21,4 m ; station attribuée : 3.", text)
        self.assertIn("Surface déclarée : 1,50 ha ; station : à attribuer après la visite.", text)
        self.assertEqual(joined.count("☐ callune"), 2)                         # une fois par unité, sans doublon entre listes
        self.assertEqual(joined.count("☐ genêt"), 2)
        self.assertIn("Taches ocre-rouille dès (cm)", joined)
        self.assertIn("l'application ne la détermine pas", joined)
        self.assertIn("liste d'espèces à cocher : guide d'essai, p. 15 (4 noms", joined)
        xml = zipfile.ZipFile(out).read("word/document.xml").decode("utf-8")
        self.assertEqual(xml.count('<w:br w:type="page"/>') + xml.count("pageBreakBefore"), 2)
        # sans liste : lignes libres seulement ; une liste sans source est refusée ; un manifeste sans unités aussi
        doc, summary = te.build_sheets(man)
        self.assertEqual(summary["species"], 0)
        with self.assertRaises(SystemExit):
            te.build_sheets(man, species={"lists": [{"names": ["myrtille"]}]})
        with self.assertRaises(SystemExit):
            te.build_sheets({"property": "x", "period": "y", "units_list": []})

    def test_g21_pages_peuplements(self) -> None:
        import terrain as te
        man = {"property": "Forêt d'essai", "period": "2026-2045",
               "units_list": [{"code": "1-T1", "stand": "Futaie", "area": "2,00"}, {"code": "2-T1", "stand": "Futaie", "area": "1,00"},
                              {"code": "1-T10", "stand": "Taillis", "area": "1,50"}]}
        heights = {"unites": [{"unite": "1-T1", "status": "COMPUTED", "hdom_lidar": 21.37}]}
        stands = {"T1": {"code": "T1", "label": "Futaie de chêne", "stratum": "Futaie", "species": "chêne sessile",
                         "quality": "moyenne", "sources": "species : ancien PSG ; quality : relevé de terrain"},
                  "T10": {"code": "T10", "label": "Taillis", "stratum": "", "obs": "cépées"}}
        rec = lambda v, n="4": {"status": "COMPUTED", "value": v, "se": None, "n_plots": n, "reason": ""}
        inv = {"strata": {"Futaie": {"n_ha": rec(358.4), "g_ha": rec(24.71), "dg": rec(29.7),
                                     "species": {"Chêne": {"share_g": rec(0.59)}, "Hêtre": {"share_g": rec(0.03)}}}}}
        doc, summary = te.build_sheets(man, heights, stands=stands, inventory=inv)
        out = os.path.join(self.d, "terrain_pe.docx")
        g.write_docx(doc, out)
        text = [t for _, t in paragraphs(out)]
        joined = "\n".join(text)
        self.assertEqual(summary["stand_pages"], 2)
        self.assertLess(joined.index("PEUPLEMENT T1 —"), joined.index("PEUPLEMENT T10 —"))      # T1 avant T10
        self.assertIn("Unités : 1-T1 (2,00 ha, LiDAR 21,4 m), 2-T1 (1,00 ha) ; inventaire, strate « Futaie » : 4 placette(s), "
                      "358 tiges/ha, 24,7 m²/ha de surface terrière, 30 cm de diamètre quadratique ; composition en surface "
                      "terrière : Chêne 59 %.", text)                                               # Hêtre < 5 % omis
        self.assertIn("Unités : 1-T10 (1,50 ha) ; non inventorié.", text)
        self.assertIn("chêne sessile(ancien PSG)", joined)      # le saut de ligne de la case disparaît à la lecture
        self.assertIn("moyenne(relevé de terrain)", joined)
        self.assertIn("Déjà saisi (source)", joined)
        xml = zipfile.ZipFile(out).read("word/document.xml").decode("utf-8")
        self.assertEqual(xml.count('<w:br w:type="page"/>') + xml.count("pageBreakBefore"), 5)  # 3 unités + 2 types
        # strate nommée mais absente des mesures : signalée, rien n'est inventé
        doc, _ = te.build_sheets(man, stands={"T1": {"stratum": "Inconnue"}})
        g.write_docx(doc, out)
        self.assertIn("strate « Inconnue » : mesures non fournies à cette fiche", "\n".join(t for _, t in paragraphs(out)))
        self.assertIn("PEUPLEMENT T1 — FUTAIE", [t for _, t in paragraphs(out)])               # libellé repris de l'unité

    def test_g21_fiches_de_placette(self) -> None:
        import terrain as te
        man = {"property": "Forêt d'essai", "period": "2026-2045", "units_list": [{"code": "1-T1", "stand": "Futaie", "area": "2,00"}]}
        doc, summary = te.build_sheets(man, plots=2)
        out = os.path.join(self.d, "terrain_inv.docx")
        g.write_docx(doc, out)
        text = [t for _, t in paragraphs(out)]
        joined = "\n".join(text)
        self.assertEqual(summary["plot_sheets"], 2)
        self.assertIn("INVENTAIRE PAR PLACETTES", text)
        self.assertEqual(joined.count("Fiche de placette "), 2)                                   # « Fiche de placette 1 », « 2 »
        self.assertEqual(joined.count("Châtaignier"), 2)
        for c in ("85", "90", "95", "100", "105", "115", "120"):                                  # classes D4 + G101, une ligne par fiche
            self.assertEqual(sum(1 for t in text if t.strip() == c), 2, c)
        self.assertIn("La classe 10 va de 7,5 à 12,5 cm", joined)
        # longueur tendue : 17,84 × (1 + p) d'après la fiche « Classification » (décision D6) ; 20 % -> 21,41 m
        self.assertIn("21,41", joined)
        self.assertIn("26,76", joined)                                                            # 50 %
        self.assertIn("l'application ne calcule rien avec ces hauteurs", joined)
        xml = zipfile.ZipFile(out).read("word/document.xml").decode("utf-8")
        self.assertEqual(xml.count('<w:br w:type="page"/>') + xml.count("pageBreakBefore"), 4)  # 1 unité + mode d'emploi + 2 fiches
        self.assertEqual(te.build_sheets(man)[1]["plot_sheets"], 0)
        with self.assertRaises(SystemExit):
            te.build_sheets(man, plots=-1)

if __name__ == "__main__":
    if len(sys.argv) == 3:
        errs = check_docx(sys.argv[1], json.load(open(sys.argv[2], encoding="utf-8")))
        print("\n".join(errs) if errs else "PSG-G1 : brouillon conforme")
        sys.exit(1 if errs else 0)
    unittest.main(verbosity=2)


class AllegementG57(unittest.TestCase):
    def test_sources_par_case_regroupees(self):
        rows = [["T1 A", "", "", "structure (relevé de terrain), qualité (relevé de terrain)"],
                ["T2 B", "", "", "structure (relevé de terrain), observations (propriétaire)"]]
        self.assertEqual(g.stand_sources_short(rows),
                         " ; source indiquée par case : relevé de terrain, sauf T2 observations (propriétaire)")
        self.assertEqual(g.stand_sources_short([["T1 A", "", "", ""]]), "")


class NotesG58(unittest.TestCase):
    def test_observation_repetee_en_note(self):
        long = "x" * 70
        notes = {}
        cell = g.obs_noter([long, long, long, "court", "court", "court", "y" * 70], notes)
        self.assertEqual(cell(long), "note 1")
        self.assertEqual(cell("court"), "court")
        self.assertEqual(cell("y" * 70), "y" * 70)
        self.assertEqual(notes, {long: 1})


class LectureG72(unittest.TestCase):
    """Lot G72 : PSG lisible comme celui des Combes ; sources en annexe, contrôles en notes pour le rédacteur."""
    def test_sources_regroupees_et_notes(self):
        d = g.Doc(regroup=True)
        d.heading(2, "1.1. Propriétaire(s)")
        d.p("Texte du PSG.")
        d.source("fiche d'essai")
        with d.aside():
            d.p("Contrôle de l'application.")
            d.source("règle d'essai")
        d.heading(2, "1.2. Gérant(s)")
        d.source("fiche d'essai")
        with tempfile.TemporaryDirectory() as t:
            out = os.path.join(t, "x.docx")
            g.write_docx(d, out)
            ps = [x for _, x in paragraphs(out)]
        i_src, i_notes = ps.index(g.SOURCES_ANNEX), next(i for i, x in enumerate(ps) if x.startswith("NOTES POUR LE RÉDACTEUR"))
        self.assertEqual(ps[:2], ["1.1. Propriétaire(s)", "Texte du PSG."])          # aucune source dans le corps
        self.assertLess(i_src, i_notes)
        self.assertEqual(ps.count("Source : fiche d'essai"), 2)                     # une fois par rubrique
        self.assertGreater(ps.index("Contrôle de l'application."), i_notes)
        self.assertGreater(ps.index("Source : règle d'essai"), i_notes)
        plain = g.Doc()                                                              # pré-diagnostic, fiche de terrain : inchangés
        plain.source("x")
        self.assertIn("Source : x", plain.body[0])

    def test_regles_de_culture(self):
        units = [{"code": "1-T1", "stand_type_code": "T1", "stand_type_label": "Futaie", "area_declared_ha": 2.0, "fp": "1"},
                 {"code": "2-T1", "stand_type_code": "T1", "stand_type_label": "Futaie", "area_declared_ha": 1.0, "fp": "2"},
                 {"code": "3-T2", "stand_type_code": "T2", "stand_type_label": "Taillis", "area_declared_ha": 1.5, "fp": "3"}]
        prog = [{"year": 2030, "unit": "1-T1", "cut": "Éclaircie", "rate": "20 %", "work": ""},
                {"year": 2040, "unit": "2-T1", "cut": "Éclaircie", "rate": "20 %", "work": ""},
                {"year": 2031, "unit": "1-T1", "cut": "", "work": "Dégagement"}]
        d = g.Doc(regroup=True)
        g.render_culture(d, units, {"1-T1": {"itineraire": "1.3"}}, prog)
        txt = "".join(d.body)
        self.assertIn("Type 1 : Futaie (3,00 ha, parcelles 1 et 2)", txt)
        self.assertIn("Éclaircie en 2030 et 2040 (prélèvement de 20 % au plus).", txt)
        self.assertIn("Travaux prévus : 1 nature de travaux de 2031 à 2031 (détail au tableau des coupes et travaux, 5.2).", txt)   # lot G84
        self.assertNotIn("Traitement :", txt)              # lot G85 : traitement et raisons rédigés en 5.1
        self.assertIn("Aucune coupe ni aucun travail prévu sur la période.", txt)   # T2 : rien d'inventé

    def test_buts_rotation_diametres_et_departement(self):
        units = [{"code": "1-T1", "stand_type_code": "T1", "stand_type_label": "Futaie", "area_declared_ha": 2.0, "fp": "1"}]
        prog = [{"year": 2030, "unit": "1-T1", "cut": "Éclaircie", "rate": "20 %", "work": ""}]
        d = g.Doc(regroup=True)
        g.render_culture(d, units, {}, prog, {"1-T1": {"aims": "Favoriser le chêne ; doser le mélange", "rotation": "8 à 10",
                                                       "diameters": "chêne 60 cm"}})
        txt = "".join(d.body)
        for x in ("Les interventions viseront à :", "favoriser le chêne", "doser le mélange", "Diamètres d'exploitation",
                  "Type 1 (Futaie) : chêne 60 cm.", "Type 1 (Futaie) : 8 à 10 ans."):
            self.assertIn(x, txt)
        d = g.Doc(regroup=True)
        g.render_culture(d, units, {}, prog, {})
        txt = "".join(d.body)
        self.assertNotIn("Diamètres d'exploitation", txt)                   # rien d'inventé sans souhait
        self.assertIn("Diamètres d'exploitation : aucun n'est donné", "".join(d.notes))
        self.assertNotIn("Rotation", txt)
        self.assertEqual(g.dep_name("99"), "99")
        if os.path.exists(os.path.join(os.path.dirname(os.path.abspath(g.__file__)), "..", "..", "data", "corpus", "fr-cog-2026")):
            self.assertEqual(g.dep_name("71"), "Saône-et-Loire (71)")


class GuideSansPatrimonialeG74(unittest.TestCase):
    """Lot G74 : guide à liste unique par type (catalogue de la Plaine de Saône, Bailly 1995) : pas de liste « valeur
    patrimoniale » ; le PSG le dit au lieu de planter ou d'afficher une liste vide."""
    def test_objectif_patrimonial_sans_liste(self):
        guide = {"guide": "guide-liste-unique", "citation": "Guide à liste unique", "verified_by_user": False, "units": [
            {"unit": "1123", "title": "Hêtraie-chênaie sur sables", "pdf_page": 102, "printed_page": 107,
             "production": {"conseillees": ["hêtre"], "possibles": ["chêne rouge"], "a_eviter": ["épicéa"]}, "notes": {}}]}
        with tempfile.TemporaryDirectory() as t:
            rp, db = write_fixture(t)
            sts = {"1-T1": {"station": "1123", "objective": "valeur patrimoniale"}}
            doc, man = g.build(json.load(open(rp, encoding="utf-8")), g.load_inventory(db), [], {}, stations=sts,
                               station_guide=guide)
            out = os.path.join(t, "e.docx")
            g.write_docx(doc, out)
            text = [x for _, x in paragraphs(out)]
            self.assertEqual(check_docx(out, man), [])
        i = text.index("1-T1")
        self.assertEqual(text[i + 1:i + 4], ["1123 : Hêtraie-chênaie sur sables", "valeur patrimoniale",
                                             "le guide ne donne pas de liste pour cet objectif"])
        self.assertIn("ce guide ne donne pas de liste distincte pour la valeur patrimoniale", "\n".join(text))
        self.assertEqual(man["stations"]["assigned"], 1)


class PsgG84(unittest.TestCase):
    """Lot G84 (14/12/2026) : PSG allégé et corrigé par l'application elle-même."""

    def test_periodes(self):
        self.assertEqual(g.year_span([2031, 2029, 2030, 2045, 2033, 2034]), "2029-2031, 2033-2034, 2045")
        self.assertEqual(g.year_span([2028]), "2028")

    def test_notes_dans_un_second_fichier(self):
        d = g.Doc(regroup=True)
        d.p("Texte du PSG.")
        d.source("fiche d'essai")
        d.meta("Phrase sur l'application.")
        with tempfile.TemporaryDirectory() as t:
            out = os.path.join(t, "x_brouillon.docx")
            g.write_docx(d, out)
            main = [x for _, x in _paragraphs(out)]
            notes = [x for _, x in _paragraphs(g.notes_path(out))]
            footer = zipfile.ZipFile(out).read("word/footer1.xml").decode("utf-8") if "word/footer1.xml" in zipfile.ZipFile(out).namelist() else ""
        self.assertEqual(main, ["Texte du PSG."])
        self.assertIn("Phrase sur l'application.", notes)
        self.assertIn("Source : fiche d'essai", notes)
        self.assertTrue(g.notes_path(out).endswith("x_brouillon_notes.docx"))
        self.assertIn("BROUILLON", footer)                                  # sans pied de page choisi : brouillon

    def test_controles_du_programme(self):
        import coherence
        cuts = [{"unit": "2-T2", "year": 2027, "cut": "Coupe rase", "rate": "60 %"},
                {"unit": "3-T3", "year": 2027, "cut": "Coupe rase", "rate": "100 %"}]
        works = [{"unit": "2-T2", "year": 2028, "work": "Dégagement de régénération"},
                 {"unit": "2-T2", "year": 2028, "work": "Dégagements régénération naturel"},
                 {"unit": "2-T2", "year": 2028, "work": "Enrichissement"},
                 {"unit": "3-T3", "year": 2028, "work": "Dégagement"}]
        items = coherence.check_programme(cuts, works)
        self.assertEqual(len(items), 2)
        self.assertIn("« Coupe rase » avec un prélèvement de 60 %", items[0]["text"])
        self.assertIn("2 travaux voisins la même année", items[1]["text"])
        self.assertEqual({x["kind"] for x in items}, {"programme"})

    def test_correction_automatique(self):
        import correcteur
        if not correcteur.status()["available"]:
            self.skipTest("Grammalecte n'est pas installé sur ce PC")
        txt, fx = correcteur.auto_fix("Une coupe par troué dans la parcelle avais été programés. Le Bois Vaudrey.")
        self.assertIn("avait été programmés", txt)
        self.assertIn("par troué", txt)                                      # faux positif connu : non corrigé
        self.assertIn("Vaudrey", txt)                                     # nom propre : jamais touché
        self.assertIn(("avais", "avait", "grammaire"), fx)


class PsgG86(unittest.TestCase):
    """Lot G86 (14/12/2026) : sommaire Word, scories, tableaux non coupés."""

    def test_sommaire_champ_word(self):
        d = g.Doc()
        d.toc([(1, "I. Un"), (2, "1.1. Deux")])
        xml = "".join(d.body)
        self.assertIn('TOC \\o "1-2"', xml)
        self.assertIn('w:val="TOC2"', xml)
        self.assertEqual(xml.count('fldCharType="end"'), 1)

    def test_zone_et_telephone(self):
        import redaction
        self.assertEqual(g._zone("A (A)"), "zone A")
        self.assertEqual(g._zone("Nf (naturelle forestière)"), "zone Nf (naturelle forestière)")
        self.assertEqual(redaction.phones("Jean Dupont 0612345678."), "Jean Dupont, tél. 06 12 34 56 78.")
        self.assertEqual(redaction.phones("Parcelle 2027 1234567890"), "Parcelle 2027 1234567890")

    def test_tableau_court_tenu_ensemble(self):
        d = g.Doc()
        d.p("Intro :")
        d.table(["A", "B"], [["1", "2"], ["3", "4"]], [1000, 1000])
        self.assertIn("<w:keepNext/>", d.body[0])                 # l'intro reste avec le tableau
        self.assertEqual(d.body[1].count("<w:keepNext/>"), 4)       # en-tête + première ligne ; la dernière libre
        self.assertEqual(d.body[1].count("<w:cantSplit/>"), 3)


class SrgsUneFoisG87(unittest.TestCase):
    """Lot G87 (Loumaye, 14/12) : le SRGS nommé une ou deux fois, pas à chaque phrase."""

    def test_filtres(self):
        self.assertEqual(g.no_srgs("selon la fiche 1.3 du SRGS, puis les fiches 1.3 ou 3.1 du SRGS."),
                         "selon la fiche 1.3, puis les fiches 1.3 ou 3.1.")
        self.assertEqual(g.once_srgs("Le SRGS présente ce secteur. En Saône-et-Loire, le SRGS décrit. Le SRGS note."),
                         "Le SRGS présente ce secteur. En Saône-et-Loire, il décrit. Il note.")
        d = g.Doc()
        d.filter = g.no_srgs
        with d.aside():
            d.p("fiche 1.3 du SRGS")
        self.assertIn("du SRGS", d.notes[-1] if d.notes else "".join(d.body))   # notes du rédacteur : inchangées


class Region21G89(unittest.TestCase):
    """Lot G89 : 2.1 resserrée (comparée au PSG des Combes fourni par Loumaye)."""

    def test_une_phrase_de_situation(self):
        paras = ["La forêt est située sur la commune de Granges (Saône-et-Loire). D'après la liste des communes par grande "
                 "région écologique du SRGS, cette commune relève de la grande région écologique (GRECO) « Domaine X ».",
                 "La forêt se trouve dans la sylvoécorégion C51 « Saône » de l'IGN.",
                 "Sa région forestière nationale (IFN) est « Vallées (n° 218) ».",
                 "Le SRGS présente ce secteur sous le nom « Le fossé » (§ 1.2 c, page 25). Sols riches (pages 25 et 26)."]
        out = g.compact_region(paras)
        self.assertEqual(out[0], "La forêt est située sur la commune de Granges (Saône-et-Loire), dans la sylvoécorégion C51 "
                                 "« Saône » de l'IGN, dans la région forestière nationale « Vallées (n° 218) » et dans la "
                                 "grande région écologique « Domaine X ».")
        self.assertEqual(out[1], "Le schéma régional de gestion sylvicole (SRGS) présente ce secteur sous le nom « Le fossé ». "
                                 "Sols riches.")

    def test_forme_inattendue_inchangee(self):
        self.assertEqual(g.compact_region(["Autre texte."]), ["Autre texte."])


class BoisSec43(unittest.TestCase):
    """Lot G146 : colonne « Bois sec sur pied » du tableau 4.3 des placettes, seulement quand du bois sec a été relevé."""

    def tables(self, d: str, recon: dict, syn: dict) -> list[str]:
        doc, _ = g.build(recon, None, [], {}, placettes=syn)
        return [b for b in doc.body if b.startswith("<w:tbl>") and "Tiges/ha" in b]

    def test_colonne_seulement_avec_bois_sec(self) -> None:
        import copy
        import placettes_synthese as ps
        with tempfile.TemporaryDirectory() as d:
            rp, _ = write_fixture(d)
            recon = json.load(open(rp, encoding="utf-8"))
            c1, c2 = recon["units"][0]["code"], recon["units"][1]["code"]
            plots = [{"n": "1", "unit": c1, "radius": 10, "counts": {"Chêne": {"30": 4}}}, {"n": "2", "unit": c2, "radius": 10, "counts": {"Chêne": {"25": 2}}}]
            s0 = ps.synthesis(plots, {"defaults": {"radius_m": 10}}, [c1, c2])
            s1 = ps.synthesis([dict(plots[0], dead={"Frêne": {"20": 1}}), plots[1]], {"defaults": {"radius_m": 10}}, [c1, c2])
            self.assertEqual(("dead" in s1["units"][c1], "dead" in s1["units"][c2], "dead" in s0["units"][c1]), (True, False, False))
            t0, t1 = self.tables(d, recon, s0), self.tables(d, recon, s1)
            self.assertEqual((len(t0), len(t1)), (1, 1))
            # sans bois sec : le tableau d'avant, à l'octet près (4 colonnes, mêmes largeurs, aucune mention du bois sec)
            self.assertIn('<w:tblGrid><w:gridCol w:w="2200"/><w:gridCol w:w="1400"/><w:gridCol w:w="2600"/><w:gridCol w:w="3400"/></w:tblGrid>', t0[0])
            self.assertNotIn("Bois sec", t0[0])
            s2 = copy.deepcopy(s1)
            for x in s2["units"].values():
                x.pop("dead", None)
            self.assertEqual(self.tables(d, recon, s2), t0)             # la clé « dead » retirée : exactement le tableau sans bois sec
            # avec bois sec : une colonne de plus, remplie pour l'unité qui en a, « — » pour l'autre ; les autres cellules inchangées
            self.assertEqual(t1[0].count("<w:gridCol "), 5)
            self.assertIn("Bois sec sur pied (tiges/ha ; m²/ha)", t1[0])
            dd = s1["units"][c1]["dead"]
            self.assertIn(">" + g.fr(dd["n_ha"]["mean"], 0) + " ; " + g.fr(dd["g_ha"]["mean"], 2) + "<", t1[0])
            self.assertEqual(t1[0].count(">—<"), 1)
            self.assertNotIn("m³", t1[0])                                # jamais de volume pour le bois sec
            for cell in (">" + g.fr(s0["units"][c1]["n_ha"]["mean"], 0) + "<", ">" + g.fr(s0["units"][c2]["g_ha"]["mean"], 1) + "<"):
                self.assertIn(cell, t0[0])
                self.assertIn(cell, t1[0])                               # les chiffres des arbres verts ne bougent pas
