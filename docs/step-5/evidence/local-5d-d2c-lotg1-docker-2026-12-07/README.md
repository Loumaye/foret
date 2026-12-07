# Preuves LOCALES 5D-D2c lot G1 — 2026-12-07 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/d2c-restitution-moteur` (au-dessus de `843948d`), 50 migrations (0001 → 0039). Commandes lancées par
l'assistant comme contrôles locaux.

| Fichier | Commande | Résultat |
|---|---|---|
| `run-4d.log` | `docker compose run --rm runner run-4d` | **ÉCHEC D'ENVIRONNEMENT, conservé tel quel** : « tar: ./docs/step-5: file changed as we read it » — l'assistant écrivait la documentation du lot pendant la copie du dépôt ; aucun test exécuté |
| `run-4d-2.log` | relance de `run-4d` (dépôt inchangé pendant le passage) | code 0 : base **1952/1952** (1944 + 8 LGS) ; lot C 32/32 et 28/28 ; lot D 22/22 et 18/18 ; **lot G1 base 4/4**, **moteur 13/13** ; PE21 PASS (50 migrations) ; **Combes 26/26** ; harnais 4/4 |
| `run-5b.log` | `… run-5b` | code 0 : **290/290**, BLOCKED 2 (B16, B34 préexistants), INFO 20 ; 13/13 |
| `run-5c.log` | `… run-5c` | code 0 : 38/38, 44/44, 44/44, 52/52 ; **empreintes figées 12/12** |
| `run-5da.log` | `… run-5da` | code 0 : 10/10 ; 12/12 ; 23/23 ; empreintes 12/12 après chargement |
| `typecheck-unit.log` | `tsc` puis tests unitaires (premier passage) | tsc : **1 erreur** (`DbhClassScheme` importé du mauvais paquet dans `lotg1.test.ts`) ; unitaires 421/421 |
| `typecheck-unit-2.log` | après correction de l'import (test seulement) | tsc **0 erreur** ; unitaires **421/421** |

Les passages `run-5b`, `run-5c` et `run-5da` précèdent la correction de l'import du test (aucun effet à l'exécution ni sur la
base). Les lignes « NativeCommandError » sont des messages d'état de `docker compose` capturés par PowerShell. Les fichiers
de résultats suivis par Git réécrits par ces passages ne sont jamais ajoutés au commit.