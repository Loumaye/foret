#!/usr/bin/env bash
# Auto-contrôle par mutations (5D-C1) : prouve que les tests C1 détectent la suppression de chaque garde de 0022 / 0022s.
# Construit sur le modèle de selftest-d2a-mutations.sh (5D-D2a), qui n'est pas modifié. Avec PostGIS, les tests
# spatiaux C1 (spatial_step5d_c1.test.sql) sont aussi exécutés sur chaque copie.
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_c1_mut_*) créées puis supprimées ici ; la base de test
# principale (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
#   1. gabarit : migrations + harnais + tests existants (rls, identité, step* sauf step5d_c1) ;
#   2. témoin : copie non mutée → tous les contrôles C1 doivent être PASS (sinon l'auto-contrôle est invalide) ;
#   3. pour chaque mutation : copie du gabarit, mutation, tests C1 ; la mutation est DÉTECTÉE si au moins un des
#      contrôles ciblés est FAIL ou n'a pas pu s'exécuter (arrêt du fichier).
# Résultat : docs/phase-a/results/c1-mutation-selftest.txt ; code de sortie 0 seulement si témoin 100 % PASS
# et toutes les mutations détectées.
# Prérequis : comme test-db.sh (psql superutilisateur, rôles créés par bootstrap.sql).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/c1-mutation-selftest.txt"
TPL=foret_c1_mut_tpl
RUN=foret_c1_mut_run
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_c1_soil_observations.test.sql"
SPATIAL_SQL="$DBDIR/test/spatial_step5d_c1.test.sql"
{
  echo "Auto-contrôle par mutations 5D-C1 — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"
  echo "Bases jetables : $TPL (gabarit), $RUN (exécution) ; base principale non utilisée : $MAIN"
  echo
} > "$REPORT"

# 1. Gabarit
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $TPL" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $TPL OWNER foret_owner" >/dev/null
FORET_DB=$TPL bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "Gabarit : migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $TPL -f "$DBDIR/test/harness.sql" >/dev/null
for f in "$DBDIR/test/rls_audit.test.sql" "$DBDIR/test/identity_species.test.sql" "$DBDIR"/test/step[0-9]*_*.test.sql; do
  case "$f" in *step5d_c1_*) continue;; esac
  psql -X -q -v ON_ERROR_STOP=1 -d $TPL -f "$f" > /dev/null 2> "$WORK/pre.notices" || { echo "Gabarit : $f en échec" | tee -a "$REPORT"; exit 1; }
done

POSTGIS=$(psql -X -At -d $TPL -c "SELECT count(*) FROM pg_extension WHERE extname = 'postgis'")
echo "PostGIS dans le gabarit : $POSTGIS (tests spatiaux C1 exécutés si 1)" >> "$REPORT"
# Exécute les tests C1 (et spatiaux C1 si PostGIS) sur une copie fraîche du gabarit après la mutation $2.
run_case() {  # $1 = nom, $2 = fichier SQL de mutation (vide = témoin)
  psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $RUN" >/dev/null 2>&1
  psql -X -q -d postgres -c "CREATE DATABASE $RUN TEMPLATE $TPL OWNER foret_owner" >/dev/null || return 9
  if [ -n "$2" ]; then
    psql -X -q -v ON_ERROR_STOP=1 -d $RUN -f "$2" > "$WORK/$1.mutation.log" 2>&1 || { echo "mutation non appliquée"; return 8; }
  fi
  psql -X -v ON_ERROR_STOP=1 -d $RUN -f "$TEST_SQL" > /dev/null 2> "$WORK/$1.notices"
  echo $? > "$WORK/$1.rc"
  if [ "$POSTGIS" = "1" ]; then psql -X -v ON_ERROR_STOP=1 -d $RUN -f "$SPATIAL_SQL" > /dev/null 2>> "$WORK/$1.notices"; fi
  return 0
}
verdicts() {  # $1 = nom → lignes « ID VERDICT »
  grep -o '"id" : "[^"]*".*"verdict" : "[A-Z]*"' "$WORK/$1.notices" 2>/dev/null | sed -E 's/^"id" : "([^"]*)".*"verdict" : "([A-Z]*)"$/\1 \2/'
}

