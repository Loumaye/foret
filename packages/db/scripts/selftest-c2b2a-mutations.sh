#!/usr/bin/env bash
# Auto-contrôle par mutations (5D-C2b2a) : prouve que les tests C2b2a détectent la suppression de chaque garde de 0024.
# Construit sur le modèle de selftest-c2a-mutations.sh (5D-C2a), qui n'est pas modifié. Aucune partie spatiale.
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_c2b2a_mut_*) créées puis supprimées ici ; la base de test
# principale (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
#   1. gabarit : migrations + harnais + tests existants (rls, identité, step* sauf step5d_c2b2a) ;
#   2. témoin : copie non mutée → tous les contrôles C2b2a doivent être PASS (sinon l'auto-contrôle est invalide) ;
#   3. pour chaque mutation : copie du gabarit, mutation, tests C2b2a ; la mutation est DÉTECTÉE si au moins un des
#      contrôles ciblés est FAIL ou n'a pas pu s'exécuter (arrêt du fichier).
# Résultat : docs/phase-a/results/c2b2a-mutation-selftest.txt ; code de sortie 0 seulement si témoin 100 % PASS
# et toutes les mutations détectées.
# Prérequis : comme test-db.sh (psql superutilisateur, rôles créés par bootstrap.sql).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/c2b2a-mutation-selftest.txt"
TPL=foret_c2b2a_mut_tpl
RUN=foret_c2b2a_mut_run
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_c2b2a_safe_pedo_references.test.sql"
{
  echo "Auto-contrôle par mutations 5D-C2b2a — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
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
  case "$f" in *step5d_c2b2a_*) continue;; esac
  psql -X -q -v ON_ERROR_STOP=1 -d $TPL -f "$f" > /dev/null 2> "$WORK/pre.notices" || { echo "Gabarit : $f en échec" | tee -a "$REPORT"; exit 1; }
done

# Exécute les tests C2b2a sur une copie fraîche du gabarit après la mutation $2.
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

# 2. Témoin
run_case temoin ""
TOTAL=$(verdicts temoin | wc -l); FAILS=$(verdicts temoin | grep -c ' FAIL$')
echo "Témoin (aucune mutation) : $TOTAL contrôles, FAIL $FAILS, fin du fichier : code $(cat "$WORK/temoin.rc")" | tee -a "$REPORT"
BASE_OK=1
if [ "$FAILS" != "0" ] || [ "$(cat "$WORK/temoin.rc")" != "0" ] || [ "$TOTAL" = "0" ]; then BASE_OK=0; verdicts temoin | grep ' FAIL$' >> "$REPORT"; fi
echo >> "$REPORT"

# 3. Mutations (une par garde ; chacune doit être détectée par au moins un contrôle ciblé)
mk() { cat > "$WORK/$1.sql"; }
# Remplacement contrôlé dans le corps d'une fonction : échoue si le motif n'est pas trouvé (mutation non appliquée).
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
ENGINE='core.wetland_soil_criterion_2008(text,numeric,numeric,text,numeric,text,numeric,text,text,numeric)'
mk M01_21_units_accepted <<'SQL'
DELETE FROM ref.unit WHERE code = 'g_cm3';
SQL
mk M02_g_cm3_wrong_dimension <<'SQL'
UPDATE ref.unit SET kind = 'ratio', is_canonical = false, factor_to_canonical = 1 WHERE code = 'g_cm3';
SQL
mk M03_organic_invalid_thickness <<'SQL'
ALTER TABLE core.soil_organic_horizon DROP CONSTRAINT soil_organic_horizon_thickness_value_check;
SQL
mk M04_organic_rewritten <<'SQL'
DROP TRIGGER soil_organic_horizon_guard ON core.soil_organic_horizon;
GRANT UPDATE ON core.soil_organic_horizon TO foret_app;
SQL
fn_mut M05_cross_org_accepted 'core.before_soil_organic_horizon()' "IF parent.id IS NULL OR parent.property_id <> NEW.property_id OR parent.organization_id <> NEW.organization_id THEN" "IF parent.id IS NULL THEN"
echo "ALTER TABLE core.soil_organic_horizon DROP CONSTRAINT soil_organic_horizon_soil_observation_id_property_id_fkey, DROP CONSTRAINT soil_organic_horizon_management_unit_version_id_property_i_fkey;" >> "$WORK/M05_cross_org_accepted.sql"
mk M06_rls_leak <<'SQL'
CREATE POLICY c2b2a_mut_leak ON core.soil_organic_horizon FOR SELECT TO foret_app USING (true);
SQL
mk M07_humus_deduced <<'SQL'
-- Forme d'humus déduite automatiquement de la présence d'une couche (interdit).
ALTER TABLE core.soil_organic_horizon ADD COLUMN humus_form_auto text
  GENERATED ALWAYS AS (CASE normalized_code WHEN 'OH' THEN 'MOR' WHEN 'OF' THEN 'MODER' ELSE 'MULL' END) STORED;
