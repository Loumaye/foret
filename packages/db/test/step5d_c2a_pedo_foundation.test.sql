-- Étape 5D-C2a — socle des normalisations, méthodes et interprétations pédologiques (0023). Partie NON spatiale.
-- Données SYNTHÉTIQUES (préfixe c2a…) ; méthodes et référentiels TEST_ONLY créés dans la transaction (aucune méthode réelle
-- n'est exécutable : RP 2008, AISNE_JAMAGNE_15, Bruand 2004 restent METADATA_ONLY). Aucune donnée réelle, aucune flore.
-- Une seule transaction annulée (ROLLBACK) : aucune ligne laissée (C2A-99).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

------------------------------------------------------------------------------
-- C2A-00 — état après migration, structure, interdits
------------------------------------------------------------------------------
SELECT th.expect_value('C2A-00a', 'Migration : aucune ligne dans les sept tables core C2a',
  $q$SELECT (SELECT count(*) FROM core.pedo_method_adoption) + (SELECT count(*) FROM core.pedo_granulometry_protocol) + (SELECT count(*) FROM core.pedo_normalization)
          + (SELECT count(*) FROM core.pedo_calculation_run) + (SELECT count(*) FROM core.pedo_calculated_value) + (SELECT count(*) FROM core.pedo_assessment)
          + (SELECT count(*) FROM core.pedo_evidence) || ''$q$, '0');
SELECT th.expect_value('C2A-00b', 'RLS forcée, 5 politiques, audit, garde, ajout seul (SELECT, INSERT) pour foret_app sur les 7 tables core',
  $q$SELECT count(*) || '/' || count(*) FILTER (WHERE c.relrowsecurity AND c.relforcerowsecurity
            AND has_table_privilege('foret_app', c.oid, 'SELECT') AND has_table_privilege('foret_app', c.oid, 'INSERT')
            AND NOT has_table_privilege('foret_app', c.oid, 'UPDATE') AND NOT has_table_privilege('foret_app', c.oid, 'DELETE')
            AND (SELECT count(*) FROM pg_policy p WHERE p.polrelid = c.oid) = 5
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_audit')
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_guard'))
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'core' AND c.relkind = 'r' AND c.relname LIKE 'pedo\_%'$q$, '7/7');
SELECT th.expect_value('C2A-00c', 'Référentiels ref.pedo_* : lecture seule pour foret_app, garde et audit (3 tables)',
  $q$SELECT count(*) || '/' || count(*) FILTER (WHERE has_table_privilege('foret_app', c.oid, 'SELECT') AND NOT has_table_privilege('foret_app', c.oid, 'INSERT')
            AND NOT has_table_privilege('foret_app', c.oid, 'UPDATE') AND NOT has_table_privilege('foret_app', c.oid, 'DELETE')
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_guard')
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_audit'))
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'ref' AND c.relkind = 'r' AND c.relname LIKE 'pedo\_%'$q$, '3/3');
SELECT th.expect_value('C2A-00d', 'Aucune table de station, diagnostic, recommandation, score, aptitude d''essence ou flore (core, inv, ref) ; référentiel d''espèces préexistant hors sujet',
  $q$SELECT count(*)::text FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname IN ('core', 'inv', 'ref') AND c.relkind IN ('r', 'v')
      AND c.relname ~ '(station|diagnos|recommend|score|suitab|flor|soil_type|texture|triangle|species_(score|suitab|recommend))'$q$, '0');
SELECT th.expect_value('C2A-00e', 'Aucune colonne de score, station, essence, taxon, recommandation ou aptitude dans les tables pedo_*',
  $q$SELECT count(*)::text FROM information_schema.columns
    WHERE table_schema IN ('core', 'ref') AND table_name LIKE 'pedo\_%' AND column_name ~ '(score|station|species|taxon|recommend|suitab|fertil)'$q$, '0');
SELECT th.expect_value('C2A-00f', 'C1 en lecture seule : aucune clé, colonne ou trigger C2a sur les six tables C1',
  $q$SELECT ((SELECT count(*) FROM pg_constraint k JOIN pg_class c ON c.oid = k.conrelid JOIN pg_class f ON f.oid = k.confrelid
             WHERE c.relname IN ('soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement', 'site_topography_observation', 'site_geomorphology_observation')
               AND f.relname LIKE 'pedo\_%')
          + (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'core' AND column_name LIKE '%pedo%'
               AND table_name IN ('soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement', 'site_topography_observation', 'site_geomorphology_observation'))
          + (SELECT count(*) FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid JOIN pg_proc p ON p.oid = t.tgfoid
             WHERE c.relname IN ('soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement', 'site_topography_observation', 'site_geomorphology_observation')
               AND p.proname LIKE '%pedo%'))::text$q$, '0');
SELECT th.expect_value('C2A-00g', 'Vue de fraîcheur en security_invoker ; aucune fonction nommée réserve / texture',
  $q$SELECT (SELECT coalesce(c.reloptions @> ARRAY['security_invoker=true'], false)::text FROM pg_class c WHERE c.oid = 'core.pedo_derived_source_status'::regclass) || '|' ||
            (SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname IN ('core', 'inv', 'ref', 'app')
               AND p.proname ~ '(reserve|available_water|texture|useful_water|water_capacity|score|station)')$q$, 'true|0');

------------------------------------------------------------------------------
-- C2A-S — amorçage : arbitrages utilisateur du 2026-10-07 (métadonnées seulement)
------------------------------------------------------------------------------
-- Baseline C2a (0023 seule) : '11|13|slope_unit_conversion'. Évolution intentionnelle C2b2a (0024, autorisation utilisateur) :
-- + wetland_soil_criterion_arrete_2008 (exécutable) → 14 méthodes, deux exécutables (liste exacte, ordre déterministe).
SELECT th.expect_value('C2A-S00', 'Amorçage : 11 référentiels, 14 méthodes (13 de 0023 + critère sol zones humides de 0024), deux exécutables exactement',
  $q$SELECT (SELECT count(*) FROM ref.pedo_vocabulary) || '|' || (SELECT count(*) FROM ref.pedo_method_version) || '|' ||
            (SELECT string_agg(method_code, ',' ORDER BY method_code COLLATE "C") FROM ref.pedo_method_version WHERE content_status = 'SPECIFICATION_LOADED')$q$,
  '11|14|slope_unit_conversion,wetland_soil_criterion_arrete_2008');
SELECT th.expect_value('C2A-S01', 'D-6 : RP 2008 référentiel principal, métadonnées seules, droits à examiner ; WRB en correspondance seulement',
  $q$SELECT (SELECT project_role || '|' || content_status || '|' || decision_ref || '|' || source_status FROM ref.pedo_vocabulary WHERE code = 'rp2008_reference') || '|' ||
            (SELECT project_role FROM ref.pedo_vocabulary WHERE code = 'wrb')$q$,
  'PRIMARY_PROJECT_REFERENCE|METADATA_ONLY|D-6|RIGHTS_REVIEW_REQUIRED|SECONDARY_CROSSWALK_REFERENCE');
SELECT th.expect_value('C2A-S02', 'D-19 = AISNE_JAMAGNE_15 (jamais « aisne » seul) ; variante à 16 classes ALTERNATIVE ; frontières non établies',
  $q$SELECT (SELECT project_role || '|' || decision_ref || '|' || source_status FROM ref.pedo_vocabulary WHERE code = 'aisne_jamagne_15') || '|' ||
            (SELECT project_role FROM ref.pedo_vocabulary WHERE code = 'aisne_jamagne_16') || '|' ||
            (SELECT count(*) FROM ref.pedo_vocabulary WHERE code = 'aisne' OR code ~ '^aisne$|^aisne@') || '|' ||
            (SELECT count(*) FROM ref.pedo_vocabulary WHERE decision_ref = 'D-19' AND project_role = 'PRIMARY_PROJECT_REFERENCE')$q$,
  'PRIMARY_PROJECT_REFERENCE|D-19|BOUNDARIES_NOT_ESTABLISHED|ALTERNATIVE_REFERENCE_VARIANT|0|1');
SELECT th.expect_value('C2A-S03', 'D-33 = humus RP 2008 (principal) ; Humusica 2018 en correspondance secondaire',
  $q$SELECT (SELECT project_role || '|' || subject FROM ref.pedo_vocabulary WHERE code = 'rp2008_humus_forms') || '|' ||
            (SELECT project_role || '|' || version FROM ref.pedo_vocabulary WHERE code = 'humusica') || '|' ||
            (SELECT string_agg(code, ',' ORDER BY code COLLATE "C") FROM ref.pedo_vocabulary WHERE decision_ref = 'D-33')$q$,
  'PRIMARY_PROJECT_REFERENCE|HUMUS_FORM|SECONDARY_CROSSWALK_REFERENCE|2018|humus_simplified,humusica,rp2008_humus_forms');
SELECT th.expect_value('C2A-S04', 'Niveau simplifié : MULL, MODER, MOR, AMPHI seulement',
  $q$SELECT string_agg(t.code, ',' ORDER BY t.sort_order) FROM ref.pedo_vocabulary_term t JOIN ref.pedo_vocabulary v ON v.id = t.vocabulary_id WHERE v.code = 'humus_simplified'$q$,
  'MULL,MODER,MOR,AMPHI');
SELECT th.expect_value('C2A-S05', 'Aucun code chargé depuis une publication protégée ou de droits inconnus',
  $q$SELECT count(*)::text FROM ref.pedo_vocabulary_term t JOIN ref.pedo_vocabulary v ON v.id = t.vocabulary_id
    WHERE v.rights_basis IN ('PROTECTED_PUBLICATION', 'UNKNOWN', 'USER_SUPPLIED') OR v.content_status <> 'CODES_LOADED'$q$, '0');
SELECT th.expect_value('C2A-S06', 'Bruand 2004 : deux variantes (principale, densité apparente), métadonnées seules, droits à examiner',
  $q$SELECT string_agg(method_code || ':' || project_role || ':' || content_status || ':' || source_status || ':' || (specification ->> 'requires_bulk_density'), ',' ORDER BY method_code)
     FROM ref.pedo_method_version WHERE method_code LIKE 'ru_bruand_2004%'$q$,
  'ru_bruand_2004_texture_horizon:PRIMARY_PROJECT_METHOD:METADATA_ONLY:RIGHTS_REVIEW_REQUIRED:false,ru_bruand_2004_texture_horizon_bulk_density:METHOD_VARIANT:METADATA_ONLY:RIGHTS_REVIEW_REQUIRED:true');
SELECT th.expect_value('C2A-S07', 'Jamagne/Baize : référence forestière historique candidate ; Al Majou candidate ; Tetegan future ; aucune table numérique',
  $q$SELECT (SELECT project_role || ':' || source_status FROM ref.pedo_method_version WHERE method_code = 'ru_jamagne_baize_table') || '|' ||
            (SELECT project_role FROM ref.pedo_method_version WHERE method_code = 'ru_al_majou') || '|' ||
            (SELECT project_role FROM ref.pedo_method_version WHERE method_code = 'coarse_fragments_tetegan') || '|' ||
            (SELECT count(*) FROM ref.pedo_method_version WHERE specification ? 'table' OR specification ? 'rows')$q$,
  'LEGACY_FORESTRY_REFERENCE:REFERENCE_METHOD_CANDIDATE|CANDIDATE|FUTURE_METHOD_CANDIDATE|0');
SELECT th.expect_value('C2A-S08', 'Hydromorphie pédologique et zone humide réglementaire : deux référentiels de sujets distincts',
  $q$SELECT (SELECT subject FROM ref.pedo_vocabulary WHERE code = 'rp2008_redox') || '|' || (SELECT subject FROM ref.pedo_vocabulary WHERE code = 'geppa_1981_wetland')$q$,
  'HYDROMORPHY_PEDOLOGICAL|WETLAND_REGULATORY');
-- Baseline C2a (0023 seule) : '21|0'. Évolution intentionnelle C2b2a (0024, autorisation utilisateur) : g_cm3 ajouté → '22|1'.
SELECT th.expect_value('C2A-S09', 'g/cm³ absent de 0023 ; ajouté ensuite par 0024 (C2b2a) : ref.unit à 22 unités, une seule unité g/cm³',
  $q$SELECT (SELECT count(*) FROM ref.unit) || '|' || (SELECT count(*) FROM ref.unit WHERE code IN ('g/cm3', 'g_cm3'))$q$, '22|1');
SELECT th.expect_value('C2A-S10', 'Triangle AISNE_JAMAGNE_15 et profondeur exploitable : méthodes non exécutables (tolérance de somme non posée)',
  $q$SELECT (SELECT content_status || ':' || coalesce(specification ->> 'sum_tolerance', 'null') FROM ref.pedo_method_version WHERE method_code = 'texture_class_aisne_jamagne_15') || '|' ||
            (SELECT content_status FROM ref.pedo_method_version WHERE method_code = 'effective_depth') || '|' ||
            (SELECT content_status FROM ref.pedo_method_version WHERE method_code = 'drainage')$q$, 'METADATA_ONLY:null|METADATA_ONLY|METADATA_ONLY');

------------------------------------------------------------------------------
-- C2A-R — référentiels : écriture réservée au propriétaire, contenu immuable, aucune suppression
------------------------------------------------------------------------------
-- Méthodes et référentiels TEST_ONLY (propriétaire, dans la transaction).
INSERT INTO ref.pedo_vocabulary (id, code, version, subject, project_role, title, source_citation, content_status, lifecycle_status, rights_basis, license, distribution_status,
                                 corroboration_status, source_status) VALUES
  ('c2a91000-0000-0000-0000-000000000001', 'test_triangle', 't1', 'TEXTURE_TRIANGLE', 'TEST_ONLY', 'Triangle de TEST', 'TEST', 'CODES_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST'),
  ('c2a91000-0000-0000-0000-000000000002', 'test_horizon', 't1', 'HORIZON', 'TEST_ONLY', 'Horizons de TEST', 'TEST', 'CODES_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST'),
  ('c2a91000-0000-0000-0000-000000000003', 'test_redox', 't1', 'HYDROMORPHY_PEDOLOGICAL', 'TEST_ONLY', 'Oxydoréduction de TEST', 'TEST', 'CODES_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST'),
  ('c2a91000-0000-0000-0000-000000000004', 'test_wetland', 't1', 'WETLAND_REGULATORY', 'TEST_ONLY', 'Zone humide de TEST', 'TEST', 'CODES_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST'),
  ('c2a91000-0000-0000-0000-000000000005', 'test_reference', 't1', 'PEDOLOGICAL_REFERENCE', 'TEST_ONLY', 'Références de TEST', 'TEST', 'CODES_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST');
INSERT INTO ref.pedo_vocabulary_term (vocabulary_id, code, label) VALUES
  ('c2a91000-0000-0000-0000-000000000001', 'TA', 'classe A (TEST)'), ('c2a91000-0000-0000-0000-000000000001', 'TB', 'classe B (TEST)'),
  ('c2a91000-0000-0000-0000-000000000002', 'A', 'A (TEST)'), ('c2a91000-0000-0000-0000-000000000002', 'S', 'S (TEST)'),
  ('c2a91000-0000-0000-0000-000000000003', 'R1', 'rédox (TEST)'), ('c2a91000-0000-0000-0000-000000000004', 'W1', 'humide (TEST)'),
  ('c2a91000-0000-0000-0000-000000000005', 'P1', 'référence (TEST)'), ('c2a91000-0000-0000-0000-000000000005', 'P2', 'référence 2 (TEST)');
INSERT INTO ref.pedo_method_version (id, method_code, method_version, kind, project_role, title, source_citation, produces, specification, content_status, lifecycle_status,
                                     rights_basis, license, distribution_status, corroboration_status, source_status) VALUES
  ('c2a90000-0000-0000-0000-000000000001', 'test_texture_calc', 't1', 'CALCULATION', 'TEST_ONLY', 'Classe de texture (TEST)', 'TEST', ARRAY['TEXTURE_CLASS_FROM_GRANULOMETRY'],
   '{"vocabulary": "test_triangle@t1", "sum_tolerance": 1}', 'SPECIFICATION_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST'),
  ('c2a90000-0000-0000-0000-000000000002', 'test_ru', 't1', 'CALCULATION', 'TEST_ONLY', 'RU (TEST) v1', 'TEST', ARRAY['RU_HORIZON', 'RU_PROFILE'],
   '{"requires_bulk_density": true}', 'SPECIFICATION_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST'),
  ('c2a90000-0000-0000-0000-000000000003', 'test_ru', 't2', 'CALCULATION', 'TEST_ONLY', 'RU (TEST) v2', 'TEST', ARRAY['RU_HORIZON', 'RU_PROFILE'],
   '{"requires_bulk_density": true}', 'SPECIFICATION_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST'),
  ('c2a90000-0000-0000-0000-000000000004', 'test_norm_human', 't1', 'NORMALIZATION', 'TEST_ONLY', 'Normalisation humaine (TEST)', 'TEST',
   ARRAY['HORIZON_CODE', 'TEXTURE_FIELD', 'STRUCTURE', 'HUMUS_FORM', 'HUMUS_SIMPLIFIED', 'SLOPE_POSITION'], '{}', 'SPECIFICATION_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST'),
  ('c2a90000-0000-0000-0000-000000000005', 'test_norm_unadopted', 't1', 'NORMALIZATION', 'TEST_ONLY', 'Normalisation non adoptée (TEST)', 'TEST',
   ARRAY['HORIZON_CODE'], '{}', 'SPECIFICATION_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST'),
  ('c2a90000-0000-0000-0000-000000000006', 'test_interp', 't1', 'INTERPRETATION', 'TEST_ONLY', 'Interprétation (TEST)', 'TEST',
   ARRAY['HYDROMORPHY_PEDOLOGICAL', 'WETLAND_REGULATORY_ASSESSMENT', 'PEDOLOGICAL_REFERENCE_CANDIDATE'], '{}', 'SPECIFICATION_LOADED', 'CANDIDATE', 'TEST', 'TEST', 'TEST', 'TEST', 'TEST');

SELECT th.expect_error('C2A-R01', 'Version de méthode vide refusée',
  $q$INSERT INTO ref.pedo_method_version (method_code, method_version, kind, project_role, title, source_citation, produces, content_status, lifecycle_status,
                                          rights_basis, license, distribution_status, corroboration_status, source_status)
     VALUES ('test_x', ' ', 'CALCULATION', 'TEST_ONLY', 'x', 'x', ARRAY['RU_HORIZON'], 'METADATA_ONLY', 'CANDIDATE', 'x', 'x', 'x', 'x', 'x')$q$, '23514');
SELECT th.expect_error('C2A-R02', 'Propriétaire : réécriture du contenu d''une méthode refusée (nouvelle version obligatoire)',
  $q$UPDATE ref.pedo_method_version SET specification = '{"sum_tolerance": 2}' WHERE method_code = 'texture_class_aisne_jamagne_15'$q$, '42501');
SELECT th.expect_error('C2A-R03', 'Propriétaire : suppression d''une méthode refusée',
  $q$DELETE FROM ref.pedo_method_version WHERE method_code = 'ru_al_majou'$q$, '42501');
SELECT th.expect_error('C2A-R04', 'Propriétaire : code de référentiel immuable',
  $q$UPDATE ref.pedo_vocabulary_term SET label = 'autre' WHERE code = 'MULL'$q$, '42501');
SELECT th.expect_error('C2A-R05', 'Méthode REPLACED sans remplaçante refusée',
  $q$UPDATE ref.pedo_method_version SET lifecycle_status = 'REPLACED' WHERE id = 'c2a90000-0000-0000-0000-000000000003'$q$, '23514');

------------------------------------------------------------------------------
-- Données de départ (synthétiques) : ORG_B (bob), puis ORG_A (alice)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_error('C2A-R06', 'Application : écriture dans un référentiel de méthodes refusée',
  $q$INSERT INTO ref.pedo_method_version (method_code, method_version, kind, project_role, title, source_citation, produces, content_status, lifecycle_status,
                                          rights_basis, license, distribution_status, corroboration_status, source_status)
     VALUES ('test_app', '1', 'CALCULATION', 'TEST_ONLY', 'x', 'x', ARRAY['RU_HORIZON'], 'SPECIFICATION_LOADED', 'CANDIDATE', 'x', 'x', 'x', 'x', 'x')$q$, '42501');

SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('c2a00000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'Propriété C2a-B (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('c2a00001-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2a00000-0000-0000-0000-0000000000b1', 'C2B-P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES ('c2a00002-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2a00000-0000-0000-0000-0000000000b1', 'c2a00001-0000-0000-0000-0000000000b1', 'C2UB');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('c2a00003-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2a00000-0000-0000-0000-0000000000b1', 'c2a00002-0000-0000-0000-0000000000b1', 'c2a00001-0000-0000-0000-0000000000b1', 1, 1, '2020-01-01', 'C2UB', 'document');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, observation_type, confidence)
  VALUES ('c2a10000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2a00000-0000-0000-0000-0000000000b1', 'c2a00003-0000-0000-0000-0000000000b1',
          'OTHER', 'fiche TEST', '2026-05-12', 'AUGER', 'LOW');
INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, horizon_code_as_written, texture_as_written, texture_method, confidence)
  VALUES ('c2a20000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2a00000-0000-0000-0000-0000000000b1', 'c2a10000-0000-0000-0000-0000000000b1', 1,
          'A (TEST B)', 'LS (TEST B)', 'FIELD_TACTILE', 'LOW');

SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('c2a00000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété C2a-A (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('c2a00001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'C2A-P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('c2a00002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a00001-0000-0000-0000-0000000000a1', 'C2U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('c2a00003-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a00002-0000-0000-0000-000000000001', 'c2a00001-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'C2U1', 'document');
INSERT INTO core.field_visit (id, organization_id, property_id) VALUES ('c2a00006-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1');
INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, observed_on, observer_as_written)
  VALUES ('c2a00007-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a00006-0000-0000-0000-000000000001', 1, '2026-05-12', 'Observateur (test)');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_type,
                                   observed_depth_status, observed_depth_value, observed_depth_unit, stopping_reason, humus_as_written, confidence)
  VALUES ('c2a10000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a00003-0000-0000-0000-000000000001',
          'c2a00006-0000-0000-0000-000000000001', 'c2a00007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'AUGER', 'VALUE', 60, 'cm', 'TOOL_LIMIT', 'mull (TEST)', 'MEDIUM');
INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, lower_depth_value, depth_unit, lower_boundary_status,
                               horizon_code_as_written, texture_as_written, texture_method, coarse_fragments_as_written, coarse_fragments_value, coarse_fragments_unit,
                               coarse_fragments_basis, coarse_fragments_nature, coarse_fragments_method, coarse_fragments_reference, coarse_fragments_reference_page, coarse_fragments_confidence,
                               confidence) VALUES
  ('c2a20000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001', 1, 0, 20, 'cm', 'OBSERVED',
   'A (TEST)', 'LS (TEST)', 'FIELD_TACTILE', 'cailloux (TEST)', 15, 'pct', 'VISUAL_AREA', 'ESTIMATED', 'VISUAL_PROPORTION_CHART', 'USER_SUPPLIED_REFERENCE (TEST)', 'p. 1', 'LOW', 'LOW'),
  ('c2a20000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001', 2, 20, 40, 'cm', 'OBSERVED',
   'S (TEST)', 'LAB (TEST)', 'LABORATORY', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'MEDIUM'),
  ('c2a20000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001', 3, 40, 50, 'cm', 'OBSERVED',
   'S2 (TEST)', 'LAB2 (TEST)', 'LABORATORY', NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, 'MEDIUM'),
  ('c2a20000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001', 4, 50, 60, 'cm', 'OBSERVED',
   'C (TEST)', 'LA (TEST)', 'FIELD_TACTILE', 'graviers tamisés (TEST)', 20, 'pct', 'VOLUME', 'MEASURED', 'SIEVING', NULL, NULL, 'MEDIUM', 'MEDIUM');
INSERT INTO core.soil_measurement (id, organization_id, property_id, soil_observation_id, soil_horizon_id, measurement_source_kind, measurement_type, value, unit_code,
                                   method_kind, method_as_written, device_or_lab, measured_on, confidence) VALUES
  ('c2a30000-0000-0000-0000-000000000021', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001', 'c2a20000-0000-0000-0000-000000000002',
   'LAB_RESULT', 'CLAY_PERCENT', 20, 'pct', 'LABORATORY', 'pipette (TEST)', 'laboratoire TEST', '2026-06-01', 'HIGH'),
  ('c2a30000-0000-0000-0000-000000000022', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001', 'c2a20000-0000-0000-0000-000000000002',
   'LAB_RESULT', 'SILT_PERCENT', 40, 'pct', 'LABORATORY', 'pipette (TEST)', 'laboratoire TEST', '2026-06-01', 'HIGH'),
  ('c2a30000-0000-0000-0000-000000000023', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001', 'c2a20000-0000-0000-0000-000000000002',
   'LAB_RESULT', 'SAND_PERCENT', 40, 'pct', 'LABORATORY', 'tamisage (TEST)', 'laboratoire TEST', '2026-06-01', 'HIGH'),
  ('c2a30000-0000-0000-0000-000000000031', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001', 'c2a20000-0000-0000-0000-000000000003',
   'LAB_RESULT', 'CLAY_PERCENT', 20, 'pct', 'LABORATORY', 'pipette (TEST)', 'laboratoire TEST', '2026-06-01', 'HIGH'),
  ('c2a30000-0000-0000-0000-000000000032', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001', 'c2a20000-0000-0000-0000-000000000003',
   'LAB_RESULT', 'SILT_PERCENT', 30, 'pct', 'LABORATORY', 'pipette (TEST)', 'laboratoire TEST', '2026-06-01', 'HIGH'),
  ('c2a30000-0000-0000-0000-000000000033', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001', 'c2a20000-0000-0000-0000-000000000003',
   'LAB_RESULT', 'SAND_PERCENT', 40, 'pct', 'LABORATORY', 'tamisage (TEST)', 'laboratoire TEST', '2026-06-01', 'HIGH');
INSERT INTO core.soil_measurement (id, organization_id, property_id, soil_observation_id, soil_horizon_id, measurement_source_kind, measurement_type, value,
                                   method_kind, method_as_written, medium, measured_on, confidence) VALUES
  ('c2a30000-0000-0000-0000-000000000011', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001', 'c2a20000-0000-0000-0000-000000000002',
   'FIELD_MEASUREMENT', 'PH', 5.2, 'FIELD_METER', 'pH-mètre (TEST)', 'WATER', '2026-05-12', 'LOW');
INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, soil_observation_id, source_kind,
       slope_value, slope_unit, slope_method, slope_position_as_written, confidence) VALUES
  ('c2a40000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a00003-0000-0000-0000-000000000001',
   'c2a00006-0000-0000-0000-000000000001', 'c2a00007-0000-0000-0000-000000000001', 'c2a10000-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 10, 'slope_pct', 'CLINOMETER', '1/3 sup (TEST)', 'LOW');

INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', id, CASE WHEN user_id = '00000000-0000-0000-0000-0000000000a3' THEN 'write' ELSE 'read' END
    FROM core.membership WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id IN ('00000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000a4');
-- Décomptes de référence C1 (aucune donnée C1 ne doit être créée ni modifiée par C2a).
RESET ROLE;
CREATE TEMP TABLE c2a_c1_snapshot ON COMMIT DROP AS
  SELECT (SELECT count(*) FROM core.soil_measurement) AS measurements,
         (SELECT md5(string_agg(to_jsonb(h)::text, '' ORDER BY h.id)) FROM core.soil_horizon h WHERE h.property_id = 'c2a00000-0000-0000-0000-0000000000a1') AS horizons_md5,
         (SELECT md5(to_jsonb(o)::text) FROM core.soil_observation o WHERE o.id = 'c2a10000-0000-0000-0000-000000000001') AS observation_md5;
GRANT SELECT ON c2a_c1_snapshot TO foret_app;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

------------------------------------------------------------------------------
-- C2A-A — adoption des méthodes par l'organisation (décision humaine tracée)
------------------------------------------------------------------------------
SELECT th.expect_value('C2A-A01', 'Adoption par la gestionnaire : décideur posé par la base (le décideur fourni par le client est ignoré)',
  $q$WITH i AS (INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, decision_ref, reason, decided_by, decided_at)
     SELECT '00000000-0000-0000-0000-0000000000a1', v.id, 'ADOPTED', 'TEST', 'adoption de test', '00000000-0000-0000-0000-0000000000a3', '2000-01-01'
       FROM ref.pedo_method_version v
      WHERE v.method_code IN ('test_texture_calc', 'test_ru', 'test_norm_human', 'test_interp', 'texture_class_aisne_jamagne_15', 'ru_bruand_2004_texture_horizon',
                              'slope_unit_conversion', 'effective_depth', 'geppa_wetland_assessment', 'rp2008_reference_attachment', 'rp2008_humus_attachment')
     RETURNING decided_by, decided_at, lineage_id = id AS root)
     SELECT count(*) || '|' || count(*) FILTER (WHERE decided_by = '00000000-0000-0000-0000-0000000000a2' AND decided_at > '2001-01-01' AND root) FROM i$q$, '12|12');
SELECT th.expect_error('C2A-A02', 'Adoption sans motif refusée',
  $q$INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, reason)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a90000-0000-0000-0000-000000000005', 'ADOPTED', ' ')$q$, '23514');
SELECT th.expect_error('C2A-A03', 'Seconde adoption active de la même version refusée',
  $q$INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, reason)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a90000-0000-0000-0000-000000000001', 'ADOPTED', 'doublon')$q$, '23505');
SELECT th.expect_error('C2A-A04', 'Adoption d''une méthode inconnue refusée',
  $q$INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, reason)
     VALUES ('00000000-0000-0000-0000-0000000000a1', gen_random_uuid(), 'ADOPTED', 'x')$q$, '23514');

------------------------------------------------------------------------------
-- C2A-P — protocole granulométrique
------------------------------------------------------------------------------
SELECT th.expect_value('C2A-P01', 'Protocole granulométrique déclaré (fractions en µm, méthode, version) : lignée source posée par la base',
  $q$WITH i AS (INSERT INTO core.pedo_granulometry_protocol (id, organization_id, property_id, soil_observation_id, source_lineage_id, clay_upper_um, silt_upper_um, sand_upper_um,
                                                          fraction_basis, analysis_method_as_written, protocol_ref, protocol_version, laboratory_as_written, confidence)
     VALUES ('c2a60000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), 2, 50, 2000, 'FINE_EARTH_LT_2MM', 'pipette Robinson (TEST)', 'protocole TEST', 'v1', 'laboratoire TEST', 'HIGH')
     RETURNING source_lineage_id::text) SELECT * FROM i$q$, 'c2a10000-0000-0000-0000-000000000001');
SELECT th.expect_error('C2A-P02', 'Fractions incohérentes (limon < argile) refusées',
  $q$INSERT INTO core.pedo_granulometry_protocol (organization_id, property_id, soil_observation_id, source_lineage_id, clay_upper_um, silt_upper_um, sand_upper_um,
                                                 fraction_basis, analysis_method_as_written, protocol_ref, protocol_version, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001', gen_random_uuid(), 50, 2, 2000,
             'FINE_EARTH_LT_2MM', 'x', 'x', 'v1', 'LOW')$q$, '23514');
SELECT th.expect_error('C2A-P03', 'Protocole sans version refusé',
  $q$INSERT INTO core.pedo_granulometry_protocol (organization_id, property_id, soil_observation_id, source_lineage_id, clay_upper_um, silt_upper_um, sand_upper_um,
                                                 fraction_basis, analysis_method_as_written, protocol_ref, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-000000000001', gen_random_uuid(), 2, 50, 2000,
             'FINE_EARTH_LT_2MM', 'x', 'x', 'LOW')$q$, '23502');
SELECT th.expect_error('C2A-P04', 'Protocole citant une observation d''une autre organisation refusé',
  $q$INSERT INTO core.pedo_granulometry_protocol (organization_id, property_id, soil_observation_id, source_lineage_id, clay_upper_um, silt_upper_um, sand_upper_um,
                                                 fraction_basis, analysis_method_as_written, protocol_ref, protocol_version, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a10000-0000-0000-0000-0000000000b1', gen_random_uuid(), 2, 50, 2000,
             'FINE_EARTH_LT_2MM', 'x', 'x', 'v1', 'LOW')$q$, '23503');

------------------------------------------------------------------------------
-- C2A-N — normalisations (valeur source copiée par la base ; brut jamais écrasé)
------------------------------------------------------------------------------
SELECT th.expect_value('C2A-N01', 'Normalisation humaine d''un code d''horizon : valeur source copiée par la base (la valeur fournie est ignorée), décideur posé',
  $q$WITH i AS (INSERT INTO core.pedo_normalization (id, organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, source_value_as_written,
                                                  method_version_id, basis, vocabulary_id, term_code, result_status, confidence)
     VALUES ('c2a70000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon',
             'c2a20000-0000-0000-0000-000000000001', gen_random_uuid(), 'HORIZON_CODE', 'VALEUR INVENTÉE', 'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT',
             'c2a91000-0000-0000-0000-000000000002', 'A', 'NORMALIZED', 'MEDIUM')
     RETURNING source_value_as_written || '|' || term_code || '|' || decided_by || '|' || (source_lineage_id = 'c2a20000-0000-0000-0000-000000000001')::text) SELECT * FROM i$q$,
  'A (TEST)|A|00000000-0000-0000-0000-0000000000a2|true');
INSERT INTO core.pedo_normalization (id, organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                     vocabulary_id, term_code, result_status, confidence) VALUES
  ('c2a70000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000004',
   gen_random_uuid(), 'TEXTURE_FIELD', 'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000001', 'TB', 'NORMALIZED', 'LOW'),
  ('c2a70000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000001',
   gen_random_uuid(), 'TEXTURE_FIELD', 'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000001', 'TA', 'NORMALIZED', 'LOW');
SELECT th.expect_value('C2A-N02', 'Brut C1 jamais écrasé : horizons et observation identiques, aucune mesure créée',
  $q$SELECT ((SELECT md5(string_agg(to_jsonb(h)::text, '' ORDER BY h.id)) FROM core.soil_horizon h WHERE h.property_id = 'c2a00000-0000-0000-0000-0000000000a1') = s.horizons_md5)::text || '|' ||
            ((SELECT md5(to_jsonb(o)::text) FROM core.soil_observation o WHERE o.id = 'c2a10000-0000-0000-0000-000000000001') = s.observation_md5)::text || '|' ||
            ((SELECT count(*) FROM core.soil_measurement) = s.measurements)::text FROM c2a_c1_snapshot s$q$, 'true|true|true');
SELECT th.expect_error('C2A-N03', 'Méthode non adoptée par l''organisation refusée',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'HORIZON_CODE',
             'c2a90000-0000-0000-0000-000000000005', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000002', 'S', 'NORMALIZED', 'LOW')$q$, '23514');
SELECT th.expect_error('C2A-N04', 'Méthode inconnue refusée',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'HORIZON_CODE',
             gen_random_uuid(), 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000002', 'S', 'NORMALIZED', 'LOW')$q$, '23503');
SELECT th.expect_error('C2A-N05', 'Dérivé sans méthode refusé',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, basis,
                                          vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'HORIZON_CODE',
             'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000002', 'S', 'NORMALIZED', 'LOW')$q$, '23503');
SELECT th.expect_error('C2A-N06', 'Texture de laboratoire normalisée comme texture de terrain refusée (granulométrie ≠ toucher)',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000002', gen_random_uuid(), 'TEXTURE_FIELD',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000001', 'TA', 'NORMALIZED', 'LOW')$q$, '23514');
SELECT th.expect_error('C2A-N07', 'Valeur source vide normalisée refusée (NON_EVALUABLE attendu)',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000001', gen_random_uuid(), 'STRUCTURE',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000002', 'A', 'NORMALIZED', 'LOW')$q$, '23514');
SELECT th.expect_error('C2A-N08', 'NON_EVALUABLE sans motif refusé',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000001', gen_random_uuid(), 'STRUCTURE',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'NON_EVALUABLE', 'UNKNOWN')$q$, '23514');
SELECT th.expect_value('C2A-N09', 'NON_EVALUABLE motivé accepté (valeur source vide conservée vide)',
  $q$WITH i AS (INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                                  result_status, reason_code, missing_criteria, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000001', gen_random_uuid(), 'STRUCTURE',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'NON_EVALUABLE', 'SOURCE_VALUE_EMPTY', ARRAY['structure_as_written'], 'UNKNOWN')
     RETURNING coalesce(source_value_as_written, 'NULL') || '|' || result_status || '|' || coalesce(term_code, 'NULL')) SELECT * FROM i$q$, 'NULL|NON_EVALUABLE|NULL');
SELECT th.expect_error('C2A-N10', 'Attribut sans objet pour la source (humus sur un horizon) refusé',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000001', gen_random_uuid(), 'HUMUS_SIMPLIFIED',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', (SELECT id FROM ref.pedo_vocabulary WHERE code = 'humus_simplified'), 'MULL', 'NORMALIZED', 'LOW')$q$, '23514');
SELECT th.expect_error('C2A-N11', 'Référentiel hors sujet (triangle pour un code d''horizon) refusé',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'HORIZON_CODE',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000001', 'TA', 'NORMALIZED', 'LOW')$q$, '23514');
SELECT th.expect_error('C2A-N12', 'Code RP 2008 non chargé (métadonnées seules) : normalisation impossible',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'HORIZON_CODE',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', (SELECT id FROM ref.pedo_vocabulary WHERE code = 'rp2008_horizon'), 'A', 'NORMALIZED', 'LOW')$q$, '23514');
SELECT th.expect_error('C2A-N13', 'Faux décideur : décideur fourni sans décision humaine refusé',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence, decided_by, decided_at)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'HORIZON_CODE',
             'c2a90000-0000-0000-0000-000000000004', 'RULE_TABLE', 'c2a91000-0000-0000-0000-000000000002', 'S', 'NORMALIZED', 'LOW',
             '00000000-0000-0000-0000-0000000000a2', now())$q$, '42501');
SELECT th.expect_error('C2A-N14', 'Source d''une autre organisation refusée (même organisation)',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-0000000000b1', gen_random_uuid(), 'HORIZON_CODE',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000002', 'A', 'NORMALIZED', 'LOW')$q$, '23503');
SELECT th.expect_value('C2A-N15', 'Humus simplifié : rattachement humain explicite seulement (MULL) ; valeur source conservée',
  $q$WITH i AS (INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                                  vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001', gen_random_uuid(), 'HUMUS_SIMPLIFIED',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', (SELECT id FROM ref.pedo_vocabulary WHERE code = 'humus_simplified'), 'MULL', 'NORMALIZED', 'LOW')
     RETURNING source_value_as_written || '|' || term_code || '|' || basis) SELECT * FROM i$q$, 'mull (TEST)|MULL|HUMAN_ASSIGNMENT');

------------------------------------------------------------------------------
-- C2A-K — calculs (méthode exécutable seulement ; NON_EVALUABLE sinon ; jamais une mesure)
------------------------------------------------------------------------------
INSERT INTO core.pedo_calculation_run (id, organization_id, property_id, method_version_id, engine_name, engine_version, parameters) VALUES
  ('c2a50000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1',
   (SELECT id FROM ref.pedo_method_version WHERE method_code = 'texture_class_aisne_jamagne_15'), 'engine-test', '0.0.1', '{}'),
  ('c2a50000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a90000-0000-0000-0000-000000000001', 'engine-test', '0.0.1', '{}'),
  ('c2a50000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a90000-0000-0000-0000-000000000002', 'engine-test', '0.0.1', '{}'),
  ('c2a50000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1',
   (SELECT id FROM ref.pedo_method_version WHERE method_code = 'ru_bruand_2004_texture_horizon'), 'engine-test', '0.0.1', '{}'),
  ('c2a50000-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1',
   (SELECT id FROM ref.pedo_method_version WHERE method_code = 'slope_unit_conversion'), 'engine-test', '0.0.1', '{}'),
  ('c2a50000-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a90000-0000-0000-0000-000000000003', 'engine-test', '0.0.1', '{}');
SELECT th.expect_error('C2A-K00', 'Exécution de calcul avec une méthode non adoptée refusée',
  $q$INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', (SELECT id FROM ref.pedo_method_version WHERE method_code = 'ru_al_majou'), 'e', '1')$q$, '23514');
SELECT th.expect_error('C2A-K01', 'Triangle AISNE_JAMAGNE_15 non exécuté sans frontières : classe calculée refusée',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             vocabulary_id, value_code, inputs_snapshot, input_measurement_ids, granulometry_protocol_id, texture_source)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000001', 'TEXTURE_CLASS_FROM_GRANULOMETRY',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000002', gen_random_uuid(), 'COMPUTED', 'c2a91000-0000-0000-0000-000000000001', 'TA', '{}',
             ARRAY['c2a30000-0000-0000-0000-000000000021', 'c2a30000-0000-0000-0000-000000000022', 'c2a30000-0000-0000-0000-000000000023']::uuid[],
             'c2a60000-0000-0000-0000-000000000001', 'GRANULOMETRY_CALCULATED')$q$, '23514');
