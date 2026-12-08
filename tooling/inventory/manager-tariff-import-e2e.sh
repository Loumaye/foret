#!/usr/bin/env bash
# 5D-D2c lot H : saisie d'un barème personnel du gestionnaire de bout en bout (import-manager-tariff.ts), sur une base JETABLE
# (foret_tariff_e2e) créée ici puis supprimée ; la base de test principale (FORET_TEST_DB) n'est jamais ouverte. Migrations réelles
# 0001 → 0042, barèmes FICTIFS écrits ici (volumes inventés pour le contrôle du code, jamais un tarif réel ni un extrait d'ouvrage).
# Résultat : docs/phase-a/results/manager-tariff-import-e2e.txt ; code 0 seulement si tous les contrôles sont PASS.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DBDIR="$ROOT/packages/db"
OUT="$ROOT/docs/phase-a/results"
REPORT="$OUT/manager-tariff-import-e2e.txt"
DB=foret_tariff_e2e
WORK="$(mktemp -d)"
VERIFY="$ROOT/tooling/inventory/.tariff-e2e-verify-$$.ts"
mkdir -p "$OUT"
cleanup() { psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1; rm -rf "$WORK" "$VERIFY"; }
trap cleanup EXIT
case "${FORET_TEST_DB:-foret_test}" in "$DB") echo "Base principale et base jetable confondues : refus" >&2; exit 2;; esac

A_ORG=00000000-0000-0000-0000-0000000000a1
q() { psql -X -At -v ON_ERROR_STOP=1 -d $DB -c "$1" 2>&1; }
imp() {  # $1 nom du cas, $2 sujet, $3 fichier CSV, $4… options
  node "$ROOT/tooling/inventory/import-manager-tariff.ts" --db $DB --issuer https://idp.test --subject "$2" --org $A_ORG --csv "$WORK/$3" \
    --author 'gestionnaire-test' --species quercus_petraea --bounds LOWER_INCLUDED_UPPER_EXCLUDED --volume-kind BOIS_FORT_TIGE \
    --volume-label 'Volume fictif (test)' --bark OVER_BARK --top-cut-cm 7 "${@:4}" > "$WORK/$1.out" 2> "$WORK/$1.err"
  echo $? > "$WORK/$1.rc"
}
field() { node -e "try{const r=JSON.parse(require('fs').readFileSync(process.argv[1],'utf8'));const v=r[process.argv[2]];console.log(Array.isArray(v)?v.join(','):String(v))}catch(e){console.log('ILLISIBLE')}" "$WORK/$1.out" "$2"; }
PASS=0; FAIL=0
check() {  # $1 id, $2 titre, $3 attendu, $4 obtenu
  if [ "$3" = "$4" ]; then PASS=$((PASS + 1)); v=PASS; else FAIL=$((FAIL + 1)); v=FAIL; fi
  printf '%s %s %s\n' "$1" "$v" "$2" >> "$REPORT"
  [ "$v" = FAIL ] && printf '    attendu : %s\n    obtenu  : %s\n' "$3" "$4" >> "$REPORT"
  printf '%s %s %s\n' "$1" "$v" "$2"
}
{ echo "5D-D2c lot H — saisie d'un barème personnel de bout en bout — $(date -u +%Y-%m-%dT%H:%M:%SZ)"; echo "Serveur : $(psql -X -At -d postgres -c 'SELECT version()')"; echo; } > "$REPORT"

psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DBDIR/scripts/bootstrap.sql" >/dev/null
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null 2>&1
psql -X -q -d postgres -c "CREATE DATABASE $DB OWNER foret_owner" >/dev/null
FORET_DB=$DB bash "$DBDIR/scripts/migrate.sh" > "$WORK/migrate.log" 2>&1 || { echo "migrations en échec" | tee -a "$REPORT"; cat "$WORK/migrate.log" >> "$REPORT"; exit 1; }
psql -X -q -v ON_ERROR_STOP=1 -d $DB > "$WORK/fixture.log" 2>&1 <<'SQL' || { echo "fixture en échec" | tee -a "$REPORT"; exit 1; }
BEGIN;
SET LOCAL ROLE foret_owner;
INSERT INTO core.organization (id, name) VALUES ('00000000-0000-0000-0000-0000000000a1', 'ORG_A');
INSERT INTO core.app_user (id, email, display_name, auth_issuer, auth_subject) VALUES
  ('00000000-0000-0000-0000-0000000000a2', 'alice@a.test', 'Alice', 'https://idp.test', 'oidc|alice'),
  ('00000000-0000-0000-0000-0000000000a4', 'dave@a.test', 'Dave', 'https://idp.test', 'oidc|dave');
