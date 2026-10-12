-- Étape 5D-D1-16 — durcissement des références vers core.attachment (0025). Partie NON spatiale.
-- Pour chaque référence : pièce de la même organisation acceptée ; pièce d'une autre organisation refusée à l'INSERT ;
-- changement de référence par UPDATE refusé ; NULL accepté là où il l'était ; changements d'organisation ; non-régression
-- des protections antérieures. Structure : clés composites exactes, garde d'immuabilité, migrations antérieures.
-- Données SYNTHÉTIQUES (préfixe d116…) ; aucune donnée réelle ; une seule transaction annulée (D116-99).
-- Dépend des données de test validées par les fichiers précédents (organisations A / B, step4 : protocole d'inventaire).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

------------------------------------------------------------------------------
-- D116-S — structure
------------------------------------------------------------------------------
SELECT th.expect_value('D116-S01', 'Migrations : 0025 appliquée ; 0001 → 0024 inchangées (empreinte de l''ensemble) ; 0023 et 0024 inchangées',
  $q$SELECT (SELECT status FROM meta.schema_migration WHERE version = '0025_attachment_fk_hardening') || '|' ||
            (SELECT md5(string_agg(version || ':' || sha256, '|' ORDER BY version COLLATE "C")) FROM meta.schema_migration WHERE version < '0025') || '|' ||
            (SELECT string_agg(left(sha256, 8), ',' ORDER BY version COLLATE "C") FROM meta.schema_migration WHERE version IN ('0023_pedo_foundation', '0024_safe_pedo_references'))$q$,
  'APPLIED|f9a86f3807590e5860b95e9d83276733|59855b66,e71a85e1');
SELECT th.expect_value('D116-S02', 'Cible des clés composites : UNIQUE (id, organization_id) sur core.attachment',
  $q$SELECT pg_get_constraintdef(oid) FROM pg_constraint WHERE conrelid = 'core.attachment'::regclass AND conname = 'attachment_id_organization_key'$q$,
  'UNIQUE (id, organization_id)');

-- Une clé composite par référence : définition exacte (colonnes, cible, MATCH SIMPLE, NO ACTION), validée, non différable.
CREATE TEMP TABLE d116_ref (n int, rel text, col text, fk text) ON COMMIT DROP;
INSERT INTO d116_ref VALUES
  (1, 'core.attachment_link', 'attachment_id', 'attachment_link_attachment_same_org_fkey'),
  (2, 'core.geo_import', 'original_attachment_id', 'geo_import_original_attachment_same_org_fkey'),
  (3, 'core.property_commitment', 'attachment_id', 'property_commitment_attachment_same_org_fkey'),
  (4, 'core.data_provenance', 'source_attachment_id', 'data_provenance_source_attachment_same_org_fkey'),
  (5, 'core.reconstruction_finding', 'source_attachment_id', 'reconstruction_finding_source_attachment_same_org_fkey'),
  (6, 'core.declared_stand_description', 'source_attachment_id', 'declared_stand_description_source_attachment_same_org_fkey'),
  (7, 'inv.inventory_campaign', 'source_attachment_id', 'inventory_campaign_source_attachment_same_org_fkey'),
  (8, 'inv.import_batch', 'source_attachment_id', 'import_batch_source_attachment_same_org_fkey'),
  (9, 'inv.plot_revision', 'source_attachment_id', 'plot_revision_source_attachment_same_org_fkey'),
  (11, 'inv.stand_state', 'source_attachment_id', 'stand_state_source_attachment_same_org_fkey'),
  (12, 'core.soil_observation', 'source_attachment_id', 'soil_observation_source_attachment_same_org_fkey'),
  (13, 'core.soil_measurement', 'source_attachment_id', 'soil_measurement_source_attachment_same_org_fkey'),
  (14, 'core.site_topography_observation', 'source_attachment_id', 'site_topography_observation_source_attachment_same_org_fkey'),
  (15, 'gov.data_export', 'attachment_id', 'data_export_attachment_same_org_fkey');
GRANT SELECT ON d116_ref TO foret_app;
DO $$
DECLARE r record; got text;
BEGIN
  FOR r IN SELECT * FROM d116_ref ORDER BY n LOOP
    SELECT pg_get_constraintdef(k.oid) || '|' || k.convalidated || '|' || k.condeferrable
      INTO got FROM pg_constraint k WHERE k.conrelid = r.rel::regclass AND k.conname = r.fk AND k.contype = 'f';
    PERFORM th.report(format('D116-R%s-S', lpad(r.n::text, 2, '0')), format('Clé composite exacte, validée, non différable : %s.%s', r.rel, r.col),
      format('pg_constraint %s', r.fk),
      format('FOREIGN KEY (%s, organization_id) REFERENCES core.attachment(id, organization_id)|true|false', r.col), got);
  END LOOP;
END $$;
SELECT th.expect_value('D116-S03', 'Les 14 clés simples historiques vers core.attachment(id) sont conservées ; 14 clés composites ; aucune autre clé vers core.attachment',
  $q$SELECT count(*) FILTER (WHERE array_length(conkey, 1) = 1) || '|' || count(*) FILTER (WHERE array_length(conkey, 1) = 2) || '|' || count(*)
     FROM pg_constraint WHERE contype = 'f' AND confrelid = 'core.attachment'::regclass$q$, '14|14|28');
SELECT th.expect_value('D116-S04', 'Garde d''immuabilité de l''organisation d''une pièce : BEFORE UPDATE OF organization_id, par ligne, active ; fonction SECURITY INVOKER',
  $q$SELECT t.tgenabled::text || '|' || (t.tgtype & 2 > 0) || '|' || (t.tgtype & 1 > 0) || '|' || (t.tgtype & 16 > 0) || '|' ||
            (SELECT string_agg(a.attname, ',') FROM pg_attribute a WHERE a.attrelid = t.tgrelid AND a.attnum = ANY (t.tgattr::int2[])) || '|' || p.prosecdef
     FROM pg_trigger t JOIN pg_proc p ON p.oid = t.tgfoid WHERE t.tgrelid = 'core.attachment'::regclass AND t.tgname = 'attachment_organization_immutable'$q$,
  'O|true|true|true|organization_id|false');
SELECT th.expect_value('D116-S05', 'Aucune fonction SECURITY DEFINER nouvelle : la seule fonction de 0025 est SECURITY INVOKER',
  $q$SELECT count(*) || '|' || count(*) FILTER (WHERE prosecdef) FROM pg_proc WHERE oid = 'core.forbid_attachment_organization_change()'::regprocedure$q$, '1|0');
SELECT th.expect_value('D116-S06', 'Protections antérieures conservées : triggers de contrôle d''organisation (lien de pièce, documents sources, peuplement, sol, topographie)',
  $q$SELECT string_agg(tgrelid::regclass::text || ':' || tgname || ':' || tgenabled::text, ',' ORDER BY tgrelid::regclass::text COLLATE "C", tgname COLLATE "C") FROM pg_trigger
     WHERE NOT tgisinternal AND tgname IN ('attachment_link_org', 'source_document_attachment', 'stand_state_b_before', 'soil_observation_b_before', 'site_topography_observation_b_before')$q$,
  'core.attachment_link:attachment_link_org:O,core.site_topography_observation:site_topography_observation_b_before:O,core.soil_observation:soil_observation_b_before:O,corpus.source_document:source_document_attachment:O,inv.stand_state:stand_state_b_before:O');
SELECT th.expect_value('D116-C00', 'Base de test : aucune référence non NULL vers une pièce absente ou d''une autre organisation (15 références, dont les documents sources du corpus)',
  $q$SELECT (SELECT count(*) FROM core.attachment_link t WHERE NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM core.geo_import t WHERE t.original_attachment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.original_attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM core.property_commitment t WHERE t.attachment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM core.data_provenance t WHERE t.source_attachment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.source_attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM core.reconstruction_finding t WHERE t.source_attachment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.source_attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM core.declared_stand_description t WHERE NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.source_attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM inv.inventory_campaign t WHERE t.source_attachment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.source_attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM inv.import_batch t WHERE t.source_attachment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.source_attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM inv.plot_revision t WHERE t.source_attachment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.source_attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM corpus.source_document t WHERE t.attachment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM inv.stand_state t WHERE t.source_attachment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.source_attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM core.soil_observation t WHERE t.source_attachment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.source_attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM core.soil_measurement t WHERE t.source_attachment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.source_attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM core.site_topography_observation t WHERE t.source_attachment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.source_attachment_id AND a.organization_id = t.organization_id))
          + (SELECT count(*) FROM gov.data_export t WHERE t.attachment_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.attachment_id AND a.organization_id = t.organization_id))$q$, '0');

