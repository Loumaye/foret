-- Étape 5D-C2b2b (lot technique) — paramètres explicites des calculs pédologiques et empreinte du calcul (0026).
-- Méthodes TEST_ONLY créées dans la transaction ; paramètre de test « fc_potential » avec des codes de TEST
-- (THETA_1_5_TEST, THETA_2_0_TEST) : ce ne sont ni des valeurs de Bruand, ni des tableaux, ni des coefficients.
-- Aucune méthode réelle n'est modifiée ni rendue exécutable. Données SYNTHÉTIQUES (préfixe cbb…) ; une seule
-- transaction annulée (C2BB-99).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

------------------------------------------------------------------------------
-- C2BB-S — structure et statuts inchangés
------------------------------------------------------------------------------
SELECT th.expect_value('C2BB-S01', 'Migrations : 0026 appliquée ; 0001 → 0025 inchangées (empreinte de l''ensemble) ; 0023, 0024, 0025 inchangées',
  $q$SELECT (SELECT status FROM meta.schema_migration WHERE version = '0026_pedo_calculation_parameters') || '|' ||
            (SELECT md5(string_agg(version || ':' || sha256, '|' ORDER BY version COLLATE "C")) FROM meta.schema_migration WHERE version < '0026') || '|' ||
            (SELECT string_agg(left(sha256, 8), ',' ORDER BY version COLLATE "C") FROM meta.schema_migration
              WHERE version IN ('0023_pedo_foundation', '0024_safe_pedo_references', '0025_attachment_fk_hardening'))$q$,
  'APPLIED|864a7d41d1b378c170b49bdf9f4442e3|59855b66,e71a85e1,c688b225');
SELECT th.expect_value('C2BB-S02', 'Méthodes réelles inchangées : 14 méthodes, deux exécutables exactement ; D-19 et les deux Bruand METADATA_ONLY ; aucune ne déclare de paramètre',
  $q$SELECT (SELECT count(*) FROM ref.pedo_method_version) || '|' ||
            (SELECT string_agg(method_code, ',' ORDER BY method_code COLLATE "C") FROM ref.pedo_method_version WHERE content_status = 'SPECIFICATION_LOADED') || '|' ||
            (SELECT string_agg(content_status, ',' ORDER BY method_code COLLATE "C") FROM ref.pedo_method_version
              WHERE method_code IN ('texture_class_aisne_jamagne_15', 'ru_bruand_2004_texture_horizon', 'ru_bruand_2004_texture_horizon_bulk_density')) || '|' ||
            (SELECT count(*) FROM ref.pedo_method_version WHERE specification ? 'parameters')$q$,
  '14|slope_unit_conversion,wetland_soil_criterion_arrete_2008|METADATA_ONLY,METADATA_ONLY,METADATA_ONLY|0');
SELECT th.expect_value('C2BB-S03', 'Déclencheurs 0026 présents, actifs, BEFORE INSERT ; fonctions SECURITY INVOKER (aucune SECURITY DEFINER)',
  $q$SELECT string_agg(t.tgrelid::regclass::text || ':' || t.tgname || ':' || t.tgenabled::text || ':' || (t.tgtype & 2 > 0) || ':' || (t.tgtype & 4 > 0) || ':' || p.prosecdef,
                       ',' ORDER BY t.tgname COLLATE "C")
     FROM pg_trigger t JOIN pg_proc p ON p.oid = t.tgfoid
    WHERE t.tgname IN ('pedo_method_version_parameters', 'pedo_calculation_run_c_parameters', 'pedo_calculated_value_c_context')$q$,
  'core.pedo_calculated_value:pedo_calculated_value_c_context:O:true:true:false,core.pedo_calculation_run:pedo_calculation_run_c_parameters:O:true:true:false,ref.pedo_method_version:pedo_method_version_parameters:O:true:true:false');
