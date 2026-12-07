# Preuves LOCALES 5D-D2c lot C — 2026-12-07 (contrôles de l'assistant dans le conteneur Docker du dépôt, PAS une validation Docker de l'utilisateur)

Contexte : le PC de François ne dispose ni de PostgreSQL, ni de pnpm, ni de TypeScript. Avec son accord (07/12/2026),
l'assistant a lancé lui-même les quatre commandes du conteneur (`docker compose run --rm runner …`) **comme contrôles
locaux**. Ces journaux ne remplacent pas la campagne Docker que François lance lui-même ; ils ne valent pas « validé sous
Docker ». Branche `feat/d2c-catalogue-protocoles`, copie de travail du lot C (48 migrations, 0001 → 0037).

| Fichier | Commande | Résultat (code 0 sauf mention) |
|---|---|---|
| `run-4d.log` | `docker compose run --rm runner run-4d` | base **1898/1898** ; spatial 21/21 ; garde dendro sans violation ; tous les auto-contrôles historiques PASS (D2b.1 32/32, D2c 20/20, compas + cubage 29/29, garde dendro 20/20…) ; **lot C base 32/32**, **lot C moteurs 28/28** ; PE21 PASS (48 migrations) ; **Combes 26/26** ; harnais 4/4 |
| `run-5b.log` | `… run-5b` | **290/290**, BLOCKED 2 (B16, B34 préexistants), INFO 20 ; auto-contrôle 13/13 |
| `run-5c.log` | `… run-5c` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; **empreintes figées 12/12** |
| `run-5da.log` | `… run-5da` | 5D-A1 10/10 ; inventaire 12/12 ; 23/23 altérations ; empreintes 12/12 après chargement |
| `typecheck.log` | `tsc -p tsconfig.json --noEmit` dans le conteneur (tsc 6.0.3 et `@types/node` 22 installés hors dépôt) | 0 erreur (`rc=0`) |

Contrôles également rejoués directement sur le PC (Node 22.16, `--experimental-strip-types`) : tests unitaires
**396/396**, pureté (69 fichiers, aucune violation), garde dendro (128 fichiers, 13 exceptions historiques, aucune
violation), ordre des migrations (48 fichiers).

Les lignes « NativeCommandError » en tête des journaux sont des messages d'état de `docker compose` capturés par
PowerShell, pas des erreurs de test. Les passages réécrivent des fichiers de résultats suivis par Git
(`docs/phase-a/results`, `docs/step-*/results`) : ce sont des sorties, jamais ajoutées au commit du lot.