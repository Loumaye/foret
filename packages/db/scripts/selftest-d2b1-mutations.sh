#!/usr/bin/env bash
# Auto-contrôle par mutations (5D-D2b.1) : prouve que les tests D2B1 détectent la réintroduction de chaque défaut visé par la
# spécification (§ 18, T-MUT) et par l'autorisation d'implémentation. Modèle : selftest-d2a-mutations.sh (non modifié).
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_d2b1_mut_*) créées puis supprimées ici ; la base de test principale
# (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
#   0. contrôle préalable CA-24 / INV-16 : base 0001 → 0033 avec versions ACTIVE (tests existants), empreintes relevées, puis
#      0034 et 0035 appliquées : chaque empreinte recalculée par la nouvelle ref.content_hash doit être identique ;
#   1. gabarit : migrations + harnais + tests existants (rls, identité, step* sauf step5d_d2b1) ;
#   2. témoin : copie non mutée → tous les contrôles D2B1 doivent être PASS (sinon l'auto-contrôle est invalide) ;
#   3. pour chaque mutation : copie du gabarit, mutation, tests D2B1 ; la mutation est DÉTECTÉE si au moins un des contrôles
#      ciblés est FAIL ou n'a pas pu s'exécuter.
# Résultat : docs/phase-a/results/d2b1-mutation-selftest.txt ; code 0 seulement si préalable PASS, témoin 100 % PASS et
# toutes les mutations détectées.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/d2b1-mutation-selftest.txt"
TPL=foret_d2b1_mut_tpl
RUN=foret_d2b1_mut_run
PRE=foret_d2b1_mut_pre
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN" "$PRE"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN"|"$PRE") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_d2b1_measurement_profile.test.sql"
{
  echo "Auto-contrôle par mutations 5D-D2b.1 — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"
  echo "Bases jetables : $PRE (préalable), $TPL (gabarit), $RUN (exécution) ; base principale non utilisée : $MAIN"
  echo
} > "$REPORT"
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null