SELECT th.expect_value('C2A-K02', 'TEXTURE_CALCULATION = NON_EVALUABLE (frontières et tolérance non établies) : critères manquants, empreinte posée par la base',
  $q$WITH i AS (INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                                     reason_code, missing_criteria, inputs_snapshot, inputs_hash)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000001', 'TEXTURE_CLASS_FROM_GRANULOMETRY',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000002', gen_random_uuid(), 'NON_EVALUABLE', 'METHOD_METADATA_ONLY', ARRAY['triangle_boundaries', 'sum_tolerance'],
             '{"clay": 20, "silt": 40, "sand": 40}', 'empreinte inventée')
     RETURNING value_status || '|' || coalesce(value_code, 'NULL') || '|' || (inputs_hash ~ '^[0-9a-f]{64}$')::text) SELECT * FROM i$q$, 'NON_EVALUABLE|NULL|true');
SELECT th.expect_error('C2A-K03', 'NON_EVALUABLE transformé en 0 refusé (0 ≠ inconnu)',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, reason_code, inputs_snapshot)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000004', 'RU_HORIZON',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'NON_EVALUABLE', 0, 'mm', 'METHOD_METADATA_ONLY', '{}')$q$, '23514');
SELECT th.expect_value('C2A-K04', 'Classe de texture calculée (méthode TEST exécutable) : 3 mesures, protocole, somme dans la tolérance',
  $q$WITH i AS (INSERT INTO core.pedo_calculated_value (id, organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                                     vocabulary_id, value_code, inputs_snapshot, input_measurement_ids, granulometry_protocol_id, texture_source)
     VALUES ('c2a80000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000002',
             'TEXTURE_CLASS_FROM_GRANULOMETRY', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000002', gen_random_uuid(), 'COMPUTED', 'c2a91000-0000-0000-0000-000000000001', 'TA',
             '{"clay": 20, "silt": 40, "sand": 40}',
             ARRAY['c2a30000-0000-0000-0000-000000000021', 'c2a30000-0000-0000-0000-000000000022', 'c2a30000-0000-0000-0000-000000000023']::uuid[],
             'c2a60000-0000-0000-0000-000000000001', 'GRANULOMETRY_CALCULATED')
     RETURNING value_code || '|' || texture_source) SELECT * FROM i$q$, 'TA|GRANULOMETRY_CALCULATED');
