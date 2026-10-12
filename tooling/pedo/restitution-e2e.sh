#!/usr/bin/env bash
# 5D-C2d : parcours de bout en bout de la restitution métier pédologique (LECTURE SEULE), sur une base JETABLE
# (foret_pedo_restit_e2e) créée ici puis supprimée ; la base de test principale n'est jamais ouverte.
# Migrations réelles 0001 → 0026, données synthétiques (fixture-slope.sql de 5D-C2c, inchangé, puis
# fixture-restitution.sql), calculs écrits par l'orchestrateur RÉEL de 5D-C2c, consultations par la commande réelle
# show-pedo-restitution.ts (rôle foret_app, contexte de l'utilisateur, RLS).
# Résultat : docs/phase-a/results/pedo-restitution-e2e.txt ; code 0 seulement si tous les contrôles sont PASS.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/pedo-restitution-e2e.txt"
DB=foret_pedo_restit_e2e
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() { psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT
case "${FORET_TEST_DB:-foret_test}" in "$DB") echo "Base principale et base jetable confondues : refus" >&2; exit 2;; esac

A_ORG=00000000-0000-0000-0000-0000000000a1; B_ORG=00000000-0000-0000-0000-0000000000b1
A_PROP=5c2c0000-0000-0000-0000-0000000000a1; B_PROP=5c2c0000-0000-0000-0000-0000000000b1
UNKNOWN_PROP=5c2d9999-0000-0000-0000-000000000000
T=5c2c1000-0000-0000-0000-00000000000   # préfixe des relevés topographiques T1…T7 (fixtures)
ISS=https://idp.test
q() { psql -X -At -v ON_ERROR_STOP=1 -d $DB -c "$1" 2>&1; }
qa() {  # instruction en foret_app avec contexte, validée : $1 sujet, $2 organisation, $3 SQL
  psql -X -q -At -v ON_ERROR_STOP=1 -d $DB 2>&1 <<SQL | tail -n 1
BEGIN; SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('$ISS', '$1', '$2') \g /dev/null
$3;
COMMIT;
SQL
}
run_engine() {  # orchestrateur réel 5D-C2c : $1 sujet, $2 organisation, $3 propriété, $4 dossier
  node "$ROOT/tooling/pedo/run-slope-conversion.ts" --db $DB --issuer $ISS --subject "$1" --org "$2" --property "$3" --out "$WORK/$4" > "$WORK/$4.out" 2> "$WORK/$4.err"
  echo $? > "$WORK/$4.rc"
}
show() {  # consultation réelle : $1 sujet, $2 organisation, $3 propriété, $4 nom, $5 format (json par défaut)
  node "$ROOT/tooling/pedo/show-pedo-restitution.ts" --db $DB --issuer $ISS --subject "$1" --org "$2" --property "$3" --format "${5:-json}" \
    > "$WORK/$4.out" 2> "$WORK/$4.err"
  echo $? > "$WORK/$4.rc"
}
raw_export() {  # export SQL brut (sans la couche TypeScript) : $1 sujet, $2 organisation, $3 propriété
  psql -X -q -v ON_ERROR_STOP=1 -d $DB -v issuer=$ISS -v subject="$1" -v org="$2" -v property="$3" -f "$ROOT/tooling/pedo/export-restitution.sql" 2>&1 | grep '^{'
}
js() {  # $1 nom de consultation, $2 expression JavaScript sur r (restitution) ; P(n) = point du relevé Tn
  node -e "const r=JSON.parse(require('fs').readFileSync(process.argv[1],'utf8'));const P=(n)=>r.topographyPoints.find(p=>p.lineageId==='${T}'+n);console.log(String($2))" "$WORK/$1.out" 2>&1
}
digest() {  # empreinte du contenu de TOUTES les tables de la base (superutilisateur : RLS non appliquée)
  local sql
  sql=$(q "SELECT string_agg(format('SELECT %L AS t, md5(coalesce(string_agg(x::text, %L ORDER BY x::text), %L)) AS h FROM %I.%I x', n.nspname || '.' || c.relname, '|', '', n.nspname, c.relname), ' UNION ALL ')
             FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE c.relkind IN ('r', 'p') AND n.nspname NOT IN ('pg_catalog', 'information_schema') AND n.nspname NOT LIKE 'pg\\_%'")
  q "SELECT count(*) || ':' || md5(string_agg(t || ':' || h, ',' ORDER BY t)) FROM ($sql) s"
}
PASS=0; FAIL=0
check() {  # $1 id, $2 titre, $3 attendu, $4 obtenu
  if [ "$3" = "$4" ]; then PASS=$((PASS + 1)); v=PASS; else FAIL=$((FAIL + 1)); v=FAIL; fi
  printf '%s %s %s\n' "$1" "$v" "$2" >> "$REPORT"
  [ "$v" = FAIL ] && printf '    attendu : %s\n    obtenu  : %s\n' "$3" "$4" >> "$REPORT"
  printf '%s %s %s\n' "$1" "$v" "$2"
}
{ echo "5D-C2d — restitution métier pédologique de bout en bout — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"; echo; } > "$REPORT"

# Base jetable : migrations réelles et données synthétiques
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $DB OWNER foret_owner" >/dev/null
FORET_DB=$DB bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
for f in fixture-slope.sql fixture-restitution.sql; do
  psql -X -q -v ON_ERROR_STOP=1 -d $DB -f "$ROOT/tooling/pedo/$f" > "$WORK/$f.log" 2>&1 || { echo "données de test en échec ($f)" | tee -a "$REPORT"; cat "$WORK/$f.log" >> "$REPORT"; exit 1; }
done
SECDEF_BASE=$(q "SELECT count(*) FROM pg_proc WHERE prosecdef")
SPEC_BASE=$(q "SELECT string_agg(method_code || '@' || method_version || '=' || content_status || '/' || lifecycle_status, ',' ORDER BY method_code, method_version) FROM ref.pedo_method_version")

# PR01 — avant tout calcul : consultation possible, aucun résultat affiché, aucun calcul lancé, aucune écriture
D0=$(digest)
show 'oidc|alice' $A_ORG $A_PROP c01
check PR01 "Avant calcul : 6 relevés restitués, tous « calcul non lancé », aucun résultat fabriqué ; aucune exécution créée ; base inchangée" \
  "0|6|0|0|NOT_CALCULATED|0|$D0" \
  "$(cat $WORK/c01.rc)|$(js c01 'r.counts.topographyPoints')|$(js c01 'r.counts.activeResults')|$(js c01 'r.counts.historicalResults')|$(js c01 '[...new Set(r.topographyPoints.map(p=>p.calculationState.code))].join()')|$(q 'SELECT count(*) FROM core.pedo_calculation_run')|$(digest)"

# Adoption (décision humaine tracée, hors restitution) et calcul par l'orchestrateur réel de 5D-C2c
qa 'oidc|alice' $A_ORG "INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, reason) SELECT '$A_ORG', id, 'ADOPTED', 'Adoption (test 5D-C2d)' FROM ref.pedo_method_version WHERE method_code = 'slope_unit_conversion' AND method_version = '1'" >/dev/null
run_engine 'oidc|alice' $A_ORG $A_PROP e1
show 'oidc|alice' $A_ORG $A_PROP c02
check PR02 "Consultation après calcul : 6 points, 12 résultats actifs (dont 4 NON_EVALUABLE), aucun historique, tous à jour" \
  "0|WRITTEN|0|6|12|4|0|UP_TO_DATE" \
  "$(cat $WORK/e1.rc)|$(node -e "console.log(JSON.parse(require('fs').readFileSync('$WORK/e1.out','utf8').trim().split('\n').pop()).status)")|$(cat $WORK/c02.rc)|$(js c02 'r.counts.topographyPoints')|$(js c02 'r.counts.activeResults')|$(js c02 'r.counts.nonEvaluableActive')|$(js c02 'r.counts.historicalResults')|$(js c02 '[...new Set(r.topographyPoints.map(p=>p.calculationState.code))].join()')"

FIDELITY_SQL="SELECT string_agg(id || '|' || quantity || '|' || value_status || '|' || coalesce(value_numeric::text, 'null') || '|' || coalesce(unit_code, 'null') || '|' || coalesce(reason_code, 'null') || '|' || array_to_string(missing_criteria, ',') || '|' || inputs_hash || '|' || calculation_fingerprint || '|' || calculation_run_id, ';' ORDER BY id) FROM core.pedo_calculated_value WHERE superseded_at IS NULL AND organization_id = '$A_ORG'"
FIDELITY_JS="r.topographyPoints.flatMap(p=>p.activeResults).sort((a,b)=>a.id<b.id?-1:1).map(x=>[x.id,x.quantity.code,x.status.code,x.valueAsRecorded??'null',x.unit.code??'null',x.reason?.code??'null',x.missingCriteria.join(','),x.inputsHash,x.calculationFingerprint,x.run.id].join('|')).join(';')"
check PR03 "Fidélité : pour chaque résultat actif, valeur (texte exact), unité, statut, motif, critères, empreintes et exécution identiques à la base" \
  "$(q "$FIDELITY_SQL")" "$(js c02 "$FIDELITY_JS")"
check PR04 "Valeurs et unités restituées : 12,5 % → 7,1250° ; 30° → 57,7350 % ; 50 gon → 45,0000° et 100,0000 % ; valeurs brutes, unités et méthodes de mesure d'origine" \
  "7,1250°|12,5000 %|30,0000°|57,7350 %|45,0000°|100,0000 %|50.0 gon clinomètre|12.5 slope_pct|degrés (°)|pourcentage de pente (%)" \
  "$(js c02 "[...P(1).activeResults,...P(2).activeResults,...P(3).activeResults].map(x=>x.display).join('|')+'|'+P(3).versions[0].slope.valueAsRecorded+' '+P(3).versions[0].slope.unit.code+' '+P(3).versions[0].slope.measurementMethod.label+'|'+P(1).versions[0].slope.valueAsRecorded+' '+P(1).versions[0].slope.unit.code+'|'+P(2).activeResults[0].unit.label+'|'+P(2).activeResults[1].unit.label")"
check PR05 "NON_EVALUABLE : statut et motif réellement enregistrés (pente absente, angle de 90°), critères manquants, valeur absente (jamais 0)" \
  "NON_EVALUABLE,NON_EVALUABLE,NON_EVALUABLE,NON_EVALUABLE|SLOPE_NOT_OBSERVED,SLOPE_NOT_OBSERVED,SLOPE_ANGLE_OUT_OF_DOMAIN,SLOPE_ANGLE_OUT_OF_DOMAIN|null,null,null,null|slope_value,slope_value,slope_angle_below_90_degrees,slope_angle_below_90_degrees|NON_EVALUABLE — Pente non relevée|pente non relevée" \
  "$(js c02 "[...P(4).activeResults,...P(5).activeResults].map(x=>x.status.code).join()+'|'+[...P(4).activeResults,...P(5).activeResults].map(x=>x.reason.code).join()+'|'+[...P(4).activeResults,...P(5).activeResults].map(x=>String(x.valueAsRecorded)).join()+'|'+[...P(4).activeResults,...P(5).activeResults].map(x=>x.missingCriteria.join()).join()+'|'+P(4).activeResults[0].display+'|'+P(4).versions[0].slope.display")"
check PR06 "Méthode, version, moteur, exécution, paramètres explicites et contexte figé restitués pour chaque résultat ; provenance de l'observation (visite, auteur, unité de gestion, sol lié)" \
  "slope_unit_conversion|1|@foret/pedo-engine|c2c.1|$(q 'SELECT id FROM core.pedo_calculation_run')|{}|slope_unit_conversion|12|5c2c0006-0000-0000-0000-0000000000a1|1|Observateur (test)|U1 (version 1)|Alice|5c2d2000-0000-0000-0000-000000000001|2" \
  "$(js c02 "[...new Set(r.topographyPoints.flatMap(p=>p.activeResults).map(x=>[x.method.code,x.method.version,x.engine.name,x.engine.version,x.run.id,JSON.stringify(x.run.parameters),x.calculationContext.method_code].join('|')))].join('#')+'|'+r.topographyPoints.flatMap(p=>p.activeResults).filter(x=>x.calculationFingerprint&&x.inputsHash).length+'|'+P(6).versions[0].provenance.visit.id+'|'+P(6).versions[0].provenance.visit.revisionNo+'|'+P(6).versions[0].provenance.visit.observerAsWritten+'|'+P(6).versions[0].provenance.managementUnit+'|'+P(6).versions[0].provenance.recordedByName+'|'+P(6).versions[0].soilObservationId+'|'+r.soilObservationPoints[0].versions[0].horizons.length")"

# Correction du relevé T1 (12,5 % → 14 %), SANS relancer le calcul
RAW_T1_BEFORE=$(q "SELECT md5((to_jsonb(t) - 'superseded_at')::text) FROM core.site_topography_observation t WHERE id = '${T}1'")
qa 'oidc|alice' $A_ORG "INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, slope_value, slope_unit, slope_method, confidence, supersedes_id, supersede_reason) VALUES ('5c2c1000-0000-0000-0000-000000000011', '$A_ORG', '$A_PROP', '5c2c0003-0000-0000-0000-0000000000a1', '5c2c0006-0000-0000-0000-0000000000a1', '5c2c0007-0000-0000-0000-0000000000a1', 'FIELD_MEASUREMENT', 14, 'slope_pct', 'CLINOMETER', 'MEDIUM', '${T}1', 'erreur de lecture (test)')" >/dev/null
show 'oidc|alice' $A_ORG $A_PROP c07
check PR07 "Relevé corrigé, calcul non relancé : état SOURCE_CORRECTED_NOT_RECALCULATED, 2 versions, anciens résultats restitués (source version 1, non courante) ; aucune exécution lancée par la consultation" \
  "SOURCE_CORRECTED_NOT_RECALCULATED|2|HISTORICAL,ACTIVE|7.1250,12.5000|1,1|false,false|1" \
  "$(js c07 "P(1).calculationState.code+'|'+P(1).versions.length+'|'+P(1).versions.map(v=>v.state).join()+'|'+P(1).activeResults.map(x=>x.valueAsRecorded).join()+'|'+P(1).activeResults.map(x=>x.source.versionNo).join()+'|'+P(1).activeResults.map(x=>x.source.isCurrent).join()")|$(q 'SELECT count(*) FROM core.pedo_calculation_run')"

# Recalcul explicite (orchestrateur 5D-C2c), puis consultation
run_engine 'oidc|alice' $A_ORG $A_PROP e2
show 'oidc|alice' $A_ORG $A_PROP c08
check PR08 "Actifs et historiques : T1 version 1 (12,5, HISTORIQUE, brute inchangée) et version 2 (14, EN VIGUEUR, motif) ; 2 résultats actifs (7,9696° ; 14,0000 %) et 2 historiques clos (7,1250 ; 12,5000) avec motif de correction" \
  "0|12.5:HISTORICAL,14.0:ACTIVE|erreur de lecture (test)|7.9696,14.0000|2,2|7.1250,12.5000|true,true|true,true|UP_TO_DATE|12|2|$RAW_T1_BEFORE" \
  "$(cat $WORK/e2.rc)|$(js c08 "P(1).versions.map(v=>v.slope.valueAsRecorded+':'+v.state).join()+'|'+P(1).versions[1].correctionReason+'|'+P(1).activeResults.map(x=>x.valueAsRecorded).join()+'|'+P(1).activeResults.map(x=>x.source.versionNo).join()+'|'+P(1).historicalResults.map(x=>x.valueAsRecorded).join()+'|'+P(1).historicalResults.map(x=>x.supersededAt!==null).join()+'|'+P(1).activeResults.map(x=>x.correctionReason!==null&&x.supersedesId!==null).join()+'|'+P(1).calculationState.code+'|'+r.counts.activeResults+'|'+r.counts.historicalResults")|$(q "SELECT md5((to_jsonb(t) - 'superseded_at')::text) FROM core.site_topography_observation t WHERE id = '${T}1'")"

# Nouveau relevé T7, jamais calculé : la consultation ne lance aucun calcul
qa 'oidc|alice' $A_ORG "INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, slope_value, slope_unit, slope_method, confidence) VALUES ('${T}7', '$A_ORG', '$A_PROP', '5c2c0003-0000-0000-0000-0000000000a1', 'DOCUMENT_TRANSCRIPTION', 'fiche T7 (test)', '2026-06-02', 3, 'gon', 'MAP', 'LOW')" >/dev/null
RUNS=$(q 'SELECT count(*) FROM core.pedo_calculation_run'); VALS=$(q 'SELECT count(*) FROM core.pedo_calculated_value')
D1=$(digest)
show 'oidc|alice' $A_ORG $A_PROP c09
show 'oidc|alice' $A_ORG $A_PROP c09t text
show 'oidc|dave' $A_ORG $A_PROP c13
show 'oidc|carol' $A_ORG $A_PROP c12
show 'oidc|bob' $B_ORG $A_PROP c11
show 'oidc|bob' $B_ORG $UNKNOWN_PROP c11u
show 'oidc|bob' $B_ORG $B_PROP c14
RAW_CAROL=$(raw_export 'oidc|carol' $A_ORG $A_PROP)
RAW_BOB_A=$(raw_export 'oidc|bob' $B_ORG $A_PROP)
D2=$(digest)
check PR09 "Relevé jamais calculé : « calcul non lancé », aucun résultat affiché ; valeur brute restituée (3 gon, lecture sur carte, transcription)" \
  "NOT_CALCULATED|0|0|3.0 gon lecture sur carte|transcription d'un document|fiche T7 (test)" \
  "$(js c09 "P(7).calculationState.code+'|'+P(7).activeResults.length+'|'+P(7).historicalResults.length+'|'+P(7).versions[0].slope.valueAsRecorded+' '+P(7).versions[0].slope.unit.code+' '+P(7).versions[0].slope.measurementMethod.label+'|'+P(7).versions[0].provenance.sourceKind.label+'|'+P(7).versions[0].provenance.sourceLocator")"
check PR10 "Aucune écriture : 7 consultations (4 utilisateurs, 2 formats) et 2 lectures brutes ; contenu de toutes les tables identique ; ni exécution ni valeur ajoutée" \
  "$D1|$RUNS|$VALS" "$D2|$(q 'SELECT count(*) FROM core.pedo_calculation_run')|$(q 'SELECT count(*) FROM core.pedo_calculated_value')"
check PR11 "Isolation : B sur la propriété de A refusé (code 2), message identique à celui d'une propriété inexistante ; aucun identifiant ni libellé de A dans la sortie" \
  "2|2|identique|0" \
  "$(cat $WORK/c11.rc)|$(cat $WORK/c11u.rc)|$( [ "$(cat $WORK/c11.out)" = "$(cat $WORK/c11u.out)" ] && echo identique || echo différent)|$(cat $WORK/c11.out $WORK/c11.err | grep -c -e "$A_PROP" -e '5c2c1000' -e 'Propriété 5D-C2c A')"
check PR12 "Habilitation : Carol (organisation A, sans accès à la propriété) refusée ; export brut vide (propriété, relevés, sol, horizons, résultats) : aucune fuite par jointure" \
  "2|false|null|0|0|0|0" \
  "$(cat $WORK/c12.rc)|$(node -e "const x=JSON.parse(process.argv[1]);console.log([x.propertyVisible,JSON.stringify(x.property),x.topography.length,x.soilObservations.length,x.horizons.length,x.values.length].join('|'))" "$RAW_CAROL")"
check PR13 "Lecture seule autorisée : Dave (habilitation en lecture) obtient la même restitution qu'Alice" \
  "0|identique" "$(cat $WORK/c13.rc)|$( [ "$(cat $WORK/c13.out)" = "$(cat $WORK/c09.out)" ] && echo identique || echo différent)"
check PR14 "B sur sa propriété : 1 relevé, calcul non lancé (pas d'adoption par B), rien de A" \
  "0|1|NOT_CALCULATED|0|0" \
  "$(cat $WORK/c14.rc)|$(js c14 'r.counts.topographyPoints')|$(js c14 'r.topographyPoints[0].calculationState.code')|$(js c14 'r.counts.activeResults')|$(grep -c -e "$A_PROP" -e '5c2c1000-0000-0000-0000-00000000000' -e 'Propriété 5D-C2c A' -e 'Alice' $WORK/c14.out)"
check PR15 "Métadonnées : export brut de B sur la propriété de A vide ; aucune méthode, exécution ou empreinte de A exposée" \
  "false|null|0|0|0|0|0" \
  "$(node -e "const x=JSON.parse(process.argv[1]);console.log([x.propertyVisible,JSON.stringify(x.property),x.topography.length,x.soilObservations.length,x.horizons.length,x.values.length].join('|'))" "$RAW_BOB_A")|$(printf '%s' "$RAW_BOB_A" | grep -c -e 'slope_unit_conversion' -e '@foret/pedo-engine')"
SQLF="$ROOT/tooling/pedo/export-restitution.sql"
check PR16 "Garde-fous du code de lecture : aucune instruction d'écriture ni SECURITY DEFINER, transaction annulée (ROLLBACK) ; la commande n'appelle ni le moteur ni l'orchestrateur ; aucune fonction SECURITY DEFINER ajoutée" \
  "0|ROLLBACK;|0|$SECDEF_BASE" \
  "$(grep -v '^ *--' "$SQLF" | grep -ciE '\b(INSERT|UPDATE|DELETE|CREATE|ALTER|DROP|GRANT|TRUNCATE|COPY)\b|SECURITY DEFINER|COMMIT')|$(grep -v '^ *--' "$SQLF" | grep -v '^\s*$' | tail -n 1)|$(grep -cE 'pedo-engine|run-slope-conversion|insert\.sql' "$ROOT/tooling/pedo/show-pedo-restitution.ts")|$(q 'SELECT count(*) FROM pg_proc WHERE prosecdef')"
check PR17 "Rendu texte : lecture seule, avertissements (ni diagnostic ni recommandation), EN VIGUEUR / HISTORIQUE, NON_EVALUABLE avec motif, calcul non lancé" \
  "0|1|1|1|1|1" \
  "$(cat $WORK/c09t.rc)|$(grep -c '^RESTITUTION PÉDOLOGIQUE — LECTURE SEULE' $WORK/c09t.out)|$(grep -c 'ni un diagnostic pédologique, ni une interprétation de station forestière, ni une recommandation' $WORK/c09t.out)|$(grep -q 'EN VIGUEUR' $WORK/c09t.out && grep -q 'HISTORIQUE' $WORK/c09t.out && echo 1 || echo 0)|$(grep -q 'NON_EVALUABLE — Pente non relevée \[statut NON_EVALUABLE ; motif SLOPE_NOT_OBSERVED\]' $WORK/c09t.out && echo 1 || echo 0)|$(grep -c '\[NOT_CALCULATED\]' $WORK/c09t.out)"

# PR18 — méthode remplacée depuis (base jetable seulement) : les résultats historiques gardent leur méthode d'origine
psql -X -q -v ON_ERROR_STOP=1 -d $DB >/dev/null 2>&1 <<'SQL'
SET ROLE foret_owner;
INSERT INTO ref.pedo_method_version (id, method_code, method_version, kind, project_role, title, source_citation, produces, specification, content_status, lifecycle_status,
                                     rights_basis, license, distribution_status, corroboration_status, source_status)
  VALUES ('5c2d9000-0000-0000-0000-000000000002', 'slope_unit_conversion', 'test-2', 'CALCULATION', 'TEST_ONLY', 'Version de remplacement (TEST, base jetable)', 'TEST',
          ARRAY['SLOPE_DEGREE', 'SLOPE_PERCENT'], '{}', 'METADATA_ONLY', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST');
UPDATE ref.pedo_method_version SET lifecycle_status = 'REPLACED', replaced_by_id = '5c2d9000-0000-0000-0000-000000000002' WHERE method_code = 'slope_unit_conversion' AND method_version = '1';
SQL
show 'oidc|alice' $A_ORG $A_PROP c18
check PR18 "Méthode remplacée depuis : 12 actifs et 2 historiques toujours restitués, avec slope_unit_conversion version 1, statut REPLACED et remplaçante signalée" \
  "0|12|2|slope_unit_conversion|1|REPLACED|slope_unit_conversion@test-2" \
  "$(cat $WORK/c18.rc)|$(js c18 'r.counts.activeResults')|$(js c18 'r.counts.historicalResults')|$(js c18 "[...new Set(r.topographyPoints.flatMap(p=>[...p.activeResults,...p.historicalResults]).map(x=>[x.method.code,x.method.version,x.method.lifecycleStatus,x.method.replacedBy].join('|')))].join('#')")"
check PR19 "Méthodes bloquées inchangées (Bruand, D-19 METADATA_ONLY ; 2 méthodes exécutables), seule la version de test du parcours ajoutée ; adoptions inchangées par les consultations" \
  "METADATA_ONLY,METADATA_ONLY,METADATA_ONLY|2|1" \
  "$(q "SELECT string_agg(content_status, ',' ORDER BY method_code) FROM ref.pedo_method_version WHERE method_code IN ('texture_class_aisne_jamagne_15', 'ru_bruand_2004_texture_horizon', 'ru_bruand_2004_texture_horizon_bulk_density')")|$(q "SELECT count(*) FROM ref.pedo_method_version WHERE content_status = 'SPECIFICATION_LOADED'")|$(q 'SELECT count(*) FROM core.pedo_method_adoption')"
check PR20 "Aucun diagnostic, interprétation, station ou recommandation créé ; aucune clé de ce type dans la restitution" \
  "0|0|0|0" \
  "$(q 'SELECT count(*) FROM core.pedo_assessment')|$(q 'SELECT count(*) FROM core.pedo_normalization')|$(q "SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname IN ('core', 'inv', 'ref') AND c.relname ~ '(station|recommend|suitab|diagnos)'")|$(js c18 "JSON.stringify(r,(k,v)=>v).match(/\"[a-zA-Z]*(diagnos|station|recommend|suitab|essence|assessment)[a-zA-Z]*\":/gi)?.length??0")"
check PR21 "Non-régression 5D-C2c : empreintes des 14 valeurs toujours conformes (inputs_hash, empreinte du calcul) après les consultations" \
  "14|14" \
  "$(q "SELECT count(*) FILTER (WHERE inputs_hash = encode(sha256(convert_to(inputs_snapshot::text, 'UTF8')), 'hex')) || '|' || count(*) FILTER (WHERE calculation_fingerprint = encode(sha256(convert_to(jsonb_build_object('spec', 'pedo-calc-fingerprint/1', 'inputs_hash', inputs_hash, 'context', calculation_context - 'calculation_run_id')::text, 'UTF8')), 'hex')) FROM core.pedo_calculated_value WHERE organization_id = '$A_ORG'")"

{ echo; echo "Empreinte du contenu de la base (tables:md5) avant / après les consultations de PR10 : $D1 / $D2"; } >> "$REPORT"
cp "$WORK/c09t.out" "$OUT/pedo-restitution-sample.txt"; cp "$WORK/c09.out" "$OUT/pedo-restitution-sample.json"
{ echo; echo "Contrôles 5D-C2d : $PASS/$((PASS + FAIL)) PASS"; } >> "$REPORT"
echo "Contrôles 5D-C2d : $PASS/$((PASS + FAIL)) PASS"
[ "$FAIL" = "0" ] && exit 0 || exit 1
