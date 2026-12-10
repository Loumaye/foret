#!/usr/bin/env bash
# 5D-C2e : parcours de bout en bout de la saisie et de la correction des observations brutes de pente, sur une base
# JETABLE (foret_pedo_entry_e2e) créée ici puis supprimée ; la base de test principale n'est jamais ouverte.
# Migrations réelles 0001 → 0026, STRUCTURE synthétique seulement (fixture-entry-structure.sql : aucune observation) ;
# toutes les observations sont saisies par la commande réelle enter-slope-observation.ts ; calculs par l'orchestrateur
# réel de 5D-C2c lancé EXPLICITEMENT ; consultations par la commande réelle de 5D-C2d.
# Résultat : docs/phase-a/results/pedo-slope-entry-e2e.txt ; code 0 seulement si tous les contrôles sont PASS.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/pedo-slope-entry-e2e.txt"
DB=foret_pedo_entry_e2e
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() { psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT
case "${FORET_TEST_DB:-foret_test}" in "$DB") echo "Base principale et base jetable confondues : refus" >&2; exit 2;; esac

A_ORG=00000000-0000-0000-0000-0000000000a1; B_ORG=00000000-0000-0000-0000-0000000000b1
A_PROP=5c2e0000-0000-0000-0000-0000000000a1; B_PROP=5c2e0000-0000-0000-0000-0000000000b1
A_MU=5c2e0003-0000-0000-0000-0000000000a1; B_MU=5c2e0003-0000-0000-0000-0000000000b1
REV1=5c2e0007-0000-0000-0000-0000000000a1; REV2=5c2e0007-0000-0000-0000-0000000000a2
UNKNOWN=5c2e9999-0000-0000-0000-000000000000
ISS=https://idp.test
q() { psql -X -At -v ON_ERROR_STOP=1 -d $DB -c "$1" 2>&1; }
qe() {  # SQLSTATE d'une instruction : $1 sujet (vide = propriétaire foret_owner), $2 organisation, $3 SQL
  if [ -z "$1" ]; then
    psql -X -At -d $DB -v VERBOSITY=verbose -c "SET ROLE foret_owner; $3" 2>&1 | grep -o 'ERROR:  [0-9A-Z]\{5\}' | head -1 | cut -c9-
  else
    psql -X -At -d $DB -v VERBOSITY=verbose 2>&1 <<SQL | grep -o 'ERROR:  [0-9A-Z]\{5\}' | head -1 | cut -c9-
BEGIN; SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('$ISS', '$1', '$2') \g /dev/null
$3;
ROLLBACK;
SQL
  fi
}
entry() {  # saisie réelle : $1 nom, $2 create|correct, $3 sujet, $4 organisation, $5 propriété, $6… options
  local name=$1 mode=$2 sub=$3 org=$4 prop=$5; shift 5
  node "$ROOT/tooling/pedo/enter-slope-observation.ts" "$mode" --db $DB --issuer $ISS --subject "$sub" --org "$org" --property "$prop" "$@" > "$WORK/$name.out" 2> "$WORK/$name.err"
  echo $? > "$WORK/$name.rc"
}
A_CREATE=(--mu-version $A_MU --visit-revision $REV2 --source-kind FIELD_MEASUREMENT --author-as-written "Opérateur (test)")
run_engine() {  # orchestrateur réel 5D-C2c, lancé explicitement : $1 nom
  node "$ROOT/tooling/pedo/run-slope-conversion.ts" --db $DB --issuer $ISS --subject 'oidc|alice' --org $A_ORG --property $A_PROP --out "$WORK/$1" > "$WORK/$1.out" 2> "$WORK/$1.err"
  echo $? > "$WORK/$1.rc"
}
show() {  # consultation réelle 5D-C2d (JSON) : $1 nom
  node "$ROOT/tooling/pedo/show-pedo-restitution.ts" --db $DB --issuer $ISS --subject 'oidc|alice' --org $A_ORG --property $A_PROP --format json > "$WORK/$1.out" 2> "$WORK/$1.err"
  echo $? > "$WORK/$1.rc"
}
f() {  # champ de la sortie JSON d'une commande : $1 nom, $2 expression JavaScript sur o
  node -e "const o=JSON.parse(require('fs').readFileSync(process.argv[1],'utf8').trim().split('\n').pop());console.log(String($2))" "$WORK/$1.out" 2>&1
}
js() {  # restitution 5D-C2d : $1 nom, $2 expression sur r ; L(id) = point de relevé de la lignée id
  node -e "const r=JSON.parse(require('fs').readFileSync(process.argv[1],'utf8'));const L=(l)=>r.topographyPoints.find(p=>p.lineageId===l);console.log(String($2))" "$WORK/$1.out" 2>&1
}
rc() { cat "$WORK/$1.rc"; }
digest() {  # empreinte du contenu de toutes les tables (superutilisateur)
  local sql
  sql=$(q "SELECT string_agg(format('SELECT %L AS t, md5(coalesce(string_agg(x::text, %L ORDER BY x::text), %L)) AS h FROM %I.%I x', n.nspname || '.' || c.relname, '|', '', n.nspname, c.relname), ' UNION ALL ')
             FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE c.relkind IN ('r', 'p') AND n.nspname NOT IN ('pg_catalog', 'information_schema') AND n.nspname NOT LIKE 'pg\\_%'")
  q "SELECT count(*) || ':' || md5(string_agg(t || ':' || h, ',' ORDER BY t)) FROM ($sql) s"
}
RAWSUM="SELECT md5(string_agg((to_jsonb(t) - 'superseded_at')::text, '' ORDER BY t.id)) FROM core.site_topography_observation t"
NOBS="SELECT count(*) FROM core.site_topography_observation"
PASS=0; FAIL=0
check() {  # $1 id, $2 titre, $3 attendu, $4 obtenu
  if [ "$3" = "$4" ]; then PASS=$((PASS + 1)); v=PASS; else FAIL=$((FAIL + 1)); v=FAIL; fi
  printf '%s %s %s\n' "$1" "$v" "$2" >> "$REPORT"
  [ "$v" = FAIL ] && printf '    attendu : %s\n    obtenu  : %s\n' "$3" "$4" >> "$REPORT"
  printf '%s %s %s\n' "$1" "$v" "$2"
}
{ echo "5D-C2e — saisie et correction des observations de pente de bout en bout — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"; echo; } > "$REPORT"

psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $DB OWNER foret_owner" >/dev/null
FORET_DB=$DB bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $DB -f "$ROOT/tooling/pedo/fixture-entry-structure.sql" > "$WORK/fixture.log" 2>&1 || { echo "structure de test en échec" | tee -a "$REPORT"; cat "$WORK/fixture.log" >> "$REPORT"; exit 1; }
SECDEF_BASE=$(q "SELECT count(*) FROM pg_proc WHERE prosecdef")

# PE01 — aucune observation au départ ; simulation de saisie : rien n'est écrit
D0=$(digest)
entry e01 create 'oidc|alice' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-value '12,5' --slope-unit slope_pct --slope-method CLINOMETER --confidence MEDIUM --dry-run
check PE01 "Simulation (--dry-run) : ligne prévue (12.5 slope_pct, clinomètre, révision en vigueur, visite déduite), aucune écriture (contenu de toutes les tables inchangé)" \
  "0|0|DRY_RUN|12.5|slope_pct|CLINOMETER|$REV2|5c2e0006-0000-0000-0000-0000000000a1|0|$D0" \
  "$(q "$NOBS")|$(rc e01)|$(f e01 o.status)|$(f e01 o.row.slope_value)|$(f e01 o.row.slope_unit)|$(f e01 o.row.slope_method)|$(f e01 o.row.field_visit_revision_id)|$(f e01 o.row.field_visit_id)|$(q "$NOBS")|$(digest)"

# PE02 — données obligatoires manquantes : signalées, rien d'inventé ni d'écrit
entry e02 create 'oidc|alice' $A_ORG $A_PROP --mu-version $A_MU --visit-revision $REV2 --slope-value 12 --dry-run
entry e02b create 'oidc|alice' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-unit deg --slope-method MAP --confidence LOW
check PE02 "Données manquantes : unité, méthode, nature de source, confiance et date signalées (code 3), aucune ligne proposée ; valeur absente sans déclaration explicite refusée ; rien écrit" \
  "3|INVALID|MISSING_REQUIRED:slope_unit,MISSING_REQUIRED:slope_method,MISSING_REQUIRED:source_kind,MISSING_REQUIRED:confidence,NOT_DATED:observed_on|undefined|3|MISSING_REQUIRED:slope_value,SLOPE_PARTIAL:slope|0" \
  "$(rc e02)|$(f e02 o.status)|$(f e02 "o.errors.map(e=>e.code+':'+e.field).join()")|$(f e02 o.row)|$(rc e02b)|$(f e02b "o.errors.map(e=>e.code+':'+e.field).join()")|$(q "$NOBS")"

# PE03 — création nominale par la commande réelle
entry e03 create 'oidc|alice' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-value '12,5' --slope-unit slope_pct --slope-method CLINOMETER --confidence MEDIUM --record-number 'R-1 (test)'
OBS1=$(f e03 o.observationId)
check PE03 "Création : écrite (code 0), valeur 12.5 et unité slope_pct telles que saisies, clinomètre, mesure de terrain, UG, visite et révision, auteur de la saisie posé par la base (Alice), auteur tel qu'écrit, lignée ouverte, aucune correction" \
  "0|WRITTEN|true|12.5|slope_pct|CLINOMETER|FIELD_MEASUREMENT|$A_MU|5c2e0006-0000-0000-0000-0000000000a1|$REV2|00000000-0000-0000-0000-0000000000a2|Opérateur (test)|R-1 (test)|true|true|MEDIUM" \
  "$(rc e03)|$(f e03 o.status)|$(f e03 o.recordedByCurrentUser)|$(q "SELECT slope_value || '|' || slope_unit || '|' || slope_method || '|' || source_kind || '|' || management_unit_version_id || '|' || field_visit_id || '|' || field_visit_revision_id || '|' || recorded_by || '|' || author_as_written || '|' || record_number_as_written || '|' || (lineage_id = id) || '|' || (supersedes_id IS NULL AND superseded_at IS NULL) || '|' || confidence FROM core.site_topography_observation WHERE id = '$OBS1'")"

# PE04 — pente non relevée : déclarée explicitement, enregistrée sans valeur (jamais 0)
entry e04 create 'oidc|alice' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-not-observed --confidence LOW
OBS_NO=$(f e04 o.observationId)
check PE04 "Pente non relevée déclarée : enregistrée sans valeur, sans unité, sans méthode (jamais 0)" \
  "0|WRITTEN|null|null|null" "$(rc e04)|$(f e04 o.status)|$(q "SELECT coalesce(slope_value::text, 'null') || '|' || coalesce(slope_unit, 'null') || '|' || coalesce(slope_method, 'null') FROM core.site_topography_observation WHERE id = '$OBS_NO'")"

# PE05 — unités, méthodes, valeurs invalides, hors domaine
entry e05a create 'oidc|alice' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-value 30 --slope-unit deg --slope-method DEM --confidence HIGH
entry e05b create 'oidc|alice' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-value 50 --slope-unit gon --slope-method MAP --confidence MEDIUM
entry e05c create 'oidc|alice' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-value 95 --slope-unit deg --slope-method VISUAL_ESTIMATE --confidence LOW
N5=$(q "$NOBS")
entry e05d create 'oidc|alice' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-value 12 --slope-unit pct --slope-method GPS --confidence LOW
entry e05e create 'oidc|alice' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-value -4 --slope-unit deg --slope-method DEM --confidence LOW
entry e05f create 'oidc|alice' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-value 12.55 --slope-unit deg --slope-method DEM --confidence LOW
entry e05g create 'oidc|alice' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-value abc --slope-unit deg --slope-method DEM --confidence LOW
check PE05 "Unités et méthodes : deg et gon enregistrés sans conversion ; 95° enregistré tel quel avec avertissement de domaine ; « pct » et « GPS », valeur négative, précision excédentaire et valeur illisible refusées (code 3), rien écrit" \
  "0|0|0|30.0 deg DEM|50.0 gon MAP|95.0 deg|OUT_OF_CALCULATION_DOMAIN|3:UNIT_NOT_SUPPORTED,METHOD_NOT_SUPPORTED|3:VALUE_NEGATIVE|3:VALUE_PRECISION_EXCEEDED|3:VALUE_NOT_A_NUMBER|$N5" \
  "$(rc e05a)|$(rc e05b)|$(rc e05c)|$(q "SELECT slope_value || ' ' || slope_unit || ' ' || slope_method FROM core.site_topography_observation WHERE id = '$(f e05a o.observationId)'")|$(q "SELECT slope_value || ' ' || slope_unit || ' ' || slope_method FROM core.site_topography_observation WHERE id = '$(f e05b o.observationId)'")|$(q "SELECT slope_value || ' ' || slope_unit FROM core.site_topography_observation WHERE id = '$(f e05c o.observationId)'")|$(f e05c "o.warnings.map(w=>w.code).join()")|$(rc e05d):$(f e05d "o.errors.map(e=>e.code).join()")|$(rc e05e):$(f e05e "o.errors.map(e=>e.code).join()")|$(rc e05f):$(f e05f "o.errors.map(e=>e.code).join()")|$(rc e05g):$(f e05g "o.errors.map(e=>e.code).join()")|$(q "$NOBS")"

# PE06 — provenance : transcription de document (référence, date), visite refusée pour un document, révision remplacée refusée
entry e06a create 'oidc|alice' $A_ORG $A_PROP --mu-version $A_MU --source-kind DOCUMENT_TRANSCRIPTION --source-locator 'PSG 2010, annexe 3 (test)' --observed-on 2010-06-01 --date-as-written 'juin 2010' --slope-value 20 --slope-unit slope_pct --slope-method DECLARED --confidence LOW
entry e06b create 'oidc|alice' $A_ORG $A_PROP --mu-version $A_MU --visit-revision $REV2 --source-kind DOCUMENT_TRANSCRIPTION --source-locator 'x' --slope-value 20 --slope-unit slope_pct --slope-method DECLARED --confidence LOW
entry e06c create 'oidc|alice' $A_ORG $A_PROP --mu-version $A_MU --visit-revision $REV1 --source-kind FIELD_MEASUREMENT --slope-value 20 --slope-unit slope_pct --slope-method CLINOMETER --confidence LOW
entry e06d create 'oidc|alice' $A_ORG $A_PROP --mu-version $A_MU --source-kind FIELD_OBSERVATION --slope-value 20 --slope-unit slope_pct --slope-method CLINOMETER --confidence LOW
check PE06 "Provenance : transcription enregistrée avec sa référence, sa date et sa date telle qu'écrite, sans visite ; document avec visite, révision remplacée, terrain sans visite : refusés" \
  "0|DOCUMENT_TRANSCRIPTION|PSG 2010, annexe 3 (test)|2010-06-01|juin 2010|true|SOURCE_FORBIDS_VISIT,NOT_DATED|REVISION_NOT_ACTIVE|SOURCE_REQUIRES_VISIT" \
  "$(rc e06a)|$(q "SELECT source_kind || '|' || source_locator || '|' || observed_on || '|' || date_as_written || '|' || (field_visit_id IS NULL AND field_visit_revision_id IS NULL) FROM core.site_topography_observation WHERE id = '$(f e06a o.observationId)'")|$(f e06b "o.errors.map(e=>e.code).join()")|$(f e06c "o.errors.map(e=>e.code).join()")|$(f e06d "o.errors.map(e=>e.code).filter(c=>c==='SOURCE_REQUIRES_VISIT').join()")"

# PE07 — consultation 5D-C2d après saisie : « calcul non lancé », aucun calcul déclenché par la saisie
show c07
check PE07 "Saisie sans calcul automatique : aucune exécution ni valeur ; 5D-C2d restitue le relevé saisi (12,5 %, clinomètre) avec « calcul non lancé »" \
  "0|0|0|NOT_CALCULATED|12.5|slope_pct|clinomètre|0" \
  "$(q 'SELECT count(*) FROM core.pedo_calculation_run')|$(q 'SELECT count(*) FROM core.pedo_calculated_value')|$(rc c07)|$(js c07 "L('$OBS1').calculationState.code")|$(js c07 "L('$OBS1').versions[0].slope.valueAsRecorded")|$(js c07 "L('$OBS1').versions[0].slope.unit.code")|$(js c07 "L('$OBS1').versions[0].slope.measurementMethod.label")|$(js c07 'r.counts.activeResults')"

# PE08 — calcul lancé explicitement (adoption humaine préalable, hors saisie), puis consultation
psql -X -q -v ON_ERROR_STOP=1 -d $DB >/dev/null 2>&1 <<SQL
BEGIN; SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('$ISS', 'oidc|alice', '$A_ORG') \g /dev/null
INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, reason)
  SELECT '$A_ORG', id, 'ADOPTED', 'Adoption (test 5D-C2e)' FROM ref.pedo_method_version WHERE method_code = 'slope_unit_conversion' AND method_version = '1';
