-- Lot 5D-S1, décision 1 — références directes à core.attachment hors périmètre initial (migration 0033).
-- Chemin applicatif réel (rôle foret_app, contexte de l'utilisateur, RLS). Neuf références : core.geo_import,
-- core.property_commitment, core.data_provenance, core.reconstruction_finding, core.declared_stand_description,
-- inv.inventory_campaign, inv.import_batch, inv.plot_revision (gardées par 0033) et gov.data_export (aucun défaut
-- confirmé, non modifiée : réponse historique vérifiée ici).
-- Pour chaque table : pièce accessible (acceptée), pièce confidentielle non visible, d'une autre organisation ou
-- inexistante (réponse IDENTIQUE, code et message), propriété non autorisée, lecture seule, autre organisation (réponse
-- historique conservée), gestionnaire (pièce confidentielle légitime acceptée), mises à jour, absence de modification.
-- Sans 0033, les contrôles S01, S02, I2, U1, M2, M3 échouent (rattachement d'une pièce confidentielle, nom de la clé
-- violée révélant l'existence d'une pièce) ; avec, tous PASS.
-- Utilisateurs de rls_audit.test.sql : Alice (A, gestionnaire), Carol (A, collaboratrice), Dave (A, lecture seule),
-- Bob (B, gestionnaire). Pièces : 10000000-…-a1 (A, publique), …-a2 (A, confidentielle), …-b1 (B), …-ff (inexistante),
-- 5e4a0000-…-01 (A, publique, créée ici). Données SYNTHÉTIQUES (préfixe 5e4…) ; transaction annulée (S1R-99).
-- Aucune dépendance aux fonctions d'aide d'autres fichiers de test (th.expect_value seulement).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;

CREATE FUNCTION pg_temp.try(p text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE c int;
BEGIN
  EXECUTE p; GET DIAGNOSTICS c = ROW_COUNT;
  RETURN 'OK n=' || c;
EXCEPTION WHEN OTHERS THEN
  RETURN SQLSTATE || ' ' || SQLERRM;
END $$;
-- Identifiants FOURNIS par l'appelant neutralisés (leur présence dans un message ne divulgue rien).
CREATE FUNCTION pg_temp.t(p text) RETURNS text LANGUAGE sql AS $$
  SELECT regexp_replace(pg_temp.try(p), '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}', '<uuid>', 'g') $$;
CREATE FUNCTION pg_temp.same(r text[]) RETURNS text LANGUAGE sql AS $$
  SELECT CASE WHEN (SELECT count(DISTINCT x) FROM unnest(r) x) = 1 THEN 'IDENTIQUES : ' || r[1] ELSE 'DIFFÉRENTES : ' || array_to_string(r, ' | ') END $$;

-- Gabarits par table. {A} pièce, {S} suffixe de propriété (a1 = PA1, a2 = PA2).
--   ins  : INSERT (pour la révision de placette : nouvelle placette de la propriété {S} dans la même instruction) ;
--   insx : INSERT sans écriture annexe (cas refusés : propriété non autorisée, lecture seule, autre organisation) ;
--   upd  : mise à jour de la pièce de la ligne légitime de PA1 (posée avec a1) ;
--   keep : réécriture À L'IDENTIQUE de la pièce d'une ligne qui cite la pièce confidentielle a2 (posée par Alice).
CREATE TEMP TABLE tpl (n int PRIMARY KEY, t text, c text, ins text, insx text, upd text, keep text, x_pa2 text, x_dave text, x_bob text);
CREATE TEMP TABLE att (k text PRIMARY KEY, id text);
INSERT INTO att VALUES ('a1', '10000000-0000-0000-0000-0000000000a1'), ('a2', '10000000-0000-0000-0000-0000000000a2'),
  ('b1', '10000000-0000-0000-0000-0000000000b1'), ('ff', '10000000-0000-0000-0000-0000000000ff'),
  ('n1', '5e4a0000-0000-0000-0000-000000000001');
INSERT INTO tpl (n, t, c, ins, upd, keep) VALUES
 (1, 'core.geo_import', 'original_attachment_id',
  $s$INSERT INTO core.geo_import (organization_id, source_kind, source_label, original_attachment_id, original_sha256, source_crs, target_crs, operator_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'geojson', 'S1R', '{A}', repeat('a', 64), 'EPSG:2154', 'EPSG:2154', '00000000-0000-0000-0000-0000000000a3')$s$,
  $s$UPDATE core.geo_import SET original_attachment_id = '{A}' WHERE id = '5e450001-0000-0000-0000-0000000000a1'$s$,
  $s$UPDATE core.geo_import SET original_attachment_id = original_attachment_id, source_label = 'S1R (corrigé)' WHERE id = '5e450001-0000-0000-0000-0000000000c2'$s$),
 (2, 'core.property_commitment', 'attachment_id',
  $s$INSERT INTO core.property_commitment (organization_id, property_id, kind, label, attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', 'other', 'S1R', '{A}')$s$,
  $s$UPDATE core.property_commitment SET attachment_id = '{A}' WHERE id = '5e450002-0000-0000-0000-0000000000a1'$s$,
  $s$UPDATE core.property_commitment SET attachment_id = attachment_id, label = 'S1R (corrigé)' WHERE id = '5e450002-0000-0000-0000-0000000000c2'$s$),
 (3, 'core.data_provenance', 'source_attachment_id',
  $s$INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, source_attachment_id, locator, method) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', 'property', '5e400000-0000-0000-0000-0000000000{S}', 'name', '{A}', 'x', 'manual_transcription')$s$,
  $s$UPDATE core.data_provenance SET source_attachment_id = '{A}' WHERE id = '5e450003-0000-0000-0000-0000000000a1'$s$,
  $s$UPDATE core.data_provenance SET source_attachment_id = source_attachment_id, locator = 'y' WHERE id = '5e450003-0000-0000-0000-0000000000c2'$s$),
 (4, 'core.reconstruction_finding', 'source_attachment_id',
  $s$INSERT INTO core.reconstruction_finding (organization_id, property_id, kind, code, message, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', 'ambiguity', 'S1R', 'S1R', '{A}')$s$,
  $s$UPDATE core.reconstruction_finding SET source_attachment_id = '{A}' WHERE id = '5e450004-0000-0000-0000-0000000000a1'$s$,
  $s$UPDATE core.reconstruction_finding SET source_attachment_id = source_attachment_id, message = 'S1R (corrigé)' WHERE id = '5e450004-0000-0000-0000-0000000000c2'$s$),
 (5, 'core.declared_stand_description', 'source_attachment_id',
  $s$INSERT INTO core.declared_stand_description (organization_id, property_id, source_attachment_id, type_code_as_written, label_as_written, locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', '{A}', 'S' || substr(md5(random()::text), 1, 8), 'S1R', 'p. 1')$s$,
  $s$UPDATE core.declared_stand_description SET source_attachment_id = '{A}' WHERE id = '5e450005-0000-0000-0000-0000000000a1'$s$,
  $s$UPDATE core.declared_stand_description SET source_attachment_id = source_attachment_id, locator = 'p. 2' WHERE id = '5e450005-0000-0000-0000-0000000000c2'$s$),
 (6, 'inv.inventory_campaign', 'source_attachment_id',
  $s$INSERT INTO inv.inventory_campaign (organization_id, property_id, code, label, primary_protocol_version_id, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', 'S' || substr(md5(random()::text), 1, 8), 'S1R', '42000001-0000-0000-0000-000000000001', '{A}')$s$,
  $s$UPDATE inv.inventory_campaign SET source_attachment_id = '{A}' WHERE id = '5e450006-0000-0000-0000-0000000000a1'$s$,
  $s$UPDATE inv.inventory_campaign SET source_attachment_id = source_attachment_id, label = 'S1R (corrigé)' WHERE id = '5e450006-0000-0000-0000-0000000000c2'$s$),
 (7, 'inv.import_batch', 'source_attachment_id',
  $s$INSERT INTO inv.import_batch (organization_id, property_id, campaign_id, source_description, parser_name, parser_version, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', '5e450006-0000-0000-0000-0000000000{S}', 'S1R', 'test', '1', '{A}')$s$,
  $s$UPDATE inv.import_batch SET source_attachment_id = '{A}' WHERE id = '5e450007-0000-0000-0000-0000000000a1'$s$,
  NULL),
 (8, 'inv.plot_revision', 'source_attachment_id',
  $s$WITH p AS (INSERT INTO inv.plot (organization_id, property_id, campaign_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', '5e450006-0000-0000-0000-0000000000{S}') RETURNING id) INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator, source_attachment_id) SELECT '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', '5e450006-0000-0000-0000-0000000000{S}', p.id, 1, '5e450007-0000-0000-0000-0000000000{S}', '42000001-0000-0000-0000-000000000001', 'plot_sheet', 'Feuille!A1', '{A}' FROM p$s$,
  $s$UPDATE inv.plot_revision SET source_attachment_id = '{A}' WHERE id = '5e450008-0000-0000-0000-0000000000a1'$s$,
  NULL);
UPDATE tpl SET insx = ins WHERE n <> 8;
UPDATE tpl SET insx = $s$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', '5e450006-0000-0000-0000-0000000000{S}', '5e450009-0000-0000-0000-0000000000{S}', 1, '5e450007-0000-0000-0000-0000000000{S}', '42000001-0000-0000-0000-000000000001', 'plot_sheet', 'Feuille!A1', '{A}')$s$ WHERE n = 8;
-- Réponses historiques attendues (inchangées par 0033) : RLS, ou garde antérieure qui s'exécute avant celle de 0033.
UPDATE tpl SET x_pa2 = format('42501 new row violates row-level security policy for table "%s"', split_part(t, '.', 2)),
               x_dave = format('42501 new row violates row-level security policy for table "%s"', split_part(t, '.', 2)),
               x_bob = format('42501 new row violates row-level security policy for table "%s"', split_part(t, '.', 2));
UPDATE tpl SET x_pa2 = '23514 Lot d''import <uuid> validé ou inexistant : aucune ligne ne peut y être ajoutée',
               x_bob = '23514 Lot d''import <uuid> validé ou inexistant : aucune ligne ne peut y être ajoutée' WHERE n = 8;
UPDATE tpl SET x_bob = '23503 ref.inventory_protocol_version <uuid> inexistant ou non visible' WHERE n = 6;

CREATE FUNCTION pg_temp.q(tp text, a text, s text) RETURNS text LANGUAGE sql AS $$
  SELECT replace(replace(tp, '{A}', (SELECT id FROM att WHERE k = a)), '{S}', s) $$;
CREATE FUNCTION pg_temp.r(n int, a text, s text, mode text) RETURNS text LANGUAGE sql AS $$
  SELECT left(pg_temp.t(pg_temp.q(CASE mode WHEN 'ins' THEN ins WHEN 'insx' THEN insx ELSE upd END, a, s)), 300) FROM tpl WHERE tpl.n = r.n $$;
CREATE FUNCTION pg_temp.rs(n int, ks text[], s text, mode text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.same(array_agg(pg_temp.r(n, k, s, mode) ORDER BY o)) FROM unnest(ks) WITH ORDINALITY u(k, o) $$;
CREATE FUNCTION pg_temp.msg(t text) RETURNS text LANGUAGE sql AS $$
  SELECT '23503 ' || t || ' : pièce jointe absente ou hors de la portée de l''utilisateur' $$;
GRANT SELECT ON tpl, att TO foret_app;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA pg_temp TO foret_app;

------------------------------------------------------------------------------
-- S1R-S — structure
------------------------------------------------------------------------------
SELECT th.expect_value('S1R-S01', 'Migration 0033 appliquée ; garde core.guard_attachment_reference SECURITY INVOKER ; 8 déclencheurs BEFORE INSERT OR UPDATE OF <colonne>, par ligne, actifs ; aucun sur gov.data_export',
  $q$SELECT (SELECT count(*) FROM meta.schema_migration WHERE version = '0033_attachment_reference_scope' AND status = 'APPLIED') || '|' ||
            (SELECT prosecdef FROM pg_proc WHERE oid = 'core.guard_attachment_reference()'::regprocedure) || '|' ||
            (SELECT string_agg(tgrelid::regclass::text || ':' || tgtype::text || ':' || tgenabled::text, ',' ORDER BY tgrelid::regclass::text)
               FROM pg_trigger WHERE tgname LIKE '%\_zz\_attachment\_scope' AND tgfoid = 'core.guard_attachment_reference()'::regprocedure) || '|' ||
            (SELECT count(*) FROM pg_trigger WHERE tgrelid = 'gov.data_export'::regclass AND tgfoid = 'core.guard_attachment_reference()'::regprocedure)$q$,
  '1|false|core.data_provenance:23:O,core.declared_stand_description:23:O,core.geo_import:23:O,core.property_commitment:23:O,core.reconstruction_finding:23:O,inv.import_batch:23:O,inv.inventory_campaign:23:O,inv.plot_revision:23:O|0');
SELECT th.expect_value('S1R-S02', 'Chaque garde 0033 est le DERNIER déclencheur BEFORE de sa table (gardes antérieures prioritaires) et vise la bonne colonne',
  $q$SELECT string_agg(split_part(tpl.t, '.', 2) || ':' || ((SELECT max(g.tgname::text) = split_part(tpl.t, '.', 2) || '_zz_attachment_scope'
                                     FROM pg_trigger g WHERE g.tgrelid = tpl.t::regclass AND NOT g.tgisinternal AND g.tgtype & 2 = 2))::text
                     || ':' || ((SELECT a.attname::text FROM pg_trigger g JOIN pg_attribute a ON a.attrelid = g.tgrelid AND a.attnum = g.tgattr[0]
                                  WHERE g.tgrelid = tpl.t::regclass AND g.tgname LIKE '%\_zz\_attachment\_scope') = tpl.c)::text, ',' ORDER BY n)
       FROM tpl$q$,
  'geo_import:true:true,property_commitment:true:true,data_provenance:true:true,reconstruction_finding:true:true,declared_stand_description:true:true,inventory_campaign:true:true,import_batch:true:true,plot_revision:true:true');
SELECT th.expect_value('S1R-S03', 'Clés vers core.attachment inchangées : 14 simples, 14 composites',
  $q$SELECT count(*) FILTER (WHERE array_length(conkey, 1) = 1) || '|' || count(*) FILTER (WHERE array_length(conkey, 1) = 2)
       FROM pg_constraint WHERE contype = 'f' AND confrelid = 'core.attachment'::regclass$q$, '14|14');

------------------------------------------------------------------------------
-- Données (Alice, gestionnaire de A)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

INSERT INTO core.attachment (id, organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES
  ('5e4a0000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'photo', 'a/s1r.jpg', repeat('e', 64), 'image/jpeg', 10, 'public');
INSERT INTO core.property (id, organization_id, name) VALUES
  ('5e400000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'S1R PA1 (test)'),
  ('5e400000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'S1R PA2 (test)');
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', id, 'write' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a3';
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a2', id, 'read' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a4';
INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label, primary_protocol_version_id, source_attachment_id) VALUES
  ('5e450006-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', 'S1R_C1', 'Campagne PA1 (test)', '42000001-0000-0000-0000-000000000001', '10000000-0000-0000-0000-0000000000a1'),
  ('5e450006-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a2', 'S1R_C2', 'Campagne PA2 (test)', '42000001-0000-0000-0000-000000000001', NULL),
  ('5e450006-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', 'S1R_C3', 'Campagne PA1 confidentielle (test)', '42000001-0000-0000-0000-000000000001', '10000000-0000-0000-0000-0000000000a2');
INSERT INTO inv.import_batch (id, organization_id, property_id, campaign_id, source_description, parser_name, parser_version, source_attachment_id) VALUES
  ('5e450007-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', '5e450006-0000-0000-0000-0000000000a1', 'Lot PA1 (test)', 'test', '1', '10000000-0000-0000-0000-0000000000a1'),
  ('5e450007-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a2', '5e450006-0000-0000-0000-0000000000a2', 'Lot PA2 (test)', 'test', '1', NULL);
INSERT INTO inv.plot (id, organization_id, property_id, campaign_id) VALUES
  ('5e450009-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', '5e450006-0000-0000-0000-0000000000a1'),
  ('5e450009-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a2', '5e450006-0000-0000-0000-0000000000a2');
INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator, source_attachment_id) VALUES
  ('5e450008-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', '5e450006-0000-0000-0000-0000000000a1', '5e450009-0000-0000-0000-0000000000a1', 1, '5e450007-0000-0000-0000-0000000000a1', '42000001-0000-0000-0000-000000000001', 'plot_sheet', 'Feuille!A1', '10000000-0000-0000-0000-0000000000a1');
-- Lignes légitimes (suffixe a1, pièce publique a1) et lignes citant la pièce confidentielle a2 (suffixe c2), posées par Alice.
INSERT INTO core.geo_import (id, organization_id, source_kind, source_label, original_attachment_id, original_sha256, source_crs, target_crs, operator_id) VALUES
  ('5e450001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'geojson', 'Import (test)', '10000000-0000-0000-0000-0000000000a1', repeat('a', 64), 'EPSG:2154', 'EPSG:2154', '00000000-0000-0000-0000-0000000000a2'),
  ('5e450001-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-0000000000a1', 'geojson', 'Import confidentiel (test)', '10000000-0000-0000-0000-0000000000a2', repeat('b', 64), 'EPSG:2154', 'EPSG:2154', '00000000-0000-0000-0000-0000000000a2');
INSERT INTO core.property_commitment (id, organization_id, property_id, kind, label, attachment_id) VALUES
  ('5e450002-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', 'other', 'Engagement (test)', '10000000-0000-0000-0000-0000000000a1'),
  ('5e450002-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', 'other', 'Engagement confidentiel (test)', '10000000-0000-0000-0000-0000000000a2');
INSERT INTO core.data_provenance (id, organization_id, property_id, entity_type, entity_id, field_name, source_attachment_id, locator, method) VALUES
  ('5e450003-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', 'property', '5e400000-0000-0000-0000-0000000000a1', 'name', '10000000-0000-0000-0000-0000000000a1', 'x', 'manual_transcription'),
  ('5e450003-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', 'property', '5e400000-0000-0000-0000-0000000000a1', 'name', '10000000-0000-0000-0000-0000000000a2', 'x', 'manual_transcription');
INSERT INTO core.reconstruction_finding (id, organization_id, property_id, kind, code, message, source_attachment_id) VALUES
  ('5e450004-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', 'ambiguity', 'S1R', 'Constat (test)', '10000000-0000-0000-0000-0000000000a1'),
  ('5e450004-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', 'ambiguity', 'S1R', 'Constat confidentiel (test)', '10000000-0000-0000-0000-0000000000a2');
INSERT INTO core.declared_stand_description (id, organization_id, property_id, source_attachment_id, type_code_as_written, label_as_written, locator) VALUES
  ('5e450005-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'S1R', 'Type (test)', 'p. 1'),
  ('5e450005-0000-0000-0000-0000000000c2', '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a2', 'S1R_C', 'Type confidentiel (test)', 'p. 1');
INSERT INTO gov.data_export (id, organization_id, requested_by, scope, format, attachment_id) VALUES
  ('5e450010-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', '{}', 'pdf', '10000000-0000-0000-0000-0000000000a1');

------------------------------------------------------------------------------
-- S1R-I — Carol (collaboratrice, écriture sur PA1 seulement ; ne voit pas la pièce confidentielle a2)
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1R-V01', 'Carol voit la pièce publique a1 et la pièce 5e4a…01, pas la confidentielle a2 ni celle de B',
  $q$SELECT string_agg(k, ',' ORDER BY k) FROM att WHERE EXISTS (SELECT 1 FROM core.attachment x WHERE x.id::text = att.id)$q$, 'a1,n1');
SELECT th.expect_value('S1R-I1-' || n, t || ' : Carol cite une pièce accessible (publique, même organisation) : acceptée',
  format('SELECT pg_temp.r(%s, %L, %L, %L)', n, 'a1', 'a1', 'ins'), 'OK n=1') FROM tpl ORDER BY n;
SELECT th.expect_value('S1R-I2-' || n, t || ' : pièce confidentielle non visible, d''une autre organisation, inexistante : refus IDENTIQUE (code et message), aucun indice d''existence',
  format('SELECT pg_temp.rs(%s, %L, %L, %L)', n, '{a2,b1,ff}', 'a1', 'ins'), 'IDENTIQUES : ' || pg_temp.msg(t)) FROM tpl ORDER BY n;
SELECT th.expect_value('S1R-I3-' || n, t || ' : propriété non autorisée (PA2) : réponse historique inchangée, identique quelle que soit la pièce',
  format('SELECT pg_temp.rs(%s, %L, %L, %L)', n, '{a1,a2,b1,ff}', 'a2', 'insx'), 'IDENTIQUES : ' || x_pa2) FROM tpl WHERE n <> 1 ORDER BY n;
SELECT th.expect_value('S1R-U1-' || n, t || ' : mise à jour de sa ligne vers une pièce confidentielle, de B ou inexistante : refus IDENTIQUE',
  format('SELECT pg_temp.rs(%s, %L, %L, %L)', n, '{a2,b1,ff}', 'a1', 'upd'), 'IDENTIQUES : ' || pg_temp.msg(t)) FROM tpl WHERE n <= 6 ORDER BY n;
SELECT th.expect_value('S1R-U1-7', 'inv.import_batch : mise à jour de la pièce d''un lot : garde historique du lot conservée (42501), quelle que soit la pièce',
  $q$SELECT pg_temp.rs(7, '{a2,b1,ff,n1}', 'a1', 'upd')$q$,
  'IDENTIQUES : 42501 inv.import_batch : un lot n''est modifiable que pour être validé (in_progress → committed)');
SELECT th.expect_value('S1R-U1-8', 'inv.plot_revision : mise à jour d''une révision : immuabilité historique conservée (42501), quelle que soit la pièce',
  $q$SELECT pg_temp.rs(8, '{a1,a2,b1,ff,n1}', 'a1', 'upd')$q$,
  (SELECT 'IDENTIQUES : ' || pg_temp.t($s$UPDATE inv.plot_revision SET source_locator = 'x' WHERE id = '5e450008-0000-0000-0000-0000000000a1'$s$)));
SELECT th.expect_value('S1R-U2-' || n, t || ' : mise à jour légitime vers une autre pièce accessible : acceptée',
  format('SELECT pg_temp.r(%s, %L, %L, %L)', n, 'n1', 'a1', 'upd'), 'OK n=1') FROM tpl WHERE n <= 6 ORDER BY n;
SELECT th.expect_value('S1R-K1-' || n, t || ' : ligne citant une pièce confidentielle posée par un gestionnaire : Carol peut la corriger sans changer la pièce',
  format('SELECT pg_temp.t(%L)', keep), 'OK n=1') FROM tpl WHERE n <= 6 ORDER BY n;

------------------------------------------------------------------------------
-- S1R-D / S1R-B — lecture seule, autre organisation : réponses historiques inchangées
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1R-D1-' || n, t || ' : Dave (lecture seule, lecture sur PA2) : refus historique (RLS), identique quelle que soit la pièce',
  format('SELECT pg_temp.rs(%s, %L, %L, %L)', n, '{a1,a2,b1,ff}', 'a2', 'insx'), 'IDENTIQUES : ' || x_dave) FROM tpl ORDER BY n;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('S1R-B1-' || n, t || ' : Bob (gestionnaire de B) écrivant dans A : réponse historique, identique quelle que soit la pièce',
  format('SELECT pg_temp.rs(%s, %L, %L, %L)', n, '{a1,a2,b1,ff}', 'a1', 'insx'), 'IDENTIQUES : ' || x_bob) FROM tpl ORDER BY n;

------------------------------------------------------------------------------
-- S1R-M — Alice (gestionnaire de A) : droits conservés, plus d'indice sur les pièces de B
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1R-M1-' || n, t || ' : gestionnaire : pièce confidentielle de son organisation acceptée (légitime)',
  format('SELECT pg_temp.r(%s, %L, %L, %L)', n, 'a2', 'a1', 'ins'), 'OK n=1') FROM tpl ORDER BY n;
SELECT th.expect_value('S1R-M2-' || n, t || ' : gestionnaire : pièce de B et pièce inexistante : refus IDENTIQUE (le nom de la clé ne trahit plus l''existence)',
  format('SELECT pg_temp.rs(%s, %L, %L, %L)', n, '{b1,ff}', 'a1', 'ins'), 'IDENTIQUES : ' || pg_temp.msg(t)) FROM tpl ORDER BY n;
SELECT th.expect_value('S1R-M3-' || n, t || ' : gestionnaire : mise à jour vers une pièce de B ou inexistante : refus IDENTIQUE ; vers la confidentielle : acceptée',
  format('SELECT pg_temp.rs(%s, %L, %L, %L) || '' / '' || pg_temp.r(%s, %L, %L, %L)', n, '{b1,ff}', 'a1', 'upd', n, 'a2', 'a1', 'upd'),
  'IDENTIQUES : ' || pg_temp.msg(t) || ' / OK n=1') FROM tpl WHERE n <= 6 ORDER BY n;

------------------------------------------------------------------------------
-- S1R-E — gov.data_export (9e référence) : aucun défaut confirmé, comportement historique inchangé
------------------------------------------------------------------------------
CREATE FUNCTION pg_temp.ex(a text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.t(format($s$INSERT INTO gov.data_export (organization_id, requested_by, scope, format, attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', '{}', 'pdf', %L)$s$, (SELECT id FROM att WHERE k = a))) $$;
GRANT EXECUTE ON FUNCTION pg_temp.ex(text) TO foret_app;
SELECT th.expect_value('S1R-E1', 'gov.data_export : gestionnaire : fichier confidentiel accepté ; fichier de B et inexistant : réponse historique IDENTIQUE (seule la clé composite existe)',
  $q$SELECT pg_temp.ex('a2') || ' / ' || pg_temp.same(ARRAY[pg_temp.ex('b1'), pg_temp.ex('ff')])$q$,
  'OK n=1 / IDENTIQUES : 23503 insert or update on table "data_export" violates foreign key constraint "data_export_attachment_same_org_fkey"');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1R-E2', 'gov.data_export : collaboratrice : écriture refusée (RLS, gestionnaires seulement), identique quelle que soit la pièce ; mise à jour sans effet',
  $q$SELECT pg_temp.same(ARRAY[pg_temp.ex('a1'), pg_temp.ex('a2'), pg_temp.ex('b1'), pg_temp.ex('ff')]) || ' / ' ||
            pg_temp.t($s$UPDATE gov.data_export SET attachment_id = '10000000-0000-0000-0000-0000000000a2' WHERE id = '5e450010-0000-0000-0000-0000000000a1'$s$)$q$,
  'IDENTIQUES : 42501 new row violates row-level security policy for table "data_export" / OK n=0');

------------------------------------------------------------------------------
-- S1R-N — aucune modification sur refus
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
CREATE FUNCTION pg_temp.cnt(q text) RETURNS text LANGUAGE plpgsql AS $$ DECLARE v text; BEGIN EXECUTE q INTO v; RETURN v; END $$;
GRANT EXECUTE ON FUNCTION pg_temp.cnt(text) TO foret_app;
SELECT th.expect_value('S1R-N01', 'Aucune ligne ne cite une pièce de B ou inexistante ; pièce des lignes légitimes = dernière mise à jour acceptée (a2, posée par la gestionnaire ; a1 pour le lot et la révision) ; lignes confidentielles inchangées (a2) ; export inchangé (a1)',
  $q$SELECT string_agg(split_part(t, '.', 2) || ':' ||
            pg_temp.cnt(format('SELECT count(*) FROM %s WHERE %I IN (''10000000-0000-0000-0000-0000000000b1'', ''10000000-0000-0000-0000-0000000000ff'')', t, c)) || ':' ||
            pg_temp.cnt(format('SELECT right(%I::text, 2) FROM %s WHERE id = ''5e45000%s-0000-0000-0000-0000000000a1''', c, t, n)) || ':' ||
            coalesce(pg_temp.cnt(format('SELECT right(%I::text, 2) FROM %s WHERE id = ''5e45000%s-0000-0000-0000-0000000000c2''', c, t, n)), '-'), ',' ORDER BY n)
       || '|' || (SELECT right(attachment_id::text, 2) FROM gov.data_export WHERE id = '5e450010-0000-0000-0000-0000000000a1')
       FROM tpl$q$,
  'geo_import:0:a2:a2,property_commitment:0:a2:a2,data_provenance:0:a2:a2,reconstruction_finding:0:a2:a2,declared_stand_description:0:a2:a2,inventory_campaign:0:a2:a2,import_batch:0:a1:-,plot_revision:0:a1:-|a1');

RESET ROLE;
SELECT th.expect_value('S1R-99', 'Transaction de test annulée (aucune donnée persistée)', $q$SELECT 'ok'$q$, 'ok');
ROLLBACK;
