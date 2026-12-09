# Preuves LOCALES 5D-A2 ter, lot 1 (inventaires des guides cèdre, chêne rouge, châtaignier) — 2026-12-09 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/5da-a2ter-lot1`, commit `5869dcd` (au-dessus de `19f5e15`, lui-même au-dessus de `382c191` = `main`).
Aucune migration. Journaux bruts de `docker compose run --rm -T runner <commande>`, copiés sans modification.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-5da-1.log` | `run-5da` | code 0 : run-5c PASS ; 5D-A1 10/10 ; inventaire 5D-A2 12/12 ; auto-contrôle **24/24** ; cèdre **12/12** ; châtaignier **12/12** ; chêne rouge **12/12** ; hêtre 12/12 ; empreintes figées après chargement **12/12** |
| `run-5b.log` | `run-5b` | code 0 : 290/290 (BLOCKED 2 préexistants, INFO 20) ; auto-contrôle 13/13 |
| `run-4d.log` | `run-4d` | code 0 : base **2037/2037** ; garde dendro sans violation, auto-contrôle 20/20 ; **Combes 26/26** ; harnais 4/4 |

Fichiers de résultats suivis par Git réécrits par ces passages : restaurés, jamais ajoutés au commit.
