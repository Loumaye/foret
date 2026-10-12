#!/usr/bin/env bash
# Étape 5B sous Docker (PostgreSQL 16 + PostGIS) : chaîne documentaire réelle + auto-contrôle de la chaîne.
# Le conteneur télécharge les fichiers officiels (réseau requis) ; ceux déjà présents dans data/corpus du dépôt monté
# sont réutilisés s'ils correspondent au verrou. Les fichiers téléchargés sont recopiés dans data/corpus (hors git),
# les résultats dans docs/step-5/results/5b, même en cas d'échec. Sans réseau : BLOCKED_BY_ENVIRONMENT (code 3).
set -uo pipefail
rm -rf /work /work-src /work-data && mkdir -p /work /work-src /work-data/corpus
cd /src
tar --exclude='./node_modules' --exclude='./packages/*/node_modules' --exclude='./data' -cf - . | tar -xf - -C /work
[ -d /src/data/corpus ] && cp -r /src/data/corpus/. /work-data/corpus/
cd /work
find . -name '*.sh' -o -name '*.sql' -o -name '*.sha256' | xargs sed -i 's/\r$//'
copy_back() {
  mkdir -p /src/docs/step-5/results/5b /src/data/corpus
  cp -r /work/docs/step-5/results/5b/. /src/docs/step-5/results/5b/ 2>/dev/null || true
  cp -r /work-data/corpus/. /src/data/corpus/ 2>/dev/null || true
}
trap copy_back EXIT
while read -r _ f; do
  if [ -f "/src/data/combes/$f" ]; then mkdir -p "/work-src/$(dirname "$f")"; cp "/src/data/combes/$f" "/work-src/$f"; fi
done < tooling/e2e/combes-sources.sha256
COREPACK_ENABLE_DOWNLOAD_PROMPT=0 pnpm install --offline >/dev/null 2>&1 || COREPACK_ENABLE_DOWNLOAD_PROMPT=0 pnpm install >/dev/null
COMBES_SOURCES=/work-src CORPUS_DATA=/work-data/corpus bash tooling/corpus/run-5b.sh; rc=$?
bash tooling/corpus/selftest/selftest-5b.sh || { [ "$rc" = 0 ] && rc=1; }
exit "$rc"
