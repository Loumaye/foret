#!/usr/bin/env bash
# Étape 4D : chaîne Combes de bout en bout sous Docker (PostgreSQL 16 + PostGIS).
# Copie le dépôt dans le conteneur, ne copie de data/combes que les sources listées dans
# tooling/e2e/combes-sources.sha256, lance tests unitaires, non-régression de bout en bout et auto-contrôle
# du harnais, puis recopie docs/step-4/results/e2e dans le dépôt, même en cas d'échec.
# Sans sources : BLOCKED_BY_ENVIRONMENT (code 3), jamais PASS.
set -uo pipefail
rm -rf /work /work-src && mkdir -p /work /work-src
cd /src
tar --exclude='./node_modules' --exclude='./packages/*/node_modules' --exclude='./data' -cf - . | tar -xf - -C /work
cd /work
find . -name '*.sh' -o -name '*.sql' -o -name '*.sha256' | xargs sed -i 's/\r$//'
copy_back() { mkdir -p /src/docs/step-4/results/e2e && cp -r /work/docs/step-4/results/e2e/. /src/docs/step-4/results/e2e/ 2>/dev/null || true; }
trap copy_back EXIT
while read -r _ f; do
  if [ -f "/src/data/combes/$f" ]; then mkdir -p "/work-src/$(dirname "$f")"; cp "/src/data/combes/$f" "/work-src/$f"; fi
done < tooling/e2e/combes-sources.sha256
COREPACK_ENABLE_DOWNLOAD_PROMPT=0 pnpm install --offline >/dev/null 2>&1 || COREPACK_ENABLE_DOWNLOAD_PROMPT=0 pnpm install >/dev/null
node tooling/run-unit-tests.ts | tail -4 || exit 1
COMBES_SOURCES=/work-src E2E_WORK=/tmp/foret-e2e bash tooling/e2e/combes-e2e.sh; rc=$?
if [ "$rc" = 0 ]; then
  COMBES_SOURCES=/work-src E2E_WORK=/tmp/foret-e2e bash tooling/e2e/selftest-e2e.sh || rc=1
fi
exit "$rc"
