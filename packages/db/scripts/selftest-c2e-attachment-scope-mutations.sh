#!/usr/bin/env bash
# Auto-contrôle par mutations 5D-C2e (0029, liens de pièces jointes sans divulgation d'existence hors des droits).
# Construit sur le modèle de selftest-c2e-pedo-scope-mutations.sh (non modifié). Aucune partie spatiale. Lance ensuite le
# contrôle de concurrence step5d_c2e_attachment_concurrency.sh (aucun verrou posé par une tentative refusée).
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_c2ea_mut_*) créées puis supprimées ici ; la base de test
# principale (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
# Gabarit = migrations + harnais + tests existants (rls, identité, step* sauf step5d_c2e_attachment) ; témoin non muté →
# tous les contrôles C2EA PASS ; chaque mutation (réintroduction de la fuite ou affaiblissement de la garde de 0029) doit
# produire au moins un FAIL parmi les contrôles ciblés.
# Résultat : docs/phase-a/results/c2e-attachment-scope-mutation-selftest.txt ; code 0 seulement si tout est conforme.
# Prérequis : comme test-db.sh (psql superutilisateur, rôles créés par bootstrap.sql).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/c2e-attachment-scope-mutation-selftest.txt"
TPL=foret_c2ea_mut_tpl
RUN=foret_c2ea_mut_run
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_c2e_attachment_scope.test.sql"
MIG29="$DBDIR/migrations/0029_attachment_link_scope_hardening.sql"
{
  echo "Auto-contrôle 5D-C2e (0029) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"
  echo "0029 : $(sha256sum "$MIG29" | cut -d' ' -f1)"
  echo "Bases jetables : $TPL (gabarit), $RUN (exécution) ; base principale non utilisée : $MAIN"
  echo
} > "$REPORT"

# ---------------------------------------------------------------------------------------------------------------------
# Mutations
# ---------------------------------------------------------------------------------------------------------------------
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $TPL" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $TPL OWNER foret_owner" >/dev/null
FORET_DB=$TPL bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "Gabarit : migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $TPL -f "$DBDIR/test/harness.sql" >/dev/null
for f in "$DBDIR/test/rls_audit.test.sql" "$DBDIR/test/identity_species.test.sql" "$DBDIR"/test/step[0-9]*_*.test.sql; do
  case "$f" in *step5d_c2e_attachment_*) continue;; esac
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
verdicts() {  # $1 = nom → lignes « ID VERDICT »
  grep -o '"id" : "[^"]*".*"verdict" : "[A-Z]*"' "$WORK/$1.notices" 2>/dev/null | sed -E 's/^"id" : "([^"]*)".*"verdict" : "([A-Z]*)"$/\1 \2/'
}

run_case temoin ""
TOTAL=$(verdicts temoin | wc -l); FAILS=$(verdicts temoin | grep -c ' FAIL$')
echo "Témoin (aucune mutation) : $TOTAL contrôles, FAIL $FAILS, fin du fichier : code $(cat "$WORK/temoin.rc")" | tee -a "$REPORT"
BASE_OK=1
if [ "$FAILS" != "0" ] || [ "$(cat "$WORK/temoin.rc")" != "0" ] || [ "$TOTAL" = "0" ]; then BASE_OK=0; verdicts temoin | grep ' FAIL$' >> "$REPORT"; fi
echo >> "$REPORT"

