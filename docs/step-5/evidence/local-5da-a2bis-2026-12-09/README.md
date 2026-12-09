# Preuves LOCALES 5D-A2 bis (inventaire du guide hêtre) — 2026-12-08/09 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/5da-a2bis-inventaire-hetre`, commit `8b31f54` (au-dessus de `a2fe1c6` = `main`). Aucune migration.
Journaux bruts de `docker compose run --rm -T runner <commande>`, copiés sans modification.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-5da-1-intermediaire.log` | `run-5da` (passage intermédiaire du 08/12, avant l'inventaire complet ; conservé) | code 0 ; auto-contrôle 23/23 à ce moment-là |
| `run-5da-2.log` | `run-5da` sur `8b31f54` | code 0 : run-5c PASS (T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes figées 12/12) ; 5D-A1 10/10 ; inventaire 5D-A2 12/12 (632 relevés) ; auto-contrôle **24/24** ; inventaire hêtre **12/12 (621 relevés)** ; empreintes figées après chargement 12/12 |
| `run-5b.log` | `run-5b` | code 0 : 290/290 (BLOCKED 2 préexistants, INFO 20) ; auto-contrôle 13/13 |
| `run-4d-1-interrompu.log` | `run-4d` (interrompu par une coupure de session, pas par un échec ; conservé) | incomplet |
| `run-4d-2.log` | `run-4d` | code 0 : base **2037/2037** ; garde dendro 20/20 mutations détectées ; **Combes 26/26** ; harnais 4/4 |

Fichiers de résultats suivis par Git réécrits par ces passages : jamais ajoutés au commit.
