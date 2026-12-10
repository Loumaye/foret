#!/usr/bin/env bash
# Chaîne Combes complète et paramétrée (étapes 3, 4B, 4C), de la source au calcul, sans étape manuelle :
#   1. pages texte du PSG (pdftotext -layout) → extraction foncière (combes-extract.ts)
#   2. base neuve : migrations, organisation pilote, comptes (setup-dev-db.sh)
#   3. chargement de la reconstruction (chemin applicatif) + décisions utilisateur (INSEE, préfixe)
#   4. export de la reconstruction (lu en base, RLS active)
#   5. extraction exhaustive du classeur, plan d'import, inférence de la règle de total, référentiels (D1/D2),
#      estimateurs 4C, import 4B, export, contrôle de concordance classeur ↔ base
#   6. calcul 4C : empreinte des tables 4B, exécution strict, exécution usable_plots_only (demande explicite),
#      recalcul à blanc, empreinte 4B après, export, couche de comparaison, contrôles K, rapport
#   7. décision DC3-01 (lot 5D-C3c) : guide de stations retenu, enregistré comme décision du gestionnaire,
#      APRÈS tous les exports et calculs (aucun effet sur 3, 4B, 4C) ; observation dans out/dc301.json
# Usage : combes-chain.sh <dossier sources> <dossier de travail> <base>
#   sources : PSG_Domaine_des_Combes_ANONYMISE.pdf, pages/pNN.txt (texte de référence du PSG, pdftotext 24.02 -layout,
#             base de l'étape 3 validée), inventaire/Fiche_dinventaire.xlsx, decisions-2026-10-03.sql
#   Les pages sont aussi régénérées depuis le PDF (pages-regen/) et comparées à la référence : un pdftotext d'une
#   autre version peut produire un texte différent ; la chaîne utilise toujours la référence (déterminisme).
#   travail : pages/, out/, inventaire/out4b/, inventaire/out4c/ (créés ; peut être égal aux sources)
# La base est DÉTRUITE puis recréée.
set -euo pipefail
trap 'echo "ÉCHEC (combes-chain.sh ligne $LINENO) : $BASH_COMMAND" >&2' ERR
[ $# -eq 3 ] || { echo "usage: $0 <sources> <travail> <base>" >&2; exit 2; }
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="$(cd "$1" && pwd)"; mkdir -p "$2"; W="$(cd "$2" && pwd)"; DB="$3"
case "$DB" in *[!a-z0-9_]*|'') echo "Nom de base invalide : $DB" >&2; exit 2;; esac
ORG=0f0f0f0f-0000-4000-8000-000000000001
ISS=urn:foret:local-dev
PDF="$SRC/PSG_Domaine_des_Combes_ANONYMISE.pdf"
XLSX="$SRC/inventaire/Fiche_dinventaire.xlsx"
DEC="$SRC/decisions-2026-10-03.sql"
for f in "$PDF" "$XLSX" "$DEC"; do [ -f "$f" ] || { echo "Source absente : $f" >&2; exit 3; }; done
step() { echo "== $(date -u +%H:%M:%S) $*"; }
B="$W/inventaire/out4b"; O="$W/inventaire/out4c"
mkdir -p "$W/pages" "$W/out" "$B" "$O"

step "1. Pages du PSG et extraction foncière"
n=$(pdfinfo "$PDF" | awk '/^Pages:/{print $2}')
rm -rf "$W/pages-regen"; mkdir -p "$W/pages-regen"
for i in $(seq 1 "$n"); do pdftotext -layout -f "$i" -l "$i" "$PDF" "$W/pages-regen/p$(printf %02d "$i").txt"; done
if ls "$SRC"/pages/p*.txt >/dev/null 2>&1; then
  [ "$SRC/pages" -ef "$W/pages" ] || { rm -rf "$W/pages"; cp -r "$SRC/pages" "$W/pages"; }
else
  rm -rf "$W/pages"; cp -r "$W/pages-regen" "$W/pages"
fi
{ pdftotext -v 2>&1 | head -1; if diff -rq "$W/pages" "$W/pages-regen" >/dev/null; then echo identical; else echo different; fi; } > "$W/pages-regen.status"
node "$ROOT/tooling/reconstruction/combes-extract.ts" "$W" >/dev/null

step "2. Base neuve $DB"
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" >/dev/null
FORET_DEV_DB="$DB" bash "$ROOT/packages/db/scripts/setup-dev-db.sh" >/dev/null

step "3. Reconstruction foncière et décisions utilisateur"
bash "$ROOT/packages/db/scripts/load-reconstruction.sh" "$DB" "$ISS" 'local|import' "$ORG" "$W/out" "$PDF" >/dev/null
psql -X -q -d "$DB" -f "$DEC" >/dev/null

step "4. Export de la reconstruction"
psql -X -q -d "$DB" -v issuer="$ISS" -v subject='local|import' -v org="$ORG" -v property_name='Domaine des Combes' \
  -f "$ROOT/tooling/reconstruction/export-reconstruction.sql" > "$W/out/export.json"

