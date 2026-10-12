#!/usr/bin/env bash
# 5D-D2b.1 : calculs de mesure de bout en bout, sur une base JETABLE (foret_meas_e2e) créée ici puis supprimée ; la base de
# test principale (FORET_TEST_DB) n'est jamais ouverte. Migrations réelles 0001 → 0035, données SYNTHÉTIQUES
# (fixture-measurement.sql), exécution explicite par l'orchestrateur réel (run-measurement-calculation.ts, rôle foret_app).
# Résultat : docs/phase-a/results/measurement-e2e.txt ; code 0 seulement si tous les contrôles sont PASS.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/measurement-e2e.txt"
DB=foret_meas_e2e
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() { psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT
case "${FORET_TEST_DB:-foret_test}" in "$DB") echo "Base principale et base jetable confondues : refus" >&2; exit 2;; esac

A_ORG=00000000-0000-0000-0000-0000000000a1; B_ORG=00000000-0000-0000-0000-0000000000b1
A_PROP=d2b1e000-0000-0000-0000-0000000000a1
ISS=https://idp.test
q() { psql -X -At -v ON_ERROR_STOP=1 -d $DB -c "$1" 2>&1; }
run_engine() {  # $1 sujet, $2 organisation, $3 dossier, $4… options
  node "$ROOT/tooling/inventory/run-measurement-calculation.ts" --db $DB --issuer $ISS --subject "$1" --org "$2" --property $A_PROP --out "$WORK/$3" "${@:4}" > "$WORK/$3.out" 2> "$WORK/$3.err"
  echo $? > "$WORK/$3.rc"
}
field() { node -e "const o=JSON.parse(require('fs').readFileSync(process.argv[1],'utf8').trim().split('\n').pop());console.log(String(o[process.argv[2]]))" "$WORK/$1.out" "$2" 2>/dev/null; }
PASS=0; FAIL=0
check() {  # $1 id, $2 titre, $3 attendu, $4 obtenu
  if [ "$3" = "$4" ]; then PASS=$((PASS + 1)); v=PASS; else FAIL=$((FAIL + 1)); v=FAIL; fi
  printf '%s %s %s\n' "$1" "$v" "$2" >> "$REPORT"
  [ "$v" = FAIL ] && printf '    attendu : %s\n    obtenu  : %s\n' "$3" "$4" >> "$REPORT"
  printf '%s %s %s\n' "$1" "$v" "$2"
}
{ echo "5D-D2b.1 — calculs de mesure de bout en bout — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"; echo; } > "$REPORT"

psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $DB OWNER foret_owner" >/dev/null
FORET_DB=$DB bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $DB -f "$ROOT/tooling/inventory/fixture-measurement.sql" > "$WORK/fixture.log" 2>&1 || { echo "fixture en échec" | tee -a "$REPORT"; cat "$WORK/fixture.log" >> "$REPORT"; exit 1; }

check ME-00 'Avant exécution : aucune valeur calculée (aucun déclencheur ne calcule) ; constats d''observation posés à la saisie' \
  '0|D2:MEASURED_QUANTITY_VS_PROTOCOL_DIVERGENCE,D5:MEASUREMENT_HEIGHT_DIFFERS_FROM_NOMINAL' \
  "$(q "SELECT (SELECT count(*) FROM inv.measurement_calculated_value) || '|' || (SELECT string_agg('D' || right(detail_id::text, 1) || ':' || finding_code, ',' ORDER BY detail_id) FROM inv.tree_measurement_finding)")"

# 1. Exécution explicite (alice, gestionnaire de A), calculs « auto ».
run_engine 'oidc|alice' $A_ORG run1
check ME-01 'Exécution : écrite, 16 valeurs (10 COMPUTED, 6 NON_EVALUABLE), 1 arbre sous le seuil, 4 exécutions (une par méthode)' \
  '0|WRITTEN|16|10|6|1|4' \
  "$(cat "$WORK/run1.rc")|$(field run1 status)|$(field run1 toWrite)|$(field run1 computed)|$(field run1 nonEvaluable)|$(field run1 belowThreshold)|$(q "SELECT count(*) FROM inv.measurement_calculation_run")"
