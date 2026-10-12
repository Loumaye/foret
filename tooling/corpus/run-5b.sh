#!/usr/bin/env bash
# Étape 5B : chaîne documentaire réelle, générique (lots listés dans $CORPUS_LOTS), de la source officielle à la base.
#   1. téléchargement des fichiers manquants dans $CORPUS_DATA et vérification contre le verrou (taille, SHA-256) ;
#      les fichiers sans empreinte au verrou (COG INSEE) sont épinglés au premier téléchargement, SIGNALÉS (INFO) ;
#   2. préparation hors réseau : texte des PDF page à page (pdftotext), citations résolues sur une page unique, COG lu,
#      SER vérifiées dans le texte, génération de load.sql ;
#   3. base : chaîne Combes complète (si les sources Combes sont présentes) sinon base neuve avec organisation pilote ;
#   4. empreintes des données existantes, chargement (deux fois : idempotence), empreintes après ;
#   5. contrôles 5B (tooling/corpus/check_5b.py).
# Statuts : PASS, FAIL, BLOCKED_BY_ENVIRONMENT (code 3 ; réseau ou fichier absent — jamais PASS).
# Résultats : docs/step-5/results/5b/ (aucune donnée personnelle ; le verrou après téléchargement y est recopié pour revue).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DB="${FORET_5B_DB:-foret_5b}"
DATA="${CORPUS_DATA:-$ROOT/data/corpus}"
LOTS="${CORPUS_LOTS:-fr-cog-2026 fr-ign-ser-2011 fr-bfc-srgs-2023}"
LOTS_DIR="${CORPUS_LOTS_DIR:-$ROOT/sources/corpus/lots}"
LOCK_SRC="${CORPUS_LOCK:-$ROOT/sources/corpus/sources.lock.json}"
COMBES="${COMBES_SOURCES:-$ROOT/data/combes}"
WORK="${CORPUS_WORK:-${TMPDIR:-/tmp}/foret-5b}"
RES="${CORPUS_RESULTS:-$ROOT/docs/step-5/results/5b}"
PILOT="${CORPUS_PILOT:-$ROOT/tooling/corpus/pilot-combes.json}"
ORG=0f0f0f0f-0000-4000-8000-000000000001
ISS=urn:foret:local-dev
SUBJ='local|pilot-manager'   # compte humain pilote (transcripteur unique) ; jamais de compte vérificateur ou validateur
mkdir -p "$RES"
rm -rf "$WORK"; mkdir -p "$WORK"
status() {
  printf '{"status": "%s", "message": "%s", "finished_at": "%s", "lots": "%s"}\n' "$1" "$2" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "$LOTS" > "$RES/status.json"
  echo "Statut 5B : $1 — $2"
}
for t in pdftotext pdfinfo psql python3; do command -v "$t" >/dev/null || { status BLOCKED_BY_ENVIRONMENT "outil absent : $t"; exit 3; }; done
LOT_ARGS=(--lots-dir "$LOTS_DIR" --lock "$WORK/sources.lock.json" --data "$DATA")
cp "$LOCK_SRC" "$WORK/sources.lock.json"

echo "== 0. Cohérence des manifestes et du verrou (hors réseau)"
python3 "$ROOT/tooling/corpus/corpus_lot.py" lint $LOTS --lots-dir "$LOTS_DIR" --lock "$WORK/sources.lock.json" > "$RES/lint.txt"; rc=$?
cat "$RES/lint.txt"
[ "$rc" = 0 ] || { status FAIL "manifestes incohérents (voir lint.txt)"; exit 1; }

