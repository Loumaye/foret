"""Lot G186 : lots de règles régionaux (SRGS d'Aquitaine pour les Landes), stations des Landes de Gascogne, région
forestière de l'IFN. Sans réseau."""
import contextlib
import json
import os
import tempfile
import unittest

import auto_texte
import build_psg_docx as g
import propositions as pr
import psg_form
import region_forestiere as rf
import regions as rg

HERE = os.path.dirname(os.path.abspath(__file__))
BFC = pr.load_rules(os.path.join(HERE, "regles_srgs_bfc_2023.json"))
RAW = json.load(open(os.path.join(HERE, "regles_srgs_aquitaine_2005.json"), encoding="utf-8"))
AQ = rg.effective_rules(BFC, "40")
PM, HQ, TAEDA = "Pin maritime bois d'œuvre", "Pin maritime haute qualité", "Pin taeda"


def cut(row, year, unit, label, rate="", ha=10.0):
    return {"row": row, "year": year, "unit": unit, "cut": label, "work": "", "rate": rate, "cut_ha": ha}


def work(row, year, unit, label):
    return {"row": row, "year": year, "unit": unit, "cut": "", "work": label}


class FakeDoc:
    """Ce que render_propositions écrit : (« texte » ou « note », contenu)."""
    def __init__(self, aside=0):
        self.out, self.side, self._aside = [], aside, aside

    def _add(self, text):
        self.out.append(("note" if self.side else "texte", text))

    def p(self, text, **kw):
        self._add(text)

    bullet = source = meta = p

    def table(self, head, rows, widths=None):
        for r in rows:
            self._add(" | ".join(map(str, r)))

    def heading(self, level, text):
        self._add(text)

    def aside(self):
        @contextlib.contextmanager
        def cm():
            self.side += 1
            try:
                yield
            finally:
                self.side -= 1
        return cm()


