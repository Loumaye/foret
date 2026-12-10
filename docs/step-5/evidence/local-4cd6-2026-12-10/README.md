# Preuves locales du lot 4C-D6 (et 4C-D5, base) — 2026-12-10 — PAS une validation Docker de l'utilisateur

Exécutions de Claude dans le conteneur `runner` du dépôt (copie de /src, bases jetables), avant toute exécution Docker
par l'utilisateur.

| Fichier | Contenu | Résultat |
|---|---|---|
| `unit-summary.txt` | `node tooling/run-unit-tests.ts` | 504/504 PASS |
| `run-db-tests-local.log`, `run-db-tests-summary.txt` | `docker/runner/run-db-tests.sh` complet (résultats copiés hors de /src) : tests de base, spatial, tous les auto-contrôles par mutations et chaînes de bout en bout | 2049/2049 ; toutes les séries PASS |
| `db-checks-4cd5-4cd6.jsonl` | contrôles CC01 à CC12 (0044), R57 et SP07 (0045) | 14/14 PASS |
| `combes-chain.log`, `concordance.jsonl`, `checks4c.jsonl`, `CALCUL_COMBES_4C.md` | `tooling/e2e/combes-chain.sh` (base jetable) | concordance 23/23, contrôles 4C 39/39 |
| `write-golden-e2e.log` | `WRITE_GOLDEN=1 combes-e2e.sh` : régénération voulue de `tooling/e2e/combes-golden.json` | 34/34 PASS |

Correctif découvert par la campagne complète : la garde PE21 de `tooling/pedo/slope-entry-e2e.sh` compte les migrations
(54 → 56, avec 0044 et 0045). Non exécuté : `pnpm typecheck` (TypeScript absent de l'installation hors ligne).
