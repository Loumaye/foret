#!/usr/bin/env bash
# Auto-contrôle par mutations (5D-D1b, UV63) : prouve que les tests UV détectent la suppression de chaque garde.
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_d1_mut_*) créées puis supprimées ici ; la base de test
# principale (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
#   1. gabarit : migrations + harnais + tests existants (rls, identité, step* sauf step5d_d1) ;
#   2. témoin : copie non mutée → tous les contrôles UV doivent être PASS (sinon l'auto-contrôle est invalide) ;
#   3. pour chaque mutation : copie du gabarit, mutation, tests UV ; la mutation est DÉTECTÉE si au moins un des
#      contrôles ciblés est FAIL ou n'a pas pu s'exécuter (arrêt du fichier).
# Résultat : docs/phase-a/results/d1-mutation-selftest.txt ; code de sortie 0 seulement si témoin 100 % PASS
# et toutes les mutations détectées.
# Prérequis : comme test-db.sh (psql superutilisateur, rôles créés par bootstrap.sql).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/d1-mutation-selftest.txt"
TPL=foret_d1_mut_tpl
RUN=foret_d1_mut_run
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_d1_mu_versions.test.sql"
CONC="$DBDIR/test/step5d_d1_concurrency.sh"
{
  echo "Auto-contrôle par mutations 5D-D1b (UV63) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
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
  case "$f" in *step5d_d1_*) continue;; esac
  psql -X -q -v ON_ERROR_STOP=1 -d $TPL -f "$f" > /dev/null 2> "$WORK/pre.notices" || { echo "Gabarit : $f en échec" | tee -a "$REPORT"; exit 1; }
done

# Exécute les tests UV (et, si demandé, UV38) sur une copie fraîche du gabarit après la mutation $2.
run_case() {  # $1 = nom, $2 = fichier SQL de mutation (vide = témoin), $3 = 1 pour UV38
  psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $RUN" >/dev/null 2>&1
  psql -X -q -d postgres -c "CREATE DATABASE $RUN TEMPLATE $TPL OWNER foret_owner" >/dev/null || return 9
  if [ -n "$2" ]; then
    psql -X -q -v ON_ERROR_STOP=1 -d $RUN -f "$2" > "$WORK/$1.mutation.log" 2>&1 || { echo "mutation non appliquée"; return 8; }
  fi
  psql -X -v ON_ERROR_STOP=1 -d $RUN -f "$TEST_SQL" > /dev/null 2> "$WORK/$1.notices"
  echo $? > "$WORK/$1.rc"
  if [ "${3:-0}" = "1" ]; then FORET_DB=$RUN bash "$CONC" 2>> "$WORK/$1.notices" >/dev/null; fi
  return 0
}
verdicts() {  # $1 = nom → lignes « ID VERDICT »
  grep -o '"id" : "[^"]*".*"verdict" : "[A-Z]*"' "$WORK/$1.notices" 2>/dev/null | sed -E 's/^"id" : "([^"]*)".*"verdict" : "([A-Z]*)"$/\1 \2/'
}

# 2. Témoin
run_case temoin "" 1
TOTAL=$(verdicts temoin | wc -l); FAILS=$(verdicts temoin | grep -c ' FAIL$')
echo "Témoin (aucune mutation) : $TOTAL contrôles, FAIL $FAILS, fin du fichier : code $(cat "$WORK/temoin.rc")" | tee -a "$REPORT"
BASE_OK=1
if [ "$FAILS" != "0" ] || [ "$(cat "$WORK/temoin.rc")" != "0" ] || [ "$TOTAL" = "0" ]; then BASE_OK=0; verdicts temoin | grep ' FAIL$' >> "$REPORT"; fi
echo >> "$REPORT"

# 3. Mutations
mk() { cat > "$WORK/$1.sql"; }
mk M01_exclude <<'SQL'
ALTER TABLE core.management_unit_version DROP CONSTRAINT management_unit_version_no_overlap;
SQL
mk M02_case <<'SQL'
-- validity = daterange(valid_from, valid_to) brut : un début NULL devient « depuis toujours ».
DO $$
DECLARE h text := pg_get_viewdef('core.mu_version_history'::regclass); a text := pg_get_viewdef('core.mu_version_active'::regclass);
        q text := pg_get_viewdef('core.mu_temporal_issues'::regclass);
BEGIN
  ALTER TABLE core.management_unit_version DROP COLUMN validity CASCADE;
  ALTER TABLE core.management_unit_version ADD COLUMN validity daterange GENERATED ALWAYS AS (daterange(valid_from, valid_to, '[)')) STORED;
  ALTER TABLE core.management_unit_version ADD CONSTRAINT management_unit_version_no_overlap EXCLUDE USING gist (management_unit_id WITH =, validity WITH &&)
    WHERE (superseded_at IS NULL AND validity IS NOT NULL) DEFERRABLE INITIALLY DEFERRED;
  EXECUTE 'CREATE VIEW core.mu_version_history WITH (security_invoker = true) AS ' || h;
  EXECUTE 'CREATE VIEW core.mu_version_active WITH (security_invoker = true) AS ' || a;
  EXECUTE 'CREATE VIEW core.mu_temporal_issues WITH (security_invoker = true) AS ' || q;
  GRANT SELECT ON core.mu_version_history, core.mu_version_active, core.mu_temporal_issues TO foret_app;