# 2. Témoin
run_case temoin ""
TOTAL=$(verdicts temoin | wc -l); FAILS=$(verdicts temoin | grep -c ' FAIL$')
echo "Témoin (aucune mutation) : $TOTAL contrôles, FAIL $FAILS, fin du fichier : code $(cat "$WORK/temoin.rc")" | tee -a "$REPORT"
BASE_OK=1
if [ "$FAILS" != "0" ] || [ "$(cat "$WORK/temoin.rc")" != "0" ] || [ "$TOTAL" = "0" ]; then BASE_OK=0; verdicts temoin | grep ' FAIL$' >> "$REPORT"; fi
echo >> "$REPORT"

# 3. Mutations (une par garde ; chacune doit être détectée par au moins un contrôle ciblé)
mk() { cat > "$WORK/$1.sql"; }
mk M01_mu_version_optional <<'SQL'
ALTER TABLE core.soil_observation ALTER COLUMN management_unit_version_id DROP NOT NULL;
SQL
mk M02_visit_optional <<'SQL'
ALTER TABLE core.soil_observation DROP CONSTRAINT soil_observation_field_needs_revision;
SQL
mk M03_same_org_visit <<'SQL'
-- Clé composite (visite, propriété) remplacée par une clé simple : une visite d'une autre organisation devient acceptée.
ALTER TABLE core.soil_observation DROP CONSTRAINT soil_observation_field_visit_id_property_id_fkey;
ALTER TABLE core.soil_observation ADD FOREIGN KEY (field_visit_id) REFERENCES core.field_visit (id);
SQL
mk M04_ph_without_method <<'SQL'
ALTER TABLE core.soil_measurement DROP CONSTRAINT soil_measurement_method_as_written_check;
ALTER TABLE core.soil_measurement ALTER COLUMN method_kind DROP NOT NULL;
SQL
mk M05_carbonate_without_evidence <<'SQL'
ALTER TABLE core.soil_horizon DROP CONSTRAINT soil_horizon_carbonate;
SQL
mk M06_horizon_depths <<'SQL'
ALTER TABLE core.soil_horizon DROP CONSTRAINT soil_horizon_depths;
SQL
mk M07_rls_leak <<'SQL'
CREATE POLICY c1_mut_leak ON core.soil_observation FOR SELECT TO foret_app USING (true);
SQL
mk M08_fake_declarant <<'SQL'
-- Le déclarant fourni par le client est conservé (faux déclarant humain).
DROP TRIGGER soil_observation_a_validation ON core.soil_observation;
SQL
mk M09_representativeness_unjustified <<'SQL'
ALTER TABLE core.soil_observation DROP CONSTRAINT soil_observation_representativeness;
SQL
mk M10_position_geometry <<'SQL'
-- Cohérence statut de position ↔ géométrie retirée (contrainte spatiale 0022s si PostGIS, sinon contrainte 0022).
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'core.soil_observation'::regclass AND conname = 'soil_observation_position_geometry') THEN
    ALTER TABLE core.soil_observation DROP CONSTRAINT soil_observation_position_geometry;
  ELSE
    ALTER TABLE core.soil_observation DROP CONSTRAINT soil_observation_position_needs_geometry;
  END IF;
END $$;
SQL
mk M11_orphan_horizon <<'SQL'
-- Horizon orphelin : clé vers l'observation retirée et contrôle « parent absent » neutralisé.
ALTER TABLE core.soil_horizon DROP CONSTRAINT soil_horizon_soil_observation_id_property_id_fkey;
DO $$
DECLARE d text := pg_get_functiondef('core.before_soil_record()'::regprocedure);
BEGIN
  d := replace(d, 'IF parent IS NULL THEN', 'IF false THEN');
  IF d !~ 'IF false THEN' THEN RAISE EXCEPTION 'mutation M11 incomplète'; END IF;
  EXECUTE d;
END $$;
SQL
mk M12_correction_overwrites <<'SQL'
-- Gardes retirées : une correction peut réécrire ou supprimer l'enregistrement d'origine.
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement',
                           'site_topography_observation', 'site_geomorphology_observation'] LOOP
    EXECUTE format('DROP TRIGGER %1$s_guard ON core.%1$I', t);
  END LOOP; END $$;
