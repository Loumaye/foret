-- Étape 5D-D2c, lot H — origine déclarée d'un barème personnel du gestionnaire (migration 0042). Non spatial. Données SYNTHÉTIQUES
-- (préfixe d2c8…, barèmes FICTIFS, jamais un tarif réel) ; tout le fichier s'exécute dans UNE transaction annulée (ROLLBACK).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

SELECT th.expect_value('LHS-00a', 'Migration 0042 appliquée ; 0001 → 0041 inchangées (52 fichiers antérieurs)',
  $q$SELECT (SELECT count(*) FROM meta.schema_migration WHERE version = '0042_volume_method_origin' AND status = 'APPLIED') || '|' ||
            (SELECT count(*) FROM meta.schema_migration WHERE version < '0042')$q$, '1|52');
SELECT th.expect_value('LHS-00b', 'Nouvelle table : RLS activée et forcée, contrôle, audit, immuabilité ; ni modification ni suppression par l''application ; déclencheur ajouté sur les versions de méthode ; aucune SECURITY DEFINER',
  $q$SELECT c.relrowsecurity::text || c.relforcerowsecurity::text || '|' ||
            (SELECT string_agg(t.tgname, ',' ORDER BY t.tgname COLLATE "C") FROM pg_trigger t WHERE t.tgrelid = c.oid AND NOT t.tgisinternal) || '|' ||
            has_table_privilege('foret_app', c.oid, 'UPDATE')::text || has_table_privilege('foret_app', c.oid, 'DELETE')::text || '|' ||
            (SELECT count(*) FROM pg_trigger t WHERE t.tgrelid = 'ref.volume_method_version'::regclass AND t.tgname = 'volume_method_version_b_origin') || '|' ||
            (SELECT bool_or(p.prosecdef)::text FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname = 'ref' AND p.proname IN ('check_volume_method_origin', 'check_volume_method_rights_vs_origin', 'volume_method_origin_rights_ok'))
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'ref' AND c.relname = 'volume_method_origin'$q$,
  'truetrue|volume_method_origin_a_check,volume_method_origin_audit,volume_method_origin_immutable|falsefalse|1|false');

CREATE FUNCTION th.d2ch_method(p jsonb) RETURNS void LANGUAGE plpgsql AS $f$
DECLARE base jsonb := jsonb_build_object(
  'organization_id', '00000000-0000-0000-0000-0000000000a1', 'scope', 'organization', 'code', 'D2CH_FICTIF', 'version', 1,
  'name', 'Barème FICTIF de test — jamais un tarif', 'family', 'LOCAL_TARIFF', 'author_or_body', 'gestionnaire-test', 'source_document', 'Carnet FICTIF',
  'rights_status', 'OWN_DATA', 'diffusion_status', 'NOT_DIFFUSIBLE', 'rights_note', 'Données de test', 'scientific_status', 'PROVIDED_BY_MANAGER',
  'scientific_note', 'Fictif', 'species_scope', jsonb_build_array('quercus_petraea'), 'territorial_scope_kind', 'NOT_RESTRICTED_BY_SOURCE',
  'territorial_justification', 'Test', 'inputs', jsonb_build_array(jsonb_build_object('name', 'd', 'quantity', 'DBH', 'unit', 'cm')),
  'validity_domain', jsonb_build_object('d', jsonb_build_object('min', 17.5, 'max', 27.5)), 'volume_kind', 'BOIS_FORT_TIGE', 'volume_source_label', 'Volume fictif',
  'bark_convention', 'OVER_BARK', 'top_cut_kind', 'DIAMETER', 'top_cut_value_cm', 7, 'output_unit', 'm3', 'content_kind', 'TABLE',
  'table_content', '{"axes":[{"input":"d","classes":[{"code":"D17.5-22.5","lower":17.5,"upper":22.5,"lowerInclusive":true,"upperInclusive":false},{"code":"D22.5-27.5","lower":22.5,"upper":27.5,"lowerInclusive":true,"upperInclusive":false}]}],"cells":{"D17.5-22.5":0.45,"D22.5-27.5":0.72}}'::jsonb,
  'tests', '[{"inputs":{"d":20},"expected":0.45,"tolerance":0,"source":"relecture (test)"}]'::jsonb) || p;
  cols text;
