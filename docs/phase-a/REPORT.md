# Compte rendu d'exécution — étapes 1 et 2, ajustements v2.2, étape 3

Généré par `tooling/build-report.ts` le 2026-10-04T11:55:17.678Z à partir des résultats réels d'exécution.

## Synthèse

| Bloc | Résultat réel |
| --- | --- |
| Vérification de types (`tsc --noEmit`, mode strict) | exécutée, 0 erreur (results/typecheck.txt) |
| Frontières du cœur pur | exécutée, 0 violation (results/purity.txt) ; sonde négative détectée (results/purity-negative-probe.txt) |
| Tests unitaires (node:test) | 220 tests, 220 réussis, 0 échec(s) — 229 contrôles enregistrés, 229 PASS |
| Tests base (PostgreSQL 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1)) | 409 contrôles, 409 PASS, 0 FAIL |
| Tests base — exécution réelle avec PostGIS (Docker Desktop, PostgreSQL 16 + PostGIS 3.4) | 189 contrôles, 189 PASS, 0 FAIL ; S01–S08 + G01–G13 : 21/21 PASS ; SR01–SR18 : 18/18 PASS (docs/step-3/evidence/docker-postgis-2026-10-03) |
| Tests spatiaux dans cet environnement | NOT_EXECUTED_MISSING_POSTGIS (PostGIS absent) |

Environnement : Node v22.22.0, TypeScript 6.0.3, pnpm 10.28.0, PostgreSQL 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1), PostGIS disponible : non.

## 1. Arborescence

```text
foret/
├─ .github/
│  └─ workflows/
│     └─ ci.yml
├─ apps/
│  └─ README.md
├─ docker/
│  └─ runner/
│     ├─ Dockerfile
│     ├─ run-5b.sh
│     ├─ run-combes-e2e.sh
│     └─ run-db-tests.sh
├─ docs/
│  ├─ phase-a/
│  │  ├─ results/
│  │  │  └─ (résultats générés par l'exécution)
│  │  ├─ DECISIONS.md
│  │  └─ REPORT.md
│  ├─ postgis-docker/
│  │  └─ WINDOWS.md
│  ├─ security/
│  │  └─ IDENTITY_BOUNDARY.md
│  ├─ step-3/
│  │  ├─ evidence/
│  │  │  └─ docker-postgis-2026-10-03/
│  │  │     ├─ db-checks.jsonl
│  │  │     ├─ db-reference.json
│  │  │     ├─ db-tests.notices
│  │  │     ├─ db-tests.status
│  │  │     ├─ db-tests.stdout
│  │  │     ├─ loader-broken.log
│  │  │     ├─ loader-example.log
│  │  │     ├─ MANIFEST.md
│  │  │     ├─ migration-order.txt
│  │  │     ├─ migration-status.txt
│  │  │     ├─ migrations.log
│  │  │     ├─ schema.sql
│  │  │     ├─ SHA256SUMS
│  │  │     └─ spatial-tests.status
│  │  └─ STATUS.md
│  ├─ step-4/
│  │  ├─ evidence/
│  │  │  ├─ docker-postgis-4c-r2-2026-10-03/
│  │  │  │  └─ MANIFEST.md
│  │  │  └─ docker-postgis-4d-2026-10-03/
│  │  │     └─ MANIFEST.md
│  │  ├─ results/
│  │  │  └─ e2e/
│  │  │     ├─ e2e-checks.jsonl
│  │  │     ├─ e2e-checks.txt
│  │  │     ├─ selftest.jsonl
│  │  │     └─ status.json
│  │  ├─ 4A_SCHEMA_PROPOSE.md
│  │  ├─ 4C_ENGINE.md
│  │  ├─ 4D_AUTOMATION.md
│  │  ├─ CLOTURE_ETAPE4.md
│  │  └─ STATUS.md
│  └─ step-5/
│     ├─ evidence/
│     │  └─ docker-postgis-5a-2026-10-04/
│     │     ├─ e2e/
│     │     │  ├─ e2e-checks.txt
│     │     │  └─ status.json
│     │     ├─ phase-a-results/
│     │     │  ├─ db-checks.jsonl
│     │     │  ├─ migration-status.txt
│     │     │  └─ spatial-tests.status
│     │     └─ MANIFEST.md
│     ├─ results/
│     │  └─ 5b/
│     │     ├─ checks-5b.jsonl
│     │     ├─ checks-5b.txt
│     │     ├─ counts.txt
│     │     ├─ fetch-report.jsonl
│     │     ├─ lint.txt
│     │     ├─ prepare-status.json
│     │     ├─ resolved.json
│     │     ├─ selftest-5b.jsonl
│     │     ├─ sources.lock.after-fetch.json
│     │     └─ status.json
│     ├─ 5A_PLAN_SQL.md
│     ├─ 5A_SCHEMA_PROPOSE.md
│     ├─ 5B_DOCUMENTS_REELS.md
│     ├─ 5B_RAPPORT_CONTROLES.md
│     ├─ 5B_SOURCES.md
│     ├─ ARCHITECTURE_CORPUS_REGLES.md
│     ├─ SRGS_FRANCE_ROADMAP.md
│     └─ STATUS.md
├─ packages/
│  ├─ canonical/
│  │  ├─ src/
│  │  │  ├─ canonical.ts
│  │  │  ├─ index.ts
│  │  │  └─ sha256.ts
│  │  ├─ test/
│  │  │  └─ canonical.test.ts
│  │  └─ package.json
│  ├─ core-types/
│  │  ├─ src/
│  │  │  ├─ index.ts
│  │  │  ├─ lifecycle.ts
│  │  │  ├─ measure.ts
│  │  │  ├─ numeric.ts
│  │  │  └─ outcome.ts
│  │  ├─ test/
│  │  │  └─ numeric.test.ts
│  │  └─ package.json
│  ├─ db/
│  │  ├─ migrations/
│  │  │  ├─ 0001_extensions_schemas.sql
│  │  │  ├─ 0001s_postgis.sql
│  │  │  ├─ 0002_tenancy.sql
│  │  │  ├─ 0003_audit_governance.sql
│  │  │  ├─ 0004_reference_core.sql
│  │  │  ├─ 0004b_reference_seed.sql
│  │  │  ├─ 0004s_reference_spatial.sql
│  │  │  ├─ 0005_attachments.sql
│  │  │  ├─ 0005b_identity_boundary.sql
│  │  │  ├─ 0005c_species_nomenclature.sql
│  │  │  ├─ 0005s_spatial_provenance.sql
│  │  │  ├─ 0006_land.sql
│  │  │  ├─ 0006s_land_spatial.sql
│  │  │  ├─ 0007_land_provenance.sql
│  │  │  ├─ 0007s_geometry_status.sql
│  │  │  ├─ 0008_user_confirmation.sql
│  │  │  ├─ 0008s_postgis_access.sql
│  │  │  ├─ 0010_inventory_reference.sql
│  │  │  ├─ 0011_inventory_field.sql
│  │  │  ├─ 0011s_inventory_spatial.sql
│  │  │  ├─ 0012_inventory_results.sql
│  │  │  ├─ 0013_computation_coverage.sql
│  │  │  ├─ 0014_ref_territory.sql
│  │  │  ├─ 0015_corpus_sources.sql
│  │  │  ├─ 0016_corpus_rules.sql
│  │  │  ├─ 0017_corpus_manager.sql
│  │  │  └─ 0018_corpus_document_links.sql
│  │  ├─ reference/
│  │  │  ├─ templates/
│  │  │  │  ├─ example/
│  │  │  │  │  ├─ cadastral_parcels.csv
│  │  │  │  │  ├─ forest_parcels.csv
│  │  │  │  │  ├─ management_units.csv
│  │  │  │  │  ├─ mu_cadastral_links.csv
│  │  │  │  │  └─ property.csv
│  │  │  │  ├─ example-broken/
│  │  │  │  │  ├─ cadastral_parcels.csv
│  │  │  │  │  ├─ forest_parcels.csv
│  │  │  │  │  ├─ management_units.csv
│  │  │  │  │  ├─ mu_cadastral_links.csv
│  │  │  │  │  └─ property.csv
│  │  │  │  ├─ cadastral_parcels.csv
│  │  │  │  ├─ forest_parcels.csv
│  │  │  │  ├─ management_units.csv
│  │  │  │  ├─ mu_cadastral_links.csv
│  │  │  │  └─ property.csv
│  │  │  └─ species.json
│  │  ├─ scripts/
│  │  │  ├─ bootstrap.sql
│  │  │  ├─ load-inventory.sh
│  │  │  ├─ load-inventory.sql
│  │  │  ├─ load-property-csv.sh
│  │  │  ├─ load-property-csv.sql
│  │  │  ├─ load-reconstruction.sh
│  │  │  ├─ load-reconstruction.sql
│  │  │  ├─ migrate.sh
│  │  │  ├─ setup-dev-db.sh
│  │  │  └─ test-db.sh
│  │  ├─ src/
│  │  │  ├─ index.ts
│  │  │  └─ ports.ts
│  │  ├─ test/
│  │  │  ├─ harness.sql
│  │  │  ├─ identity_species.test.sql
│  │  │  ├─ loader.check.sql
│  │  │  ├─ rls_audit.test.sql
│  │  │  ├─ spatial_search_path.test.sql
│  │  │  ├─ spatial_step3.test.sql
│  │  │  ├─ spatial_step4.test.sql
│  │  │  ├─ spatial.test.sql
│  │  │  ├─ step3_land.test.sql
│  │  │  ├─ step3_provenance.test.sql
│  │  │  ├─ step3_user_confirmation.test.sql
│  │  │  ├─ step4_inventory.test.sql
│  │  │  ├─ step4c_coverage.test.sql
│  │  │  ├─ step5a_corpus.test.sql
│  │  │  └─ step5b_document_links.test.sql
│  │  └─ package.json
│  ├─ dendro/
│  │  ├─ src/
│  │  │  ├─ compute.ts
│  │  │  ├─ expansion.ts
│  │  │  ├─ geometry.ts
│  │  │  ├─ hdom.ts
│  │  │  ├─ index.ts
│  │  │  ├─ indicators.ts
│  │  │  ├─ types.ts
│  │  │  ├─ validate-input.ts
│  │  │  └─ volume.ts
│  │  ├─ test/
│  │  │  ├─ determinism.test.ts
│  │  │  ├─ estimator.test.ts
│  │  │  ├─ hdom.test.ts
│  │  │  ├─ helpers.ts
│  │  │  ├─ indicators.test.ts
│  │  │  ├─ methods.test.ts
│  │  │  ├─ validation.test.ts
│  │  │  └─ volume.test.ts
│  │  └─ package.json
│  ├─ expression/
│  │  ├─ src/
│  │  │  ├─ expression.ts
│  │  │  └─ index.ts
│  │  ├─ test/
│  │  │  └─ expression.test.ts
│  │  └─ package.json
│  ├─ geo-import/
│  │  ├─ src/
│  │  │  ├─ geojson.ts
│  │  │  └─ index.ts
│  │  ├─ test/
│  │  │  └─ geojson.test.ts
│  │  └─ package.json
│  ├─ inventory-engine/
│  │  ├─ src/
│  │  │  ├─ engine.ts
│  │  │  ├─ index.ts
│  │  │  ├─ input.ts
│  │  │  └─ types.ts
│  │  ├─ test/
│  │  │  ├─ engine.test.ts
│  │  │  └─ helpers.ts
│  │  └─ package.json
│  ├─ inventory-protocol/
│  │  ├─ src/
│  │  │  ├─ estimator.ts
│  │  │  ├─ index.ts
│  │  │  ├─ types.ts
│  │  │  └─ validate.ts
│  │  ├─ test/
│  │  │  ├─ estimator-kinds.test.ts
│  │  │  └─ protocol.test.ts
│  │  └─ package.json
│  ├─ rule-corpus/
│  │  ├─ src/
│  │  │  ├─ condition.ts
│  │  │  ├─ content.ts
│  │  │  ├─ evaluation.ts
│  │  │  └─ index.ts
│  │  ├─ test/
│  │  │  ├─ fixtures.ts
│  │  │  └─ rule-corpus.test.ts
│  │  └─ package.json
│  ├─ testing/
│  │  ├─ src/
│  │  │  ├─ fixtures/
│  │  │  │  ├─ protocols.ts
│  │  │  │  ├─ species.ts
│  │  │  │  └─ tariffs.ts
│  │  │  ├─ check.ts
│  │  │  ├─ index.ts
│  │  │  └─ test-api.ts
│  │  └─ package.json
│  ├─ units/
│  │  ├─ src/
│  │  │  ├─ catalog.ts
│  │  │  ├─ convert.ts
│  │  │  ├─ index.ts
│  │  │  └─ metrics.ts
│  │  ├─ test/
│  │  │  └─ units.test.ts
│  │  └─ package.json
│  └─ volume-tariff/
│     ├─ src/
│     │  ├─ index.ts
│     │  ├─ tariff.ts
│     │  └─ types.ts
│     ├─ test/
│     │  └─ tariff.test.ts
│     └─ package.json
├─ scripts/
├─ sources/
│  └─ corpus/
│     ├─ lots/
│     │  ├─ fr-bfc-srgs-2023.json
│     │  ├─ fr-cog-2026.json
│     │  └─ fr-ign-ser-2011.json
│     └─ sources.lock.json
├─ tooling/
│  ├─ corpus/
│  │  ├─ __pycache__/
│  │  │  ├─ check_5b.cpython-313.pyc
│  │  │  └─ corpus_lot.cpython-313.pyc
│  │  ├─ selftest/
│  │  │  ├─ __pycache__/
│  │  │  │  └─ make_fixture.cpython-313.pyc
│  │  │  ├─ make_fixture.py
│  │  │  └─ selftest-5b.sh
│  │  ├─ check_5b.py
│  │  ├─ checksum-db.sql
│  │  ├─ corpus_lot.py
│  │  ├─ counts.sql
│  │  ├─ pilot-combes.json
│  │  └─ run-5b.sh
│  ├─ e2e/
│  │  ├─ __pycache__/
│  │  │  └─ check_e2e.cpython-311.pyc
│  │  ├─ check_e2e.py
│  │  ├─ combes-chain.sh
│  │  ├─ combes-e2e.sh
│  │  ├─ combes-golden.json
│  │  ├─ combes-sources.sha256
│  │  ├─ rls-audit-e2e.sql
│  │  └─ selftest-e2e.sh
│  ├─ inventory/
│  │  ├─ __pycache__/
│  │  │  ├─ build_combes_import_plan.cpython-311.pyc
│  │  │  ├─ check_combes_4c.cpython-311.pyc
│  │  │  ├─ check_combes_concordance.cpython-311.pyc
│  │  │  ├─ comparison_4c.cpython-311.pyc
│  │  │  ├─ extract_combes_inventory.cpython-311.pyc
│  │  │  ├─ import_report.cpython-311.pyc
│  │  │  ├─ infer_plot_total_rule.cpython-311.pyc
│  │  │  └─ report_4c.cpython-311.pyc
│  │  ├─ build_combes_import_plan.py
│  │  ├─ check_combes_4c.py
│  │  ├─ check_combes_concordance.py
│  │  ├─ checksum-4b.sql
│  │  ├─ combes-referentials.sql
│  │  ├─ comparison_4c.py
│  │  ├─ estimators-4c.sql
│  │  ├─ export-4c.sql
│  │  ├─ export-calc-raw.sql
│  │  ├─ export-inventory.sql
│  │  ├─ extract_combes_inventory.py
│  │  ├─ import_report.py
│  │  ├─ infer_plot_total_rule.py
│  │  ├─ rebuild-combes-dev.sh
│  │  ├─ report_4c.py
│  │  ├─ run-combes-4c.sh
│  │  └─ run-inventory-calculation.ts
│  ├─ reconstruction/
│  │  ├─ combes-extract.ts
│  │  ├─ export-reconstruction.sql
│  │  └─ reconstruction-report.ts
│  ├─ build-report.ts
│  ├─ check-migration-order.ts
│  ├─ check-purity.ts
│  ├─ gen-reference-seed.ts
│  ├─ parse-db-checks.ts
│  ├─ phase-a-env.sh
│  ├─ phase-a-run-all.sh
│  ├─ run-unit-tests.ts
│  └─ verify-spatial.ts
├─ .gitattributes
├─ .gitignore
├─ docker-compose.yml
├─ package.json
├─ pnpm-lock.yaml
├─ pnpm-workspace.yaml
├─ README.md
├─ tsconfig.base.json
└─ tsconfig.json
```

## 2. Fichiers créés (277)

| Fichier | Lignes |
| --- | --- |
| .github/workflows/ci.yml | 65 |
| apps/README.md | 15 |
| docker/runner/Dockerfile | 23 |
| docker/runner/run-5b.sh | 26 |
| docker/runner/run-combes-e2e.sh | 25 |
| docker/runner/run-db-tests.sh | 17 |
| docs/phase-a/DECISIONS.md | 138 |
| docs/phase-a/REPORT.md | 1768 |
| docs/postgis-docker/WINDOWS.md | 63 |
| docs/security/IDENTITY_BOUNDARY.md | 45 |
| docs/step-3/evidence/docker-postgis-2026-10-03/db-checks.jsonl | 190 |
| docs/step-3/evidence/docker-postgis-2026-10-03/db-reference.json | 2 |
| docs/step-3/evidence/docker-postgis-2026-10-03/db-tests.notices | 193 |
| docs/step-3/evidence/docker-postgis-2026-10-03/db-tests.status | 2 |
| docs/step-3/evidence/docker-postgis-2026-10-03/db-tests.stdout | 1221 |
| docs/step-3/evidence/docker-postgis-2026-10-03/loader-broken.log | 28 |
| docs/step-3/evidence/docker-postgis-2026-10-03/loader-example.log | 34 |
| docs/step-3/evidence/docker-postgis-2026-10-03/MANIFEST.md | 21 |
| docs/step-3/evidence/docker-postgis-2026-10-03/migration-order.txt | 2 |
| docs/step-3/evidence/docker-postgis-2026-10-03/migration-status.txt | 18 |
| docs/step-3/evidence/docker-postgis-2026-10-03/migrations.log | 40 |
| docs/step-3/evidence/docker-postgis-2026-10-03/schema.sql | 3680 |
| docs/step-3/evidence/docker-postgis-2026-10-03/SHA256SUMS | 13 |
| docs/step-3/evidence/docker-postgis-2026-10-03/spatial-tests.status | 2 |
| docs/step-3/STATUS.md | 56 |
| docs/step-4/evidence/docker-postgis-4c-r2-2026-10-03/MANIFEST.md | 19 |
| docs/step-4/evidence/docker-postgis-4d-2026-10-03/MANIFEST.md | 27 |
| docs/step-4/results/e2e/e2e-checks.jsonl | 28 |
| docs/step-4/results/e2e/e2e-checks.txt | 30 |
| docs/step-4/results/e2e/selftest.jsonl | 5 |
| docs/step-4/results/e2e/status.json | 2 |
| docs/step-4/4A_SCHEMA_PROPOSE.md | 429 |
| docs/step-4/4C_ENGINE.md | 85 |
| docs/step-4/4D_AUTOMATION.md | 84 |
| docs/step-4/CLOTURE_ETAPE4.md | 53 |
| docs/step-4/STATUS.md | 52 |
| docs/step-5/evidence/docker-postgis-5a-2026-10-04/e2e/e2e-checks.txt | 30 |
| docs/step-5/evidence/docker-postgis-5a-2026-10-04/e2e/status.json | 2 |
| docs/step-5/evidence/docker-postgis-5a-2026-10-04/phase-a-results/db-checks.jsonl | 434 |
| docs/step-5/evidence/docker-postgis-5a-2026-10-04/phase-a-results/migration-status.txt | 27 |
| docs/step-5/evidence/docker-postgis-5a-2026-10-04/phase-a-results/spatial-tests.status | 2 |
| docs/step-5/evidence/docker-postgis-5a-2026-10-04/MANIFEST.md | 21 |
| docs/step-5/results/5b/checks-5b.jsonl | 313 |
| docs/step-5/results/5b/checks-5b.txt | 315 |
| docs/step-5/results/5b/counts.txt | 9 |
| docs/step-5/results/5b/fetch-report.jsonl | 20 |
| docs/step-5/results/5b/lint.txt | 2 |
| docs/step-5/results/5b/prepare-status.json | 3 |
| docs/step-5/results/5b/resolved.json | 978 |
| docs/step-5/results/5b/selftest-5b.jsonl | 14 |
| docs/step-5/results/5b/sources.lock.after-fetch.json | 382 |
| docs/step-5/results/5b/status.json | 2 |
| docs/step-5/5A_PLAN_SQL.md | 225 |
| docs/step-5/5A_SCHEMA_PROPOSE.md | 369 |
| docs/step-5/5B_DOCUMENTS_REELS.md | 175 |
| docs/step-5/5B_RAPPORT_CONTROLES.md | 146 |
| docs/step-5/5B_SOURCES.md | 110 |
| docs/step-5/ARCHITECTURE_CORPUS_REGLES.md | 164 |
| docs/step-5/SRGS_FRANCE_ROADMAP.md | 89 |
| docs/step-5/STATUS.md | 49 |
| packages/canonical/src/canonical.ts | 57 |
| packages/canonical/src/index.ts | 3 |
| packages/canonical/src/sha256.ts | 81 |
| packages/canonical/test/canonical.test.ts | 46 |
| packages/canonical/package.json | 17 |
| packages/core-types/src/index.ts | 5 |
| packages/core-types/src/lifecycle.ts | 11 |
| packages/core-types/src/measure.ts | 44 |
| packages/core-types/src/numeric.ts | 24 |
| packages/core-types/src/outcome.ts | 59 |
| packages/core-types/test/numeric.test.ts | 16 |
| packages/core-types/package.json | 16 |
| packages/db/migrations/0001_extensions_schemas.sql | 18 |
| packages/db/migrations/0001s_postgis.sql | 44 |
| packages/db/migrations/0002_tenancy.sql | 141 |
| packages/db/migrations/0003_audit_governance.sql | 181 |
| packages/db/migrations/0004_reference_core.sql | 60 |
| packages/db/migrations/0004b_reference_seed.sql | 76 |
| packages/db/migrations/0004s_reference_spatial.sql | 18 |
| packages/db/migrations/0005_attachments.sql | 104 |
| packages/db/migrations/0005b_identity_boundary.sql | 52 |
| packages/db/migrations/0005c_species_nomenclature.sql | 93 |
| packages/db/migrations/0005s_spatial_provenance.sql | 38 |
| packages/db/migrations/0006_land.sql | 247 |
| packages/db/migrations/0006s_land_spatial.sql | 187 |
| packages/db/migrations/0007_land_provenance.sql | 123 |
| packages/db/migrations/0007s_geometry_status.sql | 24 |
| packages/db/migrations/0008_user_confirmation.sql | 84 |
| packages/db/migrations/0008s_postgis_access.sql | 59 |
| packages/db/migrations/0010_inventory_reference.sql | 480 |
| packages/db/migrations/0011_inventory_field.sql | 617 |
| packages/db/migrations/0011s_inventory_spatial.sql | 19 |
| packages/db/migrations/0012_inventory_results.sql | 168 |
| packages/db/migrations/0013_computation_coverage.sql | 66 |
| packages/db/migrations/0014_ref_territory.sql | 94 |
| packages/db/migrations/0015_corpus_sources.sql | 650 |
| packages/db/migrations/0016_corpus_rules.sql | 473 |
| packages/db/migrations/0017_corpus_manager.sql | 333 |
| packages/db/migrations/0018_corpus_document_links.sql | 149 |
| packages/db/reference/templates/example/cadastral_parcels.csv | 4 |
| packages/db/reference/templates/example/forest_parcels.csv | 3 |
| packages/db/reference/templates/example/management_units.csv | 4 |
| packages/db/reference/templates/example/mu_cadastral_links.csv | 4 |
| packages/db/reference/templates/example/property.csv | 3 |
| packages/db/reference/templates/example-broken/cadastral_parcels.csv | 4 |
| packages/db/reference/templates/example-broken/forest_parcels.csv | 3 |
| packages/db/reference/templates/example-broken/management_units.csv | 4 |
| packages/db/reference/templates/example-broken/mu_cadastral_links.csv | 4 |
| packages/db/reference/templates/example-broken/property.csv | 3 |
| packages/db/reference/templates/cadastral_parcels.csv | 2 |
| packages/db/reference/templates/forest_parcels.csv | 2 |
| packages/db/reference/templates/management_units.csv | 2 |
| packages/db/reference/templates/mu_cadastral_links.csv | 2 |
| packages/db/reference/templates/property.csv | 2 |
| packages/db/reference/species.json | 37 |
| packages/db/scripts/bootstrap.sql | 18 |
| packages/db/scripts/load-inventory.sh | 14 |
| packages/db/scripts/load-inventory.sql | 212 |
| packages/db/scripts/load-property-csv.sh | 9 |
| packages/db/scripts/load-property-csv.sql | 95 |
| packages/db/scripts/load-reconstruction.sh | 12 |
| packages/db/scripts/load-reconstruction.sql | 150 |
| packages/db/scripts/migrate.sh | 50 |
| packages/db/scripts/setup-dev-db.sh | 34 |
| packages/db/scripts/test-db.sh | 80 |
| packages/db/src/index.ts | 2 |
| packages/db/src/ports.ts | 59 |
| packages/db/test/harness.sql | 44 |
| packages/db/test/identity_species.test.sql | 64 |
| packages/db/test/loader.check.sql | 16 |
| packages/db/test/rls_audit.test.sql | 180 |
| packages/db/test/spatial_search_path.test.sql | 45 |
| packages/db/test/spatial_step3.test.sql | 80 |
| packages/db/test/spatial_step4.test.sql | 24 |
| packages/db/test/spatial.test.sql | 25 |
| packages/db/test/step3_land.test.sql | 114 |
| packages/db/test/step3_provenance.test.sql | 37 |
| packages/db/test/step3_user_confirmation.test.sql | 40 |
| packages/db/test/step4_inventory.test.sql | 365 |
| packages/db/test/step4c_coverage.test.sql | 29 |
| packages/db/test/step5a_corpus.test.sql | 461 |
| packages/db/test/step5b_document_links.test.sql | 104 |
| packages/db/package.json | 9 |
| packages/dendro/src/compute.ts | 148 |
| packages/dendro/src/expansion.ts | 154 |
| packages/dendro/src/geometry.ts | 32 |
| packages/dendro/src/hdom.ts | 101 |
| packages/dendro/src/index.ts | 9 |
| packages/dendro/src/indicators.ts | 135 |
| packages/dendro/src/types.ts | 138 |
| packages/dendro/src/validate-input.ts | 116 |
| packages/dendro/src/volume.ts | 56 |
| packages/dendro/test/determinism.test.ts | 54 |
| packages/dendro/test/estimator.test.ts | 38 |
| packages/dendro/test/hdom.test.ts | 64 |
| packages/dendro/test/helpers.ts | 47 |
| packages/dendro/test/indicators.test.ts | 90 |
| packages/dendro/test/methods.test.ts | 130 |
| packages/dendro/test/validation.test.ts | 37 |
| packages/dendro/test/volume.test.ts | 48 |
| packages/dendro/package.json | 23 |
| packages/expression/src/expression.ts | 162 |
| packages/expression/src/index.ts | 2 |
| packages/expression/test/expression.test.ts | 26 |
| packages/expression/package.json | 16 |
| packages/geo-import/src/geojson.ts | 289 |
| packages/geo-import/src/index.ts | 2 |
| packages/geo-import/test/geojson.test.ts | 62 |
| packages/geo-import/package.json | 14 |
| packages/inventory-engine/src/engine.ts | 422 |
| packages/inventory-engine/src/index.ts | 5 |
| packages/inventory-engine/src/input.ts | 184 |
| packages/inventory-engine/src/types.ts | 151 |
| packages/inventory-engine/test/engine.test.ts | 210 |
| packages/inventory-engine/test/helpers.ts | 89 |
| packages/inventory-engine/package.json | 21 |
| packages/inventory-protocol/src/estimator.ts | 112 |
| packages/inventory-protocol/src/index.ts | 4 |
| packages/inventory-protocol/src/types.ts | 204 |
| packages/inventory-protocol/src/validate.ts | 185 |
| packages/inventory-protocol/test/estimator-kinds.test.ts | 33 |
| packages/inventory-protocol/test/protocol.test.ts | 45 |
| packages/inventory-protocol/package.json | 21 |
| packages/rule-corpus/src/condition.ts | 127 |
| packages/rule-corpus/src/content.ts | 71 |
| packages/rule-corpus/src/evaluation.ts | 34 |
| packages/rule-corpus/src/index.ts | 4 |
| packages/rule-corpus/test/fixtures.ts | 38 |
| packages/rule-corpus/test/rule-corpus.test.ts | 87 |
| packages/rule-corpus/package.json | 22 |
| packages/testing/src/fixtures/protocols.ts | 100 |
| packages/testing/src/fixtures/species.ts | 3 |
| packages/testing/src/fixtures/tariffs.ts | 25 |
| packages/testing/src/check.ts | 69 |
| packages/testing/src/index.ts | 6 |
| packages/testing/src/test-api.ts | 9 |
| packages/testing/package.json | 15 |
| packages/units/src/catalog.ts | 88 |
| packages/units/src/convert.ts | 57 |
| packages/units/src/index.ts | 4 |
| packages/units/src/metrics.ts | 31 |
| packages/units/test/units.test.ts | 65 |
| packages/units/package.json | 19 |
| packages/volume-tariff/src/index.ts | 3 |
| packages/volume-tariff/src/tariff.ts | 125 |
| packages/volume-tariff/src/types.ts | 53 |
| packages/volume-tariff/test/tariff.test.ts | 31 |
| packages/volume-tariff/package.json | 21 |
| sources/corpus/lots/fr-bfc-srgs-2023.json | 736 |
| sources/corpus/lots/fr-cog-2026.json | 21 |
| sources/corpus/lots/fr-ign-ser-2011.json | 14 |
| sources/corpus/sources.lock.json | 382 |
| tooling/corpus/__pycache__/check_5b.cpython-313.pyc | 107 |
| tooling/corpus/__pycache__/corpus_lot.cpython-313.pyc | 199 |
| tooling/corpus/selftest/__pycache__/make_fixture.cpython-313.pyc | 81 |
| tooling/corpus/selftest/make_fixture.py | 122 |
| tooling/corpus/selftest/selftest-5b.sh | 50 |
| tooling/corpus/check_5b.py | 286 |
| tooling/corpus/checksum-db.sql | 18 |
| tooling/corpus/corpus_lot.py | 554 |
| tooling/corpus/counts.sql | 11 |
| tooling/corpus/pilot-combes.json | 20 |
| tooling/corpus/run-5b.sh | 85 |
| tooling/e2e/__pycache__/check_e2e.cpython-311.pyc | 85 |
| tooling/e2e/check_e2e.py | 158 |
| tooling/e2e/combes-chain.sh | 88 |
| tooling/e2e/combes-e2e.sh | 43 |
| tooling/e2e/combes-golden.json | 416 |
| tooling/e2e/combes-sources.sha256 | 25 |
| tooling/e2e/rls-audit-e2e.sql | 105 |
| tooling/e2e/selftest-e2e.sh | 50 |
| tooling/inventory/__pycache__/build_combes_import_plan.cpython-311.pyc | 89 |
| tooling/inventory/__pycache__/check_combes_4c.cpython-311.pyc | 139 |
| tooling/inventory/__pycache__/check_combes_concordance.cpython-311.pyc | 99 |
| tooling/inventory/__pycache__/comparison_4c.cpython-311.pyc | 94 |
| tooling/inventory/__pycache__/extract_combes_inventory.cpython-311.pyc | 80 |
| tooling/inventory/__pycache__/import_report.cpython-311.pyc | 114 |
| tooling/inventory/__pycache__/infer_plot_total_rule.cpython-311.pyc | 65 |
| tooling/inventory/__pycache__/report_4c.cpython-311.pyc | 230 |
| tooling/inventory/build_combes_import_plan.py | 264 |
| tooling/inventory/check_combes_4c.py | 206 |
| tooling/inventory/check_combes_concordance.py | 179 |
| tooling/inventory/checksum-4b.sql | 28 |
| tooling/inventory/combes-referentials.sql | 86 |
| tooling/inventory/comparison_4c.py | 139 |
| tooling/inventory/estimators-4c.sql | 20 |
| tooling/inventory/export-4c.sql | 15 |
| tooling/inventory/export-calc-raw.sql | 47 |
| tooling/inventory/export-inventory.sql | 19 |
| tooling/inventory/extract_combes_inventory.py | 425 |
| tooling/inventory/import_report.py | 135 |
| tooling/inventory/infer_plot_total_rule.py | 112 |
| tooling/inventory/rebuild-combes-dev.sh | 7 |
| tooling/inventory/report_4c.py | 240 |
| tooling/inventory/run-combes-4c.sh | 14 |
| tooling/inventory/run-inventory-calculation.ts | 129 |
| tooling/reconstruction/combes-extract.ts | 355 |
| tooling/reconstruction/export-reconstruction.sql | 49 |
| tooling/reconstruction/reconstruction-report.ts | 129 |
| tooling/build-report.ts | 258 |
| tooling/check-migration-order.ts | 50 |
| tooling/check-purity.ts | 70 |
| tooling/gen-reference-seed.ts | 38 |
| tooling/parse-db-checks.ts | 59 |
| tooling/phase-a-env.sh | 11 |
| tooling/phase-a-run-all.sh | 17 |
| tooling/run-unit-tests.ts | 41 |
| tooling/verify-spatial.ts | 34 |
| .gitattributes | 9 |
| .gitignore | 4 |
| docker-compose.yml | 40 |
| package.json | 26 |
| pnpm-lock.yaml | 161 |
| pnpm-workspace.yaml | 4 |
| README.md | 46 |
| tsconfig.base.json | 22 |
| tsconfig.json | 9 |

## 3. Paquets et API publique

**@foret/canonical** — 6 exports

- CanonicalValue _(type, canonical.ts)_
- canonicalJson() _(function, canonical.ts)_
- normalizeDecimal() _(function, canonical.ts)_
- decimalOrNull() _(function, canonical.ts)_
- utf8Bytes() _(function, sha256.ts)_
- sha256Hex() _(function, sha256.ts)_

**@foret/core-types** — 24 exports

