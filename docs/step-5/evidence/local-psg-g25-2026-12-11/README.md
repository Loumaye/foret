# Preuves locales PSG-G25 (2026-12-11) — exécution locale, PAS Docker

- `tests-unitaires.txt` : `cd tooling/psg && python -X utf8 -m unittest discover -p "test_*.py" -v` → 125 tests, OK.
- `empreintes.sha256` : fichiers modifiés.
- Essai sur copie (scratchpad, fiche v41 des Combes copiée, configuration d'essai avec la clé `carte`, port 8799) :
  écran Carte à 1280 px et 390 px, 27 contours, navigation vers Flore, Sol, Coupes vérifiée. La vraie fiche n'a pas été
  modifiée ; la configuration réelle (hors git) a reçu la clé `carte`.
