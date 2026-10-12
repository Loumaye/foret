-- Étape 4A — modèle d'inventaire (0010, 0011, 0012). Partie non spatiale, exécutable sans PostGIS.
-- S'exécute après les tests de l'étape 3 (ORG_A : propriété A1 30…a1, parcelle forestière 33…a1,
-- UG 34…a1 / 34…a2, parcelle cadastrale 32…a1 ; ORG_B : propriété B1 30…b1).
-- Données synthétiques uniquement ; les identifiants 4x… sont propres à ce fichier.
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

------------------------------------------------------------------------------
-- Préparation (alice, gestionnaire A) : référentiels d'organisation, campagne, placettes
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

INSERT INTO ref.dbh_class_scheme (id, organization_id, scope, code, version, label) VALUES
  ('41000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_GRID_10', 1, 'Grille 10-15-20 (test)'),
  ('41000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_GRID_5', 1, 'Grille 5-10 (test)');
INSERT INTO ref.dbh_class (id, scheme_id, label_as_written, sort_order) VALUES
  ('41000001-0000-0000-0000-000000000010', '41000000-0000-0000-0000-000000000001', '10', 1),
  ('41000001-0000-0000-0000-000000000015', '41000000-0000-0000-0000-000000000001', '15', 2),
  ('41000001-0000-0000-0000-000000000020', '41000000-0000-0000-0000-000000000001', '20', 3),
  ('41000002-0000-0000-0000-000000000005', '41000000-0000-0000-0000-000000000002', '5', 1),
  ('41000002-0000-0000-0000-000000000010', '41000000-0000-0000-0000-000000000002', '10', 2);
UPDATE ref.dbh_class_scheme SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"step4"}' WHERE id IN ('41000000-0000-0000-0000-000000000001', '41000000-0000-0000-0000-000000000002');

INSERT INTO ref.estimator_definition (id, organization_id, scope, code, version, label, definition) VALUES
  ('43000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_RATIO', 1, 'Σn/Σsurface (test)', '{"kind":"area_weighted","weighting":"plot_area","nEstimator":"ratio_estimator"}');
UPDATE ref.estimator_definition SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"step4"}' WHERE id = '43000000-0000-0000-0000-000000000001';

INSERT INTO ref.inventory_protocol (id, organization_id, scope, code, label) VALUES
  ('42000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_PROTO', 'Protocole de test');
UPDATE ref.inventory_protocol SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"step4"}' WHERE id = '42000000-0000-0000-0000-000000000001';
INSERT INTO ref.inventory_protocol_version (id, protocol_id, organization_id, scope, code, version, documentation_status, measurement_mode, sampling_method,
                                            dbh_class_scheme_id, height_measurement, slope_correction, area_fraction_semantics, historical_estimator_id) VALUES
  ('42000001-0000-0000-0000-000000000001', '42000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_PROTO', 1, 'inferred', 'class_tally', 'fixed_area_plot', '41000000-0000-0000-0000-000000000001', 'none', 'unknown', 'retained_fraction', '43000000-0000-0000-0000-000000000001'),
  ('42000001-0000-0000-0000-000000000002', '42000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_PROTO', 2, 'inferred', 'class_tally', 'fixed_area_plot', '41000000-0000-0000-0000-000000000002', 'none', 'unknown', 'retained_fraction', NULL),
  ('42000001-0000-0000-0000-000000000003', '42000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_PROTO', 3, 'documented', 'individual_tree', 'fixed_area_plot', NULL, 'all_trees', 'none', 'not_applicable', NULL),
  ('42000001-0000-0000-0000-000000000004', '42000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_PROTO', 4, 'unknown', 'class_tally', 'unknown', '41000000-0000-0000-0000-000000000001', 'unknown', 'unknown', 'unknown', NULL);
INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note) VALUES
  ('42000001-0000-0000-0000-000000000001', 'empty_cell_semantics', 'zero', 'Décision de test : cellule vide d''une colonne imprimée = 0');
UPDATE ref.inventory_protocol_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"step4"}'
 WHERE id IN ('42000001-0000-0000-0000-000000000001', '42000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000003');
-- La version 4 reste DRAFT.

INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES
  ('33000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '2');
INSERT INTO core.declared_stand_description (id, organization_id, property_id, source_attachment_id, type_code_as_written, label_as_written, declared_area_ha, description_text, page, locator) VALUES
  ('47000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', '3', 'Futaie adulte (test)', 6.34, 'Texte déclaré de test', 8, 'Type 3');
INSERT INTO core.declared_stand_value (organization_id, property_id, description_id, quantity_as_written, value, unit_as_written, qualifier, subject_as_written, page, locator, excerpt) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '47000000-0000-0000-0000-000000000001', '≈ 115 tiges/ha', 115, 'tiges/ha', 'approx', 'Chênes', 8, 'Type 3, ligne 1', '≈ 115 tiges/ha');

INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label, primary_protocol_version_id) VALUES
  ('44000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'T_CAMP', 'Campagne de test', '42000001-0000-0000-0000-000000000001');
INSERT INTO inv.import_batch (id, organization_id, property_id, campaign_id, source_description, parser_name, parser_version) VALUES
  ('44000001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'Lot de test (validé)', 'test', '1'),
  ('44000001-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'Lot de test (ouvert)', 'test', '1');
INSERT INTO inv.stratum (id, organization_id, property_id, campaign_id, label_as_written, protocol_version_id, source_locator, import_batch_id) VALUES
  ('44000002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'Feuille de test', '42000001-0000-0000-0000-000000000001', 'Feuille!A1', '44000001-0000-0000-0000-000000000001');
INSERT INTO inv.species_label (id, organization_id, label_as_written) VALUES
  ('46000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'Doulgas'),
  ('46000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'Douglas sec'),
  ('46000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'Chêne');
INSERT INTO inv.plot (id, organization_id, property_id, campaign_id) VALUES
  ('45000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001'),
  ('45000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001'),
  ('45000000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001');
-- Placette 1 : lot validé ensuite ; protocole v1 (grille 10) ; deux colonnes imprimées, un comptage.
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, stratum_id, protocol_version_id, protocol_basis,
                               field_sheet_number_as_written, area_entered_ha, source_locator) VALUES
  ('45000001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000001', 1, '44000001-0000-0000-0000-000000000001', '44000002-0000-0000-0000-000000000001', '42000001-0000-0000-0000-000000000001', 'stratum', 'N°1', 0.1, 'Feuille!A1:K28');
INSERT INTO inv.plot_column (organization_id, property_id, plot_revision_id, species_label_id, source_locator) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000001', '46000000-0000-0000-0000-000000000001', 'Feuille!B10'),
  ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000001', '46000000-0000-0000-0000-000000000002', 'Feuille!C10');
INSERT INTO inv.tally (organization_id, property_id, plot_revision_id, species_label_id, dbh_class_id, stem_count, source_locator) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000001', '46000000-0000-0000-0000-000000000001', '41000001-0000-0000-0000-000000000010', 3, 'Feuille!B12');
INSERT INTO inv.historical_value (organization_id, property_id, campaign_id, plot_id, metric_code, value, value_as_cached, formula, flags, source_locator, import_batch_id) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000001', 'plot_area_ha', 0.12, '0.12', NULL, '{}', 'Feuille!A9', '44000001-0000-0000-0000-000000000001');
-- Placette 2 : lot ouvert ; protocole v2 (grille 5). Placette 3 : lot ouvert ; protocole arbre par arbre.
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES
  ('45000001-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 1, '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000002', 'plot_sheet', 'Feuille2!A1'),
  ('45000001-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000003', 1, '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000003', 'plot_sheet', 'Arbres!A1');
INSERT INTO inv.plot_column (organization_id, property_id, plot_revision_id, species_label_id, source_locator) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000002', '46000000-0000-0000-0000-000000000003', 'Feuille2!B9');
UPDATE inv.import_batch SET status = 'committed', committed_at = now() WHERE id = '44000001-0000-0000-0000-000000000001';
COMMIT;

------------------------------------------------------------------------------
-- 0010 — référentiels : portée, versions figées, conventions de classes
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;

SELECT th.expect_error('RF01', 'L''application ne crée pas de référentiel de portée plateforme', $q$INSERT INTO ref.dbh_class_scheme (organization_id, scope, code, version, label) VALUES (NULL, 'platform', 'X', 1, 'x')$q$, '42501');
SELECT th.expect_error('RF03', 'Version créée directement ACTIVE refusée (création en DRAFT puis activation)', $q$INSERT INTO ref.dbh_class_scheme (organization_id, scope, code, version, label, status) VALUES ('00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'ACTIVE')$q$, '23514');
SELECT th.expect_error('RF04', 'Activation sans source refusée', $q$UPDATE ref.inventory_protocol_version SET status = 'ACTIVE' WHERE id = '42000001-0000-0000-0000-000000000004'$q$, '23514');
SELECT th.expect_value('RF05', 'Activation : content_hash calculé (64 hex) ; DRAFT : pas de hash', $q$SELECT (SELECT content_hash ~ '^[0-9a-f]{64}$' FROM ref.inventory_protocol_version WHERE id = '42000001-0000-0000-0000-000000000001') || '/' || (SELECT content_hash IS NULL FROM ref.inventory_protocol_version WHERE id = '42000001-0000-0000-0000-000000000004')$q$, 'true/true');
SELECT th.expect_error('RF06', 'Version ACTIVE figée : modification du contenu refusée', $q$UPDATE ref.inventory_protocol_version SET slope_correction = 'none' WHERE id = '42000001-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.expect_error('RF07', 'Version ACTIVE : suppression refusée', $q$DELETE FROM ref.inventory_protocol_version WHERE id = '42000001-0000-0000-0000-000000000002'$q$, '23514');
SELECT th.expect_error('RF08', 'Classe ajoutée à un schéma ACTIVE refusée', $q$INSERT INTO ref.dbh_class (scheme_id, label_as_written, sort_order) VALUES ('41000000-0000-0000-0000-000000000001', '25', 4)$q$, '23514');
SELECT th.expect_error('RF09', 'Décision ajoutée à une version de protocole ACTIVE refusée', $q$INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note) VALUES ('42000001-0000-0000-0000-000000000002', 'empty_cell_semantics', 'zero', 'x')$q$, '23514');
SELECT th.expect_value('RF10', 'Décision de version : auteur = utilisateur du contexte (alice)', $q$SELECT decided_by::text FROM ref.protocol_version_decision WHERE protocol_version_id = '42000001-0000-0000-0000-000000000001'$q$, '00000000-0000-0000-0000-0000000000a2');
SELECT th.expect_error('RF11', 'Mode class_tally sans schéma de classes refusé', $q$INSERT INTO ref.inventory_protocol_version (protocol_id, organization_id, scope, code, version, documentation_status, measurement_mode, sampling_method, height_measurement, slope_correction, area_fraction_semantics) VALUES ('42000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_PROTO', 9, 'unknown', 'class_tally', 'unknown', 'unknown', 'unknown', 'unknown')$q$, '23514');
SELECT th.expect_value('RF12', 'ACTIVE → ARCHIVED permis', $q$WITH u AS (UPDATE ref.estimator_definition SET status = 'ARCHIVED' WHERE id = '43000000-0000-0000-0000-000000000001' RETURNING status, archived_at IS NOT NULL AS a) SELECT status || '/' || a FROM u$q$, 'ARCHIVED/true');
ROLLBACK;

-- Tarif : une version ACTIVE exige au moins un test de référence.
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO ref.volume_tariff (id, organization_id, scope, code, label) VALUES ('4b000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_TAR', 'Tarif de test');
INSERT INTO ref.volume_tariff_version (id, tariff_id, organization_id, scope, code, version, required_inputs, formula, output_unit, volume_kind, validity_domain, species_scope, geographic_scope) VALUES
  ('4b000001-0000-0000-0000-000000000001', '4b000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_TAR', 1, '[{"name":"d"}]', '{"op":"const","value":1}', 'm3', 'bole', '{}', ARRAY['quercus_petraea'], '{"kind":"national"}');
SELECT th.expect_error('RF13', 'Tarif ACTIVE sans test de référence refusé', $q$UPDATE ref.volume_tariff_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"x"}' WHERE id = '4b000001-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.expect_error('RF13b', 'Tarif portant une essence absente du référentiel refusé', $q$INSERT INTO ref.volume_tariff_version (tariff_id, organization_id, scope, code, version, required_inputs, formula, output_unit, volume_kind, validity_domain, species_scope, geographic_scope) VALUES ('4b000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_TAR', 2, '[{"name":"d"}]', '{}', 'm3', 'bole', '{}', ARRAY['essence_inventee'], '{"kind":"national"}')$q$, '23503');
ROLLBACK;

-- Contrainte de portée vérifiée en base (propriétaire, sans RLS).
BEGIN;
SET LOCAL ROLE foret_owner;
SELECT th.expect_error('RF02', 'Portée « organization » sans organisation refusée par la contrainte', $q$INSERT INTO ref.dbh_class_scheme (organization_id, scope, code, version, label) VALUES (NULL, 'organization', 'X', 1, 'x')$q$, '23514');
SELECT th.expect_error('RF02b', 'Portée « platform » avec organisation refusée par la contrainte', $q$INSERT INTO ref.dbh_class_scheme (organization_id, scope, code, version, label) VALUES ('00000000-0000-0000-0000-0000000000a1', 'platform', 'X', 1, 'x')$q$, '23514');
ROLLBACK;

-- Conventions de classes : décision humaine, complétude, ordre, diamètre représentatif dans les bornes.
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO ref.dbh_class_convention (id, scheme_id, organization_id, scope, code, version, representative_rule, rule_description, source_ref) VALUES
  ('41100000-0000-0000-0000-000000000001', '41000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_CONV', 1, 'class_midpoint', 'Classe centrée de 5 cm (test)', '{"kind":"fixture_synthetic","ref":"step4"}');
INSERT INTO ref.dbh_class_convention_value (convention_id, dbh_class_id, min_cm, max_cm, representative_dbh_cm) VALUES
  ('41100000-0000-0000-0000-000000000001', '41000001-0000-0000-0000-000000000010', 7.5, 12.5, 10),
  ('41100000-0000-0000-0000-000000000001', '41000001-0000-0000-0000-000000000015', 12.5, 17.5, 15);
SELECT th.expect_error('RF14', 'Diamètre représentatif hors des bornes de sa classe refusé', $q$INSERT INTO ref.dbh_class_convention_value (convention_id, dbh_class_id, min_cm, max_cm, representative_dbh_cm) VALUES ('41100000-0000-0000-0000-000000000001', '41000001-0000-0000-0000-000000000020', 17.5, 22.5, 25)$q$, '23514');
SELECT th.expect_error('RF15', 'Classe d''un autre schéma dans la convention refusée', $q$INSERT INTO ref.dbh_class_convention_value (convention_id, dbh_class_id, min_cm, max_cm, representative_dbh_cm) VALUES ('41100000-0000-0000-0000-000000000001', '41000002-0000-0000-0000-000000000005', 2.5, 7.5, 5)$q$, '23514');
SELECT th.expect_error('RF16', 'Convention incomplète (classe 20 sans valeur) : activation refusée', $q$UPDATE ref.dbh_class_convention SET status = 'ACTIVE', validation_note = 'validée' WHERE id = '41100000-0000-0000-0000-000000000001'$q$, '23514');
INSERT INTO ref.dbh_class_convention_value (convention_id, dbh_class_id, min_cm, max_cm, representative_dbh_cm) VALUES
  ('41100000-0000-0000-0000-000000000001', '41000001-0000-0000-0000-000000000020', 17, 22.5, 20);
SELECT th.expect_error('RF17', 'Bornes chevauchantes (15 : 12,5–17,5 ; 20 : 17–22,5) : activation refusée', $q$UPDATE ref.dbh_class_convention SET status = 'ACTIVE', validation_note = 'validée' WHERE id = '41100000-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.expect_error('RF18', 'Activation sans note de validation humaine refusée', $q$UPDATE ref.dbh_class_convention SET status = 'ACTIVE' WHERE id = '41100000-0000-0000-0000-000000000001'$q$, '23514');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO ref.dbh_class_convention (id, scheme_id, organization_id, scope, code, version, representative_rule, rule_description, source_ref) VALUES
  ('41100000-0000-0000-0000-000000000002', '41000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_CONV_OK', 1, 'class_midpoint', 'Classe centrée de 5 cm (test)', '{"kind":"fixture_synthetic","ref":"step4"}');
INSERT INTO ref.dbh_class_convention_value (convention_id, dbh_class_id, min_cm, max_cm, representative_dbh_cm) VALUES
  ('41100000-0000-0000-0000-000000000002', '41000001-0000-0000-0000-000000000010', 7.5, 12.5, 10),
  ('41100000-0000-0000-0000-000000000002', '41000001-0000-0000-0000-000000000015', 12.5, 17.5, 15),
  ('41100000-0000-0000-0000-000000000002', '41000001-0000-0000-0000-000000000020', 17.5, NULL, 20);
SELECT th.expect_value('RF19', 'Convention complète validée : ACTIVE, validée par alice, hash présent',
  $q$WITH u AS (UPDATE ref.dbh_class_convention SET status = 'ACTIVE', validation_note = 'Convention confirmée (test)' WHERE id = '41100000-0000-0000-0000-000000000002' RETURNING status, validated_by, content_hash) SELECT status || '/' || validated_by || '/' || (content_hash ~ '^[0-9a-f]{64}$') FROM u$q$,
  'ACTIVE/00000000-0000-0000-0000-0000000000a2/true');
COMMIT;

-- Isolement et portée : B ne voit pas les référentiels de A, ni ne peut les utiliser.
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('RF20', 'B ne voit aucun référentiel d''organisation de A', $q$SELECT (SELECT count(*) FROM ref.dbh_class_scheme) + (SELECT count(*) FROM ref.dbh_class) + (SELECT count(*) FROM ref.inventory_protocol_version) + (SELECT count(*) FROM ref.dbh_class_convention)$q$, '0');
SELECT th.expect_error('RF21', 'B ne peut pas utiliser le protocole de A pour sa campagne', $q$INSERT INTO inv.inventory_campaign (organization_id, property_id, code, label, primary_protocol_version_id) VALUES ('00000000-0000-0000-0000-0000000000b1', '30000000-0000-0000-0000-0000000000b1', 'X', 'x', '42000001-0000-0000-0000-000000000001')$q$, '23503');
ROLLBACK;

-- Portée plateforme : écrite par foret_owner, visible de toutes les organisations.
BEGIN;
SET LOCAL ROLE foret_owner;
INSERT INTO ref.hdom_definition (id, organization_id, scope, code, version, label, rule) VALUES
  ('48000000-0000-0000-0000-000000000001', NULL, 'platform', 'T_HDOM_PLATFORM', 1, 'Hdom de test (plateforme)', '{"kind":"largest_n_per_ha"}');
UPDATE ref.hdom_definition SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"step4"}' WHERE id = '48000000-0000-0000-0000-000000000001';
COMMIT;
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('RF22', 'Un référentiel plateforme est visible de B', $q$SELECT count(*)::text FROM ref.hdom_definition WHERE id = '48000000-0000-0000-0000-000000000001'$q$, '1');
SELECT th.expect_value('RF23', 'Un référentiel plateforme n''est pas modifiable par l''application (aucune ligne atteinte)', $q$WITH u AS (UPDATE ref.hdom_definition SET status = 'ARCHIVED' WHERE id = '48000000-0000-0000-0000-000000000001' RETURNING 1) SELECT count(*)::text FROM u$q$, '0');
ROLLBACK;

------------------------------------------------------------------------------
-- 0011 — placettes, révisions, comptages, arbres
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;

SELECT th.expect_error('IN01', 'Placette rattachée à une version de protocole DRAFT refusée', $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 2, '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000004', 'plot_sheet', 'x')$q$, '23514');
SELECT th.expect_error('IN02', 'Comptage dans une classe absente du schéma du protocole de la placette (grille 5 vs classe 15) refusé', $q$INSERT INTO inv.tally (organization_id, property_id, plot_revision_id, species_label_id, dbh_class_id, stem_count, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000002', '46000000-0000-0000-0000-000000000003', '41000001-0000-0000-0000-000000000015', 1, 'x')$q$, '23514');
SELECT th.expect_value('IN03', 'Même libellé de classe « 10 » accepté dans la grille 5 de la placette 2 (protocole par placette)', $q$WITH i AS (INSERT INTO inv.tally (organization_id, property_id, plot_revision_id, species_label_id, dbh_class_id, stem_count, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000002', '46000000-0000-0000-0000-000000000003', '41000002-0000-0000-0000-000000000010', 4, 'Feuille2!B11') RETURNING stem_count) SELECT stem_count::text FROM i$q$, '4');
SELECT th.expect_error('IN04', 'Comptage dans une colonne non imprimée sur la fiche refusé', $q$INSERT INTO inv.tally (organization_id, property_id, plot_revision_id, species_label_id, dbh_class_id, stem_count, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000002', '46000000-0000-0000-0000-000000000001', '41000002-0000-0000-0000-000000000005', 1, 'x')$q$, '23503');
SELECT th.expect_error('IN05', 'Comptage négatif refusé', $q$INSERT INTO inv.tally (organization_id, property_id, plot_revision_id, species_label_id, dbh_class_id, stem_count, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000002', '46000000-0000-0000-0000-000000000003', '41000002-0000-0000-0000-000000000005', -1, 'x')$q$, '23514');
SELECT th.expect_error('IN06', 'Mesure arbre par arbre sur une placette en mode class_tally refusée (aucun faux arbre)', $q$INSERT INTO inv.tree_measurement (organization_id, property_id, plot_revision_id, species_label_id, dbh_cm, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000002', '46000000-0000-0000-0000-000000000003', 12.3, 'x')$q$, '23514');
SELECT th.expect_value('IN07', 'Mesure arbre par arbre complète acceptée en mode individual_tree',
  $q$WITH i AS (INSERT INTO inv.tree_measurement (organization_id, property_id, plot_revision_id, species_label_id, tree_ref_as_written, dbh_cm, dbh_measure_height_m, total_height_m, state_as_written, quality_as_written, distance_m, azimuth_value, azimuth_unit, extra_variables, source_locator)
    VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000003', '46000000-0000-0000-0000-000000000003', 'A12', 34.5, 1.30, 24.8, 'vivant', 'B', 7.25, 215, 'gon', '{"ecorce_mm": 12}', 'Arbres!B2') RETURNING dbh_cm, azimuth_unit) SELECT dbh_cm || '/' || azimuth_unit FROM i$q$, '34.50/gon');
SELECT th.expect_error('IN08', 'Colonne de fiche de comptage sur une placette en mode individual_tree refusée', $q$INSERT INTO inv.plot_column (organization_id, property_id, plot_revision_id, species_label_id, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000003', '46000000-0000-0000-0000-000000000003', 'x')$q$, '23514');
SELECT th.expect_error('IN09', 'Arbre sans aucune mesure refusé', $q$INSERT INTO inv.tree_measurement (organization_id, property_id, plot_revision_id, species_label_id, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000003', '46000000-0000-0000-0000-000000000003', 'x')$q$, '23514');
SELECT th.expect_error('IN10', 'Azimut en degrés ≥ 360 refusé', $q$INSERT INTO inv.tree_measurement (organization_id, property_id, plot_revision_id, species_label_id, dbh_cm, azimuth_value, azimuth_unit, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000003', '46000000-0000-0000-0000-000000000003', 20, 365, 'deg', 'x')$q$, '23514');
SELECT th.expect_error('IN11', 'Brut immuable : modification d''un comptage refusée', $q$UPDATE inv.tally SET stem_count = 5 WHERE plot_revision_id = '45000001-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('IN12', 'Brut immuable : suppression d''une révision refusée', $q$DELETE FROM inv.plot_revision WHERE id = '45000001-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('IN13', 'Brut immuable : modification d''une valeur historique refusée', $q$UPDATE inv.historical_value SET value = 0.1$q$, '42501');
SELECT th.expect_error('IN14', 'Ligne ajoutée à un lot validé refusée', $q$INSERT INTO inv.plot_column (organization_id, property_id, plot_revision_id, species_label_id, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000001-0000-0000-0000-000000000001', '46000000-0000-0000-0000-000000000003', 'x')$q$, '23514');
SELECT th.expect_error('IN15', 'Lot validé figé (retour à in_progress refusé)', $q$UPDATE inv.import_batch SET status = 'in_progress', committed_at = NULL WHERE id = '44000001-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('IN16', 'Protocole incohérent avec la strate citée comme source refusé', $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, stratum_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 2, '45000001-0000-0000-0000-000000000002', 'test', '44000001-0000-0000-0000-000000000002', '44000002-0000-0000-0000-000000000001', '42000001-0000-0000-0000-000000000002', 'stratum', 'x')$q$, '23514');
SELECT th.expect_error('IN17', 'Position déclarée connue sans géométrie refusée', $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, protocol_version_id, protocol_basis, position_status, position_source, position_method, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 2, '45000001-0000-0000-0000-000000000002', 'test', '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000002', 'plot_sheet', 'measured', 'GPS', 'test', 'x')$q$, '23514');
ROLLBACK;

-- Révisions : remplacement d'une révision par une autre, révision active non ambiguë.
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_error('IN18', 'Révision 2 sans motif refusée', $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 2, '45000001-0000-0000-0000-000000000002', '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000002', 'plot_sheet', 'x')$q$, '23514');
SELECT th.expect_error('IN19', 'Révision remplaçant celle d''une autre placette refusée', $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 2, '45000001-0000-0000-0000-000000000003', 'test', '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000002', 'plot_sheet', 'x')$q$, '23514');
SELECT th.expect_error('IN20', 'Deuxième révision 1 pour la même placette refusée', $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 1, '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000002', 'plot_sheet', 'x')$q$, '23505');
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES
  ('45000001-0000-0000-0000-000000000022', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 2, '45000001-0000-0000-0000-000000000002', 'Correction de saisie (test)', '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000002', 'plot_sheet', 'Feuille2bis!A1');
SELECT th.expect_value('IN21', 'Révision 2 active, révision 1 conservée', $q$SELECT (SELECT string_agg(revision_no::text, ',') FROM inv.plot_active_revision WHERE plot_id = '45000000-0000-0000-0000-000000000002') || '/' || (SELECT count(*) FROM inv.plot_revision WHERE plot_id = '45000000-0000-0000-0000-000000000002')$q$, '2/2');
SELECT th.expect_error('IN22', 'Branche : une seconde révision remplaçant la même révision refusée', $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', 2, '45000001-0000-0000-0000-000000000002', 'test', '44000001-0000-0000-0000-000000000002', '42000001-0000-0000-0000-000000000002', 'plot_sheet', 'x')$q$, '23505');
SELECT th.expect_value('IN23', 'Exactement une révision active par placette', $q$SELECT count(*)::text FROM (SELECT plot_id FROM inv.plot_active_revision GROUP BY plot_id HAVING count(*) <> 1) t$q$, '0');
ROLLBACK;

------------------------------------------------------------------------------
-- Groupes d'affectation, interprétations, décisions
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;

SELECT th.expect_value('AS01', 'Hypothèse ambiguë « parcelle forestière 1 ou 2 » : un groupe, deux cibles',
  $q$WITH g AS (INSERT INTO inv.assignment_group (id, organization_id, property_id, plot_id, level, status, basis, rule_code, import_batch_id) VALUES ('49000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'ambiguous', 'deduced', 'CADASTRE_X_STAND_TYPE', '44000001-0000-0000-0000-000000000002') RETURNING id, organization_id, property_id),
        t AS (INSERT INTO inv.assignment_target (organization_id, property_id, group_id, forest_parcel_id) SELECT organization_id, property_id, id, x FROM g, unnest(ARRAY['33000000-0000-0000-0000-0000000000a1', '33000000-0000-0000-0000-0000000000a3']::uuid[]) x RETURNING 1)
   SELECT count(*)::text FROM t$q$, '2');
SELECT th.expect_error('AS02', 'Hypothèse ambiguë avec une seule cible refusée',
  $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'ambiguous', 'deduced') RETURNING id, organization_id, property_id)
   INSERT INTO inv.assignment_target (organization_id, property_id, group_id, forest_parcel_id) SELECT organization_id, property_id, id, '33000000-0000-0000-0000-0000000000a1' FROM g$q$, '23514');
SELECT th.expect_error('AS03', 'Candidat avec deux cibles refusé',
  $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'candidate', 'deduced') RETURNING id, organization_id, property_id)
   INSERT INTO inv.assignment_target (organization_id, property_id, group_id, forest_parcel_id) SELECT organization_id, property_id, id, x FROM g, unnest(ARRAY['33000000-0000-0000-0000-0000000000a1', '33000000-0000-0000-0000-0000000000a3']::uuid[]) x$q$, '23514');
SELECT th.expect_error('AS04', 'Statut « unknown » avec une cible refusé',
  $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'cadastral_parcel', 'unknown', 'written_on_sheet') RETURNING id, organization_id, property_id)
   INSERT INTO inv.assignment_target (organization_id, property_id, group_id, cadastral_parcel_id) SELECT organization_id, property_id, id, '32000000-0000-0000-0000-0000000000a1' FROM g$q$, '23514');
SELECT th.expect_value('AS05', 'Statut « unknown » sans cible accepté', $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis, import_batch_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'cadastral_parcel', 'unknown', 'written_on_sheet', '44000001-0000-0000-0000-000000000002') RETURNING status) SELECT status FROM g$q$, 'unknown');
SELECT th.expect_error('AS06', 'Cible d''un autre niveau que le groupe refusée (UG dans un groupe « parcelle forestière »)',
  $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'candidate', 'deduced') RETURNING id, organization_id, property_id)
   INSERT INTO inv.assignment_target (organization_id, property_id, group_id, management_unit_id) SELECT organization_id, property_id, id, '34000000-0000-0000-0000-0000000000a1' FROM g$q$, '23514');
SELECT th.expect_value('AS07', 'Deux hypothèses candidates contradictoires (strate → type déclaré) coexistent',
  $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, stratum_id, level, status, basis, import_batch_id) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000002-0000-0000-0000-000000000001', 'declared_stand', 'candidate', 'deduced', '44000001-0000-0000-0000-000000000002' FROM generate_series(1, 2) RETURNING id, organization_id, property_id),
        t AS (INSERT INTO inv.assignment_target (organization_id, property_id, group_id, declared_stand_description_id) SELECT organization_id, property_id, id, '47000000-0000-0000-0000-000000000001' FROM g RETURNING 1)
   SELECT count(*)::text FROM t$q$, '2');
SELECT th.expect_error('AS08', 'Un import ne crée jamais de rattachement confirmé',
  $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis, decision_note, import_batch_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'confirmed', 'human_decision', 'x', '44000001-0000-0000-0000-000000000002') RETURNING id, organization_id, property_id)
   INSERT INTO inv.assignment_target (organization_id, property_id, group_id, forest_parcel_id) SELECT organization_id, property_id, id, '33000000-0000-0000-0000-0000000000a1' FROM g$q$, '23514');
SELECT th.expect_error('AS09', 'Confirmation sans note refusée',
  $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'confirmed', 'human_decision') RETURNING id, organization_id, property_id)
   INSERT INTO inv.assignment_target (organization_id, property_id, group_id, forest_parcel_id) SELECT organization_id, property_id, id, '33000000-0000-0000-0000-0000000000a1' FROM g$q$, '23514');
SELECT th.expect_value('AS10', 'Confirmation humaine : auteur imposé (alice même si un autre est fourni), une cible',
  $q$WITH g AS (INSERT INTO inv.assignment_group (id, organization_id, property_id, plot_id, level, status, basis, decision_note, decided_by) VALUES ('49000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'confirmed', 'human_decision', 'Vérifié sur le terrain (test)', '00000000-0000-0000-0000-0000000000a3') RETURNING id, organization_id, property_id, decided_by),
        t AS (INSERT INTO inv.assignment_target (organization_id, property_id, group_id, forest_parcel_id) SELECT organization_id, property_id, id, '33000000-0000-0000-0000-0000000000a1' FROM g RETURNING 1)
   SELECT decided_by::text FROM g, t$q$, '00000000-0000-0000-0000-0000000000a2');
SELECT th.expect_value('AS11', 'La confirmation clôt l''hypothèse ambiguë (conservée, superseded_at renseigné)', $q$SELECT (superseded_at IS NOT NULL)::text FROM inv.assignment_group WHERE id = '49000000-0000-0000-0000-000000000001'$q$, 'true');
SELECT th.expect_error('AS12', 'Seconde confirmation active pour la même placette et le même niveau refusée',
  $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis, decision_note) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'forest_parcel', 'confirmed', 'human_decision', 'x') RETURNING id, organization_id, property_id)
   INSERT INTO inv.assignment_target (organization_id, property_id, group_id, forest_parcel_id) SELECT organization_id, property_id, id, '33000000-0000-0000-0000-0000000000a3' FROM g$q$, '23505');
SELECT th.expect_error('AS13', 'Groupe figé : changement de statut refusé', $q$UPDATE inv.assignment_group SET status = 'candidate' WHERE id = '49000000-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('AS14', 'Groupe rattaché à la fois à une placette et à une strate refusé', $q$INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, stratum_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', '44000002-0000-0000-0000-000000000001', 'forest_parcel', 'unknown', 'deduced')$q$, '23514');

SELECT th.expect_value('SL01', '« Douglas sec » : deux interprétations candidates séparées (essence, état)',
  $q$WITH i AS (INSERT INTO inv.species_label_interpretation (organization_id, species_label_id, aspect, species_code, stem_state, status, basis) VALUES
     ('00000000-0000-0000-0000-0000000000a1', '46000000-0000-0000-0000-000000000002', 'species', 'pseudotsuga_menziesii', NULL, 'candidate', 'deduced'),
     ('00000000-0000-0000-0000-0000000000a1', '46000000-0000-0000-0000-000000000002', 'stem_state', NULL, 'dead_standing', 'candidate', 'deduced') RETURNING aspect) SELECT string_agg(aspect, ',' ORDER BY aspect) FROM i$q$, 'species,stem_state');
SELECT th.expect_error('SL02', 'Interprétation « essence » portant un état refusée', $q$INSERT INTO inv.species_label_interpretation (organization_id, species_label_id, aspect, species_code, stem_state, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '46000000-0000-0000-0000-000000000002', 'species', 'pseudotsuga_menziesii', 'dead_standing', 'candidate', 'deduced')$q$, '23514');
SELECT th.expect_error('SL03', 'Interprétation confirmée sans décision humaine refusée', $q$INSERT INTO inv.species_label_interpretation (organization_id, species_label_id, aspect, species_code, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '46000000-0000-0000-0000-000000000001', 'species', 'pseudotsuga_menziesii', 'confirmed', 'deduced')$q$, '23514');
SELECT th.expect_error('SL04', 'Essence absente du référentiel refusée', $q$INSERT INTO inv.species_label_interpretation (organization_id, species_label_id, aspect, species_code, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '46000000-0000-0000-0000-000000000001', 'species', 'genre_inconnu', 'candidate', 'deduced')$q$, '23503');
SELECT th.expect_error('SL05', 'Libellé brut immuable', $q$UPDATE inv.species_label SET label_as_written = 'Douglas' WHERE id = '46000000-0000-0000-0000-000000000001'$q$, '42501');

SELECT th.expect_value('PD01', 'Exclusion d''une placette : décision humaine, auteur imposé', $q$WITH d AS (INSERT INTO inv.plot_calculation_decision (organization_id, property_id, plot_id, decision, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000001', 'exclude', 'Résultats à déduire (test)') RETURNING decided_by) SELECT decided_by::text FROM d$q$, '00000000-0000-0000-0000-0000000000a2');
SELECT th.expect_error('PD02', 'Deux décisions actives pour la même placette refusées', $q$INSERT INTO inv.plot_calculation_decision (organization_id, property_id, plot_id, decision, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000001', 'include', 'x')$q$, '23505');

SELECT th.expect_error('HV01', 'Valeur historique à la fois placette et strate refusée', $q$INSERT INTO inv.historical_value (organization_id, property_id, campaign_id, plot_id, stratum_id, metric_code, value, source_locator, import_batch_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '45000000-0000-0000-0000-000000000002', '44000002-0000-0000-0000-000000000001', 'stem_count', 1, 'x', '44000001-0000-0000-0000-000000000002')$q$, '23514');
SELECT th.expect_value('DS01', 'Description déclarée et chiffre cité conservés tels qu''écrits (qualifié « approx »)', $q$SELECT d.label_as_written || ' | ' || v.quantity_as_written || ' | ' || v.qualifier FROM core.declared_stand_description d JOIN core.declared_stand_value v ON v.description_id = d.id WHERE d.id = '47000000-0000-0000-0000-000000000001'$q$, 'Futaie adulte (test) | ≈ 115 tiges/ha | approx');
ROLLBACK;

------------------------------------------------------------------------------
-- 0012 — exécutions, résultats, incertitude, garde-fous de calcul
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO inv.computation_run (id, organization_id, property_id, campaign_id, engine_version, hash_spec_version, inputs_canonical, inputs_hash, provenance_snapshot, requested) VALUES
  ('4a000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'test-1', 'inputs-v1',
   '{"spec":"inputs-v1","plots":[]}', encode(sha256(convert_to('{"spec":"inputs-v1","plots":[]}', 'UTF8')), 'hex'), '{"decisions":[]}', '{"metrics":["n_ha"]}');

SELECT th.expect_error('CR01', 'Exécution dont le hash ne correspond pas au document canonique refusée', $q$INSERT INTO inv.computation_run (organization_id, property_id, campaign_id, engine_version, hash_spec_version, inputs_canonical, inputs_hash, provenance_snapshot, requested) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'test-1', 'inputs-v1', '{"spec":"inputs-v1"}', repeat('0', 64), '{}', '{}')$q$, '23514');
SELECT th.expect_value('CR02', 'Hash vérifié en base : SHA-256 du document canonique', $q$SELECT inputs_hash FROM inv.computation_run WHERE id = '4a000000-0000-0000-0000-000000000001'$q$, encode(sha256(convert_to('{"spec":"inputs-v1","plots":[]}', 'UTF8')), 'hex'));
SELECT th.expect_error('CR03', 'Exécution immuable', $q$UPDATE inv.computation_run SET engine_version = 'x'$q$, '42501');
SELECT th.expect_error('CR04', 'Exécution utilisant une convention de classes non ACTIVE refusée (aucune n''existe en DRAFT : identifiant inconnu)', $q$INSERT INTO inv.computation_run (organization_id, property_id, campaign_id, engine_version, hash_spec_version, inputs_canonical, inputs_hash, provenance_snapshot, requested, dbh_class_convention_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'test-1', 'inputs-v1', '{"spec":"inputs-v1"}', encode(sha256(convert_to('{"spec":"inputs-v1"}', 'UTF8')), 'hex'), '{}', '{}', '41000000-0000-0000-0000-000000000099')$q$, '23503');
SELECT th.expect_error('CR05', 'G/ha calculé sans convention de classes ACTIVE refusé (DBH_CLASS_CONVENTION_NOT_VALIDATED)', $q$INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, metric_code, status, value, unit, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '45000001-0000-0000-0000-000000000001', 'g_ha', 'COMPUTED', 1.2, 'm2_ha', 'class_representative_dbh', '[]')$q$, '23514');
SELECT th.expect_value('CR06', 'G/ha NOT_COMPUTABLE avec motif accepté', $q$WITH r AS (INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, metric_code, status, reason_code, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '45000001-0000-0000-0000-000000000001', 'g_ha', 'NOT_COMPUTABLE', 'DBH_CLASS_CONVENTION_NOT_VALIDATED', 'class_representative_dbh', '[]') RETURNING status || '/' || reason_code AS x) SELECT x FROM r$q$, 'NOT_COMPUTABLE/DBH_CLASS_CONVENTION_NOT_VALIDATED');
SELECT th.expect_error('CR07', 'Hdom calculée sans définition refusée', $q$INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, value, unit, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'hdom', 'COMPUTED', 24, 'm', 'x', '[]')$q$, '23514');
SELECT th.expect_error('CR08', 'Volume calculé sans tarif refusé', $q$INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, value, unit, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'v_ha', 'COMPUTED', 250, 'm3_ha', 'x', '[]')$q$, '23514');
SELECT th.expect_error('CR09', 'Résultat COMPUTED sans valeur refusé', $q$INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, unit, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'n_ha', 'COMPUTED', 'stems_ha', 'x', '[]')$q$, '23514');
SELECT th.expect_error('CR10', 'Résultat NOT_COMPUTABLE sans motif refusé', $q$INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'n_ha', 'NOT_COMPUTABLE', 'x', '[]')$q$, '23514');
SELECT th.expect_value('CR11', 'Incertitude conservée : erreur-type, intervalle, méthode, paramètres',
  $q$WITH r AS (INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, stratum_id, metric_code, estimator_id, status, value, unit, method_code, input_provenance, uncertainty_status, standard_error, ci_lower, ci_upper, ci_level, uncertainty_method, uncertainty_parameters, n_plots,
                                               coverage_policy, coverage_status, plots_expected, plots_used, plots_unusable, plots_excluded, coverage_details)
     VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '44000002-0000-0000-0000-000000000001', 'n_ha', NULL, 'COMPUTED', 350, 'stems_ha', 'ratio_sum_n_over_sum_area', '[]', 'computed', 25.5, 300, 400, 0.95, 'srs_between_plots', '{"df": 4}', 5,
             'strict', 'complete', 5, 5, 0, 0, '[]')
     RETURNING standard_error || '/' || ci_lower || '-' || ci_upper || '@' || ci_level || '/' || uncertainty_method || '/' || n_plots AS x) SELECT x FROM r$q$, '25.5/300-400@0.95/srs_between_plots/5');
SELECT th.expect_error('CR12', 'Incertitude sur un résultat NOT_COMPUTABLE refusée', $q$INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, reason_code, method_code, input_provenance, uncertainty_status, standard_error, uncertainty_method) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'n_ha', 'NOT_COMPUTABLE', 'X', 'x', '[]', 'computed', 1, 'srs')$q$, '23514');
SELECT th.expect_error('CR13', 'Intervalle inversé refusé', $q$INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, value, unit, method_code, input_provenance, uncertainty_status, ci_lower, ci_upper, ci_level, uncertainty_method) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'n_ha', 'COMPUTED', 350, 'stems_ha', 'x', '[]', 'computed', 400, 300, 0.95, 'srs')$q$, '23514');
SELECT th.expect_error('CR14', 'Incertitude « computed » sans méthode refusée', $q$INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, metric_code, status, value, unit, method_code, input_provenance, uncertainty_status, standard_error) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', 'n_ha', 'COMPUTED', 350, 'stems_ha', 'x', '[]', 'computed', 25)$q$, '23514');
SELECT th.expect_error('CR15', 'Résultat à la fois placette et strate refusé', $q$INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, stratum_id, metric_code, status, value, unit, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '45000001-0000-0000-0000-000000000001', '44000002-0000-0000-0000-000000000001', 'n_ha', 'COMPUTED', 1, 'stems_ha', 'x', '[]')$q$, '23514');
SELECT th.expect_value('CR16', 'Surface effective de placette : résultat avec méthode et provenance ; comparaison historique sans verdict',
  $q$WITH r AS (INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, metric_code, status, value, unit, method_code, input_provenance) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', '4a000000-0000-0000-0000-000000000001', '45000001-0000-0000-0000-000000000001', 'area', 'COMPUTED', 0.1, 'ha', 'area_entered', '{"cells":["Feuille!A9"]}') RETURNING 1)
   SELECT count(*)::text FROM r$q$, '1');
SELECT th.expect_value('CR17', 'Vue de comparaison : Excel 0,12 / recalculé 0,1 / écart −0,02', $q$SELECT historical_value || '/' || result_value || '/' || difference FROM inv.historical_comparison WHERE plot_id = '45000000-0000-0000-0000-000000000001' AND result_metric = 'area'$q$, '0.12/0.1/-0.02');
SELECT th.expect_error('CR18', 'Résultat immuable', $q$UPDATE inv.computation_result SET value = 2 WHERE metric_code = 'area'$q$, '42501');
SELECT th.expect_error('CR19', 'Validation portant à la fois sur un résultat et une exécution refusée', $q$INSERT INTO inv.result_validation (organization_id, property_id, result_id, run_id, decision, note) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', id, run_id, 'validated', 'x' FROM inv.computation_result WHERE metric_code = 'area'$q$, '23514');
SELECT th.expect_value('CR20', 'Validation humaine d''une exécution : auteur imposé', $q$WITH v AS (INSERT INTO inv.result_validation (organization_id, property_id, run_id, decision, note) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '4a000000-0000-0000-0000-000000000001', 'needs_review', 'À revoir (test)') RETURNING decided_by) SELECT decided_by::text FROM v$q$, '00000000-0000-0000-0000-0000000000a2');
SELECT th.expect_value('CR21', 'Convention ACTIVE référencée : G/ha COMPUTED accepté', $q$WITH run AS (INSERT INTO inv.computation_run (organization_id, property_id, campaign_id, engine_version, hash_spec_version, inputs_canonical, inputs_hash, provenance_snapshot, requested, dbh_class_convention_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'test-1', 'inputs-v1', '{"spec":"inputs-v1","c":1}', encode(sha256(convert_to('{"spec":"inputs-v1","c":1}', 'UTF8')), 'hex'), '{}', '{}', '41100000-0000-0000-0000-000000000002') RETURNING id)
   SELECT count(*)::text FROM run$q$, '1');
COMMIT;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('CR22', 'G/ha COMPUTED dans une exécution qui référence la convention ACTIVE', $q$WITH r AS (INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, metric_code, status, value, unit, method_code, input_provenance) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', id, '45000001-0000-0000-0000-000000000001', 'g_ha', 'COMPUTED', 0.24, 'm2_ha', 'class_representative_dbh', '[]' FROM inv.computation_run WHERE dbh_class_convention_id = '41100000-0000-0000-0000-000000000002' RETURNING status) SELECT status FROM r$q$, 'COMPUTED');
ROLLBACK;

------------------------------------------------------------------------------
-- Isolement, droits et audit
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('IR01', 'B ne voit rien de l''inventaire de A', $q$SELECT (SELECT count(*) FROM inv.inventory_campaign) + (SELECT count(*) FROM inv.plot) + (SELECT count(*) FROM inv.plot_revision) + (SELECT count(*) FROM inv.tally) + (SELECT count(*) FROM inv.tree_measurement) + (SELECT count(*) FROM inv.species_label) + (SELECT count(*) FROM inv.assignment_group) + (SELECT count(*) FROM inv.historical_value) + (SELECT count(*) FROM inv.computation_run) + (SELECT count(*) FROM inv.computation_result) + (SELECT count(*) FROM core.declared_stand_description)$q$, '0');
SELECT th.expect_error('IR02', 'B ne peut pas créer de placette dans la campagne de A', $q$INSERT INTO inv.plot (organization_id, property_id, campaign_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001')$q$, '42501');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_error('IR03', 'Lecture seule (dave) : création de campagne refusée', $q$INSERT INTO inv.inventory_campaign (organization_id, property_id, code, label) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'X', 'x')$q$, '42501');
SELECT th.expect_error('IR04', 'Lecture seule (dave) : création de libellé d''essence refusée', $q$INSERT INTO inv.species_label (organization_id, label_as_written) VALUES ('00000000-0000-0000-0000-0000000000a1', 'X')$q$, '42501');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('IR05', 'Audit : écritures d''inventaire et de référentiels journalisées au nom d''alice',
  $q$SELECT (count(DISTINCT table_name) FILTER (WHERE table_schema = 'inv' AND table_name IN ('plot_revision', 'tally', 'tree_measurement', 'assignment_group', 'computation_run', 'computation_result')) || '/' || count(*) FILTER (WHERE table_schema = 'ref' AND table_name = 'dbh_class_convention' AND operation = 'UPDATE'))
     FROM audit.audit_event WHERE actor_user_id = '00000000-0000-0000-0000-0000000000a2'$q$, '4/1');
ROLLBACK;

-- Une exécution ne peut pas référencer une convention de classes encore DRAFT.
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO ref.dbh_class_convention (id, scheme_id, organization_id, scope, code, version, representative_rule, rule_description) VALUES
  ('41100000-0000-0000-0000-000000000003', '41000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_CONV_DRAFT', 1, 'class_midpoint', 'Brouillon (test)');
SELECT th.expect_error('CR04b', 'Exécution référençant une convention DRAFT refusée', $q$INSERT INTO inv.computation_run (organization_id, property_id, campaign_id, engine_version, hash_spec_version, inputs_canonical, inputs_hash, provenance_snapshot, requested, dbh_class_convention_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'test-1', 'inputs-v1', '{"spec":"inputs-v1"}', encode(sha256(convert_to('{"spec":"inputs-v1"}', 'UTF8')), 'hex'), '{}', '{}', '41100000-0000-0000-0000-000000000003')$q$, '23514');
ROLLBACK;