SELECT th.expect_error('C2A-K05', 'Classe de texture sans protocole granulométrique refusée',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             vocabulary_id, value_code, inputs_snapshot, input_measurement_ids, texture_source)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000002', 'TEXTURE_CLASS_FROM_GRANULOMETRY',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000002', gen_random_uuid(), 'COMPUTED', 'c2a91000-0000-0000-0000-000000000001', 'TA', '{}',
             ARRAY['c2a30000-0000-0000-0000-000000000021', 'c2a30000-0000-0000-0000-000000000022', 'c2a30000-0000-0000-0000-000000000023']::uuid[], 'GRANULOMETRY_CALCULATED')$q$, '23514');
SELECT th.expect_error('C2A-K06', 'Classe de texture avec un pH à la place d''une fraction refusée',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             vocabulary_id, value_code, inputs_snapshot, input_measurement_ids, granulometry_protocol_id, texture_source)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000002', 'TEXTURE_CLASS_FROM_GRANULOMETRY',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000002', gen_random_uuid(), 'COMPUTED', 'c2a91000-0000-0000-0000-000000000001', 'TA', '{}',
             ARRAY['c2a30000-0000-0000-0000-000000000021', 'c2a30000-0000-0000-0000-000000000022', 'c2a30000-0000-0000-0000-000000000011']::uuid[],
             'c2a60000-0000-0000-0000-000000000001', 'GRANULOMETRY_CALCULATED')$q$, '23514');
