# Preuves locales 5D-S1 — décision 1 (0033) et seconde exécution complète — 2026-10-09

**Exécutions locales** (environnement de l'assistant, PostgreSQL 16.15 sans PostGIS). **Ce ne sont pas des validations
Docker** ; aucun journal Docker n'est contenu ni modifié ici. Statuts : 5D-C2e et 5D-S1 **EN COURS — VALIDATION DOCKER
EN ATTENTE**. Documentation : `docs/step-5/5D_S1_SECURITE_TRANSVERSALE.md` § J (et § F, § G, § H mis à jour).

| Fichier | Contenu |
|---|---|
| `sondes/probe-refs.sql`, `sondes/fixture-refs.sql` | sonde des neuf références à `core.attachment` (chemin applicatif réel, transaction annulée) |
| `probe-refs-before.txt` | sonde sur la base 0001 → 0032 (avant 0033) : défauts reproduits |
| `probe-refs-after.txt` | même sonde après 0033 |
| `counterproof-without-0033.txt` | test S1R sur la base sans 0033 : 30 FAIL / 89 (défauts), 59 PASS (comportements conservés) |
| `s1-attachment-refs-mutation-selftest.txt` | rapport de l'auto-contrôle par mutations 0033 (14/14, contre-épreuve Z00 comprise) |
| `sondes/exception-0030-check.py`, `exception-0030.txt` | contrôles positifs et négatifs de l'exception nominative 0030 du garde-fou 5C (5/5) |
| `rules-selftest-t2c.jsonl` | auto-contrôle T2c du garde-fou 5C (30/30, dont TC14h, TC14i, TC14j) |
| `01-…` à `14-…` | seconde exécution complète des validations locales (commande exécutée et code de retour en fin de fichier) |

Les résultats de `run-5b` / `run-5c` / `run-5da` écrits dans `docs/step-5/results/` par l'exécution locale ont été
restaurés à leur état antérieur (non versionnés par ce lot) ; seul `rules-selftest-t2c.jsonl` est copié ici.
