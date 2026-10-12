# Preuve Docker PostGIS — étape 5A (2026-10-04)

Exécution faite par l'utilisateur sur son poste (Docker Desktop, PostgreSQL 16 + PostGIS 3.4.3, poppler 22.12),
`docker compose run --rm runner run-4d`, sur le dépôt `foret-5A.zip` (commit 5189597) et les sources Combes
`combes-sources-4d.zip`. L'archive renvoyée par l'utilisateur contenait les fichiers de résultats ; les fichiers
conservés ici en sont des copies non modifiées.

| Contrôle | Résultat | Fichier |
| --- | --- | --- |
| Migrations 0001–0017 (dont 0014–0017) appliquées, seconde passe idempotente | APPLIED | `phase-a-results/migration-status.txt` |
| Contrôles base | 433/433 PASS (309 existants + 124 nouveaux QT, QW, QD, QC, QG, QA, QH, QV, QM, QP, QL) | `phase-a-results/db-checks.jsonl` |
| Tests spatiaux | EXECUTED ; 21/21 PASS (déclaration utilisateur) | `phase-a-results/spatial-tests.status` |
| Non-régression search_path PostGIS | 18/18 PASS (déclaration utilisateur) | — |
| Tests spatiaux étape 4 | 7/7 PASS (déclaration utilisateur) | — |
| Reconstructions Combes A et B | import 23/23, calcul 4C 33/33 chacune (déclaration utilisateur) | — |
| Bout en bout Combes | 26/26 PASS, PostGIS 3.4.3, 2026-10-04T08:52:04Z | `e2e/status.json`, `e2e/e2e-checks.txt` |
| Auto-contrôle du harnais | 4/4 PASS (déclaration utilisateur) | — |
| pdftotext 22.12 | texte identique à la référence (CE95) | `e2e/e2e-checks.txt` |

Les tests unitaires (229/229) restent une preuve locale distincte (non exécutés par ce passage Docker).