mk() { cat > "$WORK/$1.sql"; }
fn_mut() {  # $1 = nom, $2 = fonction (regprocedure), $3 = motif, $4 = remplacement
  cat >> "$WORK/$1.sql" <<SQL
DO \$mut\$
DECLARE d text := pg_get_functiondef('$2'::regprocedure);
BEGIN
  IF position(\$o\$$3\$o\$ IN d) = 0 THEN RAISE EXCEPTION 'mutation $1 : motif introuvable'; END IF;
  EXECUTE replace(d, \$o\$$3\$o\$, \$n\$$4\$n\$);
END \$mut\$;
SQL
}
FG='core.guard_attachment_link_scope()'
mk Z01_guard_dropped <<'SQL'
DROP TRIGGER attachment_link_a_scope ON core.attachment_link;
SQL
mk Z02_guard_definer <<'SQL'
ALTER FUNCTION core.guard_attachment_link_scope() SECURITY DEFINER;
SQL
mk Z03_guard_after_definer_check <<'SQL'
DROP TRIGGER attachment_link_a_scope ON core.attachment_link;
CREATE TRIGGER attachment_link_z_scope BEFORE INSERT OR UPDATE ON core.attachment_link FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_link_scope();
SQL
mk Z04_guard_insert_only <<'SQL'
DROP TRIGGER attachment_link_a_scope ON core.attachment_link;
CREATE TRIGGER attachment_link_a_scope BEFORE INSERT ON core.attachment_link FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_link_scope();
SQL
fn_mut Z05_guard_ignores_org_and_write "$FG" 'IF NEW.organization_id IS DISTINCT FROM app.current_org_id() OR NOT coalesce(app.can_write(), false) THEN' 'IF false THEN'
fn_mut Z06_guard_ignores_attachment "$FG" 'IF NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = NEW.attachment_id) THEN' 'IF false THEN'
fn_mut Z07_guard_ignores_entity "$FG" '  IF NOT visible THEN' '  IF false THEN'
fn_mut Z08_guard_ignores_inv "$FG" "EXECUTE format('SELECT EXISTS (SELECT 1 FROM inv.%I x WHERE x.id = \$1)', NEW.entity_type) INTO visible USING NEW.entity_id;" 'visible := true;'
fn_mut Z09_guard_list_desync "$FG" "                         'soil_organic_horizon', 'wetland_soil_criterion_assessment') THEN" "                         'soil_organic_horizon') THEN"
fn_mut Z10_guard_skips_writers "$FG" 'IF coalesce(app.can_manage(), false) THEN' 'IF coalesce(app.can_write(), false) THEN'

CASES="Z01_guard_dropped;^C2EA-(S02|P01|E0[1-3]|U0[12]|X01|L01|O01|N01|R01)$
Z02_guard_definer;^C2EA-(S02|P01|E0[1-3]|U0[12]|X01|L01|O01|N01|R01)$
Z03_guard_after_definer_check;^C2EA-(S02|P01|E0[1-3]|U0[12]|X01|L01|O01|N01)$
Z04_guard_insert_only;^C2EA-(S02|U0[12]|U0[12]b|N01)$
Z05_guard_ignores_org_and_write;^C2EA-(L01|O01)$
Z06_guard_ignores_attachment;^C2EA-(P01|U01|U01b|N01)$
Z07_guard_ignores_entity;^C2EA-(E0[1-3]|U02|U02b|X01|N01)$
Z08_guard_ignores_inv;^C2EA-(E03|X01|N01)$
Z09_guard_list_desync;^C2EA-X01$
Z10_guard_skips_writers;^C2EA-(P01|E0[1-3]|U0[12]|X01|N01)$"
ALL_DETECTED=1; NCASES=0
printf '%-32s %-13s %s\n' "Mutation" "Résultat" "Contrôles ciblés (verdict)" >> "$REPORT"
while IFS=';' read -r name targets; do
  NCASES=$((NCASES + 1))
  if ! run_case "$name" "$WORK/$name.sql"; then
    printf '%-32s %-13s %s\n' "$name" "ERREUR" "mutation non appliquée : $(tail -2 "$WORK/$name.mutation.log" | tr '\n' ' ')" | tee -a "$REPORT"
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
  printf '%-32s %-13s %s\n' "$name" "$res" "$detail" | tee -a "$REPORT"
done <<< "$CASES"
echo >> "$REPORT"

CONC=0
bash "$DBDIR/test/step5d_c2e_attachment_concurrency.sh" > "$WORK/concurrency.txt" 2>&1 || CONC=1
cat "$WORK/concurrency.txt" | tee -a "$REPORT"
echo >> "$REPORT"
if [ "$BASE_OK" = "1" ] && [ "$ALL_DETECTED" = "1" ] && [ "$CONC" = "0" ]; then
  echo "AUTO-CONTRÔLE C2e (0029) : PASS (témoin 100 % PASS, $NCASES/$NCASES mutations détectées ; concurrence 3/3)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE C2e (0029) : FAIL" | tee -a "$REPORT"; exit 1
fi