------------------------------------------------------------------------------
-- Données de départ (synthétiques)
------------------------------------------------------------------------------
-- Pièce de B (bob), pièces de A (alice) ; propriété, parcelle, UG et version d'UG de A.
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.attachment (id, organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES
  ('d116b000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000b1', 'document', 'b/d116-1.pdf', repeat('7', 64), 'application/pdf', 100, 'public');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.attachment (id, organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES
  ('d116a000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'document', 'a/d116-1.pdf', repeat('8', 64), 'application/pdf', 100, 'public'),
  ('d116a000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'document', 'a/d116-2.pdf', repeat('9', 64), 'application/pdf', 100, 'public'),
  ('d116a000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'photo', 'a/d116-3.jpg', repeat('6', 64), 'image/jpeg', 100, 'public');
INSERT INTO core.property (id, organization_id, name) VALUES ('d1160000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété D1-16 (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('d1160001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'D116-P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('d1160002-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1160001-0000-0000-0000-0000000000a1', 'D116U');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('d1160003-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1160002-0000-0000-0000-0000000000a1',
          'd1160001-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'D116U', 'document');

-- Raccourcis (texte) : A = organisation A, P = propriété de test, PA = pièce de A, PB = pièce de B.
-- PA  = d116a000-0000-0000-0000-000000000001 ; PA2 = …0002 (citée nulle part) ; PA3 = …0003 ; PB = d116b000-0000-0000-0000-000000000001.

------------------------------------------------------------------------------
-- D116-R01 — core.attachment_link.attachment_id (trigger préexistant + clé composite)
------------------------------------------------------------------------------
SELECT th.expect_value('D116-R01-I1', 'Lien vers une pièce de la même organisation accepté',
  $q$WITH i AS (INSERT INTO core.attachment_link (id, organization_id, attachment_id, entity_type, entity_id) VALUES
     ('d1165001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd116a000-0000-0000-0000-000000000001', 'property', 'd1160000-0000-0000-0000-0000000000a1') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R01-I2', 'Lien vers une pièce de B refusé (trigger préexistant, 42501)',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd116b000-0000-0000-0000-000000000001', 'property', 'd1160000-0000-0000-0000-0000000000a1')$q$, '42501');
SELECT th.expect_error('D116-R01-U1', 'UPDATE du lien vers une pièce de B refusé',
  $q$UPDATE core.attachment_link SET attachment_id = 'd116b000-0000-0000-0000-000000000001' WHERE id = 'd1165001-0000-0000-0000-000000000001'$q$, '42501');

------------------------------------------------------------------------------
-- D116-R02 — core.geo_import.original_attachment_id (aucune protection avant 0025)
------------------------------------------------------------------------------
SELECT th.expect_value('D116-R02-I1', 'Import géographique avec fichier d''origine de la même organisation accepté',
  $q$WITH i AS (INSERT INTO core.geo_import (id, organization_id, source_kind, source_label, original_attachment_id, original_sha256, source_crs, target_crs, operator_id) VALUES
     ('d1165002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'geojson', 'Import D1-16 (test)', 'd116a000-0000-0000-0000-000000000001', repeat('8', 64),
      'EPSG:2154', 'EPSG:2154', '00000000-0000-0000-0000-0000000000a2') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R02-I2', 'Import géographique avec fichier d''origine de B refusé (clé composite)',
  $q$INSERT INTO core.geo_import (organization_id, source_kind, source_label, original_attachment_id, original_sha256, source_crs, target_crs, operator_id) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'geojson', 'x', 'd116b000-0000-0000-0000-000000000001', repeat('7', 64), 'EPSG:2154', 'EPSG:2154', '00000000-0000-0000-0000-0000000000a2')$q$, '23503');
SELECT th.expect_value('D116-R02-N', 'NULL accepté (tracé dessiné sans fichier d''origine)',
  $q$WITH i AS (INSERT INTO core.geo_import (organization_id, source_kind, source_label, source_crs, target_crs, operator_id) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'drawn', 'Tracé D1-16 (test)', 'EPSG:2154', 'EPSG:2154', '00000000-0000-0000-0000-0000000000a2') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R02-U1', 'UPDATE vers une pièce de B refusé',
  $q$UPDATE core.geo_import SET original_attachment_id = 'd116b000-0000-0000-0000-000000000001' WHERE id = 'd1165002-0000-0000-0000-000000000001'$q$, '23503');

------------------------------------------------------------------------------
-- D116-R03 — core.property_commitment.attachment_id
------------------------------------------------------------------------------
SELECT th.expect_value('D116-R03-I1', 'Engagement avec pièce de la même organisation accepté',
  $q$WITH i AS (INSERT INTO core.property_commitment (id, organization_id, property_id, kind, label, attachment_id) VALUES
     ('d1165003-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'other', 'Engagement D1-16 (test)', 'd116a000-0000-0000-0000-000000000001') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R03-I2', 'Engagement avec pièce de B refusé',
  $q$INSERT INTO core.property_commitment (organization_id, property_id, kind, label, attachment_id) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'other', 'x', 'd116b000-0000-0000-0000-000000000001')$q$, '23503');
SELECT th.expect_value('D116-R03-N', 'NULL accepté (engagement sans pièce)',
  $q$WITH i AS (INSERT INTO core.property_commitment (organization_id, property_id, kind, label) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'other', 'Sans pièce (test)') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R03-U1', 'UPDATE vers une pièce de B refusé',
  $q$UPDATE core.property_commitment SET attachment_id = 'd116b000-0000-0000-0000-000000000001' WHERE id = 'd1165003-0000-0000-0000-000000000001'$q$, '23503');

------------------------------------------------------------------------------
-- D116-R04 — core.data_provenance.source_attachment_id (provenance champ par champ, D1)
------------------------------------------------------------------------------
SELECT th.expect_value('D116-R04-I1', 'Provenance avec pièce source de la même organisation acceptée (méthode de transcription)',
  $q$WITH i AS (INSERT INTO core.data_provenance (id, organization_id, property_id, entity_type, entity_id, field_name, value_text, source_attachment_id, page, locator, excerpt, method) VALUES
     ('d1165004-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'property', 'd1160000-0000-0000-0000-0000000000a1',
      'name', 'Propriété D1-16', 'd116a000-0000-0000-0000-000000000001', 1, 'p. 1, titre', 'Propriété D1-16', 'manual_transcription') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R04-I2', 'Provenance avec pièce source de B refusée',
  $q$INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, source_attachment_id, locator, method) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'property', 'd1160000-0000-0000-0000-0000000000a1', 'name', 'd116b000-0000-0000-0000-000000000001', 'x', 'manual_transcription')$q$, '23503');
SELECT th.expect_error('D116-R04-I3', 'Provenance avec pièce inexistante refusée avec le même code qu''une pièce de B (aucun indice sur l''existence d''une pièce étrangère)',
  $q$INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, source_attachment_id, locator, method) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'property', 'd1160000-0000-0000-0000-0000000000a1', 'name', 'd116ffff-0000-0000-0000-000000000001', 'x', 'manual_transcription')$q$, '23503');
SELECT th.expect_value('D116-R04-N', 'NULL accepté pour une déclaration de l''utilisateur (règle préexistante inchangée)',
  $q$WITH i AS (INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, value_text, locator, excerpt, method, recorded_by) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'property', 'd1160000-0000-0000-0000-0000000000a1', 'name', 'x', 'déclaration', 'dit par l''utilisateur', 'user_statement',
      '00000000-0000-0000-0000-0000000000a2') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R04-N2', 'Règle préexistante : transcription sans pièce toujours refusée (23514)',
  $q$INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, locator, method) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'property', 'd1160000-0000-0000-0000-0000000000a1', 'name', 'x', 'manual_transcription')$q$, '23514');
SELECT th.expect_error('D116-R04-U1', 'UPDATE de la pièce source vers une pièce de B refusé',
  $q$UPDATE core.data_provenance SET source_attachment_id = 'd116b000-0000-0000-0000-000000000001' WHERE id = 'd1165004-0000-0000-0000-000000000001'$q$, '23503');
SELECT th.expect_value('D116-R04-U2', 'UPDATE vers une autre pièce de la même organisation accepté',
  $q$WITH u AS (UPDATE core.data_provenance SET source_attachment_id = 'd116a000-0000-0000-0000-000000000003' WHERE id = 'd1165004-0000-0000-0000-000000000001' RETURNING 1) SELECT count(*)::text FROM u$q$, '1');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('D116-R04-L1', 'RLS : B ne voit pas la provenance de A', $q$SELECT count(*)::text FROM core.data_provenance WHERE id = 'd1165004-0000-0000-0000-000000000001'$q$, '0');
SELECT th.expect_error('D116-R04-L2', 'RLS : B ne peut pas écrire une provenance au nom de A',
  $q$INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, source_attachment_id, locator, method) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'property', 'd1160000-0000-0000-0000-0000000000a1', 'name', 'd116a000-0000-0000-0000-000000000001', 'x', 'manual_transcription')$q$, '42501');
