#!/usr/bin/env bash
# Auto-contrôle du harnais de bout en bout : il doit ÉCHOUER quand il le faut.
#  ST01 sources absentes            → BLOCKED_BY_ENVIRONMENT (code 3), jamais PASS
#  ST02 source modifiée             → FAIL (code 1) avant toute chaîne
#  ST03 un comptage modifié (+1)    → FAIL : empreinte du contenu brut (CE08) et déterminisme A/B (CE90)
#  ST04 une valeur de résultat modifiée → FAIL : empreinte des résultats (CE14) et déterminisme (CE90)
# ST03/ST04 réutilisent les dossiers de travail d'une exécution réussie de combes-e2e.sh (E2E_WORK).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="${E2E_WORK:-${TMPDIR:-/tmp}/foret-e2e}"
SRC="${COMBES_SOURCES:-$ROOT/data/combes}"
OUT="$ROOT/docs/step-4/results/e2e/selftest.jsonl"; : > "$OUT"
T=$(mktemp -d)
rec() { printf '{"id": "%s", "title": "%s", "expected": "%s", "obtained": "%s", "verdict": "%s"}\n' "$1" "$2" "$3" "$4" "$([ "$3" = "$4" ] && echo PASS || echo FAIL)" | tee -a "$OUT"; }
cp "$ROOT/docs/step-4/results/e2e/status.json" "$T/status.saved" 2>/dev/null || true

COMBES_SOURCES="$T/vide" bash "$ROOT/tooling/e2e/combes-e2e.sh" >/dev/null 2>&1; rc=$?
rec ST01 "Sources absentes : BLOCKED_BY_ENVIRONMENT, code 3" "3/BLOCKED_BY_ENVIRONMENT" "$rc/$(python3 -c "import json;print(json.load(open('$ROOT/docs/step-4/results/e2e/status.json'))['status'])")"

mkdir -p "$T/src"; cp -r "$SRC/PSG_Domaine_des_Combes_ANONYMISE.pdf" "$SRC/pages" "$SRC/decisions-2026-10-03.sql" "$T/src/"; mkdir -p "$T/src/inventaire"
cp "$SRC/inventaire/Fiche_dinventaire.xlsx" "$T/src/inventaire/"; printf '\n-- modifié\n' >> "$T/src/decisions-2026-10-03.sql"
COMBES_SOURCES="$T/src" bash "$ROOT/tooling/e2e/combes-e2e.sh" >/dev/null 2>&1; rc=$?
rec ST02 "Source modifiée : FAIL avant toute chaîne, code 1" "1/FAIL" "$rc/$(python3 -c "import json;print(json.load(open('$ROOT/docs/step-4/results/e2e/status.json'))['status'])")"

if [ -d "$WORK/a/inventaire/out4b/db" ] && [ -f "$WORK/rls-audit-a.json" ]; then
  rm -rf "$T/m"; cp -r "$WORK/a" "$T/m"
  python3 - "$T/m/inventaire/out4b/db/db_tallies.csv" <<'PY'
import csv, sys
p = sys.argv[1]; rows = list(csv.DictReader(open(p, newline=''))); rows[0]['stem_count'] = str(int(rows[0]['stem_count']) + 1)
w = csv.DictWriter(open(p, 'w', newline=''), fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
PY
  python3 "$ROOT/tooling/e2e/check_e2e.py" "$T/m" "$WORK/b" "$WORK/rls-audit-a.json" "$SRC" "$ROOT/tooling/e2e/combes-golden.json" "$T/m.jsonl" > "$T/m.txt"; rc=$?
  rec ST03 "Comptage brut modifié (+1) : FAIL sur CE08 et CE90" "1/CE08 FAIL/CE90 FAIL" "$rc/$(grep -o 'CE08 [A-Z]*' "$T/m.txt")/$(grep -o 'CE90 [A-Z]*' "$T/m.txt")"
  rm -rf "$T/r"; cp -r "$WORK/a" "$T/r"
  python3 - "$T/r/inventaire/out4c/db/db4c_results.csv" <<'PY'
import csv, sys
p = sys.argv[1]; rows = list(csv.DictReader(open(p, newline='')))
i = next(i for i, r in enumerate(rows) if r['status'] == 'COMPUTED' and r['scope'] == 'stratum'); rows[i]['value'] = str(float(rows[i]['value']) * 1.000001)
w = csv.DictWriter(open(p, 'w', newline=''), fieldnames=list(rows[0].keys())); w.writeheader(); w.writerows(rows)
PY
  python3 "$ROOT/tooling/e2e/check_e2e.py" "$T/r" "$WORK/b" "$WORK/rls-audit-a.json" "$SRC" "$ROOT/tooling/e2e/combes-golden.json" "$T/r.jsonl" > "$T/r.txt"; rc=$?
  rec ST04 "Valeur de résultat modifiée (×1,000001) : FAIL sur CE14 et CE90" "1/CE14 FAIL/CE90 FAIL" "$rc/$(grep -o 'CE14 [A-Z]*' "$T/r.txt")/$(grep -o 'CE90 [A-Z]*' "$T/r.txt")"
else
  echo '{"id": "ST03-ST04", "verdict": "NOT_EXECUTED", "title": "dossiers de travail absents : lancer combes-e2e.sh avant"}' | tee -a "$OUT"
fi
[ -f "$T/status.saved" ] && cp "$T/status.saved" "$ROOT/docs/step-4/results/e2e/status.json"
rm -rf "$T"
n=$(grep -c '"verdict": "PASS"' "$OUT"); t=$(grep -c . "$OUT")
echo "Auto-contrôle du harnais : $n/$t PASS"; [ "$n" = "$t" ]
