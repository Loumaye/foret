#!/usr/bin/env bash
# Auto-contrôle par mutations 5D-C2e (0028, portée des lectures des triggers pédologiques de 0023 et 0024).
# Construit sur le modèle de selftest-c2e-scope-mutations.sh (non modifié). Aucune partie spatiale. Lance ensuite le
# contrôle de concurrence step5d_c2e_pedo_concurrency.sh (verrous, corrections simultanées).
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_c2ep_mut_*) créées puis supprimées ici ; la base de test
# principale (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
# Gabarit = migrations + harnais + tests existants (rls, identité, step* sauf step5d_c2e_pedo) ; témoin non muté → tous les
# contrôles C2EP PASS ; chaque mutation (réintroduction de la fuite ou affaiblissement d'une garde de 0028) doit
# produire au moins un FAIL parmi les contrôles ciblés.
# Résultat : docs/phase-a/results/c2e-pedo-scope-mutation-selftest.txt ; code 0 seulement si tout est conforme.
# Prérequis : comme test-db.sh (psql superutilisateur, rôles créés par bootstrap.sql).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/c2e-pedo-scope-mutation-selftest.txt"
TPL=foret_c2ep_mut_tpl
RUN=foret_c2ep_mut_run
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_c2e_pedo_scope.test.sql"
MIG28="$DBDIR/migrations/0028_pedo_record_scope_hardening.sql"
MIG23="$DBDIR/migrations/0023_pedo_foundation.sql"
MIG24="$DBDIR/migrations/0024_safe_pedo_references.sql"
{
  echo "Auto-contrôle 5D-C2e (0028) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"
  echo "0028 : $(sha256sum "$MIG28" | cut -d' ' -f1)"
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
  case "$f" in *step5d_c2e_pedo_*) continue;; esac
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
FP='core.before_pedo_record()'
FO='core.before_soil_organic_horizon()'
FW='core.before_wetland_soil_criterion()'
orig() {  # $1 = nom, $2 = fichier de migration, $3 = nom de fonction : réintroduction exacte de la fonction historique
  { echo 'SET ROLE foret_owner;'; sed -n "/^CREATE FUNCTION core\.$3() RETURNS trigger/,/^END \\\$\\\$;/p" "$2" | sed '1s/^CREATE FUNCTION/CREATE OR REPLACE FUNCTION/'; echo 'RESET ROLE;'; } > "$WORK/$1.sql"
}
orig Y01_original_0023_pedo_record "$MIG23" before_pedo_record
orig Y02_original_0024_organic_horizon "$MIG24" before_soil_organic_horizon
orig Y03_original_0024_wetland "$MIG24" before_wetland_soil_criterion
mk Y04_scope_guard_dropped <<'SQL'
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['pedo_method_adoption', 'pedo_granulometry_protocol', 'pedo_normalization', 'pedo_calculation_run', 'pedo_calculated_value',
                           'pedo_assessment', 'pedo_evidence', 'soil_organic_horizon', 'wetland_soil_criterion_assessment'] LOOP
    EXECUTE format('DROP TRIGGER %1$s_a_scope ON core.%1$I', t);
  END LOOP;
END $$;
SQL
mk Y05_guard_definer <<'SQL'
ALTER FUNCTION core.guard_pedo_write_scope() SECURITY DEFINER;
SQL
fn_mut Y06_guard_ignores_property 'core.guard_pedo_write_scope()' "          OR (j ? 'property_id' AND NOT coalesce(app.can_access_property((j ->> 'property_id')::uuid, 'write'), false))" ''
mk Y07_adoption_oracle_definer <<'SQL'
ALTER FUNCTION core.pedo_method_is_adopted(uuid, uuid) SECURITY DEFINER;
SQL
fn_mut Y08_pedo_correction_unscoped "$FP" "x.id = \$1 AND x.organization_id = \$2 AND x.property_id = \$3 FOR UPDATE'" "x.id = \$1 FOR UPDATE'"
fn_mut Y09_run_lookup_unscoped "$FP" ' AND r.organization_id = NEW.organization_id AND r.property_id = NEW.property_id;' ';'
fn_mut Y10_organic_correction_unscoped "$FO" ' AND x.organization_id = NEW.organization_id AND x.property_id = NEW.property_id FOR UPDATE;' ' FOR UPDATE;'
fn_mut Y11_wetland_correction_unscoped "$FW" ' AND x.organization_id = NEW.organization_id AND x.property_id = NEW.property_id FOR UPDATE;' ' FOR UPDATE;'
fn_mut Y12_message_reveals_identifier "$FP" "'core.% : enregistrement remplacé absent de cette %', TG_TABLE_NAME," "'core.% : enregistrement remplacé % absent de cette %', TG_TABLE_NAME, NEW.supersedes_id,"

CASES="Y01_original_0023_pedo_record;^C2EP-(S02|P0[1-7]|L0[1-7])$
Y02_original_0024_organic_horizon;^C2EP-(S02|O0[1-4]|L0[1-7])$
Y03_original_0024_wetland;^C2EP-(S02|W0[1-3]|L0[1-7])$
Y04_scope_guard_dropped;^C2EP-(S02|P0[1-7]|O0[1-4]|W0[1-3])$
Y05_guard_definer;^C2EP-(S02|P0[1-7]|O0[1-4]|W0[1-3])$
Y06_guard_ignores_property;^C2EP-(P0[1-7]|O0[1-4]|W0[1-3])$
Y07_adoption_oracle_definer;^C2EP-(S02|P04)$
Y08_pedo_correction_unscoped;^C2EP-(P0[1-7])$
Y09_run_lookup_unscoped;^C2EP-(P0[1-7])$
Y10_organic_correction_unscoped;^C2EP-(O0[1-4])$
Y11_wetland_correction_unscoped;^C2EP-(W0[1-3])$
Y12_message_reveals_identifier;^C2EP-(P0[1-7])$"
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
bash "$DBDIR/test/step5d_c2e_pedo_concurrency.sh" > "$WORK/concurrency.txt" 2>&1 || CONC=1
cat "$WORK/concurrency.txt" | tee -a "$REPORT"
echo >> "$REPORT"
if [ "$BASE_OK" = "1" ] && [ "$ALL_DETECTED" = "1" ] && [ "$CONC" = "0" ]; then
  echo "AUTO-CONTRÔLE C2e (0028) : PASS (témoin 100 % PASS, $NCASES/$NCASES mutations détectées ; concurrence 6/6)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE C2e (0028) : FAIL" | tee -a "$REPORT"; exit 1
fi
