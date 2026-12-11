# Preuves locales PSG-G18b (2026-12-11) — exécution locale, PAS Docker

- `tests-unitaires.txt` : `cd tooling/psg && python -X utf8 -m unittest discover -p "test_*.py" -v` → 104 tests, OK.
- `couverture-ecologie.txt` : `python -X utf8 tooling/psg/flore_ref.py` sur les fichiers de data/ (hors Git).
- `empreintes.sha256` : fichiers modifiés et fichiers de données produits (data/flore, hors Git, non versionnés).
- Essai sur copie : serveur `saisie.py` sur une copie de la fiche des Combes (scratchpad), unité 2-T3, sept espèces
  ajoutées par la recherche (canche flexueuse, fougère aigle, houlque molle, chêne sessile, luzule des bois, myrtille,
  oxalis), rien enregistré ; écogrammes, extraits et superposition affichés sans erreur de console.
