#!/usr/bin/env bash
# 5D-D2c lot M3 : martelage pratique de bout en bout (modèle d'échelle facultatif, déclaration depuis un fichier d'Excel, feuille de
# notation, import des notes tout ou rien, fiche de martelage), sur une base JETABLE (foret_grading_e2e) créée ici puis supprimée ;
# la base de test principale (FORET_TEST_DB) n'est jamais ouverte. Migrations réelles 0001 → 0043, données SYNTHÉTIQUES
# (fixture-cubage-campaign.sql : méthode FICTIVE v = d²/1000, EXPÉRIMENTALE) ; échelle complétée et notes FICTIVES écrites ici.
# Résultat : docs/phase-a/results/marking-grades-e2e.txt ; code 0 seulement si tous les contrôles sont PASS.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/marking-grades-e2e.txt"
DB=foret_grading_e2e
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() { psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT
case "${FORET_TEST_DB:-foret_test}" in "$DB") echo "Base principale et base jetable confondues : refus" >&2; exit 2;; esac

A_ORG=00000000-0000-0000-0000-0000000000a1; B_ORG=00000000-0000-0000-0000-0000000000b1
TR=f2e0000d-0000-0000-0000-00000000000
ISS=https://idp.test
INV="$ROOT/tooling/inventory"
q() { psql -X -At -v ON_ERROR_STOP=1 -d $DB -c "$1" 2>&1; }
tool() {  # $1 nom de l'exécution, $2 outil, $3 sujet, $4 organisation, $5… options
  node "$INV/$2" --db $DB --issuer $ISS --subject "$3" --org "$4" --campaign F2_CAMP "${@:5}" > "$WORK/$1.out" 2> "$WORK/$1.err"
  echo $? > "$WORK/$1.rc"
}
field() { node -e "const o=JSON.parse(require('fs').readFileSync(process.argv[1],'utf8').trim().split('\n').pop());console.log(process.argv.slice(2).map(k=>Array.isArray(o[k])?o[k].join(','):String(o[k])).join('|'))" "$WORK/$1.out" "${@:2}"; }
grade() {  # $1 fichier source, $2 fichier produit, $3… paires identifiant=note[=remarque]
  awk -F';' -v OFS=';' -v spec="${*:3}" 'BEGIN { n = split(spec, a, " "); for (i = 1; i <= n; i++) { split(a[i], p, "="); g[p[1]] = p[2]; r[p[1]] = p[3] } }
    NR > 1 && ($1 in g) { $6 = g[$1]; sub(/\r$/, "", $7); $7 = r[$1] "\r" } { print }' "$1" > "$2"
}
CL=(--d-classes 17.5-27.5,27.5-37.5 --bounds LOWER_INCLUDED_UPPER_EXCLUDED)
row() { grep -F "$2" "$WORK/$1/martelage.csv" | tr -d '\r' | head -1; }
PASS=0; FAIL=0
check() {  # $1 id, $2 titre, $3 attendu, $4 obtenu
  if [ "$3" = "$4" ]; then PASS=$((PASS + 1)); v=PASS; else FAIL=$((FAIL + 1)); v=FAIL; fi
  printf '%s %s %s\n' "$1" "$v" "$2" >> "$REPORT"
  [ "$v" = FAIL ] && printf '    attendu : %s\n    obtenu  : %s\n' "$3" "$4" >> "$REPORT"
  printf '%s %s %s\n' "$1" "$v" "$2"
}
{ echo "5D-D2c lot M3 — martelage pratique de bout en bout — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"; echo; } > "$REPORT"

psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $DB OWNER foret_owner" >/dev/null
FORET_DB=$DB bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $DB -f "$INV/fixture-cubage-campaign.sql" > "$WORK/fixture.log" 2>&1 || { echo "fixture en échec" | tee -a "$REPORT"; cat "$WORK/fixture.log" >> "$REPORT"; exit 1; }
COUNTS="SELECT (SELECT count(*) FROM inv.campaign_quality_scale) || '/' || (SELECT count(*) FROM inv.tree_quality_grade)"
SNAP="SELECT md5(string_agg(t || ':' || n, ',' ORDER BY t)) FROM (SELECT 'tm' AS t, md5(string_agg(x::text, '|' ORDER BY x.id))::text AS n FROM inv.tree_measurement x
  UNION ALL SELECT 'sc', count(*)::text FROM inv.campaign_quality_scale UNION ALL SELECT 'gr', count(*)::text FROM inv.tree_quality_grade
  UNION ALL SELECT 'audit', count(*)::text FROM audit.audit_event) s"

