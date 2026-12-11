# Preuves locales PSG-G11 (2026-12-11) — exécution locale, PAS une validation Docker

Carte des peuplements en annexe 3 du brouillon (`docs/step-5/PSG_G11_CARTE_PEUPLEMENTS.md`).

- `tests-unitaires.txt` : 65/65 (dont PG42 et PG43).
- `combes-cartes-run.txt`, `combes-cartes.json` : production des trois cartes des Combes dans
  `data/combes/cartes-2026-12-11/` (hors git), tuiles du cache `data/combes/milieu-2026-12-10/tuiles-ign/`.
- `empreintes.sha256` : les cartes de localisation et du parcellaire sont identiques à celles du lot G5 ; empreintes de
  la carte des peuplements, des contours, de la fiche v15 et du brouillon v15.
- `combes-v15-*` : construction, contrôle PSG-G1 (conforme), diff avec le brouillon v14 (empreinte de la fiche, date de
  composition des cartes, annexe 3) et manifeste.
