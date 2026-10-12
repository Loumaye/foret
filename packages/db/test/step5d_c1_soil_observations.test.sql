-- Étape 5D-C1 — observation du sol et de la station (0022). Partie NON spatiale ; la partie spatiale (0022s) est
-- testée par spatial_step5d_c1.test.sql (PostGIS uniquement).
-- Plan C1-01 à C1-38 de la demande + contrôles complémentaires (C1-00, C1-39 à C1-48) + scénario E2E de TEST.
-- Données SYNTHÉTIQUES (préfixe c1…) ; aucune donnée réelle du Domaine des Combes ; aucune donnée floristique.
-- Une seule transaction annulée (ROLLBACK) : aucune ligne laissée (C1-99).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

------------------------------------------------------------------------------
-- C1-00 — état après migration
------------------------------------------------------------------------------
SELECT th.expect_value('C1-00a', 'Migration : aucune ligne dans les six tables C1',
  $q$SELECT (SELECT count(*) FROM core.soil_observation) + (SELECT count(*) FROM core.soil_horizon) + (SELECT count(*) FROM core.soil_feature_observation)
          + (SELECT count(*) FROM core.soil_measurement) + (SELECT count(*) FROM core.site_topography_observation)
          + (SELECT count(*) FROM core.site_geomorphology_observation) || ''$q$, '0');
SELECT th.expect_value('C1-00b', 'RLS forcée, 5 politiques, audit, garde, ajout seul (SELECT, INSERT) pour foret_app sur les 6 tables',
  $q$SELECT count(*) || '/' || count(*) FILTER (WHERE c.relrowsecurity AND c.relforcerowsecurity
            AND has_table_privilege('foret_app', c.oid, 'SELECT') AND has_table_privilege('foret_app', c.oid, 'INSERT')
            AND NOT has_table_privilege('foret_app', c.oid, 'UPDATE') AND NOT has_table_privilege('foret_app', c.oid, 'DELETE')
            AND (SELECT count(*) FROM pg_policy p WHERE p.polrelid = c.oid) = 5
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_audit')
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_guard'))
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'core' AND c.relname IN ('soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement',
                                               'site_topography_observation', 'site_geomorphology_observation')$q$, '6/6');
SELECT th.expect_value('C1-00c', 'Vues C1 en security_invoker (toutes)',
  $q$SELECT (count(*) FILTER (WHERE NOT coalesce(c.reloptions @> ARRAY['security_invoker=true'], false)))::text
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'core' AND c.relkind = 'v' AND (c.relname LIKE 'soil\_%' OR c.relname LIKE 'site\_%')$q$, '0');
SELECT th.expect_value('C1-00d', 'Aucune table de photo, d''unité, de station, de diagnostic, de recommandation ou de relevé floristique créée',
  $q$SELECT count(*)::text FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname IN ('core', 'inv', 'ref') AND c.relkind = 'r'
      AND c.relname ~ '(photo|image|unit_of|station|diagnos|recommend|scenario|flor|releve|soil_type|pedolog|humus_ref|texture_ref)'$q$, '0');

-- Décomptes de référence (C1-22) : aucune version d'UG ni succession ne doit être créée par une observation.
CREATE TEMP TABLE c1_counts ON COMMIT DROP AS
  SELECT (SELECT count(*) FROM core.management_unit_version) AS mu_versions, (SELECT count(*) FROM core.management_unit_succession) AS successions,
         (SELECT count(*) FROM core.management_unit) AS mus, (SELECT count(*) FROM inv.assignment_group) AS assignments;
GRANT SELECT ON c1_counts TO foret_app;

------------------------------------------------------------------------------
-- Données de départ (synthétiques) : ORG_B (bob), puis ORG_A (alice)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('c1000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'Propriété C1-B (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('c1000001-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c1000000-0000-0000-0000-0000000000b1', 'CB-P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES ('c1000002-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c1000000-0000-0000-0000-0000000000b1', 'c1000001-0000-0000-0000-0000000000b1', 'CUB');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('c1000003-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c1000000-0000-0000-0000-0000000000b1', 'c1000002-0000-0000-0000-0000000000b1', 'c1000001-0000-0000-0000-0000000000b1', 1, 1, '2020-01-01', 'CUB', 'document');
INSERT INTO core.field_visit (id, organization_id, property_id) VALUES ('c1000006-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c1000000-0000-0000-0000-0000000000b1');
INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, observed_on)
  VALUES ('c1000007-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c1000000-0000-0000-0000-0000000000b1', 'c1000006-0000-0000-0000-0000000000b1', 1, '2026-05-12');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_type, confidence)
  VALUES ('c1100000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c1000000-0000-0000-0000-0000000000b1', 'c1000003-0000-0000-0000-0000000000b1',
          'c1000006-0000-0000-0000-0000000000b1', 'c1000007-0000-0000-0000-0000000000b1', 'FIELD_OBSERVATION', 'AUGER', 'MEDIUM');

SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('c1000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété C1-A (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('c1000001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'CA-P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('c1000002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000001-0000-0000-0000-0000000000a1', 'CU1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('c1000003-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000002-0000-0000-0000-000000000001', 'c1000001-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'CU1', 'document');
INSERT INTO core.field_visit (id, organization_id, property_id) VALUES
  ('c1000006-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1'),
  ('c1000006-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1');
INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, observed_on, observer_as_written) VALUES
  ('c1000007-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000006-0000-0000-0000-000000000001', 1, '2026-05-12', 'Observateur (test)'),
  ('c1000007-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000006-0000-0000-0000-000000000002', 1, '2026-09-20', 'Observateur (test)');

------------------------------------------------------------------------------
-- C1-01 à C1-05 — observation, version d'UG, révision de visite, même organisation, plusieurs sondages
------------------------------------------------------------------------------
SELECT th.expect_value('C1-01', 'Observation de terrain valide (tarière) : auteur posé par la base, lignée = identifiant',
  $q$WITH i AS (INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id,
                                              source_kind, observation_label_as_written, observation_type, observation_type_as_written, position_status,
                                              observed_depth_status, observed_depth_value, observed_depth_unit, stopping_reason, stopping_reason_as_written,
                                              humus_as_written, remarks_raw, confidence)
     VALUES ('c1100000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'Sondage A', 'AUGER', 'tarière (tel qu''écrit)', 'SAME_AS_VISIT',
             'VALUE', 60, 'cm', 'TOOL_LIMIT', 'refus de tarière à 60 cm (cause non identifiée)',
             'OL discontinu, OF mince (tel qu''écrit)', 'Note 1' || chr(10) || '« sol frais » ; 3 % ?', 'MEDIUM')
     RETURNING recorded_by::text || '|' || (lineage_id = id)::text) SELECT * FROM i$q$, '00000000-0000-0000-0000-0000000000a2|true');
SELECT th.expect_error('C1-02', 'Version d''UG obligatoire (NULL refusé)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', NULL, 'OTHER', 'x', '2026-01-01', 'LOW')$q$, '23502');
SELECT th.expect_error('C1-02b', 'Une UG (identité) n''est pas acceptée comme version',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000002-0000-0000-0000-000000000001', 'OTHER', 'x', '2026-01-01', 'LOW')$q$, '23503');
SELECT th.expect_value('C1-02c', 'Aucune colonne management_unit_id dans les tables C1 (rattachement à la version seule)',
  $q$SELECT count(*)::text FROM information_schema.columns WHERE table_schema = 'core' AND table_name IN ('soil_observation', 'site_topography_observation') AND column_name = 'management_unit_id'$q$, '0');
SELECT th.expect_error('C1-03', 'FIELD_OBSERVATION sans révision de visite refusé',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', '2026-05-12', 'MEDIUM')$q$, '23514');
SELECT th.expect_error('C1-03b', 'FIELD_MEASUREMENT sans révision de visite refusé',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001', 'FIELD_MEASUREMENT', '2026-05-12', 'MEDIUM')$q$, '23514');
SELECT th.expect_error('C1-03c', 'Transcription documentaire rattachée à une visite refusée (un ancien PSG n''est pas un sondage terrain)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, source_locator, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'DOCUMENT_TRANSCRIPTION', 'PSG p. 4', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-03d', 'Transcription documentaire sans pièce ni localisation refusée',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, date_as_written, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001', 'DOCUMENT_TRANSCRIPTION', '1998', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-03e', 'Révision de visite sans visite refusée',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_revision_id, source_kind, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-04', 'Même organisation : révision de visite d''une autre organisation refusée',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-0000000000b1', 'c1000007-0000-0000-0000-0000000000b1', 'FIELD_OBSERVATION', 'LOW')$q$, '23503');
SELECT th.expect_error('C1-04b', 'Même organisation : version d''UG d''une autre organisation refusée',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-0000000000b1', 'OTHER', 'x', '2026-01-01', 'LOW')$q$, '23503');
SELECT th.expect_error('C1-04c', 'Même organisation : pièce source d''une autre organisation refusée',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, source_attachment_id, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001', 'LAB_RESULT', '10000000-0000-0000-0000-0000000000b1', '2026-01-01', 'LOW')$q$, '42501');
SELECT th.expect_error('C1-04d', 'Même organisation : opérateur d''une autre organisation refusé',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, operator_user_id, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', '00000000-0000-0000-0000-0000000000b2', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-04e', 'Même organisation : écriture dans la propriété de B refusée (RLS)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000b1', 'c1000000-0000-0000-0000-0000000000b1', 'c1000003-0000-0000-0000-0000000000b1', 'OTHER', 'x', '2026-01-01', 'LOW')$q$, '42501');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind,
                                   observation_label_as_written, observation_type, position_status, position_description_as_written, operator_user_id, confidence) VALUES
  ('c1100000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
   'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'Sondage B', 'AUGER', 'DESCRIBED', '20 m sous la piste', '00000000-0000-0000-0000-0000000000a3', 'MEDIUM'),
  ('c1100000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
   'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'Profil C', 'SOIL_PIT', 'UNKNOWN', NULL, NULL, 'HIGH');
SELECT th.expect_value('C1-05', 'Plusieurs observations de sol pour une même révision de visite (sondage A, sondage B, profil C)',
  $q$SELECT string_agg(observation_label_as_written || ':' || observation_type || ':' || position_status, ',' ORDER BY observation_label_as_written)
     FROM core.soil_observation WHERE field_visit_revision_id = 'c1000007-0000-0000-0000-000000000001'$q$,
  'Profil C:SOIL_PIT:UNKNOWN,Sondage A:AUGER:SAME_AS_VISIT,Sondage B:AUGER:DESCRIBED');
SELECT th.expect_error('C1-05b', 'Position décrite sans description refusée',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, position_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'DESCRIBED', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-05c', 'Position « comme la visite » sans révision de visite refusée',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, position_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001', 'OTHER', 'x', '2026-01-01', 'SAME_AS_VISIT', 'LOW')$q$, '23514');

------------------------------------------------------------------------------
-- C1-06 à C1-11 — horizons, profondeurs, texture
------------------------------------------------------------------------------
SELECT th.expect_value('C1-06', 'Horizon valide : rattaché à la lignée de l''observation',
  $q$WITH i AS (INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, lower_depth_value, depth_unit, lower_boundary_status,
                                          horizon_code_as_written, color_as_written, munsell_code, texture_as_written, texture_method, structure_as_written,
                                          rooting_as_written, root_presence, compaction_as_written, moisture_as_written, carbonate_status, confidence)
     VALUES ('c1200000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 1,
             0, 12, 'cm', 'OBSERVED', 'A1 (tel qu''écrit)', 'brun foncé', '10YR 3/2', 'LmS ? (tel qu''écrit)', 'FIELD_TACTILE', 'grumeleuse',
             'nombreuses racines fines', 'PRESENT', 'meuble', 'frais', 'NOT_TESTED', 'MEDIUM')
     RETURNING (parent_lineage_id = 'c1100000-0000-0000-0000-000000000001')::text || '|' || (lineage_id = id)::text) SELECT * FROM i$q$, 'true|true');
SELECT th.expect_error('C1-07', 'Ordre d''horizon unique pour une observation',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, texture_as_written, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 1, 'x', 'LOW')$q$, '23505');
SELECT th.expect_error('C1-08', 'Profondeur basse ≤ profondeur haute refusée',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, lower_depth_value, depth_unit, lower_boundary_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 2, 30, 30, 'cm', 'OBSERVED', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-08b', 'Profondeur haute négative refusée',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, depth_unit, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 2, -5, 'cm', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-08c', 'Profondeur sans unité refusée',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 2, 12, 'LOW')$q$, '23514');
INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, depth_unit, lower_boundary_status,
                               horizon_code_as_written, texture_as_written, texture_method, carbonate_status, confidence) VALUES
  ('c1200000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 2,
   12, 'cm', 'NOT_REACHED', 'S (tel qu''écrit)', 'LA', 'FIELD_TACTILE', 'UNKNOWN', 'LOW');
INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, texture_as_written, confidence) VALUES
  ('c1200000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000002', 1, 'sableux', 'LOW');
SELECT th.expect_value('C1-09', 'Observations partielles acceptées (bas non atteint ; horizon sans profondeur)',
  $q$SELECT string_agg(horizon_order || ':' || coalesce(upper_depth_value::text, 'NULL') || '-' || coalesce(lower_depth_value::text, 'NULL') || ':' || lower_boundary_status, ',' ORDER BY id)
     FROM core.soil_horizon WHERE id IN ('c1200000-0000-0000-0000-000000000002', 'c1200000-0000-0000-0000-000000000003')$q$, '2:12.00-NULL:NOT_REACHED,1:NULL-NULL:UNKNOWN');
SELECT th.expect_error('C1-09b', 'Limite basse « observée » sans profondeur refusée',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, lower_boundary_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000002', 2, 'OBSERVED', 'LOW')$q$, '23514');
SELECT th.expect_value('C1-10', 'Texture telle qu''écrite conservée à l''identique ; aucune normalisation imposée',
  $q$SELECT texture_as_written || '|' || texture_method || '|' || coalesce(texture_normalized_code, 'NULL') FROM core.soil_horizon WHERE id = 'c1200000-0000-0000-0000-000000000001'$q$,
  'LmS ? (tel qu''écrit)|FIELD_TACTILE|NULL');
SELECT th.expect_error('C1-11', 'Texture normalisée sans vocabulaire versionné refusée',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, texture_as_written, texture_normalized_code, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000002', 3, 'limon', 'Lm', 'LOW')$q$, '23514');
SELECT th.expect_value('C1-11b', 'Texture normalisée avec vocabulaire versionné acceptée (facultative) ; la valeur écrite reste',
  $q$WITH i AS (INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, texture_as_written, texture_normalized_code, texture_vocabulary, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000002', 3, 'limon', 'Lm', 'test_texture@1', 'LOW')
     RETURNING texture_as_written || '|' || texture_normalized_code) SELECT * FROM i$q$, 'limon|Lm');

------------------------------------------------------------------------------
-- C1-12 à C1-18 — mesures, pH, carbonates, nappe, zéro et inconnu
------------------------------------------------------------------------------
SELECT th.expect_error('C1-12', 'pH numérique sans méthode refusé (méthode vide)',
  $q$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, method_kind, method_as_written, medium, measured_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 'FIELD_MEASUREMENT', 'PH', 4.6, 'FIELD_METER', ' ', 'WATER', '2026-05-12', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-12b', 'pH numérique sans nature de méthode refusé',
  $q$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, method_as_written, medium, measured_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 'FIELD_MEASUREMENT', 'PH', 4.6, 'pH-mètre', 'WATER', '2026-05-12', 'LOW')$q$, '23502');
SELECT th.expect_value('C1-13', 'pH réellement mesuré accepté (méthode, milieu, appareil, date, précision, confiance) — nature MEASURED',
  $q$WITH i AS (INSERT INTO core.soil_measurement (id, organization_id, property_id, soil_observation_id, soil_horizon_id, measurement_source_kind, measurement_type, value,
                                              method_kind, method_as_written, medium, device_or_lab, precision_as_written, measured_on, confidence)
     VALUES ('c1300000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001',
             'c1200000-0000-0000-0000-000000000001', 'FIELD_MEASUREMENT', 'PH', 4.6, 'FIELD_METER', 'pH-mètre de terrain, suspension 1:2,5 (test)', 'WATER', 'appareil TEST', '± 0,1', '2026-05-12', 'MEDIUM')
     RETURNING data_nature || '|' || value::text || '|' || coalesce(unit_code, 'sans unité')) SELECT * FROM i$q$, 'MEASURED|4.6000|sans unité');
SELECT th.expect_error('C1-13b', 'pH avec une unité refusé (échelle pH, sans unité)',
  $q$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, unit_code, method_kind, method_as_written, medium, measured_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 'FIELD_MEASUREMENT', 'PH', 4.6, 'pct', 'FIELD_METER', 'x', 'WATER', '2026-05-12', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-13c', 'pH hors échelle (15) refusé',
  $q$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, method_kind, method_as_written, medium, measured_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 'FIELD_MEASUREMENT', 'PH', 15, 'FIELD_METER', 'x', 'WATER', '2026-05-12', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-13d', 'pH sans milieu (même UNKNOWN) refusé',
  $q$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, method_kind, method_as_written, measured_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 'FIELD_MEASUREMENT', 'PH', 4.6, 'FIELD_METER', 'x', '2026-05-12', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-13e', 'pH « déduit de la flore » impossible : aucune nature de méthode d''inférence',
  $q$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, method_kind, method_as_written, medium, measured_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 'FIELD_MEASUREMENT', 'PH', 4.5, 'INFERRED_FROM_FLORA', 'plantes acidiphiles', 'UNKNOWN', '2026-05-12', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-13f', 'Mesure sans date refusée',
  $q$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, method_kind, method_as_written, medium, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 'FIELD_MEASUREMENT', 'PH', 4.6, 'FIELD_METER', 'x', 'WATER', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-14', 'Carbonates positifs sans preuve refusés',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, carbonate_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000003', 1, 'POSITIVE', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-14b', 'Test acide sans réaction ni méthode écrite refusé',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, carbonate_status, carbonate_evidence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000003', 1, 'POSITIVE', 'ACID_TEST', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-14c', 'Source documentée sans référence refusée',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, carbonate_status, carbonate_evidence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000003', 1, 'POSITIVE', 'DOCUMENTED_SOURCE', 'LOW')$q$, '23514');
INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, horizon_code_as_written, carbonate_status, carbonate_evidence,
                               carbonate_reaction_as_written, carbonate_method_as_written, confidence) VALUES
  ('c1200000-0000-0000-0000-000000000031', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000003', 1, 'A',
   'NEGATIVE', 'ACID_TEST', 'aucune effervescence', 'HCl dilué (test)', 'MEDIUM'),
  ('c1200000-0000-0000-0000-000000000032', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000003', 2, 'C',
   'POSITIVE', 'ACID_TEST', 'effervescence vive', 'HCl dilué (test)', 'MEDIUM');
INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, horizon_code_as_written, carbonate_status, confidence) VALUES
  ('c1200000-0000-0000-0000-000000000033', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000003', 3, 'R ?', 'NOT_TESTED', 'LOW');
SELECT th.expect_value('C1-14d', 'Test acide avec réaction écrite accepté (positif et négatif)',
  $q$SELECT string_agg(horizon_order || ':' || carbonate_status || ':' || coalesce(carbonate_evidence, '-'), ',' ORDER BY horizon_order) FROM core.soil_horizon WHERE soil_observation_id = 'c1100000-0000-0000-0000-000000000003'$q$,
  '1:NEGATIVE:ACID_TEST,2:POSITIVE:ACID_TEST,3:NOT_TESTED:-');
SELECT th.expect_error('C1-15', 'NOT_TESTED avec une preuve refusé (NOT_TESTED ≠ NEGATIVE)',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, carbonate_status, carbonate_evidence, carbonate_reaction_as_written, carbonate_method_as_written, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000003', 4, 'NOT_TESTED', 'ACID_TEST', 'aucune', 'HCl', 'LOW')$q$, '23514');
SELECT th.expect_value('C1-15b', 'NOT_TESTED, NEGATIVE et UNKNOWN restent trois valeurs distinctes',
  $q$SELECT string_agg(DISTINCT carbonate_status, ',' ORDER BY carbonate_status) FROM core.soil_horizon WHERE property_id = 'c1000000-0000-0000-0000-0000000000a1'$q$,
  'NEGATIVE,NOT_TESTED,POSITIVE,UNKNOWN');
SELECT th.expect_error('C1-16', 'Nappe UNKNOWN avec une profondeur refusée (inconnu ≠ observé)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, water_table_status, water_table_depth_value, water_table_depth_unit, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'UNKNOWN', 40, 'cm', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-16b', 'Nappe ABSENT sans méthode refusée (absence observée ≠ non observée)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, water_table_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'ABSENT', 'LOW')$q$, '23514');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_label_as_written,
                                   water_table_status, water_table_depth_value, water_table_depth_unit, water_table_method, confidence) VALUES
  ('c1100000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
   'c1000006-0000-0000-0000-000000000002', 'c1000007-0000-0000-0000-000000000002', 'FIELD_OBSERVATION', 'Fosse D', 'PRESENT', 0, 'cm', 'eau libre au fond de fosse (test)', 'MEDIUM');
SELECT th.expect_value('C1-16c', 'UNKNOWN (par défaut) ≠ ABSENT ; nappe affleurante (0 cm) PRESENT conservée',
  $q$SELECT string_agg(observation_label_as_written || ':' || water_table_status || ':' || coalesce(water_table_depth_value::text, 'NULL'), ',' ORDER BY observation_label_as_written)
     FROM core.soil_observation WHERE id IN ('c1100000-0000-0000-0000-000000000001', 'c1100000-0000-0000-0000-000000000004')$q$, 'Fosse D:PRESENT:0.00,Sondage A:UNKNOWN:NULL');
INSERT INTO core.soil_measurement (id, organization_id, property_id, soil_observation_id, soil_horizon_id, measurement_source_kind, measurement_type, value, unit_code,
                                   method_kind, method_as_written, device_or_lab, measured_on, confidence) VALUES
  ('c1300000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000003',
   'c1200000-0000-0000-0000-000000000031', 'LAB_RESULT', 'CARBONATE_CONTENT', 0, 'pct', 'LABORATORY', 'calcimètre (test)', 'laboratoire TEST', '2026-06-01', 'HIGH');
INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, lower_depth_value, depth_unit, lower_boundary_status,
                               coarse_fragments_as_written, coarse_fragments_value, coarse_fragments_unit, coarse_fragments_basis, coarse_fragments_nature, coarse_fragments_method,
                               coarse_fragments_reference, coarse_fragments_reference_page, coarse_fragments_confidence, confidence) VALUES
  ('c1200000-0000-0000-0000-000000000041', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000004', 1,
   0, 20, 'cm', 'OBSERVED', 'pas de cailloux', 0, 'pct', 'VISUAL_AREA', 'ESTIMATED', 'VISUAL_PROPORTION_CHART',
   'USER_SUPPLIED_REFERENCE : CHARTS FOR ESTIMATING PROPORTIONS.pdf', 'p. 1', 'MEDIUM', 'MEDIUM');
SELECT th.expect_value('C1-17', 'Zéro conservé comme vraie valeur (carbonates 0 %, profondeur haute 0, éléments grossiers 0 %, nappe 0 cm)',
  $q$SELECT (SELECT value::text FROM core.soil_measurement WHERE id = 'c1300000-0000-0000-0000-000000000002') || '|' ||
            (SELECT upper_depth_value || '/' || coarse_fragments_value FROM core.soil_horizon WHERE id = 'c1200000-0000-0000-0000-000000000041') || '|' ||
            (SELECT water_table_depth_value::text FROM core.soil_observation WHERE id = 'c1100000-0000-0000-0000-000000000004')$q$, '0.0000|0.00/0.00|0.00');
SELECT th.expect_error('C1-18', 'Profondeur observée UNKNOWN avec 0 refusée (inconnu ≠ 0)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observed_depth_status, observed_depth_value, observed_depth_unit, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'UNKNOWN', 0, 'cm', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-18b', 'Trait de présence UNKNOWN avec une proportion de 0 refusé',
  $q$INSERT INTO core.soil_feature_observation (organization_id, property_id, soil_observation_id, feature_type, feature_as_written, presence, proportion_value, proportion_unit, proportion_nature, proportion_method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 'MOTTLES', 'taches ?', 'UNKNOWN', 0, 'pct', 'ESTIMATED', 'VISUAL_FREE', 'LOW')$q$, '23514');
SELECT th.expect_value('C1-18c', 'Valeurs absentes conservées NULL (pas de 0 substitué)',
  $q$SELECT coalesce(coarse_fragments_value::text, 'NULL') || '|' || coalesce(upper_depth_value::text, 'NULL') FROM core.soil_horizon WHERE id = 'c1200000-0000-0000-0000-000000000003'$q$, 'NULL|NULL');

------------------------------------------------------------------------------
-- C1-19 à C1-22 — humus, aucune inférence flore → sol, représentativité, aucune subdivision
------------------------------------------------------------------------------
SELECT th.expect_value('C1-19', 'Humus tel qu''écrit conservé ; aucune normalisation imposée',
  $q$SELECT humus_as_written || '|' || coalesce(humus_normalized_code, 'NULL') FROM core.soil_observation WHERE id = 'c1100000-0000-0000-0000-000000000001'$q$,
  'OL discontinu, OF mince (tel qu''écrit)|NULL');
SELECT th.expect_value('C1-19c', 'Litière et activité biologique conservées telles qu''écrites (rubriques de l''aide au relevé pédologique), sans interprétation',
  $q$WITH i AS (INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, litter_as_written, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000002', 'c1000007-0000-0000-0000-000000000002', 'FIELD_OBSERVATION', 'feuilles de chêne peu décomposées (test)', 'LOW') RETURNING id),
          h AS (INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, biological_activity_as_written, confidence)
     SELECT '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000004', 5, 'turricules de vers de terre (test)', 'LOW' RETURNING biological_activity_as_written)
     SELECT (SELECT count(*) FROM i) || '|' || (SELECT * FROM h)$q$, '1|turricules de vers de terre (test)');
SELECT th.expect_error('C1-19b', 'Humus normalisé sans référentiel ni version refusé (référentiel humus ouvert)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, humus_as_written, humus_normalized_code, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'moder', 'MODER', 'LOW')$q$, '23514');
SELECT th.expect_value('C1-20', 'Aucune inférence flore → sol : aucune colonne ni clé vers un taxon, une essence ou la flore dans les tables C1',
  $q$SELECT (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'core'
             AND table_name IN ('soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement', 'site_topography_observation', 'site_geomorphology_observation')
             AND column_name ~ '(taxon|species|flora|flore|plant|indicat|ecolog)') || '|' ||
            (SELECT count(*) FROM pg_constraint c JOIN pg_class t ON t.oid = c.conrelid JOIN pg_namespace n ON n.oid = t.relnamespace
              WHERE n.nspname = 'core' AND c.contype = 'f' AND t.relname IN ('soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement',
                                                                          'site_topography_observation', 'site_geomorphology_observation')
                AND c.confrelid::regclass::text !~ '^(core\.|ref\.unit$)')$q$, '0|0');
SELECT th.expect_error('C1-21', 'Représentativité au-delà du point sans motif refusée',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, representativeness_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'REPRESENTATIVE_OF_MU', 'LOW')$q$, '23514');
SELECT th.expect_value('C1-21b', 'Représentativité déclarée avec motif : auteur et date posés par la base (pas le déclarant fourni)',
  $q$WITH i AS (INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_label_as_written,
                                              representativeness_status, representativeness_reason, representativeness_declared_by, representativeness_declared_at, confidence)
     VALUES ('c1100000-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000002', 'c1000007-0000-0000-0000-000000000002', 'FIELD_OBSERVATION', 'Fosse E',
             'REPRESENTATIVE_OF_SUBUNIT', 'même replat sur 1 ha environ (test)', '00000000-0000-0000-0000-0000000000a3', '2001-01-01', 'MEDIUM')
     RETURNING representativeness_declared_by::text || '|' || (representativeness_declared_at > '2001-01-02')::text) SELECT * FROM i$q$, '00000000-0000-0000-0000-0000000000a2|true');
