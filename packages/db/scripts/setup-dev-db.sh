#!/usr/bin/env bash
# Base de développement persistante (n'est PAS détruite par test-db.sh, qui utilise foret_test).
# Crée la base si besoin, applique les migrations, crée une organisation pilote et un compte
# technique d'import (identité locale, sans OIDC réel : Phase B).
set -euo pipefail
DB="${FORET_DEV_DB:-foret_dev}"
DIR="$(cd "$(dirname "$0")" && pwd)"
psql -X -q -v ON_ERROR_STOP=1 -d postgres -f "$DIR/bootstrap.sql"
if ! psql -X -At -d postgres -c "SELECT 1 FROM pg_database WHERE datname = '$DB'" | grep -q 1; then
  psql -X -q -d postgres -c "CREATE DATABASE $DB OWNER foret_owner"
fi
FORET_DB="$DB" bash "$DIR/migrate.sh"
psql -X -q -v ON_ERROR_STOP=1 -d "$DB" <<'SQL'
BEGIN;
SET LOCAL ROLE foret_owner;
INSERT INTO core.organization (id, name) VALUES ('0f0f0f0f-0000-4000-8000-000000000001', 'Organisation pilote (développement)') ON CONFLICT (id) DO NOTHING;
INSERT INTO core.app_user (id, email, display_name, auth_issuer, auth_subject)
  VALUES ('0f0f0f0f-0000-4000-8000-000000000002', 'import@pilote.invalid', 'Compte technique d''import', 'urn:foret:local-dev', 'local|import')
  ON CONFLICT (id) DO NOTHING;
INSERT INTO core.membership (organization_id, user_id, role)
  SELECT '0f0f0f0f-0000-4000-8000-000000000001', '0f0f0f0f-0000-4000-8000-000000000002', 'manager'
   WHERE NOT EXISTS (SELECT 1 FROM core.membership WHERE user_id = '0f0f0f0f-0000-4000-8000-000000000002' AND revoked_at IS NULL);
-- Compte humain pilote : porte les décisions humaines transcrites (D1, D2…) en développement,
-- distinct du compte technique d'import. Aucune donnée personnelle ; l'identité OIDC réelle arrive en Phase B.
INSERT INTO core.app_user (id, email, display_name, auth_issuer, auth_subject)
  VALUES ('0f0f0f0f-0000-4000-8000-000000000003', 'gestionnaire@pilote.invalid', 'Gestionnaire pilote (décisions)', 'urn:foret:local-dev', 'local|pilot-manager')
  ON CONFLICT (id) DO NOTHING;
INSERT INTO core.membership (organization_id, user_id, role)
  SELECT '0f0f0f0f-0000-4000-8000-000000000001', '0f0f0f0f-0000-4000-8000-000000000003', 'manager'
   WHERE NOT EXISTS (SELECT 1 FROM core.membership WHERE user_id = '0f0f0f0f-0000-4000-8000-000000000003' AND revoked_at IS NULL);
COMMIT;
SQL
echo "Base $DB prête (organisation pilote 0f0f0f0f-0000-4000-8000-000000000001)."
