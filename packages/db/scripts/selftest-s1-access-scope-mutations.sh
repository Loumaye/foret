#!/usr/bin/env bash
# Auto-contrôle par mutations du lot 5D-S1 (0030, 0031, 0032 : sécurité transversale des accès inter-organisations).
# Construit sur le modèle de selftest-c2e-attachment-scope-mutations.sh (non modifié). Aucune partie spatiale. Lance
# ensuite le contrôle de concurrence step5d_s1_concurrency.sh (aucune attente sur un verrou hors portée).
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_s1_mut_*) créées puis supprimées ici ; la base de test principale
# (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
# Gabarit = migrations + harnais + tests existants (rls, identité, step* sauf step5d_s1) ; témoin non muté → tous les
# contrôles S1 PASS ; chaque mutation (réintroduction exacte d'une fonction historique, fonction rendue SECURITY DEFINER,
# garde supprimée ou affaiblie, politique de lecture élargie, inventaire des fonctions SECURITY DEFINER applicatives
# modifié — Z22 à Z25, ajoutés après la première exécution Docker) doit produire au moins un FAIL parmi les contrôles ciblés.
# Résultat : docs/phase-a/results/s1-access-scope-mutation-selftest.txt ; code 0 seulement si tout est conforme.
# Prérequis : comme test-db.sh (psql superutilisateur, rôles créés par bootstrap.sql).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/s1-access-scope-mutation-selftest.txt"
TPL=foret_s1_mut_tpl
RUN=foret_s1_mut_run
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_s1_access_scope.test.sql"
MIG30="$DBDIR/migrations/0030_corpus_access_scope.sql"
MIG31="$DBDIR/migrations/0031_record_access_scope.sql"
MIG32="$DBDIR/migrations/0032_attachment_link_visibility.sql"
{
  echo "Auto-contrôle 5D-S1 (0030 → 0032) — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"
  echo "0030 : $(sha256sum "$MIG30" | cut -d' ' -f1) ; 0031 : $(sha256sum "$MIG31" | cut -d' ' -f1) ; 0032 : $(sha256sum "$MIG32" | cut -d' ' -f1)"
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
  case "$f" in *step5d_s1_*) continue;; esac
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
definer Z01_content_document_definer 'corpus.content_document(uuid)'
definer Z02_document_key_definer 'corpus.document_key(uuid)'
definer Z03_content_citation_definer 'corpus.content_citation(uuid)'
definer Z04_content_rule_version_definer 'corpus.content_rule_version(uuid)'
definer Z05_activation_check_definer 'corpus.activation_check_document(uuid)'
definer Z06_policy_for_definer 'corpus.policy_for(uuid)'
definer Z07_condition_operand_definer 'corpus.condition_operand(jsonb, uuid, text)'
definer Z08_rule_territory_definer 'corpus.rule_territory_applies(uuid, uuid[], date)'
definer Z09_exception_scope_definer 'corpus.check_exception_scope(uuid, uuid)'
orig Z10_original_0015_review "$DBDIR/migrations/0015_corpus_sources.sql" 'corpus\.review(p_kind text'
mk Z11_citation_guard_dropped <<'SQL'
DROP TRIGGER citation_a_access ON corpus.citation;
SQL
mk Z12_document_guard_dropped <<'SQL'
DROP TRIGGER source_document_a_access ON corpus.source_document;
SQL
mk Z13_stand_guard_dropped <<'SQL'
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['stand_state', 'stand_composition_entry', 'stand_regeneration_observation', 'stand_health_observation',
                           'stand_quality_observation', 'stand_observation', 'stand_deadwood_observation', 'crop_tree_event'] LOOP
    EXECUTE format('DROP TRIGGER %1$s_a_access ON inv.%1$I', t);
  END LOOP;
