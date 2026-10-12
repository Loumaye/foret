#!/usr/bin/env bash
# 5D-C2d : auto-contrôle par mutations du module pur de restitution @foret/pedo-restitution. Chaque mutation est appliquée
# à une COPIE du paquet (packages/pedo-restitution/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne sont jamais modifiées.
# Les tests unitaires du paquet doivent échouer pour chaque mutation (témoin non muté : tous PASS).
# Résultat : docs/phase-a/results/pedo-restitution-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PKG="$ROOT/packages/pedo-restitution"
MUT="$PKG/.mut"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/pedo-restitution-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$MUT"; }
trap cleanup EXIT
rm -rf "$MUT"; mkdir -p "$MUT"
{ echo "Auto-contrôle par mutations @foret/pedo-restitution — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

prepare() {  # $1 nom → copie du paquet
  mkdir -p "$MUT/$1" && cp "$PKG/package.json" "$MUT/$1/" && cp -r "$PKG/src" "$PKG/test" "$MUT/$1/"
}
mutate() {  # $1 nom, $2 fichier relatif, $3 motif, $4 remplacement (texte exact ; échec si absent)
  python3 - "$MUT/$1/$2" "$3" "$4" <<'PY' || return 1
import sys
p, a, b = sys.argv[1], sys.argv[2], sys.argv[3]
s = open(p, encoding='utf-8').read()
if a not in s: sys.exit('motif introuvable : ' + a)
open(p, 'w', encoding='utf-8').write(s.replace(a, b))
PY
}
run_tests() {  # $1 nom → code de sortie des tests
  (cd "$MUT/$1" && node --test test/*.test.ts > "$MUT/$1.log" 2>&1); echo $?
}

prepare temoin
TEMOIN=$(run_tests temoin)
echo "Témoin (aucune mutation) : code $TEMOIN ($(grep -E '^# (pass|fail)' "$MUT/temoin.log" | tr '\n' ' '))" | tee -a "$REPORT"
echo >> "$REPORT"

CASES=(
  "R01_non_evaluable_shown_as_zero|src/restitution.ts|valueAsRecorded: v.valueNumeric,|valueAsRecorded: v.valueNumeric ?? '0',"
  "R02_historical_shown_as_active|src/restitution.ts|(supersededAt === null ? 'ACTIVE' : 'HISTORICAL')|('ACTIVE' as RecordState)"
  "R03_reason_dropped|src/restitution.ts|reason: labelReason(v.reasonCode),|reason: null,"
  "R04_unit_confused|src/restitution.ts|unit: labelUnit(v.unitCode),|unit: labelUnit('deg'),"
  "R05_not_calculated_hidden|src/restitution.ts|if (active.length === 0) return 'NOT_CALCULATED';|if (active.length === 0) return 'UP_TO_DATE';"
  "R06_source_correction_ignored|src/restitution.ts|if (active.some((r) => r.source.recordId !== currentId)) return 'SOURCE_CORRECTED_NOT_RECALCULATED';|"
  "R07_replaced_method_hidden|src/restitution.ts|method: { ...v.method, label: methodLabel },|method: { ...v.method, lifecycleStatus: 'APPROVED_FOR_PROJECT', replacedBy: null, label: methodLabel },"
  "R08_display_rounded_2_decimals|src/labels.ts|return v.replace('.', ',');|return Number(v).toFixed(2).replace('.', ',');"
  "R09_refusal_ignores_visibility|src/restitution.ts|if (!x.propertyVisible \|\| x.property === null)|if (x.property === null)"
  "R10_version_order_ignored|src/restitution.ts|  return out;|  return [...rows];"
  "R11_unknown_reason_masked|src/labels.ts|label: l ?? \`\${code} (libellé non défini)\`|label: l ?? ''"
  "R12_notices_removed|src/restitution.ts|notices: NOTICES,|notices: [],"
)
ALL=1; N=0
printf '%-40s %-13s %s\n' "Mutation" "Résultat" "Tests" >> "$REPORT"
for c in "${CASES[@]}"; do
  IFS='|' read -r name file from to <<< "$(printf '%s' "$c" | sed 's/\\|/\x01/g')"
  from=${from//$'\x01'/|}; to=${to//$'\x01'/|}
  N=$((N + 1))
  prepare "$name"
  if ! mutate "$name" "$file" "$from" "$to" 2>> "$REPORT"; then
    printf '%-40s %-13s %s\n' "$name" "ERREUR" "mutation non appliquée" | tee -a "$REPORT"; ALL=0; continue
  fi
  rc=$(run_tests "$name")
  fails=$(grep -E '^# fail' "$MUT/$name.log" | awk '{print $3}')
  if [ "$rc" != "0" ]; then res="DÉTECTÉE"; else res="NON_DÉTECTÉE"; ALL=0; fi
  printf '%-40s %-13s %s\n' "$name" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -B2 'not ok' "$MUT/$name.log" | grep -o "C2DU-[0-9][0-9]" | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
done
echo >> "$REPORT"
if [ "$TEMOIN" = "0" ] && [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE @foret/pedo-restitution : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE @foret/pedo-restitution : FAIL" | tee -a "$REPORT"; exit 1
fi
