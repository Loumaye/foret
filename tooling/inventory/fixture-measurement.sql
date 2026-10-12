-- 5D-D2b.1 : jeu de données SYNTHÉTIQUE pour le contrôle de bout en bout des calculs de mesure (base jetable seulement).
-- Seuils, bornes, hauteurs et codes de catégorie (K1, K2, K3) sont des valeurs de TEST, jamais des références.
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_owner;
INSERT INTO core.organization (id, name) VALUES ('00000000-0000-0000-0000-0000000000a1', 'ORG_A'), ('00000000-0000-0000-0000-0000000000b1', 'ORG_B');
INSERT INTO core.app_user (id, email, display_name, auth_issuer, auth_subject) VALUES
  ('00000000-0000-0000-0000-0000000000a2', 'alice@a.test', 'Alice', 'https://idp.test', 'oidc|alice'),
  ('00000000-0000-0000-0000-0000000000b2', 'bob@b.test', 'Bob', 'https://idp.test', 'oidc|bob');
INSERT INTO core.membership (organization_id, user_id, role) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', 'manager'),
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b2', 'manager');
COMMIT;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('d2b1e000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété de test D2b.1 (synthétique)');
INSERT INTO ref.inventory_protocol (id, organization_id, scope, code, label) VALUES ('d2b1e001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'E2E_PROTO', 'Protocole de test');
UPDATE ref.inventory_protocol SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1-e2e"}' WHERE id = 'd2b1e001-0000-0000-0000-000000000001';
INSERT INTO ref.inventory_protocol_version (id, protocol_id, organization_id, scope, code, version, documentation_status, measurement_mode, sampling_method, height_measurement, slope_correction, area_fraction_semantics) VALUES
  ('d2b1e002-0000-0000-0000-000000000001', 'd2b1e001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'E2E_PROTO', 1, 'documented', 'individual_tree', 'fixed_area_plot', 'none', 'none', 'not_applicable'),
  ('d2b1e002-0000-0000-0000-000000000002', 'd2b1e001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'E2E_PROTO', 2, 'inferred', 'individual_tree', 'fixed_area_plot', 'none', 'unknown', 'not_applicable');
UPDATE ref.inventory_protocol_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1-e2e"}' WHERE protocol_id = 'd2b1e001-0000-0000-0000-000000000001';
INSERT INTO ref.size_category_referential (id, organization_id, scope, code, version, title, source_citation, source_locator, content_status, rights_status, commercial_use_assumed, rights_note,
                                           reference_quantity, reference_unit, reference_height_status, reference_height_value, reference_height_unit) VALUES
  ('d2b1e006-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'E2E_REF', 1, 'Référentiel de test', 'Fixture synthétique', 'p. 0', 'DEFINITIONS_LOADED',
   'CREATED_FOR_APPLICATION', 'YES', 'Fixture de test', 'DIAMETER', 'cm', 'DECLARED', 1.3, 'm');
INSERT INTO ref.size_category_definition (referential_id, category_code, label_as_written, sort_order, lower_bound_value, lower_bound_inclusivity, upper_bound_value, upper_bound_inclusivity, source_locator) VALUES
  ('d2b1e006-0000-0000-0000-000000000001', 'K1', 'Catégorie de test 1', 1, 7.5, 'INCLUSIVE', 22.5, 'EXCLUSIVE', 'p. 0'),
  ('d2b1e006-0000-0000-0000-000000000001', 'K2', 'Catégorie de test 2', 2, 22.5, 'INCLUSIVE', 42.5, 'EXCLUSIVE', 'p. 0'),
  ('d2b1e006-0000-0000-0000-000000000001', 'K3', 'Catégorie de test 3', 3, 42.5, 'INCLUSIVE', NULL, NULL, 'p. 0');
UPDATE ref.size_category_referential SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1-e2e"}' WHERE id = 'd2b1e006-0000-0000-0000-000000000001';
INSERT INTO ref.inventory_measurement_profile (id, protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity, nominal_height_status, nominal_height_value,
    nominal_height_unit, rounding_rule, rounding_resolution_value, rounding_resolution_unit, rounding_tie_rule, category_selection, category_referential_id, category_basis,
    slope_correction_method, rights_status, commercial_use_assumed, rights_note, source_locator) VALUES
  ('d2b1e008-0000-0000-0000-000000000001', 'd2b1e002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'E2E_P1', 1, 'Profil de test', 'DOCUMENTED', 'DIAMETER',
   'DECLARED', 130, 'cm', 'NEAREST', 1, 'cm', 'UNSPECIFIED', 'SELECTED', 'd2b1e006-0000-0000-0000-000000000001', 'CONVERTED_VALUE_ALLOWED', 'NONE', 'CREATED_FOR_APPLICATION', 'YES', 'Test', 'Fiche p. 1'),
  ('d2b1e008-0000-0000-0000-000000000002', 'd2b1e002-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'organization', 'E2E_HIST', 1, 'Profil historique de test', 'HISTORICAL_RECONSTRUCTION', 'UNKNOWN',
   'UNKNOWN', NULL, NULL, 'UNKNOWN', NULL, NULL, NULL, 'NONE_DECLARED', NULL, NULL, 'UNKNOWN', 'CREATED_FOR_APPLICATION', 'YES', 'Test', NULL);
INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, source_locator, origin) VALUES
  ('d2b1e008-0000-0000-0000-000000000001', 7.5, 'DIAMETER', 'cm', 'GTE', 'ALL_STEMS', 'Fiche p. 2', 'EXPLICIT_SOURCE'),
  ('d2b1e008-0000-0000-0000-000000000002', 7.5, 'DIAMETER', 'cm', 'UNKNOWN', 'ALL_STEMS', 'Libellé de fiche', 'EXPLICIT_SOURCE');
INSERT INTO ref.measurement_profile_instrument (profile_id, instrument_code, purpose) VALUES
  ('d2b1e008-0000-0000-0000-000000000001', 'CALIPER', 'DIAMETER'), ('d2b1e008-0000-0000-0000-000000000001', 'CIRCUMFERENCE_TAPE', 'CIRCUMFERENCE'),
  ('d2b1e008-0000-0000-0000-000000000002', 'UNKNOWN', 'DIAMETER');
INSERT INTO ref.measurement_profile_borderline_rule (profile_id, borderline_meaning, rule_code, source_locator) VALUES
  ('d2b1e008-0000-0000-0000-000000000001', 'FIXED_RADIUS_BOUNDARY', 'INCLUDED_AT_EQUALITY', 'p. 3'), ('d2b1e008-0000-0000-0000-000000000002', 'FIXED_RADIUS_BOUNDARY', 'UNKNOWN', 'p. 3');
UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1-e2e"}' WHERE organization_id = '00000000-0000-0000-0000-0000000000a1';
INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label) VALUES ('d2b1e009-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'E2E', 'Campagne de test');
INSERT INTO inv.import_batch (id, organization_id, property_id, campaign_id, source_description, parser_name, parser_version) VALUES
  ('d2b1e00a-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e009-0000-0000-0000-000000000001', 'Lot de test', 'test', '1');
INSERT INTO inv.species_label (id, organization_id, label_as_written) VALUES ('d2b1e00b-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'Essence de test');
INSERT INTO inv.plot (id, organization_id, property_id, campaign_id) VALUES
  ('d2b1e00c-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e009-0000-0000-0000-000000000001'),
  ('d2b1e00c-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e009-0000-0000-0000-000000000001');
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES
  ('d2b1e00d-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e009-0000-0000-0000-000000000001', 'd2b1e00c-0000-0000-0000-000000000001', 1, 'd2b1e00a-0000-0000-0000-000000000001', 'd2b1e002-0000-0000-0000-000000000001', 'plot_sheet', 'Fiche 1'),
  ('d2b1e00d-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e009-0000-0000-0000-000000000001', 'd2b1e00c-0000-0000-0000-000000000002', 1, 'd2b1e00a-0000-0000-0000-000000000001', 'd2b1e002-0000-0000-0000-000000000002', 'plot_sheet', 'Fiche 2');
INSERT INTO inv.tree_measurement (id, organization_id, property_id, plot_revision_id, species_label_id, dbh_cm, dbh_measure_height_m, extra_variables, source_locator) VALUES
  ('d2b1e00e-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00d-0000-0000-0000-000000000001', 'd2b1e00b-0000-0000-0000-000000000001', 30, NULL, '{}', 'L1'),
  ('d2b1e00e-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00d-0000-0000-0000-000000000001', 'd2b1e00b-0000-0000-0000-000000000001', NULL, NULL, '{"measurement_detail": "D2B1_DETAIL", "measured_quantity": "CIRCUMFERENCE"}', 'L2'),
  ('d2b1e00e-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00d-0000-0000-0000-000000000001', 'd2b1e00b-0000-0000-0000-000000000001', NULL, NULL, '{"measurement_detail": "D2B1_DETAIL", "measured_quantity": "DIAMETER"}', 'L3'),
  ('d2b1e00e-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00d-0000-0000-0000-000000000001', 'd2b1e00b-0000-0000-0000-000000000001', 5, NULL, '{}', 'L4'),
  ('d2b1e00e-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00d-0000-0000-0000-000000000001', 'd2b1e00b-0000-0000-0000-000000000001', 40, 1.5, '{}', 'L5'),
  ('d2b1e00e-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00d-0000-0000-0000-000000000001', 'd2b1e00b-0000-0000-0000-000000000001', 22, NULL, '{}', 'L6'),
  ('d2b1e00e-0000-0000-0000-000000000007', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00d-0000-0000-0000-000000000002', 'd2b1e00b-0000-0000-0000-000000000001', NULL, NULL, '{"measurement_detail": "D2B1_DETAIL", "measured_quantity": "UNKNOWN"}', 'L7');
INSERT INTO inv.tree_measurement_detail (id, organization_id, property_id, tree_measurement_id, measured_quantity, raw_value, raw_unit, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator) VALUES
  ('d2b1e00f-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00e-0000-0000-0000-000000000001', 'DIAMETER', NULL, NULL, 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'L1'),
  ('d2b1e00f-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00e-0000-0000-0000-000000000002', 'CIRCUMFERENCE', 120, 'cm', 'SINGLE', 'NOMINAL', 'CIRCUMFERENCE_TAPE', 'NONE', 'L2'),
  ('d2b1e00f-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00e-0000-0000-0000-000000000003', 'DIAMETER', NULL, NULL, 'TWO_PERPENDICULAR', 'NOMINAL', 'CALIPER', 'NONE', 'L3'),
  ('d2b1e00f-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00e-0000-0000-0000-000000000004', 'DIAMETER', NULL, NULL, 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'L4'),
  ('d2b1e00f-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00e-0000-0000-0000-000000000005', 'DIAMETER', NULL, NULL, 'SINGLE', 'ACTUAL', 'CALIPER', 'NONE', 'L5'),
  ('d2b1e00f-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00e-0000-0000-0000-000000000006', 'DIAMETER', NULL, NULL, 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'L6'),
  ('d2b1e00f-0000-0000-0000-000000000007', '00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00e-0000-0000-0000-000000000007', 'UNKNOWN', 31, 'cm', 'UNKNOWN', 'UNKNOWN', 'UNKNOWN', 'NOT_RECORDED', 'L7');
INSERT INTO inv.tree_measurement_reading (organization_id, property_id, detail_id, reading_index, reading_value, reading_unit) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00f-0000-0000-0000-000000000003', 1, 30.1, 'cm'),
  ('00000000-0000-0000-0000-0000000000a1', 'd2b1e000-0000-0000-0000-0000000000a1', 'd2b1e00f-0000-0000-0000-000000000003', 2, 304, 'mm');
COMMIT;