COMMIT;
SQL
RAW1=$(q "$RAWSUM")
run_engine k1
show c08
check PE08 "Calcul explicite (5D-C2c) puis consultation (5D-C2d) : 12,5 % → 7,1250° et 12,5000 % ; résultats à jour ; observations brutes non modifiées par le moteur" \
  "0|WRITTEN|UP_TO_DATE|7,1250°|12,5000 %|$RAW1" \
  "$(rc k1)|$(f k1 o.status)|$(js c08 "L('$OBS1').calculationState.code")|$(js c08 "L('$OBS1').activeResults.map(x=>x.display).join('|')")|$(q "$RAWSUM")"

# PE09 — correction : simulation, motif exigé, absence de changement refusée
entry e09a correct 'oidc|alice' $A_ORG $A_PROP --observation $OBS1 --reason 'erreur de lecture (test)' --slope-value 14 --slope-unit slope_pct --slope-method CLINOMETER --dry-run
entry e09b correct 'oidc|alice' $A_ORG $A_PROP --observation $OBS1 --slope-value 14 --slope-unit slope_pct --slope-method CLINOMETER
entry e09c correct 'oidc|alice' $A_ORG $A_PROP --observation $OBS1 --reason 'r' --slope-value 12.50 --slope-unit slope_pct --slope-method CLINOMETER
check PE09 "Correction : simulation (version remplacée citée, aucune écriture) ; motif absent et correction sans changement refusés (code 3)" \
  "0|DRY_RUN|$OBS1|3:REASON_REQUIRED|3:NO_CHANGE|$RAW1" \
  "$(rc e09a)|$(f e09a o.status)|$(f e09a o.supersedes)|$(rc e09b):$(f e09b "o.errors.map(e=>e.code).join()")|$(rc e09c):$(f e09c "o.errors.map(e=>e.code).join()")|$(q "$RAWSUM")"