- REFERENCE_STATUSES _(const, lifecycle.ts)_
- ReferenceStatus _(type, lifecycle.ts)_
- SourceRef _(interface, lifecycle.ts)_
- PROVENANCES _(const, measure.ts)_
- Provenance _(type, measure.ts)_
- UncertaintyKind _(type, measure.ts)_
- Uncertainty _(interface, measure.ts)_
- Measure _(interface, measure.ts)_
- isProvenance() _(function, measure.ts)_
- isFiniteNumber() _(function, measure.ts)_
- SpeciesStableCode _(type, measure.ts)_
- stableSum() _(function, numeric.ts)_
- compareStrings() _(function, numeric.ts)_
- IssueSeverity _(type, outcome.ts)_
- Issue _(interface, outcome.ts)_
- Computed _(interface, outcome.ts)_
- NotComputable _(interface, outcome.ts)_
- Invalid _(interface, outcome.ts)_
- Outcome _(type, outcome.ts)_
- computed() _(function, outcome.ts)_
- notComputable() _(function, outcome.ts)_
- invalid() _(function, outcome.ts)_
- issue() _(function, outcome.ts)_
- hasBlocking() _(function, outcome.ts)_

**@foret/db** — 7 exports

- VerifiedIdentity _(interface, ports.ts)_
- IdentityVerifier _(interface, ports.ts)_
- TenantRequest _(interface, ports.ts)_
- MemberRole _(type, ports.ts)_
- SqlExecutor _(interface, ports.ts)_
- TenantTransactionRunner _(interface, ports.ts)_
- AccessLogPort _(interface, ports.ts)_

**@foret/dendro** — 32 exports

- DENDRO_ENGINE_VERSION _(const, compute.ts)_
- computeInventoryUnit() _(function, compute.ts)_
- formulaTag() _(function, expansion.ts)_
- countFactor() _(function, expansion.ts)_
- expandPlot() _(function, expansion.ts)_
- expandFullCensus() _(function, expansion.ts)_
- basalAreaM2() _(function, geometry.ts)_
- circleAreaM2() _(function, geometry.ts)_
- projectedAreaM2() _(function, geometry.ts)_
- relascopeLimitingDistanceM() _(function, geometry.ts)_
- computeHdom() _(function, hdom.ts)_
- AggregationContext _(interface, indicators.ts)_
- CoreIndicators _(interface, indicators.ts)_
- computeCoreIndicators() _(function, indicators.ts)_
- computeComposition() _(function, indicators.ts)_
- computeDbhClasses() _(function, indicators.ts)_
- TreeRecord _(interface, types.ts)_
- PlotRecord _(interface, types.ts)_
- TypologyMetricCode _(type, types.ts)_
- TypologyTypeInput _(interface, types.ts)_
- InventoryUnitInput _(interface, types.ts)_
- WeightedTree _(interface, types.ts)_
- SpeciesShare _(interface, types.ts)_
- DbhClassRow _(interface, types.ts)_
- DbhClassTable _(interface, types.ts)_
- PlotSummary _(interface, types.ts)_
- InventoryMetrics _(interface, types.ts)_
- InventoryUnitComputed _(interface, types.ts)_
- InventoryUnitInvalid _(interface, types.ts)_
- InventoryUnitResult _(type, types.ts)_
- validateInventoryInput() _(function, validate-input.ts)_
- computeVolume() _(function, volume.ts)_

**@foret/expression** — 9 exports

- EXPR_FUNCTIONS _(const, expression.ts)_
- ExprFunction _(type, expression.ts)_
- Expr _(type, expression.ts)_
- ExprErrorCode _(type, expression.ts)_
- ExprResult _(type, expression.ts)_
- ExprIssue _(interface, expression.ts)_
- validateExpression() _(function, expression.ts)_
- collectVariables() _(function, expression.ts)_
- evaluateExpression() _(function, expression.ts)_

**@foret/geo-import** — 9 exports

- ImportTarget _(type, geojson.ts)_
- AttributeMapping _(interface, geojson.ts)_
- ImportConfig _(interface, geojson.ts)_
- DeclaredCrs _(interface, geojson.ts)_
- DraftFeature _(interface, geojson.ts)_
- ImportParseResult _(interface, geojson.ts)_
- LAMBERT93_PLAUSIBLE_EXTENT _(const, geojson.ts)_
- parseCrsMember() _(function, geojson.ts)_
- parseGeoJsonForImport() _(function, geojson.ts)_

**@foret/inventory-engine** — 32 exports

- PlotArea _(type, engine.ts)_
- effective() _(function, engine.ts)_
- plotArea() _(function, engine.ts)_
- estimate() _(function, engine.ts)_
- computeInventory() _(function, engine.ts)_
- ENGINE _(const, input.ts)_
- BuiltInput _(interface, input.ts)_
- buildCalculationInput() _(function, input.ts)_
- hashInput() _(function, input.ts)_
- CoveragePolicy _(type, types.ts)_
- RawDecision _(interface, types.ts)_
- RawProtocolVersion _(interface, types.ts)_
- RawScheme _(interface, types.ts)_
- RawConvention _(interface, types.ts)_
- RawEstimator _(interface, types.ts)_
- RawTally _(interface, types.ts)_
- RawPlot _(interface, types.ts)_
- RawPlotDecision _(interface, types.ts)_
- RawInterpretation _(interface, types.ts)_
- RawCampaignExport _(interface, types.ts)_
- CalculationRequest _(interface, types.ts)_
- CalcProtocol _(interface, types.ts)_
- CalcConventionClass _(interface, types.ts)_
- CalcConvention _(interface, types.ts)_
- CalcPlot _(interface, types.ts)_
- CalcInput _(interface, types.ts)_
- ProvenanceSnapshot _(interface, types.ts)_
- Quantity _(type, types.ts)_
- UnusedPlot _(interface, types.ts)_
- Coverage _(interface, types.ts)_
- Uncertainty _(interface, types.ts)_
- ResultRow _(interface, types.ts)_

**@foret/inventory-protocol** — 40 exports

- IMPLEMENTED_ESTIMATORS _(const, estimator.ts)_
- TALLY_ENGINE_ESTIMATORS _(const, estimator.ts)_
- EstimatorStructure _(type, estimator.ts)_
- validateEstimator() _(function, estimator.ts)_
- validateEstimatorStructure() _(function, estimator.ts)_
- estimatorTag() _(function, estimator.ts)_
- SAMPLING_METHODS _(const, types.ts)_
- SamplingMethod _(type, types.ts)_
- EXPANSION_FORMULAS _(const, types.ts)_
- ExpansionFormulaId _(type, types.ts)_
- ExpansionFormulaRef _(interface, types.ts)_
- ConcentricRing _(interface, types.ts)_
- PlotDesign _(type, types.ts)_
- PlacementRules _(interface, types.ts)_
- SlopeCorrectionMode _(type, types.ts)_
- BorderlineTreeMode _(type, types.ts)_
- BorderlineTreeRule _(interface, types.ts)_
- DbhClass _(interface, types.ts)_
- DbhClassScheme _(interface, types.ts)_
- HeightMeasurement _(interface, types.ts)_
- HdomRule _(type, types.ts)_
- HdomDefinition _(interface, types.ts)_
- Criterion _(interface, types.ts)_
- CustomVariableSource _(type, types.ts)_
- CustomVariable _(interface, types.ts)_
- CustomExpansion _(interface, types.ts)_
- ESTIMATOR_KINDS _(const, types.ts)_
- EstimatorKind _(type, types.ts)_
- EstimatorWeighting _(type, types.ts)_
- EmptyPlotTreatment _(type, types.ts)_
- QuantityEstimator _(type, types.ts)_
- StandardErrorMethod _(type, types.ts)_
- EstimatorDefinition _(interface, types.ts)_
- InventoryProtocol _(interface, types.ts)_
- InventoryProtocolVersion _(interface, types.ts)_
- FORMULA_FOR_METHOD _(const, validate.ts)_
- KNOWN_FORMULA_VERSIONS _(const, validate.ts)_
- validateDbhClassScheme() _(function, validate.ts)_
- validateProtocolVersion() _(function, validate.ts)_
- protocolUsability() _(function, validate.ts)_

**@foret/rule-corpus** — 23 exports

- LOGICAL_OPERATORS _(const, condition.ts)_
- PREDICATES _(const, condition.ts)_
- COMPARATORS _(const, condition.ts)_
- ValueType _(type, condition.ts)_
- VariableDecl _(interface, condition.ts)_
- ParameterDecl _(interface, condition.ts)_
- ConditionContext _(interface, condition.ts)_
- ConditionIssue _(interface, condition.ts)_
- numericNodes() _(function, condition.ts)_
- validateCondition() _(function, condition.ts)_
- DocumentKey _(interface, content.ts)_
- CitationKey _(interface, content.ts)_
- RuleParameterInput _(interface, content.ts)_
- RuleVersionInput _(interface, content.ts)_
- citationJson() _(function, content.ts)_
- ruleVersionContent() _(function, content.ts)_
- ruleVersionHash() _(function, content.ts)_
- InputValue _(type, evaluation.ts)_
- VariableBinding _(type, evaluation.ts)_
- EvaluationOutcome _(type, evaluation.ts)_
- bind() _(function, evaluation.ts)_
- notEvaluable() _(function, evaluation.ts)_
- parameterInUnit() _(function, evaluation.ts)_

**@foret/testing** — 18 exports

- Comparator _(type, check.ts)_
- CheckCase _(interface, check.ts)_
- check() _(function, check.ts)_
- SYNTHETIC_SOURCE _(const, fixtures/protocols.ts)_
- EST_CENSUS _(const, fixtures/protocols.ts)_
- EST_MEAN_PER_PLOT _(const, fixtures/protocols.ts)_
- EST_TYPOLOGY _(const, fixtures/protocols.ts)_
- syntheticProtocol() _(function, fixtures/protocols.ts)_
- P_FULL _(const, fixtures/protocols.ts)_
- P_FIXED_500 _(const, fixtures/protocols.ts)_
- P_FIXED_R10 _(const, fixtures/protocols.ts)_
- P_CONCENTRIC _(const, fixtures/protocols.ts)_
- P_RELASCOPE _(const, fixtures/protocols.ts)_
- P_RELASCOPE_DISTANCE _(const, fixtures/protocols.ts)_
- P_TYPO _(const, fixtures/protocols.ts)_
- P_CUSTOM _(const, fixtures/protocols.ts)_
- TEST_SPECIES _(const, fixtures/species.ts)_
- syntheticTariff() _(function, fixtures/tariffs.ts)_

**@foret/units** — 17 exports

- QUANTITY_KINDS _(const, catalog.ts)_
- QuantityKind _(type, catalog.ts)_
- UnitDef _(interface, catalog.ts)_
- UNITS _(const, catalog.ts)_
- getUnit() _(function, catalog.ts)_
- unitsOfKind() _(function, catalog.ts)_
- canonicalUnit() _(function, catalog.ts)_
- ConversionErrorCode _(type, convert.ts)_
- ConversionResult _(type, convert.ts)_
- convertValue() _(function, convert.ts)_
- convertMeasure() _(function, convert.ts)_
- kindOf() _(function, convert.ts)_
- isUnitOfKind() _(function, convert.ts)_
- slopePercentToRadians() _(function, convert.ts)_
- MetricDef _(interface, metrics.ts)_
- METRICS _(const, metrics.ts)_
- getMetric() _(function, metrics.ts)_

**@foret/volume-tariff** — 16 exports

- validateTariffStructure() _(function, tariff.ts)_
- TariffTestResult _(interface, tariff.ts)_
- runTariffTests() _(function, tariff.ts)_
- tariffActivationIssues() _(function, tariff.ts)_
- isTariffUsable() _(function, tariff.ts)_
- TariffSelection _(type, tariff.ts)_
- selectTariff() _(function, tariff.ts)_
- TreeVolumeResult _(type, tariff.ts)_
- evaluateTreeVolume() _(function, tariff.ts)_
- VolumeTariff _(interface, types.ts)_
- TariffInputSource _(type, types.ts)_
- TariffRequiredInput _(interface, types.ts)_
- ValidityBound _(interface, types.ts)_
- GeographicScope _(type, types.ts)_
- TariffTest _(interface, types.ts)_
- VolumeTariffVersion _(interface, types.ts)_


## 4. Migrations et statut réel

Environnement de développement (PostGIS absent) :

```text
0001_extensions_schemas APPLIED
0001s_postgis NOT_EXECUTED_MISSING_POSTGIS — Extension postgis absente du serveur
0002_tenancy APPLIED
0003_audit_governance APPLIED
0004_reference_core APPLIED
0004b_reference_seed APPLIED
0004s_reference_spatial NOT_EXECUTED_MISSING_POSTGIS — Extension postgis absente du serveur
0005_attachments APPLIED
0005b_identity_boundary APPLIED
0005c_species_nomenclature APPLIED
0005s_spatial_provenance NOT_EXECUTED_MISSING_POSTGIS — Extension postgis absente du serveur
0006_land APPLIED
0006s_land_spatial NOT_EXECUTED_MISSING_POSTGIS — Extension postgis absente du serveur
0007_land_provenance APPLIED
0007s_geometry_status NOT_EXECUTED_MISSING_POSTGIS — Extension postgis absente du serveur
0008_user_confirmation APPLIED
0008s_postgis_access NOT_EXECUTED_MISSING_POSTGIS — Extension postgis absente du serveur
0010_inventory_reference APPLIED
0011_inventory_field APPLIED
0011s_inventory_spatial NOT_EXECUTED_MISSING_POSTGIS — Extension postgis absente du serveur
0012_inventory_results APPLIED
0013_computation_coverage APPLIED
0014_ref_territory APPLIED
0015_corpus_sources APPLIED
0016_corpus_rules APPLIED
0017_corpus_manager APPLIED
0018_corpus_document_links APPLIED
```

Exécution réelle Docker PostGIS (`docs/step-3/evidence/docker-postgis-2026-10-03/migration-status.txt`) :

```text
0001_extensions_schemas APPLIED
0001s_postgis APPLIED
0002_tenancy APPLIED
0003_audit_governance APPLIED
0004b_reference_seed APPLIED
0004_reference_core APPLIED
0004s_reference_spatial APPLIED
0005_attachments APPLIED
0005b_identity_boundary APPLIED
0005c_species_nomenclature APPLIED
0005s_spatial_provenance APPLIED
0006_land APPLIED
0006s_land_spatial APPLIED
0007_land_provenance APPLIED
0007s_geometry_status APPLIED
0008s_postgis_access APPLIED
0008_user_confirmation APPLIED
```

## 5. Schéma réel de la base (export `pg_dump --schema-only`)

Fichier complet : `docs/phase-a/results/schema.sql`.

- Tables (96) : app.session_context, audit.audit_event, audit.audit_event_default, core.app_user, core.attachment, core.attachment_link, core.cadastral_parcel, core.forest_parcel_cadastral_link, core.data_provenance, core.declared_stand_description, core.declared_stand_value, core.forest_parcel, core.geo_import, core.management_unit, core.membership, core.mu_cadastral_link, core.organization, core.owner, core.owner_private, core.property, core.property_access, core.property_commitment, core.property_owner, core.reconstruction_finding, corpus.citation, corpus.conformity_conflict, corpus.document_link, corpus.document_territory, corpus.manager_decision, corpus.rule, corpus.rule_relation, corpus.rule_version, corpus.promotion, corpus.review_event, corpus.review_policy, corpus.reviewed_kind, corpus.reviewer_grant, corpus.rule_citation, corpus.rule_parameter, corpus.rule_species, corpus.rule_species_group, corpus.rule_stage, corpus.rule_station, corpus.rule_territory, corpus.source_document, corpus.species_group_citation, corpus.term, corpus.variable, gov.access_log, gov.data_export, gov.deletion_request, gov.retention_policy, inv.assignment_group, inv.assignment_target, inv.computation_result, inv.computation_run, inv.field_session, inv.historical_value, inv.plot_revision, inv.import_batch, inv.import_finding, inv.inventory_campaign, inv.plot, inv.plot_calculation_decision, inv.plot_column, inv.result_validation, inv.species_label, inv.species_label_interpretation, inv.stratum, inv.tally, inv.tree_measurement, meta.schema_migration, ref.commune, ref.dbh_class, ref.dbh_class_convention, ref.dbh_class_convention_value, ref.dbh_class_scheme, ref.estimator_definition, ref.hdom_definition, ref.inventory_protocol, ref.inventory_protocol_version, ref.metric, ref.protocol_version_decision, ref.species, ref.species_group, ref.species_group_member, ref.species_name, ref.species_nomenclature, ref.species_synonym, ref.territory, ref.territory_relation, ref.typology, ref.typology_type, ref.unit, ref.volume_tariff, ref.volume_tariff_version
- Fonctions (107) : app.can_access_property, app.can_manage, app.can_write, app.clear_context, app.current_member_role, app.current_org_id, app.current_user_id, app.decision_author, app.set_context, app.set_context_for_subject, audit.capture, audit.ensure_month_partition, audit.forbid_mutation, audit.secure_partition, core.check_attachment_link_org, core.confirm_commune_insee, corpus.acknowledge_conflict, corpus.activation_check_citation, corpus.activation_check_document, corpus.activation_check_rule_version, corpus.activation_check_species_group, corpus.activation_check_term, corpus.activation_check_variable, corpus.append_only, corpus.can_review_scope, corpus.candidate_documents, corpus.canonical_json, corpus.check_citation, corpus.check_condition, corpus.check_document_link, corpus.check_promotion_target, corpus.check_relation, corpus.check_rule_version, corpus.check_term, corpus.citation_key, corpus.close_conflicts_on_decision, corpus.close_conflicts_on_regulatory, corpus.close_rule_version, corpus.condition_comparable, corpus.condition_operand, corpus.content_citation, corpus.content_document, corpus.content_hash, corpus.content_rule_version, corpus.content_species_group, corpus.content_term, corpus.content_variable, corpus.copy_document_links_on_promotion, corpus.copy_document_verification_on_promotion, corpus.date_text, corpus.document_attachment, corpus.document_key, corpus.excerpt_limit, corpus.forbid_delete, corpus.grant_platform_capability, corpus.guard_child, corpus.guard_conflict, corpus.guard_manager_decision, corpus.guard_reviewed, corpus.has_capability, corpus.normalize_decimal, corpus.open_conflict, corpus.platform_counterpart, corpus.policy_for, corpus.promote, corpus.record_manager_decision, corpus.review, corpus.rule_territory_applies, corpus.stamp_grant, corpus.stamp_policy, corpus.stamp_rule, corpus.supersede_manager_decision, corpus.territory_key, gov.log_access, inv.after_assignment_confirmed, inv.allow_only_supersede, inv.before_assignment_group, inv.check_assignment_cardinality, inv.check_assignment_target, inv.check_batch_open, inv.check_historical_value, inv.check_plot_revision, inv.check_protocol_ref, inv.check_raw_line, inv.check_result, inv.check_result_policy, inv.check_run_refs, inv.forbid_mutation, inv.guard_import_batch, inv.guard_import_finding, inv.stamp_decision, ref.check_active, ref.check_convention_activation, ref.check_convention_scope, ref.check_convention_value, ref.check_metric_kind, ref.check_protocol_version, ref.check_same_scope, ref.check_tariff_version, ref.check_territory_relation, ref.content_hash, ref.forbid_stable_code_change, ref.guard_child, ref.guard_versioned, ref.species_names_at, ref.territory_touches, ref.territory_within
- Politiques RLS (341) : audit.audit_event.audit_owner, audit.audit_event_default.audit_owner, audit.audit_event.audit_read, audit.audit_event_default.audit_read, core.app_user.app_user_read, core.attachment.attachment_delete, core.attachment.attachment_insert, core.attachment.attachment_read, core.attachment.attachment_update, core.membership.membership_read, core.organization.organization_read, core.app_user.owner_all, core.attachment.owner_all, core.attachment_link.owner_all, core.cadastral_parcel.owner_all, core.data_provenance.owner_all, core.declared_stand_description.owner_all, core.declared_stand_value.owner_all, core.forest_parcel.owner_all, core.forest_parcel_cadastral_link.owner_all, core.geo_import.owner_all, core.management_unit.owner_all, core.membership.owner_all, core.mu_cadastral_link.owner_all, core.organization.owner_all, core.owner.owner_all, core.owner_private.owner_all, core.property.owner_all, core.property_access.owner_all, core.property_commitment.owner_all, core.property_owner.owner_all, core.reconstruction_finding.owner_all, core.owner_private.owner_private_manage, core.owner.owner_read, core.owner.owner_write, core.property_access.property_access_read, core.property_access.property_access_write, core.property.property_delete, core.property.property_insert, core.property.property_read, core.property.property_update, core.attachment_link.tenant_delete, core.cadastral_parcel.tenant_delete, core.data_provenance.tenant_delete, core.declared_stand_description.tenant_delete, core.declared_stand_value.tenant_delete, core.forest_parcel.tenant_delete, core.forest_parcel_cadastral_link.tenant_delete, core.geo_import.tenant_delete, core.management_unit.tenant_delete, core.mu_cadastral_link.tenant_delete, core.property_commitment.tenant_delete, core.property_owner.tenant_delete, core.reconstruction_finding.tenant_delete, core.cadastral_parcel.tenant_insert, core.data_provenance.tenant_insert, core.declared_stand_description.tenant_insert, core.declared_stand_value.tenant_insert, core.forest_parcel.tenant_insert, core.forest_parcel_cadastral_link.tenant_insert, core.management_unit.tenant_insert, core.mu_cadastral_link.tenant_insert, core.property_commitment.tenant_insert, core.property_owner.tenant_insert, core.reconstruction_finding.tenant_insert, core.attachment_link.tenant_read, core.cadastral_parcel.tenant_read, core.data_provenance.tenant_read, core.declared_stand_description.tenant_read, core.declared_stand_value.tenant_read, core.forest_parcel.tenant_read, core.forest_parcel_cadastral_link.tenant_read, core.geo_import.tenant_read, core.management_unit.tenant_read, core.mu_cadastral_link.tenant_read, core.property_commitment.tenant_read, core.property_owner.tenant_read, core.reconstruction_finding.tenant_read, core.attachment_link.tenant_update, core.cadastral_parcel.tenant_update, core.data_provenance.tenant_update, core.declared_stand_description.tenant_update, core.declared_stand_value.tenant_update, core.forest_parcel.tenant_update, core.forest_parcel_cadastral_link.tenant_update, core.geo_import.tenant_update, core.management_unit.tenant_update, core.mu_cadastral_link.tenant_update, core.property_commitment.tenant_update, core.property_owner.tenant_update, core.reconstruction_finding.tenant_update, core.attachment_link.tenant_write, core.geo_import.tenant_write, corpus.citation.delete_transcriber, corpus.rule_version.delete_transcriber, corpus.source_document.delete_transcriber, corpus.term.delete_transcriber, corpus.variable.delete_transcriber, corpus.reviewer_grant.grant_org, corpus.rule_relation.insert_org, corpus.citation.insert_transcriber, corpus.rule.insert_transcriber, corpus.rule_version.insert_transcriber, corpus.source_document.insert_transcriber, corpus.term.insert_transcriber, corpus.variable.insert_transcriber, corpus.citation.owner_all, corpus.conformity_conflict.owner_all, corpus.document_link.owner_all, corpus.document_territory.owner_all, corpus.manager_decision.owner_all, corpus.promotion.owner_all, corpus.review_event.owner_all, corpus.review_policy.owner_all, corpus.reviewer_grant.owner_all, corpus.rule.owner_all, corpus.rule_citation.owner_all, corpus.rule_parameter.owner_all, corpus.rule_relation.owner_all, corpus.rule_species.owner_all, corpus.rule_species_group.owner_all, corpus.rule_stage.owner_all, corpus.rule_station.owner_all, corpus.rule_territory.owner_all, corpus.rule_version.owner_all, corpus.source_document.owner_all, corpus.species_group_citation.owner_all, corpus.term.owner_all, corpus.variable.owner_all, corpus.citation.read_active, corpus.rule_version.read_active, corpus.source_document.read_active, corpus.term.read_active, corpus.variable.read_active, corpus.rule_relation.read_from, corpus.conformity_conflict.read_org, corpus.manager_decision.read_org, corpus.reviewer_grant.read_own, corpus.document_link.read_parent, corpus.document_territory.read_parent, corpus.rule_citation.read_parent, corpus.rule_parameter.read_parent, corpus.rule_species.read_parent, corpus.rule_species_group.read_parent, corpus.rule_stage.read_parent, corpus.rule_station.read_parent, corpus.rule_territory.read_parent, corpus.species_group_citation.read_parent, corpus.promotion.read_scope, corpus.review_event.read_scope, corpus.review_policy.read_scope, corpus.rule.read_scope, corpus.reviewer_grant.revoke_org, corpus.review_policy.set_org, corpus.citation.update_reviewer, corpus.rule_version.update_reviewer, corpus.source_document.update_reviewer, corpus.term.update_reviewer, corpus.variable.update_reviewer, corpus.document_link.write_parent, corpus.document_territory.write_parent, corpus.rule_citation.write_parent, corpus.rule_parameter.write_parent, corpus.rule_species.write_parent, corpus.rule_species_group.write_parent, corpus.rule_stage.write_parent, corpus.rule_station.write_parent, corpus.rule_territory.write_parent, corpus.species_group_citation.write_parent, gov.access_log.access_log_owner, gov.access_log.access_log_read, gov.data_export.owner_all, gov.deletion_request.owner_all, gov.retention_policy.owner_all, gov.data_export.tenant_insert, gov.deletion_request.tenant_insert, gov.retention_policy.tenant_insert, gov.data_export.tenant_read, gov.deletion_request.tenant_read, gov.retention_policy.tenant_read, gov.data_export.tenant_update, gov.deletion_request.tenant_update, gov.retention_policy.tenant_update, inv.species_label.org_insert, inv.species_label_interpretation.org_insert, inv.species_label.org_read, inv.species_label_interpretation.org_read, inv.species_label.org_update, inv.species_label_interpretation.org_update, inv.assignment_group.owner_all, inv.assignment_target.owner_all, inv.computation_result.owner_all, inv.computation_run.owner_all, inv.field_session.owner_all, inv.historical_value.owner_all, inv.import_batch.owner_all, inv.import_finding.owner_all, inv.inventory_campaign.owner_all, inv.plot.owner_all, inv.plot_calculation_decision.owner_all, inv.plot_column.owner_all, inv.plot_revision.owner_all, inv.result_validation.owner_all, inv.species_label.owner_all, inv.species_label_interpretation.owner_all, inv.stratum.owner_all, inv.tally.owner_all, inv.tree_measurement.owner_all, inv.assignment_group.tenant_delete, inv.assignment_target.tenant_delete, inv.computation_result.tenant_delete, inv.computation_run.tenant_delete, inv.field_session.tenant_delete, inv.historical_value.tenant_delete, inv.import_batch.tenant_delete, inv.import_finding.tenant_delete, inv.inventory_campaign.tenant_delete, inv.plot.tenant_delete, inv.plot_calculation_decision.tenant_delete, inv.plot_column.tenant_delete, inv.plot_revision.tenant_delete, inv.result_validation.tenant_delete, inv.stratum.tenant_delete, inv.tally.tenant_delete, inv.tree_measurement.tenant_delete, inv.assignment_group.tenant_insert, inv.assignment_target.tenant_insert, inv.computation_result.tenant_insert, inv.computation_run.tenant_insert, inv.field_session.tenant_insert, inv.historical_value.tenant_insert, inv.import_batch.tenant_insert, inv.import_finding.tenant_insert, inv.inventory_campaign.tenant_insert, inv.plot.tenant_insert, inv.plot_calculation_decision.tenant_insert, inv.plot_column.tenant_insert, inv.plot_revision.tenant_insert, inv.result_validation.tenant_insert, inv.stratum.tenant_insert, inv.tally.tenant_insert, inv.tree_measurement.tenant_insert, inv.assignment_group.tenant_read, inv.assignment_target.tenant_read, inv.computation_result.tenant_read, inv.computation_run.tenant_read, inv.field_session.tenant_read, inv.historical_value.tenant_read, inv.import_batch.tenant_read, inv.import_finding.tenant_read, inv.inventory_campaign.tenant_read, inv.plot.tenant_read, inv.plot_calculation_decision.tenant_read, inv.plot_column.tenant_read, inv.plot_revision.tenant_read, inv.result_validation.tenant_read, inv.stratum.tenant_read, inv.tally.tenant_read, inv.tree_measurement.tenant_read, inv.assignment_group.tenant_update, inv.assignment_target.tenant_update, inv.computation_result.tenant_update, inv.computation_run.tenant_update, inv.field_session.tenant_update, inv.historical_value.tenant_update, inv.import_batch.tenant_update, inv.import_finding.tenant_update, inv.inventory_campaign.tenant_update, inv.plot.tenant_update, inv.plot_calculation_decision.tenant_update, inv.plot_column.tenant_update, inv.plot_revision.tenant_update, inv.result_validation.tenant_update, inv.stratum.tenant_update, inv.tally.tenant_update, inv.tree_measurement.tenant_update, ref.dbh_class_convention.delete_org, ref.dbh_class_scheme.delete_org, ref.estimator_definition.delete_org, ref.hdom_definition.delete_org, ref.inventory_protocol.delete_org, ref.inventory_protocol_version.delete_org, ref.typology.delete_org, ref.volume_tariff.delete_org, ref.volume_tariff_version.delete_org, ref.species_group.delete_transcriber, ref.species_group.insert_transcriber, ref.dbh_class.owner_all, ref.dbh_class_convention.owner_all, ref.dbh_class_convention_value.owner_all, ref.dbh_class_scheme.owner_all, ref.estimator_definition.owner_all, ref.hdom_definition.owner_all, ref.inventory_protocol.owner_all, ref.inventory_protocol_version.owner_all, ref.protocol_version_decision.owner_all, ref.species_group.owner_all, ref.species_group_member.owner_all, ref.typology.owner_all, ref.typology_type.owner_all, ref.volume_tariff.owner_all, ref.volume_tariff_version.owner_all, ref.species_group.read_active, ref.species_group_member.read_parent, ref.dbh_class.read_scope, ref.dbh_class_convention.read_scope, ref.dbh_class_convention_value.read_scope, ref.dbh_class_scheme.read_scope, ref.estimator_definition.read_scope, ref.hdom_definition.read_scope, ref.inventory_protocol.read_scope, ref.inventory_protocol_version.read_scope, ref.protocol_version_decision.read_scope, ref.typology.read_scope, ref.typology_type.read_scope, ref.volume_tariff.read_scope, ref.volume_tariff_version.read_scope, ref.dbh_class_convention.update_org, ref.dbh_class_scheme.update_org, ref.estimator_definition.update_org, ref.hdom_definition.update_org, ref.inventory_protocol.update_org, ref.inventory_protocol_version.update_org, ref.typology.update_org, ref.volume_tariff.update_org, ref.volume_tariff_version.update_org, ref.species_group.update_reviewer, ref.dbh_class.write_org, ref.dbh_class_convention.write_org, ref.dbh_class_convention_value.write_org, ref.dbh_class_scheme.write_org, ref.estimator_definition.write_org, ref.hdom_definition.write_org, ref.inventory_protocol.write_org, ref.inventory_protocol_version.write_org, ref.protocol_version_decision.write_org, ref.typology.write_org, ref.typology_type.write_org, ref.volume_tariff.write_org, ref.volume_tariff_version.write_org, ref.species_group_member.write_parent

## 6. Tests unitaires — résultats réels (229 contrôles)

