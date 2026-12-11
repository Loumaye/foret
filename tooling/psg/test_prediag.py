"""Tests du pré-diagnostic des stations à distance (lot PSG-G13). Bibliothèque standard uniquement.

  python -m unittest test_prediag      (depuis tooling/psg)
"""
from __future__ import annotations

import copy
import json
import os
import shutil
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import prediag as p  # noqa: E402
import terrain  # noqa: E402
from build_psg_docx import write_docx  # noqa: E402
from test_build_psg_docx import paragraphs  # noqa: E402

MAN = {"property": "Forêt d'essai", "period": "2026-2045",
       "units_list": [{"code": "1-T1", "stand": "Chênaie", "area": "1,00"}, {"code": "1-T2", "stand": "Taillis", "area": "2,00"}]}
GUIDE = {"guide": "fr-stations-essai", "file": "guide.pdf", "units": [{"unit": i, "title": f"unité {i}"} for i in range(1, 14)]}
SOIL = [{"unit": "1-T1", "date": "2024-03-30", "sounding": "s1", "depth": "45", "rust_cm": "", "grey_cm": "", "row": "4"},
        {"unit": "1-T2 ou 1-T1", "date": "2024-03-30", "sounding": "s2", "depth": "100", "rust_cm": "55", "grey_cm": "55", "row": "5"},
        {"unit": "1-T2", "date": "2024-03-30", "sounding": "s3", "depth": "80", "rust_cm": "40", "grey_cm": "", "row": "6"},
        {"unit": "1-T2", "date": "2024-03-30", "sounding": "s4", "depth": "33", "rust_cm": "", "grey_cm": "", "row": "7"},
        {"unit": "1-T1", "date": "2024-03-30", "sounding": "s5", "depth": "70", "rust_cm": "", "grey_cm": "", "row": "8"}]
FLORA = [{"unit": "1-T1", "date": "2024-03-30", "species": "chêne", "row": "4"},
         {"unit": "1-T1 ou 1-T2", "date": "2024-03-30", "species": "merisier", "row": "5"}]
ALT = {"units": [5, 6], "criterion": "altitude_sous_500m"}


def unit(excluded, possible=None, probable=None):
    ex = {n for e in excluded for n in e["units"]}
    return {"possible": possible if possible is not None else sorted(set(range(1, 14)) - ex), "probable": probable or [],
            "excluded": excluded, "hints": [{"text": "indice", "source": "source"}], "observe": ["flore"], "priority": "flore"}


def props(**units):
    return {"schema": p.SCHEMA, "guide": GUIDE["guide"], "read_mode": "lecture IA, non vérifiée", "verified_by_user": False,
            "written_at": "2026-12-11", "units": units}


