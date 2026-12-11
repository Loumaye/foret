# Preuves locales PSG-G10 (2026-12-11) — exécution locale, PAS une validation Docker

Hauteurs du couvert par unité de gestion d'après le MNH LiDAR HD de l'IGN, et tableau en rubrique 4.4 du brouillon
(`docs/step-5/PSG_G10_HAUTEURS_LIDAR.md`).

- `tests-unitaires.txt` : 63/63 (`test_saisie`, `test_build_psg_docx` dont PG41, `test_hauteurs_lidar` PH01 à PH12).
- `recalage-et-surfaces.txt` : recalage de la carte des peuplements du propriétaire sur le cadastre (IoU 0,995 sur les
  parcelles 4, 10A, 10B, 10C) ; surfaces par unité, PSG contre carte.
- `hauteurs-combes.txt` : statistiques par unité (`hauteurs_lidar.py summarize`), dalles et dates de vol, contrôles.
- `combes-v14-*` : construction du brouillon des Combes avec la fiche v14 (hors git, sha256 c3f67b98ebc1…) et
  `--hauteurs` ; contrôle PSG-G1 conforme ; 21 rubriques remplies, 4 partielles, 2 à compléter ; le diff avec le brouillon
  v13 ne touche que la réponse SIG-2, les lignes de source (empreinte de la fiche), le renvoi en 4.3 et la rubrique 4.4.

Sans `--hauteurs`, le brouillon v13 est reconstruit à l'identique (sha256 3361f27ddf3c6099… avant et après le lot).
Données (hors git) : `data/combes/peuplements-lidar-2026-12-11/` (carte du propriétaire, contours Lambert-93, MNH et
empreintes, scripts de conversion propres à cette carte).
