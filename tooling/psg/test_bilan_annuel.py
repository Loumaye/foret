"""Bilan annuel de la forêt (30/12/2026) : une page par année civile, d'après les registres, sans rien inventer."""
import datetime
import os
import re
import tempfile
import types
import unittest

import saisie

HERE = os.path.dirname(os.path.abspath(__file__))
JOUR = datetime.date(2028, 12, 31)


def server(folder):
    return types.SimpleNamespace(session=types.SimpleNamespace(form=os.path.join(folder, "fiche_v1.xlsx")))


def ligne(t, unit, y, nat, ha="", rang=1):
    return {"key": "|".join([t, unit, str(y or ""), nat.lower(), str(rang)]), "t": t, "unit": unit, "y": y, "nat": nat, "ha": ha}


def calc_sans_tarif(m):
    """Comme martelage_calc sans tarif choisi : tiges vertes et sèches à part, volume non évaluable."""
    vert = sum(r["n"] for r in m.get("rows", []) if not r.get("dead"))
    sec = sum(r["n"] for r in m.get("rows", []) if r.get("dead"))
    out = {"total": vert, "g_m2": 0.1 * vert, "volume": {"status": "NON_EVALUABLE", "reason": "aucun tarif de cubage choisi (écran Tarifs de cubage)"}}
    if sec:
        out["dead"] = {"total": sec, "g_m2": 0.1 * sec, "volume": {"status": "NON_EVALUABLE", "reason": "aucun tarif validé pour le bois sec"}}
    return out


def bilan(year, lines=(), items=None, today=JOUR, **g):
    inv, period = g.pop("inventory", None), g.pop("period", None)
    return saisie._bilan_annuel(year, list(lines), items or {}, g, calc_sans_tarif, inv, period, today)


