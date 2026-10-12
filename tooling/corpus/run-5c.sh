#!/usr/bin/env bash
# Étape 5C : lots T1, T2a, T2b puis T2c (règles réglementaires DRAFT / candidate), SANS RÉSEAU.
#   0. outils ; cohérence des lots 5B ; inventaire 5C (contrôle + auto-contrôle) ; manifeste T1 (auto-contrôle) ;
#   1. préparation 5B hors réseau : les 19 fichiers vérifiés contre le verrou (absent → BLOCKED, jamais téléchargé ici) ;
#   2. préparation T1 : citations sur leur page unique, contrôles du manifeste, load.sql déterministe ;
#   3. base propre : chaîne Combes complète (si les sources Combes sont présentes) sinon base neuve ;
#   4. chargement 5B (prérequis), comptages et empreintes ; chargement T1 deux fois (idempotence) ; empreinte des lignes
#      T1 ; chargement T2a deux fois ; empreinte des lignes T1 de nouveau (T2a ne doit rien y changer) ;
#   5. empreintes TypeScript, cas sémantiques synthétiques (T1 + T2a) ; contrôles 5C T1 puis T2a (check_5c.py ;
#      T2a : empreintes T1 figées, SQL T1 régénéré identique, objets T1 réutilisés, preuves visuelles intactes) ;
#   T2c (même schéma) : chargé deux fois après T2b ; lignes T1 + T2a + T2b inchangées ; contrôles C45–C52 (paramètres
#      catégoriels cités seulement, effets décidés, attention_conseil réservé aux déclencheurs de revue, aucune migration) ;
#   5e. empreintes figées de tous les lots (frozen_5c.py) : TypeScript, sorties régénérées et base = valeurs figées ;
#   6. auto-contrôles par mutations (inventaire, manifeste) déjà exécutés à l'étape 0, résultats archivés.
# Statuts : PASS, FAIL, BLOCKED_BY_ENVIRONMENT (code 3 ; fichier absent — jamais PASS).
# Résultats : docs/step-5/results/5c/.
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
DB="${FORET_5C_DB:-foret_5c}"
DATA="${CORPUS_DATA:-$ROOT/data/corpus}"
LOTS="fr-cog-2026 fr-ign-ser-2011 fr-bfc-srgs-2023"
COMBES="${COMBES_SOURCES:-$ROOT/data/combes}"
WORK="${CORPUS_WORK:-${TMPDIR:-/tmp}/foret-5c}"
RES="${CORPUS_RESULTS_5C:-$ROOT/docs/step-5/results/5c}"
MANIFEST="$ROOT/sources/corpus/rules/fr-bfc-srgs-2023.t1.json"
CASES="$ROOT/sources/corpus/rules/fr-bfc-srgs-2023.t1.cases.json"
MANIFEST2="$ROOT/sources/corpus/rules/fr-bfc-srgs-2023.t2a.json"
CASES2="$ROOT/sources/corpus/rules/fr-bfc-srgs-2023.t2a.cases.json"
FROZEN="$ROOT/sources/corpus/rules/fr-bfc-srgs-2023.t1.hashes.json"
MANIFEST3="$ROOT/sources/corpus/rules/fr-bfc-srgs-2023.t2b.json"
CASES3="$ROOT/sources/corpus/rules/fr-bfc-srgs-2023.t2b.cases.json"
FROZEN2="$ROOT/sources/corpus/rules/fr-bfc-srgs-2023.t2a.hashes.json"
MANIFEST4="$ROOT/sources/corpus/rules/fr-bfc-srgs-2023.t2c.json"
CASES4="$ROOT/sources/corpus/rules/fr-bfc-srgs-2023.t2c.cases.json"
FROZEN3="$ROOT/sources/corpus/rules/fr-bfc-srgs-2023.t2b.hashes.json"
FROZEN4="$ROOT/sources/corpus/rules/fr-bfc-srgs-2023.t2c.hashes.json"
ORG=0f0f0f0f-0000-4000-8000-000000000001
ISS=urn:foret:local-dev
SUBJ='local|pilot-manager'
mkdir -p "$RES"
rm -rf "$WORK"; mkdir -p "$WORK"
status() {
  printf '{"status": "%s", "message": "%s", "finished_at": "%s"}\n' "$1" "$2" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" > "$RES/status.json"
  echo "Statut 5C : $1 — $2"
}
for t in pdftotext pdfinfo psql python3 node; do command -v "$t" >/dev/null || { status BLOCKED_BY_ENVIRONMENT "outil absent : $t"; exit 3; }; done
PY="python3 $ROOT/tooling/corpus"

