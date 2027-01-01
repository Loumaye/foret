"""Tests de l'état du module flore (écran « Flore : où en est-on »). Usage : cd tooling/psg && python -m unittest test_flore_etat

Fichiers d'essai écrits à la volée (aucune lecture de data/) : ceux de test_flore_ref, plus une clé et des coches d'essai.
Les noms de plantes sont ceux des essais existants : ils ne valent pas référence."""
from __future__ import annotations

import json
import os
import re
import sys
import tempfile
import types
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_psg_docx as g  # noqa: E402
import flore_etat as fe  # noqa: E402
import flore_ref as fr  # noqa: E402
import saisie  # noqa: E402
import test_flore_ref as tf  # noqa: E402

ROW = {"unit": "", "date": "", "observer": "", "layer": "", "species": "", "ref": "", "abundance": "", "obs": ""}


def row(**kw) -> dict:
    return dict(ROW, **kw)


class NotedTests(unittest.TestCase):
    def test_vide(self):
        for rows in ([], None, [dict(ROW)], [dict(ROW), "pas une ligne", 3]):
            n = fe.noted(rows)
            self.assertEqual((n["lines"], n["names"], n["units"], n["dates"], n["spellings"], n["incomplete"]), (0, [], [], [], [], 0))
            self.assertEqual(n["missing"], {"unit": 0, "date": 0, "species": 0})
            self.assertEqual((n["no_layer"], n["dates_other"], n["unreadable_names"]), (0, [], []))
        st = fe.state([], ["1-T1"], None, None, None, False)
        self.assertIs(st["finished"], False)                                  # jamais présenté comme terminé
        self.assertEqual(st["notice"], "Module flore pas terminé : noms tels que notés, sans interprétation.")
        self.assertEqual((st["lookup"], st["ref_loaded"], st["guide_loaded"], st["review"]["available"]), ([], False, False, False))
        self.assertEqual(st["units"]["units"][0]["why"], fe.WHY_NO_PLANT)
        self.assertEqual([x["who"] for x in st["todo"] if x["who"] not in ("appli", "personne")], ["relire", "completer"])
        self.assertEqual([x["who"] for x in st["todo"] if x["who"] in ("appli", "personne")], [d["who"] for d in fe.DOCS])

    def test_comptes_et_lignes_incompletes(self):
        rows = [row(unit="1-T1", date="2026-05-02", layer="herbacée", species="Lierre terrestre", ref="Glechoma hederacea L."),
                row(unit="1-T1", date="2026-05-02", layer="", species="lierre terrestre"),
                row(unit="", date="2026-06-01", layer="herbacée", species="genêt"),
                row(unit="1-T2", date="", layer="arbustive", species=""),
                row(unit="1-T2 ou 1-T1", date="2026-06-01", layer="arbustive", species=" genêt  "),
                dict(ROW)]
        n = fe.noted(rows)
        self.assertEqual((n["lines"], n["incomplete"]), (5, 2))                    # la ligne sans strate n'est pas « incomplète »
        self.assertEqual(n["missing"], {"unit": 1, "date": 1, "species": 1})
        self.assertEqual(n["no_layer"], 1)                                        # comptée à part, comme information
        self.assertEqual(n["units"], ["1-T1", "1-T2", "1-T2 ou 1-T1"])            # unités telles qu'écrites
        self.assertEqual(n["dates"], ["2026-05-02", "2026-06-01"])
        self.assertEqual([(e["name"], e["lines"], e["with_latin"]) for e in n["names"]],
                         [("genêt", 2, 0), ("Lierre terrestre", 1, 1), ("lierre terrestre", 1, 0)])

    def test_graphies(self):
        rows = [row(species=x) for x in ("Genêt à balais", "genet a balais", "GENÊT  À BALAIS", "Genêt-à-balais", "Genêt à balai", "callune", "callune")]
        n = fe.noted(rows)
        self.assertEqual(len(n["names"]), 6)                                    # six écritures distinctes, « callune » comptée une fois
        self.assertEqual(len(n["spellings"]), 1)
        self.assertEqual(sorted(f["name"] for f in n["spellings"][0]["forms"]), ["GENÊT  À BALAIS", "Genêt à balais", "Genêt-à-balais", "genet a balais"])
        self.assertNotIn("Genêt à balai", [f["name"] for g in n["spellings"] for f in g["forms"]])   # une lettre de moins : pas regroupé
        self.assertNotIn("best", n["spellings"][0])                             # aucune écriture n'est désignée comme la bonne
        self.assertIn("ne corrige rien", fe.FOLD_RULE)


class LookupTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.cfg = tf.write_flore(self.tmp.name)
        self.screen = fr.screen_data(self.cfg)

    def tearDown(self):
        self.tmp.cleanup()

    def test_trouve_ou_non(self):
        ref = fe.ref_from_screen(self.screen["ref"])
        self.assertEqual(len(ref), 5)
        names = ["Lierre terrestre", "LIERRE-TERRESTRE", "pain de coucou", "sphaignes", "Hedera helix", "herbe inconnue", "lierre terestre"]
        got = {x["name"]: (x["ref"], x["guide"]) for x in fe.lookup(names, ref, self.screen["groups"])}
        self.assertEqual(got["Lierre terrestre"], ("trouve", "trouve"))
        self.assertEqual(got["LIERRE-TERRESTRE"], ("trouve", "trouve"))
        self.assertEqual(got["pain de coucou"], ("non_trouve", "trouve"))        # deux fiches portent ce nom : find ne choisit pas
        self.assertEqual(got["sphaignes"], ("non_trouve", "trouve"))
        self.assertEqual(got["Hedera helix"], ("trouve", "non_trouve"))
        self.assertEqual(got["herbe inconnue"], ("non_trouve", "non_trouve"))
        self.assertEqual(got["lierre terestre"], ("non_trouve", "non_trouve"))   # faute de frappe : rien n'est proposé
        for x in fe.lookup(names, ref, self.screen["groups"]):
            self.assertEqual(sorted(x), ["guide", "name", "ref"])               # ni nom latin, ni suggestion renvoyés
        self.assertEqual([e["fr"] for e in ref], [e["fr"] for e in fr.load_reference(self.cfg)])   # même liste que flore_ref

    def test_listes_absentes(self):
        got = fe.lookup(["lierre"], [], None)
        self.assertEqual((got[0]["ref"], got[0]["guide"]), ("indisponible", "indisponible"))   # jamais « non trouvé » faute de liste
        extra = [{"n": None, "label": "végétation concurrente citée par l'ancien PSG", "species": [{"name": "lierre"}]}]
        self.assertEqual(fe.lookup(["lierre"], [], extra)[0]["guide"], "indisponible")          # ce n'est pas le guide

    def test_etat_complet(self):
        rows = [row(unit="1-T1", date="2026-05-02", layer="herbacée", species="Lierre terrestre"), row(unit="1-T1", date="2026-05-02", layer="herbacée", species="herbe inconnue")]
        st = fe.state(rows, ["1-T1", "1-T2"], self.screen, None, None, False)
        self.assertEqual((st["ref_loaded"], st["guide_loaded"]), (True, True))
        self.assertEqual([(x["name"], x["ref"]) for x in st["lookup"]], [("herbe inconnue", "non_trouve"), ("Lierre terrestre", "trouve")])
        txt = " ".join(x["text"] for x in st["todo"])
        self.assertIn("1 nom noté retrouvé dans des lectures IA, non vérifiées", txt)
        self.assertIn("1 nom non trouvé tel qu'écrit", txt)
        self.assertIn("1 unité sans aucune plante notée : 1-T2.", txt)
        for w in ("vérifié par", "validé", "—"):
            self.assertNotIn(w, json.dumps(st, ensure_ascii=False).replace("non vérifié", ""))


class RulesTests(unittest.TestCase):
    def test_regle_de_regroupement(self):
        """Constat 12 : la règle affichée est celle que flore_ref.fold applique, ni plus ni moins."""
        n = fe.noted([row(species=x) for x in ("Oeil", "Œil", "ŒIL", "Nom-Un", "Nom Un", "nom'un", "NomUn", "Çà", "ca", "-", "'", " - ")])
        got = sorted(sorted(f["name"] for f in grp["forms"]) for grp in n["spellings"])
        self.assertEqual(got, [["Nom Un", "Nom-Un", "nom'un"], ["Oeil", "ŒIL", "Œil"], ["ca", "Çà"]])
        self.assertEqual([x["name"] for x in n["unreadable_names"]], ["'", "-"])      # rien à comparer : jamais regroupés, listés à part
        for w in ("majuscules", "accents", "cédille", "espaces en trop", "« œ » est écrit « oe »", "« æ » écrit « ae »",
                  "Un trait d'union ou une apostrophe est lu comme une espace", "ne corrige rien"):
            self.assertIn(w, fe.FOLD_RULE)
        self.assertNotIn("ignorés", fe.FOLD_RULE)                                   # un trait d'union n'est pas ignoré : « NomUn » reste à part
        self.assertEqual(fr.fold("æ"), "ae")
        look = fe.lookup(["-", "lierre"], [{"latin": "", "fr": [""]}], [{"n": 1, "species": [{"name": ""}]}])
        self.assertEqual((look[0]["ref"], look[0]["guide"]), ("illisible", "illisible"))   # un nom illisible n'est jamais « trouvé »
        t = fe.todo(n, [], fe.review_state(None), fe.units_state([], [], False, None, False))
        self.assertIn("2 noms illisibles (« ' », « - »)", " ".join(x["text"] for x in t))

    def test_non_trouves_comme_le_tableau(self):
        """Constat 9 : le compte « non trouvé » est celui des lignes du tableau, que la liste de référence soit chargée ou non."""
        guide = [{"n": 1, "label": "groupe d'essai", "species": [{"name": "lierre"}]}]
        ref = [{"latin": "Hedera helix L.", "fr": ["lierre"]}]
        for r, gr, n_miss, words in (([], guide, 3, "liste de référence de la flore : non chargée ; liste à cocher du guide de stations : consultée"),
                                     (ref, None, 3, "liste de référence de la flore : consultée ; liste à cocher du guide de stations : non chargée"),
                                     (ref, guide, 3, "liste de référence de la flore : consultée ; liste à cocher du guide de stations : consultée"),
                                     ([], None, 0, "")):
            look = fe.lookup(["a", "b", "c", "lierre"], r, gr)
            shown = sum(1 for x in look if "non_trouve" in (x["ref"], x["guide"]) and "trouve" not in (x["ref"], x["guide"]))
            self.assertEqual((len(fe.not_found(look)), shown), (n_miss, n_miss))
            txt = " ".join(x["text"] for x in fe.todo(fe.noted([]), look, fe.review_state(None), fe.units_state([], [], False, None, False)))
            if n_miss:
                self.assertIn("3 noms non trouvés tels qu'écrits dans les lectures chargées (" + words + ")", txt)
            else:
                self.assertNotIn("non trouvé", txt)                               # aucune liste : jamais « non trouvé » faute de liste

    def test_documents_cites(self):
        """Constats 8 et 18 : mots exacts, lieu décrit en clair, aucun nom de fichier ni code de lot montré ; la validation
        botanique humaine attend une personne."""
        st = fe.state([], [], None, None, None, False)
        shown = [x for x in st["todo"] if x["who"] in ("appli", "personne")]
        self.assertEqual(len(shown), len(fe.DOCS))
        for x in shown:
            for bad in (".md", "B1", "B0", "_", "étape 5", "colonne des blocages", "Error"):
                self.assertNotIn(bad, x["text"])
        self.assertEqual(sorted(d["who"] for d in fe.DOCS if "validation botanique" in d["quote"]), ["personne", "personne"])
        self.assertIn("l'état du module flore, du 1er janvier 2027", shown[0]["text"])
        self.assertIn("la feuille de route du projet, du 8 décembre 2026", shown[3]["text"])
        docs = os.path.join(HERE, "..", "..", "docs")
        if not os.path.isdir(docs):
            self.skipTest("dossier docs/ absent de cette copie")
        for d in fe.DOCS:
            self.assertIn(d["quote"], open(os.path.join(docs, d["file"]), encoding="utf-8").read(), d["quote"])