SELECT th.expect_value('C2BB-S04', 'Colonnes de contexte et d''empreinte ; ordre des déclencheurs : contrôles 0023 (b_before) avant ceux de 0026 (c_…)',
  $q$SELECT (SELECT string_agg(column_name || ':' || data_type, ',' ORDER BY column_name) FROM information_schema.columns
              WHERE table_schema = 'core' AND table_name = 'pedo_calculated_value' AND column_name IN ('calculation_context', 'calculation_fingerprint')) || '|' ||
            ('pedo_calculated_value_b_before' COLLATE "C" < 'pedo_calculated_value_c_context' COLLATE "C")::text || '|' ||
            ('pedo_calculation_run_b_before' COLLATE "C" < 'pedo_calculation_run_c_parameters' COLLATE "C")::text$q$,
  'calculation_context:jsonb,calculation_fingerprint:text|true|true');

------------------------------------------------------------------------------
-- Méthodes et référentiel TEST_ONLY (propriétaire, dans la transaction)
------------------------------------------------------------------------------
INSERT INTO ref.pedo_vocabulary (id, code, version, subject, project_role, title, source_citation, content_status, lifecycle_status, rights_basis, license, distribution_status,
                                 corroboration_status, source_status) VALUES
  ('cbb91000-0000-0000-0000-000000000001', 'test_triangle_cbb', 't1', 'TEXTURE_TRIANGLE', 'TEST_ONLY', 'Triangle de TEST (C2b2b)', 'TEST', 'CODES_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST');
INSERT INTO ref.pedo_vocabulary_term (vocabulary_id, code, label) VALUES ('cbb91000-0000-0000-0000-000000000001', 'TX', 'classe X (TEST)');

SELECT th.expect_value('C2BB-M01', 'Déclaration valide acceptée : paramètre requis, codes admis explicites, aucune valeur par défaut (méthode exécutable de TEST)',
  $q$WITH i AS (INSERT INTO ref.pedo_method_version (id, method_code, method_version, kind, project_role, title, source_citation, produces, specification, content_status, lifecycle_status,
                                                  rights_basis, license, distribution_status, corroboration_status, source_status)
     VALUES ('cbb90000-0000-0000-0000-000000000001', 'test_ru_param', 't1', 'CALCULATION', 'TEST_ONLY', 'RU paramétrée (TEST)', 'TEST', ARRAY['RU_HORIZON', 'RU_PROFILE'],
             '{"requires_bulk_density": true, "parameters": {"fc_potential": {"required": true, "allowed": ["THETA_1_5_TEST", "THETA_2_0_TEST"], "description": "potentiel de capacité au champ (TEST)"}}}',
             'SPECIFICATION_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST') RETURNING specification -> 'parameters' -> 'fc_potential' ->> 'required') SELECT * FROM i$q$, 'true');
