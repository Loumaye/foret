#!/usr/bin/env bash
# 5D-D2c lot M1 : fiche de martelage de bout en bout SANS base : arbres martelés et échelle de qualité FICTIFS (Excel en
# français) → build-marking-sheet.ts → fichiers. Résultat : docs/phase-a/results/marking-sheet-e2e.txt ; code 0 seulement si
# tout est PASS.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/marking-sheet-e2e.txt"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
trap 'rm -rf "$WORK"' EXIT
PASS=0; FAIL=0
check() {  # $1 id, $2 titre, $3 attendu, $4 obtenu
  if [ "$3" = "$4" ]; then PASS=$((PASS + 1)); v=PASS; else FAIL=$((FAIL + 1)); v=FAIL; fi
  printf '%s %s %s\n' "$1" "$v" "$2" >> "$REPORT"
  [ "$v" = FAIL ] && printf '    attendu : %s\n    obtenu  : %s\n' "$3" "$4" >> "$REPORT"
  printf '%s %s %s\n' "$1" "$v" "$2"
}
field() { node -e "try{const r=JSON.parse(require('fs').readFileSync(process.argv[1],'utf8'));const v=r[process.argv[2]];console.log(Array.isArray(v)?v.join(','):String(v))}catch(e){console.log('ILLISIBLE')}" "$1" "$2"; }
build() {  # $1 nom, $2 arbres, $3 échelle, $4… options
  node "$ROOT/tooling/inventory/build-marking-sheet.ts" --csv "$WORK/$2" --echelle "$WORK/$3" --out "$WORK/$1" "${@:4}" > "$WORK/$1.out" 2> "$WORK/$1.err"; echo $? > "$WORK/$1.rc"
}
line() { tr -d '\r' < "$WORK/$1" | sed 's/^\xEF\xBB\xBF//' | sed -n "$2p"; }
{ echo "5D-D2c lot M1 — fiche de martelage, de bout en bout (sans base) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo; } > "$REPORT"

printf '\xEF\xBB\xBFarbre;essence;d;h;qualite\r\n1;CHS;30;;A\r\n2;CHS;31,5;22,5;A\r\n3;CHS;40;;BC\r\n4;HET;20;;C\r\n5;HET;35;;\r\n6;CHS;30;;Z\r\n' > "$WORK/arbres.csv"
printf '\xEF\xBB\xBFcode;libellé\r\nA;tranchage\r\nB;menuiserie\r\nBC;intermédiaire\r\nC;charpente\r\nD;industrie\r\nE;chauffage\r\n' > "$WORK/echelle.csv"
OPTS=(--echelle-nom 'Échelle FICTIVE (test)' --d-classes 17.5-32.5,32.5-47.5 --bounds LOWER_INCLUDED_UPPER_EXCLUDED)
build one arbres.csv echelle.csv "${OPTS[@]}"
check MS-01 'Arbres et échelle Excel (BOM, « ; », virgule) : 6 arbres, 5 retenus, 1 écarté, 3 fichiers' \
  '0|BUILT|6|5|1|lisez-moi.txt,martelage.csv,martelage-arbres.csv' \
  "$(cat "$WORK/one.rc")|$(field "$WORK/one.out" status)|$(field "$WORK/one.out" trees)|$(field "$WORK/one.out" retained)|$(field "$WORK/one.out" excluded)|$(field "$WORK/one.out" files)"
check MS-02 'Synthèse : essence × classe × qualité avec le libellé déclaré ; volume NON ÉVALUABLE (aucune méthode), jamais 0' \
  'CHS;17,5-32,5;A;tranchage;2;;NON ÉVALUABLE;VOLUME_NOT_COMPUTED|Toutes essences;toutes;toutes;toutes;5;;NON ÉVALUABLE;VOLUME_NOT_COMPUTED' \
  "$(line one/martelage.csv 2)|$(line one/martelage.csv '$')"
check MS-03 'Arbre noté hors de l’échelle déclarée : écarté avec ses valeurs et son motif, jamais rapproché' \
  '6;CHS;30;;Z;;;ÉCARTÉ;QUALITY_NOT_IN_DECLARED_SCALE:Z' "$(line one/martelage-arbres.csv '$')"
check MS-04 'Lisez-moi : échelle dans l’ordre du gestionnaire, qualité non interprétée' \
  '3. BC : intermédiaire|true' "$(grep -o '3\. BC : intermédiaire' "$WORK/one/lisez-moi.txt")|$(grep -q 'l’application ne l’interprète pas' "$WORK/one/lisez-moi.txt" && echo true || echo false)"
check MS-05 'Aucun fichier ne parle de « volume commercial »' '0' "$(cat "$WORK"/one/* | grep -ci commercial)"
printf 'code;libelle\r\nA;un\r\nA;deux\r\n' > "$WORK/dup.csv"
build dup arbres.csv dup.csv "${OPTS[@]}"
check MS-06 'Échelle avec un code en double : refus (code 2), aucun fichier' '2|REFUSED|QUALITY_CODE_DUPLICATE:A|false' \
  "$(cat "$WORK/dup.rc")|$(field "$WORK/dup.out" status)|$(field "$WORK/dup.out" issues)|$([ -d "$WORK/dup" ] && echo true || echo false)"
printf 'arbre;essence;diametre;qualite\r\n1;CHS;30;A\r\n' > "$WORK/bad.csv"
build bad bad.csv echelle.csv "${OPTS[@]}"
check MS-07 'En-tête inattendu : refus avant tout calcul' '2|CSV_HEADER_INVALID:csv:arbre;essence;diametre;qualite' "$(cat "$WORK/bad.rc")|$(field "$WORK/bad.out" reason)"
build nob arbres.csv echelle.csv --echelle-nom x --d-classes 17.5-32.5
check MS-08 'Convention de bornes absente : refus (aucune par défaut)' '2|ARGUMENT_MISSING:bounds' "$(cat "$WORK/nob.rc")|$(field "$WORK/nob.out" reason)"

echo >> "$REPORT"
TOTAL=$((PASS + FAIL))
if [ "$FAIL" = "0" ]; then echo "Contrôles de bout en bout de la fiche de martelage : $PASS/$TOTAL PASS" | tee -a "$REPORT"; exit 0
else echo "Contrôles de bout en bout de la fiche de martelage : FAIL ($FAIL/$TOTAL)" | tee -a "$REPORT"; exit 1; fi