SELECT th.expect_error('C2A-K07', 'Somme granulométrique hors tolérance de la méthode (90 %) refusée, jamais renormalisée',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             vocabulary_id, value_code, inputs_snapshot, input_measurement_ids, granulometry_protocol_id, texture_source)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000002', 'TEXTURE_CLASS_FROM_GRANULOMETRY',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000003', gen_random_uuid(), 'COMPUTED', 'c2a91000-0000-0000-0000-000000000001', 'TA', '{}',
             ARRAY['c2a30000-0000-0000-0000-000000000031', 'c2a30000-0000-0000-0000-000000000032', 'c2a30000-0000-0000-0000-000000000033']::uuid[],
             'c2a60000-0000-0000-0000-000000000001', 'GRANULOMETRY_CALCULATED')$q$, '23514');
SELECT th.expect_error('C2A-K08', 'Mesures d''un autre horizon que la source refusées',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             vocabulary_id, value_code, inputs_snapshot, input_measurement_ids, granulometry_protocol_id, texture_source)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000002', 'TEXTURE_CLASS_FROM_GRANULOMETRY',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000003', gen_random_uuid(), 'COMPUTED', 'c2a91000-0000-0000-0000-000000000001', 'TA', '{}',
             ARRAY['c2a30000-0000-0000-0000-000000000021', 'c2a30000-0000-0000-0000-000000000022', 'c2a30000-0000-0000-0000-000000000023']::uuid[],
             'c2a60000-0000-0000-0000-000000000001', 'GRANULOMETRY_CALCULATED')$q$, '23514');