INSERT INTO ref.pedo_method_version (id, method_code, method_version, kind, project_role, title, source_citation, produces, specification, content_status, lifecycle_status,
                                     rights_basis, license, distribution_status, corroboration_status, source_status) VALUES
  ('cbb90000-0000-0000-0000-000000000002', 'test_ru_param_meta', 't1', 'CALCULATION', 'TEST_ONLY', 'RU paramétrée non exécutable (TEST)', 'TEST', ARRAY['RU_HORIZON', 'RU_PROFILE'],
   '{"parameters": {"fc_potential": {"required": true, "allowed": ["THETA_1_5_TEST", "THETA_2_0_TEST"]}}}', 'METADATA_ONLY', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST'),
  ('cbb90000-0000-0000-0000-000000000003', 'test_ru_noparam', 't1', 'CALCULATION', 'TEST_ONLY', 'RU sans paramètre (TEST)', 'TEST', ARRAY['RU_HORIZON'],
   '{"requires_bulk_density": true}', 'SPECIFICATION_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST'),
  ('cbb90000-0000-0000-0000-000000000004', 'test_norm_cbb', 't1', 'NORMALIZATION', 'TEST_ONLY', 'Normalisation (TEST)', 'TEST', ARRAY['TEXTURE_FIELD'], '{}',
   'SPECIFICATION_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST');

-- Déclarations invalides (une par règle)
CREATE TEMP TABLE cbb_bad_decl (id text, title text, kind text, spec text) ON COMMIT DROP;
INSERT INTO cbb_bad_decl VALUES
  ('C2BB-M02', 'Valeur par défaut refusée (choix explicite exigé)', 'CALCULATION', '{"parameters": {"fc_potential": {"required": true, "allowed": ["A", "B"], "default": "A"}}}'),
  ('C2BB-M03', '« required » non booléen refusé', 'CALCULATION', '{"parameters": {"fc_potential": {"required": "yes", "allowed": ["A"]}}}'),
  ('C2BB-M03b', '« required » absent refusé', 'CALCULATION', '{"parameters": {"fc_potential": {"allowed": ["A"]}}}'),
  ('C2BB-M04', 'Liste « allowed » vide refusée', 'CALCULATION', '{"parameters": {"fc_potential": {"required": true, "allowed": []}}}'),
  ('C2BB-M05', 'Codes « allowed » en double refusés', 'CALCULATION', '{"parameters": {"fc_potential": {"required": true, "allowed": ["A", "A"]}}}'),
  ('C2BB-M06', 'Nom de paramètre invalide refusé', 'CALCULATION', '{"parameters": {"Fc-Potential": {"required": true, "allowed": ["A"]}}}'),
  ('C2BB-M07', 'Clé inconnue refusée (pas de règle cachée)', 'CALCULATION', '{"parameters": {"fc_potential": {"required": true, "allowed": ["A"], "fallback": "A"}}}'),
  ('C2BB-M08', 'Paramètres déclarés sur une méthode qui n''est pas un calcul refusés', 'INTERPRETATION', '{"parameters": {"fc_potential": {"required": true, "allowed": ["A"]}}}'),
  ('C2BB-M09', 'Objet « parameters » vide refusé', 'CALCULATION', '{"parameters": {}}'),
  ('C2BB-M10', 'Code admis non textuel refusé', 'CALCULATION', '{"parameters": {"fc_potential": {"required": true, "allowed": [1.5, 2.0]}}}');
DO $$
DECLARE c record; got text;
BEGIN
  FOR c IN SELECT * FROM cbb_bad_decl ORDER BY id LOOP
    BEGIN
      INSERT INTO ref.pedo_method_version (method_code, method_version, kind, project_role, title, source_citation, produces, specification, content_status, lifecycle_status,
                                           rights_basis, license, distribution_status, corroboration_status, source_status)
        VALUES ('test_bad_' || lower(replace(c.id, '-', '_')), 't1', c.kind, 'TEST_ONLY', 'x', 'TEST',
                CASE c.kind WHEN 'CALCULATION' THEN ARRAY['RU_HORIZON'] ELSE ARRAY['HYDROMORPHY_PEDOLOGICAL'] END,
                c.spec::jsonb, 'SPECIFICATION_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST');
      got := 'NO_ERROR';
    EXCEPTION WHEN OTHERS THEN got := 'ERROR ' || SQLSTATE;
    END;
    PERFORM th.report(c.id, c.title, c.spec, 'ERROR 23514', got);
  END LOOP;
END $$;
SELECT th.expect_error('C2BB-M11', 'Déclaration immuable : modifier les paramètres d''une version existante refusé (garde 0023)',
  $q$UPDATE ref.pedo_method_version SET specification = '{"parameters": {"fc_potential": {"required": false, "allowed": ["THETA_1_5_TEST"]}}}' WHERE id = 'cbb90000-0000-0000-0000-000000000001'$q$, '42501');

------------------------------------------------------------------------------
-- Données de départ (synthétiques, organisation A)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('cbb00000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété C2b2b (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('cbb00001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'CBB-P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('cbb00002-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb00001-0000-0000-0000-0000000000a1', 'CBBU');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('cbb00003-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb00002-0000-0000-0000-0000000000a1',
          'cbb00001-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'CBBU', 'document');
INSERT INTO core.field_visit (id, organization_id, property_id) VALUES ('cbb00006-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1');
INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, observed_on, observer_as_written)
  VALUES ('cbb00007-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb00006-0000-0000-0000-0000000000a1', 1, '2026-05-12', 'Observateur (test)');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_type, confidence)
  VALUES ('cbb10000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb00003-0000-0000-0000-0000000000a1',
          'cbb00006-0000-0000-0000-0000000000a1', 'cbb00007-0000-0000-0000-0000000000a1', 'FIELD_OBSERVATION', 'AUGER', 'MEDIUM');
INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, lower_depth_value, depth_unit, lower_boundary_status,
                               horizon_code_as_written, texture_as_written, texture_method, coarse_fragments_as_written, coarse_fragments_value, coarse_fragments_unit,
                               coarse_fragments_basis, coarse_fragments_nature, coarse_fragments_method, coarse_fragments_reference, coarse_fragments_reference_page, coarse_fragments_confidence,
                               confidence) VALUES
  ('cbb20000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb10000-0000-0000-0000-0000000000a1', 1, 0, 30, 'cm', 'OBSERVED',
   'A (TEST)', 'X (TEST)', 'FIELD_TACTILE', 'graviers tamisés (TEST)', 10, 'pct', 'VOLUME', 'MEASURED', 'SIEVING', NULL, NULL, 'MEDIUM', 'MEDIUM'),
  ('cbb20000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb10000-0000-0000-0000-0000000000a1', 2, 30, 60, 'cm', 'OBSERVED',
   'S (TEST)', 'X (TEST)', 'FIELD_TACTILE', 'graviers tamisés (TEST)', 20, 'pct', 'VOLUME', 'MEASURED', 'SIEVING', NULL, NULL, 'MEDIUM', 'MEDIUM');
INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, reason)
  SELECT '00000000-0000-0000-0000-0000000000a1', id, 'ADOPTED', 'adoption de test (C2b2b)' FROM ref.pedo_method_version
   WHERE id IN ('cbb90000-0000-0000-0000-000000000001', 'cbb90000-0000-0000-0000-000000000002', 'cbb90000-0000-0000-0000-000000000003', 'cbb90000-0000-0000-0000-000000000004')
      OR method_code = 'ru_bruand_2004_texture_horizon';
INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                     vocabulary_id, term_code, result_status, confidence)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'soil_horizon', h, gen_random_uuid(), 'TEXTURE_FIELD', 'cbb90000-0000-0000-0000-000000000004',
         'HUMAN_ASSIGNMENT', 'cbb91000-0000-0000-0000-000000000001', 'TX', 'NORMALIZED', 'LOW'
    FROM unnest(ARRAY['cbb20000-0000-0000-0000-000000000001', 'cbb20000-0000-0000-0000-000000000002']::uuid[]) h;

