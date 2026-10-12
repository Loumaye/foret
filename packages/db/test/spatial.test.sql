-- Tests spatiaux. Exécutés UNIQUEMENT si PostGIS est disponible.
-- Statut Phase A : IMPLEMENTED_NOT_RUNTIME_TESTED (PostGIS absent).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

-- Carré de 100 m × 100 m en Lambert-93 = 1 ha exactement.
SELECT th.expect_value('S01', 'Surface d''un carré Lambert-93 de 100 m de côté = 1 ha',
  $q$SELECT round(geo.area_ha(ST_GeomFromText('MULTIPOLYGON(((800000 6600000,800100 6600000,800100 6600100,800000 6600100,800000 6600000)))', 2154))::numeric, 9)::text$q$, '1.000000000');
SELECT th.expect_value('S02', 'Surface refusée hors Lambert-93 (SRID 4326 → NULL)',
  $q$SELECT coalesce(geo.area_ha(ST_GeomFromText('POLYGON((4 46,4.001 46,4.001 46.001,4 46.001,4 46))', 4326))::text, 'NULL')$q$, 'NULL');
SELECT th.expect_value('S03', 'Intersection de deux carrés décalés de 50 m = 0,5 ha',
  $q$SELECT round(geo.intersection_area_ha(
      ST_GeomFromText('POLYGON((800000 6600000,800100 6600000,800100 6600100,800000 6600100,800000 6600000))', 2154),
      ST_GeomFromText('POLYGON((800050 6600000,800150 6600000,800150 6600100,800050 6600100,800050 6600000))', 2154))::numeric, 9)::text$q$, '0.500000000');
SELECT th.expect_value('S04', 'Reprojection WGS84 → Lambert-93 : SRID 2154',
  $q$SELECT ST_SRID(geo.to_l93(ST_SetSRID(ST_MakePoint(4.5, 46.5), 4326)))::text$q$, '2154');
SELECT th.expect_value('S05', 'Géométrie sans SRID refusée par to_l93 (NULL)',
  $q$SELECT coalesce(geo.to_l93(ST_MakePoint(4.5, 46.5))::text, 'NULL')$q$, 'NULL');
SELECT th.expect_error('S06', 'Polygone auto-intersectant refusé par le domaine (ST_IsValid)',
  $q$SELECT 'MULTIPOLYGON(((800000 6600000,800100 6600100,800100 6600000,800000 6600100,800000 6600000)))'::geometry(MultiPolygon, 2154)::geo.multipolygon_l93$q$, '23514');
SELECT th.expect_error('S07', 'Mauvais SRID refusé par le domaine Lambert-93',
  $q$SELECT ST_GeomFromText('MULTIPOLYGON(((4 46,4.001 46,4.001 46.001,4 46.001,4 46)))', 4326)::geo.multipolygon_l93$q$, '22023');
SELECT th.expect_value('S08', 'Index GiST présents sur les géométries',
  $q$SELECT count(*)::text FROM pg_indexes WHERE indexname IN ('commune_geom_gix', 'attachment_geom_gix', 'geo_import_feature_gix') AND indexdef ILIKE '%USING gist%'$q$, '3');
