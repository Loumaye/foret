#!/usr/bin/env bash
# 5D-D2c lot M3 : auto-contrôle par mutations du martelage pratique (@foret/cubage grading.ts : modèles d’échelle (codes et
# référence seulement), échelle depuis Excel, feuille de notation, import des notes tout ou rien).
# Modèle : selftest-lotm2-engine-mutations.sh (non modifié).
# Chaque mutation est appliquée à une COPIE du paquet (packages/cubage/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne
# sont jamais modifiées. Résultat : docs/phase-a/results/lotm3-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lotm3-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot M3 (martelage pratique) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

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
  printf '%-42s %-13s %s\n' "$1" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LM3|LM2|LF3|LG2B|LM1|LH2|LG2|LH|LF2|LF|LG|LE|LD|LC|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
}
case_ Y01_template_label_with_criteria grading.ts 'label: `Classe ${c} (NF EN 1316-1)`' 'label: `Classe ${c} (NF EN 1316-1) : premier choix`'
case_ Y02_caveat_felled_dropped grading.ts "bois ronds ABATTUS" "bois ronds"
case_ Y03_scale_header_unchecked grading.ts "head.cells.map(norm).join(';') !== 'code;libelle'" "false"
case_ Y04_empty_label_accepted grading.ts "if (lab.trim() === '')" "if (false)"
case_ Y05_reserved_case_sensitive grading.ts "code.trim().toLowerCase() === NOT_GRADED" "code.trim() === NOT_GRADED"
case_ Y06_protection_kept grading.ts "? s.slice(1) : s;" "? s : s;"
case_ Y07_old_scale_prefilled grading.ts " && t.current.scaleId === currentScaleId" ""
case_ Y08_empty_cell_writes grading.ts "else empty++;" "else { empty++; writes.push({ treeId: id, code: '', note: null, supersedesId: null }); }"
case_ Y09_case_insensitive_grade grading.ts "if (!codes.has(code)) {" "if (!codes.has(code) && ![...codes].some((c) => c.toLowerCase() === code.toLowerCase())) {"
case_ Y10_duplicate_tree_accepted grading.ts "if (seen.has(id)) {" "if (false) {"
case_ Y11_unchanged_rewritten grading.ts "{ unchanged++; continue; }" "{ unchanged++; }"
case_ Y12_supersede_lost grading.ts "supersedesId: cur?.gradeId ?? null" "supersedesId: null"
case_ Y13_remark_change_ignored grading.ts " && (cur.note ?? null) === note" ""
case_ Y14_partial_import grading.ts "if (issues.length > 0) return { ok: false, issues };" ""
case_ Y15_old_scale_grade_unchanged grading.ts "cur.scaleId === scale.id && " ""
case_ Y16_unknown_tree_ignored grading.ts "if (t === undefined) { issues.push(" "if (t === undefined) { continue; issues.push("
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot M3 (martelage pratique) : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot M3 (martelage pratique) : FAIL" | tee -a "$REPORT"; exit 1
fi
