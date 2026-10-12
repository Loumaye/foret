-- 5D-C2c : données SYNTHÉTIQUES du parcours de bout en bout (base jetable uniquement). Aucune donnée réelle.
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_owner;
INSERT INTO core.organization (id, name) VALUES ('00000000-0000-0000-0000-0000000000a1', 'ORG_A'), ('00000000-0000-0000-0000-0000000000b1', 'ORG_B');
INSERT INTO core.app_user (id, email, display_name, auth_issuer, auth_subject) VALUES
  ('00000000-0000-0000-0000-0000000000a2', 'alice@a.test', 'Alice', 'https://idp.test', 'oidc|alice'),
  ('00000000-0000-0000-0000-0000000000a4', 'dave@a.test', 'Dave', 'https://idp.test', 'oidc|dave'),
  ('00000000-0000-0000-0000-0000000000b2', 'bob@b.test', 'Bob', 'https://idp.test', 'oidc|bob');
INSERT INTO core.membership (organization_id, user_id, role) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', 'manager'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a4', 'read_only'),
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b2', 'manager');
COMMIT;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('5c2c0000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété 5D-C2c A (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('5c2c0001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('5c2c0002-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1', '5c2c0001-0000-0000-0000-0000000000a1', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('5c2c0003-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1', '5c2c0002-0000-0000-0000-0000000000a1',
          '5c2c0001-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.field_visit (id, organization_id, property_id) VALUES ('5c2c0006-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1');
INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, observed_on, observer_as_written)
  VALUES ('5c2c0007-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1', '5c2c0006-0000-0000-0000-0000000000a1', 1, '2026-05-12', 'Observateur (test)');
-- T1 12,5 % (clinomètre) ; T2 30° ; T3 50 gon ; T4 pente non relevée ; T5 90° (hors domaine de la tangente).
INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind,
                                              slope_value, slope_unit, slope_method, confidence) VALUES
  ('5c2c1000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1', '5c2c0003-0000-0000-0000-0000000000a1',
   '5c2c0006-0000-0000-0000-0000000000a1', '5c2c0007-0000-0000-0000-0000000000a1', 'FIELD_MEASUREMENT', 12.5, 'slope_pct', 'CLINOMETER', 'MEDIUM'),
  ('5c2c1000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1', '5c2c0003-0000-0000-0000-0000000000a1',
   '5c2c0006-0000-0000-0000-0000000000a1', '5c2c0007-0000-0000-0000-0000000000a1', 'FIELD_MEASUREMENT', 30, 'deg', 'CLINOMETER', 'MEDIUM'),
  ('5c2c1000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1', '5c2c0003-0000-0000-0000-0000000000a1',
   '5c2c0006-0000-0000-0000-0000000000a1', '5c2c0007-0000-0000-0000-0000000000a1', 'FIELD_MEASUREMENT', 50, 'gon', 'CLINOMETER', 'MEDIUM'),
  ('5c2c1000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1', '5c2c0003-0000-0000-0000-0000000000a1',
   '5c2c0006-0000-0000-0000-0000000000a1', '5c2c0007-0000-0000-0000-0000000000a1', 'FIELD_OBSERVATION', NULL, NULL, NULL, 'LOW'),
  ('5c2c1000-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1', '5c2c0003-0000-0000-0000-0000000000a1',
   '5c2c0006-0000-0000-0000-0000000000a1', '5c2c0007-0000-0000-0000-0000000000a1', 'FIELD_MEASUREMENT', 90, 'deg', 'VISUAL_ESTIMATE', 'LOW');
-- Dave (lecture seule) peut lire la propriété, pas y écrire.
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', '5c2c0000-0000-0000-0000-0000000000a1', id, 'read' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a4';
COMMIT;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('5c2c0000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'Propriété 5D-C2c B (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('5c2c0001-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5c2c0000-0000-0000-0000-0000000000b1', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('5c2c0002-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5c2c0000-0000-0000-0000-0000000000b1', '5c2c0001-0000-0000-0000-0000000000b1', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('5c2c0003-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5c2c0000-0000-0000-0000-0000000000b1', '5c2c0002-0000-0000-0000-0000000000b1',
          '5c2c0001-0000-0000-0000-0000000000b1', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on,
                                              slope_value, slope_unit, slope_method, confidence) VALUES
  ('5c2c1000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5c2c0000-0000-0000-0000-0000000000b1', '5c2c0003-0000-0000-0000-0000000000b1',
   'DOCUMENT_TRANSCRIPTION', 'fiche B (test)', '2026-05-12', 20, 'slope_pct', 'DECLARED', 'LOW');
COMMIT;
