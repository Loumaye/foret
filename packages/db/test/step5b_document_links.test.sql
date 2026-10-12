-- Étape 5B — liens entre documents (0018) et sélection diagnostique par lieu et par date. Données SYNTHÉTIQUES,
-- annulées en fin de fichier. Comptes : alice (transcriptrice A), carol (vérificatrice/validatrice A), bob (B).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
CREATE FUNCTION th.as_user(p_subject text, p_org uuid DEFAULT '00000000-0000-0000-0000-0000000000a1') RETURNS void LANGUAGE plpgsql AS $$
BEGIN PERFORM app.set_context_for_subject('https://idp.test', p_subject, p_org); END $$;
CREATE FUNCTION th.c_pass(p_kind text, p_id uuid) RETURNS text LANGUAGE plpgsql AS $$
BEGIN
  PERFORM th.as_user('oidc|alice'); PERFORM corpus.review(p_kind, p_id, 'transcribe');
  PERFORM th.as_user('oidc|carol'); PERFORM corpus.review(p_kind, p_id, 'check');
  IF (SELECT needs_validation FROM corpus.reviewed_kind WHERE kind = p_kind) THEN PERFORM corpus.review(p_kind, p_id, 'validate'); END IF;
  PERFORM corpus.review(p_kind, p_id, 'activate'); PERFORM th.as_user('oidc|alice');
  RETURN 'ACTIVE';
END $$;
CREATE FUNCTION th.c_doc(p_id uuid, p_code text, p_type text, p_from date, p_to date, p_status text, p_syn boolean DEFAULT true) RETURNS text LANGUAGE plpgsql AS $$
BEGIN
  INSERT INTO corpus.source_document (id, rule_family, issuer, document_code, edition_as_written, document_type, title, in_force_from, in_force_to, legal_status,
                                      attachment_id, is_synthetic, scope, organization_id)
  VALUES (p_id, 'regulatory', 'Émetteur fictif (test)', p_code, '1', p_type, 'Document fictif ' || p_code, p_from, p_to, p_status,
          '5b200000-0000-0000-0000-000000000001', p_syn, 'organization', '00000000-0000-0000-0000-0000000000a1');
  RETURN 'draft';
END $$;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA th TO foret_app;

