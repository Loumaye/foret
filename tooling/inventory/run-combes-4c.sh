#!/usr/bin/env bash
# Base de développement Combes reconstruite de bout en bout (chaîne combes-chain.sh), puis historique des
# empreintes de développement (une ligne par reconstruction) et rapport 4C régénéré avec les tests unitaires.
# La non-régression automatisée est tooling/e2e/combes-e2e.sh (deux reconstructions indépendantes + référence).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
C="$ROOT/data/combes"; O="$C/inventaire/out4c"
bash "$ROOT/tooling/inventory/rebuild-combes-dev.sh"
cat "$O/hash-history-4c.tsv" >> "$C/inventaire/hash-history-4c.tsv"
cp "$C/inventaire/hash-history-4c.tsv" "$O/hash-history-4c.tsv"
node "$ROOT/tooling/run-unit-tests.ts" > "$O/unit-tests.txt" 2>&1 || { cat "$O/unit-tests.txt"; exit 1; }
python3 "$ROOT/tooling/inventory/check_combes_4c.py" "$C/inventaire/out4b" "$O" "$ROOT/tooling/inventory/export-calc-raw.sql" | tail -1
python3 "$ROOT/tooling/inventory/report_4c.py" "$C/inventaire/out4b" "$O" "$O/CALCUL_COMBES_4C.md"
