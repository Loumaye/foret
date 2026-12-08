# Preuves LOCALES 5D-D2c lot H2 — 2026-12-08 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/d2c-bareme-depuis-mesures` (au-dessus de `169e4a8`), 53 migrations (aucune nouvelle).

| Fichier | Commande | Résultat |
|---|---|---|
| `run-4d.log` | `docker compose run --rm runner run-4d` | code 0 : base **2006/2006** ; H2 auto-contrôle **9/9** mutations détectées ; barème depuis les mesures de bout en bout **7/7** ; orchestrateur 12/12 ; saisie de barème 10/10 ; **Combes 26/26** ; harnais 4/4 |
| `run-5b.log` | `… run-5b` | code 0 : 290/290 (BLOCKED 2 préexistants), 13/13 |
| `run-5c.log` | `… run-5c` | code 0 : empreintes figées **12/12** |
| `run-5da.log` | `… run-5da` | code 0 : 5D-A PASS (10/10, 12/12, 23/23) |
| `typecheck-unit.log` | `tsc` et unitaires | tsc **0 erreur** ; unitaires **463/463** |

Fichiers de résultats suivis par Git réécrits : jamais ajoutés au commit.
