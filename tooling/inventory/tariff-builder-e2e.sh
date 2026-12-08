#!/usr/bin/env bash
# 5D-D2c lot H2 : construction d'un barème depuis les mesures du gestionnaire, de bout en bout SANS base : fichier de mesures
# FICTIVES (Excel en français) → build-tariff-from-measurements.ts → import-manager-tariff.ts --dry-run (contrôle complet du
# lot H, rien n'est écrit). Résultat : docs/phase-a/results/tariff-builder-e2e.txt ; code 0 seulement si tout est PASS.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/tariff-builder-e2e.txt"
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
build() {  # $1 nom, $2 fichier de mesures, $3… options
  node "$ROOT/tooling/inventory/build-tariff-from-measurements.ts" --csv "$WORK/$2" --out "$WORK/$1" "${@:3}" > "$WORK/$1.out" 2> "$WORK/$1.err"; echo $? > "$WORK/$1.rc"
}
{ echo "5D-D2c lot H2 — barème construit depuis les mesures, de bout en bout (sans base) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo; } > "$REPORT"

printf '\xEF\xBB\xBFarbre;d;h;volume\r\nA1;18;;0,40\r\nA2;21;;0,50\r\nA3;22,5;;0,70\r\nA4;26;;0,80\r\nA5;25;;0,75\r\nA6;;;0,6\r\n' > "$WORK/mesures.csv"
build one mesures.csv --d-classes 17.5-22.5,22.5-27.5 --bounds LOWER_INCLUDED_UPPER_EXCLUDED
check TB-01 'Mesures Excel (BOM, « ; », virgule) : barème construit, 2 classes, 5 arbres, 1 écarté (diamètre absent)' \
  '0|BUILT|2|5|1' "$(cat "$WORK/one.rc")|$(field "$WORK/one.out" status)|$(field "$WORK/one.out" classes)|$(field "$WORK/one.out" trees)|$(field "$WORK/one.out" excluded)"
check TB-02 'Fichier du barème : moyennes 0,450 et 0,750 au format de l’import' \
  'd_min;d_max;volume|17,5;22,5;0,450|22,5;27,5;0,750' "$(tr -d '\r' < "$WORK/one/bareme.csv" | paste -sd'|')"
check TB-03 'Rapport : effectifs et arbres par classe, arbre écarté avec son motif' \
  '17,5;22,5;2;0,450;0,400;0,500;A1, A2|22,5;27,5;3;0,750;0,700;0,800;A3, A4, A5|Écarté : A6;DIAMETER_MISSING_OR_INVALID' \
  "$(tr -d '\r' < "$WORK/one/rapport-classes.csv" | sed 's/^\xEF\xBB\xBF//' | tail -n +2 | sed 's/"//g' | paste -sd'|')"
node "$ROOT/tooling/inventory/import-manager-tariff.ts" --db aucune --org 00000000-0000-0000-0000-0000000000a1 --subject test --csv "$WORK/one/bareme.csv" \
  --code BAREME_MESURES --version 1 --name 'Barème FICTIF tiré de mesures' --origin OWN_MEASUREMENTS --source 'Mesures FICTIVES (test)' --author gestionnaire-test \
  --species quercus_petraea --bounds LOWER_INCLUDED_UPPER_EXCLUDED --volume-kind BOIS_FORT_TIGE --volume-label 'Volume fictif (test)' --bark OVER_BARK --top-cut-cm 7 --dry-run > "$WORK/imp.out" 2>&1
check TB-04 'Import du lot H en contrôle seul : accepté tel quel, tarif local, BROUILLON, données propres' \
  'CHECKED_NOT_WRITTEN|LOCAL_TARIFF|DRAFT|OWN_DATA' "$(field "$WORK/imp.out" status)|$(field "$WORK/imp.out" family)|$(field "$WORK/imp.out" lifecycle)|$(field "$WORK/imp.out" rights)"
build gap mesures.csv --d-classes 17.5-22.5,22.5-27.5,27.5-32.5 --bounds LOWER_INCLUDED_UPPER_EXCLUDED
check TB-05 'Classe sans arbre : refus (code 2), aucun fichier de barème, rapport écrit' \
  '2|REFUSED|CLASS_WITHOUT_TREE:D27.5-32.5|false|true' \
  "$(cat "$WORK/gap.rc")|$(field "$WORK/gap.out" status)|$(field "$WORK/gap.out" issues)|$([ -f "$WORK/gap/bareme.csv" ] && echo true || echo false)|$([ -f "$WORK/gap/rapport-classes.csv" ] && echo true || echo false)"
printf 'arbre;diametre;volume\r\nA1;18;0,4\r\n' > "$WORK/bad.csv"
build bad bad.csv --d-classes 17.5-22.5 --bounds LOWER_INCLUDED_UPPER_EXCLUDED
check TB-06 'En-tête inattendu : refus avant tout calcul' '2|CSV_HEADER_INVALID:arbre;diametre;volume' "$(cat "$WORK/bad.rc")|$(field "$WORK/bad.out" reason)"
build nob mesures.csv --d-classes 17.5-22.5
check TB-07 'Convention de bornes absente : refus (aucune par défaut)' '2|ARGUMENT_MISSING:bounds' "$(cat "$WORK/nob.rc")|$(field "$WORK/nob.out" reason)"

echo >> "$REPORT"
TOTAL=$((PASS + FAIL))
if [ "$FAIL" = "0" ]; then echo "Contrôles de bout en bout du barème construit depuis les mesures : $PASS/$TOTAL PASS" | tee -a "$REPORT"; exit 0
else echo "Contrôles de bout en bout du barème construit depuis les mesures : FAIL ($FAIL/$TOTAL)" | tee -a "$REPORT"; exit 1; fi
