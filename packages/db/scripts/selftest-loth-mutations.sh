#!/usr/bin/env bash
# Auto-contrôle par mutations (5D-D2c lot H, migration 0042) : prouve que les tests LHS détectent la réintroduction de chaque
# défaut de la déclaration d'origine d'un barème du gestionnaire (ouvrage protégé diffusable, mesures propres sans droits « données
# propres », double déclaration, source vide, déclaration modifiable, droits de la version
# modifiables après déclaration, déclaration par un lecteur seul).
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_loth_mut_*) créées puis supprimées ici ; la base de test principale
# (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
#   0. préalable : base 0001 → 0041 avec les données des tests existants, empreintes relevées, puis 0042 appliquée : rien ne change ;
#   1. gabarit : migrations + harnais + tests existants (rls, identité, step* sauf le fichier du lot H) ;
#   2. témoin : copie non mutée → tous les contrôles LHS doivent être PASS ;
#   3. pour chaque mutation : copie du gabarit, mutation, tests LHS ; DÉTECTÉE si un contrôle ciblé est FAIL ou non exécuté.
# Résultat : docs/phase-a/results/loth-db-mutation-selftest.txt ; code 0 seulement si tout est conforme.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/loth-db-mutation-selftest.txt"
TPL=foret_loth_mut_tpl
RUN=foret_loth_mut_run
PRE=foret_loth_mut_pre
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN" "$PRE"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN"|"$PRE") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_d2c_loth_manager_tariff_origin.test.sql"
{
  echo "Auto-contrôle par mutations 5D-D2c lot H (0042) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"
  echo "Bases jetables : $PRE (préalable), $TPL (gabarit), $RUN (exécution) ; base principale non utilisée : $MAIN"
  echo
} > "$REPORT"
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null

# 0. Préalable : empreintes des versions non-DRAFT existantes et lignes d'inventaire inchangées par 0042.
mkdir -p "$WORK/pre/packages/db/scripts" "$WORK/pre/packages/db/migrations"
cp "$DBDIR/scripts/migrate.sh" "$WORK/pre/packages/db/scripts/"
for f in "$DBDIR"/migrations/*.sql; do
  case "$(basename "$f")" in 0042_*|0043_*|0044_*|0045_*) ;; *) cp "$f" "$WORK/pre/packages/db/migrations/";; esac
done
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $PRE" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $PRE OWNER foret_owner" >/dev/null
FORET_DB=$PRE bash "$WORK/pre/packages/db/scripts/migrate.sh" > "$WORK/pre-migrate.log" 2>&1 || { echo "Préalable : migrations 0001 → 0041 en échec" | tee -a "$REPORT"; exit 1; }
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
FORET_DB=$PRE bash "$DBDIR/scripts/migrate.sh" > "$WORK/pre-migrate2.log" 2>&1 || { echo "Préalable : application de 0042 en échec" | tee -a "$REPORT"; exit 1; }
AFTER=$(psql -X -At -d $PRE -c "$HASH_SQL")
N_ACTIVE=$(echo "$BEFORE" | tr ',' '\n' | grep -c ':')
PRE_OK=0
if [ -n "$BEFORE" ] && [ "$BEFORE" = "$AFTER" ] && [ "$N_ACTIVE" -gt 0 ]; then PRE_OK=1; fi
echo "Préalable (empreintes des $N_ACTIVE versions non-DRAFT existantes, et lignes d'inventaire, recalculées après 0042) : $([ $PRE_OK = 1 ] && echo PASS || echo FAIL)" | tee -a "$REPORT"
echo >> "$REPORT"

# 1. Gabarit
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $TPL" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $TPL OWNER foret_owner" >/dev/null
FORET_DB=$TPL bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "Gabarit : migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $TPL -f "$DBDIR/test/harness.sql" >/dev/null
for f in "$DBDIR/test/rls_audit.test.sql" "$DBDIR/test/identity_species.test.sql" "$DBDIR"/test/step[0-9]*_*.test.sql; do
  case "$f" in *step5d_d2c_loth_*) continue;; esac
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
R='ref.volume_method_origin_rights_ok(text,text,text)'
fn M01_protected_diffusible "$R" "WHEN §THIRD_PARTY_PROTECTED§ THEN p_rights = §INTERNAL_USE_GRANTED§ AND p_diffusion = §NOT_DIFFUSIBLE§" 'WHEN §THIRD_PARTY_PROTECTED§ THEN true'
fn M02_own_measurements_any_rights "$R" "WHEN §OWN_MEASUREMENTS§ THEN p_rights = §OWN_DATA§" 'WHEN §OWN_MEASUREMENTS§ THEN true'
mk M03_two_declarations <<'SQL'
ALTER TABLE ref.volume_method_origin DROP CONSTRAINT volume_method_origin_method_version_id_key;
SQL
mk M04_source_optional <<'SQL'
ALTER TABLE ref.volume_method_origin DROP CONSTRAINT volume_method_origin_source;
SQL
mk M06_declaration_mutable <<'SQL'
DROP TRIGGER volume_method_origin_immutable ON ref.volume_method_origin;
GRANT UPDATE, DELETE ON ref.volume_method_origin TO foret_app;
CREATE POLICY mut_upd ON ref.volume_method_origin FOR UPDATE TO foret_app USING (true);
CREATE POLICY mut_del ON ref.volume_method_origin FOR DELETE TO foret_app USING (true);
SQL
mk M07_version_rights_unguarded <<'SQL'
DROP TRIGGER volume_method_version_b_origin ON ref.volume_method_version;
SQL
mk M08_reader_can_declare <<'SQL'
DROP POLICY write_org ON ref.volume_method_origin;
CREATE POLICY write_org ON ref.volume_method_origin FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id());
SQL

CASES="M01_protected_diffusible;^(LHS-02a|LHS-03c)$
M02_own_measurements_any_rights;^(LHS-02b|LHS-03d)$
M03_two_declarations;^LHS-02c$
M04_source_optional;^LHS-02d$
M06_declaration_mutable;^(LHS-03a|LHS-03b)$
M07_version_rights_unguarded;^(LHS-03c|LHS-03d)$
M08_reader_can_declare;^LHS-04a$"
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
  echo "AUTO-CONTRÔLE lot H (base) : PASS (préalable PASS, témoin 100 % PASS, $N/$N mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE lot H (base) : FAIL" | tee -a "$REPORT"; exit 1
fi
