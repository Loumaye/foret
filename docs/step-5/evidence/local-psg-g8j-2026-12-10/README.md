# Preuves locales PSG-G8j (2026-12-10) — exécution locale, PAS une validation Docker

Contrôle de cohérence entre la nature des coupes et travaux saisis et l'itinéraire de l'unité (`check_consistency` dans
`tooling/psg/propositions.py`) : une nature qui cite la futaie irrégulière (mots « irréguli », « irrégularis », « jardin »)
sur une unité dont l'itinéraire vise un autre traitement (en-têtes de colonne de la matrice validée, p. 72-73) donne une alerte
« à vérifier ». Ce n'est pas une règle du SRGS : c'est une incohérence possible de la saisie. Inactif si la matrice n'est pas
validée ; les lignes saisies sur une parcelle entière ne sont pas contrôlées.

- `unit-tests.txt` : 36/36 (PG36 nouveau).
- `combes-v7-*` : fiche v7, brouillon conforme ; une alerte de plus (`combes-v7-diff.txt`) : 7-T1, itinéraire 1.1, « Coupe de
  conversion en futaie irrégulière » en 2040.
- Origine : la fiche v7 avait repris pour 7-T1 la ligne de conversion de 2040 de l'ancien PSG (p. 18, « Futaie Chêne, jeune
  futaie de Chêne chétif et jeune futaie de Chêne », 7,56 ha). Or l'ancien PSG écrit pour ce type (p. 12, type 1) : « Une
  première éclaircie est envisageable à partir de 2040, avec un prélèvement d'environ 20 % de volume », objectif futaie
  régulière ; et la surface de la ligne (7,56 ha) correspond aux autres unités des parcelles 1, 2 et 7 (7,46 ha), comme en 2028.
- Fiche v8 (hors git, `data/combes/psg-2026-12-10/fiche_v8.py`, sha256 du fichier produit b803f6aaf657…) : seule cette ligne
  devient « 1re éclaircie » à 20 % (source p. 12), et les observations des 4 autres lignes de 2040 sont mises à jour ; tout le
  reste est repris de la v7 (contrôlé par le script). `combes-v8-*` : brouillon conforme, l'alerte disparaît ; les autres
  différences avec la v7 sont l'empreinte de la fiche citée dans les sources (`combes-v8-diff.txt`, lignes d'empreinte
  retirées).
