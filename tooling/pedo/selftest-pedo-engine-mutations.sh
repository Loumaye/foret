#!/usr/bin/env bash
# 5D-C2c : auto-contrôle par mutations du moteur pur @foret/pedo-engine. Chaque mutation est appliquée à une COPIE du
# paquet (packages/pedo-engine/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne sont jamais modifiées.
# Les tests unitaires du paquet doivent échouer pour chaque mutation (témoin non muté : tous PASS).
# Résultat : docs/phase-a/results/pedo-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PKG="$ROOT/packages/pedo-engine"
MUT="$PKG/.mut"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/pedo-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$MUT"; }
trap cleanup EXIT
rm -rf "$MUT"; mkdir -p "$MUT"
{ echo "Auto-contrôle par mutations @foret/pedo-engine — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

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
  "M01_tan_replaced_by_sin|src/slope.ts|return 100 * Math.tan(deg / DEG_PER_RAD);|return 100 * Math.sin(deg / DEG_PER_RAD);"
  "M02_gon_factor|src/slope.ts|return value * 0.9;|return value;"
  "M03_domain_90_included|src/slope.ts|if (!(deg < 90))|if (!(deg <= 90))"
  "M04_unknown_unit_as_degrees|src/slope.ts|if (!isSlopeUnit(unit)) return fail('SLOPE_UNIT_NOT_SUPPORTED', [\`slope_unit:\${unit}\`]);|if (!isSlopeUnit(unit)) unit = 'deg';"
  "M05_missing_slope_defaults_to_zero|src/slope.ts|if (valueAsRecorded === null \|\| valueAsRecorded.trim() === '') return fail('SLOPE_NOT_OBSERVED', ['slope_value']);|if (valueAsRecorded === null \|\| valueAsRecorded.trim() === '') valueAsRecorded = '0';"
  "M06_adoption_ignored|src/plan.ts|if (!adopted) r.push|if (false) r.push"
  "M07_formula_unchecked|src/plan.ts|if (spec['formula'] !== SLOPE_METHOD.formula)|if (false)"
  "M08_metadata_only_accepted|src/plan.ts|if (method.contentStatus !== 'SPECIFICATION_LOADED')|if (false)"
  "M09_no_idempotence|src/plan.ts|prev.calculationFingerprint === p.expectedFingerprint) {|false) {"
  "M10_rounding_2_decimals|src/slope.ts|export const ROUNDING_DECIMALS = 4;|export const ROUNDING_DECIMALS = 2;"
  "M11_jsonb_key_order_alphabetic|src/pg-json.ts|if (x.length !== y.length) return x.length - y.length;|"
  "M12_fingerprint_without_context|src/plan.ts|return pgJsonbSha256({ spec: 'pedo-calc-fingerprint/1', inputs_hash: inputsHash, context });|return pgJsonbSha256({ spec: 'pedo-calc-fingerprint/1', inputs_hash: inputsHash });"
  "M13_replaced_method_accepted|src/plan.ts|if (method.lifecycleStatus === 'REPLACED' \|\| method.lifecycleStatus === 'DEPRECATED')|if (false)"
  "M14_negative_slope_accepted|src/slope.ts|if (!Number.isFinite(v) \|\| v < 0)|if (!Number.isFinite(v))"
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
  printf '%-40s %-13s %s\n' "$name" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -B2 'not ok' "$MUT/$name.log" | grep -o "C2CU-[0-9][0-9]" | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
done
echo >> "$REPORT"
if [ "$TEMOIN" = "0" ] && [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE @foret/pedo-engine : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE @foret/pedo-engine : FAIL" | tee -a "$REPORT"; exit 1
fi