SELECT th.expect_error('C2A-K09', 'Texture tactile utilisée comme granulométrie (classe calculée depuis le toucher) refusée',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             vocabulary_id, value_code, inputs_snapshot, texture_source)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000002', 'TEXTURE_CLASS_FROM_GRANULOMETRY',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000001', gen_random_uuid(), 'COMPUTED', 'c2a91000-0000-0000-0000-000000000001', 'TA', '{}', 'FIELD_NORMALIZED')$q$, '23514');
SELECT th.expect_error('C2A-K10', 'Éléments grossiers de surface (planche) requalifiés en volume pour la RU refusés',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000003', 'RU_HORIZON',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000001', gen_random_uuid(), 'COMPUTED', 25, 'mm', '{}', 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME')$q$, '23514');
SELECT th.expect_error('C2A-K11', 'RU calculée avec une proportion surfacique déclarée refusée',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000003', 'RU_HORIZON',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000001', gen_random_uuid(), 'COMPUTED', 25, 'mm', '{}', 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VISUAL_AREA')$q$, '23514');
SELECT th.expect_error('C2A-K12', 'RU sans densité apparente alors que la méthode l''exige refusée',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, inputs_snapshot, texture_source, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000003', 'RU_HORIZON',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'COMPUTED', 12.5, 'mm', '{}', 'FIELD_NORMALIZED', 'VOLUME')$q$, '23514');
SELECT th.expect_error('C2A-K13', 'Densité apparente déclarée mesurée sans mesure de l''horizon refusée (valeur tabulée ≠ mesure)',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000003', 'RU_HORIZON',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'COMPUTED', 12.5, 'mm', '{}', 'FIELD_NORMALIZED', 'MEASURED_BULK_DENSITY', 'VOLUME')$q$, '23514');
SELECT th.expect_error('C2A-K14', 'RU avec une texture de terrain non normalisée refusée',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000003', 'RU_HORIZON',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000002', gen_random_uuid(), 'COMPUTED', 12.5, 'mm', '{}', 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME')$q$, '23514');
SELECT th.expect_value('C2A-K15', 'RU d''horizon calculée (méthode TEST) : densité de référence (≠ mesurée), volume, texture normalisée, intermédiaires et hypothèses conservés',
  $q$WITH i AS (INSERT INTO core.pedo_calculated_value (id, organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                                     value_numeric, unit_code, uncertainty_low, uncertainty_high, inputs_snapshot, intermediates, assumptions, texture_source,
                                                     bulk_density_nature, coarse_fragments_basis_used, depth_top_cm, depth_bottom_cm)
     VALUES ('c2a80000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000003',
             'RU_HORIZON', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'COMPUTED', 12.5, 'mm', 10, 15,
             '{"texture": "TB@test_triangle@t1", "thickness_cm": 10, "coarse_volume_pct": 20, "bulk_density": "REFERENCE"}', '{"fine_earth_factor": 0.8}',
             ARRAY['densité apparente tabulée (TEST)'], 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME', 50, 60)
     RETURNING value_numeric || '|' || unit_code || '|' || bulk_density_nature || '|' || coarse_fragments_basis_used || '|' || (source_lineage_id = source_record_id)::text) SELECT * FROM i$q$,
  '12.5000|mm|REFERENCE_BULK_DENSITY|VOLUME|true');
SELECT th.expect_value('C2A-K16', 'RU refusée si données manquantes : NON_EVALUABLE (proportion surfacique seule) accepté avec critère manquant',
  $q$WITH i AS (INSERT INTO core.pedo_calculated_value (id, organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                                     missing_criteria, inputs_snapshot, coarse_fragments_basis_used)
     VALUES ('c2a80000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000003',
             'RU_HORIZON', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000001', gen_random_uuid(), 'NON_EVALUABLE', ARRAY['coarse_fragments_volume_pct', 'bulk_density'],
             '{"coarse_fragments": "VISUAL_AREA 15 %"}', 'VISUAL_AREA')
     RETURNING value_status || '|' || coalesce(value_numeric::text, 'NULL')) SELECT * FROM i$q$, 'NON_EVALUABLE|NULL');
SELECT th.expect_error('C2A-K17', 'Bruand 2004 (méthode principale adoptée mais METADATA_ONLY) : RU calculée refusée',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, inputs_snapshot, texture_source, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000004', 'RU_HORIZON',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'COMPUTED', 12.5, 'mm', '{}', 'FIELD_NORMALIZED', 'VOLUME')$q$, '23514');
SELECT th.expect_error('C2A-K18', 'PARTIAL_RESULT sans critère manquant refusé',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000003', 'RU_PROFILE',
             'soil_observation', 'c2a10000-0000-0000-0000-000000000001', gen_random_uuid(), 'PARTIAL_RESULT', 12.5, 'mm', '{}', 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME')$q$, '23514');
SELECT th.expect_error('C2A-K18b', 'RU de profil sans RU d''horizon citées refusée (aucune extrapolation)',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, missing_criteria, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000003', 'RU_PROFILE',
             'soil_observation', 'c2a10000-0000-0000-0000-000000000001', gen_random_uuid(), 'PARTIAL_RESULT', 40, 'mm', ARRAY['x'], '{}', 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME')$q$, '23514');
SELECT th.expect_value('C2A-K19', 'RU de profil PARTIAL_RESULT : horizons connus seulement, sans extrapolation, critères manquants',
  $q$WITH i AS (INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                                     value_numeric, unit_code, missing_criteria, inputs_snapshot, intermediates, texture_source, bulk_density_nature, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000003', 'RU_PROFILE',
             'soil_observation', 'c2a10000-0000-0000-0000-000000000001', gen_random_uuid(), 'PARTIAL_RESULT', 12.5, 'mm',
             ARRAY['horizon_1:coarse_fragments_volume_pct', 'horizon_2:texture', 'horizon_3:texture'], '{"horizons": 4}', '{"summed_values": ["c2a80000-0000-0000-0000-000000000001"]}',
             'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME')
     RETURNING value_status || '|' || cardinality(missing_criteria)) SELECT * FROM i$q$, 'PARTIAL_RESULT|3');
SELECT th.expect_error('C2A-K20', 'Quantité non produite par la méthode (pente avec une méthode RU) refusée',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, inputs_snapshot)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000003', 'SLOPE_DEGREE',
             'site_topography_observation', 'c2a40000-0000-0000-0000-000000000001', gen_random_uuid(), 'COMPUTED', 5.7, 'deg', '{}')$q$, '23514');
SELECT th.expect_value('C2A-K21', 'Conversion de pente (méthode exacte chargée) : 10 % → degrés',
  $q$WITH i AS (INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                                     value_numeric, unit_code, inputs_snapshot)
     SELECT '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000005', 'SLOPE_DEGREE',
             'site_topography_observation', t.id, gen_random_uuid(), 'COMPUTED', round(degrees(atan(t.slope_value / 100))::numeric, 4), 'deg',
             jsonb_build_object('slope_value', t.slope_value, 'slope_unit', t.slope_unit)
       FROM core.site_topography_observation t WHERE t.id = 'c2a40000-0000-0000-0000-000000000001'
     RETURNING value_numeric || '|' || unit_code) SELECT * FROM i$q$, '5.7106|deg');
SELECT th.expect_error('C2A-K22', 'Valeur numérique sans unité refusée',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, inputs_snapshot)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000005', 'SLOPE_DEGREE',
             'site_topography_observation', 'c2a40000-0000-0000-0000-000000000001', gen_random_uuid(), 'COMPUTED', 5.7, '{}')$q$, '23514');
SELECT th.expect_value('C2A-K23', 'Calcul ≠ mesure : aucune mesure C1 créée ; horizon source inchangé',
  $q$SELECT ((SELECT count(*) FROM core.soil_measurement) = s.measurements)::text || '|' ||
            ((SELECT md5(string_agg(to_jsonb(h)::text, '' ORDER BY h.id)) FROM core.soil_horizon h WHERE h.property_id = 'c2a00000-0000-0000-0000-0000000000a1') = s.horizons_md5)::text
     FROM c2a_c1_snapshot s$q$, 'true|true');

------------------------------------------------------------------------------
-- C2A-I — interprétations (POSSIBLE / PROBABLE / AMBIGUOUS / PARTIAL_MATCH / NON_EVALUABLE), preuves
------------------------------------------------------------------------------
SELECT th.expect_value('C2A-I01', 'Hydromorphie PÉDOLOGIQUE (méthode TEST) : PROBABLE ; version d''UG posée par la base',
  $q$WITH i AS (INSERT INTO core.pedo_assessment (id, organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                               result_status, vocabulary_id, result_code, confidence)
     VALUES ('c2ab0000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'HYDROMORPHY_PEDOLOGICAL',
             'soil_observation', 'c2a10000-0000-0000-0000-000000000001', gen_random_uuid(), 'c2a90000-0000-0000-0000-000000000006', 'RULE_METHOD',
             'PROBABLE', 'c2a91000-0000-0000-0000-000000000003', 'R1', 'LOW')
     RETURNING result_status || '|' || result_code || '|' || management_unit_version_id) SELECT * FROM i$q$, 'PROBABLE|R1|c2a00003-0000-0000-0000-000000000001');
SELECT th.expect_error('C2A-I02', 'Hydromorphie pédologique qualifiée avec le référentiel zone humide refusée (domaines séparés)',
  $q$INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                       result_status, vocabulary_id, result_code, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'HYDROMORPHY_PEDOLOGICAL', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), 'c2a90000-0000-0000-0000-000000000006', 'RULE_METHOD', 'PROBABLE', 'c2a91000-0000-0000-0000-000000000004', 'W1', 'LOW')$q$, '23514');
SELECT th.expect_error('C2A-I03', 'Zone humide réglementaire qualifiée avec le référentiel d''oxydoréduction refusée',
  $q$INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                       result_status, vocabulary_id, result_code, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'WETLAND_REGULATORY_ASSESSMENT', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), 'c2a90000-0000-0000-0000-000000000006', 'RULE_METHOD', 'POSSIBLE', 'c2a91000-0000-0000-0000-000000000003', 'R1', 'LOW')$q$, '23514');
