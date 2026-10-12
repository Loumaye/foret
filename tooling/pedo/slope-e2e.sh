#!/usr/bin/env bash
# 5D-C2c : parcours de bout en bout de la conversion de pente, sur une base JETABLE (foret_pedo_e2e) créée ici puis
# supprimée ; la base de test principale (FORET_TEST_DB) n'est jamais ouverte. Migrations réelles 0001 → 0026, données
# synthétiques (fixture-slope.sql), écriture par l'orchestrateur réel (run-slope-conversion.ts, rôle foret_app).
# Résultat : docs/phase-a/results/pedo-slope-e2e.txt ; code 0 seulement si tous les contrôles sont PASS.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/pedo-slope-e2e.txt"
DB=foret_pedo_e2e
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() { psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT
case "${FORET_TEST_DB:-foret_test}" in "$DB") echo "Base principale et base jetable confondues : refus" >&2; exit 2;; esac

A_ORG=00000000-0000-0000-0000-0000000000a1; B_ORG=00000000-0000-0000-0000-0000000000b1
A_PROP=5c2c0000-0000-0000-0000-0000000000a1; B_PROP=5c2c0000-0000-0000-0000-0000000000b1
ISS=https://idp.test
q() { psql -X -At -v ON_ERROR_STOP=1 -d $DB -c "$1" 2>&1; }
qa() {  # requête en foret_app avec contexte : $1 sujet, $2 organisation, $3 SQL
  psql -X -q -At -v ON_ERROR_STOP=1 -d $DB 2>&1 <<SQL | tail -n 1
BEGIN; SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('$ISS', '$1', '$2') \g /dev/null
$3;
ROLLBACK;
SQL
}
qe() {  # SQLSTATE d'une instruction : $1 sujet (vide = propriétaire foret_owner), $2 organisation, $3 SQL
  if [ -z "$1" ]; then
    psql -X -At -d $DB -v VERBOSITY=verbose -c "SET ROLE foret_owner; $3" 2>&1 | grep -o 'ERROR:  [0-9A-Z]\{5\}' | head -1 | cut -c9-
  else
    psql -X -At -d $DB -v VERBOSITY=verbose 2>&1 <<SQL | grep -o 'ERROR:  [0-9A-Z]\{5\}' | head -1 | cut -c9-
BEGIN; SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('$ISS', '$1', '$2') \g /dev/null
$3;
ROLLBACK;
SQL
  fi
}
run_engine() {  # $1 sujet, $2 organisation, $3 propriété, $4 dossier, $5… options ; écrit le JSON de sortie et le code
  node "$ROOT/tooling/pedo/run-slope-conversion.ts" --db $DB --issuer $ISS --subject "$1" --org "$2" --property "$3" --out "$WORK/$4" "${@:5}" > "$WORK/$4.out" 2> "$WORK/$4.err"
  echo $? > "$WORK/$4.rc"
}
field() { node -e "const o=JSON.parse(require('fs').readFileSync(process.argv[1],'utf8').trim().split('\n').pop());console.log(String(o[process.argv[2]]))" "$WORK/$1.out" "$2" 2>/dev/null; }
PASS=0; FAIL=0
check() {  # $1 id, $2 titre, $3 attendu, $4 obtenu
  if [ "$3" = "$4" ]; then PASS=$((PASS + 1)); v=PASS; else FAIL=$((FAIL + 1)); v=FAIL; fi
  printf '%s %s %s\n' "$1" "$v" "$2" >> "$REPORT"
  [ "$v" = FAIL ] && printf '    attendu : %s\n    obtenu  : %s\n' "$3" "$4" >> "$REPORT"
  printf '%s %s %s\n' "$1" "$v" "$2"
}
{ echo "5D-C2c — conversion de pente de bout en bout — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"; echo; } > "$REPORT"

# Base jetable : migrations réelles et données synthétiques
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $DB OWNER foret_owner" >/dev/null
FORET_DB=$DB bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $DB -f "$ROOT/tooling/pedo/fixture-slope.sql" > "$WORK/fixture.log" 2>&1 || { echo "données de test en échec" | tee -a "$REPORT"; cat "$WORK/fixture.log" >> "$REPORT"; exit 1; }
RAW_BEFORE=$(q "SELECT md5(string_agg(to_jsonb(t)::text, '' ORDER BY t.id)) FROM core.site_topography_observation t")

