#!/usr/bin/env bash
# Auto-contrôle par mutations 5D-C2b2b (0026, paramètres explicites des calculs et empreinte du calcul).
# Construit sur le modèle de selftest-d1-16-mutations.sh (non modifié). Aucune partie spatiale.
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_c2bb_mut_*) créées puis supprimées ici ; la base de test
# principale (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
# Gabarit = migrations + harnais + tests existants (rls, identité, step* sauf step5d_c2b2b) ; témoin non muté → tous les
# contrôles C2BB PASS ; chaque mutation (suppression ou affaiblissement d'une garde de 0026) doit produire au moins un
# FAIL parmi les contrôles ciblés.
# Résultat : docs/phase-a/results/c2b2b-mutation-selftest.txt ; code 0 seulement si tout est conforme.
# Prérequis : comme test-db.sh (psql superutilisateur, rôles créés par bootstrap.sql).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/c2b2b-mutation-selftest.txt"
TPL=foret_c2bb_mut_tpl
RUN=foret_c2bb_mut_run
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_c2b2b_calculation_parameters.test.sql"
MIG26="$DBDIR/migrations/0026_pedo_calculation_parameters.sql"
{
  echo "Auto-contrôle 5D-C2b2b (0026) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"
  echo "0026 : $(sha256sum "$MIG26" | cut -d' ' -f1)"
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
  case "$f" in *step5d_c2b2b_*) continue;; esac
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
FM='ref.check_pedo_method_parameters()'
FR='core.check_pedo_run_parameters()'
FC='core.freeze_pedo_calculation_context()'
mk N01_method_decl_trigger_dropped <<'SQL'
DROP TRIGGER pedo_method_version_parameters ON ref.pedo_method_version;
SQL
# Valeur par défaut acceptée : garde explicite ET liste des clés autorisées affaiblies (double protection).
fn_mut N02_default_accepted "$FM" "IF d ? 'default' THEN" "IF false THEN"
fn_mut N02_default_accepted "$FM" "x NOT IN ('required', 'allowed', 'description')" "x NOT IN ('required', 'allowed', 'description', 'default')"
fn_mut N03_allowed_unchecked "$FM" "RAISE EXCEPTION 'ref.pedo_method_version : paramètre % : « allowed »" "RAISE NOTICE 'ref.pedo_method_version : paramètre % : « allowed »"
mk N04_run_trigger_dropped <<'SQL'
DROP TRIGGER pedo_calculation_run_c_parameters ON core.pedo_calculation_run;
SQL
fn_mut N05_required_not_enforced "$FR" "IF NOT NEW.parameters ? k THEN" "IF false THEN"
fn_mut N06_undeclared_accepted "$FR" "IF NOT decl ? k THEN" "IF false THEN"
fn_mut N07_value_unchecked "$FR" "IF jsonb_typeof(v) <> 'string' OR NOT (decl -> k -> 'allowed') @> jsonb_build_array(v) THEN" "IF false THEN"
fn_mut N08_implicit_default "$FR" "      IF NOT NEW.parameters ? k THEN" "      IF NOT NEW.parameters ? k THEN NEW.parameters := NEW.parameters || jsonb_build_object(k, decl -> k -> 'allowed' -> 0); END IF; IF false THEN"
fn_mut N09_required_even_metadata_only "$FR" "IF m.content_status = 'SPECIFICATION_LOADED' THEN" "IF true THEN"
mk N10_context_trigger_dropped <<'SQL'
DROP TRIGGER pedo_calculated_value_c_context ON core.pedo_calculated_value;
SQL
fn_mut N11_client_context_kept "$FC" "IF NEW.calculation_context IS NOT NULL OR NEW.calculation_fingerprint IS NOT NULL THEN" "IF false THEN"
fn_mut N12_fingerprint_without_parameters "$FC" "'inputs_hash', NEW.inputs_hash, 'context', ctx)" "'inputs_hash', NEW.inputs_hash, 'context', ctx - 'parameters')"
fn_mut N13_correction_param_change "$FC" "IF old_ctx IS NOT NULL AND (old_ctx -> 'parameters') IS DISTINCT FROM r.parameters THEN" "IF false THEN"
fn_mut N14_profile_mixing "$FC" "IF bad > 0 THEN" "IF false THEN"
mk N15_definer <<'SQL'
ALTER FUNCTION core.freeze_pedo_calculation_context() SECURITY DEFINER;
SQL
mk N16_bruand_param_declared <<'SQL'
-- Paramètre fc_potential « déclaré » sur Bruand actuel par contournement de la garde d'immuabilité.
ALTER TABLE ref.pedo_method_version DISABLE TRIGGER pedo_method_version_guard;
UPDATE ref.pedo_method_version SET specification = specification || '{"parameters": {"fc_potential": {"required": true, "allowed": ["THETA_1_5_TEST"]}}}'
 WHERE method_code = 'ru_bruand_2004_texture_horizon';
ALTER TABLE ref.pedo_method_version ENABLE TRIGGER pedo_method_version_guard;
SQL

CASES="N01_method_decl_trigger_dropped;^C2BB-(S03|M0[2-9]|M03b|M10)$
N02_default_accepted;^C2BB-M02$
N03_allowed_unchecked;^C2BB-(M04|M05|M10)$
N04_run_trigger_dropped;^C2BB-(S03|P0[1-9]|P10)$
N05_required_not_enforced;^C2BB-P01$
N06_undeclared_accepted;^C2BB-(P04|P08|P10)$
N07_value_unchecked;^C2BB-(P03|P05|P07)$
N08_implicit_default;^C2BB-P01$
N09_required_even_metadata_only;^C2BB-P06$
N10_context_trigger_dropped;^C2BB-(S03|V0[1-6]|V1[0-3]|V10b)$
N11_client_context_kept;^C2BB-(V03|V04)$
N12_fingerprint_without_parameters;^C2BB-(V02|V05)$
N13_correction_param_change;^C2BB-V09$
N14_profile_mixing;^C2BB-V11$
N15_definer;^C2BB-S03$
N16_bruand_param_declared;^C2BB-(S02|P10)$"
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
  echo "AUTO-CONTRÔLE C2b2b (0026) : PASS (témoin 100 % PASS, $NCASES/$NCASES mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE C2b2b (0026) : FAIL" | tee -a "$REPORT"; exit 1
fi
