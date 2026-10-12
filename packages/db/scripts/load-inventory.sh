#!/usr/bin/env bash
# Charge un inventaire extrait (voir load-inventory.sql). Tout ou rien.
set -euo pipefail
[ $# -eq 9 ] || { echo "usage: $0 <base> <issuer> <subject> <org> <propriété> <code campagne> <code protocole> <dossier extrait> <classeur xlsx>" >&2; exit 2; }
DB="$1"; ISSUER="$2"; SUBJECT="$3"; ORG="$4"; PROP="$5"; CAMP="$6"; PROTO="$7"; DIR="$(cd "$8" && pwd)"; XLSX="$9"
case "$DIR" in *"'"*) echo "Chemin contenant une apostrophe refusé" >&2; exit 2;; esac
SHA=$(sha256sum "$XLSX" | cut -d' ' -f1)
SIZE=$(stat -c %s "$XLSX")
sed "s#__DIR__#${DIR}#g" "$(dirname "$0")/load-inventory.sql" \
  | psql -X -v ON_ERROR_STOP=1 -d "$DB" -v issuer="$ISSUER" -v subject="$SUBJECT" -v org="$ORG" -v property_name="$PROP" \
         -v campaign_code="$CAMP" -v campaign_label="Inventaire terrain 2024 (classeur)" -v protocol_code="$PROTO" \
         -v xlsx_name="$(basename "$XLSX" | tr ' ' '_')" -v xlsx_sha="$SHA" -v xlsx_size="$SIZE" \
         -v psg_storage_key="import/PSG_Domaine_des_Combes_ANONYMISE.pdf" -v parser_version="1"
