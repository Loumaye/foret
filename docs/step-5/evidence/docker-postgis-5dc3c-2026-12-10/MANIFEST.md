# Lot 5D-C3c — exécution Docker de l'utilisateur (2026-12-10)

- **Exécutée par** : l'utilisateur (François), sur son PC, à la racine du dépôt, branche `feat/5dc3a-lot-ign`, commit
  `661de72`.
- **Commande** : `docker compose run --rm -T runner run-combes-e2e`.
- **Fin** : 2026-12-10T11:23:56Z (`status.json`) ; PostgreSQL 16 + PostGIS 3.4.3.
- **Résultat collé par l'utilisateur dans le fil du projet** (2026-12-10, 11:24 UTC) : « Contrôles de bout en bout
  Combes : 34/34 PASS », « Auto-contrôle du harnais : 4/4 PASS » (ST01 à ST04).

| Fichier | Origine |
| --- | --- |
| `e2e-checks.jsonl`, `e2e-checks.txt` | recopiés par le conteneur dans `docs/step-4/results/e2e/` à la fin de l'exécution de l'utilisateur ; 34/34 PASS, CE95 INFO |
| `status.json` | idem ; statut PASS |
| `selftest.jsonl` | idem ; ST01 à ST04 PASS |

Contrôles du lot : GS01 à GS06 (décision DC3-01 enregistrée, signée par le gestionnaire pilote, auditée, lots cités de type
`catalogue_stations`, aucune unité ni règle créée, A = B) et GN01, GN02 (auto-contrôles par altération). CE01 à CE21 et
CE90 à CE94 inchangés : la référence dorée n'a pas été régénérée.

Portée : validation du **périmètre technique** seulement. La décision DC3-01 reste un choix de l'utilisateur ; aucune
validation stationnelle, pédologique ni botanique.
