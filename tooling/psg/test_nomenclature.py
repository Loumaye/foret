"""Tests du classement dans la nomenclature du formulaire (lot PSG-G14, rubrique 4.4). Bibliothèque standard uniquement.

  python -m unittest test_nomenclature      (depuis tooling/psg)
"""
from __future__ import annotations

import copy
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_psg_docx as g  # noqa: E402
import nomenclature as nm  # noqa: E402
from test_build_psg_docx import check_docx, paragraphs, write_fixture  # noqa: E402

ITINS = {"1-T1": {"classe": "FRE"}, "1-T2": {"classe": "TAS/TAF"}}
HEIGHTS = {"source": {}, "unites": [{"unite": "1-T1", "status": "COMPUTED", "surface_ha": 2.01, "hdom_lidar": 15.04,
                                     "carres_10m": 180, "mediane": 11.26}]}


def classement(**over) -> dict:
    c = {"schema": nm.SCHEMA, "form_sha256": nm.FORM["sha256"], "read_mode": "lecture IA, non vérifiée",
         "written_at": "2026-12-11", "validation": None,
         "units": {"1-T1": {"row": "ff_reg", "sources": ["classe FRE déclarée", "type de chêne"]},
                   "1-T2": {"row": "taillis_simple", "exploitable": False, "sources": ["classe TAS/TAF déclarée"],
                            "note": "aucune coupe programmée"}}}
    c.update(over)
    return copy.deepcopy(c)


