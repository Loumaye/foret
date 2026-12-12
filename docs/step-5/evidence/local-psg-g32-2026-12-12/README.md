# Preuves locales PSG-G32 (2026-12-12) — exécution locale, PAS Docker

- `tests-unitaires.txt` : `cd tooling/psg && python -X utf8 -m unittest discover -p "test_*.py" -v` → 145 tests, OK.
- `empreintes.sha256` : fichiers modifiés ou ajoutés.
- Essai visuel : serveur d'essai sur une copie de la fiche des Combes (v41) et un dossier de données d'essai hors du
  dépôt ; création complète d'une forêt de 3 parcelles avec le réseau réel (IGN, Géorisques, geo.api.gouv.fr).
