-- Étape 5D-D2b.1 — protocole de mesure étendu (0034, 0035). Partie NON spatiale (aucune géométrie).
-- Familles de la spécification § 18 : T-STR, T-VER, T-ACT, T-HASH, T-SAI, T-CONV, T-SEUIL, T-BORNE, T-CAT, T-INF, T-INST, T-LIM,
-- T-RLS, T-IMM, T-NR, T-HIST. Les calculs (moteur pur) sont testés en TS (D2B1U-*) et de bout en bout par l'outil
-- d'exécution (tooling/inventory/measurement-e2e.sh) ; ici, la base est éprouvée sur les valeurs que le moteur doit produire.
-- Données SYNTHÉTIQUES uniquement (préfixe d2b1…) : seuils, bornes, hauteurs et codes de catégorie (K1, K2, K3) sont des
-- valeurs de TEST, jamais des références. Tout le fichier s'exécute dans UNE transaction annulée (ROLLBACK).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

------------------------------------------------------------------------------
-- D2B1-00 — structure après migration (T-STR, T-NR, T-HIST)
------------------------------------------------------------------------------
SELECT th.expect_value('D2B1-00a', 'Migrations 0034 et 0035 appliquées ; 0001 → 0033 inchangées (empreinte de la liste)',
  $q$SELECT (SELECT count(*) FROM meta.schema_migration WHERE version IN ('0034_inventory_measurement_reference', '0035_inventory_measurement_field') AND status = 'APPLIED') || '|' ||
            (SELECT count(*) FROM meta.schema_migration WHERE version < '0034')$q$, '2|44');
SELECT th.expect_value('D2B1-00b', 'Dix-sept nouvelles tables, RLS activée et forcée, politique pour foret_app, audit',
  $q$SELECT count(*) || '/' || count(*) FILTER (WHERE c.relrowsecurity AND c.relforcerowsecurity
            AND EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = c.oid AND (SELECT oid FROM pg_roles WHERE rolname = 'foret_app') = ANY (p.polroles))
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_audit'))
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE c.relkind = 'r' AND ((n.nspname = 'ref' AND c.relname IN ('inventory_vocabulary', 'inventory_vocabulary_term', 'measurement_method_version', 'size_category_referential',
            'size_category_definition', 'inventory_measurement_profile', 'measurement_profile_threshold', 'measurement_profile_instrument', 'measurement_profile_borderline_rule',
            'measurement_profile_baf', 'measurement_profile_finding', 'measurement_threshold_inference'))
        OR (n.nspname = 'inv' AND c.relname IN ('tree_measurement_detail', 'tree_measurement_reading', 'measurement_calculation_run', 'measurement_calculated_value', 'tree_measurement_finding')))$q$,
  '17/17');
SELECT th.expect_value('D2B1-00c', 'Aucune fonction SECURITY DEFINER créée par 0034 / 0035 ; toutes les nouvelles fonctions fixent leur search_path',
  $q$SELECT count(*) FILTER (WHERE p.prosecdef) || '|' || count(*) FILTER (WHERE p.proconfig IS NULL OR NOT ('search_path=pg_catalog, pg_temp' = ANY (p.proconfig))) || '|' || count(*)
     FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE (n.nspname, p.proname) IN (('ref', 'check_length_unit'), ('ref', 'length_in_m'), ('ref', 'guard_inventory_vocabulary'), ('ref', 'inventory_term'), ('ref', 'require_inventory_term'),
          ('ref', 'guard_measurement_method'), ('ref', 'check_size_category_referential'), ('ref', 'check_measurement_profile_child'), ('ref', 'check_measurement_profile'),
          ('ref', 'guard_threshold_inference'), ('ref', 'guard_measurement_profile_finding'), ('ref', 'raise_measurement_profile_findings'),
          ('inv', 'guard_measurement_write_scope'), ('inv', 'check_tree_measurement_detail'), ('inv', 'check_tree_measurement_reading'), ('inv', 'raise_tree_measurement_findings'),
          ('inv', 'guard_tree_measurement_finding'), ('inv', 'measurement_calc_input'), ('inv', 'check_measurement_calculation_run'), ('inv', 'check_measurement_calculated_value'))$q$,
  '0|0|20');
