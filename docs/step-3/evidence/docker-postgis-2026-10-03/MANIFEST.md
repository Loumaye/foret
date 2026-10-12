# Exécution réelle — Docker Desktop, PostgreSQL 16 + PostGIS (2026-10-03)

Exécutée par l'utilisateur sur son poste Windows (Docker Desktop), commande `docker compose run --rm runner run-db-tests`.
Fichiers repris tels quels du dossier `docs/phase-a/results` renvoyé ; empreintes dans `SHA256SUMS`.

| Élément | Valeur |
| --- | --- |
| Image base | `postgis/postgis:16-3.4` (docker-compose.yml) ; serveur PostgreSQL 16.4 (en-tête de `schema.sql`) |
| Code exécuté | identique au commit `baeee479e24f80afb00d7a9a476656178d57d5ba` pour `packages/db` (migrations, tests, scripts) et `tooling` — vérifié fichier par fichier sur l'archive renvoyée |
| Migrations | 17/17 APPLIED, dont 0001s, 0004s, 0005s, 0006s, 0007s, 0008s ; seconde passe idempotente (`migrations.log`) |
| Ordre des migrations | OK (`migration-order.txt`) |
| `db-tests.status` | COMPLETED |
| `spatial-tests.status` | EXECUTED |
| Contrôles base | 189 enregistrés, 189 PASS, 0 FAIL, 0 erreur psql hors contrôles ; aucun identifiant manquant ni en double |
| Tests spatiaux | S01–S08 et G01–G13 : 21/21 PASS (+ G09a, G09b, G11a, G11b PASS) |
| Non-régression search_path PostGIS | SR01–SR18 : 18/18 PASS |

Non inclus : tests unitaires, typage, pureté. `run-db-tests` ne les exécute pas ; leurs résultats viennent de l'environnement de développement (164/164, 0 erreur de typage).

Historique des passages Docker : (1) arrêt sur `st_srid(public.geometry) does not exist` → 0008s ; (2) 183/185, G09 et G11 mal construits → tests réécrits ; (3) ce passage, 189/189.
