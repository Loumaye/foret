#!/usr/bin/env bash
# 5D-C2e (0028) — verrous et concurrence des corrections pédologiques, deux sessions réelles (impossible dans un fichier
# SQL unique). Base JETABLE foret_c2ep_conc créée ici puis supprimée ; la base de test principale n'est jamais ouverte.
#   K1 : une tentative REFUSÉE (Carol, propriété non autorisée) ne doit poser aucun verrou sur la version visée : une
#        correction légitime concurrente (Alice) n'attend pas ;
#   K2 : deux corrections légitimes simultanées de la même version (valeur calculée, couche organique, critère zones
#        humides) : une seule aboutit, l'autre est refusée (23514), une seule version en vigueur.
# Option : FORET_C2EP_WITHOUT_0028=1 → migrations 0001 → 0027 seulement (reproduction de l'état antérieur au correctif).
# Sortie : lignes « K… PASS|FAIL … » et « Concurrence 0028 : n/N PASS » ; code 0 seulement si tout est PASS.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
DB=foret_c2ep_conc
WORK="$(mktemp -d)"
cleanup() { psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT
case "${FORET_TEST_DB:-foret_test}" in "$DB") echo "Base principale et base jetable confondues : refus" >&2; exit 2;; esac

MIGDIR="$DBDIR"
if [ "${FORET_C2EP_WITHOUT_0028:-0}" = "1" ]; then
  mkdir -p "$WORK/db/migrations" && cp -r "$DBDIR/scripts" "$WORK/db/" && cp "$DBDIR"/migrations/*.sql "$WORK/db/migrations/" && rm -f "$WORK"/db/migrations/0028_*.sql
  MIGDIR="$WORK/db"
fi
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $DB OWNER foret_owner" >/dev/null
FORET_DB=$DB bash "$MIGDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "migrations en échec"; cat "$WORK/migrate.log"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $DB -f "$DBDIR/test/harness.sql" >/dev/null
psql -X -q -d $DB -f "$DBDIR/test/rls_audit.test.sql" >/dev/null 2>&1   # utilisateurs et organisations de test (Alice, Carol, Bob…)

A=00000000-0000-0000-0000-0000000000a1
ctx() { echo "SET ROLE foret_app; SELECT 1 FROM app.set_context_for_subject('https://idp.test', '$1', '$A') \\g /dev/null"; }
# Données validées (COMMIT) : PA1 (Carol en écriture), PA2 (Carol sans droit) ; sur PA2 : relevé, observation, exécution,
# valeur VA0, couche organique OA0, critère WA0 (adoptions slope et zones humides par Alice).
psql -X -q -v ON_ERROR_STOP=1 -d $DB > "$WORK/setup.log" 2>&1 <<SQL || { echo "données de test en échec"; cat "$WORK/setup.log"; exit 1; }
BEGIN;
$(ctx 'oidc|alice')
INSERT INTO core.property (id, organization_id, name) VALUES ('c2e70000-0000-0000-0000-0000000000a1', '$A', 'K PA1'), ('c2e70000-0000-0000-0000-0000000000a2', '$A', 'K PA2');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('c2e70001-0000-0000-0000-0000000000a2', '$A', 'c2e70000-0000-0000-0000-0000000000a2', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES ('c2e70002-0000-0000-0000-0000000000a2', '$A', 'c2e70000-0000-0000-0000-0000000000a2', 'c2e70001-0000-0000-0000-0000000000a2', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('c2e70003-0000-0000-0000-0000000000a2', '$A', 'c2e70000-0000-0000-0000-0000000000a2', 'c2e70002-0000-0000-0000-0000000000a2', 'c2e70001-0000-0000-0000-0000000000a2', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '$A', 'c2e70000-0000-0000-0000-0000000000a1', id, 'write' FROM core.membership WHERE organization_id = '$A' AND user_id = '00000000-0000-0000-0000-0000000000a3';
INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, reason)
  SELECT '$A', id, 'ADOPTED', 'adoption (test K)' FROM ref.pedo_method_version WHERE method_code IN ('slope_unit_conversion', 'wetland_soil_criterion_arrete_2008');
INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, slope_value, slope_unit, slope_method, confidence)
  VALUES ('c2e71000-0000-0000-0000-0000000000a2', '$A', 'c2e70000-0000-0000-0000-0000000000a2', 'c2e70003-0000-0000-0000-0000000000a2', 'OTHER', 'x', '2026-05-01', 10, 'deg', 'MAP', 'LOW');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence)
  VALUES ('c2e72000-0000-0000-0000-0000000000a2', '$A', 'c2e70000-0000-0000-0000-0000000000a2', 'c2e70003-0000-0000-0000-0000000000a2', 'OTHER', 'x', '2026-05-01', 'LOW');
INSERT INTO core.pedo_calculation_run (id, organization_id, property_id, method_version_id, engine_name, engine_version)
  SELECT 'c2e74000-0000-0000-0000-0000000000a2', '$A', 'c2e70000-0000-0000-0000-0000000000a2', id, 'test', '0' FROM ref.pedo_method_version WHERE method_code = 'slope_unit_conversion';
INSERT INTO core.pedo_calculated_value (id, organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, value_status, reason_code, inputs_snapshot)
  VALUES ('c2e75000-0000-0000-0000-000000000000', '$A', 'c2e70000-0000-0000-0000-0000000000a2', 'c2e74000-0000-0000-0000-0000000000a2', 'SLOPE_DEGREE', 'site_topography_observation',
          'c2e71000-0000-0000-0000-0000000000a2', 'NON_EVALUABLE', 'TEST', '{}');
INSERT INTO core.soil_organic_horizon (id, organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence)
  VALUES ('c2e73000-0000-0000-0000-000000000000', '$A', 'c2e70000-0000-0000-0000-0000000000a2', 'c2e72000-0000-0000-0000-0000000000a2', 'OTHER', 1, 'OL', 'PRESENT', 'LOW');
INSERT INTO core.wetland_soil_criterion_assessment (id, organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence)
  SELECT 'c2e76000-0000-0000-0000-000000000000', '$A', 'c2e70000-0000-0000-0000-0000000000a2', 'c2e72000-0000-0000-0000-0000000000a2', id, 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'LOW'
    FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008';
COMMIT;
SQL

# Instructions de correction (version remplacée $1, motif $2) pour les trois tables.
val_sql() { echo "INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, value_status, reason_code, inputs_snapshot, supersedes_id, supersede_reason)
  VALUES ('$A', 'c2e70000-0000-0000-0000-0000000000a2', 'c2e74000-0000-0000-0000-0000000000a2', 'SLOPE_DEGREE', 'site_topography_observation', 'c2e71000-0000-0000-0000-0000000000a2', 'NON_EVALUABLE', 'K', '{}', '$1', '$2');"; }
org_sql() { echo "INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence, supersedes_id, supersede_reason)
  VALUES ('$A', 'c2e70000-0000-0000-0000-0000000000a2', 'c2e72000-0000-0000-0000-0000000000a2', 'OTHER', 1, 'OF', 'PRESENT', 'LOW', '$1', '$2');"; }
wet_sql() { echo "INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence, supersedes_id, supersede_reason)
  SELECT '$A', 'c2e70000-0000-0000-0000-0000000000a2', 'c2e72000-0000-0000-0000-0000000000a2', id, 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'MEDIUM', '$1', '$2'
    FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008';"; }
sqlstate() { local c; c=$(grep -o 'ERROR:  [0-9A-Z]\{5\}' "$1" | head -1 | cut -c9-); echo "${c:-aucune}"; }

PASS=0; FAIL=0
check() { if [ "$3" = "$4" ]; then PASS=$((PASS + 1)); v=PASS; else FAIL=$((FAIL + 1)); v=FAIL; fi; echo "$1 $v $2 — attendu [$3] obtenu [$4]"; }

# K1 : Carol tente (sur PA2, non autorisée) de corriger chaque version et garde sa transaction ouverte 3 s après le refus.
for t in val org wet; do
  case $t in val) id=c2e75000-0000-0000-0000-000000000000;; org) id=c2e73000-0000-0000-0000-000000000000;; wet) id=c2e76000-0000-0000-0000-000000000000;; esac
  { echo "BEGIN;"; ctx 'oidc|carol'; ${t}_sql $id 'tentative (test K)'; echo "\\! sleep 3"; echo "ROLLBACK;"; } > "$WORK/k1_$t.carol.sql"
  psql -X -d $DB -v VERBOSITY=verbose -f "$WORK/k1_$t.carol.sql" > "$WORK/k1_$t.carol.out" 2>&1 &
  sleep 1
  { echo "SET lock_timeout = '1s';"; echo "BEGIN;"; ctx 'oidc|alice'; ${t}_sql $id 'correction légitime (test K1)'; echo "ROLLBACK;"; } > "$WORK/k1_$t.alice.sql"
  psql -X -d $DB -v VERBOSITY=verbose -f "$WORK/k1_$t.alice.sql" > "$WORK/k1_$t.alice.out" 2>&1
  wait
  check "K1-$t" "tentative refusée de Carol sans verrou : la correction d'Alice n'attend pas (aucun 55P03) ; Carol refusée 42501" \
    "aucune|42501" "$(sqlstate "$WORK/k1_$t.alice.out")|$(sqlstate "$WORK/k1_$t.carol.out")"
done

# K2 : deux corrections légitimes simultanées (Alice, deux sessions) ; la première garde son verrou 2 s.
for t in val org wet; do
  case $t in val) id=c2e75000-0000-0000-0000-000000000000;; org) id=c2e73000-0000-0000-0000-000000000000;; wet) id=c2e76000-0000-0000-0000-000000000000;; esac
  { echo "BEGIN;"; ctx 'oidc|alice'; ${t}_sql $id 'correction 1 (test K2)'; echo "SELECT pg_sleep(2);"; echo "COMMIT;"; } > "$WORK/k2_$t.1.sql"
  { echo "BEGIN;"; ctx 'oidc|alice'; ${t}_sql $id 'correction 2 (test K2)'; echo "COMMIT;"; } > "$WORK/k2_$t.2.sql"
  psql -X -d $DB -v VERBOSITY=verbose -f "$WORK/k2_$t.1.sql" > "$WORK/k2_$t.1.out" 2>&1 &
  sleep 0.5
  psql -X -d $DB -v VERBOSITY=verbose -f "$WORK/k2_$t.2.sql" > "$WORK/k2_$t.2.out" 2>&1
  wait
  tbl=$(case $t in val) echo pedo_calculated_value;; org) echo soil_organic_horizon;; wet) echo wetland_soil_criterion_assessment;; esac)
  check "K2-$t" "corrections simultanées : la première aboutit, la seconde attend le verrou puis est refusée (23514) ; une seule version en vigueur, motif de la première" \
    "aucune|23514|1|correction 1 (test K2)" \
    "$(sqlstate "$WORK/k2_$t.1.out")|$(sqlstate "$WORK/k2_$t.2.out")|$(psql -X -At -d $DB -c "SELECT count(*) FROM core.$tbl WHERE lineage_id = '$id' AND superseded_at IS NULL")|$(psql -X -At -d $DB -c "SELECT supersede_reason FROM core.$tbl WHERE supersedes_id = '$id'")"
done
echo "Concurrence 0028 : $PASS/$((PASS + FAIL)) PASS"
[ "$FAIL" = "0" ] && exit 0 || exit 1
