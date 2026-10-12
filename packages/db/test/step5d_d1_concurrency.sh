#!/usr/bin/env bash
# UV38 (5D-D1b) — deux transactions concurrentes créent chacune une succession active avec le même état source.
# Exactement une doit être validée : le trigger différé verrouille les enregistrements de l'état (FOR UPDATE)
# avant le décompte. Un fichier SQL unique ne peut pas ouvrir deux sessions : d'où ce script, appelé par
# test-db.sh juste après les tests step*. Données synthétiques validées dans la propriété D1 (d1…a1), sur des UG
# que les autres tests n'utilisent que dans des transactions annulées. Le résultat est émis comme les autres
# contrôles (NOTICE « CHECK {json} » via th.report), sur la sortie d'erreur.
# Usage : FORET_DB=<base> bash step5d_d1_concurrency.sh 2>> db-tests.notices
set -uo pipefail
DB="${FORET_DB:-foret_test}"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
PSQL=(psql -X -q -v ON_ERROR_STOP=1 -v VERBOSITY=verbose -d "$DB")
ORG=00000000-0000-0000-0000-0000000000a1
PD=d1000000-0000-0000-0000-0000000000a1
FP1=d1000001-0000-0000-0000-000000000001
C1=d1000009-0000-0000-0000-000000000001   # source commune (UG U66)
C2=d1000009-0000-0000-0000-000000000002   # cible de la session 1 (UG U67)
C3=d1000009-0000-0000-0000-000000000003   # cible de la session 2 (UG U68)
CTX="SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '$ORG') \\g /dev/null"

succession() {  # $1 = id de succession, $2 = cible
  cat <<SQL
INSERT INTO core.management_unit_succession (id, organization_id, property_id, kind, justification, basis)
  VALUES ('$1', '$ORG', '$PD', 'rectification', 'Concurrence UV38 (test)', 'document');
INSERT INTO core.management_unit_succession_link (organization_id, property_id, succession_id, management_unit_version_id, role)
  VALUES ('$ORG', '$PD', '$1', '$C1', 'source'), ('$ORG', '$PD', '$1', '$2', 'target');
SQL
}

# Préparation validée : trois versions (début non établi).
"${PSQL[@]}" > "$TMP/setup.out" 2>&1 <<SQL || { echo "UV38 : préparation impossible" >&2; cat "$TMP/setup.out" >&2; exit 1; }
BEGIN;
$CTX
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, code, basis) VALUES
  ('$C1', '$ORG', '$PD', 'd1000002-0000-0000-0000-000000000066', '$FP1', 1, 1, 'U66', 'document'),
  ('$C2', '$ORG', '$PD', 'd1000002-0000-0000-0000-000000000067', '$FP1', 1, 1, 'U67', 'document'),
  ('$C3', '$ORG', '$PD', 'd1000002-0000-0000-0000-000000000068', '$FP1', 1, 1, 'U68', 'document');
COMMIT;
SQL

# Session 1 : écrit, vérifie (et verrouille l'état) tout de suite, puis attend 3 s avant de valider.
{ "${PSQL[@]}" > "$TMP/s1.out" 2>&1 <<SQL
BEGIN;
$CTX
$(succession d1000009-0000-0000-0000-0000000000a1 "$C2")
SET CONSTRAINTS ALL IMMEDIATE;
SELECT pg_sleep(3);
COMMIT;
SQL
  echo $? > "$TMP/s1.rc"; } &
P1=$!
sleep 1
# Session 2 : écrit et valide pendant l'attente de la session 1 (vérification différée à la validation).
START=$(date +%s.%N)
"${PSQL[@]}" > "$TMP/s2.out" 2>&1 <<SQL
BEGIN;
$CTX
$(succession d1000009-0000-0000-0000-0000000000a2 "$C3")
COMMIT;
SQL
echo $? > "$TMP/s2.rc"
END=$(date +%s.%N)
wait $P1

RC1=$(cat "$TMP/s1.rc"); RC2=$(cat "$TMP/s2.rc")
CODE1=$(grep -o 'ERROR:  [0-9A-Z]\{5\}' "$TMP/s1.out" | head -1 | awk '{print $2}')
CODE2=$(grep -o 'ERROR:  [0-9A-Z]\{5\}' "$TMP/s2.out" | head -1 | awk '{print $2}')
WAITED=$(awk -v s="$START" -v e="$END" 'BEGIN { print ((e - s) >= 1.5) ? "oui" : "non" }')
ACTIVE=$(psql -X -At -d "$DB" -c "SELECT count(*) FROM core.management_unit_succession s JOIN core.management_unit_succession_link l ON l.succession_id = s.id WHERE l.management_unit_version_id = '$C1' AND l.role = 'source' AND s.superseded_at IS NULL")
OK=0; KO=0
for rc in "$RC1" "$RC2"; do if [ "$rc" = "0" ]; then OK=$((OK + 1)); else KO=$((KO + 1)); fi; done
OBTAINED="validées=$OK refusées=$KO session1=${CODE1:-OK} session2=${CODE2:-OK} session2_bloquée=$WAITED successions_actives=$ACTIVE"
EXPECTED="validées=1 refusées=1 session1=OK session2=23514 session2_bloquée=oui successions_actives=1"
psql -X -q -o /dev/null -d "$DB" -c "SELECT th.report('UV38', 'Concurrence : deux transactions, même état source ; une seule validée (verrou de ligne)', 'deux sessions psql (step5d_d1_concurrency.sh)', '$EXPECTED', '$OBTAINED')"
