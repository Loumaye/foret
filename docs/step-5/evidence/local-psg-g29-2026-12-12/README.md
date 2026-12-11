# Preuves locales PSG-G29 (2026-12-12) — exécution locale, PAS Docker

- `tests-unitaires.txt` : `cd tooling/psg && python -X utf8 -m unittest discover -p "test_*.py" -v` → 134 tests, OK.
- `empreintes.sha256` : fichiers modifiés ou ajoutés.
- Essais visuels : appli terrain servie localement (tailles 390 et 412 px, position simulée), copie de la fiche v41
  (modifications en mémoire, jamais enregistrées) ; hors connexion vérifié dans Chrome sans fenêtre.
- Pas d'essai sur un vrai téléphone à ce stade.
