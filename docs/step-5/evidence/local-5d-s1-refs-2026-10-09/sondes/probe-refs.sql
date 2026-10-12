-- Sonde 5D-S1 (décision 1) — les 9 références à core.attachment hors périmètre initial. Chemin applicatif réel
-- (foret_app + contexte + RLS). Transaction annulée. Identifiants fournis neutralisés (<uuid>).
-- Pièces : a1 = 10000000-…-a1 (A, publique), a2 = …-a2 (A, CONFIDENTIELLE), b1 = …-b1 (B), ff = inexistante.
-- A : PA1 (Carol en écriture), PA2 (Carol sans droit, Dave en lecture). Bob : gestionnaire de B déclarant A.
\set ON_ERROR_STOP 1
\pset format unaligned
\pset tuples_only on
BEGIN;
CREATE FUNCTION pg_temp.try(p text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE c int; BEGIN EXECUTE p; GET DIAGNOSTICS c = ROW_COUNT; RETURN 'OK n=' || c; EXCEPTION WHEN OTHERS THEN RETURN SQLSTATE || ' ' || SQLERRM; END $$;
CREATE FUNCTION pg_temp.n(t text) RETURNS text LANGUAGE sql AS $$
  SELECT regexp_replace(t, '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}', '<uuid>', 'g') $$;
CREATE TEMP TABLE tpl (n int, t text, ins text, upd text);
CREATE TEMP TABLE att (k text, id text);
INSERT INTO att VALUES ('a1', '10000000-0000-0000-0000-0000000000a1'), ('a2', '10000000-0000-0000-0000-0000000000a2'),
  ('b1', '10000000-0000-0000-0000-0000000000b1'), ('ff', '10000000-0000-0000-0000-0000000000ff');
-- {A} pièce, {P} propriété (suffixe a1 / a2), {S} suffixe de propriété. upd : mise à jour de la ligne légitime de Carol (PA1).
INSERT INTO tpl VALUES
 (1, 'core.geo_import',
  $s$INSERT INTO core.geo_import (organization_id, source_kind, source_label, original_attachment_id, original_sha256, source_crs, target_crs, operator_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'geojson', 'sonde', '{A}', repeat('a', 64), 'EPSG:2154', 'EPSG:2154', '00000000-0000-0000-0000-0000000000a3')$s$,
  $s$UPDATE core.geo_import SET original_attachment_id = '{A}' WHERE id = '5e450001-0000-0000-0000-0000000000a1'$s$),
 (2, 'core.property_commitment',
  $s$INSERT INTO core.property_commitment (organization_id, property_id, kind, label, attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', 'other', 'sonde', '{A}')$s$,
  $s$UPDATE core.property_commitment SET attachment_id = '{A}' WHERE id = '5e450002-0000-0000-0000-0000000000a1'$s$),
 (3, 'core.data_provenance',
  $s$INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, source_attachment_id, locator, method) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', 'property', '5e400000-0000-0000-0000-0000000000{S}', 'name', '{A}', 'x', 'manual_transcription')$s$,
  $s$UPDATE core.data_provenance SET source_attachment_id = '{A}' WHERE id = '5e450003-0000-0000-0000-0000000000a1'$s$),
 (4, 'core.reconstruction_finding',
  $s$INSERT INTO core.reconstruction_finding (organization_id, property_id, kind, code, message, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', 'ambiguity', 'SONDE', 'sonde', '{A}')$s$,
  $s$UPDATE core.reconstruction_finding SET source_attachment_id = '{A}' WHERE id = '5e450004-0000-0000-0000-0000000000a1'$s$),
 (5, 'core.declared_stand_description',
  $s$INSERT INTO core.declared_stand_description (organization_id, property_id, source_attachment_id, type_code_as_written, label_as_written, locator) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', '{A}', 'S' || substr(md5(random()::text), 1, 6), 'sonde', 'p. 1')$s$,
  $s$UPDATE core.declared_stand_description SET source_attachment_id = '{A}' WHERE id = '5e450005-0000-0000-0000-0000000000a1'$s$),
 (6, 'inv.inventory_campaign',
  $s$INSERT INTO inv.inventory_campaign (organization_id, property_id, code, label, primary_protocol_version_id, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', 'S' || substr(md5(random()::text), 1, 6), 'sonde', '42000001-0000-0000-0000-000000000001', '{A}')$s$,
  $s$UPDATE inv.inventory_campaign SET source_attachment_id = '{A}' WHERE id = '5e450006-0000-0000-0000-0000000000a1'$s$),
 (7, 'inv.import_batch',
  $s$INSERT INTO inv.import_batch (organization_id, property_id, campaign_id, source_description, parser_name, parser_version, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', '5e450006-0000-0000-0000-0000000000{S}', 'sonde', 'test', '1', '{A}')$s$,
  $s$UPDATE inv.import_batch SET source_attachment_id = '{A}' WHERE id = '5e450007-0000-0000-0000-0000000000a1'$s$),
 (8, 'inv.plot_revision',
  $s$WITH p AS (INSERT INTO inv.plot (organization_id, property_id, campaign_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000a1', '5e450006-0000-0000-0000-0000000000a1') RETURNING id) INSERT INTO inv.plot_revision (organization_id, property_id, campaign_id, plot_id, revision_no, import_batch_id, protocol_version_id, protocol_basis, source_locator, source_attachment_id) SELECT '00000000-0000-0000-0000-0000000000a1', '5e400000-0000-0000-0000-0000000000{S}', '5e450006-0000-0000-0000-0000000000{S}', p.id, 1, '5e450007-0000-0000-0000-0000000000{S}', '42000001-0000-0000-0000-000000000001', 'plot_sheet', 'Feuille!A1', '{A}' FROM p$s$,
  $s$UPDATE inv.plot_revision SET source_attachment_id = '{A}' WHERE plot_id = '5e450009-0000-0000-0000-0000000000a1'$s$),
 (9, 'gov.data_export',
  $s$INSERT INTO gov.data_export (organization_id, requested_by, scope, format, attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', '{}', 'pdf', '{A}')$s$,
  $s$UPDATE gov.data_export SET attachment_id = '{A}' WHERE id = '5e450010-0000-0000-0000-0000000000a1'$s$);
CREATE FUNCTION pg_temp.run(n int, a text, s text, mode text DEFAULT 'ins') RETURNS text LANGUAGE sql AS $$
  SELECT left(pg_temp.n(pg_temp.try(replace(replace(CASE mode WHEN 'ins' THEN ins ELSE upd END, '{A}', (SELECT id FROM att WHERE k = a)), '{S}', s))), 150)
    FROM tpl WHERE tpl.n = run.n $$;
GRANT SELECT ON tpl, att TO foret_app;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA pg_temp TO foret_app;
\i :fixture
SET LOCAL ROLE foret_app;

SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT 'Carol voit a1/a2 : ' || (SELECT string_agg(right(id::text,2), ',' ORDER BY id) FROM core.attachment WHERE id IN ('10000000-0000-0000-0000-0000000000a1','10000000-0000-0000-0000-0000000000a2','10000000-0000-0000-0000-0000000000b1'));
\echo '== Carol (collaboratrice, PA1 en écriture) — INSERT : a1 PA1 | a2 PA1 (confidentielle) | b1 PA1 | ff PA1 | a1 PA2 | ff PA2'
SELECT n || ' ' || t || E'\n   a1:  ' || pg_temp.run(n, 'a1', 'a1') || E'\n   a2:  ' || pg_temp.run(n, 'a2', 'a1') || E'\n   b1:  ' || pg_temp.run(n, 'b1', 'a1')
       || E'\n   ff:  ' || pg_temp.run(n, 'ff', 'a1') || E'\n   PA2 a1: ' || pg_temp.run(n, 'a1', 'a2') || E'\n   PA2 ff: ' || pg_temp.run(n, 'ff', 'a2') FROM tpl ORDER BY n;
\echo '== Carol — UPDATE de sa ligne légitime (PA1) vers : a2 | b1 | ff'
SELECT n || ' ' || t || ' : ' || coalesce(pg_temp.run(n, 'a2', 'a1', 'upd') || ' || ' || pg_temp.run(n, 'b1', 'a1', 'upd') || ' || ' || pg_temp.run(n, 'ff', 'a1', 'upd'), '(pas de mise à jour applicative)')
  FROM tpl ORDER BY n;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
\echo '== Dave (lecture seule, lecture sur PA2) — INSERT dans PA2 : a1 | a2 | ff'
SELECT n || ' ' || t || ' : ' || pg_temp.run(n, 'a1', 'a2') || ' || ' || pg_temp.run(n, 'a2', 'a2') || ' || ' || pg_temp.run(n, 'ff', 'a2') FROM tpl ORDER BY n;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
\echo '== Bob (gestionnaire de B) déclarant A — INSERT PA1 : a1 | a2 | ff'
SELECT n || ' ' || t || ' : ' || pg_temp.run(n, 'a1', 'a1') || ' || ' || pg_temp.run(n, 'a2', 'a1') || ' || ' || pg_temp.run(n, 'ff', 'a1') FROM tpl ORDER BY n;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
\echo '== Alice (gestionnaire de A) — INSERT PA1 : a2 (confidentielle, légitime) | b1 | ff'
SELECT n || ' ' || t || E'\n   a2:  ' || pg_temp.run(n, 'a2', 'a1') || E'\n   b1:  ' || pg_temp.run(n, 'b1', 'a1') || E'\n   ff:  ' || pg_temp.run(n, 'ff', 'a1') FROM tpl ORDER BY n;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
\echo '== Carol : lignes de PA1 citant la pièce confidentielle (posées par Alice ci-dessus) visibles, identifiant de pièce compris'
SELECT t || ' : ' || pg_temp.n(pg_temp.try(format('SELECT 1 FROM %s WHERE %s = %L LIMIT 0', t, CASE WHEN n = 1 THEN 'original_attachment_id' WHEN n IN (2, 9) THEN 'attachment_id' ELSE 'source_attachment_id' END, '10000000-0000-0000-0000-0000000000a2')))
       || ' ; lignes : ' || (xpath('/row/c/text()', query_to_xml(format('SELECT count(*) AS c FROM %s WHERE %s = %L', t, CASE WHEN n = 1 THEN 'original_attachment_id' WHEN n IN (2, 9) THEN 'attachment_id' ELSE 'source_attachment_id' END, '10000000-0000-0000-0000-0000000000a2'), false, true, '')))[1]::text
  FROM tpl ORDER BY n;
ROLLBACK;