SELECT th.expect_error('C2A-I04', 'Zone humide GEPPA (critères non chargés) : qualification POSSIBLE refusée',
  $q$INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                       result_status, vocabulary_id, result_code, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'WETLAND_REGULATORY_ASSESSMENT', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), (SELECT id FROM ref.pedo_method_version WHERE method_code = 'geppa_wetland_assessment'), 'RULE_METHOD', 'POSSIBLE',
             'c2a91000-0000-0000-0000-000000000004', 'W1', 'LOW')$q$, '23514');
SELECT th.expect_value('C2A-I05', 'Zone humide GEPPA : NON_EVALUABLE motivé accepté, distinct de l''hydromorphie pédologique',
  $q$WITH i AS (INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                               result_status, reason_code, missing_criteria, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'WETLAND_REGULATORY_ASSESSMENT', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), (SELECT id FROM ref.pedo_method_version WHERE method_code = 'geppa_wetland_assessment'), 'RULE_METHOD', 'NON_EVALUABLE', 'METHOD_METADATA_ONLY',
             ARRAY['geppa_criteria_not_loaded'], 'UNKNOWN') RETURNING 1)
     SELECT (SELECT count(*) FROM i) || '|' || (SELECT string_agg(DISTINCT subject, ',' ORDER BY subject) FROM core.pedo_assessment WHERE source_record_id = 'c2a10000-0000-0000-0000-000000000001')$q$,
  '1|HYDROMORPHY_PEDOLOGICAL');
SELECT th.expect_error('C2A-I06', 'Profondeur exploitable chiffrée sans méthode adoptée exécutable refusée',
  $q$INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                       result_status, result_value, result_unit, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'EFFECTIVE_DEPTH', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), (SELECT id FROM ref.pedo_method_version WHERE method_code = 'effective_depth'), 'RULE_METHOD', 'DETERMINED', 60, 'cm', 'LOW')$q$, '23514');
SELECT th.expect_error('C2A-I07', 'Profondeur exploitable avec une méthode qui ne la produit pas refusée',
  $q$INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                       result_status, result_value, result_unit, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'EFFECTIVE_DEPTH', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), 'c2a90000-0000-0000-0000-000000000006', 'RULE_METHOD', 'DETERMINED', 60, 'cm', 'LOW')$q$, '23514');
INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                  result_status, reason_code, missing_criteria, confidence)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'EFFECTIVE_DEPTH', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
          gen_random_uuid(), (SELECT id FROM ref.pedo_method_version WHERE method_code = 'effective_depth'), 'RULE_METHOD', 'NON_EVALUABLE', 'NO_ADOPTED_METHOD',
          ARRAY['effective_depth_method', 'limiting_feature_identified'], 'UNKNOWN');
SELECT th.expect_value('C2A-I08', 'Arrêt de tarière ≠ profondeur exploitable : profondeur observée inchangée, aucune profondeur exploitable chiffrée',
  $q$SELECT (SELECT observed_depth_value || ':' || stopping_reason FROM core.soil_observation WHERE id = 'c2a10000-0000-0000-0000-000000000001') || '|' ||
            (SELECT count(*) FILTER (WHERE result_value IS NOT NULL) || ':' || count(*) FILTER (WHERE result_status = 'NON_EVALUABLE')
               FROM core.pedo_assessment WHERE subject = 'EFFECTIVE_DEPTH')$q$, '60.00:TOOL_LIMIT|0:1');
SELECT th.expect_value('C2A-I09', 'Rattachement de référence AMBIGUOUS : groupe d''alternatives posé par la base, aucun type attribué',
  $q$WITH i AS (INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                               result_status, confidence, alternative_group_id)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'PEDOLOGICAL_REFERENCE_CANDIDATE', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), 'c2a90000-0000-0000-0000-000000000006', 'RULE_METHOD', 'AMBIGUOUS', 'LOW', gen_random_uuid())
     RETURNING (alternative_group_id = id)::text || '|' || coalesce(result_code, 'NULL')) SELECT * FROM i$q$, 'true|NULL');
SELECT th.expect_error('C2A-I10', 'PARTIAL_MATCH sans critère manquant refusé',
  $q$INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                       result_status, vocabulary_id, result_code, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'PEDOLOGICAL_REFERENCE_CANDIDATE', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), 'c2a90000-0000-0000-0000-000000000006', 'RULE_METHOD', 'PARTIAL_MATCH', 'c2a91000-0000-0000-0000-000000000005', 'P1', 'LOW')$q$, '23514');