# PS01 — méthode non adoptée : refus, aucune écriture
run_engine 'oidc|alice' $A_ORG $A_PROP r01
check PS01 "Méthode non adoptée : refus avant écriture (code 2), aucune exécution enregistrée" \
  "2|REFUSED|METHOD_NOT_ADOPTED|0" "$(cat $WORK/r01.rc)|$(field r01 status)|$(field r01 refusals | cut -d' ' -f1)|$(q 'SELECT count(*) FROM core.pedo_calculation_run')"

# Adoption par la gestionnaire (décision humaine tracée par la base)
qa 'oidc|alice' $A_ORG "INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, reason) SELECT '$A_ORG', id, 'ADOPTED', 'Adoption de la conversion de pente (test 5D-C2c)' FROM ref.pedo_method_version WHERE method_code = 'slope_unit_conversion' AND method_version = '1'; COMMIT; BEGIN" >/dev/null

# PS02 — simulation : aucune écriture
run_engine 'oidc|alice' $A_ORG $A_PROP r02 --dry-run
check PS02 "Simulation (--dry-run) : plan de 10 valeurs, aucune écriture" "0|DRY_RUN|10|0" "$(cat $WORK/r02.rc)|$(field r02 status)|$(field r02 toWrite)|$(q 'SELECT count(*) FROM core.pedo_calculated_value')"

# PS03 — exécution réelle
run_engine 'oidc|alice' $A_ORG $A_PROP r03
check PS03 "Exécution : une exécution, 10 valeurs (5 relevés × 2 quantités), 6 calculées, 4 NON_EVALUABLE" \
  "0|WRITTEN|1|10|6|4" "$(cat $WORK/r03.rc)|$(field r03 status)|$(q 'SELECT count(*) FROM core.pedo_calculation_run')|$(q 'SELECT count(*) FROM core.pedo_calculated_value')|$(q "SELECT count(*) FROM core.pedo_calculated_value WHERE value_status = 'COMPUTED'")|$(q "SELECT count(*) FROM core.pedo_calculated_value WHERE value_status = 'NON_EVALUABLE'")"
VALS=$(q "SELECT string_agg(right(source_record_id::text, 1) || ':' || quantity || '=' || coalesce(value_numeric::text || ' ' || unit_code, reason_code || ' ' || array_to_string(missing_criteria, ',')), ' ; ' ORDER BY source_record_id, quantity) FROM core.pedo_calculated_value")
check PS04 "Valeurs : 12,5 % → 7,125° ; 30° → 57,735 % ; 50 gon → 45° → 100 % ; pente absente et 90° : NON_EVALUABLE motivés" \
  "1:SLOPE_DEGREE=7.1250 deg ; 1:SLOPE_PERCENT=12.5000 slope_pct ; 2:SLOPE_DEGREE=30.0000 deg ; 2:SLOPE_PERCENT=57.7350 slope_pct ; 3:SLOPE_DEGREE=45.0000 deg ; 3:SLOPE_PERCENT=100.0000 slope_pct ; 4:SLOPE_DEGREE=SLOPE_NOT_OBSERVED slope_value ; 4:SLOPE_PERCENT=SLOPE_NOT_OBSERVED slope_value ; 5:SLOPE_DEGREE=SLOPE_ANGLE_OUT_OF_DOMAIN slope_angle_below_90_degrees ; 5:SLOPE_PERCENT=SLOPE_ANGLE_OUT_OF_DOMAIN slope_angle_below_90_degrees" "$VALS"
check PS05 "Formule PostgreSQL de la méthode = moteur : 100·tan(radians(30)) et degrees(atan(0,125)) arrondis à 4 décimales" \
  "57.7350|7.1250" "$(q "SELECT round((100 * tan(radians(30)))::numeric, 4) || '|' || round(degrees(atan(0.125))::numeric, 4)")"
check PS06 "Exécution : méthode slope_unit_conversion@1, moteur @foret/pedo-engine c2c.1, paramètres explicites vides, auteur posé" \
  "slope_unit_conversion|1|@foret/pedo-engine|c2c.1|{}|00000000-0000-0000-0000-0000000000a2" \
  "$(q "SELECT m.method_code || '|' || m.method_version || '|' || r.engine_name || '|' || r.engine_version || '|' || r.parameters::text || '|' || r.recorded_by FROM core.pedo_calculation_run r JOIN ref.pedo_method_version m ON m.id = r.method_version_id")"
