# Preuves locales PSG-G17 (2026-12-11) — exécution locale, PAS une validation Docker

Écran « Peuplements » du serveur local : description de chaque type de peuplement pour la rubrique 4.3
(`docs/step-5/PSG_G17_ECRAN_PEUPLEMENTS.md`).

- `tests-unitaires.txt` : `python -m unittest discover -p "test_*.py" -v` dans `tooling/psg` : 95/95 (94 existants,
  1 nouveau : `test_saisie.WorkstationTests.test_stands`).
- `essai-copie-combes.txt` : brouillon v20 reconstruit identique au v23 ; essai dans le navigateur sur une copie de la fiche
  v20 hors de `data/` : texte de test enregistré pour T3 en v21 sans toucher au reste ; brouillon de la v21 avec le tableau
  de description en 4.3.
- `empreintes.sha256` : empreintes des cinq fichiers livrés.
