#!/usr/bin/env bash
# 5D-D2c lot F2 : auto-contrôle par mutations de la correspondance contrôlée export de campagne → moteurs
# (@foret/cubage campaign-input.ts : pente, surface parcourue, seuil, conversions exactes, essence et hauteur jamais supposées,
# estimateur jamais déduit, protocoles mélangés, fiche de méthode). Modèle : selftest-lotf-engine-mutations.sh (non modifié).
# Chaque mutation est appliquée à une COPIE du paquet (packages/cubage/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne
# sont jamais modifiées. Résultat : docs/phase-a/results/lotf2-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lotf2-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot F2 (correspondance export → moteurs) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

prepare() {  # $1 nom → copie du paquet cubage
  local pkg="$ROOT/packages/cubage"
  mkdir -p "$pkg/.mut/$1" && cp "$pkg/package.json" "$pkg/.mut/$1/" && cp -r "$pkg/src" "$pkg/test" "$pkg/.mut/$1/"
}
mutate() {  # $1 nom, $2 motif, $3 remplacement (texte exact ; échec si absent)
  python3 - "$ROOT/packages/cubage/.mut/$1/src/campaign-input.ts" "$2" "$3" <<'PY' || return 1
import sys
p, a, b = sys.argv[1], sys.argv[2], sys.argv[3]
s = open(p, encoding='utf-8').read()
if a not in s: sys.exit('motif introuvable : ' + a)
open(p, 'w', encoding='utf-8').write(s.replace(a, b))
PY
}
run_tests() {  # $1 nom → code de sortie des tests
  (cd "$ROOT/packages/cubage/.mut/$1" && node --test test/*.test.ts > "../$1.log" 2>&1); echo $?
}

ALL=1
prepare temoin
rc=$(run_tests temoin)
echo "Témoin cubage (aucune mutation) : code $rc ($(grep -E '^# (pass|fail)' "$ROOT/packages/cubage/.mut/temoin.log" | tr '\n' ' '))" | tee -a "$REPORT"
[ "$rc" = "0" ] || ALL=0
echo >> "$REPORT"

N=0
printf '%-42s %-13s %s\n' "Mutation" "Résultat" "Tests" >> "$REPORT"
case_() {  # $1 nom, $2 motif, $3 remplacement
  N=$((N + 1))
  prepare "$1"
  if ! mutate "$1" "$2" "$3" 2>> "$REPORT"; then printf '%-42s %-13s %s\n' "$1" "ERREUR" "mutation non appliquée" | tee -a "$REPORT"; ALL=0; return; fi
  local rc log fails
  rc=$(run_tests "$1"); log="$ROOT/packages/cubage/.mut/$1.log"; fails=$(grep -E '^# fail' "$log" | awk '{print $3}')
  if [ "$rc" != "0" ]; then res="DÉTECTÉE"; else res="NON_DÉTECTÉE"; ALL=0; fi
  printf '%-42s %-13s %s\n' "$1" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LF2|LF|LG|LE|LD|LC|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
}
case_ X01_slope_any_horizontal "  return slopeCorrection !== null && HORIZONTAL_SLOPE_CORRECTIONS.has(slopeCorrection) ? 'HORIZONTAL' : 'UNKNOWN';" "  return 'HORIZONTAL';"
case_ X02_census_area_completed "    const known = areas.length > 0 && areas.every((a) => a !== null);" "    const known = areas.length > 0;"
case_ X03_circumference_threshold_as_diameter "const dia = e.profile.thresholds.filter((t) => t.quantity === 'DIAMETER' &&" "const dia = e.profile.thresholds.filter((t) => (t.quantity === 'DIAMETER' || t.quantity === 'CIRCUMFERENCE') &&"
case_ X04_unknown_operator_accepted "t.unit !== null && (t.operator === 'GTE' || t.operator === 'GT'));" "t.unit !== null && true);"
case_ X05_float_unit_conversion "  return Number(num / d) / Number(den / d);" "  return (value * a.factor) / b.factor;"
case_ X06_species_assumed "speciesCode: t.species_code ?? t.species_label," "speciesCode: t.species_code ?? 'quercus_petraea',"
case_ X07_height_assumed_nominal "? { status: 'ACTUAL', valueM: t.dbh_measure_height_m } : { status: 'UNKNOWN' };" "? { status: 'ACTUAL', valueM: t.dbh_measure_height_m } : { status: 'NOMINAL' };"
case_ X08_estimator_deduced "estimator: e.estimator === null ? null :" "estimator: e.estimator === null ? { ref: 'AUTO', structure: {} as never } :"
case_ X09_mixed_protocols_ignored "  const sm = p.mixed_protocols ? 'mixed' : p.sampling_method;" "  const sm = p.sampling_method;"
case_ X10_accepted_provenance_dropped "  if (Array.isArray(i['accepted_provenance'])) out['acceptedProvenance'] = i['accepted_provenance'];" ""
case_ X11_dmm_unit_not_converted "        const numerator = convert(units, s.value, s.value_unit, 'cm');" "        const numerator = s.value;"
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot F2 (correspondance) : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot F2 (correspondance) : FAIL" | tee -a "$REPORT"; exit 1
fi
