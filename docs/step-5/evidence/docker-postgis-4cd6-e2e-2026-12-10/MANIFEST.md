# Lot 4C-D6 — chaîne Combes, exécution Docker de l'utilisateur (2026-12-10)

- **Exécutée par** : l'utilisateur (François), sur son PC, à la racine du dépôt, branche `feat/5dc3a-lot-ign`, arbre
  `d825350` (lot 4C-D6 = `d3374f0` ; `d825350` n'ajoute que des preuves).
- **Commande** : `docker compose run --rm -T runner run-combes-e2e`.
- **Fin** : 2026-12-10T15:25:54Z (`status.json`) ; PostGIS 3.4.3 ; moteur `@foret/inventory-engine@4c.5` (empreinte
  « strict » 43405739… identique à la référence régénérée ; contrôles 4C 39/39).
- **Résultat collé par l'utilisateur dans le fil du projet** (15:26 UTC) : « Contrôles de bout en bout Combes : 34/34
  PASS », « Auto-contrôle du harnais : 4/4 PASS » (ST01 à ST04).

| Fichier | Origine |
| --- | --- |
| `e2e-checks.jsonl`, `e2e-checks.txt`, `status.json`, `selftest.jsonl` | recopiés tels quels depuis `docs/step-4/results/e2e/` ; 34 PASS, 1 INFO |

Portée : **périmètre technique** seulement. La décision D5 (interprétation des libellés d'essence) reste un choix de
l'utilisateur ; aucune validation botanique ; référentiel d'essences provisoire. Composition en nombre de tiges.