step "5. Import 4B"
python3 "$ROOT/tooling/inventory/extract_combes_inventory.py" "$XLSX" "$W/pages" "$B" >/dev/null
python3 "$ROOT/tooling/inventory/build_combes_import_plan.py" "$B" "$W/out" "$W/pages" >/dev/null
python3 "$ROOT/tooling/inventory/infer_plot_total_rule.py" "$B" "$B/plot_total_inference.json" "$B/plot_total_rule.sql" >/dev/null
psql -X -q -d "$DB" -v issuer="$ISS" -v subject='local|pilot-manager' -v org="$ORG" -v plot_total_sql="$B/plot_total_rule.sql" \
  -v xlsx_sha="$(sha256sum "$XLSX" | cut -d' ' -f1)" -f "$ROOT/tooling/inventory/combes-referentials.sql" >/dev/null
psql -X -q -d "$DB" -v issuer="$ISS" -v subject='local|pilot-manager' -v org="$ORG" -f "$ROOT/tooling/inventory/estimators-4c.sql" >/dev/null
bash "$ROOT/packages/db/scripts/load-inventory.sh" "$DB" "$ISS" 'local|import' "$ORG" 'Domaine des Combes' COMBES_INV_2024 COMBES_XLSX_INFERRED "$B" "$XLSX" >/dev/null
mkdir -p "$B/db"
sed "s#__OUT__#$B/db#g" "$ROOT/tooling/inventory/export-inventory.sql" \
  | psql -X -q -d "$DB" -v issuer="$ISS" -v subject='local|import' -v org="$ORG" -v campaign_code=COMBES_INV_2024 >/dev/null
python3 "$ROOT/tooling/inventory/check_combes_concordance.py" "$XLSX" "$B/db" "$B/manifest.csv" "$B/concordance.jsonl" | tail -1

step "6. Calcul 4C"
rm -rf "$O"; mkdir -p "$O/db"
# Décision D5 de l'utilisateur (libellés d'essence, lot 4C-D6), après la concordance 4B (qui constate l'import sans confirmation).
psql -X -q -d "$DB" -v issuer="$ISS" -v subject='local|pilot-manager' -v org="$ORG" -f "$ROOT/tooling/inventory/combes-species-decisions.sql" >/dev/null
psql -X -q -d "$DB" -f "$ROOT/tooling/inventory/checksum-4b.sql" > "$O/checksum-4b-before.txt"
A=(--db "$DB" --org "$ORG" --issuer "$ISS" --subject 'local|pilot-manager' --campaign COMBES_INV_2024 --conventions COMBES_CLASSES_10@1,COMBES_CLASSES_5@1)
node "$ROOT/tooling/inventory/run-inventory-calculation.ts" "${A[@]}" --policy strict --out "$O/strict" >/dev/null
node "$ROOT/tooling/inventory/run-inventory-calculation.ts" "${A[@]}" --policy usable_plots_only --out "$O/usable_plots_only" >/dev/null
node "$ROOT/tooling/inventory/run-inventory-calculation.ts" "${A[@]}" --policy strict --out "$O/strict-rerun" --dry-run >/dev/null
psql -X -q -d "$DB" -f "$ROOT/tooling/inventory/checksum-4b.sql" > "$O/checksum-4b-after.txt"
sed "s#__OUT__#$O/db#g" "$ROOT/tooling/inventory/export-4c.sql" \
  | psql -X -q -d "$DB" -v issuer="$ISS" -v subject='local|pilot-manager' -v org="$ORG" -v campaign_code=COMBES_INV_2024 >/dev/null
psql -X -q -At -d "$DB" -c "SELECT string_agg(coverage_policy || '=' || inputs_hash, ' ' ORDER BY coverage_policy) FROM inv.computation_run" \
  | sed "s/^/$(date -u +%Y-%m-%dT%H:%M:%SZ)\t/" > "$O/hash-history-4c.tsv"
python3 "$ROOT/tooling/inventory/comparison_4c.py" "$B" "$O" >/dev/null
cp "$B/plot_total_inference.json" "$O/plot_total_inference.json"
python3 "$ROOT/tooling/inventory/check_combes_4c.py" "$B" "$O" "$ROOT/tooling/inventory/export-calc-raw.sql" | tail -1
python3 "$ROOT/tooling/inventory/report_4c.py" "$B" "$O" "$O/CALCUL_COMBES_4C.md" >/dev/null
step "7. Décision DC3-01 (guide de stations des Combes)"
psql -X -q -d "$DB" -f "$ROOT/tooling/e2e/combes-decision-dc301.sql" >/dev/null
psql -X -q -d "$DB" -f "$ROOT/tooling/e2e/combes-decision-dc301-observe.sql" > "$W/out/dc301.json"
step "Chaîne terminée ($DB)"