# 1. Modèle facultatif, complété par le gestionnaire (BC après B, E à la fin), puis déclaré.
node "$INV/quality-scale-template.ts" --list > "$WORK/list.out"
node "$INV/quality-scale-template.ts" --template NF_EN_1316_1 --out "$WORK/modele.csv" > "$WORK/tpl.out"
check MG-01 'Deux modèles (NF EN 1316-1, NF EN 1927) ; fichier du modèle : en-tête code;libelle et classes A à D, libellés sans critère' \
  '2|code;libelle|A;Classe A (NF EN 1316-1)|D;Classe D (NF EN 1316-1)|5' \
  "$(wc -l < "$WORK/list.out" | tr -d ' ')|$(head -1 "$WORK/modele.csv" | tr -d '\r' | sed 's/^\xEF\xBB\xBF//')|$(sed -n 2p "$WORK/modele.csv" | tr -d '\r')|$(sed -n 5p "$WORK/modele.csv" | tr -d '\r')|$(wc -l < "$WORK/modele.csv" | tr -d ' ')"
awk 'NR == 3 { print; printf "BC;Entre B et C (test)\r\n"; next } { print } END { printf "E;Chauffage (test)\r\n" }' "$WORK/modele.csv" > "$WORK/echelle.csv"
DECL=(--csv "$WORK/echelle.csv" --name 'Échelle du gestionnaire (test)' --reason 'Martelage de test' --template NF_EN_1316_1)
tool d0 declare-quality-scale.ts 'oidc|alice' $A_ORG "${DECL[@]}" --dry-run
check MG-02 'Déclaration à blanc : contrôlée, rien n’est écrit' '0|CHECKED_NOT_WRITTEN|A,B,BC,C,D,E|0/0' "$(cat "$WORK/d0.rc")|$(field d0 status grades)|$(q "$COUNTS")"
tool d1 declare-quality-scale.ts 'oidc|alice' $A_ORG "${DECL[@]}"
check MG-03 'Déclaration : échelle dans l’ordre du gestionnaire, motif avec la référence du modèle, auteur posé par la base' \
  '0|DECLARED|A,B,BC,C,D,E|t|t' \
  "$(cat "$WORK/d1.rc")|$(field d1 status)|$(q "SELECT string_agg(g ->> 'code', ',' ORDER BY o) FROM inv.campaign_quality_scale s, jsonb_array_elements(s.grades) WITH ORDINALITY e(g, o)")|$(q "SELECT reason LIKE '%NF EN 1316-1%' FROM inv.campaign_quality_scale")|$(q "SELECT declared_by IS NOT NULL FROM inv.campaign_quality_scale")"
tool d2 declare-quality-scale.ts 'oidc|alice' $A_ORG "${DECL[@]}"
printf '\xEF\xBB\xBFcode;libelle\r\nA;a\r\nA;b\r\n' > "$WORK/double.csv"
tool d3 declare-quality-scale.ts 'oidc|alice' $A_ORG --csv "$WORK/double.csv" --name 'Fautive (test)' --reason 'test' --replace
check MG-04 'Deuxième déclaration sans --replace : refus ; fichier fautif (code en double) : refus ; rien n’est écrit' \
  '2|SCALE_ALREADY_DECLARED|2|QUALITY_CODE_DUPLICATE:A|1/0' "$(cat "$WORK/d2.rc")|$(field d2 reason)|$(cat "$WORK/d3.rc")|$(field d3 issues)|$(q "$COUNTS")"

# 2. Feuille de notation, remplie « dans Excel », importée.
BEFORE=$(q "$SNAP")
tool s1 grading-sheet.ts 'oidc|alice' $A_ORG --action sheet --out "$WORK/notation.csv"
check MG-05 'Feuille de notation : 5 arbres, en-tête attendu, notes vides ; lecture seule (arbres, échelles, notes, audit inchangés)' \
  "0|5|identifiant;placette;arbre;essence;diametre_cm;note;remarque|0|$BEFORE" \
  "$(cat "$WORK/s1.rc")|$(field s1 trees)|$(head -1 "$WORK/notation.csv" | tr -d '\r' | sed 's/^\xEF\xBB\xBF//')|$(tail -n +2 "$WORK/notation.csv" | tr -d '\r' | awk -F';' '$6 != ""' | wc -l | tr -d ' ')|$(q "$SNAP")"
