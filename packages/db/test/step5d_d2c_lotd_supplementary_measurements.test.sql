-- Étape 5D-D2c, lot D — mesures dendrométriques supplémentaires et provenance (Q-T3, migration 0038). Non spatial.
-- Données SYNTHÉTIQUES uniquement (préfixe d2cd…) : arbres, hauteurs, découpes et DMM de TEST ; les méthodes « D2CD_FICTIF »
-- n'existent que dans cette transaction ANNULÉE (ROLLBACK) ; ce ne sont jamais des tarifs.
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

------------------------------------------------------------------------------
-- LDS-00 — structure après migration, compatibilité
------------------------------------------------------------------------------
SELECT th.expect_value('LDS-00a', 'Migration 0038 appliquée ; 0001 → 0037 inchangées (48 fichiers antérieurs)',
  $q$SELECT (SELECT count(*) FROM meta.schema_migration WHERE version = '0038_tree_supplementary_measurements' AND status = 'APPLIED') || '|' ||
            (SELECT count(*) FROM meta.schema_migration WHERE version < '0038')$q$, '1|48');
SELECT th.expect_value('LDS-00b', 'Nouvelle table : RLS activée et forcée, politique pour foret_app, audit, immuabilité, garde de portée',
  $q$SELECT c.relrowsecurity::text || c.relforcerowsecurity::text || '|' ||
            (SELECT string_agg(t.tgname, ',' ORDER BY t.tgname COLLATE "C") FROM pg_trigger t WHERE t.tgrelid = c.oid AND NOT t.tgisinternal) || '|' ||
            EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = c.oid AND (SELECT oid FROM pg_roles WHERE rolname = 'foret_app') = ANY (p.polroles))::text || '|' ||
            has_table_privilege('foret_app', c.oid, 'UPDATE')::text || has_table_privilege('foret_app', c.oid, 'DELETE')::text
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'inv' AND c.relname = 'tree_supplementary_measurement'$q$,
  'truetrue|tree_supplementary_measurement_a_write_scope,tree_supplementary_measurement_audit,tree_supplementary_measurement_b_check,tree_supplementary_measurement_immutable|true|falsefalse');
SELECT th.expect_value('LDS-00c', 'Aucune fonction SECURITY DEFINER ; search_path fixé (garde du lot D et contrôle du catalogue remplacé)',
  $q$SELECT count(*) FILTER (WHERE p.prosecdef) || '|' || count(*) FILTER (WHERE p.proconfig IS NULL OR NOT ('search_path=pg_catalog, pg_temp' = ANY (p.proconfig))) || '|' || count(*)
     FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE (n.nspname, p.proname) IN (('inv', 'check_tree_supplementary_measurement'), ('ref', 'check_volume_method_version'))$q$, '0|0|2');
