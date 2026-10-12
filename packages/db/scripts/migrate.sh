#!/usr/bin/env bash
# Applique les migrations dans l'ordre. Connexion superutilisateur requise (extensions).
# Les migrations spatiales (NNNNs_*.sql) sont appliquées seulement si PostGIS est disponible ;
# sinon elles sont enregistrées NOT_EXECUTED_MISSING_POSTGIS et seront appliquées au prochain passage.
# Une migration déjà appliquée dont le contenu a changé est refusée (immuabilité).
set -euo pipefail
DB="${FORET_DB:?FORET_DB requis}"
DIR="$(cd "$(dirname "$0")/../migrations" && pwd)"
PSQL=(psql -X -q -v ON_ERROR_STOP=1 -d "$DB")

"${PSQL[@]}" <<'SQL'
CREATE SCHEMA IF NOT EXISTS meta;
CREATE TABLE IF NOT EXISTS meta.schema_migration (
  version    text PRIMARY KEY,
  file       text NOT NULL,
  sha256     char(64) NOT NULL,
  status     text NOT NULL CHECK (status IN ('APPLIED', 'NOT_EXECUTED_MISSING_POSTGIS')),
  applied_at timestamptz,
  note       text
);
SQL

POSTGIS=$("${PSQL[@]}" -At -c "SELECT count(*) FROM pg_available_extensions WHERE name = 'postgis'")

for f in $(ls "$DIR"/*.sql | sort); do
  file=$(basename "$f")
  version="${file%.sql}"
  sha=$(sha256sum "$f" | cut -d' ' -f1)
  row=$("${PSQL[@]}" -At -c "SELECT status || '|' || sha256 FROM meta.schema_migration WHERE version = '$version'")
  status="${row%%|*}"
  prev_sha="${row##*|}"
  if [ "$status" = "APPLIED" ]; then
    if [ "$prev_sha" != "$sha" ]; then echo "ERREUR : $file a changé depuis son application" >&2; exit 1; fi
    echo "= $file (déjà appliquée)"
    continue
  fi
  if [[ "$version" =~ ^[0-9]{4}s_ ]] && [ "$POSTGIS" = "0" ]; then
    "${PSQL[@]}" -c "INSERT INTO meta.schema_migration (version, file, sha256, status, note)
      VALUES ('$version', '$file', '$sha', 'NOT_EXECUTED_MISSING_POSTGIS', 'Extension postgis absente du serveur')
      ON CONFLICT (version) DO UPDATE SET sha256 = EXCLUDED.sha256, status = EXCLUDED.status, note = EXCLUDED.note"
    echo "- $file NOT_EXECUTED_MISSING_POSTGIS"
    continue
  fi
  "${PSQL[@]}" -1 -f "$f"
  "${PSQL[@]}" -c "INSERT INTO meta.schema_migration (version, file, sha256, status, applied_at)
    VALUES ('$version', '$file', '$sha', 'APPLIED', now())
    ON CONFLICT (version) DO UPDATE SET sha256 = EXCLUDED.sha256, status = 'APPLIED', applied_at = now(), note = NULL"
  echo "+ $file APPLIED"
done
