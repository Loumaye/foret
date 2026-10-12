-- Étape 5D-C1 — partie spatiale (0022s) : position propre d'une observation de sol (Point Lambert-93).
-- Exécuté UNIQUEMENT si PostGIS est disponible. Données SYNTHÉTIQUES (préfixe c1…) ; transaction annulée.
-- Coordonnées de test (Lambert-93) : visite au point (800500, 6600500) ; sondages à (800510, 6600505) et (800530, 6600520).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('c1000000-0000-0000-0000-00000000005a', '00000000-0000-0000-0000-0000000000a1', 'Propriété C1 spatiale (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('c1000001-0000-0000-0000-00000000005a', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a', 'CS-P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('c1000002-0000-0000-0000-00000000005a', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a', 'c1000001-0000-0000-0000-00000000005a', 'CSU');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('c1000003-0000-0000-0000-00000000005a', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a', 'c1000002-0000-0000-0000-00000000005a',
          'c1000001-0000-0000-0000-00000000005a', 1, 1, '2020-01-01', 'CSU', 'document');
INSERT INTO core.field_visit (id, organization_id, property_id) VALUES ('c1000006-0000-0000-0000-00000000005a', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a');
INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, observed_on, position_status, position_source, position_method, geom)
  VALUES ('c1000007-0000-0000-0000-00000000005a', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a', 'c1000006-0000-0000-0000-00000000005a', 1, '2026-05-12',
          'measured', 'gps', 'gnss', ST_SetSRID(ST_MakePoint(800500, 6600500), 2154));

SELECT th.expect_value('C1-S01', 'Sondage MEASURED : point Lambert-93 (EPSG:2154) avec méthode et source accepté',
  $q$WITH i AS (INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_label_as_written,
                                              observation_type, position_status, position_method, position_source, position_precision_m, geom, confidence)
     VALUES ('c1100000-0000-0000-0000-00000000005a', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a', 'c1000003-0000-0000-0000-00000000005a',
             'c1000006-0000-0000-0000-00000000005a', 'c1000007-0000-0000-0000-00000000005a', 'FIELD_OBSERVATION', 'Sondage A', 'AUGER', 'MEASURED', 'GNSS', 'récepteur TEST', 3,
             ST_SetSRID(ST_MakePoint(800510, 6600505), 2154), 'MEDIUM') RETURNING ST_SRID(geom) AS s) SELECT s::text FROM i$q$, '2154');
SELECT th.expect_error('C1-S02', 'Point en EPSG:4326 refusé (domaine Lambert-93)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, position_status, position_method, position_source, geom, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a', 'c1000003-0000-0000-0000-00000000005a',
             'c1000006-0000-0000-0000-00000000005a', 'c1000007-0000-0000-0000-00000000005a', 'FIELD_OBSERVATION', 'MEASURED', 'GNSS', 'gps', ST_SetSRID(ST_MakePoint(4.5, 46.6), 4326), 'LOW')$q$, '22023');
SELECT th.expect_error('C1-S03', 'Position UNKNOWN avec une géométrie refusée (aucune position inventée)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, geom, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a', 'c1000003-0000-0000-0000-00000000005a',
             'c1000006-0000-0000-0000-00000000005a', 'c1000007-0000-0000-0000-00000000005a', 'FIELD_OBSERVATION', ST_SetSRID(ST_MakePoint(800520, 6600510), 2154), 'LOW')$q$, '23514');
SELECT th.expect_error('C1-S04', 'Position MEASURED sans géométrie refusée',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, position_status, position_method, position_source, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a', 'c1000003-0000-0000-0000-00000000005a',
             'c1000006-0000-0000-0000-00000000005a', 'c1000007-0000-0000-0000-00000000005a', 'FIELD_OBSERVATION', 'MEASURED', 'GNSS', 'gps', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-S05', 'Position MEASURED sans méthode ni source refusée',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, position_status, geom, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a', 'c1000003-0000-0000-0000-00000000005a',
             'c1000006-0000-0000-0000-00000000005a', 'c1000007-0000-0000-0000-00000000005a', 'FIELD_OBSERVATION', 'MEASURED', ST_SetSRID(ST_MakePoint(800520, 6600510), 2154), 'LOW')$q$, '23514');
SELECT th.expect_error('C1-S06', 'Position DESCRIBED avec une géométrie refusée (jamais de coordonnées tirées d''un texte)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, position_status, position_description_as_written, geom, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a', 'c1000003-0000-0000-0000-00000000005a',
             'c1000006-0000-0000-0000-00000000005a', 'c1000007-0000-0000-0000-00000000005a', 'FIELD_OBSERVATION', 'DESCRIBED', '20 m sous la piste', ST_SetSRID(ST_MakePoint(800520, 6600510), 2154), 'LOW')$q$, '23514');
