-- Étape 5D-C2e (correctif 0029) — liens de pièces jointes (core.attachment_link) : aucune divulgation d'existence hors des
-- droits. Chemin applicatif réel (rôle foret_app, contexte de l'utilisateur, RLS). Compare le code ET le message des refus
-- pour un identifiant inexistant, d'une autre organisation, ou existant mais inaccessible dans la même organisation
-- (pièce confidentielle, objet d'une propriété non autorisée) ; vérifie les liens légitimes, la lecture seule, l'absence
-- de modification après refus, la non-régression des contrôles historiques (D1-16, 0027, 0028).
-- Sans 0029, les contrôles P, E, L, O01, U, N et X échouent (fuite démontrée) ; avec 0029, tous PASS.
-- Utilisateurs de rls_audit.test.sql : Alice (A, gestionnaire), Carol (A, collaboratrice : écriture sur PA1 seulement),
-- Dave (A, lecture seule : lecture sur PA2), Bob (B, gestionnaire). Pièces de rls_audit : 10000000-…-a1 (A, publique),
-- 10000000-…-a2 (A, confidentielle), 10000000-…-b1 (B).
-- Données SYNTHÉTIQUES (préfixe c2ea…) ; une seule transaction annulée (C2EA-99).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

CREATE FUNCTION pg_temp.try(p text) RETURNS text LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE p;
  RETURN 'NO_ERROR';
EXCEPTION WHEN OTHERS THEN
  RETURN SQLSTATE || ' ' || SQLERRM;
END $$;
-- Les identifiants FOURNIS par l'appelant peuvent figurer dans un message sans rien divulguer : on les neutralise pour
-- comparer la forme des réponses.
CREATE FUNCTION pg_temp.n(t text) RETURNS text LANGUAGE sql AS $$
  SELECT regexp_replace(t, '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}', '<uuid>', 'g') $$;
CREATE FUNCTION pg_temp.same3(a text, b text, c text) RETURNS text LANGUAGE sql AS $$
  SELECT CASE WHEN a = b AND b = c THEN 'IDENTIQUES : ' || a ELSE 'DIFFÉRENTES : ' || a || ' | ' || b || ' | ' || c END $$;
-- Lien : organisation déclarée, pièce, type d'objet, objet (identifiant explicite facultatif).
CREATE FUNCTION pg_temp.lnk(org text, att text, et text, eid text, lid text DEFAULT NULL) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.n(pg_temp.try(format($i$INSERT INTO core.attachment_link (id, organization_id, attachment_id, entity_type, entity_id)
           VALUES (coalesce(%L::uuid, gen_random_uuid()), %L, %L, %L, %L)$i$, lid, org, att, et, eid))) $$;
CREATE FUNCTION pg_temp.upd(lid text, col text, val text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.n(pg_temp.try(format('UPDATE core.attachment_link SET %I = %L WHERE id = %L', col, val, lid))) $$;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA pg_temp TO foret_app;

------------------------------------------------------------------------------
-- C2EA-S — structure
------------------------------------------------------------------------------
SELECT th.expect_value('C2EA-S01', 'Migration 0029 appliquée ; 0005, 0024, 0025, 0027 et 0028 inchangées',
  $q$SELECT (SELECT status FROM meta.schema_migration WHERE version = '0029_attachment_link_scope_hardening') || '|' ||
            (SELECT string_agg(left(sha256, 8), ',' ORDER BY version COLLATE "C") FROM meta.schema_migration
              WHERE version IN ('0005_attachments', '0024_safe_pedo_references', '0025_attachment_fk_hardening',
                                '0027_soil_record_scope_hardening', '0028_pedo_record_scope_hardening'))$q$,
  'APPLIED|e40b97a0,e71a85e1,c688b225,7274f967,09093df1');
SELECT th.expect_value('C2EA-S02', 'Garde attachment_link_a_scope SECURITY INVOKER (INSERT et UPDATE, BEFORE, ligne), déclenchée avant attachment_link_org ; check_attachment_link_org inchangée (SECURITY DEFINER, corps de 0024) ; clé composite 0025 présente',
  $q$SELECT (SELECT string_agg(t.tgname || ':' || t.tgtype::text || ':' || (NOT p.prosecdef)::text || ':' || t.tgenabled::text, ',' ORDER BY t.tgname COLLATE "C")
               FROM pg_trigger t JOIN pg_proc p ON p.oid = t.tgfoid
              WHERE t.tgrelid = 'core.attachment_link'::regclass AND t.tgname IN ('attachment_link_a_scope', 'attachment_link_org')) || '|' ||
            (SELECT prosecdef::text || ':' || md5(prosrc) FROM pg_proc WHERE oid = 'core.check_attachment_link_org()'::regprocedure) || '|' ||
            (SELECT count(*) FROM pg_constraint WHERE conname = 'attachment_link_attachment_same_org_fkey' AND conrelid = 'core.attachment_link'::regclass)::text$q$,
  'attachment_link_a_scope:23:true:O,attachment_link_org:23:false:O|true:c9be07406888345800a4bd4c11cbc483|1');

------------------------------------------------------------------------------
-- Données : A (PA1 : Carol en écriture ; PA2 : Carol sans droit, Dave en lecture) ; B (PB).
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES
  ('c2ea0000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'C2EA PA1 (test)'),
  ('c2ea0000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'C2EA PA2 (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES
  ('c2ea0001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2ea0000-0000-0000-0000-0000000000a1', 'P1'),
  ('c2ea0001-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2ea0000-0000-0000-0000-0000000000a2', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('c2ea0002-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2ea0000-0000-0000-0000-0000000000a1', 'c2ea0001-0000-0000-0000-0000000000a1', 'U1'),
  ('c2ea0002-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2ea0000-0000-0000-0000-0000000000a2', 'c2ea0001-0000-0000-0000-0000000000a2', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis) VALUES
  ('c2ea0003-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2ea0000-0000-0000-0000-0000000000a1', 'c2ea0002-0000-0000-0000-0000000000a1',
   'c2ea0001-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'U1', 'document'),
  ('c2ea0003-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2ea0000-0000-0000-0000-0000000000a2', 'c2ea0002-0000-0000-0000-0000000000a2',
   'c2ea0001-0000-0000-0000-0000000000a2', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'c2ea0000-0000-0000-0000-0000000000a1', id, 'write' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a3';
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'c2ea0000-0000-0000-0000-0000000000a2', id, 'read' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a4';
-- Observations de sol : SA1 et SA1b (PA1), SA2 (PA2) ; états de peuplement : ST1 (PA1), ST2 (PA2).
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence) VALUES
  ('c2ea2000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2ea0000-0000-0000-0000-0000000000a1', 'c2ea0003-0000-0000-0000-0000000000a1', 'OTHER', 'x', '2026-05-01', 'LOW'),
  ('c2ea2000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000a1', 'c2ea0000-0000-0000-0000-0000000000a1', 'c2ea0003-0000-0000-0000-0000000000a1', 'OTHER', 'x', '2026-05-01', 'LOW'),
  ('c2ea2000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2ea0000-0000-0000-0000-0000000000a2', 'c2ea0003-0000-0000-0000-0000000000a2', 'OTHER', 'x', '2026-05-01', 'LOW');
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence) VALUES
  ('c2ea3000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2ea0000-0000-0000-0000-0000000000a1', 'c2ea0003-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-01', 'LOW'),
  ('c2ea3000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2ea0000-0000-0000-0000-0000000000a2', 'c2ea0003-0000-0000-0000-0000000000a2', 'OTHER', '2026-05-01', 'LOW');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('c2ea0000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'C2EA PB (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES
  ('c2ea0001-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2ea0000-0000-0000-0000-0000000000b1', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('c2ea0002-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2ea0000-0000-0000-0000-0000000000b1', 'c2ea0001-0000-0000-0000-0000000000b1', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis) VALUES
  ('c2ea0003-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2ea0000-0000-0000-0000-0000000000b1', 'c2ea0002-0000-0000-0000-0000000000b1',
   'c2ea0001-0000-0000-0000-0000000000b1', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence) VALUES
  ('c2ea2000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2ea0000-0000-0000-0000-0000000000b1', 'c2ea0003-0000-0000-0000-0000000000b1', 'OTHER', 'x', '2026-05-01', 'LOW');
RESET ROLE;
-- Instantané (propriétaire, hors RLS) avant toute tentative : liens et événements d'audit des liens.
CREATE TEMP TABLE c2ea_snap AS
  SELECT (SELECT count(*) FROM core.attachment_link) AS links,
         (SELECT count(*) FROM audit.audit_event WHERE table_schema = 'core' AND table_name = 'attachment_link') AS audits;
SET LOCAL ROLE foret_app;

------------------------------------------------------------------------------
-- C2EA-P — pièce jointe (Carol, collaboratrice ; objet SA1 accessible en écriture)
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2EA-P01', 'Collaboratrice : pièce inexistante, pièce d''une autre organisation et pièce confidentielle invisible de sa propre organisation → même code, même message',
  $q$SELECT pg_temp.same3(
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000ff', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a1'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000b1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a1'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a2', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a1'))$q$,
  'IDENTIQUES : 42501 core.attachment_link : pièce jointe introuvable ou hors des droits de l''utilisateur');
SELECT th.expect_value('C2EA-P02', 'Collaboratrice : lien légitime (pièce publique de son organisation, objet de sa propriété autorisée) accepté',
  $q$SELECT pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a1',
                        'c2ea5000-0000-0000-0000-000000000001')$q$,
  'NO_ERROR');
SELECT th.expect_value('C2EA-P02b', 'Le lien légitime est visible par la collaboratrice (instruction séparée : nouvel instantané)',
  $q$SELECT count(*)::text FROM core.attachment_link WHERE id = 'c2ea5000-0000-0000-0000-000000000001' AND attachment_id = '10000000-0000-0000-0000-0000000000a1'$q$, '1');

------------------------------------------------------------------------------
-- C2EA-E — objet lié (Carol ; pièce publique 10000000-…-a1)
------------------------------------------------------------------------------
SELECT th.expect_value('C2EA-E01', 'Observation de sol : inexistante, d''une autre organisation, d''une propriété non autorisée → même code, même message',
  $q$SELECT pg_temp.same3(
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000ff'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000b1'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a2'))$q$,
  'IDENTIQUES : 23503 core.attachment_link : objet lié introuvable ou hors des droits de l''utilisateur');
SELECT th.expect_value('C2EA-E02', 'Version d''unité de gestion : inexistante, d''une autre organisation, d''une propriété non autorisée → même réponse',
  $q$SELECT pg_temp.same3(
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'management_unit_version', 'c2ea0003-0000-0000-0000-0000000000ff'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'management_unit_version', 'c2ea0003-0000-0000-0000-0000000000b1'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'management_unit_version', 'c2ea0003-0000-0000-0000-0000000000a2'))$q$,
  'IDENTIQUES : 23503 core.attachment_link : objet lié introuvable ou hors des droits de l''utilisateur');
SELECT th.expect_value('C2EA-E03', 'État de peuplement (schéma inv) : inexistant (deux identifiants) et d''une propriété non autorisée → même réponse',
  $q$SELECT pg_temp.same3(
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'stand_state', 'c2ea3000-0000-0000-0000-0000000000fe'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'stand_state', 'c2ea3000-0000-0000-0000-0000000000ff'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'stand_state', 'c2ea3000-0000-0000-0000-0000000000a2'))$q$,
  'IDENTIQUES : 23503 core.attachment_link : objet lié introuvable ou hors des droits de l''utilisateur');
SELECT th.expect_value('C2EA-E04', 'Collaboratrice : liens légitimes vers une version d''UG et un état de peuplement de sa propriété autorisée acceptés',
  $q$SELECT pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'management_unit_version', 'c2ea0003-0000-0000-0000-0000000000a1') || '|' ||
            pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'stand_state', 'c2ea3000-0000-0000-0000-0000000000a1')$q$,
  'NO_ERROR|NO_ERROR');
SELECT th.expect_value('C2EA-E05', 'Types non vérifiés par check_attachment_link_org (comportement de 0005) : inchangés, acceptés sans contrôle d''objet',
  $q$SELECT pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'management_unit', gen_random_uuid()::text) || '|' ||
            pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'property', 'c2ea0000-0000-0000-0000-0000000000a2')$q$,
  'NO_ERROR|NO_ERROR');

------------------------------------------------------------------------------
-- C2EA-U — mise à jour du lien légitime de Carol (c2ea5000-…-0001)
------------------------------------------------------------------------------
SELECT th.expect_value('C2EA-U01', 'UPDATE vers une pièce inexistante, d''une autre organisation ou confidentielle invisible → même réponse',
  $q$SELECT pg_temp.same3(
     pg_temp.upd('c2ea5000-0000-0000-0000-000000000001', 'attachment_id', '10000000-0000-0000-0000-0000000000ff'),
     pg_temp.upd('c2ea5000-0000-0000-0000-000000000001', 'attachment_id', '10000000-0000-0000-0000-0000000000b1'),
     pg_temp.upd('c2ea5000-0000-0000-0000-000000000001', 'attachment_id', '10000000-0000-0000-0000-0000000000a2'))$q$,
  'IDENTIQUES : 42501 core.attachment_link : pièce jointe introuvable ou hors des droits de l''utilisateur');
SELECT th.expect_value('C2EA-U01b', 'Après U01 : pièce du lien inchangée',
  $q$SELECT attachment_id::text FROM core.attachment_link WHERE id = 'c2ea5000-0000-0000-0000-000000000001'$q$, '10000000-0000-0000-0000-0000000000a1');
SELECT th.expect_value('C2EA-U02', 'UPDATE vers un objet inexistant, d''une autre organisation ou d''une propriété non autorisée → même réponse',
  $q$SELECT pg_temp.same3(
     pg_temp.upd('c2ea5000-0000-0000-0000-000000000001', 'entity_id', 'c2ea2000-0000-0000-0000-0000000000ff'),
     pg_temp.upd('c2ea5000-0000-0000-0000-000000000001', 'entity_id', 'c2ea2000-0000-0000-0000-0000000000b1'),
     pg_temp.upd('c2ea5000-0000-0000-0000-000000000001', 'entity_id', 'c2ea2000-0000-0000-0000-0000000000a2'))$q$,
  'IDENTIQUES : 23503 core.attachment_link : objet lié introuvable ou hors des droits de l''utilisateur');
SELECT th.expect_value('C2EA-U02b', 'Après U02 : objet du lien inchangé',
  $q$SELECT entity_id::text FROM core.attachment_link WHERE id = 'c2ea5000-0000-0000-0000-000000000001'$q$, 'c2ea2000-0000-0000-0000-0000000000a1');
SELECT th.expect_value('C2EA-U03', 'UPDATE légitime (autre observation de sa propriété autorisée) accepté',
  $q$SELECT pg_temp.upd('c2ea5000-0000-0000-0000-000000000001', 'entity_id', 'c2ea2000-0000-0000-0000-0000000000a3')$q$,
  'NO_ERROR');
SELECT th.expect_value('C2EA-U03b', 'Après U03 : objet du lien mis à jour',
  $q$SELECT entity_id::text FROM core.attachment_link WHERE id = 'c2ea5000-0000-0000-0000-000000000001'$q$, 'c2ea2000-0000-0000-0000-0000000000a3');

------------------------------------------------------------------------------
-- C2EA-X — complétude : chaque type d'objet vérifié par check_attachment_link_org est couvert par la garde
------------------------------------------------------------------------------
SELECT th.expect_value('C2EA-X01', 'Collaboratrice : pour chacun des 23 types vérifiés par check_attachment_link_org, un objet inexistant reçoit la réponse de la garde',
  $q$WITH lists AS (SELECT m[1] AS l FROM regexp_matches(pg_get_functiondef('core.check_attachment_link_org()'::regprocedure), 'IN \(([^)]*)\)', 'g') m),
          types AS (SELECT DISTINCT t[1] AS et FROM lists, regexp_matches(l, '''([a-z_]+)''', 'g') t)
     SELECT count(*)::text || ':' || bool_and(pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', et, gen_random_uuid()::text)
                                             = '23503 core.attachment_link : objet lié introuvable ou hors des droits de l''utilisateur')::text FROM types$q$,
  '23:true');

------------------------------------------------------------------------------
-- C2EA-L — lecture seule (Dave : lecture sur PA2)
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2EA-L01', 'Lecture seule : pièce inexistante, pièce confidentielle invisible, pièce publique visible vers un objet visible → même refus',
  $q$SELECT pg_temp.same3(
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000ff', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a2'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a2', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a2'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a2'))$q$,
  'IDENTIQUES : 42501 core.attachment_link : écriture refusée (organisation hors des droits de l''utilisateur)');
SELECT th.expect_value('C2EA-L02', 'Lecture seule : la mise à jour d''un lien visible n''affecte aucune ligne (RLS USING inchangée)',
  $q$SELECT pg_temp.upd('c2ea5000-0000-0000-0000-000000000001', 'attachment_id', '10000000-0000-0000-0000-0000000000a2')$q$,
  'NO_ERROR');
-- 5D-S1 (0032) : la lecture d'un lien exige la visibilité de l'objet lié ; Dave (lecture sur PA2 seulement) ne voit plus
-- le lien de Carol (objet de PA1). Absence de modification : C2EA-N01.
SELECT th.expect_value('C2EA-L02b', 'Après L02 : lien d''un objet de PA1 invisible pour Dave (5D-S1, 0032) ; aucune modification (N01)',
  $q$SELECT coalesce((SELECT attachment_id::text FROM core.attachment_link WHERE id = 'c2ea5000-0000-0000-0000-000000000001'), 'invisible')$q$, 'invisible');

------------------------------------------------------------------------------
-- C2EA-O — autre organisation (Bob, gestionnaire de B)
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('C2EA-O01', 'Bob déclare l''organisation A : pièce inexistante, pièce publique de A, pièce confidentielle de A → même refus',
  $q$SELECT pg_temp.same3(
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000ff', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a1'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a1'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a2', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a1'))$q$,
  'IDENTIQUES : 42501 core.attachment_link : écriture refusée (organisation hors des droits de l''utilisateur)');
SELECT th.expect_value('C2EA-O02', 'Bob dans B, objet de A (propriété accessible ou non) ou inexistant → même réponse (contrôle historique, identifiants fournis seuls cités)',
  $q$SELECT pg_temp.same3(
     pg_temp.lnk('00000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000b1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000ff'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000b1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a1'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000b1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a2'))$q$,
  'IDENTIQUES : 23503 Lien de pièce jointe : objet soil_observation <uuid> introuvable dans l''organisation <uuid>');
SELECT th.expect_value('C2EA-O03', 'Bob dans B, pièce de A (publique, confidentielle) ou inexistante → même réponse (contrôle historique)',
  $q$SELECT pg_temp.same3(
     pg_temp.lnk('00000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000ff', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000b1'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000b1'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000a2', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000b1'))$q$,
  'IDENTIQUES : 42501 Pièce jointe <uuid> hors de l''organisation <uuid>');

------------------------------------------------------------------------------
-- C2EA-M — gestionnaire (Alice) : droits inchangés, contrôle historique inchangé
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2EA-M01', 'Gestionnaire : pièce confidentielle liée à un objet de PA2 acceptée (légitime)',
  $q$SELECT pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a2', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a2')$q$,
  'NO_ERROR');
SELECT th.expect_value('C2EA-M02', 'Gestionnaire : pièce inexistante et pièce de B → même réponse (contrôle historique, 42501) ; objet inexistant et objet de B → même réponse (23503)',
  $q$SELECT pg_temp.same3(
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000ff', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a1'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000b1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a1'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000fe', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000a1')) || '|' ||
            pg_temp.same3(
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000ff'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000b1'),
     pg_temp.lnk('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', 'c2ea2000-0000-0000-0000-0000000000fe'))$q$,
  'IDENTIQUES : 42501 Pièce jointe <uuid> hors de l''organisation <uuid>|IDENTIQUES : 23503 Lien de pièce jointe : objet soil_observation <uuid> introuvable dans l''organisation <uuid>');

------------------------------------------------------------------------------
-- C2EA-N — aucune modification par les tentatives refusées ; audit des seules écritures légitimes
------------------------------------------------------------------------------
RESET ROLE;
SELECT th.expect_value('C2EA-N01', 'Seules les écritures légitimes ont eu lieu : 6 liens créés (P02, E04 ×2, E05 ×2, M01), 7 événements d''audit (6 INSERT + 1 UPDATE U03) ; un seul lien vers la pièce confidentielle (M01) ; un seul lien vers un objet de PA2 ou de B (M01)',
  $q$SELECT ((SELECT count(*) FROM core.attachment_link) - (SELECT links FROM c2ea_snap))::text || '|' ||
            ((SELECT count(*) FROM audit.audit_event WHERE table_schema = 'core' AND table_name = 'attachment_link') - (SELECT audits FROM c2ea_snap))::text || '|' ||
            (SELECT count(*) FROM core.attachment_link WHERE attachment_id = '10000000-0000-0000-0000-0000000000a2'
                AND entity_id::text LIKE 'c2ea%')::text || '|' ||
            (SELECT count(*) FROM core.attachment_link WHERE entity_id IN ('c2ea2000-0000-0000-0000-0000000000a2', 'c2ea0003-0000-0000-0000-0000000000a2',
                                                                          'c2ea3000-0000-0000-0000-0000000000a2', 'c2ea2000-0000-0000-0000-0000000000b1',
                                                                          'c2ea0003-0000-0000-0000-0000000000b1'))::text$q$,
  '6|7|1|1');

------------------------------------------------------------------------------
-- C2EA-R — non-régression des correctifs 0027 et 0028 (gardes toujours en place)
------------------------------------------------------------------------------
SELECT th.expect_value('C2EA-R01', 'Gardes 0027 (6 tables) et 0028 (9 tables) toujours actives et SECURITY INVOKER',
  $q$SELECT string_agg(p.proname || ':' || count_t, ',' ORDER BY p.proname COLLATE "C") FROM (
       SELECT t.tgfoid, count(*)::text || ':' || bool_and(t.tgenabled = 'O') AS count_t FROM pg_trigger t
        WHERE t.tgname LIKE '%\_a\_scope' GROUP BY t.tgfoid) x JOIN pg_proc p ON p.oid = x.tgfoid WHERE NOT p.prosecdef$q$,
  'guard_attachment_link_scope:1:true,guard_pedo_write_scope:9:true,guard_soil_write_scope:6:true');

SELECT th.expect_value('C2EA-99', 'Transaction de test annulée (aucune donnée persistée)', $q$SELECT 'ok'$q$, 'ok');
ROLLBACK;
