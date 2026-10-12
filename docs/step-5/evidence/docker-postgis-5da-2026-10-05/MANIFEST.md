# Preuve Docker PostGIS — étapes 5D-A1 / 5D-A2 et non-régression 5B / 5C (2026-10-05)

Exécution faite par l'utilisateur sur son poste (Docker, PostgreSQL 16 + PostGIS), dans le dépôt
`foret-5DA_A1A2/foret`. L'archive renvoyée (`foret-5DA_A1A2.zip`) contenait les fichiers de résultats recopiés par
les commandes Docker dans `docs/step-5/results/` ; ceux conservés ici en sont des **copies non modifiées**.
Les journaux de console bruts (`Tee-Object`) n'ont pas été transmis : ils ne sont pas archivés et ne sont pas
reconstitués. Les chiffres ci-dessous sont lus dans les fichiers archivés.

| Commande | Contrôle | Résultat | Fichier |
| --- | --- | --- | --- |
| `run-5b` | lots 5B | lint 0 erreur (3 lots) ; 19 fichiers VERIFIED ; 3 fichiers COG 2026 réellement retéléchargés, identiques au verrou (observation `chain_fetch` du 2026-10-05 dans la copie du verrou) | `5b/lint.txt`, `5b/fetch-report.jsonl`, `5b/sources.lock.after-fetch.json` |
| `run-5b` | contrôles 5B | **290/290 PASS ; 2 BLOCKED (B16, B34 : communes ↔ SER) ; 20 INFO** | `5b/checks-5b.txt`, `5b/status.json` (2026-10-05T15:31:49Z) |
| `run-5b` | auto-contrôle de la chaîne | 13/13 PASS | `5b/selftest-5b.jsonl` |
| `run-5da` → `run-5c` | inventaire 5C ; auto-contrôles | 863 PASS / 0 FAIL / 0 BLOCKED / 28 INFO ; 14/14, 25/25, 19/19, 16/16, 21/21 ; 19/19 fichiers VERIFIED | `5da/run-5c.log`, `5c/summary.txt` |
| `run-5da` → `run-5c` | cas sémantiques ; contrôles 5C | 360/360 ; T1 38/38, T2a 44/44, T2b 44/44, T2c 52/52 ; 0 BLOCKED, 0 INFO | `5c/status.json` (2026-10-05T15:43:18Z) |
| `run-5da` → `run-5c` | empreintes figées T1 / T2a / T2b / T2c | 12/12 PASS | `5c/frozen-5c.txt` |
| `run-5da` | lots CNPF | lint 0 erreur (2 lots) ; 2 fichiers VERIFIED, `user_supplied`, jamais téléchargés | `5da/lint.txt`, `5da/files.jsonl` |
| `run-5da` | inventaire 5D-A2 | 12/12 PASS ; 632 relevés ; 0 BLOCKED ; auto-contrôle 23/23 altérations détectées | `5da/inventory-check.jsonl`, `5da/inventory-selftest.jsonl` |
| `run-5da` | préparation | 2 documents, 15 citations, aucun territoire ; `load.sql` `c9343cc7…` (identique au passage local) | `5da/prepare.txt`, `5da/load-5da.sha256` |
| `run-5da` | chargement deux fois ; contrôles A01–A10 | 10/10 PASS ; empreintes figées après chargement 12/12 | `5da/checks-5da.txt`, `5da/frozen-after-5da.txt` |
| `run-5da` | statut | PASS (2026-10-05T15:43:31Z) | `5da/status.json`, `5da/summary.txt` |

- Validation **technique** du périmètre testé. Aucune validation juridique ; aucune validation humaine des
  empreintes (toutes `observed`) ; les références CNPF restent `cnpf_technical`, DRAFT / candidate, jamais réglementaires.
- Les deux BLOCKED 5B (B16, B34) sont connus depuis 5B et inchangés. Aucun BLOCKED en 5D-A.
- Le verrou du dépôt (`sources/corpus/sources.lock.json`) n'a **pas** été modifié : l'observation `chain_fetch` des
  trois fichiers COG ne figure que dans `5b/sources.lock.after-fetch.json`.

`SHA256SUMS.txt` est créé le 2026-10-05 sur les fichiers reçus : il atteste leur intégrité à partir de cette date.

**Addendum (2026-10-05, après archivage).** La phrase ci-dessus sur le verrou décrit l'état au moment du passage.
L'observation `chain_fetch` des trois fichiers COG a ensuite été reportée dans le verrou canonique, sur décision de
l'utilisateur, sans autre changement (statut `observed`, aucune validation humaine). Les copies de résultats de ce
dossier ne sont pas modifiées ; seul ce `MANIFEST.md` a reçu cet addendum, et `SHA256SUMS.txt` a été régénéré en
conséquence.

