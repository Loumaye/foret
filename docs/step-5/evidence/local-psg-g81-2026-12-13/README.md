# Lot G81 — carte du CBPS sans Pillow — exécution LOCALE

Exécution locale du 2026-12-13 (pas une validation Docker). Correction de l'échec Docker du 13/12 (dossier
`docker-psg-2026-12-13d`) : Pillow absent du conteneur.

- `cbps.map_png` renvoie None quand Pillow manque ; le Word du CBPS écrit alors « Carte des parcelles non produite sur ce
  poste (module Pillow absent) » au lieu de la carte. Rien d'autre ne change.
- `test_corbeille.TravauxEtCarteG80.test_geom_and_map` vérifie la carte avec Pillow, et l'absence de carte sans Pillow.
  Vérifié ici dans les deux cas (Pillow masqué pour le second). Correction : `test_corbeille.py` compte 4 tests, pas 5
  comme écrit dans le README du lot G80.

Tests : `tests-unitaires.txt` (253 tests, OK).
