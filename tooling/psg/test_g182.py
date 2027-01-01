"""Lot G182 : analyse des peuplements et rédaction (coupes de régénération jugées sur la fiche 1.1, récolte estimée de
la première coupe, diamètre moyen quadratique) ; seuil du PSG obligatoire d'après la page du CNPF."""
import json
import os
import unittest

import argumentaire as ag
import auto_texte as at
import cbps
import essences_guide as eg
import placettes_synthese as ps
import propositions as pr
from test_cbps import dossier

HERE = os.path.dirname(os.path.abspath(__file__))
DOC = json.load(open(os.path.join(HERE, "regles_srgs_bfc_2023.json"), encoding="utf-8"))
RULES = pr.validated(DOC)
VOL = {"status": "COMPUTED", "mean": 160.0, "se": 10.0, "nature": "bois d'œuvre", "tarifs": ["t"], "below": 0}
COMP = {"plots": 3, "dates": ["2026-12-12", "2026-12-13"], "n_ha": {"mean": 217}, "g_ha": {"mean": 22.1},
        "composition_g": {"Chêne": 0.88, "Charme": 0.12}, "categories_g": {"BM": 0.56, "GB": 0.44}, "v_ha": VOL}
IT11 = {"itineraire": "1.1", "groupe": "chênes autochtones", "classe": "FRE"}
IT13 = {"itineraire": "1.3", "groupe": "chênes autochtones", "classe": "FRE"}


def text(it, rows, comp=COMP, area=0.5):
    return ag.unit_text("U", "", area, it, DOC, RULES, comp, None, None, None, rows, 2.0)


class CoupesDeRegeneration(unittest.TestCase):
    def test_ensemencement_dans_la_fourchette_sans_fausse_alerte(self):
        txt, alerts, pages = text(IT11, [{"year": 2027, "cut": "Coupe d'ensemencement", "rate": "50"}])
        self.assertIn("dans la fourchette de 25 à 50 % de la fiche 1.1 pour une coupe d'ensemencement", txt)
        self.assertEqual(alerts, [])                  # avant G182 : « au-dessus du maximum de 30 % » (règle des éclaircies)
        self.assertIn(76, pages)

    def test_ensemencement_hors_fourchette_alerte(self):
        txt, alerts, _ = text(IT11, [{"year": 2027, "cut": "Coupe d'ensemencement", "rate": "60"}])
        self.assertNotIn("fourchette", txt)
        self.assertEqual(len(alerts), 1)
        self.assertIn("hors de la fourchette de 25 à 50 %", alerts[0])

    def test_coupe_definitive_reliquat(self):
        txt, alerts, _ = text(IT11, [{"year": 2030, "cut": "Coupe définitive", "rate": ""}])
        self.assertIn("reliquat", txt)
        self.assertEqual(alerts, [])

    def test_eclaircie_garde_la_regle_des_eclaircies(self):
        _, alerts, _ = text(IT11, [{"year": 2027, "cut": "Éclaircie", "rate": "40"}])
        self.assertTrue(any("au-dessus du maximum de 30 %" in a for a in alerts))


class RecolteEstimee(unittest.TestCase):
    def test_premiere_coupe_seulement(self):
        txt, _, _ = text(IT13, [{"year": 2027, "cut": "Coupe d'amélioration", "rate": "20"},
                                {"year": 2035, "cut": "Coupe d'amélioration", "rate": "20"}])
        self.assertIn("soit environ 16 m³ sur les 80 m³ estimés pour l'unité à l'inventaire de 2026", txt)
        self.assertEqual(txt.count("m³"), 2)          # 2035 : le peuplement aura poussé, aucun accroissement mesuré

    def test_base_v_ou_g_dit_que_le_taux_porte_sur_le_volume(self):
        txt, _, _ = text(IT11, [{"year": 2027, "cut": "Coupe d'ensemencement", "rate": "50"}])
        self.assertIn("soit environ 40 m³ sur les 80 m³", txt)
        self.assertIn("(taux appliqué au volume)", txt)

    def test_sans_volume_calcule_rien(self):
        for v in (None, {"status": "NON_EVALUABLE", "reason": "x"}):
            comp = dict(COMP, v_ha=v)
            txt, _, _ = text(IT13, [{"year": 2027, "cut": "Coupe d'amélioration", "rate": "20"}], comp)
            self.assertNotIn("m³", txt)

    def test_sans_taux_rien(self):
        txt, _, _ = text(IT13, [{"year": 2027, "cut": "Coupe d'amélioration", "rate": ""}])
        self.assertNotIn("m³", txt)


class DiametreMoyen(unittest.TestCase):
    def test_dg_tiges_de_10_cm_et_plus(self):
        plots = [{"n": "1", "unit": "U1", "radius": 10, "counts": {"Chêne": {"40": 2, "5": 3}, "Charme": {"20": 2}}}]
        u = ps.synthesis(plots, None, ["U1"])["units"]["U1"]
        self.assertAlmostEqual(u["dg_cm"], ((2 * 40 ** 2 + 2 * 20 ** 2) / 4) ** 0.5, places=6)   # la classe 5 ne compte pas

    def test_sans_tige_de_10_cm_pas_de_dg(self):
        u = ps.synthesis([{"n": "1", "unit": "U1", "radius": 10, "counts": {"Chêne": {"5": 3}}}], None, ["U1"])["units"]["U1"]
        self.assertNotIn("dg_cm", u)