------------------------------------------------------------------------------
-- C2BB-P — paramètres d'une exécution
------------------------------------------------------------------------------
SELECT th.expect_error('C2BB-P01', 'Méthode exécutable : exécution SANS le paramètre obligatoire refusée (aucune valeur par défaut)',
  $q$INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb90000-0000-0000-0000-000000000001', 'engine-test', '1')$q$, '23514');
SELECT th.expect_value('C2BB-P02', 'Exécution avec un code admis acceptée ; paramètres conservés tels quels',
  $q$WITH i AS (INSERT INTO core.pedo_calculation_run (id, organization_id, property_id, method_version_id, engine_name, engine_version, parameters) VALUES
     ('cbb50000-0000-0000-0000-000000000015', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb90000-0000-0000-0000-000000000001', 'engine-test', '1',
      '{"fc_potential": "THETA_1_5_TEST"}') RETURNING parameters::text) SELECT * FROM i$q$, '{"fc_potential": "THETA_1_5_TEST"}');
INSERT INTO core.pedo_calculation_run (id, organization_id, property_id, method_version_id, engine_name, engine_version, parameters) VALUES
  ('cbb50000-0000-0000-0000-000000000020', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb90000-0000-0000-0000-000000000001', 'engine-test', '1', '{"fc_potential": "THETA_2_0_TEST"}'),
  ('cbb50000-0000-0000-0000-000000000016', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb90000-0000-0000-0000-000000000001', 'engine-test', '1', '{"fc_potential": "THETA_1_5_TEST"}'),
  ('cbb50000-0000-0000-0000-000000000017', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb90000-0000-0000-0000-000000000001', 'engine-test', '2', '{"fc_potential": "THETA_1_5_TEST"}');
SELECT th.expect_error('C2BB-P03', 'Code non admis refusé', $q$INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version, parameters)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb90000-0000-0000-0000-000000000001', 'engine-test', '1', '{"fc_potential": "THETA_1_7_TEST"}')$q$, '23514');
SELECT th.expect_error('C2BB-P04', 'Paramètre non déclaré refusé (même avec le paramètre requis)', $q$INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version, parameters)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb90000-0000-0000-0000-000000000001', 'engine-test', '1', '{"fc_potential": "THETA_1_5_TEST", "coarse_correction": "ON"}')$q$, '23514');
SELECT th.expect_error('C2BB-P05', 'Valeur non textuelle refusée (pas de 1.5 numérique implicite)', $q$INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version, parameters)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb90000-0000-0000-0000-000000000001', 'engine-test', '1', '{"fc_potential": 1.5}')$q$, '23514');
SELECT th.expect_value('C2BB-P06', 'Méthode METADATA_ONLY : paramètre requis non exigé (seul NON_EVALUABLE possible)',
  $q$WITH i AS (INSERT INTO core.pedo_calculation_run (id, organization_id, property_id, method_version_id, engine_name, engine_version) VALUES
     ('cbb50000-0000-0000-0000-000000000030', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb90000-0000-0000-0000-000000000002', 'engine-test', '1') RETURNING parameters::text)
     SELECT * FROM i$q$, '{}');
SELECT th.expect_error('C2BB-P07', 'Méthode METADATA_ONLY : un paramètre fourni doit rester valide', $q$INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version, parameters)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb90000-0000-0000-0000-000000000002', 'engine-test', '1', '{"fc_potential": "AUTRE"}')$q$, '23514');
SELECT th.expect_error('C2BB-P08', 'Méthode sans déclaration : tout paramètre refusé', $q$INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version, parameters)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb90000-0000-0000-0000-000000000003', 'engine-test', '1', '{"fc_potential": "THETA_1_5_TEST"}')$q$, '23514');
SELECT th.expect_value('C2BB-P08b', 'Méthode sans déclaration : exécution sans paramètre acceptée (comportement antérieur)',
  $q$WITH i AS (INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb90000-0000-0000-0000-000000000003', 'engine-test', '1') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('C2BB-P09', 'Paramètres non objet refusés', $q$INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version, parameters)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb90000-0000-0000-0000-000000000003', 'engine-test', '1', '["THETA_1_5_TEST"]')$q$, '23514');
SELECT th.expect_error('C2BB-P10', 'Bruand 2004 actuel : fc_potential NON déclaré → refusé (aucun paramètre implicite sur une méthode non exécutable)',
  $q$INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version, parameters)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', (SELECT id FROM ref.pedo_method_version WHERE method_code = 'ru_bruand_2004_texture_horizon'),
             'engine-test', '1', '{"fc_potential": "THETA_1_5_TEST"}')$q$, '23514');
INSERT INTO core.pedo_calculation_run (id, organization_id, property_id, method_version_id, engine_name, engine_version)
  SELECT 'cbb50000-0000-0000-0000-000000000040', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', id, 'engine-test', '1'
    FROM ref.pedo_method_version WHERE method_code = 'ru_bruand_2004_texture_horizon';
SELECT th.expect_error('C2BB-P11', 'Exécution immuable : modifier ses paramètres refusé (garde 0023)',
  $q$UPDATE core.pedo_calculation_run SET parameters = '{"fc_potential": "THETA_2_0_TEST"}' WHERE id = 'cbb50000-0000-0000-0000-000000000015'$q$, '42501');

------------------------------------------------------------------------------
-- C2BB-V — contexte et empreinte figés dans la valeur calculée
------------------------------------------------------------------------------
SELECT th.expect_value('C2BB-V01', 'RU d''horizon (méthode de TEST, θ de TEST 1,5) : contexte figé par la base (méthode, version, statut, moteur, paramètres, exécution) ; empreinte SHA-256',
  $q$WITH i AS (INSERT INTO core.pedo_calculated_value (id, organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                                     value_numeric, unit_code, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used, depth_top_cm, depth_bottom_cm)
     VALUES ('cbb80000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb50000-0000-0000-0000-000000000015', 'RU_HORIZON',
             'soil_horizon', 'cbb20000-0000-0000-0000-000000000001', gen_random_uuid(), 'COMPUTED', 10, 'mm', '{"texture": "TX@test_triangle_cbb@t1", "thickness_cm": 30}',
             'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME', 0, 30)
     RETURNING calculation_context ->> 'method_code' || '|' || (calculation_context ->> 'method_version') || '|' || (calculation_context ->> 'method_content_status') || '|' ||
               (calculation_context ->> 'engine_name') || '@' || (calculation_context ->> 'engine_version') || '|' || (calculation_context -> 'parameters')::text || '|' ||
               (calculation_context ->> 'calculation_run_id') || '|' || (calculation_fingerprint ~ '^[0-9a-f]{64}$')::text || '|' || (calculation_fingerprint <> inputs_hash)::text)
     SELECT * FROM i$q$,
  'test_ru_param|t1|SPECIFICATION_LOADED|engine-test@1|{"fc_potential": "THETA_1_5_TEST"}|cbb50000-0000-0000-0000-000000000015|true|true');
SELECT th.expect_value('C2BB-V02', 'Empreinte recalculable : SHA-256 de {spec, inputs_hash, contexte sans identifiant d''exécution}',
  $q$SELECT (calculation_fingerprint = encode(sha256(convert_to(jsonb_build_object('spec', 'pedo-calc-fingerprint/1', 'inputs_hash', inputs_hash,
            'context', calculation_context - 'calculation_run_id')::text, 'UTF8')), 'hex'))::text FROM core.pedo_calculated_value WHERE id = 'cbb80000-0000-0000-0000-000000000001'$q$, 'true');
SELECT th.expect_error('C2BB-V03', 'Contexte fourni par le client refusé',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             reason_code, inputs_snapshot, calculation_context)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb50000-0000-0000-0000-000000000015', 'RU_HORIZON', 'soil_horizon',
             'cbb20000-0000-0000-0000-000000000002', gen_random_uuid(), 'NON_EVALUABLE', 'TEST', '{}', '{"parameters": {"fc_potential": "THETA_2_0_TEST"}}')$q$, '42501');
SELECT th.expect_error('C2BB-V04', 'Empreinte fournie par le client refusée',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             reason_code, inputs_snapshot, calculation_fingerprint)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb50000-0000-0000-0000-000000000015', 'RU_HORIZON', 'soil_horizon',
             'cbb20000-0000-0000-0000-000000000002', gen_random_uuid(), 'NON_EVALUABLE', 'TEST', '{}', repeat('0', 64))$q$, '42501');
