-- Sonde : core.check_mu_version_geo_feature (0020s, SECURITY DEFINER) — chemin applicatif réel, transaction annulée.
\set ON_ERROR_STOP 1
\pset tuples_only on
\pset format unaligned
BEGIN;
CREATE FUNCTION pg_temp.try(p text) RETURNS text LANGUAGE plpgsql AS $$
BEGIN EXECUTE p; RETURN 'OK'; EXCEPTION WHEN OTHERS THEN RETURN SQLSTATE || ' ' || regexp_replace(SQLERRM, '[0-9a-f]{8}-[0-9a-f-]{27}', '<uuid>', 'g'); END $$;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA pg_temp TO foret_app;
SELECT 'D1 présent : ' || count(*) FROM core.management_unit WHERE id = 'd1000002-0000-0000-0000-000000000005';
SET LOCAL ROLE foret_owner;
INSERT INTO core.geo_import (id, organization_id, source_kind, source_label, source_crs, target_crs, operator_id) VALUES
  ('5e60000a-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'drawn', 'B (test)', 'EPSG:2154', 'EPSG:2154', '00000000-0000-0000-0000-0000000000b2'),
  ('5e60000a-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'drawn', 'A (test)', 'EPSG:2154', 'EPSG:2154', '00000000-0000-0000-0000-0000000000a2');
INSERT INTO core.geo_import_feature (id, organization_id, geo_import_id, original_feature_ref, original_geom, normalized_geom, validity_fixes) VALUES
  ('5e60000b-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5e60000a-0000-0000-0000-0000000000b1', 'b', ST_Multi(ST_MakeEnvelope(800000, 6600000, 800100, 6600100, 2154)), ST_Multi(ST_MakeEnvelope(800000, 6600000, 800100, 6600100, 2154)), '[]'),
  ('5e60000b-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e60000a-0000-0000-0000-0000000000a1', 'a', ST_Multi(ST_MakeEnvelope(800000, 6600000, 800100, 6600100, 2154)), ST_Multi(ST_MakeEnvelope(800000, 6600000, 800100, 6600100, 2154)), '[]');
SET LOCAL ROLE foret_app;
CREATE TEMP VIEW _x AS SELECT 1;
\set ins 'INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, code, basis, geo_import_feature_id) VALUES (''%s'', ''d1000000-0000-0000-0000-0000000000a1'', ''d1000002-0000-0000-0000-000000000005'', ''d1000001-0000-0000-0000-000000000001'', 1, 1, ''U05'', ''document'', ''%s'')'
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT 'Alice voit les entités : ' || coalesce(string_agg(right(id::text, 2), ',' ORDER BY id), '-') FROM core.geo_import_feature WHERE id::text LIKE '5e60000b%';
SELECT 'Alice, entité de A : ' || pg_temp.try(format(:'ins', '00000000-0000-0000-0000-0000000000a1', '5e60000b-0000-0000-0000-0000000000a1'));
SELECT 'Alice, entité de B : ' || pg_temp.try(format(:'ins', '00000000-0000-0000-0000-0000000000a1', '5e60000b-0000-0000-0000-0000000000b1'));
SELECT 'Alice, entité inexistante : ' || pg_temp.try(format(:'ins', '00000000-0000-0000-0000-0000000000a1', '5e60000b-0000-0000-0000-0000000000ff'));
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT 'Carol voit les entités : ' || coalesce(string_agg(right(id::text, 2), ',' ORDER BY id), '-') FROM core.geo_import_feature WHERE id::text LIKE '5e60000b%';
SELECT 'Carol, entité de B : ' || pg_temp.try(format(:'ins', '00000000-0000-0000-0000-0000000000a1', '5e60000b-0000-0000-0000-0000000000b1'));
SELECT 'Carol, entité inexistante : ' || pg_temp.try(format(:'ins', '00000000-0000-0000-0000-0000000000a1', '5e60000b-0000-0000-0000-0000000000ff'));
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT 'Bob écrivant dans A, entité de A : ' || pg_temp.try(format(:'ins', '00000000-0000-0000-0000-0000000000a1', '5e60000b-0000-0000-0000-0000000000a1'));
SELECT 'Bob écrivant dans A, entité inexistante : ' || pg_temp.try(format(:'ins', '00000000-0000-0000-0000-0000000000a1', '5e60000b-0000-0000-0000-0000000000ff'));
SELECT 'Bob dans B (propriété de A citée), entité de A : ' || pg_temp.try(format(:'ins', '00000000-0000-0000-0000-0000000000b1', '5e60000b-0000-0000-0000-0000000000a1'));
SELECT 'Bob dans B (propriété de A citée), entité inexistante : ' || pg_temp.try(format(:'ins', '00000000-0000-0000-0000-0000000000b1', '5e60000b-0000-0000-0000-0000000000ff'));
ROLLBACK;
