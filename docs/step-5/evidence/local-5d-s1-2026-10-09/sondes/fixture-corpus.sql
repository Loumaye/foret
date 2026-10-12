-- Données de sonde 5D-S1 (corpus) — à inclure dans une transaction annulée. Insertion par foret_owner (statuts posés
-- directement, comme le font les migrations et les fixtures historiques). Préfixe 5e1….
SET LOCAL ROLE foret_owner;
INSERT INTO ref.territory (id, kind, code, name, source_label, source_ref) VALUES
  ('5e100000-0000-0000-0000-000000000001', 'region', '98', 'Région fictive S1 (test)', 'test 5D-S1', '{"kind":"fixture_synthetic","ref":"5D-S1"}');
-- Documents : B privé ACTIVE, B privé DRAFT, plateforme ACTIVE, plateforme DRAFT, A privé DRAFT.
INSERT INTO corpus.source_document (id, rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, is_synthetic,
                                    scope, organization_id, status, review_status, content_hash, source_verification, attachment_sha256) VALUES
  ('5e110000-0000-0000-0000-0000000000b1', 'regulatory', 'Émetteur privé de B (test)', 'B_PRIVE_ACTIF', 'éd. B', 'srgs', 'Titre confidentiel de B (test)', 'in_force', true,
   'organization', '00000000-0000-0000-0000-0000000000b1', 'DRAFT', 'candidate', NULL, 'unknown', repeat('c', 64)),
  ('5e110000-0000-0000-0000-0000000000b2', 'regulatory', 'Émetteur privé de B (test)', 'B_PRIVE_BROUILLON', 'éd. B2', 'srgs', 'Brouillon confidentiel de B (test)', 'in_force', true,
   'organization', '00000000-0000-0000-0000-0000000000b1', 'DRAFT', 'candidate', NULL, 'unknown', NULL),
  ('5e110000-0000-0000-0000-0000000000c1', 'regulatory', 'Émetteur officiel (test)', 'PLATEFORME_ACTIF', 'éd. P', 'srgs', 'Document commun publié (test)', 'in_force', true,
   'platform', NULL, 'DRAFT', 'candidate', NULL, 'unknown', repeat('e', 64)),
  ('5e110000-0000-0000-0000-0000000000c2', 'regulatory', 'Émetteur officiel (test)', 'PLATEFORME_BROUILLON', 'éd. P2', 'srgs', 'Document commun en relecture (test)', 'in_force', true,
   'platform', NULL, 'DRAFT', 'candidate', NULL, 'unknown', NULL),
  ('5e110000-0000-0000-0000-0000000000a1', 'regulatory', 'Émetteur privé de A (test)', 'A_PRIVE_BROUILLON', 'éd. A', 'srgs', 'Brouillon de A (test)', 'in_force', true,
   'organization', '00000000-0000-0000-0000-0000000000a1', 'DRAFT', 'candidate', NULL, 'unknown', NULL);
INSERT INTO corpus.document_territory (document_id, territory_id) VALUES
  ('5e110000-0000-0000-0000-0000000000b1', '5e100000-0000-0000-0000-000000000001'),
  ('5e110000-0000-0000-0000-0000000000c1', '5e100000-0000-0000-0000-000000000001');
-- Citations : B (ACTIVE), plateforme (ACTIVE).
INSERT INTO corpus.citation (id, document_id, article, excerpt, extraction_method, scope, organization_id, status, review_status, content_hash) VALUES
  ('5e120000-0000-0000-0000-0000000000b1', '5e110000-0000-0000-0000-0000000000b1', 'Art. B-1', 'Extrait confidentiel de B (test)', 'manual_transcription',
   'organization', '00000000-0000-0000-0000-0000000000b1', 'DRAFT', 'candidate', NULL),
  ('5e120000-0000-0000-0000-0000000000c1', '5e110000-0000-0000-0000-0000000000c1', 'Art. P-1', 'Extrait public (test)', 'manual_transcription',
   'platform', NULL, 'DRAFT', 'candidate', NULL);
INSERT INTO corpus.term (id, code, version, term_kind, label_as_written, citation_id, scope, organization_id, status, review_status, content_hash) VALUES
  ('5e130000-0000-0000-0000-0000000000b1', 'terme_b', 1, 'other', 'Terme confidentiel de B (test)', '5e120000-0000-0000-0000-0000000000b1',
   'organization', '00000000-0000-0000-0000-0000000000b1', 'DRAFT', 'candidate', NULL);