-- Mêmes entrées, quatre exécutions : même paramètre et même moteur (15, 16), autre paramètre (20), autre moteur (17).
INSERT INTO core.pedo_calculated_value (id, organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                        reason_code, inputs_snapshot)
  SELECT ('cbb80000-0000-0000-0000-0000000001' || right(r, 2))::uuid, '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1',
         ('cbb50000-0000-0000-0000-0000000000' || right(r, 2))::uuid, 'RU_HORIZON', 'soil_horizon', 'cbb20000-0000-0000-0000-000000000002', gen_random_uuid(), 'NON_EVALUABLE',
         'TEST_SAME_INPUTS', '{"texture": "TX@test_triangle_cbb@t1", "thickness_cm": 30}'
    FROM unnest(ARRAY['15', '16', '20', '17']) r;
SELECT th.expect_value('C2BB-V05', 'Empreinte : identique pour même entrées, méthode, moteur et paramètres ; différente si le paramètre ou la version du moteur change ; inputs_hash identique partout',
  $q$SELECT ((SELECT calculation_fingerprint FROM core.pedo_calculated_value WHERE id = 'cbb80000-0000-0000-0000-000000000115')
           = (SELECT calculation_fingerprint FROM core.pedo_calculated_value WHERE id = 'cbb80000-0000-0000-0000-000000000116'))::text || '|' ||
          ((SELECT calculation_fingerprint FROM core.pedo_calculated_value WHERE id = 'cbb80000-0000-0000-0000-000000000115')
           <> (SELECT calculation_fingerprint FROM core.pedo_calculated_value WHERE id = 'cbb80000-0000-0000-0000-000000000120'))::text || '|' ||
          ((SELECT calculation_fingerprint FROM core.pedo_calculated_value WHERE id = 'cbb80000-0000-0000-0000-000000000115')
           <> (SELECT calculation_fingerprint FROM core.pedo_calculated_value WHERE id = 'cbb80000-0000-0000-0000-000000000117'))::text || '|' ||
          (SELECT count(DISTINCT inputs_hash) FROM core.pedo_calculated_value WHERE id::text LIKE 'cbb80000-0000-0000-0000-0000000001%')$q$, 'true|true|true|1');
