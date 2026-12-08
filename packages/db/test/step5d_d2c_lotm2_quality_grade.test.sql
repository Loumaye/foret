-- Étape 5D-D2c, lot M2 — échelle de qualité déclarée par campagne et note de qualité par arbre (migration 0043). Non spatial.
-- Données SYNTHÉTIQUES (préfixe a2a2…) ; tout le fichier s'exécute dans UNE transaction annulée (ROLLBACK).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

SELECT th.expect_value('LM2S-00a', 'Migration 0043 appliquée ; 0001 → 0042 inchangées (53 fichiers antérieurs)',
  $q$SELECT (SELECT count(*) FROM meta.schema_migration WHERE version = '0043_quality_scale_tree_grade' AND status = 'APPLIED') || '|' ||
            (SELECT count(*) FROM meta.schema_migration WHERE version < '0043')$q$, '1|53');
SELECT th.expect_value('LM2S-00b', 'Deux nouvelles tables : RLS activée et forcée, garde de portée, contrôle, audit, immuabilité ; ni modification ni suppression par l''application ; aucune SECURITY DEFINER',
  $q$SELECT string_agg(c.relname || ':' || c.relrowsecurity::text || c.relforcerowsecurity::text || ':' ||
            (SELECT string_agg(replace(t.tgname, c.relname, '*'), ',' ORDER BY t.tgname COLLATE "C") FROM pg_trigger t WHERE t.tgrelid = c.oid AND NOT t.tgisinternal) || ':' ||
            has_table_privilege('foret_app', c.oid, 'UPDATE')::text || has_table_privilege('foret_app', c.oid, 'DELETE')::text || ':' ||
            (SELECT p.prosecdef::text || ('search_path=pg_catalog, pg_temp' = ANY (p.proconfig))::text FROM pg_proc p JOIN pg_namespace pn ON pn.oid = p.pronamespace WHERE pn.nspname = 'inv' AND p.proname = 'check_' || c.relname),
            ' ' ORDER BY c.relname)
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'inv' AND c.relname IN ('campaign_quality_scale', 'tree_quality_grade')$q$,
  'campaign_quality_scale:truetrue:*_a_write_scope,*_audit,*_b_check,*_immutable:falsefalse:falsetrue tree_quality_grade:truetrue:*_a_write_scope,*_audit,*_b_check,*_immutable:falsefalse:falsetrue');

SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('a2a20001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété M2 (test synthétique)');
INSERT INTO ref.inventory_protocol (id, organization_id, scope, code, label) VALUES
  ('a2a20002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'M2_PROTO', 'Protocole de test M2 (compas, plein)');
UPDATE ref.inventory_protocol SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"m2"}' WHERE id = 'a2a20002-0000-0000-0000-000000000001';
INSERT INTO ref.inventory_protocol_version (id, protocol_id, organization_id, scope, code, version, documentation_status, measurement_mode, sampling_method,
                                            dbh_class_scheme_id, height_measurement, slope_correction, area_fraction_semantics) VALUES
  ('a2a20003-0000-0000-0000-000000000001', 'a2a20002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'M2_PROTO', 1, 'documented', 'individual_tree', 'full_census', NULL, 'all_trees', 'none', 'not_applicable');
UPDATE ref.inventory_protocol_version SET status = 'ACTIVE', source_ref = '{"kind":"fixture_synthetic","ref":"m2"}' WHERE id = 'a2a20003-0000-0000-0000-000000000001';
INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label) VALUES
  ('a2a20006-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'M2_MARTELAGE', 'Martelage de test M2'),
  ('a2a20006-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'M2_AUTRE', 'Autre campagne de test M2');
INSERT INTO inv.import_batch (id, organization_id, property_id, campaign_id, source_description, parser_name, parser_version) VALUES
  ('a2a20007-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'Martelage M2', 'test', '1'),
  ('a2a20007-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002', 'Autre M2', 'test', '1');
INSERT INTO inv.species_label (id, organization_id, label_as_written) VALUES ('a2a20008-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'Chêne (test M2)');
INSERT INTO inv.plot (id, organization_id, property_id, campaign_id) VALUES
  ('a2a20009-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001'),
  ('a2a20009-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002');
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator) VALUES
  ('a2a2000a-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'a2a20009-0000-0000-0000-000000000001', 1, 'a2a20007-0000-0000-0000-000000000001', 'a2a20003-0000-0000-0000-000000000001', 'plot_sheet', 'Martelage (test)'),
  ('a2a2000a-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002', 'a2a20009-0000-0000-0000-000000000002', 1, 'a2a20007-0000-0000-0000-000000000002', 'a2a20003-0000-0000-0000-000000000001', 'plot_sheet', 'Autre (test)');
-- T1, T2 : arbres martelés de la campagne M2_MARTELAGE ; T3 : arbre d'une autre campagne. T1 porte une qualité « telle qu'écrite ».
INSERT INTO inv.tree_measurement (id, organization_id, property_id, plot_revision_id, species_label_id, dbh_cm, dbh_measure_height_m, total_height_m, quality_as_written, extra_variables, source_locator) VALUES
  ('a2a2000b-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a2000a-0000-0000-0000-000000000001', 'a2a20008-0000-0000-0000-000000000001', 40, NULL, NULL, 'b', '{}', 'T1'),
  ('a2a2000b-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a2000a-0000-0000-0000-000000000001', 'a2a20008-0000-0000-0000-000000000001', 35, NULL, NULL, NULL, '{}', 'T2'),
  ('a2a2000b-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a2000a-0000-0000-0000-000000000002', 'a2a20008-0000-0000-0000-000000000001', 30, NULL, NULL, NULL, '{}', 'T3');
RESET ROLE;
CREATE TEMP TABLE lm2_tree_hash ON COMMIT DROP AS
  SELECT md5(string_agg(x::text, '|' ORDER BY x::text)) AS h FROM inv.tree_measurement x WHERE x.id::text LIKE 'a2a2%';
SET LOCAL ROLE foret_app;

-- 1. Échelle déclarée par le gestionnaire (celle de François : A, B, BC, C, D, E).
INSERT INTO inv.campaign_quality_scale (id, organization_id, property_id, campaign_id, scale_name, grades, reason) VALUES
  ('a2a20010-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'Échelle du gestionnaire (test)',
   '[{"code":"A","label":"Qualité A"},{"code":"B","label":"Qualité B"},{"code":"BC","label":"Qualité BC"},{"code":"C","label":"Qualité C"},{"code":"D","label":"Qualité D"},{"code":"E","label":"Qualité E"}]', 'Échelle de test');
SELECT th.expect_value('LM2S-01a', 'Échelle déclarée : enregistrée telle quelle (ordre conservé), auteur et date posés par la base',
  $q$SELECT scale_name || '|' || (SELECT string_agg(g ->> 'code', ',' ORDER BY o) FROM jsonb_array_elements(grades) WITH ORDINALITY AS e(g, o)) || '|' || (declared_by IS NOT NULL)
       FROM inv.campaign_quality_scale_current WHERE campaign_id = 'a2a20006-0000-0000-0000-000000000001'$q$, 'Échelle du gestionnaire (test)|A,B,BC,C,D,E|true');
SELECT th.expect_error('LM2S-02a', 'Échelle vide refusée',
  $q$INSERT INTO inv.campaign_quality_scale (organization_id, property_id, campaign_id, scale_name, grades, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002', 'x', '[]', 'x')$q$, '23514');
SELECT th.expect_error('LM2S-02b', 'Code entouré d''espaces refusé (jamais rogné)',
  $q$INSERT INTO inv.campaign_quality_scale (organization_id, property_id, campaign_id, scale_name, grades, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002', 'x', '[{"code":" A","label":"a"}]', 'x')$q$, '23514');
SELECT th.expect_error('LM2S-02c', 'Code en double refusé',
  $q$INSERT INTO inv.campaign_quality_scale (organization_id, property_id, campaign_id, scale_name, grades, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002', 'x', '[{"code":"A","label":"a"},{"code":"A","label":"b"}]', 'x')$q$, '23514');
SELECT th.expect_error('LM2S-02d', 'Code réservé « non notée » refusé',
  $q$INSERT INTO inv.campaign_quality_scale (organization_id, property_id, campaign_id, scale_name, grades, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002', 'x', '[{"code":"non notée","label":"a"}]', 'x')$q$, '23514');
SELECT th.expect_error('LM2S-02e', 'Libellé vide refusé',
  $q$INSERT INTO inv.campaign_quality_scale (organization_id, property_id, campaign_id, scale_name, grades, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002', 'x', '[{"code":"A","label":"  "}]', 'x')$q$, '23514');
SELECT th.expect_error('LM2S-02f', 'Note qui n''est pas exactement {code, libellé} refusée (champ en plus, valeur non textuelle, élément non objet)',
  $q$INSERT INTO inv.campaign_quality_scale (organization_id, property_id, campaign_id, scale_name, grades, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002', 'x', '[{"code":"A","label":"a","prix":10}]', 'x')$q$, '23514');
SELECT th.expect_error('LM2S-02g', 'Code numérique refusé',
  $q$INSERT INTO inv.campaign_quality_scale (organization_id, property_id, campaign_id, scale_name, grades, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002', 'x', '[{"code":1,"label":"a"}]', 'x')$q$, '23514');
SELECT th.expect_error('LM2S-02h', 'Élément non objet refusé',
  $q$INSERT INTO inv.campaign_quality_scale (organization_id, property_id, campaign_id, scale_name, grades, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002', 'x', '["A"]', 'x')$q$, '23514');
SELECT th.expect_error('LM2S-02i', 'Deuxième échelle en vigueur pour la même campagne refusée (remplacement explicite exigé)',
  $q$INSERT INTO inv.campaign_quality_scale (organization_id, property_id, campaign_id, scale_name, grades, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'x', '[{"code":"A","label":"a"}]', 'x')$q$, '23514');
SELECT th.expect_error('LM2S-02j', 'Échelle sans motif refusée',
  $q$INSERT INTO inv.campaign_quality_scale (organization_id, property_id, campaign_id, scale_name, grades, reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002', 'x', '[{"code":"A","label":"a"}]', ' ')$q$, '23514');
INSERT INTO inv.campaign_quality_scale (id, organization_id, property_id, campaign_id, scale_name, grades, reason) VALUES
  ('a2a20010-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002', 'Autre échelle (test)', '[{"code":"1","label":"Un"}]', 'Test');

-- 2. Notes par arbre.
INSERT INTO inv.tree_quality_grade (id, organization_id, property_id, campaign_id, tree_measurement_id, scale_id, grade_code) VALUES
  ('a2a20020-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'a2a2000b-0000-0000-0000-000000000001', 'a2a20010-0000-0000-0000-000000000001', 'BC');
SELECT th.expect_value('LM2S-03a', 'Note BC de l''échelle déclarée : enregistrée, auteur posé par la base ; qualité « telle qu''écrite » (b) jamais lue ni modifiée',
  $q$SELECT g.grade_code || '|' || (g.graded_by IS NOT NULL) || '|' || t.quality_as_written FROM inv.tree_quality_grade_current g JOIN inv.tree_measurement t ON t.id = g.tree_measurement_id WHERE g.tree_measurement_id = 'a2a2000b-0000-0000-0000-000000000001'$q$, 'BC|true|b');
SELECT th.expect_error('LM2S-03b', 'Note « bc » refusée (casse différente : aucun rapprochement)',
  $q$INSERT INTO inv.tree_quality_grade (organization_id, property_id, campaign_id, tree_measurement_id, scale_id, grade_code) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'a2a2000b-0000-0000-0000-000000000002', 'a2a20010-0000-0000-0000-000000000001', 'bc')$q$, '23514');
SELECT th.expect_error('LM2S-03c', 'Note absente de l''échelle (F) refusée',
  $q$INSERT INTO inv.tree_quality_grade (organization_id, property_id, campaign_id, tree_measurement_id, scale_id, grade_code) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'a2a2000b-0000-0000-0000-000000000002', 'a2a20010-0000-0000-0000-000000000001', 'F')$q$, '23514');
SELECT th.expect_error('LM2S-03d', 'Arbre d''une autre campagne refusé',
  $q$INSERT INTO inv.tree_quality_grade (organization_id, property_id, campaign_id, tree_measurement_id, scale_id, grade_code) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'a2a2000b-0000-0000-0000-000000000003', 'a2a20010-0000-0000-0000-000000000001', 'A')$q$, '23514');
SELECT th.expect_error('LM2S-03e', 'Échelle d''une autre campagne refusée',
  $q$INSERT INTO inv.tree_quality_grade (organization_id, property_id, campaign_id, tree_measurement_id, scale_id, grade_code) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'a2a2000b-0000-0000-0000-000000000002', 'a2a20010-0000-0000-0000-000000000002', '1')$q$, '23514');
SELECT th.expect_error('LM2S-03f', 'Deuxième note en vigueur pour le même arbre refusée (remplacement explicite exigé)',
  $q$INSERT INTO inv.tree_quality_grade (organization_id, property_id, campaign_id, tree_measurement_id, scale_id, grade_code) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'a2a2000b-0000-0000-0000-000000000001', 'a2a20010-0000-0000-0000-000000000001', 'A')$q$, '23514');
INSERT INTO inv.tree_quality_grade (id, organization_id, property_id, campaign_id, tree_measurement_id, scale_id, grade_code, note, supersedes_id) VALUES
  ('a2a20020-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'a2a2000b-0000-0000-0000-000000000001', 'a2a20010-0000-0000-0000-000000000001', 'B', 'Revu au martelage (test)', 'a2a20020-0000-0000-0000-000000000001');
SELECT th.expect_value('LM2S-04a', 'Correction de note : nouvelle note en vigueur, ancienne conservée',
  $q$SELECT (SELECT grade_code FROM inv.tree_quality_grade_current WHERE tree_measurement_id = 'a2a2000b-0000-0000-0000-000000000001') || '|' ||
            (SELECT count(*) FROM inv.tree_quality_grade WHERE tree_measurement_id = 'a2a2000b-0000-0000-0000-000000000001')$q$, 'B|2');
SELECT th.expect_error('LM2S-04b', 'Remplacement de la note d''un autre arbre refusé',
  $q$INSERT INTO inv.tree_quality_grade (organization_id, property_id, campaign_id, tree_measurement_id, scale_id, grade_code, supersedes_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'a2a2000b-0000-0000-0000-000000000002', 'a2a20010-0000-0000-0000-000000000001', 'A', 'a2a20020-0000-0000-0000-000000000002')$q$, '23514');

-- 3. Correction de l'échelle : les notes déjà données restent rattachées à l'ancienne échelle (jamais converties).
INSERT INTO inv.campaign_quality_scale (id, organization_id, property_id, campaign_id, scale_name, grades, reason, supersedes_id) VALUES
  ('a2a20010-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'Échelle du gestionnaire v2 (test)',
   '[{"code":"A","label":"Qualité A"},{"code":"B","label":"Qualité B"}]', 'Correction (test)', 'a2a20010-0000-0000-0000-000000000001');
SELECT th.expect_value('LM2S-05a', 'Échelle remplacée : nouvelle en vigueur ; la note de T1 reste rattachée à l''ancienne échelle, sans conversion',
  $q$SELECT (SELECT scale_name FROM inv.campaign_quality_scale_current WHERE campaign_id = 'a2a20006-0000-0000-0000-000000000001') || '|' ||
            (SELECT scale_id::text || ':' || grade_code FROM inv.tree_quality_grade_current WHERE tree_measurement_id = 'a2a2000b-0000-0000-0000-000000000001')$q$,
  'Échelle du gestionnaire v2 (test)|a2a20010-0000-0000-0000-000000000001:B');
SELECT th.expect_error('LM2S-05b', 'Nouvelle note selon l''échelle remplacée refusée',
  $q$INSERT INTO inv.tree_quality_grade (organization_id, property_id, campaign_id, tree_measurement_id, scale_id, grade_code) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'a2a2000b-0000-0000-0000-000000000002', 'a2a20010-0000-0000-0000-000000000001', 'A')$q$, '23514');
INSERT INTO inv.tree_quality_grade (organization_id, property_id, campaign_id, tree_measurement_id, scale_id, grade_code) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'a2a2000b-0000-0000-0000-000000000002', 'a2a20010-0000-0000-0000-000000000003', 'A');
SELECT th.expect_value('LM2S-05c', 'Note selon l''échelle en vigueur acceptée', $q$SELECT grade_code FROM inv.tree_quality_grade_current WHERE tree_measurement_id = 'a2a2000b-0000-0000-0000-000000000002'$q$, 'A');
SELECT th.expect_error('LM2S-05d', 'Remplacement de l''échelle d''une autre campagne refusé',
  $q$INSERT INTO inv.campaign_quality_scale (organization_id, property_id, campaign_id, scale_name, grades, reason, supersedes_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000002', 'x', '[{"code":"A","label":"a"}]', 'x', 'a2a20010-0000-0000-0000-000000000003')$q$, '23514');

-- 4. Immuabilité, auteur, cloisonnement, arbres inchangés.
SELECT th.expect_error('LM2S-06a', 'Échelle : modification refusée (immuable)', $q$UPDATE inv.campaign_quality_scale SET scale_name = 'x' WHERE id = 'a2a20010-0000-0000-0000-000000000003'$q$, '42501');
SELECT th.expect_error('LM2S-06b', 'Note : suppression refusée (immuable)', $q$DELETE FROM inv.tree_quality_grade WHERE id = 'a2a20020-0000-0000-0000-000000000002'$q$, '42501');
SELECT th.expect_value('LM2S-06c', 'Auteur de la note et de l''échelle : l''utilisateur connecté, posé par la base',
  $q$SELECT ((SELECT graded_by FROM inv.tree_quality_grade WHERE id = 'a2a20020-0000-0000-0000-000000000002') = app.current_user_id())::text || '|' ||
            ((SELECT declared_by FROM inv.campaign_quality_scale WHERE id = 'a2a20010-0000-0000-0000-000000000003') = app.current_user_id())::text$q$, 'true|true');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('LM2S-07a', 'Organisation B : ne voit ni échelle ni note de A', $q$SELECT (SELECT count(*) FROM inv.campaign_quality_scale) || '|' || (SELECT count(*) FROM inv.tree_quality_grade)$q$, '0|0');
SELECT th.expect_error('LM2S-07b', 'Organisation B : échelle sur une campagne de A refusée par la garde de portée',
  $q$INSERT INTO inv.campaign_quality_scale (organization_id, property_id, campaign_id, scale_name, grades, reason, supersedes_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'a2a20001-0000-0000-0000-0000000000a1', 'a2a20006-0000-0000-0000-000000000001', 'x', '[{"code":"A","label":"a"}]', 'x', 'a2a20010-0000-0000-0000-000000000003')$q$, '42501');
RESET ROLE;
SELECT th.expect_value('LM2S-08a', 'Arbres (dont la qualité telle qu''écrite) inchangés par les échelles et les notes',
  $q$SELECT (SELECT md5(string_agg(x::text, '|' ORDER BY x::text)) FROM inv.tree_measurement x WHERE x.id::text LIKE 'a2a2%') = (SELECT h FROM lm2_tree_hash)$q$, 'true');

ROLLBACK;
