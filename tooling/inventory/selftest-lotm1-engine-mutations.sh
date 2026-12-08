#!/usr/bin/env bash
# 5D-D2c lot M1 : auto-contrôle par mutations du module de la fiche de martelage
# (@foret/cubage marking.ts : échelle de qualité déclarée jamais interprétée, note hors échelle écartée, volume inconnu jamais 0,
# total partiel, classes déclarées, fichiers Excel). Modèle : selftest-loth2-engine-mutations.sh (non modifié).
# Chaque mutation est appliquée à une COPIE du paquet (packages/cubage/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne
# sont jamais modifiées. Résultat : docs/phase-a/results/lotm1-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lotm1-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot M1 (fiche de martelage) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

prepare() {  # $1 nom → copie du paquet cubage
  local pkg="$ROOT/packages/cubage"
  mkdir -p "$pkg/.mut/$1" && cp "$pkg/package.json" "$pkg/.mut/$1/" && cp -r "$pkg/src" "$pkg/test" "$pkg/.mut/$1/"
}
mutate() {  # $1 nom, $2 motif, $3 remplacement (texte exact ; échec si absent)
  python3 - "$ROOT/packages/cubage/.mut/$1/src/marking.ts" "$2" "$3" <<'PY' || return 1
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
  printf '%-42s %-13s %s\n' "$1" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LM1|LH2|LG2|LH|LF2|LF|LG|LE|LD|LC|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
}
case_ V01_quality_outside_scale_accepted "if (q !== NOT_GRADED && !codes.includes(q))" "if (false)"
case_ V02_quality_case_folded "!codes.includes(q))" "!codes.map((c) => c.toUpperCase()).includes(q.toUpperCase()))"
case_ V03_partial_reported_complete "return ok.length === trees.length ? { status: 'COMPLETE', value }" "return true ? { status: 'COMPLETE', value }"
case_ V04_unknown_volume_as_zero "if (ok.length === 0) return { status: 'NON_EVALUABLE'" "if (false) return { status: 'NON_EVALUABLE'"
case_ V05_scale_order_sorted "const qOrder = [...codes, NOT_GRADED];" "const qOrder = [...[...codes].sort(), NOT_GRADED];"
case_ V06_duplicate_tree_counted "if (seen.has(t.ref)) { ex(t, 'TREE_DUPLICATE'); continue; }" ""
case_ V07_upper_bound_included "(b === 'LOWER_INCLUDED_UPPER_EXCLUDED' ? v >= c.min && v < c.max" "(b === 'LOWER_INCLUDED_UPPER_EXCLUDED' ? v >= c.min && v <= c.max"
case_ V08_duplicate_code_accepted "if (seen.has(g.code)) issues.push" "if (false) issues.push"
case_ V09_bounds_defaulted "issues.push('BOUNDS_CONVENTION_UNDECLARED');" ";"
case_ V10_species_missing_accepted "if (t.species === null || t.species.trim() === '') { ex(t, 'SPECIES_MISSING'); continue; }" ""
case_ V11_label_replaced_by_code "req.scale.grades.find((g) => g.code === q)!.label" "q"
case_ V12_reserved_code_accepted "if (g.code === NOT_GRADED) issues.push" "if (false) issues.push"
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot M1 (fiche de martelage) : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot M1 (fiche de martelage) : FAIL" | tee -a "$REPORT"; exit 1
fi
