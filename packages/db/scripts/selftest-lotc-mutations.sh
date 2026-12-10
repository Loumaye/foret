#!/usr/bin/env bash
# Auto-contrôle par mutations (5D-D2c lot C, migration 0037) : prouve que les tests LCS détectent la réintroduction de chaque
# défaut critique du lot C (qualification VALIDÉE sans preuves, sans vérificateur, sur méthode synthétique ou DRAFT ; arrondi
# non documenté accepté ; profil d'écorce choisi plusieurs fois, changé après mesure ou fourni par l'appelant ; archive
# requalifiée ; relevé de terrain sans protocole, sous un autre protocole ou sans écorce ; changement de seuil non justifié ;
# règle d'arbre limite d'un autre protocole ; désignation de référence d'une simulation expérimentale…).
# Modèle : selftest-d2c-mutations.sh (non modifié sauf l'exclusion de 0037 de son préalable).
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_lotc_mut_*) créées puis supprimées ici ; la base de test principale
# (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
#   0. préalable : base 0001 → 0036 avec les données des tests existants, empreintes relevées (versions non-DRAFT de tous les
#      référentiels versionnés, méthodes de cubage comprises, et lignes d'inventaire), puis 0037 appliquée : rien ne change ;
#   1. gabarit : migrations + harnais + tests existants (rls, identité, step* sauf le fichier du lot C) ;
#   2. témoin : copie non mutée → tous les contrôles LCS doivent être PASS ;
#   3. pour chaque mutation : copie du gabarit, mutation, tests LCS ; DÉTECTÉE si un contrôle ciblé est FAIL ou non exécuté.
# Résultat : docs/phase-a/results/lotc-db-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lotc-db-mutation-selftest.txt"
TPL=foret_lotc_mut_tpl
RUN=foret_lotc_mut_run
PRE=foret_lotc_mut_pre
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN" "$PRE"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN"|"$PRE") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_d2c_lotc_catalogue_protocols.test.sql"
{
  echo "Auto-contrôle par mutations 5D-D2c lot C (0037) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"
  echo "Bases jetables : $PRE (préalable), $TPL (gabarit), $RUN (exécution) ; base principale non utilisée : $MAIN"
  echo
} > "$REPORT"
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null

