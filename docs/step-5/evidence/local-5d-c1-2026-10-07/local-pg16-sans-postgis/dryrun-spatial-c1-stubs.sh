#!/usr/bin/env bash
# Exécution À BLANC de spatial_step5d_c1.test.sql SANS PostGIS : base jetable copiée de la base de test, PostGIS SIMULÉ
# par des fonctions et un domaine texte (ST_MakePoint, ST_SetSRID, ST_SRID, ST_AsText ; geo.point_l93 = texte « SRID=2154;POINT(…) »).
# Vérifie la syntaxe et la logique des tests, PAS le comportement réel de PostGIS : C1-S02 (code 22023 du typmod) et C1-S13
# (index GiST, remplacé ici par btree) échouent par construction sous simulation. Ce n'est PAS une validation spatiale.
set -uo pipefail
ROOT="$1"; SRC_DB="${2:-foret_test}"; DB=foret_c1_dry
psql -X -q -d postgres -c "DROP DATABASE IF EXISTS $DB" -c "CREATE DATABASE $DB TEMPLATE $SRC_DB OWNER foret_owner"
psql -X -v ON_ERROR_STOP=1 -q -d $DB <<'SQL'
CREATE SCHEMA IF NOT EXISTS geo;
GRANT USAGE ON SCHEMA geo TO foret_app, foret_owner;
GRANT USAGE ON SCHEMA public TO foret_app;
CREATE DOMAIN geo.point_l93 AS text CHECK (VALUE LIKE 'SRID=2154;POINT(%');
CREATE FUNCTION public.st_makepoint(double precision, double precision) RETURNS text LANGUAGE sql IMMUTABLE AS $$ SELECT 'POINT(' || $1 || ' ' || $2 || ')' $$;
CREATE FUNCTION public.st_setsrid(text, int) RETURNS text LANGUAGE sql IMMUTABLE AS $$ SELECT 'SRID=' || $2 || ';' || $1 $$;
CREATE FUNCTION public.st_srid(text) RETURNS int LANGUAGE sql IMMUTABLE AS $$ SELECT substring($1 from 'SRID=([0-9]+);')::int $$;
CREATE FUNCTION public.st_astext(text) RETURNS text LANGUAGE sql IMMUTABLE AS $$ SELECT regexp_replace($1, '^SRID=[0-9]+;', '') $$;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA public TO foret_app;
SET ROLE foret_owner;
ALTER TABLE core.field_visit_revision DROP CONSTRAINT field_visit_revision_position_needs_geometry;
ALTER TABLE core.field_visit_revision ADD COLUMN geom geo.point_l93;
ALTER TABLE core.field_visit_revision ADD CONSTRAINT field_visit_revision_position_geometry CHECK ((position_status = 'unknown') = (geom IS NULL));
RESET ROLE;
SQL
sed 's/USING gist (geom)/USING btree (geom)/' "$ROOT/packages/db/migrations/0022s_soil_observations_spatial.sql" | psql -X -v ON_ERROR_STOP=1 -q -d $DB
psql -X -d $DB -f "$ROOT/packages/db/test/spatial_step5d_c1.test.sql" 2>&1 | grep -o '"id" : "[^"]*".*"verdict" : "[A-Z]*"' \
  | sed -E 's/^"id" : "([^"]*)".*"expected" : "([^"]*)", "obtained" : "([^"]*)", "verdict" : "([A-Z]*)"$/\1 \4 (attendu \2, obtenu \3)/'
psql -X -q -d postgres -c "DROP DATABASE $DB"