SELECT th.expect_error('D116-R04-L3', 'B ne peut pas citer une pièce de A dans sa propre provenance, même en connaissant son identifiant',
  $q$INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, source_attachment_id, locator, method) VALUES
     ('00000000-0000-0000-0000-0000000000b1', '30000000-0000-0000-0000-0000000000b1', 'property', '30000000-0000-0000-0000-0000000000b1', 'name', 'd116a000-0000-0000-0000-000000000001', 'x', 'manual_transcription')$q$, '23503');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

------------------------------------------------------------------------------
-- D116-R05 — core.reconstruction_finding.source_attachment_id
------------------------------------------------------------------------------
SELECT th.expect_value('D116-R05-I1', 'Constat de reconstitution avec pièce de la même organisation accepté',
  $q$WITH i AS (INSERT INTO core.reconstruction_finding (id, organization_id, property_id, kind, code, message, source_attachment_id) VALUES
     ('d1165005-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'ambiguity', 'D116_TEST', 'Constat de test', 'd116a000-0000-0000-0000-000000000001') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R05-I2', 'Constat avec pièce de B refusé',
  $q$INSERT INTO core.reconstruction_finding (organization_id, property_id, kind, code, message, source_attachment_id) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'ambiguity', 'D116_X', 'x', 'd116b000-0000-0000-0000-000000000001')$q$, '23503');
SELECT th.expect_value('D116-R05-N', 'NULL accepté',
  $q$WITH i AS (INSERT INTO core.reconstruction_finding (organization_id, property_id, kind, code, message) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'missing', 'D116_NULL', 'Sans pièce') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R05-U1', 'UPDATE vers une pièce de B refusé',
  $q$UPDATE core.reconstruction_finding SET source_attachment_id = 'd116b000-0000-0000-0000-000000000001' WHERE id = 'd1165005-0000-0000-0000-000000000001'$q$, '23503');

------------------------------------------------------------------------------
-- D116-R06 — core.declared_stand_description.source_attachment_id (NOT NULL)
------------------------------------------------------------------------------
SELECT th.expect_value('D116-R06-I1', 'Description déclarée avec pièce de la même organisation acceptée',
  $q$WITH i AS (INSERT INTO core.declared_stand_description (id, organization_id, property_id, source_attachment_id, type_code_as_written, label_as_written, locator) VALUES
     ('d1165006-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd116a000-0000-0000-0000-000000000001', 'D116', 'Type D1-16 (test)', 'p. 2') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R06-I2', 'Description déclarée avec pièce de B refusée',
  $q$INSERT INTO core.declared_stand_description (organization_id, property_id, source_attachment_id, type_code_as_written, label_as_written, locator) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd116b000-0000-0000-0000-000000000001', 'D116X', 'x', 'x')$q$, '23503');
SELECT th.expect_error('D116-R06-N', 'NULL toujours refusé (colonne NOT NULL préexistante)',
  $q$INSERT INTO core.declared_stand_description (organization_id, property_id, type_code_as_written, label_as_written, locator) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'D116N', 'x', 'x')$q$, '23502');
SELECT th.expect_error('D116-R06-U1', 'UPDATE vers une pièce de B refusé',
  $q$UPDATE core.declared_stand_description SET source_attachment_id = 'd116b000-0000-0000-0000-000000000001' WHERE id = 'd1165006-0000-0000-0000-000000000001'$q$, '23503');

------------------------------------------------------------------------------
-- D116-R07 / R08 / R09 — inventaire (campagne, lot d'import, révision de placette)
------------------------------------------------------------------------------
SELECT th.expect_value('D116-R07-I1', 'Campagne avec pièce de la même organisation acceptée',
  $q$WITH i AS (INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label, primary_protocol_version_id, source_attachment_id) VALUES
     ('d1165007-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'D116_CAMP', 'Campagne D1-16 (test)',
      '42000001-0000-0000-0000-000000000001', 'd116a000-0000-0000-0000-000000000001') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R07-I2', 'Campagne avec pièce de B refusée',
  $q$INSERT INTO inv.inventory_campaign (organization_id, property_id, code, label, primary_protocol_version_id, source_attachment_id) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'D116_X', 'x', '42000001-0000-0000-0000-000000000001', 'd116b000-0000-0000-0000-000000000001')$q$, '23503');
SELECT th.expect_value('D116-R07-N', 'NULL accepté',
  $q$WITH i AS (INSERT INTO inv.inventory_campaign (organization_id, property_id, code, label, primary_protocol_version_id) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'D116_NULL', 'Sans pièce', '42000001-0000-0000-0000-000000000001') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R07-U1', 'UPDATE vers une pièce de B refusé',
  $q$UPDATE inv.inventory_campaign SET source_attachment_id = 'd116b000-0000-0000-0000-000000000001' WHERE id = 'd1165007-0000-0000-0000-000000000001'$q$, '23503');

SELECT th.expect_value('D116-R08-I1', 'Lot d''import avec pièce de la même organisation accepté',
  $q$WITH i AS (INSERT INTO inv.import_batch (id, organization_id, property_id, campaign_id, source_description, parser_name, parser_version, source_attachment_id) VALUES
     ('d1165008-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1165007-0000-0000-0000-000000000001',
      'Lot D1-16 (test)', 'test', '1', 'd116a000-0000-0000-0000-000000000001') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R08-I2', 'Lot d''import avec pièce de B refusé',
  $q$INSERT INTO inv.import_batch (organization_id, property_id, campaign_id, source_description, parser_name, parser_version, source_attachment_id) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1165007-0000-0000-0000-000000000001', 'x', 'test', '1', 'd116b000-0000-0000-0000-000000000001')$q$, '23503');
SELECT th.expect_error('D116-R08-U1', 'UPDATE de la pièce d''un lot refusé (garde préexistante du lot, 42501)',
  $q$UPDATE inv.import_batch SET source_attachment_id = 'd116b000-0000-0000-0000-000000000001' WHERE id = 'd1165008-0000-0000-0000-000000000001'$q$, '42501');

INSERT INTO inv.plot (id, organization_id, property_id, campaign_id) VALUES
  ('d1165009-0000-0000-0000-000000000000', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1165007-0000-0000-0000-000000000001'),
  ('d1165009-0000-0000-0000-0000000000ff', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1165007-0000-0000-0000-000000000001');
SELECT th.expect_value('D116-R09-I1', 'Révision de placette avec pièce de la même organisation acceptée',
  $q$WITH i AS (INSERT INTO inv.plot_revision (id, organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator, source_attachment_id) VALUES
     ('d1165009-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1165007-0000-0000-0000-000000000001',
      'd1165009-0000-0000-0000-000000000000', 1, 'd1165008-0000-0000-0000-000000000001', '42000001-0000-0000-0000-000000000001', 'plot_sheet', 'Feuille!A1', 'd116a000-0000-0000-0000-000000000001') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R09-I2', 'Révision de placette avec pièce de B refusée',
  $q$INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator, source_attachment_id) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1165007-0000-0000-0000-000000000001', 'd1165009-0000-0000-0000-0000000000ff', 1,
      'd1165008-0000-0000-0000-000000000001', '42000001-0000-0000-0000-000000000001', 'plot_sheet', 'x', 'd116b000-0000-0000-0000-000000000001')$q$, '23503');
SELECT th.expect_error('D116-R09-U1', 'UPDATE d''une révision refusé (immuabilité préexistante, 42501)',
  $q$UPDATE inv.plot_revision SET source_attachment_id = 'd116b000-0000-0000-0000-000000000001' WHERE id = 'd1165009-0000-0000-0000-000000000001'$q$, '42501');

------------------------------------------------------------------------------
-- D116-R11 / R12 / R13 / R14 — peuplement, sol, mesures, topographie (enregistrements immuables)
------------------------------------------------------------------------------
SELECT th.expect_value('D116-R11-I1', 'État de peuplement documentaire avec pièce de la même organisation accepté',
  $q$WITH i AS (INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, source_attachment_id, observed_on, confidence) VALUES
     ('d1165011-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1160003-0000-0000-0000-0000000000a1',
      'DOCUMENTARY', 'd116a000-0000-0000-0000-000000000001', '2026-01-15', 'LOW') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R11-I2', 'État de peuplement avec pièce de B refusé (trigger préexistant, 42501)',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_attachment_id, observed_on, confidence) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1160003-0000-0000-0000-0000000000a1', 'DOCUMENTARY', 'd116b000-0000-0000-0000-000000000001', '2026-01-15', 'LOW')$q$, '42501');

SELECT th.expect_value('D116-R12-I1', 'Observation de sol documentaire avec pièce de la même organisation acceptée',
  $q$WITH i AS (INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_attachment_id, observed_on, observation_type, confidence) VALUES
     ('d1165012-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1160003-0000-0000-0000-0000000000a1',
      'DOCUMENT_TRANSCRIPTION', 'd116a000-0000-0000-0000-000000000001', '2026-01-15', 'AUGER', 'LOW') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R12-I2', 'Observation de sol avec pièce de B refusée (trigger préexistant, 42501)',
  $q$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, source_attachment_id, observed_on, observation_type, confidence) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1160003-0000-0000-0000-0000000000a1', 'DOCUMENT_TRANSCRIPTION', 'd116b000-0000-0000-0000-000000000001', '2026-01-15', 'AUGER', 'LOW')$q$, '42501');

SELECT th.expect_value('D116-R13-I1', 'Mesure de sol transcrite avec pièce de la même organisation acceptée',
  $q$WITH i AS (INSERT INTO core.soil_measurement (id, organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, method_kind, method_as_written, medium,
                                              measured_on, source_attachment_id, confidence) VALUES
     ('d1165013-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1165012-0000-0000-0000-000000000001',
      'DOCUMENT_TRANSCRIPTION', 'PH', 5.2, 'LABORATORY', 'pH eau (test)', 'WATER', '2026-01-15', 'd116a000-0000-0000-0000-000000000001', 'LOW') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R13-I2', 'Mesure de sol avec pièce de B refusée (AUCUNE protection avant 0025 : clé composite)',
  $q$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, method_kind, method_as_written, medium,
                                       measured_on, source_attachment_id, confidence) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1165012-0000-0000-0000-000000000001', 'DOCUMENT_TRANSCRIPTION', 'PH', 5.2, 'LABORATORY', 'x', 'WATER',
      '2026-01-15', 'd116b000-0000-0000-0000-000000000001', 'LOW')$q$, '23503');
SELECT th.expect_value('D116-R13-N', 'NULL accepté (mesure transcrite avec localisation sans pièce)',
  $q$WITH i AS (INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, method_kind, method_as_written, medium,
                                              measured_on, source_locator, confidence) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1165012-0000-0000-0000-000000000001', 'DOCUMENT_TRANSCRIPTION', 'PH', 5.3, 'LABORATORY', 'x', 'WATER',
      '2026-01-15', 'rapport p. 3', 'LOW') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');

SELECT th.expect_value('D116-R14-I1', 'Relevé topographique documentaire avec pièce de la même organisation accepté',
  $q$WITH i AS (INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_attachment_id, observed_on, confidence) VALUES
     ('d1165014-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1160003-0000-0000-0000-0000000000a1',
      'DOCUMENT_TRANSCRIPTION', 'd116a000-0000-0000-0000-000000000001', '2026-01-15', 'LOW') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R14-I2', 'Relevé topographique avec pièce de B refusé (trigger préexistant, 42501)',
  $q$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_attachment_id, observed_on, confidence) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1160003-0000-0000-0000-0000000000a1', 'DOCUMENT_TRANSCRIPTION', 'd116b000-0000-0000-0000-000000000001', '2026-01-15', 'LOW')$q$, '42501');

------------------------------------------------------------------------------
-- D116-R15 — gov.data_export.attachment_id (aucune clé étrangère avant 0025)
------------------------------------------------------------------------------
SELECT th.expect_value('D116-R15-I1', 'Export avec fichier de la même organisation accepté',
  $q$WITH i AS (INSERT INTO gov.data_export (id, organization_id, requested_by, scope, format, attachment_id) VALUES
     ('d1165015-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', '{}', 'pdf', 'd116a000-0000-0000-0000-000000000003') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R15-I2', 'Export avec fichier de B refusé',
  $q$INSERT INTO gov.data_export (organization_id, requested_by, scope, format, attachment_id) VALUES
     ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', '{}', 'pdf', 'd116b000-0000-0000-0000-000000000001')$q$, '23503');
SELECT th.expect_error('D116-R15-I3', 'Export avec fichier inexistant refusé (existence désormais exigée)',
  $q$INSERT INTO gov.data_export (organization_id, requested_by, scope, format, attachment_id) VALUES
     ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', '{}', 'pdf', 'd116ffff-0000-0000-0000-000000000002')$q$, '23503');
SELECT th.expect_value('D116-R15-N', 'NULL accepté (export demandé, fichier pas encore produit)',
  $q$WITH i AS (INSERT INTO gov.data_export (organization_id, requested_by, scope, format) VALUES
     ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', '{}', 'csv') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D116-R15-U1', 'UPDATE vers un fichier de B refusé',
  $q$UPDATE gov.data_export SET attachment_id = 'd116b000-0000-0000-0000-000000000001' WHERE id = 'd1165015-0000-0000-0000-000000000001'$q$, '23503');

------------------------------------------------------------------------------
-- D116-O — changements d'organisation (propriétaire de la base : RLS contournée, intégrité maintenue)
------------------------------------------------------------------------------
RESET ROLE;
SET LOCAL ROLE foret_owner;
SELECT th.expect_error('D116-O01', 'Propriétaire : transfert d''une pièce citée vers B refusé (garde d''immuabilité)',
  $q$UPDATE core.attachment SET organization_id = '00000000-0000-0000-0000-0000000000b1' WHERE id = 'd116a000-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('D116-O02', 'Propriétaire : transfert d''une pièce citée nulle part refusé aussi (organisation d''une pièce immuable)',
  $q$UPDATE core.attachment SET organization_id = '00000000-0000-0000-0000-0000000000b1' WHERE id = 'd116a000-0000-0000-0000-000000000002'$q$, '42501');
SELECT th.expect_value('D116-O03', 'Autres modifications d''une pièce toujours possibles (légende)',
  $q$WITH u AS (UPDATE core.attachment SET caption = 'légende D1-16' WHERE id = 'd116a000-0000-0000-0000-000000000002' RETURNING 1) SELECT count(*)::text FROM u$q$, '1');
SELECT th.expect_error('D116-O04', 'Propriétaire : déplacer vers B une ligne qui cite une pièce de A refusé (export)',
  $q$UPDATE gov.data_export SET organization_id = '00000000-0000-0000-0000-0000000000b1' WHERE id = 'd1165015-0000-0000-0000-000000000001'$q$, '23503');
SELECT th.expect_error('D116-O05', 'Propriétaire : déplacer vers B un import géographique qui cite une pièce de A refusé',
  $q$UPDATE core.geo_import SET organization_id = '00000000-0000-0000-0000-0000000000b1' WHERE id = 'd1165002-0000-0000-0000-000000000001'$q$, '23503');
SELECT th.expect_value('D116-O06', 'Propriétaire : déplacer vers B un import sans pièce reste possible (NULL non contrôlé, comportement antérieur)',
  $q$WITH u AS (UPDATE core.geo_import SET organization_id = '00000000-0000-0000-0000-0000000000b1' WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND source_label = 'Tracé D1-16 (test)' RETURNING 1) SELECT count(*)::text FROM u$q$, '1');
SELECT th.expect_error('D116-O07', 'Propriétaire : rattacher une provenance à une pièce de B refusé (RLS contournée, clé composite active)',
  $q$UPDATE core.data_provenance SET source_attachment_id = 'd116b000-0000-0000-0000-000000000001' WHERE id = 'd1165004-0000-0000-0000-000000000001'$q$, '23503');
SELECT th.expect_error('D116-O08', 'Propriétaire : mesure de sol avec pièce de B refusée (RLS contournée)',
  $q$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, method_kind, method_as_written, medium,
                                       measured_on, source_attachment_id, confidence) VALUES
     ('00000000-0000-0000-0000-0000000000a1', 'd1160000-0000-0000-0000-0000000000a1', 'd1165012-0000-0000-0000-000000000001', 'DOCUMENT_TRANSCRIPTION', 'PH', 5.2, 'LABORATORY', 'x', 'WATER',
      '2026-01-15', 'd116b000-0000-0000-0000-000000000001', 'LOW')$q$, '23503');
SELECT th.expect_error('D116-O09', 'Propriétaire : enregistrements immuables (peuplement, sol, mesures, topographie) non modifiables, référence comprise',
  $q$UPDATE core.soil_measurement SET source_attachment_id = 'd116b000-0000-0000-0000-000000000001' WHERE id = 'd1165013-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('D116-O10', 'Suppression d''une pièce citée refusée (NO ACTION, comportement antérieur conservé)',
  $q$DELETE FROM core.attachment WHERE id = 'd116a000-0000-0000-0000-000000000003'$q$, '23503');

-- Défense en profondeur : garde d'immuabilité désactivée dans un point de sauvegarde, la clé composite suffit pour une
-- pièce citée par une référence durcie ; pour une pièce citée SEULEMENT par un document source du corpus réglementaire
-- (référence non modifiée, périmètre 5C figé), la garde est la seule protection contre un transfert ultérieur.
SAVEPOINT d116_depth;
ALTER TABLE core.attachment DISABLE TRIGGER attachment_organization_immutable;
SELECT th.expect_error('D116-O11', 'Sans la garde : transfert d''une pièce citée (export, provenance) refusé par la clé composite',
  $q$UPDATE core.attachment SET organization_id = '00000000-0000-0000-0000-0000000000b1' WHERE id = 'd116a000-0000-0000-0000-000000000003'$q$, '23503');
INSERT INTO corpus.source_document (id, rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, attachment_id, is_synthetic, scope, organization_id) VALUES
  ('d1165010-0000-0000-0000-000000000001', 'cnpf_technical', 'Émetteur fictif D1-16 (test)', 'D116_DOC', '1', 'guide_sylvicole', 'Document fictif D1-16', 'in_force',
   'd116a000-0000-0000-0000-000000000002', true, 'organization', '00000000-0000-0000-0000-0000000000a1');
SELECT th.expect_value('D116-O12', 'Sans la garde : une pièce citée seulement par un document source peut changer d''organisation (limite documentée : justifie la garde)',
  $q$WITH u AS (UPDATE core.attachment SET organization_id = '00000000-0000-0000-0000-0000000000b1' WHERE id = 'd116a000-0000-0000-0000-000000000002' RETURNING 1) SELECT count(*)::text FROM u$q$, '1');
ROLLBACK TO SAVEPOINT d116_depth;
SELECT th.expect_value('D116-O13', 'Après le point de sauvegarde : garde réactivée, pièce toujours dans A',
  $q$SELECT (SELECT tgenabled::text FROM pg_trigger WHERE tgrelid = 'core.attachment'::regclass AND tgname = 'attachment_organization_immutable') || '|' ||
            (SELECT organization_id FROM core.attachment WHERE id = 'd116a000-0000-0000-0000-000000000002')$q$, 'O|00000000-0000-0000-0000-0000000000a1');
SAVEPOINT d116_doc;
INSERT INTO corpus.source_document (id, rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, attachment_id, is_synthetic, scope, organization_id) VALUES
  ('d1165010-0000-0000-0000-000000000002', 'cnpf_technical', 'Émetteur fictif D1-16 (test)', 'D116_DOC2', '1', 'guide_sylvicole', 'Document fictif D1-16 (2)', 'in_force',
   'd116a000-0000-0000-0000-000000000002', true, 'organization', '00000000-0000-0000-0000-0000000000a1');
SELECT th.expect_error('D116-O14', 'Avec la garde : la pièce d''un document source ne peut pas changer d''organisation',
  $q$UPDATE core.attachment SET organization_id = '00000000-0000-0000-0000-0000000000b1' WHERE id = 'd116a000-0000-0000-0000-000000000002'$q$, '42501');
SELECT th.expect_error('D116-O15', 'Non-régression : document source avec pièce de B toujours refusé par son trigger préexistant',
  $q$INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, attachment_id, is_synthetic, scope, organization_id) VALUES
     ('cnpf_technical', 'x', 'D116_DOC3', '1', 'guide_sylvicole', 'x', 'in_force', 'd116b000-0000-0000-0000-000000000001', true, 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '42501');
ROLLBACK TO SAVEPOINT d116_doc;
RESET ROLE;

------------------------------------------------------------------------------
-- D116-L — non-régression RLS sur les pièces
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_error('D116-L01', 'Application : transfert de sa pièce vers B refusé (42501, comme avant 0025)',
  $q$UPDATE core.attachment SET organization_id = '00000000-0000-0000-0000-0000000000b1' WHERE id = 'd116a000-0000-0000-0000-000000000002'$q$, '42501');
SELECT th.expect_value('D116-L02', 'Application : A ne voit pas la pièce de B', $q$SELECT count(*)::text FROM core.attachment WHERE id = 'd116b000-0000-0000-0000-000000000001'$q$, '0');
RESET ROLE;

ROLLBACK;

SELECT th.expect_value('D116-99', 'Fichier sans effet résiduel : aucune pièce, propriété ni ligne de test D1-16 après ROLLBACK ; garde active',
  $q$SELECT (SELECT count(*) FROM core.attachment WHERE id::text LIKE 'd116%') || '|' || (SELECT count(*) FROM core.property WHERE id::text LIKE 'd116%') || '|' ||
            (SELECT count(*) FROM core.data_provenance WHERE id::text LIKE 'd116%') || '|' || (SELECT count(*) FROM gov.data_export WHERE id::text LIKE 'd116%') || '|' ||
            (SELECT tgenabled::text FROM pg_trigger WHERE tgrelid = 'core.attachment'::regclass AND tgname = 'attachment_organization_immutable')$q$, '0|0|0|0|O');