class Lots(unittest.TestCase):
    def test_choix_par_departement(self):
        self.assertEqual(rg.pack_for("40")["corpus_lot"], "fr-aquitaine-srgs-2005")
        self.assertEqual(rg.pack_for("40, 33")["corpus_lot"], "fr-aquitaine-srgs-2005")
        for codes in ("71", "19", "40, 31", "", "99"):
            self.assertIsNone(rg.pack_for(codes), codes)

    def test_bourgogne_inchangee(self):
        self.assertIs(rg.effective_rules(BFC, "71"), BFC)
        self.assertIs(rg.effective_rules(BFC, ""), BFC)
        self.assertEqual(rg.words(BFC)["validees"], "validées par le propriétaire")
        self.assertEqual(rg.words(BFC)["srgs"], "SRGS Bourgogne-Franche-Comté 2023")
        tr = rg.traitements(BFC)
        self.assertIn("4.3.1", tr)
        self.assertFalse(set(tr) & set(RAW["traitements"]))
        self.assertNotIn("applied", BFC)

    def test_ailleurs_toujours_rien(self):
        self.assertIs(rg.effective_rules(BFC, "31")["covered"], False)
        self.assertIs(rg.effective_rules(BFC, "40, 31")["covered"], False)      # forêt à cheval sur deux régions

    def test_fichier_non_valide_mais_applique_et_annonce(self):
        self.assertTrue(RAW["rules"])
        for r in RAW["rules"]:                      # dans le fichier : aucune règle n'est dite validée, toutes ont leur page
            self.assertEqual(r["status"], rg.UNREVIEWED, r["id"])
            self.assertTrue(r["page"] and r["source"], r["id"])
            self.assertNotIn("validated_by", r)
        self.assertEqual(len(pr.validated(RAW)), 0)
        self.assertEqual(len(pr.validated(AQ)), len(RAW["rules"]))
        self.assertIs(AQ["reviewed"], False)
        self.assertIn("non relues", AQ["review_note"])
        self.assertIn("non relues par le propriétaire", rg.words(AQ)["validees"])
        self.assertIs(rg.effective_rules(RAW, "40"), AQ)                         # le lot donné directement
        self.assertEqual(rg.effective_rules(RAW, "71")["rules"], [])              # jamais appliqué hors de ses départements
        self.assertEqual(rg.traitements(AQ), RAW["traitements"])

    def test_listes_de_la_fiche_excel(self):
        for key in ("itineraires", "groupes"):      # liste déroulante d'Excel : pas de virgule, 255 caractères au plus
            self.assertFalse([x for x in RAW[key] if "," in x])
            self.assertLess(len(",".join(RAW[key])), 255)
        self.assertEqual(set(RAW["traitements"]), set(RAW["itineraires"]))
        used = {i for r in RAW["rules"] for i in r["applies_to"]["itineraire"]}
        self.assertLessEqual(used, set(RAW["itineraires"]))
        with tempfile.TemporaryDirectory() as d:
            out = os.path.join(d, "f.xlsx")
            psg_form.write_form(out, [("1.1-1", "1.1", "q", "")], "t", itineraries=[{"unit": "1"}],
                                itin_choices=RAW["itineraires"], group_choices=RAW["groupes"])
            import zipfile
            xml = "".join(zipfile.ZipFile(out).read(n).decode("utf-8") for n in zipfile.ZipFile(out).namelist() if n.endswith(".xml"))
            self.assertIn("Pin taeda", xml)
            self.assertNotIn("4.3.1", xml)
            psg_form.write_form(out, [("1.1-1", "1.1", "q", "")], "t", itineraries=[{"unit": "1"}])
            xml = "".join(zipfile.ZipFile(out).read(n).decode("utf-8") for n in zipfile.ZipFile(out).namelist() if n.endswith(".xml"))
            self.assertIn("4.3.1", xml)
            self.assertNotIn("Pin taeda", xml)

    def test_citation_d_une_fiche(self):
        self.assertEqual(rg.fiche("4.3.1"), "4.3.1")
        self.assertEqual(rg.fiche("Pin taeda"), "« Pin taeda »")
        self.assertTrue(rg.known("1.1") and rg.known(PM))
        self.assertFalse(rg.known("Libre évolution partielle"))


