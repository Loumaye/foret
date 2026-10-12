#!/usr/bin/env bash
# Auto-contrôle par mutations (5D-C2a) : prouve que les tests C2a détectent la suppression de chaque garde de 0023.
# Construit sur le modèle de selftest-c1-mutations.sh (5D-C1), qui n'est pas modifié. C2a n'a pas de partie spatiale.
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_c2a_mut_*) créées puis supprimées ici ; la base de test
# principale (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
#   1. gabarit : migrations + harnais + tests existants (rls, identité, step* sauf step5d_c2a) ;
#   2. témoin : copie non mutée → tous les contrôles C2a doivent être PASS (sinon l'auto-contrôle est invalide) ;
#   3. pour chaque mutation : copie du gabarit, mutation, tests C2a ; la mutation est DÉTECTÉE si au moins un des
#      contrôles ciblés est FAIL ou n'a pas pu s'exécuter (arrêt du fichier).
# Résultat : docs/phase-a/results/c2a-mutation-selftest.txt ; code de sortie 0 seulement si témoin 100 % PASS
# et toutes les mutations détectées.
# Prérequis : comme test-db.sh (psql superutilisateur, rôles créés par bootstrap.sql).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/c2a-mutation-selftest.txt"
TPL=foret_c2a_mut_tpl
RUN=foret_c2a_mut_run
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_c2a_pedo_foundation.test.sql"
{
  echo "Auto-contrôle par mutations 5D-C2a — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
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
  case "$f" in *step5d_c2a_*) continue;; esac
  psql -X -q -v ON_ERROR_STOP=1 -d $TPL -f "$f" > /dev/null 2> "$WORK/pre.notices" || { echo "Gabarit : $f en échec" | tee -a "$REPORT"; exit 1; }
done