INSERT INTO core.membership (organization_id, user_id, role) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', 'manager'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a4', 'read_only');
COMMIT;
SQL
printf 'd_min;d_max;volume\r\n17,5;22,5;0,45\r\n22,5;27,5;0,72\r\n27,5;32,5;1,05\r\n' > "$WORK/one.csv"
printf 'd_min;d_max;h_min;h_max;volume\n17,5;22,5;5;10;0,30\n17,5;22,5;10;15;0,42\n22,5;27,5;5;10;0,48\n' > "$WORK/hole.csv"
printf 'd;h;volume;source\n20;;0,45;relecture du carnet (test)\n25;;0,72;relecture du carnet (test)\n' > "$WORK/checks.csv"
COUNT="SELECT (SELECT count(*) FROM ref.volume_method_version) || '|' || (SELECT count(*) FROM ref.volume_method_origin)"

imp dry 'oidc|alice' one.csv --code BAREME_FICTIF --version 1 --name 'Barème FICTIF' --origin OWN_MEASUREMENTS --source 'Carnet FICTIF' --checks "$WORK/checks.csv" --dry-run
check TI-01 'Contrôle seul (--dry-run) : barème lu et contrôlé, deux valeurs de contrôle, rien d’écrit' \
  '0|CHECKED_NOT_WRITTEN|LOCAL_TARIFF|2|0|0' "$(cat "$WORK/dry.rc")|$(field dry status)|$(field dry family)|$(field dry checks)|$(q "$COUNT")"

imp own 'oidc|alice' one.csv --code BAREME_FICTIF --version 1 --name 'Barème FICTIF' --origin OWN_MEASUREMENTS --source 'Carnet FICTIF' --checks "$WORK/checks.csv"
OWN_ID=$(field own methodVersionId)
check TI-02 'Mesures du gestionnaire : écrit en BROUILLON, tarif local, données propres, non diffusable, fourni par le gestionnaire ; origine déclarée par Alice' \
  '0|WRITTEN_DRAFT|DRAFT|LOCAL_TARIFF|OWN_DATA|NOT_DIFFUSIBLE|PROVIDED_BY_MANAGER|OWN_MEASUREMENTS|alice@a.test' \
  "$(cat "$WORK/own.rc")|$(field own status)|$(q "SELECT v.status || '|' || v.family || '|' || v.rights_status || '|' || v.diffusion_status || '|' || v.scientific_status || '|' || o.tariff_origin || '|' || u.email FROM ref.volume_method_version v JOIN ref.volume_method_origin o ON o.method_version_id = v.id JOIN core.app_user u ON u.id = o.tariff_declared_by WHERE v.id = '$OWN_ID'")"

q "SELECT row_to_json(v) FROM ref.volume_method_version v WHERE v.id = '$OWN_ID'" > "$WORK/own-row.json"
cat > "$VERIFY" <<'TS'
import { readFileSync } from 'node:fs';
import { evaluateContent, mapMethod, methodContentHash, runMethodTests } from '@foret/cubage';
const m = mapMethod(JSON.parse(readFileSync(process.argv[2]!, 'utf8')));
const v = (d: number) => { const r = evaluateContent(m, new Map([['d', d]])); return r.ok ? String(r.value) : `NE:${r.reason}`; };
console.log([methodContentHash(m), v(20), v(22.5), v(32.5), runMethodTests(m).length, runMethodTests(m).filter((x) => !x.pass).length].join('|'));
TS
check TI-03 'Relu depuis la base par la correspondance de F2 : même empreinte de contenu ; 20 cm → 0,45 ; 22,5 cm → 0,72 ; 32,5 cm hors des classes (borne haute exclue : non évaluable) ; 2 contrôles rejoués sans écart' \
  "$(field own contentHash)|0.45|0.72|NE:OUT_OF_TABLE_CLASSES|2|0" "$(node "$VERIFY" "$WORK/own-row.json" 2>&1 | tail -1)"