END $$;
SQL
mk M03_immutability <<'SQL'
DROP TRIGGER management_unit_version_guard ON core.management_unit_version;
DROP TRIGGER field_visit_immutable ON core.field_visit;
DROP TRIGGER field_visit_revision_immutable ON core.field_visit_revision;
DROP TRIGGER management_unit_succession_guard ON core.management_unit_succession;
SQL
mk M04_correction_fk <<'SQL'
ALTER TABLE core.management_unit_version DROP CONSTRAINT management_unit_version_supersedes_fk;
SQL
mk M05_n_plus_1 <<'SQL'
ALTER TABLE core.management_unit_version DROP CONSTRAINT management_unit_version_record_chain;
ALTER TABLE core.field_visit_revision DROP CONSTRAINT field_visit_revision_chain;
SQL
mk M06_valid_to_recorded_at <<'SQL'
-- Le tampon valid_to_recorded_at (refus d'une valeur client + valeur = recorded_at) est retiré.
DO $$
DECLARE d text := pg_get_functiondef('core.before_mu_version()'::regprocedure);
BEGIN
  d := regexp_replace(d, 'IF NEW\.valid_to_recorded_at IS NOT NULL THEN.*?END IF;', '');
  d := regexp_replace(d, 'NEW\.valid_to_recorded_at := CASE[^;]*;', '');
  IF d ~ 'valid_to_recorded_at' THEN RAISE EXCEPTION 'mutation M06 incomplète'; END IF;
  EXECUTE d;
END $$;
SQL
mk M07_cardinality <<'SQL'
DROP TRIGGER management_unit_succession_cardinality ON core.management_unit_succession;
DROP TRIGGER management_unit_succession_link_cardinality ON core.management_unit_succession_link;
SQL
mk M08_state_uniqueness <<'SQL'
DROP TRIGGER management_unit_succession_link_state ON core.management_unit_succession_link;
DROP TRIGGER management_unit_succession_state ON core.management_unit_succession;
SQL
mk M09_subject_index <<'SQL'
-- Retour à un index unique COALESCE (confond placette, strate et visite de même UUID).
DROP INDEX inv.assignment_group_one_confirmed_plot;
DROP INDEX inv.assignment_group_one_confirmed_stratum;
DROP INDEX inv.assignment_group_one_confirmed_visit;
CREATE UNIQUE INDEX assignment_group_one_confirmed ON inv.assignment_group (coalesce(plot_id, stratum_id, field_visit_id), level, purpose)
  WHERE status = 'confirmed' AND superseded_at IS NULL;
SQL
mk M10_state_lock <<'SQL'
-- Le décompte par état est conservé mais sans verrou préalable des enregistrements de l'état.
DO $$
DECLARE d text := pg_get_functiondef('core.check_mu_succession_state()'::regprocedure);
BEGIN
  d := regexp_replace(d, 'PERFORM 1 FROM core\.management_unit_version\s+WHERE[^;]*FOR UPDATE;', '');
  IF d ~ 'FOR UPDATE' THEN RAISE EXCEPTION 'mutation M10 incomplète'; END IF;
  EXECUTE d;
END $$;
SQL

# nom ; contrôles ciblés (expression rationnelle sur l'identifiant) ; UV38
CASES="M01_exclude;^UV07a$;0
M02_case;^UV02a$;0
M03_immutability;^(UV11j|UV11k|UV11l|UV11m|UV11n|UV42c|UV42d|UV37h|UV37i)$;0
M04_correction_fk;^(UV13a|UV13b|UV12b_vno|UV12b_skip)$;0
M05_n_plus_1;^(UV12b_chk|UV41a_skip)$;0
M06_valid_to_recorded_at;^(UV01c|UV09a|UV09c)$;0
M07_cardinality;^(UV21|UV26a|UV26b|UV26c|UV26d)$;0
M08_state_uniqueness;^(UV33|UV34|UV35)$;0
M09_subject_index;^UV55a$;0
M10_state_lock;^UV38$;1"

ALL_DETECTED=1
printf '%-26s %-10s %s\n' "Mutation" "Résultat" "Contrôles ciblés (verdict)" >> "$REPORT"
while IFS=';' read -r name targets conc; do
  if ! run_case "$name" "$WORK/$name.sql" "$conc"; then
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
  echo "AUTO-CONTRÔLE D1 : PASS (témoin 100 % PASS, 10/10 mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE D1 : FAIL" | tee -a "$REPORT"; exit 1
fi