check PS07 "Contexte figé (0026) sur chaque valeur : méthode, version, statut, moteur, paramètres, exécution" "10" \
  "$(q "SELECT count(*) FROM core.pedo_calculated_value v JOIN core.pedo_calculation_run r ON r.id = v.calculation_run_id WHERE v.calculation_context ->> 'method_code' = 'slope_unit_conversion' AND v.calculation_context ->> 'method_version' = '1' AND v.calculation_context ->> 'method_content_status' = 'SPECIFICATION_LOADED' AND v.calculation_context ->> 'engine_name' = r.engine_name AND v.calculation_context ->> 'engine_version' = r.engine_version AND v.calculation_context -> 'parameters' = '{}'::jsonb AND (v.calculation_context ->> 'calculation_run_id')::uuid = r.id")"
check PS08 "Empreintes : inputs_hash = sha256(inputs_snapshot::text) ; empreinte du calcul recalculée = posée ; identiques à celles du moteur (garde de l'orchestrateur)" "10|10|10" \
  "$(q "SELECT count(*) FILTER (WHERE inputs_hash = encode(sha256(convert_to(inputs_snapshot::text, 'UTF8')), 'hex')) || '|' || count(*) FILTER (WHERE calculation_fingerprint = encode(sha256(convert_to(jsonb_build_object('spec', 'pedo-calc-fingerprint/1', 'inputs_hash', inputs_hash, 'context', calculation_context - 'calculation_run_id')::text, 'UTF8')), 'hex')) FROM core.pedo_calculated_value")|$(node -e "const p=JSON.parse(require('fs').readFileSync(process.argv[1],'utf8'));console.log(p.values.length)" $WORK/r03/plan.json)"
check PS09 "Provenance : relevé source, lignée, valeur telle qu'enregistrée, unité, méthode de mesure ; intermédiaires (nature de conversion, formule)" \
  "5c2c1000-0000-0000-0000-000000000001|5c2c1000-0000-0000-0000-000000000001|12.5|slope_pct|CLINOMETER|PCT_TO_DEG|pct = 100 * tan(radians(deg)); deg = degrees(atan(pct / 100)); deg = gon * 0.9" \
  "$(q "SELECT source_record_id || '|' || source_lineage_id || '|' || (inputs_snapshot ->> 'slope_value') || '|' || (inputs_snapshot ->> 'slope_unit') || '|' || (inputs_snapshot ->> 'slope_method') || '|' || (intermediates ->> 'conversion') || '|' || (intermediates ->> 'formula') FROM core.pedo_calculated_value WHERE source_record_id = '5c2c1000-0000-0000-0000-000000000001' AND quantity = 'SLOPE_DEGREE'")"
check PS10 "Observation brute jamais modifiée par le calcul" "$RAW_BEFORE" "$(q "SELECT md5(string_agg(to_jsonb(t)::text, '' ORDER BY t.id)) FROM core.site_topography_observation t")"

# PS11 — idempotence
run_engine 'oidc|alice' $A_ORG $A_PROP r11
check PS11 "Deuxième passage : à jour, aucune nouvelle exécution ni valeur" "0|UP_TO_DATE|10|1|10" \
  "$(cat $WORK/r11.rc)|$(field r11 status)|$(field r11 unchanged)|$(q 'SELECT count(*) FROM core.pedo_calculation_run')|$(q 'SELECT count(*) FROM core.pedo_calculated_value')"

# PS12 — isolation entre organisations
run_engine 'oidc|alice' $A_ORG $B_PROP r12
run_engine 'oidc|bob' $B_ORG $B_PROP r12b
check PS12 "Isolation : A sur la propriété de B refusé (propriété inaccessible) ; B sans adoption refusé ; aucune écriture" \
  "2|PROPERTY_NOT_ACCESSIBLE|2|METHOD_NOT_ADOPTED|0" \
  "$(cat $WORK/r12.rc)|$(field r12 refusals | cut -d' ' -f1)|$(cat $WORK/r12b.rc)|$(field r12b refusals | cut -d' ' -f1)|$(q "SELECT count(*) FROM core.pedo_calculated_value WHERE organization_id = '$B_ORG'")"
check PS13 "RLS : B ne lit ni l'exécution ni les valeurs de A" "0|0" \
  "$(qa 'oidc|bob' $B_ORG "SELECT count(*) FROM core.pedo_calculation_run")|$(qa 'oidc|bob' $B_ORG "SELECT count(*) FROM core.pedo_calculated_value")"
