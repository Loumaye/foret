#!/usr/bin/env bash
# 5D-D2c, lot B : auto-contrôle par mutations de la garde contre la sélection automatique de tarif (décision Q-T5).
# Modèle : tooling/inventory/selftest-caliper-cubage-mutations.sh (non modifié).
# Chaque mutation est appliquée à une COPIE de la garde (tooling/guard/.mut/<nom>/tooling/…, supprimée à la fin) ; les
# sources du dépôt ne sont jamais modifiées. Les tests DG-* de la copie doivent échouer pour chaque mutation (témoin non
# muté : tous PASS). DG-01 analyse le VRAI dépôt (FORET_GUARD_ROOT) avec le lanceur de la copie ; les copies `.mut` sont
# exclues de l'analyse.
# Résultat : docs/phase-a/results/dendro-guard-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/dendro-guard-mutation-selftest.txt"
MUT="$ROOT/tooling/guard/.mut"
mkdir -p "$OUT"
cleanup() { rm -rf "$MUT"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations de la garde dendro (5D-D2c lot B) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

prepare() {  # $1 nom → copie de la garde et de son lanceur
  local d="$MUT/$1/tooling"
  mkdir -p "$d/guard" && cp "$ROOT/tooling/check-dendro-guard.ts" "$d/" && cp "$ROOT"/tooling/guard/*.ts "$d/"guard/
}
mutate() {  # $1 nom, $2 fichier relatif à tooling/, $3 motif, $4 remplacement (texte exact ; échec si absent)
  python3 - "$MUT/$1/tooling/$2" "$3" "$4" <<'PY' || return 1
import sys
p, a, b = sys.argv[1], sys.argv[2], sys.argv[3]
s = open(p, encoding='utf-8').read()
if a not in s: sys.exit('motif introuvable : ' + a)
open(p, 'w', encoding='utf-8').write(s.replace(a, b))
PY
}
run_tests() {  # $1 nom → code de sortie des tests de la copie
  (cd "$ROOT" && FORET_GUARD_ROOT="$ROOT" node --test "$MUT/$1/tooling/guard/dendro-guard.test.ts" > "$MUT/$1.log" 2>&1); echo $?
}

ALL=1
prepare temoin
rc=$(run_tests temoin)
echo "Témoin (aucune mutation) : code $rc ($(grep -E '^# (pass|fail)' "$MUT/temoin.log" | tr '\n' ' '))" | tee -a "$REPORT"
[ "$rc" = "0" ] || ALL=0
echo >> "$REPORT"

G=guard/dendro-guard.ts
P=guard/dendro-guard-policy.ts
C=check-dendro-guard.ts
CASES=(
  "G01_symbol_list_without_computeVolume|$P|dendro: ['computeVolume', 'computeInventoryUnit'],|dendro: ['computeInventoryUnit'],"
  "G02_namespace_import_ignored|$G|hasNamespace = true;|hasNamespace = false;"
  "G03_computed_specifier_accepted|$G|violations.push({ code: 'UNVERIFIABLE_DYNAMIC_ACCESS', file, line: a.line,|if (Math.abs(0) === 0) continue; violations.push({ code: 'UNVERIFIABLE_DYNAMIC_ACCESS', file, line: a.line,"
  "G04_require_ignored|$G|if (tok.kind === 'ident' && tok.value === 'require' && t[i + 1]?.value === '(') {|if (tok.kind === 'ident' && tok.value === 'require' && t[i + 1]?.value === '(' && t.length < 0) {"
  "G05_relative_paths_not_resolved|$G|  if (target === null) return null;|  return null;"
  "G06_identifier_sweep_disabled|$G|if (mod === undefined \\|\\| allowedIdents.has(tok.value)) continue;|continue;"
  "G07_stale_exceptions_accepted|$G|    if (used.has(e)) continue;|    continue;"
  "G08_volume_constraint_ignored|$G|if (e.constraint === 'CALL_WITHOUT_VOLUME_ARGUMENT') {|if (e.constraint === undefined) {"
  "G09_dependencies_not_checked|$G|      if (!monitoredPackages.includes(d)) continue;|      continue;"
  "G10_exception_any_file|$G|policy.exceptions.filter((e) => e.file === file)|policy.exceptions.filter((e) => e.file.length > 0)"
  "G11_regex_not_lexed|$G|    if (c === '/' && regexAllowed()) {|    if (c === '/' && regexAllowed() && n < 0) {"
  "G12_line_comments_as_code|$G|    if (c === '/' && src[i + 1] === '/') {|    if (c === '/' && src[i + 1] === '/' && n < 0) {"
  "G13_template_expressions_ignored|$G|      if (c === '\$' && src[i + 1] === '{') {|      if (c === '\$' && src[i + 1] === '{' && n < 0) {"
  "G14_caliper_exception_widened|$P|file: 'packages/caliper-inventory/test/caliper.test.ts', module: 'dendro'|file: 'packages/caliper-inventory/test/', module: 'dendro'"
  "G15_caliper_constraint_removed|$P|constraint: 'CALL_WITHOUT_VOLUME_ARGUMENT', category: 'TEST_HISTORIQUE',|category: 'TEST_HISTORIQUE',"
  "G16_cli_always_succeeds|$C|process.exit(report.violations.length === 0 ? 0 : 1);|process.exit(0);"
  "G17_cli_skips_packages|$C|const SKIP_DIRS = new Set(['node_modules', '.git', 'data', '.mut', '__pycache__']);|const SKIP_DIRS = new Set(['node_modules', '.git', 'data', '.mut', '__pycache__', 'packages']);"
  "G18_unreadable_file_ignored|$G|      violations.push({ code: 'LEXER_ERROR', file, line,|      if (file.length < 0) violations.push({ code: 'LEXER_ERROR', file, line,"
  "G19_reexports_ignored|$G|      if (t[k]?.value === '{') {|      if (t[k]?.value === '{' && t.length < 0) {"
  "G20_named_imports_treated_as_types|$G|      if (a.typeOnly) continue; // aucune valeur à l'exécution|      if (a.typeOnly \\|\\| a.kind === 'NAMED_IMPORT') continue;"
)
N=0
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
  log="$MUT/$name.log"
  fails=$(grep -E '^# fail' "$log" | awk '{print $3}')
  if [ "$rc" != "0" ]; then res="DÉTECTÉE"; else res="NON_DÉTECTÉE"; ALL=0; fi
  printf '%-40s %-13s %s\n' "$name" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -o 'DG-[0-9]*' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
done
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE garde dendro : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE garde dendro : FAIL" | tee -a "$REPORT"; exit 1
fi
