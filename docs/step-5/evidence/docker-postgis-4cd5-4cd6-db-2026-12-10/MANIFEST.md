# Lots 4C-D5 et 4C-D6 (base) — exécution Docker de l'utilisateur (2026-12-10)

- **Exécutée par** : l'utilisateur (François), sur son PC, à la racine du dépôt, branche `feat/5dc3a-lot-ign`, commit
  `d3374f0` (contient `5e0b779` et `b9ce6c3`, lot 4C-D5, et le lot 4C-D6).
- **Commande** : `docker compose run --rm -T runner run-db-tests`.
- **Fichiers écrits** par le conteneur dans `docs/phase-a/results/` le 2026-12-10 vers 14:52 UTC ; fin de sortie collée
  par l'utilisateur dans le fil du projet à 15:18 UTC (« Contrôles de bout en bout du martelage pratique : 12/12 PASS »,
  dernière série de la campagne).
- **Résultat** : tests unitaires de la campagne 238/238 PASS (`unit-tests.tap`) ; tests de base **2049/2049 PASS** (dont CC01 à CC12 pour la migration 0044, R57
  et SP07 pour la migration 0045) ; tests spatiaux exécutés ; **41 auto-contrôles par mutations, tous PASS** ; toutes les
  séries de contrôles de bout en bout PASS (dont PE21 : 56 migrations).

| Fichier | Origine |
| --- | --- |
| `db-checks.jsonl`, `db-tests.status` | recopiés tels quels depuis `docs/phase-a/results/` |
| `spatial-tests.status`, `unit-tests.tap` | idem |
| `*.txt` | idem : journaux des auto-contrôles par mutations et des chaînes de bout en bout |

Non recopiés (volumineux, régénérables) : `db-tests.notices`, `schema.sql`, `unit-checks.jsonl`, `db-tests.stdout`.

Portée : validation du **périmètre technique** seulement. Les décisions D4 (classes) et D5 (libellés d'essence)
restent des choix de l'utilisateur ; aucune validation botanique ; référentiel d'essences toujours provisoire. La chaîne
Combes avec la composition par essence (moteur 4c.5, référence dorée régénérée) relève de `run-combes-e2e`, à lancer.
