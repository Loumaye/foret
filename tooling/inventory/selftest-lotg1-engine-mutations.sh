#!/usr/bin/env bash
# 5D-D2c lot G1 : auto-contrôle par mutations des règles pures de restitution du lot G1 dans @foret/cubage (total partiel
# D2C-D8 et R-04, stère D2C-D10 et R-10, affichage D2C-D9, comparaisons R-01). Modèle : selftest-lotd-engine-mutations.sh
# (non modifié). Chaque mutation est appliquée à une COPIE du paquet (packages/cubage/.mut/<nom>/, supprimée à la fin) ; les
# sources du dépôt ne sont jamais modifiées. Les tests du paquet (existants + lot G1) doivent échouer pour chaque mutation.
# Résultat : docs/phase-a/results/lotg1-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lotg1-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot G1 (moteur pur) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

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
prepare cubage temoin
rc=$(run_tests cubage temoin)
echo "Témoin cubage (aucune mutation) : code $rc ($(grep -E '^# (pass|fail)' "$ROOT/packages/cubage/.mut/temoin.log" | tr '\n' ' '))" | tee -a "$REPORT"
[ "$rc" = "0" ] || ALL=0
echo >> "$REPORT"

CASES=(
  "cubage|G01_partial_labelled_complete|src/restitution.ts|  if (notCubed === 0 && ok.length > 0) {|  if (ok.length > 0) {"
  "cubage|G02_per_ha_for_partial|src/restitution.ts|  const noPerHa: VolumeSummaryValue = { status: 'NON_EVALUABLE', reason: 'PARTIAL_TOTAL_NO_PER_HA', missing: Object.values(bad).flat().sort(cmp) };|  const noPerHa: VolumeSummaryValue = fromRow(findCubageRow(result.rows, 'volume_ha', group)?.value);"
  "cubage|G03_unknown_as_zero|src/restitution.ts|volume: { status: 'NON_EVALUABLE', reason: 'NO_TREE_CUBED', missing: [] }|volume: { status: 'COMPUTED', value: 0, unit: 'm3', display: '0,000 m³', definition: null }"
  "cubage|G04_heterogeneous_definitions_summed|src/restitution.ts|  if (keys.length > 1) return|  if (false) return"
  "cubage|G05_reasons_dropped|src/restitution.ts|  const reasons = Object.entries(bad)|  const reasons = Object.entries({})"
  "cubage|G06_automatic_coefficient|src/restitution.ts|  if (coefficient === null) return { status: 'NON_EVALUABLE', reason: 'CONVERSION_COEFFICIENT_NOT_CHOSEN', missing: ['coefficient'] };|  if (coefficient === null) coefficient = { value: 1, direction: 'STERE_PER_M3', source: 'auto', context: 'auto', justification: 'auto', chosenBy: 'auto', chosenAt: 'auto' };"
  "cubage|G07_coefficient_source_not_required|src/restitution.ts|  for (const k of ['source', 'context', 'justification', 'chosenBy', 'chosenAt'] as const)|  for (const k of [] as const)"
  "cubage|G08_coefficient_direction_ignored|src/restitution.ts|coefficient.direction === 'STERE_PER_M3' ? volume.value * coefficient.value : volume.value / coefficient.value|volume.value * coefficient.value"
  "cubage|G09_per_ha_converted_to_stere|src/restitution.ts|  if (volume.unit !== 'm3') return|  if (false) return"
  "cubage|G10_partial_flag_lost|src/restitution.ts|fromSolidM3: volume.value, partial, coefficient|fromSolidM3: volume.value, partial: false, coefficient"
  "cubage|G11_stere_shown_as_m3|src/display.ts|stere: 'st'|stere: 'm³'"
  "cubage|G12_unspecified_bark_compared|src/engine.ts|    if (def !== null && def.bark === 'UNSPECIFIED') { rows.push(|    if (false) { rows.push("
  "cubage|G13_definitions_not_shown|src/engine.ts|  const defs = (a: CubageValue \\| null, b: CubageValue \\| null) => ({ reference: a?.status === 'COMPUTED' ? a.definition : null, candidate: b?.status === 'COMPUTED' ? b.definition : null });|  const defs = (_a: CubageValue \\| null, _b: CubageValue \\| null) => ({ reference: null, candidate: null });"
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
  printf '%-42s %-13s %s\n' "$name" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LG|LD|LC|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
done
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot G1 (moteur pur) : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot G1 (moteur pur) : FAIL" | tee -a "$REPORT"; exit 1
fi