# PE10 — correction réelle : nouvelle version, ancienne conservée intégralement
OLD1=$(q "SELECT md5((to_jsonb(t) - 'superseded_at')::text) FROM core.site_topography_observation t WHERE id = '$OBS1'")
entry e10 correct 'oidc|alice' $A_ORG $A_PROP --observation $OBS1 --reason 'erreur de lecture (test)' --slope-value 14 --slope-unit slope_pct --slope-method CLINOMETER
OBS1B=$(f e10 o.observationId)
check PE10 "Correction écrite : nouvelle version (même lignée, cite la version remplacée, motif), 14 % ; UG, visite, révision, auteur tel qu'écrit et numéro repris ; version initiale conservée à l'identique et close" \
  "0|WRITTEN|$OBS1|$OBS1|$OBS1|erreur de lecture (test)|14.0|slope_pct|$A_MU|$REV2|Opérateur (test)|R-1 (test)|MEDIUM|$OLD1|true|12.5" \
  "$(rc e10)|$(f e10 o.status)|$(f e10 o.lineageId)|$(q "SELECT lineage_id || '|' || supersedes_id || '|' || supersede_reason || '|' || slope_value || '|' || slope_unit || '|' || management_unit_version_id || '|' || field_visit_revision_id || '|' || author_as_written || '|' || record_number_as_written || '|' || confidence FROM core.site_topography_observation WHERE id = '$OBS1B'")|$(q "SELECT md5((to_jsonb(t) - 'superseded_at')::text) || '|' || (superseded_at IS NOT NULL) || '|' || slope_value FROM core.site_topography_observation t WHERE id = '$OBS1'")"

