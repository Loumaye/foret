"""Lot G175 : PSG Word allégé. Tableaux regroupés, observations longues en notes, traces de travail hors du texte imprimé."""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_psg_docx as g  # noqa: E402


class AllegementG175(unittest.TestCase):
    def test_accord_du_proprietaire_sorti_du_texte(self):
        txt, found = g.split_agreement("ancien PSG p. 18 ; accord du propriétaire du 10/12 (23 h 15) ; taux 20 % ; "
                                       "accord du propriétaire du 10/12 (23 h 15)")
        self.assertEqual(txt, "ancien PSG p. 18 ; taux 20 %")
        self.assertEqual(found, ["accord du propriétaire du 10/12 (23 h 15)"] * 2)

    def test_observation_sans_accord_inchangee(self):
        self.assertEqual(g.split_agreement("ancien PSG p. 19"), ("ancien PSG p. 19", []))
        self.assertEqual(g.split_agreement(""), ("", []))

    def test_observation_longue_en_note_meme_unique(self):
        long, mid = "x" * 95, "y" * 70
        notes = {}
        cell = g.obs_noter([long, mid, mid, "court", "court"], notes, min_rep=2, long_len=90)
        self.assertEqual(cell(long), "note 1")
        self.assertEqual(cell(mid), "note 2")
        self.assertEqual(cell("court"), "court")
        self.assertEqual(notes, {long: 1, mid: 2})          # le texte entier est gardé pour la liste des notes

    def test_tableau_long_en_deux_blocs_sans_perte(self):
        rows = [[f"u{i}", str(i)] for i in range(5)]
        head, out, widths = g.fold_rows(["Unité", "H"], rows, [100, 200])
        self.assertEqual(head, ["Unité", "H", "Unité", "H"])
        self.assertEqual(widths, [100, 200, 100, 200])
        self.assertEqual(out, [["u0", "0", "u3", "3"], ["u1", "1", "u4", "4"], ["u2", "2", "", ""]])
        self.assertEqual(sorted(c for r in out for c in r[::2] if c), [r[0] for r in rows])


if __name__ == "__main__":
    unittest.main()
