# Preuves LOCALES 5D-D2c lot F (partie F1) — 2026-12-07 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/d2c-liaison-base-moteur` (au-dessus de `404482c`), 51 migrations (0001 → 0040). Commandes lancées par
l'assistant comme contrôles locaux, toutes au premier passage.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-4d.log` | `docker compose run --rm runner run-4d` | code 0 : base **1972/1972** (1952 + 20 LFS) ; tous les auto-contrôles PASS, dont **lot F base 9/9** et **moteurs 13/13** ; PE21 PASS (51 migrations) ; **Combes 26/26** ; harnais 4/4 |
| `run-5b.log` | `… run-5b` | code 0 : **290/290**, BLOCKED 2 (B16, B34 préexistants), INFO 20 ; 13/13 |
| `run-5c.log` | `… run-5c` | code 0 : 38/38, 44/44, 44/44, 52/52 ; **empreintes figées 12/12** |
| `run-5da.log` | `… run-5da` | code 0 : 10/10 ; 12/12 ; 23/23 ; empreintes 12/12 |
| `typecheck-unit.log` | `tsc` puis tests unitaires (Node 22.23) | tsc **0 erreur** ; unitaires **436/436** |

Fichiers de résultats suivis par Git réécrits par ces passages : jamais ajoutés au commit.