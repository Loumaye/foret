#!/usr/bin/env bash
# Auto-contrôle 5D-D1-16 (0025, durcissement des références vers core.attachment).
# Construit sur le modèle de selftest-c2b2a-mutations.sh (non modifié). Aucune partie spatiale.
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_d116_mut_*) créées puis supprimées ici ; la base de test
# principale (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
#   A. Mutations : gabarit = migrations + harnais + tests existants (rls, identité, step* sauf step5d_d1_16) ;
#      témoin non muté → tous les contrôles D116 PASS ; pour chaque mutation (suppression ou affaiblissement d'une
#      protection de 0025), les tests D116 doivent produire au moins un FAIL parmi les contrôles ciblés.
#   B. Contrôle préalable de 0025 : sur une base migrée jusqu'à 0024 contenant une référence incohérente, l'application
#      de 0025 doit échouer (23503, rapport détaillé), sans aucune contrainte posée ni donnée modifiée ; sur une base
#      cohérente, elle doit réussir.
#   C. Concurrence : pendant l'application de 0025 (transaction ouverte), une écriture concurrente sur une table
#      référente est bloquée (verrou) ; après validation, la même écriture incohérente est refusée.
# Résultat : docs/phase-a/results/d1-16-mutation-selftest.txt ; code 0 seulement si tout est conforme.
# Prérequis : comme test-db.sh (psql superutilisateur, rôles créés par bootstrap.sql).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/d1-16-mutation-selftest.txt"
TPL=foret_d116_mut_tpl
RUN=foret_d116_mut_run
PRE=foret_d116_mut_pre
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN" "$PRE"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN"|"$PRE") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_d1_16_attachment_hardening.test.sql"
MIG25="$DBDIR/migrations/0025_attachment_fk_hardening.sql"
{
  echo "Auto-contrôle 5D-D1-16 — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"
  echo "0025 : $(sha256sum "$MIG25" | cut -d' ' -f1)"
  echo "Bases jetables : $TPL (gabarit), $RUN (exécution), $PRE (contrôle préalable) ; base principale non utilisée : $MAIN"
  echo
} > "$REPORT"

# ---------------------------------------------------------------------------------------------------------------------
# A. Mutations
# ---------------------------------------------------------------------------------------------------------------------
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $TPL" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $TPL OWNER foret_owner" >/dev/null
FORET_DB=$TPL bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "Gabarit : migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $TPL -f "$DBDIR/test/harness.sql" >/dev/null
for f in "$DBDIR/test/rls_audit.test.sql" "$DBDIR/test/identity_species.test.sql" "$DBDIR"/test/step[0-9]*_*.test.sql; do
  case "$f" in *step5d_d1_16_*) continue;; esac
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
echo "A. Témoin (aucune mutation) : $TOTAL contrôles, FAIL $FAILS, fin du fichier : code $(cat "$WORK/temoin.rc")" | tee -a "$REPORT"
BASE_OK=1
if [ "$FAILS" != "0" ] || [ "$(cat "$WORK/temoin.rc")" != "0" ] || [ "$TOTAL" = "0" ]; then BASE_OK=0; verdicts temoin | grep ' FAIL$' >> "$REPORT"; fi
echo >> "$REPORT"

mk() { cat > "$WORK/$1.sql"; }
drop_fk() {  # $1 = nom de mutation, $2 = table, $3 = contrainte
  echo "ALTER TABLE $2 DROP CONSTRAINT $3;" > "$WORK/$1.sql"
}
drop_fk M01_link_fk_dropped core.attachment_link attachment_link_attachment_same_org_fkey
drop_fk M02_geo_import_fk_dropped core.geo_import geo_import_original_attachment_same_org_fkey
drop_fk M03_commitment_fk_dropped core.property_commitment property_commitment_attachment_same_org_fkey
drop_fk M04_provenance_fk_dropped core.data_provenance data_provenance_source_attachment_same_org_fkey
drop_fk M05_finding_fk_dropped core.reconstruction_finding reconstruction_finding_source_attachment_same_org_fkey
drop_fk M06_declared_fk_dropped core.declared_stand_description declared_stand_description_source_attachment_same_org_fkey
drop_fk M07_campaign_fk_dropped inv.inventory_campaign inventory_campaign_source_attachment_same_org_fkey
drop_fk M08_batch_fk_dropped inv.import_batch import_batch_source_attachment_same_org_fkey
drop_fk M09_plot_revision_fk_dropped inv.plot_revision plot_revision_source_attachment_same_org_fkey
drop_fk M11_stand_state_fk_dropped inv.stand_state stand_state_source_attachment_same_org_fkey
drop_fk M12_soil_obs_fk_dropped core.soil_observation soil_observation_source_attachment_same_org_fkey
drop_fk M13_soil_measure_fk_dropped core.soil_measurement soil_measurement_source_attachment_same_org_fkey
drop_fk M14_topography_fk_dropped core.site_topography_observation site_topography_observation_source_attachment_same_org_fkey
drop_fk M15_export_fk_dropped gov.data_export data_export_attachment_same_org_fkey
mk M16_org_guard_dropped <<'SQL'
DROP TRIGGER attachment_organization_immutable ON core.attachment;
SQL
mk M17_org_guard_weakened <<'SQL'
-- Garde présente et active mais sans effet.
CREATE OR REPLACE FUNCTION core.forbid_attachment_organization_change() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$ BEGIN RETURN NEW; END $$;
SQL
mk M18_provenance_fk_deferred <<'SQL'
ALTER TABLE core.data_provenance ALTER CONSTRAINT data_provenance_source_attachment_same_org_fkey DEFERRABLE INITIALLY DEFERRED;
SQL
mk M19_link_fk_cascade <<'SQL'
-- Affaiblissement : transfert d'organisation propagé au lieu d'être refusé.
ALTER TABLE core.attachment_link DROP CONSTRAINT attachment_link_attachment_same_org_fkey;
ALTER TABLE core.attachment_link ADD CONSTRAINT attachment_link_attachment_same_org_fkey
  FOREIGN KEY (attachment_id, organization_id) REFERENCES core.attachment (id, organization_id) ON UPDATE CASCADE;