SELECT th.expect_value('C2A-I11', 'Jugement humain : décideur posé par la base',
  $q$WITH i AS (INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                               result_status, vocabulary_id, result_code, missing_criteria, confidence, decided_by, decided_at)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'PEDOLOGICAL_REFERENCE_CANDIDATE', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), 'c2a90000-0000-0000-0000-000000000006', 'HUMAN_JUDGEMENT', 'PARTIAL_MATCH', 'c2a91000-0000-0000-0000-000000000005', 'P2',
             ARRAY['profil complet'], 'LOW', '00000000-0000-0000-0000-0000000000a4', '2000-01-01')
     RETURNING decided_by::text) SELECT * FROM i$q$, '00000000-0000-0000-0000-0000000000a2');
SELECT th.expect_error('C2A-I12', 'Faux validateur : règle avec décideur déclaré refusée',
  $q$INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                       result_status, vocabulary_id, result_code, confidence, decided_by, decided_at)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'PEDOLOGICAL_REFERENCE_CANDIDATE', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), 'c2a90000-0000-0000-0000-000000000006', 'RULE_METHOD', 'POSSIBLE', 'c2a91000-0000-0000-0000-000000000005', 'P1', 'LOW',
             '00000000-0000-0000-0000-0000000000a2', now())$q$, '42501');
SELECT th.expect_error('C2A-I13', 'RP 2008 (D-6) : rattachement PROBABLE refusé (critères non chargés) — aucun type automatique',
  $q$INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                       result_status, vocabulary_id, result_code, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'PEDOLOGICAL_REFERENCE_CANDIDATE', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), (SELECT id FROM ref.pedo_method_version WHERE method_code = 'rp2008_reference_attachment'), 'RULE_METHOD', 'PROBABLE',
             'c2a91000-0000-0000-0000-000000000005', 'P1', 'LOW')$q$, '23514');
SELECT th.expect_error('C2A-I14', 'Humus RP 2008 (D-33) : rattachement MULL par règle refusé (critères non chargés)',
  $q$INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                       result_status, vocabulary_id, result_code, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'HUMUS_SIMPLIFIED', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), (SELECT id FROM ref.pedo_method_version WHERE method_code = 'rp2008_humus_attachment'), 'RULE_METHOD', 'PROBABLE',
             (SELECT id FROM ref.pedo_vocabulary WHERE code = 'humus_simplified'), 'MULL', 'LOW')$q$, '23514');
SELECT th.expect_value('C2A-I15', 'Humus RP 2008 : NON_EVALUABLE avec critères manquants accepté',
  $q$WITH i AS (INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                               result_status, missing_criteria, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'HUMUS_FORM', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
             gen_random_uuid(), (SELECT id FROM ref.pedo_method_version WHERE method_code = 'rp2008_humus_attachment'), 'RULE_METHOD', 'NON_EVALUABLE',
             ARRAY['OL', 'OF', 'OH', 'A_structure'], 'UNKNOWN') RETURNING result_status) SELECT * FROM i$q$, 'NON_EVALUABLE');
SELECT th.expect_value('C2A-E01', 'Preuves : horizon et mesure (même propriété) en appui, critère manquant sans objet',
  $q$WITH i AS (INSERT INTO core.pedo_evidence (organization_id, property_id, assessment_id, evidence_entity, evidence_record_id, evidence_role, criterion_code) VALUES
       ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2ab0000-0000-0000-0000-000000000001', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000002', 'SUPPORTS', 'redox_features'),
       ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2ab0000-0000-0000-0000-000000000001', 'soil_measurement', 'c2a30000-0000-0000-0000-000000000011', 'CONTEXT', 'ph'),
       ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2ab0000-0000-0000-0000-000000000001', NULL, NULL, 'MISSING', 'depth_of_appearance')
     RETURNING 1) SELECT count(*)::text FROM i$q$, '3');
SELECT th.expect_error('C2A-E02', 'Preuve MISSING citant un enregistrement refusée',
  $q$INSERT INTO core.pedo_evidence (organization_id, property_id, assessment_id, evidence_entity, evidence_record_id, evidence_role, criterion_code)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2ab0000-0000-0000-0000-000000000001', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000002', 'MISSING', 'x')$q$, '23514');
SELECT th.expect_error('C2A-E03', 'Preuve d''une autre organisation refusée',
  $q$INSERT INTO core.pedo_evidence (organization_id, property_id, assessment_id, evidence_entity, evidence_record_id, evidence_role, criterion_code)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2ab0000-0000-0000-0000-000000000001', 'soil_horizon', 'c2a20000-0000-0000-0000-0000000000b1', 'SUPPORTS', 'x')$q$, '23503');

------------------------------------------------------------------------------
-- C2A-H — historique : correction, méthode remplacée, source C1 corrigée (STALE_SOURCE)
------------------------------------------------------------------------------
INSERT INTO core.pedo_normalization (id, organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                     vocabulary_id, term_code, result_status, confidence, supersedes_id, supersede_reason)
  VALUES ('c2a70000-0000-0000-0000-000000000011', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon',
          'c2a20000-0000-0000-0000-000000000001', gen_random_uuid(), 'HORIZON_CODE', 'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT',
          'c2a91000-0000-0000-0000-000000000002', 'S', 'NORMALIZED', 'LOW', 'c2a70000-0000-0000-0000-000000000001', 'relecture (TEST)');
SELECT th.expect_value('C2A-H01', 'Correction d''une normalisation : ancien clos et conservé, même lignée',
  $q$SELECT (SELECT (lineage_id = 'c2a70000-0000-0000-0000-000000000001')::text || ':' || term_code FROM core.pedo_normalization WHERE id = 'c2a70000-0000-0000-0000-000000000011') || '|' ||
            (SELECT (superseded_at IS NOT NULL)::text || ':' || term_code FROM core.pedo_normalization WHERE id = 'c2a70000-0000-0000-0000-000000000001')$q$, 'true:S|true:A');
SELECT th.expect_error('C2A-H02', 'Correction sans motif refusée',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence, supersedes_id)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000001', gen_random_uuid(), 'HORIZON_CODE',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000002', 'A', 'NORMALIZED', 'LOW', 'c2a70000-0000-0000-0000-000000000011')$q$, '23514');
SELECT th.expect_error('C2A-H03', 'Correction changeant de source refusée',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence, supersedes_id, supersede_reason)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'HORIZON_CODE',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000002', 'A', 'NORMALIZED', 'LOW', 'c2a70000-0000-0000-0000-000000000011', 'x')$q$, '23514');
SELECT th.expect_error('C2A-H04', 'superseded_at fourni par le client refusé',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence, superseded_at)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'HORIZON_CODE',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000002', 'A', 'NORMALIZED', 'LOW', now())$q$, '42501');
SELECT th.expect_error('C2A-H05', 'Application : modification directe d''une valeur calculée refusée',
  $q$UPDATE core.pedo_calculated_value SET value_numeric = 99 WHERE id = 'c2a80000-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_value('C2A-H06', 'Audit : insertions C2a capturées',
  $q$SELECT ((SELECT count(*) FROM audit.audit_event WHERE table_schema = 'core' AND table_name LIKE 'pedo\_%' AND operation = 'INSERT') >= 20)::text$q$, 'true');
RESET ROLE;
SELECT th.expect_error('C2A-H07', 'Propriétaire : modification directe d''une normalisation refusée (garde)',
  $q$UPDATE core.pedo_normalization SET term_code = 'S' WHERE id = 'c2a70000-0000-0000-0000-000000000002'$q$, '42501');
SELECT th.expect_error('C2A-H08', 'Propriétaire : suppression d''une interprétation refusée',
  $q$DELETE FROM core.pedo_assessment WHERE id = 'c2ab0000-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('C2A-H09', 'Propriétaire : modification d''une exécution de calcul refusée',
  $q$UPDATE core.pedo_calculation_run SET engine_version = '9' WHERE id = 'c2a50000-0000-0000-0000-000000000003'$q$, '42501');
-- Méthode remplacée : test_ru t1 → t2 (cycle de vie seulement).
UPDATE ref.pedo_method_version SET lifecycle_status = 'REPLACED', replaced_by_id = 'c2a90000-0000-0000-0000-000000000003' WHERE id = 'c2a90000-0000-0000-0000-000000000002';
SELECT th.expect_value('C2A-H10', 'Méthode remplacée : l''ancien résultat reste intact et actif (aucune réécriture d''historique) ; audit du cycle de vie',
  $q$SELECT (SELECT value_numeric || ':' || (superseded_at IS NULL)::text FROM core.pedo_calculated_value WHERE id = 'c2a80000-0000-0000-0000-000000000001') || '|' ||
            (SELECT count(*) FROM audit.audit_event WHERE table_schema = 'ref' AND table_name = 'pedo_method_version' AND operation = 'UPDATE')$q$, '12.5000:true|1');
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_error('C2A-H11', 'Nouveau calcul avec la version remplacée refusé',
  $q$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                             value_numeric, unit_code, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000003', 'RU_HORIZON',
             'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'COMPUTED', 13, 'mm', '{}', 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME')$q$, '23514');
INSERT INTO core.pedo_calculated_value (id, organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id, value_status,
                                        value_numeric, unit_code, inputs_snapshot, texture_source, bulk_density_nature, coarse_fragments_basis_used, supersedes_id, supersede_reason)
  VALUES ('c2a80000-0000-0000-0000-000000000011', '00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2a50000-0000-0000-0000-000000000006', 'RU_HORIZON',
          'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'COMPUTED', 13, 'mm', '{}', 'FIELD_NORMALIZED', 'REFERENCE_BULK_DENSITY', 'VOLUME',
          'c2a80000-0000-0000-0000-000000000001', 'nouvelle version de méthode (TEST)');
SELECT th.expect_value('C2A-H12', 'Recalcul avec la nouvelle version : correction explicite, ancien résultat conservé (clos), méthodes distinctes',
  $q$SELECT (SELECT value_numeric || ':' || (lineage_id = 'c2a80000-0000-0000-0000-000000000001')::text FROM core.pedo_calculated_value WHERE id = 'c2a80000-0000-0000-0000-000000000011') || '|' ||
            (SELECT value_numeric || ':' || (superseded_at IS NOT NULL)::text FROM core.pedo_calculated_value WHERE id = 'c2a80000-0000-0000-0000-000000000001') || '|' ||
            (SELECT string_agg(DISTINCT m.method_version, ',' ORDER BY m.method_version) FROM core.pedo_calculated_value v JOIN core.pedo_calculation_run r ON r.id = v.calculation_run_id
               JOIN ref.pedo_method_version m ON m.id = r.method_version_id WHERE v.lineage_id = 'c2a80000-0000-0000-0000-000000000001')$q$, '13.0000:true|12.5000:true|t1,t2');
