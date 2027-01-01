"""Tests de la liste de référence de la flore (lot G18). Usage : cd tooling/psg && python -m unittest test_flore_ref

Fichiers d'essai écrits à la volée (aucune lecture de data/) : quelques noms seulement, au format des fichiers réels."""
from __future__ import annotations

import json
import os
import sys
import tempfile
import unittest
from unittest import mock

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
    cfg.update({k: os.path.join(d, "absent-" + k) for k in ("eco_herb_grilles", "eco_herb_textes", "eco_ligneux", "eco_axes")})  # jamais data/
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
        self.assertEqual(len(sd["ref"][0]), 8)
        self.assertIsNone(sd["ref"][0][7])                                              # pas de fichier d'écologie : rien
        self.assertEqual((sd["eco_note"], sd["eco_axes"]), ("", None))
        g = sd["groups"][0]
        self.assertEqual((g["n"], g["label"]), (1, "stations d'essai"))
        self.assertEqual([(x["name"], x["frequent"], x["latin"]) for x in g["species"]],
                         [("lierre", True, "Hedera helix L."), ("lierre terrestre", True, "Glechoma hederacea L."),
                          ("sphaignes", False, ""), ("Oxalis acetosella", False, "Oxalis acetosella L."), ("pain de coucou", False, "")])
        self.assertEqual((sd["groups_source"], sd["groups_verified"]), ("guide d'essai, p. 1", False))

    def write_eco(self) -> None:
        d = self.tmp.name
        g = ["WWWWWW", "WWWWWW", "WDDDWW", "WDDDWW", "WDDDLW", "WLLLWW", "WWWWWW", "WWWWWW"]
        self.cfg.update({k: os.path.join(d, n) for k, n in (("eco_herb_grilles", "eg.jsonl"), ("eco_herb_textes", "et.jsonl"),
                                                             ("eco_ligneux", "el.jsonl"), ("eco_axes", "ax.json"))})
        with open(self.cfg["eco_herb_grilles"], "w", encoding="utf-8") as fh:
            fh.write(json.dumps({"fichier": "P", "page": 1, "folio": "01887", "grid": g}) + "\n"
                     + json.dumps({"fichier": "P", "page": 2, "folio": "1700", "grid": g[:7]}) + "\n")      # grille tronquée
        with open(self.cfg["eco_herb_textes"], "w", encoding="utf-8") as fh:
            fh.write(json.dumps({"folio": "1887", "light": "sciaphile", "hum": "mull", "moist": "frais", "ind": "acidiphile"}) + "\n"
                     + json.dumps({"folio": "1700", "light": "", "hum": "", "moist": "", "ind": "neutrophile"}) + "\n")
        with open(self.cfg["eco_ligneux"], "w", encoding="utf-8") as fh:
            fh.write(json.dumps({"latin": "Hedera helix L.", "grid": g, "light": "", "hum": "", "moist": "", "ind": "à large amplitude"}) + "\n"
                     + json.dumps({"latin": "Sorbus aria (L.) Crantz", "grid": None, "light": "", "hum": "", "moist": "", "ind": ""}) + "\n")
        rows = [{"code": c, "milieu_label_source": c.lower(), "species_label_source": ""} for c in ("XX", "X")] + \
               [{"code": "m", "physical_rows": ["m_haut", "m_bas"], "milieu_label_source": '"méso-philes"'}] + \
               [{"code": c, "milieu_label_source": c} for c in ("f", "h", "hh", "H")]
        with open(self.cfg["eco_axes"], "w", encoding="utf-8") as fh:
            json.dump({"fig3": {"printed_folio": "16", "rows": rows,
                                "columns": [{"code": c, "milieu_label_source": c} for c in ("AA", "A", "aa", "a", "n", "b")]}}, fh)

    def test_ecology(self):
        self.write_eco()
        ref = fr.load_reference(self.cfg)
        self.assertEqual(fr.attach_ecology(ref, self.cfg), 3)
        by = {e["latin"]: e for e in ref}
        ox = by["Oxalis acetosella L."]["eco"]
        self.assertEqual((len(ox["g"]), ox["g"][13], ox["ind"]), (48, "D", "acidiphile"))   # folio « 01887 » = 1887
        self.assertEqual(by["Rumex acetosa L."]["eco"]["g"], "")                          # grille mal formée : jamais complétée
        self.assertEqual(by["Rumex acetosa L."]["eco"]["ind"], "neutrophile")
        self.assertEqual(by["Hedera helix L."]["eco"]["src"], "ligneux et autres, première passe IA")
        self.assertIsNone(by["Sorbus aria (L.) Crantz"]["eco"])                           # fiche vide : rien de joint
        self.assertIsNone(by["Glechoma hederacea L."]["eco"])

    def test_ecology_ligneux_retenu(self):
        """Jeu retenu : l'origine écrite dans le fichier est reprise, un nom à vérifier est signalé ; jeu retenu absent
        et non configuré : repli sur la première lecture (chemins par défaut détournés vers le dossier d'essai)."""
        self.write_eco()
        g = ["WWWWWW"] * 2 + ["WDDUWW"] * 2 + ["WWWWWW"] * 4
        with open(self.cfg["eco_ligneux"], "w", encoding="utf-8") as fh:
            fh.write(json.dumps({"latin": "Hedera helix L.", "grid": g, "light": "", "hum": "", "moist": "", "ind": "",
                                 "src": "ligneux et autres, deux lectures IA (non vérifiées)",
                                 "nom_statut": "à vérifier par un botaniste (aucun choix fait)"}) + "\n")
        ref = fr.load_reference(self.cfg)
        fr.attach_ecology(ref, self.cfg)
        eco = {e["latin"]: e for e in ref}["Hedera helix L."]["eco"]
        self.assertEqual(eco["src"], "ligneux et autres, deux lectures IA (non vérifiées) ; nom à vérifier par un botaniste (aucun choix fait)")
        self.assertEqual(eco["g"][12:18], "WDDUWW")
        repli = os.path.join(self.tmp.name, "repli.jsonl")
        with open(repli, "w", encoding="utf-8") as fh:
            fh.write(json.dumps({"latin": "Hedera helix L.", "grid": g, "light": "", "hum": "", "moist": "", "ind": "x"}) + "\n")
        cfg = {k: v for k, v in self.cfg.items() if k != "eco_ligneux"}
        with mock.patch.dict(fr.DEFAULTS, {"eco_ligneux": os.path.join(self.tmp.name, "absent-retenu"), "eco_ligneux_repli": repli}):
            ref = fr.load_reference(cfg)
            fr.attach_ecology(ref, cfg)
        eco = {e["latin"]: e for e in ref}["Hedera helix L."]["eco"]
        self.assertEqual((eco["ind"], eco["src"]), ("x", "ligneux et autres, première passe IA"))
        sd = fr.screen_data(self.cfg)
        e = {x[0]: x[7] for x in sd["ref"]}
        self.assertEqual(e["Oxalis acetosella L."][1:5], ["sciaphile", "mull", "frais", "acidiphile"])
        self.assertIn("ne donne pas le sens", sd["eco_note"])
        ax = sd["eco_axes"]
        self.assertEqual([r["code"] for r in ax["rows"]], fr.ROW_CODES)
        self.assertEqual(ax["rows"][2]["milieu"], "méso-philes")
        self.assertEqual(ax["cols"][5]["code"], "b")

    def test_missing_files(self):
        os.remove(self.cfg["ligneux"])
        self.assertEqual(fr.load_reference(self.cfg), [])
        sd = fr.screen_data(self.cfg)
        self.assertFalse(sd["available"])
        self.assertEqual(sd["ref"], [])
        self.assertEqual(sd["groups"][0]["species"][0]["latin"], "")                     # liste à cocher gardée, sans nom latin
        os.remove(self.cfg["groupes"])
        self.assertEqual(fr.screen_data(self.cfg)["groups"], [])