imp prot 'oidc|alice' one.csv --code BAREME_OUVRAGE --version 1 --name 'Barème FICTIF tiré d’un ouvrage' --origin THIRD_PARTY_PROTECTED --source 'Ouvrage FICTIF (titre, édition, tarif, page)'
check TI-04 'Ouvrage protégé acquis : table de volume, usage interne, jamais diffusable, transcription à relire ; origine enregistrée' \
  '0|VOLUME_TABLE|INTERNAL_USE_GRANTED|NOT_DIFFUSIBLE|TRANSCRIBED_UNVERIFIED|THIRD_PARTY_PROTECTED' \
  "$(cat "$WORK/prot.rc")|$(q "SELECT v.family || '|' || v.rights_status || '|' || v.diffusion_status || '|' || v.scientific_status || '|' || o.tariff_origin FROM ref.volume_method_version v JOIN ref.volume_method_origin o ON o.method_version_id = v.id WHERE v.code = 'BAREME_OUVRAGE'")"

imp hole 'oidc|alice' hole.csv --code BAREME_TROU --version 1 --name 'Barème FICTIF incomplet' --origin OWN_MEASUREMENTS --source 'Carnet FICTIF' --height total
check TI-05 'Table à deux entrées incomplète : refus motivé (cellule manquante), rien d’écrit, aucune interpolation' \
  '2|REFUSED|CELL_MISSING:D22.5-27.5|H10-15|2|2' "$(cat "$WORK/hole.rc")|$(field hole status)|$(field hole issues)|$(q "$COUNT")"

imp reader 'oidc|dave' one.csv --code BAREME_LECTEUR --version 1 --name 'Barème FICTIF' --origin OWN_MEASUREMENTS --source 'Carnet FICTIF'
check TI-06 'Lecteur seul : refus par la base, rien d’écrit' '2|DATABASE_REFUSED|2|2' "$(cat "$WORK/reader.rc")|$(field reader reason)|$(q "$COUNT")"

imp dup 'oidc|alice' one.csv --code BAREME_FICTIF --version 1 --name 'Barème FICTIF' --origin OWN_MEASUREMENTS --source 'Carnet FICTIF'
check TI-07 'Même code et même version déjà enregistrés : refus par la base, rien d’écrit' '2|DATABASE_REFUSED|2|2' "$(cat "$WORK/dup.rc")|$(field dup reason)|$(q "$COUNT")"

imp sp 'oidc|alice' one.csv --code BAREME_ESSENCE --version 1 --name 'Barème FICTIF' --origin OWN_MEASUREMENTS --source 'Carnet FICTIF' --species essence_inconnue
check TI-08 'Essence inconnue du référentiel : refus par la base, transaction entière annulée (ni méthode ni origine)' '2|DATABASE_REFUSED|2|2' "$(cat "$WORK/sp.rc")|$(field sp reason)|$(q "$COUNT")"

imp noarg 'oidc|alice' one.csv --code BAREME_X --version 1 --name 'Barème FICTIF' --origin OWN_MEASUREMENTS
check TI-09 'Source écrite absente : refus avant toute écriture' '2|ARGUMENT_MISSING:source|2|2' "$(cat "$WORK/noarg.rc")|$(field noarg reason)|$(q "$COUNT")"

check TI-10 'Aucune activation, aucune qualification, aucun choix de méthode créés ; chaque écriture journalisée (2 méthodes, 2 origines)' \
  '0|0|0|2|2' "$(q "SELECT (SELECT count(*) FROM ref.volume_method_version WHERE status <> 'DRAFT') || '|' || (SELECT count(*) FROM ref.volume_method_qualification) || '|' || (SELECT count(*) FROM inv.volume_method_assignment) || '|' || (SELECT count(*) FROM audit.audit_event WHERE table_name = 'volume_method_version') || '|' || (SELECT count(*) FROM audit.audit_event WHERE table_name = 'volume_method_origin')")"

echo >> "$REPORT"
TOTAL=$((PASS + FAIL))
if [ "$FAIL" = "0" ]; then echo "Contrôles de bout en bout de la saisie de barème : $PASS/$TOTAL PASS" | tee -a "$REPORT"; exit 0
else echo "Contrôles de bout en bout de la saisie de barème : FAIL ($FAIL/$TOTAL)" | tee -a "$REPORT"; exit 1; fi
