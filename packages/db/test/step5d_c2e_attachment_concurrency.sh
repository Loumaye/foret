#!/usr/bin/env bash
# 5D-C2e (0029) — verrous posés par un lien de pièce jointe, deux sessions réelles (impossible dans un fichier SQL unique).
# Base JETABLE foret_c2ea_conc créée ici puis supprimée ; la base de test principale n'est jamais ouverte.
#   K1 : une tentative REFUSÉE de Carol (collaboratrice) vers la pièce CONFIDENTIELLE de son organisation ne doit poser
#        aucun verrou sur cette pièce : un verrouillage concurrent (Alice, FOR UPDATE) n'attend pas ;
#   K2 : témoin — un lien LÉGITIME de Carol vers une pièce publique pose bien le verrou FOR KEY SHARE de la clé étrangère
#        (0025) : le verrouillage concurrent d'Alice attend puis expire (55P03). Prouve que la sonde K1 détecte un verrou.
# L'objet lié (entity_id) n'a pas de clé étrangère : aucune lecture verrouillante n'existe de ce côté (lecture simple dans
# check_attachment_link_org, lecture sous RLS dans la garde de 0029).
# Option : FORET_C2EA_WITHOUT_0029=1 → migrations 0001 → 0028 seulement (reproduction de l'état antérieur au correctif).
# Sortie : lignes « K… PASS|FAIL … » et « Concurrence 0029 : n/N PASS » ; code 0 seulement si tout est PASS.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
DB=foret_c2ea_conc
WORK="$(mktemp -d)"
cleanup() { psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT
case "${FORET_TEST_DB:-foret_test}" in "$DB") echo "Base principale et base jetable confondues : refus" >&2; exit 2;; esac

MIGDIR="$DBDIR"
if [ "${FORET_C2EA_WITHOUT_0029:-0}" = "1" ]; then
  mkdir -p "$WORK/db/migrations" && cp -r "$DBDIR/scripts" "$WORK/db/" && cp "$DBDIR"/migrations/*.sql "$WORK/db/migrations/" && rm -f "$WORK"/db/migrations/0029_*.sql
  MIGDIR="$WORK/db"
fi
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $DB OWNER foret_owner" >/dev/null
FORET_DB=$DB bash "$MIGDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "migrations en échec"; cat "$WORK/migrate.log"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $DB -f "$DBDIR/test/harness.sql" >/dev/null
psql -X -q -d $DB -f "$DBDIR/test/rls_audit.test.sql" >/dev/null 2>&1   # utilisateurs, organisations et pièces de test

A=00000000-0000-0000-0000-0000000000a1
PUB=10000000-0000-0000-0000-0000000000a1    # pièce publique de A (rls_audit)
CONF=10000000-0000-0000-0000-0000000000a2   # pièce confidentielle de A (rls_audit)
ctx() { echo "SET ROLE foret_app; SELECT 1 FROM app.set_context_for_subject('https://idp.test', '$1', '$A') \\g /dev/null"; }
# Données validées (COMMIT) : PA1 (Carol en écriture), observation de sol SA1 sur PA1.
psql -X -q -v ON_ERROR_STOP=1 -d $DB > "$WORK/setup.log" 2>&1 <<SQL || { echo "données de test en échec"; cat "$WORK/setup.log"; exit 1; }
BEGIN;
$(ctx 'oidc|alice')
INSERT INTO core.property (id, organization_id, name) VALUES ('c2eb0000-0000-0000-0000-0000000000a1', '$A', 'K PA1');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('c2eb0001-0000-0000-0000-0000000000a1', '$A', 'c2eb0000-0000-0000-0000-0000000000a1', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES ('c2eb0002-0000-0000-0000-0000000000a1', '$A', 'c2eb0000-0000-0000-0000-0000000000a1', 'c2eb0001-0000-0000-0000-0000000000a1', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('c2eb0003-0000-0000-0000-0000000000a1', '$A', 'c2eb0000-0000-0000-0000-0000000000a1', 'c2eb0002-0000-0000-0000-0000000000a1', 'c2eb0001-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '$A', 'c2eb0000-0000-0000-0000-0000000000a1', id, 'write' FROM core.membership WHERE organization_id = '$A' AND user_id = '00000000-0000-0000-0000-0000000000a3';
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence)
  VALUES ('c2eb2000-0000-0000-0000-0000000000a1', '$A', 'c2eb0000-0000-0000-0000-0000000000a1', 'c2eb0003-0000-0000-0000-0000000000a1', 'OTHER', 'x', '2026-05-01', 'LOW');
COMMIT;
SQL

link_sql() { echo "INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('$A', '$1', 'soil_observation', 'c2eb2000-0000-0000-0000-0000000000a1');"; }
sqlstate() { local c; c=$(grep -o 'ERROR:  [0-9A-Z]\{5\}' "$1" | head -1 | cut -c9-); echo "${c:-aucune}"; }

PASS=0; FAIL=0
check() { if [ "$3" = "$4" ]; then PASS=$((PASS + 1)); v=PASS; else FAIL=$((FAIL + 1)); v=FAIL; fi; echo "$1 $v $2 — attendu [$3] obtenu [$4]"; }

# Carol tente (ou réalise) le lien vers la pièce $1 et garde sa transaction ouverte 3 s ; Alice verrouille la pièce.
probe() {
  { echo "BEGIN;"; ctx 'oidc|carol'; link_sql "$1"; echo "\\! sleep 3"; echo "ROLLBACK;"; } > "$WORK/$2.carol.sql"
  psql -X -d $DB -v VERBOSITY=verbose -f "$WORK/$2.carol.sql" > "$WORK/$2.carol.out" 2>&1 &
  sleep 1
  { echo "SET lock_timeout = '1s';"; echo "BEGIN;"; ctx 'oidc|alice'; echo "SELECT id FROM core.attachment WHERE id = '$1' FOR UPDATE;"; echo "ROLLBACK;"; } > "$WORK/$2.alice.sql"
  psql -X -d $DB -v VERBOSITY=verbose -f "$WORK/$2.alice.sql" > "$WORK/$2.alice.out" 2>&1
  wait
}
probe "$CONF" k1
check "K1" "tentative refusée de Carol vers la pièce confidentielle : aucun verrou, le verrouillage d'Alice n'attend pas ; Carol refusée 42501" \
  "aucune|42501" "$(sqlstate "$WORK/k1.alice.out")|$(sqlstate "$WORK/k1.carol.out")"
probe "$PUB" k2
check "K2" "témoin : lien légitime de Carol vers la pièce publique, verrou FOR KEY SHARE de la clé étrangère ; Alice expire (55P03)" \
  "55P03|aucune" "$(sqlstate "$WORK/k2.alice.out")|$(sqlstate "$WORK/k2.carol.out")"
check "K3" "aucun lien persistant après les deux transactions annulées" "0" \
  "$(psql -X -At -d $DB -c "SELECT count(*) FROM core.attachment_link WHERE entity_id = 'c2eb2000-0000-0000-0000-0000000000a1'")"
echo "Concurrence 0029 : $PASS/$((PASS + FAIL)) PASS"
[ "$FAIL" = "0" ] && exit 0 || exit 1
