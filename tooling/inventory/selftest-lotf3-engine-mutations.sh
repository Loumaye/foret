#!/usr/bin/env bash
# 5D-D2c lot F3 : auto-contrôle par mutations des suggestions d'UG issues des groupes 0011 (@foret/cubage unit-suggestions.ts :
# seuls les groupes confirmés, comparaison au rattachement 0040 par UG ou par version, divergence signalée avec son détail, ordre
# stable ; excel-export.ts : fichier seulement s'il y a une suggestion, formules neutralisées, rappel que 0040 fait référence).
# Modèle : selftest-lotg2b-engine-mutations.sh (non modifié).
# Chaque mutation est appliquée à une COPIE du paquet (packages/cubage/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne
# sont jamais modifiées. Résultat : docs/phase-a/results/lotf3-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lotf3-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot F3 (suggestions d’UG des groupes 0011) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

prepare() {  # $1 nom → copie du paquet cubage
  local pkg="$ROOT/packages/cubage"
  mkdir -p "$pkg/.mut/$1" && cp "$pkg/package.json" "$pkg/.mut/$1/" && cp -r "$pkg/src" "$pkg/test" "$pkg/.mut/$1/"
}
mutate() {  # $1 nom, $2 fichier de src/, $3 motif, $4 remplacement (texte exact ; échec si absent)
  python3 - "$ROOT/packages/cubage/.mut/$1/src/$2" "$3" "$4" <<'PY' || return 1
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
case_() {  # $1 nom, $2 fichier de src/, $3 motif, $4 remplacement
  N=$((N + 1))
  prepare "$1"
  if ! mutate "$1" "$2" "$3" "$4" 2>> "$REPORT"; then printf '%-42s %-13s %s\n' "$1" "ERREUR" "mutation non appliquée" | tee -a "$REPORT"; ALL=0; return; fi
  local rc log fails
  rc=$(run_tests "$1"); log="$ROOT/packages/cubage/.mut/$1.log"; fails=$(grep -E '^# fail' "$log" | awk '{print $3}')
  if [ "$rc" != "0" ]; then res="DÉTECTÉE"; else res="NON_DÉTECTÉE"; ALL=0; fi
  printf '%-42s %-13s %s\n' "$1" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LF3|LG2B|LM1|LH2|LG2|LH|LF2|LF|LG|LE|LD|LC|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
}
case_ W01_candidate_shown unit-suggestions.ts "if (s.status !== 'confirmed') {" "if (s.status === 'unknown') {"
case_ W02_unit_not_compared unit-suggestions.ts "else if (s.linkUnitId !== null && s.linkUnitId === s.targetUnitId) verdict = 'CONCORDANT';" "else if (s.linkUnitId !== null) verdict = 'CONCORDANT';"
case_ W03_no_link_as_concordant unit-suggestions.ts "if (s.linkVersionId === null) verdict = 'NO_0040_LINK';" "if (s.linkVersionId === null) verdict = 'CONCORDANT';"
case_ W04_version_compared_by_unit unit-suggestions.ts "if (s.linkVersionId === s.targetVersionId) verdict = 'CONCORDANT';" "if (s.linkUnitId === s.targetUnitId) verdict = 'CONCORDANT';"
case_ W05_same_unit_detail_lost unit-suggestions.ts "'SAME_UNIT_OTHER_VERSION' : 'OTHER_VERSION'" "'OTHER_VERSION' : 'OTHER_VERSION'"
case_ W06_inconsistent_target_kept unit-suggestions.ts "if (targetId === null || (byVersion ? s.targetUnitId === null : s.targetVersionId !== null)) {" "if (targetId === null) {"
case_ W07_ambiguous_not_deduplicated unit-suggestions.ts "if (seen.has(k)) return false; " ""
case_ W08_unsorted unit-suggestions.ts "rows.sort((a, b) => cmp(a.plotId, b.plotId) || cmp(a.groupId, b.groupId));" ""
case_ W09_verdict_label_wrong unit-suggestions.ts "DIVERGENT: 'DIVERGENTE'," "DIVERGENT: 'CONCORDANTE',"
case_ W10_file_without_suggestion excel-export.ts "const sug = x.unitSuggestions !== undefined && x.unitSuggestions.rows.length > 0 ? x.unitSuggestions : null;" "const sug = x.unitSuggestions ?? null;"
case_ W11_formula_not_neutralised excel-export.ts "csvText(r.decisionNote ?? '')" "(r.decisionNote ?? '')"
case_ W12_readme_reference_dropped excel-export.ts "'migration 0011), présentés à titre de SUGGESTION. Seul le rattachement 0040 décidé par placette sert aux volumes ; une'," "'migration 0011), présentés à titre de SUGGESTION.',"
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot F3 (suggestions d’UG des groupes 0011) : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot F3 (suggestions d’UG des groupes 0011) : FAIL" | tee -a "$REPORT"; exit 1
fi