class ReviewTests(unittest.TestCase):
    ITEMS = [{"id": "GR1", "page": 46, "printed": 43}, {"id": "GR2", "page": 46, "printed": 43}, {"id": "TK_Q1", "page": 53, "printed": 50}]

    def test_coches_absentes(self):
        self.assertEqual(fe.review_state(None)["available"], False)
        r = fe.review_state({"available": False, "reason": "aucun guide relevé pour cette forêt"})
        self.assertEqual((r["available"], r["reason"], r["total"]), (False, "aucun guide relevé pour cette forêt", 0))
        r = fe.review_state({"available": True, "items": self.ITEMS, "reviews": {}, "sha_ok": None, "pdf_ok": False})
        self.assertEqual((r["total"], r["ok"], r["fix"], r["todo"], r["pages_done"]), (3, 0, 0, 3, 0))     # rien n'est coché par l'application
        self.assertEqual((r["book_changed"], r["book_present"]), (False, False))

    def test_pastille_jamais_verte_sans_coches_valables(self):
        """Constat 13 : zéro élément, ou fichier du livre changé : l'écran ne montre pas de vert."""
        r = fe.review_state({"available": True, "items": [], "reviews": {}, "sha_ok": True, "pdf_ok": True})
        self.assertEqual((r["total"], r["todo"], r["fix"]), (0, 0, 0))
        t = fe.todo(fe.noted([]), [], r, fe.units_state([], [], False, None, False))
        self.assertIn("Aucun élément n'est relevé dans le guide chargé", t[0]["text"])
        page = open(saisie.PAGE, encoding="utf-8").read()
        blk = page[page.index("function flRvPill(R) {"):page.index("function flRows(E) {")]
        for m in ('if (!R.total) return rePill("n", "aucun élément relevé dans le guide");', 'rePill(R.todo || R.fix || R.book_changed ? "" : "ok"',
                  '(R.ok > 1 ? " cochées par vous" : " cochée par vous")', '(R.book_changed ? ", coches à revoir" : "")'):
            self.assertIn(m, blk)
        self.assertEqual(page.count("flRvPill("), 2)

    def test_coches_presentes(self):
        rv = {"GR1": {"status": "ok", "note": "", "date": "2026-12-20"}, "TK_Q1": {"status": "corriger", "note": "non : Q3"},
              "GR2": {"status": "", "note": "à revoir"}, "ZZ": {"status": "ok"}}
        r = fe.review_state({"available": True, "items": self.ITEMS, "reviews": rv, "sha_ok": False, "pdf_ok": True})
        self.assertEqual((r["total"], r["ok"], r["fix"], r["todo"]), (3, 1, 1, 1))       # une note sans coche ne compte pas ; coche d'un élément inconnu ignorée
        self.assertEqual([(p["printed"], p["ok"], p["fix"], p["todo"]) for p in r["pages"]], [(43, 1, 0, 1), (50, 0, 1, 0)])
        self.assertEqual((r["pages_done"], r["book_changed"]), (1, True))
        t = fe.todo(fe.noted([]), [], r, fe.units_state([], [], False, None, False))
        self.assertEqual([x["go"] for x in t if x["who"] == "relire"], ["rlx", "rlx", "rlx"])
        self.assertIn("1 lecture du guide pas encore relue par vous, sur 3.", t[0]["text"])