SQL
mk M13_chart_as_measured <<'SQL'
ALTER TABLE core.soil_horizon DROP CONSTRAINT soil_horizon_coarse_estimate;
ALTER TABLE core.soil_feature_observation DROP CONSTRAINT soil_feature_estimate;
SQL
mk M14_texture_to_ru <<'SQL'
-- Règle automatique texture → réserve utile (interdite dans C1).
ALTER TABLE core.soil_horizon ADD COLUMN available_water_mm_cm numeric
  GENERATED ALWAYS AS (CASE texture_as_written WHEN 'LA' THEN 1.95 WHEN 'S' THEN 0.70 END) STORED;
SQL
mk M15_invented_crs <<'SQL'
-- Système de coordonnées inventé : contrôles CRS / conversion retirés.
ALTER TABLE core.soil_observation DROP CONSTRAINT soil_observation_crs;
ALTER TABLE core.soil_observation DROP CONSTRAINT soil_observation_conversion;
SQL

# nom ; contrôles ciblés (expression rationnelle sur l'identifiant)
CASES="M01_mu_version_optional;^C1-02$
M02_visit_optional;^(C1-03|C1-03b)$
M03_same_org_visit;^C1-04$
M04_ph_without_method;^(C1-12|C1-12b)$
M05_carbonate_without_evidence;^(C1-14|C1-14b|C1-14c)$
M06_horizon_depths;^C1-08$
M07_rls_leak;^(C1-23|C1-23b|C1-S10)$
M08_fake_declarant;^C1-21b$
M09_representativeness_unjustified;^(C1-21|C1-21c|C1-48e)$
M10_position_geometry;^(C1-31f|C1-S03|C1-S04|C1-S06)$
M11_orphan_horizon;^C1-46$
M12_correction_overwrites;^(C1-48|C1-48b|C1-48c|C1-48d)$
M13_chart_as_measured;^(C1-35|C1-35c)$
M14_texture_to_ru;^C1-36$
M15_invented_crs;^(C1-31b|C1-S07)$"

ALL_DETECTED=1
printf '%-26s %-10s %s\n' "Mutation" "Résultat" "Contrôles ciblés (verdict)" >> "$REPORT"
while IFS=';' read -r name targets; do
  if ! run_case "$name" "$WORK/$name.sql"; then
    printf '%-26s %-10s %s\n' "$name" "ERREUR" "mutation non appliquée : $(tail -2 "$WORK/$name.mutation.log" | tr '\n' ' ')" | tee -a "$REPORT"
    ALL_DETECTED=0; continue
  fi
  seen=$(verdicts "$name" | grep -E "^[^ ]+ " | awk -v re="$targets" '$1 ~ re')
  # Contrôles ciblés attendus : ceux du témoin.
  expected_ids=$(verdicts temoin | awk -v re="$targets" '$1 ~ re {print $1}' | sort -u)
  detail=""; detected=0
  for id in $expected_ids; do
    v=$(echo "$seen" | awk -v id="$id" '$1 == id {print $2}' | head -1)
    [ -z "$v" ] && v="NON_EXÉCUTÉ"
    [ "$v" != "PASS" ] && detected=1
    detail="$detail $id=$v"
  done
  rc=$(cat "$WORK/$name.rc" 2>/dev/null || echo "?")
  [ "$rc" != "0" ] && detail="$detail (fichier interrompu, code $rc)"
  if [ "$detected" = "1" ]; then res="DÉTECTÉE"; else res="NON_DÉTECTÉE"; ALL_DETECTED=0; fi
  printf '%-26s %-10s %s\n' "$name" "$res" "$detail" | tee -a "$REPORT"
done <<< "$CASES"

echo >> "$REPORT"
if [ "$BASE_OK" = "1" ] && [ "$ALL_DETECTED" = "1" ]; then
  echo "AUTO-CONTRÔLE C1 : PASS (témoin 100 % PASS, 15/15 mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE C1 : FAIL" | tee -a "$REPORT"; exit 1
fi