class Moteur(unittest.TestCase):
    def plan(self, itin=PM, last="2020", **kw):
        return {"1": dict({"classe": "FRE", "itineraire": itin, "groupe": "", "derniere_coupe": last, "tiges_avenir": "", "g": ""}, **kw)}

    def test_eclaircies_du_pin_maritime(self):
        al = pr.check_cuts([cut("Coupes 1", 2028, "1", "Éclaircie", "45 %")], self.plan(), AQ)
        self.assertEqual([(a[2], a[3]) for a in al], [("AQ-PM-ECL", "6 des annexes")])
        self.assertIn("moins de 40 %", al[0][1])
        self.assertEqual(pr.check_cuts([cut("Coupes 1", 2028, "1", "Éclaircie", "40 %")], self.plan(), AQ)[0][2], "AQ-PM-ECL")   # « inférieur à 40 % »
        self.assertEqual(pr.check_cuts([cut("Coupes 1", 2028, "1", "Éclaircie", "35 %")], self.plan(), AQ), [])
        self.assertEqual(pr.check_cuts([cut("Coupes 1", 2028, "1", "Première éclaircie", "50 %")], self.plan(last="jamais"), AQ), [])
        al = pr.check_cuts([cut("Coupes 1", 2028, "1", "Éclaircie", "30 %"), cut("Coupes 2", 2031, "1", "Éclaircie", "30 %")], self.plan(), AQ)
        self.assertIn("rotation minimale 5 ans", al[0][1])

    def test_la_coupe_rase_est_la_recolte_de_l_itineraire(self):
        self.assertEqual(pr.check_cuts([cut("Coupes 1", 2028, "1", "Coupe rase", "100 %", 60.0)], self.plan(), AQ), [])
        self.assertTrue(pr.check_cuts([cut("Coupes 1", 2028, "1", "Coupe rase", "100 %", 60.0)], {"1": {"itineraire": "1.1", "groupe": "pins, cèdre"}}, BFC))

    def test_calendrier_rappele_sans_controle(self):
        res = pr.propose(self.plan(), AQ, 2027, 2046)
        notes = [n for n in res["notes"] if n[2] == "AQ-PM-BO"]
        self.assertEqual(len(notes), 1)
        self.assertIn("entre 35 et 50 ans", notes[0][1])
        self.assertIn("ne relève pas l'âge", notes[0][1])
        self.assertTrue(res["proposals"])
        self.assertEqual((res["proposals"][0]["rule"], res["proposals"][0]["window"]), ("AQ-PM-ECL", [2025, 2030]))
        res = pr.propose(self.plan(TAEDA), AQ, 2027, 2046)
        self.assertIn("ni en lande humide mal drainée ni en lande sèche", [n for n in res["notes"] if n[2] == "AQ-TAEDA"][0][1])
        self.assertIn("aucune règle de rotation relevée dans le schéma", res["non_evaluable"][0][1])

    def test_traitement_ecrit_librement(self):
        res = pr.propose(self.plan("Libre évolution partielle"), AQ, 2027, 2046)
        self.assertEqual((res["proposals"], res["alerts"], res["notes"]), ([], [], []))
        self.assertIn("traitement écrit librement", res["non_evaluable"][0][1])

    def test_taillis_et_futaie_irreguliere_selon_le_groupe(self):
        self.assertIn("groupe d'essences non saisi", pr.propose(self.plan("Taillis"), AQ, 2027, 2046)["non_evaluable"][0][1])
        res = pr.propose(self.plan("Taillis", "2000", groupe="autres taillis"), AQ, 2027, 2046)
        self.assertEqual(res["proposals"][0]["window"], [2020, 2050])
        res = pr.propose(self.plan("Futaie irrégulière", "2020", groupe="feuillus"), AQ, 2027, 2046)
        self.assertEqual(res["proposals"][0]["window"], [2028, 2032])

    def test_reconstitution_et_delai_avant_de_reboiser(self):
        rows = [cut("Coupes 1", 2028, "1", "Coupe rase", "100 %")]
        wk = pr.works(self.plan(), rows, AQ, 2027, 2046)
        self.assertEqual([(a[2], a[3]) for a in wk["alerts"]], [("AQ-RENOUV", "49 et 51")])
        self.assertIn("délai de 5 ans", wk["alerts"][0][1])
        wk = pr.works(self.plan(), rows + [work("Travaux 1", 2029, "1", "Plantation de pin maritime")], AQ, 2027, 2046)
        self.assertEqual(wk["renewals"][0]["rule"], "AQ-RENOUV")
        self.assertEqual([a[2] for a in wk["alerts"]], ["AQ-HYLOBE"])
        self.assertIn("au moins 2 hivers", wk["alerts"][0][1])
        wk = pr.works(self.plan(), rows + [work("Travaux 1", 2030, "1", "Plantation de pin maritime")], AQ, 2027, 2046)
        self.assertEqual(wk["alerts"], [])
        rem = wk["reminders"][0]
        self.assertEqual((rem["rule"], rem["a_prevoir"], rem["reconstitution"]), ("AQ-PM-TRAVAUX", 5, False))
        wk = pr.works(self.plan("Chênes en futaie régulière"), rows + [work("Travaux 1", 2029, "1", "Plantation")], AQ, 2027, 2046)
        self.assertEqual(wk["alerts"], [])                                      # le délai de 2 hivers vaut pour les résineux

    def test_regle_de_bourgogne_toujours_connue_par_son_numero(self):
        rules = pr.validated(BFC)
        self.assertEqual(pr.by_role(rules, "SRGS-F12r", "renewal_delay")["id"], "SRGS-F12r")
        self.assertIsNone(pr.by_role(rules, "", "renewal_wait"))