# PE11 — consultation avant recalcul : source corrigée, calcul non relancé, anciens résultats restitués
RUNS=$(q 'SELECT count(*) FROM core.pedo_calculation_run')
show c11
check PE11 "Avant recalcul : 5D-C2d affiche la correction (2 versions) et l'état « source corrigée, calcul non relancé » ; anciens résultats (version 1) toujours actifs ; aucune exécution déclenchée par la correction" \
  "SOURCE_CORRECTED_NOT_RECALCULATED|HISTORICAL,ACTIVE|7.1250,12.5000|1,1|$RUNS" \
  "$(js c11 "L('$OBS1').calculationState.code")|$(js c11 "L('$OBS1').versions.map(v=>v.state).join()")|$(js c11 "L('$OBS1').activeResults.map(x=>x.valueAsRecorded).join()")|$(js c11 "L('$OBS1').activeResults.map(x=>x.source.versionNo).join()")|$(q 'SELECT count(*) FROM core.pedo_calculation_run')"

# PE12 — version déjà corrigée : refus, la version en vigueur est indiquée
entry e12 correct 'oidc|alice' $A_ORG $A_PROP --observation $OBS1 --reason 'deuxième correction (test)' --confidence LOW
check PE12 "Correction d'une version déjà corrigée refusée (code 3) avec la version en vigueur ; aucune écriture" \
  "3|OBSERVATION_ALREADY_CORRECTED|true|0" \
  "$(rc e12)|$(f e12 "o.errors[0].code")|$(f e12 "o.errors[0].message.includes('$OBS1B')")|$(q "SELECT count(*) FROM core.site_topography_observation WHERE supersedes_id = '$OBS1B'")"

