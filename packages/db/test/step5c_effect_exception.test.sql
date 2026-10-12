-- Étape 5C — migration 0019 : effet d'un dépassement (M1, breach_effect, rôle de citation « effect », empreinte
-- rule-content-v1 / v2) et lien d'exception (M4, exception_of : famille, portée, condition propre, source, aucun
-- élargissement, revérification à l'activation), RLS, audit, immuabilité. Données 100 % SYNTHÉTIQUES ; tout est annulé.
-- Comptes : alice (manager A, transcriptrice), carol (vérificatrice + validatrice A), bob (manager B).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
CREATE FUNCTION th.as_user(p_subject text, p_org uuid DEFAULT '00000000-0000-0000-0000-0000000000a1') RETURNS void LANGUAGE plpgsql AS $$
BEGIN PERFORM app.set_context_for_subject('https://idp.test', p_subject, p_org); END $$;
CREATE FUNCTION th.c_ready(p_kind text, p_id uuid) RETURNS text LANGUAGE plpgsql AS $$
BEGIN
  PERFORM th.as_user('oidc|alice'); PERFORM corpus.review(p_kind, p_id, 'transcribe');
  PERFORM th.as_user('oidc|carol'); PERFORM corpus.review(p_kind, p_id, 'check');
  IF (SELECT needs_validation FROM corpus.reviewed_kind WHERE kind = p_kind) THEN PERFORM corpus.review(p_kind, p_id, 'validate'); END IF;
  PERFORM th.as_user('oidc|alice');
  RETURN 'ready';
END $$;
CREATE FUNCTION th.c_activate(p_kind text, p_id uuid) RETURNS text LANGUAGE plpgsql AS $$
BEGIN PERFORM th.as_user('oidc|carol'); PERFORM corpus.review(p_kind, p_id, 'activate'); PERFORM th.as_user('oidc|alice'); RETURN 'ACTIVE'; END $$;
CREATE FUNCTION th.c_pass(p_kind text, p_id uuid) RETURNS text LANGUAGE plpgsql AS $$
BEGIN PERFORM th.c_ready(p_kind, p_id); RETURN th.c_activate(p_kind, p_id); END $$;
-- Version en brouillon (alice), organisation A sauf indication.
CREATE FUNCTION th.c_rule(p_rule uuid, p_version uuid, p_code text, p_family text, p_force text, p_from date, p_cond jsonb,
                          p_species text DEFAULT 'all', p_org uuid DEFAULT '00000000-0000-0000-0000-0000000000a1') RETURNS text LANGUAGE plpgsql AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM corpus.rule WHERE id = p_rule) THEN
    INSERT INTO corpus.rule (id, code, scope, organization_id, rule_family) VALUES (p_rule, p_code, 'organization', p_org, p_family);
  END IF;
  INSERT INTO corpus.rule_version (id, rule_id, version, rule_family, normative_force, rule_kind, statement_as_written, effective_from,
                                   species_scope_mode, stage_scope_mode, station_scope_mode, condition, scope, organization_id)
  VALUES (p_version, p_rule, 1, p_family, p_force, 'threshold', 'Énoncé fictif de test', p_from, p_species, 'all', 'not_restricted', p_cond, 'organization', p_org);
  RETURN 'draft';
END $$;
-- Essaie chaque effet du vocabulaire sur une version en brouillon ; renvoie le nombre d'effets acceptés.
CREATE FUNCTION th.try_effects(p_version uuid) RETURNS text LANGUAGE plpgsql AS $$
DECLARE e text; n int := 0;
BEGIN
  FOREACH e IN ARRAY ARRAY['avis_defavorable_instructeur', 'refus_agrement_possible', 'attention_conseil', 'argumentaire_requis',
                           'avis_externe_requis', 'autorisation_requise', 'non_conformite', 'exclusion_document_gestion', 'renvoi'] LOOP
    BEGIN UPDATE corpus.rule_version SET breach_effect = e WHERE id = p_version; n := n + 1; EXCEPTION WHEN OTHERS THEN NULL; END;
  END LOOP;
  UPDATE corpus.rule_version SET breach_effect = NULL WHERE id = p_version;
  RETURN n::text;
END $$;
CREATE FUNCTION th.hash_of(p_version uuid) RETURNS text LANGUAGE sql AS $$ SELECT corpus.content_hash(corpus.content_rule_version(p_version))::text $$;
CREATE FUNCTION th.c_exc(p_n int, p_terr uuid, p_species text, p_from date, p_cond jsonb, p_cit uuid) RETURNS uuid LANGUAGE plpgsql AS $$
DECLARE v uuid := ('5c830000-0000-0000-0000-0000000000' || lpad(p_n::text, 2, '0'))::uuid;
BEGIN
  PERFORM th.c_rule(('5c800000-0000-0000-0000-0000000001' || lpad(p_n::text, 2, '0'))::uuid, v, 'SYN_EXC_' || p_n, 'regulatory', 'conformity_condition', p_from, p_cond, p_species);
  IF p_species = 'listed' THEN INSERT INTO corpus.rule_species (rule_version_id, species_code) VALUES (v, 'quercus_robur'); END IF;
  IF p_terr IS NOT NULL THEN INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES (v, 1, p_terr); END IF;
  IF p_cit IS NOT NULL THEN INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES (v, p_cit, 'statement'); END IF;
  RETURN v;