class UnitsTests(unittest.TestCase):
    def test_cle_impossible(self):
        rows = [row(unit="1-T1", date="2026-05-02", species="callune"), row(unit="1-T1", date="2026-06-01", species="genêt"), row(unit="9-X", species="genêt"),
                row(unit="1-T1 ou 9-X", species="genêt")]
        us = fe.units_state(["1-T1", "1-T2"], rows, True, None, False)
        a, b = us["units"]
        self.assertEqual((a["lines"], a["rows"], a["exact"], a["dates"], a["key"], a["why"]), (2, [0, 1], 2, ["2026-05-02", "2026-06-01"], True, ""))
        self.assertEqual((b["lines"], b["key"], b["why"]), (0, False, "Aucune plante notée pour cette unité : la clé ne peut pas être suivie."))
        self.assertEqual((us["other_lines"], us["other_units"]), (2, ["1-T1 ou 9-X", "9-X"]))   # un code inconnu suffit : règle de _resolve_unit
        self.assertEqual(a["walk"]["state"], "absente")
        us = fe.units_state(["1-T1"], rows, False, None, False)                 # des plantes, mais pas de clé chargée
        self.assertEqual((us["units"][0]["key"], us["units"][0]["why"]), (False, "La clé du guide n'a pas pu être suivie avec les plantes notées pour cette unité."))
        self.assertIn("Aucune clé des niveaux trophiques", us["units"][0]["why_detail"])
        page = open(saisie.PAGE, encoding="utf-8").read()
        for why in (fe.WHY_NO_PLANT, fe.WHY_NO_KEY):                              # les raisons sont celles de l'écran « Stations »
            self.assertIn(why, page)

    def test_une_seule_facon_de_rattacher_une_ligne(self):
        """Constat 6 : unité écrite avec une espace en trop. Le serveur rattache la ligne et donne son rang ; la page suit
        la clé sur ces rangs-là et n'annonce jamais de résultat sur zéro ligne."""
        rows = [dict(ROW), "pas une ligne", row(unit="1-T1 ", species="x"), row(unit=" 1-t1", species="y"), row(unit="1-T1", species="z")]
        u = fe.units_state(["1-T1"], rows, True, None, False)["units"][0]
        self.assertEqual((u["lines"], u["rows"], u["exact"], u["key"]), (3, [2, 3, 4], 1, True))   # rangs dans la liste reçue ; une seule écrite exactement
        page = open(saisie.PAGE, encoding="utf-8").read()
        blk = page[page.index("function flKeyRows(u) {"):page.index("const flOdd = ")]
        self.assertIn("(u.rows || []).map((i) => [D.flora[i], i])", blk)             # la page ne refait pas le tri des lignes
        self.assertNotIn("r.unit === u.unit", page)
        self.assertLess(blk.index('if (!rows.length) return "Aucune plante notée pour cette unité : la clé ne peut pas être suivie.";'), blk.index("stnKey(rows)"))
        self.assertIn("u.exact !== u.lines", blk)                                   # l'écart avec l'écran « Stations » est dit

    def test_unites_acceptees_par_le_controle(self):
        """Constat 14 : « A ou B » et un code en minuscules sont acceptés par le contrôle de la fiche (validate_flora) ;
        l'écran ne les range pas parmi les choses à corriger."""
        units = [{"code": "1-T1"}, {"code": "1-T2"}]
        rows = [row(unit="1-T1 ou 1-T2", date="2026-05-02", species="genêt"), row(unit="1-t1", date="2026-05-02", species="callune")]
        self.assertEqual(g.validate_flora([dict(r, row=str(i)) for i, r in enumerate(rows)], units)[1], [])
        st = fe.state(rows, ["1-T1", "1-T2"], None, None, None, False)
        us = st["units"]
        self.assertEqual((us["other_lines"], us["shared_lines"], us["shared_units"]), (0, 1, ["1-T1 ou 1-T2"]))
        self.assertEqual([(u["unit"], u["lines"], u["shared"]) for u in us["units"]], [("1-T1", 1, 1), ("1-T2", 0, 1)])
        self.assertEqual(us["units"][1]["why"], fe.WHY_SHARED_ONLY)
        txt = " ".join(x["text"] for x in st["todo"])
        self.assertNotIn("n'est pas une unité de la forêt", txt)
        self.assertNotIn("sans aucune plante notée", txt)

    def test_meme_jugement_que_le_controle(self):
        """Constats 14 et 15 : ligne par ligne, l'écran signale quelque chose (case demandée vide, unité qui n'est pas de
        la forêt, date écrite autrement) exactement quand validate_flora signale la ligne. La strate n'y change rien."""
        units, codes = [{"code": "1-T1"}, {"code": "1-T2"}], ["1-T1", "1-T2"]
        cases = [row(unit="1-T1", date="2026-05-02", species="a", layer=""), row(unit="1-T1", date="2026-05-02", species="a", layer="herbacée"),
                 row(unit="1-T1 / 1-t2", date="46144", species="a"), row(unit="9-X", date="2026-05-02", species="a"), row(unit="1-T1", date="mai", species="a"),
                 row(unit="1-T1", date="2026-02-30", species="a"), row(unit="", date="2026-05-02", species="a"), row(unit="1-T1", date="", species="a"),
                 row(unit="1-T1", date="2026-05-02", species=""), row(unit="1-T1 ou", date="2026-05-02", species="a"), row(unit=" 1-T2 ", date=" 2026-05-02 ", species=" a ")]
        for r in cases:
            flagged = bool(g.validate_flora([dict(r, row="x")], units)[1])
            n, us = fe.noted([r]), fe.units_state(codes, [r], False, None, False)
            self.assertEqual(bool(n["incomplete"] or n["dates_other"] or us["other_lines"]), flagged, r)
        self.assertEqual([k for k, _ in fe.REQUIRED], ["unit", "date", "species"])   # les trois cases du contrôle ; pas la strate
        n = fe.noted([row(unit="1-T1", date="2026-05-02", species="a", layer="")])
        self.assertEqual((n["incomplete"], n["no_layer"]), (0, 1))
        t = fe.todo(n, [], fe.review_state(None), fe.units_state(codes, [], False, None, False))
        self.assertNotIn("strate", " ".join(x["text"] for x in t))                  # jamais dans la liste de ce qui reste à faire

    def test_dates(self):
        """Constat 10 : seuls les jours lus par la lecture existante (_iso_date) sont comptés ; le reste est dit."""
        rows = [row(unit="A", date=d, species="x") for d in ("2026-05-02", "02/05/2026", "mai", "2026-05-02", "mai", "46144")]
        n = fe.noted(rows)
        self.assertEqual(n["dates"], sorted({"2026-05-02", g._iso_date("46144")}))
        self.assertEqual((n["dates_other"], n["dates_other_lines"]), ([{"text": "02/05/2026", "lines": 1}, {"text": "mai", "lines": 2}], 3))
        u = fe.units_state(["A"], rows, False, None, False)["units"][0]
        self.assertEqual((u["dates"], [x["text"] for x in u["dates_other"]]), (n["dates"], ["02/05/2026", "mai"]))
        t = fe.todo(n, [], fe.review_state(None), fe.units_state(["A"], rows, False, None, False))
        self.assertIn("2 dates écrites autrement, non comptées dans les jours de relevé (« 02/05/2026 », « mai »), sur 3 lignes.", " ".join(x["text"] for x in t))
        one = fe.noted([row(unit="A", date="mai", species="x")])
        self.assertIn("1 date écrite autrement, non comptée dans", fe.todo(one, [], fe.review_state(None), fe.units_state([], [], False, None, False))[1]["text"])

    def test_cle_illisible(self):
        """Constat 7 : un fichier illisible n'est jamais dit « clé non chargée » ni « pas encore répondu »."""
        w = fe.walk_state(None, True, "le fichier de vos réponses est illisible (son contenu ne peut pas être lu)")
        self.assertEqual(w["state"], "illisible")
        self.assertIn("le fichier de vos réponses est illisible (son contenu ne peut pas être lu)", w["text"])
        self.assertNotIn("aucune n'est chargée", w["text"])
        us = fe.units_state(["A"], [], True, {}, True, "le fichier de vos réponses est illisible (x)")
        self.assertEqual((us["walk_error"], us["units"][0]["walk"]["state"]), ("le fichier de vos réponses est illisible (x)", "illisible"))
        self.assertNotIn("attend vos réponses", " ".join(x["text"] for x in fe.todo(fe.noted([]), [], fe.review_state(None), us)))
        self.assertEqual(fe.walk_state(None, False)["state"], "absente")
        self.assertEqual(fe.walk_state(None, True)["state"], "sans_reponse")

    def test_cle_des_types(self):
        with tempfile.TemporaryDirectory() as tmp:
            gp = os.path.join(tmp, "x-groupes-indicateurs.json")
            json.dump({"trophic_key": {"results": {"R_MAD": "NIVEAU D'ESSAI"}}}, open(gp, "w", encoding="utf-8"))
            json.dump({"entry": "G1", "steps": [{"id": "G1", "series": "Clé (p. 48)", "text": "Question d'essai ?", "yes": "NONE", "no": "TR1"},
                                                {"id": "TR1", "series": "Série 1", "text": "Niveau", "trophic": [["R_MAD", "T1113"]]}],
                       "types": {"T1113": {"code": "1113", "page": "p. 61"}}}, open(gp.replace("-groupes-indicateurs", "-cle-stations"), "w", encoding="utf-8"))
            ap = os.path.join(tmp, "cle_stations.json")
            json.dump({"answers": {"A": {"G1": "non", "TR1": "R_MAD"}, "B": {"G1": "non"}, "C": {"G1": "oui"}}}, open(ap, "w", encoding="utf-8"))
            w = fr.station_key_walk(gp, ap)
            us = fe.units_state(["A", "B", "C", "D"], [], True, w, True)
            self.assertEqual([u["walk"]["state"] for u in us["units"]], ["type", "en_attente", "sans_sortie", "sans_reponse"])
            self.assertIn("2 réponses données, vos réponses mènent au type 1113 (p. 61). Lecture IA du guide, non vérifiée.", us["units"][0]["walk"]["text"])
            self.assertIn("1 réponse donnée, une question attend votre réponse.", us["units"][1]["walk"]["text"])
            t = fe.todo(fe.noted([]), [], fe.review_state(None), us)
            self.assertIn("2 unités où la clé des types de stations attend vos réponses : B, D.", [x["text"] for x in t])


