# Preuves LOCALES 5D-D2c lot D — 2026-12-07 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Branche `feat/d2c-mesures-supplementaires` (au-dessus de `89456f2`), copie de travail du lot D, 49 migrations (0001 → 0038).
Les quatre commandes du conteneur ont été lancées par l'assistant **comme contrôles locaux** (accord de François du
2026-12-07 pour cet usage) ; elles ne remplacent pas la campagne Docker que François lance lui-même.

| Fichier | Commande | Résultat (code 0 sauf mention) |
|---|---|---|
| `run-4d.log` | `docker compose run --rm runner run-4d` | base **1944/1944** (1898 + 46 LDS) ; spatial PASS ; garde dendro sans violation ; auto-contrôles historiques PASS ; lot C 32/32 et 28/28 ; **lot D base 22/22**, **lot D moteurs 18/18** ; PE21 PASS (49 migrations) ; **Combes 26/26** ; harnais 4/4 |
| `run-5b.log` | `… run-5b` | **290/290**, BLOCKED 2 (B16, B34 préexistants), INFO 20 ; auto-contrôle 13/13 |
| `run-5c.log` | `… run-5c` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; **empreintes figées 12/12** |
| `run-5da.log` | `… run-5da` | 5D-A1 10/10 ; inventaire 12/12 ; 23/23 altérations ; empreintes 12/12 après chargement |
| `typecheck.log` | `tsc -p tsconfig.json --noEmit` (tsc 6.0.3, `@types/node` 22 hors dépôt), puis auto-contrôle lot D (moteurs) | 0 erreur ; 18/18 mutations détectées |
| `unit-and-static.log` | `node --test packages/*/test/*.test.ts` dans le conteneur (Node 22.23) | **410/410** (396 + 14 lot D) |

Note de traçabilité : la première vérification des types (après les quatre commandes) a révélé une erreur de typage dans le
test LDP-01 (champ `supplementary: undefined` volontaire, refusé par `exactOptionalPropertyTypes`). Correction : une
conversion de type explicite dans le test, sans aucun changement à l'exécution ; vérification des types, tests unitaires et
auto-contrôle des moteurs du lot D relancés ensuite : PASS. Les journaux `run-*.log` précèdent cette correction de test.
Sur le PC (Node 22.16) : pureté, garde dendro et ordre des migrations (49 fichiers) PASS.

Les lignes « NativeCommandError » en tête des journaux sont des messages d'état de `docker compose` capturés par PowerShell.
Les passages réécrivent des fichiers de résultats suivis par Git (`docs/phase-a/results`, `docs/step-*/results`) : ce sont
des sorties, jamais ajoutées au commit du lot.