# Preuves LOCALES 5D-D2c lot M3 — 2026-12-08 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/d2c-martelage-pratique` au-dessus de `0b7f76e` (= `main`). 54 migrations (aucune nouvelle : le lot M3 n'ajoute que des outils et le moteur pur `grading.ts`).
Lot M3 : martelage pratique — modèles d'échelle avec leur référence, feuille Excel de notation préremplie, import (à blanc puis réel) des notes, fiche de martelage avec les notes importées.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-4d.log` | `docker compose run --rm runner run-4d` | code 0 : base **2037/2037** ; M3 auto-contrôle **16/16** mutations détectées ; martelage pratique de bout en bout **12/12** (MG-01 → MG-12) ; M2 14/14, 3/3 et 9/9 ; M1 12/12 et 8/8 ; orchestrateur 18/18 ; garde dendro PASS (20/20 mutations) ; PE21 (54 migrations) PASS ; **Combes 26/26** ; harnais 4/4 |
| `run-5b.log` | `… run-5b` | code 0 : 290/290 (BLOCKED 2 préexistants, INFO 20), 13/13 |
| `run-5c.log` | `… run-5c` | code 0 : empreintes figées **12/12** |
| `run-5da.log` | `… run-5da` | code 0 : 5D-A PASS (10/10, 12/12, 23/23) |
| `typecheck-unit.log` | `tsc` et unitaires | tsc **0 erreur** ; unitaires **494/494** |

Fichiers de résultats suivis par Git réécrits : jamais ajoutés au commit.
