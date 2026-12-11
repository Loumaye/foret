"""Tests de la liste de référence de la flore (lot G18). Usage : cd tooling/psg && python -m unittest test_flore_ref

Fichiers d'essai écrits à la volée (aucune lecture de data/) : quelques noms seulement, au format des fichiers réels."""
from __future__ import annotations

import json
import os
import sys
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import flore_ref as fr  # noqa: E402

LIGNEUX_HEAD = "fichier\tpage\tfolio\tfolio_lisible\tfamille\tgenre\tnom_latin_tel_qu_ecrit\tnoms_francais\tnote"


def write_flore(d: str) -> dict:
    """Écrit les quatre fichiers d'essai et renvoie la configuration « flore » correspondante (chemins absolus)."""
    herb = [
        {"source": {"printed_folio": "1887"}, "taxon": {"name_as_written": "Oxalis acetosella L.", "family_as_written": "OXALIDACÉES"},
         "synonyms": []},
        {"source": {"printed_folio": "01950"}, "taxon": {"name_as_written": "Glechoma hederacea L.", "family_as_written": "LAMIACÉES"},
         "synonyms": [{"name_as_written": "Nepeta glechoma Benth."}]},
        {"source": {"printed_folio": "1700"}, "taxon": {"name_as_written": "Rumex acetosa L.", "family_as_written": "POLYGONACÉES"},
         "synonyms": []},
    ]
    cfg = {k: os.path.join(d, n) for k, n in (("herbacees", "h.jsonl"), ("noms_herb", "h.tsv"), ("ligneux", "l.tsv"), ("groupes", "g.json"))}
    with open(cfg["herbacees"], "w", encoding="utf-8") as fh:
        fh.write("\n".join(json.dumps(r, ensure_ascii=False) for r in herb) + "\n")
    with open(cfg["noms_herb"], "w", encoding="utf-8") as fh:
        fh.write("folio\tnoms_francais\tsynonymes\tlisible\tnote\n"
                 "1887\tOxalis petite oseille, Pain de coucou\t\toui\t\n"
                 "1950\tLierre terrestre, Gléchome [Lierre terrestre]\tGlechoma hirsuta = G. hederacea var. major\toui\t\n"
                 "1700\tOseille des prés, Pain de coucou\t\toui\t\n")
    with open(cfg["ligneux"], "w", encoding="utf-8") as fh:
        fh.write(LIGNEUX_HEAD + "\n"
                 "a.pdf\t1\t300\toui\tARALIACÉES\tHEDERA\tHedera helix L.\tLierre, Lierre grimpant\t\n"
                 "a.pdf\t2\t301\toui\tROSACÉES\tSORBUS\tSorbus aria (L.) Crantz [Allouchier] = Pyrus aria L.\tAlisier blanc\t\n"
                 "a.pdf\t3\t302\tpartiel\t\t\t\t\tpage sans fiche\n"
                 "b.pdf\t9\t300\toui\tARALIACÉES\tHEDERA\tHedera helix L.\tLierre\tdoublon photographié deux fois\n")
    with open(cfg["groupes"], "w", encoding="utf-8") as fh:
        json.dump({"source": "guide d'essai, p. 1", "read_mode": "lecture IA", "verified_by_user": False,
                   "groups": [{"n": 1, "label": "stations d'essai", "frequent": ["lierre", "lierre terrestre"],
                               "other": ["sphaignes", "Oxalis acetosella", "pain de coucou"]}]}, fh, ensure_ascii=False)
    return cfg


class FloreRefTests(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.cfg = write_flore(self.tmp.name)

    def tearDown(self):
        self.tmp.cleanup()

    def test_fold_and_split(self):
        self.assertEqual(fr.fold("  Œillet  des Chartreux"), "oeillet des chartreux")
        self.assertEqual(fr.fold("Géranium herbe-à-Robert"), "geranium herbe a robert")
        self.assertEqual(fr.fold("Pied-d’alouette"), "pied d alouette")
        self.assertEqual(fr.split_names("Marjolaine [bâtarde, vivace], Origan"), ["Marjolaine [bâtarde, vivace]", "Origan"])

    def test_load_reference(self):
        ref = fr.load_reference(self.cfg)
        self.assertEqual(len(ref), 5)                                                  # 3 herbacées + 2 ligneux (ligne vide et doublon écartés)
        by = {e["latin"]: e for e in ref}
        self.assertIn("Sorbus aria (L.) Crantz", by)                                   # nom latin sans la partie entre crochets
        self.assertEqual(by["Sorbus aria (L.) Crantz"]["syn"], ["Pyrus aria L."])
        self.assertEqual(by["Glechoma hederacea L."]["folio"], "1950")                 # zéros de tête retirés
        self.assertEqual(by["Glechoma hederacea L."]["syn"], ["Nepeta glechoma Benth.", "Glechoma hirsuta", "G. hederacea var. major"])
        self.assertEqual(by["Hedera helix L."]["part"], "ligneux et autres")
        self.assertEqual(by["Oxalis acetosella L."]["part"], "herbacées")
        self.assertIn("pain de coucou", by["Oxalis acetosella L."]["key"])
        self.assertEqual([e["fr"][0] for e in ref][0], "Alisier blanc")                 # rangée par premier nom français

    def test_find_never_guesses(self):
        ref = fr.load_reference(self.cfg)
        self.assertEqual(fr.find("lierre", ref)["latin"], "Hedera helix L.")
        self.assertEqual(fr.find("Lierre-terrestre", ref)["latin"], "Glechoma hederacea L.")
        self.assertEqual(fr.find("gléchome", ref)["latin"], "Glechoma hederacea L.")    # nom sans la partie entre crochets
        self.assertEqual(fr.find("oxalis acetosella", ref)["latin"], "Oxalis acetosella L.")  # nom latin sans auteur
        self.assertIsNone(fr.find("pain de coucou", ref))                               # deux espèces : pas de choix arbitraire
        self.assertIsNone(fr.find("sphaignes", ref))
        self.assertIsNone(fr.find("oseille", ref))                                      # pas de correspondance partielle

    def test_screen_data(self):
        sd = fr.screen_data(self.cfg)
        self.assertTrue(sd["available"])
        self.assertIn("lecture IA, non vérifiée", sd["note"])
        self.assertEqual(len(sd["ref"]), 5)
        self.assertEqual(len(sd["ref"][0]), 7)
        g = sd["groups"][0]
        self.assertEqual((g["n"], g["label"]), (1, "stations d'essai"))
        self.assertEqual([(x["name"], x["frequent"], x["latin"]) for x in g["species"]],
                         [("lierre", True, "Hedera helix L."), ("lierre terrestre", True, "Glechoma hederacea L."),
                          ("sphaignes", False, ""), ("Oxalis acetosella", False, "Oxalis acetosella L."), ("pain de coucou", False, "")])
        self.assertEqual((sd["groups_source"], sd["groups_verified"]), ("guide d'essai, p. 1", False))

    def test_missing_files(self):
        os.remove(self.cfg["ligneux"])
        self.assertEqual(fr.load_reference(self.cfg), [])
        sd = fr.screen_data(self.cfg)
        self.assertFalse(sd["available"])
        self.assertEqual(sd["ref"], [])
        self.assertEqual(sd["groups"][0]["species"][0]["latin"], "")                     # liste à cocher gardée, sans nom latin
        os.remove(self.cfg["groupes"])
        self.assertEqual(fr.screen_data(self.cfg)["groups"], [])


if __name__ == "__main__":
    unittest.main()