SQL
mk M20_export_fk_not_valid <<'SQL'
ALTER TABLE gov.data_export DROP CONSTRAINT data_export_attachment_same_org_fkey;
ALTER TABLE gov.data_export ADD CONSTRAINT data_export_attachment_same_org_fkey
  FOREIGN KEY (attachment_id, organization_id) REFERENCES core.attachment (id, organization_id) NOT VALID;
SQL
mk M21_target_unique_dropped <<'SQL'
ALTER TABLE core.attachment DROP CONSTRAINT attachment_id_organization_key CASCADE;
SQL
mk M22_measure_fk_id_only <<'SQL'
-- Affaiblissement : la clé ne porte plus que sur l'identifiant (retour à la situation antérieure).
ALTER TABLE core.soil_measurement DROP CONSTRAINT soil_measurement_source_attachment_same_org_fkey;
ALTER TABLE core.soil_measurement ADD CONSTRAINT soil_measurement_source_attachment_same_org_fkey
  FOREIGN KEY (source_attachment_id) REFERENCES core.attachment (id);
SQL
mk M23_definer_function <<'SQL'
-- Fonction rendue SECURITY DEFINER sans nécessité.
ALTER FUNCTION core.forbid_attachment_organization_change() SECURITY DEFINER;
SQL

# nom ; contrôles ciblés (expression rationnelle sur l'identifiant)
CASES="M01_link_fk_dropped;^D116-(R01-S|S03)$
M02_geo_import_fk_dropped;^D116-(R02-S|R02-I2|R02-U1|O05)$
M03_commitment_fk_dropped;^D116-(R03-S|R03-I2|R03-U1)$
M04_provenance_fk_dropped;^D116-(R04-S|R04-I2|R04-I3|R04-U1|R04-L3|O07)$
M05_finding_fk_dropped;^D116-(R05-S|R05-I2|R05-U1)$
M06_declared_fk_dropped;^D116-(R06-S|R06-I2|R06-U1)$
M07_campaign_fk_dropped;^D116-(R07-S|R07-I2|R07-U1)$
M08_batch_fk_dropped;^D116-(R08-S|R08-I2)$
M09_plot_revision_fk_dropped;^D116-(R09-S|R09-I2)$
M11_stand_state_fk_dropped;^D116-(R11-S|S03)$
M12_soil_obs_fk_dropped;^D116-(R12-S|S03)$
M13_soil_measure_fk_dropped;^D116-(R13-S|R13-I2|O08)$
M14_topography_fk_dropped;^D116-(R14-S|S03)$
M15_export_fk_dropped;^D116-(R15-S|R15-I2|R15-I3|R15-U1|O04)$
M16_org_guard_dropped;^D116-(S04|O01|O02|O14)$
M17_org_guard_weakened;^D116-(O01|O02|O14|L01)$
M18_provenance_fk_deferred;^D116-R04-S$
M19_link_fk_cascade;^D116-R01-S$
M20_export_fk_not_valid;^D116-R15-S$
M21_target_unique_dropped;^D116-(S02|S03)$
M22_measure_fk_id_only;^D116-(R13-S|R13-I2|O08)$
M23_definer_function;^D116-(S04|S05)$"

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

