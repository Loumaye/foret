-- 5D-D2c lot F2 : jeu de données SYNTHÉTIQUE pour le contrôle de bout en bout de l'orchestrateur de cubage (base jetable seulement).
-- Méthode FICTIVE v = d²/1000 (jamais un tarif), seuil, surfaces, diamètres et estimateur de TEST. Trois transactions successives :
-- la deuxième version de protocole de campagne est enregistrée APRÈS les premiers relevés, puis un arbre est ajouté au relevé de P3
-- (arbre ajouté tardivement, non bloqué par la base : limite acceptée, détection par le moteur).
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
INSERT INTO core.property (id, organization_id, name) VALUES ('f2e00000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété de test F2 (synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('f2e00001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'F2-P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('f2e00002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00001-0000-0000-0000-000000000001', 'UG-A'),
  ('f2e00002-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00001-0000-0000-0000-000000000001', 'UG-B');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, area_declared_ha, basis) VALUES
  ('f2e00003-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00002-0000-0000-0000-000000000001', 'f2e00001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', 'UG-A', 10, 'document'),
  ('f2e00003-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00002-0000-0000-0000-000000000002', 'f2e00001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', 'UG-B', 4, 'document');
INSERT INTO ref.inventory_protocol (id, organization_id, scope, code, label) VALUES ('f2e00004-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'F2_PROTO', 'Protocole de test F2');
UPDATE ref.inventory_protocol SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"f2"}' WHERE id = 'f2e00004-0000-0000-0000-000000000001';
INSERT INTO ref.inventory_protocol_version (id, protocol_id, organization_id, scope, code, version, documentation_status, measurement_mode, sampling_method,
                                            dbh_class_scheme_id, height_measurement, slope_correction, area_fraction_semantics) VALUES
  ('f2e00005-0000-0000-0000-000000000001', 'f2e00004-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'F2_PROTO', 1, 'documented', 'individual_tree', 'fixed_area_plot', NULL, 'none', 'horizontal_distances_measured', 'not_applicable');
UPDATE ref.inventory_protocol_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"f2"}' WHERE id = 'f2e00005-0000-0000-0000-000000000001';
INSERT INTO ref.inventory_measurement_profile (id, protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity,
    nominal_height_status, nominal_height_value, nominal_height_unit, rounding_rule, rounding_resolution_value, rounding_resolution_unit, rounding_tie_rule,
    category_selection, category_referential_id, category_basis, slope_correction_method, rights_status, commercial_use_assumed, rights_note, source_locator) VALUES
  ('f2e00006-0000-0000-0000-000000000001', 'f2e00005-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'F2_PROF', 1, 'Profil de test F2', 'DOCUMENTED', 'DIAMETER',
   'DECLARED', 130, 'cm', 'NONE', NULL, NULL, NULL, 'NONE_DECLARED', NULL, NULL, 'HORIZONTAL_DISTANCE_MEASURED', 'CREATED_FOR_APPLICATION', 'YES', 'Profil créé pour le test', 'Fiche de test');
INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, source_locator, origin) VALUES
  ('f2e00006-0000-0000-0000-000000000001', 17.5, 'DIAMETER', 'cm', 'GTE', 'ALL_STEMS', 'Fiche de test p. 1', 'EXPLICIT_SOURCE');
INSERT INTO ref.measurement_profile_instrument (profile_id, instrument_code, purpose, source_locator) VALUES ('f2e00006-0000-0000-0000-000000000001', 'CALIPER', 'DIAMETER', 'p. 1');
INSERT INTO ref.measurement_profile_borderline_rule (profile_id, borderline_meaning, rule_code, source_locator) VALUES ('f2e00006-0000-0000-0000-000000000001', 'FIXED_RADIUS_BOUNDARY', 'INCLUDED_AT_EQUALITY', 'p. 2');
UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"f2"}' WHERE id = 'f2e00006-0000-0000-0000-000000000001';
INSERT INTO ref.estimator_definition (id, organization_id, scope, code, version, label, definition) VALUES
  ('f2e00007-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'F2_RATIO', 1, 'Σy/Σsurface (test)',
   '{"kind":"area_weighted","weighting":"plot_area","emptyPlots":"include_as_zero","nEstimator":"ratio_estimator","gEstimator":"ratio_estimator","distributionEstimator":"ratio_estimator","standardError":"srs_between_plots","finitePopulationCorrection":{"applied":false},"stratification":{"kind":"none"}}');
