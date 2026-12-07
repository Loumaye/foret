-- Étape 5D-D2c, lot F2 — validation explicite de la surface d'une version d'UG (migration 0041). Non spatial. Données SYNTHÉTIQUES
-- (préfixe d2cf2…) ; tout le fichier s'exécute dans UNE transaction annulée (ROLLBACK).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

SELECT th.expect_value('LF2S-00a', 'Migration 0041 appliquée ; 0001 → 0040 inchangées (51 fichiers antérieurs)',
  $q$SELECT (SELECT count(*) FROM meta.schema_migration WHERE version = '0041_management_unit_area_validation' AND status = 'APPLIED') || '|' ||
            (SELECT count(*) FROM meta.schema_migration WHERE version < '0041')$q$, '1|51');
SELECT th.expect_value('LF2S-00b', 'Nouvelle table : RLS activée et forcée, garde de portée, contrôle, audit, immuabilité ; ni modification ni suppression par l''application ; aucune SECURITY DEFINER',
  $q$SELECT c.relrowsecurity::text || c.relforcerowsecurity::text || '|' ||
            (SELECT string_agg(t.tgname, ',' ORDER BY t.tgname COLLATE "C") FROM pg_trigger t WHERE t.tgrelid = c.oid AND NOT t.tgisinternal) || '|' ||
            has_table_privilege('foret_app', c.oid, 'UPDATE')::text || has_table_privilege('foret_app', c.oid, 'DELETE')::text || '|' ||
            (SELECT p.prosecdef::text || ('search_path=pg_catalog, pg_temp' = ANY (p.proconfig))::text FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'inv' AND p.proname = 'check_management_unit_area_validation')
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'inv' AND c.relname = 'management_unit_area_validation'$q$,
  'truetrue|management_unit_area_validation_a_write_scope,management_unit_area_validation_audit,management_unit_area_validation_b_check,management_unit_area_validation_immutable|falsefalse|falsetrue');

SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES
  ('d2cf2001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété F2 (test synthétique)'),
  ('d2cf2001-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'Autre propriété F2 (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES
  ('d2cf2002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'F2-P1'),
  ('d2cf2002-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a2', 'F2-P2');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('d2cf2003-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'd2cf2002-0000-0000-0000-000000000001', 'UG-A'),
  ('d2cf2003-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'd2cf2002-0000-0000-0000-000000000001', 'UG-SANS'),
  ('d2cf2003-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a2', 'd2cf2002-0000-0000-0000-000000000002', 'UG-X');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, area_declared_ha, basis) VALUES
  ('d2cf2004-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'd2cf2003-0000-0000-0000-000000000001', 'd2cf2002-0000-0000-0000-000000000001', 1, 1, '2020-01-01', 'UG-A', 12.5, 'document'),
  ('d2cf2004-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'd2cf2003-0000-0000-0000-000000000002', 'd2cf2002-0000-0000-0000-000000000001', 1, 1, '2020-01-01', 'UG-SANS', NULL, 'document'),
  ('d2cf2004-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a2', 'd2cf2003-0000-0000-0000-000000000003', 'd2cf2002-0000-0000-0000-000000000002', 1, 1, '2020-01-01', 'UG-X', 3, 'document');

INSERT INTO inv.management_unit_area_validation (id, organization_id, property_id, management_unit_version_id, validated_area_ha, area_origin, reason) VALUES
  ('d2cf2010-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'd2cf2004-0000-0000-0000-000000000001', 12.5, 'DECLARED_IN_VERSION', 'Surface du PSG validée (test)');
SELECT th.expect_value('LF2S-01a', 'Surface déclarée de la version validée explicitement : enregistrée, auteur posé par la base',
  $q$SELECT validated_area_ha || '|' || area_origin || '|' || (validated_by IS NOT NULL) FROM inv.management_unit_area_validation_current WHERE management_unit_version_id = 'd2cf2004-0000-0000-0000-000000000001'$q$, '12.5|DECLARED_IN_VERSION|true');
SELECT th.expect_error('LF2S-02a', '« Surface déclarée » différente de la surface déclarée de la version refusée',
  $q$INSERT INTO inv.management_unit_area_validation (organization_id, property_id, management_unit_version_id, validated_area_ha, area_origin, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a2', 'd2cf2004-0000-0000-0000-000000000003', 4, 'DECLARED_IN_VERSION', 'x')$q$, '23514');
SELECT th.expect_error('LF2S-02b', '« Surface déclarée » pour une version sans surface déclarée refusée (aucune surface supposée)',
  $q$INSERT INTO inv.management_unit_area_validation (organization_id, property_id, management_unit_version_id, validated_area_ha, area_origin, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'd2cf2004-0000-0000-0000-000000000002', 5, 'DECLARED_IN_VERSION', 'x')$q$, '23514');
SELECT th.expect_error('LF2S-02c', 'Autre surface sans source écrite refusée',
  $q$INSERT INTO inv.management_unit_area_validation (organization_id, property_id, management_unit_version_id, validated_area_ha, area_origin, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'd2cf2004-0000-0000-0000-000000000002', 5, 'OTHER_SOURCE', 'x')$q$, '23514');
INSERT INTO inv.management_unit_area_validation (organization_id, property_id, management_unit_version_id, validated_area_ha, area_origin, source_note, reason) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'd2cf2004-0000-0000-0000-000000000002', 5, 'OTHER_SOURCE', 'Relevé GPS du 12/03 (test)', 'Surface mesurée (test)');
SELECT th.expect_value('LF2S-01b', 'Autre surface avec sa source écrite : acceptée', $q$SELECT validated_area_ha::text FROM inv.management_unit_area_validation_current WHERE management_unit_version_id = 'd2cf2004-0000-0000-0000-000000000002'$q$, '5');
SELECT th.expect_error('LF2S-02d', 'Deuxième validation en vigueur pour la même UG refusée (remplacement explicite exigé)',
  $q$INSERT INTO inv.management_unit_area_validation (organization_id, property_id, management_unit_version_id, validated_area_ha, area_origin, source_note, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'd2cf2004-0000-0000-0000-000000000001', 12, 'OTHER_SOURCE', 'x', 'x')$q$, '23514');
SELECT th.expect_error('LF2S-02e', 'UG d''une autre propriété refusée',
  $q$INSERT INTO inv.management_unit_area_validation (organization_id, property_id, management_unit_version_id, validated_area_ha, area_origin, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'd2cf2004-0000-0000-0000-000000000003', 3, 'DECLARED_IN_VERSION', 'x')$q$, '23514');
SELECT th.expect_error('LF2S-02f', 'Surface nulle refusée',
  $q$INSERT INTO inv.management_unit_area_validation (organization_id, property_id, management_unit_version_id, validated_area_ha, area_origin, source_note, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a2', 'd2cf2004-0000-0000-0000-000000000003', 0, 'OTHER_SOURCE', 'x', 'x')$q$, '23514');
INSERT INTO inv.management_unit_area_validation (id, organization_id, property_id, management_unit_version_id, validated_area_ha, area_origin, source_note, reason, supersedes_id) VALUES
  ('d2cf2011-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'd2cf2004-0000-0000-0000-000000000001', 12.1, 'OTHER_SOURCE', 'Levé de géomètre (test)', 'Correction de surface (test)', 'd2cf2010-0000-0000-0000-000000000001');
SELECT th.expect_value('LF2S-03a', 'Correction : nouvelle surface en vigueur, ancienne conservée',
  $q$SELECT (SELECT validated_area_ha::text FROM inv.management_unit_area_validation_current WHERE management_unit_version_id = 'd2cf2004-0000-0000-0000-000000000001') || '|' ||
            (SELECT count(*) FROM inv.management_unit_area_validation WHERE management_unit_version_id = 'd2cf2004-0000-0000-0000-000000000001')$q$, '12.1|2');
SELECT th.expect_error('LF2S-03b', 'Remplacement d''une validation d''une autre UG refusé',
  $q$INSERT INTO inv.management_unit_area_validation (organization_id, property_id, management_unit_version_id, validated_area_ha, area_origin, source_note, reason, supersedes_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'd2cf2004-0000-0000-0000-000000000002', 6, 'OTHER_SOURCE', 'x', 'x', 'd2cf2011-0000-0000-0000-000000000001')$q$, '23514');
SELECT th.expect_error('LF2S-03c', 'Modification refusée (immuable)', $q$UPDATE inv.management_unit_area_validation SET validated_area_ha = 99 WHERE id = 'd2cf2011-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('LF2S-03d', 'Suppression refusée (immuable)', $q$DELETE FROM inv.management_unit_area_validation WHERE id = 'd2cf2011-0000-0000-0000-000000000001'$q$, '42501');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('LF2S-04a', 'Organisation B : ne voit aucune validation de A', $q$SELECT count(*) FROM inv.management_unit_area_validation$q$, '0');
SELECT th.expect_error('LF2S-04b', 'Organisation B : validation sur une propriété de A refusée par la garde de portée',
  $q$INSERT INTO inv.management_unit_area_validation (organization_id, property_id, management_unit_version_id, validated_area_ha, area_origin, source_note, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2cf2001-0000-0000-0000-0000000000a1', 'd2cf2004-0000-0000-0000-000000000002', 6, 'OTHER_SOURCE', 'x', 'x')$q$, '42501');
RESET ROLE;

ROLLBACK;
