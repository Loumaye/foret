-- Étape 5D-D2c — catalogue des méthodes de cubage, choix, volumes saisis, exécutions et valeurs (0036). Non spatial.
-- Les calculs (moteurs purs @foret/caliper-inventory et @foret/cubage) sont testés en TS (CAL-*, CUB-*) ; ici, la base est
-- éprouvée sur ses gardes : structure, activation humaine, droits et statut scientifique, choix explicites, immuabilité,
-- empreintes, RLS et cloisonnement. Données SYNTHÉTIQUES uniquement (préfixe d2c…) : la formule v = d²/1000 et les valeurs de
-- contrôle sont des valeurs de TEST, jamais un tarif. Tout le fichier s'exécute dans UNE transaction annulée (ROLLBACK).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

------------------------------------------------------------------------------
-- D2C-00 — structure après migration
------------------------------------------------------------------------------
SELECT th.expect_value('D2C-00a', 'Migration 0036 appliquée ; 0001 → 0035 inchangées (46 fichiers antérieurs) ; 0036 ne dépend d''aucune migration postérieure à 0011',
  $q$SELECT (SELECT count(*) FROM meta.schema_migration WHERE version = '0036_volume_method_catalogue' AND status = 'APPLIED') || '|' ||
            (SELECT count(*) FROM meta.schema_migration WHERE version < '0036')$q$, '1|46');
SELECT th.expect_value('D2C-00b', 'Cinq nouvelles tables : RLS activée et forcée, politique pour foret_app, audit',
  $q$SELECT count(*) || '/' || count(*) FILTER (WHERE c.relrowsecurity AND c.relforcerowsecurity
            AND EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = c.oid AND (SELECT oid FROM pg_roles WHERE rolname = 'foret_app') = ANY (p.polroles))
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_audit'))
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE c.relkind = 'r' AND ((n.nspname = 'ref' AND c.relname = 'volume_method_version')
        OR (n.nspname = 'inv' AND c.relname IN ('volume_method_assignment', 'volume_manual_entry', 'volume_calculation_run', 'volume_calculated_value')))$q$, '5/5');
SELECT th.expect_value('D2C-00c', 'Aucune fonction SECURITY DEFINER créée par 0036 ; search_path fixé partout',
  $q$SELECT count(*) FILTER (WHERE p.prosecdef) || '|' || count(*) FILTER (WHERE p.proconfig IS NULL OR NOT ('search_path=pg_catalog, pg_temp' = ANY (p.proconfig))) || '|' || count(*)
     FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE (n.nspname, p.proname) IN (('ref', 'check_volume_method_version'), ('inv', 'check_volume_method_assignment'), ('inv', 'check_volume_manual_entry'),
          ('inv', 'check_volume_calculation_run'), ('inv', 'check_volume_calculated_value'), ('inv', 'guard_volume_write_scope'))$q$, '0|0|6');
SELECT th.expect_value('D2C-00d', 'Aucune méthode, aucun choix, aucun volume ni aucune exécution chargés par la migration ; ref.content_hash inchangée',
  $q$SELECT (SELECT count(*) FROM ref.volume_method_version) + (SELECT count(*) FROM inv.volume_method_assignment) + (SELECT count(*) FROM inv.volume_manual_entry)
            + (SELECT count(*) FROM inv.volume_calculation_run) + (SELECT count(*) FROM inv.volume_calculated_value) || '|' ||
            (SELECT md5(prosrc) FROM pg_proc WHERE oid = 'ref.content_hash(text, uuid, jsonb)'::regprocedure)$q$, '0|74d77809e8a0f1874be4d7ea92044062');