class Textes(unittest.TestCase):
    UNITS = [{"code": "1", "area_declared_ha": 10.0, "stand_type_label": "Futaie de pin maritime"},
             {"code": "2", "area_declared_ha": 5.0, "stand_type_label": "Feuillus"}]
    ITINS = {"1": {"classe": "FRE", "itineraire": PM, "groupe": "", "derniere_coupe": "2020", "tiges_avenir": "", "g": ""},
             "2": {"classe": "TAS/TAF", "itineraire": "Libre évolution partielle", "groupe": "", "derniere_coupe": "", "tiges_avenir": "", "g": ""}}

    def test_le_brouillon_dit_que_les_regles_ne_sont_pas_relues(self):
        d = FakeDoc()
        rows = [cut("Coupes 1", 2028, "1", "Éclaircie", "45 %")]
        s = g.render_propositions(d, AQ, self.ITINS, self.UNITS, rows, 2027, 2046)
        notes = " ".join(t for k, t in d.out if k == "note")
        body = " ".join(t for k, t in d.out if k == "texte")
        self.assertIn("non relues ni validées par le propriétaire", notes)
        self.assertIn("recommandations", notes)
        self.assertIn("aucune surface maximale de coupe rase", notes)
        self.assertIn("non relues par le propriétaire", body)                   # ligne de source
        self.assertNotIn("validées par le propriétaire", body.replace("non relues ni validées par le propriétaire", ""))
        self.assertIn("AQ-PM-ECL, p. 6 des annexes", body)
        self.assertEqual(s["alerts"], 1)
        d = FakeDoc(aside=1)                        # appelé depuis les notes du rédacteur (cas du brouillon) : tout y reste
        g.render_propositions(d, AQ, self.ITINS, self.UNITS, rows, 2027, 2046)
        self.assertFalse([t for k, t in d.out if k == "texte"])
        d = FakeDoc()
        g.render_propositions(d, BFC, {"1": {"classe": "FRE", "itineraire": "1.1", "groupe": "pins, cèdre", "derniere_coupe": "2020"}},
                              self.UNITS, [], 2027, 2046)
        self.assertFalse([t for k, t in d.out if k == "note"])
        self.assertIn("règles validées par le propriétaire", " ".join(t for _, t in d.out))

    def test_texte_du_programme(self):
        chk = g.srgs_checks(AQ, self.ITINS, self.UNITS, [], 2027, 2046)
        out = auto_texte.programme(self.ITINS, self.UNITS, AQ, chk)
        self.assertIn("futaie régulière résineuse selon la fiche « Pin maritime bois d'œuvre » du SRGS", out["5.1-1"][0])
        self.assertIn("2 (Feuillus), 5,00 ha : Libre évolution partielle.", out["5.1-1"][0])
        self.assertIn("non relues par le propriétaire", out["5.1-1"][1])
        self.assertIn("d'Aquitaine", out["5.1-1"][1])
        self.assertIn("40 % (du nombre de tiges), 50 % à la première intervention", out["5.1-2"][0])
        self.assertIn("reconstitution", " ".join(x for x in chk["wk"]["reminders"][0]["travaux"]) + "reconstitution")
        rows = [dict(cut("Coupes 1", 2028, "1", "Coupe rase", "100 %"), unit="1")]
        out = auto_texte.programme(self.ITINS, self.UNITS, AQ, chk, prog_rows=rows)
        self.assertIn("récolte finale de l'itinéraire", out["5.1-2"][0])
        self.assertIn("Le schéma recommande de prévoir la reconstitution", out["5.1-2"][0])
        self.assertIn("aucun itinéraire relevé dans le schéma", out["5.1-2"][0])
        self.assertNotIn("_alertes", {k: v for k, v in out.items() if "100" in v[0] and k == "_alertes"})

    def test_essences_de_la_region_forestiere(self):
        e = rg.essences_ifn(AQ, "Plateau landais")
        self.assertEqual((e["majoritaires"], e["autres"]), (["pin maritime"], ["aulne glutineux", "chêne tauzin"]))
        self.assertIn("p. 31 des annexes", e["source"])
        self.assertIsNone(rg.essences_ifn(AQ, ""))
        self.assertIsNone(rg.essences_ifn(BFC, "Morvan"))