BEGIN
  SELECT string_agg(quote_ident(k), ', ') INTO cols FROM jsonb_object_keys(base) k;
  EXECUTE format('INSERT INTO ref.volume_method_version (%s) SELECT %s FROM jsonb_populate_record(NULL::ref.volume_method_version, $1)', cols, cols) USING base;
END $f$;
GRANT EXECUTE ON FUNCTION th.d2ch_method(jsonb) TO foret_app;

SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.d2ch_method('{"id":"d2c80001-0000-0000-0000-000000000001"}');
SELECT th.d2ch_method('{"id":"d2c80001-0000-0000-0000-000000000002","code":"D2CH_PROT","family":"VOLUME_TABLE","rights_status":"INTERNAL_USE_GRANTED","scientific_status":"TRANSCRIBED_UNVERIFIED"}');
SELECT th.d2ch_method('{"id":"d2c80001-0000-0000-0000-000000000003","code":"D2CH_REDIST","family":"VOLUME_TABLE","rights_status":"REDISTRIBUTION_GRANTED","diffusion_status":"PUBLIC","scientific_status":"TRANSCRIBED_UNVERIFIED"}');
SELECT th.d2ch_method('{"id":"d2c80001-0000-0000-0000-000000000004","code":"D2CH_UNKNOWN","family":"VOLUME_TABLE","rights_status":"UNKNOWN","scientific_status":"TRANSCRIBED_UNVERIFIED"}');