UPDATE ref.estimator_definition SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"f2"}' WHERE id = 'f2e00007-0000-0000-0000-000000000001';
INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label) VALUES
  ('f2e00008-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'F2_CAMP', 'Campagne de test F2');
INSERT INTO inv.campaign_acquisition (organization_id, property_id, campaign_id, acquisition_kind, justification) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00008-0000-0000-0000-000000000001', 'FIELD_ACQUISITION', 'Mesures de test');
INSERT INTO inv.campaign_protocol_version (organization_id, property_id, campaign_id, sequence_no, measurement_profile_id) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00008-0000-0000-0000-000000000001', 1, 'f2e00006-0000-0000-0000-000000000001');
INSERT INTO inv.campaign_bark_choice (organization_id, property_id, campaign_id, bark_profile_id, reason)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00008-0000-0000-0000-000000000001', b.id, 'Profil IGN (test)' FROM ref.bark_profile b WHERE b.code = 'BARK_IGN' AND b.scope = 'platform';
INSERT INTO inv.import_batch (id, organization_id, property_id, campaign_id, source_description, parser_name, parser_version) VALUES
  ('f2e00009-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00008-0000-0000-0000-000000000001', 'Saisie de test F2', 'test', '1');
INSERT INTO inv.species_label (id, organization_id, label_as_written) VALUES ('f2e0000a-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'Chêne (test F2)');
INSERT INTO inv.species_label_interpretation (organization_id, species_label_id, aspect, species_code, status, basis, decided_by, decided_at, decision_note) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'f2e0000a-0000-0000-0000-000000000001', 'species', 'quercus_petraea', 'confirmed', 'human_decision', app.current_user_id(), now(), 'Chêne sessile confirmé (test)');
INSERT INTO inv.plot (id, organization_id, property_id, campaign_id)
  SELECT ('f2e0000b-0000-0000-0000-00000000000' || k)::uuid, '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00008-0000-0000-0000-000000000001' FROM generate_series(1, 3) k;
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, area_entered_ha, source_locator)
  SELECT ('f2e0000c-0000-0000-0000-00000000000' || k)::uuid, '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00008-0000-0000-0000-000000000001',
         ('f2e0000b-0000-0000-0000-00000000000' || k)::uuid, 1, 'f2e00009-0000-0000-0000-000000000001', 'f2e00005-0000-0000-0000-000000000001', 'plot_sheet', 0.05, 'Placette ' || k
    FROM generate_series(1, 3) k;
INSERT INTO inv.tree_measurement (id, organization_id, property_id, plot_revision_id, species_label_id, dbh_cm, dbh_measure_height_m, total_height_m, extra_variables, source_locator) VALUES
  ('f2e0000d-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e0000c-0000-0000-0000-000000000001', 'f2e0000a-0000-0000-0000-000000000001', 20, 1.3, NULL, '{}', 'A1'),
  ('f2e0000d-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e0000c-0000-0000-0000-000000000001', 'f2e0000a-0000-0000-0000-000000000001', 30, 1.3, NULL, '{}', 'A2'),
  ('f2e0000d-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e0000c-0000-0000-0000-000000000002', 'f2e0000a-0000-0000-0000-000000000001', 20, 1.3, NULL, '{}', 'B1'),
  ('f2e0000d-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e0000c-0000-0000-0000-000000000003', 'f2e0000a-0000-0000-0000-000000000001', 30, 1.3, NULL, '{}', 'C1');