echo "== 0. Lots 5B, inventaire 5C, manifeste T1 (hors base)"
python3 "$ROOT/tooling/corpus/corpus_lot.py" lint $LOTS > "$RES/lint.txt" || { status FAIL "lots 5B incohérents"; exit 1; }
python3 "$ROOT/tooling/corpus/inventory_5c.py" check --data "$DATA" > "$RES/inventory-check.jsonl"; rc=$?
tail -1 "$RES/inventory-check.jsonl"
[ "$rc" = 0 ] || { status FAIL "inventaire 5C (voir inventory-check.jsonl)"; exit 1; }
grep -q '"BLOCKED": 0' "$RES/inventory-check.jsonl" || { status BLOCKED_BY_ENVIRONMENT "fichiers absents pour l'inventaire"; exit 3; }
python3 "$ROOT/tooling/corpus/inventory_5c.py" selftest --data "$DATA" > "$RES/inventory-selftest.jsonl" || { status FAIL "auto-contrôle de l'inventaire"; exit 1; }
tail -1 "$RES/inventory-selftest.jsonl"
python3 "$ROOT/tooling/corpus/rules_5c.py" selftest --data "$DATA" > "$RES/rules-selftest.jsonl"; rc=$?
tail -1 "$RES/rules-selftest.jsonl"
[ "$rc" = 0 ] || { status FAIL "auto-contrôle du manifeste T1 (voir rules-selftest.jsonl)"; exit 1; }
python3 "$ROOT/tooling/corpus/rules_5c.py" selftest --manifest "$MANIFEST2" --data "$DATA" > "$RES/rules-selftest-t2a.jsonl"; rc=$?
tail -1 "$RES/rules-selftest-t2a.jsonl"
[ "$rc" = 0 ] || { status FAIL "auto-contrôle du manifeste T2a (voir rules-selftest-t2a.jsonl)"; exit 1; }
python3 "$ROOT/tooling/corpus/rules_5c.py" selftest --manifest "$MANIFEST3" --data "$DATA" > "$RES/rules-selftest-t2b.jsonl"; rc=$?
tail -1 "$RES/rules-selftest-t2b.jsonl"
[ "$rc" = 0 ] || { status FAIL "auto-contrôle du manifeste T2b (voir rules-selftest-t2b.jsonl)"; exit 1; }
python3 "$ROOT/tooling/corpus/rules_5c.py" selftest --manifest "$MANIFEST4" --data "$DATA" > "$RES/rules-selftest-t2c.jsonl"; rc=$?
tail -1 "$RES/rules-selftest-t2c.jsonl"
[ "$rc" = 0 ] || { status FAIL "auto-contrôle du manifeste T2c (voir rules-selftest-t2c.jsonl)"; exit 1; }

echo "== 1. Préparation 5B (19 fichiers vérifiés contre le verrou, sans réseau)"
python3 "$ROOT/tooling/corpus/corpus_lot.py" prepare $LOTS --data "$DATA" --out "$WORK/build"; rc=$?
cp "$WORK/build/prepare-status.json" "$RES/prepare-5b-status.json" 2>/dev/null
[ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "fichier 5B absent (aucun téléchargement en 5C ; lancer run-5b)"; exit 3; }
[ "$rc" = 0 ] || { status FAIL "préparation 5B refusée (fichier différent du verrou ?)"; exit 1; }
python3 - "$WORK/build/resolved.json" > "$RES/files-verified.txt" <<'PY'
import json, sys
r = json.load(open(sys.argv[1]))
ok = [k for k, f in r['files'].items() if f['status'] == 'VERIFIED']
print(f"{len(ok)}/{len(r['files'])} fichiers VERIFIED")
PY
cat "$RES/files-verified.txt"