SELECT th.expect_error('C1-S07', 'Conversion des X / Y de la fiche avec un système inconnu refusée, même avec une géométrie',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, position_status, position_method, position_source,
                                     coordinate_x_as_written, coordinate_y_as_written, position_conversion_note, geom, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a', 'c1000003-0000-0000-0000-00000000005a',
             'c1000006-0000-0000-0000-00000000005a', 'c1000007-0000-0000-0000-00000000005a', 'FIELD_OBSERVATION', 'MEASURED', 'SOURCE_COORDINATES_CONVERTED', 'fiche',
             '742150', '2158300', 'supposé Lambert II étendu', ST_SetSRID(ST_MakePoint(800520, 6600510), 2154), 'LOW')$q$, '23514');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_label_as_written,
                                   observation_type, position_status, position_method, position_source, geom, confidence) VALUES
  ('c1100000-0000-0000-0000-00000000005b', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a', 'c1000003-0000-0000-0000-00000000005a',
   'c1000006-0000-0000-0000-00000000005a', 'c1000007-0000-0000-0000-00000000005a', 'FIELD_OBSERVATION', 'Sondage B', 'AUGER', 'ESTIMATED', 'ESTIMATED_ON_MAP', 'carte TEST',
   ST_SetSRID(ST_MakePoint(800530, 6600520), 2154), 'LOW');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_label_as_written,
                                   observation_type, position_status, confidence) VALUES
  ('c1100000-0000-0000-0000-00000000005c', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-00000000005a', 'c1000003-0000-0000-0000-00000000005a',
   'c1000006-0000-0000-0000-00000000005a', 'c1000007-0000-0000-0000-00000000005a', 'FIELD_OBSERVATION', 'Profil C', 'SOIL_PIT', 'SAME_AS_VISIT', 'HIGH');
SELECT th.expect_value('C1-S08', 'Positions effectives : propres distinctes pour deux sondages d''une visite ; position de visite lue sans copie pour le troisième',
  $q$SELECT string_agg(o.observation_label_as_written || ':' || p.position_origin || ':' || coalesce(ST_AsText(p.geom), 'NULL') || ':' || coalesce(ST_AsText(o.geom), 'NULL'), ',' ORDER BY o.observation_label_as_written)
     FROM core.soil_observation_position p JOIN core.soil_observation o ON o.id = p.soil_observation_id WHERE o.property_id = 'c1000000-0000-0000-0000-00000000005a'$q$,
  'Profil C:VISIT_REVISION:POINT(800500 6600500):NULL,Sondage A:OWN:POINT(800510 6600505):POINT(800510 6600505),Sondage B:OWN:POINT(800530 6600520):POINT(800530 6600520)');
SELECT th.expect_error('C1-S09', 'Application : modification de la géométrie d''un sondage refusée',
  $q$UPDATE core.soil_observation SET geom = ST_SetSRID(ST_MakePoint(800600, 6600600), 2154) WHERE id = 'c1100000-0000-0000-0000-00000000005a'$q$, '42501');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('C1-S10', 'RLS : B ne lit ni les sondages ni leurs positions effectives de A',
  $q$SELECT ((SELECT count(*) FROM core.soil_observation_position WHERE soil_observation_id::text LIKE 'c1100000-%')
          + (SELECT count(*) FROM core.soil_observation WHERE property_id = 'c1000000-0000-0000-0000-00000000005a')) || ''$q$, '0');
SELECT th.expect_error('C1-S11', 'Même organisation : B ne crée pas de sondage géolocalisé sur la propriété et la révision de visite de A (clé propriété × organisation)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, position_status, position_method, position_source, geom, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000b1', 'c1000000-0000-0000-0000-00000000005a', 'c1000003-0000-0000-0000-00000000005a',
             'c1000006-0000-0000-0000-00000000005a', 'c1000007-0000-0000-0000-00000000005a', 'FIELD_OBSERVATION', 'MEASURED', 'GNSS', 'gps', ST_SetSRID(ST_MakePoint(800520, 6600510), 2154), 'LOW')$q$, '23503');
SELECT th.expect_value('C1-S12', 'search_path = pg_catalog : la vue de position reste lisible (aucun appel PostGIS non qualifié dans les objets C1)',
  $q$SELECT count(*)::text FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
     WHERE n.nspname = 'core' AND p.proname ~ 'soil' AND p.prosrc ~* '(^|[^.[:alnum:]_])st_[a-z]' AND NOT coalesce(array_to_string(p.proconfig, ',') ~ 'search_path=', false)$q$, '0');
ROLLBACK;

SELECT th.expect_value('C1-S13', 'Index GiST sur la géométrie des observations de sol',
  $q$SELECT count(*)::text FROM pg_indexes WHERE indexname = 'soil_observation_geom_gix' AND indexdef ILIKE '%USING gist%'$q$, '1');
SELECT th.expect_value('C1-S14', 'Contrainte « aucune position sans PostGIS » retirée par 0022s ; cohérence statut ↔ géométrie présente ; vues en security_invoker',
  $q$SELECT bool_or(conname = 'soil_observation_position_needs_geometry') || '/' || bool_or(conname = 'soil_observation_position_geometry') || '/' ||
            (SELECT bool_and(coalesce(c.reloptions @> ARRAY['security_invoker=true'], false)) FROM pg_class c WHERE c.oid IN ('core.soil_observation_position'::regclass, 'core.soil_observation_current'::regclass))
       FROM pg_constraint WHERE conrelid = 'core.soil_observation'::regclass AND contype = 'c'$q$, 'false/true/true');
SELECT th.expect_value('C1-S15', 'Domaine géométrique : geo.point_l93 (EPSG:2154)',
  $q$SELECT tn.nspname || '.' || t.typname FROM pg_attribute a JOIN pg_type t ON t.oid = a.atttypid JOIN pg_namespace tn ON tn.oid = t.typnamespace
      WHERE a.attrelid = 'core.soil_observation'::regclass AND a.attname = 'geom'$q$, 'geo.point_l93');
