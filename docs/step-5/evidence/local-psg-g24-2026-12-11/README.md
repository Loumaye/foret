# Preuves locales PSG-G24 (2026-12-11) — exécution locale, PAS Docker

- `tests-unitaires.txt` : `cd tooling/psg && python -X utf8 -m unittest discover -p "test_*.py" -v` → 123 tests, OK.
- `empreintes.sha256` : fichiers modifiés.
- Essai sur copie (scratchpad, fiche v41 des Combes copiée, serveur sur le port 8799) : accueil à 1280 px et 390 px ;
  navigation accueil ⇄ tableau de bord vérifiée ; chiffres affichés = tableau de bord de la v41 (27/27 rubriques, 13 types,
  27 unités, 51 coupes, 72 travaux, 7 points de cohérence, 4 validations écrites). La vraie fiche n'a pas été modifiée.
- Fins de ligne : saisie.html avait été écrit en CRLF dans de0bab0 ; LF rétabli dans le commit suivant, empreinte mise à jour (contenu identique, `git diff --ignore-cr-at-eol` vide).