SQL
fn_mut M08_missing_as_negative "$ENGINE" "ELSIF 'U' IN (h, vi, v, iv) THEN" "ELSIF false THEN"
fn_mut M09_threshold_inclusive "$ENGINE" "ELSIF p_redoxic_top >= 25 THEN v := 'F';" "ELSIF p_redoxic_top > 25 THEN v := 'F';"
mk M10_hydromorphy_merged <<'SQL'
-- Critère réglementaire rendu utilisable comme interprétation pédologique.
ALTER TABLE ref.pedo_method_version DISABLE TRIGGER pedo_method_version_guard;
UPDATE ref.pedo_method_version SET produces = array_append(produces, 'WETLAND_REGULATORY_ASSESSMENT') WHERE method_code = 'wetland_soil_criterion_arrete_2008';
ALTER TABLE ref.pedo_method_version ENABLE TRIGGER pedo_method_version_guard;
SQL
mk M11_global_wetland_verdict <<'SQL'
ALTER TABLE core.wetland_soil_criterion_assessment ADD COLUMN is_wetland boolean;
SQL
mk M12_d19_executable <<'SQL'
ALTER TABLE ref.pedo_method_version DISABLE TRIGGER pedo_method_version_guard;
UPDATE ref.pedo_method_version SET content_status = 'SPECIFICATION_LOADED', specification = specification || '{"sum_tolerance": 2}' WHERE method_code = 'texture_class_aisne_jamagne_15';
ALTER TABLE ref.pedo_method_version ENABLE TRIGGER pedo_method_version_guard;
SQL
mk M13_bruand_executed <<'SQL'
ALTER TABLE ref.pedo_method_version DISABLE TRIGGER pedo_method_version_guard;
UPDATE ref.pedo_method_version SET content_status = 'SPECIFICATION_LOADED' WHERE method_code = 'ru_bruand_2004_texture_horizon';
ALTER TABLE ref.pedo_method_version ENABLE TRIGGER pedo_method_version_guard;
SQL
mk M14_bruand_table_loaded <<'SQL'
ALTER TABLE ref.pedo_method_version DISABLE TRIGGER pedo_method_version_guard;
UPDATE ref.pedo_method_version SET specification = specification || '{"table": [{"class": "LA", "horizon": "A", "theta_1_5": 0}]}' WHERE method_code = 'ru_bruand_2004_texture_horizon_bulk_density';
ALTER TABLE ref.pedo_method_version ENABLE TRIGGER pedo_method_version_guard;
SQL
fn_mut M15_client_result_kept 'core.before_wetland_soil_criterion()' "NEW.result_status := res.result_status;" "NEW.result_status := coalesce(NEW.result_status, res.result_status);"
fn_mut M16_boundary_80_120_forced "$ENGINE" "ELSIF p_reductic_top = 80 OR p_reductic_top = 120 THEN d := 'E';" "ELSIF p_reductic_top = 80 OR p_reductic_top = 120 THEN d := 'T';"
fn_mut M17_special_context_ignored "$ENGINE" "ELSIF p_special_context = 'NO' THEN" "ELSIF true THEN"
fn_mut M18_wetland_not_adopted 'core.before_wetland_soil_criterion()' "IF NOT core.pedo_method_is_adopted(NEW.organization_id, m.id) THEN" "IF false THEN"
fn_mut M19_depth_from_client 'core.before_wetland_soil_criterion()' "NEW.observed_depth_cm := CASE WHEN src.observed_depth_status" "NEW.observed_depth_cm := CASE WHEN NEW.observed_depth_cm IS NOT NULL THEN NEW.observed_depth_cm WHEN src.observed_depth_status"

# nom ; contrôles ciblés (expression rationnelle sur l'identifiant)
CASES="M01_21_units_accepted;^(C2B2A-U01|C2B2A-U02)$
M02_g_cm3_wrong_dimension;^(C2B2A-U01|C2B2A-U02)$
M03_organic_invalid_thickness;^(C2B2A-O04|C2B2A-O05)$
M04_organic_rewritten;^(C2B2A-O20|C2B2A-L07)$
M05_cross_org_accepted;^C2B2A-O14$
M06_rls_leak;^C2B2A-L03$
M07_humus_deduced;^C2B2A-O15$
M08_missing_as_negative;^(C2B2A-F17|C2B2A-F18|C2B2A-F19|C2B2A-F24|C2B2A-W03)$
M09_threshold_inclusive;^C2B2A-F02$
M10_hydromorphy_merged;^C2B2A-W13$
M11_global_wetland_verdict;^C2B2A-W00d$
M12_d19_executable;^C2B2A-M01$
M13_bruand_executed;^C2B2A-M02$
M14_bruand_table_loaded;^C2B2A-M02$
M15_client_result_kept;^C2B2A-W02$
M16_boundary_80_120_forced;^(C2B2A-F07|C2B2A-F08|C2B2A-W04)$
M17_special_context_ignored;^(C2B2A-F20|C2B2A-F21)$
M18_wetland_not_adopted;^(C2B2A-W01|C2B2A-L05)$
M19_depth_from_client;^C2B2A-W02$"

ALL_DETECTED=1
printf '%-36s %-10s %s\n' "Mutation" "Résultat" "Contrôles ciblés (verdict)" >> "$REPORT"
while IFS=';' read -r name targets; do
  if ! run_case "$name" "$WORK/$name.sql"; then
    printf '%-36s %-10s %s\n' "$name" "ERREUR" "mutation non appliquée : $(tail -2 "$WORK/$name.mutation.log" | tr '\n' ' ')" | tee -a "$REPORT"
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
  printf '%-36s %-10s %s\n' "$name" "$res" "$detail" | tee -a "$REPORT"
done <<< "$CASES"

echo >> "$REPORT"
if [ "$BASE_OK" = "1" ] && [ "$ALL_DETECTED" = "1" ]; then
  echo "AUTO-CONTRÔLE C2b2a : PASS (témoin 100 % PASS, 19/19 mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE C2b2a : FAIL" | tee -a "$REPORT"; exit 1
fi
