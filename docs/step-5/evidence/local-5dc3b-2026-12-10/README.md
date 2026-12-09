# Preuves LOCALES 5D-C3a, étape B (inventaires des guides de stations Morvan 2015 et Autunois-Pays d'Uchon) — 2026-12-10 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/5dc3a-inventaires-morvan-autunois`, commit `4433b8f` (au-dessus de `d29e5c2` = `main`).
Aucune migration. Journaux bruts de `docker compose run --rm -T runner <commande>`, copiés sans modification.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-5da-1.log` | `run-5da` | code 0 : run-5c PASS (empreintes figées **12/12**) ; 5D-A1 **10/10** ; inventaire 5D-A **12/12**, auto-contrôle **26/26** ; les 16 guides CNPF **12/12** ; **Autunois-Uchon 8/9 PASS + 1 NON_EVALUABLE** (S09 : scan sans couche texte, aucune vérification par la machine possible), auto-contrôle **15/15** ; **Morvan 2015 9/9 PASS**, auto-contrôle **17/17** ; empreintes figées après chargement **12/12** |
| `run-5b.log` | `run-5b` | code 0 : 290/290 (BLOCKED 2 préexistants, INFO 20) ; auto-contrôle 13/13 |

run-4d et Combes non relancés : aucun fichier qu'ils couvrent n'est modifié (les inventaires et `inventory_stations.py`
ne sont lus que par `run-5da`).

Fichiers de résultats suivis par Git réécrits par ces passages : restaurés, jamais ajoutés au commit.
