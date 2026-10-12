# Preuve Docker PostGIS — étape 5B (validation finale, 2026-10-04)

Exécution faite par l'utilisateur sur son poste (Docker Desktop, PostgreSQL 16 + PostGIS 3.4.3), sur le dépôt
`foret-5B_5.zip` (commit 63191c0). L'archive renvoyée par l'utilisateur (`foret-5B_5 (2).zip`) contenait les
fichiers de résultats ; ceux conservés ici en sont des copies non modifiées.

| Commande | Contrôle | Résultat | Fichier |
| --- | --- | --- | --- |
| `run-4d` | migrations 0001–0018 appliquées | APPLIED | `phase-a-results/migration-status.txt` |
| `run-4d` | contrôles base | 459/459 PASS, 0 FAIL | `phase-a-results/db-checks.jsonl` |
| `run-4d` | tests spatiaux | EXECUTED ; 21/21 PASS (déclaration utilisateur) | `phase-a-results/spatial-tests.status` |
| `run-4d` | search_path PostGIS ; spatial étape 4 | 18/18 ; 7/7 PASS (déclaration utilisateur) | — |
| `run-4d` | Combes de bout en bout | 26/26 PASS (PostGIS 3.4.3, 2026-10-04T12:18:17Z) | `e2e/status.json`, `e2e/e2e-checks.txt` |
| `run-4d` | harnais | 4/4 PASS (déclaration utilisateur) | — |
| `run-5b` | téléchargement | 19 fichiers VERIFIED, aucun retéléchargé (réutilisation de `data/corpus`) | `5b/fetch-report.jsonl` |
| `run-5b` | contrôles 5B | 287/287 PASS ; 2 BLOCKED (B16, B34 : communes ↔ SER) ; 23 INFO | `5b/checks-5b.jsonl`, `5b/status.json` (2026-10-04T12:23:08Z) |
| `run-5b` | auto-contrôle de la chaîne | 13/13 PASS | `5b/selftest-5b.jsonl` |

Les empreintes restent `observed` (aucune `validated`). Les deux BLOCKED SER restent ouverts.