SELECT th.expect_error('C1-21c', 'POINT_ONLY avec un déclarant refusé (aucune déclaration fictive)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, representativeness_status, representativeness_declared_by, representativeness_declared_at, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'POINT_ONLY', '00000000-0000-0000-0000-0000000000a2', now(), 'LOW')$q$, '23514');

------------------------------------------------------------------------------
-- C1-26 — corrections et historique (avant les contrôles RLS, dans le contexte d'alice)
------------------------------------------------------------------------------
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_label_as_written,
                                   observation_type, observation_type_as_written, position_status, observed_depth_status, observed_depth_value, observed_depth_unit, stopping_reason,
                                   stopping_reason_as_written, humus_as_written, remarks_raw, confidence, supersedes_id, supersede_reason)
  SELECT 'c1100000-0000-0000-0000-000000000011', organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_label_as_written,
         observation_type, observation_type_as_written, position_status, observed_depth_status, 65, observed_depth_unit, stopping_reason,
         stopping_reason_as_written, humus_as_written, remarks_raw, confidence, id, 'faute de saisie : 65 cm et non 60 cm'
    FROM core.soil_observation WHERE id = 'c1100000-0000-0000-0000-000000000001';
SELECT th.expect_value('C1-26', 'Correction de saisie : nouvel enregistrement, ancien clos et conservé, même lignée ; les horizons restent rattachés',
  $q$SELECT (SELECT (superseded_at IS NOT NULL)::text || '/' || observed_depth_value FROM core.soil_observation WHERE id = 'c1100000-0000-0000-0000-000000000001') || '|' ||
            (SELECT (lineage_id = 'c1100000-0000-0000-0000-000000000001')::text || '/' || observed_depth_value FROM core.soil_observation WHERE id = 'c1100000-0000-0000-0000-000000000011') || '|' ||
            (SELECT count(*) || '/' || min(current_soil_observation_id::text) FROM core.soil_horizon_current WHERE parent_lineage_id = 'c1100000-0000-0000-0000-000000000001')$q$,
  'true/60.00|true/65.00|2/c1100000-0000-0000-0000-000000000011');
SELECT th.expect_error('C1-26b', 'Seconde correction du même enregistrement refusée (chaîne linéaire)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, confidence, supersedes_id, supersede_reason)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'LOW', 'c1100000-0000-0000-0000-000000000001', 'autre')$q$, '23514');
SELECT th.expect_error('C1-26c', 'Correction sans motif refusée',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, confidence, supersedes_id)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'LOW', 'c1100000-0000-0000-0000-000000000011')$q$, '23514');
SELECT th.expect_error('C1-26d', 'superseded_at fourni par le client refusé',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, superseded_at)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001', 'OTHER', 'x', '2026-01-01', 'LOW', now())$q$, '42501');
SELECT th.expect_error('C1-26e', 'Horizon rattaché à une observation remplacée refusé (rattacher à l''enregistrement actif)',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, texture_as_written, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000001', 9, 'x', 'LOW')$q$, '23514');
INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, lower_depth_value, depth_unit, lower_boundary_status,
                               horizon_code_as_written, color_as_written, munsell_code, texture_as_written, texture_method, structure_as_written, rooting_as_written, root_presence,
                               compaction_as_written, moisture_as_written, carbonate_status, confidence, supersedes_id, supersede_reason)
  SELECT 'c1200000-0000-0000-0000-000000000011', organization_id, property_id, 'c1100000-0000-0000-0000-000000000011', horizon_order, upper_depth_value, 15, depth_unit, lower_boundary_status,
         horizon_code_as_written, color_as_written, munsell_code, texture_as_written, texture_method, structure_as_written, rooting_as_written, root_presence,
         compaction_as_written, moisture_as_written, carbonate_status, confidence, id, 'limite basse relue : 15 cm'
    FROM core.soil_horizon WHERE id = 'c1200000-0000-0000-0000-000000000001';
SELECT th.expect_value('C1-26f', 'Correction d''un horizon (même ordre) acceptée ; l''ancien reste consultable, clos',
  $q$SELECT count(*) || '|' || count(*) FILTER (WHERE superseded_at IS NOT NULL) || '|' || string_agg(lower_depth_value::text, ',' ORDER BY recorded_at, id)
     FROM core.soil_horizon WHERE parent_lineage_id = 'c1100000-0000-0000-0000-000000000001' AND horizon_order = 1$q$, '2|1|12.00,15.00');
