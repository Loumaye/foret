# Preuve Docker PostGIS — étape 4C, révision 2 (2026-10-03)

Exécution faite par l'utilisateur sur son poste (Docker Desktop, PostgreSQL 16 + PostGIS 3.4),
`docker compose run --rm runner run-db-tests`, sur le dépôt `foret-etape4c-r2.zip` (commit d74937e).

Résultats rapportés par l'utilisateur :

| Contrôle | Résultat |
| --- | --- |
| Contrôles base | 309/309 PASS, 0 FAIL |
| Tests spatiaux | 21/21 PASS |
| Non-régression search_path PostGIS | 18/18 PASS |
| Tests spatiaux étape 4 (positions de placettes) | 7/7 PASS |
| Migration 0013 | appliquée |
| Seconde passe des migrations (idempotence) | OK |

Les fichiers de résultats produits par cette exécution (docs/phase-a/results/ sur le poste de l'utilisateur)
n'ont pas été transmis : cette preuve est la déclaration de l'utilisateur, qui a validé 4C sur cette base.