END $$;
SQL
orig Z14_original_0021_stand_record "$DBDIR/migrations/0021_stand_observations.sql" 'inv\.before_stand_record() RETURNS trigger'
mk Z15_source_guard_dropped <<'SQL'
DROP TRIGGER stand_state_a_source ON inv.stand_state;
DROP TRIGGER soil_observation_a_source ON core.soil_observation;
DROP TRIGGER soil_measurement_a_source ON core.soil_measurement;
DROP TRIGGER site_topography_observation_a_source ON core.site_topography_observation;
SQL
fn_mut Z16_source_guard_skips_writers 'core.guard_source_attachment()' 'AND NOT coalesce(app.can_manage(), false)' 'AND NOT coalesce(app.can_write(), false)'
orig Z17_original_0020_mu_version "$DBDIR/migrations/0020_mu_versions_visits.sql" 'core\.before_mu_version() RETURNS trigger'
mk Z18_mu_guard_dropped <<'SQL'
DROP TRIGGER management_unit_version_a_access ON core.management_unit_version;
SQL
mk Z19_link_read_org_only <<'SQL'
SET ROLE foret_owner;
DROP POLICY tenant_read ON core.attachment_link;
CREATE POLICY tenant_read ON core.attachment_link FOR SELECT TO foret_app USING (organization_id = app.current_org_id());
RESET ROLE;
SQL
fn_mut Z20_link_entity_always_visible 'core.attachment_link_entity_visible(text, uuid)' '  RETURN visible;' '  RETURN true;'
definer Z21_stand_guard_definer 'inv.guard_stand_write_scope()'
# Inventaire des fonctions SECURITY DEFINER applicatives (S1-S02, correctif après la première exécution Docker).
mk Z22_new_app_definer <<'SQL'
SET ROLE foret_owner;
CREATE FUNCTION core.s1_mutation_probe() RETURNS integer LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog AS 'SELECT 1';
RESET ROLE;
SQL
mk Z23_definer_swap_same_count <<'SQL'
SET ROLE foret_owner;
ALTER FUNCTION corpus.grant_platform_capability(uuid, text, text) SECURITY INVOKER;
ALTER FUNCTION core.forbid_attachment_organization_change() SECURITY DEFINER;
RESET ROLE;
SQL
mk Z24_spatial_inventory_mismatch <<'SQL'
-- Avec PostGIS (0020s appliquée) : la fonction spatiale perd SECURITY DEFINER ; sans PostGIS : une fonction privilégiée
-- de même nom apparaît alors que 0020s n'est pas appliquée. Dans les deux cas l'inventaire spatial n'est plus conforme.
DO $$ BEGIN
  IF EXISTS (SELECT 1 FROM meta.schema_migration WHERE version = '0020s_mu_versions_spatial' AND status = 'APPLIED') THEN
    EXECUTE 'ALTER FUNCTION core.check_mu_version_geo_feature() SECURITY INVOKER';
  ELSE
    EXECUTE $f$CREATE FUNCTION core.check_mu_version_geo_feature() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER
                SET search_path = pg_catalog, pg_temp AS 'BEGIN RETURN NEW; END'$f$;
  END IF;
END $$;
SQL
mk Z25_definer_hidden_in_extension <<'SQL'
-- Une fonction privilégiée d'un schéma applicatif rattachée à une extension reste comptée (pas de masquage).
CREATE FUNCTION core.s1_mutation_hidden() RETURNS integer LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog AS 'SELECT 1';
ALTER EXTENSION citext ADD FUNCTION core.s1_mutation_hidden();
SQL

CASES="Z01_content_document_definer;^S1-(S02|C01)$
Z02_document_key_definer;^S1-(S02|C01)$
Z03_content_citation_definer;^S1-(S02|C03)$
Z04_content_rule_version_definer;^S1-(S02|C03)$
Z05_activation_check_definer;^S1-(S02|C04)$
Z06_policy_for_definer;^S1-(S02|C05)$
Z07_condition_operand_definer;^S1-(S02|C06)$
Z08_rule_territory_definer;^S1-(S02|C07)$
Z09_exception_scope_definer;^S1-(S02|C08)$
Z10_original_0015_review;^S1-R01$
Z11_citation_guard_dropped;^S1-(S03|W01)$
Z12_document_guard_dropped;^S1-(S03|W03)$
Z13_stand_guard_dropped;^S1-(S03|I07)$
Z14_original_0021_stand_record;^S1-(I01|I03|I06)$
Z15_source_guard_dropped;^S1-(S03|I05|SA01|N01)$
Z16_source_guard_skips_writers;^S1-(I05|SA01|N01)$
Z17_original_0020_mu_version;^S1-U01$
Z18_mu_guard_dropped;^S1-(S03|U02)$
Z19_link_read_org_only;^S1-(S04|L01|L03)$
Z20_link_entity_always_visible;^S1-(L01|L03)$
Z21_stand_guard_definer;^S1-(S03|I07)$
Z22_new_app_definer;^S1-S02$
Z23_definer_swap_same_count;^S1-S02$
Z24_spatial_inventory_mismatch;^S1-S02$
Z25_definer_hidden_in_extension;^S1-S02$"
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
bash "$DBDIR/test/step5d_s1_concurrency.sh" > "$WORK/concurrency.txt" 2>&1 || CONC=1
cat "$WORK/concurrency.txt" | tee -a "$REPORT"
echo >> "$REPORT"
if [ "$BASE_OK" = "1" ] && [ "$ALL_DETECTED" = "1" ] && [ "$CONC" = "0" ]; then
  echo "AUTO-CONTRÔLE 5D-S1 (0030 → 0032) : PASS (témoin 100 % PASS, $NCASES/$NCASES mutations détectées ; concurrence 5/5)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE 5D-S1 (0030 → 0032) : FAIL" | tee -a "$REPORT"; exit 1
fi