echo "== 1. Téléchargement et vérification ($LOTS)"
python3 "$ROOT/tooling/corpus/corpus_lot.py" fetch $LOTS "${LOT_ARGS[@]}" --pin-missing --record-observation "${CORPUS_OBSERVER:-chain_fetch}" --date "$(date -u +%F)" > "$RES/fetch-report.jsonl"; rc=$?
cp "$WORK/sources.lock.json" "$RES/sources.lock.after-fetch.json"
cat "$RES/fetch-report.jsonl" | python3 -c 'import sys,json; [print(" ", r["status"], r["key"]) for r in map(json.loads, sys.stdin)]'
[ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "téléchargement impossible ou fichier non épinglé (voir fetch-report.jsonl)"; exit 3; }
[ "$rc" = 0 ] || { status FAIL "fichier différent du verrou (voir fetch-report.jsonl)"; exit 1; }

echo "== 2. Préparation (hors réseau)"
python3 "$ROOT/tooling/corpus/corpus_lot.py" prepare $LOTS "${LOT_ARGS[@]}" --out "$WORK/build"; rc=$?
cp "$WORK/build/prepare-status.json" "$RES/" 2>/dev/null
[ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "fichier absent à la préparation"; exit 3; }
[ "$rc" = 0 ] || { status FAIL "préparation refusée (voir prepare-status.json)"; exit 1; }
cp "$WORK/build/resolved.json" "$RES/resolved.json"

echo "== 3. Base $DB"
if [ -f "$COMBES/PSG_Domaine_des_Combes_ANONYMISE.pdf" ] && (cd "$COMBES" && sha256sum -c --quiet "$ROOT/tooling/e2e/combes-sources.sha256" >/dev/null 2>&1); then
  bash "$ROOT/tooling/e2e/combes-chain.sh" "$COMBES" "$WORK/combes" "$DB" > "$WORK/combes-chain.log" 2>&1 \
    || { tail -20 "$WORK/combes-chain.log"; status FAIL "chaîne Combes interrompue"; exit 1; }
  echo "  base Combes reconstruite (étapes 3, 4B, 4C)"
else
  echo "  sources Combes absentes ou différentes : base neuve sans Combes (contrôles pilote BLOCKED)"
  psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null
  FORET_DEV_DB="$DB" bash "$ROOT/packages/db/scripts/setup-dev-db.sh" >/dev/null || { status FAIL "création de la base"; exit 1; }
fi

echo "== 4. Chargement (deux passages)"
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/checksum-db.sql" > "$WORK/checksum-before.txt" || { status FAIL "empreintes avant"; exit 1; }
L=(psql -X -q -v ON_ERROR_STOP=1 -d "$DB" -v issuer="$ISS" -v subject="$SUBJ" -v org="$ORG" -f "$WORK/build/load.sql")
"${L[@]}" > "$WORK/load-1.log" 2>&1 || { tail -20 "$WORK/load-1.log"; status FAIL "chargement refusé par la base"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts.sql" > "$WORK/counts-1.txt"
"${L[@]}" > "$WORK/load-2.log" 2>&1 || { tail -20 "$WORK/load-2.log"; status FAIL "second chargement refusé"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts.sql" > "$WORK/counts-2.txt"
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/checksum-db.sql" > "$WORK/checksum-after.txt"
cp "$WORK/counts-1.txt" "$RES/counts.txt"

echo "== 5. Contrôles 5B"
python3 "$ROOT/tooling/corpus/check_5b.py" --db "$DB" --build "$WORK/build" --lots $LOTS --lots-dir "$LOTS_DIR" --out "$RES/checks-5b.jsonl" \
  --before "$WORK/checksum-before.txt" --after "$WORK/checksum-after.txt" --pilot "$PILOT" --fetch-report "$RES/fetch-report.jsonl" \
  --counts1 "$WORK/counts-1.txt" --counts2 "$WORK/counts-2.txt" | tee "$RES/checks-5b.txt"
rc=${PIPESTATUS[0]}
summary=$(tail -1 "$RES/checks-5b.txt")
[ "${KEEP_5B_DB:-0}" = 1 ] || psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null
if [ "$rc" = 0 ]; then status PASS "$summary"; else status FAIL "$summary"; fi
exit "$rc"