SELECT th.expect_value('C2BB-V06', 'NON_EVALUABLE avec une méthode METADATA_ONLY (Bruand actuel) : contexte figé quand même (traçabilité), statut de contenu enregistré',
  $q$WITH i AS (INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                                     missing_criteria, inputs_snapshot)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb50000-0000-0000-0000-000000000040', 'RU_HORIZON', 'soil_horizon',
             'cbb20000-0000-0000-0000-000000000002', gen_random_uuid(), 'NON_EVALUABLE', ARRAY['bruand_tables_not_loaded', 'rights_not_established'], '{}')
     RETURNING value_status || '|' || (calculation_context ->> 'method_code') || '|' || (calculation_context ->> 'method_content_status') || '|' || (calculation_context -> 'parameters')::text)
     SELECT * FROM i$q$, 'NON_EVALUABLE|ru_bruand_2004_texture_horizon|METADATA_ONLY|{}');
SELECT th.expect_error('C2BB-V07', 'Non-régression : Bruand METADATA_ONLY toujours non exécutable (valeur COMPUTED refusée)',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb50000-0000-0000-0000-000000000040', 'RU_HORIZON', 'soil_horizon',
             'cbb20000-0000-0000-0000-000000000002', gen_random_uuid(), 'COMPUTED', 10, 'mm', '{}', 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME')$q$, '23514');
SELECT th.expect_error('C2BB-V08', 'Non-régression : méthode de TEST METADATA_ONLY paramétrée → COMPUTED refusé',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb50000-0000-0000-0000-000000000030', 'RU_HORIZON', 'soil_horizon',
             'cbb20000-0000-0000-0000-000000000002', gen_random_uuid(), 'COMPUTED', 10, 'mm', '{}', 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME')$q$, '23514');

-- Corrections
SELECT th.expect_error('C2BB-V09', 'Correction avec un autre paramètre (θ de TEST 1,5 → 2,0) refusée : c''est un autre calcul',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used, supersedes_id, supersede_reason)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb50000-0000-0000-0000-000000000020', 'RU_HORIZON', 'soil_horizon',
             'cbb20000-0000-0000-0000-000000000001', gen_random_uuid(), 'COMPUTED', 12, 'mm', '{}', 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME',
             'cbb80000-0000-0000-0000-000000000001', 'changement de potentiel (TEST)')$q$, '23514');
SELECT th.expect_value('C2BB-V10', 'Correction avec le même paramètre (autre moteur) acceptée ; ancien résultat clos',
  $q$WITH i AS (INSERT INTO core.pedo_calculated_value (id, organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                                     value_numeric, unit_code, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used, supersedes_id, supersede_reason)
     VALUES ('cbb80000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb50000-0000-0000-0000-000000000017', 'RU_HORIZON',
             'soil_horizon', 'cbb20000-0000-0000-0000-000000000001', gen_random_uuid(), 'COMPUTED', 11, 'mm', '{"texture": "TX@test_triangle_cbb@t1", "thickness_cm": 30}',
             'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME', 'cbb80000-0000-0000-0000-000000000001', 'correction du moteur (TEST)') RETURNING (calculation_context -> 'parameters')::text)
     SELECT * FROM i$q$, '{"fc_potential": "THETA_1_5_TEST"}');
SELECT th.expect_value('C2BB-V10b', 'Après la correction : ancien résultat clos, même lignée',
  $q$SELECT (SELECT (superseded_at IS NOT NULL)::text FROM core.pedo_calculated_value WHERE id = 'cbb80000-0000-0000-0000-000000000001') || '|' ||
            (SELECT (lineage_id = 'cbb80000-0000-0000-0000-000000000001')::text FROM core.pedo_calculated_value WHERE id = 'cbb80000-0000-0000-0000-000000000002')$q$, 'true|true');