# 0. Préalable CA-24 : empreintes des versions ACTIVE créées AVANT 0034, recalculées APRÈS 0034 / 0035.
mkdir -p "$WORK/pre/packages/db/scripts" "$WORK/pre/packages/db/migrations"
cp "$DBDIR/scripts/migrate.sh" "$WORK/pre/packages/db/scripts/"
for f in "$DBDIR"/migrations/*.sql; do
  case "$(basename "$f")" in 0034_*|0035_*|0037_*|0038_*|0039_*|0040_*|0041_*|0042_*|0043_*|0044_*|0045_*) ;; *) cp "$f" "$WORK/pre/packages/db/migrations/";; esac
done
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $PRE" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $PRE OWNER foret_owner" >/dev/null
FORET_DB=$PRE bash "$WORK/pre/packages/db/scripts/migrate.sh" > "$WORK/pre-migrate.log" 2>&1 || { echo "Préalable : migrations 0001 → 0033 en échec" | tee -a "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $PRE -f "$DBDIR/test/harness.sql" >/dev/null
for f in "$DBDIR/test/rls_audit.test.sql" "$DBDIR/test/identity_species.test.sql" "$DBDIR"/test/step3_*.test.sql "$DBDIR"/test/step4*.test.sql; do
  psql -X -q -v ON_ERROR_STOP=1 -d $PRE -f "$f" >/dev/null 2>&1 || { echo "Préalable : $f en échec" | tee -a "$REPORT"; exit 1; }
done
HASH_SQL="SELECT string_agg(t || ':' || id || ':' || content_hash || ':' || recomputed, ',' ORDER BY t, id) FROM (
  SELECT 'dbh_class_scheme' AS t, id::text, content_hash::text, ref.content_hash('dbh_class_scheme', id, to_jsonb(x) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by'])::text AS recomputed FROM ref.dbh_class_scheme x WHERE status <> 'DRAFT'
  UNION ALL SELECT 'dbh_class_convention', id::text, content_hash, ref.content_hash('dbh_class_convention', id, to_jsonb(x) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by']) FROM ref.dbh_class_convention x WHERE status <> 'DRAFT'
  UNION ALL SELECT 'inventory_protocol_version', id::text, content_hash, ref.content_hash('inventory_protocol_version', id, to_jsonb(x) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by']) FROM ref.inventory_protocol_version x WHERE status <> 'DRAFT'
  UNION ALL SELECT 'inventory_protocol', id::text, content_hash, ref.content_hash('inventory_protocol', id, to_jsonb(x) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by']) FROM ref.inventory_protocol x WHERE status <> 'DRAFT'
  UNION ALL SELECT 'estimator_definition', id::text, content_hash, ref.content_hash('estimator_definition', id, to_jsonb(x) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by']) FROM ref.estimator_definition x WHERE status <> 'DRAFT') s"
BEFORE=$(psql -X -At -d $PRE -c "$HASH_SQL")
FORET_DB=$PRE bash "$DBDIR/scripts/migrate.sh" > "$WORK/pre-migrate2.log" 2>&1 || { echo "Préalable : application de 0034 / 0035 en échec" | tee -a "$REPORT"; exit 1; }
AFTER=$(psql -X -At -d $PRE -c "$HASH_SQL")
N_ACTIVE=$(echo "$BEFORE" | tr ',' '\n' | grep -c ':')
N_EQUAL_BEFORE=$(echo "$BEFORE" | tr ',' '\n' | awk -F: '$3 == $4' | wc -l)
PRE_OK=0
if [ -n "$BEFORE" ] && [ "$BEFORE" = "$AFTER" ] && [ "$N_ACTIVE" = "$N_EQUAL_BEFORE" ] && [ "$N_ACTIVE" -gt 0 ]; then PRE_OK=1; fi
echo "Préalable CA-24 (empreintes des $N_ACTIVE versions non-DRAFT créées avant 0034, recalculées après 0034 / 0035) : $([ $PRE_OK = 1 ] && echo PASS || echo FAIL)" | tee -a "$REPORT"
[ "$PRE_OK" = 1 ] || { echo "  avant : $BEFORE" >> "$REPORT"; echo "  après : $AFTER" >> "$REPORT"; }
echo >> "$REPORT"

# 1. Gabarit
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $TPL" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $TPL OWNER foret_owner" >/dev/null
FORET_DB=$TPL bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "Gabarit : migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $TPL -f "$DBDIR/test/harness.sql" >/dev/null
for f in "$DBDIR/test/rls_audit.test.sql" "$DBDIR/test/identity_species.test.sql" "$DBDIR"/test/step[0-9]*_*.test.sql; do
  case "$f" in *step5d_d2b1_*) continue;; esac
  psql -X -q -v ON_ERROR_STOP=1 -d $TPL -f "$f" > /dev/null 2> "$WORK/pre.notices" || { echo "Gabarit : $f en échec" | tee -a "$REPORT"; exit 1; }
done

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
verdicts() {
  grep -o '"id" : "[^"]*".*"verdict" : "[A-Z]*"' "$WORK/$1.notices" 2>/dev/null | sed -E 's/^"id" : "([^"]*)".*"verdict" : "([A-Z]*)"$/\1 \2/'
}

# 2. Témoin
run_case temoin ""
TOTAL=$(verdicts temoin | wc -l); FAILS=$(verdicts temoin | grep -c ' FAIL$')
echo "Témoin (aucune mutation) : $TOTAL contrôles, FAIL $FAILS, fin du fichier : code $(cat "$WORK/temoin.rc")" | tee -a "$REPORT"
BASE_OK=1
if [ "$FAILS" != "0" ] || [ "$(cat "$WORK/temoin.rc")" != "0" ] || [ "$TOTAL" = "0" ]; then BASE_OK=0; verdicts temoin | grep ' FAIL$' >> "$REPORT"; fi
echo >> "$REPORT"

# 3. Mutations
mk() { cat > "$WORK/$1.sql"; }
# Remplace un motif dans le corps d'une fonction ; échec si le motif est absent (mutation non appliquée).
fn() {  # $1 nom de mutation, $2 fonction (regprocedure), $3 motif (regexp), $4 remplacement (« § » = une apostrophe)
  local pat="${3//§/\'}" rep="${4//§/\'}"
  cat > "$WORK/$1.sql" <<SQL
DO \$m\$
DECLARE d text := pg_get_functiondef('$2'::regprocedure); n text;
BEGIN
  n := regexp_replace(d, \$r\$$pat\$r\$, \$s\$$rep\$s\$);
  IF n = d THEN RAISE EXCEPTION 'mutation $1 : motif introuvable'; END IF;
  EXECUTE n;
END \$m\$;
SQL
}
mk Z01_default_operator <<'SQL'
-- Opérateur de seuil par défaut (interdit : S5, INV-04).
ALTER TABLE ref.measurement_profile_threshold ALTER COLUMN operator SET DEFAULT 'GTE';
SQL
fn Z02_pi_3_14 'inv.check_measurement_calculated_value()' 'd\.raw_value::float8 / pi\(\)' 'd.raw_value::float8 / 3.14'
mk Z03_lower_bound_inclusive_default <<'SQL'
-- Borne basse incluse par défaut (convention [bas ; haut[ imposée, interdit : S7).
ALTER TABLE ref.size_category_definition ALTER COLUMN lower_bound_inclusivity SET DEFAULT 'INCLUSIVE';
SQL
mk Z04_category_stored_in_detail <<'SQL'
-- Catégorie écrite dans l'observation (interdit : INV-06).
ALTER TABLE inv.tree_measurement_detail ADD COLUMN size_category text;
SQL
mk Z05_height_1_30_default <<'SQL'
-- Hauteur nominale de 1,30 m supposée (interdit : S3).
ALTER TABLE ref.inventory_measurement_profile ALTER COLUMN nominal_height_value SET DEFAULT 1.3, ALTER COLUMN nominal_height_unit SET DEFAULT 'm';
SQL
mk Z06_validated_without_human <<'SQL'
-- Garde de l'inférence retirée : VALIDATED créé directement, décideur déclaré par le client (interdit : INV-09, INV-25).
DROP TRIGGER measurement_threshold_inference_a_guard ON ref.measurement_threshold_inference;
SQL
fn Z07_decider_from_client 'ref.guard_threshold_inference()' 'NEW\.decided_by := app\.current_user_id\(\);' 'NULL;'
mk Z08_security_definer <<'SQL'
-- Garde passée en SECURITY DEFINER (interdit : S1-S02, INV-19).
ALTER FUNCTION inv.check_tree_measurement_detail() SECURITY DEFINER;
SQL
mk Z09_column_added_to_tree_measurement <<'SQL'
-- Colonne ajoutée à inv.tree_measurement (interdit : S23, INV-14, D2A-00f).
ALTER TABLE inv.tree_measurement ADD COLUMN circumference_cm numeric;
SQL
mk Z10_rls_leak <<'SQL'
CREATE POLICY d2b1_mut_leak ON inv.tree_measurement_detail FOR SELECT TO foret_app USING (true);
SQL
fn Z11_historical_hash_branch 'ref.content_hash(text, uuid, jsonb)' 'ORDER BY code\), §\[\]§\) INTO children\s+FROM ref\.typology_type' 'ORDER BY label), §[]§) INTO children FROM ref.typology_type'
fn Z12_cm_duplicate_allowed 'inv.check_tree_measurement_detail()' 'ELSIF NEW\.measured_quantity = §DIAMETER§ AND NEW\.raw_unit = §cm§ THEN\s+RAISE EXCEPTION' 'ELSIF false THEN RAISE EXCEPTION'
fn Z13_circumference_in_dbh_allowed 'inv.check_tree_measurement_detail()' 'IF tm\.dbh_cm IS NOT NULL THEN\s+RAISE EXCEPTION §inv\.tree_measurement_detail : dbh_cm renseigné' 'IF false THEN RAISE EXCEPTION §inv.tree_measurement_detail : dbh_cm renseigné'
fn Z14_numeric_marker_allowed 'inv.check_tree_measurement_detail()' 'jsonb_typeof\(e\.value\) = §number§' 'false'
fn Z15_referential_rights_ignored 'ref.check_size_category_referential()' 'IF NOT coalesce\(\(ref\.inventory_term\(§RIGHTS_STATUS§' 'IF false AND NOT coalesce((ref.inventory_term(§RIGHTS_STATUS§'
fn Z16_profile_rights_ignored 'ref.check_measurement_profile()' 'IF NOT coalesce\(\(ref\.inventory_term\(§RIGHTS_STATUS§' 'IF false AND NOT coalesce((ref.inventory_term(§RIGHTS_STATUS§'
mk Z17_several_profiles_per_version <<'SQL'
DROP INDEX ref.inventory_measurement_profile_one_per_version;
SQL
fn Z18_relascope_without_baf 'ref.check_measurement_profile()' 'IF pv\.sampling_method = §relascope§ AND n = 0 THEN' 'IF false THEN'
mk Z19_no_inference_divergence_finding <<'SQL'
DROP TRIGGER measurement_threshold_inference_z_findings ON ref.measurement_threshold_inference;
SQL
fn Z20_snapshot_not_verified 'inv.check_measurement_calculated_value()' 'IF NEW\.inputs_snapshot IS DISTINCT FROM expected THEN' 'IF false THEN'
fn Z21_client_hash_accepted 'inv.check_measurement_calculated_value()' 'IF NEW\.inputs_hash IS NOT NULL OR NEW\.calculation_context IS NOT NULL' 'IF false AND NEW.calculation_context IS NOT NULL'
mk Z22_detail_mutable <<'SQL'
DROP TRIGGER tree_measurement_detail_immutable ON inv.tree_measurement_detail;
SQL
fn Z23_batch_not_checked 'inv.check_tree_measurement_detail()' 'PERFORM inv\.check_batch_open\(tm\.import_batch_id\);' 'NULL;'
mk Z24_write_scope_guard_removed <<'SQL'
DROP TRIGGER tree_measurement_detail_a_write_scope ON inv.tree_measurement_detail;
DROP TRIGGER measurement_calculated_value_a_write_scope ON inv.measurement_calculated_value;
SQL
mk Z25_no_observation_findings <<'SQL'
DROP TRIGGER tree_measurement_detail_z_findings ON inv.tree_measurement_detail;
SQL
mk Z26_vocabulary_not_sealed <<'SQL'
DROP TRIGGER inventory_vocabulary_term_guard ON ref.inventory_vocabulary_term;
SQL
fn Z27_historical_slope_for_documented 'ref.check_measurement_profile()' 'IF slope ->> §term_status§ = §HISTORICAL§ THEN' 'IF false THEN'
fn Z28_unknown_quantity_documented 'inv.check_tree_measurement_detail()' 'IF NEW\.measured_quantity = §UNKNOWN§ AND prof\.profile_origin <> §HISTORICAL_RECONSTRUCTION§ THEN' 'IF false THEN'
mk Z29_tie_rule_unknown_accepted <<'SQL'
-- UNKNOWN historique confondu avec UNSPECIFIED (PC-23).
ALTER TABLE ref.inventory_measurement_profile DROP CONSTRAINT inventory_measurement_profile_rounding_tie_rule_check;
SQL
fn Z30_below_finding_without_calculation 'inv.guard_tree_measurement_finding()' 'IF \(NEW\.finding_code = §MEASURED_BELOW_DECLARED_THRESHOLD§\)' 'IF false AND (NEW.finding_code = §MEASURED_BELOW_DECLARED_THRESHOLD§)'
fn Z31_documented_unknown_accepted 'ref.check_measurement_profile()' 'IF NEW\.measured_quantity = §UNKNOWN§ OR NEW\.nominal_height_status = §UNKNOWN§' 'IF false AND NEW.nominal_height_status = §UNKNOWN§'
fn Z32_population_not_determinable 'ref.check_measurement_profile_child()' 'IF \(NEW\.population_scope = §SPECIES_LIST§\) <> \(coalesce\(cardinality\(NEW\.population_species_codes\), 0\) > 0\) THEN' 'IF false THEN'

# nom ; contrôles ciblés (expression rationnelle sur l'identifiant)
CASES="Z01_default_operator;^D2B1-03i$
Z02_pi_3_14;^(D2B1-11a|D2B1-11b|D2B1-11u)$
Z03_lower_bound_inclusive_default;^D2B1-02a$
Z04_category_stored_in_detail;^(D2B1-00f|D2B1-08z)$
Z05_height_1_30_default;^D2B1-03g$
Z06_validated_without_human;^(D2B1-07a|D2B1-07c|D2B1-07f)$
Z07_decider_from_client;^(D2B1-07f|D2B1-07h|D2B1-99b)$
Z08_security_definer;^D2B1-00c$
Z09_column_added_to_tree_measurement;^D2B1-00d$
Z10_rls_leak;^D2B1-12a$
Z11_historical_hash_branch;^(D2B1-00e|D2B1-04b)$
Z12_cm_duplicate_allowed;^D2B1-08r$
Z13_circumference_in_dbh_allowed;^D2B1-08s$
Z14_numeric_marker_allowed;^D2B1-08k$
Z15_referential_rights_ignored;^D2B1-02i$
Z16_profile_rights_ignored;^(D2B1-05l|D2B1-05m)$
Z17_several_profiles_per_version;^(D2B1-05z|D2B1-05ab)$
Z18_relascope_without_baf;^D2B1-05v$
Z19_no_inference_divergence_finding;^D2B1-07d$
Z20_snapshot_not_verified;^D2B1-11f$
Z21_client_hash_accepted;^D2B1-11e$
Z22_detail_mutable;^D2B1-10e$
Z23_batch_not_checked;^D2B1-08u$
Z24_write_scope_guard_removed;^(D2B1-12c|D2B1-12i)$
Z25_no_observation_findings;^D2B1-08e$
Z26_vocabulary_not_sealed;^(D2B1-01d|D2B1-01e)$
Z27_historical_slope_for_documented;^D2B1-05j$
Z28_unknown_quantity_documented;^D2B1-08g$
Z29_tie_rule_unknown_accepted;^D2B1-03e$
Z30_below_finding_without_calculation;^D2B1-11p$
Z31_documented_unknown_accepted;^(D2B1-05f|D2B1-05g)$
Z32_population_not_determinable;^D2B1-03l$"

ALL_DETECTED=1; N=0
printf '%-40s %-13s %s\n' "Mutation" "Résultat" "Contrôles ciblés (verdict)" >> "$REPORT"
while IFS=';' read -r name targets; do
  N=$((N + 1))
  if ! run_case "$name" "$WORK/$name.sql"; then
    printf '%-40s %-13s %s\n' "$name" "ERREUR" "mutation non appliquée : $(tail -2 "$WORK/$name.mutation.log" | tr '\n' ' ')" | tee -a "$REPORT"
    ALL_DETECTED=0; continue
  fi
  seen=$(verdicts "$name" | awk -v re="$targets" '$1 ~ re')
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
  printf '%-40s %-13s %s\n' "$name" "$res" "$detail" | tee -a "$REPORT"
done <<< "$CASES"

echo >> "$REPORT"
if [ "$PRE_OK" = "1" ] && [ "$BASE_OK" = "1" ] && [ "$ALL_DETECTED" = "1" ]; then
  echo "AUTO-CONTRÔLE D2b.1 : PASS (préalable CA-24 PASS, témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE D2b.1 : FAIL" | tee -a "$REPORT"; exit 1
fi