INSERT INTO ref.territory (id, kind, code, name, source_label, source_ref) VALUES
  ('5b100000-0000-0000-0000-000000000011', 'region', '91', 'Région fictive 91', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5B"}'),
  ('5b100000-0000-0000-0000-000000000012', 'region', '92', 'Région fictive 92', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5B"}'),
  ('5b100000-0000-0000-0000-000000000021', 'department', '98', 'Département fictif 98', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5B"}'),
  ('5b100000-0000-0000-0000-000000000031', 'commune', '98001', 'Commune fictive 1', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5B"}'),
  ('5b100000-0000-0000-0000-000000000041', 'sylvoecoregion', 'SYN_SER', 'SER fictive', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5B"}'),
  ('5b100000-0000-0000-0000-000000000032', 'commune', '98002', 'Commune fictive 2 (dans la SER, hors région 91)', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5B"}');
INSERT INTO ref.territory_relation (subject_id, object_id, relation, source_label, source_ref) VALUES
  ('5b100000-0000-0000-0000-000000000021', '5b100000-0000-0000-0000-000000000011', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5B"}'),
  ('5b100000-0000-0000-0000-000000000031', '5b100000-0000-0000-0000-000000000021', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5B"}'),
  ('5b100000-0000-0000-0000-000000000041', '5b100000-0000-0000-0000-000000000011', 'intersects', 'Fictif', '{"kind":"fixture_synthetic","ref":"5B"}'),
  ('5b100000-0000-0000-0000-000000000032', '5b100000-0000-0000-0000-000000000041', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5B"}'),
  ('5b100000-0000-0000-0000-000000000032', '5b100000-0000-0000-0000-000000000012', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5B"}');
INSERT INTO core.attachment (id, organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES
  ('5b200000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'document', 'corpus/syn5b.pdf', repeat('5', 64), 'application/pdf', 1, 'public');

SET LOCAL ROLE foret_app;
SELECT th.as_user('oidc|alice');
INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', 'transcriber'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', 'checker'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', 'validator');
-- Deux anciens schémas, un acte d'approbation, un nouveau schéma, une annexe.
SELECT th.c_doc('5b300000-0000-0000-0000-000000000001', 'SYN_OLD_A', 'srgs', '2006-01-01', '2024-04-15', 'repealed');
SELECT th.c_doc('5b300000-0000-0000-0000-000000000002', 'SYN_OLD_B', 'srgs', '2006-01-01', '2024-04-15', 'repealed');
SELECT th.c_doc('5b300000-0000-0000-0000-000000000003', 'SYN_ACT', 'approval_act', '2024-04-15', NULL, 'in_force');
SELECT th.c_doc('5b300000-0000-0000-0000-000000000004', 'SYN_NEW', 'srgs', '2024-04-15', NULL, 'in_force');
SELECT th.c_doc('5b300000-0000-0000-0000-000000000005', 'SYN_REAL', 'srgs', NULL, NULL, 'in_force', false);
INSERT INTO corpus.document_territory (document_id, territory_id) SELECT d, '5b100000-0000-0000-0000-000000000011'::uuid FROM unnest(ARRAY[
  '5b300000-0000-0000-0000-000000000001', '5b300000-0000-0000-0000-000000000003', '5b300000-0000-0000-0000-000000000004']::uuid[]) d;
INSERT INTO corpus.document_territory (document_id, territory_id) VALUES ('5b300000-0000-0000-0000-000000000002', '5b100000-0000-0000-0000-000000000012');

SELECT th.expect_error('QK01', 'approved_by vers un document qui n''est pas un acte d''approbation : refusé', $q$INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind) VALUES ('5b300000-0000-0000-0000-000000000004', '5b300000-0000-0000-0000-000000000001', 'approved_by')$q$, '23514');
SELECT th.expect_error('QK02', 'Lien d''un document vers lui-même refusé', $q$INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind) VALUES ('5b300000-0000-0000-0000-000000000004', '5b300000-0000-0000-0000-000000000004', 'supersedes')$q$, '23514');
SELECT th.expect_error('QK03', 'supersedes entre documents synthétique et réel refusé', $q$INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind) VALUES ('5b300000-0000-0000-0000-000000000005', '5b300000-0000-0000-0000-000000000001', 'supersedes')$q$, '23514');
INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind, note) VALUES
  ('5b300000-0000-0000-0000-000000000004', '5b300000-0000-0000-0000-000000000003', 'approved_by', 'Acte fictif'),
  ('5b300000-0000-0000-0000-000000000004', '5b300000-0000-0000-0000-000000000001', 'supersedes', 'Remplacement fictif A'),
  ('5b300000-0000-0000-0000-000000000004', '5b300000-0000-0000-0000-000000000002', 'supersedes', 'Remplacement fictif B');
SELECT th.expect_value('QK04', 'Plusieurs documents remplacés par un seul (fusion de régions) : liens multiples', $q$SELECT count(*)::text FROM corpus.document_link WHERE from_document_id = '5b300000-0000-0000-0000-000000000004' AND link_kind = 'supersedes'$q$, '2');
SELECT th.expect_error('QK05', 'Lien posé par un autre que le transcripteur du document refusé', $q$SELECT th.as_user('oidc|carol'), 1 FROM (SELECT 1) x; INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind) VALUES ('5b300000-0000-0000-0000-000000000003', '5b300000-0000-0000-0000-000000000001', 'amended_by')$q$, '42501');
SELECT th.as_user('oidc|alice');
SELECT th.expect_value('QK06', 'Empreinte document-v2 : les liens comptent (ajout d''un lien → empreinte différente)', $q$SELECT (corpus.content_hash(corpus.content_document('5b300000-0000-0000-0000-000000000004')) <> corpus.content_hash(corpus.content_document('5b300000-0000-0000-0000-000000000004') - 'links' || '{"links": []}'))::text || '/' || (corpus.content_document('5b300000-0000-0000-0000-000000000004') ->> 'spec')$q$, 'true/document-v2');
SELECT th.expect_value('QK07', 'Ordre d''insertion des liens sans effet sur l''empreinte (tri canonique)', $q$SELECT jsonb_array_length(corpus.content_document('5b300000-0000-0000-0000-000000000004') -> 'links')::text || '/' || ((corpus.content_document('5b300000-0000-0000-0000-000000000004') -> 'links' -> 0 ->> 'kind'))$q$, '3/approved_by');
-- Activation : les documents liés doivent être ACTIVE.
SELECT corpus.review('document', '5b300000-0000-0000-0000-000000000004', 'transcribe');
SELECT th.as_user('oidc|carol');
SELECT corpus.review('document', '5b300000-0000-0000-0000-000000000004', 'check'), corpus.review('document', '5b300000-0000-0000-0000-000000000004', 'validate');
SELECT th.expect_error('QK08', 'Activation avec un acte d''approbation non ACTIVE refusée', $q$SELECT corpus.review('document', '5b300000-0000-0000-0000-000000000004', 'activate')$q$, '23514');
SELECT th.c_pass('document', id) FROM unnest(ARRAY['5b300000-0000-0000-0000-000000000001', '5b300000-0000-0000-0000-000000000002', '5b300000-0000-0000-0000-000000000003']::uuid[]) id;
SELECT th.as_user('oidc|carol');
SELECT corpus.review('document', '5b300000-0000-0000-0000-000000000004', 'activate');
SELECT th.expect_value('QK09', 'Activation une fois les documents liés ACTIVE', $q$SELECT status FROM corpus.source_document WHERE id = '5b300000-0000-0000-0000-000000000004'$q$, 'ACTIVE');
SELECT th.as_user('oidc|alice');
SELECT th.expect_error('QK10', 'Lien ajouté à un document ACTIVE refusé (élément figé)', $q$INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind) VALUES ('5b300000-0000-0000-0000-000000000004', '5b300000-0000-0000-0000-000000000005', 'amended_by')$q$, '23514');
-- QK12–QK15 — statut de vérification de la source (provenance, distinct de la relecture).
SELECT th.expect_error('QK12', 'Statut de vérification hors liste refusé', $q$UPDATE corpus.source_document SET source_verification = 'verified', source_verification_note = 'x' WHERE id = '5b300000-0000-0000-0000-000000000005'$q$, '23514');
SELECT th.expect_error('QK13', '« metadata_only » avec un fichier refusé (jamais de fichier, de page ou d''empreinte inventés)', $q$UPDATE corpus.source_document SET source_verification = 'metadata_only', source_verification_note = 'Métadonnées seules' WHERE id = '5b300000-0000-0000-0000-000000000005'$q$, '23514');
SELECT th.expect_error('QK14', 'Statut de vérification qualifié sans justification refusé', $q$UPDATE corpus.source_document SET source_verification = 'official_copy' WHERE id = '5b300000-0000-0000-0000-000000000005'$q$, '23514');
SELECT th.expect_value('QK15', 'Le statut de vérification fait partie de l''empreinte du document (document-v2)', $q$SELECT (corpus.content_hash(corpus.content_document('5b300000-0000-0000-0000-000000000005')) <> corpus.content_hash(jsonb_set(corpus.content_document('5b300000-0000-0000-0000-000000000005'), '{source_verification}', '"official_copy"')))::text || '/' || (corpus.content_document('5b300000-0000-0000-0000-000000000005') ->> 'source_verification')$q$, 'true/unknown');
-- QK16–QK19 — notice officielle sans fichier ; copie d'un original.
SELECT th.expect_error('QK16', '« official_notice » avec un fichier refusé (notice seule : jamais de fichier ni d''empreinte)', $q$UPDATE corpus.source_document SET source_verification = 'official_notice', source_verification_note = 'Notice', url = 'https://exemple.invalid/notice' WHERE id = '5b300000-0000-0000-0000-000000000005'$q$, '23514');
SELECT th.expect_error('QK17', '« official_notice » sans URL de la notice refusée', $q$INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, is_synthetic, source_verification, source_verification_note, scope, organization_id) VALUES ('regulatory', 'Émetteur fictif (test)', 'SYN_NOTICE_X', '1', 'approval_act', 'Acte fictif', 'in_force', true, 'official_notice', 'Notice fictive', 'organization', '00000000-0000-0000-0000-0000000000a1')$q$, '23514');
SELECT th.expect_value('QK18', 'Notice officielle sans fichier acceptée : aucune pièce jointe, aucune empreinte', $q$WITH d AS (INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, is_synthetic, url, source_verification, source_verification_note, scope, organization_id) VALUES ('regulatory', 'Émetteur fictif (test)', 'SYN_NOTICE', '1', 'approval_act', 'Acte fictif', 'in_force', true, 'https://exemple.invalid/notice', 'official_notice', 'Notice fictive', 'organization', '00000000-0000-0000-0000-0000000000a1') RETURNING attachment_id, attachment_sha256) SELECT (attachment_id IS NULL AND attachment_sha256 IS NULL)::text FROM d$q$, 'true');
SELECT th.expect_error('QK19', 'copy_of entre documents de types différents refusé', $q$INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind) SELECT '5b300000-0000-0000-0000-000000000005', id, 'copy_of' FROM corpus.source_document WHERE document_code = 'SYN_NOTICE'$q$, '23514');
-- QS — sélection diagnostique.
SELECT th.expect_value('QS01', 'Commune de la région 91, 2025 : nouveau schéma seul (l''ancien est hors vigueur)', $q$SELECT string_agg(document_code, ',' ORDER BY document_code) FROM corpus.candidate_documents('5b100000-0000-0000-0000-000000000031', '2025-06-01', 'regulatory', 'srgs')$q$, 'SYN_NEW');
SELECT th.expect_value('QS02', 'Même commune, 2020 : ancien schéma de sa région seulement (pas celui de la région 92)', $q$SELECT string_agg(document_code, ',' ORDER BY document_code) FROM corpus.candidate_documents('5b100000-0000-0000-0000-000000000031', '2020-06-01', 'regulatory', 'srgs')$q$, 'SYN_OLD_A');
SELECT th.expect_value('QS03', 'Borne de fin exclue : à la date de fin, l''ancien schéma n''est plus candidat', $q$SELECT string_agg(document_code, ',' ORDER BY document_code) FROM corpus.candidate_documents('5b100000-0000-0000-0000-000000000031', '2024-04-15', 'regulatory', 'srgs')$q$, 'SYN_NEW');
SELECT th.expect_value('QS04', 'Commune dans une SER qui intersecte la région 91 mais située en région 92 : aucun document de la région 91', $q$SELECT coalesce(string_agg(document_code, ','), '∅') FROM corpus.candidate_documents('5b100000-0000-0000-0000-000000000032', '2025-06-01', 'regulatory', NULL)$q$, '∅');
SELECT th.expect_value('QS05', 'Statut et relecture renvoyés (diagnostic, pas une sélection juridique)', $q$SELECT status || '/' || review_status FROM corpus.candidate_documents('5b100000-0000-0000-0000-000000000031', '2025-06-01', 'regulatory', 'srgs')$q$, 'ACTIVE/validated');
SELECT th.as_user('oidc|bob', '00000000-0000-0000-0000-0000000000b1');
SELECT th.expect_value('QS06', 'RLS : une autre organisation ne voit aucun candidat', $q$SELECT count(*)::text FROM corpus.candidate_documents('5b100000-0000-0000-0000-000000000031', '2025-06-01', 'regulatory', NULL)$q$, '0');
SELECT th.expect_value('QS07', 'RLS : liens d''une autre organisation invisibles', $q$SELECT count(*)::text FROM corpus.document_link$q$, '0');
RESET ROLE;
SELECT th.expect_value('QK11', 'Audit des liens', $q$SELECT count(*)::text FROM audit.audit_event WHERE table_schema = 'corpus' AND table_name = 'document_link' AND operation = 'INSERT'$q$, '3');
ROLLBACK;