SELECT th.expect_value('D2B1-00d', 'inv.tree_measurement et inv.plot : colonnes, contraintes, déclencheurs, politiques et droits identiques à l''état 0033 ; D2A-00f (16/19/9)',
  $q$SELECT (SELECT md5(string_agg(x, '|' ORDER BY x)) FROM (
      SELECT 'col:' || c.relname || ':' || a.attname || ':' || format_type(a.atttypid, a.atttypmod) || ':' || a.attnotnull AS x FROM pg_attribute a JOIN pg_class c ON c.oid = a.attrelid JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot') AND a.attnum > 0 AND NOT a.attisdropped
      UNION ALL SELECT 'con:' || c.relname || ':' || k.conname || ':' || pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class c ON c.oid = k.conrelid JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot')
      UNION ALL SELECT 'trg:' || c.relname || ':' || t.tgname || ':' || pg_get_triggerdef(t.oid) FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot') AND NOT t.tgisinternal
      UNION ALL SELECT 'pol:' || c.relname || ':' || p.polname || ':' || coalesce(pg_get_expr(p.polqual, p.polrelid), '') || ':' || coalesce(pg_get_expr(p.polwithcheck, p.polrelid), '') FROM pg_policy p JOIN pg_class c ON c.oid = p.polrelid JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot')
      UNION ALL SELECT 'acl:' || c.relname || ':' || coalesce(c.relacl::text, '') || ':' || c.relrowsecurity || c.relforcerowsecurity FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot')) s) || '|' ||
     (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'inv' AND table_name = 'tree_measurement') || '/' ||
     (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'inv' AND table_name = 'assignment_group') || '/' ||
     (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'inv' AND table_name = 'assignment_target')$q$,
  '579e4ce97f4f2ed46a1ffb584e67af09|16/19/9');
SELECT th.expect_value('D2B1-00e', 'ref.content_hash : signature inchangée, non SECURITY DEFINER ; branches existantes identiques octet pour octet (corps de 0010 hors bloc D2b.1)',
  $q$SELECT pg_get_function_identity_arguments(p.oid) || '|' || pg_get_function_result(p.oid) || '|' || p.provolatile::text || '|' || p.prosecdef || '|' ||
            md5(regexp_replace(p.prosrc, '  -- D2b\.1 début.*  -- D2b\.1 fin\n', '')) || '|' || (p.prosrc ~ '-- D2b\.1 début')
       FROM pg_proc p WHERE p.oid = 'ref.content_hash(text, uuid, jsonb)'::regprocedure$q$,
  'p_table text, p_id uuid, p_row jsonb|character|s|false|b503d6a992ade9f5bc0ad40073e7abb4|true');
SELECT th.expect_value('D2B1-00f', 'R56 : 22 unités (aucune ajoutée) ; D2A-00d : aucun nom de table interdit ; aucune colonne de catégorie ni de diagnostic dans le détail ou les lectures',
  $q$SELECT (SELECT count(*) FROM ref.unit) || '|' ||
            (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname IN ('inv', 'core') AND c.relkind = 'r'
                AND c.relname ~ '(photo|image|stand_metric|diagnos|recommend|scenario|prescription)') || '|' ||
            (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'inv' AND table_name IN ('tree_measurement_detail', 'tree_measurement_reading')
                AND column_name ~ '(categor|class|diagnos|recommend)')$q$,
  '22|0|0');
SELECT th.expect_value('D2B1-00g', 'Vocabulaires § 9 chargés : 8 sujets, version 1 ACTIVE, scellés, validation TECHNIQUE seulement ; nombre de termes par sujet',
  $q$SELECT string_agg(v.subject || ':' || (SELECT count(*) FROM ref.inventory_vocabulary_term t WHERE t.vocabulary_id = v.id), ',' ORDER BY v.subject) || '|' ||
            bool_and(v.lifecycle_status = 'ACTIVE' AND v.content_status = 'CODES_LOADED' AND v.validation_scope = 'TECHNICAL_ONLY' AND v.version = '1')
       FROM ref.inventory_vocabulary v$q$,
  'BORDERLINE_OBSERVATION:5,BORDERLINE_RULE:8,INSTRUMENT:14,MEASUREMENT_FINDING:8,READING_MODE:4,RIGHTS_STATUS:5,SLOPE_CORRECTION_METHOD:11,THRESHOLD_POPULATION:6|true');
SELECT th.expect_value('D2B1-00h', 'Observation d''arbre limite : FIXED_RADIUS_BOUNDARY présent ; OTHER exige un texte partout ; codes historiques identifiés',
  $q$SELECT (ref.inventory_term('BORDERLINE_OBSERVATION', 'FIXED_RADIUS_BOUNDARY') IS NOT NULL) || '|' ||
            (SELECT bool_and(t.requires_text) FROM ref.inventory_vocabulary_term t WHERE t.code = 'OTHER' OR t.code LIKE '%\_OTHER') || '|' ||
            (ref.inventory_term('SLOPE_CORRECTION_METHOD', 'HISTORICAL_EXCEL_RADIUS_PLUS_SLOPE_PCT') ->> 'term_status') || '|' ||
            (ref.inventory_term('SLOPE_CORRECTION_METHOD', 'PROJECTED_AREA_COSINE') ->> 'term_status')$q$,
  'true|true|HISTORICAL|EXISTING_REPOSITORY_LOGIC');
SELECT th.expect_value('D2B1-00i', 'Quatre versions de méthode (relations mathématiques) ; aucun profil, référentiel, inférence ni détail chargé par migration (PC-18, INV-26)',
  $q$SELECT (SELECT string_agg(method_code || '@' || method_version || ':' || kind, ',' ORDER BY method_code) FROM ref.measurement_method_version) || '|' ||
            (SELECT count(*) FROM ref.inventory_measurement_profile) + (SELECT count(*) FROM ref.size_category_referential)
            + (SELECT count(*) FROM ref.measurement_threshold_inference) + (SELECT count(*) FROM inv.tree_measurement_detail)$q$,
  'circumference_to_diameter_pi@1:CONVERSION,reading_arithmetic_mean@1:READING_AGGREGATION,size_category_assignment@1:CATEGORY_ASSIGNMENT,threshold_test@1:THRESHOLD_TEST|0');
SELECT th.expect_value('D2B1-00j', 'Méthode de conversion : d = c/π avec le π mathématique ; 3,14 interdit ; hypothèses de forme portées',
  $q$SELECT (specification ->> 'formula') || '|' || (specification ->> 'pi') || '|' || (specification ->> 'approximation_3_14') || '|' || cardinality(assumptions)
       FROM ref.measurement_method_version WHERE method_code = 'circumference_to_diameter_pi'$q$,
  'd = c / pi|MATHEMATICAL_PI_FLOAT64|FORBIDDEN|2');

-- Empreintes de l'inventaire existant (lecture superutilisateur), comparées en fin de fichier (patron D2A-25).
CREATE TEMP TABLE d2b1_inv_hash ON COMMIT DROP AS
  SELECT 'tree_measurement' AS t, md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) AS h FROM inv.tree_measurement x UNION ALL
  SELECT 'plot', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.plot x UNION ALL
  SELECT 'plot_revision', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.plot_revision x UNION ALL
  SELECT 'tally', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tally x UNION ALL
  SELECT 'inventory_protocol_version', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM ref.inventory_protocol_version x UNION ALL
  SELECT 'dbh_class_convention', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM ref.dbh_class_convention x UNION ALL
  SELECT 'computation_result', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.computation_result x;

------------------------------------------------------------------------------
-- D2B1-01 — vocabulaires et méthodes : globaux, ajout seul (T-STR, T-VER)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT th.expect_error('D2B1-01a', 'L''application ne crée aucun terme de vocabulaire', $q$INSERT INTO ref.inventory_vocabulary_term (vocabulary_id, code, label, sort_order, requires_text, term_status, attributes)
  SELECT id, 'NEW_CODE', 'x', 99, false, 'ACTIVE', '{}' FROM ref.inventory_vocabulary WHERE subject = 'INSTRUMENT'$q$, '42501');
SELECT th.expect_error('D2B1-01b', 'L''application ne crée aucune version de méthode', $q$INSERT INTO ref.measurement_method_version (method_code, method_version, kind, title, specification, assumptions, content_status, lifecycle_status, source_citation, rights_basis, license)
  VALUES ('x', '1', 'CONVERSION', 'x', '{}', '{}', 'METADATA_ONLY', 'ACTIVE', 'x', 'x', 'x')$q$, '42501');
SELECT th.expect_value('D2B1-01c', 'L''application lit les vocabulaires sans contexte', $q$SELECT count(*)::text FROM ref.inventory_vocabulary_term$q$, '61');
RESET ROLE;
SET LOCAL ROLE foret_owner;
SELECT th.expect_error('D2B1-01d', 'Terme immuable, même pour le propriétaire', $q$UPDATE ref.inventory_vocabulary_term SET label = 'x' WHERE code = 'CALIPER'$q$, '42501');
SELECT th.expect_error('D2B1-01e', 'Vocabulaire scellé : aucun terme ajouté (nouvelle version exigée)', $q$INSERT INTO ref.inventory_vocabulary_term (vocabulary_id, code, label, sort_order, requires_text, term_status, attributes)
  SELECT id, 'NEW_CODE', 'x', 99, false, 'ACTIVE', '{}' FROM ref.inventory_vocabulary WHERE subject = 'INSTRUMENT'$q$, '42501');
SELECT th.expect_error('D2B1-01f', 'Contenu d''un vocabulaire immuable ; suppression interdite', $q$UPDATE ref.inventory_vocabulary SET title = 'x' WHERE subject = 'INSTRUMENT'$q$, '42501');
SELECT th.expect_error('D2B1-01g', 'Suppression d''une version de méthode interdite', $q$DELETE FROM ref.measurement_method_version WHERE method_code = 'threshold_test'$q$, '42501');
SELECT th.expect_error('D2B1-01h', 'Spécification d''une méthode immuable', $q$UPDATE ref.measurement_method_version SET specification = '{"pi": "3.14"}' WHERE method_code = 'circumference_to_diameter_pi'$q$, '42501');
-- Méthode de test non exécutable (métadonnées seules) : seule une valeur NON_EVALUABLE pourra la citer (NE-19).
INSERT INTO ref.measurement_method_version (id, method_code, method_version, kind, title, specification, assumptions, content_status, lifecycle_status, source_citation, rights_basis, license)
VALUES ('d2b1ffff-0000-0000-0000-000000000001', 'd2b1_test_conversion', '1', 'CONVERSION', 'Méthode de test (métadonnées seules)', '{}', '{}', 'METADATA_ONLY', 'ACTIVE', 'test', 'test', 'test');
RESET ROLE;

------------------------------------------------------------------------------
-- Données de départ (synthétiques) : ORG_A (alice, gestionnaire ; dave, lecture seule) et ORG_B (bob, gestionnaire)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('d2b10000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'Propriété D2b.1-B (test synthétique)');

SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('d2b10000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété D2b.1-A (test synthétique)');
INSERT INTO ref.dbh_class_scheme (id, organization_id, scope, code, version, label) VALUES
  ('d2b10003-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_SCHEME', 1, 'Schéma de test');
INSERT INTO ref.dbh_class (id, scheme_id, label_as_written, sort_order) VALUES
  ('d2b10004-0000-0000-0000-000000000001', 'd2b10003-0000-0000-0000-000000000001', '10', 1),
  ('d2b10004-0000-0000-0000-000000000002', 'd2b10003-0000-0000-0000-000000000001', '15', 2);
UPDATE ref.dbh_class_scheme SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1"}' WHERE id = 'd2b10003-0000-0000-0000-000000000001';
INSERT INTO ref.dbh_class_convention (id, organization_id, scope, scheme_id, code, version, representative_rule, rule_description, dbh_measure_height_m) VALUES
  ('d2b10005-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'd2b10003-0000-0000-0000-000000000001', 'D2B1_CONV', 1, 'class_midpoint', 'Convention de test', 1.30);
INSERT INTO ref.dbh_class_convention_value (convention_id, dbh_class_id, min_cm, max_cm, representative_dbh_cm) VALUES
  ('d2b10005-0000-0000-0000-000000000001', 'd2b10004-0000-0000-0000-000000000001', 7.5, 12.5, 10),
  ('d2b10005-0000-0000-0000-000000000001', 'd2b10004-0000-0000-0000-000000000002', 12.5, NULL, 15);
UPDATE ref.dbh_class_convention SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1"}', validation_note = 'Fixture de test (aucune validation métier)'
 WHERE id = 'd2b10005-0000-0000-0000-000000000001';
INSERT INTO ref.inventory_protocol (id, organization_id, scope, code, label) VALUES
  ('d2b10001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_PROTO', 'Protocole de test D2b.1');
UPDATE ref.inventory_protocol SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1"}' WHERE id = 'd2b10001-0000-0000-0000-000000000001';
INSERT INTO ref.inventory_protocol_version (id, protocol_id, organization_id, scope, code, version, documentation_status, measurement_mode, sampling_method,
                                            dbh_class_scheme_id, height_measurement, slope_correction, area_fraction_semantics) VALUES
  ('d2b10002-0000-0000-0000-000000000001', 'd2b10001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_PROTO', 1, 'documented', 'individual_tree', 'fixed_area_plot', NULL, 'none', 'none', 'not_applicable'),
  ('d2b10002-0000-0000-0000-000000000002', 'd2b10001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_PROTO', 2, 'documented', 'individual_tree', 'relascope', NULL, 'none', 'unknown', 'not_applicable'),
  ('d2b10002-0000-0000-0000-000000000003', 'd2b10001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_PROTO', 3, 'inferred', 'individual_tree', 'fixed_area_plot', NULL, 'none', 'unknown', 'not_applicable'),
  ('d2b10002-0000-0000-0000-000000000004', 'd2b10001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_PROTO', 4, 'documented', 'individual_tree', 'fixed_area_plot', NULL, 'none', 'none', 'not_applicable'),
  ('d2b10002-0000-0000-0000-000000000005', 'd2b10001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_PROTO', 5, 'documented', 'individual_tree', 'fixed_area_plot', 'd2b10003-0000-0000-0000-000000000001', 'none', 'none', 'not_applicable'),
  ('d2b10002-0000-0000-0000-000000000006', 'd2b10001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_PROTO', 6, 'documented', 'individual_tree', 'fixed_area_plot', NULL, 'none', 'none', 'not_applicable'),
  ('d2b10002-0000-0000-0000-000000000007', 'd2b10001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_PROTO', 7, 'documented', 'individual_tree', 'fixed_area_plot', NULL, 'none', 'none', 'not_applicable'),
  ('d2b10002-0000-0000-0000-000000000008', 'd2b10001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_PROTO', 8, 'documented', 'individual_tree', 'fixed_area_plot', NULL, 'none', 'unknown', 'not_applicable');
-- La version 4 reste DRAFT ; les autres sont ACTIVE.
UPDATE ref.inventory_protocol_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1"}'
 WHERE id IN ('d2b10002-0000-0000-0000-000000000001', 'd2b10002-0000-0000-0000-000000000002', 'd2b10002-0000-0000-0000-000000000003',
              'd2b10002-0000-0000-0000-000000000005', 'd2b10002-0000-0000-0000-000000000006', 'd2b10002-0000-0000-0000-000000000007', 'd2b10002-0000-0000-0000-000000000008');

------------------------------------------------------------------------------
-- D2B1-02 — référentiel de catégories (T-VER, T-BORNE ; S7, S8, PC-12, PC-15)
------------------------------------------------------------------------------
INSERT INTO ref.size_category_referential (id, organization_id, scope, code, version, title, source_citation, source_locator, content_status, rights_status,
                                           commercial_use_assumed, rights_note, reference_quantity, reference_unit, reference_height_status, reference_height_value, reference_height_unit) VALUES
  ('d2b10006-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_REF', 1, 'Référentiel de test', 'Fixture synthétique', 'p. 0',
   'DEFINITIONS_LOADED', 'CREATED_FOR_APPLICATION', 'YES', 'Fixture de test', 'DIAMETER', 'cm', 'DECLARED', 130, 'cm');
SELECT th.expect_error('D2B1-02a', 'Inclusivité absente alors que la borne existe (RV-10)', $q$INSERT INTO ref.size_category_definition (referential_id, category_code, label_as_written, sort_order, lower_bound_value, source_locator)
  VALUES ('d2b10006-0000-0000-0000-000000000001', 'KX', 'x', 9, 5, 'p. 0')$q$, '23514');
SELECT th.expect_error('D2B1-02b', 'Borne haute ≤ borne basse refusée (RV-10)', $q$INSERT INTO ref.size_category_definition (referential_id, category_code, label_as_written, sort_order, lower_bound_value, lower_bound_inclusivity, upper_bound_value, upper_bound_inclusivity, source_locator)
  VALUES ('d2b10006-0000-0000-0000-000000000001', 'KX', 'x', 9, 10, 'INCLUSIVE', 10, 'EXCLUSIVE', 'p. 0')$q$, '23514');
SELECT th.expect_error('D2B1-02c', 'Unité des bornes qui n''est pas une longueur refusée (RV-02)', $q$INSERT INTO ref.size_category_referential (organization_id, scope, code, version, title, source_citation, source_locator, content_status, rights_status, commercial_use_assumed, rights_note, reference_quantity, reference_unit, reference_height_status)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_REF_BAD', 1, 'x', 'x', 'x', 'METADATA_ONLY', 'RIGHTS_UNKNOWN', 'YES', 'x', 'DIAMETER', 'ha', 'UNKNOWN')$q$, '23514');
SELECT th.expect_error('D2B1-02d', 'Usage commercial supposé autre que YES refusé (S8)', $q$INSERT INTO ref.size_category_referential (organization_id, scope, code, version, title, source_citation, source_locator, content_status, rights_status, commercial_use_assumed, rights_note, reference_quantity, reference_unit, reference_height_status)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_REF_BAD', 1, 'x', 'x', 'x', 'METADATA_ONLY', 'RIGHTS_UNKNOWN', 'NO', 'x', 'DIAMETER', 'cm', 'UNKNOWN')$q$, '23514');
INSERT INTO ref.size_category_definition (id, referential_id, category_code, label_as_written, sort_order, lower_bound_value, lower_bound_inclusivity, upper_bound_value, upper_bound_inclusivity, source_locator) VALUES
  ('d2b10007-0000-0000-0000-000000000001', 'd2b10006-0000-0000-0000-000000000001', 'K1', 'Catégorie de test 1', 1, 7.5, 'INCLUSIVE', 22.5, 'EXCLUSIVE', 'p. 0'),
  ('d2b10007-0000-0000-0000-000000000002', 'd2b10006-0000-0000-0000-000000000001', 'K2', 'Catégorie de test 2', 2, 22.5, 'INCLUSIVE', 42.5, 'EXCLUSIVE', 'p. 0'),
  ('d2b10007-0000-0000-0000-000000000003', 'd2b10006-0000-0000-0000-000000000001', 'K3', 'Catégorie de test 3 (ouverte)', 3, 42.5, 'INCLUSIVE', NULL, NULL, 'p. 0');
SELECT th.expect_error('D2B1-02e', 'Activation sans source refusée (garde commune 0010)', $q$UPDATE ref.size_category_referential SET status = 'ACTIVE' WHERE id = 'd2b10006-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.expect_value('D2B1-02f', 'Activation : bornes partagées admises (aucune convention [bas ; haut[ imposée) ; empreinte posée',
  $q$WITH u AS (UPDATE ref.size_category_referential SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1"}' WHERE id = 'd2b10006-0000-0000-0000-000000000001' RETURNING content_hash)
     SELECT (length(content_hash) = 64)::text FROM u$q$, 'true');
SELECT th.expect_error('D2B1-02g', 'Référentiel ACTIVE figé : aucune définition ajoutée', $q$INSERT INTO ref.size_category_definition (referential_id, category_code, label_as_written, sort_order, lower_bound_value, lower_bound_inclusivity, source_locator)
  VALUES ('d2b10006-0000-0000-0000-000000000001', 'K4', 'x', 4, 100, 'INCLUSIVE', 'p. 0')$q$, '23514');
SELECT th.expect_error('D2B1-02h', 'Référentiel ACTIVE figé : bornes non modifiables', $q$UPDATE ref.size_category_definition SET lower_bound_inclusivity = 'EXCLUSIVE' WHERE id = 'd2b10007-0000-0000-0000-000000000002'$q$, '23514');
-- Référentiels refusés à l'activation.
INSERT INTO ref.size_category_referential (id, organization_id, scope, code, version, title, source_citation, source_locator, content_status, rights_status,
                                           commercial_use_assumed, rights_note, reference_quantity, reference_unit, reference_height_status) VALUES
  ('d2b10006-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_REF_UNKNOWN_RIGHTS', 1, 'x', 'x', 'p. 0', 'DEFINITIONS_LOADED', 'RIGHTS_UNKNOWN', 'YES', 'Droits non établis (test)', 'DIAMETER', 'cm', 'UNKNOWN'),
  ('d2b10006-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_REF_OVERLAP', 1, 'x', 'x', 'p. 0', 'DEFINITIONS_LOADED', 'CREATED_FOR_APPLICATION', 'YES', 'Test', 'DIAMETER', 'cm', 'UNKNOWN'),
  ('d2b10006-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_REF_META', 1, 'x', 'x', 'p. 0', 'METADATA_ONLY', 'NON_COMMERCIAL_ONLY', 'YES', 'Mention non commerciale (test)', 'DIAMETER', 'cm', 'UNKNOWN'),
  ('d2b10006-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_REF_META_DEFS', 1, 'x', 'x', 'p. 0', 'METADATA_ONLY', 'RIGHTS_UNKNOWN', 'YES', 'Test', 'DIAMETER', 'cm', 'UNKNOWN');
INSERT INTO ref.size_category_definition (referential_id, category_code, label_as_written, sort_order, lower_bound_value, lower_bound_inclusivity, upper_bound_value, upper_bound_inclusivity, source_locator) VALUES
  ('d2b10006-0000-0000-0000-000000000002', 'K1', 'x', 1, 7.5, 'INCLUSIVE', NULL, NULL, 'p. 0'),
  ('d2b10006-0000-0000-0000-000000000003', 'K1', 'x', 1, 7.5, 'INCLUSIVE', 25, 'EXCLUSIVE', 'p. 0'),
  ('d2b10006-0000-0000-0000-000000000003', 'K2', 'x', 2, 20, 'INCLUSIVE', NULL, NULL, 'p. 0'),
  ('d2b10006-0000-0000-0000-000000000005', 'K1', 'x', 1, 7.5, 'INCLUSIVE', NULL, NULL, 'p. 0');
SELECT th.expect_error('D2B1-02i', 'Contenu chargé avec droits RIGHTS_UNKNOWN : activation refusée (PC-15, INV-26)',
  $q$UPDATE ref.size_category_referential SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1"}' WHERE id = 'd2b10006-0000-0000-0000-000000000002'$q$, '23514');
SELECT th.expect_error('D2B1-02j', 'Intervalles ouverts chevauchants : activation refusée (PC-12)',
  $q$UPDATE ref.size_category_referential SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1"}' WHERE id = 'd2b10006-0000-0000-0000-000000000003'$q$, '23514');
SELECT th.expect_error('D2B1-02k', 'METADATA_ONLY ne porte aucune définition',
  $q$UPDATE ref.size_category_referential SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1"}' WHERE id = 'd2b10006-0000-0000-0000-000000000005'$q$, '23514');
SELECT th.expect_value('D2B1-02l', 'METADATA_ONLY sans définition, droits non commerciaux : activable comme métadonnées',
  $q$WITH u AS (UPDATE ref.size_category_referential SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1"}' WHERE id = 'd2b10006-0000-0000-0000-000000000004' RETURNING status)
     SELECT status FROM u$q$, 'ACTIVE');

------------------------------------------------------------------------------
-- D2B1-03 — profil de mesure : création, enfants, codes (T-VER, T-INST, T-LIM ; RV-04, RV-16, PC-17, PC-22, PC-23)
------------------------------------------------------------------------------
-- Profil principal P1 (version de protocole 1, placettes à rayon fixe, pente « none »).
INSERT INTO ref.inventory_measurement_profile (id, protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity,
    nominal_height_status, nominal_height_value, nominal_height_unit, rounding_rule, rounding_resolution_value, rounding_resolution_unit, rounding_tie_rule,
    category_selection, category_referential_id, category_basis, slope_correction_method, rights_status, commercial_use_assumed, rights_note, source_locator) VALUES
  ('d2b10008-0000-0000-0000-000000000001', 'd2b10002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_P1', 1, 'Profil de test P1',
   'DOCUMENTED', 'DIAMETER', 'DECLARED', 130, 'cm', 'NONE', NULL, NULL, NULL, 'SELECTED', 'd2b10006-0000-0000-0000-000000000001', 'CONVERTED_VALUE_ALLOWED',
   'NONE', 'CREATED_FOR_APPLICATION', 'YES', 'Profil créé pour le test', 'Fiche de test p. 1');
SELECT th.expect_error('D2B1-03a', 'Portée différente de la version de protocole refusée', $q$INSERT INTO ref.inventory_measurement_profile (protocol_version_id, scope, code, version, label, profile_origin, measured_quantity, nominal_height_status, rounding_rule, category_selection, slope_correction_method, rights_status, commercial_use_assumed, rights_note)
  VALUES ('d2b10002-0000-0000-0000-000000000001', 'platform', 'X', 1, 'x', 'DOCUMENTED', 'DIAMETER', 'UNKNOWN', 'NONE', 'NONE_DECLARED', 'NONE', 'CREATED_FOR_APPLICATION', 'YES', 'x')$q$, '23514');
SELECT th.expect_error('D2B1-03b', 'Méthode de pente absente du vocabulaire refusée (RV-16)', $q$INSERT INTO ref.inventory_measurement_profile (protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity, nominal_height_status, rounding_rule, category_selection, slope_correction_method, rights_status, commercial_use_assumed, rights_note)
  VALUES ('d2b10002-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'DOCUMENTED', 'DIAMETER', 'UNKNOWN', 'NONE', 'NONE_DECLARED', 'SLOPE_MAGIC', 'CREATED_FOR_APPLICATION', 'YES', 'x')$q$, '23514');
SELECT th.expect_error('D2B1-03c', 'NON_SELF_CORRECTING_OTHER sans texte refusé', $q$INSERT INTO ref.inventory_measurement_profile (protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity, nominal_height_status, rounding_rule, category_selection, slope_correction_method, rights_status, commercial_use_assumed, rights_note)
  VALUES ('d2b10002-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'DOCUMENTED', 'DIAMETER', 'UNKNOWN', 'NONE', 'NONE_DECLARED', 'NON_SELF_CORRECTING_OTHER', 'CREATED_FOR_APPLICATION', 'YES', 'x')$q$, '23514');
SELECT th.expect_error('D2B1-03d', 'Arrondi NEAREST sans règle de mi-pas refusé (PC-23 : UP, DOWN ou UNSPECIFIED déclaré)', $q$INSERT INTO ref.inventory_measurement_profile (protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity, nominal_height_status, rounding_rule, rounding_resolution_value, rounding_resolution_unit, category_selection, slope_correction_method, rights_status, commercial_use_assumed, rights_note)
  VALUES ('d2b10002-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'DOCUMENTED', 'DIAMETER', 'UNKNOWN', 'NEAREST', 1, 'cm', 'NONE_DECLARED', 'NONE', 'CREATED_FOR_APPLICATION', 'YES', 'x')$q$, '23514');
SELECT th.expect_error('D2B1-03e', 'Règle de mi-pas UNKNOWN refusée (UNSPECIFIED ≠ UNKNOWN historique)', $q$INSERT INTO ref.inventory_measurement_profile (protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity, nominal_height_status, rounding_rule, rounding_resolution_value, rounding_resolution_unit, rounding_tie_rule, category_selection, slope_correction_method, rights_status, commercial_use_assumed, rights_note)
  VALUES ('d2b10002-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'DOCUMENTED', 'DIAMETER', 'UNKNOWN', 'NEAREST', 1, 'cm', 'UNKNOWN', 'NONE_DECLARED', 'NONE', 'CREATED_FOR_APPLICATION', 'YES', 'x')$q$, '23514');
SELECT th.expect_error('D2B1-03f', 'Catégories sélectionnées sans base de classement refusées (PC-13, aucun défaut)', $q$INSERT INTO ref.inventory_measurement_profile (protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity, nominal_height_status, rounding_rule, category_selection, category_referential_id, slope_correction_method, rights_status, commercial_use_assumed, rights_note)
  VALUES ('d2b10002-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'DOCUMENTED', 'DIAMETER', 'UNKNOWN', 'NONE', 'SELECTED', 'd2b10006-0000-0000-0000-000000000001', 'NONE', 'CREATED_FOR_APPLICATION', 'YES', 'x')$q$, '23514');
SELECT th.expect_error('D2B1-03g', 'Hauteur nominale déclarée sans valeur refusée ; jamais de 1,30 m supposé', $q$INSERT INTO ref.inventory_measurement_profile (protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity, nominal_height_status, rounding_rule, category_selection, slope_correction_method, rights_status, commercial_use_assumed, rights_note)
  VALUES ('d2b10002-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE_DECLARED', 'NONE', 'CREATED_FOR_APPLICATION', 'YES', 'x')$q$, '23514');
SELECT th.expect_error('D2B1-03h', 'Hauteur nominale dans une unité qui n''est pas une longueur refusée (RV-02)', $q$INSERT INTO ref.inventory_measurement_profile (protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity, nominal_height_status, nominal_height_value, nominal_height_unit, rounding_rule, category_selection, slope_correction_method, rights_status, commercial_use_assumed, rights_note)
  VALUES ('d2b10002-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 1.3, 'ha', 'NONE', 'NONE_DECLARED', 'NONE', 'CREATED_FOR_APPLICATION', 'YES', 'x')$q$, '23514');
-- Enfants de P1.
INSERT INTO ref.measurement_profile_threshold (id, profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, source_locator, origin) VALUES
  ('d2b10010-0000-0000-0000-000000000001', 'd2b10008-0000-0000-0000-000000000001', 7.5, 'DIAMETER', 'cm', 'GTE', 'ALL_STEMS', 'Fiche de test p. 2', 'EXPLICIT_SOURCE');
INSERT INTO ref.measurement_profile_instrument (profile_id, instrument_code, purpose, source_locator) VALUES
  ('d2b10008-0000-0000-0000-000000000001', 'CALIPER', 'DIAMETER', 'p. 2'),
  ('d2b10008-0000-0000-0000-000000000001', 'CIRCUMFERENCE_TAPE', 'CIRCUMFERENCE', 'p. 2');
INSERT INTO ref.measurement_profile_borderline_rule (profile_id, borderline_meaning, rule_code, source_locator) VALUES
  ('d2b10008-0000-0000-0000-000000000001', 'FIXED_RADIUS_BOUNDARY', 'INCLUDED_AT_EQUALITY', 'p. 3');
SELECT th.expect_error('D2B1-03i', 'Seuil sans opérateur refusé (S5 : jamais par défaut)', $q$INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, population_scope, source_locator, origin)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 10, 'DIAMETER', 'cm', 'ALL_STEMS', 'x', 'EXPLICIT_SOURCE')$q$, '23502');
SELECT th.expect_error('D2B1-03j', 'Seuil ≤ 0 refusé (RV-03)', $q$INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, source_locator, origin)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 0, 'DIAMETER', 'cm', 'GTE', 'ALL_STEMS', 'x', 'EXPLICIT_SOURCE')$q$, '23514');
SELECT th.expect_error('D2B1-03k', 'Seuil d''origine inférée refusé (une inférence ne s''écrit jamais comme seuil explicite)', $q$INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, source_locator, origin)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 10, 'DIAMETER', 'cm', 'GTE', 'ALL_STEMS', 'x', 'INFERRED')$q$, '23514');
SELECT th.expect_error('D2B1-03l', 'Population SPECIES_LIST sans liste structurée refusée (PC-22)', $q$INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, population_detail, source_locator, origin)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 10, 'DIAMETER', 'cm', 'GTE', 'SPECIES_LIST', 'chênes', 'x', 'EXPLICIT_SOURCE')$q$, '23514');
SELECT th.expect_error('D2B1-03m', 'Essence inconnue du référentiel refusée (PC-22)', $q$INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, population_species_codes, source_locator, origin)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 10, 'DIAMETER', 'cm', 'GTE', 'SPECIES_LIST', ARRAY['NOT_A_SPECIES'], 'x', 'EXPLICIT_SOURCE')$q$, '23503');
SELECT th.expect_error('D2B1-03n', 'PLOT_COMPARTMENT sans compartiment identifiable refusé (PC-22)', $q$INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, source_locator, origin)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 10, 'DIAMETER', 'cm', 'GTE', 'PLOT_COMPARTMENT', 'x', 'EXPLICIT_SOURCE')$q$, '23514');
SELECT th.expect_error('D2B1-03o', 'Population OTHER sans texte refusée', $q$INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, source_locator, origin)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 10, 'DIAMETER', 'cm', 'GTE', 'OTHER', 'x', 'EXPLICIT_SOURCE')$q$, '23514');
SELECT th.expect_error('D2B1-03p', 'Instrument OTHER sans texte refusé (RV-04)', $q$INSERT INTO ref.measurement_profile_instrument (profile_id, instrument_code, purpose) VALUES ('d2b10008-0000-0000-0000-000000000001', 'OTHER', 'DIAMETER')$q$, '23514');
SELECT th.expect_error('D2B1-03q', 'Texte d''instrument sans OTHER refusé (RV-04)', $q$INSERT INTO ref.measurement_profile_instrument (profile_id, instrument_code, instrument_other_text, purpose) VALUES ('d2b10008-0000-0000-0000-000000000001', 'CALIPER', 'compas maison', 'DIAMETER')$q$, '23514');
SELECT th.expect_error('D2B1-03r', 'Usage incompatible avec l''instrument refusé (prisme pour un diamètre)', $q$INSERT INTO ref.measurement_profile_instrument (profile_id, instrument_code, purpose) VALUES ('d2b10008-0000-0000-0000-000000000001', 'PRISM', 'DIAMETER')$q$, '23514');
SELECT th.expect_error('D2B1-03s', 'Comptage angulaire sans déclaration d''autocorrection refusé', $q$INSERT INTO ref.measurement_profile_instrument (profile_id, instrument_code, purpose) VALUES ('d2b10008-0000-0000-0000-000000000001', 'PRISM', 'ANGLE_COUNT')$q$, '23514');
SELECT th.expect_error('D2B1-03t', 'Code d''instrument absent du vocabulaire refusé (RV-16)', $q$INSERT INTO ref.measurement_profile_instrument (profile_id, instrument_code, purpose) VALUES ('d2b10008-0000-0000-0000-000000000001', 'LASER_MAGIC', 'DIAMETER')$q$, '23514');
SELECT th.expect_error('D2B1-03u', 'Règle d''arbre limite d''un autre sens refusée (COUNT_HALF pour la limite du rayon ; S11)', $q$INSERT INTO ref.measurement_profile_borderline_rule (profile_id, borderline_meaning, rule_code, applies_to, source_locator) VALUES ('d2b10008-0000-0000-0000-000000000001', 'FIXED_RADIUS_BOUNDARY', 'COUNT_HALF', 'cercle 2', 'x')$q$, '23514');
SELECT th.expect_error('D2B1-03v', 'Deux règles pour le même sens et le même dispositif refusées (INV-29)', $q$INSERT INTO ref.measurement_profile_borderline_rule (profile_id, borderline_meaning, rule_code, source_locator) VALUES ('d2b10008-0000-0000-0000-000000000001', 'FIXED_RADIUS_BOUNDARY', 'EXCLUDED_AT_EQUALITY', 'x')$q$, '23505');
SELECT th.expect_error('D2B1-03w', 'Facteur relascopique dans une unité qui n''est pas une surface terrière à l''hectare refusé', $q$INSERT INTO ref.measurement_profile_baf (profile_id, baf_value, baf_unit, applies_to_component, source_locator) VALUES ('d2b10008-0000-0000-0000-000000000001', 1, 'cm', 'tour', 'x')$q$, '23514');
SELECT th.expect_value('D2B1-03x', 'Aucune colonne booléenne d''arbre limite ni de catégorie universelle dans les tables du profil (S11, INV-07)',
  $q$SELECT count(*)::text FROM information_schema.columns WHERE table_schema = 'ref' AND table_name LIKE 'measurement_profile%' AND (data_type = 'boolean' OR column_name ~ 'borderline_flag')$q$, '0');

------------------------------------------------------------------------------
-- D2B1-04 — empreintes (T-HASH ; PC-03, INV-16)
------------------------------------------------------------------------------
CREATE TEMP TABLE d2b1_h (k text PRIMARY KEY, h text) ON COMMIT DROP;
INSERT INTO d2b1_h SELECT 'base', ref.content_hash('inventory_measurement_profile', id, to_jsonb(p) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by'])
  FROM ref.inventory_measurement_profile p WHERE id = 'd2b10008-0000-0000-0000-000000000001';
UPDATE ref.inventory_measurement_profile SET rights_note = 'Autre justification', source_ref = '{"kind":"x","ref":"y"}' WHERE id = 'd2b10008-0000-0000-0000-000000000001';
INSERT INTO d2b1_h SELECT 'rights', ref.content_hash('inventory_measurement_profile', id, to_jsonb(p) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by'])
  FROM ref.inventory_measurement_profile p WHERE id = 'd2b10008-0000-0000-0000-000000000001';
UPDATE ref.measurement_profile_threshold SET operator = 'GT' WHERE id = 'd2b10010-0000-0000-0000-000000000001';
INSERT INTO d2b1_h SELECT 'operator', ref.content_hash('inventory_measurement_profile', id, to_jsonb(p) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by'])
  FROM ref.inventory_measurement_profile p WHERE id = 'd2b10008-0000-0000-0000-000000000001';
UPDATE ref.measurement_profile_threshold SET operator = 'GTE' WHERE id = 'd2b10010-0000-0000-0000-000000000001';
UPDATE ref.measurement_profile_instrument SET source_locator = 'p. 2bis' WHERE instrument_code = 'CALIPER' AND profile_id = 'd2b10008-0000-0000-0000-000000000001';
INSERT INTO d2b1_h SELECT 'instrument', ref.content_hash('inventory_measurement_profile', id, to_jsonb(p) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by'])
  FROM ref.inventory_measurement_profile p WHERE id = 'd2b10008-0000-0000-0000-000000000001';
UPDATE ref.measurement_profile_instrument SET source_locator = 'p. 2' WHERE instrument_code = 'CALIPER' AND profile_id = 'd2b10008-0000-0000-0000-000000000001';
INSERT INTO d2b1_h SELECT 'again', ref.content_hash('inventory_measurement_profile', id, to_jsonb(p) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by'])
  FROM ref.inventory_measurement_profile p WHERE id = 'd2b10008-0000-0000-0000-000000000001';
SELECT th.expect_value('D2B1-04a', 'Empreinte du profil : inchangée si seuls droits et source changent (PC-03) ; change avec l''opérateur ou un instrument ; recalcul déterministe',
  $q$SELECT ((SELECT h FROM d2b1_h WHERE k = 'base') = (SELECT h FROM d2b1_h WHERE k = 'rights')) || '|' || ((SELECT h FROM d2b1_h WHERE k = 'base') <> (SELECT h FROM d2b1_h WHERE k = 'operator')) || '|' ||
            ((SELECT h FROM d2b1_h WHERE k = 'base') <> (SELECT h FROM d2b1_h WHERE k = 'instrument')) || '|' || ((SELECT h FROM d2b1_h WHERE k = 'base') = (SELECT h FROM d2b1_h WHERE k = 'again'))$q$,
  'true|true|true|true');
SELECT th.expect_value('D2B1-04b', 'Empreintes existantes reproduites (INV-16) : schéma, convention et versions de protocole ACTIVE recalculées = empreinte stockée',
  $q$SELECT bool_and(ok)::text FROM (
      SELECT content_hash = ref.content_hash('dbh_class_scheme', id, to_jsonb(s) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by']) AS ok
        FROM ref.dbh_class_scheme s WHERE status = 'ACTIVE'
      UNION ALL SELECT content_hash = ref.content_hash('dbh_class_convention', id, to_jsonb(c) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by'])
        FROM ref.dbh_class_convention c WHERE status = 'ACTIVE'
      UNION ALL SELECT content_hash = ref.content_hash('inventory_protocol_version', id, to_jsonb(v) - ARRAY['status', 'activated_at', 'content_hash', 'archived_at', 'id', 'created_at', 'created_by'])
        FROM ref.inventory_protocol_version v WHERE status = 'ACTIVE') x$q$, 'true');

------------------------------------------------------------------------------
-- D2B1-05 — activation du profil (T-ACT ; RV-06 à RV-10, PC-02, PC-15, PC-17)
------------------------------------------------------------------------------
SELECT th.expect_error('D2B1-05a', 'Activation sans source refusée (RV-08)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = NULL WHERE id = 'd2b10008-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.expect_value('D2B1-05b', 'Activation du profil documenté complet : empreinte et versions des vocabulaires posées par la base',
  $q$WITH u AS (UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2b1"}', vocabulary_versions = '{"forged": "x"}'
                WHERE id = 'd2b10008-0000-0000-0000-000000000001' RETURNING content_hash, vocabulary_versions)
     SELECT length(content_hash) || '|' || (vocabulary_versions ->> 'INSTRUMENT') || '|' || (vocabulary_versions ? 'forged') FROM u$q$, '64|inventory_instrument@1|false');
SELECT th.expect_error('D2B1-05c', 'Profil ACTIVE figé (INV-12)', $q$UPDATE ref.inventory_measurement_profile SET label = 'x' WHERE id = 'd2b10008-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.expect_error('D2B1-05d', 'Enfant d''un profil ACTIVE figé : aucun seuil ajouté', $q$INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, source_locator, origin)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 10, 'DIAMETER', 'cm', 'GTE', 'ALL_STEMS', 'x', 'EXPLICIT_SOURCE')$q$, '23514');
SELECT th.expect_error('D2B1-05e', 'Enfant d''un profil ACTIVE figé : opérateur non modifiable', $q$UPDATE ref.measurement_profile_threshold SET operator = 'GT' WHERE id = 'd2b10010-0000-0000-0000-000000000001'$q$, '23514');
-- Profils de la version 6 : chaque attribut obligatoire manquant fait échouer l'activation.
CREATE TEMP TABLE d2b1_draft (k text PRIMARY KEY, id uuid) ON COMMIT DROP;
GRANT SELECT, INSERT ON d2b1_draft TO foret_app;
-- Fabrique un profil DRAFT (portée A) sur une version de protocole donnée, avec un instrument et une règle de limite.
CREATE FUNCTION pg_temp.d2b1_profile(p_key text, p_pv uuid, p_origin text, p_quantity text, p_height text, p_rounding text, p_slope text, p_rights text,
                                     p_instrument text DEFAULT 'CALIPER', p_rule text DEFAULT 'INCLUDED_AT_EQUALITY', p_locator text DEFAULT 'p. 1') RETURNS uuid
  LANGUAGE plpgsql AS $f$
DECLARE pid uuid := gen_random_uuid();
BEGIN
  INSERT INTO ref.inventory_measurement_profile (id, protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity,
      nominal_height_status, nominal_height_value, nominal_height_unit, rounding_rule, rounding_resolution_value, rounding_resolution_unit, category_selection,
      slope_correction_method, rights_status, commercial_use_assumed, rights_note, source_locator)
  VALUES (pid, p_pv, '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2B1_' || p_key, 1, 'Profil ' || p_key, p_origin, p_quantity,
          p_height, CASE WHEN p_height = 'DECLARED' THEN 1.3 END, CASE WHEN p_height = 'DECLARED' THEN 'm' END, p_rounding,
          CASE WHEN p_rounding IN ('TRUNCATE', 'CLASS') THEN 1 END, CASE WHEN p_rounding IN ('TRUNCATE', 'CLASS') THEN 'cm' END,
          'NONE_DECLARED', p_slope, p_rights, 'YES', 'Test', p_locator);
  IF p_instrument IS NOT NULL THEN
    INSERT INTO ref.measurement_profile_instrument (profile_id, instrument_code, purpose) VALUES (pid, p_instrument, 'DIAMETER');
  END IF;
  IF p_rule IS NOT NULL THEN
    INSERT INTO ref.measurement_profile_borderline_rule (profile_id, borderline_meaning, rule_code, source_locator) VALUES (pid, 'FIXED_RADIUS_BOUNDARY', p_rule, 'p. 1');
  END IF;
  INSERT INTO d2b1_draft VALUES (p_key, pid);
  RETURN pid;
END $f$;
GRANT EXECUTE ON FUNCTION pg_temp.d2b1_profile(text, uuid, text, text, text, text, text, text, text, text, text) TO foret_app;
SELECT pg_temp.d2b1_profile('Q_UNKNOWN', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'UNKNOWN', 'DECLARED', 'NONE', 'NONE', 'CREATED_FOR_APPLICATION') \g /dev/null
SELECT pg_temp.d2b1_profile('H_UNKNOWN', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'UNKNOWN', 'NONE', 'NONE', 'CREATED_FOR_APPLICATION') \g /dev/null
SELECT pg_temp.d2b1_profile('R_UNKNOWN', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'UNKNOWN', 'NONE', 'CREATED_FOR_APPLICATION') \g /dev/null
SELECT pg_temp.d2b1_profile('S_UNKNOWN', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'UNKNOWN', 'CREATED_FOR_APPLICATION') \g /dev/null
SELECT pg_temp.d2b1_profile('S_HIST', 'd2b10002-0000-0000-0000-000000000008', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'HISTORICAL_EXCEL_RADIUS_PLUS_SLOPE_PCT', 'CREATED_FOR_APPLICATION') \g /dev/null
SELECT pg_temp.d2b1_profile('S_INCOHERENT', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'HORIZONTAL_DISTANCE_MEASURED', 'CREATED_FOR_APPLICATION') \g /dev/null
SELECT pg_temp.d2b1_profile('RIGHTS', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE', 'RIGHTS_UNKNOWN') \g /dev/null
SELECT pg_temp.d2b1_profile('RIGHTS_NC', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE', 'NON_COMMERCIAL_ONLY') \g /dev/null
SELECT pg_temp.d2b1_profile('NO_INSTRUMENT', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE', 'CREATED_FOR_APPLICATION', NULL) \g /dev/null
SELECT pg_temp.d2b1_profile('I_UNKNOWN', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE', 'CREATED_FOR_APPLICATION', 'UNKNOWN') \g /dev/null
SELECT pg_temp.d2b1_profile('NO_RULE', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE', 'CREATED_FOR_APPLICATION', 'CALIPER', NULL) \g /dev/null
SELECT pg_temp.d2b1_profile('RULE_UNKNOWN', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE', 'CREATED_FOR_APPLICATION', 'CALIPER', 'UNKNOWN') \g /dev/null
SELECT pg_temp.d2b1_profile('NO_LOCATOR', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE', 'CREATED_FOR_APPLICATION', 'CALIPER', 'INCLUDED_AT_EQUALITY', NULL) \g /dev/null
SELECT pg_temp.d2b1_profile('OP_UNKNOWN', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE', 'CREATED_FOR_APPLICATION') \g /dev/null
INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, source_locator, origin)
  SELECT id, 7.5, 'DIAMETER', 'cm', 'UNKNOWN', 'ALL_STEMS', 'x', 'EXPLICIT_SOURCE' FROM d2b1_draft WHERE k = 'OP_UNKNOWN';
SELECT pg_temp.d2b1_profile('PV_DRAFT', 'd2b10002-0000-0000-0000-000000000004', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE', 'CREATED_FOR_APPLICATION') \g /dev/null
SELECT pg_temp.d2b1_profile('META_REF', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE', 'CREATED_FOR_APPLICATION') \g /dev/null
UPDATE ref.inventory_measurement_profile SET category_selection = 'SELECTED', category_referential_id = 'd2b10006-0000-0000-0000-000000000004', category_basis = 'MEASURED_QUANTITY_ONLY'
 WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'META_REF');
-- Relascope (version 2) : facteur(s) et règle d'arbre tangent exigés ; pente « unknown » (aucune contrainte de cohérence).
SELECT pg_temp.d2b1_profile('RELASCOPE_NO_BAF', 'd2b10002-0000-0000-0000-000000000002', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'RELASCOPE_SELF_CORRECTING', 'CREATED_FOR_APPLICATION', 'CALIPER', NULL) \g /dev/null
INSERT INTO ref.measurement_profile_instrument (profile_id, instrument_code, purpose, slope_self_correcting) SELECT id, 'MIRROR_RELASCOPE', 'ANGLE_COUNT', 'YES' FROM d2b1_draft WHERE k = 'RELASCOPE_NO_BAF';
INSERT INTO ref.measurement_profile_borderline_rule (profile_id, borderline_meaning, rule_code, source_locator) SELECT id, 'RELASCOPE_TANGENT', 'COUNT_HALF', 'p. 4' FROM d2b1_draft WHERE k = 'RELASCOPE_NO_BAF';
SELECT pg_temp.d2b1_profile('BAF_ON_PLOT', 'd2b10002-0000-0000-0000-000000000006', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE', 'CREATED_FOR_APPLICATION') \g /dev/null
INSERT INTO ref.measurement_profile_instrument (profile_id, instrument_code, purpose, slope_self_correcting) SELECT id, 'PRISM', 'ANGLE_COUNT', 'NO' FROM d2b1_draft WHERE k = 'BAF_ON_PLOT';
INSERT INTO ref.measurement_profile_baf (profile_id, baf_value, baf_unit, applies_to_component, source_locator) SELECT id, 1, 'm2_ha', 'placette', 'p. 4' FROM d2b1_draft WHERE k = 'BAF_ON_PLOT';

SELECT th.expect_error('D2B1-05f', 'Documenté : grandeur UNKNOWN refusée (RV-06)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'Q_UNKNOWN')$q$, '23514');
SELECT th.expect_error('D2B1-05g', 'Documenté : hauteur nominale UNKNOWN refusée (RV-06)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'H_UNKNOWN')$q$, '23514');
SELECT th.expect_error('D2B1-05h', 'Documenté : arrondi UNKNOWN refusé (RV-06)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'R_UNKNOWN')$q$, '23514');
SELECT th.expect_error('D2B1-05i', 'Documenté : méthode de pente UNKNOWN refusée (RV-06)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'S_UNKNOWN')$q$, '23514');
SELECT th.expect_error('D2B1-05j', 'Documenté : méthode de pente historique refusée (INV-27 ; version de protocole « unknown », seule cette règle s''applique)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'S_HIST')$q$, '23514');
SELECT th.expect_error('D2B1-05k', 'Méthode de pente incohérente avec la colonne existante de la version de protocole (« none ») refusée (§ 9.7)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'S_INCOHERENT')$q$, '23514');
SELECT th.expect_error('D2B1-05l', 'Droits RIGHTS_UNKNOWN : règles détaillées non activables (PC-15)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'RIGHTS')$q$, '23514');
SELECT th.expect_error('D2B1-05m', 'Droits NON_COMMERCIAL_ONLY : règles détaillées non activables (PC-15)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'RIGHTS_NC')$q$, '23514');
SELECT th.expect_error('D2B1-05n', 'Aucun instrument prévu : activation refusée (S9)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'NO_INSTRUMENT')$q$, '23514');
SELECT th.expect_error('D2B1-05o', 'Documenté : instrument UNKNOWN refusé', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'I_UNKNOWN')$q$, '23514');
SELECT th.expect_error('D2B1-05p', 'Placette à rayon fixe sans règle FIXED_RADIUS_BOUNDARY refusée (§ 5.4)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'NO_RULE')$q$, '23514');
SELECT th.expect_error('D2B1-05q', 'Documenté : règle d''arbre limite UNKNOWN refusée', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'RULE_UNKNOWN')$q$, '23514');
SELECT th.expect_error('D2B1-05r', 'Documenté : localisation de la source obligatoire', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'NO_LOCATOR')$q$, '23514');
SELECT th.expect_error('D2B1-05s', 'Documenté : seuil d''opérateur UNKNOWN refusé (RV-06, S5)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'OP_UNKNOWN')$q$, '23514');
SELECT th.expect_error('D2B1-05t', 'Version de protocole DRAFT : activation du profil refusée (RV-08)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'PV_DRAFT')$q$, '23514');
SELECT th.expect_error('D2B1-05u', 'Référentiel METADATA_ONLY sélectionné : règles détaillées non activables', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'META_REF')$q$, '23514');
SELECT th.expect_error('D2B1-05v', 'Relascope sans facteur relascopique refusé (RV-07, aucun facteur par défaut)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'RELASCOPE_NO_BAF')$q$, '23514');
SELECT th.expect_error('D2B1-05w', 'Facteur relascopique sur une placette à rayon fixe refusé (RV-07)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'BAF_ON_PLOT')$q$, '23514');
-- PC-17 : deux facteurs (deux dispositifs) ; le profil relascope devient activable.
INSERT INTO ref.measurement_profile_baf (profile_id, baf_value, baf_unit, applies_to_component, instrument_code, source_locator)
  SELECT id, 1, 'm2_ha', 'tour principal', 'MIRROR_RELASCOPE', 'p. 4' FROM d2b1_draft WHERE k = 'RELASCOPE_NO_BAF'
  UNION ALL SELECT id, 2, 'm2_ha', 'tour des gros bois', 'MIRROR_RELASCOPE', 'p. 4' FROM d2b1_draft WHERE k = 'RELASCOPE_NO_BAF';
SELECT th.expect_value('D2B1-05x', 'Relascope avec deux facteurs (valeur, unité, dispositif) et règle d''arbre tangent : activé (PC-17)',
  $q$WITH u AS (UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'RELASCOPE_NO_BAF') RETURNING id)
     SELECT (SELECT count(*) FROM ref.measurement_profile_baf b WHERE b.profile_id = u.id)::text FROM u$q$, '2');
SELECT th.expect_error('D2B1-05y', 'Facteur relascopique avec un instrument qui ne compte pas les angles refusé', $q$INSERT INTO ref.measurement_profile_baf (profile_id, baf_value, baf_unit, applies_to_component, instrument_code, source_locator)
  SELECT id, 1, 'm2_ha', 'autre', 'CALIPER', 'x' FROM d2b1_draft WHERE k = 'BAF_ON_PLOT'$q$, '23514');
-- Un seul profil non-DRAFT par version de protocole, à vie (PC-02, RV-09).
SELECT pg_temp.d2b1_profile('SECOND_P1', 'd2b10002-0000-0000-0000-000000000001', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE', 'CREATED_FOR_APPLICATION') \g /dev/null
SELECT th.expect_error('D2B1-05z', 'Second profil non-DRAFT pour la même version de protocole refusé (RV-09)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'SECOND_P1')$q$, '23505');
-- Archivage puis nouvelle tentative : la place ne se libère pas.
SELECT th.expect_value('D2B1-05aa', 'ACTIVE → ARCHIVED permis (profil relascope)', $q$WITH u AS (UPDATE ref.inventory_measurement_profile SET status = 'ARCHIVED' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'RELASCOPE_NO_BAF') RETURNING status) SELECT status FROM u$q$, 'ARCHIVED');
SELECT pg_temp.d2b1_profile('AFTER_ARCHIVE', 'd2b10002-0000-0000-0000-000000000002', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'RELASCOPE_SELF_CORRECTING', 'CREATED_FOR_APPLICATION', 'CALIPER', NULL) \g /dev/null
INSERT INTO ref.measurement_profile_instrument (profile_id, instrument_code, purpose, slope_self_correcting) SELECT id, 'MIRROR_RELASCOPE', 'ANGLE_COUNT', 'YES' FROM d2b1_draft WHERE k = 'AFTER_ARCHIVE';
INSERT INTO ref.measurement_profile_borderline_rule (profile_id, borderline_meaning, rule_code, source_locator) SELECT id, 'RELASCOPE_TANGENT', 'VERIFY_BY_DISTANCE', 'p. 4' FROM d2b1_draft WHERE k = 'AFTER_ARCHIVE';
INSERT INTO ref.measurement_profile_baf (profile_id, baf_value, baf_unit, applies_to_component, source_locator) SELECT id, 1, 'm2_ha', 'tour', 'p. 4' FROM d2b1_draft WHERE k = 'AFTER_ARCHIVE';
SELECT th.expect_error('D2B1-05ab', 'Profil archivé : la version de protocole n''accepte pas de nouveau profil (nouvelle version de protocole exigée, PC-02)', $q$UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'AFTER_ARCHIVE')$q$, '23505');
-- Profil historique (version 3, pente « unknown ») : UNKNOWN admis.
SELECT pg_temp.d2b1_profile('HISTORICAL', 'd2b10002-0000-0000-0000-000000000003', 'HISTORICAL_RECONSTRUCTION', 'UNKNOWN', 'UNKNOWN', 'UNKNOWN', 'UNKNOWN', 'CREATED_FOR_APPLICATION', 'UNKNOWN', 'UNKNOWN', NULL) \g /dev/null
INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, source_locator, origin)
  SELECT id, 7.5, 'DIAMETER', 'cm', 'UNKNOWN', 'ALL_STEMS', 'Libellé de fiche (test)', 'EXPLICIT_SOURCE' FROM d2b1_draft WHERE k = 'HISTORICAL';
SELECT th.expect_value('D2B1-05ac', 'Profil HISTORICAL_RECONSTRUCTION : grandeur, hauteur, arrondi, pente, instrument, règle et opérateur UNKNOWN admis',
  $q$WITH u AS (UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'HISTORICAL') RETURNING status) SELECT status FROM u$q$, 'ACTIVE');
SELECT th.expect_error('D2B1-05ad', 'Aucune activation par un membre en lecture seule (RLS)', $q$SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1');
  INSERT INTO ref.inventory_measurement_profile (protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity, nominal_height_status, rounding_rule, category_selection, slope_correction_method, rights_status, commercial_use_assumed, rights_note)
  VALUES ('d2b10002-0000-0000-0000-000000000007', '00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'DOCUMENTED', 'DIAMETER', 'UNKNOWN', 'NONE', 'NONE_DECLARED', 'NONE', 'CREATED_FOR_APPLICATION', 'YES', 'x')$q$, '42501');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

------------------------------------------------------------------------------
-- D2B1-06 — constats de profil à l'activation (S4 ; divergences, jamais de correction)
------------------------------------------------------------------------------
SELECT pg_temp.d2b1_profile('CONV_DIV', 'd2b10002-0000-0000-0000-000000000005', 'DOCUMENTED', 'DIAMETER', 'DECLARED', 'NONE', 'NONE', 'CREATED_FOR_APPLICATION') \g /dev/null
UPDATE ref.inventory_measurement_profile SET nominal_height_value = 1.5 WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'CONV_DIV');
INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, source_locator, origin)
  SELECT id, 10, 'DIAMETER', 'cm', 'GTE', 'ALL_STEMS', 'p. 2', 'EXPLICIT_SOURCE' FROM d2b1_draft WHERE k = 'CONV_DIV'
  UNION ALL SELECT id, 75, 'DIAMETER', 'mm', 'GTE', 'LIVE_STEMS', 'p. 2', 'EXPLICIT_SOURCE' FROM d2b1_draft WHERE k = 'CONV_DIV';
UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"t","ref":"t"}' WHERE id = (SELECT id FROM d2b1_draft WHERE k = 'CONV_DIV');
SELECT th.expect_value('D2B1-06a', 'Seuil 10 cm ≠ première borne 7,5 cm de la convention validée : constat warning ; seuil 75 mm = 7,5 cm : aucun constat ; hauteur nominale 1,5 m ≠ 1,30 m : constat',
  $q$SELECT string_agg(finding_code || ':' || severity || ':' || status, ',' ORDER BY finding_code) FROM ref.measurement_profile_finding WHERE profile_id = (SELECT id FROM d2b1_draft WHERE k = 'CONV_DIV')$q$,
  'NOMINAL_HEIGHT_VS_CONVENTION_DIVERGENCE:warning:open,THRESHOLD_EXPLICIT_VS_CONVENTION_DIVERGENCE:warning:open');
SELECT th.expect_value('D2B1-06b', 'Le seuil explicite n''est pas corrigé par le constat (INV-08)',
  $q$SELECT string_agg(threshold_value::text || ' ' || threshold_unit, ',' ORDER BY threshold_unit) FROM ref.measurement_profile_threshold WHERE profile_id = (SELECT id FROM d2b1_draft WHERE k = 'CONV_DIV')$q$,
  '10.000 cm,75.000 mm');
SELECT th.expect_error('D2B1-06c', 'Constat de profil : code de niveau observation refusé', $q$INSERT INTO ref.measurement_profile_finding (profile_id, finding_code, severity, message, evidence, status)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 'INSTRUMENT_PLANNED_VS_USED_DIVERGENCE', 'info', 'x', '{"x": 1}', 'open')$q$, '23514');
SELECT th.expect_error('D2B1-06d', 'Constat de profil : gravité différente de celle du vocabulaire refusée', $q$INSERT INTO ref.measurement_profile_finding (profile_id, finding_code, severity, message, evidence, status)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 'THRESHOLD_EXPLICIT_VS_CONVENTION_DIVERGENCE', 'info', 'x', '{"x": 1}', 'open')$q$, '23514');
SELECT th.expect_value('D2B1-06e', 'Clôture humaine : auteur et date posés par la base (l''auteur déclaré par le client est ignoré)',
  $q$WITH u AS (UPDATE ref.measurement_profile_finding SET status = 'accepted', resolution_note = 'Écart connu (test)', resolved_by = '00000000-0000-0000-0000-0000000000b2', resolved_at = '2000-01-01'
                WHERE profile_id = (SELECT id FROM d2b1_draft WHERE k = 'CONV_DIV') AND finding_code = 'NOMINAL_HEIGHT_VS_CONVENTION_DIVERGENCE' RETURNING resolved_by, resolved_at)
     SELECT resolved_by || '|' || (resolved_at > '2020-01-01') FROM u$q$, '00000000-0000-0000-0000-0000000000a2|true');
SELECT th.expect_error('D2B1-06f', 'Constat clos : aucune modification', $q$UPDATE ref.measurement_profile_finding SET resolution_note = 'x' WHERE finding_code = 'NOMINAL_HEIGHT_VS_CONVENTION_DIVERGENCE' AND profile_id = (SELECT id FROM d2b1_draft WHERE k = 'CONV_DIV')$q$, '42501');
SELECT th.expect_error('D2B1-06g', 'Constat : suppression interdite', $q$DELETE FROM ref.measurement_profile_finding WHERE profile_id = (SELECT id FROM d2b1_draft WHERE k = 'CONV_DIV')$q$, '42501');

------------------------------------------------------------------------------
-- D2B1-07 — inférence de seuil (T-INF ; S4, INV-09, INV-10, INV-25, RV-13)
------------------------------------------------------------------------------
SELECT th.expect_error('D2B1-07a', 'Inférence créée VALIDATED refusée (aucune validation par import ou par code)', $q$INSERT INTO ref.measurement_threshold_inference (profile_id, inferred_value, inferred_quantity, inferred_unit, inferred_operator, population_scope, population_key, evidence_kind, evidence, status, decided_by, decided_at, decision_note)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 7.5, 'DIAMETER', 'cm', 'UNKNOWN', 'ALL_STEMS', 'x', 'DOCUMENT_STATEMENT', '{"source_locator": "p. 9"}', 'VALIDATED', '00000000-0000-0000-0000-0000000000a2', now(), 'x')$q$, '42501');
SELECT th.expect_error('D2B1-07b', 'Preuve FIRST_CLASS_BOUND_OF_CONVENTION sans convention validée refusée', $q$INSERT INTO ref.measurement_threshold_inference (profile_id, inferred_value, inferred_quantity, inferred_unit, inferred_operator, population_scope, population_key, evidence_kind, evidence, status)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 7.5, 'DIAMETER', 'cm', 'UNKNOWN', 'ALL_STEMS', 'x', 'FIRST_CLASS_BOUND_OF_CONVENTION', '{"convention_id": "d2b10005-0000-0000-0000-0000000000ff"}', 'INFERRED_PENDING_VALIDATION')$q$, '23514');
INSERT INTO ref.measurement_threshold_inference (id, profile_id, inferred_value, inferred_quantity, inferred_unit, inferred_operator, population_scope, population_key, evidence_kind, evidence, status) VALUES
  ('d2b10011-0000-0000-0000-000000000001', 'd2b10008-0000-0000-0000-000000000001', 75, 'DIAMETER', 'mm', 'UNKNOWN', 'ALL_STEMS', 'forged', 'FIRST_CLASS_BOUND_OF_CONVENTION',
   '{"convention_id": "d2b10005-0000-0000-0000-000000000001", "class": "10"}', 'INFERRED_PENDING_VALIDATION'),
  ('d2b10011-0000-0000-0000-000000000002', 'd2b10008-0000-0000-0000-000000000001', 5, 'DIAMETER', 'cm', 'GTE', 'ALL_STEMS', 'forged', 'DOCUMENT_STATEMENT',
   '{"source_locator": "Note de test p. 1"}', 'INFERRED_PENDING_VALIDATION');
SELECT th.expect_value('D2B1-07c', 'Inférences créées en attente ; clé de population posée par la base ; auteur posé par la base',
  $q$SELECT string_agg(status || ':' || population_key || ':' || created_by, ',' ORDER BY id) FROM ref.measurement_threshold_inference WHERE profile_id = 'd2b10008-0000-0000-0000-000000000001'$q$,
  'INFERRED_PENDING_VALIDATION:ALL_STEMS||:00000000-0000-0000-0000-0000000000a2,INFERRED_PENDING_VALIDATION:ALL_STEMS||:00000000-0000-0000-0000-0000000000a2');
SELECT th.expect_value('D2B1-07d', 'Divergence explicite / inférée : 75 mm = 7,5 cm (opérateur inféré inconnu) → aucun constat ; 5 cm ≠ 7,5 cm → constat (aucune correction)',
  $q$SELECT string_agg(finding_code || ':' || (evidence ->> 'inference_id'), ',') FROM ref.measurement_profile_finding WHERE profile_id = 'd2b10008-0000-0000-0000-000000000001'$q$,
  'THRESHOLD_EXPLICIT_VS_INFERENCE_DIVERGENCE:d2b10011-0000-0000-0000-000000000002');
SELECT th.expect_error('D2B1-07e', 'Validation sans note refusée (RV-13)', $q$UPDATE ref.measurement_threshold_inference SET status = 'VALIDATED' WHERE id = 'd2b10011-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.expect_value('D2B1-07f', 'Validation par un humain identifié : décideur et date posés par la base, même si le client en déclare d''autres',
  $q$WITH u AS (UPDATE ref.measurement_threshold_inference SET status = 'VALIDATED', decision_note = 'Validé pour le test', decided_by = '00000000-0000-0000-0000-0000000000b2', decided_at = '2000-01-01'
                WHERE id = 'd2b10011-0000-0000-0000-000000000001' RETURNING decided_by, decided_at)
     SELECT decided_by || '|' || (decided_at > '2020-01-01') FROM u$q$, '00000000-0000-0000-0000-0000000000a2|true');
SELECT th.expect_error('D2B1-07g', 'Second VALIDATED actif pour le même profil et la même population refusé (RV-13)', $q$UPDATE ref.measurement_threshold_inference SET status = 'VALIDATED', decision_note = 'x' WHERE id = 'd2b10011-0000-0000-0000-000000000002'$q$, '23505');
SELECT th.expect_value('D2B1-07h', 'Rejet : décision humaine tracée', $q$WITH u AS (UPDATE ref.measurement_threshold_inference SET status = 'REJECTED', decision_note = 'Rejeté (test)' WHERE id = 'd2b10011-0000-0000-0000-000000000002' RETURNING status, decided_by) SELECT status || '|' || decided_by FROM u$q$,
  'REJECTED|00000000-0000-0000-0000-0000000000a2');
SELECT th.expect_error('D2B1-07i', 'Décision prise : immuable (aucun retour en attente, aucune nouvelle note)', $q$UPDATE ref.measurement_threshold_inference SET decision_note = 'autre' WHERE id = 'd2b10011-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('D2B1-07j', 'Valeur inférée immuable', $q$UPDATE ref.measurement_threshold_inference SET inferred_value = 6 WHERE id = 'd2b10011-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('D2B1-07k', 'Inférence : suppression interdite', $q$DELETE FROM ref.measurement_threshold_inference WHERE id = 'd2b10011-0000-0000-0000-000000000002'$q$, '42501');
SELECT th.expect_error('D2B1-07l', 'Membre en lecture seule : aucune inférence', $q$SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1');
  INSERT INTO ref.measurement_threshold_inference (profile_id, inferred_value, inferred_quantity, inferred_unit, inferred_operator, population_scope, population_key, evidence_kind, evidence, status)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 7.5, 'DIAMETER', 'cm', 'UNKNOWN', 'ALL_STEMS', 'x', 'DOCUMENT_STATEMENT', '{"source_locator": "p. 9"}', 'INFERRED_PENDING_VALIDATION')$q$, '42501');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

------------------------------------------------------------------------------
-- Données d'inventaire (synthétiques) : campagne, lots, placettes, mesures d'arbres (patron 4B)
------------------------------------------------------------------------------
INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label) VALUES
  ('d2b10009-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'D2B1_CAMP', 'Campagne de test D2b.1');
INSERT INTO inv.import_batch (id, organization_id, property_id, campaign_id, source_description, parser_name, parser_version) VALUES
  ('d2b1000a-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10009-0000-0000-0000-000000000001', 'Lot de test (ouvert)', 'test', '1'),
  ('d2b1000a-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10009-0000-0000-0000-000000000001', 'Lot de test (validé ensuite)', 'test', '1');
INSERT INTO inv.species_label (id, organization_id, label_as_written) VALUES ('d2b1000b-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'Essence de test D2b.1');
INSERT INTO inv.plot (id, organization_id, property_id, campaign_id) VALUES
  ('d2b1000c-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10009-0000-0000-0000-000000000001'),
  ('d2b1000c-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10009-0000-0000-0000-000000000001'),
  ('d2b1000c-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10009-0000-0000-0000-000000000001'),
  ('d2b1000c-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10009-0000-0000-0000-000000000001');
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES
  ('d2b1000d-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10009-0000-0000-0000-000000000001', 'd2b1000c-0000-0000-0000-000000000001', 1, 'd2b1000a-0000-0000-0000-000000000001', 'd2b10002-0000-0000-0000-000000000001', 'plot_sheet', 'Fiche 1'),
  ('d2b1000d-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10009-0000-0000-0000-000000000001', 'd2b1000c-0000-0000-0000-000000000002', 1, 'd2b1000a-0000-0000-0000-000000000002', 'd2b10002-0000-0000-0000-000000000001', 'plot_sheet', 'Fiche 2'),
  ('d2b1000d-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10009-0000-0000-0000-000000000001', 'd2b1000c-0000-0000-0000-000000000003', 1, 'd2b1000a-0000-0000-0000-000000000001', 'd2b10002-0000-0000-0000-000000000007', 'plot_sheet', 'Fiche 3'),
  ('d2b1000d-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10009-0000-0000-0000-000000000001', 'd2b1000c-0000-0000-0000-000000000004', 1, 'd2b1000a-0000-0000-0000-000000000001', 'd2b10002-0000-0000-0000-000000000003', 'plot_sheet', 'Fiche 4');
-- Mesures : diamètre en cm (dbh_cm), circonférence, deux lectures, diamètre en mm (marqueur de nature sans nombre), hauteur réelle, petit arbre…
INSERT INTO inv.tree_measurement (id, organization_id, property_id, plot_revision_id, species_label_id, dbh_cm, dbh_measure_height_m, extra_variables, source_locator) VALUES
  ('d2b1000e-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000001', 'd2b1000b-0000-0000-0000-000000000001', 30, NULL, '{}', 'L1'),
  ('d2b1000e-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000001', 'd2b1000b-0000-0000-0000-000000000001', NULL, NULL, '{"measurement_detail": "D2B1_DETAIL", "measured_quantity": "CIRCUMFERENCE"}', 'L2'),
  ('d2b1000e-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000001', 'd2b1000b-0000-0000-0000-000000000001', NULL, NULL, '{"measurement_detail": "D2B1_DETAIL", "measured_quantity": "DIAMETER"}', 'L3'),
  ('d2b1000e-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000001', 'd2b1000b-0000-0000-0000-000000000001', NULL, NULL, '{"measurement_detail": "D2B1_DETAIL", "measured_quantity": "DIAMETER"}', 'L4'),
  ('d2b1000e-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000001', 'd2b1000b-0000-0000-0000-000000000001', 40, 1.5, '{}', 'L5'),
  ('d2b1000e-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000001', 'd2b1000b-0000-0000-0000-000000000001', 5, NULL, '{}', 'L6'),
  ('d2b1000e-0000-0000-0000-000000000007', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000001', 'd2b1000b-0000-0000-0000-000000000001', 25, NULL, '{}', 'L7'),
  ('d2b1000e-0000-0000-0000-000000000008', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000001', 'd2b1000b-0000-0000-0000-000000000001', 20, NULL, '{}', 'L8'),
  ('d2b1000e-0000-0000-0000-000000000009', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000001', 'd2b1000b-0000-0000-0000-000000000001', NULL, NULL, '{"measurement_detail": "D2B1_DETAIL", "measured_quantity": "CIRCUMFERENCE", "c": 120}', 'L9'),
  ('d2b1000e-0000-0000-0000-000000000010', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000002', 'd2b1000b-0000-0000-0000-000000000001', 30, NULL, '{}', 'L10'),
  ('d2b1000e-0000-0000-0000-000000000011', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000003', 'd2b1000b-0000-0000-0000-000000000001', 30, NULL, '{}', 'L11'),
  ('d2b1000e-0000-0000-0000-000000000012', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000004', 'd2b1000b-0000-0000-0000-000000000001', NULL, NULL, '{"measurement_detail": "D2B1_DETAIL", "measured_quantity": "UNKNOWN"}', 'L12'),
  ('d2b1000e-0000-0000-0000-000000000013', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000001', 'd2b1000b-0000-0000-0000-000000000001', 30, NULL, '{}', 'L13'),
  ('d2b1000e-0000-0000-0000-000000000014', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000001', 'd2b1000b-0000-0000-0000-000000000001', NULL, NULL, '{"measurement_detail": "D2B1_DETAIL", "measured_quantity": "CIRCUMFERENCE"}', 'L14'),
  ('d2b1000e-0000-0000-0000-000000000015', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000001', 'd2b1000b-0000-0000-0000-000000000001', NULL, NULL, '{"measurement_detail": "D2B1_DETAIL", "measured_quantity": "DIAMETER"}', 'L15'),
  ('d2b1000e-0000-0000-0000-000000000016', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000d-0000-0000-0000-000000000001', 'd2b1000b-0000-0000-0000-000000000001', NULL, NULL, '{"measurement_detail": "D2B1_DETAIL", "measured_quantity": "UNKNOWN"}', 'L16');
UPDATE inv.import_batch SET status = 'committed', committed_at = now() WHERE id = 'd2b1000a-0000-0000-0000-000000000002';

------------------------------------------------------------------------------
-- D2B1-08 — détail de mesure : saisie (T-SAI ; PC-06, RV-01 à RV-05, RV-11, RV-12, RV-16, RV-17)
------------------------------------------------------------------------------
SELECT th.expect_value('D2B1-08a', 'Diamètre lu en cm : dbh_cm reste la valeur brute, aucun doublon ; profil déduit par la base ; auteur posé par la base',
  $q$WITH i AS (INSERT INTO inv.tree_measurement_detail (id, organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator, recorded_by)
     VALUES ('d2b1000f-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000001', 'DIAMETER', 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'L1', '00000000-0000-0000-0000-0000000000b2')
     RETURNING profile_id, raw_value, recorded_by) SELECT profile_id || '|' || coalesce(raw_value::text, 'NULL') || '|' || recorded_by FROM i$q$,
  'd2b10008-0000-0000-0000-000000000001|NULL|00000000-0000-0000-0000-0000000000a2');
SELECT th.expect_value('D2B1-08b', 'Circonférence : valeur brute et unité dans le détail, dbh_cm vide, marqueur de nature sans nombre ; valeur non arrondie',
  $q$WITH i AS (INSERT INTO inv.tree_measurement_detail (id, organization_id, property_id, tree_measurement_id, measured_quantity, raw_value, raw_unit, raw_value_as_written, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
     VALUES ('d2b1000f-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000002', 'CIRCUMFERENCE', 120.0001, 'cm', '120,0001', 'SINGLE', 'NOMINAL', 'CIRCUMFERENCE_TAPE', 'FIXED_RADIUS_BOUNDARY', 'L2')
     RETURNING raw_value::text) SELECT * FROM i$q$, '120.0001');
SELECT th.expect_value('D2B1-08c', 'Deux diamètres perpendiculaires : valeurs dans les lectures seulement',
  $q$WITH i AS (INSERT INTO inv.tree_measurement_detail (id, organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
     VALUES ('d2b1000f-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000003', 'DIAMETER', 'TWO_PERPENDICULAR', 'NOMINAL', 'CALIPER', 'NOT_RECORDED', 'L3') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_value('D2B1-08d', 'Diamètre en mm : valeur brute dans le détail, jamais convertie dans dbh_cm',
  $q$WITH i AS (INSERT INTO inv.tree_measurement_detail (id, organization_id, property_id, tree_measurement_id, measured_quantity, raw_value, raw_unit, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
     VALUES ('d2b1000f-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000004', 'DIAMETER', 123, 'mm', 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'L4') RETURNING raw_unit)
     SELECT raw_unit FROM i$q$, 'mm');
INSERT INTO inv.tree_measurement_detail (id, organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, non_standard_reason, instrument_used_code, borderline_observation, source_locator) VALUES
  ('d2b1000f-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000005', 'DIAMETER', 'SINGLE', 'ACTUAL', 'FORK', 'CALIPER', 'NONE', 'L5'),
  ('d2b1000f-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000006', 'DIAMETER', 'SINGLE', 'NOMINAL', NULL, 'CALIPER', 'NONE', 'L6');
INSERT INTO inv.tree_measurement_detail (id, organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, instrument_used_other_text, borderline_observation, source_locator) VALUES
  ('d2b1000f-0000-0000-0000-000000000007', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000007', 'DIAMETER', 'SINGLE', 'NOMINAL', 'OTHER', 'Compas électronique (test)', 'NONE', 'L7');
SELECT th.expect_value('D2B1-08e', 'Constats d''observation posés par la base : instrument non prévu (info), grandeur ≠ profil (warning), hauteur réelle ≠ nominale (info) ; aucune correction',
  $q$SELECT string_agg(right(detail_id::text, 2) || ':' || finding_code || ':' || severity, ',' ORDER BY detail_id, finding_code) FROM inv.tree_measurement_finding$q$,
  '02:MEASURED_QUANTITY_VS_PROTOCOL_DIVERGENCE:warning,05:MEASUREMENT_HEIGHT_DIFFERS_FROM_NOMINAL:info,07:INSTRUMENT_PLANNED_VS_USED_DIVERGENCE:info');
SELECT th.expect_value('D2B1-08f', 'Profil historique : grandeur UNKNOWN admise avec valeur brute dans le détail',
  $q$WITH i AS (INSERT INTO inv.tree_measurement_detail (id, organization_id, property_id, tree_measurement_id, measured_quantity, raw_value, raw_unit, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
     VALUES ('d2b1000f-0000-0000-0000-000000000012', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000012', 'UNKNOWN', 31, 'cm', 'UNKNOWN', 'UNKNOWN', 'UNKNOWN', 'NOT_RECORDED', 'L12') RETURNING measured_quantity)
     SELECT measured_quantity FROM i$q$, 'UNKNOWN');
-- Refus (une ligne de détail par cas, sur la mesure L8 libre).
SELECT th.expect_error('D2B1-08g', 'RV-01 : grandeur UNKNOWN sous un profil documenté (valeur brute et unité présentes)', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, raw_value, raw_unit, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000016', 'UNKNOWN', 31, 'cm', 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'L16')$q$, '23514');
SELECT th.expect_error('D2B1-08h', 'RV-02 : valeur brute sans unité', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, raw_value, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000014', 'CIRCUMFERENCE', 120, 'SINGLE', 'NOMINAL', 'CIRCUMFERENCE_TAPE', 'NONE', 'L14')$q$, '23514');
SELECT th.expect_error('D2B1-08i', 'RV-02 : unité qui n''est pas une longueur', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, raw_value, raw_unit, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000014', 'CIRCUMFERENCE', 120, 'ha', 'SINGLE', 'NOMINAL', 'CIRCUMFERENCE_TAPE', 'NONE', 'L14')$q$, '23514');
SELECT th.expect_error('D2B1-08j', 'RV-03 : valeur brute nulle refusée (jamais 0 pour « inconnu »)', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, raw_value, raw_unit, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000014', 'CIRCUMFERENCE', 0, 'cm', 'SINGLE', 'NOMINAL', 'CIRCUMFERENCE_TAPE', 'NONE', 'L14')$q$, '23514');
SELECT th.expect_error('D2B1-08k', 'Marqueur extra_variables porteur d''un nombre (seconde source numérique) refusé (PC-06)', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, raw_value, raw_unit, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000009', 'CIRCUMFERENCE', 120, 'cm', 'SINGLE', 'NOMINAL', 'CIRCUMFERENCE_TAPE', 'NONE', 'L9')$q$, '23514');
SELECT th.expect_error('D2B1-08l', 'RV-04 : instrument OTHER sans texte', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000008', 'DIAMETER', 'SINGLE', 'NOMINAL', 'OTHER', 'NONE', 'L8')$q$, '23514');
SELECT th.expect_error('D2B1-08m', 'RV-04 : texte d''instrument sans OTHER', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, instrument_used_other_text, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000008', 'DIAMETER', 'SINGLE', 'NOMINAL', 'CALIPER', 'x', 'NONE', 'L8')$q$, '23514');
SELECT th.expect_error('D2B1-08n', 'Mode de lecture OTHER sans texte refusé', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000008', 'DIAMETER', 'OTHER', 'NOMINAL', 'CALIPER', 'NONE', 'L8')$q$, '23514');
SELECT th.expect_error('D2B1-08o', 'Mesure non standard OTHER sans commentaire refusée', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, non_standard_reason, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000008', 'DIAMETER', 'SINGLE', 'NOMINAL', 'OTHER', 'CALIPER', 'NONE', 'L8')$q$, '23514');
SELECT th.expect_error('D2B1-08p', 'RV-05 : hauteur ACTUAL sans dbh_measure_height_m', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000008', 'DIAMETER', 'SINGLE', 'ACTUAL', 'CALIPER', 'NONE', 'L8')$q$, '23514');
SELECT th.expect_error('D2B1-08q', 'RV-16 : observation d''arbre limite booléenne ou hors vocabulaire refusée', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000008', 'DIAMETER', 'SINGLE', 'NOMINAL', 'CALIPER', 'TRUE', 'L8')$q$, '23514');
SELECT th.expect_error('D2B1-08r', 'PC-06 : diamètre lu en cm placé dans le détail au lieu de dbh_cm refusé (une seule source de la valeur brute)', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, raw_value, raw_unit, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000015', 'DIAMETER', 20, 'cm', 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'L15')$q$, '23514');
SELECT th.expect_error('D2B1-08r2', 'PC-06 : diamètre en cm répété dans le détail alors que dbh_cm est renseigné (doublon) refusé', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, raw_value, raw_unit, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000008', 'DIAMETER', 20, 'cm', 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'L8')$q$, '23514');
SELECT th.expect_error('D2B1-08s', 'RV-17 : circonférence alors que dbh_cm est renseigné (incohérence) refusée', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, raw_value, raw_unit, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000008', 'CIRCUMFERENCE', 63, 'cm', 'SINGLE', 'NOMINAL', 'CIRCUMFERENCE_TAPE', 'NONE', 'L8')$q$, '23514');
SELECT th.expect_error('D2B1-08t', 'Deux lectures perpendiculaires alors que dbh_cm est renseigné refusées (la moyenne est calculée)', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000008', 'DIAMETER', 'TWO_PERPENDICULAR', 'NOMINAL', 'CALIPER', 'NONE', 'L8')$q$, '23514');
SELECT th.expect_error('D2B1-08u', 'RV-11 : lot d''import validé refusé', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000010', 'DIAMETER', 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'L10')$q$, '23514');
SELECT th.expect_error('D2B1-08v', 'RV-11 : version de protocole sans profil ACTIVE refusée', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000011', 'DIAMETER', 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'L11')$q$, '23514');
SELECT th.expect_error('D2B1-08w', 'Profil déclaré différent de celui de la placette refusé', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, profile_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000008', (SELECT id FROM d2b1_draft WHERE k = 'HISTORICAL'), 'DIAMETER', 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'L8')$q$, '23514');
SELECT th.expect_error('D2B1-08x', 'RV-12 : second détail pour la même mesure refusé', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000001', 'DIAMETER', 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'L1')$q$, '23505');
SELECT th.expect_error('D2B1-08y', 'RV-12 : mesure inexistante → 23503, message fixe', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-0000000000ff', 'DIAMETER', 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'Lx')$q$, '23503');
SELECT th.expect_value('D2B1-08z', 'Aucune catégorie ni valeur calculée écrite dans le détail (INV-06) ; la mesure d''arbre est intacte',
  $q$SELECT (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'inv' AND table_name = 'tree_measurement_detail') || '|' ||
            (SELECT coalesce(dbh_cm::text, 'NULL') || '|' || extra_variables::text FROM inv.tree_measurement WHERE id = 'd2b1000e-0000-0000-0000-000000000002')$q$,
  '20|NULL|{"measured_quantity": "CIRCUMFERENCE", "measurement_detail": "D2B1_DETAIL"}');

------------------------------------------------------------------------------
-- D2B1-09 — lectures (PC-07)
------------------------------------------------------------------------------
INSERT INTO inv.tree_measurement_reading (organization_id, property_id, detail_id, reading_index, reading_value, reading_unit, reading_as_written) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000f-0000-0000-0000-000000000003', 1, 30.1, 'cm', '30,1'),
  ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000f-0000-0000-0000-000000000003', 2, 304, 'mm', '304');
SELECT th.expect_error('D2B1-09a', 'Troisième lecture refusée', $q$INSERT INTO inv.tree_measurement_reading (organization_id, property_id, detail_id, reading_index, reading_value, reading_unit)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000f-0000-0000-0000-000000000003', 3, 30, 'cm')$q$, '23514');
SELECT th.expect_error('D2B1-09b', 'Lecture sur un détail à lecture unique refusée', $q$INSERT INTO inv.tree_measurement_reading (organization_id, property_id, detail_id, reading_index, reading_value, reading_unit)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000f-0000-0000-0000-000000000001', 1, 30, 'cm')$q$, '23514');
SELECT th.expect_error('D2B1-09c', 'Lecture ≤ 0 refusée (RV-03)', $q$INSERT INTO inv.tree_measurement_reading (organization_id, property_id, detail_id, reading_index, reading_value, reading_unit)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000f-0000-0000-0000-000000000003', 3, 0, 'cm')$q$, '23514');
SELECT th.expect_error('D2B1-09d', 'Lecture dans une unité qui n''est pas une longueur refusée (RV-02)', $q$INSERT INTO inv.tree_measurement_reading (organization_id, property_id, detail_id, reading_index, reading_value, reading_unit)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000f-0000-0000-0000-000000000003', 2, 30, 'ha')$q$, '23514');

------------------------------------------------------------------------------
-- D2B1-10 — immuabilité (T-IMM ; INV-15, RV-14)
------------------------------------------------------------------------------
SELECT th.expect_error('D2B1-10a', 'Détail : modification refusée à l''application', $q$UPDATE inv.tree_measurement_detail SET instrument_used_code = 'DIAMETER_TAPE' WHERE id = 'd2b1000f-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('D2B1-10b', 'Détail : suppression refusée à l''application', $q$DELETE FROM inv.tree_measurement_detail WHERE id = 'd2b1000f-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('D2B1-10c', 'Lecture : modification refusée', $q$UPDATE inv.tree_measurement_reading SET reading_value = 31 WHERE reading_index = 1$q$, '42501');
SELECT th.expect_error('D2B1-10d', 'Constat d''observation : suppression refusée', $q$DELETE FROM inv.tree_measurement_finding$q$, '42501');
RESET ROLE;
SET LOCAL ROLE foret_owner;
SELECT th.expect_error('D2B1-10e', 'Détail : modification refusée même au propriétaire (déclencheur d''immuabilité)', $q$UPDATE inv.tree_measurement_detail SET source_locator = 'x' WHERE id = 'd2b1000f-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('D2B1-10f', 'Lecture : suppression refusée même au propriétaire', $q$DELETE FROM inv.tree_measurement_reading$q$, '42501');
RESET ROLE;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

------------------------------------------------------------------------------
-- D2B1-11 — exécutions et valeurs calculées (T-CONV, T-SEUIL, T-CAT ; INV-05, NE-xx, empreintes posées par la base)
------------------------------------------------------------------------------
INSERT INTO inv.measurement_calculation_run (id, organization_id, property_id, method_version_id, engine_name, engine_version, parameters) VALUES
  ('d2b10012-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', (SELECT id FROM ref.measurement_method_version WHERE method_code = 'circumference_to_diameter_pi'), '@foret/measurement-engine', 'test', '{}'),
  ('d2b10012-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', (SELECT id FROM ref.measurement_method_version WHERE method_code = 'reading_arithmetic_mean'), '@foret/measurement-engine', 'test', '{}'),
  ('d2b10012-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', (SELECT id FROM ref.measurement_method_version WHERE method_code = 'threshold_test'), '@foret/measurement-engine', 'test', '{}'),
  ('d2b10012-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', (SELECT id FROM ref.measurement_method_version WHERE method_code = 'size_category_assignment'), '@foret/measurement-engine', 'test', '{}'),
  ('d2b10012-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1ffff-0000-0000-0000-000000000001', '@foret/measurement-engine', 'test', '{}'),
  ('d2b10012-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', (SELECT id FROM ref.measurement_method_version WHERE method_code = 'circumference_to_diameter_pi'), '@foret/measurement-engine', 'test', '{}'),
  ('d2b10012-0000-0000-0000-000000000007', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', (SELECT id FROM ref.measurement_method_version WHERE method_code = 'reading_arithmetic_mean'), '@foret/measurement-engine', 'test', '{}');
-- Instantané d'entrée tel que le moteur le reçoit (projection de la base).
CREATE FUNCTION pg_temp.d2b1_snap(p_detail uuid, p_kind text) RETURNS jsonb LANGUAGE sql STABLE AS
  $f$ SELECT jsonb_build_object('spec', 'measurement-calc-input/1', 'calculation_kind', p_kind, 'input', inv.measurement_calc_input(p_detail, p_kind)) $f$;
GRANT EXECUTE ON FUNCTION pg_temp.d2b1_snap(uuid, text) TO foret_app;
SELECT th.expect_value('D2B1-11a', 'Conversion d = c/π (π mathématique) : acceptée ; empreintes, contexte, profil posés par la base ; hypothèses de forme',
  $q$WITH i AS (INSERT INTO inv.measurement_calculated_value (id, organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric, unit_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
     VALUES ('d2b10013-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000001', 'd2b1000f-0000-0000-0000-000000000002',
             'DIAMETER_FROM_CIRCUMFERENCE', 'COMPUTED', ((120.0001)::float8 / pi())::text::numeric, 'cm', '{}', '{}',
             (SELECT assumptions FROM ref.measurement_method_version WHERE method_code = 'circumference_to_diameter_pi'), pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE'))
     RETURNING *)
     SELECT (inputs_hash = encode(sha256(convert_to(inputs_snapshot::text, 'UTF8')), 'hex')) || '|' || (calculation_fingerprint ~ '^[0-9a-f]{64}$') || '|' ||
            (profile_content_hash = (SELECT content_hash FROM ref.inventory_measurement_profile WHERE id = 'd2b10008-0000-0000-0000-000000000001')) || '|' ||
            (calculation_context ->> 'method_code') || '|' || (value_numeric::float8 = 120.0001::float8 / pi()) FROM i$q$,
  'true|true|true|circumference_to_diameter_pi|true');
SELECT th.expect_error('D2B1-11b', 'Contre-épreuve : c / 3,14 refusé (INV-05)', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric, unit_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000006', 'd2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE', 'COMPUTED', 120.0001 / 3.14, 'cm', '{}', '{}',
          (SELECT assumptions FROM ref.measurement_method_version WHERE method_code = 'circumference_to_diameter_pi'), pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE'))$q$, '23514');
SELECT th.expect_error('D2B1-11c', 'Conversion sans hypothèse de forme refusée', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric, unit_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000006', 'd2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE', 'COMPUTED', ((120.0001)::float8 / pi())::text::numeric, 'cm', '{}', '{}',
          '{}', pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE'))$q$, '23514');
SELECT th.expect_error('D2B1-11d', 'Conversion dans une autre unité que celle de la circonférence refusée', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric, unit_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000006', 'd2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE', 'COMPUTED', ((120.0001)::float8 / pi())::text::numeric, 'mm', '{}', '{}',
          (SELECT assumptions FROM ref.measurement_method_version WHERE method_code = 'circumference_to_diameter_pi'), pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE'))$q$, '23514');
SELECT th.expect_error('D2B1-11e', 'Empreinte des entrées fournie par le client refusée (posée par la base)', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric, unit_code, missing_criteria, intermediates, assumptions, inputs_snapshot, inputs_hash)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000006', 'd2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE', 'COMPUTED', ((120.0001)::float8 / pi())::text::numeric, 'cm', '{}', '{}',
          (SELECT assumptions FROM ref.measurement_method_version WHERE method_code = 'circumference_to_diameter_pi'), pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE'), repeat('0', 64))$q$, '42501');
SELECT th.expect_error('D2B1-11f', 'Instantané d''entrée falsifié (valeur brute modifiée) refusé', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric, unit_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000006', 'd2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE', 'COMPUTED', ((120.0001)::float8 / pi())::text::numeric, 'cm', '{}', '{}',
          (SELECT assumptions FROM ref.measurement_method_version WHERE method_code = 'circumference_to_diameter_pi'),
          jsonb_set(pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE'), '{input,detail,raw_value}', '"121"'))$q$, '23514');
SELECT th.expect_error('D2B1-11g', 'Méthode de nature incompatible (exécution de test de seuil pour une conversion) refusée', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric, unit_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000003', 'd2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE', 'COMPUTED', ((120.0001)::float8 / pi())::text::numeric, 'cm', '{}', '{}',
          (SELECT assumptions FROM ref.measurement_method_version WHERE method_code = 'circumference_to_diameter_pi'), pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE'))$q$, '23514');
SELECT th.expect_error('D2B1-11h', 'NE-19 : méthode non exécutable (métadonnées seules) → COMPUTED refusé', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric, unit_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000005', 'd2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE', 'COMPUTED', ((120.0001)::float8 / pi())::text::numeric, 'cm', '{}', '{}',
          (SELECT assumptions FROM ref.measurement_method_version WHERE method_code = 'circumference_to_diameter_pi'), pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE'))$q$, '23514');
SELECT th.expect_value('D2B1-11i', 'NE-19 : méthode non exécutable → NON_EVALUABLE motivé accepté ; NE-04 : conversion d''un diamètre → NON_EVALUABLE',
  $q$WITH i AS (INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, reason_code, missing_criteria, intermediates, assumptions, inputs_snapshot) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000005', 'd2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE', 'NON_EVALUABLE', 'CONVERSION_METHOD_NOT_ACTIVE', '{d2b1_test_conversion@1}', '{}', '{}', pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE')),
     ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000001', 'd2b1000f-0000-0000-0000-000000000001', 'DIAMETER_FROM_CIRCUMFERENCE', 'NON_EVALUABLE', 'CONVERSION_SOURCE_NOT_CIRCUMFERENCE', '{circumference_reading}', '{}', '{}', pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000001', 'DIAMETER_FROM_CIRCUMFERENCE'))
     RETURNING value_status, reason_code) SELECT string_agg(value_status || ':' || reason_code, ',' ORDER BY reason_code) FROM i$q$,
  'NON_EVALUABLE:CONVERSION_METHOD_NOT_ACTIVE,NON_EVALUABLE:CONVERSION_SOURCE_NOT_CIRCUMFERENCE');
SELECT th.expect_error('D2B1-11j', 'NON_EVALUABLE sans motif refusé (CA-17)', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, missing_criteria, intermediates, assumptions, inputs_snapshot)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000003', 'd2b1000f-0000-0000-0000-000000000001', 'THRESHOLD_STATUS', 'NON_EVALUABLE', '{}', '{}', '{}', pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000001', 'THRESHOLD_STATUS'))$q$, '23514');
SELECT th.expect_error('D2B1-11k', 'Motif hors liste (NOT_COMPUTABLE de 4C) refusé (S24)', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, reason_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000003', 'd2b1000f-0000-0000-0000-000000000001', 'THRESHOLD_STATUS', 'NON_EVALUABLE', 'NOT_COMPUTABLE', '{}', '{}', '{}', pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000001', 'THRESHOLD_STATUS'))$q$, '23514');
SELECT th.expect_error('D2B1-11l', 'NON_EVALUABLE avec une valeur (0 pour « inconnu ») refusé', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric, unit_code, reason_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000001', 'd2b1000f-0000-0000-0000-000000000004', 'DIAMETER_FROM_CIRCUMFERENCE', 'NON_EVALUABLE', 0, 'cm', 'CONVERSION_SOURCE_NOT_CIRCUMFERENCE', '{}', '{}', '{}', pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000004', 'DIAMETER_FROM_CIRCUMFERENCE'))$q$, '23514');
SELECT th.expect_value('D2B1-11m', 'Moyenne exacte de 30,1 cm et 304 mm = 30,25 cm acceptée',
  $q$WITH i AS (INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric, unit_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000002', 'd2b1000f-0000-0000-0000-000000000003', 'READING_MEAN', 'COMPUTED', 30.25, 'cm', '{}', '{}', '{}', pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000003', 'READING_MEAN'))
     RETURNING value_numeric::text || ' ' || unit_code AS v) SELECT v FROM i$q$, '30.25 cm');
SELECT th.expect_error('D2B1-11n', 'Moyenne incohérente avec les lectures refusée', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric, unit_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000007', 'd2b1000f-0000-0000-0000-000000000003', 'READING_MEAN', 'COMPUTED', 30.3, 'cm', '{}', '{}', '{}', pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000003', 'READING_MEAN'))$q$, '23514');
SELECT th.expect_value('D2B1-11o', 'Test de seuil : BELOW_THRESHOLD (arbre de 5 cm conservé, jamais supprimé)',
  $q$WITH v AS (INSERT INTO inv.measurement_calculated_value (id, organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
     VALUES ('d2b10013-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000003', 'd2b1000f-0000-0000-0000-000000000006', 'THRESHOLD_STATUS', 'COMPUTED', 'BELOW_THRESHOLD', '{}',
             '{"threshold_id": "d2b10010-0000-0000-0000-000000000001"}', '{}', pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000006', 'THRESHOLD_STATUS')) RETURNING value_code)
     SELECT value_code FROM v$q$, 'BELOW_THRESHOLD');
SELECT th.expect_value('D2B1-11o2', 'Constat MEASURED_BELOW_DECLARED_THRESHOLD lié au test de seuil calculé',
  $q$WITH f AS (INSERT INTO inv.tree_measurement_finding (organization_id, property_id, detail_id, tree_measurement_id, calculated_value_id, finding_code, severity, message, evidence, status)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000f-0000-0000-0000-000000000006', 'd2b1000e-0000-0000-0000-000000000001', 'd2b10013-0000-0000-0000-000000000006',
             'MEASURED_BELOW_DECLARED_THRESHOLD', 'info', 'Arbre sous le seuil (conservé)', '{"threshold": "7.5 cm"}', 'open') RETURNING tree_measurement_id)
     SELECT tree_measurement_id::text FROM f$q$, 'd2b1000e-0000-0000-0000-000000000006');
SELECT th.expect_error('D2B1-11p', 'MEASURED_BELOW_DECLARED_THRESHOLD sans test de seuil calculé refusé', $q$INSERT INTO inv.tree_measurement_finding (organization_id, property_id, detail_id, tree_measurement_id, finding_code, severity, message, evidence, status)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000f-0000-0000-0000-000000000001', 'd2b1000e-0000-0000-0000-000000000001', 'MEASURED_BELOW_DECLARED_THRESHOLD', 'info', 'x', '{"x": 1}', 'open')$q$, '23514');
SELECT th.expect_error('D2B1-11q', 'Constat d''observation : code de niveau profil refusé', $q$INSERT INTO inv.tree_measurement_finding (organization_id, property_id, detail_id, tree_measurement_id, finding_code, severity, message, evidence, status)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000f-0000-0000-0000-000000000001', 'd2b1000e-0000-0000-0000-000000000001', 'THRESHOLD_EXPLICIT_VS_CONVENTION_DIVERGENCE', 'warning', 'x', '{"x": 1}', 'open')$q$, '23514');
SELECT th.expect_error('D2B1-11r', 'Code de seuil hors MEETS / BELOW refusé', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000003', 'd2b1000f-0000-0000-0000-000000000001', 'THRESHOLD_STATUS', 'COMPUTED', 'MAYBE', '{}', '{}', '{}', pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000001', 'THRESHOLD_STATUS'))$q$, '23514');
SELECT th.expect_value('D2B1-11s', 'Catégorie K2 (référentiel du profil) acceptée ; empreinte du référentiel posée par la base',
  $q$WITH i AS (INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000004', 'd2b1000f-0000-0000-0000-000000000001', 'SIZE_CATEGORY', 'COMPUTED', 'K2', '{}', '{}', '{}', pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000001', 'SIZE_CATEGORY'))
     RETURNING value_code, referential_id, referential_content_hash)
     SELECT value_code || '|' || referential_id || '|' || (referential_content_hash = (SELECT content_hash FROM ref.size_category_referential WHERE id = 'd2b10006-0000-0000-0000-000000000001')) FROM i$q$,
  'K2|d2b10006-0000-0000-0000-000000000001|true');
SELECT th.expect_error('D2B1-11t', 'Catégorie absente du référentiel du profil refusée', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000004', 'd2b1000f-0000-0000-0000-000000000005', 'SIZE_CATEGORY', 'COMPUTED', 'K9', '{}', '{}', '{}', pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000005', 'SIZE_CATEGORY'))$q$, '23514');
SELECT th.expect_value('D2B1-11u', 'Reproductibilité : deux exécutions sur la même entrée → même empreinte des entrées et même empreinte de calcul',
  $q$WITH i AS (INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric, unit_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000006', 'd2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE', 'COMPUTED', ((120.0001)::float8 / pi())::text::numeric, 'cm', '{}', '{}',
             (SELECT assumptions FROM ref.measurement_method_version WHERE method_code = 'circumference_to_diameter_pi'), pg_temp.d2b1_snap('d2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE'))
     RETURNING inputs_hash, calculation_fingerprint)
     SELECT (i.inputs_hash = v.inputs_hash AND i.calculation_fingerprint = v.calculation_fingerprint)::text FROM i, inv.measurement_calculated_value v WHERE v.id = 'd2b10013-0000-0000-0000-000000000001'$q$, 'true');
SELECT th.expect_error('D2B1-11v', 'Valeur calculée immuable', $q$UPDATE inv.measurement_calculated_value SET value_code = 'K1' WHERE value_code = 'K2'$q$, '42501');
SELECT th.expect_error('D2B1-11w', 'Exécution immuable', $q$UPDATE inv.measurement_calculation_run SET engine_version = 'x'$q$, '42501');

------------------------------------------------------------------------------
-- D2B1-12 — isolation des organisations (T-RLS ; RV-15, message fixe sans oracle)
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('D2B1-12a', 'B ne lit ni profils, ni inférences, ni constats, ni détails, ni lectures, ni valeurs de A ; lit les vocabulaires globaux',
  $q$SELECT (SELECT count(*) FROM ref.inventory_measurement_profile) || '|' || (SELECT count(*) FROM ref.measurement_threshold_inference) || '|' ||
            (SELECT count(*) FROM ref.measurement_profile_finding) || '|' || (SELECT count(*) FROM ref.size_category_referential) || '|' ||
            (SELECT count(*) FROM inv.tree_measurement_detail) || '|' || (SELECT count(*) FROM inv.tree_measurement_reading) || '|' ||
            (SELECT count(*) FROM inv.measurement_calculated_value) || '|' || (SELECT count(*) FROM inv.tree_measurement_finding) || '|' ||
            (SELECT count(*) > 0 FROM ref.inventory_vocabulary_term)$q$, '0|0|0|0|0|0|0|0|true');
SELECT th.expect_value('D2B1-12b', 'Entrée de calcul d''un détail de A demandée par B : rien (NULL)',
  $q$SELECT coalesce(inv.measurement_calc_input('d2b1000f-0000-0000-0000-000000000002', 'DIAMETER_FROM_CIRCUMFERENCE')::text, 'NULL')$q$, 'NULL');
SELECT th.expect_error('D2B1-12c', 'B écrivant un détail dans la propriété de A : refus de la garde de portée (42501)', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b1000e-0000-0000-0000-000000000013', 'DIAMETER', 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'x')$q$, '42501');
SELECT th.expect_error('D2B1-12d', 'B citant une mesure de A dans sa propre propriété : même réponse qu''une mesure inexistante (23503)', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000b1', 'd2b10000-0000-0000-0000-0000000000b1', 'd2b1000e-0000-0000-0000-000000000013', 'DIAMETER', 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'x')$q$, '23503');
SELECT th.expect_error('D2B1-12e', 'B citant une mesure inexistante : 23503 (identique)', $q$INSERT INTO inv.tree_measurement_detail (organization_id, property_id, tree_measurement_id, measured_quantity, reading_mode, height_status, instrument_used_code, borderline_observation, source_locator)
  VALUES ('00000000-0000-0000-0000-0000000000b1', 'd2b10000-0000-0000-0000-0000000000b1', 'd2b1000e-0000-0000-0000-0000000000ff', 'DIAMETER', 'SINGLE', 'NOMINAL', 'CALIPER', 'NONE', 'x')$q$, '23503');
SELECT th.expect_error('D2B1-12f', 'B : profil sur une version de protocole de A refusé (même portée exigée)', $q$INSERT INTO ref.inventory_measurement_profile (protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity, nominal_height_status, rounding_rule, category_selection, slope_correction_method, rights_status, commercial_use_assumed, rights_note)
  VALUES ('d2b10002-0000-0000-0000-000000000007', '00000000-0000-0000-0000-0000000000b1', 'organization', 'X', 1, 'x', 'DOCUMENTED', 'DIAMETER', 'UNKNOWN', 'NONE', 'NONE_DECLARED', 'NONE', 'CREATED_FOR_APPLICATION', 'YES', 'x')$q$, '23503');
SELECT th.expect_error('D2B1-12g', 'B : inférence sur un profil de A refusée (profil invisible : même réponse qu''un profil inexistant)', $q$INSERT INTO ref.measurement_threshold_inference (profile_id, inferred_value, inferred_quantity, inferred_unit, inferred_operator, population_scope, population_key, evidence_kind, evidence, status)
  VALUES ('d2b10008-0000-0000-0000-000000000001', 7.5, 'DIAMETER', 'cm', 'UNKNOWN', 'ALL_STEMS', 'x', 'DOCUMENT_STATEMENT', '{"source_locator": "p. 9"}', 'INFERRED_PENDING_VALIDATION')$q$, '23503');
SELECT th.expect_value('D2B1-12h', 'B : validation d''une inférence de A sans effet (0 ligne)',
  $q$WITH u AS (UPDATE ref.measurement_threshold_inference SET status = 'REJECTED', decision_note = 'x' RETURNING 1) SELECT count(*)::text FROM u$q$, '0');
SELECT th.expect_error('D2B1-12i', 'B : valeur calculée sur un détail de A refusée', $q$INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, reason_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2b10000-0000-0000-0000-0000000000a1', 'd2b10012-0000-0000-0000-000000000003', 'd2b1000f-0000-0000-0000-000000000001', 'THRESHOLD_STATUS', 'NON_EVALUABLE', 'THRESHOLD_UNDECLARED', '{}', '{}', '{}', '{}')$q$, '42501');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

------------------------------------------------------------------------------
-- D2B1-99 — non-régression : inventaire existant inchangé (D2A-25), aucune décision humaine simulée
------------------------------------------------------------------------------
RESET ROLE;
SELECT th.expect_value('D2B1-99a', 'Inventaire et référentiels existants (hors lignes de test d2b1) : empreintes identiques avant / après',
  $q$SELECT count(*)::text FROM d2b1_inv_hash h WHERE h.h <> CASE h.t
      WHEN 'tree_measurement' THEN (SELECT md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tree_measurement x WHERE x.id::text NOT LIKE 'd2b1%')
      WHEN 'plot' THEN (SELECT md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.plot x WHERE x.id::text NOT LIKE 'd2b1%')
      WHEN 'plot_revision' THEN (SELECT md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.plot_revision x WHERE x.id::text NOT LIKE 'd2b1%')
      WHEN 'tally' THEN (SELECT md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tally x)
      WHEN 'inventory_protocol_version' THEN (SELECT md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM ref.inventory_protocol_version x WHERE x.id::text NOT LIKE 'd2b1%')
      WHEN 'dbh_class_convention' THEN (SELECT md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM ref.dbh_class_convention x WHERE x.id::text NOT LIKE 'd2b1%')
      ELSE (SELECT md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.computation_result x) END$q$, '0');
SELECT th.expect_value('D2B1-99b', 'Aucune inférence VALIDATED ni constat clos sans auteur humain identifié',
  $q$SELECT (SELECT count(*) FROM ref.measurement_threshold_inference WHERE status <> 'INFERRED_PENDING_VALIDATION' AND decided_by IS NULL) +
            (SELECT count(*) FROM ref.measurement_profile_finding WHERE status <> 'open' AND resolved_by IS NULL) +
            (SELECT count(*) FROM inv.tree_measurement_finding WHERE status <> 'open' AND resolved_by IS NULL) || ''$q$, '0');

ROLLBACK;
