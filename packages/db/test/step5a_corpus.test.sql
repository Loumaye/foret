-- Étape 5A — corpus de règles : territoires, habilitations, circuit de relecture, documents, citations, termes,
-- groupes d'essences, variables, règles, activation, période, décisions du gestionnaire, conflits, promotion,
-- empreintes, RLS et audit. Données 100 % SYNTHÉTIQUES (codes fictifs, documents « is_synthetic » sauf un
-- document fictif explicitement non synthétique pour tester la promotion) ; tout est annulé en fin de fichier.
-- Comptes : alice (manager A, transcriptrice), carol (vérificatrice + validatrice A), dave (lecture seule A),
-- bob (manager B), pat (administrateur plateforme, membre de A, validateur plateforme).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
-- Outils de test (annulés avec le reste) ------------------------------------------------------------------------
CREATE FUNCTION th.as_user(p_subject text, p_org uuid DEFAULT '00000000-0000-0000-0000-0000000000a1') RETURNS void LANGUAGE plpgsql AS $$
BEGIN PERFORM app.set_context_for_subject('https://idp.test', p_subject, p_org); END $$;
-- Transcription (alice) puis vérification et, si nécessaire, validation (carol).
CREATE FUNCTION th.c_ready(p_kind text, p_id uuid, p_reviewer text DEFAULT 'oidc|carol') RETURNS text LANGUAGE plpgsql AS $$
BEGIN
  PERFORM th.as_user('oidc|alice'); PERFORM corpus.review(p_kind, p_id, 'transcribe');
  PERFORM th.as_user(p_reviewer); PERFORM corpus.review(p_kind, p_id, 'check');
  IF (SELECT needs_validation FROM corpus.reviewed_kind WHERE kind = p_kind) THEN PERFORM corpus.review(p_kind, p_id, 'validate'); END IF;
  PERFORM th.as_user('oidc|alice');
  RETURN 'ready';
END $$;
CREATE FUNCTION th.c_activate(p_kind text, p_id uuid, p_reviewer text DEFAULT 'oidc|carol') RETURNS text LANGUAGE plpgsql AS $$
BEGIN
  PERFORM th.as_user(p_reviewer); PERFORM corpus.review(p_kind, p_id, 'activate'); PERFORM th.as_user('oidc|alice');
  RETURN 'ACTIVE';
END $$;
CREATE FUNCTION th.c_pass(p_kind text, p_id uuid) RETURNS text LANGUAGE plpgsql AS $$
BEGIN PERFORM th.c_ready(p_kind, p_id); RETURN th.c_activate(p_kind, p_id); END $$;
-- Règle + version en brouillon (alice).
CREATE FUNCTION th.c_rule(p_rule uuid, p_version uuid, p_code text, p_family text, p_force text, p_from date, p_cond jsonb,
                          p_species text DEFAULT 'all', p_stage text DEFAULT 'all', p_station text DEFAULT 'not_restricted', p_v int DEFAULT 1) RETURNS text LANGUAGE plpgsql AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM corpus.rule WHERE id = p_rule) THEN
    INSERT INTO corpus.rule (id, code, scope, organization_id, rule_family) VALUES (p_rule, p_code, 'organization', '00000000-0000-0000-0000-0000000000a1', p_family);
  END IF;
  INSERT INTO corpus.rule_version (id, rule_id, version, rule_family, normative_force, rule_kind, statement_as_written, effective_from,
                                   species_scope_mode, stage_scope_mode, station_scope_mode, condition, scope, organization_id)
  VALUES (p_version, p_rule, p_v, p_family, p_force, 'threshold', 'Énoncé fictif de test', p_from, p_species, p_stage, p_station, p_cond, 'organization', '00000000-0000-0000-0000-0000000000a1');
  RETURN 'draft';
END $$;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA th TO foret_app;

-- Données de départ synthétiques (propriétaire) ---------------------------------------------------------------------
INSERT INTO core.app_user (id, email, display_name, auth_issuer, auth_subject, is_platform_admin) VALUES
  ('00000000-0000-0000-0000-0000000000a9', 'pat@platform.test', 'Pat', 'https://idp.test', 'oidc|pat', true);
