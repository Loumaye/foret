-- Étape 5D-D2c, lot F — rattachement placette → UG (R-05, option A ; migration 0040). Non spatial. Données SYNTHÉTIQUES
-- (préfixe d2cf…) ; tout le fichier s'exécute dans UNE transaction annulée (ROLLBACK).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

------------------------------------------------------------------------------
-- LFS-00 — structure après migration, compatibilité
------------------------------------------------------------------------------
SELECT th.expect_value('LFS-00a', 'Migration 0040 appliquée ; 0001 → 0039 inchangées (50 fichiers antérieurs)',
  $q$SELECT (SELECT count(*) FROM meta.schema_migration WHERE version = '0040_plot_management_unit_assignment' AND status = 'APPLIED') || '|' ||
            (SELECT count(*) FROM meta.schema_migration WHERE version < '0040')$q$, '1|50');
SELECT th.expect_value('LFS-00b', 'Nouvelle table : RLS activée et forcée, garde de portée, contrôle, audit, immuabilité ; ni modification ni suppression par l''application',
  $q$SELECT c.relrowsecurity::text || c.relforcerowsecurity::text || '|' ||
            (SELECT string_agg(t.tgname, ',' ORDER BY t.tgname COLLATE "C") FROM pg_trigger t WHERE t.tgrelid = c.oid AND NOT t.tgisinternal) || '|' ||
            has_table_privilege('foret_app', c.oid, 'UPDATE')::text || has_table_privilege('foret_app', c.oid, 'DELETE')::text
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'inv' AND c.relname = 'plot_management_unit_assignment'$q$,
  'truetrue|plot_management_unit_assignment_a_write_scope,plot_management_unit_assignment_audit,plot_management_unit_assignment_b_check,plot_management_unit_assignment_immutable|falsefalse');
SELECT th.expect_value('LFS-00c', 'Aucune fonction SECURITY DEFINER ; search_path fixé',
  $q$SELECT p.prosecdef::text || '|' || ('search_path=pg_catalog, pg_temp' = ANY (p.proconfig))::text FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'inv' AND p.proname = 'check_plot_management_unit_assignment'$q$, 'false|true');
SELECT th.expect_value('LFS-00d', 'inv.tree_measurement et inv.plot : définition identique à l''état 0035 (empreinte de D2C-00e) ; aucune décision chargée',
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
       WHERE n.nspname = 'inv' AND c.relname IN ('tree_measurement', 'plot')) s) || '|' || (SELECT count(*) FROM inv.plot_management_unit_assignment)$q$, '579e4ce97f4f2ed46a1ffb584e67af09|0');

CREATE TEMP TABLE lfs_plot_hash ON COMMIT DROP AS
  SELECT md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) AS h FROM inv.plot x;

