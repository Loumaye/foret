# Preuves locales du lot 4C-D5 (2026-12-10) — PAS une validation Docker de l'utilisateur

Exécutions de Claude dans le conteneur `runner` du dépôt (copie de /src, base jetable), avant toute exécution Docker
par l'utilisateur.

| Fichier | Contenu | Résultat |
|---|---|---|
| `unit-summary.txt` | `node tooling/run-unit-tests.ts` | 503/503 PASS |
| `db-tests-summary.txt`, `db-checks-4cd5.jsonl` | `pnpm test:db` (base jetable `foret_d5_test`), dont CC01 à CC12 (migration 0044) | 2049 PASS, 0 FAIL ; CC01 à CC12 PASS |
| `combes-chain.log`, `concordance.jsonl`, `checks4c.jsonl`, `CALCUL_COMBES_4C.md` | `tooling/e2e/combes-chain.sh` (base jetable `foret_d5_local`) | concordance 23/23, contrôles 4C 37/37 |
| `write-golden-e2e.log` | `WRITE_GOLDEN=1 combes-e2e.sh` : régénération voulue de `tooling/e2e/combes-golden.json` | 34/34 PASS |

Non exécuté : `pnpm typecheck` (TypeScript absent de l'installation hors ligne du conteneur), vérification spatiale et
auto-contrôles par mutations de `run-db-tests` (validation Docker de l'utilisateur).
