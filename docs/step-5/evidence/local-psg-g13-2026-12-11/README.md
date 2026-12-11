# Preuves locales — PSG-G13 : pré-diagnostic des stations à distance (2026-12-11)

Exécutions **locales** de l'assistant (Windows, Python sans PostgreSQL). **Ce n'est pas une validation Docker.**
Document du lot : [PSG_G13_CADRAGE_PREDIAGNOSTIC_STATIONS.md](../../PSG_G13_CADRAGE_PREDIAGNOSTIC_STATIONS.md), § 6.

| Fichier | Contenu |
| --- | --- |
| `tests-unitaires.txt` | 78 tests (`test_prediag`, `test_build_psg_docx`, `test_saisie`, `test_hauteurs_lidar`), tous OK, dont PG51 à PG55 |
| `combes-prediag-run.txt` | propositions, pré-diagnostic et fiche de terrain v2 des Combes ; relance identique à l'octet ; contrôle de mise en page dans Word (29 pages, une par unité) |
| `combes-synthese-par-unite.txt` | pour chaque unité de gestion : numéros des unités du guide possibles, plus probables et écartées (critère, sondage) |
| `non-regression.txt` | brouillon v18 reconstruit identique à l'octet ; fiche de terrain sans `--prediag` : même texte que la fiche G12 ; écarts de la v2 |
| `empreintes.sha256` | SHA-256 du code, des propositions et des sorties (hors git) et des entrées |

Aucun texte ni tableau du guide du Morvan n'est versionné ici (régime Q5, usage personnel) : seuls des numéros d'unités,
des noms de critères et des empreintes. Le document « Pré-diagnostic des stations à distance » (30 pages) et la fiche de
terrain v2 restent dans `data/`.

Limites : les propositions (unités plus probables, indices, observations à faire) sont une lecture IA de la clé et des
fiches du guide, de l'ancien PSG et des faits calculés, **non vérifiée** par François ; le guide est appliqué hors de son
aire de validité (DC3-01) ; seules les unités 5 et 6 (partout) et 12 (pour 1-T11) sont écartées, par des critères
chiffrés de la clé revérifiés par l'outil ; aucune station n'est attribuée et la rubrique 5.5 reste « à compléter ». Le
module flore reste très loin d'être terminé.
