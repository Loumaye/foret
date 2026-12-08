#!/usr/bin/env bash
# 5D-D2c lot M2 : fiche de martelage d'une campagne en base, avec les volumes de la méthode choisie, de bout en bout, sur une base
# JETABLE (foret_marking_e2e) créée ici puis supprimée ; la base de test principale (FORET_TEST_DB) n'est jamais ouverte.
# Migrations réelles 0001 → 0043, données SYNTHÉTIQUES (fixture-cubage-campaign.sql : méthode FICTIVE v = d²/1000, EXPÉRIMENTALE),
# échelle et notes FICTIVES saisies par foret_app, exécution par l'outil réel (run-marking-campaign.ts, lecture seule).
# Résultat : docs/phase-a/results/marking-campaign-e2e.txt ; code 0 seulement si tous les contrôles sont PASS.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/marking-campaign-e2e.txt"
DB=foret_marking_e2e
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() { psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT
case "${FORET_TEST_DB:-foret_test}" in "$DB") echo "Base principale et base jetable confondues : refus" >&2; exit 2;; esac

A_ORG=00000000-0000-0000-0000-0000000000a1; B_ORG=00000000-0000-0000-0000-0000000000b1
PROP=f2e00000-0000-0000-0000-0000000000a1; CAMP=f2e00008-0000-0000-0000-000000000001; TR=f2e0000d-0000-0000-0000-00000000000
ISS=https://idp.test
q() { psql -X -At -v ON_ERROR_STOP=1 -d $DB -c "$1" 2>&1; }
app() {  # SQL exécuté par foret_app dans le contexte d'alice (une transaction)
  printf "BEGIN;\nSET LOCAL ROLE foret_app;\nSELECT 1 FROM app.set_context_for_subject('%s', 'oidc|alice', '%s') \\\\g /dev/null\n%s\nCOMMIT;\n" "$ISS" "$A_ORG" "$1" \
    | psql -X -q -v ON_ERROR_STOP=1 -d $DB >> "$WORK/app.log" 2>&1
}
run() {  # $1 sujet, $2 organisation, $3 dossier, $4… options
  node "$ROOT/tooling/inventory/run-marking-campaign.ts" --db $DB --issuer $ISS --subject "$1" --org "$2" --campaign F2_CAMP --out "$WORK/$3" "${@:4}" > "$WORK/$3.out" 2> "$WORK/$3.err"
  echo $? > "$WORK/$3.rc"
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
{ echo "5D-D2c lot M2 — fiche de martelage en base de bout en bout — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"; echo; } > "$REPORT"

psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $DB OWNER foret_owner" >/dev/null
FORET_DB=$DB bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $DB -f "$ROOT/tooling/inventory/fixture-cubage-campaign.sql" > "$WORK/fixture.log" 2>&1 || { echo "fixture en échec" | tee -a "$REPORT"; cat "$WORK/fixture.log" >> "$REPORT"; exit 1; }
SNAP="SELECT md5(string_agg(t || ':' || n, ',' ORDER BY t)) FROM (SELECT 'tm' AS t, md5(string_agg(x::text, '|' ORDER BY x.id))::text AS n FROM inv.tree_measurement x
  UNION ALL SELECT 'sc', count(*)::text FROM inv.campaign_quality_scale UNION ALL SELECT 'gr', count(*)::text FROM inv.tree_quality_grade
  UNION ALL SELECT 'run', count(*)::text FROM inv.volume_calculation_run UNION ALL SELECT 'audit', count(*)::text FROM audit.audit_event) s"

# 1. Sans échelle déclarée : refus, aucun fichier.
run 'oidc|alice' $A_ORG run0 "${CL[@]}"
check MC-01 'Sans échelle de qualité déclarée pour la campagne : refus (code 2), aucun fichier' '2|QUALITY_SCALE_NOT_DECLARED|false' \
  "$(cat "$WORK/run0.rc")|$(grep -o 'QUALITY_SCALE_NOT_DECLARED' "$WORK/run0.out")|$([ -d "$WORK/run0" ] && echo true || echo false)"