# Exécute les tests C2a sur une copie fraîche du gabarit après la mutation $2.
run_case() {  # $1 = nom, $2 = fichier SQL de mutation (vide = témoin)
  psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $RUN" >/dev/null 2>&1
  psql -X -q -d postgres -c "CREATE DATABASE $RUN TEMPLATE $TPL OWNER foret_owner" >/dev/null || return 9
  if [ -n "$2" ]; then
    psql -X -q -v ON_ERROR_STOP=1 -d $RUN -f "$2" > "$WORK/$1.mutation.log" 2>&1 || { echo "mutation non appliquée"; return 8; }
  fi
  psql -X -v ON_ERROR_STOP=1 -d $RUN -f "$TEST_SQL" > /dev/null 2> "$WORK/$1.notices"
  echo $? > "$WORK/$1.rc"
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
# Remplacement contrôlé dans core.before_pedo_record() : échoue si le motif n'est pas trouvé (mutation non appliquée).
# Appels successifs pour un même nom : remplacements cumulés.
fn_mut() {  # $1 = nom, $2 = motif, $3 = remplacement
  cat >> "$WORK/$1.sql" <<SQL
DO \$mut\$
DECLARE d text := pg_get_functiondef('core.before_pedo_record()'::regprocedure);
BEGIN
  IF position(\$o\$$2\$o\$ IN d) = 0 THEN RAISE EXCEPTION 'mutation $1 : motif introuvable'; END IF;
  EXECUTE replace(d, \$o\$$2\$o\$, \$n\$$3\$n\$);
END \$mut\$;
SQL
}
fn_mut M01_derived_without_method "ELSIF j ? 'method_version_id' OR TG_TABLE_NAME = 'pedo_calculated_value' THEN" "ELSIF (j ->> 'method_version_id') IS NOT NULL OR TG_TABLE_NAME = 'pedo_calculated_value' THEN"
echo "ALTER TABLE core.pedo_normalization ALTER COLUMN method_version_id DROP NOT NULL;" >> "$WORK/M01_derived_without_method.sql"
mk M02_version_optional <<'SQL'
ALTER TABLE ref.pedo_method_version DROP CONSTRAINT pedo_method_version_method_version_check;
SQL
mk M03_adoption_ignored <<'SQL'
-- Méthode inconnue de l'organisation acceptée : adoption toujours vraie.
CREATE OR REPLACE FUNCTION core.pedo_method_is_adopted(p_org uuid, p_method uuid) RETURNS boolean
  LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$ SELECT true $$;
SQL
fn_mut M04_raw_overwritten "NEW.source_value_as_written := src ->> col;" "NEW.source_value_as_written := coalesce(NEW.source_value_as_written, src ->> col);"
mk M05_non_evaluable_as_zero <<'SQL'
ALTER TABLE core.pedo_calculated_value DROP CONSTRAINT pedo_calc_value;
SQL
# Exigence granulométrique entièrement retirée : une texture tactile peut produire une « classe calculée ».
mk M06_tactile_as_granulometry <<'SQL'
ALTER TABLE core.pedo_calculated_value DROP CONSTRAINT pedo_calc_texture_granulometry;
SQL
fn_mut M06_tactile_as_granulometry "IF NEW.quantity = 'TEXTURE_CLASS_FROM_GRANULOMETRY' THEN
        IF NEW.granulometry_protocol_id" "IF false THEN
        IF NEW.granulometry_protocol_id"
fn_mut M07_surface_as_volume "IF NEW.coarse_fragments_basis_used = 'VOLUME' AND NEW.source_entity = 'soil_horizon' AND" "IF false AND"
fn_mut M08_ru_missing_bulk_density "IF (m -> 'specification' ->> 'requires_bulk_density')::boolean IS TRUE AND" "IF false AND"
fn_mut M09_metadata_only_executed "IF m ->> 'content_status' <> 'SPECIFICATION_LOADED'" "IF false"
fn_mut M10_auger_to_effective_depth "IF TG_TABLE_NAME <> 'pedo_calculation_run'
       AND NOT" "IF false
       AND NOT"
fn_mut M11_replaced_method_reused "IF m ->> 'lifecycle_status' IN ('REPLACED', 'DEPRECATED') THEN" "IF false THEN"
mk M12_history_rewritable <<'SQL'
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['pedo_normalization', 'pedo_calculation_run', 'pedo_calculated_value', 'pedo_assessment'] LOOP
    EXECUTE format('DROP TRIGGER %1$s_guard ON core.%1$I', t);
  END LOOP; END $$;
SQL
mk M13_rls_leak <<'SQL'
CREATE POLICY c2a_mut_leak ON core.pedo_normalization FOR SELECT TO foret_app USING (true);
SQL
fn_mut M14_same_org_removed "IF src IS NULL OR src ->> 'property_id' <> j ->> 'property_id' OR src ->> 'organization_id' <> j ->> 'organization_id' THEN" "IF src IS NULL THEN"
mk M15_fake_validator <<'SQL'
DROP TRIGGER pedo_normalization_a_decision ON core.pedo_normalization;
DROP TRIGGER pedo_assessment_a_decision ON core.pedo_assessment;
SQL
fn_mut M16_hydromorphy_wetland_merged "IF voc ->> 'subject' <> want_subject THEN" "IF false THEN"
mk M17_station_created <<'SQL'
CREATE TABLE core.station_candidate (id uuid PRIMARY KEY, pedo_assessment_id uuid);
SQL
mk M18_species_recommendation <<'SQL'
ALTER TABLE core.pedo_assessment ADD COLUMN recommended_species text;
SQL
fn_mut M19_lab_texture_as_field "IF j ->> 'attribute' = 'TEXTURE_FIELD' AND src ->> 'texture_method' = 'LABORATORY' THEN" "IF false THEN"
fn_mut M20_sum_renormalized "IF tol IS NULL OR abs(s - 100) > tol THEN" "IF false THEN"
fn_mut M21_granulometry_without_protocol "IF NEW.granulometry_protocol_id IS NULL OR cardinality(NEW.input_measurement_ids) <> 3 THEN" "IF false THEN"
fn_mut M21_granulometry_without_protocol "IF NOT EXISTS (SELECT 1 FROM core.pedo_granulometry_protocol p WHERE p.id = NEW.granulometry_protocol_id AND p.superseded_at IS NULL) THEN" "IF false THEN"
fn_mut M22_bulk_density_claimed_measured "IF NEW.bulk_density_nature = 'MEASURED_BULK_DENSITY' AND NOT EXISTS" "IF false AND NOT EXISTS"
fn_mut M23_profile_extrapolated "IF NEW.quantity = 'RU_PROFILE' AND NOT" "IF false AND NOT"
fn_mut M24_stale_source_reused "IF src ->> 'superseded_at' IS NOT NULL THEN" "IF false THEN"

# nom ; contrôles ciblés (expression rationnelle sur l'identifiant)
CASES="M01_derived_without_method;^C2A-N05$
M02_version_optional;^C2A-R01$
M03_adoption_ignored;^(C2A-N03|C2A-K00|C2A-L05)$
M04_raw_overwritten;^C2A-N01$
M05_non_evaluable_as_zero;^C2A-K03$
M06_tactile_as_granulometry;^C2A-K09$
M07_surface_as_volume;^C2A-K10$
M08_ru_missing_bulk_density;^C2A-K12$
M09_metadata_only_executed;^(C2A-K01|C2A-K17|C2A-I04|C2A-I06|C2A-I13|C2A-I14)$
M10_auger_to_effective_depth;^(C2A-I07|C2A-K20)$
M11_replaced_method_reused;^C2A-H11$
M12_history_rewritable;^(C2A-H07|C2A-H08|C2A-H09)$
M13_rls_leak;^C2A-L03$
M14_same_org_removed;^C2A-N14$
M15_fake_validator;^(C2A-N01|C2A-N13|C2A-I11|C2A-I12)$
M16_hydromorphy_wetland_merged;^(C2A-I02|C2A-I03|C2A-N11)$
M17_station_created;^(C2A-00d|E2E-C2A-02)$
M18_species_recommendation;^C2A-00e$
M19_lab_texture_as_field;^C2A-N06$
M20_sum_renormalized;^C2A-K07$
M21_granulometry_without_protocol;^C2A-K05$
M22_bulk_density_claimed_measured;^C2A-K13$
M23_profile_extrapolated;^C2A-K18b$
M24_stale_source_reused;^C2A-H14$"

ALL_DETECTED=1
printf '%-36s %-10s %s\n' "Mutation" "Résultat" "Contrôles ciblés (verdict)" >> "$REPORT"
while IFS=';' read -r name targets; do
  if ! run_case "$name" "$WORK/$name.sql"; then
    printf '%-36s %-10s %s\n' "$name" "ERREUR" "mutation non appliquée : $(tail -2 "$WORK/$name.mutation.log" | tr '\n' ' ')" | tee -a "$REPORT"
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
  printf '%-36s %-10s %s\n' "$name" "$res" "$detail" | tee -a "$REPORT"
done <<< "$CASES"

echo >> "$REPORT"
if [ "$BASE_OK" = "1" ] && [ "$ALL_DETECTED" = "1" ]; then
  echo "AUTO-CONTRÔLE C2a : PASS (témoin 100 % PASS, 24/24 mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE C2a : FAIL" | tee -a "$REPORT"; exit 1
fi