grade "$WORK/notation.csv" "$WORK/notes1.csv" "${TR}1=A" "${TR}2=BC" "${TR}4=A=fourche_(test)" "${TR}5=E"
tool i0 grading-sheet.ts 'oidc|alice' $A_ORG --action import --csv "$WORK/notes1.csv" --dry-run
AFTER_DRY=$(q "$COUNTS")
tool i1 grading-sheet.ts 'oidc|alice' $A_ORG --action import --csv "$WORK/notes1.csv"
check MG-06 'Import à blanc : rien n’est écrit ; import : 4 notes (1 case vide), auteur posé par la base, remarque conservée' \
  '0|CHECKED_NOT_WRITTEN|1/0|0|WRITTEN|4|1|1/4|4|fourche_(test)' \
  "$(cat "$WORK/i0.rc")|$(field i0 status)|$AFTER_DRY|$(cat "$WORK/i1.rc")|$(field i1 status written empty)|$(q "$COUNTS")|$(q "SELECT count(*) FROM inv.tree_quality_grade WHERE graded_by IS NOT NULL")|$(q "SELECT note FROM inv.tree_quality_grade WHERE tree_measurement_id = '${TR}4'")"
tool i2 grading-sheet.ts 'oidc|alice' $A_ORG --action import --csv "$WORK/notes1.csv"
tool s2 grading-sheet.ts 'oidc|alice' $A_ORG --action sheet --out "$WORK/notation2.csv"
check MG-07 'Réimport du même fichier : rien à écrire ; nouvelle feuille préremplie avec les notes en vigueur' \
  "0|NOTHING_TO_WRITE|4|1/4|${TR}1:A,${TR}2:BC,${TR}3:,${TR}4:A,${TR}5:E" \
  "$(cat "$WORK/i2.rc")|$(field i2 status unchanged)|$(q "$COUNTS")|$(tail -n +2 "$WORK/notation2.csv" | tr -d '\r' | awk -F';' '{ printf "%s%s:%s", (NR > 1 ? "," : ""), $1, $6 }')"
grade "$WORK/notation2.csv" "$WORK/notes2.csv" "${TR}2=C"
tool i3 grading-sheet.ts 'oidc|alice' $A_ORG --action import --csv "$WORK/notes2.csv"
check MG-08 'Note modifiée (arbre 2 : BC → C) : nouvelle note qui REMPLACE, l’ancienne est conservée ; une seule note en vigueur par arbre' \
  '0|WRITTEN|1|1|1/5|C|BC|4' \
  "$(cat "$WORK/i3.rc")|$(field i3 status written replaced)|$(q "$COUNTS")|$(q "SELECT grade_code FROM inv.tree_quality_grade_current WHERE tree_measurement_id = '${TR}2'")|$(q "SELECT o.grade_code FROM inv.tree_quality_grade n JOIN inv.tree_quality_grade o ON o.id = n.supersedes_id WHERE n.tree_measurement_id = '${TR}2'")|$(q "SELECT count(*) FROM inv.tree_quality_grade_current")"
grade "$WORK/notation2.csv" "$WORK/bad.csv" "${TR}3=a" "${TR}1=B"
printf 'ffffffff-0000-0000-0000-000000000000;;;CHS;30;A;\r\n' >> "$WORK/bad.csv"
tool i4 grading-sheet.ts 'oidc|alice' $A_ORG --action import --csv "$WORK/bad.csv"
check MG-09 'Fichier avec une note en minuscule (jamais rapprochée) et un arbre inconnu : refusé en entier, rien n’est écrit (arbre 1 reste A)' \
  '2|GRADE_CASE_MISMATCH:4:a,TREE_UNKNOWN:7|1/5|A' \
  "$(cat "$WORK/i4.rc")|$(field i4 issues)|$(q "$COUNTS")|$(q "SELECT grade_code FROM inv.tree_quality_grade_current WHERE tree_measurement_id = '${TR}1'")"