class GroupesG75(unittest.TestCase):
    """Lot G75 : groupes indicateurs d'un guide qui imprime le nom latin à côté du nom français (Bailly 1995)."""
    GROUPS = {"groups": [
        {"n": 1, "label": "Neutroclines à large amplitude", "frequent": [], "other": ["Lierre", "Anémone des bois"],
         "latin_as_printed": ["Hedera helix L.", "Anémone nemorosa L."]},
        {"n": 2, "label": "Acidiphiles de moder", "frequent": [], "other": ["Molinie bleue"],
         "latin_as_printed": ["Molinia caerulea (L.) Mœnch"]}]}

    def test_binomial(self):
        self.assertEqual(fr.binomial("Carex pendula Huds."), "Carex pendula")
        self.assertEqual(fr.binomial("Salix x multinervis Döll"), "Salix x multinervis")
        self.assertEqual(fr.binomial("Anémone nemorosa L."), "Anémone nemorosa")
        self.assertEqual(fr.binomial("Huds."), "")

    def test_latin_fallback_in_ticklist(self):
        ref = [{"latin": "Hedera helix L.", "fr": ["Lierre grimpant"], "syn": [], "family": "", "folio": "", "part": "",
                "key": ""}]
        t = fr.ticklist(self.GROUPS, ref)
        self.assertEqual(t[0]["species"][0], {"name": "Lierre", "frequent": False, "latin": "Hedera helix L."})
        self.assertEqual(t[1]["species"][0]["latin"], "")

    def test_group_profile(self):
        recs = [{"unit": "1-T1", "species": "Lierre grimpant", "ref": "Hedera helix L."},
                {"unit": "1-T1", "species": "molinie bleue", "ref": ""},
                {"unit": "1-T1", "species": "Charme", "ref": ""},
                {"unit": "2-T2", "species": "Anémone des bois", "ref": ""}]
        p = fr.group_profile(self.GROUPS, recs)
        self.assertEqual(p["1-T1"], [("Neutroclines à large amplitude", ["Lierre grimpant"]),
                                     ("Acidiphiles de moder", ["molinie bleue"]), ("hors groupe", ["Charme"])])
        self.assertEqual(p["2-T2"], [("Neutroclines à large amplitude", ["Anémone des bois"])])
        self.assertEqual(fr.group_profile(None, recs)["2-T2"], [("hors groupe", ["Anémone des bois"])])