qa 'oidc|bob' $B_ORG "INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, reason) SELECT '$B_ORG', id, 'ADOPTED', 'Adoption (test 5D-C2c, B)' FROM ref.pedo_method_version WHERE method_code = 'slope_unit_conversion' AND method_version = '1'; COMMIT; BEGIN" >/dev/null
run_engine 'oidc|bob' $B_ORG $B_PROP r13
check PS14 "B après sa propre adoption : ses valeurs seulement (20 % → 11,3099°), rien de A" "0|WRITTEN|2|11.3099|10" \
  "$(cat $WORK/r13.rc)|$(field r13 status)|$(q "SELECT count(*) FROM core.pedo_calculated_value WHERE organization_id = '$B_ORG'")|$(q "SELECT value_numeric FROM core.pedo_calculated_value WHERE organization_id = '$B_ORG' AND quantity = 'SLOPE_DEGREE'")|$(q "SELECT count(*) FROM core.pedo_calculated_value WHERE organization_id = '$A_ORG'")"

# PS16 — immuabilité des résultats
VID=$(q "SELECT id FROM core.pedo_calculated_value WHERE source_record_id = '5c2c1000-0000-0000-0000-000000000002' AND quantity = 'SLOPE_PERCENT'")
check PS16 "Résultat historique non modifiable : application (aucun droit UPDATE), propriétaire (garde), suppression refusée" "42501|42501|42501" \
  "$(qe 'oidc|alice' $A_ORG "UPDATE core.pedo_calculated_value SET value_numeric = 1 WHERE id = '$VID'")|$(qe '' '' "UPDATE core.pedo_calculated_value SET value_numeric = 1 WHERE id = '$VID'")|$(qe '' '' "DELETE FROM core.pedo_calculated_value WHERE id = '$VID'")"

# PS17 — relevé corrigé : recalcul en correction (même lignée), anciens résultats conservés et clos
qa 'oidc|alice' $A_ORG "INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, slope_value, slope_unit, slope_method, confidence, supersedes_id, supersede_reason) VALUES ('5c2c1000-0000-0000-0000-000000000011', '$A_ORG', '$A_PROP', '5c2c0003-0000-0000-0000-0000000000a1', '5c2c0006-0000-0000-0000-0000000000a1', '5c2c0007-0000-0000-0000-0000000000a1', 'FIELD_MEASUREMENT', 14, 'slope_pct', 'CLINOMETER', 'MEDIUM', '5c2c1000-0000-0000-0000-000000000001', 'erreur de lecture (test)'); COMMIT; BEGIN" >/dev/null
# PS15 — droits : utilisateur en lecture seule, écriture refusée par la base (RLS), transaction entière annulée
run_engine 'oidc|dave' $A_ORG $A_PROP r15
check PS15 "Utilisateur en lecture seule : le plan prévoit 2 corrections mais la base refuse l'écriture (RLS) ; aucune exécution ni valeur ajoutée" \
  "1|1|10" "$(cat $WORK/r15.rc)|$(q "SELECT count(*) FROM core.pedo_calculation_run WHERE organization_id = '$A_ORG'")|$(q "SELECT count(*) FROM core.pedo_calculated_value WHERE organization_id = '$A_ORG'")"
run_engine 'oidc|alice' $A_ORG $A_PROP r17
check PS17 "Relevé corrigé : 2 corrections (même lignée), anciennes valeurs closes et conservées, 10 valeurs actives, 14 % → 7,9696°" \
  "0|WRITTEN|2|2|10|7.9696|5c2c1000-0000-0000-0000-000000000001" \
  "$(cat $WORK/r17.rc)|$(field r17 status)|$(field r17 corrections)|$(q "SELECT count(*) FROM core.pedo_calculated_value WHERE organization_id = '$A_ORG' AND superseded_at IS NOT NULL")|$(q "SELECT count(*) FROM core.pedo_calculated_value WHERE organization_id = '$A_ORG' AND superseded_at IS NULL")|$(q "SELECT value_numeric FROM core.pedo_calculated_value WHERE source_record_id = '5c2c1000-0000-0000-0000-000000000011' AND quantity = 'SLOPE_DEGREE'")|$(q "SELECT source_lineage_id FROM core.pedo_calculated_value WHERE source_record_id = '5c2c1000-0000-0000-0000-000000000011' AND quantity = 'SLOPE_DEGREE'")"

