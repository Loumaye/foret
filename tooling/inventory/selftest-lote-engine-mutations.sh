#!/usr/bin/env bash
# 5D-D2c lot E : auto-contrôle par mutations des fiches Schaeffer en BROUILLON (packages/cubage/fiches) : formule, plage de
# numéros, état DRAFT, droits UNKNOWN, statut non vérifié, définition du volume non précisée, sources citées. Modèle :
# selftest-lotg1-engine-mutations.sh (non modifié). Chaque mutation est appliquée à une COPIE du paquet (packages/cubage/.mut/<nom>/, supprimée à la fin) ; les
# sources du dépôt ne sont jamais modifiées. Les tests du paquet (existants + lot G1) doivent échouer pour chaque mutation.
# Résultat : docs/phase-a/results/lote-engine-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lote-engine-mutation-selftest.txt"
mkdir -p "$OUT"
cleanup() { rm -rf "$ROOT/packages/cubage/.mut"; }
trap cleanup EXIT
cleanup
{ echo "Auto-contrôle par mutations du lot E (fiches Schaeffer) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Node : $(node --version)"; echo; } > "$REPORT"

prepare() {  # $1 paquet, $2 nom → copie du paquet
  local pkg="$ROOT/packages/$1"
  mkdir -p "$pkg/.mut/$2" && cp "$pkg/package.json" "$pkg/.mut/$2/" && cp -r "$pkg/src" "$pkg/test" "$pkg/fiches" "$pkg/.mut/$2/"
}
mutate() {  # $1 paquet, $2 nom, $3 fichier relatif, $4 motif, $5 remplacement (texte exact ; échec si absent)
  python3 - "$ROOT/packages/$1/.mut/$2/$3" "$4" "$5" <<'PY' || return 1
import sys
p, a, b = sys.argv[1], sys.argv[2], sys.argv[3]
s = open(p, encoding='utf-8').read()
if a not in s: sys.exit('motif introuvable : ' + a)
open(p, 'w', encoding='utf-8').write(s.replace(a, b))
PY
}
run_tests() {  # $1 paquet, $2 nom → code de sortie des tests
  (cd "$ROOT/packages/$1/.mut/$2" && node --test test/*.test.ts > "../$2.log" 2>&1); echo $?
}

ALL=1
prepare cubage temoin
rc=$(run_tests cubage temoin)
echo "Témoin cubage (aucune mutation) : code $rc ($(grep -E '^# (pass|fail)' "$ROOT/packages/cubage/.mut/temoin.log" | tr '\n' ' '))" | tee -a "$REPORT"
[ "$rc" = "0" ] || ALL=0
echo >> "$REPORT"

CASES=(
  'cubage|E01_rapide_divisor_changed|fiches/schaeffer-2026-12.json|{ "literal": 14000 }|{ "literal": 14001 }'
  'cubage|E02_lent_polynomial_changed|fiches/schaeffer-2026-12.json|{ "var": "d" } ] }, { "fn": "sub", "args": [ { "var": "d" }, { "literal": 5 } ] } ] }, { "literal": 18000 }|{ "var": "d" } ] }, { "fn": "sub", "args": [ { "var": "d" }, { "literal": 10 } ] } ] }, { "literal": 18000 }'
  'cubage|E03_fiches_activated|fiches/schaeffer-2026-12.json|"lifecycle": "DRAFT"|"lifecycle": "ACTIVE"'
  'cubage|E04_rights_assumed_open|fiches/schaeffer-2026-12.json|"status": "UNKNOWN"|"status": "OPEN_LICENCE"'
  'cubage|E05_verification_simulated|fiches/schaeffer-2026-12.json|"status": "TRANSCRIBED_UNVERIFIED"|"status": "SOURCE_VERIFIED"'
  'cubage|E06_number_range_widened|fiches/schaeffer-2026-12.json|"n": { "min": 1, "max": 20 }|"n": { "min": 1, "max": 99 }'
  'cubage|E07_bark_assumed|fiches/schaeffer-2026-12.json|"bark": "UNSPECIFIED"|"bark": "OVER_BARK"'
  'cubage|E08_control_source_dropped|fiches/schaeffer-2026-12.json|"source": "Massenet 2010 p. 19 (table, tarif 1 à 45 cm) — audit K-01"|"source": "table"'
)
N=0
printf '%-42s %-13s %s\n' "Mutation" "Résultat" "Tests" >> "$REPORT"
for c in "${CASES[@]}"; do
  IFS='|' read -r pkg name file from to <<< "$(printf '%s' "$c" | sed 's/\\|/\x01/g')"
  from=${from//$'\x01'/|}; to=${to//$'\x01'/|}
  N=$((N + 1))
  prepare "$pkg" "$name"
  if ! mutate "$pkg" "$name" "$file" "$from" "$to" 2>> "$REPORT"; then
    printf '%-42s %-13s %s\n' "$name" "ERREUR" "mutation non appliquée" | tee -a "$REPORT"; ALL=0; continue
  fi
  rc=$(run_tests "$pkg" "$name")
  log="$ROOT/packages/$pkg/.mut/$name.log"
  fails=$(grep -E '^# fail' "$log" | awk '{print $3}')
  if [ "$rc" != "0" ]; then res="DÉTECTÉE"; else res="NON_DÉTECTÉE"; ALL=0; fi
  printf '%-42s %-13s %s\n' "$name" "$res" "code $rc, tests en échec : ${fails:-?} ; contrôles : $(grep -E '^\s*not ok' "$log" | grep -oE '(LE|LG|LD|LC|CUB)-[0-9]+' | sort -u | tr '\n' ' ')" | tee -a "$REPORT"
done
echo >> "$REPORT"
if [ "$ALL" = "1" ]; then
  echo "AUTO-CONTRÔLE lot E (fiches Schaeffer) : PASS (témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot E (fiches Schaeffer) : FAIL" | tee -a "$REPORT"; exit 1
fi
