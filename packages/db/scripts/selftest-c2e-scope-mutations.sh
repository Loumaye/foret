#!/usr/bin/env bash
# Auto-contrôle par mutations 5D-C2e (0027, portée des lectures du trigger d'insertion des observations C1).
# Construit sur le modèle de selftest-c2b2b-mutations.sh (non modifié). Aucune partie spatiale.
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_c2es_mut_*) créées puis supprimées ici ; la base de test
# principale (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
# Gabarit = migrations + harnais + tests existants (rls, identité, step* sauf step5d_c2e) ; témoin non muté → tous les
# contrôles C2ES PASS ; chaque mutation (réintroduction de la fuite ou affaiblissement d'une garde de 0027) doit
# produire au moins un FAIL parmi les contrôles ciblés.
# Résultat : docs/phase-a/results/c2e-scope-mutation-selftest.txt ; code 0 seulement si tout est conforme.
# Prérequis : comme test-db.sh (psql superutilisateur, rôles créés par bootstrap.sql).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/c2e-scope-mutation-selftest.txt"
TPL=foret_c2es_mut_tpl
RUN=foret_c2es_mut_run
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_c2e_soil_record_scope.test.sql"
MIG27="$DBDIR/migrations/0027_soil_record_scope_hardening.sql"
MIG22="$DBDIR/migrations/0022_soil_observations.sql"
{
  echo "Auto-contrôle 5D-C2e (0027) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"
  echo "0027 : $(sha256sum "$MIG27" | cut -d' ' -f1)"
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
  case "$f" in *step5d_c2e_*) continue;; esac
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
FS='core.before_soil_record()'
FG='core.guard_soil_write_scope()'
# Réintroduction exacte de la fonction historique de 0022 (lectures sans filtre de portée), garde de 0027 conservée.
{ echo 'SET ROLE foret_owner;'; sed -n '/^CREATE FUNCTION core.before_soil_record() RETURNS trigger/,/^END \$\$;/p' "$MIG22" | sed '1s/^CREATE FUNCTION/CREATE OR REPLACE FUNCTION/'; echo 'RESET ROLE;'; } > "$WORK/X01_original_0022_function.sql"
mk X02_scope_guard_dropped <<'SQL'
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement', 'site_topography_observation', 'site_geomorphology_observation'] LOOP
    EXECUTE format('DROP TRIGGER %1$s_a_scope ON core.%1$I', t);
  END LOOP;
END $$;
SQL
fn_mut X03_supersedes_lookup_unscoped "$FS" 'WHERE x.id = $1 AND x.organization_id = $2 AND x.property_id = $3 FOR UPDATE' 'WHERE x.id = $1 FOR UPDATE'
fn_mut X04_soil_link_unscoped "$FS" ' AND s.organization_id = NEW.organization_id AND s.property_id = NEW.property_id' ''
fn_mut X05_parent_unscoped "$FS" "x.id = \$1 AND x.organization_id = \$2 AND x.property_id = \$3', parent_table)" "x.id = \$1', parent_table)"
mk X06_guard_definer <<'SQL'
ALTER FUNCTION core.guard_soil_write_scope() SECURITY DEFINER;
SQL
fn_mut X07_guard_ignores_property "$FG" " AND coalesce(app.can_access_property(NEW.property_id, 'write'), false)" ''
fn_mut X08_message_reveals_identifier "$FS" "'core.% : enregistrement remplacé absent de cette propriété', TG_TABLE_NAME" "'core.% : enregistrement remplacé % absent de cette propriété', TG_TABLE_NAME, NEW.supersedes_id"

CASES="X01_original_0022_function;^C2ES-(S03|R0[1-9]|L0[1-6])$
X02_scope_guard_dropped;^C2ES-(S02|R0[1-9]|L0[1-6])$
X03_supersedes_lookup_unscoped;^C2ES-(S03|R0[1-9]|L0[1-6])$
X04_soil_link_unscoped;^C2ES-(S03|R04)$
X05_parent_unscoped;^C2ES-R05$
X06_guard_definer;^C2ES-(S02|R0[1-9]|L0[1-6])$
X07_guard_ignores_property;^C2ES-(R0[1-9]|L0[1-6])$
X08_message_reveals_identifier;^C2ES-(R0[1-9]|L0[1-6])$"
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

if [ "$BASE_OK" = "1" ] && [ "$ALL_DETECTED" = "1" ]; then
  echo "AUTO-CONTRÔLE C2e (0027) : PASS (témoin 100 % PASS, $NCASES/$NCASES mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE C2e (0027) : FAIL" | tee -a "$REPORT"; exit 1
fi