-- Méthode FICTIVE (jamais un tarif), activée et qualifiée EXPÉRIMENTALE (simulation seulement).
INSERT INTO ref.volume_method_version (id, organization_id, scope, code, version, name, family, author_or_body, source_document, rights_status, diffusion_status, rights_note,
    scientific_status, scientific_note, species_scope, territorial_scope_kind, territorial_justification, inputs, validity_domain, volume_kind, volume_source_label,
    bark_convention, top_cut_kind, top_cut_value_cm, output_unit, content_kind, formula, tests) VALUES
  ('f2e0000e-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'F2_FICTIF', 1, 'Méthode FICTIVE v = d²/1000 (test) — jamais un tarif', 'ONE_ENTRY_TARIFF', 'Jeu de test',
   'FIXTURE-FICTIVE', 'OWN_DATA', 'INTERNAL_ONLY', 'Données de test', 'SOURCE_VERIFIED', 'Fictif', ARRAY['quercus_petraea'], 'NOT_RESTRICTED_BY_SOURCE', 'Test',
   '[{"name":"d","quantity":"DBH","unit":"cm"}]', '{"d":{"min":10,"max":80}}', 'BOIS_FORT_TIGE', 'Volume fictif (test)', 'OVER_BARK', 'DIAMETER', 7, 'm3', 'FORMULA',
   '{"fn":"div","args":[{"fn":"mul","args":[{"var":"d"},{"var":"d"}]},{"literal":1000}]}',
   '[{"inputs":{"d":20},"expected":0.4,"tolerance":0,"source":"calcul à la main"},{"inputs":{"d":30},"expected":0.9,"tolerance":0,"source":"calcul à la main"},{"inputs":{"d":40},"expected":1.6,"tolerance":0,"source":"calcul à la main"}]');
UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"f2"}' WHERE id = 'f2e0000e-0000-0000-0000-000000000001';
INSERT INTO ref.volume_method_qualification (method_version_id, organization_id, scientific_level, source_verified, volume_definition_complete, validity_domain_documented,
    numerical_checks_ok, provenance_rights_documented, note) VALUES
  ('f2e0000e-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'EXPERIMENTAL', false, false, false, false, false, 'Simulation de test');
INSERT INTO inv.volume_method_assignment (organization_id, property_id, campaign_id, scope_kind, method_version_id, parameters, reason) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00008-0000-0000-0000-000000000001', 'ALL_TREES', 'f2e0000e-0000-0000-0000-000000000001', '{}', 'Choix explicite de test');
INSERT INTO inv.plot_management_unit_assignment (organization_id, property_id, campaign_id, plot_id, management_unit_version_id, basis, reason)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00008-0000-0000-0000-000000000001', ('f2e0000b-0000-0000-0000-00000000000' || k)::uuid,
         CASE WHEN k < 3 THEN 'f2e00003-0000-0000-0000-000000000001' ELSE 'f2e00003-0000-0000-0000-000000000002' END::uuid, 'PLOT_DECISION', 'Rattachement de test'
    FROM generate_series(1, 3) k;
INSERT INTO inv.management_unit_area_validation (organization_id, property_id, management_unit_version_id, validated_area_ha, area_origin, reason) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00003-0000-0000-0000-000000000001', 10, 'DECLARED_IN_VERSION', 'Surface de l''UG A validée (test)');
COMMIT;

-- Deuxième transaction : changement de protocole de campagne (version 2, justifiée), APRÈS les premiers relevés.
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO inv.campaign_protocol_version (organization_id, property_id, campaign_id, sequence_no, measurement_profile_id, justification) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e00008-0000-0000-0000-000000000001', 2, 'f2e00006-0000-0000-0000-000000000001', 'Reprise de la campagne (test)');
COMMIT;

-- Troisième transaction : arbre ajouté au relevé existant de P3 après le changement (non bloqué par la base, décision 1).
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO inv.tree_measurement (id, organization_id, property_id, plot_revision_id, species_label_id, dbh_cm, dbh_measure_height_m, total_height_m, extra_variables, source_locator) VALUES
  ('f2e0000d-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', 'f2e00000-0000-0000-0000-0000000000a1', 'f2e0000c-0000-0000-0000-000000000003', 'f2e0000a-0000-0000-0000-000000000001', 20, 1.3, NULL, '{}', 'C2');
COMMIT;
