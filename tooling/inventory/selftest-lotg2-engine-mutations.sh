#!/usr/bin/env bash
# 5D-D2c lot G2 : auto-contrôle par mutations du module des fichiers pour Excel en français (@foret/cubage excel-export.ts :
# valeur non évaluable jamais écrite comme un nombre, virgule décimale sans séparateur de milliers, texte protégé, BOM et CRLF,
# définition du volume et limites restituées). Modèle : selftest-loth-engine-mutations.sh (non modifié).
# Chaque mutation est appliquée à une COPIE du paquet (packages/cubage/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne
# sont jamais modifiées. Résultat : docs/phase-a/results/lotg2-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lotg2-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot G2 (fichiers pour Excel) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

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
  printf '%-42s %-13s %s\n' "$1" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LG2|LH|LF2|LF|LG|LE|LD|LC|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
}
case_ Z01_unknown_written_as_zero "? [csvVolume(v.value), 'CALCULÉ', ''] : ['', 'NON ÉVALUABLE'" "? [csvVolume(v.value), 'CALCULÉ', ''] : ['0,000', 'NON ÉVALUABLE'"
case_ Z02_thousands_separator_kept "return formatVolumeNumber(value).replace(/[   ]/g, '');" "return formatVolumeNumber(value);"
case_ Z03_formula_not_neutralised "const t = /^[=+\-@\t\r]/.test(s) ? \`'\${s}\` : s;" "const t = s;"
case_ Z04_no_bom "const BOM = '﻿';" "const BOM = '';"
case_ Z05_lf_line_endings "const EOL = '\r\n';" "const EOL = '\n';"
case_ Z06_separator_not_quoted 'return /[;"\r\n]/.test(t) ?' 'return false ?'
case_ Z07_bark_dropped_from_definition "(\${d.kind}, \${BARK[d.bark] ?? d.bark}, \${cut}" "(\${d.kind}, \${cut}"
case_ Z08_unknown_not_zero_notice_removed "'jamais un zéro.'" "'.'"
case_ Z09_unit_total_without_validated_area "...valueCells(u.volumePerHa), ...valueCells(u.volumeTotal)" "...valueCells(u.volumePerHa), ...valueCells(u.sampledVolume)"
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot G2 (fichiers pour Excel) : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot G2 (fichiers pour Excel) : FAIL" | tee -a "$REPORT"; exit 1
fi