# PE13 — recalcul explicite : nouvelles valeurs, anciennes closes et conservées ; idempotence ; brut inchangé
RAW2=$(q "$RAWSUM")
run_engine k2
run_engine k3
show c13
check PE13 "Recalcul explicite : 14 % → 7,9696° et 14,0000 % (version 2) ; anciens résultats clos et conservés avec le motif ; troisième passage à jour (idempotence) ; observations brutes inchangées par le moteur" \
  "0|WRITTEN|0|UP_TO_DATE|UP_TO_DATE|7.9696,14.0000|2,2|7.1250,12.5000|true,true|2|$RAW2" \
  "$(rc k2)|$(f k2 o.status)|$(rc k3)|$(f k3 o.status)|$(js c13 "L('$OBS1').calculationState.code")|$(js c13 "L('$OBS1').activeResults.map(x=>x.valueAsRecorded).join()")|$(js c13 "L('$OBS1').activeResults.map(x=>x.source.versionNo).join()")|$(js c13 "L('$OBS1').historicalResults.map(x=>x.valueAsRecorded).join()")|$(js c13 "L('$OBS1').historicalResults.map(x=>x.supersededAt!==null).join()")|$(q "SELECT count(*) FROM core.pedo_calculated_value WHERE source_lineage_id = '$OBS1' AND superseded_at IS NOT NULL")|$(q "$RAWSUM")"

