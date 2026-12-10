#!/usr/bin/env bash
# Auto-contrôle par mutations (5D-D2c lot M2, migration 0043) : prouve que les tests LM2S détectent la réintroduction de chaque
# défaut de l'échelle de qualité et des notes (échelle vide, code rogné ou en double ou réservé, libellé vide, forme libre, deux
# échelles en vigueur, note hors échelle ou d'une autre casse, arbre d'une autre campagne, note selon une échelle remplacée, deux
# notes en vigueur, remplacement d'un autre arbre, tables modifiables, garde de portée retirée, qualité telle qu'écrite modifiée).
# Modèle : selftest-lotm2-mutations.sh (non modifié, hormis l'exclusion de 0043 de son préalable).
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_lotm2_mut_*) créées puis supprimées ici ; la base de test principale
# (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
#   0. préalable : base 0001 → 0042 avec les données des tests existants, empreintes relevées, puis 0043 appliquée : rien ne change ;
#   1. gabarit : migrations + harnais + tests existants (rls, identité, step* sauf le fichier du lot M2) ;
#   2. témoin : copie non mutée → tous les contrôles LM2S doivent être PASS ;
#   3. pour chaque mutation : copie du gabarit, mutation, tests LM2S ; DÉTECTÉE si un contrôle ciblé est FAIL ou non exécuté.
# Résultat : docs/phase-a/results/lotm2-db-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/lotm2-db-mutation-selftest.txt"
TPL=foret_lotm2_mut_tpl
RUN=foret_lotm2_mut_run
PRE=foret_lotm2_mut_pre
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN" "$PRE"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN"|"$PRE") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_d2c_lotm2_quality_grade.test.sql"
{
  echo "Auto-contrôle par mutations 5D-D2c lot M2 (0043) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"
  echo "Bases jetables : $PRE (préalable), $TPL (gabarit), $RUN (exécution) ; base principale non utilisée : $MAIN"
  echo
} > "$REPORT"
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null