# 2. Échelle du gestionnaire (A, B, BC, C, D, E) et notes : arbre 1 A, 2 BC, 3 sans note, 4 A, 5 E.
app "INSERT INTO inv.campaign_quality_scale (id, organization_id, property_id, campaign_id, scale_name, grades, reason) VALUES
  ('a2a2e010-0000-0000-0000-000000000001', '$A_ORG', '$PROP', '$CAMP', 'Échelle du gestionnaire (test)',
   '[{\"code\":\"A\",\"label\":\"Qualité A\"},{\"code\":\"B\",\"label\":\"Qualité B\"},{\"code\":\"BC\",\"label\":\"Qualité BC\"},{\"code\":\"C\",\"label\":\"Qualité C\"},{\"code\":\"D\",\"label\":\"Qualité D\"},{\"code\":\"E\",\"label\":\"Qualité E\"}]', 'Martelage de test');
INSERT INTO inv.tree_quality_grade (id, organization_id, property_id, campaign_id, tree_measurement_id, scale_id, grade_code) VALUES
  ('a2a2e020-0000-0000-0000-000000000001', '$A_ORG', '$PROP', '$CAMP', '${TR}1', 'a2a2e010-0000-0000-0000-000000000001', 'A'),
  ('a2a2e020-0000-0000-0000-000000000002', '$A_ORG', '$PROP', '$CAMP', '${TR}2', 'a2a2e010-0000-0000-0000-000000000001', 'BC'),
  ('a2a2e020-0000-0000-0000-000000000004', '$A_ORG', '$PROP', '$CAMP', '${TR}4', 'a2a2e010-0000-0000-0000-000000000001', 'A'),
  ('a2a2e020-0000-0000-0000-000000000005', '$A_ORG', '$PROP', '$CAMP', '${TR}5', 'a2a2e010-0000-0000-0000-000000000001', 'E');" \
  || { echo "échelle ou notes en échec" | tee -a "$REPORT"; cat "$WORK/app.log" >> "$REPORT"; }
BEFORE=$(q "$SNAP")
run 'oidc|alice' $A_ORG run1 "${CL[@]}"
AFTER1=$(q "$SNAP")
check MC-02 'Fiche construite ; cubage calculé ; 5 arbres retenus, aucun écarté ; total 3,000 m³ CALCULÉ (méthode FICTIVE v = d²/1000)' \
  '0|BUILT|COMPUTED|5|0|Toutes essences;toutes;toutes;toutes;5;3,000;CALCULÉ;' \
  "$(cat "$WORK/run1.rc")|$(node -e "const o=JSON.parse(require('fs').readFileSync(process.argv[1],'utf8'));console.log([o.status,o.cubage,o.retained,o.excluded].join('|'))" "$WORK/run1.out")|$(tail -1 "$WORK/run1/martelage.csv" | tr -d '\r')"
check MC-03 'Par qualité, dans l’ordre déclaré : A 2 arbres 1,300 m³ ; BC 1 arbre 0,900 m³ ; E 1 arbre 0,400 m³ ; non notée 1 arbre 0,400 m³' \
  'Toutes essences;toutes;A;Qualité A;2;1,300;CALCULÉ;|Toutes essences;toutes;BC;Qualité BC;1;0,900;CALCULÉ;|Toutes essences;toutes;E;Qualité E;1;0,400;CALCULÉ;|Toutes essences;toutes;non notée;non notée;1;0,400;CALCULÉ;' \
  "$(row run1 'Toutes essences;toutes;A;')|$(row run1 'Toutes essences;toutes;BC;')|$(row run1 'Toutes essences;toutes;E;')|$(row run1 'Toutes essences;toutes;non notée;')"
check MC-04 'Lisez-moi : méthode choisie et définition du volume ; EXPÉRIMENTALE → « SIMULATION » ; jamais « commercial »' '1|1|0' \
  "$(grep -c 'F2_FICTIF@1' "$WORK/run1/lisez-moi.txt")|$(grep -c 'SIMULATION, pas un volume de référence' "$WORK/run1/lisez-moi.txt")|$(cat "$WORK/run1/"*.csv "$WORK/run1/lisez-moi.txt" | grep -ci 'commercial')"

