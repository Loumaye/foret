# Preuves locales — 5D-C2b2a (référentiels sûrs et extensions pédologiques minimales)

Date : 2026-10-07

Statut : **5D-C2b2a — PARTIEL : VALIDÉ LOCALEMENT POUR LE PÉRIMÈTRE TECHNIQUE TESTÉ, VALIDATION DOCKER EN ATTENTE ; NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Sorties brutes réellement produites sur PostgreSQL 16.15 **sans PostGIS**, sur une copie de travail du dépôt. Les fichiers
de code exécutés sont identiques octet pour octet aux fichiers livrés (comparaison faite après exécution). Aucune sortie
Docker : Docker n'est pas disponible dans l'environnement de travail, et aucun résultat Docker n'est reconstitué.

## `local-pg16-sans-postgis/`

| Fichier | Contenu |
|---|---|
| `01-migration-order.txt` | ordre des migrations OK (35 fichiers) |
| `02-test-db.txt` | `0024` APPLIED puis « déjà appliquée » ; base **1122/1122** (911 + C2a 120 + C2b2a 91) ; spatial NOT_EXECUTED_MISSING_POSTGIS |
| `03-c2b2a-checks.jsonl` | les 91 contrôles C2B2A / E2E-C2B2A, PASS |
| `03b-adapted-checks.jsonl` | les 4 contrôles gelés adaptés (R56, C1-43c, C2A-S00, C2A-S09), PASS avec leurs nouvelles attentes |
| `04` à `07b` | auto-contrôles D1 10/10 (témoin 223), D2a 12/12 (105), C1 15/15 (131), C2a 24/24 (120), **C2b2a 19/19 (91)** |
| `08-unit-tests.txt` | unitaires 245/245 (dont U14 avec la nouvelle nature `mass_density`) |
| `09-combes-e2e.txt` | Combes 26/26 |
| `10-run-5b.txt` | 5B 290/290, BLOCKED 2 historiques (B16, B34), INFO 20 ; B23 porte sur 95 tables (3 tables ajoutées par 0024), empreintes identiques |
| `11-run-5c-5da.txt`, `11b-run-5c.log` | 5D-A PASS (10/10, inventaire 12/12, auto-contrôle 23/23, empreintes 12/12) ; 5C T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12 |

Non exécuté localement : tests spatiaux (PostGIS absent).

## Empreintes

- `SHA256SUMS.txt` : fichiers de ce dossier (sauf lui-même).
- `DELIVERABLES.sha256` : fichiers créés ou modifiés par C2b2a, chemins relatifs à la racine du dépôt.
