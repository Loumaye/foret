-- Données de sonde 5D-S1 (références à core.attachment). Préfixe 5e4…. À inclure dans une transaction annulée.
-- A : PA1 (Carol en écriture), PA2 (Carol sans droit ; Dave en lecture). Campagne, lot et placette dans chaque propriété ;
-- une ligne légitime par table dans PA1 (pièce publique a1), cible des mises à jour.
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES
  ('5e400000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'S1R PA1 (test)'),
  ('5e400000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'S1R PA2 (test)');
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', id, 'write' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a3';
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a2', id, 'read' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a4';
INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label, primary_protocol_version_id, source_attachment_id) VALUES
  ('5e450006-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', 'S1R_C1', 'Campagne PA1 (test)', '42000001-0000-0000-0000-000000000001', '10000000-0000-0000-0000-0000000000a1'),
  ('5e450006-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a2', 'S1R_C2', 'Campagne PA2 (test)', '42000001-0000-0000-0000-000000000001', NULL);
INSERT INTO inv.import_batch (id, organization_id, property_id, campaign_id, source_description, parser_name, parser_version) VALUES
  ('5e450007-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', '5e450006-0000-0000-0000-0000000000a1', 'Lot PA1 (test)', 'test', '1'),
  ('5e450007-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a2', '5e450006-0000-0000-0000-0000000000a2', 'Lot PA2 (test)', 'test', '1');
INSERT INTO inv.plot (id, organization_id, property_id, campaign_id) VALUES
  ('5e450009-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', '5e450006-0000-0000-0000-0000000000a1'),
  ('5e450009-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a2', '5e450006-0000-0000-0000-0000000000a2');
INSERT INTO core.geo_import (id, organization_id, source_kind, source_label, original_attachment_id, original_sha256, source_crs, target_crs, operator_id) VALUES
  ('5e450001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'geojson', 'Import (test)', '10000000-0000-0000-0000-0000000000a1', repeat('a', 64), 'EPSG:2154', 'EPSG:2154', '00000000-0000-0000-0000-0000000000a2');
INSERT INTO core.property_commitment (id, organization_id, property_id, kind, label, attachment_id) VALUES
  ('5e450002-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', 'other', 'Engagement (test)', '10000000-0000-0000-0000-0000000000a1');
INSERT INTO core.data_provenance (id, organization_id, property_id, entity_type, entity_id, field_name, source_attachment_id, locator, method) VALUES
  ('5e450003-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', 'property', '5e400000-0000-0000-0000-0000000000a1', 'name', '10000000-0000-0000-0000-0000000000a1', 'x', 'manual_transcription');
INSERT INTO core.reconstruction_finding (id, organization_id, property_id, kind, code, message, source_attachment_id) VALUES
  ('5e450004-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', 'ambiguity', 'S1R', 'Constat (test)', '10000000-0000-0000-0000-0000000000a1');
INSERT INTO core.declared_stand_description (id, organization_id, property_id, source_attachment_id, type_code_as_written, label_as_written, locator) VALUES
  ('5e450005-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'S1R', 'Type (test)', 'p. 1');
INSERT INTO gov.data_export (id, organization_id, requested_by, scope, format, attachment_id) VALUES
  ('5e450010-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', '{}', 'pdf', '10000000-0000-0000-0000-0000000000a1');
RESET ROLE;
