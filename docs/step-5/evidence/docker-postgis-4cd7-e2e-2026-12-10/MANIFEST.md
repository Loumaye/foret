# Lot 4C-D7 — chaîne Combes, exécution Docker de l'utilisateur (2026-12-10)

- **Exécutée par** : l'utilisateur (François), sur son PC, à la racine du dépôt, branche `feat/5dc3a-lot-ign`, commit `c05ff02`.
- **Commande** : `docker compose run --rm -T runner run-combes-e2e` (tests unitaires compris).
- **Fin** : 2026-12-10T16:22:47Z (`status.json`) ; PostGIS 3.4.3 ; moteur `@foret/inventory-engine@4c.6`.
- **Résultat collé par l'utilisateur dans le fil du projet** (16:23 UTC) : « Contrôles de bout en bout Combes : 34/34
  PASS », « Auto-contrôle du harnais : 4/4 PASS » (ST01 à ST04).

| Fichier | Origine |
| --- | --- |
| `e2e-checks.jsonl`, `e2e-checks.txt`, `status.json`, `selftest.jsonl` | recopiés tels quels depuis `docs/step-4/results/e2e/` ; 34 PASS, 1 INFO |

Aucune migration dans ce lot : la base n'a pas changé depuis la validation `run-db-tests` sur `d3374f0`.
Portée : **périmètre technique** seulement. La décision D6 (règle de pente de la fiche de terrain) reste un choix de
l'utilisateur.