------------------------------------------------------------------------------
-- Données de départ (synthétiques) : ORG_A (alice) — deux propriétés ; ORG_B (bob)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES
  ('d2cf0001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété D2c lot F (test synthétique)'),
  ('d2cf0001-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'Autre propriété D2c lot F (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES
  ('d2cf0002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'LF-P1'),
  ('d2cf0002-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a2', 'LF-P2');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('d2cf0003-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0002-0000-0000-0000-000000000001', 'UG-A'),
  ('d2cf0003-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0002-0000-0000-0000-000000000001', 'UG-B'),
  ('d2cf0003-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a2', 'd2cf0002-0000-0000-0000-000000000002', 'UG-X');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis) VALUES
  ('d2cf0004-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0003-0000-0000-0000-000000000001', 'd2cf0002-0000-0000-0000-000000000001', 1, 1, '2020-01-01', 'UG-A', 'document'),
  ('d2cf0004-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0003-0000-0000-0000-000000000002', 'd2cf0002-0000-0000-0000-000000000001', 1, 1, '2020-01-01', 'UG-B', 'document'),
  ('d2cf0004-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a2', 'd2cf0003-0000-0000-0000-000000000003', 'd2cf0002-0000-0000-0000-000000000002', 1, 1, '2020-01-01', 'UG-X', 'document');
INSERT INTO ref.inventory_protocol (id, organization_id, scope, code, label) VALUES
  ('d2cf0005-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2CF_PROTO', 'Protocole de test lot F');
UPDATE ref.inventory_protocol SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2cf"}' WHERE id = 'd2cf0005-0000-0000-0000-000000000001';
INSERT INTO ref.inventory_protocol_version (id, protocol_id, organization_id, scope, code, version, documentation_status, measurement_mode, sampling_method,
                                            dbh_class_scheme_id, height_measurement, slope_correction, area_fraction_semantics) VALUES
  ('d2cf0006-0000-0000-0000-000000000001', 'd2cf0005-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'D2CF_PROTO', 1, 'documented', 'individual_tree', 'fixed_area_plot', NULL, 'none', 'none', 'not_applicable');
UPDATE ref.inventory_protocol_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"d2cf"}' WHERE id = 'd2cf0006-0000-0000-0000-000000000001';
INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label) VALUES
  ('d2cf0007-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'D2CF_CAMP', 'Campagne de test lot F'),
  ('d2cf0007-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'D2CF_CAMP2', 'Autre campagne de test lot F');
INSERT INTO inv.import_batch (id, organization_id, property_id, campaign_id, source_description, parser_name, parser_version) VALUES
  ('d2cf0008-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'Lot de test F', 'test', '1');
INSERT INTO inv.stratum (id, organization_id, property_id, campaign_id, label_as_written) VALUES
  ('d2cf0009-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'Strate S1 (test)'),
  ('d2cf0009-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'Strate S2 (test)');
INSERT INTO inv.plot (id, organization_id, property_id, campaign_id) VALUES
  ('d2cf000a-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001'),
  ('d2cf000a-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001'),
  ('d2cf000a-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001'),
  ('d2cf000a-0000-0000-0000-000000000009', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000002');
-- P1 et P2 relevées dans la strate S1 ; P3 dans la strate S2.
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, stratum_id, protocol_version_id, protocol_basis, source_locator)
  SELECT ('d2cf000b-0000-0000-0000-00000000000' || k)::uuid, '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001',
         ('d2cf000a-0000-0000-0000-00000000000' || k)::uuid, 1, 'd2cf0008-0000-0000-0000-000000000001', CASE WHEN k < 3 THEN 'd2cf0009-0000-0000-0000-000000000001' ELSE 'd2cf0009-0000-0000-0000-000000000002' END::uuid,
         'd2cf0006-0000-0000-0000-000000000001', 'plot_sheet', 'Placette ' || k
    FROM generate_series(1, 3) k;

------------------------------------------------------------------------------
-- LFS-01 — décisions acceptées
------------------------------------------------------------------------------
INSERT INTO inv.plot_management_unit_assignment (id, organization_id, property_id, campaign_id, plot_id, management_unit_version_id, basis, map_suggestion_shown, reason) VALUES
  ('d2cf0010-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'd2cf000a-0000-0000-0000-000000000001',
   'd2cf0004-0000-0000-0000-000000000001', 'PLOT_DECISION', true, 'Placette 1 dans l''UG A selon le plan de la fiche (test)');
SELECT th.expect_value('LFS-01a', 'Décision par placette : UG, base, suggestion de carte tracée (sans effet), auteur posé par la base',
  $q$SELECT c.management_unit_version_id || '|' || c.basis || '|' || c.map_suggestion_shown || '|' || (c.decided_by IS NOT NULL) FROM inv.plot_management_unit_assignment_current c WHERE c.plot_id = 'd2cf000a-0000-0000-0000-000000000001'$q$,
  'd2cf0004-0000-0000-0000-000000000001|PLOT_DECISION|true|true');
INSERT INTO inv.plot_management_unit_assignment (id, organization_id, property_id, campaign_id, plot_id, management_unit_version_id, basis, stratum_id, reason) VALUES
  ('d2cf0010-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'd2cf000a-0000-0000-0000-000000000002',
   'd2cf0004-0000-0000-0000-000000000002', 'STRATUM_BULK', 'd2cf0009-0000-0000-0000-000000000001', 'Strate S1 rattachée à l''UG B (test)');
SELECT th.expect_value('LFS-01b', 'Application à une strate : une décision PAR placette, strate citée',
  $q$SELECT basis || '|' || stratum_id FROM inv.plot_management_unit_assignment WHERE id = 'd2cf0010-0000-0000-0000-000000000002'$q$, 'STRATUM_BULK|d2cf0009-0000-0000-0000-000000000001');

------------------------------------------------------------------------------
-- LFS-02 — refus
------------------------------------------------------------------------------
SELECT th.expect_error('LFS-02a', 'Deuxième décision en vigueur pour la même placette refusée (remplacement explicite exigé)',
  $q$INSERT INTO inv.plot_management_unit_assignment (organization_id, property_id, campaign_id, plot_id, management_unit_version_id, basis, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'd2cf000a-0000-0000-0000-000000000001', 'd2cf0004-0000-0000-0000-000000000002', 'PLOT_DECISION', 'x')$q$, '23514');
SELECT th.expect_error('LFS-02b', 'Application par strate à une placette hors de la strate refusée',
  $q$INSERT INTO inv.plot_management_unit_assignment (organization_id, property_id, campaign_id, plot_id, management_unit_version_id, basis, stratum_id, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'd2cf000a-0000-0000-0000-000000000003', 'd2cf0004-0000-0000-0000-000000000002', 'STRATUM_BULK', 'd2cf0009-0000-0000-0000-000000000001', 'x')$q$, '23514');
SELECT th.expect_error('LFS-02c', 'Application par strate sans strate refusée',
  $q$INSERT INTO inv.plot_management_unit_assignment (organization_id, property_id, campaign_id, plot_id, management_unit_version_id, basis, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'd2cf000a-0000-0000-0000-000000000003', 'd2cf0004-0000-0000-0000-000000000002', 'STRATUM_BULK', 'x')$q$, '23514');
SELECT th.expect_error('LFS-02d', 'Version d''UG d''une autre propriété refusée',
  $q$INSERT INTO inv.plot_management_unit_assignment (organization_id, property_id, campaign_id, plot_id, management_unit_version_id, basis, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'd2cf000a-0000-0000-0000-000000000003', 'd2cf0004-0000-0000-0000-000000000003', 'PLOT_DECISION', 'x')$q$, '23514');
SELECT th.expect_error('LFS-02e', 'Décision sans motif refusée',
  $q$INSERT INTO inv.plot_management_unit_assignment (organization_id, property_id, campaign_id, plot_id, management_unit_version_id, basis, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'd2cf000a-0000-0000-0000-000000000003', 'd2cf0004-0000-0000-0000-000000000002', 'PLOT_DECISION', '  ')$q$, '23514');
SELECT th.expect_error('LFS-02f', 'Placette d''une autre campagne que celle citée refusée',
  $q$INSERT INTO inv.plot_management_unit_assignment (organization_id, property_id, campaign_id, plot_id, management_unit_version_id, basis, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'd2cf000a-0000-0000-0000-000000000009', 'd2cf0004-0000-0000-0000-000000000002', 'PLOT_DECISION', 'x')$q$, '23503');
SELECT th.expect_error('LFS-02g', 'Décision par placette citant une strate refusée (base incohérente)',
  $q$INSERT INTO inv.plot_management_unit_assignment (organization_id, property_id, campaign_id, plot_id, management_unit_version_id, basis, stratum_id, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'd2cf000a-0000-0000-0000-000000000003', 'd2cf0004-0000-0000-0000-000000000002', 'PLOT_DECISION', 'd2cf0009-0000-0000-0000-000000000002', 'x')$q$, '23514');

------------------------------------------------------------------------------
-- LFS-03 — corrections et immuabilité
------------------------------------------------------------------------------
INSERT INTO inv.plot_management_unit_assignment (id, organization_id, property_id, campaign_id, plot_id, management_unit_version_id, basis, reason, supersedes_id) VALUES
  ('d2cf0011-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'd2cf000a-0000-0000-0000-000000000001',
   'd2cf0004-0000-0000-0000-000000000002', 'PLOT_DECISION', 'Correction : la placette 1 est en fait dans l''UG B (test)', 'd2cf0010-0000-0000-0000-000000000001');
SELECT th.expect_value('LFS-03a', 'Correction : nouvelle décision en vigueur, ancienne conservée',
  $q$SELECT (SELECT management_unit_version_id::text FROM inv.plot_management_unit_assignment_current WHERE plot_id = 'd2cf000a-0000-0000-0000-000000000001') || '|' ||
            (SELECT count(*) FROM inv.plot_management_unit_assignment WHERE plot_id = 'd2cf000a-0000-0000-0000-000000000001')$q$, 'd2cf0004-0000-0000-0000-000000000002|2');
SELECT th.expect_error('LFS-03b', 'Remplacement d''une décision d''une autre placette refusé',
  $q$INSERT INTO inv.plot_management_unit_assignment (organization_id, property_id, campaign_id, plot_id, management_unit_version_id, basis, reason, supersedes_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'd2cf000a-0000-0000-0000-000000000003', 'd2cf0004-0000-0000-0000-000000000001', 'PLOT_DECISION', 'x', 'd2cf0010-0000-0000-0000-000000000002')$q$, '23514');
SELECT th.expect_error('LFS-03c', 'Modification refusée (immuable)',
  $q$UPDATE inv.plot_management_unit_assignment SET reason = 'x' WHERE id = 'd2cf0011-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('LFS-03d', 'Suppression refusée (immuable)',
  $q$DELETE FROM inv.plot_management_unit_assignment WHERE id = 'd2cf0011-0000-0000-0000-000000000001'$q$, '42501');

------------------------------------------------------------------------------
-- LFS-04 — cloisonnement des organisations
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('LFS-04a', 'Organisation B : ne voit aucune décision de A', $q$SELECT (SELECT count(*) FROM inv.plot_management_unit_assignment) + (SELECT count(*) FROM inv.plot_management_unit_assignment_current)$q$, '0');
SELECT th.expect_error('LFS-04b', 'Organisation B : décision sur une propriété de A refusée par la garde de portée',
  $q$INSERT INTO inv.plot_management_unit_assignment (organization_id, property_id, campaign_id, plot_id, management_unit_version_id, basis, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf0001-0000-0000-0000-0000000000a1', 'd2cf0007-0000-0000-0000-000000000001', 'd2cf000a-0000-0000-0000-000000000003', 'd2cf0004-0000-0000-0000-000000000001', 'PLOT_DECISION', 'x')$q$, '42501');
RESET ROLE;

------------------------------------------------------------------------------
-- LFS-05 — non-régression
------------------------------------------------------------------------------
SELECT th.expect_value('LFS-05a', 'Placettes existantes inchangées (hors placettes d2cf de ce fichier)',
  $q$SELECT (md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) = (SELECT h FROM lfs_plot_hash))::text FROM inv.plot x WHERE x.id::text NOT LIKE 'd2cf%'$q$, 'true');

ROLLBACK;
