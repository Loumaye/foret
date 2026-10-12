# Preuve Docker PostGIS — étape 4D (2026-10-03)

Exécution faite par l'utilisateur sur son poste (Docker Desktop, PostgreSQL 16 + PostGIS 3.4, runner reconstruit :
Python 3.11, poppler 22.12, openpyxl 3.1.5), `docker compose run --rm runner run-4d`, sur le dépôt
`foret-etape4d-chaines.zip` (commit cf0298d) et les sources `combes-sources-4d.zip` (24 fichiers, SHA-256 de
`tooling/e2e/combes-sources.sha256`).

Résultats rapportés par l'utilisateur :

| Contrôle | Résultat |
| --- | --- |
| Contrôles base | 309/309 PASS, 0 FAIL |
| Tests spatiaux | 21/21 PASS |
| Non-régression search_path PostGIS | 18/18 PASS |
| Tests spatiaux étape 4 | 7/7 PASS |
| Reconstruction Combes A | concordance d'import 23/23, contrôles du calcul 4C 33/33 |
| Reconstruction Combes B | concordance d'import 23/23, contrôles du calcul 4C 33/33 |
| Contrôles de bout en bout (CE01–CE21, CE90–CE94) | 26/26 PASS |
| Auto-contrôle du harnais (ST01–ST04) | 4/4 PASS |
| Déterminisme A/B | PASS |
| RLS / audit / immuabilité sur base réelle | PASS |
| Données 4B identiques avant/après calcul | PASS |
| Pages du PSG régénérées par pdftotext 22.12 (CE95) | identiques à la référence |

Les fichiers de résultats (`docs/step-4/results/e2e/` sur le poste de l'utilisateur) n'ont pas été transmis :
cette preuve est la déclaration de l'utilisateur, qui a validé 4D sur cette base.