class Stations(unittest.TestCase):
    def test_releve_des_landes(self):
        gd = json.load(open(os.path.join(HERE, "stations_landes_gascogne.json"), encoding="utf-8"))
        self.assertIs(gd["verified_by_user"], False)
        self.assertEqual([u["unit"] for u in gd["units"]], [1, 2, 3])
        self.assertIn("n'est pas un guide de stations", gd["scope_warning"])
        for u in gd["units"]:
            self.assertEqual(set(u["production"]), {"conseillees", "possibles", "a_eviter"})
            self.assertTrue(u["patrimoniale"]["conseillees"] and u["printed_page"] and u["notes"])
        ok, bad = g.validate_stations({"1": {"station": "2", "objective": "production ligneuse"}}, [{"code": "1"}], gd)
        self.assertEqual((ok["1"]["station"], bad), ("2", []))

    def test_ajoute_seulement_dans_sa_sylvoecoregion(self):
        with tempfile.TemporaryDirectory() as d:
            def files(dep, ser):
                rp, gp = os.path.join(d, f"r{dep}{ser}.json"), os.path.join(d, f"g{dep}{ser}.json")
                json.dump({"property": {"department_code": dep}}, open(rp, "w", encoding="utf-8"))
                json.dump({"ser": ser}, open(gp, "w", encoding="utf-8"))
                return {"--reconstruction": rp, "--region": gp}
            b = rg.build_defaults(files("40", "F21"))
            self.assertEqual(b["--station-guide"], "tooling/psg/stations_landes_gascogne.json")
            for dep, ser in (("40", "F30"), ("71", "F21"), ("71", "G23")):
                self.assertNotIn("--station-guide", rg.build_defaults(files(dep, ser)), (dep, ser))
            keep = dict(files("40", "F21"), **{"--station-guide": "x.json"})
            self.assertEqual(rg.build_defaults(keep)["--station-guide"], "x.json")
            self.assertEqual(rg.build_defaults({}), {})


class RegionIfn(unittest.TestCase):
    def test_nom(self):
        self.assertEqual(rf.ifn_name("PLATEAU LANDAIS"), "Plateau landais")
        self.assertEqual(rf.ifn_name("BAS-ADOUR ET CHALOSSE"), "Bas-Adour et Chalosse")
        self.assertEqual(rf.ifn_name("DUNES LITTORALES DE GASCOGNE"), "Dunes littorales de Gascogne")

    def test_sans_couche_rien_n_est_affirme(self):
        self.assertEqual(rf.locate_ifn("nulle-part", None), {})
        self.assertIsNone(rf.ifn_layer(os.path.join(tempfile.gettempdir(), "psg-couche-absente"), fetch=False))

    def test_paragraphe_et_source(self):
        recon = {"property": {"department_code": "40"}, "cadastral": [{"commune_name": "Commensacq"}]}
        r = rf.write(recon, {"ser": "F21", "ser_name": "Landes de Gascogne", "region_ifn": "Plateau landais",
                             "region_ifn_source": "code 404 ; " + rf.IFN_SOURCE})
        txt = " ".join(r["paragraphs"])
        self.assertIn("« Plateau landais » (code 404 ; Inventaire forestier national - 2002", txt)
        self.assertFalse([t for t in r["todo"] if "IFN" in t])


if __name__ == "__main__":
    unittest.main()
