-- Tests spatiaux de l'étape 3 (foncier). Exécutés UNIQUEMENT si PostGIS est disponible.
-- Statut tant que PostGIS est absent : IMPLEMENTED_NOT_RUNTIME_TESTED.
--
-- Géométrie de test (Lambert-93, origine X0 = 800000, Y0 = 6600000, hauteur 100 m) :
--   FP1 = [0;200] → 2 ha          UG1 = [0;100] → 1 ha    UG2 = [50;150] → 1 ha    UG3 = [180;220] → 0,4 ha
--   Recouvrement UG1 ∩ UG2 = [50;100] = 0,5 ha ; trou dans FP1 = [150;180] = 0,3 ha ; UG3 hors FP1 = [200;220] = 0,2 ha
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1');

CREATE TEMP TABLE g (k text PRIMARY KEY, geom geometry) ON COMMIT DROP;
INSERT INTO g VALUES
  ('FP1', ST_Multi(ST_MakeEnvelope(800000, 6600000, 800200, 6600100, 2154))),
  ('UG1', ST_Multi(ST_MakeEnvelope(800000, 6600000, 800100, 6600100, 2154))),
  ('UG2', ST_Multi(ST_MakeEnvelope(800050, 6600000, 800150, 6600100, 2154))),
  ('UG3', ST_Multi(ST_MakeEnvelope(800180, 6600000, 800220, 6600100, 2154))),
  ('CP1', ST_Multi(ST_MakeEnvelope(800000, 6600000, 800120, 6600100, 2154)));

INSERT INTO core.property (id, organization_id, name, area_psg_declared_ha) VALUES ('20000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété test spatiale', 2.5);
INSERT INTO core.forest_parcel (id, organization_id, property_id, code, area_declared_ha, geom, geometry_status)
  SELECT '21000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '20000000-0000-0000-0000-0000000000a1', '1', 2, geom, 'present' FROM g WHERE k = 'FP1';
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code, area_declared_ha, geom, geometry_status)
  SELECT v.id::uuid, '00000000-0000-0000-0000-0000000000a1', '20000000-0000-0000-0000-0000000000a1', '21000000-0000-0000-0000-0000000000a1', v.code, v.declared, g.geom, 'present'
    FROM (VALUES ('22000000-0000-0000-0000-000000000001', 'UG1', 1.0), ('22000000-0000-0000-0000-000000000002', 'UG2', 1.1), ('22000000-0000-0000-0000-000000000003', 'UG3', 0.4)) v(id, code, declared)
    JOIN g ON g.k = v.code;
INSERT INTO core.cadastral_parcel (id, organization_id, property_id, insee_code, section, number, area_cadastral_m2, source, geom, geometry_status)
  SELECT '23000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '20000000-0000-0000-0000-0000000000a1', '71001', 'A', '1', 12000, 'test', geom, 'present' FROM g WHERE k = 'CP1';
INSERT INTO core.mu_cadastral_link (organization_id, property_id, management_unit_id, cadastral_parcel_id)
  VALUES ('00000000-0000-0000-0000-0000000000a1', '20000000-0000-0000-0000-0000000000a1', '22000000-0000-0000-0000-000000000001', '23000000-0000-0000-0000-0000000000a1'),
         ('00000000-0000-0000-0000-0000000000a1', '20000000-0000-0000-0000-0000000000a1', '22000000-0000-0000-0000-000000000002', '23000000-0000-0000-0000-0000000000a1');

SELECT th.expect_value('G01', 'Surface SIG calculée automatiquement (UG1 = 1 ha)', $q$SELECT round(area_sig_ha::numeric, 6)::text FROM core.management_unit WHERE code = 'UG1'$q$, '1.000000');
SELECT th.expect_value('G02', 'Recouvrement UG1 ∩ UG2 détecté : 0,5 ha', $q$SELECT code_a || '/' || code_b || '=' || round(overlap_ha::numeric, 6) FROM core.check_mu_overlaps('20000000-0000-0000-0000-0000000000a1', 1.0)$q$, 'UG1/UG2=0.500000');
SELECT th.expect_value('G03', 'Trou dans la parcelle forestière 1 : 0,3 ha', $q$SELECT round(gap_ha::numeric, 6)::text FROM core.check_mu_gaps('20000000-0000-0000-0000-0000000000a1', 1.0)$q$, '0.300000');
SELECT th.expect_value('G04', 'UG3 déborde de sa parcelle forestière de 0,2 ha', $q$SELECT code || '=' || round(outside_ha::numeric, 6) FROM core.check_mu_outside_forest_parcel('20000000-0000-0000-0000-0000000000a1', 1.0)$q$, 'UG3=0.200000');
SELECT th.expect_value('G05', 'Écart déclaré / SIG affiché sans verdict (UG2 : 1,1 déclaré, 1,0 SIG)', $q$SELECT round(declared_ha::numeric, 4) || '/' || round(sig_ha::numeric, 4) || '/' || round(diff_ha::numeric, 4) FROM core.area_declared_vs_sig WHERE level = 'management_unit' AND code = 'UG2'$q$, '1.1000/1.0000/-0.1000');
SELECT th.expect_value('G06', 'Intersection UG1 ∩ parcelle cadastrale = 1 ha ; UG2 ∩ parcelle = 0,7 ha', $q$SELECT string_agg(round(area_sig_ha::numeric, 6)::text, ',' ORDER BY area_sig_ha DESC) FROM core.mu_cadastral_intersections('20000000-0000-0000-0000-0000000000a1')$q$, '1.000000,0.700000');
SELECT th.expect_value('G07', 'Part d''UG2 non couverte par ses parcelles cadastrales liées : 0,3 ha', $q$SELECT code || '=' || round(uncovered_ha::numeric, 6) FROM core.check_mu_cadastral_coverage('20000000-0000-0000-0000-0000000000a1', 1.0) WHERE code = 'UG2'$q$, 'UG2=0.300000');
SELECT th.expect_error('G08', 'Géométrie auto-intersectante refusée à l''enregistrement', $q$UPDATE core.management_unit SET geom = 'SRID=2154;MULTIPOLYGON(((800000 6600000,800100 6600100,800100 6600000,800000 6600100,800000 6600000)))'::geometry WHERE code = 'UG1'$q$, '23514');