check ME-02 'Résultats par détail et par calcul (π mathématique ; moyenne exacte ; seuil ; catégorie ; motifs NON_EVALUABLE)' \
  "D1:SIZE_CATEGORY:K2,D1:THRESHOLD_STATUS:MEETS_THRESHOLD,D2:DIAMETER_FROM_CIRCUMFERENCE:$(node -e 'console.log(String(120 / Math.PI))') cm,D2:SIZE_CATEGORY:K2,D2:THRESHOLD_STATUS:NE:THRESHOLD_QUANTITY_MISMATCH,D3:READING_MEAN:30.25 cm,D3:SIZE_CATEGORY:K2,D3:THRESHOLD_STATUS:MEETS_THRESHOLD,D4:SIZE_CATEGORY:NE:CATEGORY_NOT_COVERED,D4:THRESHOLD_STATUS:BELOW_THRESHOLD,D5:SIZE_CATEGORY:NE:MEASUREMENT_HEIGHT_MISMATCH,D5:THRESHOLD_STATUS:MEETS_THRESHOLD,D6:SIZE_CATEGORY:NE:ROUNDING_TIE_RULE_UNSPECIFIED,D6:THRESHOLD_STATUS:MEETS_THRESHOLD,D7:SIZE_CATEGORY:NE:CATEGORY_REFERENTIAL_MISSING,D7:THRESHOLD_STATUS:NE:MEASURED_QUANTITY_UNKNOWN" \
  "$(q "SELECT string_agg('D' || right(detail_id::text, 1) || ':' || calculation_kind || ':' || CASE value_status WHEN 'COMPUTED' THEN coalesce(value_code, value_numeric::text || ' ' || unit_code) ELSE 'NE:' || reason_code END, ',' ORDER BY right(detail_id::text, 1), calculation_kind) FROM inv.measurement_calculated_value")"
check ME-03 'Conversion : valeur égale à c/π en double (pi() de PostgreSQL), différente de c/3,14 ; hypothèses de forme portées' \
  'true|false|2' \
  "$(q "SELECT (value_numeric::float8 = 120::float8 / pi()) || '|' || (value_numeric = round(120 / 3.14, 15)) || '|' || cardinality(assumptions) FROM inv.measurement_calculated_value WHERE calculation_kind = 'DIAMETER_FROM_CIRCUMFERENCE'")"
check ME-04 'Empreintes posées par la base : entrées = sha256(instantané), empreinte de calcul, empreintes du profil et du référentiel' \
  'true|16|true' \
  "$(q "SELECT bool_and(inputs_hash = encode(sha256(convert_to(inputs_snapshot::text, 'UTF8')), 'hex')) || '|' || count(DISTINCT calculation_fingerprint) || '|' ||
              bool_and(profile_content_hash = (SELECT content_hash FROM ref.inventory_measurement_profile p WHERE p.id = v.profile_id)
                       AND (calculation_kind <> 'SIZE_CATEGORY' OR referential_id IS NULL OR referential_content_hash = (SELECT content_hash FROM ref.size_category_referential r WHERE r.id = v.referential_id)))
         FROM inv.measurement_calculated_value v")"
check ME-05 'Arbre sous le seuil : constat MEASURED_BELOW_DECLARED_THRESHOLD lié au calcul ; l''arbre et son détail sont conservés' \
  'D4:open|1|1' \
  "$(q "SELECT (SELECT string_agg('D' || right(f.detail_id::text, 1) || ':' || f.status, ',') FROM inv.tree_measurement_finding f WHERE f.finding_code = 'MEASURED_BELOW_DECLARED_THRESHOLD') || '|' ||
              (SELECT count(*) FROM inv.tree_measurement WHERE id = 'd2b1e00e-0000-0000-0000-000000000004') || '|' || (SELECT count(*) FROM inv.tree_measurement_detail WHERE id = 'd2b1e00f-0000-0000-0000-000000000004')")"
