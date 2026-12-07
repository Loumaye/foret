#!/usr/bin/env bash
# 5D-D2c lot F : auto-contrôle par mutations des règles pures du lot F (volumes par UG, R-05 et règle du 2026-12-07 ; arbres
# ajoutés tardivement, décision 1) dans @foret/cubage (units.ts) et @foret/caliper-inventory (campaign.ts).
# Modèle : selftest-lotd-engine-mutations.sh (non modifié). Chaque mutation est appliquée à une COPIE du paquet
# (packages/<paquet>/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne sont jamais modifiées. Les tests du paquet
# (existants + lot D) doivent échouer pour chaque mutation.
# Résultat : docs/phase-a/results/lotf-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lotf-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/caliper-inventory/.mut" "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot F (moteurs purs) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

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
  'cubage|F01_plot_assigned_twice_accepted|src/units.ts|    if (plotUnit.has(a.plotId)) reasons.push(|    if (false) reasons.push('
  'cubage|F02_decision_not_required|src/units.ts|    if (a.decisionRef.trim().length === 0) reasons.push(|    if (false) reasons.push('
  "cubage|F03_partial_per_ha_given|src/units.ts|        volumePerHa: ne('PARTIAL_TOTAL_NO_PER_HA', missing),|        volumePerHa: sampled,"
  'cubage|F04_total_without_validated_area|src/units.ts|    const total: VolumeSummaryValue = area === null|    const total: VolumeSummaryValue = false'
  'cubage|F05_estimator_on_all_plots|src/units.ts|    const sub = { ...ctx, plots: ctx.plots.filter((p) => plotSet.has(p.id)) };|    const sub = { ...ctx, plots: ctx.plots };'
  "cubage|F06_census_per_ha_extrapolated|src/units.ts|        volumePerHa: ne('UNIT_INVENTORIED_AREA_UNKNOWN', ['inventoried_area_within_unit']),|        volumePerHa: sampled,"
  "cubage|F07_unassigned_plots_hidden|src/units.ts|  if (unassignedPlots.length > 0) issues.push('PLOTS_WITHOUT_UNIT');|"
  'cubage|F08_few_plots_not_signalled|src/units.ts|    if (sub.plots.length < 2) notes.push(|    if (false) notes.push('
  'cubage|F09_tree_without_plot_accepted|src/units.ts|    if (p === null) reasons.push(|    if (false) reasons.push('
  'caliper-inventory|F10_late_tree_not_detected|src/campaign.ts|v.sequence > seq && v.at <= at)|v.sequence > seq && v.at <= at && false)'
  'caliper-inventory|F11_entry_into_force_instant_ignored|src/campaign.ts|v.sequence > seq && v.at <= at)|v.sequence > seq && v.at < at)'
  'caliper-inventory|F12_unknown_protocol_assumed_regular|src/campaign.ts|    if (t.revisionProtocolSequence === null) { undetermined.push(|    if (t.revisionProtocolSequence === null) { continue; undetermined.push('
  'caliper-inventory|F13_lenient_date_parsing|src/campaign.ts|  if (m === null) return Number.NaN;|  if (m === null) return Date.parse(s);'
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
  printf '%-42s %-13s %s\n' "$name" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LFP?|LDP?|LCP?|CAL|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
done
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot F (moteurs purs) : PASS (témoins 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot F (moteurs purs) : FAIL" | tee -a "$REPORT"; exit 1
fi
