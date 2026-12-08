# Preuves LOCALES 5D-D2c lot H — 2026-12-08 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/d2c-baremes-personnels` (au-dessus de `2b6fa01`), 53 migrations (0001 → 0042).

| Fichier | Commande | Résultat |
|---|---|---|
| `run-4d.log` | `docker compose run --rm runner run-4d` | code 0 : ordre des migrations OK (53) ; base **2006/2006** ; lot H base **7/7**, module pur **12/12**, saisie de bout en bout **10/10** ; tous les auto-contrôles antérieurs PASS ; PE21 (53) ; **Combes 26/26** |
| `run-5b.log` | `… run-5b` | code 0 : 290/290 (BLOCKED 2 préexistants) |
| `run-5c.log` | `… run-5c` | code 0 : empreintes figées **12/12** |
| `run-5da.log` | `… run-5da` | code 0 : 5D-A PASS |
| `typecheck-unit.log` | `tsc` et unitaires | tsc **0 erreur** ; unitaires **451/451** |

Avant cette campagne, un contrôle rapide (non conservé, hors campagne) a montré qu'une clé vers `core.attachment` dans 0042
violait les gardes historiques D116-S03 et S1R-S03 (14 + 14 clés) ; 0042, non commitée, a été corrigée (colonne retirée) avant
la campagne ci-dessus. Fichiers de résultats suivis par Git réécrits : jamais ajoutés au commit.