# 3. Échelle remplacée (A, B) : les notes données selon l'ancienne échelle ne sont jamais converties.
app "INSERT INTO inv.campaign_quality_scale (id, organization_id, property_id, campaign_id, scale_name, grades, reason, supersedes_id) VALUES
  ('a2a2e010-0000-0000-0000-000000000002', '$A_ORG', '$PROP', '$CAMP', 'Échelle v2 (test)', '[{\"code\":\"A\",\"label\":\"Qualité A\"},{\"code\":\"B\",\"label\":\"Qualité B\"}]', 'Correction (test)', 'a2a2e010-0000-0000-0000-000000000001');
INSERT INTO inv.tree_quality_grade (organization_id, property_id, campaign_id, tree_measurement_id, scale_id, grade_code, supersedes_id) VALUES
  ('$A_ORG', '$PROP', '$CAMP', '${TR}1', 'a2a2e010-0000-0000-0000-000000000002', 'B', 'a2a2e020-0000-0000-0000-000000000001');" \
  || { echo "remplacement en échec" | tee -a "$REPORT"; cat "$WORK/app.log" >> "$REPORT"; }
BEFORE2=$(q "$SNAP")
run 'oidc|alice' $A_ORG run2 "${CL[@]}"
check MC-05 'Après remplacement de l’échelle : arbre 1 renoté B retenu ; arbres 2, 4, 5 (notes de l’ancienne échelle) écartés avec motif ; arbre 3 non notée' \
  "0|${TR}2:QUALITY_GRADED_UNDER_SUPERSEDED_SCALE,${TR}4:QUALITY_GRADED_UNDER_SUPERSEDED_SCALE,${TR}5:QUALITY_GRADED_UNDER_SUPERSEDED_SCALE|Toutes essences;toutes;B;Qualité B;1;0,400;CALCULÉ;|Toutes essences;toutes;toutes;toutes;2;0,800;CALCULÉ;" \
  "$(cat "$WORK/run2.rc")|$(node -e "const o=JSON.parse(require('fs').readFileSync(process.argv[1],'utf8'));console.log(o.excluded.map(e=>e.ref+':'+e.reason).join(','))" "$WORK/run2/marking-campaign-report.json")|$(row run2 'Toutes essences;toutes;B;')|$(tail -1 "$WORK/run2/martelage.csv" | tr -d '\r')"

# 4. Refus et cloisonnement.
run 'oidc|alice' $A_ORG run3 --d-classes 17.5-27.5,27.5-37.5
check MC-06 'Convention de bornes absente : refus (code 2), aucun fichier' '2|false' "$(cat "$WORK/run3.rc")|$([ -d "$WORK/run3" ] && echo true || echo false)"
run 'oidc|bob' $B_ORG run4 "${CL[@]}"
check MC-07 'Autre organisation : campagne invisible, refus (code 2), aucun fichier' '2|CAMPAIGN_NOT_FOUND_OR_INVISIBLE|false' \
  "$(cat "$WORK/run4.rc")|$(grep -o 'CAMPAIGN_NOT_FOUND_OR_INVISIBLE' "$WORK/run4.out")|$([ -d "$WORK/run4" ] && echo true || echo false)"
check MC-08 'Lecture seule : arbres, échelles, notes, exécutions de calcul et journal d’audit inchangés par l’outil' "$BEFORE2" "$(q "$SNAP")"
check MC-09 'Lecture seule (première exécution) : arbres, échelles, notes, exécutions et journal d’audit inchangés' "$BEFORE" "$AFTER1"

echo >> "$REPORT"
TOTAL=$((PASS + FAIL))
if [ "$FAIL" = "0" ]; then echo "Contrôles de bout en bout de la fiche de martelage en base : $PASS/$TOTAL PASS" | tee -a "$REPORT"; exit 0
else echo "Contrôles de bout en bout de la fiche de martelage en base : FAIL ($FAIL/$TOTAL)" | tee -a "$REPORT"; exit 1; fi
