# Preuves locales — 5D-C2a (socle des normalisations, méthodes et interprétations pédologiques)

Date : 2026-10-07

Statut : **5D-C2a — PARTIEL : VALIDÉ LOCALEMENT, VALIDATION DOCKER EN ATTENTE ; NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Ce dossier contient **uniquement des sorties brutes réellement produites**, sur PostgreSQL 16.15 **sans PostGIS**,
sur une copie de travail du dépôt dont les fichiers de code (`0023`, test C2a, auto-contrôle C2a, `run-db-tests.sh`)
sont identiques octet pour octet aux fichiers livrés. Il ne contient **aucune sortie Docker** (Docker n'est pas
disponible dans l'environnement de travail). Aucun résultat Docker n'est rapporté ni reconstitué.

## `local-pg16-sans-postgis/`

| Fichier | Contenu |
|---|---|
| `01-migration-order.txt` | ordre des migrations : OK (34 fichiers) |
| `02-test-db.txt` | migrations en deux passes (0023 APPLIED puis « déjà appliquée » ; 0022s NOT_EXECUTED_MISSING_POSTGIS) ; base 1031/1031 PASS (911 + 120 C2a) ; spatial NOT_EXECUTED_MISSING_POSTGIS |
| `03-c2a-checks.jsonl` | les 120 contrôles C2A / E2E-C2A, verdict PASS |
| `04-selftest-d1.txt` | auto-contrôle D1 : témoin 223, 10/10 |
| `05-selftest-d2a.txt` | auto-contrôle D2a : témoin 105, 12/12 |
| `06-selftest-c1.txt` | auto-contrôle C1 : témoin 131, 15/15 |
| `07-selftest-c2a.txt` | auto-contrôle C2a : témoin 120 contrôles FAIL 0, **24/24 mutations détectées** |
| `08-unit-tests.txt` | tests unitaires 245/245 |
| `09-combes-e2e.txt` | Combes de bout en bout 26/26 |
| `10-run-5b.txt` | 5B 290/290, 2 BLOCKED historiques (B16, B34 : SER ↔ communes), 20 INFO ; B23 porte désormais sur 92 tables (10 tables C2a ajoutées), empreintes avant / après identiques |
| `11-run-5c-5da.txt`, `11b-run-5c.log` | 5D-A PASS (10/10, inventaire 12/12, auto-contrôle 23/23, empreintes 12/12) ; 5C : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12 |

## À ajouter après validation Docker par l'utilisateur

Dossier `docker-5d-c2a-2026-10-07/` : sorties brutes de `run-4d`, `run-5b`, `run-5c`, `run-5da` ; les résultats
rapportés par l'utilisateur et non archivés en fichier iront dans une note distincte, comme pour D2a et C1.

## Empreintes

- `SHA256SUMS.txt` : tous les fichiers de ce dossier (sauf lui-même), chemins relatifs au dossier.
- `DELIVERABLES.sha256` : fichiers créés ou modifiés par C2a, chemins relatifs à la racine du dépôt.
