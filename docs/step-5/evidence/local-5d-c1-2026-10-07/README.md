# Preuves locales — 5D-C1 (observation du sol et de la station)

Date : 2026-10-07

Statut : **5D-C1 — PARTIEL : VALIDÉ LOCALEMENT, VALIDATION DOCKER EN ATTENTE ; NON VALIDÉ PÉDOLOGIQUEMENT NI JURIDIQUEMENT.**

Ce dossier contient **uniquement des sorties brutes réellement produites**, sur PostgreSQL 16.15 **sans PostGIS**, sur une copie de travail du dépôt. Il ne contient **aucune sortie Docker** : le téléchargement des images Docker Hub est refusé dans l'environnement de travail. C'est pourquoi le dossier `docker-5d-c1-2026-10-07/` n'a pas été créé. Aucun résultat Docker n'est rapporté ni reconstitué.

## `local-pg16-sans-postgis/`

| Fichier | Contenu |
|---|---|
| `01-migration-order.txt` | ordre des migrations : OK (33 fichiers) |
| `02-test-db.txt` | migrations en deux passes (0022 APPLIED, 0022s NOT_EXECUTED_MISSING_POSTGIS) ; base complète 911/911 PASS ; spatial NOT_EXECUTED_MISSING_POSTGIS |
| `03-c1-checks.jsonl` | les 131 contrôles C1 / E2E-C1, verdict PASS |
| `04-selftest-d1.txt` | auto-contrôle D1 : 10/10 |
| `05-selftest-d2a.txt` | auto-contrôle D2a : 12/12 |
| `06-selftest-c1.txt` | auto-contrôle C1 : témoin 131 contrôles sans échec, 15/15 mutations détectées |
| `07-unit-tests.txt` | tests unitaires 245/245 |
| `08-combes-e2e.txt` | Combes de bout en bout 26/26 ; harnais 4/4 |
| `09-run-5b.txt` | 5B 290/290, 2 BLOCKED historiques (B16, B34 : SER ↔ communes, couche officielle absente ; non causés par C1), 20 INFO ; auto-contrôle 13/13 ; fichiers vérifiés contre le verrou, sans téléchargement |
| `10-run-5c-5da.txt` | 5C : T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52, empreintes 12/12 ; 5D-A PASS |
| `11-spatial-c1-dryrun-stubs.txt` | **exécution À BLANC** des 15 tests spatiaux C1 avec PostGIS **simulé** : 13/15. C1-S02 (code 22023 du typmod) et C1-S13 (index GiST) ne peuvent pas passer sous simulation. **Ce n'est pas une validation spatiale.** |
| `dryrun-spatial-c1-stubs.sh` | script de cette exécution à blanc (base jetable, simulation documentée) |

## À ajouter après validation Docker par l'utilisateur

Il faudra ajouter les sorties brutes de `run-4d`, `run-5b`, `run-5c` et `run-5da`. Les résultats rapportés par l'utilisateur, s'ils ne sont pas archivés en fichier, iront dans une note distincte, comme pour D2a.

## Documents utilisateur

Les quatre documents fournis (USER_SUPPLIED_REFERENCE, droits UNKNOWN) **ne sont pas** dans ce dossier. Leurs empreintes et leur provenance sont décrites dans `5D_C1_SOIL_OBSERVATION_IMPLEMENTATION.md` § D. Le manifeste source-aware, hors git, se trouve dans `data/reference/user_supplied/5D_C1/`.

## Empreintes

- `SHA256SUMS.txt` : tous les fichiers de ce dossier (sauf lui-même), chemins relatifs au dossier.
- `DELIVERABLES.sha256` : fichiers créés ou modifiés par C1, chemins relatifs à la racine du dépôt.
