"""Calendrier de gestion (30/12/2026) : toute la période du PSG, une ligne par unité, une colonne par année.
Les états viennent du registre des interventions ; « en retard » suit la règle des rappels, la même que le bilan annuel."""
import datetime
import os
import re
import tempfile
import types
import unittest

import saisie

HERE = os.path.dirname(os.path.abspath(__file__))
JOUR = datetime.date(2028, 6, 15)


def server(folder):
    return types.SimpleNamespace(session=types.SimpleNamespace(form=os.path.join(folder, "fiche_v1.xlsx")))


def ligne(t, unit, y, nat, ha="", rang=1):
    return {"key": "|".join([t, unit, str(y or ""), nat.lower(), str(rang)]), "t": t, "unit": unit, "y": y, "nat": nat, "ha": ha}


def sans_tarif(m):
    return {"total": 0, "g_m2": 0.0, "volume": {"status": "NON_EVALUABLE", "reason": "aucun tarif de cubage choisi"}}


class StatutTests(unittest.TestCase):
    def test_statut_d_une_ligne(self) -> None:
        st = saisie._prog_status
        self.assertEqual(st(2027, {}, 2028), (2027, "retard"))                                   # sans réponse, attendue avant l'année
        self.assertEqual(st(2028, {}, 2028), (2028, "annee"))
        self.assertEqual(st(2029, {"state": ""}, 2028), (2029, "plus_tard"))
        self.assertEqual(st(None, {}, 2028), (None, "sans_annee"))                               # pas d'année écrite : jamais en retard
        self.assertEqual(st(2020, {"state": "fait", "date": ""}, 2028), (2020, "fait"))           # fait et abandonné ne sont jamais en retard
        self.assertEqual(st(2020, {"state": "abandonne"}, 2028), (2020, "abandonne"))
        self.assertEqual(st(2025, {"state": "reporte", "to_year": "2027"}, 2028), (2027, "retard"))   # report échu : de nouveau en retard
        self.assertEqual(st(2025, {"state": "reporte", "to_year": "2028"}, 2028), (2028, "annee"))
        self.assertEqual(st(2025, {"state": "reporte", "to_year": "2030"}, 2028), (2030, "plus_tard"))
        self.assertEqual(st(2025, {"state": "reporte", "to_year": ""}, 2028), (2025, "retard"))        # report sans année : attendu à l'année du programme
        self.assertEqual(st(2020, {"state": "inconnu"}, 2028), (2020, "autre"))                   # état non reconnu : pas compté en retard, comme aux rappels
        for mauvais in ("²", "25", "0999", "bientôt"):                                            # année de report illisible : report sans année, jamais une erreur
            self.assertEqual(st(2025, {"state": "reporte", "to_year": mauvais}, 2028), (2025, "retard"), mauvais)

    def test_ligne_telle_que_notee(self) -> None:
        x = ligne("cuts", "1", 2028, "Éclaircie", "2,5")
        self.assertEqual(saisie._prog_line(x, {"state": "fait", "date": "2028-03-10", "ha": "2", "to_year": "2031", "note": "ETF"}),
                         {"t": "cuts", "unit": "1", "nat": "Éclaircie", "prog_year": 2028, "ha_planned": 2.5, "state": "fait", "date": "2028-03-10", "ha_done": 2.0, "to_year": "", "note": "ETF"})
        r = saisie._prog_line(x, {"state": "reporte", "to_year": "2030", "date": "2028-03-10", "ha": "2"})
        self.assertEqual((r["state"], r["to_year"], r["date"], r["ha_done"]), ("reporte", "2030", "", None))     # reporté : ni date ni surface réalisée
        r = saisie._prog_line(x, {"state": "prévu"})
        self.assertEqual((r["state"], r["date"], r["ha_done"]), ("", "", None))                                # rien de noté reste rien de noté