# 0. Préalable : empreintes des versions non-DRAFT existantes inchangées par 0036.
mkdir -p "$WORK/pre/packages/db/scripts" "$WORK/pre/packages/db/migrations"
cp "$DBDIR/scripts/migrate.sh" "$WORK/pre/packages/db/scripts/"
for f in "$DBDIR"/migrations/*.sql; do
  case "$(basename "$f")" in 0037_*|0038_*|0039_*|0040_*|0041_*|0042_*|0043_*|0044_*|0045_*) ;; *) cp "$f" "$WORK/pre/packages/db/migrations/";; esac
done
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $PRE" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $PRE OWNER foret_owner" >/dev/null
FORET_DB=$PRE bash "$WORK/pre/packages/db/scripts/migrate.sh" > "$WORK/pre-migrate.log" 2>&1 || { echo "Préalable : migrations 0001 → 0036 en échec" | tee -a "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $PRE -f "$DBDIR/test/harness.sql" >/dev/null
for f in "$DBDIR/test/rls_audit.test.sql" "$DBDIR/test/identity_species.test.sql" "$DBDIR"/test/step3_*.test.sql "$DBDIR"/test/step4*.test.sql "$DBDIR"/test/step5d_d2c_volume_catalogue.test.sql; do
  psql -X -q -v ON_ERROR_STOP=1 -d $PRE -f "$f" >/dev/null 2>&1 || { echo "Préalable : $f en échec" | tee -a "$REPORT"; exit 1; }
done
HASH_SQL="SELECT string_agg(t || ':' || id || ':' || content_hash || ':' || recomputed, ',' ORDER BY t, id) FROM (
  SELECT 'dbh_class_scheme' AS t, id::text, content_hash::text, ref.content_hash('dbh_class_scheme', id, to_jsonb(x) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by'])::text AS recomputed FROM ref.dbh_class_scheme x WHERE status <> 'DRAFT'
  UNION ALL SELECT 'dbh_class_convention', id::text, content_hash, ref.content_hash('dbh_class_convention', id, to_jsonb(x) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by']) FROM ref.dbh_class_convention x WHERE status <> 'DRAFT'
  UNION ALL SELECT 'inventory_protocol_version', id::text, content_hash, ref.content_hash('inventory_protocol_version', id, to_jsonb(x) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by']) FROM ref.inventory_protocol_version x WHERE status <> 'DRAFT'
  UNION ALL SELECT 'estimator_definition', id::text, content_hash, ref.content_hash('estimator_definition', id, to_jsonb(x) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by']) FROM ref.estimator_definition x WHERE status <> 'DRAFT'
  UNION ALL SELECT 'inventory_measurement_profile', id::text, content_hash, ref.content_hash('inventory_measurement_profile', id, to_jsonb(x) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by']) FROM ref.inventory_measurement_profile x WHERE status <> 'DRAFT'
  UNION ALL SELECT 'volume_method_version', id::text, content_hash, ref.content_hash('volume_method_version', id, to_jsonb(x) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by']) FROM ref.volume_method_version x WHERE status <> 'DRAFT'
  UNION ALL SELECT 'rows:' || t, '-', h, h FROM (SELECT 'tree_measurement' AS t, md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) AS h FROM inv.tree_measurement x
    UNION ALL SELECT 'plot_revision', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.plot_revision x
    UNION ALL SELECT 'volume_calculation_run', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.volume_calculation_run x
    UNION ALL SELECT 'computation_result', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.computation_result x) r) s"
BEFORE=$(psql -X -At -d $PRE -c "$HASH_SQL")
FORET_DB=$PRE bash "$DBDIR/scripts/migrate.sh" > "$WORK/pre-migrate2.log" 2>&1 || { echo "Préalable : application de 0037 en échec" | tee -a "$REPORT"; exit 1; }
AFTER=$(psql -X -At -d $PRE -c "$HASH_SQL")
N_ACTIVE=$(echo "$BEFORE" | tr ',' '\n' | grep -c ':')
PRE_OK=0
if [ -n "$BEFORE" ] && [ "$BEFORE" = "$AFTER" ] && [ "$N_ACTIVE" -gt 0 ]; then PRE_OK=1; fi
echo "Préalable (empreintes des $N_ACTIVE versions non-DRAFT existantes, et lignes d'inventaire, recalculées après 0037) : $([ $PRE_OK = 1 ] && echo PASS || echo FAIL)" | tee -a "$REPORT"
echo >> "$REPORT"

# 1. Gabarit
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $TPL" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $TPL OWNER foret_owner" >/dev/null
FORET_DB=$TPL bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "Gabarit : migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $TPL -f "$DBDIR/test/harness.sql" >/dev/null
for f in "$DBDIR/test/rls_audit.test.sql" "$DBDIR/test/identity_species.test.sql" "$DBDIR"/test/step[0-9]*_*.test.sql; do
  case "$f" in *step5d_d2c_lotc_*) continue;; esac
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
Q='ref.check_volume_method_qualification()'
fn M01_requirements_ignored "$Q" "IF NOT \(NEW\.source_verified AND NEW\.volume_definition_complete AND NEW\.validity_domain_documented AND NEW\.numerical_checks_ok AND NEW\.provenance_rights_documented\) THEN" 'IF false THEN'
fn M02_verifier_not_required "$Q" "IF NEW\.verified_by IS NULL THEN" 'IF false THEN'
fn M03_synthetic_validated "$Q" "IN \(§NOT_ASSESSED§, §TRANSCRIBED_UNVERIFIED§, §SYNTHETIC_TEST_ONLY§\)" "IN (§NOT_ASSESSED§, §TRANSCRIBED_UNVERIFIED§)"
fn M04_undocumented_rounding_validated "$Q" "NOT IN \(§NONE_PRESCRIBED§, §PRESCRIBED§\)" "NOT IN (§NONE_PRESCRIBED§, §PRESCRIBED§, §PRESCRIBED_UNDOCUMENTED§)"
fn M05_draft_method_qualified "$Q" "IF v\.status <> §ACTIVE§ THEN" 'IF false THEN'
mk M06_qualification_mutable <<'SQL'
DROP TRIGGER volume_method_qualification_immutable ON ref.volume_method_qualification;
GRANT UPDATE, DELETE ON ref.volume_method_qualification TO foret_app;
CREATE POLICY mut_update ON ref.volume_method_qualification FOR UPDATE TO foret_app USING (true) WITH CHECK (true);
SQL
fn M07_two_current_qualifications "$Q" "ELSIF EXISTS \(SELECT 1 FROM ref\.volume_method_qualification_current c WHERE c\.method_version_id = NEW\.method_version_id\) THEN" 'ELSIF false THEN'
fn M08_qualification_fields_from_caller "$Q" "IF NEW\.method_status IS NOT NULL OR NEW\.method_content_hash IS NOT NULL OR NEW\.rounding_status IS NOT NULL" 'IF false'
fn M09_rounding_unit_mismatch 'ref.check_volume_method_rounding()' "IF \(inp ->> §unit§\) IS DISTINCT FROM \(r ->> §unit§\) THEN" 'IF false THEN'
B='inv.check_campaign_bark_choice()'
fn M10_bark_chosen_twice "$B" "IF EXISTS \(SELECT 1 FROM inv\.campaign_bark_choice_current c WHERE c\.campaign_id = NEW\.campaign_id AND c\.property_id = NEW\.property_id\) THEN" 'IF false THEN'
fn M11_bark_changed_after_measures "$B" "IF measured THEN" 'IF false THEN'
fn M12_bark_snapshot_from_caller "$B" " OR NEW\.conifer_bark IS NOT NULL" ''
fn M13_draft_bark_profile_chosen "$B" "IF p\.status <> §ACTIVE§ THEN" 'IF false THEN'
fn M14_usual_profile_customised 'ref.check_bark_profile()' "IF NEW\.profile_kind IN \(§USUAL§, §IGN§\) AND NEW\.scope <> §platform§ THEN" 'IF false THEN'
fn M15_archive_requalified 'inv.check_campaign_acquisition()' "IF NEW\.acquisition_kind = §FIELD_ACQUISITION§" "IF NEW.acquisition_kind = §NEVER§"
P='inv.check_campaign_protocol_version()'
fn M16_incomplete_protocol_accepted "$P" "IF cardinality\(gaps\) > 0 THEN" 'IF false THEN'
fn M17_threshold_change_unjustified "$P" "IF NEW\.sequence_no > 1 AND length" 'IF false AND length'
fn M18_protocol_sequence_broken "$P" "IF NEW\.sequence_no <> last \+ 1 THEN" 'IF false THEN'
fn M19_exception_rules_other_profile "$P" "OR rs\.profile_id IS DISTINCT FROM NEW\.measurement_profile_id THEN" 'THEN'
R='inv.check_field_acquisition_plot_revision()'
mk M20_field_guard_removed <<'SQL'
DROP TRIGGER plot_revision_y_field_acquisition ON inv.plot_revision;
SQL
fn M21_field_other_protocol "$R" "IF NEW\.protocol_version_id IS DISTINCT FROM cur\.protocol_version_id THEN" 'IF false THEN'
fn M22_field_without_bark "$R" "IF NOT EXISTS \(SELECT 1 FROM inv\.campaign_bark_choice_current c WHERE c\.campaign_id = NEW\.campaign_id AND c\.property_id = NEW\.property_id\) THEN" 'IF false THEN'
fn M23_correction_changes_protocol "$R" "IF NOT FOUND OR prev\.protocol_version_id IS DISTINCT FROM NEW\.protocol_version_id THEN" 'IF false THEN'
fn M24_archive_constrained "$R" "IF kind IS DISTINCT FROM §FIELD_ACQUISITION§ THEN" 'IF kind IS NULL THEN'
fn M25_borderline_rule_other_protocol 'inv.check_tree_borderline_decision()' "AND p\.protocol_version_id = t\.protocol_version_id" ''
D='inv.check_volume_reference_designation()'
fn M26_experimental_designated "$D" "AND q\.scientific_level = §VALIDE§ AND" 'AND'
fn M27_pre_lot_c_run_designated "$D" "IF canon ->> §spec§ IS DISTINCT FROM §cubage-input/d2c-lot-c\.1§ THEN" 'IF false THEN'
fn M28_bark_mismatch_designated "$D" "IF NOT FOUND OR \(canon -> §barkProfile§ ->> §choiceRef§\) IS DISTINCT FROM choice\.id::text THEN" 'IF false THEN'
mk M29_reference_view_all_runs <<'SQL'
CREATE OR REPLACE VIEW inv.volume_reference_value WITH (security_invoker = true) AS
  SELECT d.id AS designation_id, v.* FROM inv.volume_reference_designation d JOIN inv.volume_calculated_value v ON v.campaign_id = d.campaign_id;
SQL
mk M30_write_scope_guard_removed <<'SQL'
DROP TRIGGER campaign_protocol_version_a_write_scope ON inv.campaign_protocol_version;
SQL
mk M31_protocol_version_mutable <<'SQL'
DROP TRIGGER campaign_protocol_version_immutable ON inv.campaign_protocol_version;
GRANT UPDATE ON inv.campaign_protocol_version TO foret_app;
SQL
mk M32_security_definer <<'SQL'
ALTER FUNCTION inv.check_field_acquisition_plot_revision() SECURITY DEFINER;
SQL

CASES="M01_requirements_ignored;^LCS-07l$
M02_verifier_not_required;^LCS-07k$
M03_synthetic_validated;^LCS-07o$
M04_undocumented_rounding_validated;^LCS-07n$
M05_draft_method_qualified;^LCS-07f$
M06_qualification_mutable;^LCS-07s$
M07_two_current_qualifications;^LCS-07j$
M08_qualification_fields_from_caller;^LCS-07p$
M09_rounding_unit_mismatch;^LCS-07a$
M10_bark_chosen_twice;^LCS-04d$
M11_bark_changed_after_measures;^LCS-05g$
M12_bark_snapshot_from_caller;^LCS-04a$
M13_draft_bark_profile_chosen;^LCS-04b$
M14_usual_profile_customised;^LCS-01b$
M15_archive_requalified;^LCS-02b$
M16_incomplete_protocol_accepted;^LCS-03b$
M17_threshold_change_unjustified;^LCS-05c$
M18_protocol_sequence_broken;^LCS-03c$
M19_exception_rules_other_profile;^LCS-06c$
M20_field_guard_removed;^(LCS-03a|LCS-03f|LCS-05b)$
M21_field_other_protocol;^(LCS-05b|LCS-05d)$
M22_field_without_bark;^LCS-03f$
M23_correction_changes_protocol;^LCS-05f$
M24_archive_constrained;^LCS-02a$
M25_borderline_rule_other_protocol;^LCS-06e$
M26_experimental_designated;^(LCS-08b|LCS-08h)$
M27_pre_lot_c_run_designated;^LCS-08c$
M28_bark_mismatch_designated;^LCS-08d$
M29_reference_view_all_runs;^LCS-08f$
M30_write_scope_guard_removed;^LCS-09b$
M31_protocol_version_mutable;^LCS-05h$
M32_security_definer;^LCS-00c$"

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
  echo "AUTO-CONTRÔLE lot C (base) : PASS (préalable PASS, témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot C (base) : FAIL" | tee -a "$REPORT"; exit 1
fi