# 3. Fiche de martelage avec les notes importées.
node "$INV/run-marking-campaign.ts" --db $DB --issuer $ISS --subject 'oidc|alice' --org $A_ORG --campaign F2_CAMP --out "$WORK/fiche" "${CL[@]}" > "$WORK/fiche.out" 2>&1
check MG-10 'Fiche de martelage : A 2 arbres 1,300 m³ ; C 1 arbre 0,900 m³ ; E 1 arbre 0,400 m³ ; non notée 1 arbre 0,400 m³ ; libellés du gestionnaire' \
  'Toutes essences;toutes;A;Classe A (NF EN 1316-1);2;1,300;CALCULÉ;|Toutes essences;toutes;C;Classe C (NF EN 1316-1);1;0,900;CALCULÉ;|Toutes essences;toutes;E;Chauffage (test);1;0,400;CALCULÉ;|Toutes essences;toutes;non notée;non notée;1;0,400;CALCULÉ;' \
  "$(row fiche 'Toutes essences;toutes;A;')|$(row fiche 'Toutes essences;toutes;C;')|$(row fiche 'Toutes essences;toutes;E;')|$(row fiche 'Toutes essences;toutes;non notée;')"

# 4. Échelle remplacée : feuille vide (jamais de conversion), renotation qui remplace les anciennes notes.
node "$INV/quality-scale-template.ts" --template NF_EN_1927 --out "$WORK/modele2.csv" > /dev/null
tool d4 declare-quality-scale.ts 'oidc|alice' $A_ORG --csv "$WORK/modele2.csv" --name 'Échelle v2 (test)' --reason 'Correction (test)' --template NF_EN_1927 --replace
tool s3 grading-sheet.ts 'oidc|alice' $A_ORG --action sheet --out "$WORK/notation3.csv"
grade "$WORK/notation3.csv" "$WORK/notes3.csv" "${TR}1=B"
tool i5 grading-sheet.ts 'oidc|alice' $A_ORG --action import --csv "$WORK/notes3.csv"
check MG-11 'Échelle remplacée (--replace) : feuille sans aucune note préremplie ; renotation de l’arbre 1 : remplace sa note de l’ancienne échelle' \
  '0|DECLARED|0|WRITTEN|1|1|2/6' \
  "$(cat "$WORK/d4.rc")|$(field d4 status)|$(tail -n +2 "$WORK/notation3.csv" | tr -d '\r' | awk -F';' '$6 != ""' | wc -l | tr -d ' ')|$(field i5 status written replaced)|$(q "$COUNTS")"

# 5. Cloisonnement.
tool b1 grading-sheet.ts 'oidc|bob' $B_ORG --action sheet --out "$WORK/bob.csv"
tool b2 grading-sheet.ts 'oidc|bob' $B_ORG --action import --csv "$WORK/notes3.csv"
tool b3 declare-quality-scale.ts 'oidc|bob' $B_ORG --csv "$WORK/echelle.csv" --name 'Intrus (test)' --reason 'test' --replace
check MG-12 'Autre organisation : campagne invisible pour la feuille, l’import et la déclaration ; aucun fichier ; rien n’est écrit' \
  '2|CAMPAIGN_NOT_FOUND_OR_INVISIBLE|2|CAMPAIGN_NOT_FOUND_OR_INVISIBLE|2|CAMPAIGN_NOT_FOUND_OR_INVISIBLE|false|2/6' \
  "$(cat "$WORK/b1.rc")|$(field b1 reason)|$(cat "$WORK/b2.rc")|$(field b2 reason)|$(cat "$WORK/b3.rc")|$(field b3 reason)|$([ -f "$WORK/bob.csv" ] && echo true || echo false)|$(q "$COUNTS")"

echo >> "$REPORT"
TOTAL=$((PASS + FAIL))
if [ "$FAIL" = "0" ]; then echo "Contrôles de bout en bout du martelage pratique : $PASS/$TOTAL PASS" | tee -a "$REPORT"; exit 0
else echo "Contrôles de bout en bout du martelage pratique : FAIL ($FAIL/$TOTAL)" | tee -a "$REPORT"; exit 1; fi