INSERT INTO core.membership (organization_id, user_id, role) VALUES ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a9', 'manager');
INSERT INTO ref.territory (id, kind, code, name, source_label, source_ref) VALUES
  ('5a100000-0000-0000-0000-000000000001', 'country', 'SYN', 'Pays fictif', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5A"}'),
  ('5a100000-0000-0000-0000-000000000011', 'region', '91', 'Région fictive 91', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5A"}'),
  ('5a100000-0000-0000-0000-000000000012', 'region', '92', 'Région fictive 92', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5A"}'),
  ('5a100000-0000-0000-0000-000000000021', 'department', '98', 'Département fictif 98', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5A"}'),
  ('5a100000-0000-0000-0000-000000000022', 'department', '99', 'Département fictif 99', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5A"}'),
  ('5a100000-0000-0000-0000-000000000031', 'commune', '98001', 'Commune fictive 1', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5A"}'),
  ('5a100000-0000-0000-0000-000000000032', 'commune', '98002', 'Commune fictive 2', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5A"}'),
  ('5a100000-0000-0000-0000-000000000033', 'commune', '99001', 'Commune fictive 3', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5A"}'),
  ('5a100000-0000-0000-0000-000000000034', 'commune', '98004', 'Commune fictive 4', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5A"}'),
  ('5a100000-0000-0000-0000-000000000041', 'sylvoecoregion', 'SYN_SER', 'Sylvoécorégion fictive', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5A"}');
INSERT INTO ref.territory_relation (subject_id, object_id, relation, source_label, source_ref, validity) VALUES
  ('5a100000-0000-0000-0000-000000000011', '5a100000-0000-0000-0000-000000000001', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5A"}', daterange(NULL, NULL)),
  ('5a100000-0000-0000-0000-000000000012', '5a100000-0000-0000-0000-000000000001', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5A"}', daterange(NULL, NULL)),
  ('5a100000-0000-0000-0000-000000000021', '5a100000-0000-0000-0000-000000000011', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5A"}', daterange(NULL, NULL)),
  ('5a100000-0000-0000-0000-000000000022', '5a100000-0000-0000-0000-000000000012', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5A"}', daterange(NULL, NULL)),
  ('5a100000-0000-0000-0000-000000000031', '5a100000-0000-0000-0000-000000000021', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5A"}', daterange(NULL, NULL)),
  ('5a100000-0000-0000-0000-000000000032', '5a100000-0000-0000-0000-000000000021', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5A"}', daterange(NULL, NULL)),
  ('5a100000-0000-0000-0000-000000000033', '5a100000-0000-0000-0000-000000000022', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5A"}', daterange(NULL, NULL)),
  ('5a100000-0000-0000-0000-000000000034', '5a100000-0000-0000-0000-000000000021', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5A"}', '[2020-01-01,2021-01-01)'),
  ('5a100000-0000-0000-0000-000000000041', '5a100000-0000-0000-0000-000000000001', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5A"}', daterange(NULL, NULL)),
  ('5a100000-0000-0000-0000-000000000041', '5a100000-0000-0000-0000-000000000011', 'intersects', 'Fictif', '{"kind":"fixture_synthetic","ref":"5A"}', daterange(NULL, NULL)),
  ('5a100000-0000-0000-0000-000000000041', '5a100000-0000-0000-0000-000000000012', 'intersects', 'Fictif', '{"kind":"fixture_synthetic","ref":"5A"}', daterange(NULL, NULL)),
  ('5a100000-0000-0000-0000-000000000031', '5a100000-0000-0000-0000-000000000041', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5A"}', daterange(NULL, NULL)),
  ('5a100000-0000-0000-0000-000000000033', '5a100000-0000-0000-0000-000000000041', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5A"}', daterange(NULL, NULL));
INSERT INTO core.attachment (id, organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES
  ('5a200000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'document', 'corpus/syn1.pdf', repeat('1', 64), 'application/pdf', 1, 'public'),
  ('5a200000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'document', 'corpus/syn2.pdf', repeat('2', 64), 'application/pdf', 1, 'public'),
  ('5a200000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000b1', 'document', 'corpus/synb.pdf', repeat('3', 64), 'application/pdf', 1, 'public');

-- QT — territoires (propriétaire pour l'écriture, rôle applicatif pour la lecture) --------------------------------
SELECT th.expect_error('QT01', 'Territoire sans source refusé', $q$INSERT INTO ref.territory (kind, code, name, source_ref) VALUES ('region', '90', 'x', '{"kind":"k","ref":"r"}')$q$, '23502');
SELECT th.expect_error('QT02', 'Même territoire sur des périodes qui se recouvrent refusé', $q$INSERT INTO ref.territory (kind, code, name, source_label, source_ref) VALUES ('region', '91', 'doublon', 'x', '{"kind":"k","ref":"r"}')$q$, '23P01');
SELECT th.expect_error('QT03', 'Relation sans source refusée', $q$INSERT INTO ref.territory_relation (subject_id, object_id, relation, source_ref) VALUES ('5a100000-0000-0000-0000-000000000032', '5a100000-0000-0000-0000-000000000011', 'within', '{"kind":"k","ref":"r"}')$q$, '23502');
SELECT th.expect_error('QT04', 'Relation d''un territoire à lui-même refusée', $q$INSERT INTO ref.territory_relation (subject_id, object_id, relation, source_label, source_ref) VALUES ('5a100000-0000-0000-0000-000000000011', '5a100000-0000-0000-0000-000000000011', 'equals', 'x', '{"kind":"k","ref":"r"}')$q$, '23514');
SELECT th.expect_error('QT05', 'Département « within » une commune refusé (types administratifs)', $q$INSERT INTO ref.territory_relation (subject_id, object_id, relation, source_label, source_ref) VALUES ('5a100000-0000-0000-0000-000000000021', '5a100000-0000-0000-0000-000000000031', 'within', 'x', '{"kind":"k","ref":"r"}')$q$, '23514');
SET LOCAL ROLE foret_app;
SELECT th.as_user('oidc|alice');
SELECT th.expect_value('QT06', 'Inclusion transitive : commune → département → région → pays', $q$SELECT ref.territory_within('5a100000-0000-0000-0000-000000000031', '5a100000-0000-0000-0000-000000000001', '2025-01-01')::text$q$, 'true');
SELECT th.expect_value('QT07', 'SER × région en « intersects » : aucune inclusion déduite dans un sens ou l''autre ; diagnostic « touches » vrai', $q$SELECT ref.territory_within('5a100000-0000-0000-0000-000000000041', '5a100000-0000-0000-0000-000000000011', '2025-01-01') || '/' || ref.territory_within('5a100000-0000-0000-0000-000000000011', '5a100000-0000-0000-0000-000000000041', '2025-01-01') || '/' || ref.territory_touches('5a100000-0000-0000-0000-000000000041', '5a100000-0000-0000-0000-000000000011', '2025-01-01')$q$, 'false/false/true');
SELECT th.expect_value('QT08', 'Relation datée : vraie dans sa validité, fausse hors validité', $q$SELECT ref.territory_within('5a100000-0000-0000-0000-000000000034', '5a100000-0000-0000-0000-000000000021', '2020-06-01') || '/' || ref.territory_within('5a100000-0000-0000-0000-000000000034', '5a100000-0000-0000-0000-000000000021', '2022-06-01')$q$, 'true/false');
SELECT th.expect_error('QT09', 'Référentiel territorial : écriture refusée au rôle applicatif', $q$INSERT INTO ref.territory (kind, code, name, source_label, source_ref) VALUES ('region', '90', 'x', 'x', '{"kind":"k","ref":"r"}')$q$, '42501');

-- QW — habilitations et circuit ---------------------------------------------------------------------------------------
SELECT th.expect_error('QW01', 'Création d''un objet du corpus sans habilitation « transcriber » refusée', $q$INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, scope, organization_id) VALUES ('regulatory', 'x', 'X', 'x', 'srgs', 'x', 'in_force', 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '42501');
SELECT th.expect_error('QW02', 'Habilitation accordée par un non-manager refusée', $q$SELECT 1 FROM (SELECT th.as_user('oidc|carol')) x, LATERAL (SELECT 1) y; INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability) VALUES ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', 'validator')$q$, '42501');
SELECT th.as_user('oidc|alice');
INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', 'transcriber'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', 'validator'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', 'checker'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', 'checker'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', 'validator');
SELECT th.expect_error('QW03', 'Habilitation plateforme par un non-administrateur refusée', $q$SELECT corpus.grant_platform_capability('00000000-0000-0000-0000-0000000000a2', 'validator', 'x')$q$, '42501');

-- QD — documents ------------------------------------------------------------------------------------------------------
INSERT INTO corpus.source_document (id, rule_family, issuer, document_code, edition_as_written, document_type, title, in_force_from, legal_status, attachment_id, is_synthetic, requires_file_page, scope, organization_id, transcribed_by) VALUES
  ('5a300000-0000-0000-0000-000000000001', 'regulatory', 'Émetteur fictif (test)', 'SYN_DOC', 'éd. fictive 1', 'srgs', 'Document réglementaire fictif', '2019-01-01', 'in_force', '5a200000-0000-0000-0000-000000000001', true, true, 'organization', '00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3'),
  ('5a300000-0000-0000-0000-000000000002', 'regulatory', 'Émetteur fictif (test)', 'SYN_NOFILE', '1', 'srgs', 'Sans fichier', NULL, 'in_force', NULL, true, false, 'organization', '00000000-0000-0000-0000-0000000000a1', NULL),
  ('5a300000-0000-0000-0000-000000000003', 'regulatory', 'Émetteur fictif (test)', 'SYN_NOTERR', '1', 'srgs', 'Sans territoire', NULL, 'in_force', '5a200000-0000-0000-0000-000000000001', true, false, 'organization', '00000000-0000-0000-0000-0000000000a1', NULL),
  ('5a300000-0000-0000-0000-000000000005', 'cnpf_technical', 'Émetteur technique fictif', 'SYN_TECH', '1', 'guide_sylvicole', 'Guide fictif', NULL, 'in_force', '5a200000-0000-0000-0000-000000000002', true, false, 'organization', '00000000-0000-0000-0000-0000000000a1', NULL),
  ('5a300000-0000-0000-0000-000000000006', 'regulatory', 'Émetteur fictif (test)', 'SYN_OLD', '0', 'srgs', 'Édition remplacée fictive', NULL, 'superseded', '5a200000-0000-0000-0000-000000000001', true, false, 'organization', '00000000-0000-0000-0000-0000000000a1', NULL),
  ('5a300000-0000-0000-0000-000000000007', 'regulatory', 'Émetteur fictif (test)', 'FICT_REAL', '1', 'srgs', 'Document fictif NON synthétique (test de promotion)', NULL, 'in_force', '5a200000-0000-0000-0000-000000000001', false, false, 'organization', '00000000-0000-0000-0000-0000000000a1', NULL),
  ('5a300000-0000-0000-0000-000000000008', 'other_technical', 'Émetteur technique fictif', 'SYN_CAT', '1', 'catalogue_stations', 'Catalogue de stations fictif', NULL, 'in_force', '5a200000-0000-0000-0000-000000000002', true, false, 'organization', '00000000-0000-0000-0000-0000000000a1', NULL),
  ('5a300000-0000-0000-0000-000000000009', 'regulatory', 'Émetteur fictif (test)', 'SYN_DRAFT', '1', 'srgs', 'Reste en brouillon', NULL, 'in_force', '5a200000-0000-0000-0000-000000000001', true, false, 'organization', '00000000-0000-0000-0000-0000000000a1', NULL);
INSERT INTO corpus.document_territory (document_id, territory_id) SELECT d, '5a100000-0000-0000-0000-000000000011'::uuid FROM unnest(ARRAY[
  '5a300000-0000-0000-0000-000000000001', '5a300000-0000-0000-0000-000000000002', '5a300000-0000-0000-0000-000000000005', '5a300000-0000-0000-0000-000000000006',
  '5a300000-0000-0000-0000-000000000007', '5a300000-0000-0000-0000-000000000008', '5a300000-0000-0000-0000-000000000009']::uuid[]) d;
SELECT th.expect_value('QD01', 'Auteur imposé par la base : transcribed_by = utilisateur du contexte (alice), pas la valeur fournie', $q$SELECT (transcribed_by = '00000000-0000-0000-0000-0000000000a2')::text FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000001'$q$, 'true');
SELECT th.expect_error('QD02', 'Document de famille manager_decision refusé', $q$INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, scope, organization_id) VALUES ('manager_decision', 'x', 'X2', 'x', 'other', 'x', 'in_force', 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '23514');
SELECT th.expect_value('QD03', 'Empreinte du fichier recopiée depuis la pièce jointe', $q$SELECT attachment_sha256 FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000001'$q$, repeat('1', 64));
SELECT th.expect_error('QD04', 'Pièce jointe d''une autre organisation refusée', $q$UPDATE corpus.source_document SET attachment_id = '5a200000-0000-0000-0000-000000000003' WHERE id = '5a300000-0000-0000-0000-000000000002'$q$, '42501');
SELECT th.expect_error('QW04', 'Transcription déclarée par un autre que le transcripteur refusée', $q$SELECT th.as_user('oidc|carol'), corpus.review('document', '5a300000-0000-0000-0000-000000000001', 'transcribe')$q$, '42501');
SELECT corpus.review('document', '5a300000-0000-0000-0000-000000000001', 'transcribe');
SELECT th.expect_error('QW05', 'Vérification par le transcripteur refusée', $q$SELECT corpus.review('document', '5a300000-0000-0000-0000-000000000001', 'check')$q$, '42501');
SELECT th.expect_error('QW06', 'Modification directe d''une colonne du circuit refusée (review_status)', $q$UPDATE corpus.source_document SET review_status = 'validated' WHERE id = '5a300000-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.as_user('oidc|carol');
SELECT th.expect_value('QW07', 'Vérification par une seconde personne habilitée', $q$SELECT corpus.review('document', '5a300000-0000-0000-0000-000000000001', 'check')$q$, 'checked');
SELECT th.as_user('oidc|alice');
SELECT th.expect_error('QW08', 'Modification du contenu après vérification refusée', $q$UPDATE corpus.source_document SET title = 'autre' WHERE id = '5a300000-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.expect_error('QW09', 'Validation par le transcripteur refusée (même habilité validateur)', $q$SELECT corpus.review('document', '5a300000-0000-0000-0000-000000000001', 'validate')$q$, '42501');
SELECT th.as_user('oidc|carol');
SELECT corpus.review('document', '5a300000-0000-0000-0000-000000000001', 'validate');
SELECT th.expect_value('QW10', 'Politique 2 personnes : le vérificateur valide s''il détient aussi l''habilitation « validator »', $q$SELECT review_status || '/' || review_policy_applied FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000001'$q$, 'validated/2');
SELECT corpus.review('document', '5a300000-0000-0000-0000-000000000001', 'activate');
SELECT th.as_user('oidc|alice');
SELECT th.expect_value('QW11', 'Trois colonnes séparées : transcrit par alice, vérifié et validé par carol, ACTIVE, empreinte posée', $q$SELECT (transcribed_by = '00000000-0000-0000-0000-0000000000a2' AND checked_by = '00000000-0000-0000-0000-0000000000a3' AND validated_by = '00000000-0000-0000-0000-0000000000a3')::text || '/' || status || '/' || (content_hash IS NOT NULL) FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000001'$q$, 'true/ACTIVE/true');
SELECT th.expect_error('QD05', 'Document ACTIVE figé', $q$UPDATE corpus.source_document SET title = 'autre' WHERE id = '5a300000-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.c_ready('document', '5a300000-0000-0000-0000-000000000002');
SELECT th.expect_error('QD06', 'Activation d''un document sans fichier refusée', $q$SELECT th.c_activate('document', '5a300000-0000-0000-0000-000000000002')$q$, '23514');
SELECT th.c_ready('document', '5a300000-0000-0000-0000-000000000003');
SELECT th.expect_error('QD07', 'Activation d''un document sans territoire refusée', $q$SELECT th.c_activate('document', '5a300000-0000-0000-0000-000000000003')$q$, '23514');
INSERT INTO corpus.source_document (id, rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, attachment_id, parent_document_id, is_synthetic, scope, organization_id) VALUES
  ('5a300000-0000-0000-0000-000000000004', 'cnpf_technical', 'Émetteur fictif (test)', 'SYN_ANNEX', '1', 'annex', 'Annexe de famille différente', 'in_force', '5a200000-0000-0000-0000-000000000001', '5a300000-0000-0000-0000-000000000001', true, 'organization', '00000000-0000-0000-0000-0000000000a1');
INSERT INTO corpus.document_territory (document_id, territory_id) VALUES ('5a300000-0000-0000-0000-000000000004', '5a100000-0000-0000-0000-000000000011');
SELECT th.c_ready('document', '5a300000-0000-0000-0000-000000000004');
SELECT th.expect_error('QD08', 'Annexe d''une autre famille que son document principal : activation refusée', $q$SELECT th.c_activate('document', '5a300000-0000-0000-0000-000000000004')$q$, '23514');
SELECT th.c_pass('document', id) FROM unnest(ARRAY['5a300000-0000-0000-0000-000000000005', '5a300000-0000-0000-0000-000000000006', '5a300000-0000-0000-0000-000000000007', '5a300000-0000-0000-0000-000000000008']::uuid[]) id;
SELECT th.expect_value('QD09', 'issuer et rule_family indépendants (même émetteur, familles différentes possibles)', $q$SELECT count(DISTINCT rule_family)::text FROM corpus.source_document WHERE issuer IN ('Émetteur fictif (test)')$q$, '2');

-- QC — citations et termes ------------------------------------------------------------------------------------------
INSERT INTO corpus.citation (id, document_id, file_page_from, file_page_to, printed_page_from, printed_page_to, section, locator, excerpt, extraction_method, scope, organization_id) VALUES
  ('5a400000-0000-0000-0000-000000000001', '5a300000-0000-0000-0000-000000000001', 3, 3, 'ii', 'ii', 'S1', 'tableau 1', 'Extrait fictif « test »', 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5a400000-0000-0000-0000-000000000002', '5a300000-0000-0000-0000-000000000005', NULL, NULL, 'xii', NULL, NULL, NULL, 'Extrait technique fictif', 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5a400000-0000-0000-0000-000000000003', '5a300000-0000-0000-0000-000000000006', 1, NULL, NULL, NULL, NULL, NULL, NULL, 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5a400000-0000-0000-0000-000000000004', '5a300000-0000-0000-0000-000000000007', 2, NULL, NULL, NULL, 'Art. fictif', NULL, NULL, 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5a400000-0000-0000-0000-000000000005', '5a300000-0000-0000-0000-000000000008', NULL, NULL, NULL, NULL, NULL, 'Fiche station fictive A', NULL, 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5a400000-0000-0000-0000-000000000006', '5a300000-0000-0000-0000-000000000009', 1, NULL, NULL, NULL, NULL, NULL, NULL, 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1');
SELECT th.expect_error('QC01', 'Citation sans aucun localisateur refusée', $q$INSERT INTO corpus.citation (document_id, extraction_method, scope, organization_id) VALUES ('5a300000-0000-0000-0000-000000000005', 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '23514');
SELECT th.expect_error('QC02', 'Document exigeant une page de fichier : citation par article seul refusée', $q$INSERT INTO corpus.citation (document_id, article, extraction_method, scope, organization_id) VALUES ('5a300000-0000-0000-0000-000000000001', 'Art. 1', 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '23514');
SELECT th.expect_error('QC03', 'Page de fichier < 1 refusée', $q$INSERT INTO corpus.citation (document_id, file_page_from, extraction_method, scope, organization_id) VALUES ('5a300000-0000-0000-0000-000000000005', 0, 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '23514');
SELECT th.expect_error('QC04', 'Plage de pages inversée refusée', $q$INSERT INTO corpus.citation (document_id, file_page_from, file_page_to, extraction_method, scope, organization_id) VALUES ('5a300000-0000-0000-0000-000000000005', 5, 4, 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '23514');
SELECT th.expect_value('QC05', 'Localisation générale acceptée : page imprimée seule (« xii »), localisation seule', $q$SELECT count(*)::text FROM corpus.citation WHERE id IN ('5a400000-0000-0000-0000-000000000002', '5a400000-0000-0000-0000-000000000005') AND file_page_from IS NULL$q$, '2');
SELECT th.expect_error('QC06', 'Extrait > 300 caractères hors réglementaire refusé (règle interne)', $q$INSERT INTO corpus.citation (document_id, locator, excerpt, extraction_method, scope, organization_id) VALUES ('5a300000-0000-0000-0000-000000000005', 'p', repeat('x', 301), 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '23514');
SELECT th.expect_value('QC07', 'Extrait de 400 caractères accepté pour un document réglementaire', $q$WITH c AS (INSERT INTO corpus.citation (document_id, file_page_from, excerpt, extraction_method, scope, organization_id) VALUES ('5a300000-0000-0000-0000-000000000001', 9, repeat('r', 400), 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1') RETURNING length(excerpt)) SELECT * FROM c$q$, '400');
SELECT th.expect_error('QC08', 'Citation vérifiée par son transcripteur refusée', $q$SELECT corpus.review('citation', '5a400000-0000-0000-0000-000000000001', 'transcribe'), corpus.review('citation', '5a400000-0000-0000-0000-000000000001', 'check')$q$, '42501');
SELECT th.c_ready('citation', '5a400000-0000-0000-0000-000000000006');
SELECT th.expect_error('QC09', 'Citation d''un document non ACTIVE : activation refusée', $q$SELECT th.c_activate('citation', '5a400000-0000-0000-0000-000000000006')$q$, '23514');
SELECT th.expect_error('QC10', 'Citation : pas d''étape « validate » (activation après vérification)', $q$SELECT th.as_user('oidc|carol'), corpus.review('citation', '5a400000-0000-0000-0000-000000000006', 'validate')$q$, '23514');
SELECT th.c_pass('citation', id) FROM unnest(ARRAY['5a400000-0000-0000-0000-000000000001', '5a400000-0000-0000-0000-000000000002', '5a400000-0000-0000-0000-000000000003', '5a400000-0000-0000-0000-000000000004', '5a400000-0000-0000-0000-000000000005']::uuid[]) id;
SELECT th.expect_error('QC11', 'Terme sans citation refusé', $q$INSERT INTO corpus.term (code, version, term_kind, label_as_written, scope, organization_id) VALUES ('t_x', 1, 'stage', 'x', 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '23502');
SELECT th.expect_error('QC12', 'Terme de station sans catalogue refusé', $q$INSERT INTO corpus.term (code, version, term_kind, label_as_written, citation_id, scope, organization_id) VALUES ('st_x', 1, 'station', 'x', '5a400000-0000-0000-0000-000000000005', 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '23514');
SELECT th.expect_error('QC13', 'Terme de station cité hors de son catalogue refusé', $q$INSERT INTO corpus.term (code, version, term_kind, label_as_written, vocabulary_document_id, citation_id, scope, organization_id) VALUES ('st_y', 1, 'station', 'x', '5a300000-0000-0000-0000-000000000008', '5a400000-0000-0000-0000-000000000001', 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '23514');
INSERT INTO corpus.term (id, code, version, term_kind, label_as_written, vocabulary_document_id, citation_id, scope, organization_id) VALUES
  ('5a500000-0000-0000-0000-000000000001', 'syn_stage', 1, 'stage', 'Stade fictif', NULL, '5a400000-0000-0000-0000-000000000001', 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5a500000-0000-0000-0000-000000000002', 'syn_station', 1, 'station', 'Station fictive A', '5a300000-0000-0000-0000-000000000008', '5a400000-0000-0000-0000-000000000005', 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5a500000-0000-0000-0000-000000000003', 'syn_stage_draft', 1, 'stage', 'Stade fictif non relu', NULL, '5a400000-0000-0000-0000-000000000001', 'organization', '00000000-0000-0000-0000-0000000000a1');
SELECT th.c_pass('term', id) FROM unnest(ARRAY['5a500000-0000-0000-0000-000000000001', '5a500000-0000-0000-0000-000000000002']::uuid[]) id;

-- QG — groupes d'essences -------------------------------------------------------------------------------------------
INSERT INTO ref.species_group (id, code, version, label, definition, source_ref, scope, organization_id) VALUES
  ('5a600000-0000-0000-0000-000000000001', 'syn_group', 1, 'Groupe fictif', 'Définition fictive', '{"kind":"fixture_synthetic","ref":"5A"}', 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5a600000-0000-0000-0000-000000000002', 'syn_group_nosrc', 1, 'Groupe sans source', 'Définition fictive', NULL, 'organization', '00000000-0000-0000-0000-0000000000a1');
INSERT INTO ref.species_group_member (group_id, species_code) VALUES ('5a600000-0000-0000-0000-000000000001', 'quercus_robur'), ('5a600000-0000-0000-0000-000000000001', 'quercus_petraea'), ('5a600000-0000-0000-0000-000000000002', 'fagus_sylvatica');
INSERT INTO corpus.species_group_citation (species_group_id, citation_id) VALUES ('5a600000-0000-0000-0000-000000000001', '5a400000-0000-0000-0000-000000000001');
SELECT th.expect_error('QG01', 'Membre hors du référentiel d''essences refusé', $q$INSERT INTO ref.species_group_member (group_id, species_code) VALUES ('5a600000-0000-0000-0000-000000000001', 'essence_inexistante')$q$, '23503');
SELECT th.c_ready('species_group', '5a600000-0000-0000-0000-000000000002');
SELECT th.expect_error('QG02', 'Activation d''un groupe sans source refusée', $q$SELECT th.c_activate('species_group', '5a600000-0000-0000-0000-000000000002')$q$, '23514');
SELECT th.c_pass('species_group', '5a600000-0000-0000-0000-000000000001');
SELECT th.expect_error('QG03', 'Groupe ACTIVE figé, membres compris', $q$INSERT INTO ref.species_group_member (group_id, species_code) VALUES ('5a600000-0000-0000-0000-000000000001', 'fagus_sylvatica')$q$, '23514');
SELECT th.expect_value('QG04', 'Nouvelle version du groupe = nouvel objet avec ses membres', $q$WITH g AS (INSERT INTO ref.species_group (code, version, label, definition, source_ref, scope, organization_id) VALUES ('syn_group', 2, 'Groupe fictif v2', 'Déf.', '{"kind":"k","ref":"r"}', 'organization', '00000000-0000-0000-0000-0000000000a1') RETURNING id) SELECT count(*)::text FROM g$q$, '1');

-- Variables ---------------------------------------------------------------------------------------------------------------
INSERT INTO corpus.variable (id, code, version, value_type, canonical_unit, origin, metric_code, definition, scope, organization_id) VALUES
  ('5a700000-0000-0000-0000-000000000001', 'syn_density', 1, 'quantity', 'stems_ha', 'inventory_metric', 'n_ha', 'Densité de tiges (variable de test)', 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5a700000-0000-0000-0000-000000000002', 'syn_kind', 1, 'category', NULL, 'manual_input', NULL, 'Catégorie de test', 'organization', '00000000-0000-0000-0000-0000000000a1');
SELECT th.c_pass('variable', id) FROM unnest(ARRAY['5a700000-0000-0000-0000-000000000001', '5a700000-0000-0000-0000-000000000002']::uuid[]) id;
SELECT th.expect_error('QA00', 'Variable de grandeur sans unité canonique refusée', $q$INSERT INTO corpus.variable (code, version, value_type, origin, definition, scope, organization_id) VALUES ('v_x', 1, 'quantity', 'manual_input', 'x', 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '23514');

-- Règle de référence R1 v1 (décrite à l'identique dans @foret/rule-corpus, test PC11) ------------------------------------
SELECT th.c_rule('5a800000-0000-0000-0000-000000000001', '5a810000-0000-0000-0000-000000000001', 'SYN_RULE_1', 'regulatory', 'obligation', '2020-01-01',
                 '{"cmp": ">", "left": {"var": "syn_density"}, "right": {"param": "p_density"}}', 'listed');
INSERT INTO corpus.rule_species (rule_version_id, species_code) VALUES ('5a810000-0000-0000-0000-000000000001', 'quercus_robur'), ('5a810000-0000-0000-0000-000000000001', 'quercus_petraea');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES
  ('5a810000-0000-0000-0000-000000000001', 1, '5a100000-0000-0000-0000-000000000011'), ('5a810000-0000-0000-0000-000000000001', 2, '5a100000-0000-0000-0000-000000000041');
INSERT INTO corpus.rule_parameter (rule_version_id, name, value_type, unit, value_max, max_inclusive, value_as_written, citation_id) VALUES
  ('5a810000-0000-0000-0000-000000000001', 'p_density', 'quantity', 'stems_ha', 1234.50, true, 'valeur fictive', '5a400000-0000-0000-0000-000000000001');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a810000-0000-0000-0000-000000000001', '5a400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_pass('rule_version', '5a810000-0000-0000-0000-000000000001');
SELECT th.expect_value('QH05', 'Empreinte calculée par la base = empreinte calculée par @foret/rule-corpus (PC11)', $q$SELECT content_hash FROM corpus.rule_version WHERE id = '5a810000-0000-0000-0000-000000000001'$q$, 'cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120');
SELECT th.expect_value('QH06', 'Forme canonique SQL = @foret/canonical (vecteur CN02b : échappements, non-ASCII, emoji)', $q$SELECT corpus.content_hash(jsonb_build_object('s', E'a"b\\c\n\t\u0001é/€😀'))$q$, 'cadd850671e963b01579f9633bdc8e513de5df7e738a60270b5225d937fdb0e0');
SELECT th.expect_error('QH07', 'Forme canonique SQL : nombre non entier refusé', $q$SELECT corpus.canonical_json('{"x": 0.5}')$q$, '22023');
SELECT th.expect_value('QA06', 'SER qui intersecte la région du document : version activée (clause SER ET région)', $q$SELECT status FROM corpus.rule_version WHERE id = '5a810000-0000-0000-0000-000000000001'$q$, 'ACTIVE');
SELECT th.expect_value('QA07', 'Portée effective = document ET clauses : commune dans la région 91 ET dans la SER → applicable', $q$SELECT corpus.rule_territory_applies('5a810000-0000-0000-0000-000000000001', ARRAY['5a100000-0000-0000-0000-000000000031']::uuid[], '2025-01-01')::text$q$, 'true');
SELECT th.expect_value('QA08', 'Lieu dans la SER mais hors de la région du document : non applicable (intersects n''étend pas la portée)', $q$SELECT corpus.rule_territory_applies('5a810000-0000-0000-0000-000000000001', ARRAY['5a100000-0000-0000-0000-000000000033']::uuid[], '2025-01-01')::text$q$, 'false');
SELECT th.expect_value('QA09', 'Lieu dans la région mais hors de la SER : non applicable (ET entre clauses)', $q$SELECT corpus.rule_territory_applies('5a810000-0000-0000-0000-000000000001', ARRAY['5a100000-0000-0000-0000-000000000032']::uuid[], '2025-01-01')::text$q$, 'false');

-- QA — prérequis d'activation (chaque cas : version préparée puis activation refusée) --------------------------------------
-- QA01 sans citation d'énoncé
SELECT th.c_rule('5a800000-0000-0000-0000-000000000011', '5a820000-0000-0000-0000-000000000001', 'SYN_QA01', 'regulatory', 'obligation', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a820000-0000-0000-0000-000000000001', 1, '5a100000-0000-0000-0000-000000000011');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000001');
SELECT th.expect_error('QA01', 'Activation sans citation d''énoncé refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000001')$q$, '23514');
-- QA02 famille ≠ document (règle réglementaire citant un guide CNPF)
SELECT th.c_rule('5a800000-0000-0000-0000-000000000012', '5a820000-0000-0000-0000-000000000002', 'SYN_QA02', 'regulatory', 'obligation', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a820000-0000-0000-0000-000000000002', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a820000-0000-0000-0000-000000000002', '5a400000-0000-0000-0000-000000000002', 'statement');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000002');
SELECT th.expect_error('QA02', 'Famille de la règle ≠ famille du document cité : activation refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000002')$q$, '23514');
-- QA03 document remplacé
SELECT th.c_rule('5a800000-0000-0000-0000-000000000013', '5a820000-0000-0000-0000-000000000003', 'SYN_QA03', 'regulatory', 'obligation', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a820000-0000-0000-0000-000000000003', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a820000-0000-0000-0000-000000000003', '5a400000-0000-0000-0000-000000000003', 'statement');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000003');
SELECT th.expect_error('QA03', 'Citation d''un document « superseded » : activation refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000003')$q$, '23514');
-- QA04 sans clause territoriale ; QA05 clause sans lien avec le territoire du document
SELECT th.c_rule('5a800000-0000-0000-0000-000000000014', '5a820000-0000-0000-0000-000000000004', 'SYN_QA04', 'regulatory', 'obligation', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a820000-0000-0000-0000-000000000004', '5a400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000004');
SELECT th.expect_error('QA04', 'Activation sans clause territoriale refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000004')$q$, '23514');
SELECT th.c_rule('5a800000-0000-0000-0000-000000000015', '5a820000-0000-0000-0000-000000000005', 'SYN_QA05', 'regulatory', 'obligation', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a820000-0000-0000-0000-000000000005', 1, '5a100000-0000-0000-0000-000000000012');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a820000-0000-0000-0000-000000000005', '5a400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000005');
SELECT th.expect_error('QA05', 'Clause « région 92 » sans lien avec le document (région 91) : portée vide, activation refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000005')$q$, '23514');
-- QA10 portée essences « listed » vide ; QA11 groupe non ACTIVE ; QA12 stade non ACTIVE ; QA13 terme de stade utilisé comme station
SELECT th.c_rule('5a800000-0000-0000-0000-000000000016', '5a820000-0000-0000-0000-000000000006', 'SYN_QA10', 'regulatory', 'obligation', '2020-01-01', '{"is_known": {"var": "syn_density"}}', 'listed');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a820000-0000-0000-0000-000000000006', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a820000-0000-0000-0000-000000000006', '5a400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000006');
SELECT th.expect_error('QA10', 'Portée essences « listed » sans essence : activation refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000006')$q$, '23514');
SELECT th.c_rule('5a800000-0000-0000-0000-000000000017', '5a820000-0000-0000-0000-000000000007', 'SYN_QA11', 'regulatory', 'obligation', '2020-01-01', '{"is_known": {"var": "syn_density"}}', 'group');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a820000-0000-0000-0000-000000000007', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_species_group (rule_version_id, species_group_id) VALUES ('5a820000-0000-0000-0000-000000000007', '5a600000-0000-0000-0000-000000000002');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a820000-0000-0000-0000-000000000007', '5a400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000007');
SELECT th.expect_error('QA11', 'Groupe d''essences non ACTIVE : activation refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000007')$q$, '23514');
SELECT th.c_rule('5a800000-0000-0000-0000-000000000018', '5a820000-0000-0000-0000-000000000008', 'SYN_QA12', 'regulatory', 'obligation', '2020-01-01', '{"is_known": {"var": "syn_density"}}', 'all', 'listed');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a820000-0000-0000-0000-000000000008', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_stage (rule_version_id, term_id) VALUES ('5a820000-0000-0000-0000-000000000008', '5a500000-0000-0000-0000-000000000003');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a820000-0000-0000-0000-000000000008', '5a400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000008');
SELECT th.expect_error('QA12', 'Stade non ACTIVE : activation refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000008')$q$, '23514');
SELECT th.c_rule('5a800000-0000-0000-0000-000000000019', '5a820000-0000-0000-0000-000000000009', 'SYN_QA13', 'regulatory', 'obligation', '2020-01-01', '{"is_known": {"var": "syn_density"}}', 'all', 'all', 'listed');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a820000-0000-0000-0000-000000000009', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_station (rule_version_id, term_id) VALUES ('5a820000-0000-0000-0000-000000000009', '5a500000-0000-0000-0000-000000000001');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a820000-0000-0000-0000-000000000009', '5a400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000009');
SELECT th.expect_error('QA13', 'Terme de stade utilisé comme station : activation refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000009')$q$, '23514');
-- QA14 paramètre de grandeur sans unité ; QA15 sans citation ; QA16 unité incompatible ; QA17 variable inconnue
SELECT th.c_rule('5a800000-0000-0000-0000-000000000020', '5a820000-0000-0000-0000-000000000010', 'SYN_QA14', 'regulatory', 'obligation', '2020-01-01', '{"cmp": ">", "left": {"var": "syn_density"}, "right": {"param": "p_basal"}}');
SELECT th.expect_error('QA14', 'Paramètre de grandeur sans unité refusé', $q$INSERT INTO corpus.rule_parameter (rule_version_id, name, value_type, value_max, max_inclusive, value_as_written, citation_id) VALUES ('5a820000-0000-0000-0000-000000000010', 'p_basal', 'quantity', 1, true, 'x', '5a400000-0000-0000-0000-000000000001')$q$, '23514');
SELECT th.expect_error('QA15', 'Paramètre sans citation refusé', $q$INSERT INTO corpus.rule_parameter (rule_version_id, name, value_type, unit, value_max, max_inclusive, value_as_written) VALUES ('5a820000-0000-0000-0000-000000000010', 'p_basal', 'quantity', 'm2_ha', 1, true, 'x')$q$, '23502');
INSERT INTO corpus.rule_parameter (rule_version_id, name, value_type, unit, value_max, max_inclusive, value_as_written, citation_id) VALUES ('5a820000-0000-0000-0000-000000000010', 'p_basal', 'quantity', 'm2_ha', 1, true, 'valeur fictive', '5a400000-0000-0000-0000-000000000001');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a820000-0000-0000-0000-000000000010', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a820000-0000-0000-0000-000000000010', '5a400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000010');
SELECT th.expect_error('QA16', 'Densité de tiges comparée à une surface terrière : grandeurs incompatibles, activation refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000010')$q$, '23514');
SELECT th.c_rule('5a800000-0000-0000-0000-000000000021', '5a820000-0000-0000-0000-000000000011', 'SYN_QA17', 'regulatory', 'obligation', '2020-01-01', '{"is_known": {"var": "variable_inconnue"}}');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a820000-0000-0000-0000-000000000011', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a820000-0000-0000-0000-000000000011', '5a400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000011');
SELECT th.expect_error('QA17', 'Condition citant une variable inconnue : activation refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000011')$q$, '23514');
-- QA18 nœud numérique à toute profondeur ; QA19 force incohérente avec la famille ; QA20 documents synthétique et réel mélangés
SELECT th.expect_error('QA18', 'Valeur numérique nue dans une condition imbriquée refusée', $q$SELECT th.c_rule('5a800000-0000-0000-0000-000000000022', '5a820000-0000-0000-0000-000000000012', 'SYN_QA18', 'regulatory', 'obligation', '2020-01-01', '{"and": [{"is_known": {"var": "syn_density"}}, {"cmp": ">", "left": {"var": "syn_density"}, "right": 5}]}')$q$, '23514');
SELECT th.expect_error('QA18b', 'Valeur numérique dans un tableau annexe d''un nœud refusée', $q$SELECT th.c_rule('5a800000-0000-0000-0000-000000000022', '5a820000-0000-0000-0000-000000000012', 'SYN_QA18', 'regulatory', 'obligation', '2020-01-01', '{"not": {"is_known": {"var": "syn_density"}, "x": [1]}}')$q$, '23514');
SELECT th.expect_error('QA19', 'Force « recommendation » sur une règle réglementaire refusée', $q$SELECT th.c_rule('5a800000-0000-0000-0000-000000000023', '5a820000-0000-0000-0000-000000000013', 'SYN_QA19', 'regulatory', 'recommendation', '2020-01-01', '{"is_known": {"var": "syn_density"}}')$q$, '23514');
SELECT th.c_rule('5a800000-0000-0000-0000-000000000024', '5a820000-0000-0000-0000-000000000014', 'SYN_QA20', 'regulatory', 'obligation', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a820000-0000-0000-0000-000000000014', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a820000-0000-0000-0000-000000000014', '5a400000-0000-0000-0000-000000000001', 'statement'), ('5a820000-0000-0000-0000-000000000014', '5a400000-0000-0000-0000-000000000004', 'statement');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000014');
SELECT th.expect_error('QA20', 'Documents synthétique et réel mélangés : activation refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000014')$q$, '23514');

-- QW — suite du circuit ---------------------------------------------------------------------------------------------------
SELECT th.c_rule('5a800000-0000-0000-0000-000000000025', '5a820000-0000-0000-0000-000000000015', 'SYN_QW', 'regulatory', 'obligation', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000015', 'transcribe');
SELECT th.as_user('oidc|carol');
SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000015', 'check');
SELECT th.expect_error('QW12', 'Demande de correction sans note refusée', $q$SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000015', 'request_changes')$q$, '23514');
SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000015', 'request_changes', 'Énoncé à reprendre');
SELECT th.expect_value('QW13', 'Demande de correction motivée : retour à « transcribed », vérificateur effacé, journalisé', $q$SELECT review_status || '/' || (checked_by IS NULL)::text || '/' || (SELECT count(*) FROM corpus.review_event WHERE object_id = '5a820000-0000-0000-0000-000000000015' AND action = 'request_changes') FROM corpus.rule_version WHERE id = '5a820000-0000-0000-0000-000000000015'$q$, 'transcribed/true/1');

SELECT th.as_user('oidc|carol'); SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000015', 'check');
SELECT th.expect_value('QW14', 'Marquée ambiguë (note obligatoire)', $q$SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000015', 'mark_ambiguous', 'Texte ambigu')$q$, 'ambiguous');
SELECT th.expect_error('QW15', 'Version ambiguë jamais activable', $q$SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000015', 'activate')$q$, '23514');
SELECT th.expect_error('QW16', 'Rejet sans note refusé', $q$SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000014', 'reject')$q$, '23514');
SELECT th.expect_error('QW17', 'Journal de relecture non modifiable par le rôle applicatif', $q$UPDATE corpus.review_event SET note = 'x'$q$, '42501');
SELECT th.as_user('oidc|alice');
UPDATE corpus.reviewer_grant SET revoked_at = now() WHERE user_id = '00000000-0000-0000-0000-0000000000a3' AND capability = 'checker';
SELECT th.c_rule('5a800000-0000-0000-0000-000000000026', '5a820000-0000-0000-0000-000000000016', 'SYN_QW18', 'regulatory', 'obligation', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000016', 'transcribe');
SELECT th.expect_error('QW18', 'Habilitation révoquée inopérante', $q$SELECT th.as_user('oidc|carol'), corpus.review('rule_version', '5a820000-0000-0000-0000-000000000016', 'check')$q$, '42501');
INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability) VALUES ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', 'checker');
INSERT INTO corpus.review_policy (organization_id, min_distinct_people, effective_from, note) VALUES ('00000000-0000-0000-0000-0000000000a1', 3, now() - interval '2 minutes', 'Politique de test à 3 personnes');
SELECT th.as_user('oidc|carol');
SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000016', 'check');
SELECT th.expect_error('QW19', 'Politique 3 personnes : le vérificateur ne peut pas valider', $q$SELECT corpus.review('rule_version', '5a820000-0000-0000-0000-000000000016', 'validate')$q$, '42501');
SELECT th.as_user('oidc|alice');
INSERT INTO corpus.review_policy (organization_id, min_distinct_people, effective_from, note) VALUES ('00000000-0000-0000-0000-0000000000a1', 2, now() - interval '1 minute', 'Retour à 2 personnes');
SELECT th.expect_error('QW20', 'Politique de relecture non modifiable (ajout seul)', $q$UPDATE corpus.review_policy SET min_distinct_people = 3$q$, '42501');

SELECT th.as_user('oidc|alice');
SELECT th.expect_error('QW21', 'Drapeau corpus.copying posé par l''application : la garde des éléments d''un objet ACTIVE tient', $q$SELECT set_config('corpus.copying', 'on', true); INSERT INTO corpus.rule_species (rule_version_id, species_code) VALUES ('5a810000-0000-0000-0000-000000000001', 'fagus_sylvatica')$q$, '23514');
SELECT set_config('corpus.copying', 'off', true);

-- QV — périodes d'effet -----------------------------------------------------------------------------------------------------
SELECT th.c_rule('5a800000-0000-0000-0000-000000000001', '5a810000-0000-0000-0000-000000000002', 'SYN_RULE_1', 'regulatory', 'obligation', '2025-01-01',
                 '{"cmp": ">", "left": {"var": "syn_density"}, "right": {"param": "p_density"}}', 'all', 'all', 'not_restricted', 2);
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a810000-0000-0000-0000-000000000002', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_parameter (rule_version_id, name, value_type, unit, value_max, max_inclusive, value_as_written, citation_id) VALUES
  ('5a810000-0000-0000-0000-000000000002', 'p_density', 'quantity', 'stems_ha', 1234.60, true, 'valeur fictive v2', '5a400000-0000-0000-0000-000000000001');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a810000-0000-0000-0000-000000000002', '5a400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_ready('rule_version', '5a810000-0000-0000-0000-000000000002');
SELECT th.expect_error('QV01', 'Deux versions ACTIVE d''une même règle qui se recouvrent : refus', $q$SELECT th.c_activate('rule_version', '5a810000-0000-0000-0000-000000000002')$q$, '23P01');
SELECT th.expect_error('QV02', 'Clôture de période sans habilitation « validator » refusée', $q$SELECT th.as_user('oidc|dave'), corpus.close_rule_version('5a810000-0000-0000-0000-000000000001', '2025-01-01', 'x')$q$, '42501');
SELECT th.as_user('oidc|carol');
SELECT corpus.close_rule_version('5a810000-0000-0000-0000-000000000001', '2025-01-01', 'Remplacée par la version 2 (test)');
SELECT th.expect_value('QV03', 'Clôture une fois : effective_to posé, empreinte inchangée (contenu transcrit), journalisée', $q$SELECT effective_to::text || '/' || content_hash || '/' || (SELECT count(*) FROM corpus.review_event WHERE object_id = '5a810000-0000-0000-0000-000000000001' AND action = 'close_effective') FROM corpus.rule_version WHERE id = '5a810000-0000-0000-0000-000000000001'$q$, '2025-01-01/cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120/1');
SELECT th.expect_error('QV04', 'Seconde clôture refusée', $q$SELECT corpus.close_rule_version('5a810000-0000-0000-0000-000000000001', '2026-01-01', 'x')$q$, '23514');
SELECT th.expect_value('QV05', 'Version 2 activée après la fin de la version 1 (périodes contiguës)', $q$SELECT th.c_activate('rule_version', '5a810000-0000-0000-0000-000000000002')$q$, 'ACTIVE');
SELECT th.as_user('oidc|alice');
SELECT th.expect_error('QV06', 'Toute autre modification d''une version ACTIVE refusée', $q$UPDATE corpus.rule_version SET statement_as_written = 'autre' WHERE id = '5a810000-0000-0000-0000-000000000002'$q$, '23514');
SELECT th.c_rule('5a800000-0000-0000-0000-000000000027', '5a820000-0000-0000-0000-000000000017', 'SYN_QV07', 'regulatory', 'obligation', NULL, '{"is_known": {"var": "syn_density"}}');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a820000-0000-0000-0000-000000000017', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a820000-0000-0000-0000-000000000017', '5a400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000017');
SELECT th.expect_error('QV07', 'Activation sans effective_from refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000017')$q$, '23514');
SELECT th.c_rule('5a800000-0000-0000-0000-000000000028', '5a820000-0000-0000-0000-000000000018', 'SYN_QV08', 'regulatory', 'obligation', '2018-01-01', '{"is_known": {"var": "syn_density"}}');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a820000-0000-0000-0000-000000000018', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a820000-0000-0000-0000-000000000018', '5a400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_ready('rule_version', '5a820000-0000-0000-0000-000000000018');
SELECT th.expect_error('QV08', 'Période antérieure à la vigueur du document : activation refusée', $q$SELECT th.c_activate('rule_version', '5a820000-0000-0000-0000-000000000018')$q$, '23514');

-- QH — empreinte et immuabilité ---------------------------------------------------------------------------------------------
SELECT th.expect_error('QH01', 'Ajout d''un élément à une version ACTIVE refusé', $q$INSERT INTO corpus.rule_species (rule_version_id, species_code) VALUES ('5a810000-0000-0000-0000-000000000001', 'fagus_sylvatica')$q$, '23514');
SELECT th.expect_value('QH02', 'Seuil modifié → empreinte différente', $q$SELECT (corpus.content_hash(jsonb_set(corpus.content_rule_version('5a810000-0000-0000-0000-000000000001'), '{parameters,0,max}', '"1234.6"')) <> content_hash)::text FROM corpus.rule_version WHERE id = '5a810000-0000-0000-0000-000000000001'$q$, 'true');
SELECT th.expect_value('QH03', 'Empreinte recalculée identique à l''empreinte enregistrée (déterministe)', $q$SELECT (corpus.content_hash(corpus.content_rule_version('5a810000-0000-0000-0000-000000000001')) = content_hash)::text FROM corpus.rule_version WHERE id = '5a810000-0000-0000-0000-000000000001'$q$, 'true');

-- QM — décisions du gestionnaire et conflits ------------------------------------------------------------------------------
SELECT th.expect_error('QM01', 'Décision sans motif refusée', $q$SELECT corpus.record_manager_decision('SYN_DEC_0', '30000000-0000-0000-0000-0000000000a1', 'Choix fictif', ' ', '2021-01-01')$q$, '23514');
SELECT th.expect_error('QM02', 'Décision par un non-manager refusée', $q$SELECT th.as_user('oidc|carol'), corpus.record_manager_decision('SYN_DEC_0', '30000000-0000-0000-0000-0000000000a1', 'Choix fictif', 'Motif', '2021-01-01')$q$, '42501');
SELECT th.as_user('oidc|alice');
CREATE TEMP TABLE dec (k text, id uuid) ON COMMIT DROP;
GRANT ALL ON dec TO foret_app, foret_owner;
INSERT INTO dec SELECT 'd1', corpus.record_manager_decision('SYN_DEC_1', '30000000-0000-0000-0000-0000000000a1', 'Choix fictif contraire', 'Motif fictif du gestionnaire', '2021-01-01');
INSERT INTO dec SELECT 'd2', corpus.record_manager_decision('SYN_DEC_2', '30000000-0000-0000-0000-0000000000a1', 'Choix fictif sans relation', 'Motif fictif', '2021-01-01');
SELECT th.expect_value('QM03', 'Décision enregistrée (auteur, date, motif) ; version « decided » ACTIVE de famille manager_decision', $q$SELECT d.decided_by = '00000000-0000-0000-0000-0000000000a2' AND v.status = 'ACTIVE' AND v.review_status = 'decided' AND v.rule_family = 'manager_decision' FROM corpus.manager_decision d JOIN corpus.rule_version v ON v.id = d.rule_version_id WHERE d.id = (SELECT id FROM dec WHERE k = 'd1')$q$, 'true');
INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation, note)
  SELECT d.rule_version_id, '5a810000-0000-0000-0000-000000000002', 'contradicts_regulatory', 'Le gestionnaire assume un écart (test)' FROM corpus.manager_decision d WHERE d.id = (SELECT id FROM dec WHERE k = 'd1');
SELECT th.expect_value('QM04', 'Relation humaine « contradicts_regulatory » → conflit ouvert ; l''obligation reste ACTIVE et visible', $q$SELECT (SELECT status FROM corpus.conformity_conflict WHERE manager_decision_id = (SELECT id FROM dec WHERE k = 'd1')) || '/' || (SELECT status FROM corpus.rule_version WHERE id = '5a810000-0000-0000-0000-000000000002') || '/' || (SELECT count(*) FROM corpus.open_conformity_conflicts)$q$, 'open/ACTIVE/1');
SELECT th.expect_value('QM05', 'Sans relation humaine, aucun conflit (aucune détection sémantique)', $q$SELECT count(*)::text FROM corpus.conformity_conflict WHERE manager_decision_id = (SELECT id FROM dec WHERE k = 'd2')$q$, '0');
SELECT th.expect_error('QA21', 'Règle de famille manager_decision créée hors de corpus.record_manager_decision() : refusée', $q$INSERT INTO corpus.rule (code, scope, organization_id, rule_family) VALUES ('SYN_DEC_X', 'organization', '00000000-0000-0000-0000-0000000000a1', 'manager_decision')$q$, '42501');
SET LOCAL ROLE foret_owner;
INSERT INTO corpus.rule_version (id, rule_id, version, rule_family, normative_force, rule_kind, statement_as_written, effective_from, species_scope_mode, stage_scope_mode, station_scope_mode, condition,
                                 scope, organization_id, review_status, transcribed_by, checked_by, validated_by)
  SELECT '5a850000-0000-0000-0000-000000000001', rule_id, 2, 'manager_decision', 'manager_choice', 'threshold', 'Contournement simulé', '2022-01-01', 'all', 'all', 'not_restricted', '{}',
         'organization', '00000000-0000-0000-0000-0000000000a1', 'validated', '00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000a3'
  FROM corpus.rule_version WHERE id = (SELECT rule_version_id FROM corpus.manager_decision WHERE id = (SELECT id FROM dec WHERE k = 'd2'));
SET LOCAL ROLE foret_app;
SELECT th.expect_error('QA21b', 'Version manager_decision parvenue au circuit (insertion simulée) : activation refusée', $q$SELECT th.c_activate('rule_version', '5a850000-0000-0000-0000-000000000001')$q$, '23514');
SELECT th.as_user('oidc|alice');
SELECT th.c_rule('5a800000-0000-0000-0000-000000000030', '5a830000-0000-0000-0000-000000000001', 'SYN_TECH_1', 'cnpf_technical', 'recommendation', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a830000-0000-0000-0000-000000000001', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a830000-0000-0000-0000-000000000001', '5a400000-0000-0000-0000-000000000002', 'statement');
SELECT th.c_pass('rule_version', '5a830000-0000-0000-0000-000000000001');
SELECT th.expect_error('QM06', '« contradicts_regulatory » vers une recommandation technique refusé', $q$INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation, note) SELECT rule_version_id, '5a830000-0000-0000-0000-000000000001', 'contradicts_regulatory', 'x' FROM corpus.manager_decision WHERE id = (SELECT id FROM dec WHERE k = 'd2')$q$, '23514');
SELECT th.expect_value('QM07', '« deviates_from » vers une recommandation : enregistré, sans conflit de conformité', $q$WITH r AS (INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation, note) SELECT rule_version_id, '5a830000-0000-0000-0000-000000000001', 'deviates_from', 'Écart technique motivé' FROM corpus.manager_decision WHERE id = (SELECT id FROM dec WHERE k = 'd2') RETURNING 1) SELECT count(*) || '/' || (SELECT count(*) FROM corpus.conformity_conflict WHERE manager_decision_id = (SELECT id FROM dec WHERE k = 'd2')) FROM r$q$, '1/0');
SELECT th.expect_error('QM08', 'Conflit non supprimable par le rôle applicatif', $q$DELETE FROM corpus.conformity_conflict$q$, '42501');
SELECT th.expect_error('QM09', 'Relation d''une décision posée par un non-manager refusée', $q$SELECT th.as_user('oidc|carol'), 1 FROM (SELECT 1) x; INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation, note) SELECT rule_version_id, '5a810000-0000-0000-0000-000000000002', 'contradicts_regulatory', 'x' FROM corpus.manager_decision WHERE id = (SELECT id FROM dec WHERE k = 'd2')$q$, '42501');
SELECT th.as_user('oidc|alice');
SELECT corpus.acknowledge_conflict((SELECT id FROM corpus.conformity_conflict WHERE manager_decision_id = (SELECT id FROM dec WHERE k = 'd1')), 'Pris en compte (test)');
SELECT th.expect_value('QM10', 'Accusé de réception motivé : le conflit reste visible', $q$SELECT status || '/' || (SELECT count(*) FROM corpus.open_conformity_conflicts) FROM corpus.conformity_conflict WHERE manager_decision_id = (SELECT id FROM dec WHERE k = 'd1')$q$, 'acknowledged/1');
SELECT corpus.supersede_manager_decision((SELECT id FROM dec WHERE k = 'd1'), 'Décision remplacée (test)');
SELECT th.expect_value('QM11', 'Décision remplacée → conflit fermé automatiquement, motif « decision_superseded »', $q$SELECT status || '/' || closed_reason FROM corpus.conformity_conflict WHERE manager_decision_id = (SELECT id FROM dec WHERE k = 'd1')$q$, 'closed/decision_superseded');

-- QP — promotion organisation → plateforme ------------------------------------------------------------------------------
SELECT th.expect_error('QP01', 'Promotion sans habilitation « validator » plateforme refusée', $q$SELECT corpus.promote('document', '5a300000-0000-0000-0000-000000000007', 'x')$q$, '42501');
SELECT th.as_user('oidc|pat');
SELECT corpus.grant_platform_capability('00000000-0000-0000-0000-0000000000a9', 'validator', 'Test 5A');
SELECT corpus.grant_platform_capability('00000000-0000-0000-0000-0000000000a9', 'checker', 'Test 5A');
SELECT th.expect_error('QP02', 'Objet synthétique jamais promu', $q$SELECT corpus.promote('document', '5a300000-0000-0000-0000-000000000001', 'x')$q$, '23514');
SELECT th.expect_error('QP03', 'Source non ACTIVE refusée', $q$SELECT corpus.promote('document', '5a300000-0000-0000-0000-000000000009', 'x')$q$, '23514');
SELECT th.expect_error('QP04', 'Dépendance non promue (citation avant son document) refusée', $q$SELECT corpus.promote('citation', '5a400000-0000-0000-0000-000000000004', 'x')$q$, '23514');
CREATE TEMP TABLE prm (k text, id uuid) ON COMMIT DROP;
GRANT ALL ON prm TO foret_app, foret_owner;
INSERT INTO prm SELECT 'doc', corpus.promote('document', '5a300000-0000-0000-0000-000000000007', 'Promotion de test');
SELECT corpus.review('document', (SELECT id FROM prm WHERE k = 'doc'), 'validate'), corpus.review('document', (SELECT id FROM prm WHERE k = 'doc'), 'activate');
INSERT INTO prm SELECT 'cit', corpus.promote('citation', '5a400000-0000-0000-0000-000000000004', 'Promotion de test');
SELECT corpus.review('citation', (SELECT id FROM prm WHERE k = 'cit'), 'activate');
INSERT INTO prm SELECT 'var', corpus.promote('variable', '5a700000-0000-0000-0000-000000000001', 'Promotion de test');
SELECT corpus.review('variable', (SELECT id FROM prm WHERE k = 'var'), 'validate'), corpus.review('variable', (SELECT id FROM prm WHERE k = 'var'), 'activate');
SELECT th.expect_value('QP05', 'Cible plateforme : nouvel objet (autre UUID, portée plateforme), source inchangée, même empreinte', $q$SELECT (t.id <> s.id AND t.scope = 'platform' AND s.scope = 'organization' AND s.status = 'ACTIVE' AND t.content_hash = s.content_hash)::text FROM corpus.source_document s, corpus.source_document t WHERE s.id = '5a300000-0000-0000-0000-000000000007' AND t.id = (SELECT id FROM prm WHERE k = 'doc')$q$, 'true');
-- Règle non synthétique promue (alice transcrit, carol vérifie et valide en organisation ; pat valide en plateforme).
SELECT th.as_user('oidc|alice');
SELECT th.c_rule('5a800000-0000-0000-0000-000000000040', '5a840000-0000-0000-0000-000000000001', 'FICT_RULE', 'regulatory', 'prohibition', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a840000-0000-0000-0000-000000000001', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a840000-0000-0000-0000-000000000001', '5a400000-0000-0000-0000-000000000004', 'statement');
SELECT th.c_pass('rule_version', '5a840000-0000-0000-0000-000000000001');
SELECT th.as_user('oidc|pat');
INSERT INTO prm SELECT 'rule', corpus.promote('rule_version', '5a840000-0000-0000-0000-000000000001', 'Promotion de test');
SELECT corpus.review('rule_version', (SELECT id FROM prm WHERE k = 'rule'), 'validate'), corpus.review('rule_version', (SELECT id FROM prm WHERE k = 'rule'), 'activate');
SELECT th.expect_value('QP06', 'Version de règle promue : même empreinte que la source (UUID, portée, règle tête différents), même période', $q$SELECT (t.content_hash = s.content_hash AND t.id <> s.id AND t.rule_id <> s.rule_id AND t.effective_from = s.effective_from AND t.effective_to IS NOT DISTINCT FROM s.effective_to)::text FROM corpus.rule_version s, corpus.rule_version t WHERE s.id = '5a840000-0000-0000-0000-000000000001' AND t.id = (SELECT id FROM prm WHERE k = 'rule')$q$, 'true');
SELECT th.expect_value('QP07', 'Provenance enregistrée : source, organisation, empreinte source, demandeur', $q$SELECT count(*)::text FROM corpus.promotion WHERE source_organization_id = '00000000-0000-0000-0000-0000000000a1' AND requested_by = '00000000-0000-0000-0000-0000000000a9' AND source_content_hash IS NOT NULL$q$, '4');
SELECT th.expect_error('QP08', 'Décision du gestionnaire jamais promue', $q$SELECT corpus.promote('rule_version', (SELECT rule_version_id FROM corpus.manager_decision WHERE id = (SELECT id FROM dec WHERE k = 'd2')), 'x')$q$, '23514');
-- Altération simulée (propriétaire) d'une cible promue en brouillon : contenu, puis période.
SELECT th.as_user('oidc|alice');
SELECT th.c_rule('5a800000-0000-0000-0000-000000000041', '5a840000-0000-0000-0000-000000000002', 'FICT_RULE_2', 'regulatory', 'prohibition', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5a840000-0000-0000-0000-000000000002', 1, '5a100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5a840000-0000-0000-0000-000000000002', '5a400000-0000-0000-0000-000000000004', 'statement');
SELECT th.c_pass('rule_version', '5a840000-0000-0000-0000-000000000002');
SELECT th.as_user('oidc|pat');
INSERT INTO prm SELECT 'rule2', corpus.promote('rule_version', '5a840000-0000-0000-0000-000000000002', 'Promotion de test');
SELECT corpus.review('rule_version', (SELECT id FROM prm WHERE k = 'rule2'), 'validate');
SET LOCAL ROLE foret_owner;
UPDATE corpus.rule_version SET statement_as_written = 'Énoncé altéré' WHERE id = (SELECT id FROM prm WHERE k = 'rule2');
SET LOCAL ROLE foret_app;
SELECT th.expect_error('QP09', 'Contenu de la cible modifié : activation refusée (empreinte ≠ source)', $q$SELECT corpus.review('rule_version', (SELECT id FROM prm WHERE k = 'rule2'), 'activate')$q$, '23514');
SET LOCAL ROLE foret_owner;
UPDATE corpus.rule_version SET statement_as_written = 'Énoncé fictif de test', effective_to = '2030-01-01' WHERE id = (SELECT id FROM prm WHERE k = 'rule2');
SET LOCAL ROLE foret_app;
SELECT th.expect_error('QP10', 'Période de la cible ≠ période de la source : activation refusée (contrôle séparé de l''empreinte)', $q$SELECT corpus.review('rule_version', (SELECT id FROM prm WHERE k = 'rule2'), 'activate')$q$, '23514');
SET LOCAL ROLE foret_owner;
SELECT th.expect_error('QP11', 'Changement de portée d''une ligne existante refusé, même pour le propriétaire', $q$UPDATE corpus.source_document SET scope = 'platform', organization_id = NULL WHERE id = '5a300000-0000-0000-0000-000000000005'$q$, '23514');
SET LOCAL ROLE foret_app;

-- QL — RLS et audit ----------------------------------------------------------------------------------------------------------
SELECT th.as_user('oidc|bob', '00000000-0000-0000-0000-0000000000b1');
SELECT th.expect_value('QL01', 'Autre organisation : aucun objet du corpus d''A visible', $q$SELECT (SELECT count(*) FROM corpus.source_document WHERE organization_id IS NOT NULL) + (SELECT count(*) FROM corpus.rule_version WHERE organization_id IS NOT NULL) + (SELECT count(*) FROM corpus.manager_decision) + (SELECT count(*) FROM corpus.conformity_conflict)$q$, '0');
SELECT th.expect_value('QL02', 'Plateforme : ACTIVE visible de tous (document, citation, variable, version), brouillon promu invisible sans habilitation plateforme', $q$SELECT (SELECT count(*) FROM corpus.source_document WHERE scope = 'platform') || '/' || (SELECT count(*) FROM corpus.rule_version WHERE scope = 'platform') || '/' || (SELECT count(*) FROM corpus.rule_version WHERE id = (SELECT id FROM prm WHERE k = 'rule2'))$q$, '1/1/0');
SELECT th.expect_error('QL03', 'Écriture dans le corpus d''une autre organisation refusée', $q$INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, scope, organization_id) VALUES ('regulatory', 'x', 'X9', 'x', 'srgs', 'x', 'in_force', 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '42501');
SELECT th.as_user('oidc|dave');
SELECT th.expect_value('QL04', 'Organisation, membre non habilité : ACTIVE visibles, brouillons et objets refusés invisibles', $q$SELECT (SELECT count(*) FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000001') || '/' || (SELECT count(*) FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000009') || '/' || (SELECT count(*) FROM corpus.rule_version WHERE id = '5a820000-0000-0000-0000-000000000015')$q$, '1/0/0');
SELECT th.as_user('oidc|carol');
SELECT corpus.review('term', '5a500000-0000-0000-0000-000000000002', 'archive');
SELECT th.expect_value('QL05', 'Habilité : brouillons et archives visibles ; ARCHIVED figé', $q$SELECT (SELECT count(*) FROM corpus.source_document WHERE id = '5a300000-0000-0000-0000-000000000009') || '/' || (SELECT status FROM corpus.term WHERE id = '5a500000-0000-0000-0000-000000000002')$q$, '1/ARCHIVED');
SELECT th.as_user('oidc|dave');
SELECT th.expect_value('QL06', 'Version ARCHIVED invisible à l''usage normal (pas d''élargissement de la RLS en 5A)', $q$SELECT count(*)::text FROM corpus.term WHERE id = '5a500000-0000-0000-0000-000000000002'$q$, '0');
RESET ROLE;
SELECT th.expect_value('QL07', 'Audit : insertions journalisées pour chaque table du corpus', $q$SELECT count(DISTINCT table_name)::text FROM audit.audit_event WHERE table_schema IN ('corpus', 'ref') AND table_name IN ('source_document', 'document_territory', 'citation', 'term', 'species_group', 'species_group_member', 'variable', 'rule', 'rule_version', 'rule_territory', 'rule_species', 'rule_parameter', 'rule_citation', 'rule_relation', 'manager_decision', 'conformity_conflict', 'promotion', 'reviewer_grant', 'review_policy', 'territory', 'territory_relation') AND operation = 'INSERT'$q$, '21');
SET LOCAL ROLE foret_app;
SELECT app.clear_context();
SELECT th.expect_value('QL08', 'Sans contexte : aucun objet d''organisation visible', $q$SELECT ((SELECT count(*) FROM corpus.source_document WHERE organization_id IS NOT NULL) + (SELECT count(*) FROM corpus.manager_decision))::text$q$, '0');
ROLLBACK;
