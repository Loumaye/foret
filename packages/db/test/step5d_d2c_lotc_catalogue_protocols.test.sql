-- Étape 5D-D2c, lot C — qualification scientifique (R-06), arrondis (R-09), profils d'écorce (D2C-D7), campagnes de terrain
-- et archives (R-07), protocoles de campagne, exceptions de hauteur (D2C-D2), arbres limites (D2C-D13), désignation de
-- référence (0037). Non spatial. Données SYNTHÉTIQUES ou FICTIVES uniquement (préfixe d2cc…) : les méthodes « D2CC_FICTIF »
-- n'existent que dans cette transaction ANNULÉE (ROLLBACK) ; ce ne sont jamais des tarifs.
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

------------------------------------------------------------------------------
-- LCS-00 — structure après migration, compatibilité
------------------------------------------------------------------------------
SELECT th.expect_value('LCS-00a', 'Migration 0037 appliquée ; 0001 → 0036 inchangées (47 fichiers antérieurs)',
  $q$SELECT (SELECT count(*) FROM meta.schema_migration WHERE version = '0037_scientific_catalogue_campaign_protocols' AND status = 'APPLIED') || '|' ||
            (SELECT count(*) FROM meta.schema_migration WHERE version < '0037')$q$, '1|47');
SELECT th.expect_value('LCS-00b', 'Neuf nouvelles tables : RLS activée et forcée, politique pour foret_app, audit',
  $q$SELECT count(*) || '/' || count(*) FILTER (WHERE c.relrowsecurity AND c.relforcerowsecurity
            AND EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = c.oid AND (SELECT oid FROM pg_roles WHERE rolname = 'foret_app') = ANY (p.polroles))
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_audit'))
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE c.relkind = 'r' AND ((n.nspname = 'ref' AND c.relname IN ('volume_method_rounding', 'volume_method_qualification', 'bark_profile', 'measurement_exception_rule_set'))
        OR (n.nspname = 'inv' AND c.relname IN ('campaign_acquisition', 'campaign_bark_choice', 'campaign_protocol_version', 'tree_borderline_decision', 'volume_reference_designation')))$q$, '9/9');
SELECT th.expect_value('LCS-00c', 'Aucune fonction SECURITY DEFINER créée par 0037 ; search_path fixé partout',
  $q$SELECT count(*) FILTER (WHERE p.prosecdef) || '|' || count(*) FILTER (WHERE p.proconfig IS NULL OR NOT ('search_path=pg_catalog, pg_temp' = ANY (p.proconfig))) || '|' || count(*)
     FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE (n.nspname, p.proname) IN (('ref', 'forbid_mutation'), ('ref', 'check_volume_method_rounding'), ('ref', 'check_volume_method_qualification'), ('ref', 'check_bark_profile'),
          ('ref', 'check_measurement_exception_rule_set'), ('inv', 'check_campaign_acquisition'), ('inv', 'check_campaign_bark_choice'), ('inv', 'field_profile_gaps'),
          ('inv', 'check_campaign_protocol_version'), ('inv', 'check_field_acquisition_plot_revision'), ('inv', 'check_tree_borderline_decision'), ('inv', 'check_volume_reference_designation'))$q$, '0|0|12');
SELECT th.expect_value('LCS-00d', 'ref.content_hash inchangée ; inv.tree_measurement et inv.plot : définition identique à l''état 0035 (empreinte de D2C-00e)',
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
SELECT th.expect_value('LCS-00e', 'Deux profils d''écorce de plateforme ACTIVE (habituel, IGN), sourcés et empreints ; aucune qualification, aucun choix, aucun protocole de campagne chargé',
  $q$SELECT (SELECT string_agg(code || ':' || profile_kind || ':' || broadleaf_bark || '/' || conifer_bark || ':' || status || ':' || (length(content_hash) = 64), ',' ORDER BY code) FROM ref.bark_profile WHERE scope = 'platform') || '|' ||
            ((SELECT count(*) FROM ref.volume_method_qualification) + (SELECT count(*) FROM ref.volume_method_rounding) + (SELECT count(*) FROM inv.campaign_bark_choice)
             + (SELECT count(*) FROM inv.campaign_acquisition) + (SELECT count(*) FROM inv.campaign_protocol_version) + (SELECT count(*) FROM inv.volume_reference_designation))$q$,
  'BARK_IGN:IGN:OVER_BARK/OVER_BARK:ACTIVE:true,BARK_USUAL:USUAL:OVER_BARK/UNDER_BARK:ACTIVE:true|0');
SELECT th.expect_value('LCS-00f', 'Contrainte de spécification des exécutions : cubage-input/1 (existant) et cubage-input/d2c-lot-c.1 (lot C) admis, rien d''autre',
  $q$SELECT pg_get_constraintdef(oid) LIKE '%cubage-input/1%cubage-input/d2c-lot-c.1%' FROM pg_constraint WHERE conname = 'volume_run_spec'$q$, 'true');

-- Empreintes de l'inventaire existant (lecture superutilisateur), comparées en fin de fichier.
CREATE TEMP TABLE lcs_inv_hash ON COMMIT DROP AS
  SELECT 'tree_measurement' AS t, md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) AS h FROM inv.tree_measurement x UNION ALL
  SELECT 'plot_revision', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.plot_revision x UNION ALL
  SELECT 'computation_result', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.computation_result x UNION ALL
  SELECT 'volume_method_version', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM ref.volume_method_version x;

CREATE FUNCTION th.d2cc_method(p jsonb) RETURNS void LANGUAGE plpgsql AS $f$
DECLARE base jsonb := jsonb_build_object(
  'organization_id', '00000000-0000-0000-0000-0000000000a1', 'scope', 'organization', 'code', 'D2CC_FICTIF', 'version', 1,
  'name', 'Méthode FICTIVE de test (v = d²/1000) — jamais un tarif', 'family', 'ONE_ENTRY_TARIFF', 'author_or_body', 'Jeu de test', 'source_document', 'FIXTURE-FICTIVE',
  'rights_status', 'OWN_DATA', 'diffusion_status', 'INTERNAL_ONLY', 'rights_note', 'Données de test', 'scientific_status', 'SOURCE_VERIFIED',
  'scientific_note', 'Fictif : « vérifié » pour le test seulement', 'species_scope', jsonb_build_array('quercus_petraea', 'abies_alba'), 'territorial_scope_kind', 'NOT_RESTRICTED_BY_SOURCE',
  'territorial_justification', 'Test', 'inputs', jsonb_build_array(jsonb_build_object('name', 'd', 'quantity', 'DBH', 'unit', 'cm')),
  'validity_domain', jsonb_build_object('d', jsonb_build_object('min', 10, 'max', 80)), 'volume_kind', 'BOIS_FORT_TIGE', 'volume_source_label', 'Volume fictif',
  'bark_convention', 'OVER_BARK', 'top_cut_kind', 'DIAMETER', 'top_cut_value_cm', 7, 'output_unit', 'm3', 'content_kind', 'FORMULA',
  'formula', '{"fn":"div","args":[{"fn":"mul","args":[{"var":"d"},{"var":"d"}]},{"literal":1000}]}'::jsonb,
  'tests', '[{"inputs":{"d":20},"expected":0.4,"tolerance":0,"source":"calcul à la main"},{"inputs":{"d":30},"expected":0.9,"tolerance":0,"source":"calcul à la main"},{"inputs":{"d":40},"expected":1.6,"tolerance":0,"source":"calcul à la main"}]'::jsonb) || p;
  cols text;
