-- Étape 4A — partie spatiale (0011s) : position des placettes, jamais inventée.
-- Exécuté UNIQUEMENT si PostGIS est disponible, après step4_inventory.test.sql (lot 44000001…02 resté ouvert).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO inv.plot (id, organization_id, property_id, campaign_id) VALUES
  ('45000000-0000-0000-0000-000000000009', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001');

SELECT th.expect_value('SG01', 'Position mesurée : point Lambert-93 avec source et méthode accepté',
  $q$WITH r AS (INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, position_status, position_source, position_method, geom, source_locator)
     VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000009', 1, '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000002', 'plot_sheet', 'measured', 'GPS de test', 'relevé synthétique', ST_SetSRID(ST_MakePoint(800000, 6600000), 2154), 'Spatial!A1')
     RETURNING ST_SRID(geom) || '/' || position_status AS x) SELECT x FROM r$q$, '2154/measured');
SELECT th.expect_error('SG02', 'Position « measured » sans géométrie refusée', $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, protocol_version_id, protocol_basis, position_status, position_source, position_method, source_locator) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000009', 2, id, 'test', '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000002', 'plot_sheet', 'measured', 'GPS', 'test', 'x' FROM inv.plot_revision WHERE plot_id = '45000000-0000-0000-0000-000000000009'$q$, '23514');
SELECT th.expect_error('SG03', 'Géométrie avec position « unknown » refusée (aucune position inventée)', $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, protocol_version_id, protocol_basis, geom, source_locator) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000009', 2, id, 'test', '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000002', 'plot_sheet', ST_SetSRID(ST_MakePoint(800000, 6600000), 2154), 'x' FROM inv.plot_revision WHERE plot_id = '45000000-0000-0000-0000-000000000009'$q$, '23514');
SELECT th.expect_error('SG04', 'Point en WGS84 (EPSG:4326) refusé : seule la géométrie Lambert-93 est stockée', $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, protocol_version_id, protocol_basis, position_status, position_source, position_method, geom, source_locator) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000009', 2, id, 'test', '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000002', 'plot_sheet', 'measured', 'GPS', 'test', ST_SetSRID(ST_MakePoint(4.5, 46.6), 4326), 'x' FROM inv.plot_revision WHERE plot_id = '45000000-0000-0000-0000-000000000009'$q$, '22023');
SELECT th.expect_value('SG05', 'Vue des révisions actives : géométrie exposée', $q$SELECT ST_AsText(geom) FROM inv.plot_active_revision WHERE plot_id = '45000000-0000-0000-0000-000000000009'$q$, 'POINT(800000 6600000)');
SELECT th.expect_value('SG06', 'Placettes existantes sans position : statut « unknown », aucune géométrie', $q$SELECT count(*)::text FROM inv.plot_revision WHERE plot_id <> '45000000-0000-0000-0000-000000000009' AND (position_status <> 'unknown' OR geom IS NOT NULL)$q$, '0');
ROLLBACK;

SELECT th.expect_value('SG07', 'Index GiST sur la position des placettes', $q$SELECT count(*)::text FROM pg_indexes WHERE indexname = 'plot_revision_geom_gix' AND indexdef ILIKE '%USING gist%'$q$, '1');
