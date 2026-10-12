#!/usr/bin/env bash
# Auto-contrôle par mutations (5D-D2a) : prouve que les tests D2A détectent la suppression de chaque garde de 0021.
# Construit sur le modèle de selftest-d1-mutations.sh (5D-D1b), qui n'est pas modifié.
# Travaille EXCLUSIVEMENT sur des bases jetables (foret_d2a_mut_*) créées puis supprimées ici ; la base de test
# principale (FORET_TEST_DB, défaut foret_test) n'est jamais ouverte ni modifiée.
#   1. gabarit : migrations + harnais + tests existants (rls, identité, step* sauf step5d_d2a) ;
#   2. témoin : copie non mutée → tous les contrôles D2A doivent être PASS (sinon l'auto-contrôle est invalide) ;
#   3. pour chaque mutation : copie du gabarit, mutation, tests D2A ; la mutation est DÉTECTÉE si au moins un des
#      contrôles ciblés est FAIL ou n'a pas pu s'exécuter (arrêt du fichier).
# Résultat : docs/phase-a/results/d2a-mutation-selftest.txt ; code de sortie 0 seulement si témoin 100 % PASS
# et toutes les mutations détectées.
# Prérequis : comme test-db.sh (psql superutilisateur, rôles créés par bootstrap.sql).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/d2a-mutation-selftest.txt"
TPL=foret_d2a_mut_tpl
RUN=foret_d2a_mut_run
MAIN="${FORET_TEST_DB:-foret_test}"
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() {
  for d in "$TPL" "$RUN"; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $d" >/dev/null 2>&1; done
  rm -rf "$WORK"
}
trap cleanup EXIT
case "$MAIN" in "$TPL"|"$RUN") echo "Base principale et bases jetables confondues : refus" >&2; exit 2;; esac

TEST_SQL="$DBDIR/test/step5d_d2a_stand_observations.test.sql"
{
  echo "Auto-contrôle par mutations 5D-D2a — $(date -u +%Y-%m-%dT%H:%M:%SZ)"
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
  case "$f" in *step5d_d2a_*) continue;; esac
  psql -X -q -v ON_ERROR_STOP=1 -d $TPL -f "$f" > /dev/null 2> "$WORK/pre.notices" || { echo "Gabarit : $f en échec" | tee -a "$REPORT"; exit 1; }
done

# Exécute les tests D2A sur une copie fraîche du gabarit après la mutation $2.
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
mk M01_immutability <<'SQL'
-- Suppression silencieuse, modification d'une valeur, changement d'organisation : gardes retirées.
DO $$ DECLARE t text; BEGIN
  FOREACH t IN ARRAY ARRAY['stand_state', 'stand_composition_entry', 'stand_regeneration_observation', 'stand_health_observation',
                           'stand_quality_observation', 'stand_observation', 'stand_deadwood_observation', 'crop_tree_event'] LOOP
    EXECUTE format('DROP TRIGGER %1$s_guard ON inv.%1$I', t);
  END LOOP; END $$;