-- RU de profil : homogénéité des paramètres
INSERT INTO core.pedo_calculated_value (id, organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                        value_numeric, unit_code, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used)
  VALUES ('cbb80000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb50000-0000-0000-0000-000000000020', 'RU_HORIZON',
          'soil_horizon', 'cbb20000-0000-0000-0000-000000000002', gen_random_uuid(), 'COMPUTED', 20, 'mm', '{"thickness_cm": 30}', 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME');
SELECT th.expect_error('C2BB-V11', 'RU de profil θ de TEST 1,5 sommant une RU d''horizon θ 2,0 refusée (pas de mélange)',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, inputs_snapshot, intermediates, texture_source, bulk_density_nature, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb50000-0000-0000-0000-000000000015', 'RU_PROFILE', 'soil_observation',
             'cbb10000-0000-0000-0000-0000000000a1', gen_random_uuid(), 'COMPUTED', 31, 'mm', '{}',
             '{"summed_values": ["cbb80000-0000-0000-0000-000000000002", "cbb80000-0000-0000-0000-000000000003"]}', 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME')$q$, '23514');
SELECT th.expect_value('C2BB-V12', 'RU de profil θ de TEST 1,5 sommant seulement des RU d''horizon θ 1,5 acceptée (résultat partiel déclaré)',
  $q$WITH i AS (INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                                     value_numeric, unit_code, missing_criteria, inputs_snapshot, intermediates, texture_source, bulk_density_nature, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb50000-0000-0000-0000-000000000015', 'RU_PROFILE', 'soil_observation',
             'cbb10000-0000-0000-0000-0000000000a1', gen_random_uuid(), 'PARTIAL_RESULT', 11, 'mm', ARRAY['horizon_2:fc_potential_THETA_1_5_TEST'], '{}',
             '{"summed_values": ["cbb80000-0000-0000-0000-000000000002"]}', 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME')
     RETURNING value_status || '|' || (calculation_context -> 'parameters')::text) SELECT * FROM i$q$, 'PARTIAL_RESULT|{"fc_potential": "THETA_1_5_TEST"}');
SELECT th.expect_value('C2BB-V13', 'RU de profil NON_EVALUABLE (critère manquant) acceptée sans somme ; contexte figé',
  $q$WITH i AS (INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                                     missing_criteria, inputs_snapshot)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cbb00000-0000-0000-0000-0000000000a1', 'cbb50000-0000-0000-0000-000000000020', 'RU_PROFILE', 'soil_observation',
             'cbb10000-0000-0000-0000-0000000000a1', gen_random_uuid(), 'NON_EVALUABLE', ARRAY['horizon_1:fc_potential_THETA_2_0_TEST'], '{}')
     RETURNING value_status || '|' || (calculation_context IS NOT NULL)::text) SELECT * FROM i$q$, 'NON_EVALUABLE|true');

-- Lecture et sécurité
SELECT th.expect_error('C2BB-L01', 'Valeur calculée immuable : contexte non modifiable (garde 0023)',
  $q$UPDATE core.pedo_calculated_value SET calculation_context = '{}' WHERE id = 'cbb80000-0000-0000-0000-000000000002'$q$, '42501');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('C2BB-L02', 'RLS : B ne lit ni les exécutions ni les valeurs (contextes) de A',
  $q$SELECT (SELECT count(*) FROM core.pedo_calculation_run WHERE property_id = 'cbb00000-0000-0000-0000-0000000000a1') || '|' ||
            (SELECT count(*) FROM core.pedo_calculated_value WHERE property_id = 'cbb00000-0000-0000-0000-0000000000a1')$q$, '0|0');
RESET ROLE;

ROLLBACK;

SELECT th.expect_value('C2BB-99', 'Fichier sans effet résiduel : aucune méthode, exécution ni valeur de test après ROLLBACK ; 14 méthodes réelles',
  $q$SELECT (SELECT count(*) FROM ref.pedo_method_version WHERE id::text LIKE 'cbb9%' OR method_code LIKE 'test_bad_%') || '|' ||
            (SELECT count(*) FROM core.pedo_calculation_run WHERE id::text LIKE 'cbb%') || '|' || (SELECT count(*) FROM core.pedo_calculated_value WHERE id::text LIKE 'cbb%') || '|' ||
            (SELECT count(*) FROM ref.pedo_method_version)$q$, '0|0|0|14');
