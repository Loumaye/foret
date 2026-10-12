#!/usr/bin/env bash
# 5D-C2e : auto-contrôle par mutations du module pur de saisie @foret/slope-entry. Chaque mutation est appliquée à une
# COPIE du paquet (packages/slope-entry/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne sont jamais modifiées.
# Les tests unitaires du paquet doivent échouer pour chaque mutation (témoin non muté : tous PASS).
# Résultat : docs/phase-a/results/slope-entry-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
PKG="$ROOT/packages/slope-entry"
MUT="$PKG/.mut"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/slope-entry-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$MUT"; }
trap cleanup EXIT
rm -rf "$MUT"; mkdir -p "$MUT"
{ echo "Auto-contrôle par mutations @foret/slope-entry — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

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
  "E01_missing_value_becomes_zero|src/entry.ts|  if (isBlank(value)) {|  if (isBlank(value)) { value = '0'; } if (false) {"
  "E02_unknown_unit_accepted|src/entry.ts|else if (!(SLOPE_UNITS as readonly string[]).includes(unit))|else if (false)"
  "E03_method_not_required|src/entry.ts|if (isBlank(method)) errors.push(issue('MISSING_REQUIRED', 'slope_method'|if (false) errors.push(issue('MISSING_REQUIRED', 'slope_method'"
  "E04_precision_silently_rounded|src/entry.ts|if (dec.length > 1) errors.push(|if (false) errors.push("
  "E05_reason_optional|src/entry.ts|if (isBlank(input.reason)) errors.push(|if (false) errors.push("
  "E06_visibility_ignored|src/entry.ts|if (!ctx.propertyVisible) return refuse('PROPERTY_NOT_ACCESSIBLE');|"
  "E07_write_right_ignored|src/entry.ts|if (!ctx.propertyWritable) return refuse('WRITE_NOT_AUTHORIZED');|"
  "E08_correction_drops_a_column|src/entry.ts|if (v !== undefined) row[c] = v;|if (v !== undefined && c !== 'author_as_written') row[c] = v;"
  "E09_corrected_version_accepted|src/entry.ts|if (!ctx.target.active) {|if (false) {"
  "E10_no_change_accepted|src/entry.ts|errors.push(issue('NO_CHANGE',|void (issue('NO_CHANGE',"
  "E11_domain_refused_not_warned|src/entry.ts|warnings.push(issue('OUT_OF_CALCULATION_DOMAIN'|errors.push(issue('OUT_OF_CALCULATION_DOMAIN'"
  "E12_other_property_target_accepted|src/entry.ts|if (asText(ctx.target.row['property_id']) !== input.propertyId) return refuse('OBSERVATION_NOT_ACCESSIBLE');|"
  "E13_not_observed_conflict_ignored|src/entry.ts|if (!isBlank(value) \|\| !isBlank(unit) \|\| !isBlank(method)) {|if (false) {"
  "E14_visit_not_derived_from_revision|src/entry.ts|ctx.revision !== null ? ctx.revision.visitId : null,|ctx.revision !== null ? null : null,"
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
  printf '%-40s %-13s %s\n' "$name" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -B2 'not ok' "$MUT/$name.log" | grep -o "C2EU-[0-9][0-9]" | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
done
echo >> "$REPORT"
if [ "$TEMOIN" = "0" ] && [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE @foret/slope-entry : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE @foret/slope-entry : FAIL" | tee -a "$REPORT"; exit 1
fi
