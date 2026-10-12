-- 5D-C2d : données SYNTHÉTIQUES complémentaires du parcours de restitution (base jetable uniquement, après
-- fixture-slope.sql de 5D-C2c, qui n'est pas modifié). Aucune donnée réelle.
--  - Carol : collaboratrice de l'organisation A SANS habilitation sur la propriété A (doit être refusée) ;
--  - S1 : observation de sol (sondage à la tarière) et deux horizons, sur la propriété A ;
--  - T6 : relevé topographique lié à S1 (8°), qui restera sans calcul jusqu'au premier passage du moteur.
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_owner;
INSERT INTO core.app_user (id, email, display_name, auth_issuer, auth_subject) VALUES
  ('00000000-0000-0000-0000-0000000000a5', 'carol@a.test', 'Carol', 'https://idp.test', 'oidc|carol');
INSERT INTO core.membership (organization_id, user_id, role) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a5', 'collaborator');
COMMIT;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind,
                                   observation_label_as_written, observation_type, operator_as_written, observed_depth_status, observed_depth_value,
                                   observed_depth_unit, stopping_reason, stopping_reason_as_written, water_table_status, litter_as_written, humus_as_written,
                                   classification_as_written, classification_source_as_written, confidence)
  VALUES ('5c2d2000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1',
          '5c2c0003-0000-0000-0000-0000000000a1', '5c2c0006-0000-0000-0000-0000000000a1', '5c2c0007-0000-0000-0000-0000000000a1', 'FIELD_OBSERVATION',
          'Sondage S1 (test)', 'AUGER', 'Opérateur (test)', 'VALUE', 60, 'cm', 'STONE', 'cailloux', 'NOT_OBSERVED', 'feuilles (test)', 'mull ? (test)',
          'dénomination de fiche (test)', 'fiche de terrain (test)', 'MEDIUM');
INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, lower_depth_value, depth_unit,
                               lower_boundary_status, horizon_code_as_written, color_as_written, texture_as_written, texture_method, root_presence, confidence) VALUES
  ('5c2d2100-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1', '5c2d2000-0000-0000-0000-000000000001',
   1, 0, 20, 'cm', 'OBSERVED', 'A (test)', 'brun (test)', 'limoneux (test)', 'FIELD_TACTILE', 'PRESENT', 'MEDIUM'),
  ('5c2d2100-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1', '5c2d2000-0000-0000-0000-000000000001',
   2, 20, NULL, 'cm', 'NOT_REACHED', 'S (test)', 'ocre (test)', 'limono-argileux (test)', 'FIELD_TACTILE', 'UNKNOWN', 'LOW');
INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, soil_observation_id,
                                              source_kind, slope_value, slope_unit, slope_method, aspect_as_written, confidence)
  VALUES ('5c2c1000-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1', '5c2c0003-0000-0000-0000-0000000000a1',
          '5c2c0006-0000-0000-0000-0000000000a1', '5c2c0007-0000-0000-0000-0000000000a1', '5c2d2000-0000-0000-0000-000000000001',
          'FIELD_MEASUREMENT', 8, 'deg', 'CLINOMETER', 'N-E (test)', 'MEDIUM');
COMMIT;