class CleTrophiqueG76(unittest.TestCase):
    """Lot G76 : clé des niveaux trophiques du guide : comptes d'espèces notées par question, conditions telles qu'écrites."""
    KEY = {"groups": {"AcidCli": {"label": "acidiclines", "species": ["Muguet", "Fougère mâle", "Luzule poilue", "Crin végétal"]},
                      "AcidPhi": {"label": "acidiphiles", "species": ["Fougère aigle"]}},
           "steps": [{"id": "Q4", "text": "au moins une espèce du groupe AcidCli", "flora": {"groups": ["AcidCli"], "min": 1},
                      "yes": "Q5", "no": "Q6"},
                     {"id": "Q5", "text": "au moins 4 AcidCli et pas d'AcidPhi ; humus : Mull",
                      "flora": {"groups": ["AcidCli"], "min": 4, "none_of": ["AcidPhi"]}, "yes": "R1", "no": "R2"}],
           "results": {"R1": "A", "R2": "B"}}

    def test_counts_and_exclusion(self):
        recs = [{"unit": "u", "species": n, "ref": ""} for n in ("muguet", "Fougère mâle", "Luzule poilue", "Crin végétal")]
        r = fr.key_counts(self.KEY, recs)
        self.assertEqual([(x["id"], x["flora_met"]) for x in r], [("Q4", True), ("Q5", True)])
        r = fr.key_counts(self.KEY, recs + [{"unit": "u", "species": "fougère aigle", "ref": ""}])
        self.assertEqual(r[1]["excluded"], ["Fougère aigle"])
        self.assertFalse(r[1]["flora_met"])
        self.assertEqual(fr.key_counts(None, recs), [])
        self.assertIsNone(fr.key_for_screen(None, []))


if __name__ == "__main__":
    unittest.main()
