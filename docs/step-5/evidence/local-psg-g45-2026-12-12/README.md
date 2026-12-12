# Preuves locales PSG-G45 (2026-12-12) — exécution locale, PAS Docker

- `tests-unitaires.txt` : `cd tooling/psg && python -X utf8 -m unittest discover -p "test_*.py" -v` → 175 tests, OK.
- `empreintes.sha256` : fichiers modifiés ou ajoutés.
- Essai bout à bout (Chrome 159 sans interface, appli terrain servie en local, copie du V2 dans un dossier temporaire) :
  forêt PC → téléphone par le service worker ; relevé téléphone → PC (`recu-wifi.json`, `placettes.csv`) ; relevé
  marqué envoyé au retour ; renvoi identique sans effet ; renvoi complété → ancienne version gardée dans `.anciens/`.
- Pas d'essai sur un vrai téléphone à cette date.