echo "== 2. Préparation T1"
python3 "$ROOT/tooling/corpus/rules_5c.py" prepare --manifest "$MANIFEST" --data "$DATA" --out "$WORK/build" 2> "$RES/t1-prepare.err"; rc=$?
[ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "fichier absent"; exit 3; }
[ "$rc" = 0 ] || { cat "$RES/t1-prepare.err"; status FAIL "manifeste T1 refusé (voir t1-prepare.err)"; exit 1; }
cp "$WORK/build/t1-resolved.json" "$RES/"
echo "== 2b. Préparation T2a (objets T1 résolus, jamais réémis)"
python3 "$ROOT/tooling/corpus/rules_5c.py" prepare --manifest "$MANIFEST2" --data "$DATA" --out "$WORK/build" 2> "$RES/t2a-prepare.err"; rc=$?
[ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "fichier absent"; exit 3; }
[ "$rc" = 0 ] || { cat "$RES/t2a-prepare.err"; status FAIL "manifeste T2a refusé (voir t2a-prepare.err)"; exit 1; }
cp "$WORK/build/t2a-resolved.json" "$RES/"
echo "== 2c. Préparation T2b (objets T1 et T2a résolus, jamais réémis)"
python3 "$ROOT/tooling/corpus/rules_5c.py" prepare --manifest "$MANIFEST3" --data "$DATA" --out "$WORK/build" 2> "$RES/t2b-prepare.err"; rc=$?
[ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "fichier absent"; exit 3; }
[ "$rc" = 0 ] || { cat "$RES/t2b-prepare.err"; status FAIL "manifeste T2b refusé (voir t2b-prepare.err)"; exit 1; }
cp "$WORK/build/t2b-resolved.json" "$RES/"
echo "== 2d. Préparation T2c (objets T1, T2a et T2b résolus, jamais réémis)"
python3 "$ROOT/tooling/corpus/rules_5c.py" prepare --manifest "$MANIFEST4" --data "$DATA" --out "$WORK/build" 2> "$RES/t2c-prepare.err"; rc=$?
[ "$rc" = 3 ] && { status BLOCKED_BY_ENVIRONMENT "fichier absent"; exit 3; }
[ "$rc" = 0 ] || { cat "$RES/t2c-prepare.err"; status FAIL "manifeste T2c refusé (voir t2c-prepare.err)"; exit 1; }
cp "$WORK/build/t2c-resolved.json" "$RES/"

echo "== 3. Base $DB"
if [ -f "$COMBES/PSG_Domaine_des_Combes_ANONYMISE.pdf" ] && (cd "$COMBES" && sha256sum -c --quiet "$ROOT/tooling/e2e/combes-sources.sha256" >/dev/null 2>&1); then
  bash "$ROOT/tooling/e2e/combes-chain.sh" "$COMBES" "$WORK/combes" "$DB" > "$WORK/combes-chain.log" 2>&1 \
    || { tail -20 "$WORK/combes-chain.log"; status FAIL "chaîne Combes interrompue"; exit 1; }
  CB=present; echo "  base Combes reconstruite"
else
  CB=absent; echo "  sources Combes absentes : base neuve sans Combes (contrôle Combes BLOCKED)"
  psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null
  FORET_DEV_DB="$DB" bash "$ROOT/packages/db/scripts/setup-dev-db.sh" >/dev/null || { status FAIL "création de la base"; exit 1; }
fi