| Id | Contrôle | Entrées | Attendu | Obtenu | Verdict |
| --- | --- | --- | --- | --- | --- |
| CN01 | SHA-256 pur : « » et « abc » (FIPS 180-4) figés ; égal à node:crypto sur 5 vecteurs | ["","abc","abcdbcdecdefdefgefgh","é€😀","xxxxxxxxxxxxxxxxxxxx"] | ["e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855","ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",true] | ["e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855","ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",true] | PASS |
| CN02 | Clés triées, sans espace, échappements JSON, non-ASCII brut : chaîne figée | {"s":"a\"b\\c\n\t\u0001é/€😀","b":[true,null,0,-5],"a":{"z":"1","y":"0.5"}} | {"a":{"y":"0.5","z":"1"},"b":[true,null,0,-5],"s":"a\"b\\c\n\t\u0001é/€😀"} | {"a":{"y":"0.5","z":"1"},"b":[true,null,0,-5],"s":"a\"b\\c\n\t\u0001é/€😀"} | PASS |
| CN02b | Empreinte de la forme canonique figée (identique au calcul SQL corpus.content_hash, test QH05) | {"s":"a\"b\\c\n\t\u0001é/€😀","b":[true,null,0,-5],"a":{"z":"1","y":"0.5"}} | cadd850671e963b01579f9633bdc8e513de5df7e738a60270b5225d937fdb0e0 | cadd850671e963b01579f9633bdc8e513de5df7e738a60270b5225d937fdb0e0 | PASS |
| CN03 | Décimaux en chaîne normalisée (zéros de tête et de queue retirés, -0 → 0) | ["0.1000","017.840","-0.0","5","5.000","-12.50","0"] | ["0.1","17.84","0","5","5","-12.5","0"] | ["0.1","17.84","0","5","5","-12.5","0"] | PASS |
| CN04 | Flottants, NaN, Infinity, entiers hors plage et undefined refusés ; entiers sûrs acceptés | 0.1, NaN, Infinity, 2^53, undefined, 42 | [true,true,true,true,true,false] | [true,true,true,true,true,false] | PASS |
| CN05 | UTF-8 explicite : é (2 octets), € (3), 😀 (4) ; substitution isolée refusée | é€😀 | [[195,169,226,130,172,240,159,152,128],true] | [[195,169,226,130,172,240,159,152,128],true] | PASS |
| CN06 | Forme canonique d’une entrée de type 4C figée | {"spec":"inputs-v1","engine":{"name":"@foret/inventory-engine","version":"4c.2"},"plots":[{"ref":"P1","areaEnteredHa":"0.1","tallies":[["A","10",3]]}]} | {"engine":{"name":"@foret/inventory-engine","version":"4c.2"},"plots":[{"areaEnteredHa":"0.1","ref":"P1","tallies":[["A","10",3]]}],"spec":"inputs-v1"} | {"engine":{"name":"@foret/inventory-engine","version":"4c.2"},"plots":[{"areaEnteredHa":"0.1","ref":"P1","tallies":[["A","10",3]]}],"spec":"inputs-v1"} | PASS |
| C01 | Somme compensée exacte là où la somme naïve perd 1 | [10000000000000000,1,-10000000000000000] | {"stable":1,"naive":0} | {"stable":1,"naive":0} | PASS |
| C02 | Même somme au bit près pour 3 ordres | [[0.1,0.2,0.3,1e-9,12345.678,3.14159,2.71828,100000000],[100000000,2.71828,3.14159,12345.678,1e-9,0.3,0.2,0.1],[1e-9,100000000,0.1,3.14159,0.2,2.71828,0.3,12345.678]] | [100012352.13787,100012352.13787,100012352.13787] | [100012352.13787,100012352.13787,100012352.13787] | PASS |
| D61 | Même entrée, même résultat complet (égalité profonde) | {"placettes":6,"arbres":63,"protocole":"P_FIXED_500 + Hdom synthétique"} | true | true | PASS |
| D62 | Placettes et arbres en ordre inverse : résultat identique au bit près | {"placettes":6,"arbres":63,"protocole":"P_FIXED_500 + Hdom synthétique"} | true | true | PASS |
| D63 | Calcul sur entrées gelées : aucune mutation tentée | Object.freeze profond | null | null | PASS |
| X01 | Protocole sans estimateur : calcul refusé (aucun estimateur implicite) | {"estimator":null} | ["ESTIMATOR_MISSING"] | ["ESTIMATOR_MISSING"] | PASS |
| X02 | Estimateur area_weighted déclaré : refus ESTIMATOR_NOT_IMPLEMENTED | {"kind":"area_weighted"} | ["ESTIMATOR_NOT_IMPLEMENTED"] | ["ESTIMATOR_NOT_IMPLEMENTED"] | PASS |
| X03 | Estimateur stratified déclaré : refus ESTIMATOR_NOT_IMPLEMENTED | {"kind":"stratified"} | ["ESTIMATOR_NOT_IMPLEMENTED"] | ["ESTIMATOR_NOT_IMPLEMENTED"] | PASS |
| X04 | Estimateur custom déclaré : refus ESTIMATOR_NOT_IMPLEMENTED | {"kind":"custom"} | ["ESTIMATOR_NOT_IMPLEMENTED"] | ["ESTIMATOR_NOT_IMPLEMENTED"] | PASS |
| X05 | FPC déclarée : refus | {"finitePopulationCorrection":"applied"} | ["ESTIMATOR_OPTION_NOT_IMPLEMENTED"] | ["ESTIMATOR_OPTION_NOT_IMPLEMENTED"] | PASS |
| X06 | Stratification déclarée : refus | {"stratification":"strata"} | ["ESTIMATOR_OPTION_NOT_IMPLEMENTED"] | ["ESTIMATOR_OPTION_NOT_IMPLEMENTED"] | PASS |
| X07 | Estimateur « census » sur placettes : refus | {"method":"fixed_area_plot","kind":"census"} | ["ESTIMATOR_METHOD_MISMATCH"] | ["ESTIMATOR_METHOD_MISMATCH"] | PASS |
| X08 | mean_per_plot avec pondération par surface : refus | {"weighting":"plot_area"} | ["ESTIMATOR_OPTION_INCONSISTENT"] | ["ESTIMATOR_OPTION_INCONSISTENT"] | PASS |
| X09 | include_as_zero : N = (20 + 0) / 2 = 10 (résultat Phase A inchangé) | {"emptyPlots":"include_as_zero"} | 10 | 10 | PASS |
| X10 | exclude : N = 20 / 1 = 20 tiges/ha | {"emptyPlots":"exclude"} | 20 | 20 | PASS |
| X11 | standardError = none : aucune incertitude attribuée | {"standardError":"none"} | absente | absente | PASS |
| X12 | Le résultat porte l’estimateur appliqué | P_FULL | census:EST_SYNTH_CENSUS@1 | census:EST_SYNTH_CENSUS@1 | PASS |
| D45 | Protocole sans définition de Hdom | {"hdomDefinition":null} | NOT_COMPUTABLE:HDOM_DEFINITION_MISSING | NOT_COMPUTABLE:HDOM_DEFINITION_MISSING | PASS |
| D46 | 40 tiges/ha = 2 arbres de EF 20 : (30 + 28) / 2 = 29 m | {"placette":"500 m² (EF 20)","arbres":["t0001:quercus_petraea:40cm:30m","t0002:quercus_petraea:35cm:28m","t0003:quercus_petraea:30cm:25m"]} | 29 | 29 | PASS |
| D47 | 30 tiges/ha, pondéré : (20·30 + 10·28) / 30 = 29,333 m | {"placette":"500 m² (EF 20)","arbres":["t0001:quercus_petraea:40cm:30m","t0002:quercus_petraea:35cm:28m","t0003:quercus_petraea:30cm:25m"]} | 29.333333333333332 | 29.333333333333332 | PASS |
| D48 | 30 tiges/ha, arbres entiers : (30 + 28) / 2 = 29 m | {"placette":"500 m² (EF 20)","arbres":["t0001:quercus_petraea:40cm:30m","t0002:quercus_petraea:35cm:28m","t0003:quercus_petraea:30cm:25m"]} | 29 | 29 | PASS |
| D49 | Hauteur absente d’un arbre sélectionné : non calculable | ["t0004:quercus_petraea:40cm:30m","t0005:quercus_petraea:35cm"] | NOT_COMPUTABLE:HEIGHTS_MISSING | NOT_COMPUTABLE:HEIGHTS_MISSING | PASS |
| D50 | Placette sous nPerHa : la définition décide (« use_available » → 30 m ; « not_computable » → refus) | {"arbres":["t0006:quercus_petraea:40cm:30m"],"nPerHa":40} | {"use_available":30,"not_computable":"NOT_COMPUTABLE:HDOM_INSUFFICIENT_TREES"} | {"use_available":30,"not_computable":"NOT_COMPUTABLE:HDOM_INSUFFICIENT_TREES"} | PASS |
| D51 | Moyenne des hauteurs des arbres désignés : (31 + 29)/2 = 30 m | ["t0007:quercus_petraea:40cm:31m","t0008:quercus_petraea:38cm:29m","t0009:quercus_petraea:20cm:18m"] | 30 | 30 | PASS |
| D52 | La mesure porte la définition versionnée et sa source | {"definition":"HDOM_SYNTH@1"} | {"method":"HDOM:HDOM_SYNTH@1","sourceRef":"FIXTURE-SYNTHETIC"} | {"method":"HDOM:HDOM_SYNTH@1","sourceRef":"FIXTURE-SYNTHETIC"} | PASS |
| D21 | Chêne : 2/3 des tiges, (0,04+0,16)/0,29 de G ; hêtre : 1/3, 0,09/0,29 | {"surfaceHa":0.5,"arbres":["t0001:quercus_petraea:20cm","t0002:quercus_petraea:40cm","t0003:fagus_sylvatica:30cm"]} | [{"species":"fagus_sylvatica","shareN":0.3333333333333333,"shareG":0.3103448275862069},{"species":"quercus_petraea","shareN":0.6666666666666666,"shareG":0.6896551724137931}] | [{"species":"fagus_sylvatica","shareN":0.3333333333333333,"shareG":0.3103448275862069},{"species":"quercus_petraea","shareN":0.6666666666666666,"shareG":0.689655172413793}] | PASS |
| D22 | Somme des parts = 1 | {"surfaceHa":0.5,"arbres":["t0001:quercus_petraea:20cm","t0002:quercus_petraea:40cm","t0003:fagus_sylvatica:30cm"]} | {"n":1,"g":1} | {"n":1,"g":1} | PASS |
| D23 | Classes [0;20[, [20;40[, [40;∞[ : N = 0, 4, 2 tiges/ha | {"classes":[{"code":"c0_20","minCm":0,"maxCm":20},{"code":"c20_40","minCm":20,"maxCm":40},{"code":"c40p","minCm":40,"maxCm":null}],"arbres":["t0004:quercus_petraea:20cm","t0005:fagus_sylvatica:30cm","t0006:quercus_petraea:40cm"],"surfaceHa":0.5} | {"c0_20":0,"c20_40":4,"c40p":2,"unclassified":0} | {"c0_20":0,"c20_40":4,"c40p":2,"unclassified":0} | PASS |
| D24 | Aucun schéma dans le protocole : classes non calculables | {"dbhClasses":null} | NO_DBH_CLASS_SCHEME | NO_DBH_CLASS_SCHEME | PASS |
| D25 | Arbre de 20 cm hors du schéma [25;∞[ : avertissement + non classé = 1 tige/ha | {"classes":[{"code":"c25p","minCm":25,"maxCm":null}],"arbres":["20 cm","30 cm"]} | {"warning":"TREES_OUTSIDE_DBH_CLASSES","unclassified":1} | {"warning":"TREES_OUTSIDE_DBH_CLASSES","unclassified":1} | PASS |
| D26 | Placettes vides : N = 0, G = 0, Dm et Dg non calculables, composition vide, volume 0 | {"placettes":2,"arbres":0} | {"n":0,"g":0,"dm":"NOT_COMPUTABLE:NO_TREES","dg":"NOT_COMPUTABLE:NO_TREES","composition":[],"v":0} | {"n":0,"g":0,"dm":"NOT_COMPUTABLE:NO_TREES","dg":"NOT_COMPUTABLE:NO_TREES","composition":[],"v":0} | PASS |
| D27 | Un arbre de 35 cm sur 1 ha : N = 1, G = π·0,35²/4, Dm = Dg = 35 | ["t0010:quercus_petraea:35cm"] | {"n":1,"g":0.09621127501618741,"dm":35,"dg":35} | {"n":1,"g":0.09621127501618741,"dm":35,"dg":35} | PASS |
| D28 | Cohérence interne Dg / G / N | {"arbres":[12.5,47.3,33.1,21.9]} | 31.499047604649892 | 31.49904760464989 | PASS |
| D01a | Plein : EF = 1 / 0,5 ha = 2 tiges/ha par arbre | {"surfaceHa":0.5,"arbres":["t0001:quercus_petraea:20cm","t0002:quercus_petraea:40cm","t0003:fagus_sylvatica:30cm"]} | [2,2,2] | [2,2,2] | PASS |
| D01b | Plein : N = 3 / 0,5 = 6 tiges/ha | {"surfaceHa":0.5,"arbres":["t0001:quercus_petraea:20cm","t0002:quercus_petraea:40cm","t0003:fagus_sylvatica:30cm"]} | 6 | 6 | PASS |
| D01c | Plein : G = π/4 × (0,2² + 0,4² + 0,3²) / 0,5 = 0,29π/2 m²/ha | {"surfaceHa":0.5,"arbres":["t0001:quercus_petraea:20cm","t0002:quercus_petraea:40cm","t0003:fagus_sylvatica:30cm"]} | 0.45553093477052 | 0.45553093477052004 | PASS |
| D01d | Plein : Dm = (20+40+30)/3 = 30 cm | {"surfaceHa":0.5,"arbres":["t0001:quercus_petraea:20cm","t0002:quercus_petraea:40cm","t0003:fagus_sylvatica:30cm"]} | 30 | 30 | PASS |
| D01e | Plein : Dg = √((400+1600+900)/3) cm | {"surfaceHa":0.5,"arbres":["t0001:quercus_petraea:20cm","t0002:quercus_petraea:40cm","t0003:fagus_sylvatica:30cm"]} | 31.09126351029605 | 31.09126351029605 | PASS |
| D01f | Plein : aucune erreur d’échantillonnage attribuée | {"surfaceHa":0.5,"arbres":["t0001:quercus_petraea:20cm","t0002:quercus_petraea:40cm","t0003:fagus_sylvatica:30cm"]} | absente | absente | PASS |
| D02 | Placette 500 m² : EF = 10 000 / 500 = 20 tiges/ha | {"protocole":"P_FIXED_500","arbres":["t0012:quercus_petraea:25cm","t0013:fagus_sylvatica:35cm"]} | [20,20] | [20,20] | PASS |
| D03a | 2 placettes : N = (40 + 20) / 2 = 30 tiges/ha | {"protocole":"P_FIXED_500","placetteA":["t0004:quercus_petraea:20cm","t0005:fagus_sylvatica:30cm"],"placetteB":["t0006:quercus_petraea:40cm"]} | 30 | 30 | PASS |
| D03b | 2 placettes : G = (20·π/4·0,13 + 20·π/4·0,16) / 2 = 0,725π m²/ha | {"protocole":"P_FIXED_500","placetteA":["t0004:quercus_petraea:20cm","t0005:fagus_sylvatica:30cm"],"placetteB":["t0006:quercus_petraea:40cm"]} | 2.2776546738526 | 2.2776546738526 | PASS |
| D03c | 2 placettes : Dm = ((20·50 + 20·40)/2) / 30 = 30 cm | {"protocole":"P_FIXED_500","placetteA":["t0004:quercus_petraea:20cm","t0005:fagus_sylvatica:30cm"],"placetteB":["t0006:quercus_petraea:40cm"]} | 30 | 30 | PASS |
| D03d | 2 placettes : Dg = √(((20·1300 + 20·1600)/2) / 30) cm | {"protocole":"P_FIXED_500","placetteA":["t0004:quercus_petraea:20cm","t0005:fagus_sylvatica:30cm"],"placetteB":["t0006:quercus_petraea:40cm"]} | 31.09126351029605 | 31.09126351029605 | PASS |
| D03e | Erreur-type de N entre placettes : s = 14,142, n = 2 → 10 tiges/ha | {"protocole":"P_FIXED_500","placetteA":["t0004:quercus_petraea:20cm","t0005:fagus_sylvatica:30cm"],"placetteB":["t0006:quercus_petraea:40cm"]} | 10 | 10 | PASS |
| D04 | Rayon 10 m : EF = 10 000 / (π·10²) | {"protocole":"P_FIXED_R10","arbres":["t0014:quercus_petraea:30cm"]} | [31.830988618379067] | [31.830988618379067] | PASS |
| D05 | Pente 100 % : surface horizontale = 500 × cos 45° → EF = 20√2 | {"surfaceM2":500,"pentePct":100} | [28.284271247461902] | [28.2842712474619] | PASS |
| D06 | Placette vide comptée à zéro : N = (20 + 0) / 2 = 10 | {"placetteA":"1 arbre","placetteB":"vide"} | 10 | 10 | PASS |
| D07a | EF = 10 000/(π·5²) pour 20 cm, 10 000/(π·10²) pour 40 cm | {"anneaux":"[7,5 ; 30[ cm sur 5 m, [30 ; ∞[ cm sur 10 m","arbres":["t0007:quercus_petraea:20cm","t0008:fagus_sylvatica:40cm"]} | [127.32395447351627,31.830988618379067] | [127.32395447351627,31.830988618379067] | PASS |
| D07b | N = somme des EF | {"anneaux":"[7,5 ; 30[ cm sur 5 m, [30 ; ∞[ cm sur 10 m","arbres":["t0007:quercus_petraea:20cm","t0008:fagus_sylvatica:40cm"]} | 159.15494309189535 | 159.15494309189535 | PASS |
| D08 | Arbre de 5 cm sous la classe du plus petit anneau : refus | {"arbres":["t0017:quercus_petraea:5cm"]} | ["DBH_OUTSIDE_RINGS"] | ["DBH_OUTSIDE_RINGS"] | PASS |
| D09 | 30 cm exactement : borne inférieure incluse, grand anneau | {"arbres":["t0018:quercus_petraea:30cm"]} | [31.830988618379067] | [31.830988618379067] | PASS |
| D10a | BAF 1 : G = 3 × 1 = 3 m²/ha quels que soient les diamètres | {"bafM2Ha":1,"arbres":["t0009:quercus_petraea:20cm","t0010:fagus_sylvatica:35cm","t0011:quercus_petraea:50cm"]} | 3 | 3 | PASS |
| D10b | N = Σ 1/g_i | {"bafM2Ha":1,"arbres":["t0009:quercus_petraea:20cm","t0010:fagus_sylvatica:35cm","t0011:quercus_petraea:50cm"]} | 47.31773899923941 | 47.31773899923942 | PASS |
| D11 | Règle « compté demi » : G = 1 + 1 + 0,5 = 2,5 m²/ha | {"arbres":["t0019:quercus_petraea:20cm","t0020:quercus_petraea:30cm","t0021:fagus_sylvatica:40cm:limite"]} | 2.5 | 2.5 | PASS |
| D12 | BAF 4, d = 30 cm : distance limite 30/(2·√4) = 7,5 m ; 7,5 m retenu, 7,6 m exclu → G = 4 | {"bafM2Ha":4,"arbres":["t0022:quercus_petraea:30cm:limite:dist=7.5","t0023:quercus_petraea:30cm:limite:dist=7.6"]} | 4 | 4 | PASS |
| D13 | Règle « exclu » : G = 1 m²/ha | {"arbres":["t0024:quercus_petraea:20cm","t0025:fagus_sylvatica:40cm:limite"]} | 1 | 1 | PASS |
| D14 | EF = 10 000 / 400 = 25 ; N = 50 tiges/ha | {"formule":"10000 / plot_area_m2","plot_area_m2":400,"arbres":2} | {"efs":[25,25],"n":50} | {"efs":[25,25],"n":50} | PASS |
| D15 | Paramètre plot_area_m2 absent : refus | {"params":{}} | ["PLOT_PARAM_MISSING"] | ["PLOT_PARAM_MISSING"] | PASS |
| D16 | Protocole DRAFT : refus de calcul | {"status":"DRAFT"} | ["PROTOCOL_NOT_ACTIVE"] | ["PROTOCOL_NOT_ACTIVE"] | PASS |
| D17 | Type synthétique T1 : N et G repris du type, provenance « estimated » | {"typologyVersionId":"typo-synth-v1","typologyStatus":"ACTIVE","typeCode":"T1","sourceRef":{"kind":"fixture_synthetic","ref":"FIXTURE-SYNTHETIC","label":"Donnée de test synthétique"},"metrics":{"n_ha":{"value":600,"unit":"stems_ha"},"g_ha":{"value":25,"unit":"… | {"n":600,"g":25,"provenance":"estimated"} | {"n":600,"g":25,"provenance":"estimated"} | PASS |
| D18 | Dg du type 0,3 m converti en 30 cm | {"value":0.3,"unit":"m"} | 30 | 30 | PASS |
| D19 | Dm non décrit par le type : non calculable | {"n_ha":{"value":600,"unit":"stems_ha"},"g_ha":{"value":25,"unit":"m2_ha"},"dg":{"value":0.3,"unit":"m"}} | NOT_COMPUTABLE:NOT_DESCRIBED_BY_TYPE | NOT_COMPUTABLE:NOT_DESCRIBED_BY_TYPE | PASS |
| D20 | Typologie DRAFT : refus | {"typologyStatus":"DRAFT"} | ["TYPOLOGY_NOT_ACTIVE"] | ["TYPOLOGY_NOT_ACTIVE"] | PASS |
| D29 | Diamètre négatif : refus DBH_INVALID | {"dbhCm":-5} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D30 | Diamètre NaN : refus DBH_INVALID | {"dbhCm":"NaN"} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D31 | Essence inconnue du référentiel : refus SPECIES_UNKNOWN | {"speciesCode":"arbre_imaginaire"} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D32 | Identifiant d’arbre dupliqué : refus TREE_ID_DUPLICATE | {"ids":["x","x"]} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D33 | Hauteur nulle : refus HEIGHT_INVALID | {"heightM":0} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D34 | Surface inventoriée nulle : refus INVENTORIED_AREA_INVALID | {"inventoriedAreaHa":0} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D35 | Sous le seuil de recensement du protocole : refus DBH_BELOW_CENSUS_THRESHOLD | {"minDbhCm":7.5,"dbhCm":5} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D36 | Aucune placette : refus NO_PLOTS | {"plots":[]} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D37 | Code qualité hors protocole : refus QUALITY_CODE_UNKNOWN | {"qualityCode":"Z"} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D38 | Essence non relevée par le protocole : refus SPECIES_NOT_IN_PROTOCOL | {"speciesRecorded":["fagus_sylvatica"],"speciesCode":"quercus_petraea"} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D39 | Placette dupliquée : refus PLOT_ID_DUPLICATE | {"plots":["A","A"]} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D40 | Diamètre absent : DBH_MISSING | {"dbhCm":null} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D41 | Essence absente : SPECIES_MISSING | {"speciesCode":null} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D42 | Pente absente alors que le protocole corrige la surface : SLOPE_MISSING | {"slopeCorrection":"projected_area_cosine","slopePct":null} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D43 | Distance absente pour un arbre limite (contrôle de distance) : BORDERLINE_DISTANCE_MISSING | {"borderline":true,"distanceM":null} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D44 | Inventaire en plein sans données : FULL_CENSUS_DATA_MISSING | {"fullCensus":null} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| D53 | Aucun tarif : NO_ACTIVE_TARIFF | {"surfaceHa":0.5,"arbres":["t0001:quercus_petraea:20cm","t0002:quercus_petraea:40cm"]} | NOT_COMPUTABLE:NO_ACTIVE_TARIFF | NOT_COMPUTABLE:NO_ACTIVE_TARIFF | PASS |
| D54 | Tarif SYNTHÉTIQUE v = d²/1000 : V = 2·(0,4 + 1,6) = 4 m³/ha | {"surfaceHa":0.5,"arbres":["t0001:quercus_petraea:20cm","t0002:quercus_petraea:40cm"],"tarif":"SYNTHETIC_TEST_ONLY"} | 4 | 4 | PASS |
| D55 | Hêtre non couvert : NO_ACTIVE_TARIFF (pas de repli sur le tarif du chêne) | ["t0003:quercus_petraea:20cm","t0004:fagus_sylvatica:30cm"] | {"reason":"NO_ACTIVE_TARIFF","missing":["tariff.fagus_sylvatica"]} | {"reason":"NO_ACTIVE_TARIFF","missing":["tariff.fagus_sylvatica"]} | PASS |
| D56 | Arbre de 90 cm hors domaine [10;80] du tarif : refus d’extrapoler | ["t0005:quercus_petraea:90cm"] | NOT_COMPUTABLE:TREE_OUT_OF_TARIFF_DOMAIN | NOT_COMPUTABLE:TREE_OUT_OF_TARIFF_DOMAIN | PASS |
| D57 | Tarif non ACTIVE ignoré | {"status":"DRAFT"} | NOT_COMPUTABLE:NO_ACTIVE_TARIFF | NOT_COMPUTABLE:NO_ACTIVE_TARIFF | PASS |
| D58 | Tarif ACTIVE sans source : inutilisable | {"sourceRef":null} | NOT_COMPUTABLE:NO_ACTIVE_TARIFF | NOT_COMPUTABLE:NO_ACTIVE_TARIFF | PASS |
| D59 | Tarif limité à la région R1, dossier en R2 : NO_ACTIVE_TARIFF | {"tarif":"regions=[R1]","dossier":"R2"} | NOT_COMPUTABLE:NO_ACTIVE_TARIFF | NOT_COMPUTABLE:NO_ACTIVE_TARIFF | PASS |
| D60 | Deux tarifs applicables : AMBIGUOUS_TARIFF, aucun choix implicite | {"tarifs":2} | NOT_COMPUTABLE:AMBIGUOUS_TARIFF | NOT_COMPUTABLE:AMBIGUOUS_TARIFF | PASS |
| E01 | d²/1000 avec d = 20 | {"expr":{"fn":"div","args":[{"fn":"mul","args":[{"var":"d"},{"var":"d"}]},{"literal":1000}]},"d":20} | 0.4 | 0.4 | PASS |
| E02 | Division par zéro refusée | 1/0 | DIVISION_BY_ZERO | DIVISION_BY_ZERO | PASS |
| E03 | Racine d’un négatif refusée | sqrt(-1) | DOMAIN_ERROR | DOMAIN_ERROR | PASS |
| E04 | Variable non fournie | x sans liaison | UNBOUND_VARIABLE | UNBOUND_VARIABLE | PASS |
| E10 | ln(e) = 1 | ln(exp(1)) | 1 | 1 | PASS |
| E05 | Fonction inconnue | {"fn":"eval","args":[]} | ["UNKNOWN_FUNCTION"] | ["UNKNOWN_FUNCTION"] | PASS |
| E06 | Arité incorrecte | {"fn":"sqrt","args":[1,2]} | ["BAD_ARITY"] | ["BAD_ARITY"] | PASS |
| E07 | Variable non déclarée | {"var":"h","declared":["d"]} | ["UNBOUND_VARIABLE"] | ["UNBOUND_VARIABLE"] | PASS |
| E08 | Chaîne de caractères refusée (pas d’interprétation de texte) | d*d | ["MALFORMED"] | ["MALFORMED"] | PASS |
| E09 | Littéral non fini refusé | {"literal":"Infinity"} | ["MALFORMED"] | ["MALFORMED"] | PASS |
| GJ01 | Polygone WGS 84 sans « crs » : prêt, CRS = EPSG:4326 (RFC 7946) | FeatureCollection, 1 polygone, sans crs | {"status":"ready","crs":"EPSG:4326","origin":"rfc7946_default","code":"1a","area":2.5} | {"status":"ready","crs":"EPSG:4326","origin":"rfc7946_default","code":"1a","area":2.5} | PASS |
| GJ02 | Multipolygone avec crs EPSG::2154 : prêt, CRS conservé | crs urn:ogc:def:crs:EPSG::2154 | {"status":"ready","crs":"EPSG:2154","type":"MultiPolygon","rings":1,"vertices":5} | {"status":"ready","crs":"EPSG:2154","type":"MultiPolygon","rings":1,"vertices":5} | PASS |
| GJ03 | 25 000 m² (texte) → 2,5 ha | {"SURF":"25000","unit":"m2"} | 2.5 | 2.5 | PASS |
| GJ04 | Lecture du membre crs | ["EPSG:2154","urn:ogc:def:crs:EPSG::2154","urn:ogc:def:crs:OGC:1.3:CRS84"] | ["EPSG:2154","EPSG:2154","EPSG:4326"] | ["EPSG:2154","EPSG:2154","EPSG:4326"] | PASS |
| GJ05 | Anneau intérieur accepté | 1 polygone avec 1 trou | {"status":"ready","rings":2} | {"status":"ready","rings":2} | PASS |
| GJ10 | JSON illisible : INVALID_JSON | {"type": | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ11 | Collection vide : EMPTY_COLLECTION | {"type":"FeatureCollection","features":[]} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ12 | Anneau non fermé : RING_NOT_CLOSED | {"type":"FeatureCollection","features":[{"type":"Feature","properties":{"UG":"1","PARC":"1"},"geometry":{"type":"Polygon","coordinates":[[[4.5,46.6],[4.51,46.6],[4.51,46.61],[4.5,46.61]]]}}]} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ13 | Anneau de 3 positions : RING_TOO_SHORT | {"type":"FeatureCollection","features":[{"type":"Feature","properties":{"UG":"1","PARC":"1"},"geometry":{"type":"Polygon","coordinates":[[[4.5,46.6],[4.51,46.6],[4.5,46.6]]]}}]} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ14 | Coordonnée non numérique : POSITION_INVALID | {"type":"FeatureCollection","features":[{"type":"Feature","properties":{"UG":"1","PARC":"1"},"geometry":{"type":"Polygon","coordinates":[[[4.5,"x"],[4.51,46.6],[4.51,46.61],[4.5,46.6]]]}}]} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ15 | Coordonnées projetées sans CRS déclaré : COORDINATES_OUT_OF_RANGE_FOR_CRS | {"type":"FeatureCollection","features":[{"type":"Feature","properties":{"UG":"1","PARC":"1"},"geometry":{"type":"Polygon","coordinates":[[[800000,6600000],[800100,6600000],[800100,6600100],[800000,660… | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ16 | Ligne au lieu d’une surface : GEOMETRY_TYPE_NOT_ALLOWED | {"type":"FeatureCollection","features":[{"type":"Feature","properties":{"UG":"1","PARC":"1"},"geometry":{"type":"LineString","coordinates":[[4.5,46.6],[4.6,46.7]]}}]} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ17 | Entité sans géométrie : GEOMETRY_MISSING | {"type":"FeatureCollection","features":[{"type":"Feature","properties":{"UG":"1","PARC":"1"},"geometry":null}]} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ18 | Code d’UG absent : ATTRIBUTE_MISSING | {"type":"FeatureCollection","features":[{"type":"Feature","properties":{"PARC":"1"},"geometry":{"type":"Polygon","coordinates":[[[4.5,46.6],[4.51,46.6],[4.51,46.61],[4.5,46.61],[4.5,46.6]]]}}]} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ19 | UG dupliquée dans le fichier : DUPLICATE_KEY | {"type":"FeatureCollection","features":[{"type":"Feature","properties":{"UG":"1a","PARC":"1"},"geometry":{"type":"Polygon","coordinates":[[[4.5,46.6],[4.51,46.6],[4.51,46.61],[4.5,46.61],[4.5,46.6]]]}… | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ20 | Surface déclarée négative : DECLARED_AREA_INVALID | {"type":"FeatureCollection","features":[{"type":"Feature","properties":{"UG":"1a","PARC":"1","SURF":-2},"geometry":{"type":"Polygon","coordinates":[[[4.5,46.6],[4.51,46.6],[4.51,46.61],[4.5,46.61],[4.… | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ21 | Unité de surface invalide dans la correspondance : MAPPING_AREA_UNIT | {"type":"FeatureCollection","features":[{"type":"Feature","properties":{"UG":"1a","PARC":"1","SURF":2},"geometry":{"type":"Polygon","coordinates":[[[4.5,46.6],[4.51,46.6],[4.51,46.61],[4.5,46.61],[4.5… | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ22 | CRS non reconnu : CRS_UNRECOGNIZED | {"type":"FeatureCollection","crs":{"type":"name","properties":{"name":"Lambert93"}},"features":[]} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ23 | Référence cadastrale invalide : CADASTRAL_REFERENCE_INVALID | {"type":"FeatureCollection","features":[{"type":"Feature","properties":{"INSEE":"71001","SEC":"abc","NUM":"12"},"geometry":{"type":"Polygon","coordinates":[[[4.5,46.6],[4.51,46.6],[4.51,46.61],[4.5,46… | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ24 | GeometryCollection refusée : UNSUPPORTED_GEOJSON_TYPE | {"type":"GeometryCollection","geometries":[]} | {"status":"invalid","contains":true} | {"status":"invalid","contains":true} | PASS |
| GJ25 | Coordonnées hors emprise métropolitaine : avertissement, pas de refus | EPSG:2154, x=10, y=20 | {"status":"ready","warning":true} | {"status":"ready","warning":true} | PASS |
| IE01 | SHA-256 pur = node:crypto (vides, accents, emoji, multi-blocs) | ["","abc","Châtel-Moron « Douglas sec » \ud83c","xxxxxxxxxxxxxxxxxxxxxxxxxxxxxx","{\"spec\":\"inputs-v1\"}"] | ["e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855","ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","f75eeb0579efdc49c6631472af8c62f8a18cf87933139b1edc4278669c145059","44f8354494a5ba03ba1792a8d3e9c534c47a9181980fde7a3f44b06ef… | ["e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855","ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad","f75eeb0579efdc49c6631472af8c62f8a18cf87933139b1edc4278669c145059","44f8354494a5ba03ba1792a8d3e9c534c47a9181980fde7a3f44b06ef… | PASS |
| IE02a | Clés triées, sans espace, décimaux normalisés | {"b":1,"a":["0.1","17.84"]} | {"a":["0.1","17.84"],"b":1} | {"a":["0.1","17.84"],"b":1} | PASS |
| IE02b | Nombre flottant refusé dans l’entrée canonique (décimal en chaîne obligatoire) | {"x":0.1} | true | true | PASS |
| IE03 | P1 6 tiges/0,1 ha = 60 ; A 50 ; B 10 ; A×10 30 ; classe 10 40 ; P2 40 ; B imprimé vide sur P2 = 0 (D1) ; P3 2/0,05 = 40 | [{"ref":"P1","stratum":"X","area":"0.1","printed":["A","B"],"tallies":[["A","10",3],["A","15",2],["B","10",1]]},{"ref":"P2","stratum":"X","area":"0.10","printed":["A","B"],"tallies":[["A","10",4]]},{"ref":"P3","stratum":"X","area":"0.05","printed":["A","B"],"t… | [60,50,10,30,40,40,0,40] | [60,50,10,30,40,40,0,40] | PASS |
| IE04a | Placette plate : π × 17,84² × 0,8 / 10 000 = 0,0799889 ha (π × 318,2656 × 0,8 = 799,8887 m²) | {"R":17.84,"slope":0,"f":0.8} | [0.07998886967,"area_circle_radius_fraction"] | [0.07998886966802783,"area_circle_radius_fraction"] | PASS |
| IE04b | Placette en pente (5 %), correction inconnue : PLOT_AREA_UNDETERMINED, N/ha non calculable | {"slope":5,"slopeCorrection":"unknown"} | ["PLOT_AREA_UNDETERMINED","SLOPE_CORRECTION_UNKNOWN","PLOT_AREA_UNDETERMINED"] | ["PLOT_AREA_UNDETERMINED","SLOPE_CORRECTION_UNKNOWN","PLOT_AREA_UNDETERMINED"] | PASS |
| IE05 | Effectif 2·10⁹ traité comme cohorte : même nombre de lignes et d’entrées qu’un effectif 1, N/ha = 2·10¹⁰ | {"count":2000000000} | [46,1,20000000000] | [46,1,20000000000] | PASS |
| IE06 | Entrée canonique : seuls les 6 comptages bruts (aucune cellule vide matérialisée en 0) | HAND | 6 | 6 | PASS |
| IE08 | Sans règle « total = Σ colonnes imprimées » : totaux, classes et parts NOT_COMPUTABLE ; libellés calculés | {"plot_total_semantics":null} | ["PLOT_TOTAL_RULE_NOT_ESTABLISHED","PLOT_TOTAL_RULE_NOT_ESTABLISHED","PLOT_TOTAL_RULE_NOT_ESTABLISHED",50,"INSUFFICIENT_COVERAGE",40,"PLOT_TOTAL_RULE_NOT_ESTABLISHED"] | ["PLOT_TOTAL_RULE_NOT_ESTABLISHED","PLOT_TOTAL_RULE_NOT_ESTABLISHED","PLOT_TOTAL_RULE_NOT_ESTABLISHED",50,"INSUFFICIENT_COVERAGE",40,"PLOT_TOTAL_RULE_NOT_ESTABLISHED"] | PASS |
| IE07 | Sans décision D1 : N/ha EMPTY_CELL_SEMANTICS_UNKNOWN (placette et strate) | {"decision":null} | ["EMPTY_CELL_SEMANTICS_UNKNOWN","INSUFFICIENT_COVERAGE","EMPTY_CELL_SEMANTICS_UNKNOWN"] | ["EMPTY_CELL_SEMANTICS_UNKNOWN","INSUFFICIENT_COVERAGE","EMPTY_CELL_SEMANTICS_UNKNOWN"] | PASS |
| IE10 | Rapport Σn/Σs = 12/0,25 = 48 ; erreur-type 7,33212 ; A 40 ; B 8 ; A×10 28 ; classe 10 36 | [{"ref":"P1","stratum":"X","area":"0.1","printed":["A","B"],"tallies":[["A","10",3],["A","15",2],["B","10",1]]},{"ref":"P2","stratum":"X","area":"0.10","printed":["A","B"],"tallies":[["A","10",4]]},{"ref":"P3","stratum":"X","area":"0.05","printed":["A","B"],"t… | [48,7.332121111929344,40,8,28,36] | [48,7.332121111929344,40,8,28,36] | PASS |
| IE11 | Moyenne (60 + 40 + 40)/3 = 46,667 ; erreur-type 6,667 ; A 36,667 ; B 10 | [{"ref":"P1","stratum":"X","area":"0.1","printed":["A","B"],"tallies":[["A","10",3],["A","15",2],["B","10",1]]},{"ref":"P2","stratum":"X","area":"0.10","printed":["A","B"],"tallies":[["A","10",4]]},{"ref":"P3","stratum":"X","area":"0.05","printed":["A","B"],"t… | [46.666666666666664,6.666666666666667,36.666666666666664,10] | [46.666666666666664,6.666666666666666,36.666666666666664,10] | PASS |
| IE12 | Part de A : 40/48 = 0,8333 (rapport), 36,667/46,667 = 0,7857 (moyenne) | [{"ref":"P1","stratum":"X","area":"0.1","printed":["A","B"],"tallies":[["A","10",3],["A","15",2],["B","10",1]]},{"ref":"P2","stratum":"X","area":"0.10","printed":["A","B"],"tallies":[["A","10",4]]},{"ref":"P3","stratum":"X","area":"0.05","printed":["A","B"],"t… | [0.8333333333333334,0.7857142857142857] | [0.8333333333333334,0.7857142857142857] | PASS |
| IE13 | Couverture : 3 attendues, 3 utilisées, 0 inutilisable, statut complete | [{"ref":"P1","stratum":"X","area":"0.1","printed":["A","B"],"tallies":[["A","10",3],["A","15",2],["B","10",1]]},{"ref":"P2","stratum":"X","area":"0.10","printed":["A","B"],"tallies":[["A","10",4]]},{"ref":"P3","stratum":"X","area":"0.05","printed":["A","B"],"t… | ["strict","complete",3,3,0,0,0] | ["strict","complete",3,3,0,0,0] | PASS |
| IE14 | n = 1 : valeur 60, incertitude not_computed (FEWER_THAN_TWO_PLOTS) | P1 seule | [60,"not_computed","FEWER_THAN_TWO_PLOTS"] | [60,"not_computed","FEWER_THAN_TWO_PLOTS"] | PASS |
| IE20 | Strict : 4 attendues, 3 utilisables, P4 PLOT_AREA_UNDETERMINED → INSUFFICIENT_COVERAGE (aucune disparition silencieuse) | HAND + P4 en pente | ["NOT_COMPUTABLE","INSUFFICIENT_COVERAGE","insufficient",4,3,1,"P4","PLOT_AREA_UNDETERMINED"] | ["NOT_COMPUTABLE","INSUFFICIENT_COVERAGE","insufficient",4,3,1,"P4","PLOT_AREA_UNDETERMINED"] | PASS |
| IE21 | Demande explicite « usable_plots_only » : 48 sur 3 placettes, couverture partial, P4 listée | idem, politique usable_plots_only | [48,"partial","usable_plots_only",1,"P4"] | [48,"partial","usable_plots_only",1,"P4"] | PASS |
| IE22 | Libellé B non imprimé sur Q1 : inconnu (pas 0) → strict NOT_COMPUTABLE ; usable_plots_only 10/ha sur Q2 | [{"ref":"Q1","stratum":"Y","area":"0.1","printed":["A"],"tallies":[["A","10",2]]},{"ref":"Q2","stratum":"Y","area":"0.1","printed":["A","B"],"tallies":[["B","10",1]]}] | ["INSUFFICIENT_COVERAGE","COLUMN_NOT_PRINTED",10,"partial"] | ["INSUFFICIENT_COVERAGE","COLUMN_NOT_PRINTED",10,"partial"] | PASS |
| IE23 | P4 exclue par décision humaine : strict calculé (48), couverture complete, exclue comptée et motivée | {"exclude":["P4"]} | [48,"complete",1,"PLOT_EXCLUDED_BY_DECISION"] | [48,"complete",1,"PLOT_EXCLUDED_BY_DECISION"] | PASS |
| IE24 | Strate mêlant grilles 10→ et 5→ : total calculé, classes NOT_COMPUTABLE (DBH_CLASS_SCHEME_DIFFERS) | ["P1","V2"] | ["COMPUTED","INSUFFICIENT_COVERAGE","DBH_CLASS_SCHEME_DIFFERS"] | ["COMPUTED","INSUFFICIENT_COVERAGE","DBH_CLASS_SCHEME_DIFFERS"] | PASS |
| IE25 | Toutes les lignes de strate : attendues = utilisées + inutilisables + exclues ; un détail par placette non utilisée ; strict ⇒ calculé seulement si complet | {"rows":116} | 0 | 0 | PASS |
| IE30 | Sans convention : G/ha, Dg, Dm, part G non calculables ; Hdom NO_HEIGHT_DATA ; volume NO_ACTIVE_TARIFF | HAND | ["DBH_CLASS_CONVENTION_NOT_VALIDATED","DBH_CLASS_CONVENTION_NOT_VALIDATED","DBH_CLASS_CONVENTION_NOT_VALIDATED","DBH_CLASS_CONVENTION_NOT_VALIDATED","NO_HEIGHT_DATA","NO_ACTIVE_TARIFF","DBH_CLASS_CONVENTION_NOT_VALIDATED"] | ["DBH_CLASS_CONVENTION_NOT_VALIDATED","DBH_CLASS_CONVENTION_NOT_VALIDATED","DBH_CLASS_CONVENTION_NOT_VALIDATED","DBH_CLASS_CONVENTION_NOT_VALIDATED","NO_HEIGHT_DATA","NO_ACTIVE_TARIFF","DBH_CLASS_CONVENTION_NOT_VALIDATED"] | PASS |
| IE30b | Aucune ligne G/Dg/Hdom/volume calculée | HAND | 0 | 0 | PASS |
| IE31 | Convention synthétique (10/15/20 cm) : P1 G = π(4·0,05² + 2·0,075²)/0,1 = 0,66759 m²/ha ; Dg = √(850/6) = 11,9024 cm | P1 | [0.6675884388878311,11.902380714238083] | [0.6675884388878309,11.902380714238083] | PASS |
| IE32 | Sans interprétation confirmée : composition NOT_COMPUTABLE ; avec A, B confirmés : part quercus 0,8333 (rapport) | HAND | ["NO_CONFIRMED_SPECIES_INTERPRETATION",0.8333333333333334] | ["NO_CONFIRMED_SPECIES_INTERPRETATION",0.8333333333333334] | PASS |
| IE33 | Estimateur avec correction de population finie : ESTIMATOR_OPTION_NOT_IMPLEMENTED (validation partagée) | fpc applied | ESTIMATOR_OPTION_NOT_IMPLEMENTED | ESTIMATOR_OPTION_NOT_IMPLEMENTED | PASS |
| IE34 | Non-régression : rapport déguisé en mean_per_plot (pondération par surface) refusé, ESTIMATOR_OPTION_INCONSISTENT | {"kind":"mean_per_plot","weighting":"plot_area","nEstimator":"ratio_estimator"} | ["NOT_COMPUTABLE","ESTIMATOR_OPTION_INCONSISTENT","COMPUTED"] | ["NOT_COMPUTABLE","ESTIMATOR_OPTION_INCONSISTENT","COMPUTED"] | PASS |
| IE35 | Type incompatible avec la méthode de placettes : ESTIMATOR_METHOD_MISMATCH | {"kind":"census"} | ESTIMATOR_METHOD_MISMATCH | ESTIMATOR_METHOD_MISMATCH | PASS |
| IE33b | Aucun estimateur demandé : refus (aucun estimateur implicite) | [] | true | true | PASS |
| IE40 | Mêmes données métier, UUID, auteurs, dates, notes et ordres différents : même empreinte | ["uuid","auteur/date/note","ordre interne","ordre des placettes"] | ["f7765312c913402d9f0c8db55453413fe2e6b557b427935820fe3b2b0e04059b","f7765312c913402d9f0c8db55453413fe2e6b557b427935820fe3b2b0e04059b","f7765312c913402d9f0c8db55453413fe2e6b557b427935820fe3b2b0e04059b","f7765312c913402d9f0c8db55453413fe2e6b557b427935820fe3b2b0… | ["f7765312c913402d9f0c8db55453413fe2e6b557b427935820fe3b2b0e04059b","f7765312c913402d9f0c8db55453413fe2e6b557b427935820fe3b2b0e04059b","f7765312c913402d9f0c8db55453413fe2e6b557b427935820fe3b2b0e04059b","f7765312c913402d9f0c8db55453413fe2e6b557b427935820fe3b2b0… | PASS |
| IE41 | Toute modification mathématiquement pertinente change l’empreinte (14 variantes, toutes distinctes) | ["effectif","surface","classe","colonne_imprimee","strate","decision_cellules_vides","exclusion","interpretation","regle_total","protocole_pente","politique","estimateurs","convention","definition_estimateur"] | {"identicalToBase":[],"distinct":15} | {"identicalToBase":[],"distinct":15} | PASS |
| IE42 | Changer la version du moteur change l’empreinte ; empreinte = SHA-256 de la forme canonique | {"name":"@foret/inventory-engine","version":"4c.2"} | [true,"f7765312c913402d9f0c8db55453413fe2e6b557b427935820fe3b2b0e04059b"] | [true,"f7765312c913402d9f0c8db55453413fe2e6b557b427935820fe3b2b0e04059b"] | PASS |
| IE43 | La forme canonique ne contient ni UUID ni auteur ni date ; la provenance les conserve | HAND | [false,false,"id-rev-P1"] | [false,false,"id-rev-P1"] | PASS |
| IE45 | Rétrocompatibilité : empreinte d’entrée du cas synthétique de référence figée (moteur 4c.2, avant et après extraction de @foret/canonical) | HAND | ["f7765312c913402d9f0c8db55453413fe2e6b557b427935820fe3b2b0e04059b",2230] | ["f7765312c913402d9f0c8db55453413fe2e6b557b427935820fe3b2b0e04059b",2230] | PASS |
| IE44 | Même contenu, ordres et identifiants différents : résultats identiques au bit près | HAND | [{"metric":"area","quantity":{"kind":"total"},"status":"COMPUTED","value":0.1,"unit":"ha","reason":null,"method":"area_entered","provenance":{"plot":"P1","protocol":"PROTO@1","parameters":{"areaEnteredHa":"0.1","radiusM":null,"slopePct":null,"areaFraction":nul… | [{"metric":"area","quantity":{"kind":"total"},"status":"COMPUTED","value":0.1,"unit":"ha","reason":null,"method":"area_entered","provenance":{"plot":"P1","protocol":"PROTO@1","parameters":{"areaEnteredHa":"0.1","radiusM":null,"slopePct":null,"areaFraction":nul… | PASS |
| PE01 | area_weighted (plot_area, ratio_estimator) : aucune erreur pour le moteur sur comptages | {"code":"EST_SYNTH_AW","version":1,"kind":"area_weighted","weighting":"plot_area","emptyPlots":"include_as_zero","nEstimator":"ratio_estimator","gEstimator":"ratio_estimator","distributionEstimator":"ratio_estimator","standardError":"srs_between_plots","finite… | [] | [] | PASS |
| PE02 | mean_per_plot + plot_area + ratio_estimator : ESTIMATOR_OPTION_INCONSISTENT (moteur sur comptages et moteur arbre par arbre) | {"code":"EST_SYNTH_MPP","version":1,"kind":"mean_per_plot","weighting":"plot_area","emptyPlots":"include_as_zero","nEstimator":"ratio_estimator","gEstimator":"ratio_estimator","distributionEstimator":"ratio_estimator","standardError":"srs_between_plots","finit… | [["ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT"],["ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT"]… | [["ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT"],["ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT"]… | PASS |
| PE03 | Moteur arbre par arbre (liste par défaut) : area_weighted ESTIMATOR_NOT_IMPLEMENTED (X02 inchangé) | {"implemented":["census","mean_per_plot","typology_assignment"]} | ["ESTIMATOR_NOT_IMPLEMENTED"] | ["ESTIMATOR_NOT_IMPLEMENTED"] | PASS |
| PE04 | area_weighted avec equal_plots / mean_of_plot_values : ESTIMATOR_OPTION_INCONSISTENT | {"code":"EST_SYNTH_AW","version":1,"kind":"area_weighted","weighting":"equal_plots","emptyPlots":"include_as_zero","nEstimator":"mean_of_plot_values","gEstimator":"ratio_estimator","distributionEstimator":"ratio_estimator","standardError":"srs_between_plots","… | ["ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT"] | ["ESTIMATOR_OPTION_INCONSISTENT","ESTIMATOR_OPTION_INCONSISTENT"] | PASS |
| PE05 | mean_per_plot (equal_plots, mean_of_plot_values) : aucune erreur | {"code":"EST_SYNTH_MPP","version":1,"kind":"mean_per_plot","weighting":"equal_plots","emptyPlots":"include_as_zero","nEstimator":"mean_of_plot_values","gEstimator":"mean_of_plot_values","distributionEstimator":"mean_of_plot_values","standardError":"srs_between… | [] | [] | PASS |
| PE06 | area_weighted avec emptyPlots = exclude : ESTIMATOR_OPTION_INCONSISTENT | {"emptyPlots":"exclude"} | ["ESTIMATOR_OPTION_INCONSISTENT"] | ["ESTIMATOR_OPTION_INCONSISTENT"] | PASS |
| PE07 | area_weighted sur full_census : ESTIMATOR_METHOD_MISMATCH | {"method":"full_census"} | ["ESTIMATOR_METHOD_MISMATCH"] | ["ESTIMATOR_METHOD_MISMATCH"] | PASS |
| P01 | Aucune erreur bloquante sur les protocoles de test | ["P_FULL","P_FIXED_500","P_FIXED_R10","P_CONCENTRIC","P_RELASCOPE","P_RELASCOPE_DISTANCE","P_TYPO","P_CUSTOM"] | {"P_FULL":[],"P_FIXED_500":[],"P_FIXED_R10":[],"P_CONCENTRIC":[],"P_RELASCOPE":[],"P_RELASCOPE_DISTANCE":[],"P_TYPO":[],"P_CUSTOM":[]} | {"P_FULL":[],"P_FIXED_500":[],"P_FIXED_R10":[],"P_CONCENTRIC":[],"P_RELASCOPE":[],"P_RELASCOPE_DISTANCE":[],"P_TYPO":[],"P_CUSTOM":[]} | PASS |
| P02 | Protocole DRAFT refusé pour le calcul | {"status":"DRAFT"} | ["PROTOCOL_NOT_ACTIVE"] | ["PROTOCOL_NOT_ACTIVE"] | PASS |
| P03 | Méthode et formule incompatibles | {"method":"fixed_area_plot","plotDesign":{"kind":"fixed_area_plot","areaM2":500}} | true | true | PASS |
| P04 | Version de formule inconnue | {"method":"fixed_area_plot","plotDesign":{"kind":"fixed_area_plot","areaM2":500}} | true | true | PASS |
| P05 | Surface et rayon incohérents | {"method":"fixed_area_plot","plotDesign":{"kind":"fixed_area_plot","areaM2":500,"radiusM":10}} | true | true | PASS |
| P06 | Placette sans surface ni rayon | {"method":"fixed_area_plot","plotDesign":{"kind":"fixed_area_plot"}} | true | true | PASS |
| P07 | Trou entre classes d’anneaux | {"method":"concentric_plot","plotDesign":{"kind":"concentric_plot","rings":[{"radiusM":5,"dbhMinCm":7.5,"dbhMaxCm":25},{"radiusM":10,"dbhMinCm":30,"dbhMaxCm":null}]}} | true | true | PASS |
| P08 | Chevauchement de classes d’anneaux | {"method":"concentric_plot","plotDesign":{"kind":"concentric_plot","rings":[{"radiusM":5,"dbhMinCm":7.5,"dbhMaxCm":35},{"radiusM":10,"dbhMinCm":30,"dbhMaxCm":null}]}} | true | true | PASS |
| P09 | Rayon non croissant | {"method":"concentric_plot","plotDesign":{"kind":"concentric_plot","rings":[{"radiusM":10,"dbhMinCm":7.5,"dbhMaxCm":30},{"radiusM":5,"dbhMinCm":30,"dbhMaxCm":null}]}} | true | true | PASS |
| P10 | BAF nul | {"method":"relascope","plotDesign":{"kind":"relascope","bafM2Ha":0}} | true | true | PASS |
| P11 | Protocole personnalisé sans formule | {"method":"custom","plotDesign":{"kind":"custom","description":"x"}} | true | true | PASS |
| P12 | Formule personnalisée avec variable non déclarée | {"method":"custom","plotDesign":{"kind":"custom","description":"EF = 10000 / plot_area_m2 (synthétique)"}} | true | true | PASS |
| P13 | Définition de Hdom sans mesure de hauteur | {"method":"fixed_area_plot","plotDesign":{"kind":"fixed_area_plot","areaM2":500}} | true | true | PASS |
| P14 | Définition de Hdom sans source | {"method":"fixed_area_plot","plotDesign":{"kind":"fixed_area_plot","areaM2":500}} | true | true | PASS |
| P15 | Classes de diamètre chevauchantes | {"method":"full_census","plotDesign":{"kind":"full_census"}} | true | true | PASS |
| P16 | Méthode par placette sans règle des arbres limites | {"method":"fixed_area_plot","plotDesign":{"kind":"fixed_area_plot","areaM2":500}} | true | true | PASS |
| P17 | Correction de pente sur inventaire en plein | {"method":"full_census","plotDesign":{"kind":"full_census"}} | true | true | PASS |
| P18 | Liste d’essences vide | {"method":"full_census","plotDesign":{"kind":"full_census"}} | true | true | PASS |
| P19 | Trou de classes signalé en avertissement, non bloquant | {"code":"C","classes":[{"code":"a","minCm":0,"maxCm":20},{"code":"b","minCm":25,"maxCm":null}]} | ["warning:DBH_CLASS_GAP"] | ["warning:DBH_CLASS_GAP"] | PASS |
| PC01 | and(is_known, cmp var > param) de même grandeur : aucune erreur | {"and":[{"is_known":{"var":"syn_density"}},{"cmp":">","left":{"var":"syn_density"},"right":{"param":"p_density"}}]} | [] | [] | PASS |
| PC02 | Tout nœud JSON numérique refusé, à toute profondeur (literal, valeur nue, tableau) | [{"cmp":">","left":{"var":"syn_density"},"right":{"literal":300}},{"and":[{"is_known":{"var":"syn_flag"}},{"cmp":">","left":{"var":"syn_density"},"right":5}]},{"not":{"is_known":{"var":"syn_flag"},"extra":[1]}}] | [["NUMERIC_LITERAL"],["NUMERIC_LITERAL"],["NUMERIC_LITERAL"]] | [["NUMERIC_LITERAL"],["NUMERIC_LITERAL"],["NUMERIC_LITERAL"]] | PASS |
| PC02b | Chemins des nœuds numériques | {"and":[{"is_known":{"var":"syn_flag"}},{"cmp":">","left":{"var":"syn_density"},"right":5}]} | ["$.and[1].right"] | ["$.and[1].right"] | PASS |
| PC03 | Variable ou paramètre non déclaré : refus | x / y | [["UNKNOWN_VARIABLE"],["UNKNOWN_PARAMETER"]] | [["UNKNOWN_VARIABLE"],["UNKNOWN_PARAMETER"]] | PASS |
| PC04 | Densité de tiges comparée à une surface terrière : UNIT_MISMATCH | syn_density > p_basal | ["UNIT_MISMATCH"] | ["UNIT_MISMATCH"] | PASS |
| PC05 | tiges/m² vs tiges/ha : même grandeur, accepté ; conversion 0,1 tiges/m² = 1 000 tiges/ha par @foret/units | {"cmp":"<=","left":{"var":"syn_density"},"right":{"param":"p_density_m2"}} | [[],{"ok":true,"value":1000}] | [[],{"ok":true,"value":1000}] | PASS |
| PC05b | Conversion entre grandeurs différentes refusée | stems_ha → m2_ha | {"ok":false,"code":"INCOMPATIBLE_DIMENSIONS"} | {"ok":false,"code":"INCOMPATIBLE_DIMENSIONS"} | PASS |
| PC06 | Paramètre de grandeur sans unité : refus | p_no_unit | true | true | PASS |
| PC07 | and à un terme, opérateur inconnu, comparateur inconnu, clé manquante, is_known sur paramètre ; in catégoriel valide | [{"and":[{"is_known":{"var":"syn_flag"}}]},{"xor":[]},{"cmp":">>","left":{"var":"syn_density"},"right":{"param":"p_density"}},{"cmp":">","left":{"var":"syn_density"}},{"is_known":{"param":"p_density"}},{"in":{"var":"syn_kind"},"set":{"param":"p_kinds"}}] | [["BAD_ARITY"],["UNKNOWN_OPERATOR"],["UNKNOWN_COMPARATOR"],["MALFORMED_NODE"],["MALFORMED_NODE"],[]] | [["BAD_ARITY"],["UNKNOWN_OPERATOR"],["UNKNOWN_COMPARATOR"],["MALFORMED_NODE"],["MALFORMED_NODE"],[]] | PASS |
| PC08 | Ordre sur une catégorie, in sur une grandeur, booléen vs grandeur : refus | [{"cmp":">","left":{"var":"syn_kind"},"right":{"param":"p_kinds"}},{"in":{"var":"syn_density"},"set":{"param":"p_kinds"}},{"cmp":"=","left":{"var":"syn_flag"},"right":{"param":"p_density"}}] | [true,true,true] | [true,true,true] | PASS |
| PC09 | add de même grandeur : accepté ; mul (grandeur non déductible) : UNIT_UNVERIFIABLE | [{"cmp":">","left":{"fn":"add","args":[{"var":"syn_density"},{"param":"p_density"}]},"right":{"param":"p_density"}},{"cmp":">","left":{"fn":"mul","args":[{"var":"syn_density"},{"param":"p_density"}]},"right":{"param":"p_density"}}] | [[],["UNIT_UNVERIFIABLE"]] | [[],["UNIT_UNVERIFIABLE"]] | PASS |
| PC10 | or / not / and / between / in imbriqués : aucune erreur | {"or":[{"not":{"is_known":{"var":"syn_density"}}},{"and":[{"between":{"var":"syn_density"},"low":{"param":"p_density"},"high":{"param":"p_density_m2"}},{"in":{"var":"syn_kind"},"set":{"param":"p_kinds"}}]}]} | [] | [] | PASS |
| PC11 | Empreinte de la version synthétique figée (même valeur attendue par QH05 en base) | SYN_RULE_1 | cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120 | cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120 | PASS |
| PC12 | Ordre des clauses, des essences, écriture décimale : même empreinte (aucun UUID, portée ni auteur dans le contenu) | variantes | ["cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120","cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120","cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120"] | ["cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120","cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120","cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120"] | PASS |
| PC13 | Seuil, effective_from, sémantique ET/OU des clauses, page citée, force normative : empreinte modifiée | ["seuil","effective_from","clause","page","force"] | 5 | 5 | PASS |
| PC14 | Variable NOT_COMPUTABLE : NOT_EVALUABLE avec le motif d’origine ; variable absente : MISSING | g_ha | [{"status":"NOT_EVALUABLE","reason":"DBH_CLASS_CONVENTION_NOT_VALIDATED","origin":"NOT_COMPUTABLE","variable":"syn_basal"},{"known":false,"origin":"MISSING","reason":"VARIABLE_NOT_PROVIDED"}] | [{"status":"NOT_EVALUABLE","reason":"DBH_CLASS_CONVENTION_NOT_VALIDATED","origin":"NOT_COMPUTABLE","variable":"syn_basal"},{"known":false,"origin":"MISSING","reason":"VARIABLE_NOT_PROVIDED"}] | PASS |
| U01 | 150 cm en m | {"value":150,"from":"cm","to":"m"} | 1.5 | 1.5 | PASS |
| U02 | 10 000 m² en ha | {"value":10000,"from":"m2","to":"ha"} | 1 | 1 | PASS |
| U03 | 0,05 ha en m² | {"value":0.05,"from":"ha","to":"m2"} | 500 | 500 | PASS |
| U04 | 25 % en rapport | {"value":25,"from":"pct","to":"ratio"} | 0.25 | 0.25 | PASS |
| U05 | 0,02 tige/m² en tiges/ha | {"value":0.02,"from":"stems_m2","to":"stems_ha"} | 200 | 200 | PASS |
| U06 | π rad en degrés | {"value":3.141592653589793,"from":"rad","to":"deg"} | 180 | 180 | PASS |
| U07 | Aller-retour : erreur relative maximale < 1e-12 | {"values":[0.1,7.5,123.456,1000000],"conversions":204} | true | true | PASS |
| U16 | Pente 100 % en radians (atan) | {"slopePct":100} | 0.7853981633974483 | 0.7853981633974483 | PASS |
| U08 | Longueur vers surface refusée | {"value":1,"from":"cm","to":"m2"} | INCOMPATIBLE_DIMENSIONS | INCOMPATIBLE_DIMENSIONS | PASS |
| U09 | Surface terrière vers pourcentage refusée (sans dimension SI mais nature différente) | {"value":25,"from":"m2_ha","to":"pct"} | INCOMPATIBLE_DIMENSIONS | INCOMPATIBLE_DIMENSIONS | PASS |
| U10 | Densité vers surface terrière refusée | {"value":500,"from":"stems_ha","to":"m2_ha"} | INCOMPATIBLE_DIMENSIONS | INCOMPATIBLE_DIMENSIONS | PASS |
| U10b | Pente vers angle refusée comme conversion d’unité | {"value":100,"from":"slope_pct","to":"deg"} | INCOMPATIBLE_DIMENSIONS | INCOMPATIBLE_DIMENSIONS | PASS |
| U11 | Unité inconnue | {"value":1,"from":"inch","to":"cm"} | UNKNOWN_UNIT | UNKNOWN_UNIT | PASS |
| U12 | NaN refusé | {"value":"NaN","from":"cm","to":"m"} | NOT_A_FINITE_NUMBER | NOT_A_FINITE_NUMBER | PASS |
| U13 | Provenance conservée, incertitude convertie | {"value":150,"unit":"cm","provenance":"measured","uncertainty":{"kind":"standard_error","value":2}} | {"value":1.5,"unit":"m","provenance":"measured","uncertainty":0.02} | {"value":1.5,"unit":"m","provenance":"measured","uncertainty":0.02} | PASS |
| U14 | Exactement une unité canonique par nature | ["length","area","volume","stem_density","basal_area_density","volume_density","ratio","angle","slope","time","count"] | {"length":1,"area":1,"volume":1,"stem_density":1,"basal_area_density":1,"volume_density":1,"ratio":1,"angle":1,"slope":1,"time":1,"count":1} | {"length":1,"area":1,"volume":1,"stem_density":1,"basal_area_density":1,"volume_density":1,"ratio":1,"angle":1,"slope":1,"time":1,"count":1} | PASS |
| U15 | Unité canonique de chaque métrique existante et de même nature | ["n_ha","g_ha","v_ha","dm","dg","hdom","hm","share_n","share_g","area"] | [] | [] | PASS |
| T01 | Tarif synthétique : aucune anomalie d’activation | SYNTHETIC_TEST_ONLY | [] | [] | PASS |
| T02 | Variable sans domaine de validité | {"validityDomain":{}} | ["TARIFF_DOMAIN_MISSING"] | ["TARIFF_DOMAIN_MISSING"] | PASS |
| T03 | Sortie en m² refusée | {"output":"m2"} | ["TARIFF_OUTPUT_UNIT"] | ["TARIFF_OUTPUT_UNIT"] | PASS |
| T04 | Formule utilisant h non déclaré | {"formula":"h"} | ["EXPR_UNBOUND_VARIABLE"] | ["EXPR_UNBOUND_VARIABLE"] | PASS |
| T05 | Test attendu 0,5, obtenu 0,4 : activation refusée | [{"inputs":{"d":20},"expected":0.5,"tolerance":1e-9}] | {"pass":false,"obtained":0.4,"activation":["TARIFF_TEST_FAILED"]} | {"pass":false,"obtained":0.4,"activation":["TARIFF_TEST_FAILED"]} | PASS |
| T06 | Activation refusée sans source ni test | {"sourceRef":null,"tests":[]} | ["TARIFF_SOURCE_MISSING","TARIFF_TESTS_MISSING"] | ["TARIFF_SOURCE_MISSING","TARIFF_TESTS_MISSING"] | PASS |
| T07 | Liste vide : NO_ACTIVE_TARIFF | {"tariffs":[]} | NO_ACTIVE_TARIFF | NO_ACTIVE_TARIFF | PASS |
| T08 | Tarif à deux entrées, hauteur absente : MISSING_INPUT | {"dbhCm":30,"heightM":null} | {"status":"MISSING_INPUT","inputs":["h"]} | {"status":"MISSING_INPUT","inputs":["h"]} | PASS |
| T09 | Diamètre 30 cm fourni à une formule en m : 0,3 | {"dbhCm":30,"unitéFormule":"m"} | {"status":"OK","volumeM3":0.3} | {"status":"OK","volumeM3":0.3} | PASS |

## 7. Tests base de données — requêtes exécutées et résultats (409 contrôles)

| Id | Contrôle | Rôle / organisation | Requête exécutée | Attendu | Obtenu | Verdict |
| --- | --- | --- | --- | --- | --- | --- |
| R01 | A lit ses propres pièces jointes (2) | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM core.attachment` | 2 | 2 | PASS |
| R02 | A ne lit pas les données de B | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM core.attachment WHERE organization_id = '00000000-0000-0000-0000-0000000000b1'` | 0 | 0 | PASS |
| R02b | A ne lit pas une pièce de B par son identifiant | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM core.attachment WHERE id = '10000000-0000-0000-0000-0000000000b1'` | 0 | 0 | PASS |
| R03 | A ne peut pas modifier les données de B (0 ligne touchée) | foret_app / ORG_A (manager) | `WITH u AS (UPDATE core.attachment SET caption = 'piraté' WHERE organization_id = '00000000-0000-0000-0000-0000000000b1' RETURNING 1) SELECT count(*)::text FROM u` | 0 | 0 | PASS |
| R04 | A ne peut pas supprimer les données de B (0 ligne touchée) | foret_app / ORG_A (manager) | `WITH d AS (DELETE FROM core.attachment WHERE organization_id = '00000000-0000-0000-0000-0000000000b1' RETURNING 1) SELECT count(*)::text FROM d` | 0 | 0 | PASS |
| R05 | A ne peut pas insérer une ligne au nom de B | foret_app / ORG_A (manager) | `INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000b1', 'photo', 'x', repeat('d', 64), 'image/jpeg', 1, 'public')` | ERROR 42501 | ERROR 42501 | PASS |
| R06 | A ne peut pas transférer sa ligne vers B (WITH CHECK) | foret_app / ORG_A (manager) | `UPDATE core.attachment SET organization_id = '00000000-0000-0000-0000-0000000000b1' WHERE id = '10000000-0000-0000-0000-0000000000a1'` | ERROR 42501 | ERROR 42501 | PASS |
| R07 | A ne voit que son organisation | foret_app / ORG_A (manager) | `SELECT string_agg(name, ',' ORDER BY name) FROM core.organization` | ORG_A | ORG_A | PASS |
| R08 | A ne voit que ses appartenances (3) | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM core.membership` | 3 | 3 | PASS |
| R09 | A ne voit que les utilisateurs de son organisation | foret_app / ORG_A (manager) | `SELECT string_agg(display_name, ',' ORDER BY display_name) FROM core.app_user` | Alice,Carol,Dave | Alice,Carol,Dave | PASS |
| R10 | Manager : pièce confidentielle visible | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM core.attachment WHERE sensitivity = 'confidential'` | 1 | 1 | PASS |
| R11 | Journal d'accès de B invisible pour A | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM gov.access_log` | 0 | 0 | PASS |
| R12 | Lien vers une pièce de B refusé | foret_app / ORG_A (manager) | `INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000b1', 'property', gen_random_uuid())` | ERROR 42501 | ERROR 42501 | PASS |
| R13 | Audit : l'insertion d'une pièce par A est journalisée et visible par A | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM audit.audit_event WHERE table_name = 'attachment' AND operation = 'INSERT' AND row_id = '10000000-0000-0000-0000-0000000000a1' AND actor_user_id = '00000000-0000-0000-0000-0000000000a2'` | 1 | 1 | PASS |
| R14 | Audit : aucun événement de B visible par A | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM audit.audit_event WHERE organization_id = '00000000-0000-0000-0000-0000000000b1'` | 0 | 0 | PASS |
| R15 | Audit : modification refusée au rôle applicatif | foret_app / ORG_A (manager) | `UPDATE audit.audit_event SET reason = 'x'` | ERROR 42501 | ERROR 42501 | PASS |
| R16 | Audit : suppression refusée au rôle applicatif | foret_app / ORG_A (manager) | `DELETE FROM audit.audit_event` | ERROR 42501 | ERROR 42501 | PASS |
| R17 | Écriture directe du contexte de session refusée | foret_app / ORG_A (manager) | `INSERT INTO app.session_context (backend_pid, xact_id, user_id, organization_id, role) VALUES (pg_backend_pid(), pg_current_xact_id(), '00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000b1', 'manager')` | ERROR 42501 | ERROR 42501 | PASS |
| R18 | Empreinte SHA-256 invalide refusée | foret_app / ORG_A (manager) | `INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000a1', 'photo', 'a/bad', 'xyz', 'image/jpeg', 1, 'public')` | ERROR 23514 | ERROR 23514 | PASS |
| R19 | Relevé cadastral non confidentiel refusé | foret_app / ORG_A (manager) | `INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000a1', 'cadastral_extract', 'a/r2', repeat('e', 64), 'application/pdf', 1, 'public')` | ERROR 23514 | ERROR 23514 | PASS |
| R20 | Suppression exécutée sans approbation refusée | foret_app / ORG_A (manager) | `INSERT INTO gov.deletion_request (organization_id, requested_by, scope, legal_basis, status, executed_at) VALUES ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', '{}', 'test', 'executed', now())` | ERROR 23514 | ERROR 23514 | PASS |
| R21 | Auto-approbation d'une demande de suppression refusée | foret_app / ORG_A (manager) | `INSERT INTO gov.deletion_request (organization_id, requested_by, scope, legal_basis, status, approved_by) VALUES ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', '{}', 'test', 'approved', '00000000-0000-0000-0000-0000000000a2')` | ERROR 23514 | ERROR 23514 | PASS |
| R22 | Manager : politique de conservation créée | foret_app / ORG_A (manager) | `WITH i AS (INSERT INTO gov.retention_policy (organization_id, data_class, duration_months, action, legal_basis) VALUES ('00000000-0000-0000-0000-0000000000a1', 'inventory_raw', 120, 'archive', 'Décision de l''organisation (test)') RETURNING 1) SELECT count(*)::text FROM i` | 1 | 1 | PASS |
| R23 | Import SIG : CRS cible autre que EPSG:2154 refusé | foret_app / ORG_A (manager) | `INSERT INTO core.geo_import (organization_id, source_kind, source_label, source_crs, target_crs, operator_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'gps', 'test', 'EPSG:4326', 'EPSG:4326', '00000000-0000-0000-0000-0000000000a2')` | ERROR 23514 | ERROR 23514 | PASS |
| R24 | Import SIG : reprojection non décrite refusée | foret_app / ORG_A (manager) | `INSERT INTO core.geo_import (organization_id, source_kind, source_label, source_crs, target_crs, operator_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'gps', 'test', 'EPSG:4326', 'EPSG:2154', '00000000-0000-0000-0000-0000000000a2')` | ERROR 23514 | ERROR 23514 | PASS |
| R25 | Import SIG de fichier sans pièce d'origine ni empreinte refusé | foret_app / ORG_A (manager) | `INSERT INTO core.geo_import (organization_id, source_kind, source_label, source_crs, target_crs, transformation, operator_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'geojson', 'test', 'EPSG:4326', 'EPSG:2154', 'EPSG:4326->EPSG:2154', '00000000-0000-0000-0000-0000000000a2')` | ERROR 23514 | ERROR 23514 | PASS |
| R26 | Import SIG complet accepté | foret_app / ORG_A (manager) | `WITH i AS (INSERT INTO core.geo_import (organization_id, source_kind, source_label, original_attachment_id, original_sha256, source_crs, target_crs, transformation, stated_accuracy_m, operator_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'geojson', 'limites.geojson', '10000000-0000-0000-0000-0000000000a1', repeat('a', 64), 'EPSG:4326', 'EPSG:2154', 'EPSG:4326->EPSG:2154 (PROJ)', 5, '0000000…` | 1 | 1 | PASS |
| R27 | Journal d'accès : écriture par A | foret_app / ORG_A (manager) | `SELECT (gov.log_access('read', 'attachment', '10000000-0000-0000-0000-0000000000a2', 'ui') > 0)::text` | true | true | PASS |
| R28 | Journal d'accès : A voit sa ligne | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM gov.access_log` | 1 | 1 | PASS |
| R29 | Journal d'accès : modification refusée | foret_app / ORG_A (manager) | `UPDATE gov.access_log SET channel = 'api'` | ERROR 42501 | ERROR 42501 | PASS |
| R30 | Collaborateur : pièce confidentielle invisible (1 visible sur 2) | foret_app / ORG_A (collaborator) | `SELECT count(*)::text FROM core.attachment` | 1 | 1 | PASS |
| R31 | Collaborateur : création d'une pièce confidentielle refusée | foret_app / ORG_A (collaborator) | `INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000a1', 'deed', 'a/acte.pdf', repeat('f', 64), 'application/pdf', 1, 'confidential')` | ERROR 42501 | ERROR 42501 | PASS |
| R32 | Collaborateur : création d'une pièce publique acceptée | foret_app / ORG_A (collaborator) | `WITH i AS (INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000a1', 'photo', 'a/p2.jpg', repeat('1', 64), 'image/jpeg', 10, 'public') RETURNING 1) SELECT count(*)::text FROM i` | 1 | 1 | PASS |
| R33 | Collaborateur : politique de conservation refusée (gestionnaire requis) | foret_app / ORG_A (collaborator) | `INSERT INTO gov.retention_policy (organization_id, data_class, duration_months, action, legal_basis) VALUES ('00000000-0000-0000-0000-0000000000a1', 'photos', 12, 'delete', 'x')` | ERROR 42501 | ERROR 42501 | PASS |
| R34 | Collaborateur : journal d'audit non consultable | foret_app / ORG_A (collaborator) | `SELECT count(*)::text FROM audit.audit_event` | 0 | 0 | PASS |
| R35 | Lecture seule : lecture autorisée | foret_app / ORG_A (read_only) | `SELECT count(*)::text FROM core.attachment` | 1 | 1 | PASS |
| R36 | Lecture seule : écriture refusée | foret_app / ORG_A (read_only) | `INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000a1', 'photo', 'a/p3.jpg', repeat('2', 64), 'image/jpeg', 10, 'public')` | ERROR 42501 | ERROR 42501 | PASS |
| R37 | Lecture seule : modification sans effet | foret_app / ORG_A (read_only) | `WITH u AS (UPDATE core.attachment SET caption = 'x' RETURNING 1) SELECT count(*)::text FROM u` | 0 | 0 | PASS |
| R38 | B lit ses propres pièces (1) | foret_app / ORG_B (manager) | `SELECT count(*)::text FROM core.attachment` | 1 | 1 | PASS |
| R39 | B ne lit pas les données de A | foret_app / ORG_B (manager) | `SELECT count(*)::text FROM core.attachment WHERE organization_id = '00000000-0000-0000-0000-0000000000a1'` | 0 | 0 | PASS |
| R40 | B ne peut pas modifier A | foret_app / ORG_B (manager) | `WITH u AS (UPDATE core.attachment SET caption = 'x' WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' RETURNING 1) SELECT count(*)::text FROM u` | 0 | 0 | PASS |
| R41 | B ne peut pas supprimer A | foret_app / ORG_B (manager) | `WITH d AS (DELETE FROM core.attachment WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' RETURNING 1) SELECT count(*)::text FROM d` | 0 | 0 | PASS |
| R42 | B ne voit aucun événement d'audit de A | foret_app / ORG_B (manager) | `SELECT count(*)::text FROM audit.audit_event WHERE organization_id = '00000000-0000-0000-0000-0000000000a1'` | 0 | 0 | PASS |
| R43 | B voit son propre journal d'accès | foret_app / ORG_B (manager) | `SELECT count(*)::text FROM gov.access_log` | 1 | 1 | PASS |
| R44 | Sans contexte : aucune ligne lisible | foret_app / aucun | `SELECT count(*)::text FROM core.attachment` | 0 | 0 | PASS |
| R45 | Sans contexte : aucune organisation visible | foret_app / aucun | `SELECT count(*)::text FROM core.organization` | 0 | 0 | PASS |
| R46 | Sans contexte : insertion refusée | foret_app / aucun | `INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000a1', 'photo', 'x', repeat('3', 64), 'image/jpeg', 1, 'public')` | ERROR 42501 | ERROR 42501 | PASS |
| R47 | Sans contexte : modification sans effet | foret_app / aucun | `WITH u AS (UPDATE core.attachment SET caption = 'x' RETURNING 1) SELECT count(*)::text FROM u` | 0 | 0 | PASS |
| R48 | Sans contexte : journal d'accès refusé | foret_app / aucun | `SELECT gov.log_access('read', 'x', 'y', 'ui')` | ERROR 42501 | ERROR 42501 | PASS |
| R49 | Contexte forgé par set_config : aucun accès | foret_app / aucun | `SELECT count(*)::text FROM core.attachment` | 0 | 0 | PASS |
| R50 | Contexte pour une organisation dont l'utilisateur n'est pas membre : refus | foret_app / aucun | `SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc\|alice', '00000000-0000-0000-0000-0000000000b1')` | ERROR 42501 | ERROR 42501 | PASS |
| R51 | Contexte expiré : la transaction suivante ne voit rien | foret_app / aucun | `SELECT count(*)::text FROM core.attachment` | 0 | 0 | PASS |
| R52 | Audit : modification refusée même au propriétaire | foret_owner / aucun | `UPDATE audit.audit_event SET reason = 'x'` | ERROR 42501 | ERROR 42501 | PASS |
| R53 | Audit : suppression refusée même au propriétaire | foret_owner / aucun | `DELETE FROM audit.audit_event` | ERROR 42501 | ERROR 42501 | PASS |
| R54 | Communes : périodes de validité chevauchantes refusées | foret_owner / aucun | `INSERT INTO ref.commune (insee_code, name, department_code, region_code, validity, source_label) VALUES ('71001', 'Test', '71', '27', daterange('2020-01-01', NULL), 'test'), ('71001', 'Test bis', '71', '27', daterange('2024-01-01', NULL), 'test')` | ERROR 23P01 | ERROR 23P01 | PASS |
| R55 | Métrique avec unité de nature différente refusée | foret_owner / aucun | `INSERT INTO ref.metric (code, kind, canonical_unit, label) VALUES ('bad', 'length', 'ha', 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| R56 | Référentiels lisibles sans contexte : unités | foret_app / aucun | `SELECT count(*)::text FROM ref.unit` | 21 | 21 | PASS |
| R57 | Référentiels lisibles sans contexte : essences | foret_app / aucun | `SELECT count(*)::text FROM ref.species` | 31 | 31 | PASS |
| R58 | Référentiels non modifiables par l'application | foret_app / aucun | `INSERT INTO ref.species (stable_code, species_group, source_note, nomenclature_id) VALUES ('x', 'conifer', 'x', 'DEV_PROVISIONAL')` | ERROR 42501 | ERROR 42501 | PASS |
| R59 | Toute table portant organization_id a la RLS activée et forcée | root / aucun | `SELECT count(*)::text FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace      WHERE n.nspname IN ('core', 'gov', 'audit') AND c.relkind IN ('r', 'p')        AND EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = c.oid AND a.attname = 'organization_id' AND NOT a.attisdropped)        AND NOT (c.relrowsecurity AND c.relforcerowsecurity)` | 0 | 0 | PASS |
| R60 | Toute table portant organization_id a une politique pour foret_app | root / aucun | `SELECT count(*)::text FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace      WHERE n.nspname IN ('core', 'gov', 'audit') AND c.relkind IN ('r', 'p')        AND EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = c.oid AND a.attname = 'organization_id' AND NOT a.attisdropped)        AND NOT EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = c.oid AND (SELECT oid FROM pg_roles WHER…` | 0 | 0 | PASS |
| R61 | foret_app ne contourne pas la RLS et n'est pas superutilisateur | root / aucun | `SELECT (rolbypassrls OR rolsuper)::text FROM pg_roles WHERE rolname = 'foret_app'` | false | false | PASS |
| R62 | Chaque migration spatiale a le statut conforme à la disponibilité de PostGIS (0 écart) | root / aucun | `SELECT count(*) FILTER (WHERE status <> CASE WHEN EXISTS (SELECT 1 FROM pg_available_extensions WHERE name = 'postgis') THEN 'APPLIED' ELSE 'NOT_EXECUTED_MISSING_POSTGIS' END)::text      FROM meta.schema_migration WHERE version ~ '^[0-9]{4}s_'` | 0 | 0 | PASS |
| I01 | Le rôle applicatif ne peut pas fournir un user_id (set_context retiré) | foret_app / aucun | `SELECT app.set_context('00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1')` | ERROR 42501 | ERROR 42501 | PASS |
| I02 | Sujet inconnu : refus | foret_app / aucun | `SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc\|inconnu', '00000000-0000-0000-0000-0000000000a1')` | ERROR 42501 | ERROR 42501 | PASS |
| I03 | Utilisateur de A demandant le contexte de B : refus | foret_app / aucun | `SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc\|alice', '00000000-0000-0000-0000-0000000000b1')` | ERROR 42501 | ERROR 42501 | PASS |
| I04 | Appartenance révoquée : refus | foret_app / aucun | `SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc\|frank', '00000000-0000-0000-0000-0000000000a1')` | ERROR 42501 | ERROR 42501 | PASS |
| I05 | Utilisateur désactivé : refus | foret_app / aucun | `SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc\|gina', '00000000-0000-0000-0000-0000000000a1')` | ERROR 42501 | ERROR 42501 | PASS |
| I06 | Organisation archivée : refus | foret_app / aucun | `SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc\|hank', '00000000-0000-0000-0000-0000000000c1')` | ERROR 42501 | ERROR 42501 | PASS |
| I07 | Même subject chez un autre fournisseur : aucune appartenance à A | foret_app / aucun | `SELECT * FROM app.set_context_for_subject('https://autre-idp.test', 'oidc\|alice', '00000000-0000-0000-0000-0000000000a1')` | ERROR 42501 | ERROR 42501 | PASS |
| I08 | Identité incomplète : refus | foret_app / aucun | `SELECT * FROM app.set_context_for_subject('', 'oidc\|alice', '00000000-0000-0000-0000-0000000000a1')` | ERROR 42501 | ERROR 42501 | PASS |
| I09 | Écriture directe d'un contexte forgé : refus | foret_app / aucun | `INSERT INTO app.session_context (backend_pid, xact_id, user_id, organization_id, role) VALUES (pg_backend_pid(), pg_current_xact_id(), '00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'manager')` | ERROR 42501 | ERROR 42501 | PASS |
| I10 | Identité résolue en interne : set_context_for_subject renvoie l'app_user du token | foret_app / ORG_A (manager) | `SELECT (s.user_id = '00000000-0000-0000-0000-0000000000a2' AND s.role = 'manager')::text FROM app.set_context_for_subject('https://idp.test', 'oidc\|alice', '00000000-0000-0000-0000-0000000000a1') s` | true | true | PASS |
| I11 | Contexte établi : utilisateur et organisation proviennent de la résolution interne | foret_app / ORG_A (manager) | `SELECT (app.current_user_id() = '00000000-0000-0000-0000-0000000000a2' AND app.current_org_id() = '00000000-0000-0000-0000-0000000000a1')::text` | true | true | PASS |
| SP01 | Le code stable d'une essence ne peut pas être modifié | foret_owner / aucun | `UPDATE ref.species SET stable_code = 'quercus_sessiliflora' WHERE stable_code = 'quercus_petraea'` | ERROR 42501 | ERROR 42501 | PASS |
| SP02 | Deux noms acceptés du même type sur une même période : refus | foret_owner / aucun | `INSERT INTO ref.species_name (stable_code, name_kind, name, is_accepted, source) VALUES ('quercus_petraea', 'scientific', 'Quercus sessiliflora', true, 'test')` | ERROR 23P01 | ERROR 23P01 | PASS |
| SP03 | Changement de nom daté : le code stable et l'historique sont conservés | foret_owner / aucun | `WITH closed AS (UPDATE ref.species_name SET validity = daterange(NULL, '2030-01-01') WHERE stable_code = 'quercus_petraea' AND name_kind = 'vernacular_fr' RETURNING 1),           added AS (INSERT INTO ref.species_name (stable_code, name_kind, name, is_accepted, validity, source) SELECT 'quercus_petraea', 'vernacular_fr', 'Chêne rouvre (nom test)', true, daterange('2030-01-01', NULL), 'test' FROM c…` | 1 | 1 | PASS |
| SP04 | Nom en vigueur en 2029 puis en 2031 pour le même code stable | foret_owner / aucun | `SELECT (SELECT french_name FROM ref.species_names_at('2029-06-01') WHERE stable_code = 'quercus_petraea') \|\| ' / ' \|\| (SELECT french_name FROM ref.species_names_at('2031-06-01') WHERE stable_code = 'quercus_petraea')` | Chêne sessile / Chêne rouvre (nom test) | Chêne sessile / Chêne rouvre (nom test) | PASS |
| SP05 | Toutes les essences relèvent de la nomenclature provisoire (aucune bascule non choisie) | foret_app / aucun | `SELECT string_agg(DISTINCT nomenclature_id, ',') \|\| ' / ' \|\| (SELECT status FROM ref.species_nomenclature WHERE id = 'DEV_PROVISIONAL') FROM ref.species` | DEV_PROVISIONAL / provisional_dev | DEV_PROVISIONAL / provisional_dev | PASS |
| SP06 | Chaque essence a exactement un nom scientifique et un nom français acceptés aujourd'hui | foret_app / aucun | `SELECT count(*)::text FROM ref.species_names_at(DATE '2026-10-03') WHERE scientific_name IS NULL OR french_name IS NULL` | 0 | 0 | PASS |
| SP07 | Rangs taxonomiques déduits du seed (hybrides, sous-espèces, genre) | foret_app / aucun | `SELECT string_agg(taxon_rank \|\| '=' \|\| n, ',' ORDER BY taxon_rank) FROM (SELECT taxon_rank, count(*) n FROM ref.species GROUP BY taxon_rank) t` | genus=1,hybrid=2,species=26,subspecies=2 | genus=1,hybrid=2,species=26,subspecies=2 | PASS |
| L01 | A voit ses deux propriétés et aucune de B | foret_app / ORG_A (manager) | `SELECT string_agg(name, ',' ORDER BY name) FROM core.property` | Propriété A1,Propriété A2 | Propriété A1,Propriété A2 | PASS |
| L02 | A ne voit pas la parcelle cadastrale de B (même référence cadastrale, autre organisation) | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM core.cadastral_parcel WHERE id = '32000000-0000-0000-0000-0000000000b1'` | 0 | 0 | PASS |
| L03 | Gestionnaire : données personnelles du propriétaire visibles | foret_app / ORG_A (manager) | `SELECT legal_name FROM core.owner_private` | Nom légal test | Nom légal test | PASS |
| L04 | Section cadastrale invalide (3 caractères) refusée par la longueur du champ | foret_app / ORG_A (manager) | `INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '71001', 'abc', '1', 'test')` | ERROR 22001 | ERROR 22001 | PASS |
| L04b | Section cadastrale en minuscules refusée par le contrôle de format | foret_app / ORG_A (manager) | `INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '71001', 'ab', '1', 'test')` | ERROR 23514 | ERROR 23514 | PASS |
| L05 | Numéro de parcelle à 5 chiffres refusé par la longueur du champ | foret_app / ORG_A (manager) | `INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '71001', 'A', '12345', 'test')` | ERROR 22001 | ERROR 22001 | PASS |
| L05b | Numéro de parcelle non numérique refusé par le contrôle de format | foret_app / ORG_A (manager) | `INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '71001', 'A', '12a', 'test')` | ERROR 23514 | ERROR 23514 | PASS |
| L06 | Code INSEE invalide refusé | foret_app / ORG_A (manager) | `INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '7100X', 'A', '1', 'test')` | ERROR 23514 | ERROR 23514 | PASS |
| L07 | Même parcelle cadastrale enregistrée deux fois dans l'organisation : refus | foret_app / ORG_A (manager) | `INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a2', '71001', 'AB', '12', 'test')` | ERROR 23505 | ERROR 23505 | PASS |
| L08 | UG rattachée à une parcelle forestière d'une autre propriété : refus | foret_app / ORG_A (manager) | `INSERT INTO core.management_unit (organization_id, property_id, forest_parcel_id, code) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '33000000-0000-0000-0000-0000000000a2', 'X')` | ERROR 23503 | ERROR 23503 | PASS |
| L09 | Lien UG ↔ parcelle cadastrale d'une autre propriété : refus | foret_app / ORG_A (manager) | `INSERT INTO core.mu_cadastral_link (organization_id, property_id, management_unit_id, cadastral_parcel_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '34000000-0000-0000-0000-0000000000a2', '32000000-0000-0000-0000-0000000000a2')` | ERROR 23503 | ERROR 23503 | PASS |
| L10 | Lien vers la parcelle cadastrale de B : refus | foret_app / ORG_A (manager) | `INSERT INTO core.mu_cadastral_link (organization_id, property_id, management_unit_id, cadastral_parcel_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '34000000-0000-0000-0000-0000000000a2', '32000000-0000-0000-0000-0000000000b1')` | ERROR 23503 | ERROR 23503 | PASS |
| L11 | Période de PSG incohérente refusée | foret_app / ORG_A (manager) | `UPDATE core.property SET psg_end = '2020-01-01' WHERE id = '30000000-0000-0000-0000-0000000000a1'` | ERROR 23514 | ERROR 23514 | PASS |
| L12 | Surface déclarée négative refusée | foret_app / ORG_A (manager) | `UPDATE core.management_unit SET area_declared_ha = -1 WHERE code = '1a'` | ERROR 23514 | ERROR 23514 | PASS |
| L13 | Quote-part de propriété > 1 refusée | foret_app / ORG_A (manager) | `INSERT INTO core.property_owner (organization_id, property_id, owner_id, ownership_right, share) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a2', '31000000-0000-0000-0000-0000000000a1', 'joint_share', 1.5)` | ERROR 23514 | ERROR 23514 | PASS |
| L14 | Rattacher un élément de A à une propriété de B : refus | foret_app / ORG_A (manager) | `INSERT INTO core.forest_parcel (organization_id, property_id, code) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000b1', 'X')` | ERROR 23503 | ERROR 23503 | PASS |
| L15 | Contrôle des surfaces déclarées : Σ UG − surface PSG = 45 − 50 = −5 ha (aucun verdict) | foret_app / ORG_A (manager) | `SELECT sum_mu_declared_ha \|\| '/' \|\| area_psg_declared_ha \|\| '/' \|\| mu_minus_psg_ha FROM core.property_declared_area_gap WHERE property_id = '30000000-0000-0000-0000-0000000000a1'` | 45.0000/50.0000/-5.0000 | 45.0000/50.0000/-5.0000 | PASS |
| L16 | Contrôle des surfaces déclarées : Σ cadastre (25 ha) − surface cadastrale déclarée (60 ha) | foret_app / ORG_A (manager) | `SELECT round(cadastral_sum_minus_declared_ha, 4)::text FROM core.property_declared_area_gap WHERE property_id = '30000000-0000-0000-0000-0000000000a1'` | -35.0000 | -35.0000 | PASS |
| L17 | Audit : création de la propriété journalisée | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM audit.audit_event WHERE table_name = 'property' AND operation = 'INSERT' AND row_id = '30000000-0000-0000-0000-0000000000a1'` | 1 | 1 | PASS |
| L18 | Collaboratrice sans accès accordé : aucune propriété visible | foret_app / ORG_A (collaborator) | `SELECT count(*)::text FROM core.property` | 0 | 0 | PASS |
| L19 | Collaboratrice : données personnelles des propriétaires invisibles | foret_app / ORG_A (collaborator) | `SELECT count(*)::text FROM core.owner_private` | 0 | 0 | PASS |
| L20 | Collaboratrice : ne peut pas s'accorder un accès | foret_app / ORG_A (collaborator) | `INSERT INTO core.property_access (organization_id, property_id, membership_id, level) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', id, 'write' FROM core.membership WHERE user_id = '00000000-0000-0000-0000-0000000000a3'` | ERROR 42501 | ERROR 42501 | PASS |
| L21 | Collaboratrice : ne peut pas créer de propriété | foret_app / ORG_A (collaborator) | `INSERT INTO core.property (organization_id, name) VALUES ('00000000-0000-0000-0000-0000000000a1', 'X')` | ERROR 42501 | ERROR 42501 | PASS |
| L22 | Collaboratrice avec accès en écriture à A1 : voit A1 seulement | foret_app / ORG_A (collaborator) | `SELECT string_agg(name, ',') FROM core.property` | Propriété A1 | Propriété A1 | PASS |
| L23 | Collaboratrice : voit les UG de A1 seulement | foret_app / ORG_A (collaborator) | `SELECT string_agg(code, ',' ORDER BY code) FROM core.management_unit` | 1a,1b | 1a,1b | PASS |
| L24 | Collaboratrice : peut créer une UG sur A1 | foret_app / ORG_A (collaborator) | `WITH i AS (INSERT INTO core.management_unit (organization_id, property_id, forest_parcel_id, code) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '33000000-0000-0000-0000-0000000000a1', '1c') RETURNING 1) SELECT count(*)::text FROM i` | 1 | 1 | PASS |
| L25 | Collaboratrice : ne peut pas écrire sur A2 (pas d'accès) | foret_app / ORG_A (collaborator) | `INSERT INTO core.forest_parcel (organization_id, property_id, code) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a2', '2')` | ERROR 42501 | ERROR 42501 | PASS |
| L26 | Collaboratrice : voit le nom du propriétaire de A1, pas ses données personnelles | foret_app / ORG_A (collaborator) | `SELECT (SELECT count(*) FROM core.owner) \|\| '/' \|\| (SELECT count(*) FROM core.owner_private)` | 1/0 | 1/0 | PASS |
| L27 | Lecture seule avec accès en lecture à A1 : lecture permise | foret_app / ORG_A (read_only) | `SELECT count(*)::text FROM core.management_unit` | 2 | 2 | PASS |
| L28 | Lecture seule : écriture refusée même avec accès | foret_app / ORG_A (read_only) | `INSERT INTO core.management_unit (organization_id, property_id, forest_parcel_id, code) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '33000000-0000-0000-0000-0000000000a1', '1d')` | ERROR 42501 | ERROR 42501 | PASS |
| L29 | B ne voit que sa propriété | foret_app / ORG_B (manager) | `SELECT string_agg(name, ',') FROM core.property` | Propriété B1 | Propriété B1 | PASS |
| L30 | B ne voit aucun propriétaire de A | foret_app / ORG_B (manager) | `SELECT (SELECT count(*) FROM core.owner) \|\| '/' \|\| (SELECT count(*) FROM core.owner_private)` | 0/0 | 0/0 | PASS |
| L31 | B ne peut pas modifier une UG de A | foret_app / ORG_B (manager) | `WITH u AS (UPDATE core.management_unit SET code = 'x' WHERE property_id = '30000000-0000-0000-0000-0000000000a1' RETURNING 1) SELECT count(*)::text FROM u` | 0 | 0 | PASS |
| L32 | B ne peut pas accorder à son membre un accès à une propriété de A | foret_app / ORG_B (manager) | `INSERT INTO core.property_access (organization_id, property_id, membership_id, level) SELECT '00000000-0000-0000-0000-0000000000b1', '30000000-0000-0000-0000-0000000000a1', id, 'read' FROM core.membership WHERE user_id = '00000000-0000-0000-0000-0000000000b3'` | ERROR 23503 | ERROR 23503 | PASS |
| V01 | Parcelle cadastrale sans INSEE ni préfixe acceptée si la commune est nommée (rien n'est inventé) | foret_app / ORG_A (manager) | `SELECT coalesce(insee_code, '∅') \|\| '/' \|\| coalesce(prefix, '∅') \|\| '/' \|\| commune_name FROM core.cadastral_parcel WHERE id = '35000000-0000-0000-0000-0000000000a1'` | ∅/∅/Commune test | ∅/∅/Commune test | PASS |
| V02 | Parcelle cadastrale sans INSEE ni commune refusée | foret_app / ORG_A (manager) | `INSERT INTO core.cadastral_parcel (organization_id, property_id, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'H', '5', 'test')` | ERROR 23514 | ERROR 23514 | PASS |
| V03 | Même référence (commune, section, numéro) en double refusée | foret_app / ORG_A (manager) | `INSERT INTO core.cadastral_parcel (organization_id, property_id, commune_name, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a2', 'COMMUNE TEST', 'H', '4', 'test')` | ERROR 23505 | ERROR 23505 | PASS |
| V04 | Géométrie absente par défaut, explicitement | foret_app / ORG_A (manager) | `SELECT string_agg(DISTINCT geometry_status, ',') FROM core.cadastral_parcel` | absent | absent | PASS |
| V05 | Statut de géométrie inconnu refusé | foret_app / ORG_A (manager) | `UPDATE core.forest_parcel SET geometry_status = 'approximate' WHERE id = '33000000-0000-0000-0000-0000000000a1'` | ERROR 23514 | ERROR 23514 | PASS |
| V06 | Lien parcelle forestière ↔ cadastre entre deux propriétés refusé | foret_app / ORG_A (manager) | `INSERT INTO core.forest_parcel_cadastral_link (organization_id, property_id, forest_parcel_id, cadastral_parcel_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '33000000-0000-0000-0000-0000000000a1', '32000000-0000-0000-0000-0000000000a2')` | ERROR 23503 | ERROR 23503 | PASS |
| V07 | Provenance sans document source refusée | foret_app / ORG_A (manager) | `INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, locator, method) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'property', gen_random_uuid(), 'name', 'x', 'manual_transcription')` | ERROR 23514 | ERROR 23514 | PASS |
| V08 | Parcelles cadastrales non rattachées à une parcelle forestière listées | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM core.cadastral_parcel_unassigned WHERE property_id = '30000000-0000-0000-0000-0000000000a1'` | 1 | 1 | PASS |
| V09 | B ne voit ni la provenance, ni les constats, ni les liens de A | foret_app / ORG_B (manager) | `SELECT (SELECT count(*) FROM core.data_provenance) \|\| '/' \|\| (SELECT count(*) FROM core.reconstruction_finding) \|\| '/' \|\| (SELECT count(*) FROM core.forest_parcel_cadastral_link)` | 0/0/0 | 0/0/0 | PASS |
| U01 | Code INSEE au mauvais format refusé | foret_app / ORG_A (manager) | `SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune test', '7142', 'vérifié')` | ERROR 22023 | ERROR 22023 | PASS |
| U02 | Code INSEE hors du département de la propriété refusé | foret_app / ORG_A (manager) | `SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune test', '21426', 'vérifié')` | ERROR 22023 | ERROR 22023 | PASS |
| U03 | Déclaration vide refusée | foret_app / ORG_A (manager) | `SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune test', '71426', '  ')` | ERROR 22023 | ERROR 22023 | PASS |
| U04 | Commune sans parcelle dans la propriété refusée | foret_app / ORG_A (manager) | `SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune inconnue', '71426', 'vérifié')` | ERROR P0002 | ERROR P0002 | PASS |
| U05 | Renseignement d'une commune nommée (casse du nom ignorée) : 2 parcelles | foret_app / ORG_A (manager) | `SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'COMMUNE TEST', '71426', 'Codes vérifiés par l''utilisateur')::text` | 2 | 2 | PASS |
| U05b | Toutes les parcelles de la commune portent le code | foret_app / ORG_A (manager) | `SELECT string_agg(coalesce(insee_code, '∅'), ',' ORDER BY number) FROM core.cadastral_parcel WHERE commune_name = 'Commune test'` | 71426,71426 | 71426,71426 | PASS |
| U06 | Préfixe non touché | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM core.cadastral_parcel WHERE commune_name = 'Commune test' AND prefix IS NOT NULL` | 0 | 0 | PASS |
| U07 | Provenance user_statement par parcelle : sans pièce, déclaration et auteur conservés | foret_app / ORG_A (manager) | `SELECT count(*)::text \|\| '/' \|\| bool_and(source_attachment_id IS NULL AND excerpt = 'Codes vérifiés par l''utilisateur' AND recorded_by = app.current_user_id() AND value_text = '71426') FROM core.data_provenance WHERE field_name = 'insee_code' AND method = 'user_statement'` | 2/true | 2/true | PASS |
| U08 | Constat INSEE toujours ouvert tant qu'une commune reste sans code | foret_app / ORG_A (manager) | `SELECT status FROM core.reconstruction_finding WHERE id = '37000000-0000-0000-0000-0000000000a1'` | open | open | PASS |
| U09 | Code différent pour une commune déjà renseignée refusé | foret_app / ORG_A (manager) | `SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune test', '71115', 'vérifié')` | ERROR 23514 | ERROR 23514 | PASS |
| U10 | Reconfirmer le même code ne crée rien | foret_app / ORG_A (manager) | `SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune test', '71426', 'vérifié')::text` | 0 | 0 | PASS |
| U11 | Dernière commune renseignée : 1 parcelle | foret_app / ORG_A (manager) | `SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Autre commune', '71115', 'vérifié')::text` | 1 | 1 | PASS |
| U11b | Plus aucune parcelle sans INSEE : constat résolu avec note, date et auteur | foret_app / ORG_A (manager) | `SELECT status \|\| '/' \|\| (resolution_note IS NOT NULL AND resolved_at IS NOT NULL AND resolved_by = app.current_user_id()) FROM core.reconstruction_finding WHERE id = '37000000-0000-0000-0000-0000000000a1'` | resolved/true | resolved/true | PASS |
| U12 | Provenance user_statement sans déclaration refusée | foret_app / ORG_A (manager) | `INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, locator, method, recorded_by) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'property', gen_random_uuid(), 'name', 'x', 'user_statement', app.current_user_id())` | ERROR 23514 | ERROR 23514 | PASS |
| U13 | Constat clos sans note de résolution refusé | foret_app / ORG_A (manager) | `UPDATE core.reconstruction_finding SET status = 'accepted', resolution_note = NULL, resolved_at = NULL, resolved_by = NULL WHERE id = '37000000-0000-0000-0000-0000000000a1'` | ERROR 23514 | ERROR 23514 | PASS |
| U14 | Changements audités (parcelles et constat) | foret_app / ORG_A (manager) | `SELECT (count(*) FILTER (WHERE table_name = 'cadastral_parcel' AND operation = 'UPDATE') >= 3 AND count(*) FILTER (WHERE table_name = 'reconstruction_finding' AND operation = 'UPDATE') >= 1)::text FROM audit.audit_event WHERE actor_user_id = app.current_user_id()` | true | true | PASS |
| U15 | B ne peut pas renseigner l'INSEE d'une propriété de A | foret_app / ORG_B (manager) | `SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune test', '71426', 'vérifié')` | ERROR 42501 | ERROR 42501 | PASS |
| RF01 | L'application ne crée pas de référentiel de portée plateforme | foret_app / ORG_A (manager) | `INSERT INTO ref.dbh_class_scheme (organization_id, scope, code, version, label) VALUES (NULL, 'platform', 'X', 1, 'x')` | ERROR 42501 | ERROR 42501 | PASS |
| RF03 | Version créée directement ACTIVE refusée (création en DRAFT puis activation) | foret_app / ORG_A (manager) | `INSERT INTO ref.dbh_class_scheme (organization_id, scope, code, version, label, status) VALUES ('00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'ACTIVE')` | ERROR 23514 | ERROR 23514 | PASS |
| RF04 | Activation sans source refusée | foret_app / ORG_A (manager) | `UPDATE ref.inventory_protocol_version SET status = 'ACTIVE' WHERE id = '42000001-0000-0000-0000-000000000004'` | ERROR 23514 | ERROR 23514 | PASS |
| RF05 | Activation : content_hash calculé (64 hex) ; DRAFT : pas de hash | foret_app / ORG_A (manager) | `SELECT (SELECT content_hash ~ '^[0-9a-f]{64}$' FROM ref.inventory_protocol_version WHERE id = '42000001-0000-0000-0000-000000000001') \|\| '/' \|\| (SELECT content_hash IS NULL FROM ref.inventory_protocol_version WHERE id = '42000001-0000-0000-0000-000000000004')` | true/true | true/true | PASS |
| RF06 | Version ACTIVE figée : modification du contenu refusée | foret_app / ORG_A (manager) | `UPDATE ref.inventory_protocol_version SET slope_correction = 'none' WHERE id = '42000001-0000-0000-0000-000000000001'` | ERROR 23514 | ERROR 23514 | PASS |
| RF07 | Version ACTIVE : suppression refusée | foret_app / ORG_A (manager) | `DELETE FROM ref.inventory_protocol_version WHERE id = '42000001-0000-0000-0000-000000000002'` | ERROR 23514 | ERROR 23514 | PASS |
| RF08 | Classe ajoutée à un schéma ACTIVE refusée | foret_app / ORG_A (manager) | `INSERT INTO ref.dbh_class (scheme_id, label_as_written, sort_order) VALUES ('41000000-0000-0000-0000-000000000001', '25', 4)` | ERROR 23514 | ERROR 23514 | PASS |
| RF09 | Décision ajoutée à une version de protocole ACTIVE refusée | foret_app / ORG_A (manager) | `INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note) VALUES ('42000001-0000-0000-0000-000000000002', 'empty_cell_semantics', 'zero', 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| RF10 | Décision de version : auteur = utilisateur du contexte (alice) | foret_app / ORG_A (manager) | `SELECT decided_by::text FROM ref.protocol_version_decision WHERE protocol_version_id = '42000001-0000-0000-0000-000000000001'` | 00000000-0000-0000-0000-0000000000a2 | 00000000-0000-0000-0000-0000000000a2 | PASS |
| RF11 | Mode class_tally sans schéma de classes refusé | foret_app / ORG_A (manager) | `INSERT INTO ref.inventory_protocol_version (protocol_id, organization_id, scope, code, version, documentation_status, measurement_mode, sampling_method, height_measurement, slope_correction, area_fraction_semantics) VALUES ('42000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_PROTO', 9, 'unknown', 'class_tally', 'unknown', 'unknown', 'unknown', 'unknow…` | ERROR 23514 | ERROR 23514 | PASS |
| RF12 | ACTIVE → ARCHIVED permis | foret_app / ORG_A (manager) | `WITH u AS (UPDATE ref.estimator_definition SET status = 'ARCHIVED' WHERE id = '43000000-0000-0000-0000-000000000001' RETURNING status, archived_at IS NOT NULL AS a) SELECT status \|\| '/' \|\| a FROM u` | ARCHIVED/true | ARCHIVED/true | PASS |
| RF13 | Tarif ACTIVE sans test de référence refusé | foret_app / ORG_A (manager) | `UPDATE ref.volume_tariff_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"x"}' WHERE id = '4b000001-0000-0000-0000-000000000001'` | ERROR 23514 | ERROR 23514 | PASS |
| RF13b | Tarif portant une essence absente du référentiel refusé | foret_app / ORG_A (manager) | `INSERT INTO ref.volume_tariff_version (tariff_id, organization_id, scope, code, version, required_inputs, formula, output_unit, volume_kind, validity_domain, species_scope, geographic_scope) VALUES ('4b000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_TAR', 2, '[{"name":"d"}]', '{}', 'm3', 'bole', '{}', ARRAY['essence_inventee'], '{"kind":"national"}')` | ERROR 23503 | ERROR 23503 | PASS |
| RF02 | Portée « organization » sans organisation refusée par la contrainte | foret_owner / aucun | `INSERT INTO ref.dbh_class_scheme (organization_id, scope, code, version, label) VALUES (NULL, 'organization', 'X', 1, 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| RF02b | Portée « platform » avec organisation refusée par la contrainte | foret_owner / aucun | `INSERT INTO ref.dbh_class_scheme (organization_id, scope, code, version, label) VALUES ('00000000-0000-0000-0000-0000000000a1', 'platform', 'X', 1, 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| RF14 | Diamètre représentatif hors des bornes de sa classe refusé | foret_app / ORG_A (manager) | `INSERT INTO ref.dbh_class_convention_value (convention_id, dbh_class_id, min_cm, max_cm, representative_dbh_cm) VALUES ('41100000-0000-0000-0000-000000000001', '41000001-0000-0000-0000-000000000020', 17.5, 22.5, 25)` | ERROR 23514 | ERROR 23514 | PASS |
| RF15 | Classe d'un autre schéma dans la convention refusée | foret_app / ORG_A (manager) | `INSERT INTO ref.dbh_class_convention_value (convention_id, dbh_class_id, min_cm, max_cm, representative_dbh_cm) VALUES ('41100000-0000-0000-0000-000000000001', '41000002-0000-0000-0000-000000000005', 2.5, 7.5, 5)` | ERROR 23514 | ERROR 23514 | PASS |
| RF16 | Convention incomplète (classe 20 sans valeur) : activation refusée | foret_app / ORG_A (manager) | `UPDATE ref.dbh_class_convention SET status = 'ACTIVE', validation_note = 'validée' WHERE id = '41100000-0000-0000-0000-000000000001'` | ERROR 23514 | ERROR 23514 | PASS |
| RF17 | Bornes chevauchantes (15 : 12,5–17,5 ; 20 : 17–22,5) : activation refusée | foret_app / ORG_A (manager) | `UPDATE ref.dbh_class_convention SET status = 'ACTIVE', validation_note = 'validée' WHERE id = '41100000-0000-0000-0000-000000000001'` | ERROR 23514 | ERROR 23514 | PASS |
| RF18 | Activation sans note de validation humaine refusée | foret_app / ORG_A (manager) | `UPDATE ref.dbh_class_convention SET status = 'ACTIVE' WHERE id = '41100000-0000-0000-0000-000000000001'` | ERROR 23514 | ERROR 23514 | PASS |
| RF19 | Convention complète validée : ACTIVE, validée par alice, hash présent | foret_app / ORG_A (manager) | `WITH u AS (UPDATE ref.dbh_class_convention SET status = 'ACTIVE', validation_note = 'Convention confirmée (test)' WHERE id = '41100000-0000-0000-0000-000000000002' RETURNING status, validated_by, content_hash) SELECT status \|\| '/' \|\| validated_by \|\| '/' \|\| (content_hash ~ '^[0-9a-f]{64}$') FROM u` | ACTIVE/00000000-0000-0000-0000-0000000000a2/true | ACTIVE/00000000-0000-0000-0000-0000000000a2/true | PASS |
| RF20 | B ne voit aucun référentiel d'organisation de A | foret_app / ORG_B (manager) | `SELECT (SELECT count(*) FROM ref.dbh_class_scheme) + (SELECT count(*) FROM ref.dbh_class) + (SELECT count(*) FROM ref.inventory_protocol_version) + (SELECT count(*) FROM ref.dbh_class_convention)` | 0 | 0 | PASS |
| RF21 | B ne peut pas utiliser le protocole de A pour sa campagne | foret_app / ORG_B (manager) | `INSERT INTO inv.inventory_campaign (organization_id, property_id, code, label, primary_protocol_version_id) VALUES ('00000000-0000-0000-0000-0000000000b1', '30000000-0000-0000-0000-0000000000b1', 'X', 'x', '42000001-0000-0000-0000-000000000001')` | ERROR 23503 | ERROR 23503 | PASS |
| RF22 | Un référentiel plateforme est visible de B | foret_app / ORG_B (manager) | `SELECT count(*)::text FROM ref.hdom_definition WHERE id = '48000000-0000-0000-0000-000000000001'` | 1 | 1 | PASS |
| RF23 | Un référentiel plateforme n'est pas modifiable par l'application (aucune ligne atteinte) | foret_app / ORG_B (manager) | `WITH u AS (UPDATE ref.hdom_definition SET status = 'ARCHIVED' WHERE id = '48000000-0000-0000-0000-000000000001' RETURNING 1) SELECT count(*)::text FROM u` | 0 | 0 | PASS |
| IN01 | Placette rattachée à une version de protocole DRAFT refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 2, '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-000…` | ERROR 23514 | ERROR 23514 | PASS |
| IN02 | Comptage dans une classe absente du schéma du protocole de la placette (grille 5 vs classe 15) refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.tally (organization_id, property_id, plot_revision_id, species_label_id, dbh_class_id, stem_count, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000002', '46000000-0000-0000-0000-000000000003', '41000001-0000-0000-0000-000000000015', 1, 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| IN03 | Même libellé de classe « 10 » accepté dans la grille 5 de la placette 2 (protocole par placette) | foret_app / ORG_A (manager) | `WITH i AS (INSERT INTO inv.tally (organization_id, property_id, plot_revision_id, species_label_id, dbh_class_id, stem_count, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000002', '46000000-0000-0000-0000-000000000003', '41000002-0000-0000-0000-000000000010', 4, 'Feuille2!B11') RETURNING stem_count) SELECT st…` | 4 | 4 | PASS |
| IN04 | Comptage dans une colonne non imprimée sur la fiche refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.tally (organization_id, property_id, plot_revision_id, species_label_id, dbh_class_id, stem_count, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000002', '46000000-0000-0000-0000-000000000001', '41000002-0000-0000-0000-000000000005', 1, 'x')` | ERROR 23503 | ERROR 23503 | PASS |
| IN05 | Comptage négatif refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.tally (organization_id, property_id, plot_revision_id, species_label_id, dbh_class_id, stem_count, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000002', '46000000-0000-0000-0000-000000000003', '41000002-0000-0000-0000-000000000005', -1, 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| IN06 | Mesure arbre par arbre sur une placette en mode class_tally refusée (aucun faux arbre) | foret_app / ORG_A (manager) | `INSERT INTO inv.tree_measurement (organization_id, property_id, plot_revision_id, species_label_id, dbh_cm, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000002', '46000000-0000-0000-0000-000000000003', 12.3, 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| IN07 | Mesure arbre par arbre complète acceptée en mode individual_tree | foret_app / ORG_A (manager) | `WITH i AS (INSERT INTO inv.tree_measurement (organization_id, property_id, plot_revision_id, species_label_id, tree_ref_as_written, dbh_cm, dbh_measure_height_m, total_height_m, state_as_written, quality_as_written, distance_m, azimuth_value, azimuth_unit, extra_variables, source_locator)     VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-000…` | 34.50/gon | 34.50/gon | PASS |
| IN08 | Colonne de fiche de comptage sur une placette en mode individual_tree refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.plot_column (organization_id, property_id, plot_revision_id, species_label_id, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000003', '46000000-0000-0000-0000-000000000003', 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| IN09 | Arbre sans aucune mesure refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.tree_measurement (organization_id, property_id, plot_revision_id, species_label_id, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000003', '46000000-0000-0000-0000-000000000003', 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| IN10 | Azimut en degrés ≥ 360 refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.tree_measurement (organization_id, property_id, plot_revision_id, species_label_id, dbh_cm, azimuth_value, azimuth_unit, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000003', '46000000-0000-0000-0000-000000000003', 20, 365, 'deg', 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| IN11 | Brut immuable : modification d'un comptage refusée | foret_app / ORG_A (manager) | `UPDATE inv.tally SET stem_count = 5 WHERE plot_revision_id = '45000001-0000-0000-0000-000000000001'` | ERROR 42501 | ERROR 42501 | PASS |
| IN12 | Brut immuable : suppression d'une révision refusée | foret_app / ORG_A (manager) | `DELETE FROM inv.plot_revision WHERE id = '45000001-0000-0000-0000-000000000001'` | ERROR 42501 | ERROR 42501 | PASS |
| IN13 | Brut immuable : modification d'une valeur historique refusée | foret_app / ORG_A (manager) | `UPDATE inv.historical_value SET value = 0.1` | ERROR 42501 | ERROR 42501 | PASS |
| IN14 | Ligne ajoutée à un lot validé refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.plot_column (organization_id, property_id, plot_revision_id, species_label_id, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000001', '46000000-0000-0000-0000-000000000003', 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| IN15 | Lot validé figé (retour à in_progress refusé) | foret_app / ORG_A (manager) | `UPDATE inv.import_batch SET status = 'in_progress', committed_at = NULL WHERE id = '44000001-0000-0000-0000-000000000001'` | ERROR 42501 | ERROR 42501 | PASS |
| IN16 | Protocole incohérent avec la strate citée comme source refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, stratum_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 2, '45000001-…` | ERROR 23514 | ERROR 23514 | PASS |
| IN17 | Position déclarée connue sans géométrie refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, protocol_version_id, protocol_basis, position_status, position_source, position_method, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000…` | ERROR 23514 | ERROR 23514 | PASS |
| IN18 | Révision 2 sans motif refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 2, '45000001-0000-0000-0000-000000000002',…` | ERROR 23514 | ERROR 23514 | PASS |
| IN19 | Révision remplaçant celle d'une autre placette refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 2, '45000001-0000-0000-00…` | ERROR 23514 | ERROR 23514 | PASS |
| IN20 | Deuxième révision 1 pour la même placette refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 1, '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-000…` | ERROR 23505 | ERROR 23505 | PASS |
| IN21 | Révision 2 active, révision 1 conservée | foret_app / ORG_A (manager) | `SELECT (SELECT string_agg(revision_no::text, ',') FROM inv.plot_active_revision WHERE plot_id = '45000000-0000-0000-0000-000000000002') \|\| '/' \|\| (SELECT count(*) FROM inv.plot_revision WHERE plot_id = '45000000-0000-0000-0000-000000000002')` | 2/2 | 2/2 | PASS |
| IN22 | Branche : une seconde révision remplaçant la même révision refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 2, '45000001-0000-0000-00…` | ERROR 23505 | ERROR 23505 | PASS |
| IN23 | Exactement une révision active par placette | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM (SELECT plot_id FROM inv.plot_active_revision GROUP BY plot_id HAVING count(*) <> 1) t` | 0 | 0 | PASS |
| AS01 | Hypothèse ambiguë « parcelle forestière 1 ou 2 » : un groupe, deux cibles | foret_app / ORG_A (manager) | `WITH g AS (INSERT INTO inv.assignment_group (id, organization_id, property_id, plot_id, level, status, basis, rule_code, import_batch_id) VALUES ('49000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'ambiguous', 'deduced', 'CADASTRE_X_STAND_TYPE', '44000001-0000-0000-0000-000…` | 2 | 2 | PASS |
| AS02 | Hypothèse ambiguë avec une seule cible refusée | foret_app / ORG_A (manager) | `WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'ambiguous', 'deduced') RETURNING id, organization_id, property_id)    INSERT INTO inv.assignment_target (organization_id, property_id, group_id, for…` | ERROR 23514 | ERROR 23514 | PASS |
| AS03 | Candidat avec deux cibles refusé | foret_app / ORG_A (manager) | `WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'candidate', 'deduced') RETURNING id, organization_id, property_id)    INSERT INTO inv.assignment_target (organization_id, property_id, group_id, for…` | ERROR 23514 | ERROR 23514 | PASS |
| AS04 | Statut « unknown » avec une cible refusé | foret_app / ORG_A (manager) | `WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'cadastral_parcel', 'unknown', 'written_on_sheet') RETURNING id, organization_id, property_id)    INSERT INTO inv.assignment_target (organization_id, property_id, gro…` | ERROR 23514 | ERROR 23514 | PASS |
| AS05 | Statut « unknown » sans cible accepté | foret_app / ORG_A (manager) | `WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis, import_batch_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'cadastral_parcel', 'unknown', 'written_on_sheet', '44000001-0000-0000-0000-000000000002') RETURNING status) SELECT status FROM g` | unknown | unknown | PASS |
| AS06 | Cible d'un autre niveau que le groupe refusée (UG dans un groupe « parcelle forestière ») | foret_app / ORG_A (manager) | `WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'candidate', 'deduced') RETURNING id, organization_id, property_id)    INSERT INTO inv.assignment_target (organization_id, property_id, group_id, man…` | ERROR 23514 | ERROR 23514 | PASS |
| AS07 | Deux hypothèses candidates contradictoires (strate → type déclaré) coexistent | foret_app / ORG_A (manager) | `WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, stratum_id, level, status, basis, import_batch_id) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000002-0000-0000-0000-000000000001', 'declared_stand', 'candidate', 'deduced', '44000001-0000-0000-0000-000000000002' FROM generate_series(1, 2) RETURNING id, organization_id, property…` | 2 | 2 | PASS |
| AS08 | Un import ne crée jamais de rattachement confirmé | foret_app / ORG_A (manager) | `WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis, decision_note, import_batch_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'confirmed', 'human_decision', 'x', '44000001-0000-0000-0000-000000000002') RETURNING id, organization_id, property_i…` | ERROR 23514 | ERROR 23514 | PASS |
| AS09 | Confirmation sans note refusée | foret_app / ORG_A (manager) | `WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'confirmed', 'human_decision') RETURNING id, organization_id, property_id)    INSERT INTO inv.assignment_target (organization_id, property_id, group_…` | ERROR 23514 | ERROR 23514 | PASS |
| AS10 | Confirmation humaine : auteur imposé (alice même si un autre est fourni), une cible | foret_app / ORG_A (manager) | `WITH g AS (INSERT INTO inv.assignment_group (id, organization_id, property_id, plot_id, level, status, basis, decision_note, decided_by) VALUES ('49000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'confirmed', 'human_decision', 'Vérifié sur le terrain (test)', '00000000-0000…` | 00000000-0000-0000-0000-0000000000a2 | 00000000-0000-0000-0000-0000000000a2 | PASS |
| AS11 | La confirmation clôt l'hypothèse ambiguë (conservée, superseded_at renseigné) | foret_app / ORG_A (manager) | `SELECT (superseded_at IS NOT NULL)::text FROM inv.assignment_group WHERE id = '49000000-0000-0000-0000-000000000001'` | true | true | PASS |
| AS12 | Seconde confirmation active pour la même placette et le même niveau refusée | foret_app / ORG_A (manager) | `WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis, decision_note) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'confirmed', 'human_decision', 'x') RETURNING id, organization_id, property_id)    INSERT INTO inv.assignment_target (organization_id,…` | ERROR 23505 | ERROR 23505 | PASS |
| AS13 | Groupe figé : changement de statut refusé | foret_app / ORG_A (manager) | `UPDATE inv.assignment_group SET status = 'candidate' WHERE id = '49000000-0000-0000-0000-000000000001'` | ERROR 42501 | ERROR 42501 | PASS |
| AS14 | Groupe rattaché à la fois à une placette et à une strate refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, stratum_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', '44000002-0000-0000-0000-000000000001', 'forest_parcel', 'unknown', 'deduced')` | ERROR 23514 | ERROR 23514 | PASS |
| SL01 | « Douglas sec » : deux interprétations candidates séparées (essence, état) | foret_app / ORG_A (manager) | `WITH i AS (INSERT INTO inv.species_label_interpretation (organization_id, species_label_id, aspect, species_code, stem_state, status, basis) VALUES      ('00000000-0000-0000-0000-0000000000a1', '46000000-0000-0000-0000-000000000002', 'species', 'pseudotsuga_menziesii', NULL, 'candidate', 'deduced'),      ('00000000-0000-0000-0000-0000000000a1', '46000000-0000-0000-0000-000000000002', 'stem_state',…` | species,stem_state | species,stem_state | PASS |
| SL02 | Interprétation « essence » portant un état refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.species_label_interpretation (organization_id, species_label_id, aspect, species_code, stem_state, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '46000000-0000-0000-0000-000000000002', 'species', 'pseudotsuga_menziesii', 'dead_standing', 'candidate', 'deduced')` | ERROR 23514 | ERROR 23514 | PASS |
| SL03 | Interprétation confirmée sans décision humaine refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.species_label_interpretation (organization_id, species_label_id, aspect, species_code, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '46000000-0000-0000-0000-000000000001', 'species', 'pseudotsuga_menziesii', 'confirmed', 'deduced')` | ERROR 23514 | ERROR 23514 | PASS |
| SL04 | Essence absente du référentiel refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.species_label_interpretation (organization_id, species_label_id, aspect, species_code, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '46000000-0000-0000-0000-000000000001', 'species', 'genre_inconnu', 'candidate', 'deduced')` | ERROR 23503 | ERROR 23503 | PASS |
| SL05 | Libellé brut immuable | foret_app / ORG_A (manager) | `UPDATE inv.species_label SET label_as_written = 'Douglas' WHERE id = '46000000-0000-0000-0000-000000000001'` | ERROR 42501 | ERROR 42501 | PASS |
| PD01 | Exclusion d'une placette : décision humaine, auteur imposé | foret_app / ORG_A (manager) | `WITH d AS (INSERT INTO inv.plot_calculation_decision (organization_id, property_id, plot_id, decision, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000001', 'exclude', 'Résultats à déduire (test)') RETURNING decided_by) SELECT decided_by::text FROM d` | 00000000-0000-0000-0000-0000000000a2 | 00000000-0000-0000-0000-0000000000a2 | PASS |
| PD02 | Deux décisions actives pour la même placette refusées | foret_app / ORG_A (manager) | `INSERT INTO inv.plot_calculation_decision (organization_id, property_id, plot_id, decision, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000001', 'include', 'x')` | ERROR 23505 | ERROR 23505 | PASS |
| HV01 | Valeur historique à la fois placette et strate refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.historical_value (organization_id, property_id, campaign_id, plot_id, stratum_id, metric_code, value, source_locator, import_batch_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', '44000002-0000-0000-0000-000000000001', 'stem_count', 1, 'x', '44000001-0000-0000…` | ERROR 23514 | ERROR 23514 | PASS |
| DS01 | Description déclarée et chiffre cité conservés tels qu'écrits (qualifié « approx ») | foret_app / ORG_A (manager) | `SELECT d.label_as_written \|\| ' \| ' \|\| v.quantity_as_written \|\| ' \| ' \|\| v.qualifier FROM core.declared_stand_description d JOIN core.declared_stand_value v ON v.description_id = d.id WHERE d.id = '47000000-0000-0000-0000-000000000001'` | Futaie adulte (test) \| ≈ 115 tiges/ha \| approx | Futaie adulte (test) \| ≈ 115 tiges/ha \| approx | PASS |
| CR01 | Exécution dont le hash ne correspond pas au document canonique refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_run (organization_id, property_id, campaign_id, engine_version, hash_spec_version, inputs_canonical, inputs_hash, provenance_snapshot, requested) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'test-1', 'inputs-v1', '{"spec":"inputs-v1"}', repeat('0', 64), '{}', '{}')` | ERROR 23514 | ERROR 23514 | PASS |
| CR02 | Hash vérifié en base : SHA-256 du document canonique | foret_app / ORG_A (manager) | `SELECT inputs_hash FROM inv.computation_run WHERE id = '4a000000-0000-0000-0000-000000000001'` | caa7bae2d57152a3ce5f5955d812e803bfa2be3e8b6f193b875795df7978b02f | caa7bae2d57152a3ce5f5955d812e803bfa2be3e8b6f193b875795df7978b02f | PASS |
| CR03 | Exécution immuable | foret_app / ORG_A (manager) | `UPDATE inv.computation_run SET engine_version = 'x'` | ERROR 42501 | ERROR 42501 | PASS |
| CR04 | Exécution utilisant une convention de classes non ACTIVE refusée (aucune n'existe en DRAFT : identifiant inconnu) | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_run (organization_id, property_id, campaign_id, engine_version, hash_spec_version, inputs_canonical, inputs_hash, provenance_snapshot, requested, dbh_class_convention_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'test-1', 'inputs-v1', '{"spec":"inputs-v1"}', encode(sha256(convert_to('…` | ERROR 23503 | ERROR 23503 | PASS |
| CR05 | G/ha calculé sans convention de classes ACTIVE refusé (DBH_CLASS_CONVENTION_NOT_VALIDATED) | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, metric_code, status, value, unit, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '45000001-0000-0000-0000-000000000001', 'g_ha', 'COMPUTED', 1.…` | ERROR 23514 | ERROR 23514 | PASS |
| CR06 | G/ha NOT_COMPUTABLE avec motif accepté | foret_app / ORG_A (manager) | `WITH r AS (INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, metric_code, status, reason_code, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '45000001-0000-0000-0000-000000000001', 'g_ha', 'NO…` | NOT_COMPUTABLE/DBH_CLASS_CONVENTION_NOT_VALIDATED | NOT_COMPUTABLE/DBH_CLASS_CONVENTION_NOT_VALIDATED | PASS |
| CR07 | Hdom calculée sans définition refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, value, unit, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'hdom', 'COMPUTED', 24, 'm', 'x', '[]')` | ERROR 23514 | ERROR 23514 | PASS |
| CR08 | Volume calculé sans tarif refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, value, unit, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'v_ha', 'COMPUTED', 250, 'm3_ha', 'x', '[]')` | ERROR 23514 | ERROR 23514 | PASS |
| CR09 | Résultat COMPUTED sans valeur refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, unit, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'n_ha', 'COMPUTED', 'stems_ha', 'x', '[]')` | ERROR 23514 | ERROR 23514 | PASS |
| CR10 | Résultat NOT_COMPUTABLE sans motif refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'n_ha', 'NOT_COMPUTABLE', 'x', '[]')` | ERROR 23514 | ERROR 23514 | PASS |
| CR11 | Incertitude conservée : erreur-type, intervalle, méthode, paramètres | foret_app / ORG_A (manager) | `WITH r AS (INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, stratum_id, metric_code, estimator_id, status, value, unit, method_code, input_provenance, uncertainty_status, standard_error, ci_lower, ci_upper, ci_level, uncertainty_method, uncertainty_parameters, n_plots,                                                coverage_policy, coverage_status, plots_expec…` | 25.5/300-400@0.95/srs_between_plots/5 | 25.5/300-400@0.95/srs_between_plots/5 | PASS |
| CR12 | Incertitude sur un résultat NOT_COMPUTABLE refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, reason_code, method_code, input_provenance, uncertainty_status, standard_error, uncertainty_method) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'n_ha', 'NOT_COMPUTABLE'…` | ERROR 23514 | ERROR 23514 | PASS |
| CR13 | Intervalle inversé refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, value, unit, method_code, input_provenance, uncertainty_status, ci_lower, ci_upper, ci_level, uncertainty_method) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'n_ha', 'C…` | ERROR 23514 | ERROR 23514 | PASS |
| CR14 | Incertitude « computed » sans méthode refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, value, unit, method_code, input_provenance, uncertainty_status, standard_error) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'n_ha', 'COMPUTED', 350, 'stems_ha', 'x', '[…` | ERROR 23514 | ERROR 23514 | PASS |
| CR15 | Résultat à la fois placette et strate refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, stratum_id, metric_code, status, value, unit, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '45000001-0000-0000-0000-000000000001', '44000002-…` | ERROR 23514 | ERROR 23514 | PASS |
| CR16 | Surface effective de placette : résultat avec méthode et provenance ; comparaison historique sans verdict | foret_app / ORG_A (manager) | `WITH r AS (INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, metric_code, status, value, unit, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '45000001-0000-0000-0000-000000000001', 'area', 'CO…` | 1 | 1 | PASS |
| CR17 | Vue de comparaison : Excel 0,12 / recalculé 0,1 / écart −0,02 | foret_app / ORG_A (manager) | `SELECT historical_value \|\| '/' \|\| result_value \|\| '/' \|\| difference FROM inv.historical_comparison WHERE plot_id = '45000000-0000-0000-0000-000000000001' AND result_metric = 'area'` | 0.12/0.1/-0.02 | 0.12/0.1/-0.02 | PASS |
| CR18 | Résultat immuable | foret_app / ORG_A (manager) | `UPDATE inv.computation_result SET value = 2 WHERE metric_code = 'area'` | ERROR 42501 | ERROR 42501 | PASS |
| CR19 | Validation portant à la fois sur un résultat et une exécution refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.result_validation (organization_id, property_id, result_id, run_id, decision, note) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', id, run_id, 'validated', 'x' FROM inv.computation_result WHERE metric_code = 'area'` | ERROR 23514 | ERROR 23514 | PASS |
| CR20 | Validation humaine d'une exécution : auteur imposé | foret_app / ORG_A (manager) | `WITH v AS (INSERT INTO inv.result_validation (organization_id, property_id, run_id, decision, note) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '4a000000-0000-0000-0000-000000000001', 'needs_review', 'À revoir (test)') RETURNING decided_by) SELECT decided_by::text FROM v` | 00000000-0000-0000-0000-0000000000a2 | 00000000-0000-0000-0000-0000000000a2 | PASS |
| CR21 | Convention ACTIVE référencée : G/ha COMPUTED accepté | foret_app / ORG_A (manager) | `WITH run AS (INSERT INTO inv.computation_run (organization_id, property_id, campaign_id, engine_version, hash_spec_version, inputs_canonical, inputs_hash, provenance_snapshot, requested, dbh_class_convention_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'test-1', 'inputs-v1', '{"spec":"inputs-v1","c":1}', encode(…` | 1 | 1 | PASS |
| CR22 | G/ha COMPUTED dans une exécution qui référence la convention ACTIVE | foret_app / ORG_A (manager) | `WITH r AS (INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, metric_code, status, value, unit, method_code, input_provenance) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', id, '45000001-0000-0000-0000-000000000001', 'g_ha', 'COMPUTED', 0.24, 'm2_ha', 'class_repres…` | COMPUTED | COMPUTED | PASS |
| IR01 | B ne voit rien de l'inventaire de A | foret_app / ORG_B (manager) | `SELECT (SELECT count(*) FROM inv.inventory_campaign) + (SELECT count(*) FROM inv.plot) + (SELECT count(*) FROM inv.plot_revision) + (SELECT count(*) FROM inv.tally) + (SELECT count(*) FROM inv.tree_measurement) + (SELECT count(*) FROM inv.species_label) + (SELECT count(*) FROM inv.assignment_group) + (SELECT count(*) FROM inv.historical_value) + (SELECT count(*) FROM inv.computation_run) + (SELECT…` | 0 | 0 | PASS |
| IR02 | B ne peut pas créer de placette dans la campagne de A | foret_app / ORG_B (manager) | `INSERT INTO inv.plot (organization_id, property_id, campaign_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001')` | ERROR 42501 | ERROR 42501 | PASS |
| IR03 | Lecture seule (dave) : création de campagne refusée | foret_app / ORG_A (read_only) | `INSERT INTO inv.inventory_campaign (organization_id, property_id, code, label) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'X', 'x')` | ERROR 42501 | ERROR 42501 | PASS |
| IR04 | Lecture seule (dave) : création de libellé d'essence refusée | foret_app / ORG_A (read_only) | `INSERT INTO inv.species_label (organization_id, label_as_written) VALUES ('00000000-0000-0000-0000-0000000000a1', 'X')` | ERROR 42501 | ERROR 42501 | PASS |
| IR05 | Audit : écritures d'inventaire et de référentiels journalisées au nom d'alice | foret_app / ORG_A (manager) | `SELECT (count(DISTINCT table_name) FILTER (WHERE table_schema = 'inv' AND table_name IN ('plot_revision', 'tally', 'tree_measurement', 'assignment_group', 'computation_run', 'computation_result')) \|\| '/' \|\| count(*) FILTER (WHERE table_schema = 'ref' AND table_name = 'dbh_class_convention' AND operation = 'UPDATE'))      FROM audit.audit_event WHERE actor_user_id = '00000000-0000-0000-0000-0000000…` | 4/1 | 4/1 | PASS |
| CR04b | Exécution référençant une convention DRAFT refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_run (organization_id, property_id, campaign_id, engine_version, hash_spec_version, inputs_canonical, inputs_hash, provenance_snapshot, requested, dbh_class_convention_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'test-1', 'inputs-v1', '{"spec":"inputs-v1"}', encode(sha256(convert_to('…` | ERROR 23514 | ERROR 23514 | PASS |
| CV01 | Résultat de strate sans couverture refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, stratum_id, metric_code, status, value, unit, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '44000002-0000-0000-0000-000000000001', 'n_ha', 'COMPUTED', 1, 'stem…` | ERROR 23514 | ERROR 23514 | PASS |
| CV02 | Politique stricte : résultat calculé avec une placette inutilisable refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, stratum_id, metric_code, status, value, unit, method_code, input_provenance, coverage_policy, coverage_status, plots_expected, plots_used, plots_unusable, plots_excluded, coverage_details) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-00000000000…` | ERROR 23514 | ERROR 23514 | PASS |
| CV03 | Politique stricte : placette inutilisable → NOT_COMPUTABLE avec couverture insuffisante et raison | foret_app / ORG_A (manager) | `WITH r AS (INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, stratum_id, metric_code, status, reason_code, method_code, input_provenance, coverage_policy, coverage_status, plots_expected, plots_used, plots_unusable, plots_excluded, coverage_details) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-…` | NOT_COMPUTABLE/insufficient | NOT_COMPUTABLE/insufficient | PASS |
| CV04 | Compteurs incohérents (attendues ≠ utilisées + inutilisables + exclues) refusés | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, stratum_id, metric_code, status, reason_code, method_code, input_provenance, coverage_policy, coverage_status, plots_expected, plots_used, plots_unusable, plots_excluded, coverage_details) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-00000000000…` | ERROR 23514 | ERROR 23514 | PASS |
| CV05 | Placette non utilisée sans raison détaillée refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, stratum_id, metric_code, status, reason_code, method_code, input_provenance, coverage_policy, coverage_status, plots_expected, plots_used, plots_unusable, plots_excluded, coverage_details) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-00000000000…` | ERROR 23514 | ERROR 23514 | PASS |
| CV06 | Calcul partiel accepté seulement dans une exécution « usable_plots_only » | foret_app / ORG_A (manager) | `WITH r AS (INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, stratum_id, metric_code, status, value, unit, method_code, input_provenance, coverage_policy, coverage_status, plots_expected, plots_used, plots_unusable, plots_excluded, coverage_details) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-…` | partial | partial | PASS |
| CV07 | Politique du résultat différente de celle de l'exécution refusée | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, stratum_id, metric_code, status, value, unit, method_code, input_provenance, coverage_policy, coverage_status, plots_expected, plots_used, plots_unusable, plots_excluded, coverage_details) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-00000000000…` | ERROR 23514 | ERROR 23514 | PASS |
| CV08 | Résultat de placette portant une couverture refusé | foret_app / ORG_A (manager) | `INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, metric_code, status, value, unit, method_code, input_provenance, coverage_policy, coverage_status, plots_expected, plots_used, plots_unusable, plots_excluded, coverage_details) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-00000…` | ERROR 23514 | ERROR 23514 | PASS |
| CV09 | Règle de total inférée de la source, avec preuve concordante : acceptée | foret_app / ORG_A (manager) | `WITH r AS (INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note, basis, evidence) VALUES ('42000001-0000-0000-0000-000000000004', 'plot_total_semantics', 'sum_of_printed_columns', 'Totaux Excel de fiche = Σ comptages', 'inferred_from_source', '{"source_sha256":"x","matches":279,"mismatches":0}') RETURNING basis) SELECT basis FROM r` | inferred_from_source | inferred_from_source | PASS |
| CV10 | Inférence sans preuve refusée | foret_app / ORG_A (manager) | `INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note, basis) VALUES ('42000001-0000-0000-0000-000000000004', 'slope_correction', 'unknown', 'x', 'inferred_from_source')` | ERROR 23514 | ERROR 23514 | PASS |
| CV11 | Inférence avec un écart dans la preuve refusée | foret_app / ORG_A (manager) | `INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note, basis, evidence) VALUES ('42000001-0000-0000-0000-000000000004', 'other', 'x', 'x', 'inferred_from_source', '{"source_sha256":"x","matches":278,"mismatches":1}')` | ERROR 23514 | ERROR 23514 | PASS |
| CV12 | Cellules vides (D1) ne peuvent pas être « inférées » : décision humaine seulement | foret_app / ORG_A (manager) | `INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note, basis, evidence) VALUES ('42000001-0000-0000-0000-000000000004', 'empty_cell_semantics', 'zero', 'x', 'inferred_from_source', '{"source_sha256":"x","matches":1,"mismatches":0}')` | ERROR 23514 | ERROR 23514 | PASS |
| CV13 | Valeur de règle de total inconnue refusée | foret_app / ORG_A (manager) | `INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note) VALUES ('42000001-0000-0000-0000-000000000004', 'plot_total_semantics', 'sum_of_everything', 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| CV14 | Décision humaine portant une « preuve » d'inférence refusée (fondement ambigu) | foret_app / ORG_A (manager) | `INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note, evidence) VALUES ('42000001-0000-0000-0000-000000000004', 'slope_correction', 'unknown', 'x', '{"source_sha256":"x","matches":1,"mismatches":0}')` | ERROR 23514 | ERROR 23514 | PASS |
| QT01 | Territoire sans source refusé | root / aucun | `INSERT INTO ref.territory (kind, code, name, source_ref) VALUES ('region', '90', 'x', '{"kind":"k","ref":"r"}')` | ERROR 23502 | ERROR 23502 | PASS |
| QT02 | Même territoire sur des périodes qui se recouvrent refusé | root / aucun | `INSERT INTO ref.territory (kind, code, name, source_label, source_ref) VALUES ('region', '91', 'doublon', 'x', '{"kind":"k","ref":"r"}')` | ERROR 23P01 | ERROR 23P01 | PASS |
| QT03 | Relation sans source refusée | root / aucun | `INSERT INTO ref.territory_relation (subject_id, object_id, relation, source_ref) VALUES ('5a100000-0000-0000-0000-000000000032', '5a100000-0000-0000-0000-000000000011', 'within', '{"kind":"k","ref":"r"}')` | ERROR 23502 | ERROR 23502 | PASS |
| QT04 | Relation d'un territoire à lui-même refusée | root / aucun | `INSERT INTO ref.territory_relation (subject_id, object_id, relation, source_label, source_ref) VALUES ('5a100000-0000-0000-0000-000000000011', '5a100000-0000-0000-0000-000000000011', 'equals', 'x', '{"kind":"k","ref":"r"}')` | ERROR 23514 | ERROR 23514 | PASS |
| QT05 | Département « within » une commune refusé (types administratifs) | root / aucun | `INSERT INTO ref.territory_relation (subject_id, object_id, relation, source_label, source_ref) VALUES ('5a100000-0000-0000-0000-000000000021', '5a100000-0000-0000-0000-000000000031', 'within', 'x', '{"kind":"k","ref":"r"}')` | ERROR 23514 | ERROR 23514 | PASS |
| QT06 | Inclusion transitive : commune → département → région → pays | foret_app / ORG_A (manager) | `SELECT ref.territory_within('5a100000-0000-0000-0000-000000000031', '5a100000-0000-0000-0000-000000000001', '2025-01-01')::text` | true | true | PASS |
| QT07 | SER × région en « intersects » : aucune inclusion déduite dans un sens ou l'autre ; diagnostic « touches » vrai | foret_app / ORG_A (manager) | `SELECT ref.territory_within('5a100000-0000-0000-0000-000000000041', '5a100000-0000-0000-0000-000000000011', '2025-01-01') \|\| '/' \|\| ref.territory_within('5a100000-0000-0000-0000-000000000011', '5a100000-0000-0000-0000-000000000041', '2025-01-01') \|\| '/' \|\| ref.territory_touches('5a100000-0000-0000-0000-000000000041', '5a100000-0000-0000-0000-000000000011', '2025-01-01')` | false/false/true | false/false/true | PASS |
| QT08 | Relation datée : vraie dans sa validité, fausse hors validité | foret_app / ORG_A (manager) | `SELECT ref.territory_within('5a100000-0000-0000-0000-000000000034', '5a100000-0000-0000-0000-000000000021', '2020-06-01') \|\| '/' \|\| ref.territory_within('5a100000-0000-0000-0000-000000000034', '5a100000-0000-0000-0000-000000000021', '2022-06-01')` | true/false | true/false | PASS |
| QT09 | Référentiel territorial : écriture refusée au rôle applicatif | foret_app / ORG_A (manager) | `INSERT INTO ref.territory (kind, code, name, source_label, source_ref) VALUES ('region', '90', 'x', 'x', '{"kind":"k","ref":"r"}')` | ERROR 42501 | ERROR 42501 | PASS |
| QW01 | Création d'un objet du corpus sans habilitation « transcriber » refusée | foret_app / ORG_A (manager) | `INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, scope, organization_id) VALUES ('regulatory', 'x', 'X', 'x', 'srgs', 'x', 'in_force', 'organization', '00000000-0000-0000-0000-0000000000a1')` | ERROR 42501 | ERROR 42501 | PASS |
| QW02 | Habilitation accordée par un non-manager refusée | foret_app / ORG_A (manager) | `SELECT 1 FROM (SELECT th.as_user('oidc\|carol')) x, LATERAL (SELECT 1) y; INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability) VALUES ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', 'validator')` | ERROR 42501 | ERROR 42501 | PASS |
| QW03 | Habilitation plateforme par un non-administrateur refusée | foret_app / ORG_A (manager) | `SELECT corpus.grant_platform_capability('00000000-0000-0000-0000-0000000000a2', 'validator', 'x')` | ERROR 42501 | ERROR 42501 | PASS |
| QD01 | Auteur imposé par la base : transcribed_by = utilisateur du contexte (alice), pas la valeur fournie | foret_app / ORG_A (manager) | `SELECT (transcribed_by = '00000000-0000-0000-0000-0000000000a2')::text FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000001'` | true | true | PASS |
| QD02 | Document de famille manager_decision refusé | foret_app / ORG_A (manager) | `INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, scope, organization_id) VALUES ('manager_decision', 'x', 'X2', 'x', 'other', 'x', 'in_force', 'organization', '00000000-0000-0000-0000-0000000000a1')` | ERROR 23514 | ERROR 23514 | PASS |
| QD03 | Empreinte du fichier recopiée depuis la pièce jointe | foret_app / ORG_A (manager) | `SELECT attachment_sha256 FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000001'` | 1111111111111111111111111111111111111111111111111111111111111111 | 1111111111111111111111111111111111111111111111111111111111111111 | PASS |
| QD04 | Pièce jointe d'une autre organisation refusée | foret_app / ORG_A (manager) | `UPDATE corpus.source_document SET attachment_id = '5a200000-0000-0000-0000-000000000003' WHERE id = '5a300000-0000-0000-0000-000000000002'` | ERROR 42501 | ERROR 42501 | PASS |
| QW04 | Transcription déclarée par un autre que le transcripteur refusée | foret_app / ORG_A (manager) | `SELECT th.as_user('oidc\|carol'), corpus.review('document', '5a300000-0000-0000-0000-000000000001', 'transcribe')` | ERROR 42501 | ERROR 42501 | PASS |
| QW05 | Vérification par le transcripteur refusée | foret_app / ORG_A (manager) | `SELECT corpus.review('document', '5a300000-0000-0000-0000-000000000001', 'check')` | ERROR 42501 | ERROR 42501 | PASS |
| QW06 | Modification directe d'une colonne du circuit refusée (review_status) | foret_app / ORG_A (manager) | `UPDATE corpus.source_document SET review_status = 'validated' WHERE id = '5a300000-0000-0000-0000-000000000001'` | ERROR 42501 | ERROR 42501 | PASS |
| QW07 | Vérification par une seconde personne habilitée | foret_app / ORG_A (collaborator) | `SELECT corpus.review('document', '5a300000-0000-0000-0000-000000000001', 'check')` | checked | checked | PASS |
| QW08 | Modification du contenu après vérification refusée | foret_app / ORG_A (manager) | `UPDATE corpus.source_document SET title = 'autre' WHERE id = '5a300000-0000-0000-0000-000000000001'` | ERROR 23514 | ERROR 23514 | PASS |
| QW09 | Validation par le transcripteur refusée (même habilité validateur) | foret_app / ORG_A (manager) | `SELECT corpus.review('document', '5a300000-0000-0000-0000-000000000001', 'validate')` | ERROR 42501 | ERROR 42501 | PASS |
| QW10 | Politique 2 personnes : le vérificateur valide s'il détient aussi l'habilitation « validator » | foret_app / ORG_A (collaborator) | `SELECT review_status \|\| '/' \|\| review_policy_applied FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000001'` | validated/2 | validated/2 | PASS |
| QW11 | Trois colonnes séparées : transcrit par alice, vérifié et validé par carol, ACTIVE, empreinte posée | foret_app / ORG_A (manager) | `SELECT (transcribed_by = '00000000-0000-0000-0000-0000000000a2' AND checked_by = '00000000-0000-0000-0000-0000000000a3' AND validated_by = '00000000-0000-0000-0000-0000000000a3')::text \|\| '/' \|\| status \|\| '/' \|\| (content_hash IS NOT NULL) FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000001'` | true/ACTIVE/true | true/ACTIVE/true | PASS |
| QD05 | Document ACTIVE figé | foret_app / ORG_A (manager) | `UPDATE corpus.source_document SET title = 'autre' WHERE id = '5a300000-0000-0000-0000-000000000001'` | ERROR 23514 | ERROR 23514 | PASS |
| QD06 | Activation d'un document sans fichier refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('document', '5a300000-0000-0000-0000-000000000002')` | ERROR 23514 | ERROR 23514 | PASS |
| QD07 | Activation d'un document sans territoire refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('document', '5a300000-0000-0000-0000-000000000003')` | ERROR 23514 | ERROR 23514 | PASS |
| QD08 | Annexe d'une autre famille que son document principal : activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('document', '5a300000-0000-0000-0000-000000000004')` | ERROR 23514 | ERROR 23514 | PASS |
| QD09 | issuer et rule_family indépendants (même émetteur, familles différentes possibles) | foret_app / ORG_A (manager) | `SELECT count(DISTINCT rule_family)::text FROM corpus.source_document WHERE issuer IN ('Émetteur fictif (test)')` | 2 | 2 | PASS |
| QC01 | Citation sans aucun localisateur refusée | foret_app / ORG_A (manager) | `INSERT INTO corpus.citation (document_id, extraction_method, scope, organization_id) VALUES ('5a300000-0000-0000-0000-000000000005', 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1')` | ERROR 23514 | ERROR 23514 | PASS |
| QC02 | Document exigeant une page de fichier : citation par article seul refusée | foret_app / ORG_A (manager) | `INSERT INTO corpus.citation (document_id, article, extraction_method, scope, organization_id) VALUES ('5a300000-0000-0000-0000-000000000001', 'Art. 1', 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1')` | ERROR 23514 | ERROR 23514 | PASS |
| QC03 | Page de fichier < 1 refusée | foret_app / ORG_A (manager) | `INSERT INTO corpus.citation (document_id, file_page_from, extraction_method, scope, organization_id) VALUES ('5a300000-0000-0000-0000-000000000005', 0, 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1')` | ERROR 23514 | ERROR 23514 | PASS |
| QC04 | Plage de pages inversée refusée | foret_app / ORG_A (manager) | `INSERT INTO corpus.citation (document_id, file_page_from, file_page_to, extraction_method, scope, organization_id) VALUES ('5a300000-0000-0000-0000-000000000005', 5, 4, 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1')` | ERROR 23514 | ERROR 23514 | PASS |
| QC05 | Localisation générale acceptée : page imprimée seule (« xii »), localisation seule | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM corpus.citation WHERE id IN ('5a400000-0000-0000-0000-000000000002', '5a400000-0000-0000-0000-000000000005') AND file_page_from IS NULL` | 2 | 2 | PASS |
| QC06 | Extrait > 300 caractères hors réglementaire refusé (règle interne) | foret_app / ORG_A (manager) | `INSERT INTO corpus.citation (document_id, locator, excerpt, extraction_method, scope, organization_id) VALUES ('5a300000-0000-0000-0000-000000000005', 'p', repeat('x', 301), 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1')` | ERROR 23514 | ERROR 23514 | PASS |
| QC07 | Extrait de 400 caractères accepté pour un document réglementaire | foret_app / ORG_A (manager) | `WITH c AS (INSERT INTO corpus.citation (document_id, file_page_from, excerpt, extraction_method, scope, organization_id) VALUES ('5a300000-0000-0000-0000-000000000001', 9, repeat('r', 400), 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1') RETURNING length(excerpt)) SELECT * FROM c` | 400 | 400 | PASS |
| QC08 | Citation vérifiée par son transcripteur refusée | foret_app / ORG_A (manager) | `SELECT corpus.review('citation', '5a400000-0000-0000-0000-000000000001', 'transcribe'), corpus.review('citation', '5a400000-0000-0000-0000-000000000001', 'check')` | ERROR 42501 | ERROR 42501 | PASS |
| QC09 | Citation d'un document non ACTIVE : activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('citation', '5a400000-0000-0000-0000-000000000006')` | ERROR 23514 | ERROR 23514 | PASS |
| QC10 | Citation : pas d'étape « validate » (activation après vérification) | foret_app / ORG_A (manager) | `SELECT th.as_user('oidc\|carol'), corpus.review('citation', '5a400000-0000-0000-0000-000000000006', 'validate')` | ERROR 23514 | ERROR 23514 | PASS |
| QC11 | Terme sans citation refusé | foret_app / ORG_A (manager) | `INSERT INTO corpus.term (code, version, term_kind, label_as_written, scope, organization_id) VALUES ('t_x', 1, 'stage', 'x', 'organization', '00000000-0000-0000-0000-0000000000a1')` | ERROR 23502 | ERROR 23502 | PASS |
| QC12 | Terme de station sans catalogue refusé | foret_app / ORG_A (manager) | `INSERT INTO corpus.term (code, version, term_kind, label_as_written, citation_id, scope, organization_id) VALUES ('st_x', 1, 'station', 'x', '5a400000-0000-0000-0000-000000000005', 'organization', '00000000-0000-0000-0000-0000000000a1')` | ERROR 23514 | ERROR 23514 | PASS |
| QC13 | Terme de station cité hors de son catalogue refusé | foret_app / ORG_A (manager) | `INSERT INTO corpus.term (code, version, term_kind, label_as_written, vocabulary_document_id, citation_id, scope, organization_id) VALUES ('st_y', 1, 'station', 'x', '5a300000-0000-0000-0000-000000000008', '5a400000-0000-0000-0000-000000000001', 'organization', '00000000-0000-0000-0000-0000000000a1')` | ERROR 23514 | ERROR 23514 | PASS |
| QG01 | Membre hors du référentiel d'essences refusé | foret_app / ORG_A (manager) | `INSERT INTO ref.species_group_member (group_id, species_code) VALUES ('5a600000-0000-0000-0000-000000000001', 'essence_inexistante')` | ERROR 23503 | ERROR 23503 | PASS |
| QG02 | Activation d'un groupe sans source refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('species_group', '5a600000-0000-0000-0000-000000000002')` | ERROR 23514 | ERROR 23514 | PASS |
| QG03 | Groupe ACTIVE figé, membres compris | foret_app / ORG_A (manager) | `INSERT INTO ref.species_group_member (group_id, species_code) VALUES ('5a600000-0000-0000-0000-000000000001', 'fagus_sylvatica')` | ERROR 23514 | ERROR 23514 | PASS |
| QG04 | Nouvelle version du groupe = nouvel objet avec ses membres | foret_app / ORG_A (manager) | `WITH g AS (INSERT INTO ref.species_group (code, version, label, definition, source_ref, scope, organization_id) VALUES ('syn_group', 2, 'Groupe fictif v2', 'Déf.', '{"kind":"k","ref":"r"}', 'organization', '00000000-0000-0000-0000-0000000000a1') RETURNING id) SELECT count(*)::text FROM g` | 1 | 1 | PASS |
| QA00 | Variable de grandeur sans unité canonique refusée | foret_app / ORG_A (manager) | `INSERT INTO corpus.variable (code, version, value_type, origin, definition, scope, organization_id) VALUES ('v_x', 1, 'quantity', 'manual_input', 'x', 'organization', '00000000-0000-0000-0000-0000000000a1')` | ERROR 23514 | ERROR 23514 | PASS |
| QH05 | Empreinte calculée par la base = empreinte calculée par @foret/rule-corpus (PC11) | foret_app / ORG_A (manager) | `SELECT content_hash FROM corpus.rule_version WHERE id = '5a810000-0000-0000-0000-000000000001'` | cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120 | cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120 | PASS |
| QH06 | Forme canonique SQL = @foret/canonical (vecteur CN02b : échappements, non-ASCII, emoji) | foret_app / ORG_A (manager) | `SELECT corpus.content_hash(jsonb_build_object('s', E'a"b\\c\n\t\u0001é/€😀'))` | cadd850671e963b01579f9633bdc8e513de5df7e738a60270b5225d937fdb0e0 | cadd850671e963b01579f9633bdc8e513de5df7e738a60270b5225d937fdb0e0 | PASS |
| QH07 | Forme canonique SQL : nombre non entier refusé | foret_app / ORG_A (manager) | `SELECT corpus.canonical_json('{"x": 0.5}')` | ERROR 22023 | ERROR 22023 | PASS |
| QA06 | SER qui intersecte la région du document : version activée (clause SER ET région) | foret_app / ORG_A (manager) | `SELECT status FROM corpus.rule_version WHERE id = '5a810000-0000-0000-0000-000000000001'` | ACTIVE | ACTIVE | PASS |
| QA07 | Portée effective = document ET clauses : commune dans la région 91 ET dans la SER → applicable | foret_app / ORG_A (manager) | `SELECT corpus.rule_territory_applies('5a810000-0000-0000-0000-000000000001', ARRAY['5a100000-0000-0000-0000-000000000031']::uuid[], '2025-01-01')::text` | true | true | PASS |
| QA08 | Lieu dans la SER mais hors de la région du document : non applicable (intersects n'étend pas la portée) | foret_app / ORG_A (manager) | `SELECT corpus.rule_territory_applies('5a810000-0000-0000-0000-000000000001', ARRAY['5a100000-0000-0000-0000-000000000033']::uuid[], '2025-01-01')::text` | false | false | PASS |
| QA09 | Lieu dans la région mais hors de la SER : non applicable (ET entre clauses) | foret_app / ORG_A (manager) | `SELECT corpus.rule_territory_applies('5a810000-0000-0000-0000-000000000001', ARRAY['5a100000-0000-0000-0000-000000000032']::uuid[], '2025-01-01')::text` | false | false | PASS |
| QA01 | Activation sans citation d'énoncé refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000001')` | ERROR 23514 | ERROR 23514 | PASS |
| QA02 | Famille de la règle ≠ famille du document cité : activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000002')` | ERROR 23514 | ERROR 23514 | PASS |
| QA03 | Citation d'un document « superseded » : activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000003')` | ERROR 23514 | ERROR 23514 | PASS |
| QA04 | Activation sans clause territoriale refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000004')` | ERROR 23514 | ERROR 23514 | PASS |
| QA05 | Clause « région 92 » sans lien avec le document (région 91) : portée vide, activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000005')` | ERROR 23514 | ERROR 23514 | PASS |
| QA10 | Portée essences « listed » sans essence : activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000006')` | ERROR 23514 | ERROR 23514 | PASS |
| QA11 | Groupe d'essences non ACTIVE : activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000007')` | ERROR 23514 | ERROR 23514 | PASS |
| QA12 | Stade non ACTIVE : activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000008')` | ERROR 23514 | ERROR 23514 | PASS |
| QA13 | Terme de stade utilisé comme station : activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000009')` | ERROR 23514 | ERROR 23514 | PASS |
| QA14 | Paramètre de grandeur sans unité refusé | foret_app / ORG_A (manager) | `INSERT INTO corpus.rule_parameter (rule_version_id, name, value_type, value_max, max_inclusive, value_as_written, citation_id) VALUES ('5a820000-0000-0000-0000-000000000010', 'p_basal', 'quantity', 1, true, 'x', '5a400000-0000-0000-0000-000000000001')` | ERROR 23514 | ERROR 23514 | PASS |
| QA15 | Paramètre sans citation refusé | foret_app / ORG_A (manager) | `INSERT INTO corpus.rule_parameter (rule_version_id, name, value_type, unit, value_max, max_inclusive, value_as_written) VALUES ('5a820000-0000-0000-0000-000000000010', 'p_basal', 'quantity', 'm2_ha', 1, true, 'x')` | ERROR 23502 | ERROR 23502 | PASS |
| QA16 | Densité de tiges comparée à une surface terrière : grandeurs incompatibles, activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000010')` | ERROR 23514 | ERROR 23514 | PASS |
| QA17 | Condition citant une variable inconnue : activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000011')` | ERROR 23514 | ERROR 23514 | PASS |
| QA18 | Valeur numérique nue dans une condition imbriquée refusée | foret_app / ORG_A (manager) | `SELECT th.c_rule('5a800000-0000-0000-0000-000000000022', '5a820000-0000-0000-0000-000000000012', 'SYN_QA18', 'regulatory', 'obligation', '2020-01-01', '{"and": [{"is_known": {"var": "syn_density"}}, {"cmp": ">", "left": {"var": "syn_density"}, "right": 5}]}')` | ERROR 23514 | ERROR 23514 | PASS |
| QA18b | Valeur numérique dans un tableau annexe d'un nœud refusée | foret_app / ORG_A (manager) | `SELECT th.c_rule('5a800000-0000-0000-0000-000000000022', '5a820000-0000-0000-0000-000000000012', 'SYN_QA18', 'regulatory', 'obligation', '2020-01-01', '{"not": {"is_known": {"var": "syn_density"}, "x": [1]}}')` | ERROR 23514 | ERROR 23514 | PASS |
| QA19 | Force « recommendation » sur une règle réglementaire refusée | foret_app / ORG_A (manager) | `SELECT th.c_rule('5a800000-0000-0000-0000-000000000023', '5a820000-0000-0000-0000-000000000013', 'SYN_QA19', 'regulatory', 'recommendation', '2020-01-01', '{"is_known": {"var": "syn_density"}}')` | ERROR 23514 | ERROR 23514 | PASS |
| QA20 | Documents synthétique et réel mélangés : activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000014')` | ERROR 23514 | ERROR 23514 | PASS |
| QW12 | Demande de correction sans note refusée | foret_app / ORG_A (collaborator) | `SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000015', 'request_changes')` | ERROR 23514 | ERROR 23514 | PASS |
| QW13 | Demande de correction motivée : retour à « transcribed », vérificateur effacé, journalisé | foret_app / ORG_A (collaborator) | `SELECT review_status \|\| '/' \|\| (checked_by IS NULL)::text \|\| '/' \|\| (SELECT count(*) FROM corpus.review_event WHERE object_id = '5a820000-0000-0000-0000-000000000015' AND action = 'request_changes') FROM corpus.rule_version WHERE id = '5a820000-0000-0000-0000-000000000015'` | transcribed/true/1 | transcribed/true/1 | PASS |
| QW14 | Marquée ambiguë (note obligatoire) | foret_app / ORG_A (collaborator) | `SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000015', 'mark_ambiguous', 'Texte ambigu')` | ambiguous | ambiguous | PASS |
| QW15 | Version ambiguë jamais activable | foret_app / ORG_A (collaborator) | `SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000015', 'activate')` | ERROR 23514 | ERROR 23514 | PASS |
| QW16 | Rejet sans note refusé | foret_app / ORG_A (collaborator) | `SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000014', 'reject')` | ERROR 23514 | ERROR 23514 | PASS |
| QW17 | Journal de relecture non modifiable par le rôle applicatif | foret_app / ORG_A (collaborator) | `UPDATE corpus.review_event SET note = 'x'` | ERROR 42501 | ERROR 42501 | PASS |
| QW18 | Habilitation révoquée inopérante | foret_app / ORG_A (manager) | `SELECT th.as_user('oidc\|carol'), corpus.review('rule_version', '5a820000-0000-0000-0000-000000000016', 'check')` | ERROR 42501 | ERROR 42501 | PASS |
| QW19 | Politique 3 personnes : le vérificateur ne peut pas valider | foret_app / ORG_A (collaborator) | `SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000016', 'validate')` | ERROR 42501 | ERROR 42501 | PASS |
| QW20 | Politique de relecture non modifiable (ajout seul) | foret_app / ORG_A (manager) | `UPDATE corpus.review_policy SET min_distinct_people = 3` | ERROR 42501 | ERROR 42501 | PASS |
| QW21 | Drapeau corpus.copying posé par l'application : la garde des éléments d'un objet ACTIVE tient | foret_app / ORG_A (manager) | `SELECT set_config('corpus.copying', 'on', true); INSERT INTO corpus.rule_species (rule_version_id, species_code) VALUES ('5a810000-0000-0000-0000-000000000001', 'fagus_sylvatica')` | ERROR 23514 | ERROR 23514 | PASS |
| QV01 | Deux versions ACTIVE d'une même règle qui se recouvrent : refus | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a810000-0000-0000-0000-000000000002')` | ERROR 23P01 | ERROR 23P01 | PASS |
| QV02 | Clôture de période sans habilitation « validator » refusée | foret_app / ORG_A (manager) | `SELECT th.as_user('oidc\|dave'), corpus.close_rule_version('5a810000-0000-0000-0000-000000000001', '2025-01-01', 'x')` | ERROR 42501 | ERROR 42501 | PASS |
| QV03 | Clôture une fois : effective_to posé, empreinte inchangée (contenu transcrit), journalisée | foret_app / ORG_A (collaborator) | `SELECT effective_to::text \|\| '/' \|\| content_hash \|\| '/' \|\| (SELECT count(*) FROM corpus.review_event WHERE object_id = '5a810000-0000-0000-0000-000000000001' AND action = 'close_effective') FROM corpus.rule_version WHERE id = '5a810000-0000-0000-0000-000000000001'` | 2025-01-01/cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120/1 | 2025-01-01/cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120/1 | PASS |
| QV04 | Seconde clôture refusée | foret_app / ORG_A (collaborator) | `SELECT corpus.close_rule_version('5a810000-0000-0000-0000-000000000001', '2026-01-01', 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| QV05 | Version 2 activée après la fin de la version 1 (périodes contiguës) | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a810000-0000-0000-0000-000000000002')` | ACTIVE | ACTIVE | PASS |
| QV06 | Toute autre modification d'une version ACTIVE refusée | foret_app / ORG_A (manager) | `UPDATE corpus.rule_version SET statement_as_written = 'autre' WHERE id = '5a810000-0000-0000-0000-000000000002'` | ERROR 23514 | ERROR 23514 | PASS |
| QV07 | Activation sans effective_from refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000017')` | ERROR 23514 | ERROR 23514 | PASS |
| QV08 | Période antérieure à la vigueur du document : activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000018')` | ERROR 23514 | ERROR 23514 | PASS |
| QH01 | Ajout d'un élément à une version ACTIVE refusé | foret_app / ORG_A (manager) | `INSERT INTO corpus.rule_species (rule_version_id, species_code) VALUES ('5a810000-0000-0000-0000-000000000001', 'fagus_sylvatica')` | ERROR 23514 | ERROR 23514 | PASS |
| QH02 | Seuil modifié → empreinte différente | foret_app / ORG_A (manager) | `SELECT (corpus.content_hash(jsonb_set(corpus.content_rule_version('5a810000-0000-0000-0000-000000000001'), '{parameters,0,max}', '"1234.6"')) <> content_hash)::text FROM corpus.rule_version WHERE id = '5a810000-0000-0000-0000-000000000001'` | true | true | PASS |
| QH03 | Empreinte recalculée identique à l'empreinte enregistrée (déterministe) | foret_app / ORG_A (manager) | `SELECT (corpus.content_hash(corpus.content_rule_version('5a810000-0000-0000-0000-000000000001')) = content_hash)::text FROM corpus.rule_version WHERE id = '5a810000-0000-0000-0000-000000000001'` | true | true | PASS |
| QM01 | Décision sans motif refusée | foret_app / ORG_A (manager) | `SELECT corpus.record_manager_decision('SYN_DEC_0', '30000000-0000-0000-0000-0000000000a1', 'Choix fictif', ' ', '2021-01-01')` | ERROR 23514 | ERROR 23514 | PASS |
| QM02 | Décision par un non-manager refusée | foret_app / ORG_A (manager) | `SELECT th.as_user('oidc\|carol'), corpus.record_manager_decision('SYN_DEC_0', '30000000-0000-0000-0000-0000000000a1', 'Choix fictif', 'Motif', '2021-01-01')` | ERROR 42501 | ERROR 42501 | PASS |
| QM03 | Décision enregistrée (auteur, date, motif) ; version « decided » ACTIVE de famille manager_decision | foret_app / ORG_A (manager) | `SELECT d.decided_by = '00000000-0000-0000-0000-0000000000a2' AND v.status = 'ACTIVE' AND v.review_status = 'decided' AND v.rule_family = 'manager_decision' FROM corpus.manager_decision d JOIN corpus.rule_version v ON v.id = d.rule_version_id WHERE d.id = (SELECT id FROM dec WHERE k = 'd1')` | true | true | PASS |
| QM04 | Relation humaine « contradicts_regulatory » → conflit ouvert ; l'obligation reste ACTIVE et visible | foret_app / ORG_A (manager) | `SELECT (SELECT status FROM corpus.conformity_conflict WHERE manager_decision_id = (SELECT id FROM dec WHERE k = 'd1')) \|\| '/' \|\| (SELECT status FROM corpus.rule_version WHERE id = '5a810000-0000-0000-0000-000000000002') \|\| '/' \|\| (SELECT count(*) FROM corpus.open_conformity_conflicts)` | open/ACTIVE/1 | open/ACTIVE/1 | PASS |
| QM05 | Sans relation humaine, aucun conflit (aucune détection sémantique) | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM corpus.conformity_conflict WHERE manager_decision_id = (SELECT id FROM dec WHERE k = 'd2')` | 0 | 0 | PASS |
| QA21 | Règle de famille manager_decision créée hors de corpus.record_manager_decision() : refusée | foret_app / ORG_A (manager) | `INSERT INTO corpus.rule (code, scope, organization_id, rule_family) VALUES ('SYN_DEC_X', 'organization', '00000000-0000-0000-0000-0000000000a1', 'manager_decision')` | ERROR 42501 | ERROR 42501 | PASS |
| QA21b | Version manager_decision parvenue au circuit (insertion simulée) : activation refusée | foret_app / ORG_A (manager) | `SELECT th.c_activate('rule_version', '5a850000-0000-0000-0000-000000000001')` | ERROR 23514 | ERROR 23514 | PASS |
| QM06 | « contradicts_regulatory » vers une recommandation technique refusé | foret_app / ORG_A (manager) | `INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation, note) SELECT rule_version_id, '5a830000-0000-0000-0000-000000000001', 'contradicts_regulatory', 'x' FROM corpus.manager_decision WHERE id = (SELECT id FROM dec WHERE k = 'd2')` | ERROR 23514 | ERROR 23514 | PASS |
| QM07 | « deviates_from » vers une recommandation : enregistré, sans conflit de conformité | foret_app / ORG_A (manager) | `WITH r AS (INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation, note) SELECT rule_version_id, '5a830000-0000-0000-0000-000000000001', 'deviates_from', 'Écart technique motivé' FROM corpus.manager_decision WHERE id = (SELECT id FROM dec WHERE k = 'd2') RETURNING 1) SELECT count(*) \|\| '/' \|\| (SELECT count(*) FROM corpus.conformity_conflict WHERE manager_decision_id = (SELECT i…` | 1/0 | 1/0 | PASS |
| QM08 | Conflit non supprimable par le rôle applicatif | foret_app / ORG_A (manager) | `DELETE FROM corpus.conformity_conflict` | ERROR 42501 | ERROR 42501 | PASS |
| QM09 | Relation d'une décision posée par un non-manager refusée | foret_app / ORG_A (manager) | `SELECT th.as_user('oidc\|carol'), 1 FROM (SELECT 1) x; INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation, note) SELECT rule_version_id, '5a810000-0000-0000-0000-000000000002', 'contradicts_regulatory', 'x' FROM corpus.manager_decision WHERE id = (SELECT id FROM dec WHERE k = 'd2')` | ERROR 42501 | ERROR 42501 | PASS |
| QM10 | Accusé de réception motivé : le conflit reste visible | foret_app / ORG_A (manager) | `SELECT status \|\| '/' \|\| (SELECT count(*) FROM corpus.open_conformity_conflicts) FROM corpus.conformity_conflict WHERE manager_decision_id = (SELECT id FROM dec WHERE k = 'd1')` | acknowledged/1 | acknowledged/1 | PASS |
| QM11 | Décision remplacée → conflit fermé automatiquement, motif « decision_superseded » | foret_app / ORG_A (manager) | `SELECT status \|\| '/' \|\| closed_reason FROM corpus.conformity_conflict WHERE manager_decision_id = (SELECT id FROM dec WHERE k = 'd1')` | closed/decision_superseded | closed/decision_superseded | PASS |
| QP01 | Promotion sans habilitation « validator » plateforme refusée | foret_app / ORG_A (manager) | `SELECT corpus.promote('document', '5a300000-0000-0000-0000-000000000007', 'x')` | ERROR 42501 | ERROR 42501 | PASS |
| QP02 | Objet synthétique jamais promu | foret_app / ORG_A (manager) | `SELECT corpus.promote('document', '5a300000-0000-0000-0000-000000000001', 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| QP03 | Source non ACTIVE refusée | foret_app / ORG_A (manager) | `SELECT corpus.promote('document', '5a300000-0000-0000-0000-000000000009', 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| QP04 | Dépendance non promue (citation avant son document) refusée | foret_app / ORG_A (manager) | `SELECT corpus.promote('citation', '5a400000-0000-0000-0000-000000000004', 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| QP05 | Cible plateforme : nouvel objet (autre UUID, portée plateforme), source inchangée, même empreinte | foret_app / ORG_A (manager) | `SELECT (t.id <> s.id AND t.scope = 'platform' AND s.scope = 'organization' AND s.status = 'ACTIVE' AND t.content_hash = s.content_hash)::text FROM corpus.source_document s, corpus.source_document t WHERE s.id = '5a300000-0000-0000-0000-000000000007' AND t.id = (SELECT id FROM prm WHERE k = 'doc')` | true | true | PASS |
| QP06 | Version de règle promue : même empreinte que la source (UUID, portée, règle tête différents), même période | foret_app / ORG_A (manager) | `SELECT (t.content_hash = s.content_hash AND t.id <> s.id AND t.rule_id <> s.rule_id AND t.effective_from = s.effective_from AND t.effective_to IS NOT DISTINCT FROM s.effective_to)::text FROM corpus.rule_version s, corpus.rule_version t WHERE s.id = '5a840000-0000-0000-0000-000000000001' AND t.id = (SELECT id FROM prm WHERE k = 'rule')` | true | true | PASS |
| QP07 | Provenance enregistrée : source, organisation, empreinte source, demandeur | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM corpus.promotion WHERE source_organization_id = '00000000-0000-0000-0000-0000000000a1' AND requested_by = '00000000-0000-0000-0000-0000000000a9' AND source_content_hash IS NOT NULL` | 4 | 4 | PASS |
| QP08 | Décision du gestionnaire jamais promue | foret_app / ORG_A (manager) | `SELECT corpus.promote('rule_version', (SELECT rule_version_id FROM corpus.manager_decision WHERE id = (SELECT id FROM dec WHERE k = 'd2')), 'x')` | ERROR 23514 | ERROR 23514 | PASS |
| QP09 | Contenu de la cible modifié : activation refusée (empreinte ≠ source) | foret_app / ORG_A (manager) | `SELECT corpus.review('rule_version', (SELECT id FROM prm WHERE k = 'rule2'), 'activate')` | ERROR 23514 | ERROR 23514 | PASS |
| QP10 | Période de la cible ≠ période de la source : activation refusée (contrôle séparé de l'empreinte) | foret_app / ORG_A (manager) | `SELECT corpus.review('rule_version', (SELECT id FROM prm WHERE k = 'rule2'), 'activate')` | ERROR 23514 | ERROR 23514 | PASS |
| QP11 | Changement de portée d'une ligne existante refusé, même pour le propriétaire | foret_owner / ORG_A (manager) | `UPDATE corpus.source_document SET scope = 'platform', organization_id = NULL WHERE id = '5a300000-0000-0000-0000-000000000005'` | ERROR 23514 | ERROR 23514 | PASS |
| QL01 | Autre organisation : aucun objet du corpus d'A visible | foret_app / ORG_B (manager) | `SELECT (SELECT count(*) FROM corpus.source_document WHERE organization_id IS NOT NULL) + (SELECT count(*) FROM corpus.rule_version WHERE organization_id IS NOT NULL) + (SELECT count(*) FROM corpus.manager_decision) + (SELECT count(*) FROM corpus.conformity_conflict)` | 0 | 0 | PASS |
| QL02 | Plateforme : ACTIVE visible de tous (document, citation, variable, version), brouillon promu invisible sans habilitation plateforme | foret_app / ORG_B (manager) | `SELECT (SELECT count(*) FROM corpus.source_document WHERE scope = 'platform') \|\| '/' \|\| (SELECT count(*) FROM corpus.rule_version WHERE scope = 'platform') \|\| '/' \|\| (SELECT count(*) FROM corpus.rule_version WHERE id = (SELECT id FROM prm WHERE k = 'rule2'))` | 1/1/0 | 1/1/0 | PASS |
| QL03 | Écriture dans le corpus d'une autre organisation refusée | foret_app / ORG_B (manager) | `INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, scope, organization_id) VALUES ('regulatory', 'x', 'X9', 'x', 'srgs', 'x', 'in_force', 'organization', '00000000-0000-0000-0000-0000000000a1')` | ERROR 42501 | ERROR 42501 | PASS |
| QL04 | Organisation, membre non habilité : ACTIVE visibles, brouillons et objets refusés invisibles | foret_app / ORG_A (read_only) | `SELECT (SELECT count(*) FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000001') \|\| '/' \|\| (SELECT count(*) FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000009') \|\| '/' \|\| (SELECT count(*) FROM corpus.rule_version WHERE id = '5a820000-0000-0000-0000-000000000015')` | 1/0/0 | 1/0/0 | PASS |
| QL05 | Habilité : brouillons et archives visibles ; ARCHIVED figé | foret_app / ORG_A (collaborator) | `SELECT (SELECT count(*) FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000009') \|\| '/' \|\| (SELECT status FROM corpus.term WHERE id = '5a500000-0000-0000-0000-000000000002')` | 1/ARCHIVED | 1/ARCHIVED | PASS |
| QL06 | Version ARCHIVED invisible à l'usage normal (pas d'élargissement de la RLS en 5A) | foret_app / ORG_A (read_only) | `SELECT count(*)::text FROM corpus.term WHERE id = '5a500000-0000-0000-0000-000000000002'` | 0 | 0 | PASS |
| QL07 | Audit : insertions journalisées pour chaque table du corpus | root / ORG_A (read_only) | `SELECT count(DISTINCT table_name)::text FROM audit.audit_event WHERE table_schema IN ('corpus', 'ref') AND table_name IN ('source_document', 'document_territory', 'citation', 'term', 'species_group', 'species_group_member', 'variable', 'rule', 'rule_version', 'rule_territory', 'rule_species', 'rule_parameter', 'rule_citation', 'rule_relation', 'manager_decision', 'conformity_conflict', 'promotion'…` | 21 | 21 | PASS |
| QL08 | Sans contexte : aucun objet d'organisation visible | foret_app / aucun | `SELECT ((SELECT count(*) FROM corpus.source_document WHERE organization_id IS NOT NULL) + (SELECT count(*) FROM corpus.manager_decision))::text` | 0 | 0 | PASS |
| QK01 | approved_by vers un document qui n'est pas un acte d'approbation : refusé | foret_app / ORG_A (manager) | `INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind) VALUES ('5b300000-0000-0000-0000-000000000004', '5b300000-0000-0000-0000-000000000001', 'approved_by')` | ERROR 23514 | ERROR 23514 | PASS |
| QK02 | Lien d'un document vers lui-même refusé | foret_app / ORG_A (manager) | `INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind) VALUES ('5b300000-0000-0000-0000-000000000004', '5b300000-0000-0000-0000-000000000004', 'supersedes')` | ERROR 23514 | ERROR 23514 | PASS |
| QK03 | supersedes entre documents synthétique et réel refusé | foret_app / ORG_A (manager) | `INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind) VALUES ('5b300000-0000-0000-0000-000000000005', '5b300000-0000-0000-0000-000000000001', 'supersedes')` | ERROR 23514 | ERROR 23514 | PASS |
| QK04 | Plusieurs documents remplacés par un seul (fusion de régions) : liens multiples | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM corpus.document_link WHERE from_document_id = '5b300000-0000-0000-0000-000000000004' AND link_kind = 'supersedes'` | 2 | 2 | PASS |
| QK05 | Lien posé par un autre que le transcripteur du document refusé | foret_app / ORG_A (manager) | `SELECT th.as_user('oidc\|carol'), 1 FROM (SELECT 1) x; INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind) VALUES ('5b300000-0000-0000-0000-000000000003', '5b300000-0000-0000-0000-000000000001', 'amended_by')` | ERROR 42501 | ERROR 42501 | PASS |
| QK06 | Empreinte document-v2 : les liens comptent (ajout d'un lien → empreinte différente) | foret_app / ORG_A (manager) | `SELECT (corpus.content_hash(corpus.content_document('5b300000-0000-0000-0000-000000000004')) <> corpus.content_hash(corpus.content_document('5b300000-0000-0000-0000-000000000004') - 'links' \|\| '{"links": []}'))::text \|\| '/' \|\| (corpus.content_document('5b300000-0000-0000-0000-000000000004') ->> 'spec')` | true/document-v2 | true/document-v2 | PASS |
| QK07 | Ordre d'insertion des liens sans effet sur l'empreinte (tri canonique) | foret_app / ORG_A (manager) | `SELECT jsonb_array_length(corpus.content_document('5b300000-0000-0000-0000-000000000004') -> 'links')::text \|\| '/' \|\| ((corpus.content_document('5b300000-0000-0000-0000-000000000004') -> 'links' -> 0 ->> 'kind'))` | 3/approved_by | 3/approved_by | PASS |
| QK08 | Activation avec un acte d'approbation non ACTIVE refusée | foret_app / ORG_A (collaborator) | `SELECT corpus.review('document', '5b300000-0000-0000-0000-000000000004', 'activate')` | ERROR 23514 | ERROR 23514 | PASS |
| QK09 | Activation une fois les documents liés ACTIVE | foret_app / ORG_A (collaborator) | `SELECT status FROM corpus.source_document WHERE id = '5b300000-0000-0000-0000-000000000004'` | ACTIVE | ACTIVE | PASS |
| QK10 | Lien ajouté à un document ACTIVE refusé (élément figé) | foret_app / ORG_A (manager) | `INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind) VALUES ('5b300000-0000-0000-0000-000000000004', '5b300000-0000-0000-0000-000000000005', 'amended_by')` | ERROR 23514 | ERROR 23514 | PASS |
| QK12 | Statut de vérification hors liste refusé | foret_app / ORG_A (manager) | `UPDATE corpus.source_document SET source_verification = 'verified', source_verification_note = 'x' WHERE id = '5b300000-0000-0000-0000-000000000005'` | ERROR 23514 | ERROR 23514 | PASS |
| QK13 | « metadata_only » avec un fichier refusé (jamais de fichier, de page ou d'empreinte inventés) | foret_app / ORG_A (manager) | `UPDATE corpus.source_document SET source_verification = 'metadata_only', source_verification_note = 'Métadonnées seules' WHERE id = '5b300000-0000-0000-0000-000000000005'` | ERROR 23514 | ERROR 23514 | PASS |
| QK14 | Statut de vérification qualifié sans justification refusé | foret_app / ORG_A (manager) | `UPDATE corpus.source_document SET source_verification = 'official_copy' WHERE id = '5b300000-0000-0000-0000-000000000005'` | ERROR 23514 | ERROR 23514 | PASS |
| QK15 | Le statut de vérification fait partie de l'empreinte du document (document-v2) | foret_app / ORG_A (manager) | `SELECT (corpus.content_hash(corpus.content_document('5b300000-0000-0000-0000-000000000005')) <> corpus.content_hash(jsonb_set(corpus.content_document('5b300000-0000-0000-0000-000000000005'), '{source_verification}', '"official_copy"')))::text \|\| '/' \|\| (corpus.content_document('5b300000-0000-0000-0000-000000000005') ->> 'source_verification')` | true/unknown | true/unknown | PASS |
| QK16 | « official_notice » avec un fichier refusé (notice seule : jamais de fichier ni d'empreinte) | foret_app / ORG_A (manager) | `UPDATE corpus.source_document SET source_verification = 'official_notice', source_verification_note = 'Notice', url = 'https://exemple.invalid/notice' WHERE id = '5b300000-0000-0000-0000-000000000005'` | ERROR 23514 | ERROR 23514 | PASS |
| QK17 | « official_notice » sans URL de la notice refusée | foret_app / ORG_A (manager) | `INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, is_synthetic, source_verification, source_verification_note, scope, organization_id) VALUES ('regulatory', 'Émetteur fictif (test)', 'SYN_NOTICE_X', '1', 'approval_act', 'Acte fictif', 'in_force', true, 'official_notice', 'Notice fictive', 'organization', '00000000-0000-0…` | ERROR 23514 | ERROR 23514 | PASS |
| QK18 | Notice officielle sans fichier acceptée : aucune pièce jointe, aucune empreinte | foret_app / ORG_A (manager) | `WITH d AS (INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, is_synthetic, url, source_verification, source_verification_note, scope, organization_id) VALUES ('regulatory', 'Émetteur fictif (test)', 'SYN_NOTICE', '1', 'approval_act', 'Acte fictif', 'in_force', true, 'https://exemple.invalid/notice', 'official_notice', 'N…` | true | true | PASS |
| QK19 | copy_of entre documents de types différents refusé | foret_app / ORG_A (manager) | `INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind) SELECT '5b300000-0000-0000-0000-000000000005', id, 'copy_of' FROM corpus.source_document WHERE document_code = 'SYN_NOTICE'` | ERROR 23514 | ERROR 23514 | PASS |
| QS01 | Commune de la région 91, 2025 : nouveau schéma seul (l'ancien est hors vigueur) | foret_app / ORG_A (manager) | `SELECT string_agg(document_code, ',' ORDER BY document_code) FROM corpus.candidate_documents('5b100000-0000-0000-0000-000000000031', '2025-06-01', 'regulatory', 'srgs')` | SYN_NEW | SYN_NEW | PASS |
| QS02 | Même commune, 2020 : ancien schéma de sa région seulement (pas celui de la région 92) | foret_app / ORG_A (manager) | `SELECT string_agg(document_code, ',' ORDER BY document_code) FROM corpus.candidate_documents('5b100000-0000-0000-0000-000000000031', '2020-06-01', 'regulatory', 'srgs')` | SYN_OLD_A | SYN_OLD_A | PASS |
| QS03 | Borne de fin exclue : à la date de fin, l'ancien schéma n'est plus candidat | foret_app / ORG_A (manager) | `SELECT string_agg(document_code, ',' ORDER BY document_code) FROM corpus.candidate_documents('5b100000-0000-0000-0000-000000000031', '2024-04-15', 'regulatory', 'srgs')` | SYN_NEW | SYN_NEW | PASS |
| QS04 | Commune dans une SER qui intersecte la région 91 mais située en région 92 : aucun document de la région 91 | foret_app / ORG_A (manager) | `SELECT coalesce(string_agg(document_code, ','), '∅') FROM corpus.candidate_documents('5b100000-0000-0000-0000-000000000032', '2025-06-01', 'regulatory', NULL)` | ∅ | ∅ | PASS |
| QS05 | Statut et relecture renvoyés (diagnostic, pas une sélection juridique) | foret_app / ORG_A (manager) | `SELECT status \|\| '/' \|\| review_status FROM corpus.candidate_documents('5b100000-0000-0000-0000-000000000031', '2025-06-01', 'regulatory', 'srgs')` | ACTIVE/validated | ACTIVE/validated | PASS |
| QS06 | RLS : une autre organisation ne voit aucun candidat | foret_app / ORG_B (manager) | `SELECT count(*)::text FROM corpus.candidate_documents('5b100000-0000-0000-0000-000000000031', '2025-06-01', 'regulatory', NULL)` | 0 | 0 | PASS |
| QS07 | RLS : liens d'une autre organisation invisibles | foret_app / ORG_B (manager) | `SELECT count(*)::text FROM corpus.document_link` | 0 | 0 | PASS |
| QK11 | Audit des liens | root / ORG_B (manager) | `SELECT count(*)::text FROM audit.audit_event WHERE table_schema = 'corpus' AND table_name = 'document_link' AND operation = 'INSERT'` | 3 | 3 | PASS |
| LD01 | Chargement CSV de l'exemple : 2 parcelles cadastrales, 1 parcelle forestière, 2 UG, 2 liens | foret_app / ORG_A (manager) | `SELECT (SELECT count(*) FROM core.cadastral_parcel cp WHERE cp.property_id = p.id) \|\| ',' \|\| (SELECT count(*) FROM core.forest_parcel f WHERE f.property_id = p.id) \|\| ',' \|\| (SELECT count(*) FROM core.management_unit m WHERE m.property_id = p.id) \|\| ',' \|\| (SELECT count(*) FROM core.mu_cadastral_link l WHERE l.property_id = p.id) FROM core.property p WHERE p.name = 'Propriété exemple (synthétique)…` | 2,1,2,2 | 2,1,2,2 | PASS |
| LD02 | Exemple : Σ UG déclarées − surface PSG déclarée = 0 ; Σ cadastre − surface cadastrale déclarée = 0 | foret_app / ORG_A (manager) | `SELECT g.mu_minus_psg_ha \|\| '/' \|\| round(g.cadastral_sum_minus_declared_ha, 4) FROM core.property_declared_area_gap g JOIN core.property p ON p.id = g.property_id WHERE p.name = 'Propriété exemple (synthétique)'` | 0.0000/0.0000 | 0.0000/0.0000 | PASS |
| LD03 | Chargement cassé (lien vers une parcelle absente) : rien n'est chargé (tout ou rien) | foret_app / ORG_A (manager) | `SELECT (SELECT count(*) FROM core.property WHERE name LIKE 'Propriété exemple cassée%') \|\| '/' \|\| (SELECT count(*) FROM core.cadastral_parcel WHERE insee_code = '71998')` | 0/0 | 0/0 | PASS |
| LD04 | Chargement audité au nom de l'identité résolue (alice) | foret_app / ORG_A (manager) | `SELECT count(*)::text FROM audit.audit_event e JOIN core.property p ON e.row_id = p.id::text WHERE p.name = 'Propriété exemple (synthétique)' AND e.table_name = 'property' AND e.actor_user_id = '00000000-0000-0000-0000-0000000000a2'` | 1 | 1 | PASS |
| R63 | Seed ref.unit / ref.metric identique au catalogue TypeScript @foret/units | postgres / aucun | `SELECT … FROM ref.unit, ref.metric (comparé à UNITS, METRICS)` | 21 unités, 10 métriques identiques | 21 unités, 10 métriques identiques | PASS |

## 8. Tests spatiaux — EXECUTED (Docker PostGIS)

| Id | Contrôle | Statut |
| --- | --- | --- |
| S01 | Surface d'un carré Lambert-93 de 100 m de côté = 1 ha | PASS (Docker : obtenu 1.000000000) |
| S02 | Surface refusée hors Lambert-93 (SRID 4326 → NULL) | PASS (Docker : obtenu NULL) |
| S03 | Intersection de deux carrés décalés de 50 m = 0,5 ha | PASS (Docker : obtenu 0.500000000) |
| S04 | Reprojection WGS84 → Lambert-93 : SRID 2154 | PASS (Docker : obtenu 2154) |
| S05 | Géométrie sans SRID refusée par to_l93 (NULL) | PASS (Docker : obtenu NULL) |
| S06 | Polygone auto-intersectant refusé par le domaine (ST_IsValid) | PASS (Docker : obtenu ERROR 23514) |
| S07 | Mauvais SRID refusé par le domaine Lambert-93 | PASS (Docker : obtenu ERROR 22023) |
| S08 | Index GiST présents sur les géométries | PASS (Docker : obtenu 3) |
| G01 | Surface SIG calculée automatiquement (UG1 = 1 ha) | PASS (Docker : obtenu 1.000000) |
| G02 | Recouvrement UG1 ∩ UG2 détecté : 0,5 ha | PASS (Docker : obtenu UG1/UG2=0.500000) |
| G03 | Trou dans la parcelle forestière 1 : 0,3 ha | PASS (Docker : obtenu 0.300000) |
| G04 | UG3 déborde de sa parcelle forestière de 0,2 ha | PASS (Docker : obtenu UG3=0.200000) |
| G05 | Écart déclaré / SIG affiché sans verdict (UG2 : 1,1 déclaré, 1,0 SIG) | PASS (Docker : obtenu 1.1000/1.0000/-0.1000) |
| G06 | Intersection UG1 ∩ parcelle cadastrale = 1 ha ; UG2 ∩ parcelle = 0,7 ha | PASS (Docker : obtenu 1.000000,0.700000) |
| G07 | Part d'UG2 non couverte par ses parcelles cadastrales liées : 0,3 ha | PASS (Docker : obtenu UG2=0.300000) |
| G08 | Géométrie auto-intersectante refusée à l'enregistrement | PASS (Docker : obtenu ERROR 23514) |
| G09 | Import WGS84 : géométrie normalisée en EPSG:2154, originale conservée en 4326 | PASS (Docker : obtenu 2154/4326) |
| G10 | Import d'une géométrie invalide sans réparation autorisée : refus | PASS (Docker : obtenu ERROR 22023) |
| G11 | Réparation autorisée : consignée et listée à relire | PASS (Docker : obtenu 1) |
| G12 | B n'obtient aucune anomalie sur une propriété de A | PASS (Docker : obtenu 0) |
| G13 | Index GiST sur les géométries du foncier | PASS (Docker : obtenu 3) |
| SR01 | PostGIS installé dans le schéma public | PASS (Docker : obtenu public) |
| SR02 | foret_app : USAGE sur le schéma de PostGIS, jamais CREATE | PASS (Docker : obtenu true/false) |
| SR03 | search_path de l'application déclaré sur le rôle foret_app | PASS (Docker : obtenu public) |
| SR04 | Aucune fonction métier n'appelle PostGIS sans qualification ni search_path figé | PASS (Docker : obtenu aucune) |
| SR05 | Rôle et search_path effectifs = ceux de l'application | PASS (Docker : obtenu foret_app / public) |
| SR06 | geo.area_ha : carré de 100 m en Lambert-93 = 1 ha | PASS (Docker : obtenu 1) |
| SR07 | geo.area_ha : géométrie hors Lambert-93 → NULL | PASS (Docker : obtenu NULL) |
| SR08 | geo.area_ha inliné dans une requête (somme sur deux lignes : 1 + 2 ha) | PASS (Docker : obtenu 3) |
| SR09 | geo.to_l93 : point WGS84 (4,5° E ; 46,6° N) reprojeté en EPSG:2154, dans l'emprise Lambert-93 | PASS (Docker : obtenu 2154/true) |
| SR10 | geo.to_l93 : géométrie sans SRID → NULL (aucun SRID supposé) | PASS (Docker : obtenu NULL) |
| SR11 | geo.intersection_area_ha : recouvrement de 50 m × 100 m = 0,5 ha ; disjoints = 0 | PASS (Docker : obtenu 0.5/0) |
| SR12 | Colonne générée area_sig_ha calculée à l'insertion par foret_app (cas de l'échec initial) | PASS (Docker : obtenu 1) |
| SR13 | Parcelle cadastrale sans géométrie insérée par foret_app (area_sig_ha NULL) | PASS (Docker : obtenu NULL) |
| SR14 | geo.area_ha avec search_path = pg_catalog | PASS (Docker : obtenu 1) |
| SR15 | geo.intersection_area_ha et geo.to_l93 avec search_path = pg_catalog | PASS (Docker : obtenu 0.5/2154) |
| SR16 | Colonne générée calculée avec search_path = pg_catalog | PASS (Docker : obtenu 2) |
| SR17 | Contrôle topologique (search_path figé) avec search_path = pg_catalog : recouvrement des deux parcelles de test = 1 ha | PASS (Docker : obtenu 1/1.0000) |
| SR18 | Import GeoJSON (search_path figé) avec search_path = pg_catalog : import inconnu refusé proprement | PASS (Docker : obtenu ERROR 42501) |
| SG01 | Position mesurée : point Lambert-93 avec source et méthode accepté | IMPLEMENTED_NOT_RUNTIME_TESTED |
| SG02 | Position « measured » sans géométrie refusée | IMPLEMENTED_NOT_RUNTIME_TESTED |
| SG03 | Géométrie avec position « unknown » refusée (aucune position inventée) | IMPLEMENTED_NOT_RUNTIME_TESTED |
| SG04 | Point en WGS84 (EPSG:4326) refusé : seule la géométrie Lambert-93 est stockée | IMPLEMENTED_NOT_RUNTIME_TESTED |
| SG05 | Vue des révisions actives : géométrie exposée | IMPLEMENTED_NOT_RUNTIME_TESTED |
| SG06 | Placettes existantes sans position : statut « unknown », aucune géométrie | IMPLEMENTED_NOT_RUNTIME_TESTED |
| SG07 | Index GiST sur la position des placettes | IMPLEMENTED_NOT_RUNTIME_TESTED |

## 9. Inventaire des limitations

| Élément | Statut | Raison |
| --- | --- | --- |
| Monorepo pnpm + TypeScript strict | TESTED | Liens de workspace créés hors ligne ; `tsc --noEmit` sans erreur |
| @foret/core-types (Measure, Outcome, somme déterministe) | TESTED | Tests C01–C02 |
| @foret/units (catalogue, conversions, refus des dimensions) | TESTED | Tests U01–U16 |
| @foret/expression (formules JSON sûres) | TESTED | Tests E01–E10 |
| @foret/inventory-protocol (InventoryProtocol / Version, validation) | TESTED | Tests P01–P19 |
| Facteurs d’expansion : plein, surfacique, concentrique, relascope, personnalisé | TESTED | Tests D01–D16 |
| Inventaire typologique | TESTED | Tests D17–D20 (typologie synthétique) |
| N/ha, G/ha, Dm, Dg, composition, classes de diamètre | TESTED | Tests D01–D28 |
| Hdom par définition versionnée (aucune par défaut) | TESTED | Tests D45–D52 ; aucune définition réelle chargée |
| Architecture des tarifs de cubage (NO_ACTIVE_TARIFF) | TESTED | Tests D53–D60, T01–T09 avec tarif synthétique ; aucun tarif réel |
| Déterminisme et non-mutation des entrées | TESTED | Tests D61–D63 |
| Frontières du cœur pur (pas de réseau, horloge, base, IA, UI) | TESTED | tooling/check-purity.ts + sonde négative |
| Migrations 0001–0005 non spatiales (+ seed 0004b) | TESTED | Appliquées sur PostgreSQL 16.15 (Ubuntu 16.15-0ubuntu0.24.04.1), seconde passe idempotente |
| Multi-organisation, RLS, contexte transactionnel | TESTED | Tests R01–R51, R59–R61 (ORG_A / ORG_B) |
| Audit (ajout seul, partitions sécurisées) | TESTED | Tests R13–R16, R34, R42, R52–R53 |
| Gouvernance : journal d’accès, conservation, suppression, exports (tables) | TESTED | Tests R11, R20–R22, R27–R29, R33, R43, R48 ; le processus d’export lui-même n’existe pas encore |
| Pièces jointes et sensibilité (pièces cadastrales confidentielles) | TESTED | Tests R10, R12, R18–R19, R30–R32 |
| Provenance SIG (métadonnées geo_import) | TESTED | Tests R23–R26 |
| Référentiels unités / métriques / essences | TESTED | Tests R55–R58, R63 |
| Migrations spatiales 0001s, 0004s, 0005s (geometry, SRID 2154, GiST, ST_IsValid, surfaces, intersections) | TESTED | Exécution réelle Docker PostGIS (docs/step-3/evidence/docker-postgis-2026-10-03) : 189/189 PASS |
| Tests spatiaux S01–S08 | TESTED | Exécution réelle Docker PostGIS (docs/step-3/evidence/docker-postgis-2026-10-03) : 189/189 PASS |
| Authentification (OIDC) | NOT_STARTED | Dépend de l’API Fastify (Phase B) ; la base ne stocke que auth_subject et refuse tout contexte sans appartenance active (testé) |
| Ports d’accès aux données (TenantTransactionRunner…) | WRITTEN_NOT_EXECUTED | Interfaces seulement ; implémentation pg/Kysely en Phase B |
| API Fastify, Next.js, MapLibre, Kysely | BLOCKED_BY_ENVIRONMENT | Registre npm inaccessible (403 « host not in allowlist ») |
| Vitest | BLOCKED_BY_ENVIRONMENT | npm inaccessible ; node:test utilisé derrière packages/testing/src/test-api.ts |
| CI GitHub Actions | WRITTEN_NOT_EXECUTED | CONFIGURED_NOT_EXECUTED : .github/workflows/ci.yml |
| Partitions mensuelles d’audit automatiques | IMPLEMENTED_NOT_RUNTIME_TESTED | audit.ensure_month_partition écrite ; la planification arrive avec le worker |
| Estimateur d’inventaire explicite et versionné (EstimatorDefinition) | TESTED | Tests X01–X12 ; 131 contrôles Phase A inchangés (results/regression-estimator.json) |
| Estimateurs area_weighted, stratified, custom ; correction de population finie ; stratification | NOT_STARTED | Déclarables, refusés au calcul (ESTIMATOR_NOT_IMPLEMENTED) tant que non définis et validés |
| Frontière d’identité en base (set_context_for_subject, set_context retiré au rôle applicatif) | TESTED | Tests I01–I11 |
| Vérification du token OIDC et tests d’intégration API (API-I01 à I07) | NOT_STARTED | Dépend de l’API Fastify (Phase B) ; contrats dans packages/db/src/ports.ts |
| Référentiel d’essences versionné (stable_code, noms datés, synonymes, parent, nomenclature) | TESTED | Tests SP01–SP07 ; seed resté provisoire (DEV_PROVISIONAL) |
| Choix d’un référentiel officiel d’essences | NOT_STARTED | Décision à prendre avant l’import des règles CNPF/SRGS |
| Étape 3 — foncier non spatial (propriétaires, propriétés, cadastre, parcelles forestières, UG, liens, accès par propriété) | TESTED | Tests L01–L32, L04b, L05b |
| Étape 3 — chargement CSV (gabarits, tout ou rien) | TESTED | Tests LD01–LD04 sur un exemple synthétique |
| Étape 3 — lecture et contrôle GeoJSON (@foret/geo-import) | TESTED | Tests GJ01–GJ25 |
| Étape 3 — géométries, EPSG:2154, surfaces SIG, recouvrements, trous, débordements, couverture cadastrale, import PostGIS (0006s) | TESTED | Exécution réelle Docker PostGIS (docs/step-3/evidence/docker-postgis-2026-10-03) : 189/189 PASS ; sur géométries synthétiques de test uniquement |
| Étape 3 — tests spatiaux G01–G13 (+ G09a/b, G11a/b) | TESTED | Exécution réelle Docker PostGIS (docs/step-3/evidence/docker-postgis-2026-10-03) : 189/189 PASS |
| Étape 3 — chiffrement par colonne des données propriétaires | NOT_STARTED | Nécessite la gestion de clés (Phase B) ; accès déjà restreint aux gestionnaires (L03, L19, L26, L30) |
| Étape 3 — carte MapLibre | BLOCKED_BY_ENVIRONMENT | npm inaccessible |
| Étape 3 — migration 0007 (provenance, liens parcelles forestières ↔ cadastre, statut de géométrie, INSEE/préfixe non forcés) | TESTED | Tests V01–V09 |
| Étape 3 — migration 0008 (valeurs déclarées par l’utilisateur, résolution des constats, confirm_commune_insee) | TESTED | Tests U01–U15 (U05b, U11b) |
| Accès de foret_app à PostGIS et search_path (0008s, tests SR01–SR18) | TESTED | Correction du premier échec Docker réel (st_srid introuvable) ; Exécution réelle Docker PostGIS (docs/step-3/evidence/docker-postgis-2026-10-03) : 189/189 PASS |
| Contrôle statique de l’ordre des migrations spatiales | TESTED | tooling/check-migration-order.ts ; détecte la référence en avant 0006s → 0007 corrigée |
| Étape 3 — Domaine des Combes, partie non spatiale | TESTED | Chargé en base de développement via le chemin applicatif ; contrôles : 0 donnée personnelle, 0 entité sans provenance, géométries « absent », second chargement refusé ; INSEE 71426/71115 sur déclaration utilisateur, préfixe vide (data/combes/out/RECONSTRUCTION_COMBES.md) |
| Étape 3 — Domaine des Combes, partie spatiale (géométries réelles, surfaces SIG, H 12 / H 40 / H 4 / H 50 / H 51) | NOT_STARTED | Hors périmètre validé : aucun fichier SIG fourni ; cartes annexes non géoréférencées ; aucune géométrie créée |
| Étape 4A — référentiels d’inventaire versionnés plateforme/organisation (0010) | TESTED | Tests RF01–RF23 (portée, versions figées, content_hash, conventions de classes avec diamètre représentatif) |
| Étape 4A — campagnes, placettes et révisions, comptages, arbres, affectations, décisions, historique (0011) | TESTED | Tests IN01–IN23, AS01–AS14, SL01–SL05, PD01–PD02, HV01, DS01, IR01–IR05 |
| Étape 4A — exécutions, résultats, incertitude, validations, comparaison historique (0012) | TESTED | Tests CR01–CR22 |
| Étape 4A — position des placettes (0011s) | IMPLEMENTED_NOT_RUNTIME_TESTED | Tests SG01–SG07 écrits ; à exécuter sous Docker PostGIS |
| Étape 4C — couverture des résultats agrégés (0013 : politique strict / usable_plots_only, compteurs, motifs) | TESTED | Tests CV01–CV14 (couverture ; fondement human_decision / inferred_from_source), CR11 mis à jour |
| Étape 4C — moteur pur @foret/inventory-engine (cohortes, surfaces, deux estimateurs, couverture, inputs_canonical/inputs_hash/provenance_snapshot) | TESTED | Tests IE01–IE44 (35 contrôles, cas synthétiques calculés à la main, invariance et sensibilité du hash) |
| Étape 4C — types d’estimateur par moteur (area_weighted pour le rapport ; mean_per_plot pondéré par surface refusé) | TESTED | Tests PE01–PE07, X02, X08 |
| Étape 4C — calcul Combes (2 exécutions append-only, base de développement) | TESTED (base de développement) | Contrôles K01–K44 recalculés en Python (tooling/inventory/check_combes_4c.py) ; rapport data/combes/inventaire/out4c/CALCUL_COMBES_4C.md (hors dépôt) ; règle de total v2 inférée de la source (277/277), v1 non établie |
| Étape 4D — validation Docker PostGIS (run-4d) | TESTED | Exécution de l’utilisateur 2026-10-03 : 309/309, 21/21, 18/18, 7/7, bout en bout 26/26, harnais 4/4 (docs/step-4/evidence/docker-postgis-4d-2026-10-03/) |
| Étape 5A — corpus : territoires, circuit de relecture, documents, citations, termes, groupes, variables, règles, décisions, conflits, promotion (0014–0017) | TESTED | Tests QT, QW, QD, QC, QG, QA, QH, QV, QM, QP, QL (124 contrôles, données synthétiques) ; conception validée (architecture rév. 2, schéma rév. 3) ; validée sous Docker PostGIS le 2026-10-04 : 433/433 (docs/step-5/evidence/docker-postgis-5a-2026-10-04/) |
| Étape 5A — paquets purs @foret/canonical et @foret/rule-corpus | TESTED | CN01–CN06, PC01–PC14, IE45 (empreinte d’entrée 4C figée) |
| Étape 5B — liens entre documents et sélection diagnostique (0018) | TESTED | Tests QK01–QK19, QS01–QS07 (26 contrôles, synthétiques) |
| Étape 5B — chargement documentaire réel (SRGS Bourgogne-Franche-Comté, COG 2026, SER G23) | TESTED | tooling/corpus/run-5b.sh (dernière exécution : locale, sur les fichiers téléchargés par le passage Docker ; validation Docker à rejouer) : PASS — Contrôles 5B : 287/287 PASS ; BLOCKED 2 ; INFO 23 ; auto-contrôle de la chaîne : 13/13 PASS |
| Étape 4D — chaîne Combes de bout en bout (sources → étape 3 → 4B → 4C), deux reconstructions, référence validée | TESTED | tooling/e2e/combes-e2e.sh : Contrôles de bout en bout Combes : 26/26 PASS (PostGIS : absent) |
| Kit Docker Desktop (PostGIS 16-3.4, runner, verify-spatial) | TESTED | Exécuté sur le poste Windows de l’utilisateur (3 passages, le dernier à 189/189) |
| Migration spatiale 0007s (cohérence statut ↔ géométrie) | TESTED | Exécution réelle Docker PostGIS (docs/step-3/evidence/docker-postgis-2026-10-03) : 189/189 PASS ; contrainte appliquée, pas de test dédié au refus d’une incohérence |
