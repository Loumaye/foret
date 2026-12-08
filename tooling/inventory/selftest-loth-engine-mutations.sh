#!/usr/bin/env bash
# 5D-D2c lot H : auto-contrôle par mutations du module des barèmes personnels du gestionnaire (@foret/cubage manager-tariff.ts :
# lecture du CSV d'Excel en français, classes sans chevauchement ni trou, grille complète, convention de bornes déclarée, droits
# selon l'origine, BROUILLON, ligne de base sans statut). Modèle : selftest-lotf2-engine-mutations.sh (non modifié).
# Chaque mutation est appliquée à une COPIE du paquet (packages/cubage/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne
# sont jamais modifiées. Résultat : docs/phase-a/results/loth-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/loth-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot H (barèmes personnels) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

prepare() {  # $1 nom → copie du paquet cubage
  local pkg="$ROOT/packages/cubage"
  mkdir -p "$pkg/.mut/$1" && cp "$pkg/package.json" "$pkg/.mut/$1/" && cp -r "$pkg/src" "$pkg/test" "$pkg/.mut/$1/"
}
mutate() {  # $1 nom, $2 motif, $3 remplacement (texte exact ; échec si absent)
  python3 - "$ROOT/packages/cubage/.mut/$1/src/manager-tariff.ts" "$2" "$3" <<'PY' || return 1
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
  printf '%-42s %-13s %s\n' "$1" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LH|LF2|LF|LG|LE|LD|LC|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
}
case_ Y01_overlap_accepted "    if (next !== undefined && next[0] < hi) issues.push" "    if (false) issues.push"
case_ Y02_gap_accepted "    if (next !== undefined && next[0] > hi) issues.push" "    if (false) issues.push"
case_ Y03_missing_cell_accepted 'if (!(`${d.code}|${h.code}` in cells)) issues.push' 'if (false) issues.push'
case_ Y04_bounds_convention_defaulted "issues.push('BOUNDS_CONVENTION_UNDECLARED');" ";"
case_ Y05_protected_diffusible "{ status: 'INTERNAL_USE_GRANTED', diffusion: 'NOT_DIFFUSIBLE'" "{ status: 'INTERNAL_USE_GRANTED', diffusion: 'PUBLIC'"
case_ Y06_activated_on_import "lifecycle: 'DRAFT'," "lifecycle: 'ACTIVE',"
case_ Y07_height_not_required "if (parsed.entries === 2 && meta.height === undefined) issues.push('HEIGHT_QUANTITY_UNDECLARED');" ""
case_ Y08_negative_volume_accepted "if (!(r.volume >= 0))" "if (false)"
case_ Y09_number_with_unit_accepted 'return /^-?\d+(\.\d+)?$/.test(t) ? Number(t) : null;' 'return Number.isNaN(parseFloat(t)) ? null : parseFloat(t);'
case_ Y10_row_status_forced "id: m.id, organization_id: organizationId, scope: 'organization'," "id: m.id, organization_id: organizationId, scope: 'organization', status: m.lifecycle,"
case_ Y11_row_cut_dropped "if (i.cut !== undefined) o['cut'] =" "if (false) o['cut'] ="
case_ Y12_own_data_rights_dropped "? { status: 'OWN_DATA', diffusion: 'NOT_DIFFUSIBLE'" "? { status: 'UNKNOWN', diffusion: 'NOT_DIFFUSIBLE'"
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot H (barèmes personnels) : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot H (barèmes personnels) : FAIL" | tee -a "$REPORT"; exit 1
fi
