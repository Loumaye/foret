#!/usr/bin/env bash
# Charge une reconstruction foncière non spatiale (voir load-reconstruction.sql).
set -euo pipefail
[ $# -eq 6 ] || { echo "usage: $0 <base> <issuer> <subject> <organisation_uuid> <dossier out> <pdf source>" >&2; exit 2; }
DB="$1"; ISSUER="$2"; SUBJECT="$3"; ORG="$4"; DIR="$(cd "$5" && pwd)"; SRC="$6"
case "$DIR" in *"'"*) echo "Chemin contenant une apostrophe refusé" >&2; exit 2;; esac
SHA=$(sha256sum "$SRC" | cut -d' ' -f1)
SIZE=$(stat -c %s "$SRC")
sed "s#__DIR__#${DIR}#g" "$(dirname "$0")/load-reconstruction.sql" \
  | psql -X -v ON_ERROR_STOP=1 -d "$DB" -v issuer="$ISSUER" -v subject="$SUBJECT" -v org="$ORG" \
         -v src_name="$(basename "$SRC")" -v src_sha="$SHA" -v src_size="$SIZE"
