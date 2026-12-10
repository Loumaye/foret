# Lot 5D-C3c — contrôle local du 2026-12-10 (PAS une validation Docker de l'utilisateur)

Conteneur `runner` lancé par l'assistant sur le PC de l'utilisateur, comme contrôle local, sur l'arbre de travail de la
branche `feat/5dc3a-lot-ign` (base `c89bcc9` + modifications du lot, non commitées au moment de l'exécution).

Commande : `docker compose run --rm -T runner run-combes-e2e` (tests unitaires, deux reconstructions Combes complètes
et indépendantes, contrôles de bout en bout, auto-contrôle du harnais).

| Fichier | Contenu |
| --- | --- |
| `run-combes-e2e.log` | journal complet, non modifié ; code de sortie 0 |
| `e2e-checks.jsonl`, `e2e-checks.txt` | contrôles de bout en bout : **34/34 PASS** (CE01 à CE21, CE90 à CE94 inchangés ; GS01 à GS06 et GN01, GN02 nouveaux) ; CE95 INFO |
| `status.json` | statut PASS |
| `selftest.jsonl` | auto-contrôle du harnais ST01 à ST04 : **4/4 PASS** |

Constats :
- la référence dorée `tooling/e2e/combes-golden.json` n'a pas été régénérée ; CE01 à CE21 PASS montrent que l'étape 7
  (décision DC3-01) ne change rien aux résultats des étapes 3, 4B et 4C ;
- `data/combes/` et `tooling/e2e/combes-sources.sha256` sont inchangés (CE01 PASS) ;
- la décision est signée par `local|pilot-manager`, avec un événement d'audit (GS03).

Statut : **contrôle local seulement** ; la validation Docker reste à faire par l'utilisateur.
