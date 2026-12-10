# Preuves LOCALES 5D-C3a, étape C (lot IGN : 23 guides et catalogues de stations de la base IGN) — 2026-12-10 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/5dc3a-lot-ign` (au-dessus de `b93fc83`, branche `feat/5dc3a-inventaires-morvan-autunois`), arbre de travail avant commit.
Aucune migration. Journaux bruts de `docker compose run --rm -T runner run-5da`, copiés sans modification.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-5da-1.log` | `run-5da` | code 0 : run-5c PASS (empreintes figées **12/12**) ; prepare 55 documents, 140 citations ; 5D-A1 **10/10** (A01 : 55 documents dont 23 copies IGN `official_copy` avec URL et date ; A02 : 140 citations sur leur page) ; inventaires 5D-A **12/12**, auto-contrôle **26/26**, guides CNPF **12/12**, Morvan **9/9**, Autunois **8/9 + 1 NON_EVALUABLE** (inchangés) ; empreintes figées après chargement **12/12** |
| `run-5da-neg-a01.log` | `run-5da` avec `fr-ign-stations-sundgau-1989` déclaré `cnpf_technical` (manifeste modifié dans l'arbre de travail, restauré aussitôt, jamais commité) | code 1 attendu : **A01 FAIL**, 5D-A1 9/10, statut 5D-A FAIL — le test négatif est **réussi** |

run-5b et run-4d non relancés : aucun fichier qu'ils couvrent n'est modifié.
Fichiers de résultats suivis par Git réécrits par ces passages : restaurés, jamais ajoutés au commit.
