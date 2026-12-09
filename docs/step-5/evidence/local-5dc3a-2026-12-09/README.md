# Preuves LOCALES 5D-C3a, étape A (verrouillage des 14 guides de stations fournis) — 2026-12-09 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/5dc3a-stations`, commit `595fce8` (au-dessus de `dd4fc6d` = `main`).
Aucune migration. Journaux bruts de `docker compose run --rm -T runner <commande>`, copiés sans modification.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-5da-1.log` | `run-5da` | code 0 : run-5c PASS (empreintes figées **12/12**) ; 5D-A1 **10/10** (A01 : 32 documents, `fr-cnpf-*` → `cnpf_technical` / `guide_sylvicole`, `fr-stations-*` → `other_technical` / `catalogue_stations` ; A02 : 115 citations sur leur page) ; inventaires inchangés **12/12** ; auto-contrôle **26/26** ; empreintes figées après chargement **12/12** |
| `run-5da-neg-a01.log` | `run-5da` avec `fr-stations-morvan-2015` déclaré `cnpf_technical` (manifeste modifié dans l'arbre de travail, restauré aussitôt, jamais commité) | code 1 attendu : **A01 FAIL**, 5D-A1 9/10, statut 5D-A FAIL — le test négatif est **réussi** |
| `run-5b.log` | `run-5b` | code 0 : 290/290 (BLOCKED 2 préexistants, INFO 20) ; auto-contrôle 13/13 |
| `run-combes-e2e.log` | `run-combes-e2e` | code 0 : Combes **26/26** ; harnais 4/4 (la base de tests 2037 de `run-4d` n'a pas été relancée : aucun fichier qu'elle couvre n'est modifié) |

Test négatif hors conteneur : `corpus_lot.py lint` sur une copie du manifeste Morvan déclaré réglementaire et muni d'une
URL → 2 erreurs attendues, obtenues (copie temporaire supprimée).

Fichiers de résultats suivis par Git réécrits par ces passages : restaurés, jamais ajoutés au commit.
