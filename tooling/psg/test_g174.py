"""Lot G174 (01/01/2027) : une sauvegarde se remet en place depuis l'appli (bouton « Restaurer »), sans rien effacer."""
import json
import os
import tempfile
import types
import unittest
import zipfile

import corbeille
import saisie

HERE = os.path.dirname(os.path.abspath(__file__))
PAGE = open(os.path.join(HERE, "saisie.html"), encoding="utf-8").read()


def _foret(tmp: str):
    root = os.path.join(tmp, "data")
    folder = os.path.join(root, "foret-x", "psg-2027-01-01")
    os.makedirs(os.path.join(folder, "milieu"))
    for n in ("Fiche_x_v1.xlsx", "Fiche_x_v2.xlsx", "suivi.json", "milieu/relief.json"):
        with open(os.path.join(folder, n), "w", encoding="utf-8") as fh:
            fh.write("contenu de " + n)
    with open(os.path.join(folder, "reconstruction.json"), "w", encoding="utf-8") as fh:
        json.dump({"property": {"name": "Forêt X"}}, fh)
    with open(os.path.join(folder, "nouveau.json"), "w", encoding="utf-8") as fh:
        json.dump({"training": True}, fh)
    cfg = os.path.join(folder, "saisie.json")
    with open(cfg, "w", encoding="utf-8") as fh:
        json.dump({"form": os.path.join(folder, "Fiche_x_v1.xlsx"), "build": {"--reconstruction": os.path.join(folder, "reconstruction.json")}}, fh)
    # forêt « ouverte » ailleurs : la restauration ne rouvre rien
    sv = types.SimpleNamespace(session=types.SimpleNamespace(form=os.path.join(folder, "Fiche_x_v2.xlsx"), build_args={}),
                               data_root=root, config=cfg)
    return root, folder, sv


def _contenu(folder: str) -> dict:
    out = {}
    for r, _, fs in os.walk(folder):
        for n in fs:
            with open(os.path.join(r, n), "rb") as fh:
                out[os.path.relpath(os.path.join(r, n), folder).replace(os.sep, "/")] = fh.read()
    return out


class RestaurationTests(unittest.TestCase):
    def test_dossier_en_place_mis_a_la_corbeille_puis_remis_comme_a_la_sauvegarde(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root, folder, sv = _foret(tmp)
            avant = _contenu(folder)
            name = saisie.backup_make(sv, {"mode": "complet"})["name"]
            with open(os.path.join(folder, "suivi.json"), "w", encoding="utf-8") as fh:
                fh.write("abîmé après la sauvegarde")
            with open(os.path.join(folder, "ajout.txt"), "w", encoding="utf-8") as fh:
                fh.write("fait après la sauvegarde")
            sv.config = ""                                            # une autre forêt est ouverte
            r = saisie.backup_restore(sv, {"name": name})
            self.assertEqual(_contenu(folder), avant)                 # tout est revenu, rien de plus
            self.assertEqual((r["property"], r["files"], r["current"]), ("Forêt X", len(avant), False))
            gardes = _contenu(os.path.join(corbeille.folder(root), r["trashed"], "contenu"))
            self.assertEqual(gardes["ajout.txt"], "fait après la sauvegarde".encode())      # l'ancien dossier n'est pas effacé
            self.assertEqual(gardes["suivi.json"], "abîmé après la sauvegarde".encode())
            liste = saisie.nv.load_list(os.path.join(root, "psg-liste.json"))
            self.assertEqual([(x["property"], x["training"]) for x in liste], [("Forêt X", True)])   # de nouveau dans la liste
            self.assertEqual(liste[0]["config"], r["config"])
            self.assertFalse(os.path.exists(folder + ".restauration"))

    def test_dossier_disparu_remis_et_inscrit_une_seule_fois(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root, folder, sv = _foret(tmp)
            avant = _contenu(folder)
            name = saisie.backup_make(sv, {})["name"]                
            os.rename(os.path.dirname(folder), os.path.join(tmp, "parti"))
            sv.config = ""
            r = saisie.backup_restore(sv, {"name": name})
            self.assertEqual(r["trashed"], "")
            self.assertEqual(_contenu(folder), avant)
            with self.assertRaises(saisie.InputError):                 # sauvegarde inconnue
                saisie.backup_restore(sv, {"name": "autre.zip"})
            saisie.backup_restore(sv, {"name": name})                  # une seconde fois : l'existant part à la corbeille
            self.assertEqual(len(saisie.nv.load_list(os.path.join(root, "psg-liste.json"))), 1)
            self.assertEqual(len(corbeille.listing(root)), 1)

    def test_refus_sans_rien_changer(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root, folder, sv = _foret(tmp)
            avant = _contenu(folder)
            bk = os.path.join(root, "sauvegardes")
            os.makedirs(bk)
            cas = {"ailleurs.zip": {"../../dehors.txt": "x", "foret-x/psg-2027-01-01/saisie.json": "{}"},
                   "deux.zip": {"a/b/saisie.json": "{}", "c/d/saisie.json": "{}"},
                   "sans-config.zip": {"foret-x/psg-2027-01-01/suivi.json": "{}"},
                   "corbeille.zip": {"corbeille/x/saisie.json": "{}"},
                   "plat.zip": {"saisie.json": "{}"}}
            for nom, fichiers in cas.items():
                with zipfile.ZipFile(os.path.join(bk, nom), "w") as z:
                    for k, v in fichiers.items():
                        z.writestr(k, v)
            with open(os.path.join(bk, "faux.zip"), "w", encoding="utf-8") as fh:
                fh.write("pas un zip")
            for nom in list(cas) + ["faux.zip", "absent.zip", "../psg-liste.json", "", "x/../faux.zip"]:
                with self.assertRaises(saisie.InputError, msg=nom):
                    saisie.backup_restore(sv, {"name": nom})
            self.assertEqual(_contenu(folder), avant)
            self.assertFalse(os.path.exists(os.path.join(tmp, "dehors.txt")))
            self.assertFalse(os.path.exists(corbeille.folder(root)))

    def test_bouton_dans_la_page_avec_confirmation(self) -> None:
        self.assertIn('api("/api/sauvegardes/restaurer", { name: x.name })', PAGE)
        bloc = PAGE.split("const back = async (x) => {", 1)[1].split("};", 1)[0]
        self.assertIn("confirm(", bloc)
        self.assertIn("n'est pas effacé", bloc)
        self.assertLess(bloc.index("confirm("), bloc.index("/api/sauvegardes/restaurer"))   # on demande avant d'agir


if __name__ == "__main__":
    unittest.main()
