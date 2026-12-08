#!/usr/bin/env bash
# 5D-D2c lot F2 : orchestrateur de cubage de bout en bout (lecture seule), sur une base JETABLE (foret_cubage_e2e) créée ici puis
# supprimée ; la base de test principale (FORET_TEST_DB) n'est jamais ouverte. Migrations réelles 0001 → 0041, données
# SYNTHÉTIQUES (fixture-cubage-campaign.sql), exécution explicite par l'orchestrateur réel (run-cubage-campaign.ts, rôle foret_app).
# Lot F3 : groupes d'affectation 0011 FICTIFS saisis après les premiers contrôles (CC-15 → CC-18), présentés comme suggestions.
# Résultat : docs/phase-a/results/cubage-campaign-e2e.txt ; code 0 seulement si tous les contrôles sont PASS.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/cubage-campaign-e2e.txt"
DB=foret_cubage_e2e
WORK="$(mktemp -d)"
mkdir -p "$OUT"
cleanup() { psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1; rm -rf "$WORK"; }
trap cleanup EXIT
case "${FORET_TEST_DB:-foret_test}" in "$DB") echo "Base principale et base jetable confondues : refus" >&2; exit 2;; esac

A_ORG=00000000-0000-0000-0000-0000000000a1; B_ORG=00000000-0000-0000-0000-0000000000b1
EST=f2e00007-0000-0000-0000-000000000001
ISS=https://idp.test
q() { psql -X -At -v ON_ERROR_STOP=1 -d $DB -c "$1" 2>&1; }
run() {  # $1 sujet, $2 organisation, $3 dossier, $4… options
  node "$ROOT/tooling/inventory/run-cubage-campaign.ts" --db $DB --issuer $ISS --subject "$1" --org "$2" --campaign F2_CAMP --out "$WORK/$3" "${@:4}" > "$WORK/$3.out" 2> "$WORK/$3.err"
  echo $? > "$WORK/$3.rc"
}
# Lecture d'une expression JavaScript évaluée sur le rapport JSON (variable r).
js() { node -e "const r=JSON.parse(require('fs').readFileSync(process.argv[1],'utf8'));const v=(${2});console.log(typeof v==='string'?v:JSON.stringify(v))" "$WORK/$1/cubage-campaign-report.json" 2>&1; }
PASS=0; FAIL=0
check() {  # $1 id, $2 titre, $3 attendu, $4 obtenu
  if [ "$3" = "$4" ]; then PASS=$((PASS + 1)); v=PASS; else FAIL=$((FAIL + 1)); v=FAIL; fi
  printf '%s %s %s\n' "$1" "$v" "$2" >> "$REPORT"
  [ "$v" = FAIL ] && printf '    attendu : %s\n    obtenu  : %s\n' "$3" "$4" >> "$REPORT"
  printf '%s %s %s\n' "$1" "$v" "$2"
}
{ echo "5D-D2c lot F2 — orchestrateur de cubage de bout en bout — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"; echo; } > "$REPORT"

psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $DB OWNER foret_owner" >/dev/null
FORET_DB=$DB bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $DB -f "$ROOT/tooling/inventory/fixture-cubage-campaign.sql" > "$WORK/fixture.log" 2>&1 || { echo "fixture en échec" | tee -a "$REPORT"; cat "$WORK/fixture.log" >> "$REPORT"; exit 1; }
SNAP="SELECT md5(string_agg(t || ':' || n, ',' ORDER BY t)) FROM (SELECT 'tm' AS t, count(*)::text AS n FROM inv.tree_measurement UNION ALL SELECT 'run', count(*)::text FROM inv.volume_calculation_run
  UNION ALL SELECT 'val', count(*)::text FROM inv.volume_calculated_value UNION ALL SELECT 'asg', count(*)::text FROM inv.plot_management_unit_assignment UNION ALL SELECT 'audit', count(*)::text FROM audit.audit_event) s"
BEFORE=$(q "$SNAP")

# 1. Exécution explicite (alice), estimateur choisi.
run 'oidc|alice' $A_ORG run1 --estimator $EST
check CC-01 'Exécution : code 0 ; aucune correspondance manquante ; inventaire et cubage calculés' \
  '0|[]|COMPUTED|COMPUTED' "$(cat "$WORK/run1.rc")|$(js run1 'r.correspondenceIssues')|$(js run1 'r.inventory.status')|$(js run1 'r.cubage.status')"
check CC-02 'Volumes par arbre (méthode FICTIVE v = d²/1000) : 0,4 / 0,9 / 0,4 / 0,9 / 0,4 m³, tous calculés' \
  '0.4,0.9,0.4,0.9,0.4' "$(js run1 'r.cubage.trees.map(t=>Math.round(t.volumeM3*1e9)/1e9).join(",")')"
