#!/usr/bin/env bash
# 5D-D2c lot D : auto-contrôle par mutations des règles pures du lot D (Q-T3 : hauteur de découpe ou marchande, circonférence
# réellement mesurée, décroissance métrique, provenance des mesures) dans @foret/caliper-inventory et @foret/cubage.
# Modèle : selftest-lotc-engine-mutations.sh (non modifié). Chaque mutation est appliquée à une COPIE du paquet
# (packages/<paquet>/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne sont jamais modifiées. Les tests du paquet
# (existants + lot D) doivent échouer pour chaque mutation.
# Résultat : docs/phase-a/results/lotd-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lotd-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/caliper-inventory/.mut" "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot D (moteurs purs) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

prepare() {  # $1 paquet, $2 nom → copie du paquet
  local pkg="$ROOT/packages/$1"
  mkdir -p "$pkg/.mut/$2" && cp "$pkg/package.json" "$pkg/.mut/$2/" && cp -r "$pkg/src" "$pkg/test" "$pkg/.mut/$2/"
}
mutate() {  # $1 paquet, $2 nom, $3 fichier relatif, $4 motif, $5 remplacement (texte exact ; échec si absent)
  python3 - "$ROOT/packages/$1/.mut/$2/$3" "$4" "$5" <<'PY' || return 1
import sys
p, a, b = sys.argv[1], sys.argv[2], sys.argv[3]
s = open(p, encoding='utf-8').read()
if a not in s: sys.exit('motif introuvable : ' + a)
open(p, 'w', encoding='utf-8').write(s.replace(a, b))
PY
}
run_tests() {  # $1 paquet, $2 nom → code de sortie des tests
  (cd "$ROOT/packages/$1/.mut/$2" && node --test test/*.test.ts > "../$2.log" 2>&1); echo $?
}

ALL=1
for P in caliper-inventory cubage; do
  prepare "$P" temoin
  rc=$(run_tests "$P" temoin)
  echo "Témoin $P (aucune mutation) : code $rc ($(grep -E '^# (pass|fail)' "$ROOT/packages/$P/.mut/temoin.log" | tr '\n' ' '))" | tee -a "$REPORT"
  [ "$rc" = "0" ] || ALL=0
done
echo >> "$REPORT"

CASES=(
  "caliper-inventory|D01_estimated_without_method|src/engine.ts|  if ((r.provenance === 'ESTIMATED' \\|\\| r.provenance === 'CALCULATED') && (r.method ?? '').trim().length === 0) {|  if (false) {"
  "caliper-inventory|D02_imported_without_source|src/engine.ts|  if (r.provenance === 'IMPORTED' && (r.sourceRef ?? '').trim().length === 0)|  if (false)"
  "caliper-inventory|D03_provenance_without_value|src/engine.ts|    if (t.totalHeightM === null) out.push(blocking('PROVENANCE_WITHOUT_VALUE'|    if (false) out.push(blocking('PROVENANCE_WITHOUT_VALUE'"
  "caliper-inventory|D04_cut_above_total_height|src/engine.ts|    else if (t.totalHeightM !== null && isPos(t.totalHeightM) && c.valueM > t.totalHeightM)|    else if (false)"
  "caliper-inventory|D05_circumference_inconsistency_ignored|src/engine.ts|dmHeight === ci.heightM && dm.circumferenceCm !== ci.valueCm) {|dmHeight === ci.heightM && false) {"
  "caliper-inventory|D06_negative_dmm_accepted|src/engine.ts|Number.isFinite(d.valueCmPerM) && d.valueCmPerM >= 0)|Number.isFinite(d.valueCmPerM))"
  "caliper-inventory|D07_supplementary_always_added|src/engine.ts|  return t.supplementary === undefined ? base : { ...base, supplementary: t.supplementary };|  return { ...base, supplementary: t.supplementary ?? {} };"
  "cubage|D08_cut_definition_ignored|src/engine.ts|      if (i.cut === undefined \\|\\| !sameCut(i.cut, c.cut))|      if (i.cut === undefined)"
  "cubage|D09_circumference_height_ignored|src/engine.ts|      if (i.referenceHeightM === undefined \\|\\| c.heightM !== i.referenceHeightM)|      if (i.referenceHeightM === undefined)"
  "cubage|D10_missing_cut_height_as_zero|src/engine.ts|      if (c === undefined) return { ok: false, reason: 'CUT_HEIGHT_REQUIRED_NOT_MEASURED', missing: ['supplementary.cutHeight'] };|      if (c === undefined) return { ok: true, value: 0, unit: 'm', provenance: 'UNDECLARED' };"
  "cubage|D11_accepted_provenance_ignored|src/engine.ts|    if (i.acceptedProvenance !== undefined && !(i.acceptedProvenance as readonly string[]).includes(|    if (false && !(i.acceptedProvenance as readonly string[]).includes("
  "cubage|D12_undeclared_as_field_measured|src/engine.ts|      provenance[i.name] = t.supplementary?.totalHeight?.provenance ?? 'UNDECLARED';|      provenance[i.name] = t.supplementary?.totalHeight?.provenance ?? 'FIELD_MEASURED';"
  "cubage|D13_not_field_measured_hidden|src/engine.ts|  if (notField.length > 0) out.push(|  if (false) out.push("
  "cubage|D14_dmm_per_unit_ignored|src/engine.ts|  const den = convertValue(1, 'm', perUnit);|  const den = convertValue(1, 'm', 'm');"
  "cubage|D15_dmm_unit_ignored|src/engine.ts|  const num = convertValue(cmPerM, 'cm', unit);|  const num = convertValue(cmPerM, 'cm', 'cm');"
  "cubage|D16_cut_definition_not_required|src/catalogue.ts|    if (c === undefined) out.push(ci('METHOD_INPUT_CUT_MISSING'|    if (false) out.push(ci('METHOD_INPUT_CUT_MISSING'"
  "cubage|D17_reference_height_not_required|src/catalogue.ts|    if (i.referenceHeightM === undefined \\|\\| !(Number.isFinite(i.referenceHeightM) && i.referenceHeightM > 0)) out.push(|    if (false) out.push("
  "cubage|D18_provenance_not_traced|src/engine.ts|roundingNotApplied: e.roundingNotApplied, inputProvenance: provenance,|roundingNotApplied: e.roundingNotApplied, inputProvenance: {},"
)
N=0
printf '%-42s %-13s %s\n' "Mutation" "Résultat" "Tests" >> "$REPORT"
for c in "${CASES[@]}"; do
  IFS='|' read -r pkg name file from to <<< "$(printf '%s' "$c" | sed 's/\\|/\x01/g')"
  from=${from//$'\x01'/|}; to=${to//$'\x01'/|}
  N=$((N + 1))
  prepare "$pkg" "$name"
  if ! mutate "$pkg" "$name" "$file" "$from" "$to" 2>> "$REPORT"; then
    printf '%-42s %-13s %s\n' "$name" "ERREUR" "mutation non appliquée" | tee -a "$REPORT"; ALL=0; continue
  fi
  rc=$(run_tests "$pkg" "$name")
  log="$ROOT/packages/$pkg/.mut/$name.log"
  fails=$(grep -E '^# fail' "$log" | awk '{print $3}')
  if [ "$rc" != "0" ]; then res="DÉTECTÉE"; else res="NON_DÉTECTÉE"; ALL=0; fi
  printf '%-42s %-13s %s\n' "$name" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LDP?|LCP?|CAL|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
done
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot D (moteurs purs) : PASS (témoins 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot D (moteurs purs) : FAIL" | tee -a "$REPORT"; exit 1
fi
