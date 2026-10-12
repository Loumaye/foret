#!/usr/bin/env bash
# Étape 5D-A1 / 5D-A2 sous Docker (PostgreSQL 16 + PostGIS) : lots CNPF Douglas et chênes blancs, SANS RÉSEAU.
# Les PDF fournis par l'utilisateur sont lus dans data/corpus/<lot>/ du dépôt monté et vérifiés contre le verrou ;
# un fichier absent donne BLOCKED_BY_ENVIRONMENT (jamais téléchargé). Enchaîne run-5c (base conservée) puis le chargement
# documentaire 5D-A et ses contrôles. Résultats : docs/step-5/results/5da (et docs/step-5/results/5c).
set -uo pipefail
rm -rf /work /work-src /work-data && mkdir -p /work /work-src /work-data/corpus
cd /src
tar --exclude='./node_modules' --exclude='./packages/*/node_modules' --exclude='./data' -cf - . | tar -xf - -C /work
[ -d /src/data/corpus ] && cp -r /src/data/corpus/. /work-data/corpus/
cd /work
find . -name '*.sh' -o -name '*.sql' -o -name '*.sha256' | xargs sed -i 's/\r$//'
copy_back() {
  for r in 5c 5da; do mkdir -p "/src/docs/step-5/results/$r"; cp -r "/work/docs/step-5/results/$r/." "/src/docs/step-5/results/$r/" 2>/dev/null || true; done
}
trap copy_back EXIT
while read -r _ f; do
  if [ -f "/src/data/combes/$f" ]; then mkdir -p "/work-src/$(dirname "$f")"; cp "/src/data/combes/$f" "/work-src/$f"; fi
done < tooling/e2e/combes-sources.sha256
COREPACK_ENABLE_DOWNLOAD_PROMPT=0 pnpm install --offline >/dev/null 2>&1 || COREPACK_ENABLE_DOWNLOAD_PROMPT=0 pnpm install >/dev/null
COMBES_SOURCES=/work-src CORPUS_DATA=/work-data/corpus bash tooling/corpus/run-5da.sh