SELECT th.expect_value('D2C-00e', 'inv.tree_measurement et inv.plot : définition identique à l''état 0035 (empreinte de D2B1-00d)',
  $q$SELECT md5(string_agg(x, '|' ORDER BY x)) FROM (
      SELECT 'col:' || c.relname || ':' || a.attname || ':' || format_type(a.atttypid, a.atttypmod) || ':' || a.attnotnull AS x FROM pg_attribute a JOIN pg_class c ON c.oid = a.attrelid JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot') AND a.attnum > 0 AND NOT a.attisdropped
      UNION ALL SELECT 'con:' || c.relname || ':' || k.conname || ':' || pg_get_constraintdef(k.oid) FROM pg_constraint k JOIN pg_class c ON c.oid = k.conrelid JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot')
      UNION ALL SELECT 'trg:' || c.relname || ':' || t.tgname || ':' || pg_get_triggerdef(t.oid) FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot') AND NOT t.tgisinternal
      UNION ALL SELECT 'pol:' || c.relname || ':' || p.polname || ':' || coalesce(pg_get_expr(p.polqual, p.polrelid), '') || ':' || coalesce(pg_get_expr(p.polwithcheck, p.polrelid), '') FROM pg_policy p JOIN pg_class c ON c.oid = p.polrelid JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot')
      UNION ALL SELECT 'acl:' || c.relname || ':' || coalesce(c.relacl::text, '') || ':' || c.relrowsecurity || c.relforcerowsecurity FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot')) s$q$, '579e4ce97f4f2ed46a1ffb584e67af09');
SELECT th.expect_value('D2C-00f', 'Unités : 22 (aucune ajoutée, aucun stère)', $q$SELECT count(*) || '|' || count(*) FILTER (WHERE code ~* 'st[eè]re') FROM ref.unit$q$, '22|0');

-- Empreintes de l'inventaire existant (lecture superutilisateur), comparées en fin de fichier.
CREATE TEMP TABLE d2c_inv_hash ON COMMIT DROP AS
  SELECT 'tree_measurement' AS t, md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) AS h FROM inv.tree_measurement x UNION ALL
  SELECT 'tree_measurement_detail', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tree_measurement_detail x UNION ALL
  SELECT 'computation_result', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.computation_result x UNION ALL
  SELECT 'volume_tariff_version', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM ref.volume_tariff_version x;

-- Outil de test : insertion d'une méthode à partir d'une base synthétique et de surcharges (colonnes fournies seulement).
CREATE FUNCTION th.d2c_method(p jsonb) RETURNS void LANGUAGE plpgsql AS $f$
DECLARE base jsonb := jsonb_build_object(
  'organization_id', '00000000-0000-0000-0000-0000000000a1', 'scope', 'organization', 'code', 'D2C_SYNTH', 'version', 1,
  'name', 'Méthode synthétique de test (v = d²/1000)', 'family', 'ONE_ENTRY_TARIFF', 'author_or_body', 'Jeu de test', 'source_document', 'FIXTURE-SYNTHETIC',
  'rights_status', 'OWN_DATA', 'diffusion_status', 'INTERNAL_ONLY', 'rights_note', 'Données de test', 'scientific_status', 'SYNTHETIC_TEST_ONLY',
  'scientific_note', 'Aucune valeur sylvicole', 'species_scope', jsonb_build_array('quercus_petraea'), 'territorial_scope_kind', 'NOT_RESTRICTED_BY_SOURCE',
  'territorial_justification', 'Test', 'inputs', jsonb_build_array(jsonb_build_object('name', 'd', 'quantity', 'DBH', 'unit', 'cm')),
  'validity_domain', jsonb_build_object('d', jsonb_build_object('min', 10, 'max', 80)), 'volume_kind', 'BOIS_FORT_TIGE', 'volume_source_label', 'Volume synthétique',
  'bark_convention', 'OVER_BARK', 'top_cut_kind', 'NONE_DECLARED', 'output_unit', 'm3', 'content_kind', 'FORMULA',
  'formula', '{"fn":"div","args":[{"fn":"mul","args":[{"var":"d"},{"var":"d"}]},{"literal":1000}]}'::jsonb,
  'tests', '[{"inputs":{"d":20},"expected":0.4,"tolerance":0,"source":"calcul à la main"}]'::jsonb) || p;
  cols text;
BEGIN
  SELECT string_agg(quote_ident(k), ', ') INTO cols FROM jsonb_object_keys(base) k;
  EXECUTE format('INSERT INTO ref.volume_method_version (%s) SELECT %s FROM jsonb_populate_record(NULL::ref.volume_method_version, $1)', cols, cols) USING base;
END $f$;
GRANT EXECUTE ON FUNCTION th.d2c_method(jsonb) TO foret_app;

------------------------------------------------------------------------------
-- Données de départ (synthétiques) : ORG_A (alice, gestionnaire ; dave, lecture seule) et ORG_B (bob, gestionnaire)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('d2c00000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'Propriété D2c-B (test synthétique)');
INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label) VALUES
  ('d2c00009-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'd2c00000-0000-0000-0000-0000000000b1', 'D2C_CAMP_B', 'Campagne de test D2c-B');

SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('d2c00000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété D2c-A (test synthétique)');
INSERT INTO ref.inventory_protocol (id, organization_id, scope, code, label) VALUES
  ('d2c00001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2C_PROTO', 'Protocole de test D2c (compas)');
UPDATE ref.inventory_protocol SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2c"}' WHERE id = 'd2c00001-0000-0000-0000-000000000001';
INSERT INTO ref.inventory_protocol_version (id, protocol_id, organization_id, scope, code, version, documentation_status, measurement_mode, sampling_method,
                                            dbh_class_scheme_id, height_measurement, slope_correction, area_fraction_semantics) VALUES
  ('d2c00002-0000-0000-0000-000000000001', 'd2c00001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2C_PROTO', 1, 'documented', 'individual_tree', 'full_census', NULL, 'all_trees', 'none', 'not_applicable');
UPDATE ref.inventory_protocol_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2c"}' WHERE id = 'd2c00002-0000-0000-0000-000000000001';
INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label) VALUES
  ('d2c00009-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'D2C_CAMP', 'Campagne de test D2c'),
  ('d2c00009-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'D2C_CAMP2', 'Autre campagne de test D2c');
INSERT INTO inv.import_batch (id, organization_id, property_id, campaign_id, source_description, parser_name, parser_version) VALUES
  ('d2c0000a-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'Lot de test', 'test', '1'),
  ('d2c0000a-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000002', 'Lot de test 2', 'test', '1');
INSERT INTO inv.species_label (id, organization_id, label_as_written) VALUES ('d2c0000b-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'Chêne (test D2c)');
INSERT INTO inv.plot (id, organization_id, property_id, campaign_id) VALUES
  ('d2c0000c-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001'),
  ('d2c0000c-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000002');
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES
  ('d2c0000d-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c0000c-0000-0000-0000-000000000001', 1, 'd2c0000a-0000-0000-0000-000000000001', 'd2c00002-0000-0000-0000-000000000001', 'plot_sheet', 'Relevé en plein'),
  ('d2c0000d-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000002', 'd2c0000c-0000-0000-0000-000000000002', 1, 'd2c0000a-0000-0000-0000-000000000002', 'd2c00002-0000-0000-0000-000000000001', 'plot_sheet', 'Autre relevé');
INSERT INTO inv.tree_measurement (id, organization_id, property_id, plot_revision_id, species_label_id, dbh_cm, dbh_measure_height_m, total_height_m, extra_variables, source_locator) VALUES
  ('d2c0000e-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c0000d-0000-0000-0000-000000000001', 'd2c0000b-0000-0000-0000-000000000001', 20, NULL, 15, '{}', 'A1'),
  ('d2c0000e-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c0000d-0000-0000-0000-000000000001', 'd2c0000b-0000-0000-0000-000000000001', 30, NULL, NULL, '{}', 'A2'),
  ('d2c0000e-0000-0000-0000-000000000009', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c0000d-0000-0000-0000-000000000002', 'd2c0000b-0000-0000-0000-000000000001', 25, NULL, NULL, '{}', 'B1');
RESET ROLE;
CREATE TEMP TABLE d2c_tree_hash ON COMMIT DROP AS
  SELECT md5(string_agg(x::text, '|' ORDER BY x::text)) AS h FROM inv.tree_measurement x WHERE x.id::text LIKE 'd2c%';

------------------------------------------------------------------------------
-- D2C-01 — catalogue : structure, création DRAFT (aucune valeur par défaut)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-000000000001"}');
SELECT th.expect_value('D2C-01a', 'Méthode synthétique créée DRAFT, sans empreinte, à la portée de l''organisation',
  $q$SELECT status || '|' || (content_hash IS NULL) || '|' || scope FROM ref.volume_method_version WHERE id = 'd2c10000-0000-0000-0000-000000000001'$q$, 'DRAFT|true|organization');
SELECT th.expect_error('D2C-01b', 'Création directement ACTIVE refusée (activation humaine distincte)', $q$SELECT th.d2c_method('{"code": "X1", "status": "ACTIVE"}')$q$, '23514');
SELECT th.expect_error('D2C-01c', 'Unité de sortie non volumique refusée', $q$SELECT th.d2c_method('{"code": "X2", "output_unit": "m2"}')$q$, '23514');
SELECT th.expect_error('D2C-01d', 'Essence inconnue du référentiel refusée', $q$SELECT th.d2c_method('{"code": "X3", "species_scope": ["essence_inconnue"]}')$q$, '23503');
SELECT th.expect_error('D2C-01e', 'Entrée DBH sans unité de longueur refusée', $q$SELECT th.d2c_method('{"code": "X4", "inputs": [{"name": "d", "quantity": "DBH", "unit": "m2"}]}')$q$, '23514');
SELECT th.expect_error('D2C-01f', 'Domaine de validité absent pour une entrée refusé', $q$SELECT th.d2c_method('{"code": "X5", "validity_domain": {}}')$q$, '23514');
SELECT th.expect_error('D2C-01g', 'Grandeur d''entrée inconnue refusée', $q$SELECT th.d2c_method('{"code": "X6", "inputs": [{"name": "d", "quantity": "AGE", "unit": "year"}]}')$q$, '23514');
SELECT th.expect_error('D2C-01h', 'Méthode sans entrée refusée', $q$SELECT th.d2c_method('{"code": "X7", "inputs": []}')$q$, '23514');
SELECT th.expect_error('D2C-01i', 'Portée territoriale déclarée sans territoire refusée', $q$SELECT th.d2c_method('{"code": "X8", "territorial_scope_kind": "TERRITORIES"}')$q$, '23514');
SELECT th.expect_error('D2C-01j', 'Contenu FORMULA sans formule refusé', $q$SELECT th.d2c_method('{"code": "X9", "formula": null}')$q$, '23514');
SELECT th.expect_error('D2C-01k', 'Contenu non chargé sans motif refusé', $q$SELECT th.d2c_method('{"code": "X10", "content_kind": "NOT_LOADED", "formula": null}')$q$, '23514');
SELECT th.expect_error('D2C-01l', 'Découpe en diamètre sans valeur refusée', $q$SELECT th.d2c_method('{"code": "X11", "top_cut_kind": "DIAMETER"}')$q$, '23514');
SELECT th.expect_error('D2C-01m', 'Paramètre de choix sans code refusé', $q$SELECT th.d2c_method('{"code": "X12", "inputs": [{"name": "d", "quantity": "DBH", "unit": "cm"}, {"name": "n", "quantity": "SELECTION_PARAMETER"}], "validity_domain": {"d": {}, "n": {}}}')$q$, '23514');
SELECT th.expect_error('D2C-01n', 'Auteur, source, droits ou statut scientifique : notes obligatoires', $q$SELECT th.d2c_method('{"code": "X13", "rights_note": " "}')$q$, '23514');

------------------------------------------------------------------------------
-- D2C-02 — activation : acte humain, droits, statut scientifique, contenu, valeurs de contrôle
------------------------------------------------------------------------------
SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-000000000011", "code": "R_UNKNOWN", "rights_status": "UNKNOWN"}');
SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-000000000012", "code": "R_REFUSED", "rights_status": "NOT_GRANTED"}');
SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-000000000013", "code": "S_NOT_ASSESSED", "scientific_status": "NOT_ASSESSED"}');
SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-000000000014", "code": "S_TRANSCRIBED", "scientific_status": "TRANSCRIBED_UNVERIFIED"}');
SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-000000000015", "code": "C_NOT_LOADED", "content_kind": "NOT_LOADED", "formula": null, "content_not_loaded_reason": "Table sous droits non transcrite"}');
SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-000000000016", "code": "NO_TEST", "tests": []}');
SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-000000000017", "code": "MANAGER_NOT_LOCAL", "scientific_status": "PROVIDED_BY_MANAGER"}');
SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-000000000018", "code": "TABLE_AS_FORMULA", "family": "VOLUME_TABLE"}');
SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-000000000019", "code": "MANUAL", "family": "MANUAL_VOLUME"}');
SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-000000000020", "code": "LOCAL_OK", "family": "LOCAL_TARIFF", "scientific_status": "PROVIDED_BY_MANAGER"}');
SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-000000000021", "code": "DRAFT_KEPT"}');
SELECT th.expect_error('D2C-02a', 'Activation sans source refusée (garde commune 0010)', $q$UPDATE ref.volume_method_version SET status = 'ACTIVE' WHERE id = 'd2c10000-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.expect_error('D2C-02b', 'Droits inconnus : activation refusée', $q$UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2c"}' WHERE id = 'd2c10000-0000-0000-0000-000000000011'$q$, '23514');
SELECT th.expect_error('D2C-02c', 'Droits refusés : activation refusée', $q$UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2c"}' WHERE id = 'd2c10000-0000-0000-0000-000000000012'$q$, '23514');
SELECT th.expect_error('D2C-02d', 'Statut scientifique non évalué : activation refusée', $q$UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2c"}' WHERE id = 'd2c10000-0000-0000-0000-000000000013'$q$, '23514');
SELECT th.expect_error('D2C-02e', 'Transcription non vérifiée : activation refusée', $q$UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2c"}' WHERE id = 'd2c10000-0000-0000-0000-000000000014'$q$, '23514');
SELECT th.expect_error('D2C-02f', 'Contenu non chargé : activation refusée', $q$UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2c"}' WHERE id = 'd2c10000-0000-0000-0000-000000000015'$q$, '23514');
SELECT th.expect_error('D2C-02g', 'Aucune valeur de contrôle de la source : activation refusée', $q$UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2c"}' WHERE id = 'd2c10000-0000-0000-0000-000000000016'$q$, '23514');
SELECT th.expect_error('D2C-02h', 'PROVIDED_BY_MANAGER hors tarif local : activation refusée', $q$UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2c"}' WHERE id = 'd2c10000-0000-0000-0000-000000000017'$q$, '23514');
SELECT th.expect_error('D2C-02i', 'Table de cubage portant une formule : activation refusée', $q$UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2c"}' WHERE id = 'd2c10000-0000-0000-0000-000000000018'$q$, '23514');
SELECT th.expect_error('D2C-02j', 'Volume saisi : jamais une méthode activable', $q$UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2c"}' WHERE id = 'd2c10000-0000-0000-0000-000000000019'$q$, '23514');
UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2c"}' WHERE id IN ('d2c10000-0000-0000-0000-000000000001', 'd2c10000-0000-0000-0000-000000000020');
SELECT th.expect_value('D2C-02k', 'Activation humaine : ACTIVE, empreinte de contenu posée par la base (64 hex), date d''activation ; tarif local du gestionnaire activable',
  $q$SELECT string_agg(status || ':' || (content_hash ~ '^[0-9a-f]{64}$') || ':' || (activated_at IS NOT NULL), ',' ORDER BY id) FROM ref.volume_method_version
      WHERE id IN ('d2c10000-0000-0000-0000-000000000001', 'd2c10000-0000-0000-0000-000000000020')$q$, 'ACTIVE:true:true,ACTIVE:true:true');
SELECT th.expect_error('D2C-02l', 'Méthode ACTIVE figée : formule non modifiable', $q$UPDATE ref.volume_method_version SET formula = '{"literal": 1}' WHERE id = 'd2c10000-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.expect_error('D2C-02m', 'Méthode ACTIVE figée : droits non modifiables', $q$UPDATE ref.volume_method_version SET rights_status = 'UNKNOWN' WHERE id = 'd2c10000-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.expect_error('D2C-02n', 'Méthode ACTIVE : suppression interdite', $q$DELETE FROM ref.volume_method_version WHERE id = 'd2c10000-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.expect_error('D2C-02o', 'Même code et même version : refus (unicité par organisation)', $q$SELECT th.d2c_method('{"code": "D2C_SYNTH"}')$q$, '23505');
SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-000000000002", "version": 2, "formula": {"fn":"div","args":[{"fn":"mul","args":[{"var":"d"},{"var":"d"}]},{"literal":999}]}}');
SELECT th.expect_value('D2C-02p', 'Nouvelle version d''une méthode : nouvelle ligne DRAFT, l''ancienne reste ACTIVE et inchangée',
  $q$SELECT string_agg(version || ':' || status, ',' ORDER BY version) FROM ref.volume_method_version WHERE code = 'D2C_SYNTH'$q$, '1:ACTIVE,2:DRAFT');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_error('D2C-02q', 'Membre en lecture seule : aucune méthode créée (RLS)', $q$SELECT th.d2c_method('{"code": "DAVE"}')$q$, '42501');
SELECT th.expect_value('D2C-02r', 'Membre en lecture seule : aucune activation (0 ligne)', $q$WITH u AS (UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"x","ref":"x"}' WHERE id = 'd2c10000-0000-0000-0000-000000000021' RETURNING 1) SELECT count(*)::text FROM u$q$, '0');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('D2C-02s', 'Organisation B : aucune méthode de A visible', $q$SELECT count(*)::text FROM ref.volume_method_version WHERE id::text LIKE 'd2c1%'$q$, '0');
RESET ROLE;
SET LOCAL ROLE foret_owner;
SELECT th.expect_error('D2C-02t', 'Méthode synthétique de test : jamais publiée au niveau plateforme', $q$SELECT th.d2c_method('{"id": "d2c10000-0000-0000-0000-0000000000ff", "code": "PLATFORM_SYNTH", "organization_id": null, "scope": "platform"}');
  UPDATE ref.volume_method_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2c"}' WHERE id = 'd2c10000-0000-0000-0000-0000000000ff'$q$, '23514');
RESET ROLE;

------------------------------------------------------------------------------
-- D2C-03 — choix explicites : motivés, immuables, jamais implicites
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO inv.volume_method_assignment (id, organization_id, property_id, campaign_id, scope_kind, method_version_id, parameters, reason) VALUES
  ('d2c20000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'ALL_TREES', 'd2c10000-0000-0000-0000-000000000001', '{}', 'Choix de test motivé');
SELECT th.expect_value('D2C-03a', 'Choix enregistré, auteur posé par la base (utilisateur courant), date posée',
  $q$SELECT (decided_by = app.current_user_id()) || '|' || (decided_at IS NOT NULL) FROM inv.volume_method_assignment WHERE id = 'd2c20000-0000-0000-0000-000000000001'$q$, 'true|true');
SELECT th.expect_error('D2C-03b', 'Méthode DRAFT : aucun choix possible', $q$INSERT INTO inv.volume_method_assignment (organization_id, property_id, campaign_id, scope_kind, method_version_id, parameters, reason)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'ALL_TREES', 'd2c10000-0000-0000-0000-000000000021', '{}', 'x')$q$, '23514');
SELECT th.expect_error('D2C-03c', 'Choix sans motif refusé', $q$INSERT INTO inv.volume_method_assignment (organization_id, property_id, campaign_id, scope_kind, method_version_id, parameters, reason)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'ALL_TREES', 'd2c10000-0000-0000-0000-000000000001', '{}', ' ')$q$, '23514');
SELECT th.expect_error('D2C-03d', 'Choix par essence sans essence refusé', $q$INSERT INTO inv.volume_method_assignment (organization_id, property_id, campaign_id, scope_kind, method_version_id, parameters, reason)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'SPECIES', 'd2c10000-0000-0000-0000-000000000001', '{}', 'x')$q$, '23514');
SELECT th.expect_error('D2C-03e', 'Essence inconnue refusée', $q$INSERT INTO inv.volume_method_assignment (organization_id, property_id, campaign_id, scope_kind, species_codes, method_version_id, parameters, reason)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'SPECIES', '{essence_inconnue}', 'd2c10000-0000-0000-0000-000000000001', '{}', 'x')$q$, '23503');
SELECT th.expect_error('D2C-03f', 'Groupe d''arbres citant un arbre d''une autre campagne refusé', $q$INSERT INTO inv.volume_method_assignment (organization_id, property_id, campaign_id, scope_kind, tree_group_code, tree_measurement_ids, method_version_id, parameters, reason)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'TREE_GROUP', 'G1', '{d2c0000e-0000-0000-0000-000000000009}', 'd2c10000-0000-0000-0000-000000000001', '{}', 'x')$q$, '23503');
SELECT th.expect_error('D2C-03g', 'Paramètre non déclaré par la méthode refusé', $q$INSERT INTO inv.volume_method_assignment (organization_id, property_id, campaign_id, scope_kind, method_version_id, parameters, reason)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'ALL_TREES', 'd2c10000-0000-0000-0000-000000000001', '{"tariff_number": 3}', 'x')$q$, '23514');
SELECT th.expect_error('D2C-03h', 'Choix immuable : modification refusée', $q$UPDATE inv.volume_method_assignment SET reason = 'autre' WHERE id = 'd2c20000-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('D2C-03i', 'Choix immuable : suppression refusée', $q$DELETE FROM inv.volume_method_assignment WHERE id = 'd2c20000-0000-0000-0000-000000000001'$q$, '42501');
INSERT INTO inv.volume_method_assignment (id, organization_id, property_id, campaign_id, scope_kind, tree_group_code, tree_measurement_ids, method_version_id, parameters, reason, supersedes_id) VALUES
  ('d2c20000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'TREE_GROUP', 'G1',
   '{d2c0000e-0000-0000-0000-000000000001,d2c0000e-0000-0000-0000-000000000002}', 'd2c10000-0000-0000-0000-000000000020', '{}', 'Remplacement : tarif local du gestionnaire', 'd2c20000-0000-0000-0000-000000000001');
SELECT th.expect_value('D2C-03j', 'Remplacement d''un choix : nouvelle ligne ; l''ancien reste consultable, seul le nouveau est en vigueur',
  $q$SELECT (SELECT count(*) FROM inv.volume_method_assignment WHERE id::text LIKE 'd2c2%') || '|' ||
            (SELECT string_agg(id::text, ',') FROM inv.volume_method_assignment_current WHERE campaign_id = 'd2c00009-0000-0000-0000-000000000001')$q$, '2|d2c20000-0000-0000-0000-000000000002');
SELECT th.expect_error('D2C-03k', 'Un choix ne peut être remplacé qu''une fois', $q$INSERT INTO inv.volume_method_assignment (organization_id, property_id, campaign_id, scope_kind, method_version_id, parameters, reason, supersedes_id)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'ALL_TREES', 'd2c10000-0000-0000-0000-000000000001', '{}', 'x', 'd2c20000-0000-0000-0000-000000000001')$q$, '23505');
SELECT th.expect_error('D2C-03l', 'Remplacement d''un choix d''une autre campagne refusé', $q$INSERT INTO inv.volume_method_assignment (organization_id, property_id, campaign_id, scope_kind, method_version_id, parameters, reason, supersedes_id)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000002', 'ALL_TREES', 'd2c10000-0000-0000-0000-000000000001', '{}', 'x', 'd2c20000-0000-0000-0000-000000000002')$q$, '23514');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_error('D2C-03m', 'Membre en lecture seule : aucun choix (garde de portée)', $q$INSERT INTO inv.volume_method_assignment (organization_id, property_id, campaign_id, scope_kind, method_version_id, parameters, reason)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'ALL_TREES', 'd2c10000-0000-0000-0000-000000000001', '{}', 'x')$q$, '42501');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_error('D2C-03n', 'B écrivant un choix dans la propriété de A : refus de la garde de portée (42501)', $q$INSERT INTO inv.volume_method_assignment (organization_id, property_id, campaign_id, scope_kind, method_version_id, parameters, reason)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'ALL_TREES', 'd2c10000-0000-0000-0000-000000000001', '{}', 'x')$q$, '42501');
SELECT th.expect_error('D2C-03o', 'B choisissant dans sa propriété une méthode de A : même réponse qu''une méthode inexistante (23503)', $q$INSERT INTO inv.volume_method_assignment (organization_id, property_id, campaign_id, scope_kind, method_version_id, parameters, reason)
  VALUES ('00000000-0000-0000-0000-0000000000b1', 'd2c00000-0000-0000-0000-0000000000b1', 'd2c00009-0000-0000-0000-0000000000b1', 'ALL_TREES', 'd2c10000-0000-0000-0000-000000000001', '{}', 'x')$q$, '23503');
SELECT th.expect_error('D2C-03p', 'B citant une méthode inexistante : 23503 (identique)', $q$INSERT INTO inv.volume_method_assignment (organization_id, property_id, campaign_id, scope_kind, method_version_id, parameters, reason)
  VALUES ('00000000-0000-0000-0000-0000000000b1', 'd2c00000-0000-0000-0000-0000000000b1', 'd2c00009-0000-0000-0000-0000000000b1', 'ALL_TREES', 'd2c1ffff-0000-0000-0000-000000000001', '{}', 'x')$q$, '23503');
SELECT th.expect_value('D2C-03q', 'B : aucun choix de A visible', $q$SELECT count(*)::text FROM inv.volume_method_assignment WHERE id::text LIKE 'd2c2%'$q$, '0');

------------------------------------------------------------------------------
-- D2C-04 — volumes saisis manuellement
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO inv.volume_manual_entry (id, organization_id, property_id, campaign_id, tree_measurement_id, value, unit, volume_kind, volume_source_label, bark_convention, top_cut_kind, note) VALUES
  ('d2c30000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c0000e-0000-0000-0000-000000000002',
   600, 'dm3', 'BOIS_FORT_TIGE', 'Volume cubé au sol (test)', 'OVER_BARK', 'NONE_DECLARED', 'Saisie de test');
SELECT th.expect_value('D2C-04a', 'Volume saisi enregistré, auteur posé par la base', $q$SELECT (entered_by = app.current_user_id())::text FROM inv.volume_manual_entry WHERE id = 'd2c30000-0000-0000-0000-000000000001'$q$, 'true');
SELECT th.expect_error('D2C-04b', 'Unité non volumique refusée', $q$INSERT INTO inv.volume_manual_entry (organization_id, property_id, campaign_id, tree_measurement_id, value, unit, volume_kind, volume_source_label, bark_convention, top_cut_kind, note)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c0000e-0000-0000-0000-000000000001', 1, 'm2', 'OTHER', 'x', 'UNSPECIFIED', 'NONE_DECLARED', 'x')$q$, '23514');
SELECT th.expect_error('D2C-04c', 'Arbre d''une autre campagne refusé', $q$INSERT INTO inv.volume_manual_entry (organization_id, property_id, campaign_id, tree_measurement_id, value, unit, volume_kind, volume_source_label, bark_convention, top_cut_kind, note)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c0000e-0000-0000-0000-000000000009', 1, 'm3', 'OTHER', 'x', 'UNSPECIFIED', 'NONE_DECLARED', 'x')$q$, '23503');
SELECT th.expect_error('D2C-04d', 'Saisie sans note refusée', $q$INSERT INTO inv.volume_manual_entry (organization_id, property_id, campaign_id, tree_measurement_id, value, unit, volume_kind, volume_source_label, bark_convention, top_cut_kind, note)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c0000e-0000-0000-0000-000000000001', 1, 'm3', 'OTHER', 'x', 'UNSPECIFIED', 'NONE_DECLARED', ' ')$q$, '23514');
SELECT th.expect_error('D2C-04e', 'Correction portant sur un autre arbre refusée', $q$INSERT INTO inv.volume_manual_entry (organization_id, property_id, campaign_id, tree_measurement_id, value, unit, volume_kind, volume_source_label, bark_convention, top_cut_kind, note, supersedes_id)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c0000e-0000-0000-0000-000000000001', 1, 'm3', 'OTHER', 'x', 'UNSPECIFIED', 'NONE_DECLARED', 'x', 'd2c30000-0000-0000-0000-000000000001')$q$, '23514');
SELECT th.expect_error('D2C-04f', 'Volume saisi immuable', $q$UPDATE inv.volume_manual_entry SET value = 1 WHERE id = 'd2c30000-0000-0000-0000-000000000001'$q$, '42501');

------------------------------------------------------------------------------
-- D2C-05 — exécutions : empreinte vérifiée par la base, cohérence des choix cités, immuabilité
------------------------------------------------------------------------------
CREATE TEMP TABLE d2c_canon ON COMMIT DROP AS SELECT
  '{"assignments":[{"id":"d2c20000-0000-0000-0000-000000000002"}],"inventoryInputsHash":"' || repeat('a', 64) || '","spec":"cubage-input/1"}'::text AS good,
  '{"assignments":[{"id":"d2c20000-0000-0000-0000-000000000001"}],"inventoryInputsHash":"' || repeat('a', 64) || '","spec":"cubage-input/1"}'::text AS superseded,
  '{"assignments":[],"inventoryInputsHash":"' || repeat('a', 64) || '","spec":"cubage-input/2"}'::text AS badspec;
GRANT SELECT ON d2c_canon TO foret_app;
INSERT INTO inv.volume_calculation_run (id, organization_id, property_id, campaign_id, label, engine_name, engine_version, inventory_inputs_hash, inputs_canonical, inputs_hash,
                                        assignment_ids, manual_entry_ids, method_version_ids, accept_class_representative)
  SELECT 'd2c40000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'Simulation A',
         '@foret/cubage', '5d-d2c.1', repeat('a', 64), good, encode(sha256(convert_to(good, 'UTF8')), 'hex'),
         '{d2c20000-0000-0000-0000-000000000002}', '{d2c30000-0000-0000-0000-000000000001}', '{d2c10000-0000-0000-0000-000000000020,d2c10000-0000-0000-0000-000000000001}', false FROM d2c_canon;
SELECT th.expect_value('D2C-05a', 'Exécution enregistrée : empreintes de contenu des méthodes et marque synthétique posées par la base',
  $q$SELECT (method_content_hashes ->> 'd2c10000-0000-0000-0000-000000000001' = (SELECT content_hash::text FROM ref.volume_method_version WHERE id = 'd2c10000-0000-0000-0000-000000000001'))
            || '|' || synthetic || '|' || (created_by = app.current_user_id())
       FROM inv.volume_calculation_run WHERE id = 'd2c40000-0000-0000-0000-000000000001'$q$, 'true|true|true');
SELECT th.expect_error('D2C-05b', 'Empreinte fournie différente des entrées canoniques : refus', $q$INSERT INTO inv.volume_calculation_run (organization_id, property_id, campaign_id, label, engine_name, engine_version, inventory_inputs_hash, inputs_canonical, inputs_hash, assignment_ids, manual_entry_ids, method_version_ids, accept_class_representative)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'x', 'e', 'v', repeat('a', 64), good, repeat('0', 64), '{d2c20000-0000-0000-0000-000000000002}', '{}', '{d2c10000-0000-0000-0000-000000000020}', false FROM d2c_canon$q$, '23514');
SELECT th.expect_error('D2C-05c', 'Spécification d''entrée inconnue : refus', $q$INSERT INTO inv.volume_calculation_run (organization_id, property_id, campaign_id, label, engine_name, engine_version, inventory_inputs_hash, inputs_canonical, inputs_hash, assignment_ids, manual_entry_ids, method_version_ids, accept_class_representative)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'x', 'e', 'v', repeat('a', 64), badspec, encode(sha256(convert_to(badspec, 'UTF8')), 'hex'), '{}', '{}', '{}', false FROM d2c_canon$q$, '23514');
SELECT th.expect_error('D2C-05d', 'Empreinte d''inventaire différente de celle des entrées canoniques : refus', $q$INSERT INTO inv.volume_calculation_run (organization_id, property_id, campaign_id, label, engine_name, engine_version, inventory_inputs_hash, inputs_canonical, inputs_hash, assignment_ids, manual_entry_ids, method_version_ids, accept_class_representative)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'x', 'e', 'v', repeat('b', 64), good, encode(sha256(convert_to(good, 'UTF8')), 'hex'), '{d2c20000-0000-0000-0000-000000000002}', '{}', '{d2c10000-0000-0000-0000-000000000020}', false FROM d2c_canon$q$, '23514');
SELECT th.expect_error('D2C-05e', 'Choix remplacé cité : refus', $q$INSERT INTO inv.volume_calculation_run (organization_id, property_id, campaign_id, label, engine_name, engine_version, inventory_inputs_hash, inputs_canonical, inputs_hash, assignment_ids, manual_entry_ids, method_version_ids, accept_class_representative)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'x', 'e', 'v', repeat('a', 64), superseded, encode(sha256(convert_to(superseded, 'UTF8')), 'hex'), '{d2c20000-0000-0000-0000-000000000001}', '{}', '{d2c10000-0000-0000-0000-000000000001}', false FROM d2c_canon$q$, '23514');
SELECT th.expect_error('D2C-05f', 'Choix cités différents de ceux des entrées canoniques : refus', $q$INSERT INTO inv.volume_calculation_run (organization_id, property_id, campaign_id, label, engine_name, engine_version, inventory_inputs_hash, inputs_canonical, inputs_hash, assignment_ids, manual_entry_ids, method_version_ids, accept_class_representative)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'x', 'e', 'v', repeat('a', 64), good, encode(sha256(convert_to(good, 'UTF8')), 'hex'), '{}', '{}', '{d2c10000-0000-0000-0000-000000000020}', false FROM d2c_canon$q$, '23514');
SELECT th.expect_error('D2C-05g', 'Méthode d''un choix cité absente de l''exécution : refus', $q$INSERT INTO inv.volume_calculation_run (organization_id, property_id, campaign_id, label, engine_name, engine_version, inventory_inputs_hash, inputs_canonical, inputs_hash, assignment_ids, manual_entry_ids, method_version_ids, accept_class_representative)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'x', 'e', 'v', repeat('a', 64), good, encode(sha256(convert_to(good, 'UTF8')), 'hex'), '{d2c20000-0000-0000-0000-000000000002}', '{}', '{d2c10000-0000-0000-0000-000000000001}', false FROM d2c_canon$q$, '23514');
SELECT th.expect_error('D2C-05h', 'Méthode DRAFT citée : refus', $q$INSERT INTO inv.volume_calculation_run (organization_id, property_id, campaign_id, label, engine_name, engine_version, inventory_inputs_hash, inputs_canonical, inputs_hash, assignment_ids, manual_entry_ids, method_version_ids, accept_class_representative)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'x', 'e', 'v', repeat('a', 64), good, encode(sha256(convert_to(good, 'UTF8')), 'hex'), '{d2c20000-0000-0000-0000-000000000002}', '{}', '{d2c10000-0000-0000-0000-000000000020,d2c10000-0000-0000-0000-000000000021}', false FROM d2c_canon$q$, '23514');
SELECT th.expect_error('D2C-05i', 'Marque synthétique fournie par l''appelant : refus (posée par la base)', $q$INSERT INTO inv.volume_calculation_run (organization_id, property_id, campaign_id, label, engine_name, engine_version, inventory_inputs_hash, inputs_canonical, inputs_hash, assignment_ids, manual_entry_ids, method_version_ids, accept_class_representative, synthetic)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'x', 'e', 'v', repeat('a', 64), good, encode(sha256(convert_to(good, 'UTF8')), 'hex'), '{d2c20000-0000-0000-0000-000000000002}', '{}', '{d2c10000-0000-0000-0000-000000000020}', false, false FROM d2c_canon$q$, '42501');
SELECT th.expect_error('D2C-05j', 'Exécution immuable', $q$UPDATE inv.volume_calculation_run SET label = 'y' WHERE id = 'd2c40000-0000-0000-0000-000000000001'$q$, '42501');

------------------------------------------------------------------------------
-- D2C-06 — valeurs : origine tracée, définition du volume, aucun volume par produit, immuabilité
------------------------------------------------------------------------------
INSERT INTO inv.volume_calculated_value (id, organization_id, property_id, campaign_id, run_id, metric, scope_kind, tree_ref, tree_measurement_id, status, value, unit, missing, origin,
                                         assignment_id, method_version_id, manual_entry_id, definition_key, approximation, provenance) VALUES
  ('d2c50000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001',
   'volume', 'TREE', 'd2c0000e-0000-0000-0000-000000000001', 'd2c0000e-0000-0000-0000-000000000001', 'COMPUTED', 0.4, 'm3', '[]', 'METHOD',
   'd2c20000-0000-0000-0000-000000000002', 'd2c10000-0000-0000-0000-000000000020', NULL, 'BOIS_FORT_TIGE|OVER_BARK|NONE_DECLARED', false, '{}'),
  ('d2c50000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001',
   'volume', 'TREE', 'd2c0000e-0000-0000-0000-000000000002', 'd2c0000e-0000-0000-0000-000000000002', 'COMPUTED', 0.6, 'm3', '[]', 'MANUAL',
   NULL, NULL, 'd2c30000-0000-0000-0000-000000000001', 'BOIS_FORT_TIGE|OVER_BARK|NONE_DECLARED', false, '{}');
INSERT INTO inv.volume_calculated_value (id, organization_id, property_id, campaign_id, run_id, metric, scope_kind, product_code, status, reason_code, missing, approximation, provenance) VALUES
  ('d2c50000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001',
   'volume', 'PRODUCT', 'ANY', 'NON_EVALUABLE', 'PRODUCT_RULES_NOT_DEFINED', '["product_classification", "bucking_rules"]', false, '{}');
SELECT th.expect_error('D2C-06a', 'Volume d''arbre MANUAL sans référence à la saisie : refus (contrainte d''origine)', $q$INSERT INTO inv.volume_calculated_value (organization_id, property_id, campaign_id, run_id, metric, scope_kind, tree_ref, status, value, unit, missing, origin, definition_key, approximation, provenance)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001', 'volume', 'TREE', 't', 'COMPUTED', 1, 'm3', '[]', 'MANUAL', 'K', false, '{}')$q$, '23514');
SELECT th.expect_value('D2C-06b', 'Valeur méthode : marque synthétique posée depuis la méthode (tarif local : false) ; trois lignes',
  $q$SELECT string_agg(coalesce(synthetic::text, 'null'), ',' ORDER BY id) FROM inv.volume_calculated_value WHERE run_id = 'd2c40000-0000-0000-0000-000000000001'$q$, 'false,false,true');
RESET ROLE;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_error('D2C-06c', 'Volume d''arbre calculé sans origine : refus', $q$INSERT INTO inv.volume_calculated_value (organization_id, property_id, campaign_id, run_id, metric, scope_kind, tree_ref, status, value, unit, missing, definition_key, approximation, provenance)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001', 'volume', 'TREE', 't', 'COMPUTED', 1, 'm3', '[]', 'K', false, '{}')$q$, '23514');
SELECT th.expect_error('D2C-06d', 'Choix non cité par l''exécution : refus', $q$INSERT INTO inv.volume_calculated_value (organization_id, property_id, campaign_id, run_id, metric, scope_kind, tree_ref, status, value, unit, missing, origin, assignment_id, method_version_id, definition_key, approximation, provenance)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001', 'volume', 'TREE', 't', 'COMPUTED', 1, 'm3', '[]', 'METHOD', 'd2c20000-0000-0000-0000-000000000001', 'd2c10000-0000-0000-0000-000000000001', 'K', false, '{}')$q$, '23514');
SELECT th.expect_error('D2C-06e', 'Méthode différente de celle du choix : refus', $q$INSERT INTO inv.volume_calculated_value (organization_id, property_id, campaign_id, run_id, metric, scope_kind, tree_ref, status, value, unit, missing, origin, assignment_id, method_version_id, definition_key, approximation, provenance)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001', 'volume', 'TREE', 't', 'COMPUTED', 1, 'm3', '[]', 'METHOD', 'd2c20000-0000-0000-0000-000000000002', 'd2c10000-0000-0000-0000-000000000001', 'K', false, '{}')$q$, '23514');
SELECT th.expect_error('D2C-06f', 'Volume total en m³/ha : refus (unité cohérente avec la grandeur)', $q$INSERT INTO inv.volume_calculated_value (organization_id, property_id, campaign_id, run_id, metric, scope_kind, status, value, unit, missing, definition_key, approximation, provenance)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001', 'volume', 'TOTAL', 'COMPUTED', 1, 'm3_ha', '[]', 'K', false, '{}')$q$, '23514');
SELECT th.expect_error('D2C-06g', 'Volume par produit calculé : refus (aucune règle de classement ni de découpe)', $q$INSERT INTO inv.volume_calculated_value (organization_id, property_id, campaign_id, run_id, metric, scope_kind, product_code, status, value, unit, missing, definition_key, approximation, provenance)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001', 'volume', 'PRODUCT', 'BO', 'COMPUTED', 1, 'm3', '[]', 'K', false, '{}')$q$, '23514');
SELECT th.expect_error('D2C-06h', 'Volume non nul sans définition de volume : refus', $q$INSERT INTO inv.volume_calculated_value (organization_id, property_id, campaign_id, run_id, metric, scope_kind, status, value, unit, missing, approximation, provenance)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001', 'volume', 'TOTAL', 'COMPUTED', 1, 'm3', '[]', false, '{}')$q$, '23514');
SELECT th.expect_error('D2C-06i', 'NON_EVALUABLE portant une valeur : refus', $q$INSERT INTO inv.volume_calculated_value (organization_id, property_id, campaign_id, run_id, metric, scope_kind, status, value, unit, reason_code, missing, approximation, provenance)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001', 'volume', 'TOTAL', 'NON_EVALUABLE', 1, 'm3', 'NO_METHOD_SELECTED', '[]', false, '{}')$q$, '23514');
SELECT th.expect_error('D2C-06j', 'Marque synthétique fournie : refus', $q$INSERT INTO inv.volume_calculated_value (organization_id, property_id, campaign_id, run_id, metric, scope_kind, status, reason_code, missing, approximation, synthetic, provenance)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001', 'volume', 'TOTAL', 'NON_EVALUABLE', 'X', '[]', false, false, '{}')$q$, '42501');
SELECT th.expect_error('D2C-06k', 'Saisie manuelle non citée par l''exécution : refus', $q$INSERT INTO inv.volume_calculated_value (organization_id, property_id, campaign_id, run_id, metric, scope_kind, tree_ref, tree_measurement_id, status, value, unit, missing, origin, manual_entry_id, definition_key, approximation, provenance)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001', 'volume', 'TREE', 't', 'd2c0000e-0000-0000-0000-000000000001', 'COMPUTED', 1, 'm3', '[]', 'MANUAL', 'd2c30000-0000-0000-0000-000000000001', 'K', false, '{}')$q$, '23514');
SELECT th.expect_value('D2C-06l', 'Arbre hors population : ligne sans valeur ni motif ; NON_EVALUABLE motivé', $q$WITH x AS (INSERT INTO inv.volume_calculated_value (organization_id, property_id, campaign_id, run_id, metric, scope_kind, tree_ref, status, reason_code, missing, approximation, provenance)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001', 'volume', 'TREE', 'small', 'OUT_OF_POPULATION', NULL, '[]', false, '{}'),
         ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001', 'volume_ha', 'TOTAL', NULL, 'NON_EVALUABLE', 'THRESHOLD_UNDECLARED', '["threshold"]', false, '{}') RETURNING 1)
  SELECT count(*)::text FROM x$q$, '2');
SELECT th.expect_error('D2C-06m', 'Valeur immuable', $q$UPDATE inv.volume_calculated_value SET value = 9 WHERE id = 'd2c50000-0000-0000-0000-000000000001'$q$, '42501');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('D2C-06n', 'B : aucune exécution, valeur ni saisie de A visible', $q$SELECT ((SELECT count(*) FROM inv.volume_calculation_run WHERE id::text LIKE 'd2c4%') + (SELECT count(*) FROM inv.volume_calculated_value WHERE id::text LIKE 'd2c5%')
                                                                                  + (SELECT count(*) FROM inv.volume_manual_entry WHERE id::text LIKE 'd2c3%'))::text$q$, '0');
SELECT th.expect_error('D2C-06o', 'B écrivant une valeur dans l''exécution de A : refus de la garde de portée', $q$INSERT INTO inv.volume_calculated_value (organization_id, property_id, campaign_id, run_id, metric, scope_kind, status, reason_code, missing, approximation, provenance)
  VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2c00000-0000-0000-0000-0000000000a1', 'd2c00009-0000-0000-0000-000000000001', 'd2c40000-0000-0000-0000-000000000001', 'volume', 'TOTAL', 'NON_EVALUABLE', 'X', '[]', false, '{}')$q$, '42501');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

------------------------------------------------------------------------------
-- D2C-99 — non-régression : mesures et calculs existants inchangés ; aucune méthode activée hors acte explicite
------------------------------------------------------------------------------
RESET ROLE;
SELECT th.expect_value('D2C-99a', 'Mesures d''arbres de test inchangées après choix, saisies et exécutions de cubage (changer de tarif ne modifie pas les relevés)',
  $q$SELECT (md5(string_agg(x::text, '|' ORDER BY x::text)) = (SELECT h FROM d2c_tree_hash))::text FROM inv.tree_measurement x WHERE x.id::text LIKE 'd2c%'$q$, 'true');
SELECT th.expect_value('D2C-99b', 'Inventaire, détails de mesure, résultats 4C et tarifs historiques (hors lignes d2c) : empreintes identiques avant / après',
  $q$SELECT count(*)::text FROM d2c_inv_hash h WHERE h.h <> CASE h.t
      WHEN 'tree_measurement' THEN (SELECT md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tree_measurement x WHERE x.id::text NOT LIKE 'd2c%')
      WHEN 'tree_measurement_detail' THEN (SELECT md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tree_measurement_detail x)
      WHEN 'computation_result' THEN (SELECT md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.computation_result x)
      ELSE (SELECT md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM ref.volume_tariff_version x) END$q$, '0');
SELECT th.expect_value('D2C-99c', 'Méthodes ACTIVE : uniquement celles activées explicitement par ce test (2), toutes synthétiques ou locales de test',
  $q$SELECT count(*) || '|' || string_agg(DISTINCT scientific_status, ',' ORDER BY scientific_status) FROM ref.volume_method_version WHERE status = 'ACTIVE'$q$, '2|PROVIDED_BY_MANAGER,SYNTHETIC_TEST_ONLY');

ROLLBACK;
