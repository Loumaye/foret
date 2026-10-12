-- Données de sonde 5D-S1 (inventaire, sol, UG, liens). Préfixe 5e2…. À inclure dans une transaction annulée.
-- A : PA1 (Carol en écriture), PA2 (Carol sans droit ; Dave en lecture) ; B : PB. Versions d'UG : x0 remplacée par x2 (A, PA2) / b0 par b1 (B).
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES
  ('5e200000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'S1 PA1 (test)'),
  ('5e200000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'S1 PA2 (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES
  ('5e201000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', 'P1'),
  ('5e201000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('5e202000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e201000-0000-0000-0000-0000000000a1', 'U1'),
  ('5e202000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e201000-0000-0000-0000-0000000000a2', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis) VALUES
  ('5e210000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e202000-0000-0000-0000-0000000000a1', '5e201000-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'U1', 'document'),
  ('5e210000-0000-0000-0000-0000000000a0', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e202000-0000-0000-0000-0000000000a2', '5e201000-0000-0000-0000-0000000000a2', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, supersedes_version_id, supersedes_record_no, supersede_reason) VALUES
  ('5e210000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e202000-0000-0000-0000-0000000000a2', '5e201000-0000-0000-0000-0000000000a2', 1, 2, '2020-01-01', 'U1', 'document',
   '5e210000-0000-0000-0000-0000000000a0', 1, 'rectification (test)');
SELECT th.d1_ver('5e210000-0000-0000-0000-0000000000a9', '5e202000-0000-0000-0000-0000000000a2', '5e201000-0000-0000-0000-0000000000a2', 2, 1, NULL, NULL, 'U2') \g /dev/null
SELECT th.d1_succ('5e250000-0000-0000-0000-0000000000a2', 'rectification', ARRAY['5e210000-0000-0000-0000-0000000000a2'::uuid], ARRAY['5e210000-0000-0000-0000-0000000000a9'::uuid]) \g /dev/null
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', id, 'write' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a3';
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', id, 'read' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a4';
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence) VALUES
  ('5e220000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', 'x', '2026-05-01', 'LOW'),
  ('5e220000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e210000-0000-0000-0000-0000000000a2', 'OTHER', 'x', '2026-05-01', 'LOW');
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence) VALUES
  ('5e230000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-01', 'LOW'),
  ('5e230000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e210000-0000-0000-0000-0000000000a2', 'OTHER', '2026-05-01', 'LOW'),
  ('5e230000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e210000-0000-0000-0000-0000000000a2', 'OTHER', '2026-05-01', 'LOW');
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, supersedes_id, supersede_reason) VALUES
  ('5e230000-0000-0000-0000-0000000000a4', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e210000-0000-0000-0000-0000000000a2', 'OTHER', '2026-05-02', 'LOW',
   '5e230000-0000-0000-0000-0000000000a3', 'relecture (test)');
-- Liens (Alice, gestionnaire) : pièce confidentielle → SA1 (PA1) ; pièce publique → SA1, SA2 (PA2), ST2 (PA2).
INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a2', 'soil_observation', '5e220000-0000-0000-0000-0000000000a1'),
  ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', '5e220000-0000-0000-0000-0000000000a1'),
  ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', '5e220000-0000-0000-0000-0000000000a2'),
  ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'stand_state', '5e230000-0000-0000-0000-0000000000a2');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('5e200000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'S1 PB (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES
  ('5e201000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5e200000-0000-0000-0000-0000000000b1', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('5e202000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5e200000-0000-0000-0000-0000000000b1', '5e201000-0000-0000-0000-0000000000b1', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis) VALUES
  ('5e210000-0000-0000-0000-0000000000b0', '00000000-0000-0000-0000-0000000000b1', '5e200000-0000-0000-0000-0000000000b1', '5e202000-0000-0000-0000-0000000000b1', '5e201000-0000-0000-0000-0000000000b1', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, supersedes_version_id, supersedes_record_no, supersede_reason) VALUES
  ('5e210000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5e200000-0000-0000-0000-0000000000b1', '5e202000-0000-0000-0000-0000000000b1', '5e201000-0000-0000-0000-0000000000b1', 1, 2, '2020-01-01', 'U1', 'document',
   '5e210000-0000-0000-0000-0000000000b0', 1, 'rectification (test)');
SELECT th.d1_ver('5e210000-0000-0000-0000-0000000000b9', '5e202000-0000-0000-0000-0000000000b1', '5e201000-0000-0000-0000-0000000000b1', 2, 1, NULL, NULL, 'U2') \g /dev/null
SELECT th.d1_succ('5e250000-0000-0000-0000-0000000000b1', 'rectification', ARRAY['5e210000-0000-0000-0000-0000000000b1'::uuid], ARRAY['5e210000-0000-0000-0000-0000000000b9'::uuid]) \g /dev/null
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence) VALUES
  ('5e230000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5e200000-0000-0000-0000-0000000000b1', '5e210000-0000-0000-0000-0000000000b1', 'OTHER', '2026-05-01', 'LOW');
INSERT INTO inv.species_label (id, organization_id, label_as_written) VALUES ('5e240000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'Chêne secret de B');
RESET ROLE;