# 0. Préalable : empreintes des versions non-DRAFT existantes et lignes d'inventaire inchangées par 0043.
mkdir -p "$WORK/pre/packages/db/scripts" "$WORK/pre/packages/db/migrations"
cp "$DBDIR/scripts/migrate.sh" "$WORK/pre/packages/db/scripts/"
for f in "$DBDIR"/migrations/*.sql; do
  case "$(basename "$f")" in 0043_*|0044_*|0045_*) ;; *) cp "$f" "$WORK/pre/packages/db/migrations/";; esac
done
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $PRE" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $PRE OWNER foret_owner" >/dev/null
FORET_DB=$PRE bash "$WORK/pre/packages/db/scripts/migrate.sh" > "$WORK/pre-migrate.log" 2>&1 || { echo "Préalable : migrations 0001 → 0042 en échec" | tee -a "$REPORT"; exit 1; }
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
FORET_DB=$PRE bash "$DBDIR/scripts/migrate.sh" > "$WORK/pre-migrate2.log" 2>&1 || { echo "Préalable : application de 0043 en échec" | tee -a "$REPORT"; exit 1; }
AFTER=$(psql -X -At -d $PRE -c "$HASH_SQL")
N_ACTIVE=$(echo "$BEFORE" | tr ',' '\n' | grep -c ':')
PRE_OK=0
if [ -n "$BEFORE" ] && [ "$BEFORE" = "$AFTER" ] && [ "$N_ACTIVE" -gt 0 ]; then PRE_OK=1; fi
echo "Préalable (empreintes des $N_ACTIVE versions non-DRAFT existantes, et lignes d'inventaire, recalculées après 0043) : $([ $PRE_OK = 1 ] && echo PASS || echo FAIL)" | tee -a "$REPORT"
echo >> "$REPORT"

# 1. Gabarit
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $TPL" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $TPL OWNER foret_owner" >/dev/null
FORET_DB=$TPL bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "Gabarit : migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $TPL -f "$DBDIR/test/harness.sql" >/dev/null
for f in "$DBDIR/test/rls_audit.test.sql" "$DBDIR/test/identity_species.test.sql" "$DBDIR"/test/step[0-9]*_*.test.sql; do
  case "$f" in *step5d_d2c_lotm2_*) continue;; esac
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
S='inv.check_campaign_quality_scale()'
G='inv.check_tree_quality_grade()'
fn M01_empty_scale "$S" "IF n = 0 THEN" 'IF false THEN'
fn M02_code_trimmed_or_reserved "$S" "WHERE g ->> §code§ = §§ OR g ->> §code§ <> btrim\(g ->> §code§\) OR lower\(g ->> §code§\) = §non notée§ OR" 'WHERE'
fn M03_duplicate_code "$S" "IF codes <> n THEN" 'IF false THEN'
fn M04_free_form_grade "$S" "OR \(SELECT count\(\*\) FROM jsonb_object_keys\(g\)\) <> 2 END" ' END'
fn M05_two_current_scales "$S" "IF EXISTS \(SELECT 1 FROM inv\.campaign_quality_scale_current c" 'IF false AND EXISTS (SELECT 1 FROM inv.campaign_quality_scale_current c'
fn M06_grade_not_in_scale "$G" "WHERE s\.id = NEW\.scale_id AND g ->> §code§ = NEW\.grade_code\)" 'WHERE s.id = NEW.scale_id AND lower(g ->> §code§) = lower(NEW.grade_code)) AND false'
fn M07_case_insensitive_grade "$G" "WHERE s\.id = NEW\.scale_id AND g ->> §code§ = NEW\.grade_code\)" 'WHERE s.id = NEW.scale_id AND lower(g ->> §code§) = lower(NEW.grade_code))'
fn M08_tree_of_other_campaign "$G" "AND r\.campaign_id = NEW\.campaign_id\)" ')'
fn M09_superseded_scale_accepted "$G" "FROM inv\.campaign_quality_scale_current s WHERE s\.id = NEW\.scale_id" 'FROM inv.campaign_quality_scale s WHERE s.id = NEW.scale_id'
fn M10_two_current_grades "$G" "IF EXISTS \(SELECT 1 FROM inv\.tree_quality_grade_current c" 'IF false AND EXISTS (SELECT 1 FROM inv.tree_quality_grade_current c'
fn M11_supersede_other_tree "$G" "IF NOT FOUND OR prev\.tree_measurement_id IS DISTINCT FROM NEW\.tree_measurement_id THEN" 'IF NOT FOUND THEN'
mk M12_tables_mutable <<'SQL'
DROP TRIGGER campaign_quality_scale_immutable ON inv.campaign_quality_scale;
DROP TRIGGER tree_quality_grade_immutable ON inv.tree_quality_grade;
GRANT UPDATE, DELETE ON inv.campaign_quality_scale, inv.tree_quality_grade TO foret_app;
SQL
mk M13_write_scope_guard_removed <<'SQL'
DROP TRIGGER campaign_quality_scale_a_write_scope ON inv.campaign_quality_scale;
SQL
mk M14_quality_as_written_overwritten <<'SQL'
CREATE FUNCTION inv.m14_copy() RETURNS trigger LANGUAGE plpgsql AS $f$ BEGIN UPDATE inv.tree_measurement SET quality_as_written = NEW.grade_code WHERE id = NEW.tree_measurement_id; RETURN NULL; END $f$;
CREATE TRIGGER tree_quality_grade_zz_copy AFTER INSERT ON inv.tree_quality_grade FOR EACH ROW EXECUTE FUNCTION inv.m14_copy();
SQL

CASES="M01_empty_scale;^LM2S-02a$
M02_code_trimmed_or_reserved;^(LM2S-02b|LM2S-02d)$
M03_duplicate_code;^LM2S-02c$
M04_free_form_grade;^LM2S-02f$
M05_two_current_scales;^LM2S-02i$
M06_grade_not_in_scale;^(LM2S-03b|LM2S-03c)$
M07_case_insensitive_grade;^LM2S-03b$
M08_tree_of_other_campaign;^LM2S-03d$
M09_superseded_scale_accepted;^(LM2S-03e|LM2S-05b)$
M10_two_current_grades;^LM2S-03f$
M11_supersede_other_tree;^LM2S-04b$
M12_tables_mutable;^(LM2S-06a|LM2S-06b)$
M13_write_scope_guard_removed;^LM2S-07b$
M14_quality_as_written_overwritten;^(LM2S-03a|LM2S-08a)$"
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
  echo "AUTO-CONTRÔLE lot M2 (base) : PASS (préalable PASS, témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot M2 (base) : FAIL" | tee -a "$REPORT"; exit 1
fi