class PsgG13(unittest.TestCase):
    def setUp(self) -> None:
        self.d = tempfile.mkdtemp()
        self.facts = p.unit_facts(MAN, {"1-T1": [], "1-T2": []}, None, {"alt_max": 497.33, "alt_min": 401.0}, None,
                                  {"unites": [{"unite": "1-T1", "status": "COMPUTED", "hdom_lidar": 21.5}]}, SOIL, FLORA)

    def tearDown(self) -> None:
        shutil.rmtree(self.d, ignore_errors=True)

    def ok_props(self) -> dict:
        return copy.deepcopy(props(**{"1-T1": unit([ALT, {"units": [12], "criterion": "sol_plus_de_30cm", "sounding": "s1"},
                                      {"units": [9, 13], "criterion": "pas_de_taches_avant_50cm", "sounding": "s5"}],
                                     probable=[10]),
                        "1-T2": unit([ALT, {"units": [7, 8, 10, 11, 12], "criterion": "taches_avant_50cm", "sounding": "s3"}])}))

    def test_pg51_faits_par_unite(self) -> None:
        u1, u2 = self.facts["units"]["1-T1"], self.facts["units"]["1-T2"]
        self.assertEqual([(s["sounding"], s["certain"]) for s in u1["soil"]], [("s1", True), ("s2", False), ("s5", True)])
        self.assertEqual([(s["sounding"], s["certain"]) for s in u2["soil"]], [("s2", False), ("s3", True), ("s4", True)])
        self.assertEqual(u1["soil"][1]["unit"], "1-T1 ou 1-T2")
        self.assertEqual(u1["flora"], ["chêne", "merisier"])
        self.assertEqual((u1["hdom_lidar"], u2["hdom_lidar"]), (21.5, None))
        self.assertEqual(self.facts["property"]["alt_max_propriete"], 497.33)
        with self.assertRaises(SystemExit):
            p.unit_facts(MAN, {"1-T1": []}, None, None, None, None, [], [])        # contour manquant

    def test_pg52_propositions_conformes(self) -> None:
        self.assertEqual(p.check_proposals(self.ok_props(), self.facts, GUIDE), [])

    def test_pg53_propositions_refusees(self) -> None:
        def errs(mut) -> list[str]:
            pr = self.ok_props()
            mut(pr)
            return p.check_proposals(pr, self.facts, GUIDE)

        self.assertIn("1-T2 : unité de gestion absente des propositions", errs(lambda pr: pr["units"].pop("1-T2")))
        self.assertTrue(any("doit être soit possible, soit écartée" in e for e in errs(lambda pr: pr["units"]["1-T1"]["possible"].remove(1))))
        self.assertTrue(any("doit être soit possible, soit écartée" in e for e in errs(lambda pr: pr["units"]["1-T1"]["possible"].append(5))))
        self.assertTrue(any("doit être soit possible, soit écartée" in e for e in errs(lambda pr: pr["units"]["1-T1"]["possible"].append(14))))
        self.assertIn("9-T9 : unité de gestion inconnue", errs(lambda pr: pr["units"].update({"9-T9": unit([ALT])})))
        self.assertTrue(any("introuvable" in e for e in errs(lambda pr: pr["units"]["1-T1"]["excluded"][1].pop("sounding"))))
        self.assertTrue(any("hors de la liste fermée" in e for e in errs(lambda pr: pr["units"]["1-T1"]["excluded"].append(
            {"units": [], "criterion": "hauteur_lidar"}))))
        self.assertTrue(any("ne peut écarter que [5, 6]" in e for e in errs(lambda pr: pr["units"]["1-T1"]["excluded"][0].update(
            units=[4, 5, 6]))))
        self.assertTrue(any("pas dans les possibles" in e for e in errs(lambda pr: pr["units"]["1-T1"].update(probable=[12]))))
        self.assertTrue(any("indice sans texte ou sans source" in e for e in errs(lambda pr: pr["units"]["1-T1"].update(
            hints=[{"text": "x", "source": ""}]))))
        self.assertTrue(any("priorité" in e for e in errs(lambda pr: pr["units"]["1-T1"].update(priority=""))))
        self.assertTrue(any("lecture IA" in e for e in errs(lambda pr: pr.update(verified_by_user=True))))
        self.assertTrue(any("guide" in e for e in errs(lambda pr: pr.update(guide="autre"))))

    def test_pg54_exclusions_chiffrees_relues_dans_les_faits(self) -> None:
        def one(unit_code: str, crit: str, sounding: str | None, units: list[int]) -> list[str]:
            pr = self.ok_props()
            u = pr["units"][unit_code]
            u["excluded"] = [ALT, {"units": units, "criterion": crit, "sounding": sounding}]
            u["possible"] = sorted(set(range(1, 14)) - {5, 6} - set(units))
            u["probable"] = []
            return p.check_proposals(pr, self.facts, GUIDE)

        # relevé rattaché à « 1-T1 ou 1-T2 » : n'écarte rien
        e = one("1-T1", "sol_plus_de_30cm", "s2", [12])
        self.assertTrue(any("unité incertaine, il n'écarte rien" in x for x in e), e)
        # 33 cm : à moins de l'incertitude de lecture (± 5) du seuil de 30 cm
        e = one("1-T2", "sol_plus_de_30cm", "s4", [12])
        self.assertTrue(any("non démontré (valeur 33, seuil 30, incertitude 5)" in x for x in e), e)
        # sondage arrêté à 45 cm sans taches : ne prouve pas l'absence de taches avant 50 cm
        e = one("1-T1", "pas_de_taches_avant_50cm", "s1", [9, 13])
        self.assertTrue(any("non démontré (valeur 45, seuil 50" in x for x in e), e)
        # pas de taches notées : le critère « taches avant 50 cm » est inutilisable
        e = one("1-T1", "taches_avant_50cm", "s5", [7, 8, 10, 11, 12])
        self.assertTrue(any("aucune tache notée" in x for x in e), e)
        # sondage inconnu
        e = one("1-T1", "sol_plus_de_30cm", "s9", [12])
        self.assertTrue(any("introuvable" in x for x in e), e)
        # altitude : relue dans les faits ; au-dessus du seuil, refus
        f2 = copy.deepcopy(self.facts)
        f2["property"]["alt_max_propriete"] = 612.0
        self.assertTrue(any("non démontré (valeur 612, seuil 500" in x for x in p.check_proposals(self.ok_props(), f2, GUIDE)))

    def test_pg55_document_et_fiche_de_terrain(self) -> None:
        pr = self.ok_props()
        out = os.path.join(self.d, "prediag.docx")
        write_docx(p.build_doc(MAN, self.facts, pr, GUIDE, {"propositions": "propositions.json, sha256 abc"}), out)
        text = [t for _, t in paragraphs(out)]
        joined = "\n".join(text)
        self.assertIn("LECTURE IA, NON VÉRIFIÉE", joined)
        self.assertIn("hors de son aire de validité écrite (décision DC3-01 du rédacteur)", joined)
        self.assertIn("il ne détermine aucune station", joined)
        self.assertIn("L'unité 12 écartée (clé, p. 21 ; valeur 45, sondage s1) : sol de plus de 30 cm", joined)
        self.assertIn("Les unités 5 et 6 écartées (clé, p. 20 ; valeur 497) : altitude", joined)
        self.assertIn("sondage s2 (30 mars 2024, unité incertaine « 1-T1 ou 1-T2 »)", joined)
        self.assertIn("Le module flore est très loin d'être terminé", joined)
        out2 = os.path.join(self.d, "prediag2.docx")
        write_docx(p.build_doc(MAN, self.facts, pr, GUIDE, {"propositions": "propositions.json, sha256 abc"}), out2)
        self.assertEqual(open(out, "rb").read(), open(out2, "rb").read())                  # identique à l'octet
        # fiche de terrain : une ligne par unité avec --prediag, rien sinon
        doc, summ = terrain.build_sheets(MAN, prediag={"propositions": pr})
        tp = os.path.join(self.d, "terrain.docx")
        write_docx(doc, tp)
        tt = "\n".join(t for _, t in paragraphs(tp))
        self.assertEqual(summ["prediag_units"], 2)
        self.assertIn("station : à attribuer après la visite ; pré-diagnostic à distance (lecture IA, non vérifiée) : plus "
                      "probables 10, écartées 5, 6, 9, 12 et 13.\nÀ observer en priorité : flore.", tt)
        self.assertIn("aucune unité plus probable, écartées 5, 6, 7, 8, 10, 11 et 12.", tt)
        self.assertEqual(tt.count("Autre espèce"), 2)
        doc0, summ0 = terrain.build_sheets(MAN)
        tp0 = os.path.join(self.d, "terrain0.docx")
        write_docx(doc0, tp0)
        self.assertEqual(summ0["prediag_units"], 0)
        t0 = "\n".join(t for _, t in paragraphs(tp0))
        self.assertNotIn("pré-diagnostic", t0.lower())
        self.assertNotIn("À observer en priorité", t0)


if __name__ == "__main__":
    unittest.main()