SQL
mk M02_field_revision <<'SQL'
ALTER TABLE inv.stand_state DROP CONSTRAINT stand_state_field_needs_revision;
SQL
mk M03_cross_org_mu <<'SQL'
-- Clé étrangère composite (version d'UG, propriété) remplacée par une clé simple : la même organisation n'est plus garantie.
ALTER TABLE inv.stand_state DROP CONSTRAINT stand_state_management_unit_version_id_property_id_fkey;
ALTER TABLE inv.stand_state ADD FOREIGN KEY (management_unit_version_id) REFERENCES core.management_unit_version (id);
SQL
mk M04_basis <<'SQL'
ALTER TABLE inv.stand_composition_entry DROP CONSTRAINT stand_composition_basis;
SQL
mk M05_rls_leak <<'SQL'
CREATE POLICY d2a_mut_leak ON inv.stand_state FOR SELECT TO foret_app USING (true);
SQL
mk M06_fake_validation_stamp <<'SQL'
-- Le validateur déclaré par le client est conservé (faux HUMAN_VALIDATED).
DROP TRIGGER stand_state_a_validation ON inv.stand_state;
SQL
mk M07_validation_check <<'SQL'
ALTER TABLE inv.stand_state DROP CONSTRAINT stand_state_validation;
SQL
mk M08_health_agent <<'SQL'
ALTER TABLE inv.stand_health_observation DROP CONSTRAINT stand_health_agent;
ALTER TABLE inv.stand_health_observation DROP CONSTRAINT stand_health_canonical_agent;
SQL
mk M09_attachment_org <<'SQL'
-- La fonction de contrôle des liens de pièces jointes laisse passer les entités D2a sans vérification.
DO $$
DECLARE d text := pg_get_functiondef('core.check_attachment_link_org()'::regprocedure);
BEGIN
  d := regexp_replace(d, '\mBEGIN\M', 'BEGIN IF NEW.entity_type LIKE ''stand_%'' OR NEW.entity_type = ''crop_tree_event'' THEN RETURN NEW; END IF;', '');
  IF d !~ 'crop_tree_event'' THEN RETURN NEW' THEN RAISE EXCEPTION 'mutation M09 incomplète'; END IF;
  EXECUTE d;
END $$;
SQL
mk M10_judgement <<'SQL'
ALTER TABLE inv.stand_observation DROP CONSTRAINT stand_observation_no_judgement;
SQL
mk M11_unknown_zero <<'SQL'
ALTER TABLE inv.stand_regeneration_observation DROP CONSTRAINT stand_regeneration_density;
SQL
mk M12_correction_close <<'SQL'
-- La correction n'est plus refusée lorsque l'enregistrement remplacé est déjà clos (chaîne non linéaire).
ALTER TABLE inv.stand_state DROP CONSTRAINT stand_state_supersedes_id_key;
DO $$
DECLARE d text := pg_get_functiondef('inv.before_stand_record()'::regprocedure);
BEGIN
  d := regexp_replace(d, 'IF old ->> ''superseded_at'' IS NOT NULL THEN.*?END IF;', '');
  IF d ~ 'old ->> ''superseded_at'' IS NOT NULL' THEN RAISE EXCEPTION 'mutation M12 incomplète'; END IF;
  EXECUTE d;
END $$;
SQL

# nom ; contrôles ciblés (expression rationnelle sur l'identifiant)
CASES="M01_immutability;^(D2A-27|D2A-27b|D2A-27c|D2A-27d|D2A-27e)$
M02_field_revision;^D2A-03$
M03_cross_org_mu;^(D2A-02b|D2A-05)$
M04_basis;^(D2A-08|D2A-08b)$
M05_rls_leak;^(D2A-21|D2A-21b)$
M06_fake_validation_stamp;^D2A-20b$
M07_validation_check;^(D2A-20c|D2A-20d)$
M08_health_agent;^(D2A-11b|D2A-11c)$
M09_attachment_org;^(D2A-23b|D2A-23c|D2A-23d)$
M10_judgement;^D2A-13b$
M11_unknown_zero;^(D2A-16|D2A-16b)$
M12_correction_close;^D2A-26b$"

ALL_DETECTED=1
printf '%-26s %-10s %s\n' "Mutation" "Résultat" "Contrôles ciblés (verdict)" >> "$REPORT"
while IFS=';' read -r name targets; do
  if ! run_case "$name" "$WORK/$name.sql"; then
    printf '%-26s %-10s %s\n' "$name" "ERREUR" "mutation non appliquée : $(tail -2 "$WORK/$name.mutation.log" | tr '\n' ' ')" | tee -a "$REPORT"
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
  printf '%-26s %-10s %s\n' "$name" "$res" "$detail" | tee -a "$REPORT"
done <<< "$CASES"

echo >> "$REPORT"
if [ "$BASE_OK" = "1" ] && [ "$ALL_DETECTED" = "1" ]; then
  echo "AUTO-CONTRÔLE D2a : PASS (témoin 100 % PASS, 12/12 mutations détectées)" | tee -a "$REPORT"; exit 0
else
  echo "AUTO-CONTRÔLE D2a : FAIL" | tee -a "$REPORT"; exit 1
fi