class RouteTests(unittest.TestCase):
    def test_lecture_seule(self):
        with tempfile.TemporaryDirectory() as tmp:
            gp = os.path.join(tmp, "g-groupes-indicateurs.json")
            json.dump({"file": os.path.join(tmp, "absent.pdf"), "groups": [{"label": "groupe d'essai", "printed_page": 43, "other": ["lierre"]}]}, open(gp, "w", encoding="utf-8"))
            se = types.SimpleNamespace(form=os.path.join(tmp, "fiche_v1.xlsx"), build_args={"--groupes-indicateurs": gp}, units=[{"code": "1-T1"}],
                                       flora=[row(unit="1-T1", species="lierre")], flore={"ref": [], "groups": [{"n": 1, "label": "groupe d'essai", "species": [{"name": "Lierre"}]}]})
            sv = types.SimpleNamespace(session=se)
            before = sorted(os.listdir(tmp))
            st = saisie.flore_etat_get(sv, {})                                 # sans lignes envoyées : celles de la fiche
            self.assertEqual((st["noted"]["lines"], st["lookup"][0]["guide"], st["lookup"][0]["ref"]), (1, "trouve", "indisponible"))
            self.assertEqual((st["review"]["total"], st["review"]["todo"], st["review"]["ok"]), (1, 1, 0))
            st = saisie.flore_etat_get(sv, {"flora": [row(unit="1-T1", species="a"), row(unit="1-T1", species="b")]})   # lignes de l'écran
            self.assertEqual(st["noted"]["lines"], 2)
            saisie.relecture_save(sv, {"reviews": {"GR1": {"status": "ok"}}})  # la coche vient du rédacteur, par l'écran de relecture
            self.assertEqual(saisie.flore_etat_get(sv, {})["review"]["ok"], 1)
            os.remove(gp.replace(".json", ".relecture.json"))
            self.assertEqual(sorted(os.listdir(tmp)), before)                  # l'état lui-même n'écrit rien
            for bad in ({"flora": "x"}, {"flora": [["a"]]}, {"flora": [{}] * 20001}):
                with self.assertRaises(saisie.InputError):
                    saisie.flore_etat_get(sv, bad)
            se.build_args = {}
            st = saisie.flore_etat_get(sv, {})
            self.assertEqual((st["review"]["available"], st["units"]["units"][0]["walk"]["state"]), (False, "absente"))
            self.assertEqual(st["review"]["reason"], "aucun guide relevé pour cette forêt")   # en clair, sans nom de réglage

    def test_fichiers_illisibles_dits(self):
        """Constats 7 et 18 : réponses illisibles, clé illisible, relevé illisible : chacun dit pour ce qu'il est, en clair."""
        with tempfile.TemporaryDirectory() as tmp:
            gp = os.path.join(tmp, "x-groupes-indicateurs.json")
            kp = gp.replace("-groupes-indicateurs", "-cle-stations")
            ap = os.path.join(tmp, "cle_stations.json")
            good_g = {"file": os.path.join(tmp, "absent.pdf"), "groups": [], "trophic_key": {"results": {}}}
            good_k = {"entry": "G1", "steps": [{"id": "G1", "series": "Clé", "text": "Question d'essai ?", "yes": "NONE", "no": "NONE"}], "types": {}}
            put = lambda path, doc: open(path, "w", encoding="utf-8").write(doc if isinstance(doc, str) else json.dumps(doc))   # noqa: E731
            put(gp, good_g), put(kp, good_k)
            se = types.SimpleNamespace(form=os.path.join(tmp, "fiche_v1.xlsx"), build_args={"--groupes-indicateurs": gp}, units=[{"code": "A"}], flora=[], flore={})
            sv = types.SimpleNamespace(session=se)
            walk = lambda: saisie.flore_etat_get(sv, {})["units"]   # noqa: E731
            self.assertEqual(walk()["units"][0]["walk"]["state"], "sans_reponse")              # pas de fichier de réponses : pas encore répondu
            put(ap, {"answers": {"A": {"G1": "oui"}}})
            self.assertEqual((walk()["units"][0]["walk"]["state"], walk()["walk_error"]), ("sans_sortie", ""))
            for doc, why in (('{"answers": {"A": {"G1"', "son contenu ne peut pas être lu"), ({"answers": {"A": 5}}, "son contenu n'a pas la forme attendue"),
                             ([1], "son contenu n'a pas la forme attendue"), ({"answers": [1]}, "son contenu n'a pas la forme attendue")):
                put(ap, doc)
                us = walk()
                self.assertEqual(us["walk_error"], "le fichier de vos réponses est illisible (" + why + ")")
                self.assertEqual(us["units"][0]["walk"]["state"], "illisible")
                self.assertNotIn("aucune n'est chargée", us["units"][0]["walk"]["text"])
            put(ap, {"answers": {"A": {"G1": "oui"}}}), put(kp, "{")
            self.assertEqual(walk()["walk_error"], "un fichier du guide (sa clé ou sa lecture) est illisible (son contenu ne peut pas être lu)")
            put(kp, good_k), put(gp, "{")
            st = saisie.flore_etat_get(sv, {})
            self.assertEqual(st["review"]["reason"], "le relevé du guide est illisible : son contenu ne peut pas être lu")
            self.assertNotIn("Error", json.dumps(st, ensure_ascii=False))                     # aucun nom technique d'erreur

    def test_page(self):
        page = open(saisie.PAGE, encoding="utf-8").read()
        for v in ('id="view-flo"', "function renderFlo", '"/api/flore-etat"', "Flore : où en est-on", "function flNotice", "function flPage", "function flCsv",
                  "trouvé dans les lectures du guide (lecture IA, non vérifiée)", "non trouvé tel qu'écrit", "Ce qui reste à faire, et par qui",
                  "Lignes incomplètes", "function flIncomplete", 'const FL_REQ = ["unit", "date", "species"];', 'flo: "flore-etat"',
                  # constat 16 : chaque « voir » ouvre le tableau sur les seules lignes annoncées ; une alerte ou un autre chemin retire le filtre
                  'FL_INC = where.slice(6); setTab("flora");', 'n > 1 ? "Voir ces " + n + " lignes" : "Voir cette ligne"', 'if (!(v === "work" && tab === "flora")) FL_INC = "";',
                  'if (fl) { FL_INC = ""; OFILT.flora = { unit: "", date: "", layer: "" }; }',
                  # constat 17 : accords
                  'N.incomplete > 1 ? "Voir les " + N.incomplete + " lignes incomplètes" : "Voir la ligne incomplète"',
                  # constat 19 : le clavier revient au bouton, les comptes de la barre suivent la carte d'en-tête
                  "function flIncSet(v, cls)", "function flBarDraw()", "flBarDraw();   // tableau Flore",
                  # constat 20
                  '"Relire la " + (p.printed == null ? "page non indiquée" : "page imprimée " + p.printed)',
                  # constats 10, 15 : libellés qui disent ce qui est compté
                  "jours de relevé, parmi les dates que l'application sait lire", "dates écrites autrement, non comptées", "sans strate écrite",
                  "Ce qui attend une personne, et non l'application, d'après les documents du projet", "nom illisible : recherche non faite", "html.fl-printing", "Le module flore n'est pas terminé.", 'data-view="flo"',
                  "if (v === \"flo\") renderFlo(true);", "lignes affichées", "Aucune ligne incomplète", "Voir où en est la flore", "module non terminé"):
            self.assertIn(v, page)
        a = page.index("function renderFlo"), page.index("// fin de l'écran « Flore : où en est-on »")
        for w in ("—", "vérifiée par", "validée", "module terminé"):
            self.assertNotIn(w, page[a[0]:a[1]])
        fl = page[page.index("let FLO = "):a[1]]
        for w in ("—", "flora-inc", "N.missing.layer", "page imprimée null", ".md", "cochées par vous\")"):
            self.assertNotIn(w, fl)
        self.assertNotIn('"layer"].some', page)                                # la strate n'entre plus dans « ligne incomplète »
        fp = page[page.index("function flPage(on) {"):page.index("function renderFlo")]
        self.assertIn("baPage(on);", fp)                                       # règle de page posée et retirée par le mécanisme existant
        self.assertEqual(page.count("flNotice("), 8)                           # définition, tableau Flore, cartes Flore (lot G167), Stations, Relevé de terrain, et l'écran (attente, échec, état)


    def test_impression_sur_papier(self):
        """Retouches après les premiers tirages regardés (31/12) : la dernière colonne des tableaux était coupée, des barres de défilement étaient imprimées (l'une en travers du texte),
        les noms « tels qu'écrits » sortaient en capitales. Tout est dans le bloc d'impression et commence par « html.fl-printing » ; l'écran n'est pas changé.
        La feuille continue de dire que le module flore n'est pas terminé, en tête et au bas de chaque page."""
        page = open(saisie.PAGE, encoding="utf-8").read()
        a = page.index("@media print {\n  html.fl-printing, html.fl-printing body {")
        bloc = page[a:page.index("\n}\n", a)]
        for m in ("html.fl-printing #fl-print > .page { display:block; padding:0; margin:0; max-width:none; }", "html.fl-printing #fl-print > .page > :last-child { margin-bottom:0; }",   # plus de dernière feuille vide
                  "html.fl-printing #fl-print .rd-tab, html.fl-printing #fl-print .fl-tw { overflow:visible; }",                                          # plus de boîte à défilement : ni barre imprimée, ni colonne coupée
                  "html.fl-printing #fl-print .rd-tab > .rd-hd { padding:0; }",
                  "html.fl-printing #fl-print table { width:100%; min-width:0; table-layout:fixed; border-collapse:collapse; font-size:9.5pt; }",
                  "html.fl-printing #fl-print thead { display:table-header-group; break-after:avoid; }", "html.fl-printing #fl-print tbody tr:first-child { break-before:avoid; }",
                  "overflow-wrap:break-word; }", "html.fl-printing #fl-print thead th { width:var(--fl-w, auto); white-space:normal; letter-spacing:0;",
                  "html.fl-printing #fl-print tbody th { text-transform:none; letter-spacing:0; font-size:inherit; font-weight:700; overflow-wrap:anywhere; }",   # le nom tel qu'écrit, pas en capitales ; un nom d'un seul tenant se coupe
                  "html.fl-printing #fl-print .re-r { text-align:right; }", "html.fl-printing #fl-print .fl-so { display:none; }", "html.fl-printing #fl-print .fl-nb { white-space:nowrap; }",
                  "break-after:avoid; break-inside:avoid; }",                                                                                             # un titre ne se coupe pas et ne reste pas seul
                  "html.fl-printing #fl-print .banner, html.fl-printing #fl-print .re-empty { border-color:#000; border-radius:0; break-inside:avoid; }",
                  "html.fl-printing #fl-print tr, html.fl-printing #fl-print li { break-inside:avoid; }"):
            self.assertIn(m, bloc)
        self.assertNotIn("caption", bloc)                                              # la règle sans effet sur les légendes (cachées comme à l'écran) est retirée
        css = re.sub(r"/\*.*?\*/", "", bloc[bloc.index("{") + 1:], flags=re.S)
        regles = [r.split("{")[0].strip() for r in css.split("}") if "{" in r]
        self.assertGreaterEqual(len(regles), 35)
        for sel in regles:
            for un in sel.split(","):
                self.assertTrue(un.strip().startswith("html.fl-printing"), un)        # aucune règle de ce bloc ne vaut sans la classe posée le temps d'imprimer
        self.assertNotIn("@page", bloc)
        # ce qui n'est lu que par la feuille d'impression n'a aucune règle d'écran
        ecran = re.sub(r"@media print \{.*?\n\}\n", "", "".join(re.findall(r"<style\b[^>]*>(.*?)</style>", page, re.S)), flags=re.S)
        self.assertNotIn("--fl-w", ecran)
        self.assertIsNone(re.search(r"\.fl-so(?![\w-])", ecran))                   # « fl-nb » (code tenu sur une ligne) vaut aussi à l'écran depuis le lot G161
        # la vue : une largeur par colonne pour chacun des quatre tableaux (la colonne des boutons « Relire », cachée sur le papier, n'en a pas)
        vue = page[page.index("function renderFlo(fresh) {"):page.index("// fin de l'écran « Flore : où en est-on »")]
        self.assertIn('const th = (x, cls, w) => h("th", { scope: "col", class: cls || "", style: w ? "--fl-w:" + w + "%" : null }, x)', vue)
        self.assertEqual(vue.count("h(\"thead\""), 4)
        tetes = re.findall(r'h\("thead", \{\}, h\("tr", \{\}, (.*?\))\)\),\r?\n', vue)
        self.assertEqual(len(tetes), 4)
        for tete in tetes:
            cols = re.findall(r'th\("(?:[^"\\]|\\.)*"(?:, "([^"]*)")?(?:, (\d+))?\)', tete)
            larg = [int(w) for cls, w in cols if w]
            self.assertEqual(len(larg), len([1 for cls, w in cols if cls != "fl-so"]), tete)   # chaque colonne imprimée a sa largeur
            self.assertEqual(sum(larg), 100, tete)
        self.assertEqual(vue.count('"fl-so"'), 2)                                      # l'en-tête « Relire » et sa cellule
        # la copie imprimée : aussi pour « lecture en cours » et « n'a pas pu être lu » ; retouchée sans changer l'écran ; repère au bas des feuilles posé dans la règle de page de baPage
        fp = page[page.index("function flPage(on) {"):page.index("function renderFlo")]
        for m in ('const src = $("#view-flo .page.rd");', "src.cloneNode(true)", 'document.createTreeWalker(doc, NodeFilter.SHOW_TEXT)',
                  '.replace(/« /g, "«\\u00a0").replace(/ »/g, "\\u00a0»")', 'h("span", { class: "fl-nb" }, x)', "/\\d/.test(x) && x.length <= 14",
                  'const st = document.getElementById("ba-page")', 'if (st && !st.textContent.includes("@bottom-left"))',
                  'q("État de la flore au " + day + " · " + (S.property.length > 60 ? S.property.slice(0, 59) + "…" : S.property) + " · module flore non terminé")',
                  '@bottom-right { content:"page " counter(page) " sur " counter(pages);', "if (!on && doc) doc.remove();", '" · le module flore n\'est pas terminé"'):
            self.assertIn(m, fp)
        self.assertNotIn("\u2014", fp)
        self.assertNotIn("fl-us", page)

    def test_ecran_noms_tels_qu_ecrits(self):
        """Lot G161 (31/12), vu en vérifiant l'impression : à l'écran, la colonne « Nom tel qu'écrit » s'affichait en capitales (règle générale des en-têtes de tableau),
        si bien que « HOUX », « Houx » et « houx » ne se distinguaient plus ; un code d'unité se coupait à son trait d'union ; sur un écran d'ordinateur la dernière colonne demandait de défiler.
        Rien n'est changé aux comptes ni aux textes."""
        page = open(saisie.PAGE, encoding="utf-8").read()
        for m in ("#app-frame #view-flo table.fl-t tbody th { font-weight:700; color:var(--h-ink); text-transform:none; letter-spacing:0; }",
                  "#app-frame #view-flo .fl-nb { white-space:nowrap; }",
                  "@media (min-width: 1100px) {   /* écran d'ordinateur : les en-têtes passent à la ligne, le tableau tient dans sa carte sans défilement ; en dessous, rien ne change */",
                  "#app-frame #view-flo .rd-tab table.fl-t { min-width:0; }",
                  "#app-frame #view-flo table.fl-t thead th, #app-frame #view-flo table.fl-t thead th.re-r { white-space:normal; overflow-wrap:normal; vertical-align:bottom; }",
                  "#app-frame #view-flo table.fl-t tbody th { overflow-wrap:break-word; }",
                  'e.units.length ? e.units.flatMap((c, i) => [i ? ", " : null, c.length <= 14 ? h("span", { class: "fl-nb" }, c) : c]) : "sans unité"'):
            self.assertIn(m, page)
        self.assertEqual(page.count("@media (min-width: 1100px) {   /* écran d'ordinateur : les en-têtes passent à la ligne"), 1)
        vue = page[page.index("function renderFlo(fresh) {"):page.index("// fin de l'écran « Flore : où en est-on »")]
        self.assertIn('h("th", { scope: "row" }, x.name)', vue)                        # le nom est toujours écrit tel quel dans la page : seule sa mise en capitales à l'affichage est retirée
        for interdit in ("toUpperCase", "toLowerCase", "normalize("):
            self.assertNotIn(interdit, vue)

if __name__ == "__main__":
    unittest.main()
