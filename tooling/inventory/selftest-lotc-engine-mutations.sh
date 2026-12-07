#!/usr/bin/env bash
# 5D-D2c lot C : auto-contrôle par mutations des règles pures du lot C dans @foret/cubage (statut scientifique R-06,
# écorce de campagne D2C-D7, arrondis R-09, affichage D2C-D9, volumes officiels) et @foret/caliper-inventory (exceptions de
# hauteur D2C-D2, arbres limites D2C-D13, campagnes de terrain R-07). Modèle : selftest-caliper-cubage-mutations.sh (non
# modifié). Chaque mutation est appliquée à une COPIE du paquet (packages/<paquet>/.mut/<nom>/, supprimée à la fin) ; les
# sources du dépôt ne sont jamais modifiées. Les tests du paquet (existants + lot C) doivent échouer pour chaque mutation.
# Résultat : docs/phase-a/results/lotc-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lotc-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/caliper-inventory/.mut" "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot C (moteurs purs) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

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
  "cubage|L01_experimental_as_reference|src/engine.ts|  if (experimental) refReasons.push('EXPERIMENTAL_METHOD_USED');|"
  "cubage|L02_brouillon_computed|src/engine.ts|  if (lvl.level === 'BROUILLON') return ne('METHOD_SCIENTIFIC_LEVEL_BROUILLON', lvl.reasons, ref);|"
  "cubage|L03_rights_ignored|src/catalogue.ts|  if (!RIGHTS_ALLOWING_USE.includes(m.rights.status)) out.push('RIGHTS_INSUFFICIENT');|"
  "cubage|L04_bark_ignored|src/engine.ts|  if (!bark.ok) return ne(bark.reason, bark.missing, ref);|"
  "cubage|L05_bark_profile_chosen_automatically|src/qualification.ts|  if (profile === null) return { ok: true, required: null };|  if (profile === null) profile = { choiceRef: 'auto', profileCode: 'AUTO', profileVersion: 1, kind: 'USUAL', broadleaf: 'OVER_BARK', conifer: 'UNDER_BARK', speciesExceptions: {} };"
  "cubage|L06_reference_without_bark_profile|src/engine.ts|  if (r.barkProfile === null) refReasons.push('BARK_PROFILE_NOT_CHOSEN');|"
  "cubage|L07_validated_by_default|src/qualification.ts|  if (current.length === 0) return { level: 'BROUILLON', qualificationId: null, selfVerified: false, reasons: ['QUALIFICATION_ABSENT'] };|  if (current.length === 0) return { level: 'VALIDE', qualificationId: null, selfVerified: false, reasons: [] };"
  "cubage|L08_validation_evidence_ignored|src/qualification.ts|    if (gaps.length > 0) return|    if (gaps.length < 0) return"
  "cubage|L09_synthetic_validated|src/qualification.ts|  if (s === 'SYNTHETIC_TEST_ONLY') out.push('SYNTHETIC_METHOD_NEVER_VALIDATED');|"
  "cubage|L10_undocumented_rounding_hidden|src/catalogue.ts|roundingNotApplied: sr.status === 'PRESCRIBED_UNDOCUMENTED' };|roundingNotApplied: false };"
  "cubage|L11_prescribed_rounding_ignored|src/catalogue.ts|      bindings.set(rule.target, roundNumber(raw, rule));|      bindings.set(rule.target, raw);"
  "cubage|L12_rounding_mode_confused|src/rounding.ts|    else if (mode === 'HALF_EVEN') out = 2n * r > den \\|\\| (2n * r === den && q % 2n === 1n) ? q + 1n : q;|    else if (mode === 'HALF_EVEN') out = 2n * r >= den ? q + 1n : q;"
  "cubage|L13_undocumented_rounding_invented|src/catalogue.ts|  const m3 = convertValue(raw, m.volumeDefinition.unit, 'm3');|  raw = Math.round(raw * 100) / 100; const m3 = convertValue(raw, m.volumeDefinition.unit, 'm3');"
  "cubage|L14_display_two_decimals|src/display.ts|export const VOLUME_DISPLAY_DECIMALS = 3;|export const VOLUME_DISPLAY_DECIMALS = 2;"
  "cubage|L15_display_trailing_zeros_dropped|src/display.ts|  const out = \`\${grouped},\${frac}\`;|  const out = \`\${grouped},\${frac.replace(/0+\$/, '')}\`;"
  "cubage|L16_display_rounding_before_sum|src/engine.ts|    total += v.volumeM3;|    total += Math.round(v.volumeM3 * 1000) / 1000;"
  "cubage|L17_official_designation_of_another_run|src/official.ts|  else if (designation.runInputsHash !== result.inputsHash) reasons.push('DESIGNATION_FOR_ANOTHER_RUN');|"
  "cubage|L18_bark_profile_not_in_hash|src/engine.ts|    barkProfile: r.barkProfile,|"
  "caliper-inventory|L19_height_exception_any_reason|src/engine.ts|.filter((r) => r.reason === reason && h.valueM >= r.minHeightM|.filter((r) => h.valueM >= r.minHeightM"
  "caliper-inventory|L20_height_exception_all_uses|src/engine.ts|uses.some((u) => exc.appliesTo.includes(u))|uses.length > 0"
  "caliper-inventory|L21_borderline_decision_invented|src/engine.ts|  if (b !== undefined && b.decision === null) {|  if (b !== undefined && b.decision === null && b.ruleRef !== null) {"
  "caliper-inventory|L22_excluded_borderline_counted|src/engine.ts|  } else if (b !== undefined && b.decision === 'EXCLUDED') {|  } else if (b !== undefined && b.decision === 'EXCLUDED' && b.ruleRef === null) {"
  "caliper-inventory|L23_field_without_threshold|src/campaign.ts|  if (numeric.length === 0) out.push('NUMERIC_THRESHOLD_MISSING');|"
  "caliper-inventory|L24_field_without_bark_profile|src/campaign.ts|  if (!c.barkProfileChosen) missing.push('BARK_PROFILE_NOT_CHOSEN');|"
  "caliper-inventory|L25_protocol_change_unjustified|src/campaign.ts|    if (i > 0 && (v.justification ?? '').trim().length === 0) missing.push(\`PROTOCOL_CHANGE_UNJUSTIFIED:\${v.sequence}\`);|"
  "caliper-inventory|L26_historical_import_constrained|src/campaign.ts|  if (c.acquisition !== 'FIELD_ACQUISITION') return|  if (c.acquisition === 'UNDECLARED') return"
  "caliper-inventory|L27_unknown_operator_accepted|src/campaign.ts|  if (p.thresholds.some((t) => t.operator === 'UNKNOWN')) out.push('THRESHOLD_OPERATOR_UNKNOWN');|"
  "caliper-inventory|L28_unjustified_borderline_accepted|src/engine.ts|      out.push(blocking('BORDERLINE_DECISION_UNJUSTIFIED'|      if (input.trees.length < 0) out.push(blocking('BORDERLINE_DECISION_UNJUSTIFIED'"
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
  printf '%-42s %-13s %s\n' "$name" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LCP?|CAL|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
done
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot C (moteurs purs) : PASS (témoins 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot C (moteurs purs) : FAIL" | tee -a "$REPORT"; exit 1
fi