SELECT th.expect_value('LDS-00d', 'ref.content_hash inchangée ; inv.tree_measurement et inv.plot : définition identique à l''état 0035 (empreinte de D2C-00e)',
  $q$SELECT (SELECT md5(prosrc) FROM pg_proc WHERE oid = 'ref.content_hash(text, uuid, jsonb)'::regprocedure) || '|' || (SELECT md5(string_agg(x, '|' ORDER BY x)) FROM (
      SELECT 'col:' || c.relname || ':' || a.attname || ':' || format_type(a.atttypid, a.atttypmod) || ':' || a.attnotnull AS x FROM pg_attribute a JOIN pg_class c ON c.oid = a.attrelid JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot') AND a.attnum > 0 AND NOT a.attisdropped
      UNION ALL SELECT 'con:' || c.relname || ':' || k.conname || ':' || pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class c ON c.oid = k.conrelid JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot')
      UNION ALL SELECT 'trg:' || c.relname || ':' || t.tgname || ':' || pg_get_triggerdef(t.oid) FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot') AND NOT t.tgisinternal
      UNION ALL SELECT 'pol:' || c.relname || ':' || p.polname || ':' || coalesce(pg_get_expr(p.polqual, p.polrelid), '') || ':' || coalesce(pg_get_expr(p.polwithcheck, p.polrelid), '') FROM pg_policy p JOIN pg_class c ON c.oid = p.polrelid JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot')
      UNION ALL SELECT 'acl:' || c.relname || ':' || coalesce(c.relacl::text, '') || ':' || c.relrowsecurity || c.relforcerowsecurity FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot')) s)$q$, '74d77809e8a0f1874be4d7ea92044062|579e4ce97f4f2ed46a1ffb584e67af09');
SELECT th.expect_value('LDS-00e', 'Unités : 22 (aucune unité composée ajoutée pour la DMM) ; aucune mesure supplémentaire chargée par la migration',
  $q$SELECT (SELECT count(*) FROM ref.unit) || '|' || (SELECT count(*) FROM inv.tree_supplementary_measurement)$q$, '22|0');
SELECT th.expect_value('LDS-00f', 'Contrôle du catalogue remplacé : règles antérieures conservées (droits, statut scientifique, contenu, contrôles, unité de sortie, synthétique, volume saisi)',
  $q$SELECT (position('IF NEW.rights_status NOT IN (''INTERNAL_USE_GRANTED'', ''REDISTRIBUTION_GRANTED'', ''OPEN_LICENCE'', ''OWN_DATA'') THEN' IN d) > 0)::text
         || (position('IF NEW.scientific_status IN (''NOT_ASSESSED'', ''TRANSCRIBED_UNVERIFIED'') THEN' IN d) > 0)::text
         || (position('IF NEW.content_kind = ''NOT_LOADED'' THEN' IN d) > 0)::text || (position('IF jsonb_array_length(NEW.tests) = 0 THEN' IN d) > 0)::text
         || (position('u.kind = ''volume'') THEN' IN d) > 0)::text || (position('IF NEW.scientific_status = ''SYNTHETIC_TEST_ONLY'' AND NEW.scope = ''platform'' THEN' IN d) > 0)::text
         || (position('IF NEW.family = ''MANUAL_VOLUME'' THEN' IN d) > 0)::text
     FROM (SELECT pg_get_functiondef('ref.check_volume_method_version()'::regprocedure) AS d) f$q$, 'truetruetruetruetruetruetrue');

-- Empreintes de l'inventaire et du catalogue existants (lecture superutilisateur), comparées en fin de fichier.
CREATE TEMP TABLE lds_inv_hash ON COMMIT DROP AS
  SELECT 'tree_measurement' AS t, md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) AS h FROM inv.tree_measurement x UNION ALL
  SELECT 'tree_measurement_detail', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tree_measurement_detail x UNION ALL
  SELECT 'computation_result', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.computation_result x UNION ALL
  SELECT 'volume_method_version', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM ref.volume_method_version x;

CREATE FUNCTION th.d2cd_method(p jsonb) RETURNS void LANGUAGE plpgsql AS $f$
DECLARE base jsonb := jsonb_build_object(
  'organization_id', '00000000-0000-0000-0000-0000000000a1', 'scope', 'organization', 'code', 'D2CD_FICTIF', 'version', 1,
  'name', 'Méthode FICTIVE de test (lot D) — jamais un tarif', 'family', 'TWO_ENTRY_TARIFF', 'author_or_body', 'Jeu de test', 'source_document', 'FIXTURE-FICTIVE',
  'rights_status', 'OWN_DATA', 'diffusion_status', 'INTERNAL_ONLY', 'rights_note', 'Données de test', 'scientific_status', 'SOURCE_VERIFIED',
  'scientific_note', 'Fictif', 'species_scope', jsonb_build_array('quercus_petraea'), 'territorial_scope_kind', 'NOT_RESTRICTED_BY_SOURCE',
  'territorial_justification', 'Test', 'inputs', jsonb_build_array(jsonb_build_object('name', 'd', 'quantity', 'DBH', 'unit', 'cm')),
  'validity_domain', jsonb_build_object('d', jsonb_build_object('min', 10, 'max', 80), 'x', jsonb_build_object('min', 0, 'max', 50)), 'volume_kind', 'BOIS_FORT_TIGE',
  'volume_source_label', 'Volume fictif', 'bark_convention', 'OVER_BARK', 'top_cut_kind', 'DIAMETER', 'top_cut_value_cm', 7, 'output_unit', 'm3', 'content_kind', 'NOT_LOADED',
  'content_not_loaded_reason', 'Méthode fictive de test : aucun contenu', 'tests', '[]'::jsonb) || p;
  cols text;
BEGIN
  SELECT string_agg(quote_ident(k), ', ') INTO cols FROM jsonb_object_keys(base) k;
  EXECUTE format('INSERT INTO ref.volume_method_version (%s) SELECT %s FROM jsonb_populate_record(NULL::ref.volume_method_version, $1)', cols, cols) USING base;
END $f$;
GRANT EXECUTE ON FUNCTION th.d2cd_method(jsonb) TO foret_app;

------------------------------------------------------------------------------
-- Données de départ (synthétiques) : ORG_A (alice) ; ORG_B (bob)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('d2cd0001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété D2c lot D (test synthétique)');
INSERT INTO ref.inventory_protocol (id, organization_id, scope, code, label) VALUES
  ('d2cd0002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2CD_PROTO', 'Protocole de test lot D (compas, plein)');
UPDATE ref.inventory_protocol SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2cd"}' WHERE id = 'd2cd0002-0000-0000-0000-000000000001';
INSERT INTO ref.inventory_protocol_version (id, protocol_id, organization_id, scope, code, version, documentation_status, measurement_mode, sampling_method,
                                            dbh_class_scheme_id, height_measurement, slope_correction, area_fraction_semantics) VALUES
  ('d2cd0003-0000-0000-0000-000000000001', 'd2cd0002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2CD_PROTO', 1, 'documented', 'individual_tree', 'full_census', NULL, 'all_trees', 'none', 'not_applicable');
UPDATE ref.inventory_protocol_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2cd"}' WHERE id = 'd2cd0003-0000-0000-0000-000000000001';
INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label) VALUES
  ('d2cd0006-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'D2CD_CAMP', 'Campagne de test lot D');
INSERT INTO inv.import_batch (id, organization_id, property_id, campaign_id, source_description, parser_name, parser_version) VALUES
  ('d2cd0007-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd0006-0000-0000-0000-000000000001', 'Lot de test D', 'test', '1');
INSERT INTO inv.species_label (id, organization_id, label_as_written) VALUES ('d2cd0008-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'Chêne (test lot D)');
INSERT INTO inv.plot (id, organization_id, property_id, campaign_id) VALUES
  ('d2cd0009-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd0006-0000-0000-0000-000000000001');
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES
  ('d2cd000a-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd0006-0000-0000-0000-000000000001', 'd2cd0009-0000-0000-0000-000000000001', 1, 'd2cd0007-0000-0000-0000-000000000001', 'd2cd0003-0000-0000-0000-000000000001', 'plot_sheet', 'Relevé en plein (test)');
-- T1 : d = 20 cm, h = 15 m ; T2 : d = 30 cm, sans hauteur ; T3 : d = 25 cm, h = 12 m (cas refusés).
INSERT INTO inv.tree_measurement (id, organization_id, property_id, plot_revision_id, species_label_id, dbh_cm, dbh_measure_height_m, total_height_m, extra_variables, source_locator) VALUES
  ('d2cd000b-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000a-0000-0000-0000-000000000001', 'd2cd0008-0000-0000-0000-000000000001', 20, NULL, 15, '{}', 'T1'),
  ('d2cd000b-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000a-0000-0000-0000-000000000001', 'd2cd0008-0000-0000-0000-000000000001', 30, NULL, NULL, '{}', 'T2'),
  ('d2cd000b-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000a-0000-0000-0000-000000000001', 'd2cd0008-0000-0000-0000-000000000001', 25, NULL, 12, '{}', 'T3');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('d2cd0001-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'Propriété D2c lot D-B (test synthétique)');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
RESET ROLE;
CREATE TEMP TABLE lds_tree_hash ON COMMIT DROP AS
  SELECT md5(string_agg(x::text, '|' ORDER BY x::text)) AS h FROM inv.tree_measurement x WHERE x.id::text LIKE 'd2cd%';
SET LOCAL ROLE foret_app;

------------------------------------------------------------------------------
-- LDS-01 — Q-T3 : mesures supplémentaires acceptées, avec provenance
------------------------------------------------------------------------------
INSERT INTO inv.tree_supplementary_measurement (id, organization_id, property_id, tree_measurement_id, quantity, value, value_unit, cut_kind, cut_diameter_value, cut_diameter_unit, provenance, source_locator) VALUES
  ('d2cd0010-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000001', 'CUT_HEIGHT', 10, 'm', 'TOP_DIAMETER', 7, 'cm', 'FIELD_MEASURED', 'Fiche T1');
SELECT th.expect_value('LDS-01a', 'Hauteur de découpe mesurée (10 m, découpe 7 cm fin bout) : conservée telle quelle, auteur et date posés par la base ; relevé d''arbre inchangé',
  $q$SELECT s.value || ' ' || s.value_unit || '|' || s.cut_kind || ':' || s.cut_diameter_value || s.cut_diameter_unit || '|' || s.provenance || '|' || (s.recorded_by IS NOT NULL) || '|' || x.total_height_m
     FROM inv.tree_supplementary_measurement s JOIN inv.tree_measurement x ON x.id = s.tree_measurement_id WHERE s.id = 'd2cd0010-0000-0000-0000-000000000001'$q$,
  '10 m|TOP_DIAMETER:7cm|FIELD_MEASURED|true|15.00');
INSERT INTO inv.tree_supplementary_measurement (id, organization_id, property_id, tree_measurement_id, quantity, value, value_unit, per_length_unit, provenance, method_description, source_locator) VALUES
  ('d2cd0010-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000002', 'DMM', 1.5, 'cm', 'm', 'ESTIMATED', 'Estimation à l''œil sur la grume (test)', 'Fiche T2');
INSERT INTO inv.tree_supplementary_measurement (id, organization_id, property_id, tree_measurement_id, quantity, value, value_unit, provenance, source_locator) VALUES
  ('d2cd0010-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000001', 'TOTAL_HEIGHT', 1500, 'cm', 'FIELD_MEASURED', 'Fiche T1');
INSERT INTO inv.tree_supplementary_measurement (id, organization_id, property_id, tree_measurement_id, quantity, value, value_unit, cut_kind, cut_description, provenance, source_reference, source_locator) VALUES
  ('d2cd0010-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000002', 'CUT_HEIGHT', 8, 'm', 'DESCRIBED', 'Hauteur marchande (usage local, test)', 'IMPORTED', 'Tableur de cubage 2019 (test)', 'Ligne 12');
SELECT th.expect_value('LDS-01b', 'DMM estimée (méthode écrite), provenance de la hauteur totale (1500 cm = 15 m relevés), hauteur marchande importée (source écrite) : acceptées',
  $q$SELECT string_agg(quantity || ':' || provenance, ',' ORDER BY id) FROM inv.tree_supplementary_measurement WHERE id::text LIKE 'd2cd0010-%'$q$,
  'CUT_HEIGHT:FIELD_MEASURED,DMM:ESTIMATED,TOTAL_HEIGHT:FIELD_MEASURED,CUT_HEIGHT:IMPORTED');
SELECT th.expect_value('LDS-01c', 'Facultatif : un arbre sans aucune mesure supplémentaire reste un relevé valide',
  $q$SELECT count(*) FROM inv.tree_measurement x WHERE x.id = 'd2cd000b-0000-0000-0000-000000000003' AND NOT EXISTS (SELECT 1 FROM inv.tree_supplementary_measurement s WHERE s.tree_measurement_id = x.id)$q$, '1');

------------------------------------------------------------------------------
-- LDS-02 — refus : aucune valeur inventée, provenance complète, cohérence
------------------------------------------------------------------------------
SELECT th.expect_error('LDS-02a', 'Provenance d''une hauteur totale non relevée refusée (aucune valeur créée ici)',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000002', 'TOTAL_HEIGHT', 15, 'm', 'FIELD_MEASURED', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02b', 'Hauteur totale différente de celle du relevé refusée (12 m relevés, 13 m déclarés)',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'TOTAL_HEIGHT', 13, 'm', 'FIELD_MEASURED', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02c', 'Hauteur de découpe supérieure à la hauteur totale relevée refusée (13 m > 12 m)',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, cut_kind, cut_diameter_value, cut_diameter_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'CUT_HEIGHT', 13, 'm', 'TOP_DIAMETER', 7, 'cm', 'FIELD_MEASURED', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02d', 'Valeur estimée sans méthode refusée',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, per_length_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'DMM', 1, 'cm', 'm', 'ESTIMATED', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02e', 'Valeur calculée sans méthode refusée',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, per_length_unit, provenance, method_description, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'DMM', 1, 'cm', 'm', 'CALCULATED', '  ', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02f', 'Valeur importée sans référence de la source refusée',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, per_length_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'DMM', 1, 'cm', 'm', 'IMPORTED', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02g', 'Provenance inconnue refusée',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, per_length_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'DMM', 1, 'cm', 'm', 'DEVINEE', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02h', 'Hauteur de découpe sans définition de la découpe refusée',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'CUT_HEIGHT', 8, 'm', 'FIELD_MEASURED', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02i', 'Définition de découpe sur une autre grandeur refusée',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, per_length_unit, cut_kind, cut_description, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'DMM', 1, 'cm', 'm', 'DESCRIBED', 'x', 'FIELD_MEASURED', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02j', 'DMM sans unité du dénominateur refusée',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'DMM', 1, 'cm', 'FIELD_MEASURED', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02k', 'DMM avec un dénominateur qui n''est pas une longueur refusée',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, per_length_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'DMM', 1, 'cm', 'ha', 'FIELD_MEASURED', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02l', 'Valeur dans une unité qui n''est pas une longueur refusée',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, cut_kind, cut_diameter_value, cut_diameter_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'CUT_HEIGHT', 8, 'm3', 'TOP_DIAMETER', 7, 'cm', 'FIELD_MEASURED', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02m', 'Hauteur nulle refusée (aucun zéro à la place d''une donnée absente)',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, cut_kind, cut_diameter_value, cut_diameter_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'CUT_HEIGHT', 0, 'm', 'TOP_DIAMETER', 7, 'cm', 'FIELD_MEASURED', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02n', 'Deuxième valeur en vigueur pour le même arbre et la même grandeur refusée (remplacement explicite exigé)',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, cut_kind, cut_diameter_value, cut_diameter_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000001', 'CUT_HEIGHT', 9, 'm', 'TOP_DIAMETER', 7, 'cm', 'FIELD_MEASURED', 'x')$q$, '23514');
SELECT th.expect_error('LDS-02o', 'Arbre inexistant refusé',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, per_length_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-0000000000ff', 'DMM', 1, 'cm', 'm', 'FIELD_MEASURED', 'x')$q$, '23503');

------------------------------------------------------------------------------
-- LDS-03 — corrections : nouvelle ligne motivée, historique conservé, immuabilité
------------------------------------------------------------------------------
INSERT INTO inv.tree_supplementary_measurement (id, organization_id, property_id, tree_measurement_id, quantity, value, value_unit, cut_kind, cut_diameter_value, cut_diameter_unit, provenance, source_locator, supersedes_id, correction_reason) VALUES
  ('d2cd0011-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000001', 'CUT_HEIGHT', 9.5, 'm', 'TOP_DIAMETER', 7, 'cm', 'FIELD_MEASURED', 'Fiche T1, relecture', 'd2cd0010-0000-0000-0000-000000000001', 'Erreur de lecture du dendromètre (test)');
SELECT th.expect_value('LDS-03a', 'Correction motivée : la nouvelle valeur est en vigueur, l''ancienne est conservée',
  $q$SELECT (SELECT value::text FROM inv.tree_supplementary_measurement_current WHERE tree_measurement_id = 'd2cd000b-0000-0000-0000-000000000001' AND quantity = 'CUT_HEIGHT') || '|' ||
            (SELECT count(*) FROM inv.tree_supplementary_measurement WHERE tree_measurement_id = 'd2cd000b-0000-0000-0000-000000000001' AND quantity = 'CUT_HEIGHT')$q$, '9.5|2');
SELECT th.expect_error('LDS-03b', 'Correction sans motif refusée',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, cut_kind, cut_diameter_value, cut_diameter_unit, provenance, source_locator, supersedes_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000001', 'CUT_HEIGHT', 9, 'm', 'TOP_DIAMETER', 7, 'cm', 'FIELD_MEASURED', 'x', 'd2cd0011-0000-0000-0000-000000000001')$q$, '23514');
SELECT th.expect_error('LDS-03c', 'Correction d''une autre grandeur (ou d''un autre arbre) refusée',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, per_length_unit, provenance, source_locator, supersedes_id, correction_reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000001', 'DMM', 1, 'cm', 'm', 'FIELD_MEASURED', 'x', 'd2cd0011-0000-0000-0000-000000000001', 'x')$q$, '23514');
SELECT th.expect_error('LDS-03d', 'Valeur déjà remplacée non remplaçable une seconde fois (une seule chaîne)',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, cut_kind, cut_diameter_value, cut_diameter_unit, provenance, source_locator, supersedes_id, correction_reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000001', 'CUT_HEIGHT', 9, 'm', 'TOP_DIAMETER', 7, 'cm', 'FIELD_MEASURED', 'x', 'd2cd0010-0000-0000-0000-000000000001', 'x')$q$, '23505');
SELECT th.expect_error('LDS-03e', 'Modification refusée (immuable)',
  $q$UPDATE inv.tree_supplementary_measurement SET value = 11 WHERE id = 'd2cd0011-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('LDS-03f', 'Suppression refusée (immuable)',
  $q$DELETE FROM inv.tree_supplementary_measurement WHERE id = 'd2cd0011-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('LDS-03g', 'Auteur et date fournis par l''appelant ignorés ou refusés : la base les pose (date de création non antidatable)',
  $q$DO $d$ BEGIN
     INSERT INTO inv.tree_supplementary_measurement (id, organization_id, property_id, tree_measurement_id, quantity, value, value_unit, per_length_unit, provenance, source_locator, created_at)
       VALUES ('d2cd0012-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'DMM', 1, 'cm', 'm', 'FIELD_MEASURED', 'x', '2000-01-01');
     IF (SELECT created_at < now() - interval '1 day' FROM inv.tree_supplementary_measurement WHERE id = 'd2cd0012-0000-0000-0000-000000000001') THEN RAISE EXCEPTION 'antidaté' USING ERRCODE = '22000'; END IF;
     RAISE EXCEPTION 'date posée par la base' USING ERRCODE = '42501';
   END $d$$q$, '42501');

------------------------------------------------------------------------------
-- LDS-04 — catalogue des méthodes : nouvelles grandeurs d'entrée et leurs précisions (aucune valeur par défaut)
------------------------------------------------------------------------------
SELECT th.d2cd_method(jsonb_build_object('code', 'D2CD_CUT', 'inputs', jsonb_build_array(jsonb_build_object('name', 'd', 'quantity', 'DBH', 'unit', 'cm'),
  jsonb_build_object('name', 'x', 'quantity', 'CUT_HEIGHT', 'unit', 'm', 'cut', jsonb_build_object('kind', 'TOP_DIAMETER', 'value_cm', 7), 'accepted_provenance', jsonb_build_array('FIELD_MEASURED')))));
SELECT th.d2cd_method(jsonb_build_object('code', 'D2CD_CIRC', 'family', 'ONE_ENTRY_TARIFF', 'inputs', jsonb_build_array(jsonb_build_object('name', 'x', 'quantity', 'CIRCUMFERENCE', 'unit', 'cm', 'reference_height_m', 1.3)),
  'validity_domain', jsonb_build_object('x', jsonb_build_object('min', 30, 'max', 300))));
SELECT th.d2cd_method(jsonb_build_object('code', 'D2CD_DMM', 'inputs', jsonb_build_array(jsonb_build_object('name', 'd', 'quantity', 'DBH', 'unit', 'cm'),
  jsonb_build_object('name', 'x', 'quantity', 'DMM', 'unit', 'cm', 'per_unit', 'm'))));
SELECT th.d2cd_method(jsonb_build_object('code', 'D2CD_MARCH', 'inputs', jsonb_build_array(jsonb_build_object('name', 'd', 'quantity', 'DBH', 'unit', 'cm'),
  jsonb_build_object('name', 'x', 'quantity', 'CUT_HEIGHT', 'unit', 'm', 'cut', jsonb_build_object('kind', 'DESCRIBED', 'description', 'Hauteur marchande (usage local, test)')))));
SELECT th.expect_value('LDS-04a', 'Méthodes à hauteur de découpe (diamètre fin bout ou critère écrit), à circonférence (hauteur de mesure écrite) et à DMM (cm par m) : enregistrées DRAFT',
  $q$SELECT string_agg(code || ':' || status, ',' ORDER BY code COLLATE "C") FROM ref.volume_method_version WHERE code LIKE 'D2CD_%'$q$, 'D2CD_CIRC:DRAFT,D2CD_CUT:DRAFT,D2CD_DMM:DRAFT,D2CD_MARCH:DRAFT');
SELECT th.expect_error('LDS-04b', 'Hauteur de découpe sans définition de la découpe refusée',
  $q$SELECT th.d2cd_method(jsonb_build_object('code', 'X1', 'inputs', jsonb_build_array(jsonb_build_object('name', 'x', 'quantity', 'CUT_HEIGHT', 'unit', 'm'))))$q$, '23514');
SELECT th.expect_error('LDS-04c', 'Définition de découpe invalide (diamètre nul) refusée',
  $q$SELECT th.d2cd_method(jsonb_build_object('code', 'X2', 'inputs', jsonb_build_array(jsonb_build_object('name', 'x', 'quantity', 'CUT_HEIGHT', 'unit', 'm', 'cut', jsonb_build_object('kind', 'TOP_DIAMETER', 'value_cm', 0)))))$q$, '23514');
SELECT th.expect_error('LDS-04d', 'Définition de découpe sur le diamètre refusée (réservée à la hauteur de découpe)',
  $q$SELECT th.d2cd_method(jsonb_build_object('code', 'X3', 'inputs', jsonb_build_array(jsonb_build_object('name', 'd', 'quantity', 'DBH', 'unit', 'cm', 'cut', jsonb_build_object('kind', 'TOP_DIAMETER', 'value_cm', 7)))))$q$, '23514');
SELECT th.expect_error('LDS-04e', 'Circonférence sans hauteur de mesure écrite refusée (aucune hauteur supposée)',
  $q$SELECT th.d2cd_method(jsonb_build_object('code', 'X4', 'inputs', jsonb_build_array(jsonb_build_object('name', 'x', 'quantity', 'CIRCUMFERENCE', 'unit', 'cm'))))$q$, '23514');
SELECT th.expect_error('LDS-04f', 'DMM sans unité du dénominateur refusée',
  $q$SELECT th.d2cd_method(jsonb_build_object('code', 'X5', 'inputs', jsonb_build_array(jsonb_build_object('name', 'x', 'quantity', 'DMM', 'unit', 'cm'))))$q$, '23514');
SELECT th.expect_error('LDS-04g', 'DMM avec un dénominateur qui n''est pas une longueur refusée',
  $q$SELECT th.d2cd_method(jsonb_build_object('code', 'X6', 'inputs', jsonb_build_array(jsonb_build_object('name', 'x', 'quantity', 'DMM', 'unit', 'cm', 'per_unit', 'ha'))))$q$, '23514');
SELECT th.expect_error('LDS-04h', 'Provenance admise inconnue refusée',
  $q$SELECT th.d2cd_method(jsonb_build_object('code', 'X7', 'inputs', jsonb_build_array(jsonb_build_object('name', 'x', 'quantity', 'DMM', 'unit', 'cm', 'per_unit', 'm', 'accepted_provenance', jsonb_build_array('DEVINEE')))))$q$, '23514');
SELECT th.expect_error('LDS-04i', 'Provenances admises sur le diamètre refusées (sans objet)',
  $q$SELECT th.d2cd_method(jsonb_build_object('code', 'X8', 'inputs', jsonb_build_array(jsonb_build_object('name', 'd', 'quantity', 'DBH', 'unit', 'cm', 'accepted_provenance', jsonb_build_array('FIELD_MEASURED')))))$q$, '23514');
SELECT th.expect_error('LDS-04j', 'Grandeur d''entrée toujours inconnue (AGE) refusée comme avant',
  $q$SELECT th.d2cd_method(jsonb_build_object('code', 'X9', 'inputs', jsonb_build_array(jsonb_build_object('name', 'x', 'quantity', 'AGE', 'unit', 'year'))))$q$, '23514');

------------------------------------------------------------------------------
-- LDS-05 — cloisonnement des organisations
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('LDS-05a', 'Organisation B : ne voit aucune mesure supplémentaire de A',
  $q$SELECT (SELECT count(*) FROM inv.tree_supplementary_measurement) + (SELECT count(*) FROM inv.tree_supplementary_measurement_current)$q$, '0');
SELECT th.expect_error('LDS-05b', 'Organisation B : écriture sur une propriété de A refusée par la garde de portée, avant tout contrôle métier',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, per_length_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cd0001-0000-0000-0000-0000000000a1', 'd2cd000b-0000-0000-0000-000000000003', 'DMM', 1, 'cm', 'm', 'FIELD_MEASURED', 'x')$q$, '42501');
SELECT th.expect_error('LDS-05c', 'Organisation B : rattacher à sa propriété un arbre de A refusé (arbre invisible)',
  $q$INSERT INTO inv.tree_supplementary_measurement (organization_id, property_id, tree_measurement_id, quantity, value, value_unit, per_length_unit, provenance, source_locator) VALUES ('00000000-0000-0000-0000-0000000000b1', 'd2cd0001-0000-0000-0000-0000000000b1', 'd2cd000b-0000-0000-0000-000000000003', 'DMM', 1, 'cm', 'm', 'FIELD_MEASURED', 'x')$q$, '23503');
RESET ROLE;

------------------------------------------------------------------------------
-- LDS-06 — non-régression des données existantes
------------------------------------------------------------------------------
SELECT th.expect_value('LDS-06a', 'Arbres relevés du fichier inchangés par les mesures supplémentaires et leurs corrections',
  $q$SELECT (md5(string_agg(x::text, '|' ORDER BY x::text)) = (SELECT h FROM lds_tree_hash))::text FROM inv.tree_measurement x WHERE x.id::text LIKE 'd2cd%'$q$, 'true');
SELECT th.expect_value('LDS-06b', 'Inventaire, détails de mesure, résultats 4C et catalogue de méthodes existants inchangés (hors lignes d2cd de ce fichier)',
  $q$SELECT string_agg(t || ':' || (h = (SELECT h FROM lds_inv_hash i WHERE i.t = n.t))::text, ',' ORDER BY t COLLATE "C") FROM (
      SELECT 'tree_measurement' AS t, md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) AS h FROM inv.tree_measurement x WHERE x.id::text NOT LIKE 'd2cd%' UNION ALL
      SELECT 'tree_measurement_detail', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tree_measurement_detail x UNION ALL
      SELECT 'computation_result', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.computation_result x UNION ALL
      SELECT 'volume_method_version', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM ref.volume_method_version x WHERE x.code NOT LIKE 'D2CD_%') n$q$,
  'computation_result:true,tree_measurement:true,tree_measurement_detail:true,volume_method_version:true');

ROLLBACK;
