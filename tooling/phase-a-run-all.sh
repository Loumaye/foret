#!/usr/bin/env bash
# Phase A : exécute TOUT ce qui est exécutable dans l'environnement et consigne les sorties.
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
mkdir -p "$OUT"
cd "$ROOT"
bash tooling/phase-a-env.sh
node tooling/gen-reference-seed.ts
git diff --quiet -- packages/db/migrations/0004b_reference_seed.sql 2>/dev/null || echo "(seed régénéré)"
echo "== typecheck";   { tsc -p tsconfig.json --noEmit && echo "tsc : 0 erreur"; } 2>&1 | tee "$OUT/typecheck.txt"
echo "== purity";      node tooling/check-purity.ts 2>&1 | tee "$OUT/purity.txt"
echo "== dendro guard"; node tooling/check-dendro-guard.ts 2>&1 | tee "$OUT/dendro-guard.txt"   # 5D-D2c lot B (Q-T5)
echo "== unit tests";  node tooling/run-unit-tests.ts 2>&1 | tee "$OUT/unit-tests.summary.txt"
echo "== migration order"; node tooling/check-migration-order.ts 2>&1 | tee "$OUT/migration-order.txt"
echo "== db tests";    bash packages/db/scripts/test-db.sh 2>&1 | tee "$OUT/db-tests.summary.txt"
echo "== report";      node tooling/build-report.ts