check CC-03 'Campagne : total 3 m³ (« 3,000 m³ », COMPLET) ; à l’hectare par l’estimateur choisi : 3 / 0,15 ha = 20 m³/ha' \
  '3,000 m³|COMPLET|20' "$(js run1 'r.summaries[0].volume.display.replace(/ /g," ")+"|"+r.summaries[0].label+"|"+Math.round(r.cubage.rows.find(x=>x.metric==="volume_ha"&&x.group.kind==="total").value.value*1e9)/1e9')"
check CC-04 'UG-A (P1, P2) : 17 m³/ha, total 170 m³ (surface validée 10 ha) ; UG-B (P3) : 26 m³/ha, total non évaluable (surface non validée), une seule placette signalée' \
  '17|170|26|UNIT_AREA_NOT_VALIDATED|STANDARD_ERROR_NOT_COMPUTABLE_FEWER_THAN_TWO_PLOTS' \
  "$(js run1 '(()=>{const a=r.units.units.find(u=>u.unitRef==="f2e00003-0000-0000-0000-000000000001"),b=r.units.units.find(u=>u.unitRef==="f2e00003-0000-0000-0000-000000000002");return [Math.round(a.volumePerHa.value*1e9)/1e9,Math.round(a.volumeTotal.value*1e9)/1e9,Math.round(b.volumePerHa.value*1e9)/1e9,b.volumeTotal.reason,b.notes[1]].join("|")})()')"
check CC-05 'Arbre ajouté au relevé de P3 après la version 2 du protocole de campagne : détecté (relevé sous la version 1) ; aucun indéterminé' \
  'f2e0000d-0000-0000-0000-000000000005:1>2|0' "$(js run1 'r.lateTrees.late.map(x=>x.treeId+":"+x.revisionSequence+">"+x.laterSequence).join(",")+"|"+r.lateTrees.undetermined.length')"
check CC-06 'Simulation EXPÉRIMENTALE : jamais admissible comme référence' 'false|true' \
  "$(js run1 'r.cubage.referenceEligibility.eligible+"|"+r.cubage.referenceEligibility.reasons.includes("EXPERIMENTAL_METHOD_USED")')"
check CC-07 'Rapport texte écrit (volumes à trois décimales)' '1' "$(grep -c 'à l.hectare 17,000' "$WORK/run1/cubage-campaign-report.txt")"

# 2. Sans estimateur : jamais déduit.
run 'oidc|alice' $A_ORG run2
check CC-08 'Sans estimateur choisi : constat ESTIMATOR_NOT_CHOSEN, aucune valeur à l’hectare (ni campagne ni UG), volumes par arbre inchangés' \
  'true|ESTIMATOR_MISSING|ESTIMATOR_MISSING|3' \
  "$(js run2 'r.correspondenceIssues.includes("ESTIMATOR_NOT_CHOSEN")+"|"+r.inventory.perHa.reason+"|"+r.units.units[0].volumePerHa.reason+"|"+Math.round(r.cubage.trees.reduce((s,t)=>s+t.volumeM3,0)*1e9)/1e9')"

# Lot G2 : fichiers pour Excel en français, produits à chaque exécution.
xl() { sed -n "$2p" "$WORK/$1/excel/synthese.csv" | tr -d '\r' | sed 's/^\xEF\xBB\xBF//' | cut -d';' -f1-8; }
check CC-11 'Fichiers pour Excel (G2) : cinq fichiers ; synthèse « Total;COMPLET;3,000 » et 20,000 m³/ha, virgule décimale' \
  '5|Total;COMPLET;3,000;CALCULÉ;;20,000;CALCULÉ;' "$(ls "$WORK/run1/excel" | wc -l | tr -d ' ')|$(xl run1 2)"
check CC-12 'Sans estimateur : à l’hectare vide, NON ÉVALUABLE avec motif, jamais 0' \
  'Total;COMPLET;3,000;CALCULÉ;;;NON ÉVALUABLE;ESTIMATOR_MISSING' "$(xl run2 2)"

