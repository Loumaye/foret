-- Étape 5D-D1b — partie spatiale (0020s) : géométrie par version d'UG, position de révision de visite,
-- rapports spatiaux à tolérance obligatoire. Exécuté UNIQUEMENT si PostGIS est disponible, après
-- step5d_d1_mu_versions.test.sql (propriété D1 d1…a1, parcelles D1-P1 / D1-P2, UG U01…U80 validées).
-- Données SYNTHÉTIQUES ; transaction annulée.
--
-- Géométrie de test (Lambert-93, origine X0 = 800000, Y0 = 6600000, hauteur 100 m) :
--   D1-P1 = [0;200] (2 ha)   D1-P2 = [200;400] (2 ha)
--   VS1 (U01, P1, 2020→)  = [0;100]  (1 ha, déclarée 1,2 ha)   VS2 (U02, P1, 2020→) = [50;150]
--   VS3 (U03, version sur P2, identité sur P1, 2020→) = [250;350]   VS4 (U04, P1, 2030→) = [150;250]
--   Chevauchement VS1 ∩ VS2 = 0,5 ha ; VS4 hors de P1 = [200;250] = 0,5 ha ;
--   trous au 2026-06-01 : P1 [150;200] = 0,5 ha, P2 [200;250] ∪ [350;400] = 1 ha ; au 2031-06-01 : P1 couverte.
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
-- Entité SIG d'ORG_B (écrite par le propriétaire) pour le contrôle d'organisation de geo_import_feature_id.
SET LOCAL ROLE foret_owner;
INSERT INTO core.geo_import (id, organization_id, source_kind, source_label, source_crs, target_crs, operator_id)
  VALUES ('d100000a-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'drawn', 'Tracé B (test)', 'EPSG:2154', 'EPSG:2154', '00000000-0000-0000-0000-0000000000b2');
INSERT INTO core.geo_import_feature (id, organization_id, geo_import_id, original_feature_ref, original_geom, normalized_geom, validity_fixes)
  VALUES ('d100000b-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'd100000a-0000-0000-0000-0000000000b1', 'b1',
          ST_Multi(ST_MakeEnvelope(800000, 6600000, 800100, 6600100, 2154)), ST_Multi(ST_MakeEnvelope(800000, 6600000, 800100, 6600100, 2154)), '[]');
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;
UPDATE core.forest_parcel SET geom = ST_Multi(ST_MakeEnvelope(800000, 6600000, 800200, 6600100, 2154)), geometry_status = 'present' WHERE id = 'd1000001-0000-0000-0000-000000000001';
UPDATE core.forest_parcel SET geom = ST_Multi(ST_MakeEnvelope(800200, 6600000, 800400, 6600100, 2154)), geometry_status = 'present' WHERE id = 'd1000001-0000-0000-0000-000000000002';

SELECT th.expect_error('UV-S01a', 'Version : géométrie en EPSG:4326 refusée (domaine Lambert-93)',
  $q$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, code, basis, geom, geometry_status)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000005', 'd1000001-0000-0000-0000-000000000001', 1, 1, 'U05', 'document', ST_Multi(ST_MakeEnvelope(4.5, 46.6, 4.51, 46.61, 4326)), 'present')$q$, '22023');
SELECT th.expect_error('UV-S01b', 'Version : géométrie invalide (auto-intersection) refusée',
  $q$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, code, basis, geom, geometry_status)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000005', 'd1000001-0000-0000-0000-000000000001', 1, 1, 'U05', 'document', 'SRID=2154;MULTIPOLYGON(((800000 6600000,800100 6600100,800100 6600000,800000 6600100,800000 6600000)))'::geometry, 'present')$q$, '23514');
-- Un Polygon Lambert-93 compatible est accepté : le domaine geo.multipolygon_l93 le convertit en MultiPolygon
-- (comportement PostGIS constaté sous Docker) ; la valeur stockée est donc toujours de type MultiPolygon.
SELECT th.expect_value('UV-S01c', 'Version : Polygon Lambert-93 compatible accepté, stocké en MULTIPOLYGON (type final garanti par le domaine)',
  $q$WITH i AS (INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, code, basis, geom, geometry_status)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000006', 'd1000001-0000-0000-0000-000000000001', 1, 1, 'U06', 'document', ST_MakeEnvelope(800000, 6600000, 800100, 6600100, 2154), 'present')
     RETURNING geom) SELECT GeometryType(geom) || '/' || ST_SRID(geom) FROM i$q$, 'MULTIPOLYGON/2154');
SELECT th.expect_error('UV-S02a', 'Version : statut « present » sans géométrie refusé',
  $q$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, code, basis, geometry_status)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000005', 'd1000001-0000-0000-0000-000000000001', 1, 1, 'U05', 'document', 'present')$q$, '23514');
