# Lot G78 — RTG / CBPS — exécution LOCALE

Exécution locale du 2026-12-13 (pas une validation Docker). Voir `docs/step-5/PSG_G78_RTG_CBPS.md`.

- `tooling/psg/cbps.py` (dossiers, contrôles, Word), routes `/api/cbps*` de `saisie.py`, écran « RTG / CBPS » de
  `saisie.html` ; tests `test_cbps.py` (9) et `test_saisie.HttpTests.test_cbps_routes_g78`.
- Vérifié dans l'appli sur le PC : dossier CBPS créé depuis « Bois d'entraînement (dossier du propriétaire) » (3 parcelles,
  3,63 ha), contrôles, Word de la demande (hors Git, `data/cbps/`).

Tests : `tests-unitaires.txt` (248 tests, OK).