# PE14 — habilitations : lecture seule, sans habilitation, collaboratrice habilitée
N14=$(q "$NOBS")
entry e14a create 'oidc|dave' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-value 10 --slope-unit deg --slope-method DEM --confidence LOW
entry e14b correct 'oidc|dave' $A_ORG $A_PROP --observation $OBS1B --reason 'r' --confidence LOW
entry e14c create 'oidc|carol' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-value 10 --slope-unit deg --slope-method DEM --confidence LOW
entry e14u create 'oidc|carol' $A_ORG $UNKNOWN "${A_CREATE[@]}" --slope-value 10 --slope-unit deg --slope-method DEM --confidence LOW
entry e14e create 'oidc|erin' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-value 10 --slope-unit deg --slope-method DEM --confidence LOW
check PE14 "Droits : lecture seule (Dave) refusée en saisie et en correction (WRITE_NOT_AUTHORIZED) ; sans habilitation (Carol) refusée avec le message d'une propriété inexistante ; collaboratrice habilitée en écriture (Erin) acceptée, auteur posé par la base" \
  "2:WRITE_NOT_AUTHORIZED|2:WRITE_NOT_AUTHORIZED|2:PROPERTY_NOT_ACCESSIBLE|identique|0|00000000-0000-0000-0000-0000000000a3|$((N14 + 1))" \
  "$(rc e14a):$(f e14a o.code)|$(rc e14b):$(f e14b o.code)|$(rc e14c):$(f e14c o.code)|$( [ "$(cat $WORK/e14c.out)" = "$(cat $WORK/e14u.out)" ] && echo identique || echo différent)|$(rc e14e)|$(q "SELECT recorded_by FROM core.site_topography_observation WHERE id = '$(f e14e o.observationId)'")|$(q "$NOBS")"

# PE15 — organisations : B ne peut ni écrire chez A, ni corriger une observation de A, ni rattacher une UG de A
N15=$(q "$NOBS")
entry e15a create 'oidc|bob' $B_ORG $A_PROP "${A_CREATE[@]}" --slope-value 10 --slope-unit deg --slope-method DEM --confidence LOW
entry e15u create 'oidc|bob' $B_ORG $UNKNOWN "${A_CREATE[@]}" --slope-value 10 --slope-unit deg --slope-method DEM --confidence LOW
entry e15b correct 'oidc|bob' $B_ORG $B_PROP --observation $OBS1B --reason 'r' --confidence LOW
entry e15bu correct 'oidc|bob' $B_ORG $B_PROP --observation $UNKNOWN --reason 'r' --confidence LOW
entry e15c create 'oidc|bob' $B_ORG $B_PROP --mu-version $A_MU --source-kind DOCUMENT_TRANSCRIPTION --source-locator x --observed-on 2026-01-01 --slope-value 10 --slope-unit deg --slope-method DEM --confidence LOW
entry e15cu create 'oidc|bob' $B_ORG $B_PROP --mu-version $UNKNOWN --source-kind DOCUMENT_TRANSCRIPTION --source-locator x --observed-on 2026-01-01 --slope-value 10 --slope-unit deg --slope-method DEM --confidence LOW
entry e15d create 'oidc|bob' $A_ORG $A_PROP "${A_CREATE[@]}" --slope-value 10 --slope-unit deg --slope-method DEM --confidence LOW
check PE15 "Inter-organisation : propriété de A, observation de A, UG de A refusées avec les mêmes sorties que des identifiants inexistants ; organisation non membre refusée par la base (SQLSTATE seul) ; rien écrit" \
  "2:PROPERTY_NOT_ACCESSIBLE|identique|2:OBSERVATION_NOT_ACCESSIBLE|identique|3:MU_VERSION_NOT_ACCESSIBLE|identique|1:DATABASE_REFUSED:42501|$N15" \
  "$(rc e15a):$(f e15a o.code)|$( [ "$(cat $WORK/e15a.out)" = "$(cat $WORK/e15u.out)" ] && echo identique || echo différent)|$(rc e15b):$(f e15b o.code)|$( [ "$(cat $WORK/e15b.out)" = "$(cat $WORK/e15bu.out)" ] && echo identique || echo différent)|$(rc e15c):$(f e15c "o.errors.map(e=>e.code).join()")|$( [ "$(cat $WORK/e15c.out)" = "$(cat $WORK/e15cu.out)" ] && echo identique || echo différent)|$(rc e15d):$(f e15d o.status):$(f e15d o.sqlstate)|$(q "$NOBS")"
check PE16 "Aucune fuite dans les sorties de refus : ni identifiant, ni code d'UG, ni libellé, ni valeur de A ; aucun message d'erreur de la base relayé" \
  "0|0" \
  "$(cat $WORK/e15a.out $WORK/e15b.out $WORK/e15c.out $WORK/e15d.out $WORK/e14c.out | grep -c -e "$OBS1" -e "$OBS1B" -e 'UA1' -e 'Propriété 5D-C2e A' -e '12.5' -e '14.0' -e 'Opérateur')|$(cat $WORK/e15d.out $WORK/e15d.err | grep -ci -e 'ERROR:' -e 'row-level' -e 'violates' -e 'organisation inconnue')"