echo "== 4. Chargements (5B, puis T1 deux fois)"
LV=(-X -q -v ON_ERROR_STOP=1 -d "$DB" -v issuer="$ISS" -v subject="$SUBJ" -v org="$ORG")
psql "${LV[@]}" -f "$WORK/build/load.sql" > "$WORK/load-5b.log" 2>&1 || { tail -20 "$WORK/load-5b.log"; status FAIL "chargement 5B refusé"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts-5c.sql" > "$WORK/counts-5b.txt"
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/checksum-db.sql" > "$WORK/checksum-before.txt" || { status FAIL "empreintes avant"; exit 1; }
psql "${LV[@]}" -f "$WORK/build/t1-load.sql" > "$WORK/load-t1-1.log" 2>&1 || { tail -20 "$WORK/load-t1-1.log"; status FAIL "chargement T1 refusé par la base"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts-5c.sql" > "$WORK/counts-1.txt"
psql "${LV[@]}" -f "$WORK/build/t1-load.sql" > "$WORK/load-t1-2.log" 2>&1 || { tail -20 "$WORK/load-t1-2.log"; status FAIL "second chargement T1 refusé"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts-5c.sql" > "$WORK/counts-2.txt"
python3 "$ROOT/tooling/corpus/snapshot_5c.py" --db "$DB" --resolved "$WORK/build/t1-resolved.json" > "$WORK/t1-snapshot-before-t2a.txt" || { status FAIL "empreinte des lignes T1"; exit 1; }
psql "${LV[@]}" -f "$WORK/build/t2a-load.sql" > "$WORK/load-t2a-1.log" 2>&1 || { tail -20 "$WORK/load-t2a-1.log"; status FAIL "chargement T2a refusé par la base"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts-5c.sql" > "$WORK/counts-t2a-1.txt"
psql "${LV[@]}" -f "$WORK/build/t2a-load.sql" > "$WORK/load-t2a-2.log" 2>&1 || { tail -20 "$WORK/load-t2a-2.log"; status FAIL "second chargement T2a refusé"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts-5c.sql" > "$WORK/counts-t2a-2.txt"
python3 "$ROOT/tooling/corpus/snapshot_5c.py" --db "$DB" --resolved "$WORK/build/t1-resolved.json" > "$WORK/t1-snapshot-after-t2a.txt" || { status FAIL "empreinte des lignes T1"; exit 1; }
SNAP=(--resolved "$WORK/build/t1-resolved.json" --resolved "$WORK/build/t2a-resolved.json")
python3 "$ROOT/tooling/corpus/snapshot_5c.py" --db "$DB" "${SNAP[@]}" > "$WORK/t1t2a-snapshot-before-t2b.txt" || { status FAIL "empreinte des lignes T1 / T2a"; exit 1; }
psql "${LV[@]}" -f "$WORK/build/t2b-load.sql" > "$WORK/load-t2b-1.log" 2>&1 || { tail -20 "$WORK/load-t2b-1.log"; status FAIL "chargement T2b refusé par la base"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts-5c.sql" > "$WORK/counts-t2b-1.txt"
psql "${LV[@]}" -f "$WORK/build/t2b-load.sql" > "$WORK/load-t2b-2.log" 2>&1 || { tail -20 "$WORK/load-t2b-2.log"; status FAIL "second chargement T2b refusé"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts-5c.sql" > "$WORK/counts-t2b-2.txt"
python3 "$ROOT/tooling/corpus/snapshot_5c.py" --db "$DB" "${SNAP[@]}" > "$WORK/t1t2a-snapshot-after-t2b.txt" || { status FAIL "empreinte des lignes T1 / T2a"; exit 1; }
SNAP3=("${SNAP[@]}" --resolved "$WORK/build/t2b-resolved.json")
python3 "$ROOT/tooling/corpus/snapshot_5c.py" --db "$DB" "${SNAP3[@]}" > "$WORK/t1t2ab-snapshot-before-t2c.txt" || { status FAIL "empreinte des lignes T1 / T2a / T2b"; exit 1; }
psql "${LV[@]}" -f "$WORK/build/t2c-load.sql" > "$WORK/load-t2c-1.log" 2>&1 || { tail -20 "$WORK/load-t2c-1.log"; status FAIL "chargement T2c refusé par la base"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts-5c.sql" > "$WORK/counts-t2c-1.txt"
psql "${LV[@]}" -f "$WORK/build/t2c-load.sql" > "$WORK/load-t2c-2.log" 2>&1 || { tail -20 "$WORK/load-t2c-2.log"; status FAIL "second chargement T2c refusé"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/counts-5c.sql" > "$WORK/counts-t2c-2.txt"
python3 "$ROOT/tooling/corpus/snapshot_5c.py" --db "$DB" "${SNAP3[@]}" > "$WORK/t1t2ab-snapshot-after-t2c.txt" || { status FAIL "empreinte des lignes T1 / T2a / T2b"; exit 1; }
psql -X -q -d "$DB" -f "$ROOT/tooling/corpus/checksum-db.sql" > "$WORK/checksum-after.txt"
cp "$WORK/counts-5b.txt" "$RES/counts-5b.txt"; cp "$WORK/counts-1.txt" "$RES/counts-t1.txt"; cp "$WORK/counts-t2a-1.txt" "$RES/counts-t2a.txt"
cp "$WORK/t1-snapshot-before-t2a.txt" "$WORK/t1-snapshot-after-t2a.txt" "$WORK/t1t2a-snapshot-before-t2b.txt" "$WORK/t1t2a-snapshot-after-t2b.txt" "$RES/"
cp "$WORK/counts-t2b-1.txt" "$RES/counts-t2b.txt"; cp "$WORK/counts-t2c-1.txt" "$RES/counts-t2c.txt"
cp "$WORK/t1t2ab-snapshot-before-t2c.txt" "$WORK/t1t2ab-snapshot-after-t2c.txt" "$RES/"

echo "== 5. Empreintes TypeScript, cas sémantiques, contrôles 5C"
node "$ROOT/tooling/corpus/ts/hash_5c.ts" "$WORK/build/t1-hash-input.json" > "$RES/hash-ts.jsonl" || { status FAIL "empreintes TypeScript"; exit 1; }
node "$ROOT/tooling/corpus/ts/hash_5c.ts" "$WORK/build/t2a-hash-input.json" > "$RES/hash-ts-t2a.jsonl" || { status FAIL "empreintes TypeScript T2a"; exit 1; }
node "$ROOT/tooling/corpus/ts/hash_5c.ts" "$WORK/build/t2b-hash-input.json" > "$RES/hash-ts-t2b.jsonl" || { status FAIL "empreintes TypeScript T2b"; exit 1; }
node "$ROOT/tooling/corpus/ts/hash_5c.ts" "$WORK/build/t2c-hash-input.json" > "$RES/hash-ts-t2c.jsonl" || { status FAIL "empreintes TypeScript T2c"; exit 1; }
node "$ROOT/tooling/corpus/ts/semantic_5c.ts" "$MANIFEST" "$MANIFEST2" "$MANIFEST3" "$MANIFEST4" "$CASES" "$CASES2" "$CASES3" "$CASES4" > "$RES/semantic.jsonl"; tail -1 "$RES/semantic.jsonl"
python3 "$ROOT/tooling/corpus/check_5c.py" --db "$DB" --build "$WORK/build" --manifest "$MANIFEST" --org "$ORG" --hash "$RES/hash-ts.jsonl" --semantic "$RES/semantic.jsonl" \
  --before "$WORK/checksum-before.txt" --after "$WORK/checksum-after.txt" --counts5b "$WORK/counts-5b.txt" --counts1 "$WORK/counts-1.txt" --counts2 "$WORK/counts-2.txt" \
  --combes "$CB" --out "$RES/checks-5c.jsonl" | tee "$RES/checks-5c.txt"
rc1=${PIPESTATUS[0]}
echo "== 5b. Contrôles 5C du lot T2a"
python3 "$ROOT/tooling/corpus/check_5c.py" --db "$DB" --build "$WORK/build" --manifest "$MANIFEST2" --org "$ORG" --hash "$RES/hash-ts-t2a.jsonl" --semantic "$RES/semantic.jsonl" \
  --before "$WORK/checksum-before.txt" --after "$WORK/checksum-after.txt" --counts5b "$WORK/counts-5b.txt" --counts-before "$WORK/counts-2.txt" \
  --counts1 "$WORK/counts-t2a-1.txt" --counts2 "$WORK/counts-t2a-2.txt" --combes "$CB" \
  --prior "$MANIFEST" --frozen "$FROZEN" --snapshot-before "$WORK/t1-snapshot-before-t2a.txt" --snapshot-after "$WORK/t1-snapshot-after-t2a.txt" \
  --out "$RES/checks-5c-t2a.jsonl" | tee "$RES/checks-5c-t2a.txt"
rc2=${PIPESTATUS[0]}
echo "== 5c. Contrôles 5C du lot T2b"
python3 "$ROOT/tooling/corpus/check_5c.py" --db "$DB" --build "$WORK/build" --manifest "$MANIFEST3" --org "$ORG" --hash "$RES/hash-ts-t2b.jsonl" --semantic "$RES/semantic.jsonl" \
  --before "$WORK/checksum-before.txt" --after "$WORK/checksum-after.txt" --counts5b "$WORK/counts-5b.txt" --counts-before "$WORK/counts-t2a-2.txt" \
  --counts1 "$WORK/counts-t2b-1.txt" --counts2 "$WORK/counts-t2b-2.txt" --combes "$CB" \
  --prior "$MANIFEST" --prior "$MANIFEST2" --frozen "$FROZEN" --frozen "$FROZEN2" \
  --snapshot-before "$WORK/t1t2a-snapshot-before-t2b.txt" --snapshot-after "$WORK/t1t2a-snapshot-after-t2b.txt" \
  --out "$RES/checks-5c-t2b.jsonl" | tee "$RES/checks-5c-t2b.txt"
rc3=${PIPESTATUS[0]}
echo "== 5d. Contrôles 5C du lot T2c"
python3 "$ROOT/tooling/corpus/check_5c.py" --db "$DB" --build "$WORK/build" --manifest "$MANIFEST4" --org "$ORG" --hash "$RES/hash-ts-t2c.jsonl" --semantic "$RES/semantic.jsonl" \
  --before "$WORK/checksum-before.txt" --after "$WORK/checksum-after.txt" --counts5b "$WORK/counts-5b.txt" --counts-before "$WORK/counts-t2b-2.txt" \
  --counts1 "$WORK/counts-t2c-1.txt" --counts2 "$WORK/counts-t2c-2.txt" --combes "$CB" \
  --prior "$MANIFEST" --prior "$MANIFEST2" --prior "$MANIFEST3" --frozen "$FROZEN" --frozen "$FROZEN2" --frozen "$FROZEN3" \
  --snapshot-before "$WORK/t1t2ab-snapshot-before-t2c.txt" --snapshot-after "$WORK/t1t2ab-snapshot-after-t2c.txt" \
  --out "$RES/checks-5c-t2c.jsonl" | tee "$RES/checks-5c-t2c.txt"
rc4=${PIPESTATUS[0]}
echo "== 5e. Empreintes figées de tous les lots (T1, T2a, T2b, T2c)"
python3 "$ROOT/tooling/corpus/frozen_5c.py" --db "$DB" --build "$WORK/build" \
  --pair "$FROZEN" "$RES/hash-ts.jsonl" --pair "$FROZEN2" "$RES/hash-ts-t2a.jsonl" --pair "$FROZEN3" "$RES/hash-ts-t2b.jsonl" --pair "$FROZEN4" "$RES/hash-ts-t2c.jsonl" \
  --out "$RES/frozen-5c.jsonl" | tee "$RES/frozen-5c.txt"
rc5=${PIPESTATUS[0]}
rc=$(( rc1 | rc2 | rc3 | rc4 | rc5 ))
summary="T1 : $(tail -1 "$RES/checks-5c.txt") ; T2a : $(tail -1 "$RES/checks-5c-t2a.txt") ; T2b : $(tail -1 "$RES/checks-5c-t2b.txt") ; T2c : $(tail -1 "$RES/checks-5c-t2c.txt") ; $(tail -1 "$RES/frozen-5c.txt") ; sémantique $(tail -1 "$RES/semantic.jsonl" | tr -d '\n') ; inventaire $(tail -1 "$RES/inventory-check.jsonl" | tr -d '\n') ; auto-contrôles inventaire $(tail -1 "$RES/inventory-selftest.jsonl" | tr -d '\n') / manifeste T1 $(tail -1 "$RES/rules-selftest.jsonl" | tr -d '\n') / manifeste T2a $(tail -1 "$RES/rules-selftest-t2a.jsonl" | tr -d '\n') / manifeste T2b $(tail -1 "$RES/rules-selftest-t2b.jsonl" | tr -d '\n') / manifeste T2c $(tail -1 "$RES/rules-selftest-t2c.jsonl" | tr -d '\n')"
[ "${KEEP_5C_DB:-0}" = 1 ] || psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null
if [ "$rc" = 0 ]; then status PASS "T1 $(tail -1 "$RES/checks-5c.txt") ; T2a $(tail -1 "$RES/checks-5c-t2a.txt") ; T2b $(tail -1 "$RES/checks-5c-t2b.txt") ; T2c $(tail -1 "$RES/checks-5c-t2c.txt") ; $(tail -1 "$RES/frozen-5c.txt")"; else status FAIL "T1 $(tail -1 "$RES/checks-5c.txt") ; T2a $(tail -1 "$RES/checks-5c-t2a.txt") ; T2b $(tail -1 "$RES/checks-5c-t2b.txt") ; T2c $(tail -1 "$RES/checks-5c-t2c.txt") ; $(tail -1 "$RES/frozen-5c.txt")"; fi
echo "$summary" > "$RES/summary.txt"
exit "$rc"