# ---------------------------------------------------------------------------------------------------------------------
# B. Contrôle préalable de 0025 (base migrée jusqu'à 0024)
# ---------------------------------------------------------------------------------------------------------------------
mkdir -p "$WORK/db/scripts" "$WORK/db/migrations"
cp "$DBDIR/scripts/migrate.sh" "$WORK/db/scripts/"
for f in "$DBDIR"/migrations/*.sql; do case "$(basename "$f")" in 0025_*) ;; *) cp "$f" "$WORK/db/migrations/";; esac; done
FIX_SQL="$WORK/fixture.sql"
cat > "$FIX_SQL" <<'SQL'
-- Données minimales (superutilisateur) : deux organisations, une propriété de A, une pièce de A et une de B.
INSERT INTO core.organization (id, name) VALUES ('00000000-0000-0000-0000-00000000d1a1', 'D116_PRE_A'), ('00000000-0000-0000-0000-00000000d1b1', 'D116_PRE_B');
INSERT INTO core.property (id, organization_id, name) VALUES ('00000000-0000-0000-0000-00000000d1a2', '00000000-0000-0000-0000-00000000d1a1', 'Propriété D116_PRE');
INSERT INTO core.attachment (id, organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES
  ('00000000-0000-0000-0000-00000000d1a3', '00000000-0000-0000-0000-00000000d1a1', 'document', 'pre/a.pdf', repeat('a', 64), 'application/pdf', 1, 'public'),
  ('00000000-0000-0000-0000-00000000d1b3', '00000000-0000-0000-0000-00000000d1b1', 'document', 'pre/b.pdf', repeat('b', 64), 'application/pdf', 1, 'public');
SQL
pre_db() {  # base jetable migrée jusqu'à 0024 + données minimales
  psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $PRE" >/dev/null 2>&1
  psql -X -q -d postgres -c "CREATE DATABASE $PRE OWNER foret_owner" >/dev/null
  FORET_DB=$PRE bash "$WORK/db/scripts/migrate.sh" > "$WORK/pre-migrate.log" 2>&1 || return 1
  psql -X -q -v ON_ERROR_STOP=1 -d $PRE -f "$FIX_SQL" > "$WORK/pre-fixture.log" 2>&1 || return 1
}
PRE_OK=1
if pre_db; then
  # B1. Référence incohérente préexistante (possible avant 0025) : provenance de A citant la pièce de B.
  psql -X -q -v ON_ERROR_STOP=1 -d $PRE -c "INSERT INTO core.data_provenance (id, organization_id, property_id, entity_type, entity_id, field_name, source_attachment_id, locator, method)
    VALUES ('00000000-0000-0000-0000-00000000d1a4', '00000000-0000-0000-0000-00000000d1a1', '00000000-0000-0000-0000-00000000d1a2', 'property', '00000000-0000-0000-0000-00000000d1a2', 'name',
            '00000000-0000-0000-0000-00000000d1b3', 'x', 'manual_transcription')" > "$WORK/pre-bad.log" 2>&1 || { echo "B1 : données incohérentes non créées" | tee -a "$REPORT"; PRE_OK=0; }
  before=$(psql -X -At -d $PRE -c "SELECT md5(string_agg(to_jsonb(p)::text, '' ORDER BY id)) FROM core.data_provenance p")
  if psql -X -q -v ON_ERROR_STOP=1 -1 -d $PRE -f "$MIG25" > "$WORK/pre-apply.log" 2>&1; then
    echo "B1 : 0025 appliquée malgré une référence incohérente → NON CONFORME" | tee -a "$REPORT"; PRE_OK=0
  else
    after=$(psql -X -At -d $PRE -c "SELECT md5(string_agg(to_jsonb(p)::text, '' ORDER BY id)) FROM core.data_provenance p")
    state=$(psql -X -At -d $PRE -c "SELECT (SELECT count(*) FROM pg_constraint WHERE conname = 'attachment_id_organization_key' OR conname LIKE '%_same_org_fkey') || '|' ||
                                          (SELECT count(*) FROM pg_trigger WHERE tgname = 'attachment_organization_immutable')")
    msg=$(grep -o 'ERROR:.*' "$WORK/pre-apply.log" | head -1)
    detail=$(grep -c 'core.data_provenance.source_attachment_id : 1 ligne' "$WORK/pre-apply.log")
    code=$(psql -X -q -v ON_ERROR_STOP=1 -1 -d $PRE -v VERBOSITY=verbose -f "$MIG25" 2>&1 | grep -o 'ERROR:  [0-9A-Z]\{5\}' | head -1)
    if [ "$state" = "0|0" ] && [ "$before" = "$after" ] && [ "$detail" = "1" ] && [ "$code" = "ERROR:  23503" ]; then
      echo "B1 : référence incohérente → 0025 refusée ($code), rapport détaillé (table, colonne, nombre, identifiant), aucune contrainte posée, donnée inchangée : CONFORME" | tee -a "$REPORT"
      echo "     $msg" >> "$REPORT"; grep -E '^\s+core\.|^\s+inv\.|^\s+gov\.' "$WORK/pre-apply.log" >> "$REPORT"
    else
      echo "B1 : arrêt incomplet (état=$state, code=$code, rapport=$detail, données identiques=$([ "$before" = "$after" ] && echo oui || echo non)) → NON CONFORME" | tee -a "$REPORT"; PRE_OK=0
    fi
  fi
  # B2. Base cohérente : l'incohérence est retirée à la main (par le test, pas par la migration), puis 0025 s'applique.
  psql -X -q -d $PRE -c "DELETE FROM core.data_provenance WHERE id = '00000000-0000-0000-0000-00000000d1a4'" >/dev/null 2>&1
  if psql -X -q -v ON_ERROR_STOP=1 -1 -d $PRE -f "$MIG25" > "$WORK/pre-apply2.log" 2>&1; then
    n=$(psql -X -At -d $PRE -c "SELECT count(*) FROM pg_constraint WHERE conname LIKE '%_same_org_fkey'")
    echo "B2 : base cohérente → 0025 appliquée ($n clés composites) : $([ "$n" = "14" ] && echo CONFORME || echo NON CONFORME)" | tee -a "$REPORT"
    [ "$n" = "14" ] || PRE_OK=0
  else
    echo "B2 : 0025 refusée sur une base cohérente → NON CONFORME" | tee -a "$REPORT"; cat "$WORK/pre-apply2.log" >> "$REPORT"; PRE_OK=0
  fi
else
  echo "B : base 0001 → 0024 non construite" | tee -a "$REPORT"; cat "$WORK/pre-migrate.log" "$WORK/pre-fixture.log" >> "$REPORT" 2>/dev/null; PRE_OK=0
fi
echo >> "$REPORT"

# ---------------------------------------------------------------------------------------------------------------------
# C. Concurrence : écriture bloquée pendant l'application de 0025, refusée après
# ---------------------------------------------------------------------------------------------------------------------
CONC_OK=1
BAD_INSERT="INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, source_attachment_id, locator, method)
  VALUES ('00000000-0000-0000-0000-00000000d1a1', '00000000-0000-0000-0000-00000000d1a2', 'property', '00000000-0000-0000-0000-00000000d1a2', 'name', '00000000-0000-0000-0000-00000000d1b3', 'x', 'manual_transcription')"
if pre_db; then
  printf 'BEGIN;\n\\i %s\nSELECT pg_sleep(4);\nCOMMIT;\n' "$MIG25" > "$WORK/conc.sql"
  psql -X -q -v ON_ERROR_STOP=1 -d $PRE -f "$WORK/conc.sql" > "$WORK/conc-mig.log" 2>&1 &
  MIGPID=$!
  sleep 2
  during=$(psql -X -q -d $PRE -v VERBOSITY=verbose -c "SET lock_timeout = '1s'" -c "$BAD_INSERT" 2>&1 | grep -o 'ERROR:  [0-9A-Z]\{5\}' | head -1)
  wait $MIGPID; migrc=$?
  after=$(psql -X -q -d $PRE -v VERBOSITY=verbose -c "$BAD_INSERT" 2>&1 | grep -o 'ERROR:  [0-9A-Z]\{5\}' | head -1)
  leaked=$(psql -X -At -d $PRE -c "SELECT count(*) FROM core.data_provenance WHERE source_attachment_id = '00000000-0000-0000-0000-00000000d1b3'")
  if [ "$migrc" = "0" ] && [ "$during" = "ERROR:  55P03" ] && [ "$after" = "ERROR:  23503" ] && [ "$leaked" = "0" ]; then
    echo "C : pendant 0025 → écriture bloquée (55P03, délai de verrou) ; après validation → refus (23503) ; aucune ligne incohérente : CONFORME" | tee -a "$REPORT"
  else
    echo "C : pendant=$during, après=$after, migration=$migrc, lignes incohérentes=$leaked → NON CONFORME" | tee -a "$REPORT"; CONC_OK=0
  fi
else
  echo "C : base 0001 → 0024 non construite" | tee -a "$REPORT"; CONC_OK=0
fi
echo >> "$REPORT"

if [ "$BASE_OK" = "1" ] && [ "$ALL_DETECTED" = "1" ] && [ "$PRE_OK" = "1" ] && [ "$CONC_OK" = "1" ]; then
  echo "AUTO-CONTRÔLE D1-16 : PASS (témoin 100 % PASS, $NCASES/$NCASES mutations détectées, contrôle préalable et concurrence conformes)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE D1-16 : FAIL" | tee -a "$REPORT"; exit 1
fi