class SeuilPsg(unittest.TestCase):
    def note(self, ha):
        d = dossier(kind="rtg")                       # un RTG s'arrête après l'organisme : seules les règles communes
        d["parcels"][0]["surface_ha"] = ha
        return [x for x in cbps.check(d, {"fiches": [{"code": "3.1"}], "stand_types": [], "rtg": {"coops": []}})
                if "plan simple de gestion obligatoire" in x["text"]]

    def test_sous_le_seuil(self):
        (x,) = self.note("12")
        self.assertEqual(x["level"], "info")
        self.assertIn("sous le seuil de 20 ha", x["text"])
        self.assertIn("au moins 4 ha", x["text"])
        self.assertIn("CNPF", x["text"])

    def test_au_dessus_du_seuil(self):
        (x,) = self.note("25")
        self.assertEqual(x["level"], "a_verifier")
        self.assertIn("un CBPS ou un RTG ne suffit pas", x["text"])

    def test_exactement_vingt(self):
        (x,) = self.note("20")
        self.assertEqual(x["level"], "a_verifier")
        self.assertIn("à vérifier auprès du CNPF", x["text"])

    def test_note_du_redacteur_sous_dix_hectares(self):
        units = [{"code": "U", "area_declared_ha": 2.0, "stand_type_code": "T1"}]
        out = at.programme({"U": IT13}, units, DOC, None, prog_rows=[])
        self.assertIn("PSG volontaire pour une propriété d'au moins 10 ha", out["_alertes"][0])
        units[0]["area_declared_ha"] = 12.0
        self.assertNotIn("10 ha", at.programme({"U": IT13}, units, DOC, None, prog_rows=[]).get("_alertes", ("",))[0])


class EssencesDuGestionnaire(unittest.TestCase):
    ST = {"unit": "X1", "production": {
        "conseillees": ["chêne sessile (gélivures faibles)"],
        "possibles": ["chêne rouge, à limiter aux stations les moins hydromorphes (traces d'oxydation à plus de 40 cm)",
                      "douglas, idem chêne rouge", "tilleul à petites feuilles, à conserver"],
        "a_eviter": ["épicéa"]}}

    def run_check(self, fav="", intro="", objective="production ligneuse", soil=()):
        return eg.check("U", {"favour": fav, "introduce": intro}, self.ST, objective, list(soil))

    def test_phrase_du_psg_et_notes(self):
        psg, notes = self.run_check("Chênes Sessiles", "Chênes rouges d'Amérique; Pins noirs",
                                    soil=[{"rust_cm": "45"}, {"rust_cm": "40"}])
        self.assertEqual(psg, ["U : à favoriser : chênes sessiles ; à introduire : chênes rouges d'Amérique, pins noirs."])
        self.assertIn("conseillée d'après le guide (X1)", notes[0])
        self.assertIn("possible", notes[1])
        self.assertIn("nom retrouvé en partie", notes[1])
        self.assertIn("ocre-rouille dès 40 et 45 cm", notes[1])
        self.assertEqual(len(notes), 3)                  # « douglas, idem chêne rouge » ne cite pas le chêne rouge
        self.assertIn("n'est pas citée", notes[2])

    def test_mot_seul_plus_court_que_le_guide(self):
        _, notes = self.run_check(intro="Tilleul")
        self.assertIn("nom retrouvé en partie", notes[0])

    def test_a_eviter(self):
        _, notes = self.run_check(intro="épicéas")
        self.assertIn("à éviter", notes[0])
        self.assertIn("à argumenter", notes[0])

    def test_valeur_patrimoniale_sans_controle(self):
        psg, notes = self.run_check(intro="chêne", objective="valeur patrimoniale")
        self.assertTrue(psg)
        self.assertEqual(notes, [])

    def test_rien_de_saisi(self):
        self.assertEqual(self.run_check(), ([], []))


class CbpsDepuisLesItinerairesDuPsg(unittest.TestCase):
    def test_classe_et_fiche_reprises(self):
        from test_cbps import REF
        from test_g118 import RECON
        its = {"1-T1": {"classe": "FIR", "itineraire": "7.0"}, "2-T2": {"classe": "FRE", "itineraire": "1.1"},
               "2-T3": {"classe": "FRE", "itineraire": "1.1"}}
        d = cbps.blank("Bois test", year=2027)
        d["parcels"] = cbps.parcels_from_recon(RECON)
        got = cbps.from_psg(d, RECON, [], {}, REF, None, its)
        a676, a682, oa = d["parcels"]
        self.assertEqual((a682["stand_type"], a682["fiche"]), ("FR", "1.1"))   # classe SRGS commune, nom des types différent
        self.assertEqual((a676["stand_type"], a676["fiche"]), ("FI", ""))      # 7.0 : pas de fiche du CBPS
        self.assertIn("fiche 7.0", a676["commentaire"])
        self.assertEqual(got["fiches"], 1)

    def test_fiche_hors_du_type_pas_reprise(self):
        from test_cbps import REF
        from test_g118 import RECON
        its = {"1-T1": {"classe": "FIR", "itineraire": "1.1"}}            # 1.1 n'est pas une fiche du type FI
        d = cbps.blank("Bois test", year=2027)
        d["parcels"] = cbps.parcels_from_recon(RECON)
        cbps.from_psg(d, RECON, [], {}, REF, None, its)
        self.assertEqual((d["parcels"][0]["stand_type"], d["parcels"][0]["fiche"]), ("FI", ""))


if __name__ == "__main__":
    unittest.main()
