"""Lot G162 (31/12) : défauts graves et gênants relevés par la visite des écrans."""
import json
import os
import re
import shutil
import subprocess
import unittest

PAGE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "saisie.html")


def page() -> str:
    with open(PAGE, encoding="utf-8") as f:
        return f.read()


class EnregistrementTests(unittest.TestCase):
    @unittest.skipUnless(shutil.which("node"), "node absent de ce PC")
    def test_etat_garde_jusqu_a_un_envoi_reussi(self):
        """Un échec reste affiché après un nouveau dessin et n'est pas effacé par l'envoi réussi d'un autre registre."""
        t = page()
        bloc = t[t.index("const PH_SV = {};"):t.index("function phFold(")]
        js = """
const h = (...a) => ({ a }); const $ = () => null; const document = { querySelectorAll: () => [] }; function phSaved() {}
%s
(async () => {
  const o = {}, ko = async () => { throw new Error("panne"); }, ok = async () => {};
  o.neuf = phState(false); phEdit("suivi", () => {}); o.attente = phState(false);
  o.r1 = await phSend("suivi", () => {}, ko); o.echec = phState(false); o.bandeau = !!phErrBar(); o.liste = phState(true);
  phEdit("gestion", () => {}); await phSend("gestion", () => {}, ok); o.autre = phState(false);
  phEdit("suivi", () => {}); const p = phSend("suivi", () => {}, ok); phEdit("suivi", () => {}); await p; o.pendant = phState(false);
  await phSend("suivi", () => {}, ok); o.fin = phState(false); o.fini = phErrBar();
  console.log(JSON.stringify(o));
})();""" % bloc
        r = subprocess.run(["node", "-e", js], capture_output=True, text=True, encoding="utf-8", timeout=60)
        self.assertEqual(r.returncode, 0, r.stderr)
        o = json.loads(r.stdout)
        self.assertEqual(o, {"neuf": "enregistré tout seul", "attente": "modifié · enregistrement…", "r1": False, "echec": "non enregistré",
                             "bandeau": True, "liste": "non enregistré", "autre": "non enregistré", "pendant": "modifié · enregistrement…",
                             "fin": "enregistré tout seul", "fini": None})

    def test_plus_de_mention_ecrite_en_dur(self):
        self.assertEqual(page().count('"enregistré tout seul"'), 1)


class EcranTests(unittest.TestCase):
    def test_textes_lisibles(self):
        t = page()
        self.assertIn(".rlx-list > * { flex-shrink:0; }", t)
        self.assertRegex(t, r'\.mp-layers button\[aria-pressed="true"\] \{[^}]*color:#fff !important')
        self.assertRegex(t, r"\.mp-acts button\.p \{[^}]*color:#fff !important")

    def test_devis_hors_des_depenses_reelles(self):
        t = page()
        self.assertTrue(re.search(r'const reel = L\.filter\(\(r\) => r\.status !== "devis"\).*?regHead\("Dépenses".*?, reel, add,', t, re.S))

    def test_plan_change_a_recalculer(self):
        t = page()
        self.assertIn("PL.saved || PL.stale || !plReady()", t)
        self.assertIn("options modifiées : le plan affiché est l'ancien", t)


if __name__ == "__main__":
    unittest.main()
