# Preuves LOCALES 5D-D2c lots M1 et G2b — 2026-12-08 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/d2c-martelage-steres` (au-dessus de `9f633f7`), 53 migrations (aucune nouvelle).
Lot M1 : fiche de martelage (comptage par essence, classe de diamètre et qualité déclarée ; volumes NON ÉVALUABLES tant que le lot M2 n'existe pas).
Lot G2b : stères dans les fichiers pour Excel, uniquement avec un coefficient de conversion déclaré et sourcé par l'utilisateur.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-4d.log` | `docker compose run --rm runner run-4d` | code 0 : base **2006/2006** ; M1 auto-contrôle **12/12** mutations détectées ; fiche de martelage de bout en bout **8/8** ; G2b auto-contrôle **8/8** mutations détectées ; orchestrateur **14/14** (dont CC-13 et CC-14 pour les stères) ; G2 9/9 ; H2 9/9 ; barème depuis les mesures 7/7 ; saisie de barème 10/10 ; **Combes 26/26** ; harnais 4/4 |
| `run-5b.log` | `… run-5b` | code 0 : 290/290 (BLOCKED 2 préexistants, INFO 20), 13/13 |
| `run-5c.log` | `… run-5c` | code 0 : empreintes figées **12/12** |
| `run-5da.log` | `… run-5da` | code 0 : 5D-A PASS (10/10, 12/12, 23/23) |
| `typecheck-unit.log` | `tsc` et unitaires | tsc **0 erreur** ; unitaires **475/475** |

Fichiers de résultats suivis par Git réécrits : jamais ajoutés au commit.
