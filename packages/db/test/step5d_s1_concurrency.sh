#!/usr/bin/env bash
# 5D-S1 — verrous hors portée, deux sessions réelles (impossible dans un fichier SQL unique). Base JETABLE foret_s1_conc
# créée ici puis supprimée ; la base de test principale n'est jamais ouverte.
# Une session de B corrige un de ses enregistrements (le trigger le verrouille FOR UPDATE) et garde sa transaction ouverte
# 3 s ; pour le corpus, le propriétaire verrouille un document de B. Carol (organisation A) cite cet objet :
#   K1 : correction d'un état de peuplement (inv.before_stand_record) — Carol ne doit pas attendre le verrou de B ;
#   K2 : correction d'une version d'UG (core.before_mu_version) — idem ;
#   K3 : relecture d'un document du corpus (corpus.review) — idem ;
#   K4 : témoin — Carol corrige l'état de sa propre propriété pendant qu'Alice le corrige : elle attend puis expire
#        (55P03), preuve que la sonde détecte bien un verrou.
# Avant 5D-S1, K1 à K3 attendaient le verrou (55P03) : les fonctions SECURITY DEFINER lisaient FOR UPDATE hors portée.
# Option : FORET_S1_WITHOUT_S1=1 → migrations 0001 → 0029 seulement (reproduction de l'état antérieur).
# Sortie : lignes « K… PASS|FAIL … » et « Concurrence 5D-S1 : n/N PASS » ; code 0 seulement si tout est PASS.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
DB=foret_s1_conc
WORK="$(mktemp -d)"
cleanup() { psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT
case "${FORET_TEST_DB:-foret_test}" in "$DB") echo "Base principale et base jetable confondues : refus" >&2; exit 2;; esac

