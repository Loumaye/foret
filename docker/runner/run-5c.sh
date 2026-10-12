#!/usr/bin/env bash
# Étape 5C sous Docker (PostgreSQL 16 + PostGIS) : lot pilote T1, SANS RÉSEAU.
# Les fichiers officiels sont lus dans data/corpus du dépôt monté (déposés par run-5b) et vérifiés contre le verrou ;
# un fichier absent donne BLOCKED_BY_ENVIRONMENT (aucun téléchargement ici). Résultats : docs/step-5/results/5c.
set -uo pipefail
rm -rf /work /work-src /work-data && mkdir -p /work /work-src /work-data/corpus
cd /src
tar --exclude='./node_modules' --exclude='./packages/*/node_modules' --exclude='./data' -cf - . | tar -xf - -C /work
[ -d /src/data/corpus ] && cp -r /src/data/corpus/. /work-data/corpus/
cd /work
find . -name '*.sh' -o -name '*.sql' -o -name '*.sha256' | xargs sed -i 's/\r$//'
copy_back() { mkdir -p /src/docs/step-5/results/5c; cp -r /work/docs/step-5/results/5c/. /src/docs/step-5/results/5c/ 2>/dev/null || true; }
trap copy_back EXIT
while read -r _ f; do
  if [ -f "/src/data/combes/$f" ]; then mkdir -p "/work-src/$(dirname "$f")"; cp "/src/data/combes/$f" "/work-src/$f"; fi
done < tooling/e2e/combes-sources.sha256
COREPACK_ENABLE_DOWNLOAD_PROMPT=0 pnpm install --offline >/dev/null 2>&1 || COREPACK_ENABLE_DOWNLOAD_PROMPT=0 pnpm install >/dev/null
COMBES_SOURCES=/work-src CORPUS_DATA=/work-data/corpus bash tooling/corpus/run-5c.sh
