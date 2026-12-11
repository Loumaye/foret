# Preuves locales — PSG-G14 : types de peuplement dans la nomenclature du formulaire (2026-12-11)

Exécutions **locales** de l'assistant (Windows, Python sans PostgreSQL). **Ce n'est pas une validation Docker.**
Document du lot : [PSG_G14_CADRAGE_NOMENCLATURE_4_4.md](../../PSG_G14_CADRAGE_NOMENCLATURE_4_4.md), § 6.

| Fichier | Contenu |
| --- | --- |
| `tests-unitaires.txt` | 82 tests (`test_nomenclature`, `test_prediag`, `test_build_psg_docx`, `test_saisie`, `test_hauteurs_lidar`), tous OK, dont PG56 à PG59 |
| `combes-v19-build.txt` | classement des 27 unités, brouillon v19 (21 / 5 / 1, PSG-G1 conforme, relance identique à l'octet), refus d'un classement incohérent, mise en page contrôlée dans Word |
| `combes-classement-par-unite.txt` | ligne du formulaire proposée pour chaque unité et surfaces par ligne |
| `non-regression.txt` | brouillon v18 reconstruit sans l'option : même texte (seul le pied de page change) ; écarts v18 → v19 limités à la rubrique 4.4 |
| `empreintes.sha256` | SHA-256 du code, du classement et du brouillon v19 (hors git) et des entrées |

Limites : le classement est une **proposition de l'assistant (lecture IA), non validée** par François ; il repose sur la
classe SRGS qu'il a déclarée pour chaque unité, sur le nom des types et l'ancien PSG (feuillu ou résineux) et sur les
coupes programmées (taillis exploitable) ; la classe de hauteur est celle du LiDAR (G10). La rubrique 4.4 reste
« partielle » tant qu'il ne l'a pas validé.