INSERT INTO ref.volume_method_origin (method_version_id, organization_id, tariff_origin, tariff_source_reference) VALUES
  ('d2c80001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'OWN_MEASUREMENTS', 'Carnet de cubage FICTIF 2025 (test)');
SELECT th.expect_value('LHS-01a', 'Barème issu des mesures du gestionnaire (données propres) : origine enregistrée, déclarant posé par la base',
  $q$SELECT tariff_origin || '|' || (tariff_declared_by = '00000000-0000-0000-0000-0000000000a2') FROM ref.volume_method_origin WHERE method_version_id = 'd2c80001-0000-0000-0000-000000000001'$q$, 'OWN_MEASUREMENTS|true');
INSERT INTO ref.volume_method_origin (method_version_id, organization_id, tariff_origin, tariff_source_reference) VALUES
  ('d2c80001-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'THIRD_PARTY_PROTECTED', 'Ouvrage FICTIF acquis (titre, édition, tarif, page)');
SELECT th.expect_value('LHS-01b', 'Ouvrage protégé acquis (usage interne, non diffusable) : accepté',
  $q$SELECT tariff_origin || '|' || tariff_source_reference FROM ref.volume_method_origin WHERE method_version_id = 'd2c80001-0000-0000-0000-000000000002'$q$, 'THIRD_PARTY_PROTECTED|Ouvrage FICTIF acquis (titre, édition, tarif, page)');
SELECT th.expect_error('LHS-02a', 'Ouvrage protégé déclaré sur une version diffusable refusé (Q-T6 : acheter n''autorise pas à diffuser)',
  $q$INSERT INTO ref.volume_method_origin (method_version_id, organization_id, tariff_origin, tariff_source_reference) VALUES ('d2c80001-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'THIRD_PARTY_PROTECTED', 'x')$q$, '23514');
SELECT th.expect_error('LHS-02b', 'Mesures du gestionnaire déclarées sur une version sans droits « données propres » refusées',
  $q$INSERT INTO ref.volume_method_origin (method_version_id, organization_id, tariff_origin, tariff_source_reference) VALUES ('d2c80001-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'OWN_MEASUREMENTS', 'x')$q$, '23514');
SELECT th.expect_error('LHS-02c', 'Deuxième déclaration pour la même version refusée',
  $q$INSERT INTO ref.volume_method_origin (method_version_id, organization_id, tariff_origin, tariff_source_reference) VALUES ('d2c80001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'OWN_MEASUREMENTS', 'x')$q$, '23505');
SELECT th.expect_error('LHS-02d', 'Référence de source vide refusée',
  $q$INSERT INTO ref.volume_method_origin (method_version_id, organization_id, tariff_origin, tariff_source_reference) VALUES ('d2c80001-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'PUBLIC_SOURCE', '  ')$q$, '23514');
INSERT INTO ref.volume_method_origin (method_version_id, organization_id, tariff_origin, tariff_source_reference) VALUES
  ('d2c80001-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'PUBLIC_SOURCE', 'Publication FICTIVE (test)');
SELECT th.expect_value('LHS-01c', 'Source publique : acceptée, droits inconnus conservés (la version reste inutilisable tant que ses droits ne sont pas établis)',
  $q$SELECT o.tariff_origin || '|' || v.rights_status FROM ref.volume_method_origin o JOIN ref.volume_method_version v ON v.id = o.method_version_id WHERE o.method_version_id = 'd2c80001-0000-0000-0000-000000000004'$q$, 'PUBLIC_SOURCE|UNKNOWN');
SELECT th.expect_error('LHS-03a', 'Déclaration modifiée refusée (immuable)', $q$UPDATE ref.volume_method_origin SET tariff_origin = 'PUBLIC_SOURCE' WHERE method_version_id = 'd2c80001-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('LHS-03b', 'Déclaration supprimée refusée (immuable)', $q$DELETE FROM ref.volume_method_origin WHERE method_version_id = 'd2c80001-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('LHS-03c', 'Version BROUILLON d''un ouvrage protégé rendue diffusable après la déclaration : refusée',
  $q$UPDATE ref.volume_method_version SET rights_status = 'REDISTRIBUTION_GRANTED', diffusion_status = 'PUBLIC' WHERE id = 'd2c80001-0000-0000-0000-000000000002'$q$, '23514');
SELECT th.expect_error('LHS-03d', 'Version BROUILLON de mesures propres passée en droits inconnus après la déclaration : refusée',
  $q$UPDATE ref.volume_method_version SET rights_status = 'UNKNOWN' WHERE id = 'd2c80001-0000-0000-0000-000000000001'$q$, '23514');
UPDATE ref.volume_method_version SET name = 'Barème FICTIF renommé (test)' WHERE id = 'd2c80001-0000-0000-0000-000000000001';
SELECT th.expect_value('LHS-03e', 'Modification sans effet sur les droits d''une version BROUILLON : admise', $q$SELECT name FROM ref.volume_method_version WHERE id = 'd2c80001-0000-0000-0000-000000000001'$q$, 'Barème FICTIF renommé (test)');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_error('LHS-04a', 'Lecteur seul de l''organisation : déclaration refusée',
  $q$INSERT INTO ref.volume_method_origin (method_version_id, organization_id, tariff_origin, tariff_source_reference) VALUES ('d2c80001-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'PUBLIC_SOURCE', 'x')$q$, '42501');
SELECT th.expect_value('LHS-04b', 'Lecteur seul : voit les déclarations de son organisation', $q$SELECT count(*)::text FROM ref.volume_method_origin$q$, '3');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('LHS-04c', 'Organisation B : ne voit aucune déclaration de A', $q$SELECT count(*)::text FROM ref.volume_method_origin$q$, '0');
SELECT th.expect_error('LHS-04d', 'Organisation B : déclaration sur une méthode de A refusée',
  $q$INSERT INTO ref.volume_method_origin (method_version_id, organization_id, tariff_origin, tariff_source_reference) VALUES ('d2c80001-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000b1', 'PUBLIC_SOURCE', 'x')$q$, '23514');
RESET ROLE;

ROLLBACK;
