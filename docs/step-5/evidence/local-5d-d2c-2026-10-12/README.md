# Preuves LOCALES 5D-D2c — 2026-10-12 (exécutions de l'assistant, PAS une validation Docker)

Environnement : PostgreSQL 16.15 (Ubuntu) avec PostGIS 3.4.2 dans l'environnement de l'assistant (et une exécution avec
PostGIS masqué) ; Node 22.22.0 ; pnpm 10.28.0 (`pnpm install --offline --frozen-lockfile` : fichier de verrouillage
cohérent). Dépôt : branche `feat/inventaire-compas-cubage` (copie de travail de l'assistant, identique à `27718dd` pour le
code avant le lot), migrations 0001 → 0036 (47 fichiers). Aucune commande Docker n'a été lancée.

| Fichier | Commande | Résultat |
|---|---|---|
| `01-migration-order.txt` | `node tooling/check-migration-order.ts` | OK (47 fichiers) |
| `02-typecheck.txt` | `tsc -p <config équivalente> --noEmit` (tsc 6.0.3, `@types/node` hors dépôt) | OK |
| `03-purity.txt` | `node tooling/check-purity.ts` | 64 fichiers du cœur pur, aucune violation |
| `04-unit-tests.txt` (+ `04b-unit-checks.jsonl`) | `node tooling/run-unit-tests.ts` | **353/353 PASS** (296 antérieurs + 28 CAL + 29 CUB) |
| `05-test-db-postgis.txt` (+ `05c`, `05d-d2c-checks.jsonl`) | `bash packages/db/scripts/test-db.sh` (PostGIS) | **1821/1821 PASS** (1730 antérieurs + 91 D2C) |
| `05e-test-db-sans-postgis.txt` (+ `05g`) | idem, PostGIS masqué | **1730/1730 PASS** (1639 antérieurs + 91 D2C) |
| `06-spatial.txt` | `node tooling/verify-spatial.ts` | conforme |
| `07-selftest-*.txt` | les 14 auto-contrôles SQL existants + D2c | tous PASS ; D2b.1 : CA-24 PASS, 32/32 (0036 présente) ; **D2c : préalable PASS (7 empreintes inchangées après 0036), témoin 91/91, 20/20 mutations détectées** (`07z-d2c-mutation-selftest.txt`) |
| `08*-…` | 5D-C2c / C2d / C2e : bouts en bout et auto-contrôles | tous PASS ; `08e` : PE21 PASS avec 47 migrations (attendu mis à jour, comme en D2b.1) |
| `09-measurement-e2e.txt`, `10-measurement-engine-mut.txt` | D2b.1 | 12/12 PASS ; 18/18 mutations détectées |
| `10c-caliper-cubage-mut.txt` (+ `10d`) | `bash tooling/inventory/selftest-caliper-cubage-mutations.sh` | témoins 28/28 et 29/29 PASS ; **29/29 mutations détectées** |
| `10e-demo-compas-cubage.txt` | `node tooling/inventory/demo-compas-cubage.ts` | démonstration SYNTHÉTIQUE inventaire → cubage → comparaison (aucune base) |
| `11-combes-e2e.txt` | `bash tooling/e2e/combes-e2e.sh` (sources Combes locales) | 26/26 PASS (CE12, CE13, CE90, CE91 : empreintes identiques à la référence) |
| `12-guard-5c.txt` | garde du périmètre figé 5C (`rules_5c.perimeter_violations()`) | aucune violation |

Non exécutés (NON_EXECUTED) : `run-4d`, `run-5b`, `run-5c`, `run-5da` et toute commande Docker. Les fichiers
`db-tests.notices` complets ne sont pas archivés (régénérés par `test-db.sh`) ; les contrôles D2C sont extraits dans
`05d-d2c-checks.jsonl`. Les journaux contiennent des chemins de l'environnement de l'assistant.