class CalendrierTests(unittest.TestCase):
    def setUp(self) -> None:
        self.a = ligne("cuts", "1", 2026, "Éclaircie", "2,5")           # faite l'année suivante
        self.b = ligne("works", "2", 2027, "Dégagement")                # reportée à 2028 : à faire cette année
        self.c = ligne("works", "1, 2", 2028, "Plantation", "1")        # prévue cette année, rien de noté
        self.d = ligne("cuts", "3", 2028, "Coupe rase", "3")            # prévue cette année, faite sans date
        self.e = ligne("works", "2", 2025, "Dépressage", "1")           # reportée à 2026 : report échu, en retard
        self.f = ligne("cuts", "9", 2030, "Balivage", "4")              # faite en avance, cette année
        self.g = ligne("works", "", None, "Élagage")                    # sans année
        self.h = ligne("cuts", "1", 2029, "Amélioration")               # abandonnée
        self.i = ligne("works", "3", 2024, "Clôture")                   # sans réponse : en retard
        self.j = ligne("cuts", "2", 2028, "Jardinage")                  # prévue cette année, reportée à 2031
        self.lines = [self.a, self.b, self.c, self.d, self.e, self.f, self.g, self.h, self.i, self.j]
        self.items = {self.a["key"]: {"state": "fait", "date": "2027-03-10", "ha": "2"}, self.b["key"]: {"state": "reporte", "to_year": "2028"},
                      self.d["key"]: {"state": "fait", "date": ""}, self.e["key"]: {"state": "reporte", "to_year": "2026"},
                      self.f["key"]: {"state": "fait", "date": "2028-02-02", "ha": ""}, self.h["key"]: {"state": "abandonne"},
                      self.j["key"]: {"state": "reporte", "to_year": "2031"}, "ligne|disparue": {"state": "fait", "date": "2028-01-01"}}

    def cal(self, **k):
        return saisie._calendrier(self.lines, self.items, k.get("period", [2024, 2033]), k.get("today", JOUR))

    def test_vide(self) -> None:
        c = saisie._calendrier([], {}, None, JOUR)
        self.assertEqual((c["today"], c["year"], c["period"], c["lines"]), ("2028-06-15", 2028, None, []))
        self.assertEqual(set(c["counts"].values()), {0})
        self.assertEqual(saisie._calendrier([], {}, [2030, 2020], JOUR)["period"], None)        # période illisible : ignorée
        self.assertEqual(saisie._calendrier([], {}, [2020, 2090], JOUR)["period"], None)
        self.assertEqual(saisie._calendrier([], {}, [2024, 2033], JOUR)["period"], [2024, 2033])

    def test_etats_et_statuts(self) -> None:
        c = self.cal()
        L = {r["nat"]: r for r in c["lines"]}
        self.assertEqual(len(c["lines"]), 10)                                                    # une entrée par ligne du programme, rien pour l'état orphelin
        got = {n: (r["state"], r["status"], r["due"], r["done_year"]) for n, r in L.items()}
        self.assertEqual(got, {"Éclaircie": ("fait", "fait", 2026, 2027), "Dégagement": ("reporte", "annee", 2028, None), "Plantation": ("", "annee", 2028, None),
                               "Coupe rase": ("fait", "fait", 2028, None), "Dépressage": ("reporte", "retard", 2026, None), "Balivage": ("fait", "fait", 2030, 2028),
                               "Élagage": ("", "sans_annee", None, None), "Amélioration": ("abandonne", "abandonne", 2029, None), "Clôture": ("", "retard", 2024, None),
                               "Jardinage": ("reporte", "plus_tard", 2031, None)})
        self.assertEqual((L["Éclaircie"]["date"], L["Éclaircie"]["ha_done"], L["Éclaircie"]["ha_planned"], L["Éclaircie"]["key"]), ("2027-03-10", 2.0, 2.5, self.a["key"]))
        self.assertEqual((L["Balivage"]["ha_done"], L["Balivage"]["ha_planned"]), (None, 4.0))   # surface prévue jamais mise à la place de la surface réalisée
        self.assertEqual((L["Dégagement"]["to_year"], L["Dégagement"]["date"], L["Plantation"]["unit"]), ("2028", "", "1, 2"))   # une ligne reportée n'est ni faite ni datée
        self.assertEqual([r["prog_year"] for r in c["lines"]], [None, 2024, 2025, 2026, 2027, 2028, 2028, 2028, 2029, 2030])   # rangées par année de programme

    def test_compteurs_de_l_annee(self) -> None:
        c = self.cal()["counts"]
        self.assertEqual(c, {"planned": 3, "moved_in": 1, "fait": 1, "reporte": 1, "abandonne": 0, "attente": 1, "todo": 2, "late": 2, "done_in_year": 1, "total": 10, "fait_total": 3})
        self.assertEqual(c["planned"], c["fait"] + c["reporte"] + c["abandonne"] + c["attente"])          # simple comptage : rien ne se perd
        # « en retard » : la page en fait deux comptages à partir des lignes (sans réponse ; notées « reporté »)
        retard = [r for r in self.cal()["lines"] if r["status"] == "retard"]
        self.assertEqual(sorted((r["nat"], r["state"], r["to_year"]) for r in retard), [("Clôture", "", ""), ("Dépressage", "reporte", "2026")])
        self.assertEqual(len(retard), c["late"])
        avant = self.cal(today=datetime.date(2023, 1, 1))["counts"]
        self.assertEqual((avant["late"], avant["todo"], avant["planned"]), (0, 0, 0))                     # avant le début du PSG : rien en retard

    def test_meme_regle_que_le_bilan_annuel_et_les_rappels(self) -> None:
        now = datetime.date.today().year
        prog = [{"year": str(now - 1), "unit": "1", "cut": "Coupe A", "cut_ha": "2"}, {"year": str(now - 2), "unit": "3", "work": "Plantation"},
                {"year": str(now - 3), "unit": "2", "work": "Dégagement"}, {"year": str(now - 3), "unit": "4", "work": "Clôture"},
                {"year": str(now - 2), "unit": "5", "cut": "Balivage"}, {"year": str(now), "unit": "6", "cut": "Éclaircie"}, {"year": "", "unit": "7", "work": "Élagage"}]
        lines = [ligne("cuts" if "cut" in r else "works", r["unit"], int(r["year"]) if r["year"] else None, r.get("cut") or r.get("work")) for r in prog]
        items = {lines[1]["key"]: {"state": "fait", "date": f"{now - 2}-05-01"}, lines[2]["key"]: {"state": "reporte", "to_year": str(now - 1)},
                 lines[3]["key"]: {"state": "reporte", "to_year": str(now + 1)}, lines[4]["key"]: {"state": "abandonne"}}
        cal, rappels = saisie._calendrier(lines, items), saisie._phase_prog(prog, items)
        annuel = saisie._bilan_annuel(now, lines, items, {}, sans_tarif)
        en_retard = sorted((r["nat"], r["due"]) for r in cal["lines"] if r["status"] == "retard")
        self.assertEqual(en_retard, sorted((r["nat"], r["due"]) for r in annuel["late"]["lines"]))       # mêmes lignes en retard que le bilan annuel de l'année en cours
        self.assertEqual((cal["counts"]["late"], cal["counts"]["todo"]), (rappels["late"], rappels["this_year"]))   # mêmes nombres que les rappels de l'accueil
        self.assertEqual(cal["counts"]["planned"], annuel["planned"]["counts"]["n"])
        self.assertEqual((cal["counts"]["fait"], cal["counts"]["reporte"], cal["counts"]["abandonne"], cal["counts"]["attente"]),
                         tuple(annuel["planned"]["counts"][k] for k in ("fait", "reporte", "abandonne", "attente")))
        self.assertEqual(cal["counts"]["moved_in"], len(annuel["planned"]["moved_in"]))
        self.assertEqual(cal["counts"]["done_in_year"], annuel["done"]["n"])                              # « fait en » : même rangement à la date « fait le »

    def test_route_lecture_seule_et_refus(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            c = saisie.calendrier_calc(sv, {"period": [2024, 2033], "lines": self.lines, "items": self.items})
            self.assertEqual((c["period"], len(c["lines"]), c["year"]), ([2024, 2033], 10, datetime.date.today().year))
            self.assertEqual(saisie.calendrier_calc(sv, {})["lines"], [])
            self.assertEqual(saisie.calendrier_calc(sv, {"lines": [self.a], "items": {self.a["key"]: "fait"}})["lines"][0]["state"], "")   # état illisible : rien de noté
            for bad in ("x", [], {"lines": "x"}, {"lines": ["x"]}, {"items": []}, {"lines": [{}] * 5001}):
                with self.assertRaises(saisie.InputError):
                    saisie.calendrier_calc(sv, bad)
            # année de report illisible (chiffre en exposant) : pas d'erreur interne, la ligne est attendue à son année de programme
            c = saisie.calendrier_calc(sv, {"lines": [self.i], "items": {self.i["key"]: {"state": "reporte", "to_year": "²"}}})
            self.assertEqual([(r["state"], r["to_year"], r["due"], r["status"]) for r in c["lines"]], [("reporte", "", 2024, "retard")])
            # ligne sans année au programme, reportée : attendue à son année de report, année de programme vide
            c = saisie.calendrier_calc(sv, {"lines": [self.g], "items": {self.g["key"]: {"state": "reporte", "to_year": "2025"}}})
            self.assertEqual([(r["prog_year"], r["due"], r["status"]) for r in c["lines"]], [(None, 2025, "retard")])
            self.assertEqual(sorted(os.listdir(tmp)), [])                                                 # le calendrier n'écrit rien

    def test_route_declaree(self) -> None:
        with open(os.path.join(HERE, "saisie.py"), encoding="utf-8") as fh:
            src = fh.read()
        self.assertIn('"/api/calendrier": lambda b: calendrier_calc(self.server, b),', src)
        self.assertIn("due, status = _prog_status(r[\"prog_year\"], v, ref)", src)                        # le bilan annuel passe par le même statut


def _lum(c):
    v = [int(c[i:i + 2], 16) / 255 for i in (1, 3, 5)]
    r, g, b = (x / 12.92 if x <= 0.03928 else ((x + 0.055) / 1.055) ** 2.4 for x in v)
    return 0.2126 * r + 0.7152 * g + 0.0722 * b


def _contraste(a, b):
    la, lb = sorted((_lum(a), _lum(b)), reverse=True)
    return (la + 0.05) / (lb + 0.05)


class PageTests(unittest.TestCase):
    def setUp(self) -> None:
        with open(os.path.join(HERE, "saisie.html"), encoding="utf-8") as fh:
            self.page = fh.read()

    def test_page(self) -> None:
        page = self.page
        for m in ('["interv", "Interventions", PH_I.check], ["cal", "Calendrier", CG_IC]', "const viewCal", 'svTab === "cal" ? viewCal()', 'api("/api/calendrier", pay)',
                  'card("cal", CG_IC, "", "Calendrier de gestion"', "Calendrier de gestion · ", '"Imprimer"', "cgPage(true); window.print();", '"Voir le calendrier"',
                  '"Cette année · " + N', '"En retard"', '"À faire cette année"', '"Déjà répondu pour " + N', "Toute la période, unité par unité", "Fait une autre année que celle du programme",
                  "Sans année ou hors de la période ", '"aria-label": "Légende des états"', '"aria-label": "Ouvrir le bilan annuel de " + y', "goTab(\"annuel\", () => { baY = y; })",
                  "const pageLate = new Set(late.map((x) => x.key));", 'const own = pageLate.has(r.key), d = r.status === "retard" && !own ? r.due : y;',
                  'if (own) PH_OPEN.suivi.add("late"); if (inP(d)) svYear = d; else PH_OPEN.suivi.add("off"); });',
                  '"En retard, sans réponse"', '"En retard, avec un report noté : nouvelle année passée ou non choisie"', '", ni fait ni abandonné"', '" sans réponse, " + cLateRep',
                  "L'onglet Interventions, comme la Vue d'ensemble, ne range sous « En retard » que les lignes sans réponse",
                  '(r.prog_year ? "reporté de " + r.prog_year : "reporté, année du programme non écrite")', '(offOut > 1 ? "absentes" : "absente") + " de la grille"',
                  '" placée dans la grille à son année de report"', '" que vous avez déclarées faites"', "Autre comptage, d'après la date « fait le » : ", "quelle que soit l'année prévue au programme.",
                  'inP(N) ? h("li", {}, h("span", { class: "cg-now" }, "cette année"), "colonne de " + N) : null', '" est avant le début du PSG ("', '" est après la fin du PSG ("',
                  "function svIntoX(c, el, lead) {", 'sxOf(".cg-tw")', "if (sxG != null) gw.scrollLeft = sxG;", 'svIntoX(gw, gw.querySelector("thead th.now")',
                  'h("th", { scope: "col", class: "cg-u" }, "Unité")', 'h("th", { scope: "row", class: "cg-u" }', 'h("caption", { class: "cg-sr" }', '"aria-current": y === N ? "date" : null',
                  '"aria-pressed": String(cgK === k)', 'h("label", {}, "Unité", h("select"', '"toutes les unités"', 'kBtn("", "Tout"), kBtn("cuts", "Coupes"), kBtn("works", "Travaux")',
                  "D'où viennent ces états : ", "la même règle que les rappels de l'accueil et que le bilan annuel", "les compteurs la comptent une seule fois",
                  "L'application ne connaît que les lignes du programme : une intervention qui n'y figure pas ne peut pas être notée",
                  "Le programme du PSG ne contient encore ni coupe ni travaux : le calendrier est vide.", "Les cinq compteurs ci-dessus portent sur toute la forêt",
                  ".cg-doc {", ".cg-tab {", ".cg-tab .cg-u { position:sticky; left:0;", ".cg-tw { overflow-x:auto;", "#view-suivi .cg-doc button.cg-it {", "#view-suivi .cg-tools .cg-kinds button {",
                  "@media (max-width:760px) { .cg-tw, .cg-wide { display:none; } .cg-list { display:block; }",
                  "html.cg-printing body > *:not(#view-suivi) { display:none !important; }", "html.cg-printing #view-suivi .gp-nav", "html.cg-printing #view-suivi .cg-tools",
                  "html.cg-printing .cg-doc, html.cg-printing .cg-doc * { color:#000 !important; background:none !important;",
                  '"@page { size:A4 landscape; margin:10mm; }"', 'document.documentElement.classList.toggle("cg-printing", on);',
                  'if (b && !b.hidden && b.querySelector(".cg-doc")) cgPage(true);', 'window.addEventListener("afterprint", () => cgPage(false));',
                  "@page { size:A4 portrait; margin:14mm 12mm; }"):                                       # le bilan annuel garde son portrait
            self.assertIn(m, page)
        for parti in ('"une ligne sans année"', '" du programme, absentes de la grille"', 'if (r.status === "retard") PH_OPEN.suivi.add("late")', "toutes années de programme confondues",
                      '"attendu avant " + N + ", sans réponse"'):
            self.assertNotIn(parti, page)
        css = "".join(re.findall(r"<style\b[^>]*>(.*?)</style>", page, re.S))
        self.assertNotIn("@page", css)                                                                    # aucune règle de page dans la feuille fixe : les autres écrans s'impriment comme avant
        self.assertEqual(page.count("size:A4 landscape"), 1)                                              # le paysage n'existe que dans la feuille posée le temps de l'impression
        a, b = page.index("  const viewCal = () => {"), page.index("  // ---------- Carte de la gestion (lot G140)")
        vue = page[a:b]
        for interdit in ("\u2014", "vivant", "mort", "http://", "https://", "api(\"/api/suivi\"", "svSave(", "gsSave("):   # ni tiret long, ni ressource extérieure, ni écriture : on ne note rien ici
            self.assertNotIn(interdit, vue)
        for etat in ("fait", "retard", "annee", "plus_tard", "reporte", "abandonne"):                     # chaque état a un signe et un mot, pas seulement une couleur
            self.assertRegex(vue, r"const W = \{[^}]*\b" + etat + r': "[^"]+"')
            self.assertRegex(vue, r"const MK = \{[^}]*\b" + etat + r': "[^"]+"')
            self.assertIn('leg("' + etat + '", "', vue)

    def test_impression_sur_papier(self) -> None:
        """Retouches après les premiers tirages regardés (31/12) : sur 21 années en A4 paysage, le texte des cases sortait haché toutes les 3 à 5 lettres.
        Sur le papier la grille devient une vue d'ensemble (un signe par intervention, puis C ou T) et le texte entier suit, année par année.
        Tout est dans le bloc d'impression et commence par « html.cg-printing » ; ce qui n'est écrit que pour le papier est caché à l'écran."""
        page = self.page
        a = page.index("@media print {   /* le format paysage est ajouté par la page seulement pendant l'impression du calendrier")
        bloc = page[a:page.index("\n}\n", a)]
        for m in ("html.cg-printing .cg-tab { table-layout:fixed; width:100%;", "html.cg-printing .cg-tab .cg-u { width:42mm; }",                    # la colonne des unités a sa largeur, les années se partagent le reste
                  "html.cg-printing .cg-tab .cg-tx { display:none; }", "html.cg-printing .cg-k { font-weight:800; }",                                # dans la grille : le signe et la lettre, pas le texte
                  "html.cg-printing .cg-tab thead { display:table-header-group; break-after:avoid; }", "html.cg-printing .cg-tab tr { break-inside:avoid; }",
                  "html.cg-printing .cg-tab tbody tr:first-child { break-before:avoid; }",                                                          # l'en-tête des années ne reste pas seul en bas de page
                  "overflow-wrap:break-word; }",                                                                                                  # plus de mot coupé lettre par lettre
                  "html.cg-printing .cg-list { display:grid !important; grid-template-columns:repeat(3, 1fr);",                                    # le détail : trois années par rangée
                  "html.cg-printing .cg-y { border:0; border-top:1px solid #000; border-radius:0; padding:2pt 0; margin:0 0 4pt; break-inside:avoid; }",
                  "html.cg-printing .cg-list .cg-mk { border:0;",                                                                                 # pas de cadre autour du signe dans le détail (il restait dessiné seul en bas de feuille)
                  "html.cg-printing .cg-doc .cg-so { display:none !important; }", "html.cg-printing span.cg-po { display:inline !important; }",
                  "html.cg-printing h4.cg-po, html.cg-printing p.cg-po { display:block !important; }", "html.cg-printing ul.cg-po { display:flex !important; }",
                  "html.cg-printing .cg-leg { font-size:8pt; gap:3pt 10pt; margin:0 0 6pt; break-inside:avoid; }",                                   # la légende ne se coupe pas
                  "html.cg-printing .gp-row > div b { white-space:normal; overflow:visible; text-overflow:clip; }",                                # une nature longue n'est plus tronquée par « … »
                  "html.cg-printing .cg-sub { padding:4pt 0 1pt; font-size:8pt; break-after:avoid; }", "html.cg-printing .cg-fy { margin:6pt 0 1pt; break-after:avoid; }",   # un titre ne reste pas seul
                  "html.cg-printing #view-suivi .cg-doc .cg-s { border-color:#000 !important; }", "html.cg-printing .cg-doc .ac-pill { display:inline-flex !important;",
                  "html.cg-printing .ba-card:has(> .ba-empty):not(:has(.cg-tab)), html.cg-printing .gp-panel:has(> .gp-none) { break-inside:avoid; }",
                  "html.cg-printing .ba-foot { font-size:8pt; margin-top:6pt; break-before:avoid; }"):
            self.assertIn(m, bloc)
        self.assertNotIn("overflow-wrap:anywhere", bloc)
        self.assertNotIn("column-count", bloc)                                                            # pas de colonnes de journal : une année ne se lit pas à cheval sur deux colonnes
        css = re.sub(r"/\*.*?\*/", "", bloc[bloc.index("{") + 1:], flags=re.S)
        regles = [r.split("{")[0].strip() for r in css.split("}") if "{" in r]
        self.assertGreater(len(regles), 60)
        for sel in regles:
            for un in sel.split(","):
                self.assertTrue(un.strip().startswith("html.cg-printing"), un)                            # aucune règle de ce bloc ne vaut sans la classe posée le temps d'imprimer
        self.assertNotIn("@page", bloc)
        # ce qui n'est écrit que pour le papier est caché à l'écran, par une règle d'écran placée avant le bloc d'impression ; « cg-so » n'a aucune règle d'écran
        ecran = re.sub(r"@media print \{.*?\n\}\n", "", "".join(re.findall(r"<style\b[^>]*>(.*?)</style>", page, re.S)), flags=re.S)
        self.assertEqual(ecran.count(".cg-po { display:none !important; }"), 1)
        for cl in ("cg-so", "cg-k", "cg-kl", "cg-lh", "cg-fy"):
            self.assertIsNone(re.search(r"\." + cl + r"(?![\w-])", ecran), cl)
        a, b = page.index("  const viewCal = () => {"), page.index("  // ---------- Carte de la gestion (lot G140)")
        vue = page[a:b]
        for m in ('withUnit ? null : h("span", { class: "cg-po cg-k", "aria-hidden": "true" }, e.r.t === "cuts" ? "C" : "T")',                # la lettre : dans la grille seulement, pas dans la liste par année
                  'const legOf = (paper) => h("ul", { class: "cg-leg " + (paper ? "cg-po" : "cg-so"), "aria-label": "Légende des états" },',
                  'paper ? [h("li", {}, h("span", { class: "cg-kl" }, "C"), "coupe"), h("li", {}, h("span", { class: "cg-kl" }, "T"), "travaux")] : null);',
                  "const legend = legOf(false), legendP = legOf(true);",
                  # le texte de l'écran reste un seul morceau, tel quel : coupé en deux il se décalait d'une fraction de pixel
                  'h("p", { class: "ba-sum cg-wide cg-so" }, "Chaque case montre les coupes et les travaux prévus pour l\'unité cette année-là. Cliquez sur une intervention pour l\'ouvrir dans l\'onglet Interventions : c\'est là que vous notez fait, reporté ou abandonné."),',
                  "Le détail est écrit après la grille, année par année.", "legendP,", 'nowOf("cg-po"), multiOf("cg-po"),', 'list, legend, nowOf("cg-so"), multiOf("cg-so"),',
                  'ents.length ? h("h4", { class: "cg-po cg-lh" }, "Le détail, année par année"', 'h("div", { class: "cg-list" + (ents.length ? "" : " cg-so") }',
                  'const fVal = [cgU !== "*" ? "unité " + un(cgU) : "", cgK === "cuts" ? "coupes" : cgK === "works" ? "travaux" : ""].filter(Boolean).join(", ");',
                  'h("span", { class: "cg-po" }, " (" + fVal + ")")', 'h("span", { class: "cg-po" }, " Tirage avec un filtre : " + fVal + ".")', 'h("p", { class: "ba-sum cg-fy" }, h("b", {}, "Fait en " + y)'):
            self.assertIn(m, vue)
        self.assertEqual(vue.count("legOf("), 2)                                                          # deux légendes, pas plus : celle de l'écran et celle du papier
        # repère au bas des feuilles : forêt, filtre du tirage, « page N sur M », dans la feuille posée le temps d'imprimer
        corps = page[page.index("function cgPage(on) {"):]
        corps = corps[:corps.index("\n}") + 2]
        for m in ('"@page { size:A4 landscape; margin:10mm; }"', 'st.textContent.replace(/ }$/, " margin-bottom:13mm; @bottom-left { content:"', '@bottom-right { content:"page " counter(page) " sur " counter(pages);',
                  'q("Calendrier de gestion · " + (S.property.length > 70 ? S.property.slice(0, 69) + "…" : S.property) + (fv ? " · filtre : " + fv : ""))', "if (!on && st) st.remove();",
                  'const q = (t) => \'"\' + t.replace(/[\\\\"]/g, "\\\\$&").replace(/\\s+/g, " ") + \'"\''):
            self.assertIn(m, corps)
        self.assertNotIn("\u2014", corps)

    def test_contraste_des_etats(self) -> None:
        css = self.page[self.page.index("/* une couleur par état"):self.page.index(".cg-leg {")]
        paires = re.findall(r"background:(#[0-9a-f]{6}); color:(#[0-9a-f]{6});", css)
        self.assertEqual(len(paires), 6)
        for fond, texte in paires:
            self.assertGreaterEqual(_contraste(fond, texte), 7, (fond, texte))
            self.assertGreaterEqual(_contraste("#ffffff", texte), 7)                                      # le signe est écrit sur fond blanc
        self.assertGreaterEqual(_contraste("#f3dfae", "#33423a"), 4.5)                                    # « cette année » dans l'en-tête de colonne
        self.assertGreaterEqual(_contraste("#fff8e6", "#6b3f00"), 4.5)


if __name__ == "__main__":
    unittest.main()