-- Correction C1 de l'horizon 1 (mécanisme C1, non modifié) : les dérivés deviennent STALE_SOURCE sans être effacés.
INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, lower_depth_value, depth_unit, lower_boundary_status,
                               horizon_code_as_written, texture_as_written, texture_method, coarse_fragments_as_written, coarse_fragments_value, coarse_fragments_unit,
                               coarse_fragments_basis, coarse_fragments_nature, coarse_fragments_method, coarse_fragments_reference, coarse_fragments_reference_page, coarse_fragments_confidence,
                               confidence, supersedes_id, supersede_reason)
  SELECT 'c2a20000-0000-0000-0000-000000000011', organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, 22, depth_unit, lower_boundary_status,
         horizon_code_as_written, texture_as_written, texture_method, coarse_fragments_as_written, coarse_fragments_value, coarse_fragments_unit,
         coarse_fragments_basis, coarse_fragments_nature, coarse_fragments_method, coarse_fragments_reference, coarse_fragments_reference_page, coarse_fragments_confidence,
         confidence, id, 'limite basse relue : 22 cm (TEST)'
    FROM core.soil_horizon WHERE id = 'c2a20000-0000-0000-0000-000000000001';
SELECT th.expect_value('C2A-H13', 'Source C1 corrigée : dérivés marqués STALE_SOURCE par la vue, conservés et inchangés',
  $q$SELECT (SELECT count(*) FILTER (WHERE NOT source_is_current) || ':' || count(*) FROM core.pedo_derived_source_status
              WHERE source_record_id = 'c2a20000-0000-0000-0000-000000000001') || '|' ||
            (SELECT term_code || ':' || (superseded_at IS NULL)::text FROM core.pedo_normalization WHERE id = 'c2a70000-0000-0000-0000-000000000003')$q$, '4:4|TA:true');
SELECT th.expect_error('C2A-H14', 'Nouveau dérivé citant l''horizon remplacé refusé (citer l''enregistrement actif)',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000001', gen_random_uuid(), 'HORIZON_CODE',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000002', 'A', 'NORMALIZED', 'LOW')$q$, '23514');
SELECT th.expect_value('C2A-H15', 'Dérivé sur l''enregistrement actif : même lignée C1 que l''ancien',
  $q$WITH i AS (INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                                  vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000011', gen_random_uuid(), 'TEXTURE_FIELD',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000001', 'TA', 'NORMALIZED', 'LOW') RETURNING source_lineage_id::text)
     SELECT * FROM i$q$, 'c2a20000-0000-0000-0000-000000000001');
-- Interprétation corrigée : ses preuves ne peuvent plus être complétées.
INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis,
                                  result_status, vocabulary_id, result_code, confidence, supersedes_id, supersede_reason)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'HYDROMORPHY_PEDOLOGICAL', 'soil_observation', 'c2a10000-0000-0000-0000-000000000001',
          gen_random_uuid(), 'c2a90000-0000-0000-0000-000000000006', 'RULE_METHOD', 'POSSIBLE', 'c2a91000-0000-0000-0000-000000000003', 'R1', 'LOW',
          'c2ab0000-0000-0000-0000-000000000001', 'relecture (TEST)');
SELECT th.expect_error('C2A-H16', 'Preuve ajoutée à une interprétation remplacée refusée',
  $q$INSERT INTO core.pedo_evidence (organization_id, property_id, assessment_id, evidence_entity, evidence_record_id, evidence_role, criterion_code)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'c2ab0000-0000-0000-0000-000000000001', NULL, NULL, 'MISSING', 'x')$q$, '23514');

------------------------------------------------------------------------------
-- C2A-T — pièces jointes (même organisation)
------------------------------------------------------------------------------
SELECT th.expect_value('C2A-T01', 'Pièce jointe de la même organisation liée à une normalisation et une interprétation',
  $q$WITH i AS (INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'pedo_normalization', 'c2a70000-0000-0000-0000-000000000002'),
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'pedo_assessment', 'c2ab0000-0000-0000-0000-000000000001') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '2');
SELECT th.expect_error('C2A-T02', 'Pièce jointe liée à une valeur calculée inexistante refusée',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'pedo_calculated_value', gen_random_uuid())$q$, '23503');
SELECT th.expect_error('C2A-T03', 'Pièce jointe d''une autre organisation refusée',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000b1', 'pedo_normalization', 'c2a70000-0000-0000-0000-000000000002')$q$, '42501');

------------------------------------------------------------------------------
-- C2A-L — RLS et même organisation
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2A-L01', 'Lecture seule (dave) : lit les dérivés de son organisation',
  $q$SELECT ((SELECT count(*) FROM core.pedo_normalization) > 0 AND (SELECT count(*) FROM core.pedo_assessment) > 0)::text$q$, 'true');
SELECT th.expect_error('C2A-L02', 'Lecture seule (dave) : création d''une normalisation refusée',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'HORIZON_CODE',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000002', 'A', 'NORMALIZED', 'LOW')$q$, '42501');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('C2A-L03', 'Autre organisation (bob) : aucune ligne C2a de l''organisation A visible (7 tables + vue)',
  $q$SELECT ((SELECT count(*) FROM core.pedo_method_adoption) + (SELECT count(*) FROM core.pedo_granulometry_protocol) + (SELECT count(*) FROM core.pedo_normalization)
          + (SELECT count(*) FROM core.pedo_calculation_run) + (SELECT count(*) FROM core.pedo_calculated_value) + (SELECT count(*) FROM core.pedo_assessment)
          + (SELECT count(*) FROM core.pedo_evidence) + (SELECT count(*) FROM core.pedo_derived_source_status))::text$q$, '0');
SELECT th.expect_error('C2A-L04', 'Autre organisation (bob) : écriture dans la propriété de A refusée',
  $q$INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                          vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'HORIZON_CODE',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000002', 'A', 'NORMALIZED', 'LOW')$q$, '42501');
SELECT th.expect_error('C2A-L05', 'Autre organisation (bob) : méthode adoptée par A seulement inutilisable (adoption par organisation)',
  $q$INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version)
     VALUES ('00000000-0000-0000-0000-0000000000b1', 'c2a00000-0000-0000-0000-0000000000b1', 'c2a90000-0000-0000-0000-000000000001', 'e', '1')$q$, '23514');
SELECT th.expect_error('C2A-L06', 'Autre organisation (bob) : adoption au nom de l''organisation A refusée',
  $q$INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, reason)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a90000-0000-0000-0000-000000000005', 'ADOPTED', 'x')$q$, '42501');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_error('C2A-L07', 'Collaboratrice (carol) : adoption refusée',
  $q$INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, reason)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a90000-0000-0000-0000-000000000005', 'ADOPTED', 'x')$q$, '42501');
SELECT th.expect_value('C2A-L08', 'Collaboratrice (carol) : peut normaliser (écriture sur la propriété), décideur = carol',
  $q$WITH i AS (INSERT INTO core.pedo_normalization (organization_id, property_id, source_entity, source_record_id, source_lineage_id, attribute, method_version_id, basis,
                                                  vocabulary_id, term_code, result_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2a00000-0000-0000-0000-0000000000a1', 'soil_horizon', 'c2a20000-0000-0000-0000-000000000004', gen_random_uuid(), 'HORIZON_CODE',
             'c2a90000-0000-0000-0000-000000000004', 'HUMAN_ASSIGNMENT', 'c2a91000-0000-0000-0000-000000000002', 'S', 'NORMALIZED', 'LOW') RETURNING decided_by::text) SELECT * FROM i$q$,
  '00000000-0000-0000-0000-0000000000a3');

------------------------------------------------------------------------------
-- E2E — scénario de TEST : du brut à l'interprétation, sans station ni essence
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('E2E-C2A-01', 'TEST : brut (C1) → normalisé → calculé → interprété, chaque niveau distinct et sourcé',
  $q$SELECT (SELECT count(*) FROM core.soil_horizon WHERE property_id = 'c2a00000-0000-0000-0000-0000000000a1') || '|' ||
            (SELECT count(*) FROM core.pedo_normalization WHERE property_id = 'c2a00000-0000-0000-0000-0000000000a1' AND result_status = 'NORMALIZED') || '|' ||
            (SELECT count(*) FROM core.pedo_calculated_value WHERE property_id = 'c2a00000-0000-0000-0000-0000000000a1' AND value_status IN ('COMPUTED', 'PARTIAL_RESULT')) || '|' ||
            (SELECT count(*) FROM core.pedo_assessment WHERE property_id = 'c2a00000-0000-0000-0000-0000000000a1' AND result_status <> 'NON_EVALUABLE')$q$, '5|7|5|4');
SELECT th.expect_value('E2E-C2A-02', 'TEST : aucune station, aucun diagnostic stationnel, aucune recommandation d''essence, aucun score',
  $q$SELECT (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname IN ('core', 'inv', 'ref')
               AND c.relname ~ '(station_catalog|station_candidate|station_diagnosis|recommended_species|species_suitability|species_score|soil_score|fertility_score|quality_score)') || '|' ||
            (SELECT count(*) FROM core.pedo_assessment WHERE subject ~ '(STATION|SPECIES|SCORE)')$q$, '0|0');
RESET ROLE;

ROLLBACK;

SELECT th.expect_value('C2A-99', 'Fichier sans effet résiduel : aucune ligne C2a, méthode TEST ni propriété de test après ROLLBACK',
  $q$SELECT (SELECT count(*) FROM core.pedo_normalization) + (SELECT count(*) FROM core.pedo_method_adoption) + (SELECT count(*) FROM core.pedo_calculated_value)
          + (SELECT count(*) FROM ref.pedo_method_version WHERE project_role = 'TEST_ONLY') + (SELECT count(*) FROM ref.pedo_vocabulary WHERE project_role = 'TEST_ONLY')
          + (SELECT count(*) FROM core.property WHERE id::text LIKE 'c2a00000-%') || ''$q$, '0');
