# Preuves — 5D-D2a (observations de peuplement)

Date : 2026-10-07

Statut : **5D-D2a — VALIDÉ POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ SOUS DOCKER, NON VALIDÉ JURIDIQUEMENT.**

Statut précédent : PARTIEL — validé localement (PostgreSQL 16.15 sans PostGIS), validation Docker en attente.

Ce dossier distingue trois natures de preuve :

1. **Résultat rapporté par l'utilisateur** — `USER_EXECUTED_DOCKER_VALIDATION.md` : synthèse de la sortie console des quatre runners Docker (`run-4d`, `run-5b`, `run-5c`, `run-5da`), exécutés manuellement par l'utilisateur le 2026-10-07. La sortie console complète n'a pas été déposée en fichier et n'est pas reconstituée.
2. **Sorties brutes archivées (Docker)** — `docker-runner-artifacts/` : fichiers de résultats écrits par les runners eux-mêmes dans le dépôt (recopie automatique), copiés sans modification avec leur chemin d'origine. Serveur PostgreSQL 16.4 (Debian), PostGIS 3.4.3.
3. **Sorties locales antérieures** — `local-pg16-sans-postgis/` : validation locale du 2026-10-07, conservée telle quelle.

## Sorties brutes archivées — `docker-runner-artifacts/`

| Runner | Fichiers | Ce qu'ils établissent |
|---|---|---|
| run-4d | `docs/phase-a/results/migrations.log` | 0021 APPLIED, puis « déjà appliquée » (idempotence) |
| run-4d | `docs/phase-a/results/db-checks.jsonl`, `db-tests.status` | 856 contrôles, 856 PASS (D2A 102 + E2E 3 ; UV-S 26 ; SR 18 ; SP 7) ; COMPLETED |
| run-4d | `docs/phase-a/results/spatial-tests.status` | EXECUTED (décompte 21/21 : rapporté) |
| run-4d | `docs/phase-a/results/d1-mutation-selftest.txt`, `d2a-mutation-selftest.txt` | D1 10/10, D2a 12/12 mutations détectées |
| run-4d | `docs/phase-a/results/unit-tests.summary.txt` | tests unitaires exécutés |
| run-4d | `docs/step-4/results/e2e/status.json`, `e2e-checks.txt`, `selftest.jsonl` | Combes 26/26 PASS (PostGIS 3.4.3) ; harnais |
| run-5b | `docs/step-5/results/5b/status.json`, `checks-5b.txt`, `selftest-5b.jsonl` | 290/290 PASS, BLOCKED 2 (B16, B34), INFO 20 ; auto-contrôle |
| run-5c | `docs/step-5/results/5c/status.json`, `summary.txt`, `frozen-5c.txt` | T1–T2c PASS, empreintes 12/12 — fichiers du run-5c **enchaîné par run-5da**, qui a recouvert ceux du run-5c autonome |
| run-5da | `docs/step-5/results/5da/status.json`, `summary.txt`, `checks-5da.txt`, `frozen-after-5da.txt`, `run-5c-status.json` | 5D-A PASS |

Non archivé : `docs/phase-a/results/migration-order.txt` (« 22 fichiers »), écrit par `tooling/phase-a-run-all.sh` et non par run-4d ; l'ordre « 31 fichiers » est un résultat rapporté.

Les 2 BLOCKED de 5B sont préexistants (relations SER ↔ communes / appartenance SER, faute de couche géographique officielle) et ne sont pas causés par D2a.

## Sorties locales — `local-pg16-sans-postgis/`

Ces sorties ont été produites sur PostgreSQL 16.15, sans PostGIS, sur une copie de travail du dépôt.

- `01-migration-order.txt` — ordre des migrations : OK (31 fichiers).
- `02-test-db.txt` — migrations en deux passes et suite base complète : 780/780 PASS. Spatial : NOT_EXECUTED_MISSING_POSTGIS.
- `03-d2a-checks.jsonl` — les 105 contrôles D2A / E2E, verdict PASS.
- `04-selftest-d1.txt` — auto-contrôle D1 : 10/10 mutations détectées.
- `05-selftest-d2a.txt` — auto-contrôle D2a : témoin 105 contrôles sans échec, 12/12 mutations détectées.
- `05b-selftest-d2a-premiere-execution-M04-mal-visee.txt` — première exécution conservée telle quelle. La mutation M04 y visait une contrainte qui n'était pas la garde de base et n'était donc pas détectée. La mutation a été corrigée ; les tests n'ont pas été modifiés.
- `06-unit-tests.txt` — tests unitaires : 245/245.
- `07-combes-e2e.txt` — Combes de bout en bout : 26/26 PASS. Auto-contrôle du harnais : 4/4.
- `08-run-5b.txt` — 5B : 290/290 PASS, 2 BLOCKED connus, 20 INFO. Auto-contrôle : 13/13. Fichiers présents vérifiés contre le verrou, sans téléchargement.
- `09-run-5c-5da.txt` — 5C : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52. Empreintes figées : 12/12. 5D-A : PASS.

## Empreintes

- `SHA256SUMS.txt` — tous les fichiers de ce dossier (sauf lui-même), relatifs au dossier.
- `DELIVERABLES.sha256` — instantané de la livraison de l'implémentation (avant clôture), conservé tel quel : la migration, les tests, l'auto-contrôle et le runner y vérifient toujours ; les lignes `5D_D2A_IMPLEMENTATION.md` et `STATUS.md` désignent les versions d'avant clôture.
- `CLOSURE.sha256` — fichiers modifiés par la clôture (chemins relatifs à la racine du dépôt).

## Limites

- Aucune validation juridique.
- Aucun diagnostic, aucune recommandation, aucun scénario.
- Aucune donnée Combes réelle créée : le scénario de démonstration est intégralement marqué TEST et annulé en fin de fichier.
- D-9, D-10a à D-10f, D-22, D-24, DA-13 et l'identité permanente d'arbre restent ouvertes. D1-16 reste ouverte.