SELECT th.expect_error('C1-26g', 'Mesure citant un horizon d''une autre observation refusée',
  $q$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, soil_horizon_id, measurement_source_kind, measurement_type, value, method_kind, method_as_written, medium, measured_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000002', 'c1200000-0000-0000-0000-000000000011',
             'FIELD_MEASUREMENT', 'PH', 5, 'FIELD_METER', 'x', 'WATER', '2026-05-12', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-26h', 'Application : modification directe d''une observation refusée',
  $q$UPDATE core.soil_observation SET remarks_raw = 'réécrit' WHERE id = 'c1100000-0000-0000-0000-000000000011'$q$, '42501');
SELECT th.expect_value('C1-26i', 'Note brute conservée à l''identique après correction (retours à la ligne, guillemets, symboles)',
  $q$SELECT (remarks_raw = 'Note 1' || chr(10) || '« sol frais » ; 3 % ?')::text FROM core.soil_observation WHERE id = 'c1100000-0000-0000-0000-000000000011'$q$, 'true');

------------------------------------------------------------------------------
-- C1-27 à C1-38 — validation humaine, station, diagnostic, valeurs écrites, coordonnées, topographie, planche, RU, flore, triangle
------------------------------------------------------------------------------
SELECT th.expect_value('C1-27', 'Aucune colonne de validation ou de relecture humaine ; seul le déclarant de représentativité existe, posé par la base',
  $q$SELECT count(*)::text FROM information_schema.columns WHERE table_schema = 'core'
      AND table_name IN ('soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement', 'site_topography_observation', 'site_geomorphology_observation')
      AND column_name ~ '(validat|review|approv|verified)'$q$, '0');
SELECT th.expect_value('C1-28', 'Aucun station_id, station_candidate ou station_diagnosis (colonnes et tables)',
  $q$SELECT (SELECT count(*) FROM information_schema.columns WHERE table_schema IN ('core', 'inv', 'ref') AND column_name ~ 'station') || '|' ||
            (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname IN ('core', 'inv', 'ref') AND c.relname ~ 'station')$q$, '0|0');
SELECT th.expect_error('C1-29', 'Type de sol écrit sans source citée refusé (aucun diagnostic système)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, classification_as_written, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'BRUNISOL', 'LOW')$q$, '23514');
SELECT th.expect_value('C1-29b', 'Aucun diagnostic pédologique produit : classification vide sur toutes les observations ; aucune colonne de type de sol calculé',
  $q$SELECT (SELECT count(*) FROM core.soil_observation WHERE classification_as_written IS NOT NULL) || '|' ||
            (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'core' AND table_name LIKE 'soil\_%'
               AND column_name ~ '(soil_type|reference_group|diagnos|interpret|drainage|fertil|hydromorphy_class|intensity)')$q$, '0|0');
INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, soil_observation_id, source_kind,
       record_number_as_written, location_as_written, map_as_written, author_as_written, coordinate_x_as_written, coordinate_y_as_written,
       altitude_value, altitude_unit, altitude_method, altitude_source_as_written, slope_value, slope_unit, slope_method,
       aspect_as_written, slope_position_as_written, topographic_position_as_written, longitudinal_profile_as_written, contour_position_as_written,
       confinement_as_written, lateral_flow_as_written, light_at_ground_class_as_written, light_at_ground_method,
       geology_as_written, geology_source_kind, geology_confidence, remarks_raw, confidence)
VALUES ('c1400000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
        'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'c1100000-0000-0000-0000-000000000011', 'FIELD_OBSERVATION',
        'R-07 (test)', 'Forêt TEST, parcelle 3', 'carte TEST', 'TEST', '742 150', '2 158 300',
        412, 'm', 'MAP', 'courbes de niveau de la carte TEST', 18, 'slope_pct', 'CLINOMETER',
        'SE', '1/3 inf.', 'bas de versant (tel qu''écrit)', 'légt conv.', 'rentrant',
        'confiné ?', '+', '20 à 80 %', 'estimation visuelle (test)',
        'arène granitique (vue dans la fosse)', 'FIELD_OBSERVATION', 'LOW', 'croquis au dos de la fiche', 'MEDIUM');
SELECT th.expect_value('C1-30', 'Valeurs telles qu''écrites conservées à l''identique (fiche stationnelle)',
  $q$SELECT concat_ws('|', record_number_as_written, slope_position_as_written, topographic_position_as_written, longitudinal_profile_as_written, contour_position_as_written,
                     confinement_as_written, lateral_flow_as_written, light_at_ground_class_as_written, aspect_as_written)
     FROM core.site_topography_observation WHERE id = 'c1400000-0000-0000-0000-000000000001'$q$,
  'R-07 (test)|1/3 inf.|bas de versant (tel qu''écrit)|légt conv.|rentrant|confiné ?|+|20 à 80 %|SE');
SELECT th.expect_value('C1-31', 'X / Y de la fiche conservés tels qu''écrits, système de coordonnées UNKNOWN, aucun EPSG ni conversion',
  $q$SELECT coordinate_x_as_written || ';' || coordinate_y_as_written || '|' || coordinate_crs_status || '|' || coalesce(coordinate_crs_epsg::text, 'NULL')
     FROM core.site_topography_observation WHERE id = 'c1400000-0000-0000-0000-000000000001'$q$, '742 150;2 158 300|UNKNOWN|NULL');
SELECT th.expect_error('C1-31b', 'Système de coordonnées inconnu mais EPSG fourni refusé (CRS inventé)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, coordinate_x_as_written, coordinate_y_as_written, coordinate_crs_epsg, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', '742150', '2158300', 2154, 'LOW')$q$, '23514');
SELECT th.expect_error('C1-31c', 'Système « établi » sans preuve refusé',
  $q$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, coordinate_crs_status, coordinate_crs_epsg, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'ESTABLISHED', 27572, 'LOW')$q$, '23514');
SELECT th.expect_error('C1-31d', 'Position « convertie depuis les coordonnées de la fiche » avec un système inconnu refusée',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, position_status, position_method, position_source,
                                     coordinate_x_as_written, coordinate_y_as_written, position_conversion_note, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'MEASURED', 'SOURCE_COORDINATES_CONVERTED', 'fiche',
             '742150', '2158300', 'supposé Lambert II', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-31f', 'Position MEASURED sans géométrie refusée (sans PostGIS : aucune position propre ; avec PostGIS : géométrie exigée)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, position_status, position_method, position_source, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'MEASURED', 'GNSS', 'récepteur', 'LOW')$q$, '23514');
SELECT th.expect_value('C1-31e', 'Aucune géométrie ni coordonnée générée depuis le texte : position UNKNOWN / DESCRIBED sans coordonnées',
  $q$SELECT count(*) FILTER (WHERE position_status IN ('MEASURED', 'ESTIMATED'))::text FROM core.soil_observation WHERE property_id = 'c1000000-0000-0000-0000-0000000000a1'$q$, '0');
INSERT INTO core.site_geomorphology_observation (organization_id, property_id, site_topography_observation_id, form_as_written, observation_scale_as_written, confidence) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1400000-0000-0000-0000-000000000001', 'Collines', 'km', 'MEDIUM'),
  ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1400000-0000-0000-0000-000000000001', 'Versant', 'hm', 'MEDIUM'),
  ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1400000-0000-0000-0000-000000000001', 'Replat sur versant', 'dam', 'MEDIUM');
SELECT th.expect_value('C1-32', 'Géomorphologie multi-échelle conservée (trois formes, trois échelles, telles qu''écrites)',
  $q$SELECT string_agg(form_as_written || '@' || observation_scale_as_written, ',' ORDER BY observation_scale_as_written)
     FROM core.site_geomorphology_observation WHERE site_topography_observation_id = 'c1400000-0000-0000-0000-000000000001'$q$, 'Replat sur versant@dam,Versant@hm,Collines@km');