MIGDIR="$DBDIR"
if [ "${FORET_S1_WITHOUT_S1:-0}" = "1" ]; then
  mkdir -p "$WORK/db/migrations" && cp -r "$DBDIR/scripts" "$WORK/db/" && cp "$DBDIR"/migrations/*.sql "$WORK/db/migrations/"
  rm -f "$WORK"/db/migrations/0030_*.sql "$WORK"/db/migrations/0031_*.sql "$WORK"/db/migrations/0032_*.sql
  MIGDIR="$WORK/db"
fi
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $DB OWNER foret_owner" >/dev/null
FORET_DB=$DB bash "$MIGDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "migrations en échec"; cat "$WORK/migrate.log"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $DB -f "$DBDIR/test/harness.sql" >/dev/null
psql -X -q -d $DB -f "$DBDIR/test/rls_audit.test.sql" >/dev/null 2>&1   # utilisateurs, organisations et pièces de test

A=00000000-0000-0000-0000-0000000000a1
B=00000000-0000-0000-0000-0000000000b1
ctx() { echo "SET ROLE foret_app; SELECT 1 FROM app.set_context_for_subject('https://idp.test', '$1', '$2') \\g /dev/null"; }
# Données validées (COMMIT) : PA1 (Carol en écriture) et PB, chacune avec UG, version et état de peuplement ; document
# privé de B (propriétaire) ; habilitation de Carol (transcriptrice de A, portée de relecture).
psql -X -q -v ON_ERROR_STOP=1 -d $DB > "$WORK/setup.log" 2>&1 <<SQL || { echo "données de test en échec"; cat "$WORK/setup.log"; exit 1; }
BEGIN;
$(ctx 'oidc|alice' $A)
INSERT INTO core.property (id, organization_id, name) VALUES ('5e300000-0000-0000-0000-0000000000a1', '$A', 'K PA1');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('5e301000-0000-0000-0000-0000000000a1', '$A', '5e300000-0000-0000-0000-0000000000a1', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES ('5e302000-0000-0000-0000-0000000000a1', '$A', '5e300000-0000-0000-0000-0000000000a1', '5e301000-0000-0000-0000-0000000000a1', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('5e310000-0000-0000-0000-0000000000a1', '$A', '5e300000-0000-0000-0000-0000000000a1', '5e302000-0000-0000-0000-0000000000a1', '5e301000-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '$A', '5e300000-0000-0000-0000-0000000000a1', id, 'write' FROM core.membership WHERE organization_id = '$A' AND user_id = '00000000-0000-0000-0000-0000000000a3';
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence)
  VALUES ('5e330000-0000-0000-0000-0000000000a1', '$A', '5e300000-0000-0000-0000-0000000000a1', '5e310000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-01', 'LOW');
INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability) VALUES ('$A', '00000000-0000-0000-0000-0000000000a3', 'checker');
$(ctx 'oidc|bob' $B)
INSERT INTO core.property (id, organization_id, name) VALUES ('5e300000-0000-0000-0000-0000000000b1', '$B', 'K PB');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('5e301000-0000-0000-0000-0000000000b1', '$B', '5e300000-0000-0000-0000-0000000000b1', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES ('5e302000-0000-0000-0000-0000000000b1', '$B', '5e300000-0000-0000-0000-0000000000b1', '5e301000-0000-0000-0000-0000000000b1', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('5e310000-0000-0000-0000-0000000000b1', '$B', '5e300000-0000-0000-0000-0000000000b1', '5e302000-0000-0000-0000-0000000000b1', '5e301000-0000-0000-0000-0000000000b1', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence)
  VALUES ('5e330000-0000-0000-0000-0000000000b1', '$B', '5e300000-0000-0000-0000-0000000000b1', '5e310000-0000-0000-0000-0000000000b1', 'OTHER', '2026-05-01', 'LOW');
RESET ROLE;
SET ROLE foret_owner;
INSERT INTO corpus.source_document (id, rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, is_synthetic, scope, organization_id, source_verification)
  VALUES ('5e310000-0000-0000-0000-0000000000d1', 'regulatory', 'Émetteur de B (test)', 'K_B_DOC', '1', 'srgs', 'Document de B (test)', 'in_force', true, 'organization', '$B', 'unknown');
COMMIT;
SQL

sqlstate() { local c; c=$(grep -o 'ERROR:  [0-9A-Z]\{5\}' "$1" | head -1 | cut -c9-); echo "${c:-aucune}"; }
PASS=0; FAIL=0
check() { if [ "$3" = "$4" ]; then PASS=$((PASS + 1)); v=PASS; else FAIL=$((FAIL + 1)); v=FAIL; fi; echo "$1 $v $2 — attendu [$3] obtenu [$4]"; }
# probe <nom> <session qui verrouille (SQL)> <tentative de Carol (SQL)>
probe() {
  { echo "BEGIN;"; echo "$2"; echo "\\! sleep 3"; echo "ROLLBACK;"; } > "$WORK/$1.lock.sql"
  psql -X -d $DB -v VERBOSITY=verbose -f "$WORK/$1.lock.sql" > "$WORK/$1.lock.out" 2>&1 &
  sleep 1
  { echo "SET lock_timeout = '1s';"; echo "BEGIN;"; ctx 'oidc|carol' $A; echo "$3"; echo "ROLLBACK;"; } > "$WORK/$1.carol.sql"
  psql -X -d $DB -v VERBOSITY=verbose -f "$WORK/$1.carol.sql" > "$WORK/$1.carol.out" 2>&1
  wait
}
probe k1 "$(ctx 'oidc|bob' $B)
INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, supersedes_id, supersede_reason)
  VALUES ('$B', '5e300000-0000-0000-0000-0000000000b1', '5e310000-0000-0000-0000-0000000000b1', 'OTHER', '2026-05-02', 'LOW', '5e330000-0000-0000-0000-0000000000b1', 'correction de B en cours (test K1)');" \
  "INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, supersedes_id, supersede_reason)
     VALUES ('$A', '5e300000-0000-0000-0000-0000000000a1', '5e310000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-02', 'LOW', '5e330000-0000-0000-0000-0000000000b1', 'tentative (test K1)');"
check K1 "correction citant l'état de B en cours de correction par B : refus immédiat de Carol, sans attente" "aucune|23503" "$(sqlstate "$WORK/k1.lock.out")|$(sqlstate "$WORK/k1.carol.out")"
probe k2 "$(ctx 'oidc|bob' $B)
INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, supersedes_version_id, supersedes_record_no, supersede_reason)
  VALUES ('$B', '5e300000-0000-0000-0000-0000000000b1', '5e302000-0000-0000-0000-0000000000b1', '5e301000-0000-0000-0000-0000000000b1', 1, 2, '2020-01-01', 'U1', 'document', '5e310000-0000-0000-0000-0000000000b1', 1, 'correction de B en cours (test K2)');" \
  "INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, supersedes_version_id, supersedes_record_no, supersede_reason)
     VALUES ('$A', '5e300000-0000-0000-0000-0000000000a1', '5e302000-0000-0000-0000-0000000000a1', '5e301000-0000-0000-0000-0000000000a1', 1, 2, '2020-01-01', 'U1', 'document', '5e310000-0000-0000-0000-0000000000b1', 1, 'tentative (test K2)');"
check K2 "correction citant la version d'UG de B en cours de correction par B : refus immédiat de Carol, sans attente" "aucune|23503" "$(sqlstate "$WORK/k2.lock.out")|$(sqlstate "$WORK/k2.carol.out")"
probe k3 "SELECT id FROM corpus.source_document WHERE id = '5e310000-0000-0000-0000-0000000000d1' FOR UPDATE;" \
  "SELECT corpus.review('document', '5e310000-0000-0000-0000-0000000000d1', 'check');"
check K3 "relecture d'un document de B verrouillé : refus immédiat de Carol (42501), sans attente" "aucune|42501" "$(sqlstate "$WORK/k3.lock.out")|$(sqlstate "$WORK/k3.carol.out")"
probe k4 "$(ctx 'oidc|alice' $A)
INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, supersedes_id, supersede_reason)
  VALUES ('$A', '5e300000-0000-0000-0000-0000000000a1', '5e310000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-02', 'LOW', '5e330000-0000-0000-0000-0000000000a1', 'correction d''Alice en cours (test K4)');" \
  "INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, supersedes_id, supersede_reason)
     VALUES ('$A', '5e300000-0000-0000-0000-0000000000a1', '5e310000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-02', 'LOW', '5e330000-0000-0000-0000-0000000000a1', 'correction légitime (test K4)');"
check K4 "témoin : correction légitime de l'état de PA1 en cours de correction par Alice : Carol attend puis expire (55P03)" "aucune|55P03" "$(sqlstate "$WORK/k4.lock.out")|$(sqlstate "$WORK/k4.carol.out")"
check K5 "aucune écriture persistante (transactions annulées : aucun état ni aucune version clos)" "0" \
  "$(psql -X -At -d $DB -c "SELECT (SELECT count(*) FROM inv.stand_state WHERE superseded_at IS NOT NULL) + (SELECT count(*) FROM core.management_unit_version WHERE superseded_at IS NOT NULL)")"
echo "Concurrence 5D-S1 : $PASS/$((PASS + FAIL)) PASS"
[ "$FAIL" = "0" ] && exit 0 || exit 1