END $$;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA th TO foret_app;

-- Référentiels et pièces SYNTHÉTIQUES (mêmes codes que 5A pour le vecteur d'empreinte) ----------------------------------
INSERT INTO ref.territory (id, kind, code, name, source_label, source_ref) VALUES
  ('5c100000-0000-0000-0000-000000000001', 'country', 'SYN', 'Pays fictif', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5C"}'),
  ('5c100000-0000-0000-0000-000000000011', 'region', '91', 'Région fictive 91', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5C"}'),
  ('5c100000-0000-0000-0000-000000000021', 'department', '98', 'Département fictif 98', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5C"}'),
  ('5c100000-0000-0000-0000-000000000031', 'commune', '98001', 'Commune fictive 1', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5C"}'),
  ('5c100000-0000-0000-0000-000000000041', 'sylvoecoregion', 'SYN_SER', 'Sylvoécorégion fictive', 'Référentiel fictif (test)', '{"kind":"fixture_synthetic","ref":"5C"}');
INSERT INTO ref.territory_relation (subject_id, object_id, relation, source_label, source_ref, validity) VALUES
  ('5c100000-0000-0000-0000-000000000011', '5c100000-0000-0000-0000-000000000001', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5C"}', daterange(NULL, NULL)),
  ('5c100000-0000-0000-0000-000000000021', '5c100000-0000-0000-0000-000000000011', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5C"}', daterange(NULL, NULL)),
  ('5c100000-0000-0000-0000-000000000031', '5c100000-0000-0000-0000-000000000021', 'within', 'Fictif', '{"kind":"fixture_synthetic","ref":"5C"}', daterange(NULL, NULL)),
  ('5c100000-0000-0000-0000-000000000041', '5c100000-0000-0000-0000-000000000011', 'intersects', 'Fictif', '{"kind":"fixture_synthetic","ref":"5C"}', daterange(NULL, NULL));
INSERT INTO core.attachment (id, organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES
  ('5c200000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'document', 'corpus/syn5c-1.pdf', repeat('1', 64), 'application/pdf', 1, 'public'),
  ('5c200000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000b1', 'document', 'corpus/syn5c-b.pdf', repeat('2', 64), 'application/pdf', 1, 'public');

SET LOCAL ROLE foret_app;
SELECT th.as_user('oidc|alice');
INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', 'transcriber'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', 'checker'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', 'validator');
INSERT INTO corpus.source_document (id, rule_family, issuer, document_code, edition_as_written, document_type, title, in_force_from, legal_status, attachment_id, is_synthetic, requires_file_page, scope, organization_id) VALUES
  ('5c300000-0000-0000-0000-000000000001', 'regulatory', 'Émetteur fictif (test)', 'SYN_DOC', 'éd. fictive 1', 'srgs', 'Document réglementaire fictif', '2019-01-01', 'in_force', '5c200000-0000-0000-0000-000000000001', true, true, 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5c300000-0000-0000-0000-000000000002', 'regulatory', 'Autre émetteur fictif (test)', 'SYN_OTHER', '1', 'srgs', 'Document fictif sans lien', NULL, 'in_force', '5c200000-0000-0000-0000-000000000001', true, false, 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5c300000-0000-0000-0000-000000000003', 'cnpf_technical', 'Émetteur technique fictif', 'SYN_TECH', '1', 'guide_sylvicole', 'Guide fictif', NULL, 'in_force', '5c200000-0000-0000-0000-000000000001', true, false, 'organization', '00000000-0000-0000-0000-0000000000a1');
INSERT INTO corpus.source_document (id, rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, attachment_id, parent_document_id, is_synthetic, scope, organization_id) VALUES
  ('5c300000-0000-0000-0000-000000000004', 'regulatory', 'Émetteur fictif (test)', 'SYN_ANNEXE', '1', 'annex', 'Annexe fictive du document 1', 'in_force', '5c200000-0000-0000-0000-000000000001', '5c300000-0000-0000-0000-000000000001', true, 'organization', '00000000-0000-0000-0000-0000000000a1');
INSERT INTO corpus.document_territory (document_id, territory_id) SELECT d, '5c100000-0000-0000-0000-000000000011'::uuid
  FROM unnest(ARRAY['5c300000-0000-0000-0000-000000000001', '5c300000-0000-0000-0000-000000000002', '5c300000-0000-0000-0000-000000000003', '5c300000-0000-0000-0000-000000000004']::uuid[]) d;
SELECT th.c_pass('document', id) FROM unnest(ARRAY['5c300000-0000-0000-0000-000000000001', '5c300000-0000-0000-0000-000000000002', '5c300000-0000-0000-0000-000000000003', '5c300000-0000-0000-0000-000000000004']::uuid[]) id;
INSERT INTO corpus.citation (id, document_id, file_page_from, file_page_to, printed_page_from, printed_page_to, section, locator, excerpt, extraction_method, scope, organization_id) VALUES
  ('5c400000-0000-0000-0000-000000000001', '5c300000-0000-0000-0000-000000000001', 3, 3, 'ii', 'ii', 'S1', 'tableau 1', 'Extrait fictif « test »', 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5c400000-0000-0000-0000-000000000002', '5c300000-0000-0000-0000-000000000001', 4, 4, NULL, NULL, 'S2', 'procédure fictive', 'Effet fictif « avis »', 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5c400000-0000-0000-0000-000000000003', '5c300000-0000-0000-0000-000000000002', NULL, NULL, NULL, NULL, NULL, 'p. fictive', NULL, 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5c400000-0000-0000-0000-000000000004', '5c300000-0000-0000-0000-000000000003', NULL, NULL, NULL, NULL, NULL, 'p. technique fictive', NULL, 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1'),
  ('5c400000-0000-0000-0000-000000000005', '5c300000-0000-0000-0000-000000000004', NULL, NULL, NULL, NULL, NULL, 'annexe fictive', NULL, 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1');
SELECT th.c_pass('citation', id) FROM unnest(ARRAY['5c400000-0000-0000-0000-000000000001', '5c400000-0000-0000-0000-000000000002', '5c400000-0000-0000-0000-000000000003', '5c400000-0000-0000-0000-000000000004', '5c400000-0000-0000-0000-000000000005']::uuid[]) id;
INSERT INTO corpus.variable (id, code, version, value_type, canonical_unit, origin, metric_code, definition, scope, organization_id) VALUES
  ('5c700000-0000-0000-0000-000000000001', 'syn_density', 1, 'quantity', 'stems_ha', 'inventory_metric', 'n_ha', 'Densité de tiges (variable de test)', 'organization', '00000000-0000-0000-0000-0000000000a1');
SELECT th.c_pass('variable', '5c700000-0000-0000-0000-000000000001');

-- QE — M1 : effet d'un dépassement et empreinte -----------------------------------------------------------------------
-- R1 : réplique exacte de la version synthétique de référence (SYN_RULE de @foret/rule-corpus, test 5A QH05).
SELECT th.c_rule('5c800000-0000-0000-0000-000000000001', '5c810000-0000-0000-0000-000000000001', 'SYN_RULE_1', 'regulatory', 'obligation', '2020-01-01',
                 '{"cmp": ">", "left": {"var": "syn_density"}, "right": {"param": "p_density"}}', 'listed');
INSERT INTO corpus.rule_species (rule_version_id, species_code) VALUES ('5c810000-0000-0000-0000-000000000001', 'quercus_robur'), ('5c810000-0000-0000-0000-000000000001', 'quercus_petraea');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES
  ('5c810000-0000-0000-0000-000000000001', 1, '5c100000-0000-0000-0000-000000000011'), ('5c810000-0000-0000-0000-000000000001', 2, '5c100000-0000-0000-0000-000000000041');
INSERT INTO corpus.rule_parameter (rule_version_id, name, value_type, unit, value_max, max_inclusive, value_as_written, citation_id) VALUES
  ('5c810000-0000-0000-0000-000000000001', 'p_density', 'quantity', 'stems_ha', 1234.50, true, 'valeur fictive', '5c400000-0000-0000-0000-000000000001');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5c810000-0000-0000-0000-000000000001', '5c400000-0000-0000-0000-000000000001', 'statement');
SELECT th.expect_value('QE01', 'Effet absent en brouillon : accepté (NULL, aucune valeur par défaut)', $q$SELECT coalesce(breach_effect, 'NULL') FROM corpus.rule_version WHERE id = '5c810000-0000-0000-0000-000000000001'$q$, 'NULL');
SELECT th.expect_value('QE02', 'Ancien contenu (sans effet) : empreinte rule-content-v1 historique inchangée (= vecteur 5A PC11 / QH05)', $q$SELECT th.hash_of('5c810000-0000-0000-0000-000000000001') || '/' || (corpus.content_rule_version('5c810000-0000-0000-0000-000000000001') ->> 'spec')$q$,
                     'cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120/rule-content-v1');
SELECT th.expect_error('QE03', 'Effet inventé (hors vocabulaire contrôlé) refusé', $q$UPDATE corpus.rule_version SET breach_effect = 'refus_definitif' WHERE id = '5c810000-0000-0000-0000-000000000001'$q$, '23514');
SELECT th.expect_value('QE04', 'Les 9 effets du vocabulaire contrôlé (dont exclusion_document_gestion) sont acceptés', $q$SELECT th.try_effects('5c810000-0000-0000-0000-000000000001')$q$, '9');
UPDATE corpus.rule_version SET breach_effect = 'avis_defavorable_instructeur' WHERE id = '5c810000-0000-0000-0000-000000000001';
SELECT th.expect_value('QE05', 'Nouveau contenu avec effet : rule-content-v2, empreinte = vecteur TypeScript PE02', $q$SELECT th.hash_of('5c810000-0000-0000-0000-000000000001') || '/' || (corpus.content_rule_version('5c810000-0000-0000-0000-000000000001') ->> 'spec')$q$,
                     '8b6a7929b41cca0f01588ffd061bb6bb038d18d854c9b5d49537c194088c3a6d/rule-content-v2');
UPDATE corpus.rule_version SET breach_effect = 'avis_externe_requis' WHERE id = '5c810000-0000-0000-0000-000000000001';
SELECT th.expect_value('QE06', 'Effet modifié : empreinte modifiée (= vecteur TypeScript PE03)', $q$SELECT th.hash_of('5c810000-0000-0000-0000-000000000001')$q$,
                     '1dc2d02d55e872770f4b53d47f23c341b68246a8e273aa205312809823ebf457');
UPDATE corpus.rule_version SET breach_effect = 'exclusion_document_gestion' WHERE id = '5c810000-0000-0000-0000-000000000001';
SELECT th.expect_value('QE20', 'Effet exclusion_document_gestion : rule-content-v2, empreinte = vecteur TypeScript PE06', $q$SELECT th.hash_of('5c810000-0000-0000-0000-000000000001') || '/' || (corpus.content_rule_version('5c810000-0000-0000-0000-000000000001') ->> 'spec')$q$,
                     'b99d7b5d5eba6809783d818e0d32088e249b70591e32afec5ac81dced5329ef7/rule-content-v2');
UPDATE corpus.rule_version SET breach_effect = NULL WHERE id = '5c810000-0000-0000-0000-000000000001';
SELECT th.expect_value('QE07', 'Retour à « aucun effet » : empreinte v1 de nouveau (aucune trace implicite)', $q$SELECT th.hash_of('5c810000-0000-0000-0000-000000000001')$q$,
                     'cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120');
SELECT th.c_rule('5c800000-0000-0000-0000-000000000002', '5c810000-0000-0000-0000-000000000002', 'SYN_TECH_RULE', 'cnpf_technical', 'recommendation', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
SELECT th.expect_error('QE08', 'Effet sur une règle non réglementaire refusé', $q$UPDATE corpus.rule_version SET breach_effect = 'avis_defavorable_instructeur' WHERE id = '5c810000-0000-0000-0000-000000000002'$q$, '23514');
SELECT th.expect_error('QE09', 'Rôle de citation inconnu refusé', $q$INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5c810000-0000-0000-0000-000000000001', '5c400000-0000-0000-0000-000000000002', 'consequence')$q$, '23514');
SELECT th.expect_value('QE10', 'Rôle de citation « effect » accepté', $q$WITH i AS (INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5c810000-0000-0000-0000-000000000001', '5c400000-0000-0000-0000-000000000002', 'effect') RETURNING role) SELECT role FROM i$q$, 'effect');
DELETE FROM corpus.rule_citation WHERE rule_version_id = '5c810000-0000-0000-0000-000000000001' AND role = 'effect';
-- R2 : effet sans citation « effect » → activation refusée ; avec citation → ACTIVE, empreinte v2 posée.
SELECT th.c_rule('5c800000-0000-0000-0000-000000000003', '5c810000-0000-0000-0000-000000000003', 'SYN_EFFECT', 'regulatory', 'prohibition', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
UPDATE corpus.rule_version SET breach_effect = 'avis_defavorable_instructeur' WHERE id = '5c810000-0000-0000-0000-000000000003';
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5c810000-0000-0000-0000-000000000003', 1, '5c100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5c810000-0000-0000-0000-000000000003', '5c400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_ready('rule_version', '5c810000-0000-0000-0000-000000000003');
SELECT th.expect_error('QE11', 'Effet renseigné sans citation de rôle « effect » : activation refusée', $q$SELECT th.c_activate('rule_version', '5c810000-0000-0000-0000-000000000003')$q$, '23514');
-- R2b : même règle, citation « effect » présente dès la transcription.
SELECT th.c_rule('5c800000-0000-0000-0000-000000000005', '5c810000-0000-0000-0000-000000000005', 'SYN_EFFECT_OK', 'regulatory', 'prohibition', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
UPDATE corpus.rule_version SET breach_effect = 'avis_defavorable_instructeur' WHERE id = '5c810000-0000-0000-0000-000000000005';
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5c810000-0000-0000-0000-000000000005', 1, '5c100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5c810000-0000-0000-0000-000000000005', '5c400000-0000-0000-0000-000000000001', 'statement'),
  ('5c810000-0000-0000-0000-000000000005', '5c400000-0000-0000-0000-000000000002', 'effect');
SELECT th.c_ready('rule_version', '5c810000-0000-0000-0000-000000000005');
SELECT th.c_activate('rule_version', '5c810000-0000-0000-0000-000000000005');
SELECT th.expect_value('QE12', 'Avec citation « effect » : ACTIVE, empreinte posée = contenu v2 recalculé', $q$SELECT status || '/' || (content_hash = th.hash_of(id))::text || '/' || (corpus.content_rule_version(id) ->> 'spec') FROM corpus.rule_version WHERE id = '5c810000-0000-0000-0000-000000000005'$q$, 'ACTIVE/true/rule-content-v2');
SELECT th.expect_error('QE13', 'Immuabilité : effet d''une version ACTIVE non modifiable', $q$UPDATE corpus.rule_version SET breach_effect = 'renvoi' WHERE id = '5c810000-0000-0000-0000-000000000005'$q$, '23514');
-- R3 : règle synthétique sans effet : activation inchangée par rapport à 5A.
SELECT th.c_rule('5c800000-0000-0000-0000-000000000004', '5c810000-0000-0000-0000-000000000004', 'SYN_NOEFFECT', 'regulatory', 'prohibition', '2020-01-01', '{"is_known": {"var": "syn_density"}}');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5c810000-0000-0000-0000-000000000004', 1, '5c100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5c810000-0000-0000-0000-000000000004', '5c400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_pass('rule_version', '5c810000-0000-0000-0000-000000000004');
SELECT th.expect_value('QE14', 'Sans effet : activation possible comme en 5A, effet resté NULL (jamais converti en non_conformite)', $q$SELECT status || '/' || coalesce(breach_effect, 'NULL') || '/' || (corpus.content_rule_version(id) ->> 'spec') FROM corpus.rule_version WHERE id = '5c810000-0000-0000-0000-000000000004'$q$, 'ACTIVE/NULL/rule-content-v1');
SELECT th.expect_value('QE15', 'Audit : modifications de l''effet journalisées (avant / après)', $q$SELECT (count(*) >= 3)::text FROM audit.audit_event WHERE table_schema = 'corpus' AND table_name = 'rule_version' AND operation = 'UPDATE' AND row_id = '5c810000-0000-0000-0000-000000000001' AND (old_row ->> 'breach_effect') IS DISTINCT FROM (new_row ->> 'breach_effect')$q$, 'true');
SELECT th.as_user('oidc|bob', '00000000-0000-0000-0000-0000000000b1');
SELECT th.expect_value('QE16', 'RLS : une autre organisation ne voit ni le brouillon ni son effet', $q$SELECT count(*)::text FROM corpus.rule_version WHERE id IN ('5c810000-0000-0000-0000-000000000001', '5c810000-0000-0000-0000-000000000005')$q$, '0');
SELECT th.expect_value('QE17', 'RLS : une autre organisation ne peut pas modifier l''effet (0 ligne touchée)', $q$WITH u AS (UPDATE corpus.rule_version SET breach_effect = 'renvoi' WHERE id = '5c810000-0000-0000-0000-000000000001' RETURNING 1) SELECT count(*)::text FROM u$q$, '0');
SELECT th.as_user('oidc|alice');
SELECT th.expect_error('QE18', 'Circuit : l''effet d''une version vérifiée n''est plus modifiable', $q$UPDATE corpus.rule_version SET breach_effect = 'renvoi' WHERE id = '5c810000-0000-0000-0000-000000000004'$q$, '23514');
-- Promotion : l'effet suit la copie (déclencheur, contrôlé par le drapeau de copie du propriétaire).
RESET ROLE;
SET LOCAL ROLE foret_owner;
SELECT set_config('corpus.copying', 'on', true);
INSERT INTO corpus.rule (id, code, scope, organization_id, rule_family) VALUES ('5c800000-0000-0000-0000-000000000099', 'SYN_EFFECT', 'platform', NULL, 'regulatory');
INSERT INTO corpus.rule_version (id, rule_id, version, rule_family, normative_force, rule_kind, statement_as_written, effective_from, species_scope_mode, stage_scope_mode, station_scope_mode,
                                 condition, scope, organization_id, review_status, promoted_from_id)
VALUES ('5c810000-0000-0000-0000-000000000099', '5c800000-0000-0000-0000-000000000099', 1, 'regulatory', 'prohibition', 'threshold', 'Énoncé fictif de test', '2020-01-01', 'all', 'all', 'not_restricted',
        '{"is_known": {"var": "syn_density"}}', 'platform', NULL, 'checked', '5c810000-0000-0000-0000-000000000005');
SELECT set_config('corpus.copying', 'off', true);
SELECT th.expect_value('QE19', 'Promotion : l''effet de la source est recopié sur la cible', $q$SELECT breach_effect FROM corpus.rule_version WHERE id = '5c810000-0000-0000-0000-000000000099'$q$, 'avis_defavorable_instructeur');
RESET ROLE;
SET LOCAL ROLE foret_app;
SELECT th.as_user('oidc|alice');

-- QX — M4 : exception_of ------------------------------------------------------------------------------------------------
-- Règle de base B : région 91, essences listées (chêne pédonculé), depuis 2020 ; document SYN_DOC.
SELECT th.c_rule('5c800000-0000-0000-0000-000000000010', '5c820000-0000-0000-0000-000000000010', 'SYN_BASE', 'regulatory', 'prohibition', '2020-01-01',
                 '{"cmp": ">", "left": {"var": "syn_density"}, "right": {"param": "p_density"}}', 'listed');
INSERT INTO corpus.rule_species (rule_version_id, species_code) VALUES ('5c820000-0000-0000-0000-000000000010', 'quercus_robur');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5c820000-0000-0000-0000-000000000010', 1, '5c100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5c820000-0000-0000-0000-000000000010', '5c400000-0000-0000-0000-000000000001', 'statement');
-- Exceptions candidates : (version, territoire, essences, date, condition, citation)
SELECT th.c_exc(1, '5c100000-0000-0000-0000-000000000011', 'listed', '2020-01-01', '{"is_known": {"var": "syn_density"}}', '5c400000-0000-0000-0000-000000000001');
SELECT th.c_exc(2, '5c100000-0000-0000-0000-000000000031', 'listed', '2021-01-01', '{"is_known": {"var": "syn_density"}}', '5c400000-0000-0000-0000-000000000005');
SELECT th.c_exc(3, '5c100000-0000-0000-0000-000000000001', 'listed', '2020-01-01', '{"is_known": {"var": "syn_density"}}', '5c400000-0000-0000-0000-000000000001');
SELECT th.c_exc(4, NULL, 'listed', '2020-01-01', '{"is_known": {"var": "syn_density"}}', '5c400000-0000-0000-0000-000000000001');
SELECT th.c_exc(5, '5c100000-0000-0000-0000-000000000011', 'listed', '2020-01-01', '{}', '5c400000-0000-0000-0000-000000000001');
SELECT th.c_exc(6, '5c100000-0000-0000-0000-000000000011', 'listed', '2020-01-01', '{"cmp": ">", "left": {"var": "syn_density"}, "right": {"param": "p_density"}}', '5c400000-0000-0000-0000-000000000001');
SELECT th.c_exc(7, '5c100000-0000-0000-0000-000000000011', 'listed', '2020-01-01', '{"is_known": {"var": "syn_density"}}', '5c400000-0000-0000-0000-000000000003');
SELECT th.c_exc(8, '5c100000-0000-0000-0000-000000000011', 'listed', '2020-01-01', '{"is_known": {"var": "syn_density"}}', NULL);
SELECT th.c_exc(9, '5c100000-0000-0000-0000-000000000011', 'all', '2020-01-01', '{"is_known": {"var": "syn_density"}}', '5c400000-0000-0000-0000-000000000001');
SELECT th.c_exc(10, '5c100000-0000-0000-0000-000000000011', 'listed', '2019-06-01', '{"is_known": {"var": "syn_density"}}', '5c400000-0000-0000-0000-000000000001');
SELECT th.expect_value('QX01', 'exception_of réglementaire valide (même document, même territoire, condition propre) : acceptée', $q$WITH i AS (INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation, note) VALUES ('5c830000-0000-0000-0000-000000000001', '5c820000-0000-0000-0000-000000000010', 'exception_of', 'exception fictive') RETURNING relation) SELECT relation FROM i$q$, 'exception_of');
SELECT th.expect_value('QX02', 'Exception plus étroite (commune incluse dans la région, période plus courte, annexe du même document) : acceptée', $q$WITH i AS (INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c830000-0000-0000-0000-000000000002', '5c820000-0000-0000-0000-000000000010', 'exception_of') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('QX03', 'Exception qui élargit le territoire (pays ⊄ région) : refusée', $q$INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c830000-0000-0000-0000-000000000003', '5c820000-0000-0000-0000-000000000010', 'exception_of')$q$, '23514');
SELECT th.expect_error('QX04', 'Exception sans portée territoriale déclarée : refusée (élargissement non exclu)', $q$INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c830000-0000-0000-0000-000000000004', '5c820000-0000-0000-0000-000000000010', 'exception_of')$q$, '23514');
SELECT th.expect_error('QX05', 'Exception sans condition propre (vide) : refusée', $q$INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c830000-0000-0000-0000-000000000005', '5c820000-0000-0000-0000-000000000010', 'exception_of')$q$, '23514');
SELECT th.expect_error('QX06', 'Exception de même condition que la règle : refusée', $q$INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c830000-0000-0000-0000-000000000006', '5c820000-0000-0000-0000-000000000010', 'exception_of')$q$, '23514');
SELECT th.expect_error('QX07', 'Exception tirée d''un document sans lien avec la règle : refusée', $q$INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c830000-0000-0000-0000-000000000007', '5c820000-0000-0000-0000-000000000010', 'exception_of')$q$, '23514');
SELECT th.expect_error('QX08', 'Exception sans citation d''énoncé : refusée', $q$INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c830000-0000-0000-0000-000000000008', '5c820000-0000-0000-0000-000000000010', 'exception_of')$q$, '23514');
SELECT th.expect_error('QX09', 'Exception qui élargit les essences (toutes essences ⊄ chêne pédonculé) : refusée', $q$INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c830000-0000-0000-0000-000000000009', '5c820000-0000-0000-0000-000000000010', 'exception_of')$q$, '23514');
SELECT th.expect_error('QX10', 'Exception qui commence avant la règle : refusée', $q$INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c830000-0000-0000-0000-000000000010', '5c820000-0000-0000-0000-000000000010', 'exception_of')$q$, '23514');
SELECT th.expect_error('QX11', 'Exception vers une règle inexistante : refusée', $q$INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c830000-0000-0000-0000-000000000001', '5c8fffff-0000-0000-0000-000000000000', 'exception_of')$q$, '23503');
SELECT th.expect_error('QX12', 'Exception vers une règle non réglementaire (technique) : refusée', $q$INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c830000-0000-0000-0000-000000000001', '5c810000-0000-0000-0000-000000000002', 'exception_of')$q$, '23514');
SELECT th.expect_error('QX13', 'Exception d''une règle technique vers une règle réglementaire : refusée', $q$INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c810000-0000-0000-0000-000000000002', '5c820000-0000-0000-0000-000000000010', 'exception_of')$q$, '23514');
-- Organisation B : règle de bob.
SELECT th.as_user('oidc|bob', '00000000-0000-0000-0000-0000000000b1');
INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability) VALUES ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b2', 'transcriber');
SELECT th.c_rule('5c800000-0000-0000-0000-0000000000b1', '5c820000-0000-0000-0000-0000000000b1', 'SYN_B', 'regulatory', 'prohibition', '2020-01-01', '{"is_known": {"var": "syn_density"}}', 'all', '00000000-0000-0000-0000-0000000000b1');
SELECT th.as_user('oidc|alice');
-- 5D-S1 (0030) : avant, 42501 « autre organisation » contre 23503 « absente » (QX11) révélait l'existence de la version de B ;
-- la réponse est désormais celle d'une version inexistante.
SELECT th.expect_error('QX14', 'Relation inter-organisation (vers une règle de l''organisation B) : refusée, comme une règle inexistante (QX11) — 5D-S1, 0030', $q$INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c830000-0000-0000-0000-000000000001', '5c820000-0000-0000-0000-0000000000b1', 'exception_of')$q$, '23503');
SELECT th.expect_error('QX15', 'Relation d''exception en ajout seul : suppression refusée au rôle applicatif (aucun droit DELETE)', $q$DELETE FROM corpus.rule_relation WHERE relation = 'exception_of'$q$, '42501');
SELECT th.expect_value('QX16', 'Audit : relations d''exception journalisées', $q$SELECT count(*)::text FROM audit.audit_event WHERE table_schema = 'corpus' AND table_name = 'rule_relation' AND operation = 'INSERT' AND new_row ->> 'relation' = 'exception_of'$q$, '2');
SELECT th.as_user('oidc|bob', '00000000-0000-0000-0000-0000000000b1');
SELECT th.expect_value('QX17', 'RLS : une autre organisation ne voit pas les relations d''exception de A', $q$SELECT count(*)::text FROM corpus.rule_relation WHERE relation = 'exception_of'$q$, '0');
SELECT th.as_user('oidc|alice');
-- Revérification à l'activation : l'exception 2 (acceptée, commune) est élargie en brouillon au pays puis activée.
DELETE FROM corpus.rule_territory WHERE rule_version_id = '5c830000-0000-0000-0000-000000000002';
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5c830000-0000-0000-0000-000000000002', 1, '5c100000-0000-0000-0000-000000000001');
SELECT th.c_ready('rule_version', '5c830000-0000-0000-0000-000000000002');
SELECT th.expect_error('QX18', 'Exception élargie après la relation : activation refusée (revérification de l''inclusion)', $q$SELECT th.c_activate('rule_version', '5c830000-0000-0000-0000-000000000002')$q$, '23514');
-- L'exception 1, restée incluse, s'active.
SELECT th.c_pass('rule_version', '5c830000-0000-0000-0000-000000000001');
SELECT th.expect_value('QX19', 'Exception incluse : activation acceptée (relation conservée, règle de base restée en brouillon)', $q$SELECT e.status || '/' || b.status FROM corpus.rule_version e, corpus.rule_version b WHERE e.id = '5c830000-0000-0000-0000-000000000001' AND b.id = '5c820000-0000-0000-0000-000000000010'$q$, 'ACTIVE/DRAFT');
-- Revérification des relations ENTRANTES à l'activation de la règle de base (et sortantes à celle de l'exception).
-- B3 et B4 : règles de base listées (chêne pédonculé), région 91. E3 → B3 et E4 → B4 : exceptions incluses.
SELECT th.c_rule('5c800000-0000-0000-0000-000000000020', '5c820000-0000-0000-0000-000000000020', 'SYN_BASE_3', 'regulatory', 'prohibition', '2020-01-01',
                 '{"cmp": ">", "left": {"var": "syn_density"}, "right": {"param": "p_density"}}', 'listed');
SELECT th.c_rule('5c800000-0000-0000-0000-000000000021', '5c820000-0000-0000-0000-000000000021', 'SYN_BASE_4', 'regulatory', 'prohibition', '2020-01-01',
                 '{"cmp": ">", "left": {"var": "syn_density"}, "right": {"param": "p_density"}}', 'listed');
INSERT INTO corpus.rule_species (rule_version_id, species_code) VALUES ('5c820000-0000-0000-0000-000000000020', 'quercus_robur'), ('5c820000-0000-0000-0000-000000000021', 'quercus_robur');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES ('5c820000-0000-0000-0000-000000000020', 1, '5c100000-0000-0000-0000-000000000011'), ('5c820000-0000-0000-0000-000000000021', 1, '5c100000-0000-0000-0000-000000000011');
INSERT INTO corpus.rule_parameter (rule_version_id, name, value_type, unit, value_max, max_inclusive, value_as_written, citation_id) VALUES
  ('5c820000-0000-0000-0000-000000000020', 'p_density', 'quantity', 'stems_ha', 1234.50, true, 'valeur fictive', '5c400000-0000-0000-0000-000000000001'),
  ('5c820000-0000-0000-0000-000000000021', 'p_density', 'quantity', 'stems_ha', 1234.50, true, 'valeur fictive', '5c400000-0000-0000-0000-000000000001');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES ('5c820000-0000-0000-0000-000000000020', '5c400000-0000-0000-0000-000000000001', 'statement'), ('5c820000-0000-0000-0000-000000000021', '5c400000-0000-0000-0000-000000000001', 'statement');
SELECT th.c_exc(23, '5c100000-0000-0000-0000-000000000011', 'listed', '2020-01-01', '{"is_known": {"var": "syn_density"}}', '5c400000-0000-0000-0000-000000000001');
SELECT th.c_exc(24, '5c100000-0000-0000-0000-000000000011', 'listed', '2020-01-01', '{"is_known": {"var": "syn_density"}}', '5c400000-0000-0000-0000-000000000001');
INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation) VALUES ('5c830000-0000-0000-0000-000000000023', '5c820000-0000-0000-0000-000000000020', 'exception_of'),
  ('5c830000-0000-0000-0000-000000000024', '5c820000-0000-0000-0000-000000000021', 'exception_of');
SELECT th.c_pass('rule_version', '5c830000-0000-0000-0000-000000000023');
SELECT th.c_pass('rule_version', '5c830000-0000-0000-0000-000000000024');
SELECT th.expect_value('QX20', 'Activation de l''exception : relations sortantes revérifiées, exceptions incluses ACTIVE (règles de base encore en brouillon)', $q$SELECT string_agg(status, '/' ORDER BY id) FROM corpus.rule_version WHERE id IN ('5c830000-0000-0000-0000-000000000023', '5c830000-0000-0000-0000-000000000024', '5c820000-0000-0000-0000-000000000020')$q$, 'DRAFT/ACTIVE/ACTIVE');
-- B3, encore modifiable, est rétrécie (essence changée) : l'exception E3 n'y est plus incluse.
DELETE FROM corpus.rule_species WHERE rule_version_id = '5c820000-0000-0000-0000-000000000020';
INSERT INTO corpus.rule_species (rule_version_id, species_code) VALUES ('5c820000-0000-0000-0000-000000000020', 'fagus_sylvatica');
SELECT th.c_ready('rule_version', '5c820000-0000-0000-0000-000000000020');
SELECT th.expect_error('QX21', 'Règle de base rétrécie après la relation : son activation refuse la relation entrante devenue incohérente', $q$SELECT th.c_activate('rule_version', '5c820000-0000-0000-0000-000000000020')$q$, '23514');
SELECT th.c_ready('rule_version', '5c820000-0000-0000-0000-000000000021');
SELECT th.expect_value('QX22', 'Cas inverse : règle de base inchangée, relation entrante toujours incluse, activation acceptée', $q$SELECT th.c_activate('rule_version', '5c820000-0000-0000-0000-000000000021')$q$, 'ACTIVE');
SELECT th.expect_value('QX23', 'Relation « refines » documentaire acceptée sans contrôle d''inclusion ni effet de levée', $q$WITH i AS (INSERT INTO corpus.rule_relation (from_version_id, to_version_id, relation, note) VALUES ('5c830000-0000-0000-0000-000000000006', '5c820000-0000-0000-0000-000000000010', 'refines', 'procédure applicable en cas de dépassement ; ne neutralise pas automatiquement la limite') RETURNING relation) SELECT relation FROM i$q$, 'refines');
ROLLBACK;