SELECT th.expect_error('UV-S02b', 'Version : géométrie avec statut « absent » refusée',
  $q$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, code, basis, geom)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000005', 'd1000001-0000-0000-0000-000000000001', 1, 1, 'U05', 'document', ST_Multi(ST_MakeEnvelope(800000, 6600000, 800100, 6600100, 2154)))$q$, '23514');
SELECT th.expect_error('UV-S02c', 'Version : entité SIG d''une autre organisation refusée',
  $q$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, code, basis, geo_import_feature_id)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000005', 'd1000001-0000-0000-0000-000000000001', 1, 1, 'U05', 'document', 'd100000b-0000-0000-0000-0000000000b1')$q$, '23503');

INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, area_declared_ha, geom, geometry_status)
  VALUES ('d100000c-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000001', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', 'U01', 'document', 1.2, ST_Multi(ST_MakeEnvelope(800000, 6600000, 800100, 6600100, 2154)), 'present'),
         ('d100000c-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000002', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', 'U02', 'document', NULL, ST_Multi(ST_MakeEnvelope(800050, 6600000, 800150, 6600100, 2154)), 'present'),
         ('d100000c-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000003', 'd1000001-0000-0000-0000-000000000002', 1, 1, '2020-01-01', 'U03', 'document', NULL, ST_Multi(ST_MakeEnvelope(800250, 6600000, 800350, 6600100, 2154)), 'present'),
         ('d100000c-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000004', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2030-01-01', 'U04', 'document', NULL, ST_Multi(ST_MakeEnvelope(800150, 6600000, 800250, 6600100, 2154)), 'present');
SELECT th.expect_value('UV-S03', 'Surface SIG calculée (1 ha), surface déclarée inchangée (1,2 ha)',
  $q$SELECT round(area_sig_ha::numeric, 6) || '/' || area_declared_ha FROM core.management_unit_version WHERE id = 'd100000c-0000-0000-0000-000000000001'$q$, '1.000000/1.2000');
SELECT th.expect_value('UV-S04a', 'Version hors de SA parcelle : VS4 déborde de P1 de 0,5 ha ; VS3 (version sur P2, identité sur P1) non signalée',
  $q$SELECT string_agg(code || '=' || round(outside_ha::numeric, 6), ',' ORDER BY code) FROM core.check_mu_version_outside_parcel('d1000000-0000-0000-0000-0000000000a1', 1.0)$q$, 'U04=0.500000');
SELECT th.expect_value('UV-S04b', 'Chevauchements au 2026-06-01 : VS1 ∩ VS2 = 0,5 ha',
  $q$SELECT string_agg(code_a || '/' || code_b || '=' || round(overlap_ha::numeric, 6), ',') FROM core.check_mu_version_overlaps('d1000000-0000-0000-0000-0000000000a1', '2026-06-01', 1.0)$q$, 'U01/U02=0.500000');
SELECT th.expect_value('UV-S04c', 'Chevauchements au 2019-06-01 : aucune version valable, aucun signalement',
  $q$SELECT count(*)::text FROM core.check_mu_version_overlaps('d1000000-0000-0000-0000-0000000000a1', '2019-06-01', 1.0)$q$, '0');
SELECT th.expect_value('UV-S04d', 'Trous au 2026-06-01 : P1 0,5 ha, P2 1 ha',
  $q$SELECT string_agg(code || '=' || round(gap_ha::numeric, 6), ',' ORDER BY code) FROM core.check_mu_version_gaps('d1000000-0000-0000-0000-0000000000a1', '2026-06-01', 1.0)$q$, 'D1-P1=0.500000,D1-P2=1.000000');
SELECT th.expect_value('UV-S04e', 'Trous au 2031-06-01 : P1 couverte (VS4 valable), P2 1 ha',
  $q$SELECT string_agg(code || '=' || round(gap_ha::numeric, 6), ',' ORDER BY code) FROM core.check_mu_version_gaps('d1000000-0000-0000-0000-0000000000a1', '2031-06-01', 1.0)$q$, 'D1-P2=1.000000');
SELECT th.expect_error('UV-S04f', 'Rapport sans tolérance refusé', $q$SELECT count(*) FROM core.check_mu_version_overlaps('d1000000-0000-0000-0000-0000000000a1', '2026-06-01', NULL)$q$, '22023');
SELECT th.expect_error('UV-S04g', 'Rapport à tolérance négative refusé', $q$SELECT count(*) FROM core.check_mu_version_gaps('d1000000-0000-0000-0000-0000000000a1', '2026-06-01', -1)$q$, '22023');
SELECT th.expect_error('UV-S04h', 'Rapport « hors parcelle » sans tolérance refusé', $q$SELECT count(*) FROM core.check_mu_version_outside_parcel('d1000000-0000-0000-0000-0000000000a1', NULL)$q$, '22023');
SELECT th.expect_value('UV-S04i', 'Rapports non bloquants : les quatre versions restent actives',
  $q$SELECT count(*)::text FROM core.mu_version_active WHERE id IN ('d100000c-0000-0000-0000-000000000001', 'd100000c-0000-0000-0000-000000000002', 'd100000c-0000-0000-0000-000000000003', 'd100000c-0000-0000-0000-000000000004') AND geom IS NOT NULL$q$, '4');

SELECT th.expect_error('UV-S06a', 'Application : UPDATE de la géométrie d''une version refusé', $q$UPDATE core.management_unit_version SET geom = NULL, geometry_status = 'absent' WHERE id = 'd100000c-0000-0000-0000-000000000001'$q$, '42501');
UPDATE core.management_unit SET geom = ST_Multi(ST_MakeEnvelope(800000, 6600000, 800180, 6600100, 2154)), geometry_status = 'present' WHERE id = 'd1000002-0000-0000-0000-000000000001';
SELECT th.expect_value('UV-S06b', 'Géométrie courante héritée modifiée : géométrie de la version inchangée, divergence lisible',
  $q$SELECT ST_Equals(v.geom, ST_Multi(ST_MakeEnvelope(800000, 6600000, 800100, 6600100, 2154))) || '/' || round(v.area_sig_ha::numeric, 6) || '/' || round(mu.area_sig_ha::numeric, 6)
     FROM core.management_unit_version v JOIN core.management_unit mu ON mu.id = v.management_unit_id WHERE v.id = 'd100000c-0000-0000-0000-000000000001'$q$, 'true/1.000000/1.800000');

INSERT INTO core.field_visit (id, organization_id, property_id) VALUES ('d100000c-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1');
SELECT th.expect_error('UV-S05a', 'Révision : point en EPSG:4326 refusé',
  $q$INSERT INTO core.field_visit_revision (organization_id, property_id, visit_id, revision_no, position_status, position_source, position_method, geom)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd100000c-0000-0000-0000-0000000000f1', 1, 'measured', 'gps', 'gnss', ST_SetSRID(ST_MakePoint(4.5, 46.6), 4326))$q$, '22023');
SELECT th.expect_error('UV-S05b', 'Révision : géométrie avec position « unknown » refusée (aucune position inventée)',
  $q$INSERT INTO core.field_visit_revision (organization_id, property_id, visit_id, revision_no, geom)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd100000c-0000-0000-0000-0000000000f1', 1, ST_SetSRID(ST_MakePoint(800010, 6600010), 2154))$q$, '23514');
SELECT th.expect_error('UV-S05c', 'Révision : position « measured » sans géométrie refusée',
  $q$INSERT INTO core.field_visit_revision (organization_id, property_id, visit_id, revision_no, position_status, position_source, position_method)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd100000c-0000-0000-0000-0000000000f1', 1, 'measured', 'gps', 'gnss')$q$, '23514');
SELECT th.expect_error('UV-S05d', 'Révision : position connue sans source ni méthode refusée',
  $q$INSERT INTO core.field_visit_revision (organization_id, property_id, visit_id, revision_no, position_status, geom)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd100000c-0000-0000-0000-0000000000f1', 1, 'measured', ST_SetSRID(ST_MakePoint(800010, 6600010), 2154))$q$, '23514');
SELECT th.expect_value('UV-S05e', 'Révision : point Lambert-93 avec source et méthode accepté, exposé par la révision active',
  $q$WITH i AS (INSERT INTO core.field_visit_revision (organization_id, property_id, visit_id, revision_no, position_status, position_source, position_method, coordinates_as_written, geom)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd100000c-0000-0000-0000-0000000000f1', 1, 'measured', 'gps', 'gnss', 'x=800010 y=6600010 (tel qu''écrit)', ST_SetSRID(ST_MakePoint(800010, 6600010), 2154)) RETURNING ST_SRID(geom) AS s)
     SELECT s::text FROM i$q$, '2154');
SELECT th.expect_value('UV-S05f', 'Vue des révisions actives : géométrie exposée', $q$SELECT ST_AsText(geom) FROM core.field_visit_active_revision WHERE visit_id = 'd100000c-0000-0000-0000-0000000000f1'$q$, 'POINT(800010 6600010)');
ROLLBACK;

SELECT th.expect_value('UV-S07', 'Index GiST sur les géométries de version et de révision de visite',
  $q$SELECT count(*)::text FROM pg_indexes WHERE indexname IN ('management_unit_version_geom_gix', 'field_visit_revision_geom_gix') AND indexdef ILIKE '%USING gist%'$q$, '2');
SELECT th.expect_value('UV-S08', 'Contrainte « aucune position sans PostGIS » retirée par 0020s ; cohérence statut ↔ géométrie et description de position présentes',
  $q$SELECT bool_or(conname = 'field_visit_revision_position_needs_geometry') || '/' || bool_or(conname = 'field_visit_revision_position_geometry')
            || '/' || bool_or(conname = 'field_visit_revision_position_described')
       FROM pg_constraint WHERE conrelid = 'core.field_visit_revision'::regclass AND contype = 'c'$q$, 'false/true/true');
