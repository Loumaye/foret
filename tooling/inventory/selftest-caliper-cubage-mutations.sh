#!/usr/bin/env bash
# 5D-D2c : auto-contrôle par mutations des moteurs purs @foret/caliper-inventory (inventaire au compas) et @foret/cubage
# (catalogue, choix, calcul et comparaison de cubage). Modèle : selftest-measurement-engine-mutations.sh (non modifié).
# Chaque mutation est appliquée à une COPIE du paquet (packages/<paquet>/.mut/<nom>/, supprimée à la fin) ; les sources du
# dépôt ne sont jamais modifiées. Les tests du paquet doivent échouer pour chaque mutation (témoins non mutés : tous PASS).
# Résultat : docs/phase-a/results/caliper-cubage-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/caliper-cubage-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/caliper-inventory/.mut" "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations @foret/caliper-inventory et @foret/cubage — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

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
  "caliper-inventory|C01_class_reading_as_measure|src/engine.ts|if (conv === null) dbh = { status: 'NOT_AVAILABLE', reason: 'CLASS_READING_NOT_A_MEASURE' };|if (conv === null) dbh = { status: 'AVAILABLE', valueCm: 15, origin: 'MEASURED', approximation: false, ref: null };"
  "caliper-inventory|C02_unknown_height_as_nominal|src/engine.ts|if (h.status === 'UNKNOWN') return 'MEASUREMENT_HEIGHT_UNKNOWN';|if (h.status === 'UNKNOWN') return null;"
  "caliper-inventory|C03_nominal_height_supposed|src/engine.ts|if (nominal === null) return 'REFERENCE_HEIGHT_UNDECLARED';|if (nominal === null) return null;"
  "caliper-inventory|C04_per_ha_without_threshold|src/engine.ts|if (input.threshold.status !== 'DECLARED') return no('THRESHOLD_UNDECLARED', ['threshold']);|"
  "caliper-inventory|C05_slope_area_accepted|src/engine.ts|if (d.areaBasis !== 'HORIZONTAL') return no('AREA_NOT_HORIZONTAL', ['design.areaBasis']);|"
  "caliper-inventory|C06_straddling_class_in|src/engine.ts|population = allAbove ? 'IN' : allBelow ? 'BELOW_THRESHOLD' : 'UNRESOLVED';|population = allBelow ? 'BELOW_THRESHOLD' : 'IN';"
  "caliper-inventory|C07_draft_convention_used|src/engine.ts|else if (conv.status !== 'ACTIVE')|else if (conv.status === 'ARCHIVED')"
  "caliper-inventory|C08_approximation_flag_lost|src/engine.ts|approximation: true, ref: conv.ref|approximation: false, ref: conv.ref"
  "caliper-inventory|C09_below_threshold_counted|src/engine.ts|const pop = trees.filter((t) => t.population === 'IN');|const pop = trees.filter((t) => t.population !== 'UNRESOLVED');"
  "caliper-inventory|C10_upper_bound_inclusive|src/engine.ts|d >= c.minCm && (c.maxCm === null \\|\\| d < c.maxCm)|d >= c.minCm && (c.maxCm === null \\|\\| d <= c.maxCm)"
  "caliper-inventory|C11_empty_plots_dropped|src/engine.ts|const obs = ctx.plots.map((p) => ({ ref: p.id, y: yByPlot.get(p.id) ?? 0, a: p.areaHa }));|const obs = ctx.plots.filter((p) => (yByPlot.get(p.id) ?? 0) > 0).map((p) => ({ ref: p.id, y: yByPlot.get(p.id) ?? 0, a: p.areaHa }));"
  "caliper-inventory|C12_hash_order_dependent|src/engine.ts|trees: [...input.trees].sort((a, b) => cmp(a.id, b.id)) },|trees: input.trees },"
  "caliper-inventory|C13_partial_basal_area_sum|src/engine.ts|  if (missing.length > 0) return { ok: false, missing };|"
  "cubage|K01_implicit_single_method|src/engine.ts|if (matched.length === 0) return ne('NO_METHOD_SELECTED');|if (matched.length === 0) { const only = [...methods.values()][0]; if (only !== undefined) matched.push({ id: 'auto', scope: { kind: 'ALL_TREES' }, methodVersionId: only.id, parameters: {}, reason: 'auto', decidedBy: 'auto', decidedAt: 'auto' }); }"
  "cubage|K02_ambiguity_first_wins|src/engine.ts|if (matched.length > 1) return ne('SELECTION_AMBIGUOUS', matched.map((a) => a.id).sort(cmp));|"
  "cubage|K03_rights_ignored|src/catalogue.ts|if (!RIGHTS_ALLOWING_USE.includes(m.rights.status)) out.push('RIGHTS_INSUFFICIENT');|"
  "cubage|K04_scientific_status_ignored|src/catalogue.ts|if (sci === 'NOT_ASSESSED' \\|\\| sci === 'TRANSCRIBED_UNVERIFIED') out.push('SCIENTIFIC_STATUS_INSUFFICIENT');|"
  "cubage|K05_species_scope_ignored|src/engine.ts|if (!m.speciesScope.includes(t.species.code)) return ne('SPECIES_NOT_COVERED_BY_METHOD', [t.species.code], ref);|"
  "cubage|K06_validity_domain_ignored|src/catalogue.ts|if ((dom.min !== null && v < dom.min) \\|\\| (dom.max !== null && v > dom.max)) return { ok: false, reason: 'OUT_OF_VALIDITY_DOMAIN', missing: [i.name] };|"
  "cubage|K07_missing_height_defaulted|src/engine.ts|if (t.totalHeightM === null) return ne('HEIGHT_REQUIRED_NOT_MEASURED', ['totalHeightM'], ref);|if (t.totalHeightM === null) { bindings.set(i.name, 20); continue; }"
  "cubage|K08_class_representative_auto|src/engine.ts|if (!r.acceptClassRepresentativeDiameter) return ne('CLASS_REPRESENTATIVE_NOT_ACCEPTED', ['dbh'], ref);|"
  "cubage|K09_definitions_summed|src/engine.ts|if (keys.length > 1) return { ok: false, reason: 'VOLUME_DEFINITIONS_HETEROGENEOUS', missing: keys.sort(cmp) };|"
  "cubage|K10_partial_total|src/engine.ts|if (missing.length > 0) return { ok: false, reason: 'TREE_VOLUMES_NON_EVALUABLE', missing, details: bad };|"
  "cubage|K11_compare_any_definition|src/engine.ts|if (a.definitionKey !== b.definitionKey && a.definitionKey !== null && b.definitionKey !== null) {|if (false) {"
  "cubage|K12_manual_and_method_mixed|src/engine.ts|if (manual !== undefined && matched.length > 0) return ne('MANUAL_AND_METHOD_CONFLICT', [manual.treeId, ...matched.map((a) => a.id)]);|"
  "cubage|K13_missing_cell_as_zero|src/catalogue.ts|if (cell === undefined) return { ok: false, reason: 'TABLE_CELL_MISSING', missing: [key] };|if (cell === undefined) return { ok: true, value: 0 };"
  "cubage|K14_territory_ignored|src/engine.ts|if (!m.territorialScope.codes.includes(r.territoryCode)) return ne('TERRITORY_NOT_COVERED', [r.territoryCode], ref);|"
  "cubage|K15_hash_with_author|src/engine.ts|methodVersionId: a.methodVersionId, parameters: a.parameters }))|methodVersionId: a.methodVersionId, parameters: a.parameters, decidedBy: a.decidedBy }))"
  "cubage|K16_draft_method_used|src/catalogue.ts|if (!forActivation && m.lifecycle !== 'ACTIVE') out.push('METHOD_NOT_ACTIVE');|"
)
N=0
printf '%-36s %-13s %s\n' "Mutation" "Résultat" "Tests" >> "$REPORT"
for c in "${CASES[@]}"; do
  IFS='|' read -r pkg name file from to <<< "$(printf '%s' "$c" | sed 's/\\|/\x01/g')"
  from=${from//$'\x01'/|}; to=${to//$'\x01'/|}
  N=$((N + 1))
  prepare "$pkg" "$name"
  if ! mutate "$pkg" "$name" "$file" "$from" "$to" 2>> "$REPORT"; then
    printf '%-36s %-13s %s\n' "$name" "ERREUR" "mutation non appliquée" | tee -a "$REPORT"; ALL=0; continue
  fi
  rc=$(run_tests "$pkg" "$name")
  log="$ROOT/packages/$pkg/.mut/$name.log"
  fails=$(grep -E '^# fail' "$log" | awk '{print $3}')
  if [ "$rc" != "0" ]; then res="DÉTECTÉE"; else res="NON_DÉTECTÉE"; ALL=0; fi
  printf '%-36s %-13s %s\n' "$name" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -o '\[\(CAL\|CUB\)-[0-9]*\]' "$log" | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
done
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE @foret/caliper-inventory + @foret/cubage : PASS (témoins 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE @foret/caliper-inventory + @foret/cubage : FAIL" | tee -a "$REPORT"; exit 1
fi