class PsgG14(unittest.TestCase):
    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.d = self.tmp.name
        rp, db = write_fixture(self.d)
        self.recon = json.load(open(rp, encoding="utf-8"))
        self.inv = g.load_inventory(db)
        self.units = self.recon["units"]

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def test_pg56_classement_refuse(self) -> None:
        self.assertEqual(nm.check(classement(), self.units, ITINS), [])

        def errs(mut, itins=ITINS) -> list[str]:
            c = classement()
            mut(c)
            return nm.check(c, self.units, itins)

        self.assertIn("1-T2 : unité de gestion absente du classement", errs(lambda c: c["units"].pop("1-T2")))
        self.assertIn("9-T9 : unité de gestion inconnue", errs(lambda c: c["units"].update({"9-T9": {"row": "accrus"}})))
        self.assertTrue(any("hors de la liste du formulaire" in e for e in errs(lambda c: c["units"]["1-T1"].update(row="futaie"))))
        e = errs(lambda c: c["units"]["1-T1"].update(row="mft", exploitable=True))
        self.assertTrue(any("« Mélange futaie taillis » incohérent avec la classe SRGS déclarée FRE" in x for x in e), e)
        self.assertTrue(any("classe SRGS du peuplement actuel absente" in x
                            for x in errs(lambda c: None, {"1-T1": {"classe": ""}, "1-T2": ITINS["1-T2"]})))
        self.assertTrue(any("exploitable ou non" in x for x in errs(lambda c: c["units"]["1-T2"].pop("exploitable"))))
        self.assertTrue(any("exploitable ou non" in x for x in errs(lambda c: c["units"]["1-T2"].update(exploitable="oui"))))
        self.assertTrue(any("sans objet" in x for x in errs(lambda c: c["units"]["1-T1"].update(exploitable=True))))
        self.assertTrue(any("lue sur le LiDAR" in x for x in errs(lambda c: c["units"]["1-T1"].update(classe_hauteur="plus de 15 m"))))
        self.assertTrue(any("source du classement absente" in x for x in errs(lambda c: c["units"]["1-T1"].update(sources=[" "]))))
        self.assertTrue(any("lecture IA" in x for x in errs(lambda c: c.update(read_mode="validé"))))
        self.assertTrue(any("empreinte du formulaire" in x for x in errs(lambda c: c.update(form_sha256="0" * 64))))
        self.assertTrue(any("validation incomplète" in x for x in errs(lambda c: c.update(validation={"by": "propriétaire"}))))

    def test_pg57_classe_de_hauteur_lue_sur_le_lidar(self) -> None:
        e = nm.classify(classement(), self.units, HEIGHTS, g.height_class)
        self.assertEqual([(x["label"], x["sub"], x["motif"]) for x in e],
                         [("Futaie feuillue régulière", "10 à 15 m de hauteur totale", ""),
                          ("Taillis simple", "non exploitable", "")])
        e = nm.classify(classement(), self.units, None, g.height_class)
        self.assertEqual(e[0]["motif"], "classe de hauteur non évaluable (pas de hauteur LiDAR mesurée)")
        c = classement()
        c["units"]["1-T2"] = {"row": "conv_reg", "sources": ["s"]}
        self.assertEqual(nm.classify(c, self.units, HEIGHTS, g.height_class)[1]["sub"], "")

    def build(self, cls: dict | None, name: str) -> tuple[str, dict]:
        doc, man = g.build(copy.deepcopy(self.recon), self.inv, [], {}, itineraries=ITINS, heights=HEIGHTS, classement=cls)
        out = os.path.join(self.d, name)
        g.write_docx(doc, out)
        return out, man

    def test_pg58_proposition_non_validee_dans_la_rubrique_4_4(self) -> None:
        out, man = self.build(classement(_file="classement.json", _sha256="ab" * 32), "p58.docx")
        ps = paragraphs(out)
        joined = "\n".join(t for _, t in ps)
        cells = [t for st, t in ps if st == "Tableau"]
        self.assertIn("Proposition de classement de l'assistant (lecture IA, non vérifiée), à valider par le rédacteur.", joined)
        i = cells.index("Type (formulaire) \\ parcelle")
        self.assertEqual(cells[i:i + 12], ["Type (formulaire) \\ parcelle", "1", "Total",
                                           "Taillis simple, non exploitable", "1,50", "1,50",
                                           "Futaie feuillue régulière, 10 à 15 m de hauteur totale", "2,00", "2,00",
                                           "Total", "3,50", "3,50"])
        j = cells.index("Sources du classement")
        self.assertEqual(cells[j + 7:j + 11], ["Taillis", "TAS/TAF", "Taillis simple, non exploitable",
                                               "classe TAS/TAF déclarée ; aucune coupe programmée"])
        self.assertIn("Les autres lignes du formulaire, dont celles de la typologie des peuplements à chênes prépondérants "
                      "(non utilisée ici), restent sans surface.", joined)                       # lot G57 : allégé
        self.assertIn("classement : classement.json (sha256 abababababab, lecture IA, non vérifiée, 2026-12-11)", joined)
        self.assertEqual(man["nomenclature"]["rows"], {"Taillis simple, non exploitable": 1.5,
                                                       "Futaie feuillue régulière, 10 à 15 m de hauteur totale": 2.0})
        self.assertFalse(man["nomenclature"]["validated"])
        q = [v["question"] for k, v in man["questions"].items() if v["rubric"] == "4.4"]
        self.assertEqual(q, ["valider le classement proposé ci-dessus dans la nomenclature du formulaire (proposition de "
                             "l'assistant, lecture IA, non vérifiée)"])
        self.assertEqual(man["rubrics"]["4.4"], "partiel")
        self.assertEqual(check_docx(out, man), [])
        out2, _ = self.build(classement(_file="classement.json", _sha256="ab" * 32), "p58b.docx")
        self.assertEqual(open(out, "rb").read(), open(out2, "rb").read())
        # classement refusé : pas de brouillon
        bad = classement()
        bad["units"]["1-T1"]["row"] = "accrus"
        with self.assertRaises(SystemExit) as cm:
            self.build(bad, "p58c.docx")
        self.assertIn("incohérent avec la classe SRGS déclarée FRE", str(cm.exception))

    def test_pg59_classement_valide_et_brouillon_sans_option(self) -> None:
        out, man = self.build(classement(validation={"by": "le propriétaire", "at": "2026-12-11",
                                                     "ref": "message du 11/12 à 16 h"}), "p59.docx")
        joined = "\n".join(t for _, t in paragraphs(out))
        self.assertIn("Classement validé par le propriétaire le 11 décembre 2026.", joined)
        # lot G175 : la référence du message est une note pour le rédacteur (second fichier dans le PSG à déposer)
        self.assertIn("validation du classement dans la nomenclature : message du 11/12 à 16 h.", joined)
        self.assertNotIn("Proposition de classement", joined)
        self.assertEqual([k for k, v in man["questions"].items() if v["rubric"] == "4.4"], [])
        self.assertEqual(man["rubrics"]["4.4"], "rempli")
        # sans classement : rubrique et manifeste comme avant
        out0, man0 = self.build(None, "p59b.docx")
        j0 = "\n".join(t for _, t in paragraphs(out0))
        self.assertNotIn("nomenclature du formulaire (tableau", j0)
        self.assertEqual(man0["nomenclature"], {})
        self.assertIn("classement des types dans la nomenclature du formulaire", man0["questions"]["4.4-1"]["question"])


if __name__ == "__main__":
    unittest.main()