-- Import GeoJSON avec provenance
INSERT INTO core.geo_import (id, organization_id, source_kind, source_label, original_attachment_id, original_sha256, source_crs, target_crs, transformation, operator_id)
  VALUES ('24000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'geojson', 'ug.geojson', '10000000-0000-0000-0000-0000000000a1', repeat('a', 64), 'EPSG:4326', 'EPSG:2154', 'ST_Transform EPSG:4326 → EPSG:2154', '00000000-0000-0000-0000-0000000000a2');
-- Chaque import s'exécute dans sa propre instruction ; l'UUID retourné est conservé dans imp, puis la ligne
-- est vérifiée dans une instruction suivante. (Appeler la fonction dans le WHERE d'un SELECT sur la table
-- qu'elle alimente ne garantit ni son évaluation, ni la visibilité de la ligne qu'elle crée.)
CREATE TEMP TABLE imp (k text PRIMARY KEY, id uuid NOT NULL) ON COMMIT DROP;
CREATE TEMP TABLE cnt (k text PRIMARY KEY, n bigint NOT NULL) ON COMMIT DROP;

INSERT INTO cnt SELECT 'g09', count(*) FROM core.geo_import_feature;
SELECT th.expect_value('G09a', 'Import WGS84 : la fonction s''exécute et retourne un UUID',
  $q$WITH i AS (INSERT INTO imp SELECT 'g09', core.import_geojson_polygon('24000000-0000-0000-0000-0000000000a1', 'f1', '{"type":"Polygon","coordinates":[[[4.50,46.60],[4.51,46.60],[4.51,46.61],[4.50,46.61],[4.50,46.60]]]}', false) RETURNING id) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_value('G09b', 'Import WGS84 : exactement une ligne créée, celle de l''UUID retourné',
  $q$SELECT ((SELECT count(*) FROM core.geo_import_feature) - (SELECT n FROM cnt WHERE k = 'g09')) || '/' || (SELECT count(*) FROM core.geo_import_feature f JOIN imp ON imp.id = f.id AND imp.k = 'g09')$q$, '1/1');
SELECT th.expect_value('G09', 'Import WGS84 : géométrie normalisée en EPSG:2154, originale conservée en 4326',
  $q$SELECT ST_SRID(f.normalized_geom) || '/' || ST_SRID(f.original_geom) FROM core.geo_import_feature f JOIN imp ON imp.id = f.id AND imp.k = 'g09'$q$, '2154/4326');

SELECT th.expect_error('G10', 'Import d''une géométrie invalide sans réparation autorisée : refus',
  $q$SELECT core.import_geojson_polygon('24000000-0000-0000-0000-0000000000a1', 'bowtie', '{"type":"Polygon","coordinates":[[[4.50,46.60],[4.51,46.61],[4.51,46.60],[4.50,46.61],[4.50,46.60]]]}', false)$q$, '22023');

INSERT INTO cnt SELECT 'g11', count(*) FROM core.geo_import_feature;
SELECT th.expect_value('G11a', 'Réparation autorisée : la fonction s''exécute et retourne un UUID',
  $q$WITH i AS (INSERT INTO imp SELECT 'g11', core.import_geojson_polygon('24000000-0000-0000-0000-0000000000a1', 'bowtie', '{"type":"Polygon","coordinates":[[[4.50,46.60],[4.51,46.61],[4.51,46.60],[4.50,46.61],[4.50,46.60]]]}', true) RETURNING id) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_value('G11b', 'Réparation autorisée : exactement une ligne créée, celle de l''UUID retourné',
  $q$SELECT ((SELECT count(*) FROM core.geo_import_feature) - (SELECT n FROM cnt WHERE k = 'g11')) || '/' || (SELECT count(*) FROM core.geo_import_feature f JOIN imp ON imp.id = f.id AND imp.k = 'g11')$q$, '1/1');
SELECT th.expect_value('G11', 'Réparation autorisée : consignée et listée à relire',
  $q$SELECT jsonb_array_length(r.validity_fixes)::text FROM core.geo_import_feature_review r JOIN imp ON imp.id = r.id AND imp.k = 'g11'$q$, '1');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1');
SELECT th.expect_value('G12', 'B n''obtient aucune anomalie sur une propriété de A', $q$SELECT count(*)::text FROM core.check_missing_geometries('20000000-0000-0000-0000-0000000000a1')$q$, '0');
ROLLBACK;

SELECT th.expect_value('G13', 'Index GiST sur les géométries du foncier', $q$SELECT count(*)::text FROM pg_indexes WHERE indexname IN ('cadastral_parcel_geom_gix', 'forest_parcel_geom_gix', 'management_unit_geom_gix') AND indexdef ILIKE '%USING gist%'$q$, '3');