BEGIN
  SELECT string_agg(quote_ident(k), ', ') INTO cols FROM jsonb_object_keys(base) k;
  EXECUTE format('INSERT INTO ref.volume_method_version (%s) SELECT %s FROM jsonb_populate_record(NULL::ref.volume_method_version, $1)', cols, cols) USING base;
END $f$;
GRANT EXECUTE ON FUNCTION th.d2cc_method(jsonb) TO foret_app;
-- Qualification : exigences toutes prouvées (p_ok) ou aucune.
CREATE FUNCTION th.d2cc_qualif(p_id uuid, p_method uuid, p_level text, p_ok boolean, p_verified uuid, p_supersedes uuid) RETURNS void LANGUAGE sql AS $f$
  INSERT INTO ref.volume_method_qualification (id, method_version_id, organization_id, scientific_level, source_verified, source_verified_evidence, volume_definition_complete,
      volume_definition_evidence, validity_domain_documented, validity_domain_evidence, numerical_checks_ok, numerical_checks_evidence, provenance_rights_documented,
      provenance_rights_evidence, verified_by, note, supersedes_id)
  SELECT p_id, p_method, v.organization_id, p_level, p_ok, CASE WHEN p_ok THEN 'preuve de test (source)' END, p_ok, CASE WHEN p_ok THEN 'preuve de test (définition)' END,
         p_ok, CASE WHEN p_ok THEN 'preuve de test (domaine)' END, p_ok, CASE WHEN p_ok THEN 'preuve de test (contrôles)' END, p_ok, CASE WHEN p_ok THEN 'preuve de test (droits)' END,
         p_verified, 'Qualification de test', p_supersedes
    FROM ref.volume_method_version v WHERE v.id = p_method
$f$;
GRANT EXECUTE ON FUNCTION th.d2cc_qualif(uuid, uuid, text, boolean, uuid, uuid) TO foret_app;

------------------------------------------------------------------------------
-- Données de départ (synthétiques) : ORG_A (alice, gestionnaire) ; ORG_B (bob)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('d2cc0001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété D2c lot C (test synthétique)');
INSERT INTO ref.inventory_protocol (id, organization_id, scope, code, label) VALUES
  ('d2cc0002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2CC_PROTO', 'Protocole de test lot C (compas, plein)');
UPDATE ref.inventory_protocol SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2cc"}' WHERE id = 'd2cc0002-0000-0000-0000-000000000001';
INSERT INTO ref.inventory_protocol_version (id, protocol_id, organization_id, scope, code, version, documentation_status, measurement_mode, sampling_method,
                                            dbh_class_scheme_id, height_measurement, slope_correction, area_fraction_semantics) VALUES
  ('d2cc0003-0000-0000-0000-000000000001', 'd2cc0002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2CC_PROTO', 1, 'documented', 'individual_tree', 'full_census', NULL, 'none', 'none', 'not_applicable'),
  ('d2cc0003-0000-0000-0000-000000000002', 'd2cc0002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2CC_PROTO', 2, 'documented', 'individual_tree', 'full_census', NULL, 'none', 'none', 'not_applicable'),
  ('d2cc0003-0000-0000-0000-000000000003', 'd2cc0002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2CC_PROTO', 3, 'documented', 'individual_tree', 'full_census', NULL, 'none', 'none', 'not_applicable');
UPDATE ref.inventory_protocol_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2cc"}' WHERE id::text LIKE 'd2cc0003-%';
-- P1 (seuil ≥ 17,5 cm), P2 (seuil ≥ 20 cm), P3 (documenté mais SANS seuil numérique : incomplet pour le terrain).
INSERT INTO ref.inventory_measurement_profile (id, protocol_version_id, organization_id, scope, code, version, label, profile_origin, measured_quantity,
    nominal_height_status, nominal_height_value, nominal_height_unit, rounding_rule, rounding_resolution_value, rounding_resolution_unit, rounding_tie_rule,
    category_selection, category_referential_id, category_basis, slope_correction_method, rights_status, commercial_use_assumed, rights_note, source_locator)
  SELECT ('d2cc0004-0000-0000-0000-00000000000' || k)::uuid, ('d2cc0003-0000-0000-0000-00000000000' || k)::uuid, '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2CC_P' || k, 1, 'Profil de test P' || k,
         'DOCUMENTED', 'DIAMETER', 'DECLARED', 130, 'cm', 'NONE', NULL, NULL, NULL, 'NONE_DECLARED', NULL, NULL, 'NONE', 'CREATED_FOR_APPLICATION', 'YES', 'Profil créé pour le test', 'Fiche de test'
    FROM generate_series(1, 3) k;
INSERT INTO ref.measurement_profile_threshold (profile_id, threshold_value, threshold_quantity, threshold_unit, operator, population_scope, source_locator, origin) VALUES
  ('d2cc0004-0000-0000-0000-000000000001', 17.5, 'DIAMETER', 'cm', 'GTE', 'ALL_STEMS', 'Fiche de test p. 1', 'EXPLICIT_SOURCE'),
  ('d2cc0004-0000-0000-0000-000000000002', 20, 'DIAMETER', 'cm', 'GTE', 'ALL_STEMS', 'Fiche de test p. 1', 'EXPLICIT_SOURCE');
INSERT INTO ref.measurement_profile_instrument (profile_id, instrument_code, purpose, source_locator)
  SELECT ('d2cc0004-0000-0000-0000-00000000000' || k)::uuid, 'CALIPER', 'DIAMETER', 'p. 1' FROM generate_series(1, 3) k;
INSERT INTO ref.measurement_profile_borderline_rule (id, profile_id, borderline_meaning, rule_code, source_locator) VALUES
  ('d2cc0005-0000-0000-0000-000000000001', 'd2cc0004-0000-0000-0000-000000000001', 'PROTOCOL_LIMIT_TREE', 'FLAGGED_AND_MEASURED', 'p. 2'),
  ('d2cc0005-0000-0000-0000-000000000002', 'd2cc0004-0000-0000-0000-000000000002', 'PROTOCOL_LIMIT_TREE', 'FLAGGED_AND_MEASURED', 'p. 2');
