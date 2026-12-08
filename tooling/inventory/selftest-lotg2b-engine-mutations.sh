#!/usr/bin/env bash
# 5D-D2c lot G2b : auto-contrôle par mutations des colonnes en stères des fichiers pour Excel
# (@foret/cubage excel-export.ts : coefficient choisi, sens respecté, total partiel restitué partiel, jamais de coefficient
# par défaut, inconnu jamais 0, coefficient restitué). Modèle : selftest-lotm1-engine-mutations.sh (non modifié).
# Chaque mutation est appliquée à une COPIE du paquet (packages/cubage/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne
# sont jamais modifiées. Résultat : docs/phase-a/results/lotg2b-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lotg2b-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot G2b (stères dans les fichiers Excel) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

prepare() {  # $1 nom → copie du paquet cubage
  local pkg="$ROOT/packages/cubage"
  mkdir -p "$pkg/.mut/$1" && cp "$pkg/package.json" "$pkg/.mut/$1/" && cp -r "$pkg/src" "$pkg/test" "$pkg/.mut/$1/"
}
mutate() {  # $1 nom, $2 motif, $3 remplacement (texte exact ; échec si absent)
  python3 - "$ROOT/packages/cubage/.mut/$1/src/excel-export.ts" "$2" "$3" <<'PY' || return 1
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
  printf '%-42s %-13s %s\n' "$1" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LG2B|LM1|LH2|LG2|LH|LF2|LF|LG|LE|LD|LC|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
}
case_ U01_partial_shown_complete "return [csvVolume(st.value), st.partial ? 'PARTIEL' : 'CALCULÉ', ''];" "return [csvVolume(st.value), 'CALCULÉ', ''];"
case_ U02_direction_ignored "stackedCells(s.volume, s.status === 'PARTIAL', x.stackedCoefficient)" "stackedCells(s.volume, s.status === 'PARTIAL', { ...x.stackedCoefficient, direction: 'STERE_PER_M3' })"
case_ U03_default_coefficient "...(x.stackedCoefficient === undefined ? [] : stackedCells(s.volume, s.status === 'PARTIAL', x.stackedCoefficient))" "...stackedCells(s.volume, s.status === 'PARTIAL', x.stackedCoefficient ?? { value: 1, direction: 'STERE_PER_M3', source: 'défaut', context: 'défaut', justification: 'défaut', chosenBy: 'défaut', chosenAt: 'défaut' })"
case_ U04_unknown_total_as_zero "if (st.status !== 'CONVERTED') return ['', 'NON ÉVALUABLE', csvText([st.reason, ...st.missing].join(' : '))];" "if (st.status !== 'CONVERTED') return ['0,000', 'CALCULÉ', ''];"
case_ U05_missing_fields_hidden "csvText([st.reason, ...st.missing].join(' : '))" "csvText(st.reason)"
case_ U06_conversion_file_dropped "files.push({ name: 'conversion-steres.csv'" "void ({ name: 'conversion-steres.csv'"
case_ U07_readme_warning_dropped "'gestionnaire, décrit ci-dessous et dans conversion-steres.csv. Le stère n’est pas un m³ : les deux ne s’additionnent pas.'," "'gestionnaire.',"
case_ U08_solid_replaced_by_stacked "...valueCells(s.volume), ...valueCells(s.volumePerHa)" "...(x.stackedCoefficient === undefined ? valueCells(s.volume) : stackedCells(s.volume, false, x.stackedCoefficient)), ...valueCells(s.volumePerHa)"
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot G2b (stères dans les fichiers Excel) : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot G2b (stères dans les fichiers Excel) : FAIL" | tee -a "$REPORT"; exit 1
fi
