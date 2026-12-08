# Preuves LOCALES 5D-D2c lot G2 — 2026-12-08 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/d2c-fichiers-excel` (au-dessus de `a988afd`), 53 migrations (aucune nouvelle).

| Fichier | Commande | Résultat |
|---|---|---|
| `run-4d.log` | `docker compose run --rm runner run-4d` | code 0 : base **2006/2006** ; G2 **9/9** ; orchestrateur de bout en bout **12/12** ; lot H 7/7, 12/12, 10/10 ; PE21 ; **Combes 26/26** |
| `run-5b.log` | `… run-5b` | code 0 : 290/290 (BLOCKED 2 préexistants) |
| `run-5c.log` | `… run-5c` | code 0 : empreintes figées **12/12** |
| `run-5da.log` | `… run-5da` | code 0 : 5D-A PASS |
| `typecheck-unit.log` | `tsc` et unitaires | tsc **0 erreur** ; unitaires **457/457** |

Fichiers de résultats suivis par Git réécrits : jamais ajoutés au commit.