# PS18 — aucune autre méthode exécutée ; Bruand et D-19 intacts
check PS18 "Aucune exécution d'une autre méthode ; Bruand et D-19 toujours METADATA_ONLY ; deux méthodes exécutables seulement ; aucune déclaration de paramètre" \
  "0|METADATA_ONLY,METADATA_ONLY,METADATA_ONLY|2|0" \
  "$(q "SELECT count(*) FROM core.pedo_calculation_run r JOIN ref.pedo_method_version m ON m.id = r.method_version_id WHERE m.method_code <> 'slope_unit_conversion'")|$(q "SELECT string_agg(content_status, ',' ORDER BY method_code) FROM ref.pedo_method_version WHERE method_code IN ('texture_class_aisne_jamagne_15', 'ru_bruand_2004_texture_horizon', 'ru_bruand_2004_texture_horizon_bulk_density')")|$(q "SELECT count(*) FROM ref.pedo_method_version WHERE content_status = 'SPECIFICATION_LOADED'")|$(q "SELECT count(*) FROM ref.pedo_method_version WHERE specification ? 'parameters'")"
check PS19 "Aucune interprétation, station ou recommandation créée par le calcul" "0|0|0" \
  "$(q 'SELECT count(*) FROM core.pedo_assessment')|$(q 'SELECT count(*) FROM core.pedo_normalization')|$(q "SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname IN ('core', 'inv', 'ref') AND c.relname ~ '(station|recommend|suitab)'")"

# PS20 — méthode remplacée (base jetable seulement) : refus du moteur, et refus de la base si on contourne le moteur
psql -X -q -v ON_ERROR_STOP=1 -d $DB >/dev/null 2>&1 <<'SQL'
SET ROLE foret_owner;
INSERT INTO ref.pedo_method_version (id, method_code, method_version, kind, project_role, title, source_citation, produces, specification, content_status, lifecycle_status,
                                     rights_basis, license, distribution_status, corroboration_status, source_status)
  VALUES ('5c2c9000-0000-0000-0000-000000000002', 'slope_unit_conversion', 'test-2', 'CALCULATION', 'TEST_ONLY', 'Version de remplacement (TEST, base jetable)', 'TEST',
          ARRAY['SLOPE_DEGREE', 'SLOPE_PERCENT'], '{}', 'METADATA_ONLY', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST');
UPDATE ref.pedo_method_version SET lifecycle_status = 'REPLACED', replaced_by_id = '5c2c9000-0000-0000-0000-000000000002' WHERE method_code = 'slope_unit_conversion' AND method_version = '1';
SQL
qa 'oidc|alice' $A_ORG "INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, slope_value, slope_unit, slope_method, confidence) VALUES ('$A_ORG', '$A_PROP', '5c2c0003-0000-0000-0000-0000000000a1', 'DOCUMENT_TRANSCRIPTION', 'fiche (test)', '2026-06-01', 5, 'deg', 'MAP', 'LOW'); COMMIT; BEGIN" >/dev/null
run_engine 'oidc|alice' $A_ORG $A_PROP r20
BYPASS=$(psql -X -At -d $DB -v VERBOSITY=verbose 2>&1 <<SQL | grep -o 'ERROR:  [0-9A-Z]*' | cut -c9- | head -1
BEGIN; SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('$ISS', 'oidc|alice', '$A_ORG') \g /dev/null
INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version)
  SELECT '$A_ORG', '$A_PROP', id, 'contournement', '0' FROM ref.pedo_method_version WHERE method_code = 'slope_unit_conversion' AND method_version = '1';
ROLLBACK;
SQL
)
check PS20 "Méthode remplacée : refus du moteur (METHOD_REPLACED) sans écriture ; la base refuse aussi une exécution directe (23514)" \
  "2|METHOD_REPLACED|23514|2" "$(cat $WORK/r20.rc)|$(field r20 refusals | grep -o 'METHOD_REPLACED' | head -1)|$BYPASS|$(q 'SELECT count(*) FROM core.pedo_calculation_run WHERE organization_id = '"'$A_ORG'"'')"

{ echo; echo "Contrôles 5D-C2c : $PASS/$((PASS + FAIL)) PASS"; } >> "$REPORT"
echo "Contrôles 5D-C2c : $PASS/$((PASS + FAIL)) PASS"
[ "$FAIL" = "0" ] && exit 0 || exit 1
