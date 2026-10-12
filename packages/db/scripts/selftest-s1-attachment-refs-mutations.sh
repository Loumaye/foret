#!/usr/bin/env bash
# Auto-contrôle par mutations du lot 5D-S1, décision 1 (0033 : références directes à core.attachment).
# Construit sur le modèle de selftest-s1-access-scope-mutations.sh (non modifié). Aucune partie spatiale. Pas de contrôle
# de concurrence : la garde de 0033 ne prend aucun verrou (lecture sous RLS seulement).
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_s1r_mut_*) créées puis supprimées ici ; la base de test principale
# (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
# Gabarit = migrations + harnais + tests existants (rls, identité, step* sauf step5d_s1_attachment_refs) ; témoin non
# muté → tous les contrôles S1R PASS ; contre-épreuve Z00 (0033 retirée) → défauts reproduits ; chaque mutation (garde
# supprimée, désactivée, déplacée avant une garde historique, limitée à l'INSERT, affaiblie, rendue SECURITY DEFINER,
# mauvais code d'erreur, mauvaise colonne ou portée) doit produire au moins un FAIL parmi les contrôles ciblés.
# Résultat : docs/phase-a/results/s1-attachment-refs-mutation-selftest.txt ; code 0 seulement si tout est conforme.
# Prérequis : comme test-db.sh (psql superutilisateur, rôles créés par bootstrap.sql).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/s1-attachment-refs-mutation-selftest.txt"
TPL=foret_s1r_mut_tpl
RUN=foret_s1r_mut_run
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_s1_attachment_refs.test.sql"
MIG33="$DBDIR/migrations/0033_attachment_reference_scope.sql"
{
  echo "Auto-contrôle 5D-S1 références aux pièces (0033) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"
  echo "0033 : $(sha256sum "$MIG33" | cut -d' ' -f1)"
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
  case "$f" in *step5d_s1_attachment_refs*) continue;; esac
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
definer() {  # $1 = nom, $2 = fonction : retour au mode SECURITY DEFINER (état antérieur à 0030)
  printf 'SET ROLE foret_owner;\nALTER FUNCTION %s SECURITY DEFINER;\nRESET ROLE;\n' "$2" > "$WORK/$1.sql"
}
orig() {  # $1 = nom, $2 = migration historique, $3 = début exact de la définition : réintroduction exacte
  { echo 'SET ROLE foret_owner;'; sed -n "/^CREATE FUNCTION $3/,/^END \\\$\\\$;/p" "$2" | sed '1s/^CREATE FUNCTION/CREATE OR REPLACE FUNCTION/'; echo 'RESET ROLE;'; } > "$WORK/$1.sql"
}
mk Z00_without_0033 <<'SQL'
DO $$ DECLARE r record; BEGIN
  FOR r IN SELECT tgname, tgrelid::regclass AS t FROM pg_trigger WHERE tgfoid = 'core.guard_attachment_reference()'::regprocedure LOOP
    EXECUTE format('DROP TRIGGER %I ON %s', r.tgname, r.t);
  END LOOP;
END $$;
DROP FUNCTION core.guard_attachment_reference();
SQL
fn_mut Z01_managers_exempted 'core.guard_attachment_reference()' "IF current_user <> 'foret_app' OR a IS NULL THEN" "IF current_user <> 'foret_app' OR a IS NULL OR coalesce(app.can_manage(), false) THEN"
fn_mut Z02_scope_ignored 'core.guard_attachment_reference()' '  IF NOT writable THEN' '  IF false THEN'
fn_mut Z03_org_write_without_can_write 'core.guard_attachment_reference()' ' AND coalesce(app.can_write(), false);' ';'
fn_mut Z04_property_write_org_only 'core.guard_attachment_reference()' "
                AND coalesce(app.can_access_property((r ->> 'property_id')::uuid, 'write'), false);" ';'
fn_mut Z05_unchanged_value_checked 'core.guard_attachment_reference()' "  IF TG_OP = 'UPDATE' AND a IS NOT DISTINCT FROM" '  IF false AND a IS NOT DISTINCT FROM'
definer Z06_guard_definer 'core.guard_attachment_reference()'
fn_mut Z07_errcode_42501 'core.guard_attachment_reference()' "USING ERRCODE = '23503'" "USING ERRCODE = '42501'"
mk Z08_guard_before_batch_guard <<'SQL'
ALTER TRIGGER import_batch_zz_attachment_scope ON inv.import_batch RENAME TO import_batch_a_attachment_scope;
SQL
mk Z09_insert_only <<'SQL'
DROP TRIGGER property_commitment_zz_attachment_scope ON core.property_commitment;
CREATE TRIGGER property_commitment_zz_attachment_scope BEFORE INSERT ON core.property_commitment
  FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_reference('attachment_id', 'property_write');
SQL
mk Z10_plot_revision_guard_dropped <<'SQL'
DROP TRIGGER plot_revision_zz_attachment_scope ON inv.plot_revision;
SQL
mk Z11_geo_import_property_scope <<'SQL'
DROP TRIGGER geo_import_zz_attachment_scope ON core.geo_import;
CREATE TRIGGER geo_import_zz_attachment_scope BEFORE INSERT OR UPDATE OF original_attachment_id ON core.geo_import
  FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_reference('original_attachment_id', 'property_write');
SQL
mk Z12_guard_disabled <<'SQL'
ALTER TABLE core.declared_stand_description DISABLE TRIGGER declared_stand_description_zz_attachment_scope;
SQL
mk Z13_wrong_column <<'SQL'
DROP TRIGGER data_provenance_zz_attachment_scope ON core.data_provenance;
CREATE TRIGGER data_provenance_zz_attachment_scope BEFORE INSERT OR UPDATE OF source_attachment_id ON core.data_provenance
  FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_reference('attachment_id', 'property_write');
SQL

CASES="Z00_without_0033;^S1R-(S01|S02|I2-.|U1-[1-6]|M2-.|M3-.)$
Z01_managers_exempted;^S1R-(M2-.|M3-.)$
Z02_scope_ignored;^S1R-(I3-.|D1-.|B1-.)$
Z03_org_write_without_can_write;^S1R-D1-1$
Z04_property_write_org_only;^S1R-(I3-.|D1-[2-8])$
Z05_unchanged_value_checked;^S1R-K1-.$
Z06_guard_definer;^S1R-(S01|I2-.|U1-.)$
Z07_errcode_42501;^S1R-(I2-.|M2-.)$
Z08_guard_before_batch_guard;^S1R-(S02|U1-7)$
Z09_insert_only;^S1R-(S01|U1-2|M3-2)$
Z10_plot_revision_guard_dropped;^S1R-(S01|S02|I2-8|M2-8)$
Z11_geo_import_property_scope;^S1R-(I2-1|U1-1)$
Z12_guard_disabled;^S1R-(S01|I2-5)$
Z13_wrong_column;^S1R-I2-3$"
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
  echo "AUTO-CONTRÔLE 5D-S1 RÉFÉRENCES AUX PIÈCES (0033) : PASS (témoin 100 % PASS, $NCASES/$NCASES mutations détectées, contre-épreuve Z00 comprise)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE 5D-S1 RÉFÉRENCES AUX PIÈCES (0033) : FAIL" | tee -a "$REPORT"; exit 1
fi
