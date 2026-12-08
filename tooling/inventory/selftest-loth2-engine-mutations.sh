#!/usr/bin/env bash
# 5D-D2c lot H2 : auto-contrôle par mutations du module qui construit un barème depuis les mesures du gestionnaire
# (@foret/cubage tariff-builder.ts : moyenne par classe, classe vide sans valeur, arbres écartés jamais corrigés, classes
# déclarées, format de l'import du lot H). Modèle : selftest-lotg2-engine-mutations.sh (non modifié).
# Chaque mutation est appliquée à une COPIE du paquet (packages/cubage/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne
# sont jamais modifiées. Résultat : docs/phase-a/results/loth2-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/loth2-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot H2 (barème depuis les mesures) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

prepare() {  # $1 nom → copie du paquet cubage
  local pkg="$ROOT/packages/cubage"
  mkdir -p "$pkg/.mut/$1" && cp "$pkg/package.json" "$pkg/.mut/$1/" && cp -r "$pkg/src" "$pkg/test" "$pkg/.mut/$1/"
}
mutate() {  # $1 nom, $2 motif, $3 remplacement (texte exact ; échec si absent)
  python3 - "$ROOT/packages/cubage/.mut/$1/src/tariff-builder.ts" "$2" "$3" <<'PY' || return 1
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
  printf '%-42s %-13s %s\n' "$1" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LH2|LG2|LH|LF2|LF|LG|LE|LD|LC|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
}
case_ W01_median_instead_of_mean "mean: n === 0 ? null : b.vols.reduce((s, v) => s + v, 0) / n," "mean: n === 0 ? null : [...b.vols].sort((x, y) => x - y)[Math.floor(n / 2)]!,"
case_ W02_empty_class_interpolated "for (const c of cells) if (c.count === 0) issues.push" "for (const c of cells) if (false) issues.push"
case_ W03_missing_volume_as_zero "if (!valid(t.volumeM3)) { excluded.push({ ref: t.ref, reason: 'VOLUME_MISSING_OR_INVALID' }); continue; }" ""
case_ W04_duplicate_tree_counted "if (seen.has(t.ref)) { excluded.push({ ref: t.ref, reason: 'TREE_DUPLICATE' }); continue; }" ""
case_ W05_upper_bound_included "(b === 'LOWER_INCLUDED_UPPER_EXCLUDED' ? v >= c.min && v < c.max" "(b === 'LOWER_INCLUDED_UPPER_EXCLUDED' ? v >= c.min && v <= c.max"
case_ W06_bounds_defaulted "issues.push('BOUNDS_CONVENTION_UNDECLARED');" ";"
case_ W07_gap_accepted "if (n !== undefined && n.min > c.max) issues.push" "if (false) issues.push"
case_ W08_missing_height_accepted "if (two && !valid(t.hM)) { excluded.push({ ref: t.ref, reason: 'HEIGHT_MISSING_OR_INVALID' }); continue; }" ""
case_ W09_unrounded_csv "csvVolume(c.mean!)].join(';'))" "String(c.mean!).replace('.', ',')].join(';'))"
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot H2 (barème depuis les mesures) : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot H2 (barème depuis les mesures) : FAIL" | tee -a "$REPORT"; exit 1
fi
