#!/usr/bin/env bash
# 5D-D2c lot M2 : auto-contrôle par mutations du motif de note fourni par l’appelant (@foret/cubage marking.ts : une note
# donnée selon une échelle depuis remplacée n’est jamais convertie ; l’arbre est écarté avec son motif ; motif vide sans effet).
# Modèle : selftest-lotf3-engine-mutations.sh (non modifié).
# Chaque mutation est appliquée à une COPIE du paquet (packages/cubage/.mut/<nom>/, supprimée à la fin) ; les sources du dépôt ne
# sont jamais modifiées. Résultat : docs/phase-a/results/lotm2-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lotm2-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot M2 (notes selon une échelle remplacée) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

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
  printf '%-42s %-13s %s\n' "$1" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LM2|LF3|LG2B|LM1|LH2|LG2|LH|LF2|LF|LG|LE|LD|LC|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
}
case_ X01_issue_ignored marking.ts "    if (t.qualityIssue !== undefined && t.qualityIssue !== null && t.qualityIssue !== '') { ex(t, t.qualityIssue); continue; }" ""
case_ X02_issue_reason_replaced marking.ts "{ ex(t, t.qualityIssue); continue; }" "{ ex(t, 'QUALITY_NOT_IN_DECLARED_SCALE:' + t.quality); continue; }"
case_ X03_empty_issue_excludes marking.ts "&& t.qualityIssue !== '')" ")"
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot M2 (notes selon une échelle remplacée) : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot M2 (notes selon une échelle remplacée) : FAIL" | tee -a "$REPORT"; exit 1
fi
