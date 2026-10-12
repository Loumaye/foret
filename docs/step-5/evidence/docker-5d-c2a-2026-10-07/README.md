# Preuves Docker — 5D-C2a (socle des normalisations, méthodes et interprétations pédologiques)

Date : 2026-10-07

Statut : **5D-C2a — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Statut précédent : PARTIEL — validé localement, validation Docker en attente. Les preuves locales restent dans
`../local-5d-c2a-2026-10-07/` (elles portent sur la version du test antérieure à la correction COLLATE "C").

Deux natures de preuve, distinguées :

1. **Preuve brute réellement produite** — `docker-runner-artifacts/` : fichiers écrits par les runners Docker dans le
   dépôt (recopie automatique), copiés sans modification avec leur chemin d'origine (comparaison octet à octet faite à
   la copie). PostGIS 3.4.3 (d'après `e2e/status.json`).
2. **Résultat rapporté par l'utilisateur** — `USER_EXECUTED_DOCKER_VALIDATION.md` : synthèse de la sortie console
   des quatre runners, du premier `run-4d` (1121/1122) et des deux tentatives `run-5c` bloquées par le réseau. La
   console complète n'a pas été déposée en fichier et n'est pas reconstituée.

## `docker-runner-artifacts/` (26 fichiers)

| Runner | Fichiers | Ce qu'ils établissent |
|---|---|---|
| run-4d (final) | `docs/phase-a/results/migrations.log` | `0023_pedo_foundation.sql` « déjà appliquée » au second passage (idempotence) |
| run-4d (final) | `docs/phase-a/results/db-checks.jsonl`, `db-tests.status` | 1122 contrôles, 1122 PASS, 0 FAIL (C2A / E2E-C2A 120 dont C2A-S03 PASS ; C1-S 15 ; UV-S 26 ; SR 18 ; SG 7) ; COMPLETED |
| run-4d | `docs/phase-a/results/spatial-tests.status` | EXECUTED (décomptes 21/21 et positions 7/7 : rapportés) |
| run-4d | `docs/phase-a/results/c2a-mutation-selftest.txt` | témoin 120 contrôles FAIL 0 ; **24/24 mutations détectées** |
| run-4d | `c1-`, `d1-`, `d2a-mutation-selftest.txt` | C1 15/15 (témoin 146), D1 10/10 (témoin 223), D2a 12/12 (témoin 105) |
| run-4d | `docs/step-4/results/e2e/status.json`, `e2e-checks.txt`, `selftest.jsonl` | Combes 26/26 PASS (PostGIS 3.4.3) ; harnais 4/4 |
| run-5b | `docs/step-5/results/5b/status.json`, `checks-5b.txt`, `selftest-5b.jsonl` | 290/290, BLOCKED 2 (B16, B34), INFO 20 ; auto-contrôle 13/13 |
| run-5c | `docs/step-5/results/5c/status.json`, `summary.txt`, `frozen-5c.txt` | T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12 — fichiers du run-5c **enchaîné par run-5da** (fin 18:51:21Z), qui a recouvert ceux du run-5c autonome |
| run-5da | `docs/step-5/results/5da/status.json`, `summary.txt`, `checks-5da.txt`, `frozen-after-5da.txt`, `run-5c-status.json`, `inventory-check.jsonl`, `inventory-selftest.jsonl`, `lint.txt`, `prepare.txt` | 5D-A1 10/10 ; inventaire 12/12 (632 entrées, BLOCKED 0) ; auto-contrôle 23/23 ; lint 0 erreur / 2 lots ; 2 documents, 15 citations ; run-5c interne PASS ; empreintes 12/12 ; PASS |

Fichiers non archivés :
- `docs/phase-a/results/migration-order.txt` (« 22 fichiers ») : écrit par `tooling/phase-a-run-all.sh`, non par
  run-4d ; l'ordre « 34 fichiers » est un résultat rapporté.
- `unit-tests.summary.txt` : sa régénération par ce run n'est pas établie.
- Aucune trace fichier du premier run-4d (1121/1122) ni des deux tentatives run-5c bloquées : leurs fichiers ont été
  recouverts ou n'ont pas été écrits ; ces faits sont rapportés.

## Limites

C2a valide techniquement le comportement du logiciel autour des référentiels et méthodes. Il ne valide ni le
Référentiel pédologique 2008, ni le triangle AISNE_JAMAGNE_15, ni la typologie humus, ni Bruand 2004 (non activé), ni
une RU, ni un diagnostic pédologique ou stationnel. Aucune validation pédologique ni juridique.

## Empreintes

- `SHA256SUMS.txt` : tous les fichiers de ce dossier (sauf lui-même), chemins relatifs au dossier.
- `CLOSURE.sha256` : fichiers créés ou modifiés par la clôture, chemins relatifs à la racine du dépôt, plus l'état
  final des fichiers de code C2a (non modifiés par la clôture).