check ME-06 'Aucune donnée d''observation modifiée (dbh_cm, détails, lectures) et aucune catégorie écrite dans l''observation' \
  '30.00||5.00|40.00|22.00|7|2' \
  "$(q "SELECT string_agg(coalesce(dbh_cm::text, ''), '|' ORDER BY id) FILTER (WHERE id IN ('d2b1e00e-0000-0000-0000-000000000001', 'd2b1e00e-0000-0000-0000-000000000004', 'd2b1e00e-0000-0000-0000-000000000005', 'd2b1e00e-0000-0000-0000-000000000006', 'd2b1e00e-0000-0000-0000-000000000002')) || '|' || (SELECT count(*) FROM inv.tree_measurement_detail) || '|' || (SELECT count(*) FROM inv.tree_measurement_reading) FROM inv.tree_measurement")"

# 2. Nouvelle exécution sans changement : rien n'est réécrit (mêmes empreintes).
run_engine 'oidc|alice' $A_ORG run2
check ME-07 'Seconde exécution sur les mêmes entrées : UP_TO_DATE, aucune écriture' '0|UP_TO_DATE|16|16' \
  "$(cat "$WORK/run2.rc")|$(field run2 status)|$(field run2 unchanged)|$(q "SELECT count(*) FROM inv.measurement_calculated_value")"

# 3. Calcul demandé explicitement : conversion de tous les détails (NE-04 pour les diamètres, NE-02 pour la grandeur inconnue).
run_engine 'oidc|alice' $A_ORG run3 --kinds DIAMETER_FROM_CIRCUMFERENCE --dry-run
check ME-08 'Conversion demandée pour tous les détails (simulation) : 1 COMPUTED (déjà calculée, inchangée), 6 NON_EVALUABLE (diamètres, grandeur inconnue)' \
  '0|DRY_RUN|6|0|6|1' \
  "$(cat "$WORK/run3.rc")|$(field run3 status)|$(field run3 toWrite)|$(field run3 computed)|$(field run3 nonEvaluable)|$(field run3 unchanged)"
check ME-09 'Motifs de la simulation : NE-04 pour les diamètres, NE-02 pour la grandeur inconnue' \
  'CONVERSION_SOURCE_NOT_CIRCUMFERENCE:5,MEASURED_QUANTITY_UNKNOWN:1' \
  "$(node -e "const p=JSON.parse(require('fs').readFileSync('$WORK/run3/plan.json','utf8'));const c={};for(const v of p.values){const k=v.result.reasonCode;c[k]=(c[k]||0)+1}console.log(Object.keys(c).sort().map(k=>k+':'+c[k]).join(','))")"

# 4. Autre organisation : aucune lecture, aucune écriture.
run_engine 'oidc|bob' $B_ORG run4
check ME-10 'Bob (organisation B) sur la propriété de A : REFUSED (code 2), aucune écriture' '2|REFUSED|0|16' \
  "$(cat "$WORK/run4.rc")|$(field run4 status)|$(field run4 details)|$(q "SELECT count(*) FROM inv.measurement_calculated_value")"

# 5. Garde de l'orchestrateur : une valeur falsifiée par la base est refusée (instantané recalculé) — contrôle direct.
check ME-11 'Instantané falsifié (circonférence 121 au lieu de 120) refusé par la base (23514)' '23514' \
  "$(psql -X -At -d $DB -v VERBOSITY=verbose 2>&1 <<SQL | grep -o 'ERROR:  [0-9A-Z]\{5\}' | head -1 | cut -c9-
BEGIN; SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('$ISS', 'oidc|alice', '$A_ORG') \g /dev/null
INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric, unit_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
SELECT '$A_ORG', '$A_PROP', calculation_run_id, detail_id, calculation_kind, 'COMPUTED', 121 / pi(), 'cm', '{}', '{}', assumptions, jsonb_set(inputs_snapshot, '{input,detail,raw_value}', '"121"')
  FROM inv.measurement_calculated_value WHERE calculation_kind = 'DIAMETER_FROM_CIRCUMFERENCE';
ROLLBACK;
SQL
)"

{ echo; echo "Contrôles : $((PASS + FAIL)) — PASS $PASS — FAIL $FAIL"; } >> "$REPORT"
echo "Contrôles : $((PASS + FAIL)) — PASS $PASS — FAIL $FAIL"
[ "$FAIL" = 0 ]