INSERT INTO corpus.variable (id, code, version, value_type, canonical_unit, origin, definition, citation_id, scope, organization_id, status, review_status, content_hash) VALUES
  ('5e140000-0000-0000-0000-0000000000b1', 'variable_b', 1, 'boolean', NULL, 'manual_input', 'Variable confidentielle de B (test)', '5e120000-0000-0000-0000-0000000000b1',
   'organization', '00000000-0000-0000-0000-0000000000b1', 'DRAFT', 'candidate', NULL);
-- Règles : B (ACTIVE, paramètre « seuil_b », territoire), plateforme (ACTIVE, territoire).
INSERT INTO corpus.rule (id, code, scope, organization_id, rule_family) VALUES
  ('5e150000-0000-0000-0000-0000000000b1', 'REGLE_B', 'organization', '00000000-0000-0000-0000-0000000000b1', 'cnpf_technical'),
  ('5e150000-0000-0000-0000-0000000000c1', 'REGLE_P', 'platform', NULL, 'cnpf_technical');
INSERT INTO corpus.rule_version (id, rule_id, version, rule_family, normative_force, rule_kind, statement_as_written, species_scope_mode, stage_scope_mode,
                                 station_scope_mode, condition, scope, organization_id, status, review_status, content_hash) VALUES
  ('5e160000-0000-0000-0000-0000000000b1', '5e150000-0000-0000-0000-0000000000b1', 1, 'cnpf_technical', 'recommendation', 'other', 'Énoncé confidentiel de B (test)',
   'all', 'all', 'not_restricted', '{}', 'organization', '00000000-0000-0000-0000-0000000000b1', 'DRAFT', 'candidate', NULL),
  ('5e160000-0000-0000-0000-0000000000b2', '5e150000-0000-0000-0000-0000000000b1', 2, 'cnpf_technical', 'recommendation', 'other', 'Brouillon de règle de B (test)',
   'all', 'all', 'not_restricted', '{}', 'organization', '00000000-0000-0000-0000-0000000000b1', 'DRAFT', 'candidate', NULL),
  ('5e160000-0000-0000-0000-0000000000c1', '5e150000-0000-0000-0000-0000000000c1', 1, 'cnpf_technical', 'recommendation', 'other', 'Énoncé commun publié (test)',
   'all', 'all', 'not_restricted', '{}', 'platform', NULL, 'DRAFT', 'candidate', NULL);
INSERT INTO corpus.rule_parameter (rule_version_id, name, value_type, category_values, value_as_written, citation_id) VALUES
  ('5e160000-0000-0000-0000-0000000000b1', 'seuil_b', 'category', ARRAY['x'], 'x (test)', '5e120000-0000-0000-0000-0000000000b1');
INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) VALUES
  ('5e160000-0000-0000-0000-0000000000b1', 1, '5e100000-0000-0000-0000-000000000001'),
  ('5e160000-0000-0000-0000-0000000000c1', 1, '5e100000-0000-0000-0000-000000000001');
INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role) VALUES
  ('5e160000-0000-0000-0000-0000000000b1', '5e120000-0000-0000-0000-0000000000b1', 'statement'),
  ('5e160000-0000-0000-0000-0000000000c1', '5e120000-0000-0000-0000-0000000000c1', 'statement');
-- Activation (propriétaire) une fois les enfants posés.
UPDATE corpus.source_document SET status = 'ACTIVE', review_status = 'checked', content_hash = repeat('0', 64)
 WHERE id IN ('5e110000-0000-0000-0000-0000000000b1', '5e110000-0000-0000-0000-0000000000c1');
UPDATE corpus.citation SET status = 'ACTIVE', review_status = 'checked', content_hash = repeat('0', 64);
UPDATE corpus.term SET status = 'ACTIVE', review_status = 'checked', content_hash = repeat('0', 64) WHERE id = '5e130000-0000-0000-0000-0000000000b1';
UPDATE corpus.variable SET status = 'ACTIVE', review_status = 'checked', content_hash = repeat('0', 64) WHERE id = '5e140000-0000-0000-0000-0000000000b1';
UPDATE corpus.rule_version SET status = 'ACTIVE', review_status = 'checked', content_hash = repeat('0', 64)
 WHERE id IN ('5e160000-0000-0000-0000-0000000000b1', '5e160000-0000-0000-0000-0000000000c1');
-- Politique de relecture de B (3 personnes).
INSERT INTO corpus.review_policy (organization_id, min_distinct_people, effective_from, note) VALUES ('00000000-0000-0000-0000-0000000000b1', 3, now() - interval '1 day', 'politique de B (test)');
RESET ROLE;