UPDATE ref.inventory_measurement_profile SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2cc"}' WHERE id::text LIKE 'd2cc0004-%';
INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label) VALUES
  ('d2cc0006-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'D2CC_FIELD', 'Nouvelle campagne de terrain (test)'),
  ('d2cc0006-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'D2CC_HIST', 'Inventaire de 1998 importé aujourd''hui (test)'),
  ('d2cc0006-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'D2CC_UNDECL', 'Campagne non déclarée (antérieure au lot C, test)'),
  ('d2cc0006-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'D2CC_FIELD_NOPROTO', 'Campagne de terrain sans protocole (test)');
INSERT INTO inv.import_batch (id, organization_id, property_id, campaign_id, source_description, parser_name, parser_version)
  SELECT ('d2cc0007-0000-0000-0000-00000000000' || k)::uuid, '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', ('d2cc0006-0000-0000-0000-00000000000' || k)::uuid, 'Lot de test ' || k, 'test', '1'
    FROM generate_series(1, 4) k;
INSERT INTO inv.species_label (id, organization_id, label_as_written) VALUES ('d2cc0008-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'Chêne (test lot C)');
INSERT INTO inv.plot (id, organization_id, property_id, campaign_id)
  SELECT ('d2cc0009-0000-0000-0000-00000000000' || k)::uuid, '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1',
         ('d2cc0006-0000-0000-0000-00000000000' || CASE WHEN k <= 4 THEN 1 ELSE k - 3 END)::uuid FROM generate_series(1, 7) k;
-- plots 1-4 : campagne de terrain ; 5 : historique ; 6 : non déclarée ; 7 : terrain sans protocole.

------------------------------------------------------------------------------
-- LCS-01 — profils d'écorce (D2C-D7)
------------------------------------------------------------------------------
INSERT INTO ref.bark_profile (id, organization_id, scope, code, version, label, profile_kind, broadleaf_bark, conifer_bark, species_exceptions) VALUES
  ('d2cc0014-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2CC_CUSTOM', 1, 'Profil personnalisé (test)', 'CUSTOM', 'OVER_BARK', 'UNDER_BARK', '{"abies_alba": "OVER_BARK"}');
SELECT th.expect_value('LCS-01a', 'Profil personnalisé d''organisation avec exception par essence : créé DRAFT',
  $q$SELECT status || '|' || (species_exceptions ->> 'abies_alba') FROM ref.bark_profile WHERE id = 'd2cc0014-0000-0000-0000-000000000001'$q$, 'DRAFT|OVER_BARK');
SELECT th.expect_error('LCS-01b', 'Profil USUAL à la portée d''une organisation refusé (les profils USUAL et IGN sont de plateforme)',
  $q$INSERT INTO ref.bark_profile (organization_id, scope, code, version, label, profile_kind, broadleaf_bark, conifer_bark, species_exceptions) VALUES ('00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'USUAL', 'OVER_BARK', 'UNDER_BARK', '{}')$q$, '23514');
SELECT th.expect_error('LCS-01c', 'Profil IGN avec résineux sous écorce refusé (contrainte du profil IGN)',
  $q$INSERT INTO ref.bark_profile (organization_id, scope, code, version, label, profile_kind, broadleaf_bark, conifer_bark, species_exceptions) VALUES ('00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'IGN', 'OVER_BARK', 'UNDER_BARK', '{}')$q$, '23514');
SELECT th.expect_error('LCS-01d', 'Exception sur une essence inconnue du référentiel refusée',
  $q$INSERT INTO ref.bark_profile (organization_id, scope, code, version, label, profile_kind, broadleaf_bark, conifer_bark, species_exceptions) VALUES ('00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'CUSTOM', 'OVER_BARK', 'OVER_BARK', '{"pas_une_essence": "OVER_BARK"}')$q$, '23503');
SELECT th.expect_error('LCS-01e', 'Convention d''écorce inconnue dans une exception refusée (aucune convention « non précisée » exigible)',
  $q$INSERT INTO ref.bark_profile (organization_id, scope, code, version, label, profile_kind, broadleaf_bark, conifer_bark, species_exceptions) VALUES ('00000000-0000-0000-0000-0000000000a1', 'organization', 'X', 1, 'x', 'CUSTOM', 'OVER_BARK', 'OVER_BARK', '{"abies_alba": "UNSPECIFIED"}')$q$, '23514');
SELECT th.expect_error('LCS-01f', 'Profil de plateforme non modifiable par une organisation (RLS : aucune ligne visible en écriture)',
  $q$DO $d$ BEGIN UPDATE ref.bark_profile SET label = 'détourné' WHERE code = 'BARK_USUAL'; IF NOT FOUND THEN RAISE EXCEPTION 'aucune ligne' USING ERRCODE = '42501'; END IF; END $d$$q$, '42501');

------------------------------------------------------------------------------
-- LCS-02 — R-07 : archives importées et campagnes non déclarées (aucune obligation rétroactive)
------------------------------------------------------------------------------
INSERT INTO inv.campaign_acquisition (organization_id, property_id, campaign_id, acquisition_kind, justification) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000002', 'HISTORICAL_IMPORT', 'Inventaire réalisé en 1998, importé le jour du test');
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES
  ('d2cc000a-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000002', 'd2cc0009-0000-0000-0000-000000000005', 1, 'd2cc0007-0000-0000-0000-000000000002', 'd2cc0003-0000-0000-0000-000000000003', 'plot_sheet', 'Fiche 1998'),
  ('d2cc000a-0000-0000-0000-000000000006', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000003', 'd2cc0009-0000-0000-0000-000000000006', 1, 'd2cc0007-0000-0000-0000-000000000003', 'd2cc0003-0000-0000-0000-000000000003', 'plot_sheet', 'Fiche non déclarée');
INSERT INTO inv.tree_measurement (id, organization_id, property_id, plot_revision_id, species_label_id, dbh_cm, dbh_measure_height_m, total_height_m, extra_variables, source_locator) VALUES
  ('d2cc000b-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc000a-0000-0000-0000-000000000005', 'd2cc0008-0000-0000-0000-000000000001', 25, NULL, NULL, '{}', 'H1');
SELECT th.expect_value('LCS-02a', 'Archive importée aujourd''hui (protocole incomplet, seuil inconnu) et campagne non déclarée : relevés acceptés tels quels, aucun seuil inventé',
  $q$SELECT (SELECT count(*) FROM inv.plot_revision WHERE id::text LIKE 'd2cc000a-%') || '|' || (SELECT count(*) FROM inv.tree_measurement WHERE id::text LIKE 'd2cc000b-%') || '|' ||
            (SELECT acquisition_kind FROM inv.campaign_acquisition WHERE campaign_id = 'd2cc0006-0000-0000-0000-000000000002') || '|' || cardinality(inv.field_profile_gaps('d2cc0004-0000-0000-0000-000000000003'))$q$, '2|1|HISTORICAL_IMPORT|1');
SELECT th.expect_error('LCS-02b', 'Une archive n''est jamais requalifiée en acquisition de terrain (campagne déjà pourvue de relevés)',
  $q$INSERT INTO inv.campaign_acquisition (organization_id, property_id, campaign_id, acquisition_kind, justification) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000003', 'FIELD_ACQUISITION', 'x')$q$, '23514');
SELECT th.expect_error('LCS-02c', 'Une déclaration de campagne est unique et immuable',
  $q$UPDATE inv.campaign_acquisition SET acquisition_kind = 'FIELD_ACQUISITION' WHERE campaign_id = 'd2cc0006-0000-0000-0000-000000000002'$q$, '42501');
SELECT th.expect_error('LCS-02d', 'Protocole de campagne réservé aux acquisitions de terrain (archive)',
  $q$INSERT INTO inv.campaign_protocol_version (organization_id, property_id, campaign_id, sequence_no, measurement_profile_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000002', 1, 'd2cc0004-0000-0000-0000-000000000001')$q$, '23514');

------------------------------------------------------------------------------
-- LCS-03 — R-07 : nouvelle campagne de terrain — seuil, protocole et écorce avant la première mesure
------------------------------------------------------------------------------
INSERT INTO inv.campaign_acquisition (organization_id, property_id, campaign_id, acquisition_kind, justification) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'FIELD_ACQUISITION', 'Nouvelles mesures au compas (test)'),
  ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000004', 'FIELD_ACQUISITION', 'Nouvelles mesures sans protocole (test)');
SELECT th.expect_error('LCS-03a', 'Terrain sans protocole de campagne : aucun relevé accepté',
  $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000004', 'd2cc0009-0000-0000-0000-000000000007', 1, 'd2cc0007-0000-0000-0000-000000000004', 'd2cc0003-0000-0000-0000-000000000001', 'plot_sheet', 'x')$q$, '23514');
SELECT th.expect_error('LCS-03b', 'Protocole incomplet (profil sans seuil numérique) refusé pour le terrain',
  $q$INSERT INTO inv.campaign_protocol_version (organization_id, property_id, campaign_id, sequence_no, measurement_profile_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 1, 'd2cc0004-0000-0000-0000-000000000003')$q$, '23514');
SELECT th.expect_error('LCS-03c', 'Version 2 sans version 1 refusée (séquence)',
  $q$INSERT INTO inv.campaign_protocol_version (organization_id, property_id, campaign_id, sequence_no, measurement_profile_id, justification) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 2, 'd2cc0004-0000-0000-0000-000000000001', 'x')$q$, '23514');
SELECT th.expect_error('LCS-03d', 'Protocole, empreintes posés par la base, jamais fournis',
  $q$INSERT INTO inv.campaign_protocol_version (organization_id, property_id, campaign_id, sequence_no, measurement_profile_id, protocol_version_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 1, 'd2cc0004-0000-0000-0000-000000000001', 'd2cc0003-0000-0000-0000-000000000002')$q$, '42501');
INSERT INTO inv.campaign_protocol_version (id, organization_id, property_id, campaign_id, sequence_no, measurement_profile_id) VALUES
  ('d2cc0011-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 1, 'd2cc0004-0000-0000-0000-000000000001');
SELECT th.expect_value('LCS-03e', 'Protocole 1 de la campagne : profil P1 complet, protocole et empreinte posés par la base',
  $q$SELECT protocol_version_id || '|' || (length(profile_content_hash) = 64) FROM inv.campaign_protocol_version WHERE id = 'd2cc0011-0000-0000-0000-000000000001'$q$, 'd2cc0003-0000-0000-0000-000000000001|true');
SELECT th.expect_error('LCS-03f', 'Protocole complet mais profil d''écorce non choisi : aucun relevé',
  $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc0009-0000-0000-0000-000000000001', 1, 'd2cc0007-0000-0000-0000-000000000001', 'd2cc0003-0000-0000-0000-000000000001', 'plot_sheet', 'x')$q$, '23514');

------------------------------------------------------------------------------
-- LCS-04 — D2C-D7 : choix du profil d'écorce de la campagne (une fois, explicite, instantané posé par la base)
------------------------------------------------------------------------------
SELECT th.expect_error('LCS-04a', 'Instantané fourni par l''appelant refusé',
  $q$INSERT INTO inv.campaign_bark_choice (organization_id, property_id, campaign_id, bark_profile_id, reason, conifer_bark) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc0000-0000-0000-0000-0000000000b1', 'x', 'OVER_BARK')$q$, '42501');
SELECT th.expect_error('LCS-04b', 'Profil DRAFT non choisissable',
  $q$INSERT INTO inv.campaign_bark_choice (organization_id, property_id, campaign_id, bark_profile_id, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc0014-0000-0000-0000-000000000001', 'x')$q$, '23514');
INSERT INTO inv.campaign_bark_choice (id, organization_id, property_id, campaign_id, bark_profile_id, reason) VALUES
  ('d2cc0010-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc0000-0000-0000-0000-0000000000b2', 'Choix initial : profil IGN (test)');
SELECT th.expect_value('LCS-04c', 'Instantané posé par la base : IGN v1, sur écorce / sur écorce, empreinte du profil, choix avant mesure, auteur',
  $q$SELECT profile_code || '|' || profile_version || '|' || broadleaf_bark || '/' || conifer_bark || '|' || (length(profile_content_hash) = 64) || '|' || chosen_after_measurements || '|' || (decided_by IS NOT NULL)
     FROM inv.campaign_bark_choice WHERE id = 'd2cc0010-0000-0000-0000-000000000001'$q$, 'BARK_IGN|1|OVER_BARK/OVER_BARK|true|false|true');
SELECT th.expect_error('LCS-04d', 'Deuxième choix sans remplacement explicite refusé (choisi une seule fois)',
  $q$INSERT INTO inv.campaign_bark_choice (organization_id, property_id, campaign_id, bark_profile_id, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc0000-0000-0000-0000-0000000000b1', 'x')$q$, '23514');
INSERT INTO inv.campaign_bark_choice (id, organization_id, property_id, campaign_id, bark_profile_id, reason, supersedes_id) VALUES
  ('d2cc0010-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc0000-0000-0000-0000-0000000000b1', 'Correction avant toute mesure : profil habituel (test)', 'd2cc0010-0000-0000-0000-000000000001');
SELECT th.expect_value('LCS-04e', 'Remplacement avant mesure admis ; choix en vigueur = profil habituel (feuillus sur écorce, résineux sous écorce) ; historique conservé',
  $q$SELECT (SELECT profile_code || ':' || broadleaf_bark || '/' || conifer_bark FROM inv.campaign_bark_choice_current WHERE campaign_id = 'd2cc0006-0000-0000-0000-000000000001') || '|' ||
            (SELECT count(*) FROM inv.campaign_bark_choice WHERE campaign_id = 'd2cc0006-0000-0000-0000-000000000001')$q$, 'BARK_USUAL:OVER_BARK/UNDER_BARK|2');
INSERT INTO inv.campaign_bark_choice (id, organization_id, property_id, campaign_id, bark_profile_id, reason) VALUES
  ('d2cc0010-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000002', 'd2cc0000-0000-0000-0000-0000000000b2', 'Archive : profil choisi pour l''analyse (test)');
SELECT th.expect_value('LCS-04f', 'Choix sur une archive déjà mesurée : marqué « choisi après les mesures » (jamais présenté comme choisi au début)',
  $q$SELECT chosen_after_measurements::text FROM inv.campaign_bark_choice WHERE id = 'd2cc0010-0000-0000-0000-000000000003'$q$, 'true');

------------------------------------------------------------------------------
-- LCS-05 — R-07 : relevés de terrain sous le protocole en vigueur ; reprise ; changement de seuil versionné
------------------------------------------------------------------------------
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES
  ('d2cc000a-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc0009-0000-0000-0000-000000000001', 1, 'd2cc0007-0000-0000-0000-000000000001', 'd2cc0003-0000-0000-0000-000000000001', 'plot_sheet', 'Placette 1, protocole 1');
INSERT INTO inv.tree_measurement (id, organization_id, property_id, plot_revision_id, species_label_id, dbh_cm, dbh_measure_height_m, total_height_m, extra_variables, source_locator) VALUES
  ('d2cc000b-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc000a-0000-0000-0000-000000000001', 'd2cc0008-0000-0000-0000-000000000001', 30, NULL, NULL, '{}', 'T1'),
  ('d2cc000b-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc000a-0000-0000-0000-000000000001', 'd2cc0008-0000-0000-0000-000000000001', 40, NULL, NULL, '{}', 'T2');
SELECT th.expect_value('LCS-05a', 'Seuil, protocole et écorce établis : relevé et mesures acceptés',
  $q$SELECT count(*) FROM inv.tree_measurement WHERE plot_revision_id = 'd2cc000a-0000-0000-0000-000000000001'$q$, '2');
SELECT th.expect_error('LCS-05b', 'Relevé sous un autre protocole que celui en vigueur refusé',
  $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc0009-0000-0000-0000-000000000002', 1, 'd2cc0007-0000-0000-0000-000000000001', 'd2cc0003-0000-0000-0000-000000000002', 'plot_sheet', 'x')$q$, '23514');
SELECT th.expect_error('LCS-05c', 'Changement de seuil (protocole 2) sans justification refusé',
  $q$INSERT INTO inv.campaign_protocol_version (organization_id, property_id, campaign_id, sequence_no, measurement_profile_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 2, 'd2cc0004-0000-0000-0000-000000000002')$q$, '23514');
INSERT INTO inv.campaign_protocol_version (id, organization_id, property_id, campaign_id, sequence_no, measurement_profile_id, justification) VALUES
  ('d2cc0011-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 2, 'd2cc0004-0000-0000-0000-000000000002', 'Reprise de la campagne avec un seuil de 20 cm (test)');
SELECT th.expect_error('LCS-05d', 'Après le changement : nouvelle acquisition sous l''ancien protocole refusée',
  $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc0009-0000-0000-0000-000000000002', 1, 'd2cc0007-0000-0000-0000-000000000001', 'd2cc0003-0000-0000-0000-000000000001', 'plot_sheet', 'x')$q$, '23514');
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES
  ('d2cc000a-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc0009-0000-0000-0000-000000000002', 1, NULL, NULL, 'd2cc0007-0000-0000-0000-000000000001', 'd2cc0003-0000-0000-0000-000000000002', 'plot_sheet', 'Placette 2, protocole 2'),
  ('d2cc000a-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc0009-0000-0000-0000-000000000001', 2, 'd2cc000a-0000-0000-0000-000000000001', 'Correction de saisie (test)', 'd2cc0007-0000-0000-0000-000000000001', 'd2cc0003-0000-0000-0000-000000000001', 'plot_sheet', 'Correction documentaire de la placette 1 (protocole 1 conservé)');
SELECT th.expect_value('LCS-05e', 'Nouveau relevé sous le protocole 2 ; correction d''un relevé du protocole 1 sans nouvelle acquisition ; anciens relevés inchangés',
  $q$SELECT string_agg(r.id::text || ':' || r.protocol_version_id, ',' ORDER BY r.id) FROM inv.plot_revision r WHERE r.campaign_id = 'd2cc0006-0000-0000-0000-000000000001'$q$,
  'd2cc000a-0000-0000-0000-000000000001:d2cc0003-0000-0000-0000-000000000001,d2cc000a-0000-0000-0000-000000000002:d2cc0003-0000-0000-0000-000000000002,d2cc000a-0000-0000-0000-000000000003:d2cc0003-0000-0000-0000-000000000001');
SELECT th.expect_error('LCS-05f', 'Une correction ne change jamais le protocole du relevé corrigé',
  $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, supersedes_revision_id, revision_reason, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc0009-0000-0000-0000-000000000002', 2, 'd2cc000a-0000-0000-0000-000000000002', 'Correction de saisie (test)', 'd2cc0007-0000-0000-0000-000000000001', 'd2cc0003-0000-0000-0000-000000000001', 'plot_sheet', 'x')$q$, '23514');
SELECT th.expect_error('LCS-05g', 'Après les premières mesures, le profil d''écorce ne se change plus',
  $q$INSERT INTO inv.campaign_bark_choice (organization_id, property_id, campaign_id, bark_profile_id, reason, supersedes_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc0000-0000-0000-0000-0000000000b2', 'x', 'd2cc0010-0000-0000-0000-000000000002')$q$, '23514');
SELECT th.expect_error('LCS-05h', 'Versions de protocole immuables (aucune réécriture rétroactive du seuil)',
  $q$UPDATE inv.campaign_protocol_version SET measurement_profile_id = 'd2cc0004-0000-0000-0000-000000000002' WHERE id = 'd2cc0011-0000-0000-0000-000000000001'$q$, '42501');

------------------------------------------------------------------------------
-- LCS-06 — D2C-D2 : exceptions de hauteur de mesure ; D2C-D13 : arbres limites
------------------------------------------------------------------------------
SELECT th.expect_error('LCS-06a', 'Règle d''exception invalide (usage inconnu) refusée',
  $q$INSERT INTO ref.measurement_exception_rule_set (organization_id, scope, profile_id, code, version, label, rules, source_locator) VALUES ('00000000-0000-0000-0000-0000000000a1', 'organization', 'd2cc0004-0000-0000-0000-000000000002', 'X', 1, 'x', '[{"reason":"FORK","min_height_m":0.8,"max_height_m":1.29,"applies_to":["TOUT"],"source_locator":"p. 3"}]', 'p. 3')$q$, '23514');
INSERT INTO ref.measurement_exception_rule_set (id, organization_id, scope, profile_id, code, version, label, rules, source_locator) VALUES
  ('d2cc0012-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'd2cc0004-0000-0000-0000-000000000002', 'D2CC_EXC', 1, 'Fourches (test)',
   '[{"reason":"FORK","min_height_m":0.8,"max_height_m":1.29,"applies_to":["POPULATION","BASAL_AREA"],"source_locator":"p. 3"}]', 'p. 3');
UPDATE ref.measurement_exception_rule_set SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2cc"}' WHERE id = 'd2cc0012-0000-0000-0000-000000000001';
SELECT th.expect_value('LCS-06b', 'Règles d''exception du profil P2 activées et empreintes',
  $q$SELECT status || '|' || (length(content_hash) = 64) FROM ref.measurement_exception_rule_set WHERE id = 'd2cc0012-0000-0000-0000-000000000001'$q$, 'ACTIVE|true');
SELECT th.expect_error('LCS-06c', 'Règles d''exception d''un autre profil que celui du protocole de campagne refusées',
  $q$INSERT INTO inv.campaign_protocol_version (organization_id, property_id, campaign_id, sequence_no, measurement_profile_id, exception_rule_set_id, justification) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 3, 'd2cc0004-0000-0000-0000-000000000001', 'd2cc0012-0000-0000-0000-000000000001', 'x')$q$, '23514');
INSERT INTO inv.tree_borderline_decision (id, organization_id, property_id, tree_measurement_id, borderline_status, decision, borderline_rule_id, justification) VALUES
  ('d2cc0015-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc000b-0000-0000-0000-000000000002', 'PROTOCOL_LIMIT_TREE', 'EXCLUDED', 'd2cc0005-0000-0000-0000-000000000001', 'Centre hors de la placette (test)');
SELECT th.expect_value('LCS-06d', 'Décision d''arbre limite (EXCLU) conservée avec la règle du protocole et sa justification ; relevé inchangé',
  $q$SELECT d.decision || '|' || d.borderline_rule_id || '|' || (d.decided_by IS NOT NULL) || '|' || x.dbh_cm FROM inv.tree_borderline_decision d JOIN inv.tree_measurement x ON x.id = d.tree_measurement_id WHERE d.id = 'd2cc0015-0000-0000-0000-000000000001'$q$,
  'EXCLUDED|d2cc0005-0000-0000-0000-000000000001|true|40.00');
SELECT th.expect_error('LCS-06e', 'Règle d''arbre limite d''un autre protocole que celui du relevé refusée',
  $q$INSERT INTO inv.tree_borderline_decision (organization_id, property_id, tree_measurement_id, borderline_status, decision, borderline_rule_id, justification) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc000b-0000-0000-0000-000000000001', 'PROTOCOL_LIMIT_TREE', 'RETAINED', 'd2cc0005-0000-0000-0000-000000000002', 'x')$q$, '23514');
SELECT th.expect_error('LCS-06f', 'Type d''arbre limite différent de celui de la règle refusé',
  $q$INSERT INTO inv.tree_borderline_decision (organization_id, property_id, tree_measurement_id, borderline_status, decision, borderline_rule_id, justification) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc000b-0000-0000-0000-000000000001', 'FIXED_RADIUS_BOUNDARY', 'RETAINED', 'd2cc0005-0000-0000-0000-000000000001', 'x')$q$, '23514');
SELECT th.expect_error('LCS-06g', 'Deuxième décision sans remplacement explicite refusée',
  $q$INSERT INTO inv.tree_borderline_decision (organization_id, property_id, tree_measurement_id, borderline_status, decision, borderline_rule_id, justification) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc000b-0000-0000-0000-000000000002', 'PROTOCOL_LIMIT_TREE', 'RETAINED', 'd2cc0005-0000-0000-0000-000000000001', 'x')$q$, '23514');

------------------------------------------------------------------------------
-- LCS-07 — R-09 : arrondis scientifiques figés avec la version ; R-06 : qualification scientifique
------------------------------------------------------------------------------
SELECT th.d2cc_method('{"id": "d2cc000c-0000-0000-0000-000000000001"}');
SELECT th.d2cc_method('{"id": "d2cc000c-0000-0000-0000-000000000002", "code": "D2CC_FICTIF_EXP"}');
SELECT th.d2cc_method('{"id": "d2cc000c-0000-0000-0000-000000000003", "code": "D2CC_SYNTH", "scientific_status": "SYNTHETIC_TEST_ONLY"}');
SELECT th.d2cc_method('{"id": "d2cc000c-0000-0000-0000-000000000004", "code": "D2CC_FICTIF_SANS_ARRONDI"}');
SELECT th.expect_error('LCS-07a', 'Règle d''arrondi dans une autre unité que celle de l''entrée refusée',
  $q$INSERT INTO ref.volume_method_rounding (method_version_id, rounding_status, rules, source_locator) VALUES ('d2cc000c-0000-0000-0000-000000000001', 'PRESCRIBED', '[{"stage":"INPUT","target":"d","unit":"mm","increment":"1","mode":"HALF_UP","source_locator":"x"}]', 'x')$q$, '23514');
SELECT th.expect_error('LCS-07b', 'Étape d''arrondi non prise en charge (opération intermédiaire) refusée',
  $q$INSERT INTO ref.volume_method_rounding (method_version_id, rounding_status, rules, source_locator) VALUES ('d2cc000c-0000-0000-0000-000000000001', 'PRESCRIBED', '[{"stage":"INTERMEDIATE","target":"d","unit":"cm","increment":"1","mode":"HALF_UP","source_locator":"x"}]', 'x')$q$, '23514');
SELECT th.expect_error('LCS-07c', 'Arrondi prescrit sans règle refusé',
  $q$INSERT INTO ref.volume_method_rounding (method_version_id, rounding_status, rules, source_locator) VALUES ('d2cc000c-0000-0000-0000-000000000001', 'PRESCRIBED', '[]', 'x')$q$, '23514');
SELECT th.expect_error('LCS-07d', 'Arrondi prescrit mais non documenté sans note refusé',
  $q$INSERT INTO ref.volume_method_rounding (method_version_id, rounding_status, rules, source_locator) VALUES ('d2cc000c-0000-0000-0000-000000000002', 'PRESCRIBED_UNDOCUMENTED', '[]', NULL)$q$, '23514');
INSERT INTO ref.volume_method_rounding (method_version_id, rounding_status, rules, source_locator, note) VALUES
  ('d2cc000c-0000-0000-0000-000000000001', 'NONE_PRESCRIBED', '[]', 'Fixture : aucun arrondi prescrit', NULL),
  ('d2cc000c-0000-0000-0000-000000000003', 'NONE_PRESCRIBED', '[]', 'Fixture : aucun arrondi prescrit', NULL),
  ('d2cc000c-0000-0000-0000-000000000002', 'PRESCRIBED_UNDOCUMENTED', '[]', NULL, 'La source mentionne un arrondi sans le décrire (test)');
SELECT th.expect_value('LCS-07e', 'Version DRAFT : aucune qualification créée, BROUILLON admis',
  $q$SELECT (SELECT count(*) FROM ref.volume_method_qualification) || '|' || 'ok'$q$, '0|ok');
SELECT th.d2cc_qualif('d2cc000d-0000-0000-0000-000000000001', 'd2cc000c-0000-0000-0000-000000000001', 'BROUILLON', false, NULL, NULL);
SELECT th.expect_error('LCS-07f', 'EXPÉRIMENTAL sur une version DRAFT (contenu modifiable) refusé',
  $q$SELECT th.d2cc_qualif(gen_random_uuid(), 'd2cc000c-0000-0000-0000-000000000002', 'EXPERIMENTAL', false, NULL, NULL)$q$, '23514');
UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_fictive","ref":"d2cc"}' WHERE id::text LIKE 'd2cc000c-%';
SELECT th.expect_value('LCS-07g', 'Activation technique : aucune qualification créée ni modifiée (pas de validation par changement d''état)',
  $q$SELECT (SELECT count(*) FROM ref.volume_method_qualification) || '|' || (SELECT string_agg(scientific_level, ',') FROM ref.volume_method_qualification_current)$q$, '1|BROUILLON');
SELECT th.expect_error('LCS-07h', 'Arrondi d''une version ACTIVE non modifiable (nouvelle version nécessaire)',
  $q$UPDATE ref.volume_method_rounding SET rounding_status = 'NONE_PRESCRIBED', rules = '[]', source_locator = 'x' WHERE method_version_id = 'd2cc000c-0000-0000-0000-000000000002'$q$, '23514');
SELECT th.expect_error('LCS-07i', 'Arrondi ajouté à une version ACTIVE refusé',
  $q$INSERT INTO ref.volume_method_rounding (method_version_id, rounding_status, rules, source_locator) VALUES ('d2cc000c-0000-0000-0000-000000000004', 'NONE_PRESCRIBED', '[]', 'x')$q$, '23514');
SELECT th.expect_error('LCS-07j', 'Deuxième qualification sans remplacement explicite refusée',
  $q$SELECT th.d2cc_qualif(gen_random_uuid(), 'd2cc000c-0000-0000-0000-000000000001', 'EXPERIMENTAL', false, NULL, NULL)$q$, '23514');
SELECT th.expect_error('LCS-07k', 'VALIDÉ sans vérificateur refusé',
  $q$SELECT th.d2cc_qualif(gen_random_uuid(), 'd2cc000c-0000-0000-0000-000000000001', 'VALIDE', true, NULL, 'd2cc000d-0000-0000-0000-000000000001')$q$, '23514');
SELECT th.expect_error('LCS-07l', 'VALIDÉ avec des exigences non prouvées refusé',
  $q$SELECT th.d2cc_qualif(gen_random_uuid(), 'd2cc000c-0000-0000-0000-000000000001', 'VALIDE', false, app.current_user_id(), 'd2cc000d-0000-0000-0000-000000000001')$q$, '23514');
SELECT th.expect_error('LCS-07m', 'Exigence déclarée satisfaite sans preuve écrite refusée',
  $q$INSERT INTO ref.volume_method_qualification (method_version_id, organization_id, scientific_level, source_verified, volume_definition_complete, validity_domain_documented, numerical_checks_ok, provenance_rights_documented, note, supersedes_id)
     VALUES ('d2cc000c-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'EXPERIMENTAL', true, false, false, false, false, 'x', 'd2cc000d-0000-0000-0000-000000000001')$q$, '23514');
SELECT th.expect_error('LCS-07n', 'VALIDÉ avec arrondi prescrit non documenté refusé',
  $q$SELECT th.d2cc_qualif(gen_random_uuid(), 'd2cc000c-0000-0000-0000-000000000002', 'VALIDE', true, app.current_user_id(), NULL)$q$, '23514');
SELECT th.expect_error('LCS-07o', 'VALIDÉ sur une méthode synthétique de test refusé',
  $q$SELECT th.d2cc_qualif(gen_random_uuid(), 'd2cc000c-0000-0000-0000-000000000003', 'VALIDE', true, app.current_user_id(), NULL)$q$, '23514');
SELECT th.expect_error('LCS-07p', 'État, empreinte, arrondi, auteur de saisie posés par la base, jamais fournis',
  $q$INSERT INTO ref.volume_method_qualification (method_version_id, organization_id, scientific_level, source_verified, volume_definition_complete, validity_domain_documented, numerical_checks_ok, provenance_rights_documented, note, rounding_status)
     VALUES ('d2cc000c-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'EXPERIMENTAL', false, false, false, false, false, 'x', 'NONE_PRESCRIBED')$q$, '42501');
SELECT th.d2cc_qualif('d2cc000d-0000-0000-0000-000000000002', 'd2cc000c-0000-0000-0000-000000000001', 'VALIDE', true, app.current_user_id(), 'd2cc000d-0000-0000-0000-000000000001');
SELECT th.d2cc_qualif('d2cc000d-0000-0000-0000-000000000003', 'd2cc000c-0000-0000-0000-000000000002', 'EXPERIMENTAL', false, NULL, NULL);
SELECT th.d2cc_qualif('d2cc000d-0000-0000-0000-000000000004', 'd2cc000c-0000-0000-0000-000000000003', 'EXPERIMENTAL', false, NULL, NULL);
SELECT th.expect_value('LCS-07q', 'VALIDÉ par remplacement de BROUILLON : empreinte de contenu et arrondi posés ; vérificateur = qualificateur : auto-vérification visible ; historique conservé',
  $q$SELECT q.scientific_level || '|' || (q.method_content_hash = v.content_hash) || '|' || q.rounding_status || '|' || q.self_verified || '|' ||
            (SELECT count(*) FROM ref.volume_method_qualification WHERE method_version_id = q.method_version_id)
     FROM ref.volume_method_qualification_current q JOIN ref.volume_method_version v ON v.id = q.method_version_id WHERE q.method_version_id = 'd2cc000c-0000-0000-0000-000000000001'$q$, 'VALIDE|true|NONE_PRESCRIBED|true|2');
SELECT th.expect_value('LCS-07r', 'Trois dimensions distinctes restituées : état ACTIVE, droits OWN_DATA, statuts scientifiques VALIDE / EXPERIMENTAL / EXPERIMENTAL',
  $q$SELECT string_agg(v.code || ':' || v.status || ':' || v.rights_status || ':' || q.scientific_level, ',' ORDER BY v.code) FROM ref.volume_method_version v JOIN ref.volume_method_qualification_current q ON q.method_version_id = v.id WHERE v.id::text LIKE 'd2cc000c-%'$q$,
  'D2CC_FICTIF:ACTIVE:OWN_DATA:VALIDE,D2CC_FICTIF_EXP:ACTIVE:OWN_DATA:EXPERIMENTAL,D2CC_SYNTH:ACTIVE:OWN_DATA:EXPERIMENTAL');
SELECT th.expect_value('LCS-07t', 'Méthode activée sans qualification : aucune ligne de qualification (reste BROUILLON pour le moteur)',
  $q$SELECT count(*) FROM ref.volume_method_qualification WHERE method_version_id = 'd2cc000c-0000-0000-0000-000000000004'$q$, '0');
SELECT th.expect_error('LCS-07s', 'Qualification immuable', $q$UPDATE ref.volume_method_qualification SET scientific_level = 'VALIDE' WHERE id = 'd2cc000d-0000-0000-0000-000000000003'$q$, '42501');

------------------------------------------------------------------------------
-- LCS-08 — R-06 : désignation du volume de référence (seul chemin vers des volumes officiels)
------------------------------------------------------------------------------
INSERT INTO inv.volume_method_assignment (id, organization_id, property_id, campaign_id, scope_kind, method_version_id, parameters, reason) VALUES
  ('d2cc000e-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'ALL_TREES', 'd2cc000c-0000-0000-0000-000000000001', '{}', 'Choix explicite de test'),
  ('d2cc000e-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'ALL_TREES', 'd2cc000c-0000-0000-0000-000000000002', '{}', 'Simulation expérimentale de test');
RESET ROLE;
CREATE FUNCTION th.d2cc_run(p_id uuid, p_assignment uuid, p_method uuid, p_spec text, p_qualif uuid, p_level text, p_choice text) RETURNS void LANGUAGE plpgsql AS $f$
DECLARE c text := jsonb_build_object('spec', p_spec, 'inventoryInputsHash', repeat('c', 64), 'assignments', jsonb_build_array(jsonb_build_object('id', p_assignment::text)),
                                     'qualifications', jsonb_build_array(jsonb_build_object('id', p_qualif::text, 'level', p_level)), 'barkProfile', jsonb_build_object('choiceRef', p_choice))::text;
BEGIN
  INSERT INTO inv.volume_calculation_run (id, organization_id, property_id, campaign_id, label, engine_name, engine_version, inventory_inputs_hash, inputs_canonical, inputs_hash,
                                          assignment_ids, manual_entry_ids, method_version_ids, territory_code, accept_class_representative)
  VALUES (p_id, '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'Exécution de test', '@foret/cubage', '5d-d2c.lot-c.1',
          repeat('c', 64), c, encode(sha256(convert_to(c, 'UTF8')), 'hex'), ARRAY[p_assignment], '{}', ARRAY[p_method], NULL, false);
END $f$;
GRANT EXECUTE ON FUNCTION th.d2cc_run(uuid, uuid, uuid, text, uuid, text, text) TO foret_app;
SET LOCAL ROLE foret_app;
SELECT th.d2cc_run('d2cc000f-0000-0000-0000-000000000001', 'd2cc000e-0000-0000-0000-000000000001', 'd2cc000c-0000-0000-0000-000000000001', 'cubage-input/d2c-lot-c.1', 'd2cc000d-0000-0000-0000-000000000002', 'VALIDE', 'd2cc0010-0000-0000-0000-000000000002');
SELECT th.d2cc_run('d2cc000f-0000-0000-0000-000000000002', 'd2cc000e-0000-0000-0000-000000000002', 'd2cc000c-0000-0000-0000-000000000002', 'cubage-input/d2c-lot-c.1', 'd2cc000d-0000-0000-0000-000000000003', 'EXPERIMENTAL', 'd2cc0010-0000-0000-0000-000000000002');
SELECT th.d2cc_run('d2cc000f-0000-0000-0000-000000000003', 'd2cc000e-0000-0000-0000-000000000001', 'd2cc000c-0000-0000-0000-000000000001', 'cubage-input/1', 'd2cc000d-0000-0000-0000-000000000002', 'VALIDE', 'd2cc0010-0000-0000-0000-000000000002');
SELECT th.d2cc_run('d2cc000f-0000-0000-0000-000000000005', 'd2cc000e-0000-0000-0000-000000000002', 'd2cc000c-0000-0000-0000-000000000002', 'cubage-input/d2c-lot-c.1', 'd2cc000d-0000-0000-0000-000000000003', 'VALIDE', 'd2cc0010-0000-0000-0000-000000000002');
SELECT th.d2cc_run('d2cc000f-0000-0000-0000-000000000004', 'd2cc000e-0000-0000-0000-000000000001', 'd2cc000c-0000-0000-0000-000000000001', 'cubage-input/d2c-lot-c.1', 'd2cc000d-0000-0000-0000-000000000002', 'VALIDE', 'd2cc0010-0000-0000-0000-000000000001');
SELECT th.expect_value('LCS-08a', 'Exécutions cubage-input/1 et cubage-input/d2c-lot-c.1 admises (simulations conservées)',
  $q$SELECT count(*) FROM inv.volume_calculation_run WHERE id::text LIKE 'd2cc000f-%'$q$, '5');
SELECT th.expect_error('LCS-08h', 'Exécution qui déclare VALIDÉE une qualification EXPÉRIMENTALE : la base relit la qualification en vigueur et refuse',
  $q$INSERT INTO inv.volume_reference_designation (organization_id, property_id, campaign_id, run_id, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc000f-0000-0000-0000-000000000005', 'x')$q$, '23514');
SELECT th.expect_error('LCS-08b', 'Simulation EXPÉRIMENTALE : jamais désignée comme référence',
  $q$INSERT INTO inv.volume_reference_designation (organization_id, property_id, campaign_id, run_id, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc000f-0000-0000-0000-000000000002', 'x')$q$, '23514');
SELECT th.expect_error('LCS-08c', 'Exécution antérieure au lot C (cubage-input/1, sans qualification ni écorce) : jamais désignée',
  $q$INSERT INTO inv.volume_reference_designation (organization_id, property_id, campaign_id, run_id, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc000f-0000-0000-0000-000000000003', 'x')$q$, '23514');
SELECT th.expect_error('LCS-08d', 'Profil d''écorce de l''exécution différent du choix en vigueur de la campagne : refusé',
  $q$INSERT INTO inv.volume_reference_designation (organization_id, property_id, campaign_id, run_id, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc000f-0000-0000-0000-000000000004', 'x')$q$, '23514');
INSERT INTO inv.volume_reference_designation (id, organization_id, property_id, campaign_id, run_id, reason) VALUES
  ('d2cc0013-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc000f-0000-0000-0000-000000000001', 'Référence : méthode VALIDÉE, profil habituel (test)');
SELECT th.expect_error('LCS-08e', 'Deuxième référence sans remplacement explicite refusée',
  $q$INSERT INTO inv.volume_reference_designation (organization_id, property_id, campaign_id, run_id, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc000f-0000-0000-0000-000000000001', 'x')$q$, '23514');
INSERT INTO inv.volume_calculated_value (organization_id, property_id, campaign_id, run_id, metric, scope_kind, status, value, unit, missing, approximation, definition_key, provenance) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc000f-0000-0000-0000-000000000001', 'volume', 'TOTAL', 'COMPUTED', 2.5, 'm3', '[]', false, 'BOIS_FORT_TIGE|OVER_BARK|DIAMETER:7', '{}'),
  ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 'd2cc000f-0000-0000-0000-000000000002', 'volume', 'TOTAL', 'COMPUTED', 9.9, 'm3', '[]', false, 'BOIS_FORT_TIGE|OVER_BARK|DIAMETER:7', '{}');
SELECT th.expect_value('LCS-08f', 'Volumes officiels : seules les valeurs de l''exécution désignée (la simulation expérimentale en est exclue)',
  $q$SELECT string_agg(run_id || ':' || value, ',') FROM inv.volume_reference_value WHERE campaign_id = 'd2cc0006-0000-0000-0000-000000000001'$q$, 'd2cc000f-0000-0000-0000-000000000001:2.5');
SELECT th.expect_error('LCS-08g', 'Désignation immuable', $q$DELETE FROM inv.volume_reference_designation WHERE id = 'd2cc0013-0000-0000-0000-000000000001'$q$, '42501');

------------------------------------------------------------------------------
-- LCS-09 — cloisonnement des organisations
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('LCS-09a', 'Organisation B : ne voit ni les déclarations, ni les choix, ni les protocoles, ni les qualifications, ni les références de A',
  $q$SELECT (SELECT count(*) FROM inv.campaign_acquisition) + (SELECT count(*) FROM inv.campaign_bark_choice) + (SELECT count(*) FROM inv.campaign_protocol_version)
          + (SELECT count(*) FROM ref.volume_method_qualification WHERE method_version_id::text LIKE 'd2cc%') + (SELECT count(*) FROM inv.volume_reference_designation)
          + (SELECT count(*) FROM inv.tree_borderline_decision)$q$, '0');
SELECT th.expect_error('LCS-09b', 'Organisation B : écriture sur une propriété de A refusée par la garde de portée, avant tout contrôle métier',
  $q$INSERT INTO inv.campaign_protocol_version (organization_id, property_id, campaign_id, sequence_no, measurement_profile_id, justification) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000001', 3, 'd2cc0004-0000-0000-0000-000000000001', 'x')$q$, '42501');
SELECT th.expect_error('LCS-09e', 'Organisation B : déclaration de campagne dans la propriété de A refusée',
  $q$INSERT INTO inv.campaign_acquisition (organization_id, property_id, campaign_id, acquisition_kind, justification) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cc0001-0000-0000-0000-0000000000a1', 'd2cc0006-0000-0000-0000-000000000003', 'FIELD_ACQUISITION', 'x')$q$, '42501');
SELECT th.expect_error('LCS-09c', 'Organisation B : qualification d''une méthode de A refusée (méthode invisible)',
  $q$INSERT INTO ref.volume_method_qualification (method_version_id, organization_id, scientific_level, source_verified, volume_definition_complete, validity_domain_documented, numerical_checks_ok, provenance_rights_documented, note)
     VALUES ('d2cc000c-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000b1', 'BROUILLON', false, false, false, false, false, 'x')$q$, '23503');
SELECT th.expect_value('LCS-09d', 'Organisation B : voit les profils d''écorce de plateforme, pas le profil personnalisé de A',
  $q$SELECT string_agg(code, ',' ORDER BY code) FROM ref.bark_profile$q$, 'BARK_IGN,BARK_USUAL');
RESET ROLE;

------------------------------------------------------------------------------
-- LCS-10 — non-régression des données existantes
------------------------------------------------------------------------------
SELECT th.expect_value('LCS-10a', 'Inventaire, résultats 4C et catalogue de méthodes existants inchangés (hors lignes d2cc de ce fichier)',
  $q$SELECT string_agg(t || ':' || (h = (SELECT md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM (
        SELECT x::text FROM inv.tree_measurement x WHERE lcs_inv_hash.t = 'tree_measurement' AND x.id::text NOT LIKE 'd2cc%'
        UNION ALL SELECT x::text FROM inv.plot_revision x WHERE lcs_inv_hash.t = 'plot_revision' AND x.id::text NOT LIKE 'd2cc%'
        UNION ALL SELECT x::text FROM inv.computation_result x WHERE lcs_inv_hash.t = 'computation_result'
        UNION ALL SELECT x::text FROM ref.volume_method_version x WHERE lcs_inv_hash.t = 'volume_method_version' AND x.id::text NOT LIKE 'd2cc%') s(x)))::text, ',' ORDER BY t) FROM lcs_inv_hash$q$,
  'computation_result:true,plot_revision:true,tree_measurement:true,volume_method_version:true');

ROLLBACK;
