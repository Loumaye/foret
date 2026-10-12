# Preuves Docker — 5D-C1 (observation du sol et de la station)

Date : 2026-10-07

Statut : **5D-C1 — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Statut précédent : PARTIEL — validé localement, validation Docker en attente. Les preuves locales restent dans `../local-5d-c1-2026-10-07/`.

Deux natures de preuve, distinguées :

1. **Preuve brute réellement produite** — `docker-runner-artifacts/` : fichiers écrits par les runners Docker dans le dépôt (recopie automatique), copiés sans modification avec leur chemin d'origine. Serveur PostgreSQL 16.4 (Debian), PostGIS 3.4.3.
2. **Résultat rapporté par l'utilisateur** — `USER_EXECUTED_DOCKER_VALIDATION.md` : synthèse de la sortie console des quatre runners. La console complète n'a pas été déposée en fichier et n'est pas reconstituée.

## `docker-runner-artifacts/`

| Runner | Fichiers | Ce qu'ils établissent |
|---|---|---|
| run-4d | `docs/phase-a/results/migrations.log` | 0022 et 0022s APPLIED, puis « déjà appliquée » (idempotence) |
| run-4d | `docs/phase-a/results/db-checks.jsonl`, `db-tests.status` | 1002 contrôles, 1002 PASS (C1 131 dont E2E-C1 3 ; C1-S 15 ; UV-S 26 ; SR 18 ; SG 7 ; D2A 102) ; COMPLETED |
| run-4d | `docs/phase-a/results/spatial-tests.status` | EXECUTED (décompte 21/21 : rapporté) |
| run-4d | `docs/phase-a/results/c1-mutation-selftest.txt` | témoin 146 contrôles FAIL 0 ; 15/15 mutations détectées (dont détections spatiales C1-S03/04/06/07/10) |
| run-4d | `docs/phase-a/results/d1-mutation-selftest.txt`, `d2a-mutation-selftest.txt` | D1 10/10, D2a 12/12 |
| run-4d | `docs/step-4/results/e2e/status.json`, `e2e-checks.txt`, `selftest.jsonl` | Combes 26/26 PASS (PostGIS 3.4.3) ; harnais 4/4 |
| run-5b | `docs/step-5/results/5b/status.json`, `checks-5b.txt`, `selftest-5b.jsonl` | 290/290, BLOCKED 2 (B16, B34), INFO 20 ; auto-contrôle |
| run-5c | `docs/step-5/results/5c/status.json`, `summary.txt`, `frozen-5c.txt` | T1–T2c PASS, empreintes 12/12 — fichiers du run-5c **enchaîné par run-5da**, qui a recouvert ceux du run-5c autonome |
| run-5da | `docs/step-5/results/5da/status.json`, `summary.txt`, `checks-5da.txt`, `frozen-after-5da.txt`, `run-5c-status.json` | 5D-A PASS |

Fichiers non archivés :
- `docs/phase-a/results/migration-order.txt` (« 22 fichiers ») : écrit par `tooling/phase-a-run-all.sh`, non par run-4d ; l'ordre « 33 fichiers » est un résultat rapporté.
- `unit-tests.summary.txt` : sa régénération par ce run n'est pas établie.

## Limites

- C1 valide techniquement une structure de saisie. Il ne valide ni une classification pédologique, ni un référentiel de sols, ni un triangle textural, ni une méthode d'hydromorphie ou de réserve utile, ni un catalogue de stations, ni un diagnostic stationnel.
- Aucune validation pédologique ni juridique.
- Aucune donnée réelle des Combes créée (scénario TEST annulé en fin de fichier).

## Empreintes

- `SHA256SUMS.txt` : tous les fichiers de ce dossier (sauf lui-même), chemins relatifs au dossier.
- `CLOSURE.sha256` : fichiers créés ou modifiés par la clôture, chemins relatifs à la racine du dépôt.