SELECT th.expect_error('C1-32b', 'Forme normalisée sans vocabulaire versionné refusée (référentiel géomorphologique non figé)',
  $q$INSERT INTO core.site_geomorphology_observation (organization_id, property_id, site_topography_observation_id, form_as_written, form_normalized_code, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1400000-0000-0000-0000-000000000001', 'Vallée', 'VALLEY', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-33', 'Circulation latérale normalisée sans vocabulaire refusée (légende non établie)',
  $q$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, lateral_flow_as_written, lateral_flow_normalized, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', '+', 'INFLOW_DOMINANT', 'LOW')$q$, '23514');
SELECT th.expect_value('C1-33b', 'Circulation latérale conservée telle qu''écrite, sans interprétation (aucune valeur normalisée)',
  $q$SELECT lateral_flow_as_written || '|' || coalesce(lateral_flow_normalized, 'NULL') FROM core.site_topography_observation WHERE id = 'c1400000-0000-0000-0000-000000000001'$q$, '+|NULL');
SELECT th.expect_value('C1-34', 'Éclairement au sol = observation du site ; aucune colonne d''affinité / préférence lumineuse ni lien flore',
  $q$SELECT (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'core' AND table_name = 'site_topography_observation' AND column_name LIKE 'light_at_ground%') || '|' ||
            (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'core'
               AND table_name IN ('soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement', 'site_topography_observation', 'site_geomorphology_observation')
               AND column_name ~ '(affinity|preference)')$q$, '4|0');
SELECT th.expect_error('C1-34b', 'Classe d''éclairement normalisée sans vocabulaire refusée',
  $q$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, light_at_ground_class_as_written, light_at_ground_normalized_class, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', '> 80 %', 'GT_80', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-35', 'Éléments grossiers par planche visuelle déclarés MEASURED refusés',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, coarse_fragments_value, coarse_fragments_unit, coarse_fragments_basis, coarse_fragments_nature,
                                 coarse_fragments_method, coarse_fragments_reference, coarse_fragments_reference_page, coarse_fragments_confidence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000004', 2, 15, 'pct', 'VISUAL_AREA', 'MEASURED',
             'VISUAL_PROPORTION_CHART', 'CHARTS FOR ESTIMATING PROPORTIONS', 'p. 1', 'LOW', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-35b', 'Planche visuelle sans source ni page refusée',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, coarse_fragments_value, coarse_fragments_unit, coarse_fragments_basis, coarse_fragments_nature,
                                 coarse_fragments_method, coarse_fragments_confidence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000004', 2, 15, 'pct', 'VISUAL_AREA', 'ESTIMATED',
             'VISUAL_PROPORTION_CHART', 'LOW', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-35c', 'Taches estimées par planche déclarées MEASURED refusées',
  $q$INSERT INTO core.soil_feature_observation (organization_id, property_id, soil_observation_id, feature_type, feature_as_written, presence, proportion_value, proportion_unit, proportion_nature,
                                             proportion_method, proportion_reference, proportion_reference_page, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000004', 'MOTTLES', 'taches rouille', 'PRESENT', 10, 'pct', 'MEASURED',
             'VISUAL_PROPORTION_CHART', 'CHARTS FOR ESTIMATING PROPORTIONS', 'p. 1', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-35d', 'Une estimation ne peut pas être enregistrée comme mesure (soil_measurement = MEASURED uniquement)',
  $q$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, data_nature, value, unit_code, method_kind, method_as_written, measured_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000004', 'FIELD_MEASUREMENT', 'CLAY_PERCENT', 'ESTIMATED', 20, 'pct', 'FIELD_INSTRUMENT', 'toucher', '2026-09-20', 'LOW')$q$, '23514');
INSERT INTO core.soil_feature_observation (id, organization_id, property_id, soil_observation_id, soil_horizon_id, feature_type, feature_as_written, presence, abundance_as_written, color_as_written,
                                           proportion_value, proportion_unit, proportion_nature, proportion_method, proportion_reference, proportion_reference_page,
                                           appearance_depth_value, appearance_depth_unit, confidence) VALUES
  ('c1500000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000004', 'c1200000-0000-0000-0000-000000000041',
   'MOTTLES', 'taches rouille nombreuses (tel qu''écrit)', 'PRESENT', 'nombreuses', 'rouille', 10, 'pct', 'ESTIMATED', 'VISUAL_PROPORTION_CHART',
   'USER_SUPPLIED_REFERENCE : CHARTS FOR ESTIMATING PROPORTIONS.pdf', 'p. 1', 18, 'cm', 'MEDIUM');
SELECT th.expect_value('C1-35e', 'Estimation par planche acceptée : ESTIMATED, méthode, source, page, pourcentage, confiance ; aucune classe d''intensité',
  $q$SELECT concat_ws('|', proportion_nature, proportion_method, proportion_reference_page, proportion_value, proportion_unit, confidence, abundance_as_written)
     FROM core.soil_feature_observation WHERE id = 'c1500000-0000-0000-0000-000000000001'$q$, 'ESTIMATED|VISUAL_PROPORTION_CHART|p. 1|10.00|pct|MEDIUM|nombreuses');
SELECT th.expect_value('C1-36', 'Texture n''entraîne aucun calcul de réserve utile : aucune colonne, fonction ni mesure dérivée',
  $q$SELECT (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'core' AND table_name LIKE ANY (ARRAY['soil\_%', 'site\_%'])
               AND column_name ~ '(reserve|available_water|water_capacity|useful_water|^ru_|_ru$|field_capacity|wilting)') || '|' ||
            (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname IN ('core', 'inv', 'ref', 'app')
               AND p.proname ~ '(reserve|available_water|texture|useful_water|water_capacity)') || '|' ||
            (SELECT count(*) FROM core.soil_measurement WHERE soil_horizon_id = 'c1200000-0000-0000-0000-000000000002')$q$, '0|0|0');
SELECT th.expect_value('C1-37', 'Partie floristique de la fiche non stockée : aucune table ni colonne espèce / abondance-dominance',
  $q$SELECT (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'core' AND table_name LIKE ANY (ARRAY['soil\_%', 'site\_%'])
               AND column_name ~ '(species|abundance_dominance|ab_do|cover_coefficient|taxon)') || '|' ||
            (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'core' AND c.relname ~ '(flor|vegetation|releve)')$q$, '0|0');
SELECT th.expect_value('C1-38', 'Triangle Jamagne / Aisne non sélectionné : aucune table de texture, aucune classe de texture figée dans une contrainte',
  $q$SELECT (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname IN ('ref', 'core') AND c.relname ~ '(texture|triangle)') || '|' ||
            (SELECT count(*) FROM pg_constraint c JOIN pg_class t ON t.oid = c.conrelid JOIN pg_namespace n ON n.oid = t.relnamespace
              WHERE n.nspname = 'core' AND t.relname = 'soil_horizon' AND (pg_get_constraintdef(c.oid) ~* '(jamagne|aisne|triangle)' OR pg_get_constraintdef(c.oid) ~ '''(LmS|LSA|LAS|ALS|LlS|Lm|LA|SL|SA)'''))$q$, '0|0');

------------------------------------------------------------------------------
-- C1-39 à C1-48 — contrôles complémentaires
------------------------------------------------------------------------------
SELECT th.expect_error('C1-39', 'Arrêt « roche » sans texte source refusé (jamais « roche-mère » sans confirmation écrite)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, stopping_reason, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'ROCK', 'LOW')$q$, '23514');
SELECT th.expect_value('C1-39b', 'Profondeur observée ≠ profondeur du sol : refus de tarière conservé avec son motif, aucune profondeur de sol déduite',
  $q$SELECT observed_depth_value || ' ' || observed_depth_unit || '|' || stopping_reason || '|' || (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'core'
           AND table_name = 'soil_observation' AND column_name ~ '(soil_depth|rooting_depth|exploitable)')
     FROM core.soil_observation WHERE id = 'c1100000-0000-0000-0000-000000000011'$q$, '65.00 cm|TOOL_LIMIT|0');
SELECT th.expect_error('C1-40', 'Pente chiffrée sans méthode refusée',
  $q$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, slope_value, slope_unit, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 12, 'slope_pct', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-40b', 'Altitude chiffrée de méthode UNKNOWN refusée',
  $q$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, altitude_value, altitude_unit, altitude_method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 400, 'm', 'UNKNOWN', 'LOW')$q$, '23514');
SELECT th.expect_value('C1-40c', 'Altitude de carte enregistrée comme MAP (jamais GNSS)',
  $q$SELECT altitude_value || ' ' || altitude_unit || '|' || altitude_method FROM core.site_topography_observation WHERE id = 'c1400000-0000-0000-0000-000000000001'$q$, '412.0 m|MAP');
SELECT th.expect_value('C1-41', 'Exposition « SE » conservée sans azimut inventé',
  $q$SELECT aspect_as_written || '|' || coalesce(aspect_azimuth_value::text, 'NULL') FROM core.site_topography_observation WHERE id = 'c1400000-0000-0000-0000-000000000001'$q$, 'SE|NULL');
SELECT th.expect_error('C1-41b', 'Azimut issu d''une classe sans règle de normalisation tracée refusé',
  $q$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, aspect_as_written, aspect_azimuth_value, aspect_azimuth_unit, aspect_method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'SE', 135, 'deg', 'NORMALIZED_FROM_CLASS', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-41c', 'Azimut de 360° refusé (plage [0 ; 360[)',
  $q$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, aspect_azimuth_value, aspect_azimuth_unit, aspect_method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 360, 'deg', 'COMPASS', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-42', 'Géologie de carte sans référence refusée (terrain ≠ carte ≠ document)',
  $q$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, geology_as_written, geology_source_kind, geology_confidence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'leucogranite', 'MAP', 'LOW', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-43', 'Résultat de laboratoire sans laboratoire refusé',
  $q$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, unit_code, method_kind, method_as_written, measured_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000004', 'LAB_RESULT', 'CLAY_PERCENT', 22, 'pct', 'LABORATORY', 'pipette Robinson', '2026-10-01', 'MEDIUM')$q$, '23514');
SELECT th.expect_error('C1-43b', 'Pourcentage d''argile > 100 refusé',
  $q$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, unit_code, method_kind, method_as_written, device_or_lab, measured_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000004', 'LAB_RESULT', 'CLAY_PERCENT', 120, 'pct', 'LABORATORY', 'pipette', 'lab TEST', '2026-10-01', 'MEDIUM')$q$, '23514');
SELECT th.expect_value('C1-43c', 'Mesure sans unité de ref.unit conservée telle qu''écrite (densité apparente en g/cm³) ; ref.unit non étendu',
  $q$WITH i AS (INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, unit_as_written, method_kind, method_as_written, device_or_lab, measured_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000004', 'LAB_RESULT', 'BULK_DENSITY', 1.35, 'g/cm3', 'LABORATORY', 'cylindre (test)', 'lab TEST', '2026-10-01', 'MEDIUM')
     RETURNING coalesce(unit_code, 'NULL') || '|' || unit_as_written) SELECT (SELECT * FROM i) || '|' || (SELECT count(*) FROM ref.unit)$q$, 'NULL|g/cm3|22');
SELECT th.expect_error('C1-44', 'Couleur décrite convertie en Munsell refusée (code Munsell invalide)',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, color_as_written, munsell_code, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-000000000004', 3, 'brun foncé', 'brun foncé', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-45', 'Topographie rattachée à une observation remplacée refusée',
  $q$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, soil_observation_id, source_kind, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001',
             'c1000006-0000-0000-0000-000000000001', 'c1000007-0000-0000-0000-000000000001', 'c1100000-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'LOW')$q$, '23514');
SELECT th.expect_error('C1-46', 'Horizon orphelin (observation inexistante) refusé',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-0000000000ff', 1, 'LOW')$q$, '23503');
SELECT th.expect_value('C1-47', 'Audit : insertions C1 et clôture par correction journalisées',
  $q$SELECT (SELECT count(*) FROM audit.audit_event WHERE table_schema = 'core' AND table_name = 'soil_observation' AND operation = 'UPDATE' AND row_id = 'c1100000-0000-0000-0000-000000000001') || '|' ||
            ((SELECT count(*) FROM audit.audit_event WHERE table_schema = 'core' AND table_name IN ('soil_horizon', 'soil_measurement', 'site_topography_observation') AND operation = 'INSERT') >= 3)::text$q$, '1|true');

------------------------------------------------------------------------------
-- C1-25 — pièces jointes (même organisation) ; non-régression D1b / D2a
------------------------------------------------------------------------------
SELECT th.expect_value('C1-25', 'Pièce jointe de la même organisation liée à une observation, un horizon, une mesure et une topographie',
  $q$WITH i AS (INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', 'c1100000-0000-0000-0000-000000000011'),
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c1200000-0000-0000-0000-000000000011'),
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_measurement', 'c1300000-0000-0000-0000-000000000001'),
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'site_topography_observation', 'c1400000-0000-0000-0000-000000000001') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '4');
SELECT th.expect_error('C1-25b', 'Pièce jointe liée à une observation d''une autre organisation refusée',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', 'c1100000-0000-0000-0000-0000000000b1')$q$, '23503');
SELECT th.expect_error('C1-25c', 'Pièce jointe d''une autre organisation refusée',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000b1', 'soil_horizon', 'c1200000-0000-0000-0000-000000000011')$q$, '42501');
SELECT th.expect_error('C1-25d', 'Pièce jointe liée à un trait inexistant refusée',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_feature_observation', gen_random_uuid())$q$, '23503');
SELECT th.expect_value('C1-25e', 'Non-régression D1b : lien vers une révision de visite toujours accepté',
  $q$WITH i AS (INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'field_visit_revision', 'c1000007-0000-0000-0000-000000000001') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('C1-25f', 'Non-régression D2a : lien vers un état de peuplement inexistant toujours refusé',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'stand_state', gen_random_uuid())$q$, '23503');

------------------------------------------------------------------------------
-- C1-23 / C1-24 — RLS
------------------------------------------------------------------------------
SELECT th.expect_value('C1-23', 'RLS : A ne lit aucune observation, horizon, mesure ou topographie de B',
  $q$SELECT ((SELECT count(*) FROM core.soil_observation WHERE organization_id = '00000000-0000-0000-0000-0000000000b1')
          + (SELECT count(*) FROM core.soil_observation_current WHERE id = 'c1100000-0000-0000-0000-0000000000b1')) || ''$q$, '0');
SELECT th.expect_error('C1-24', 'RLS / privilèges : A ne modifie pas une observation de B',
  $q$UPDATE core.soil_observation SET remarks_raw = 'piraté' WHERE id = 'c1100000-0000-0000-0000-0000000000b1'$q$, '42501');
SELECT th.expect_error('C1-24b', 'A ne supprime pas une observation de B',
  $q$DELETE FROM core.soil_observation WHERE id = 'c1100000-0000-0000-0000-0000000000b1'$q$, '42501');
SELECT th.expect_error('C1-24c', 'A n''ajoute pas d''horizon dans l''organisation de B',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000b1', 'c1000000-0000-0000-0000-0000000000b1', 'c1100000-0000-0000-0000-0000000000b1', 1, 'LOW')$q$, '42501');
SELECT th.expect_error('C1-24d', 'A ne rattache pas un horizon de son organisation à une observation de B (même propriété exigée)',
  $q$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-0000000000b1', 1, 'LOW')$q$, '23503');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('C1-23b', 'RLS : B lit sa seule observation et aucune donnée C1 de A',
  $q$SELECT (SELECT count(*) FROM core.soil_observation) || '|' || ((SELECT count(*) FROM core.soil_horizon) + (SELECT count(*) FROM core.soil_measurement)
          + (SELECT count(*) FROM core.soil_feature_observation) + (SELECT count(*) FROM core.site_topography_observation) + (SELECT count(*) FROM core.site_geomorphology_observation))$q$, '1|0');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
RESET ROLE;
SELECT th.expect_value('C1-22', 'Aucune subdivision automatique : versions d''UG, UG, successions et affectations inchangées après les observations',
  $q$SELECT ((SELECT count(*) FROM core.management_unit_version) - mu_versions - 2) || '|' || ((SELECT count(*) FROM core.management_unit_succession) - successions) || '|' ||
            ((SELECT count(*) FROM core.management_unit) - mus - 2) || '|' || ((SELECT count(*) FROM inv.assignment_group) - assignments) FROM c1_counts$q$, '0|0|0|0');

------------------------------------------------------------------------------
-- C1-48 — garde d'immuabilité (propriétaire compris)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_owner;
SELECT th.expect_error('C1-48', 'Propriétaire : modification silencieuse d''un horizon refusée',
  $q$UPDATE core.soil_horizon SET texture_as_written = 'argile' WHERE id = 'c1200000-0000-0000-0000-000000000011'$q$, '42501');
SELECT th.expect_error('C1-48b', 'Propriétaire : suppression d''une observation refusée',
  $q$DELETE FROM core.soil_observation WHERE id = 'c1100000-0000-0000-0000-000000000011'$q$, '42501');
SELECT th.expect_error('C1-48c', 'Propriétaire : changement d''organisation refusé',
  $q$UPDATE core.soil_observation SET organization_id = '00000000-0000-0000-0000-0000000000b1' WHERE id = 'c1100000-0000-0000-0000-000000000011'$q$, '42501');
SELECT th.expect_error('C1-48d', 'Propriétaire : réouverture d''un enregistrement remplacé refusée',
  $q$UPDATE core.soil_observation SET superseded_at = NULL WHERE id = 'c1100000-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('C1-48e', 'Propriétaire : représentativité sans déclarant refusée',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, representativeness_status, representativeness_reason, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-000000000001', 'OTHER', 'import', '2026-01-01', 'REPRESENTATIVE_OF_MU', 'x', 'LOW')$q$, '23514');
RESET ROLE;

------------------------------------------------------------------------------
-- E2E — scénario de TEST « sondage pédologique » (aucune donnée réelle ; aucun type de sol, station, essence ni diagnostic)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('c1000002-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000001-0000-0000-0000-0000000000a1', 'TEST-SOL');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, label, basis) VALUES
  ('c1000003-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000002-0000-0000-0000-0000000000e1', 'c1000001-0000-0000-0000-0000000000a1', 1, 1, '2026-01-01',
   'TEST-SOL', 'TEST — sondage pédologique (valeurs de démonstration)', 'document');
INSERT INTO core.field_visit (id, organization_id, property_id) VALUES ('c1000006-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1');
INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, observed_on, observer_as_written, note) VALUES
  ('c1000007-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000006-0000-0000-0000-0000000000e1', 1, '2026-06-15', 'TEST', 'Visite de démonstration (TEST)');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_label_as_written,
                                   observation_type, position_status, observed_depth_status, observed_depth_value, observed_depth_unit, stopping_reason, stopping_reason_as_written,
                                   water_table_status, humus_as_written, representativeness_status, remarks_raw, confidence) VALUES
  ('c1100000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-0000000000e1',
   'c1000006-0000-0000-0000-0000000000e1', 'c1000007-0000-0000-0000-0000000000e1', 'FIELD_OBSERVATION', 'TEST — sondage 1', 'AUGER', 'SAME_AS_VISIT',
   'VALUE', 70, 'cm', 'STONE', 'cailloux (TEST)', 'NOT_OBSERVED', 'OL + OF (TEST)', 'POINT_ONLY', 'DONNÉES DE DÉMONSTRATION — ne proviennent pas du terrain', 'LOW');
INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, lower_depth_value, depth_unit, lower_boundary_status,
                               horizon_code_as_written, color_as_written, texture_as_written, texture_method, coarse_fragments_as_written, coarse_fragments_value, coarse_fragments_unit,
                               coarse_fragments_basis, coarse_fragments_nature, coarse_fragments_method, coarse_fragments_reference, coarse_fragments_reference_page, coarse_fragments_confidence,
                               root_presence, carbonate_status, confidence) VALUES
  ('c1200000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-0000000000e1', 1,
   0, 25, 'cm', 'OBSERVED', 'A (TEST)', 'brun (TEST)', 'sablo-limoneux (TEST)', 'FIELD_TACTILE', 'quelques graviers (TEST)', 5, 'pct', 'VISUAL_AREA', 'ESTIMATED',
   'VISUAL_PROPORTION_CHART', 'USER_SUPPLIED_REFERENCE : CHARTS FOR ESTIMATING PROPORTIONS.pdf', 'p. 1', 'LOW', 'PRESENT', 'NOT_TESTED', 'LOW'),
  ('c1200000-0000-0000-0000-0000000000e2', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-0000000000e1', 2,
   25, NULL, 'cm', 'NOT_REACHED', 'S (TEST)', 'ocre (TEST)', 'limono-sableux (TEST)', 'FIELD_TACTILE', NULL, NULL, NULL,
   NULL, NULL, NULL, NULL, NULL, NULL, 'PRESENT', 'NOT_TESTED', 'LOW');
INSERT INTO core.soil_feature_observation (organization_id, property_id, soil_observation_id, soil_horizon_id, feature_type, feature_as_written, presence, proportion_value, proportion_unit,
                                           proportion_nature, proportion_method, proportion_reference, proportion_reference_page, appearance_depth_value, appearance_depth_unit, confidence) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-0000000000e1', 'c1200000-0000-0000-0000-0000000000e2', 'MOTTLES', 'quelques taches (TEST)', 'PRESENT',
   3, 'pct', 'ESTIMATED', 'VISUAL_PROPORTION_CHART', 'USER_SUPPLIED_REFERENCE : CHARTS FOR ESTIMATING PROPORTIONS.pdf', 'p. 1', 45, 'cm', 'LOW');
INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, soil_horizon_id, measurement_source_kind, measurement_type, value, method_kind, method_as_written, medium, measured_on, confidence) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1100000-0000-0000-0000-0000000000e1', 'c1200000-0000-0000-0000-0000000000e1', 'FIELD_MEASUREMENT', 'PH', 5.0,
   'FIELD_KIT', 'kit colorimétrique (TEST)', 'WATER', '2026-06-15', 'LOW');
INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, soil_observation_id, source_kind,
       slope_value, slope_unit, slope_method, aspect_as_written, slope_position_as_written, light_at_ground_class_as_written, confidence) VALUES
  ('c1400000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000a1', 'c1000000-0000-0000-0000-0000000000a1', 'c1000003-0000-0000-0000-0000000000e1',
   'c1000006-0000-0000-0000-0000000000e1', 'c1000007-0000-0000-0000-0000000000e1', 'c1100000-0000-0000-0000-0000000000e1', 'FIELD_OBSERVATION',
   10, 'slope_pct', 'CLINOMETER', 'N (TEST)', '1/3 sup (TEST)', '< 20 % (TEST)', 'LOW');
SELECT th.expect_value('E2E-C1-01', 'TEST : observation, 2 horizons, trait, mesure, topographie sur la version TEST',
  $q$SELECT (SELECT count(*) FROM core.soil_observation_current WHERE management_unit_version_id = 'c1000003-0000-0000-0000-0000000000e1') || '|' ||
            (SELECT count(*) FROM core.soil_horizon_current WHERE current_soil_observation_id = 'c1100000-0000-0000-0000-0000000000e1') || '|' ||
            (SELECT count(*) FROM core.soil_feature_observation WHERE soil_observation_id = 'c1100000-0000-0000-0000-0000000000e1') || '|' ||
            (SELECT count(*) FROM core.soil_measurement WHERE soil_observation_id = 'c1100000-0000-0000-0000-0000000000e1') || '|' ||
            (SELECT count(*) FROM core.site_topography_current WHERE management_unit_version_id = 'c1000003-0000-0000-0000-0000000000e1')$q$, '1|2|1|1|1');
SELECT th.expect_value('E2E-C1-02', 'TEST : estimations ESTIMATED, pH MEASURED, aucune classification, représentativité au point',
  $q$SELECT (SELECT coarse_fragments_nature FROM core.soil_horizon WHERE id = 'c1200000-0000-0000-0000-0000000000e1') || '|' ||
            (SELECT data_nature FROM core.soil_measurement WHERE soil_observation_id = 'c1100000-0000-0000-0000-0000000000e1') || '|' ||
            (SELECT coalesce(classification_as_written, 'NULL') || '|' || representativeness_status FROM core.soil_observation WHERE id = 'c1100000-0000-0000-0000-0000000000e1')$q$,
  'ESTIMATED|MEASURED|NULL|POINT_ONLY');
SELECT th.expect_value('E2E-C1-03', 'TEST : marqueur TEST partout ; aucune table de station, diagnostic ou recommandation',
  $q$SELECT (SELECT count(*) FROM core.soil_horizon WHERE parent_lineage_id = 'c1100000-0000-0000-0000-0000000000e1' AND texture_as_written NOT LIKE '%(TEST)') || '|' ||
            (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname IN ('core', 'inv') AND c.relname ~ '(station|diagnos|recommend)')$q$, '0|0');
RESET ROLE;

ROLLBACK;

SELECT th.expect_value('C1-99', 'Fichier sans effet résiduel : aucune ligne C1 ni propriété de test après ROLLBACK',
  $q$SELECT (SELECT count(*) FROM core.soil_observation) + (SELECT count(*) FROM core.site_topography_observation)
          + (SELECT count(*) FROM core.property WHERE id::text LIKE 'c1000000-%') || ''$q$, '0');
