# Attestation Docker PostGIS — étape 5C, lot pilote T1 (validation finale, 2026-10-04)

**Nature** : attestation des résultats transmis par l'utilisateur ; les sorties brutes n'ont pas été archivées dans le
dépôt et ne seront pas reconstituées. Pour les passages suivants : `docs/step-5/DOCKER_PREUVES.md`.

Exécution faite par l'utilisateur sur son poste (Docker, PostgreSQL 16 + PostGIS), sur le dépôt `foret-5C_4.zip`
(commit `02a1602`, révision 3 de T1). Les résultats ci-dessous sont ceux **déclarés par l'utilisateur** le 2026-10-04.

**Fichiers bruts.** Aucun fichier de résultats Docker (`docs/step-5/results/5c/`, `phase-a-results/`, `e2e/`) n'a été
transmis pour cette exécution : aucun n'est archivé ici et aucun n'est reconstitué. Les fichiers présents dans
`docs/step-5/results/5c/` du dépôt sont ceux du dernier run **local** (PostgreSQL 16 sans PostGIS), et non ceux de
Docker. Pour compléter la preuve, déposer dans ce dossier les fichiers produits sous Docker. Les commandes `run-4d`,
`run-5b` et `run-5c` les recopient dans `docs/step-5/results/` et `docs/phase-a/results/` du dépôt monté.

| Commande | Contrôle | Résultat déclaré |
| --- | --- | --- |
| `run-4d` | contrôles base (migrations 0001–0019) | **502/502 PASS, 0 FAIL** |
| `run-4d` | tests spatiaux | 21/21 |
| `run-4d` | search_path PostGIS | 18/18 |
| `run-4d` | spatial étape 4 | 7/7 |
| `run-4d` | Combes de bout en bout | 26/26 |
| `run-4d` | harnais | 4/4 |
| `run-5b` | contrôles 5B | **287/287 PASS** ; 2 BLOCKED attendus (communes ↔ SER) ; 23 INFO |
| `run-5b` | auto-contrôle de la chaîne | 13/13 |
| `run-5c` | inventaire 5C | 831 PASS / 0 FAIL |
| `run-5c` | auto-contrôle de l'inventaire | 14/14 |
| `run-5c` | auto-contrôle du manifeste T1 | 25/25 |
| `run-5c` | fichiers 5B contre le verrou | 19/19 VERIFIED |
| `run-5c` | T1 chargé | 9 règles, 22 paramètres, 14 citations, 13 variables |
| `run-5c` | cas sémantiques synthétiques | 47/47 PASS |
| `run-5c` | contrôles 5C | **38/38 PASS** ; 0 BLOCKED ; 0 INFO |

**État du corpus.** Les 9 règles réelles sont en DRAFT / candidate ; aucune n'est ACTIVE. Aucune validation juridique
humaine n'est simulée. Les empreintes 5B restent `observed`, et les deux BLOCKED SER restent ouverts.

**Verdict de l'utilisateur.** Pilote 5C / T1 **VALIDÉ pour le périmètre testé**.