# Lot G2b : stères avec un coefficient FICTIF choisi pour le test (jamais de coefficient par défaut).
printf '\xEF\xBB\xBFvaleur;sens;source;contexte;justification;choisi_par;choisi_le\r\n1,5;STERE_PER_M3;Coefficient FICTIF (test);bûches de 1 m (test);test;gestionnaire-test;2026-12-08\r\n' > "$WORK/coef.csv"
run 'oidc|alice' $A_ORG run4 --estimator $EST --stere-coefficient "$WORK/coef.csv"
check CC-13 'Stères (G2b) : coefficient choisi 1,5 st/m³ → 3,000 m³ = 4,500 st ; m³ inchangés ; fichier conversion-steres.csv' \
  '0|6|Total;COMPLET;3,000;CALCULÉ;;20,000;CALCULÉ;|4,500;CALCULÉ;' \
  "$(cat "$WORK/run4.rc")|$(ls "$WORK/run4/excel" | wc -l | tr -d ' ')|$(xl run4 2)|$(sed -n 2p "$WORK/run4/excel/synthese.csv" | tr -d '\r' | cut -d';' -f13-15)"
printf 'valeur;sens;source;contexte;justification;choisi_par;choisi_le\r\n1,5;STERE_PER_M3;;bûches;test;g;2026-12-08\r\n' > "$WORK/coef-bad.csv"
run 'oidc|alice' $A_ORG run5 --estimator $EST --stere-coefficient "$WORK/coef-bad.csv"
check CC-14 'Coefficient sans source : refus (code 2) avant tout calcul, aucun fichier' '2|false|1' \
  "$(cat "$WORK/run5.rc")|$([ -d "$WORK/run5" ] && echo true || echo false)|$(grep -c 'champs vides : source' "$WORK/run5.err")"

# 3. Cloisonnement et lecture seule.
run 'oidc|bob' $B_ORG run3 --estimator $EST
check CC-09 'Autre organisation : campagne invisible, refus (code 2), aucun rapport' '2|false' "$(cat "$WORK/run3.rc")|$([ -f "$WORK/run3/cubage-campaign-report.json" ] && echo true || echo false)"
check CC-10 'Lecture seule : arbres, exécutions, valeurs, rattachements et journal d’audit inchangés par les exécutions' "$BEFORE" "$(q "$SNAP")"

# 4. Lot F3 : groupes d'affectation 0011 (décisions humaines FICTIVES, saisies après les contrôles précédents) présentés comme
#    SUGGESTIONS ; le rattachement 0040 reste la référence ; lecture seule.
G1=f3e00001-0000-0000-0000-000000000001; G2=f3e00001-0000-0000-0000-000000000002; G3=f3e00001-0000-0000-0000-000000000003
G4=f3e00001-0000-0000-0000-000000000004; G5=f3e00001-0000-0000-0000-000000000005
PROP=f2e00000-0000-0000-0000-0000000000a1; PL=f2e0000b-0000-0000-0000-00000000000
psql -X -q -v ON_ERROR_STOP=1 -d $DB > "$WORK/groups.log" 2>&1 <<SQL || { echo "groupes 0011 en échec" | tee -a "$REPORT"; cat "$WORK/groups.log" >> "$REPORT"; }
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('$ISS', 'oidc|alice', '$A_ORG') \g /dev/null
INSERT INTO inv.assignment_group (id, organization_id, property_id, plot_id, level, status, basis, decision_note) VALUES
  ('$G1', '$A_ORG', '$PROP', '${PL}1', 'management_unit', 'confirmed', 'human_decision', 'UG lue sur la fiche (test)'),
  ('$G2', '$A_ORG', '$PROP', '${PL}2', 'management_unit', 'confirmed', 'human_decision', 'UG lue sur la fiche (test)'),
  ('$G3', '$A_ORG', '$PROP', '${PL}3', 'management_unit_version', 'confirmed', 'human_decision', 'Version lue sur la fiche (test)'),
  ('$G4', '$A_ORG', '$PROP', '${PL}1', 'management_unit_version', 'candidate', 'deduced', NULL),
  ('$G5', '$A_ORG', '$PROP', '${PL}2', 'forest_parcel', 'confirmed', 'human_decision', 'Parcelle lue sur la fiche (test)');
INSERT INTO inv.assignment_target (organization_id, property_id, group_id, management_unit_id, management_unit_version_id, forest_parcel_id) VALUES
  ('$A_ORG', '$PROP', '$G1', 'f2e00002-0000-0000-0000-000000000001', NULL, NULL),
  ('$A_ORG', '$PROP', '$G2', 'f2e00002-0000-0000-0000-000000000002', NULL, NULL),
  ('$A_ORG', '$PROP', '$G3', NULL, 'f2e00003-0000-0000-0000-000000000001', NULL),
  ('$A_ORG', '$PROP', '$G4', NULL, 'f2e00003-0000-0000-0000-000000000002', NULL),
  ('$A_ORG', '$PROP', '$G5', NULL, NULL, 'f2e00001-0000-0000-0000-000000000001');
