-- Sonde 5D-S1 — corpus. Chemin applicatif réel (foret_app + contexte + RLS). Transaction annulée.
-- Identifiants fournis neutralisés (<uuid>) dans les messages.
\set ON_ERROR_STOP 1
\pset format unaligned
\pset tuples_only on
BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;
CREATE FUNCTION pg_temp.try(p text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE r text;
BEGIN EXECUTE p INTO r; RETURN 'OK ' || coalesce(r, 'NULL'); EXCEPTION WHEN OTHERS THEN RETURN SQLSTATE || ' ' || SQLERRM; END $$;
CREATE FUNCTION pg_temp.n(t text) RETURNS text LANGUAGE sql AS $$
  SELECT regexp_replace(t, '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}', '<uuid>', 'g') $$;
CREATE FUNCTION pg_temp.t(p text) RETURNS text LANGUAGE sql AS $$ SELECT left(pg_temp.n(pg_temp.try(p)), 260) $$;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA pg_temp TO foret_app;
\i :fixture
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', 'transcriber'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', 'transcriber');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
CREATE TEMP TABLE ids (k text, id text);
GRANT SELECT ON ids TO foret_app;
RESET ROLE;
INSERT INTO ids VALUES ('B_actif', '5e110000-0000-0000-0000-0000000000b1'), ('B_brouillon', '5e110000-0000-0000-0000-0000000000b2'),
  ('plateforme_actif', '5e110000-0000-0000-0000-0000000000c1'), ('plateforme_brouillon', '5e110000-0000-0000-0000-0000000000c2'),
  ('A_brouillon', '5e110000-0000-0000-0000-0000000000a1'), ('inexistant', '5e110000-0000-0000-0000-0000000000ff');
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

\echo '[C01] Dave (A, lecture seule, sans habilitation corpus) : visibilité RLS | document_key | content_document (titre, émetteur, empreinte du fichier)'
SELECT k || ' : RLS=' || (SELECT count(*) FROM corpus.source_document d WHERE d.id = ids.id::uuid) || ' | key=' || coalesce(corpus.document_key(id::uuid)::text, 'NULL')
       || ' | titre=' || coalesce(corpus.content_document(id::uuid) ->> 'title', 'NULL') || ' | sha=' || coalesce(left(corpus.content_document(id::uuid) ->> 'attachment_sha256', 8), 'NULL')
  FROM ids;
\echo '[C02] Dave : content_citation / citation_key / content_term / content_variable / content_rule_version sur les objets de B'
SELECT 'citation B RLS=' || (SELECT count(*) FROM corpus.citation WHERE id = '5e120000-0000-0000-0000-0000000000b1') || ' | ' || coalesce(corpus.content_citation('5e120000-0000-0000-0000-0000000000b1')::text, 'NULL');
SELECT 'terme B : ' || coalesce(corpus.content_term('5e130000-0000-0000-0000-0000000000b1') ->> 'label_as_written', 'NULL') || ' | ' || left(coalesce(corpus.content_term('5e130000-0000-0000-0000-0000000000b1')::text, 'NULL'), 200);
SELECT 'variable B : ' || left(coalesce(corpus.content_variable('5e140000-0000-0000-0000-0000000000b1')::text, 'NULL'), 200);
SELECT 'version de règle B : ' || left(coalesce(corpus.content_rule_version('5e160000-0000-0000-0000-0000000000b1')::text, 'NULL'), 260);
SELECT 'version de règle plateforme (attendu lisible) : ' || left(coalesce(corpus.content_rule_version('5e160000-0000-0000-0000-0000000000c1') ->> 'statement_as_written', 'NULL'), 80);

\echo '[C03] Dave : fonctions de contrôle appelables directement — activation_check_document (B actif | B brouillon | inexistant)'
SELECT pg_temp.t(format('SELECT corpus.activation_check_document(%L)::text', x)) FROM unnest(ARRAY['5e110000-0000-0000-0000-0000000000b1', '5e110000-0000-0000-0000-0000000000b2', '5e110000-0000-0000-0000-0000000000ff']) x;
\echo '[C04] Dave : platform_counterpart(document) (B actif | plateforme actif | inexistant)'
SELECT pg_temp.t(format($$SELECT corpus.platform_counterpart('document', %L)::text$$, x)) FROM unnest(ARRAY['5e110000-0000-0000-0000-0000000000b1', '5e110000-0000-0000-0000-0000000000c1', '5e110000-0000-0000-0000-0000000000ff']) x;
\echo '[C05] Dave : policy_for (B | organisation inexistante) ; politique de B lisible sous RLS ?'
SELECT pg_temp.t(format('SELECT corpus.policy_for(%L)::text', x)) FROM unnest(ARRAY['00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000ff']) x;
SELECT 'review_policy de B sous RLS : ' || count(*) FROM corpus.review_policy WHERE organization_id = '00000000-0000-0000-0000-0000000000b1';
\echo '[C06] Dave : condition_operand / check_condition sur une version de B (paramètre existant | absent) et version inexistante'
SELECT pg_temp.t($$SELECT corpus.condition_operand('{"param":"seuil_b"}', '5e160000-0000-0000-0000-0000000000b1', '$')$$);
SELECT pg_temp.t($$SELECT corpus.condition_operand('{"param":"autre"}', '5e160000-0000-0000-0000-0000000000b1', '$')$$);
SELECT pg_temp.t($$SELECT corpus.condition_operand('{"param":"seuil_b"}', '5e160000-0000-0000-0000-0000000000ff', '$')$$);
SELECT pg_temp.t($$SELECT corpus.check_condition('{"is_known":{"var":"variable_b"}}', '5e160000-0000-0000-0000-0000000000b1', '$')::text$$);
SELECT pg_temp.t($$SELECT corpus.check_condition('{"is_known":{"var":"variable_b"}}', '5e160000-0000-0000-0000-0000000000ff', '$')::text$$);
\echo '[C07] Dave : rule_territory_applies (version B | version plateforme | inexistante) sur le territoire de test'
SELECT pg_temp.t(format($$SELECT corpus.rule_territory_applies(%L, ARRAY['5e100000-0000-0000-0000-000000000001'::uuid], '2026-01-01')::text$$, x))
  FROM unnest(ARRAY['5e160000-0000-0000-0000-0000000000b1', '5e160000-0000-0000-0000-0000000000c1', '5e160000-0000-0000-0000-0000000000ff']) x;
