#!/usr/bin/env bash
# Charge une propriété depuis les gabarits CSV (voir load-property-csv.sql).
set -euo pipefail
[ $# -eq 5 ] || { echo "usage: $0 <base> <issuer> <subject> <organisation_uuid> <dossier>" >&2; exit 2; }
DB="$1"; ISSUER="$2"; SUBJECT="$3"; ORG="$4"; DIR="$(cd "$5" && pwd)"
case "$DIR" in *"'"*) echo "Chemin contenant une apostrophe refusé" >&2; exit 2;; esac
sed "s#__DIR__#${DIR}#g" "$(dirname "$0")/load-property-csv.sql" \
  | psql -X -v ON_ERROR_STOP=1 -d "$DB" -v issuer="$ISSUER" -v subject="$SUBJECT" -v org="$ORG"
