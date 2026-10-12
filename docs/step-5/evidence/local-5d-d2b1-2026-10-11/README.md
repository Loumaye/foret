# Preuves LOCALES 5D-D2b.1 — 2026-10-11 (exécutions de l'assistant, PAS une validation Docker)

Environnement : PostgreSQL 16.15 (Ubuntu) avec PostGIS 3.4.2 installé dans l'environnement de l'assistant (et une
exécution avec PostGIS masqué) ; Node 22.22.0 ; pnpm 10.28.0. Dépôt : état livré (migrations 0001 → 0035, 46 fichiers).
Aucune commande Docker n'a été lancée ; aucun dossier `docker-*` n'a été créé ; `STATUS.md` n'est pas modifié.

| Fichier | Commande | Résultat |
|---|---|---|
| `01-migration-order.txt` | `node tooling/check-migration-order.ts` | OK (46 fichiers) |
| `02-typecheck-run1-echec.txt` | vérification de types, première exécution | ÉCHEC (types du test et de l'outil, corrigés ensuite ; journal conservé) |
| `02-typecheck.txt` | `tsc -p <config équivalente> --noEmit` (tsc 6.0.3, `@types/node` 26.1.2 hors dépôt) | OK |
| `03-purity.txt` | `node tooling/check-purity.ts` | 57 fichiers du cœur pur, aucune violation |
| `04-unit-tests-run1.txt`, `04-unit-tests.txt` (+ `04b-unit-checks.jsonl`) | `node tooling/run-unit-tests.ts` | 296/296 PASS (dont 19 tests D2B1U) |
| `05-test-db-postgis.txt` (+ `05c`, `05d-d2b1-checks.jsonl`) | `bash packages/db/scripts/test-db.sh` (PostGIS) | **1730/1730 PASS** (1553 historiques + 177 D2B1) |
| `05e-test-db-sans-postgis.txt` (+ `05g`) | idem, PostGIS masqué | **1639/1639 PASS** (1462 historiques + 177 D2B1) |
| `06-spatial.txt` | `node tooling/verify-spatial.ts` | conforme |
| `07-selftest-*.txt` | les 14 auto-contrôles SQL par mutations de `run-db-tests.sh` | tous PASS ; D2b.1 : préalable CA-24 PASS, 32/32 mutations détectées (`07z-d2b1-mutation-selftest.txt`) |
| `08*-…` | 5D-C2c / C2d / C2e : bouts en bout et auto-contrôles | tous PASS ; `08e` : premier passage ÉCHEC PE21 (compte de migrations 44 → 46, attendu mis à jour) conservé dans `08e-slope-entry-e2e-run1-echec-PE21.txt`, second passage 24/24 PASS |
| `09-measurement-e2e.txt` (+ `09b`) | `bash tooling/inventory/measurement-e2e.sh` | 12/12 PASS |
| `10-measurement-engine-mut.txt` (+ `10b`) | `bash tooling/inventory/selftest-measurement-engine-mutations.sh` | témoin PASS, 18/18 mutations détectées |
| `11-combes-e2e.txt` | `bash tooling/e2e/combes-e2e.sh` (exécution locale, sources Combes présentes) | 26/26 PASS ; `inputs_hash` strict `ed479775…` et usable_plots_only `eb40542f…` = golden |
| `12-guard-5c.txt` | garde du périmètre figé 5C (`rules_5c.perimeter_violations()`) | aucune violation |

Non exécutés (NON_EXECUTED) : `run-4d`, `run-5b`, `run-5c`, `run-5da` et toute commande Docker (interdits par
l'autorisation) ; les 12 empreintes figées 5C n'ont donc pas été recalculées ici — les fichiers du corpus 5C et le moteur
4C ne sont pas modifiés, et la garde du périmètre 5C ne signale aucune migration.
Les fichiers `db-tests.notices` complets (1,3 Mo chacun) ne sont pas archivés : ils sont régénérés par `test-db.sh`.