\echo '[C08] Dave : check_exception_scope (versions de B | inexistantes)'
SELECT pg_temp.t($$SELECT corpus.check_exception_scope('5e160000-0000-0000-0000-0000000000b1', '5e160000-0000-0000-0000-0000000000b2')::text$$);
SELECT pg_temp.t($$SELECT corpus.check_exception_scope('5e160000-0000-0000-0000-0000000000fe', '5e160000-0000-0000-0000-0000000000ff')::text$$);
\echo '[C09] Dave : check_promotion_target (document de B | inexistant)'
SELECT pg_temp.t($$SELECT corpus.check_promotion_target('document', '5e110000-0000-0000-0000-0000000000b1', repeat('0', 64))::text$$);

SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
\echo '[R01] Carol (A, transcriptrice) : corpus.review(document, check) — B actif | B brouillon | inexistant | plateforme brouillon | A brouillon (visible)'
SELECT k || ' : ' || pg_temp.t(format($$SELECT corpus.review('document', %L, 'check', NULL)::text$$, id)) FROM ids WHERE k <> 'plateforme_actif';

SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
\echo '[W01] Alice (A, transcriptrice) : citation de A citant un document (B actif | B brouillon | inexistant | plateforme brouillon | plateforme actif | A brouillon)'
SELECT k || ' : ' || pg_temp.t(format($$INSERT INTO corpus.citation (document_id, article, extraction_method, scope, organization_id) VALUES (%L, 'Art. 1', 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1') RETURNING 'insérée'$$, id)) FROM ids;
\echo '[W02] Alice : terme de A citant une citation (B | inexistante | plateforme)'
SELECT pg_temp.t(format($$INSERT INTO corpus.term (code, version, term_kind, label_as_written, citation_id, scope, organization_id) VALUES ('t_s1', 1, 'other', 'x', %L, 'organization', '00000000-0000-0000-0000-0000000000a1') RETURNING 'inséré'$$, x))
  FROM unnest(ARRAY['5e120000-0000-0000-0000-0000000000b1', '5e120000-0000-0000-0000-0000000000ff', '5e120000-0000-0000-0000-0000000000c1']) x;
\echo '[W03] Alice : version de règle de A rattachée à une règle (B | inexistante | plateforme)'
SELECT pg_temp.t(format($$INSERT INTO corpus.rule_version (rule_id, version, rule_family, normative_force, rule_kind, statement_as_written, species_scope_mode, stage_scope_mode, station_scope_mode, condition, scope, organization_id) VALUES (%L, 9, 'cnpf_technical', 'recommendation', 'other', 'x', 'all', 'all', 'not_restricted', '{}', 'organization', '00000000-0000-0000-0000-0000000000a1') RETURNING 'insérée'$$, x))
  FROM unnest(ARRAY['5e150000-0000-0000-0000-0000000000b1', '5e150000-0000-0000-0000-0000000000ff', '5e150000-0000-0000-0000-0000000000c1']) x;
\echo '[W04] Alice : lien de documents depuis A brouillon vers (B actif | B brouillon | inexistant | plateforme actif)'
SELECT pg_temp.t(format($$INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind) VALUES ('5e110000-0000-0000-0000-0000000000a1', %L, 'amended_by') RETURNING 'inséré'$$, x))
  FROM unnest(ARRAY['5e110000-0000-0000-0000-0000000000b1', '5e110000-0000-0000-0000-0000000000b2', '5e110000-0000-0000-0000-0000000000ff', '5e110000-0000-0000-0000-0000000000c1']) x;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
\echo '[W05] Carol (transcriptrice, non gestionnaire) : document de A avec pièce jointe (confidentielle de A | inexistante | de B | publique de A) puis lecture de l''empreinte copiée'
SELECT pg_temp.t(format($$INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, scope, organization_id, attachment_id) VALUES ('regulatory', 'x', %L, '1', 'srgs', 'x', 'in_force', 'organization', '00000000-0000-0000-0000-0000000000a1', %L) RETURNING 'inséré'$$, 'S1_' || right(x, 2), x))
  FROM unnest(ARRAY['10000000-0000-0000-0000-0000000000a2', '10000000-0000-0000-0000-0000000000ff', '10000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000a1']) x;
SELECT 'pièce confidentielle visible par Carol : ' || count(*) FROM core.attachment WHERE id = '10000000-0000-0000-0000-0000000000a2';
SELECT 'empreinte copiée lisible par Carol (document S1_a2) : ' || coalesce(left(attachment_sha256, 12), 'NULL') FROM corpus.source_document WHERE document_code = 'S1_a2';
ROLLBACK;