# PE17 — défense en profondeur : écritures directes (hors commande) refusées par la base
check PE17 "Base : B insérant chez A refusé (RLS 42501) ; B rattachant l'UG de A à sa propriété refusé (clé composite 23503) ; B corrigeant l'observation de A depuis sa propriété refusé comme un identifiant inexistant (23503, 0027) ; lecture seule refusée (42501)" \
  "42501|23503|23503|42501" \
  "$(qe 'oidc|bob' $B_ORG "INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence) VALUES ('$A_ORG', '$A_PROP', '$A_MU', 'OTHER', 'x', '2026-01-01', 'LOW')")|$(qe 'oidc|bob' $B_ORG "INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence) VALUES ('$B_ORG', '$B_PROP', '$A_MU', 'OTHER', 'x', '2026-01-01', 'LOW')")|$(qe 'oidc|bob' $B_ORG "INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, supersedes_id, supersede_reason) VALUES ('$B_ORG', '$B_PROP', '$B_MU', 'OTHER', 'x', '2026-01-01', 'LOW', '$OBS1B', 'r')")|$(qe 'oidc|dave' $A_ORG "INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence) VALUES ('$A_ORG', '$A_PROP', '$A_MU', 'OTHER', 'x', '2026-01-01', 'LOW')")"
check PE18 "Historique non destructible : modification et suppression refusées à l'application (aucun droit) et au propriétaire (garde) ; superseded_at jamais fourni par la saisie" \
  "42501|42501|42501|42501|42501" \
  "$(qe 'oidc|alice' $A_ORG "UPDATE core.site_topography_observation SET slope_value = 1 WHERE id = '$OBS1'")|$(qe 'oidc|alice' $A_ORG "DELETE FROM core.site_topography_observation WHERE id = '$OBS1'")|$(qe '' '' "UPDATE core.site_topography_observation SET slope_value = 1 WHERE id = '$OBS1'")|$(qe '' '' "DELETE FROM core.site_topography_observation WHERE id = '$OBS1'")|$(qe 'oidc|alice' $A_ORG "INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, superseded_at) VALUES ('$A_ORG', '$A_PROP', '$A_MU', 'OTHER', 'x', '2026-01-01', 'LOW', now())")"

# PE19 — compatibilité 5D-C2c / 5D-C2d sur l'ensemble des saisies
run_engine k4
show c19
check PE19 "Compatibilité : 5D-C2c calcule les nouvelles saisies (30° → 57,7350 % ; 50 gon → 45,0000° ; 20 % → 11,3099°) et rend NON_EVALUABLE la pente non relevée et 95° ; 5D-C2d les restitue toutes à jour" \
  "0|WRITTEN|57,7350 %|45,0000°|11,3099°|SLOPE_NOT_OBSERVED|SLOPE_ANGLE_OUT_OF_DOMAIN|UP_TO_DATE" \
  "$(rc k4)|$(f k4 o.status)|$(js c19 "L('$(f e05a o.observationId)').activeResults[1].display")|$(js c19 "L('$(f e05b o.observationId)').activeResults[0].display")|$(js c19 "L('$(f e06a o.observationId)').activeResults[0].display")|$(js c19 "L('$OBS_NO').activeResults[0].reason.code")|$(js c19 "L('$(f e05c o.observationId)').activeResults[0].reason.code")|$(js c19 "[...new Set(r.topographyPoints.map(p=>p.calculationState.code))].join()")"
check PE20 "Empreintes 5D-C2c conformes sur toutes les valeurs (inputs_hash, empreinte du calcul)" \
  "$(q 'SELECT count(*) FROM core.pedo_calculated_value')|$(q 'SELECT count(*) FROM core.pedo_calculated_value')" \
  "$(q "SELECT count(*) FROM core.pedo_calculated_value WHERE inputs_hash = encode(sha256(convert_to(inputs_snapshot::text, 'UTF8')), 'hex')")|$(q "SELECT count(*) FROM core.pedo_calculated_value WHERE calculation_fingerprint = encode(sha256(convert_to(jsonb_build_object('spec', 'pedo-calc-fingerprint/1', 'inputs_hash', inputs_hash, 'context', calculation_context - 'calculation_run_id')::text, 'UTF8')), 'hex')")"
