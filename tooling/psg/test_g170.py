"""Lot G170 (01/01/2027) : textes du PSG. Ordre des essences stable, questions sans parler de l'application."""
import json
import os
import subprocess
import sys
import unittest

import build_psg_docx as b

HERE = os.path.dirname(os.path.abspath(__file__))

# Deux essences à égalité de surface terrière : leur ordre suivait le parcours d'un ensemble, qui change d'une
# production à l'autre (PYTHONHASHSEED). Le script est lancé avec plusieurs graines.
SCRIPT = """
import json, placettes_synthese as ps, auto_texte as at
plan = {"radius_m": 10.0, "strata": []}
plots = [{"n": "1", "unit": "U1", "plan": "", "counts": {"Hêtre": {"40": 1}, "Chêne": {"40": 1}, "Alisier": {"40": 1},
                                                          "Tremble": {"30": 1}}}]
s = ps.synthesis(plots, plan, ["U1"])
import sys
sys.stdout.reconfigure(encoding="utf-8")
print(json.dumps([list(s["units"]["U1"]["composition_g"]), ps.text_43(s, {})[0]], ensure_ascii=False))
"""


class OrdreEssences(unittest.TestCase):
    def test_ex_aequo_par_nom_quelle_que_soit_la_graine(self):
        outs = set()
        for seed in ("0", "1", "2", "3", "7", "42"):
            env = dict(os.environ, PYTHONHASHSEED=seed, PYTHONIOENCODING="utf-8")
            p = subprocess.run([sys.executable, "-"], input=SCRIPT, cwd=HERE, env=env, capture_output=True, text=True,
                               encoding="utf-8")
            self.assertEqual(p.returncode, 0, p.stderr[-2000:])
            outs.add(p.stdout.strip())
        self.assertEqual(len(outs), 1, outs)
        order = json.loads(outs.pop())[0]
        self.assertEqual(order, ["Alisier", "Chêne", "Hêtre", "Tremble"])

    def test_tri_des_essences_du_brouillon(self):
        r = b.stand_prose({}, [("U1", {"composition_g": {"Hêtre": 0.4, "Chêne": 0.4, "Tremble": 0.2}, "categories_g": {}})], {})
        self.assertLess(r.index("chêne"), r.index("hêtre"))


class Questions(unittest.TestCase):
    def test_questions_sans_limites_de_l_application(self):
        """Les questions « À COMPLÉTER » s'impriment dans le PSG : ce que l'application ne fait pas va aux notes."""
        with open(os.path.join(HERE, "build_psg_docx.py"), encoding="utf-8") as f:
            t = f.read()
        for x in ("ne choisit pas et ne corrige pas", "restent bloqués par les droits", "(le module flore n'est pas terminé)",
                  "(non enregistrée)", "non encore construit", "sources non interrogées", "unité(s) sur"):
            self.assertNotIn(x, t)
        for x in ("Rubrique 2.2 : l'application ne choisit pas la station", "Rubrique 2.3 : les méthodes pédologiques",
                  "Rubrique 4.3 : l'application ne pose pas de diagnostic", "traitement à choisir pour"):
            self.assertIn(x, t)

    def test_region_a_faire(self):
        with open(os.path.join(HERE, "region_forestiere.py"), encoding="utf-8") as f:
            t = f.read()
        self.assertNotIn("non déterminée par l'application", t)
        self.assertNotIn("non reprise par l'application", t)
        self.assertNotIn("commune(s)", t)


if __name__ == "__main__":
    unittest.main()