class BilanAnnuelTests(unittest.TestCase):
    def test_registres_vides(self) -> None:
        b = bilan(2028)
        self.assertEqual((b["year"], b["today"], b["years"], b["period"]), (2028, "2028-12-31", [2028], None))
        self.assertEqual((b["planned"]["lines"], b["planned"]["moved_in"], b["extra"]["lines"], b["late"]["lines"]), ([], [], [], []))
        self.assertEqual((b["sales"]["total"]["status"], b["expenses"]["total"]["status"], b["expenses"]["quotes"]["total"]["status"], b["balance"]), ("EMPTY", "EMPTY", "EMPTY", {"status": "EMPTY"}))
        self.assertNotIn("amount", b["sales"]["total"])                         # rien de saisi : pas de 0 € affiché comme un résultat
        self.assertEqual((b["marks"]["n"], b["marks"]["green"], b["marks"]["dry"], b["marks"]["volume"], b["inventory"]["units"]), (0, 0, 0, None, []))
        self.assertEqual((b["journal"]["n"], b["journal"]["lines"], b["undated"]["sales"]), (0, [], 0))
        self.assertEqual(bilan(2027, period=[2026, 2029])["years"], [2026, 2027, 2028, 2029])   # années du PSG, plus l'année en cours
        self.assertEqual(bilan(2027, period=[2029, 2026])["period"], None)                      # période illisible : ignorée
        self.assertEqual(bilan(2031, sales=[{"date": "2019-03-01", "amount": "5"}])["years"], [2019, 2028, 2031])   # années présentes dans les registres

    def test_prevu_fait_reporte_abandonne(self) -> None:
        a, b_, c, d, e, f = (ligne("cuts", "1", 2028, "Éclaircie", "2,5"), ligne("works", "2", 2028, "Dégagement"), ligne("works", "3", 2028, "Plantation", "1"),
                             ligne("cuts", "4", 2028, "Coupe rase", "3"), ligne("works", "2", 2027, "Dépressage", "1"), ligne("cuts", "5", 2030, "Balivage", "4"))
        items = {a["key"]: {"state": "fait", "date": "2028-03-10", "ha": "2", "note": "ETF Martin"}, b_["key"]: {"state": "reporte", "to_year": "2029"},
                 c["key"]: {"state": "abandonne"}, e["key"]: {"state": "reporte", "to_year": "2028"}, f["key"]: {"state": "fait", "date": "2028-11-02", "ha": ""}}
        b = bilan(2028, [a, b_, c, d, e, f], items)
        P = {r["nat"]: r for r in b["planned"]["lines"]}
        self.assertEqual(sorted(P), ["Coupe rase", "Dégagement", "Plantation", "Éclaircie"])
        self.assertEqual((P["Éclaircie"]["state"], P["Éclaircie"]["date"], P["Éclaircie"]["ha_done"], P["Éclaircie"]["ha_planned"], P["Éclaircie"]["note"]), ("fait", "2028-03-10", 2.0, 2.5, "ETF Martin"))
        self.assertEqual((P["Dégagement"]["state"], P["Dégagement"]["to_year"], P["Dégagement"]["date"]), ("reporte", "2029", ""))   # reporté : ni fait ni daté
        self.assertEqual((P["Plantation"]["state"], P["Coupe rase"]["state"], P["Coupe rase"]["date"]), ("abandonne", "", ""))        # rien de noté reste rien de noté
        self.assertEqual(b["planned"]["counts"], dict(b["planned"]["counts"], n=4, fait=1, reporte=1, abandonne=1, attente=1, cuts=2, works=2))
        self.assertEqual([(r["nat"], r["prog_year"], r["state"]) for r in b["planned"]["moved_in"]], [("Dépressage", 2027, "reporte")])   # reportée vers 2028 : toujours « reporté »
        self.assertEqual([(r["nat"], r["prog_year"], r["date"], r["ha"], r["ha_planned"]) for r in b["extra"]["lines"]], [("Balivage", 2030, "2028-11-02", None, 4.0)])   # fait en 2028, prévu en 2030 ; surface prévue jamais mise à la place de la surface réalisée
        self.assertEqual((b["done"]["n"], b["done"]["ha_missing"]), (2, 1))
        # la même ligne faite n'apparaît pas l'année de son programme si elle a été faite une autre année
        self.assertEqual([r["state"] for r in bilan(2030, [f], items)["planned"]["lines"]], ["fait"])
        self.assertEqual(bilan(2030, [f], items)["extra"]["lines"], [])

    def test_retard_meme_regle_que_les_rappels(self) -> None:
        now = datetime.date.today().year
        prog = [{"year": str(now - 1), "unit": "1", "cut": "Coupe A", "cut_ha": "2"}, {"year": str(now - 2), "unit": "3", "work": "Plantation"},
                {"year": str(now - 3), "unit": "2", "work": "Dégagement"}, {"year": str(now - 3), "unit": "4", "work": "Clôture"},
                {"year": str(now - 2), "unit": "5", "cut": "Balivage"}, {"year": str(now), "unit": "6", "cut": "Éclaircie"}, {"year": "", "unit": "7", "work": "Élagage"}]
        lines = [ligne("cuts" if "cut" in r else "works", r["unit"], int(r["year"]) if r["year"] else None, r.get("cut") or r.get("work")) for r in prog]
        items = {lines[1]["key"]: {"state": "fait", "date": f"{now - 2}-05-01"}, lines[2]["key"]: {"state": "reporte", "to_year": str(now - 1)},
                 lines[3]["key"]: {"state": "reporte", "to_year": str(now + 1)}, lines[4]["key"]: {"state": "abandonne"}}
        rappels = saisie._phase_prog(prog, items)
        b = saisie._bilan_annuel(now, lines, items, {}, calc_sans_tarif)
        self.assertEqual((rappels["late"], b["late"]["ref_year"]), (2, now))
        self.assertEqual(sorted((r["nat"], r["due"]) for r in b["late"]["lines"]), [("Coupe A", now - 1), ("Dégagement", now - 1)])   # un report échu redevient en retard, comme aux rappels
        self.assertEqual(sorted(r["nat"] for r in b["late"]["lines"]), sorted(x["nat"] for x in rappels["late_list"]))
        self.assertEqual(saisie._prog_due(2027, {"state": "reporte", "to_year": "2029"}), (2029, ""))
        self.assertEqual(saisie._prog_due(2027, {"state": "reporte", "to_year": ""}), (2027, ""))
        self.assertEqual(saisie._prog_due(2027, {"state": "abandonne"}), (2027, "abandonne"))
        # année de report qui ne s'écrit pas comme une année (chiffre en exposant, deux chiffres, texte) : report sans année, jamais une erreur
        for mauvais in ("²", "²⁰²⁹", "25", "0999", "20290", "bientôt", None, 0):
            self.assertEqual(saisie._prog_due(2027, {"state": "reporte", "to_year": mauvais}), (2027, ""), mauvais)
        self.assertEqual(saisie._prog_due(2027, {"state": "reporte", "to_year": 2029}), (2029, ""))
        self.assertEqual(saisie._phase_prog([{"year": str(now - 1), "unit": "1", "cut": "Coupe A"}], {"cuts|1|" + str(now - 1) + "|coupe a|1": {"state": "reporte", "to_year": "²"}})["late"], 1)
        # année passée : ce qui était attendu avant elle ; année à venir : le retard d'aujourd'hui, pas ce qui n'est pas encore échu
        self.assertEqual([r["nat"] for r in saisie._bilan_annuel(now - 1, lines, items, {}, calc_sans_tarif)["late"]["lines"]], [])
        futur = saisie._bilan_annuel(now + 3, lines, items, {}, calc_sans_tarif)["late"]
        self.assertEqual((futur["ref_year"], len(futur["lines"])), (now, 2))

    def test_retard_sans_reponse_ou_reporte(self) -> None:
        """Les lignes en retard gardent leur état noté : la page en fait deux comptages (sans réponse ; notées « reporté »)."""
        a, b_, c, d, e = (ligne("cuts", "1", 2026, "Sans réponse"), ligne("works", "2", 2025, "Report échu"), ligne("works", "3", 2026, "Report sans année"),
                          ligne("works", "4", None, "Sans année reportée"), ligne("cuts", "5", 2026, "Report à venir"))
        items = {b_["key"]: {"state": "reporte", "to_year": "2027"}, c["key"]: {"state": "reporte", "to_year": ""},
                 d["key"]: {"state": "reporte", "to_year": "2026"}, e["key"]: {"state": "reporte", "to_year": "2030"}}
        late = bilan(2028, [a, b_, c, d, e], items)["late"]["lines"]
        self.assertEqual(sorted((r["nat"], r["state"], r["to_year"], r["prog_year"], r["due"]) for r in late),
                         [("Report sans année", "reporte", "", 2026, 2026), ("Report échu", "reporte", "2027", 2025, 2027),
                          ("Sans année reportée", "reporte", "2026", None, 2026), ("Sans réponse", "", "", 2026, 2026)])
        self.assertEqual((sum(1 for r in late if r["state"] != "reporte"), sum(1 for r in late if r["state"] == "reporte")), (1, 3))

    def test_route_report_illisible_sans_erreur(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            k = "cuts|1|2024|éclaircie|1"
            b = saisie.bilan_annuel_calc(server(tmp), {"year": datetime.date.today().year, "lines": [{"key": k, "t": "cuts", "unit": "1", "y": 2024, "nat": "Éclaircie"}],
                                                       "items": {k: {"state": "reporte", "to_year": "²"}}})
            self.assertEqual([(r["due"], r["state"], r["to_year"]) for r in b["late"]["lines"]], [(2024, "reporte", "")])   # report sans année lisible : attendu à l'année du programme

    def test_ventes_depenses_et_montants_absents(self) -> None:
        sales = [{"date": "2028-02-01", "amount": "9 350", "volume": "85,5", "vol_unit": "m³", "unit": "1", "buyer": "Scierie", "mode": "sur pied", "lot": "Lot A"},
                 {"date": "2028-09-01", "amount": "600,50", "volume": "30", "vol_unit": "stère", "unit": "1", "buyer": "Voisin"}, {"date": "2027-05-01", "amount": "100"}, {"date": "", "amount": "7"}]
        exps = [{"date": "2028-03-01", "amount": "1200", "status": "facture", "kind": "travaux", "unit": "3", "what": "Plantation", "company": "ETF"},
                {"date": "2028-04-01", "amount": "50", "status": "payé", "kind": "frais de gestion"}, {"date": "2028-05-01", "amount": "900", "status": "devis", "what": "Clôture"},
                {"date": "2027-06-01", "amount": "300", "status": "devis"}, {"date": "", "amount": "", "status": "devis"}, {"date": "2029-01-01", "amount": "10", "status": "devis"}]
        b = bilan(2028, sales=sales, expenses=exps)
        self.assertEqual([(r["date"], r["amount"], r["volume"], r["vol_unit"], r["buyer"]) for r in b["sales"]["lines"]],
                         [("2028-02-01", 9350.0, 85.5, "m³", "Scierie"), ("2028-09-01", 600.5, 30.0, "stère", "Voisin")])
        self.assertEqual(b["sales"]["total"], {"status": "COMPUTED", "n": 2, "no_amount": 0, "amount": 9950.5})
        self.assertEqual(b["sales"]["volumes"], {"m³": 85.5, "stère": 30.0})                                   # unités telles que saisies, aucune conversion
        self.assertEqual(b["expenses"]["total"], {"status": "COMPUTED", "n": 2, "no_amount": 0, "amount": 1250.0})   # un devis n'est pas une dépense réelle
        self.assertEqual([r["what"] for r in b["expenses"]["lines"]], ["Plantation", ""])
        q = b["expenses"]["quotes"]
        self.assertEqual(([r["what"] for r in q["lines"]], q["total"]), (["Clôture"], {"status": "COMPUTED", "n": 1, "no_amount": 0, "amount": 900.0}))
        self.assertEqual(([r["date"] for r in q["older"]], q["older_total"]), (["", "2027-06-01"], {"status": "PARTIAL", "n": 2, "no_amount": 1, "amount": 300.0}))   # devis plus anciens ou sans date, toujours en attente
        self.assertEqual(b["balance"], {"status": "COMPUTED", "amount": 9950.5 - 1250})
        # sans date : le devis sans date est déjà listé avec les devis plus anciens, il n'est donc pas compté « dans aucun bilan »
        self.assertEqual((b["undated"]["sales"], b["undated"]["expenses"], b["undated"]["quotes"]), (1, 0, 1))
        u = bilan(2028, expenses=exps + [{"date": "", "amount": "40", "status": "facture"}, {"date": "", "amount": "", "status": ""}, {"date": "", "status": "devis"}])
        self.assertEqual((u["undated"]["expenses"], u["undated"]["quotes"]), (2, 2))                          # dépenses réelles sans date d'un côté, devis sans date de l'autre
        self.assertEqual(len([r for r in u["expenses"]["quotes"]["older"] if not r["date"]]), u["undated"]["quotes"])   # chaque devis sans date compté est bien dans le tableau des devis anciens
        self.assertEqual(bilan(2028)["undated"], {"sales": 0, "expenses": 0, "quotes": 0, "journal": 0, "marks": 0, "done": 0})
        # une dépense sans état écrit n'est pas un devis : elle reste dans le tableau et la somme (règle de _bilan), avec son état vide que la page compte
        e = bilan(2028, expenses=[{"date": "2028-05-01", "amount": "3", "status": ""}, {"date": "2028-05-02", "amount": "100", "status": "facture"}])["expenses"]
        self.assertEqual(([r["status"] for r in e["lines"]], e["total"]["amount"]), (["", "facture"], 103.0))
        # ventes sans volume écrit : absentes de la somme des volumes, et visibles ligne par ligne (la page les compte)
        s = bilan(2028, sales=[{"date": "2028-01-01", "volume": "10"}, {"date": "2028-01-02", "amount": "5"}, {"date": "2028-01-03"}])["sales"]
        self.assertEqual((s["volumes"], [r["volume"] for r in s["lines"]]), ({"m³": 10.0}, [10.0, None, None]))
        # un montant absent : somme des montants écrits dite partielle, solde non évaluable ; aucun montant écrit : pas de 0 €
        b = bilan(2028, sales=sales + [{"date": "2028-10-01", "volume": "10", "vol_unit": "m³", "buyer": "Scierie"}], expenses=exps)
        self.assertEqual(b["sales"]["total"], {"status": "PARTIAL", "n": 3, "no_amount": 1, "amount": 9950.5})
        self.assertEqual((b["balance"]["status"], b["balance"]["reason"]), ("NON_EVALUABLE", "montant non écrit pour 1 vente"))
        self.assertNotIn("amount", b["balance"])
        b = bilan(2028, sales=[{"date": "2028-10-01", "volume": "10"}], expenses=[{"date": "2028-01-01", "amount": "", "status": "facture", "what": "x"}, {"date": "2028-01-02", "status": "payé", "what": "y"}])
        self.assertEqual(b["sales"]["total"], {"status": "NON_EVALUABLE", "n": 1, "no_amount": 1, "reason": "montant non écrit"})
        self.assertEqual(b["expenses"]["total"], {"status": "NON_EVALUABLE", "n": 2, "no_amount": 2, "reason": "aucun montant écrit"})
        self.assertEqual(b["balance"], {"status": "NON_EVALUABLE", "reason": "montant non écrit pour 1 vente et 2 dépenses"})
        self.assertEqual(b["sales"]["lines"][0]["amount"], None)
        self.assertEqual(bilan(2028, expenses=exps[:2])["balance"], {"status": "COMPUTED", "amount": -1250.0})

    def test_martelages_secs_a_part_inventaire_carnet(self) -> None:
        marks = [{"id": "m1", "date": "2028-01-10", "unit": "1", "who": "Expert", "link": "", "rows": [{"sp": "Chêne", "d": 40, "n": 12}, {"sp": "Frêne", "d": 30, "n": 3, "dead": True}]},
                 {"id": "m2", "date": "2028-06-02", "unit": "2", "rows": [{"sp": "Frêne", "d": 25, "n": 4, "dead": True}]},
                 {"id": "m3", "date": "2027-06-02", "unit": "2", "rows": [{"sp": "Hêtre", "d": 35, "n": 50}]}]
        inv = [{"unit": "2", "dates": ["2027-04-01", "2028-04-02"], "plots": 3, "green_n_ha": 412.5, "dry_stems": 5, "volume": {"status": "NON_EVALUABLE", "reason": "aucun tarif"}},
               {"unit": "1", "dates": ["2028-04-01"], "plots": 2, "green_n_ha": 300.0, "dry_stems": None, "volume": None}, {"unit": "9", "dates": ["2026-01-01"], "plots": 1}]
        jn = [{"date": "2028-05-01", "kind": "visite", "photos": ["a.jpg", "b.jpg"], "unit": "1", "text": "Tour des limites. " + "x" * 300},
              {"date": "2028-02-01", "kind": "dégâts de gibier", "photos": 0, "text": "Frottis"}, {"date": "2028-07-01", "kind": "visite", "text": "RAS"}, {"date": "2029-01-01", "kind": "visite", "text": "plus tard"}]
        b = bilan(2028, marks=marks, journal=jn, inventory=inv)
        M = b["marks"]
        self.assertEqual((M["n"], M["green"], M["dry"]), (2, 12, 7))                                           # tiges sèches jamais dans les vertes
        self.assertEqual([(r["date"], r["unit"], r["green"], r["dry"], r["volume"]["status"]) for r in M["lines"]], [("2028-01-10", "1", 12, 3, "NON_EVALUABLE"), ("2028-06-02", "2", 0, 4, "NON_EVALUABLE")])
        self.assertEqual((M["volume"]["status"], "aucun tarif de cubage choisi" in M["volume"]["reason"]), ("NON_EVALUABLE", True))   # pas de tarif validé : pas de volume
        sec = bilan(2028, marks=marks[1:2])["marks"]                                                              # martelage de bois sec seul : rien de vert à cuber
        self.assertEqual((sec["n"], sec["green"], sec["dry"], sec["volume"]), (1, 0, 4, None))                    # la page écrit alors « sans objet : aucune tige verte martelée »
        self.assertAlmostEqual(M["g_m2"], 1.2)
        self.assertAlmostEqual(M["dry_g_m2"], 0.7)
        self.assertEqual([(u["unit"], u["dates"], u["other_years"], u["plots"], u["dry_stems"]) for u in b["inventory"]["units"]], [("1", ["2028-04-01"], False, 2, None), ("2", ["2028-04-02"], True, 3, 5)])
        J = b["journal"]
        self.assertEqual((J["n"], J["photos"], J["by_kind"]), (3, 2, {"visite": 2, "dégâts de gibier": 1}))
        self.assertEqual([(r["date"], r["kind"], r["photos"]) for r in J["lines"]], [("2028-02-01", "dégâts de gibier", 0), ("2028-05-01", "visite", 2), ("2028-07-01", "visite", 0)])
        self.assertEqual(len(J["lines"][1]["text"]), 160)
        # volume donné seulement quand le calcul existant en donne un pour chaque martelage de tiges vertes
        cube = lambda m: {"total": 10, "g_m2": 1.0, "volume": {"status": "COMPUTED", "m3": 4.2, "nature": "bois fort tige", "below": 0}}   # noqa: E731
        v = saisie._bilan_annuel(2028, [], {}, {"marks": marks[:1]}, cube, None, None, JOUR)["marks"]
        self.assertEqual((v["volume"]["status"], v["volume"]["m3"], v["lines"][0]["volume"]["m3"]), ("COMPUTED", 4.2, 4.2))

    def test_route_lecture_seule_et_refus(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            sv = server(tmp)
            k = "cuts|1|2028|éclaircie|1"
            b = saisie.bilan_annuel_calc(sv, {"year": 2028, "period": [2027, 2029], "lines": [{"key": k, "t": "cuts", "unit": "1", "y": 2028, "nat": "Éclaircie", "ha": "2"}],
                                              "items": {k: {"state": "fait", "date": "2028-03-01", "ha": "2"}}, "sales": [{"date": "2028-02-01", "amount": "100"}],
                                              "marks": [{"id": "m", "date": "2028-01-10", "unit": "", "rows": [{"sp": "Chêne", "d": 40, "n": 2}, {"sp": "Chêne", "d": 30, "n": 1, "dead": True}]}],
                                              "inventory": [{"unit": "1", "dates": ["2028-04-01", "jamais"], "plots": 2, "green_n_ha": 310.5, "dry_stems": 4, "volume": {"status": "COMPUTED", "m3_ha": 180.0, "nature": "bois fort tige"}}]})
            self.assertEqual((b["planned"]["lines"][0]["state"], b["sales"]["total"]["amount"], b["period"]), ("fait", 100.0, [2027, 2029]))
            self.assertTrue({2027, 2028, 2029, datetime.date.today().year} <= set(b["years"]))
            self.assertEqual((b["marks"]["green"], b["marks"]["dry"], b["marks"]["volume"]["status"]), (2, 1, "NON_EVALUABLE"))      # vrai calcul des martelages, sans tarif choisi
            self.assertEqual(b["inventory"]["units"], [{"unit": "1", "dates": ["2028-04-01"], "other_years": False, "plots": 2, "green_n_ha": 310.5, "dry_stems": 4,
                                                       "volume": {"status": "COMPUTED", "m3_ha": 180.0, "nature": "bois fort tige"}}])
            self.assertEqual(sorted(os.listdir(tmp)), [])                                                   # le bilan annuel n'écrit rien
            for bad in ({}, {"year": "2028"}, {"year": 999}, {"year": True}, {"year": 2028, "sales": "x"}, {"year": 2028, "lines": ["x"]}, {"year": 2028, "items": []},
                        {"year": 2028, "inventory": [{"dates": "x"}]}, {"year": 2028, "marks": [{"rows": [{"sp": "Chêne", "d": 42, "n": 1}]}]}, "x"):
                with self.assertRaises(saisie.InputError):
                    saisie.bilan_annuel_calc(sv, bad)
            self.assertEqual(sorted(os.listdir(tmp)), [])

    def test_meme_additions_que_les_bilans(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            pay = {"lines": [ligne("cuts", "1", 2028, "Éclaircie", "2")], "items": {}, "sales": [{"date": "2028-02-01", "amount": "9 350", "volume": "85,5"}, {"date": "2028-03-01", "amount": "12,5"}],
                   "expenses": [{"date": "2028-03-01", "amount": "1200", "status": "facture"}, {"date": "2028-03-02", "amount": "900", "status": "devis"}],
                   "journal": [{"date": "2028-05-01", "kind": "visite", "photos": 2}], "marks": [{"id": "m", "date": "2028-01-10", "unit": "", "rows": [{"sp": "Chêne", "d": 40, "n": 2}]}]}
            a, y = saisie.bilan_annuel_calc(server(tmp), dict(pay, year=2028)), saisie.bilan_calc(server(tmp), pay)["years"]["2028"]
            self.assertEqual((a["sales"]["total"]["amount"], a["expenses"]["total"]["amount"], a["balance"]["amount"], a["expenses"]["quotes"]["total"]["amount"]),
                             (y["sales"]["amount"], y["exp"]["amount"], y["balance"], y["exp"]["devis"]))
            self.assertEqual((a["marks"]["green"] + a["marks"]["dry"], a["marks"]["g_m2"], a["journal"]["n"], a["planned"]["counts"]), (y["marks"]["stems"], y["marks"]["g_m2"], y["journal"]["n"], y["prog"]))

    def test_page(self) -> None:
        with open(os.path.join(HERE, "saisie.html"), encoding="utf-8") as fh:
            page = fh.read()
        for m in ('["bilan", "Bilans", PH_I.pie], ["annuel", "Bilan annuel", PH_I.doc]]', "const viewAnnuel", 'svTab === "annuel" ? viewAnnuel()', 'api("/api/bilan/annuel", pay)', "Bilan annuel de la forêt",
                  '"Imprimer"', "window.print()", '"Télécharger (tableur)"', '"bilan-annuel-" + slug + "-" + Y + ".csv"', '"aria-label": "Année du bilan annuel"', '"aria-pressed": String(y === Y)',
                  "Ce que le PSG prévoyait en ", "Fait en \" + Y + \" sans être prévu cette année-là", "Ventes de bois de ", "et devis en attente", "Martelages et inventaires de ", "Observations du carnet en ",
                  "Ce qui reste en retard des années d'avant ", "D'où viennent ces chiffres : ", "même règle que les rappels de l'accueil", '"rien de noté"', '"non évaluable : " + t.reason',
                  "tiges vertes et tiges sèches comptées à part", "Volume du bois sec non évaluable : aucun tarif validé pour le bois sec.", "sans conversion", "Un devis n'est pas compté comme une dépense.",
                  'h("th", { scope: "col"', 'h("th", { scope: "row" }', 'h("caption", {}, caption)', '"aria-labelledby": "ba-h-" + id', "Le programme du PSG ne prévoit ni coupe ni travaux en ",
                  "Aucune vente de bois notée en ", "Aucun martelage noté en ", "Aucune observation notée dans le carnet en ", "Rien en retard : ",
                  ".ba-doc {", ".ba-card {", ".ba-kpi {", ".ba-tab {", ".ba-src {", ".ba-empty {", "#view-suivi .ba-acts .hm-b",
                  "@media print {", "@page { size:A4 portrait;", "html.ba-printing body > *:not(#view-suivi) { display:none !important; }", "html.ba-printing #view-suivi .gp-nav",
                  "html.ba-printing .ba-doc, html.ba-printing .ba-doc * { color:#000 !important; background:none !important;", 'window.addEventListener("beforeprint"', 'window.addEventListener("afterprint"',
                  # retards : deux comptages, état noté dans chaque ligne, et ce que l'onglet Interventions range sous « En retard »
                  '", ni faites ni abandonnées"', '" sans réponse ; "', '"lignes notées « reporté »"', "dont la nouvelle année est passée ou n'est pas choisie", '"État noté", "Surface prévue"]',
                  '"reporté sans année choisie"', '"reporté, année du programme non écrite"', '"reporté de " + r.prog_year', '"année non écrite (reporté)"',
                  "L'onglet Interventions, comme la Vue d'ensemble, ne range sous « En retard » que les lignes sans réponse", '", ni fait ni abandonné"',
                  # volumes des tiges vertes et des ventes, dépenses, devis sans date
                  '"sans objet : aucune tige verte martelée"', '(M.green ? " Surface terrière des tiges vertes : "', '"non évaluable : motif non donné"',
                  "Volumes vendus : somme des volumes écrits, par unité de volume telle que saisie, sans conversion : ", '" sans volume écrit, non comptée"', '"somme des volumes écrits (" + u + ")"',
                  "qui ne sont pas à l'état devis (factures, paiements, état non écrit)", '" en dehors des devis."', "pas d'état écrit.",
                  'U.expenses ? phPl(U.expenses, "dépense") : ""', "U.quotes ? phPl(U.quotes, \"devis\", \"devis\") + \" sans date : \"", "plus haut, avec les devis plus anciens",
                  # impression : la règle de page n'est posée que le temps d'imprimer le bilan annuel
                  'function baPage(on) {', 'h("style", { id: "ba-page", media: "print" }, "@page { size:A4 portrait; margin:14mm 12mm; }")', 'document.documentElement.classList.toggle("ba-printing", on);',
                  'if (b && !b.hidden && b.querySelector(".ba-doc")) baPage(true);', 'window.addEventListener("afterprint", () => baPage(false));', "const print = () => { baPage(true); window.print(); };",
                  # barre des années : défilement gardé, année choisie amenée dans la zone visible sans faire défiler la page
                  "function svIntoX(c, el, lead) {", 'sxOf(".ba-tools .ph-years")', 'svIntoX(yb, yb.querySelector("button.on"), 0)', "if (sxY != null) yb.scrollLeft = sxY;"):
            self.assertIn(m, page)
        for parti in ("restées sans réponse", "(factures et paiements)", "Aucune facture ni paiement noté en \" + Y", '"dépense ou devis"', 'String(r.prog_year) + " (reporté)"', '!v ? "non évaluable" :',
                      "scrollIntoView({ inline"):
            self.assertNotIn(parti, page)
        a, b = page.index("  const viewAnnuel = () => {"), page.index("  // ---------- Carte de la gestion (lot G140)")
        vue = page[a:b]
        for interdit in ("\u2014", "vivant", "mort", "http://", "https://"):          # ni tiret long, ni « vivants / morts », ni ressource extérieure
            self.assertNotIn(interdit, vue)

    def test_aucune_regle_de_page_dans_la_feuille_fixe(self) -> None:
        """Une règle @page vaut pour toute l'application : elle ne doit exister que dans les feuilles posées le temps d'une impression."""
        with open(os.path.join(HERE, "saisie.html"), encoding="utf-8") as fh:
            page = fh.read()
        feuilles = re.findall(r"<style\b[^>]*>(.*?)</style>", page, re.S)
        self.assertTrue(feuilles)
        for css in feuilles:
            self.assertNotIn("@page", css)
        self.assertEqual(page.count("@page"), 2)                                 # bilan annuel (portrait) et calendrier (paysage), chacun dans sa fonction
        for f, regle in (("baPage", "@page { size:A4 portrait; margin:14mm 12mm; }"), ("cgPage", "@page { size:A4 landscape; margin:10mm; }")):
            corps = page[page.index("function " + f + "(on) {"):]
            self.assertIn(regle, corps[:corps.index("\n}") + 2])
            self.assertIn("if (!on && st) st.remove();", corps[:corps.index("\n}") + 2])

    def test_impression_sur_papier(self) -> None:
        """Retouches après le premier tirage sur papier (30/12) : colonnes de largeur fixe, total écrit une fois, lignes gardées ensemble, repère de page.
        Tout est à l'intérieur du bloc d'impression et commence par « html.ba-printing » : l'écran ne peut pas en être changé."""
        with open(os.path.join(HERE, "saisie.html"), encoding="utf-8") as fh:
            page = fh.read()
        a = page.index("@media print {   /* le format A4 portrait est ajouté par la page seulement pendant l'impression du bilan annuel")
        bloc = page[a:page.index("\n}\n", a)]
        for m in ("html.ba-printing .ba-tab { table-layout:fixed; }", "html.ba-printing .ba-tab thead th { width:var(--ba-w, auto);",                       # largeurs données par la vue
                  "html.ba-printing .ba-tab th, html.ba-printing .ba-tab td { overflow-wrap:break-word; }", "html.ba-printing .ba-tab td.num { white-space:normal; }",  # plus de colonne insécable ni de mot coupé lettre par lettre
                  "html.ba-printing .ba-tab .ba-ph { text-align:left; }",
                  "html.ba-printing .ba-tab tfoot { display:table-caption; caption-side:bottom;",                                                             # total : une fois, sous le tableau, sur toute la largeur
                  "html.ba-printing .ba-tab thead { display:table-header-group; }", "html.ba-printing .ba-tab thead { break-after:avoid; }",                     # en-tête répété, jamais sans ligne
                  "html.ba-printing .ba-sum:not(.ba-und), html.ba-printing .ba-src, html.ba-printing .ba-foot { break-before:avoid; }", "html.ba-printing .ba-foot { break-inside:avoid; }",
                  "html.ba-printing .ba-card > header + .ba-sum { break-after:avoid; }",
                  "html.ba-printing .ba-tab tbody tr:last-child > * { padding-bottom:99pt; border-bottom:0; }", "html.ba-printing .ba-tab tfoot { margin:-96pt 0 96pt; }",   # place réservée au bas de la dernière ligne
                  "html.ba-printing .ba-tw { margin-bottom:-90pt; }", "html.ba-printing .ba-tw + * { border-top:1px solid #000; padding-top:4pt; }",
                  "html.ba-printing .ba-doc .ac-pill, html.ba-printing .ba-doc .cb-pill { border-radius:3pt; }", "html.ba-printing .ba-doc .ac-pill { display:inline-flex !important; }",
                  "html.ba-printing .ba-empty { font-size:10pt; padding:4pt 7pt; margin-bottom:6pt; }"):
            self.assertIn(m, bloc)
        # La réserve du bas de la dernière ligne (99 = 3 de retrait + 96), la remontée du total (-96) et celle de ce qui suit le tableau (-90 = 6 de marge - 96) vont ensemble : les trois se changent en même temps.
        css = re.sub(r"/\*.*?\*/", "", bloc[bloc.index("{") + 1:], flags=re.S)
        regles = [r.split("{")[0].strip() for r in css.split("}") if "{" in r]
        self.assertGreater(len(regles), 50)
        for sel in regles:
            for un in sel.split(","):
                self.assertTrue(un.strip().startswith("html.ba-printing"), un)                  # aucune règle de ce bloc ne vaut sans la classe posée le temps d'imprimer
        self.assertNotIn("@page", bloc)
        # la vue : une largeur par colonne, en pour cent, pour chaque tableau ; lue par la feuille d'impression seulement
        a, b = page.index("  const viewAnnuel = () => {"), page.index("  // ---------- Calendrier de gestion (30/12)")
        vue = page[a:b]
        for m in ('style: w ? "--ba-w:" + w[i] + "%" : null', 'const ph = (t) => /^Volume (des|par) /.test(t) ? " ba-ph" : "";', "const tab = (caption, heads, rows, foot, w) =>"):
            self.assertIn(m, vue)
        self.assertEqual(vue.count(" tab("), 11)                                             # onze tableaux : aucun n'est laissé sans largeurs
        largeurs = [[float(x) for x in m.split(",")] for m in re.findall(r"\[((?:\d+(?:\.\d+)?, ){4,6}\d+(?:\.\d+)?)\]", vue)]
        self.assertEqual(len(largeurs), 12)                                                  # onze tableaux, dont celui du programme avec ou sans colonne « Note » remplie
        for w in largeurs:
            self.assertAlmostEqual(sum(w), 100)
        self.assertNotIn("--ba-w", page[:page.index("@media print {")])                     # aucune règle d'écran ne lit ces largeurs
        self.assertEqual(page.count("var(--ba-w"), 1)
        self.assertEqual(page.count("ba-ph"), 4)                                             # la vue (commentaire et définition), la règle d'impression et, depuis le lot G163, une règle réservée à l'écran
        self.assertRegex(page, r"@media screen and \(min-width:901px\) \{[^\n]*\.ba-tab td\.ba-ph \{")
        # repère au bas des feuilles : dans la feuille posée le temps d'imprimer, pour le bilan annuel seulement (l'état de la flore emprunte la même règle de page)
        corps = page[page.index("function baPage(on) {"):]
        corps = corps[:corps.index("\n}") + 2]
        for m in ('if (BA && v && !v.hidden && v.querySelector(".ba-doc"))', '" @bottom-left { content:"', '@bottom-right { content:"page " counter(page) " sur " counter(pages);',
                  'q("Bilan annuel " + BA.year + " · " + (S.property.length > 70 ? S.property.slice(0, 69) + "…" : S.property))', 'st.textContent.replace(/ }$/,', "if (!on && st) st.remove();"):
            self.assertIn(m, corps)
        self.assertNotIn("\u2014", corps)

    def test_route_declaree(self) -> None:
        with open(os.path.join(HERE, "saisie.py"), encoding="utf-8") as fh:
            src = fh.read()
        self.assertIn('"/api/bilan/annuel": lambda b: bilan_annuel_calc(self.server, b),', src)


if __name__ == "__main__":
    unittest.main()
