-- Sonde 5D-S1 — références à core.attachment HORS périmètre corrigé (constat, non corrigé). Transaction annulée.
\pset format unaligned
\pset tuples_only on
BEGIN;
CREATE FUNCTION pg_temp.try(p text) RETURNS text LANGUAGE plpgsql AS $$
BEGIN EXECUTE p; RETURN 'NO_ERROR'; EXCEPTION WHEN OTHERS THEN RETURN SQLSTATE || ' ' || left(SQLERRM, 110); END $$;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA pg_temp TO foret_app;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
\echo '[O1] core.geo_import.original_attachment_id (Carol, collaboratrice) : pièce inexistante | de B | confidentielle de A (invisible) | publique de A'
SELECT pg_temp.try(format($i$INSERT INTO core.geo_import (organization_id, source_kind, source_label, original_attachment_id, original_sha256, source_crs, target_crs, operator_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'geojson', 'sonde', %L, repeat('a', 64), 'EPSG:2154', 'EPSG:2154', '00000000-0000-0000-0000-0000000000a3')$i$, x))
  FROM unnest(ARRAY['10000000-0000-0000-0000-0000000000ff', '10000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000a2', '10000000-0000-0000-0000-0000000000a1']) x;
ROLLBACK;
