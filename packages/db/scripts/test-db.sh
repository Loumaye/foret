#!/usr/bin/env bash
# Tests réels de la base : base jetable, migrations, tests RLS/audit/gouvernance, cohérence du seed,
# tests spatiaux si PostGIS est présent, export du schéma réel.
# Prérequis : PostgreSQL 16 accessible par `psql` avec un rôle superutilisateur (PGHOST/PGUSER… ou socket local).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
mkdir -p "$OUT"
# Aucun résultat d'une exécution précédente ne doit se mélanger à celle-ci.
rm -f "$OUT"/db-checks.jsonl "$OUT"/db-tests.stdout "$OUT"/db-tests.notices "$OUT"/db-tests.summary.txt \
      "$OUT"/migration-status.txt "$OUT"/migrations.log "$OUT"/loader-*.log "$OUT"/schema.sql "$OUT"/db-reference.json
echo "NOT_RUN" > "$OUT/spatial-tests.status"
echo "RUNNING" > "$OUT/db-tests.status"
on_exit() {
  rc=$?
  if [ $rc -ne 0 ]; then
    echo "FAILED (code $rc) — voir db-tests.notices et migrations.log" > "$OUT/db-tests.status"
    # Les contrôles exécutés avant l'arrêt restent consultables.
    [ -s "$OUT/db-tests.notices" ] && node "$ROOT/tooling/parse-db-checks.ts" >/dev/null 2>&1 || true
  else
    echo "COMPLETED" > "$OUT/db-tests.status"
  fi
}
trap on_exit EXIT
export FORET_DB="${FORET_TEST_DB:-foret_test}"
PSQL=(psql -X -v ON_ERROR_STOP=1 -d "$FORET_DB")

echo "== Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql"
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $FORET_DB" >/dev/null
psql -X -q -d postgres -c "CREATE DATABASE $FORET_DB OWNER foret_owner" >/dev/null

echo "== Migrations"
bash "$DBDIR/scripts/migrate.sh" | tee "$OUT/migrations.log"
echo "== Exécution d'une seconde passe (idempotence)"
bash "$DBDIR/scripts/migrate.sh" | tee -a "$OUT/migrations.log"

"${PSQL[@]}" -At -c "SELECT version || ' ' || status || coalesce(' — ' || note, '') FROM meta.schema_migration ORDER BY version" > "$OUT/migration-status.txt"

echo "== Tests RLS / audit / gouvernance"
"${PSQL[@]}" -q -f "$DBDIR/test/harness.sql"
"${PSQL[@]}" -f "$DBDIR/test/rls_audit.test.sql" > "$OUT/db-tests.stdout" 2> "$OUT/db-tests.notices"
"${PSQL[@]}" -f "$DBDIR/test/identity_species.test.sql" >> "$OUT/db-tests.stdout" 2>> "$OUT/db-tests.notices"
for f in "$DBDIR"/test/step[0-9]*_*.test.sql; do
  [ -e "$f" ] || continue
  "${PSQL[@]}" -f "$f" >> "$OUT/db-tests.stdout" 2>> "$OUT/db-tests.notices"
done
# 5D-D1b (UV38) : deux sessions concurrentes, impossible dans un fichier SQL unique.
FORET_DB="$FORET_DB" bash "$DBDIR/test/step5d_d1_concurrency.sh" >> "$OUT/db-tests.stdout" 2>> "$OUT/db-tests.notices"

echo "== Chargement CSV (exemple synthétique valide puis cassé)"
LOADER="$DBDIR/scripts/load-property-csv.sh"
bash "$LOADER" "$FORET_DB" https://idp.test 'oidc|alice' 00000000-0000-0000-0000-0000000000a1 "$DBDIR/reference/templates/example" > "$OUT/loader-example.log" 2>&1
if bash "$LOADER" "$FORET_DB" https://idp.test 'oidc|alice' 00000000-0000-0000-0000-0000000000a1 "$DBDIR/reference/templates/example-broken" > "$OUT/loader-broken.log" 2>&1; then
  echo "ERREUR : le chargement cassé aurait dû échouer" >&2; exit 1
fi
"${PSQL[@]}" -f "$DBDIR/test/loader.check.sql" >> "$OUT/db-tests.stdout" 2>> "$OUT/db-tests.notices"

POSTGIS=$("${PSQL[@]}" -At -c "SELECT count(*) FROM pg_available_extensions WHERE name = 'postgis'")
if [ "$POSTGIS" != "0" ]; then
  echo "== Tests spatiaux"
  "${PSQL[@]}" -f "$DBDIR/test/spatial.test.sql" >> "$OUT/db-tests.stdout" 2>> "$OUT/db-tests.notices"
  "${PSQL[@]}" -f "$DBDIR/test/spatial_step3.test.sql" >> "$OUT/db-tests.stdout" 2>> "$OUT/db-tests.notices"
  "${PSQL[@]}" -f "$DBDIR/test/spatial_search_path.test.sql" >> "$OUT/db-tests.stdout" 2>> "$OUT/db-tests.notices"
  "${PSQL[@]}" -f "$DBDIR/test/spatial_step4.test.sql" >> "$OUT/db-tests.stdout" 2>> "$OUT/db-tests.notices"
  "${PSQL[@]}" -f "$DBDIR/test/spatial_step5d_d1.test.sql" >> "$OUT/db-tests.stdout" 2>> "$OUT/db-tests.notices"
  "${PSQL[@]}" -f "$DBDIR/test/spatial_step5d_c1.test.sql" >> "$OUT/db-tests.stdout" 2>> "$OUT/db-tests.notices"
  echo "EXECUTED" > "$OUT/spatial-tests.status"
else
  echo "== Tests spatiaux : NOT_EXECUTED_MISSING_POSTGIS"
  echo "NOT_EXECUTED_MISSING_POSTGIS" > "$OUT/spatial-tests.status"
fi

echo "== Cohérence seed / catalogue TypeScript"
"${PSQL[@]}" -At -c "SELECT json_build_object(
    'units', (SELECT json_agg(json_build_object('code', code, 'kind', kind, 'factor', factor_to_canonical, 'canonical', is_canonical) ORDER BY code) FROM ref.unit),
    'metrics', (SELECT json_agg(json_build_object('code', code, 'kind', kind, 'unit', canonical_unit) ORDER BY code) FROM ref.metric))" > "$OUT/db-reference.json"

echo "== Schéma réel"
pg_dump --schema-only --no-owner --no-privileges -d "$FORET_DB" -N th > "$OUT/schema.sql"

node "$ROOT/tooling/parse-db-checks.ts"