ENTRY_TS="$ROOT/tooling/pedo/enter-slope-observation.ts"
check PE21 "Garde-fous : la commande de saisie n'appelle ni le moteur ni l'orchestrateur ; SQL de saisie sans SECURITY DEFINER, sans UPDATE ni DELETE ; aucune fonction SECURITY DEFINER ajoutée ; 56 migrations (0027 → 0029 : correctifs de portée 5D-C2e ; 0030 → 0033 : lot 5D-S1 ; 0034 → 0035 : lot 5D-D2b.1 ; 0036 : lot 5D-D2c ; 0037 : lot 5D-D2c C ; 0038 : lot 5D-D2c D ; 0039 : lot 5D-D2c G1 ; 0040 : lot 5D-D2c F ; 0041 : lot 5D-D2c F2 ; 0042 : lot 5D-D2c H ; 0043 : lot 5D-D2c M2 ; 0044 : lot 4C-D5 ; 0045 : lot 4C-D6)" \
  "0|0|$SECDEF_BASE|56" \
  "$(grep -cE "@foret/pedo-engine|@foret/pedo-restitution|process\.execPath|spawnSync\('node'" "$ENTRY_TS")|$(grep -v '^ *--' "$ROOT/tooling/pedo/slope-entry-insert.sql" "$ROOT/tooling/pedo/slope-entry-context.sql" | grep -ciE 'SECURITY DEFINER|\bUPDATE\b|\bDELETE\b|\bALTER\b|\bDROP\b|\bGRANT\b')|$(q 'SELECT count(*) FROM pg_proc WHERE prosecdef')|$(ls "$DBDIR/migrations" | wc -l | tr -d ' ')"
check PE22 "Aucun diagnostic, interprétation, station ou recommandation ; aucune autre méthode exécutée ; Bruand et D-19 toujours METADATA_ONLY" \
  "0|0|0|METADATA_ONLY,METADATA_ONLY,METADATA_ONLY|2" \
  "$(q 'SELECT count(*) FROM core.pedo_assessment')|$(q 'SELECT count(*) FROM core.pedo_normalization')|$(q "SELECT count(*) FROM core.pedo_calculation_run r JOIN ref.pedo_method_version m ON m.id = r.method_version_id WHERE m.method_code <> 'slope_unit_conversion'")|$(q "SELECT string_agg(content_status, ',' ORDER BY method_code) FROM ref.pedo_method_version WHERE method_code IN ('texture_class_aisne_jamagne_15', 'ru_bruand_2004_texture_horizon', 'ru_bruand_2004_texture_horizon_bulk_density')")|$(q "SELECT count(*) FROM ref.pedo_method_version WHERE content_status = 'SPECIFICATION_LOADED'")"
check PE23 "Traçabilité : chaque saisie et correction journalisée par l'audit existant avec son auteur ; la clôture de la version 1 journalisée comme modification de superseded_at seulement, avec le motif" \
  "$(q "$NOBS")|0|1|superseded_at|t" \
  "$(q "SELECT count(*) FROM audit.audit_event WHERE table_name = 'site_topography_observation' AND operation = 'INSERT'")|$(q "SELECT count(*) FROM audit.audit_event WHERE table_name = 'site_topography_observation' AND operation = 'INSERT' AND actor_user_id IS NULL")|$(q "SELECT count(*) FROM audit.audit_event WHERE table_name = 'site_topography_observation' AND operation = 'UPDATE'")|$(q "SELECT string_agg(k, ',') FROM audit.audit_event e, jsonb_object_keys(e.new_row) k WHERE e.table_name = 'site_topography_observation' AND e.operation = 'UPDATE' AND e.new_row -> k IS DISTINCT FROM e.old_row -> k")|$(q "SELECT bool_and(reason LIKE 'Remplacé par %erreur de lecture (test)') FROM audit.audit_event WHERE table_name = 'site_topography_observation' AND operation = 'UPDATE'")"

# PE24 — corrections concurrentes de la même version : une seule aboutit, l'autre est refusée sans écriture
OBS_E=$(f e14e o.observationId)
entry e24a correct 'oidc|alice' $A_ORG $A_PROP --observation $OBS_E --reason 'correction concurrente A (test)' --slope-value 11 --slope-unit deg --slope-method DEM &
entry e24b correct 'oidc|erin' $A_ORG $A_PROP --observation $OBS_E --reason 'correction concurrente B (test)' --slope-value 12 --slope-unit deg --slope-method DEM &
wait
check PE24 "Corrections concurrentes de la même version : une seule écrite, l'autre refusée (version déjà corrigée ou refus de la base, sans message relayé) ; une seule version en vigueur dans la lignée" \
  "1|1|1" \
  "$( (f e24a o.status; f e24b o.status) | grep -c '^WRITTEN$')|$( (f e24a o.status; f e24b o.status) | grep -cE '^(INVALID|DATABASE_REFUSED)$')|$(q "SELECT count(*) FROM core.site_topography_observation WHERE lineage_id = '$OBS_E' AND superseded_at IS NULL")"

{ echo; echo "Contrôles 5D-C2e : $PASS/$((PASS + FAIL)) PASS"; } >> "$REPORT"
echo "Contrôles 5D-C2e : $PASS/$((PASS + FAIL)) PASS"
[ "$FAIL" = "0" ] && exit 0 || exit 1
