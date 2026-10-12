#!/usr/bin/env bash
# 5D-D2b.1 : auto-contrôle par mutations du moteur pur @foret/measurement-engine (modèle : selftest-pedo-engine-mutations.sh,
# non modifié). Chaque mutation est appliquée à une COPIE du paquet (packages/measurement-engine/.mut/<nom>/, supprimée à la
# fin) ; les sources du dépôt ne sont jamais modifiées.
# Les tests unitaires du paquet doivent échouer pour chaque mutation (témoin non muté : tous PASS).
# Résultat : docs/phase-a/results/measurement-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PKG="$ROOT/packages/measurement-engine"
MUT="$PKG/.mut"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/measurement-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$MUT"; }
trap cleanup EXIT
rm -rf "$MUT"; mkdir -p "$MUT"
{ echo "Auto-contrôle par mutations @foret/measurement-engine — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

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
  "M01_pi_3_14|src/engine.ts|const diameter = c / Math.PI;|const diameter = c / 3.14;"
  "M02_unknown_operator_as_gte|src/engine.ts|t.operator === 'GTE' ? (s >= 0|t.operator !== 'GT' ? (s >= 0"
  "M03_unknown_inclusivity_as_inclusive|src/engine.ts|if (s === 0) return incl === 'INCLUSIVE' ? 'yes'|if (s === 0) return incl !== 'EXCLUSIVE' ? 'yes'"
  "M04_height_1_30_supposed|src/engine.ts|if (effective === null) return nonEvaluable('MEASUREMENT_HEIGHT_UNKNOWN', ['measurement_height']);|if (effective === null) effective = dec('1.3');"
  "M05_explicit_threshold_ignored|src/engine.ts|if (explicit.length > 0) return pick(explicit, 'EXPLICIT');|"
  "M06_pending_inference_used|src/engine.ts|const validated = inferences.filter((i) => i.status === 'VALIDATED');|const validated = inferences.filter((i) => i.status !== 'REJECTED');"
  "M07_other_population_resolved|src/engine.ts|return 'UNRESOLVED';   // OTHER|return 'YES';   // OTHER"
  "M08_tie_rule_ignored|src/engine.ts|if (rule !== 'UNKNOWN' && !(rule === 'NEAREST' && p.rounding_tie_rule === 'UNSPECIFIED')) return null;|if (rule !== 'UNKNOWN') return null;"
  "M09_class_reading_as_measure|src/engine.ts|if (input.profile.rounding_rule === 'CLASS') return nonEvaluable('CLASS_READING_NOT_A_MEASURE', ['continuous_measurement']);|"
  "M10_conversion_of_diameter|src/engine.ts|if (d.measured_quantity !== 'CIRCUMFERENCE') return nonEvaluable('CONVERSION_SOURCE_NOT_CIRCUMFERENCE', ['circumference_reading']);|"
  "M11_mean_not_halved|src/engine.ts|return { value: half(add(dec(r1.value), mul(dec(r2.value), ratio))), unit: r1.unit };|return { value: add(dec(r1.value), mul(dec(r2.value), ratio)), unit: r1.unit };"
  "M12_quantity_mismatch_ignored|src/engine.ts|if (p.category_basis !== 'CONVERTED_VALUE_ALLOWED') return nonEvaluable('CATEGORY_QUANTITY_MISMATCH', [\`reference_quantity:\${ref.reference_quantity}\`]);|"
  "M13_reference_height_unknown_accepted|src/engine.ts|if (ref.reference_height_status === 'UNKNOWN') return nonEvaluable('REFERENCE_HEIGHT_UNKNOWN', ['reference_height']);|"
  "M14_fingerprint_without_context|src/fingerprint.ts|return pgJsonbSha256({ spec: FINGERPRINT_SPEC, inputs_hash: inputsHashHex, context });|return pgJsonbSha256({ spec: FINGERPRINT_SPEC, inputs_hash: inputsHashHex });"
  "M15_hard_coded_category|src/engine.ts|type Intermediates = Record<string, string \\| null>;|type Intermediates = Record<string, string \\| null>; export const DEFAULT_CATEGORIES = ['PB'];"
  "M16_binary_unit_conversion|src/decimal.ts|export function mul(a: Dec, b: Dec): Dec {|export function mul(a: Dec, b: Dec): Dec { return dec(String(decToNumber(a) * decToNumber(b)));"
  "M17_overlap_resolved_to_first|src/engine.ts|return inside.length > 1 ? { kind: 'OVERLAP' } : { kind: 'NONE' };|return inside.length > 1 ? { kind: 'ONE', code: inside[0]! } : { kind: 'NONE' };"
  "M18_rounding_unknown_ignored|src/engine.ts|if (res.canonical === null) return nonEvaluable('ROUNDING_RULE_UNKNOWN', ['rounding_rule', 'rounding_resolution']);|if (res.canonical === null) return null;"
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
  printf '%-40s %-13s %s\n' "$name" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -B2 'not ok' "$MUT/$name.log" | grep -o "D2B1U-[0-9][0-9]" | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
done
echo >> "$REPORT"
if [ "$TEMOIN" = "0" ] && [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE @foret/measurement-engine : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE @foret/measurement-engine : FAIL" | tee -a "$REPORT"; exit 1
fi
