# Preuves DOCKER 5D-D2c — fichiers de résultats régénérés par `run-4d`, `run-5b`, `run-5c`, `run-5da` (2026-10-12)

Campagne Docker exécutée par **François** sur son poste (branche `feat/inventaire-compas-cubage`, base `27718dd`). Ce dossier a
été constitué par l'assistant le 2026-10-12, **sans relancer Docker**, en **copiant** (`cp -p`) les fichiers de résultats que
les commandes du runner ont recopiés dans le dépôt (`docs/phase-a/results/`, `docs/step-4/results/`, `docs/step-5/results/`).
Les fichiers d'origine restent en place, modifiés dans l'arbre de travail : rien n'a été restauré, supprimé ni réécrit.

## Ce que ce dossier contient — et ne contient pas

- `results/<chemin d'origine>` : copie octet pour octet des **49** fichiers de résultats modifiés ou nouveaux par rapport à
  `27718dd` (liste : `regenerated-files.txt` ; statistiques de différences : `diff-stat-vs-27718dd.txt`).
- **Aucun journal console brut** (`run-4d.log`, `run-5b.log`, `run-5c.log`, `run-5da.log`) n'est présent dans le dépôt : ces
  journaux, examinés par François avec ChatGPT, ne sont **pas** archivés ici ; aucun n'a été reconstitué.
- **Codes de sortie** : non contenus dans ces fichiers ; « code 0 » pour les quatre commandes est **rapporté par
  l'utilisateur**.

## Provenance établie par le contenu des fichiers

- Serveur `PostgreSQL 16.4 (Debian 16.4-1.pgdg110+2)` et `Node v22.23.3` (en-têtes des auto-contrôles) : environnement
  Docker du runner, distinct de l'environnement local de l'assistant (PostgreSQL 16.15, Node 22.22.0).
- Horodatages internes (UTC) : auto-contrôles `run-4d` de 12:04:51Z à 12:24:15Z, Combes 12:29:22Z ; `run-5b` terminé
  15:06:56Z ; `run-5da` (avec son passage `run-5c` enchaîné) terminé 15:26:26Z / 15:26:30Z.
- **Limite** : les fichiers de `docs/step-5/results/5c/` portent tous l'horodatage de `run-5da` (15:26:30) : la commande
  `run-5da` relance `run-5c` et réécrit ces fichiers. Les sorties propres à la commande autonome `run-5c` ont donc été
  **écrasées par l'exécution enchaînée** (même contrôle, même résultat PASS) ; le résultat de la commande autonome n'est
  attesté que par le récapitulatif de l'utilisateur.

## Résultats lus dans les fichiers

| Commande | Fichiers | Résultat lu |
|---|---|---|
| `run-4d` | `phase-a/results/migrations.log`, `migration-status.txt`, `db-checks.jsonl`, `db-tests.stdout`, `*-mutation-selftest.txt`, `measurement-e2e.txt`, `pedo-*.txt`, `step-4/results/e2e/status.json` | 47 migrations APPLIED puis seconde passe (47 « déjà appliquée ») ; `0036_volume_method_catalogue APPLIED` ; **1821** contrôles PASS, 0 FAIL, dont **91 D2C** ; auto-contrôle **D2c 20/20** (préalable PASS) ; **compas + cubage 29/29** ; D2b.1 32/32 (CA-24 PASS) ; D1 10/10, D2a 12/12, C1 15/15, C2a 24/24, C2b2a 19/19, D1-16 22/22, C2b2b 16/16, pedo-engine 14/14, pedo-restitution 12/12, slope-entry 14/14, 0027 8/8, 0028 12/12 + 6/6, 0029 10/10 + 3/3, S1 25/25 + 5/5, S1R 14/14, measurement-engine 18/18 ; 5D-C2e 24/24 (PE21 PASS, 47 migrations) ; D2b.1 bout en bout 12/12 ; **Combes 26/26** |
| `run-5b` | `step-5/results/5b/*` | « Contrôles 5B : **290/290** PASS ; BLOCKED 2 ; INFO 20 » ; BLOCKED = **B16, B34** (relations SER ↔ communes, préexistants) ; auto-contrôle **13/13** |
| `run-5c` | `step-5/results/5c/*` (réécrits par `run-5da`, voir limite) | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; empreintes figées 12/12 |
| `run-5da` | `step-5/results/5da/*` | run-5c PASS ; **5D-A1 10/10** ; inventaire **12/12** ; **23/23** altérations détectées ; empreintes figées **12/12** après chargement |

Empreintes figées 5C : `step-5/results/5c/frozen-5c.jsonl`, `frozen-5c.txt` et `step-5/results/5da/frozen-after-5da.jsonl`
sont **identiques** à `27718dd` (non modifiés par la campagne).

## Nature des différences avec `27718dd`

Les fichiers de résultats suivis par git contenaient les sorties de la campagne D2b.1 ; la campagne D2c les a réécrits.
Différences observées : horodatages, empreintes de bases jetables (UUID, dates, nouvelles tables 0036 : « 113 → 118 tables »
dans B23), nouveaux contrôles D2C (`db-checks.jsonl`, `db-tests.stdout`, `schema.sql`), 47 migrations au lieu de 46. Aucune
différence de verdict. Les versions D2b.1 restent dans l'historique git (`27718dd`) et dans
`evidence/docker-5d-d2b1-2026-10-11/`.

## Intégrité

`SHA256SUMS.txt` couvre `results/**`, `regenerated-files.txt` et `diff-stat-vs-27718dd.txt` (manifeste non circulaire : ni
lui-même ni ce README). Vérification : `sha256sum -c SHA256SUMS.txt` depuis ce dossier.
