#!/usr/bin/env bash
# Non-régression de bout en bout Combes (étape 4D) : deux reconstructions complètes et indépendantes
# (sources → étape 3 → import 4B → calcul 4C), contrôle RLS / audit / immuabilité sur la base réelle,
# comparaison à la référence validée et entre les deux reconstructions.
# Sources : $COMBES_SOURCES (défaut data/combes) — PDF du PSG, classeur, décisions ; jamais versionnées.
# Sans sources ou sans outils : statut BLOCKED_BY_ENVIRONMENT (code 3), jamais PASS.
# Résultats (agrégats seulement) : docs/step-4/results/e2e/. Bases foret_e2e_a / foret_e2e_b détruites à la fin
# (KEEP_E2E_DB=1 pour les garder).
set -uo pipefail
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
SRC="${COMBES_SOURCES:-$ROOT/data/combes}"
WORK="${E2E_WORK:-${TMPDIR:-/tmp}/foret-e2e}"
RES="$ROOT/docs/step-4/results/e2e"
mkdir -p "$RES"
status() {  # statut, message
  printf '{"status": "%s", "message": "%s", "finished_at": "%s", "postgis": "%s"}\n' "$1" "$2" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" "${POSTGIS:-unknown}" > "$RES/status.json"
  echo "Statut de bout en bout : $1 — $2"
}
for t in pdftotext pdfinfo psql node python3; do
  command -v "$t" >/dev/null || { status BLOCKED_BY_ENVIRONMENT "outil absent : $t"; exit 3; }
done
python3 -c 'import openpyxl' 2>/dev/null || { status BLOCKED_BY_ENVIRONMENT "module Python openpyxl absent"; exit 3; }
missing=""
while read -r h f; do [ -f "$SRC/$f" ] || missing="$missing $f"; done < "$ROOT/tooling/e2e/combes-sources.sha256"
[ -z "$missing" ] || { status BLOCKED_BY_ENVIRONMENT "sources Combes absentes dans $SRC :$missing"; exit 3; }
(cd "$SRC" && sha256sum -c --quiet "$ROOT/tooling/e2e/combes-sources.sha256") || { status FAIL "sources Combes différentes de la référence"; exit 1; }

rm -rf "$WORK"; mkdir -p "$WORK"
for x in a b; do
  echo "######## Reconstruction $x"
  bash "$ROOT/tooling/e2e/combes-chain.sh" "$SRC" "$WORK/$x" "foret_e2e_$x" > "$WORK/chain-$x.log" 2>&1 \
    || { tail -30 "$WORK/chain-$x.log"; status FAIL "chaîne $x interrompue (voir $WORK/chain-$x.log)"; exit 1; }
  grep -E '^== |PASS$|Concordance|Contrôles' "$WORK/chain-$x.log"
done
POSTGIS=$(psql -X -At -d foret_e2e_a -c "SELECT coalesce((SELECT extversion FROM pg_extension WHERE extname = 'postgis'), 'absent')")
psql -X -q -d foret_e2e_a -f "$ROOT/tooling/e2e/rls-audit-e2e.sql" > "$WORK/rls-audit-a.json" || { status FAIL "contrôle RLS/audit interrompu"; exit 1; }
python3 "$ROOT/tooling/e2e/check_e2e.py" "$WORK/a" "$WORK/b" "$WORK/rls-audit-a.json" "$SRC" "$ROOT/tooling/e2e/combes-golden.json" "$RES/e2e-checks.jsonl" ${WRITE_GOLDEN:+--write-golden} | tee "$WORK/check.txt"
rc=${PIPESTATUS[0]}
cp "$WORK/check.txt" "$RES/e2e-checks.txt"
[ "${KEEP_E2E_DB:-0}" = 1 ] || for x in a b; do psql -X -q -d postgres -c "DROP DATABASE IF EXISTS foret_e2e_$x" >/dev/null; done
if [ "$rc" = 0 ]; then status PASS "$(tail -1 "$WORK/check.txt")"; else status FAIL "$(tail -1 "$WORK/check.txt")"; fi
exit "$rc"