COMMIT;
SQL
SNAP3="SELECT md5(string_agg(t || ':' || n, ',' ORDER BY t)) FROM (SELECT 'grp' AS t, count(*)::text AS n FROM inv.assignment_group UNION ALL SELECT 'tgt', count(*)::text FROM inv.assignment_target
  UNION ALL SELECT 'asg', count(*)::text FROM inv.plot_management_unit_assignment UNION ALL SELECT 'sup', count(*)::text FROM inv.assignment_group WHERE superseded_at IS NOT NULL
  UNION ALL SELECT 'audit', count(*)::text FROM audit.audit_event) s"
BEFORE3=$(q "$SNAP3")
run 'oidc|alice' $A_ORG run6 --estimator $EST
check CC-15 'Suggestions 0011 (F3) : P1 CONCORDANTE (UG-A) ; P2 DIVERGENTE (OTHER_UNIT) ; P3 DIVERGENTE (OTHER_VERSION) ; candidate écartée ; niveau parcelle non exporté' \
  "0|${PL}1:CONCORDANT:-,${PL}2:DIVERGENT:OTHER_UNIT,${PL}3:DIVERGENT:OTHER_VERSION|$G4:NOT_CONFIRMED:candidate|1/2/0" \
  "$(cat "$WORK/run6.rc")|$(js run6 'r.unitSuggestions.rows.map(x=>x.plotId+":"+x.verdict+":"+(x.detail??"-")).join(",")')|$(js run6 'r.unitSuggestions.ignored.map(x=>x.groupId+":"+x.reason).join(",")')|$(js run6 'r.unitSuggestions.counts.concordant+"/"+r.unitSuggestions.counts.divergent+"/"+r.unitSuggestions.counts.noLink')"
check CC-16 'Le rattachement 0040 fait référence : volumes par UG et synthèse identiques à l’exécution sans suggestion ; rapport texte : divergence signalée' \
  'true|true|1' \
  "$(node -e "const f=require('fs'),a=JSON.parse(f.readFileSync(process.argv[1],'utf8')),b=JSON.parse(f.readFileSync(process.argv[2],'utf8'));console.log(JSON.stringify(a.units)===JSON.stringify(b.units))" "$WORK/run1/cubage-campaign-report.json" "$WORK/run6/cubage-campaign-report.json")|$(node -e "const f=require('fs'),a=JSON.parse(f.readFileSync(process.argv[1],'utf8')),b=JSON.parse(f.readFileSync(process.argv[2],'utf8'));console.log(JSON.stringify(a.summaries)===JSON.stringify(b.summaries))" "$WORK/run1/cubage-campaign-report.json" "$WORK/run6/cubage-campaign-report.json")|$(grep -c "Placette ${PL}2 : suggestion UG-B — DIVERGENTE (rattachement 0040 : UG-A v1) ; OTHER_UNIT" "$WORK/run6/cubage-campaign-report.txt")"
check CC-17 'Fichiers pour Excel : suggestions-ug.csv en plus (6 fichiers) ; synthese, ug, arbres et methodes identiques ; lisez-moi : seul 0040 sert aux volumes' \
  "6|true|${PL}3;$G3;version d’UG;observed_location;UG-A v1;UG-B v1;DIVERGENTE;OTHER_VERSION|1" \
  "$(ls "$WORK/run6/excel" | wc -l | tr -d ' ')|$(for n in synthese ug arbres methodes; do cmp -s "$WORK/run1/excel/$n.csv" "$WORK/run6/excel/$n.csv" || echo diff; done | grep -c diff | sed 's/^0$/true/;s/^[1-9].*/false/')|$(sed -n 4p "$WORK/run6/excel/suggestions-ug.csv" | tr -d '\r' | cut -d';' -f1-8)|$(grep -c 'Seul le rattachement 0040 décidé par placette sert aux volumes' "$WORK/run6/excel/lisez-moi.txt")"
check CC-18 'Lecture seule (F3) : groupes, cibles, hypothèses closes, rattachements 0040 et journal d’audit inchangés ; aucun rattachement créé' "$BEFORE3" "$(q "$SNAP3")"

echo >> "$REPORT"
TOTAL=$((PASS + FAIL))
if [ "$FAIL" = "0" ]; then echo "Contrôles de bout en bout de l'orchestrateur de cubage : $PASS/$TOTAL PASS" | tee -a "$REPORT"; exit 0
else echo "Contrôles de bout en bout de l'orchestrateur de cubage : FAIL ($FAIL/$TOTAL)" | tee -a "$REPORT"; exit 1; fi
