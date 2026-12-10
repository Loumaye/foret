# Preuves locales du lot 4C-D7 — 2026-12-10 — PAS une validation Docker de l'utilisateur

Exécutions de Claude dans le conteneur `runner` du dépôt (copie de /src, bases jetables).

| Fichier | Contenu | Résultat |
|---|---|---|
| `unit-summary.txt` | tests unitaires du dépôt | 506/506 PASS |
| `db-tests-summary.txt` | `test-db` (base jetable) | 2049/2049 PASS |
| `combes-chain.log`, `concordance.jsonl`, `checks4c.jsonl`, `CALCUL_COMBES_4C.md` | `tooling/e2e/combes-chain.sh` | concordance 23/23, contrôles 4C 39/39 |
| `write-golden-e2e.log` | `WRITE_GOLDEN=1 combes-e2e.sh` : régénération voulue de `tooling/e2e/combes-golden.json` (moteur 4c.6) | 34/34 PASS |

Aucune migration nouvelle : la campagne complète `run-db-tests` n'est pas relancée en local (dernière : lot 4C-D6, et
Docker de l'utilisateur sur `d3374f0`). Non exécuté : `pnpm typecheck` (TypeScript absent de l'installation hors ligne).
