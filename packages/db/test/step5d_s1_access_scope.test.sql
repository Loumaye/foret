-- Lot 5D-S1 — sécurité transversale des accès inter-organisations (migrations 0030, 0031, 0032).
-- Chemin applicatif réel (rôle foret_app, contexte de l'utilisateur, RLS). Pour chaque défaut corrigé : réponses
-- comparées (code ET message) pour un identifiant inexistant, d'une autre organisation, d'une propriété non autorisée ou
-- d'un objet invisible ; absence de lecture interdite ; opérations légitimes ; lecture seule ; absence de modification.
-- Sans 0030 → 0032, les contrôles C, R, W, I, SA, U, L ciblés échouent (fuites démontrées) ; avec, tous PASS.
-- Utilisateurs de rls_audit.test.sql : Alice (A, gestionnaire), Carol (A, collaboratrice), Dave (A, lecture seule),
-- Bob (B, gestionnaire). Pièces : 10000000-…-a1 (A, publique), …-a2 (A, confidentielle), …-b1 (B).
-- Données SYNTHÉTIQUES (préfixe 5e1… corpus, 5e2… inventaire / sol / UG) ; une seule transaction annulée (S1-99).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;

CREATE FUNCTION pg_temp.try(p text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE r text;
BEGIN
  IF p ~* '^\s*(SELECT|WITH)' OR p ~* '\mRETURNING\M' THEN EXECUTE p INTO r; ELSE EXECUTE p; END IF;
  RETURN 'OK ' || coalesce(r, 'NULL');
EXCEPTION WHEN OTHERS THEN
  RETURN SQLSTATE || ' ' || SQLERRM;
END $$;
-- Identifiants FOURNIS par l'appelant neutralisés (leur présence dans un message ne divulgue rien).
CREATE FUNCTION pg_temp.t(p text) RETURNS text LANGUAGE sql AS $$
  SELECT regexp_replace(pg_temp.try(p), '[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}', '<uuid>', 'g') $$;
CREATE FUNCTION pg_temp.same(r text[]) RETURNS text LANGUAGE sql AS $$
  SELECT CASE WHEN (SELECT count(DISTINCT x) FROM unnest(r) x) = 1 THEN 'IDENTIQUES : ' || r[1] ELSE 'DIFFÉRENTES : ' || array_to_string(r, ' | ') END $$;
-- Mêmes instructions pour une liste d'identifiants (%s = identifiant).
CREATE FUNCTION pg_temp.each(tpl text, ids text[]) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.same(array_agg(pg_temp.t(format(tpl, x)) ORDER BY o)) FROM unnest(ids) WITH ORDINALITY u(x, o) $$;
-- Résultats intermédiaires (changements de contexte entre deux instructions, jamais dans une même expression).
CREATE TEMP TABLE s1_res (k text PRIMARY KEY, v text);
GRANT SELECT, INSERT ON s1_res TO foret_app;
CREATE FUNCTION pg_temp.rec(k text, v text) RETURNS void LANGUAGE sql AS $$ INSERT INTO s1_res VALUES (k, v) $$;
CREATE FUNCTION pg_temp.got(p text) RETURNS text LANGUAGE sql AS $$ SELECT string_agg(v, '|' ORDER BY k) FROM s1_res WHERE k LIKE p || '%' $$;
CREATE FUNCTION pg_temp.same_of(p text) RETURNS text LANGUAGE sql AS $$ SELECT pg_temp.same(array_agg(v ORDER BY k)) FROM s1_res WHERE k LIKE p || '%' $$;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA pg_temp TO foret_app;

------------------------------------------------------------------------------
-- S1-S — structure
------------------------------------------------------------------------------
SELECT th.expect_value('S1-S01', 'Migrations 0030, 0031, 0032 appliquées ; migrations historiques touchées par le lot inchangées (0005, 0015, 0019, 0020, 0021, 0027, 0029)',
  $q$SELECT (SELECT string_agg(status, ',' ORDER BY version COLLATE "C") FROM meta.schema_migration
              WHERE version IN ('0030_corpus_access_scope', '0031_record_access_scope', '0032_attachment_link_visibility')) || '|' ||
            (SELECT string_agg(left(sha256, 8), ',' ORDER BY version COLLATE "C") FROM meta.schema_migration
              WHERE version IN ('0005_attachments', '0015_corpus_sources', '0019_corpus_effect_exception', '0020_mu_versions_visits',
                                '0021_stand_observations', '0027_soil_record_scope_hardening', '0029_attachment_link_scope_hardening'))$q$,
  'APPLIED,APPLIED,APPLIED|e40b97a0,be675ed9,4afdfabc,2c83bcf5,b2f03e42,7274f967,fe3e1d2c');
-- Inventaire des fonctions SECURITY DEFINER APPLICATIVES (correctif après la première exécution Docker : l'ancien
-- décompte global de pg_proc valait 39 sans PostGIS et 40 avec, la 40e étant la fonction applicative spatiale
-- core.check_mu_version_geo_feature() de 0020s, appliquée seulement si PostGIS est présent ; 59 − 19 = 40 sous PostGIS).
-- Périmètre : toute fonction SECURITY DEFINER, sauf les membres d'une extension situés dans le schéma de cette extension
-- (une fonction applicative rattachée à une extension depuis un schéma applicatif reste comptée).
-- (a) hors spatial : exactement 39 fonctions, liste figée par son empreinte md5 (signatures triées, séparateur « , ») :
--     app.can_access_property(uuid,text), app.clear_context(), app.current_member_role(), app.current_org_id(),
--     app.current_user_id(), app.set_context(uuid,uuid), app.set_context_for_subject(text,text,uuid), audit.capture(),
--     core.after_mu_succession(), core.before_mu_version(), core.before_pedo_record(), core.before_soil_organic_horizon(),
--     core.before_soil_record(), core.before_wetland_soil_criterion(), core.check_attachment_link_org(),
--     core.check_mu_succession_cardinality(), core.check_mu_succession_state(), core.close_mu_version(uuid,date,text),
--     corpus.acknowledge_conflict(uuid,text), corpus.can_review_scope(uuid), corpus.check_citation(),
--     corpus.check_document_link(), corpus.check_promotion_target(text,uuid,character), corpus.check_rule_version(),
--     corpus.check_term(), corpus.close_conflicts_on_decision(), corpus.close_conflicts_on_regulatory(),
--     corpus.close_rule_version(uuid,date,text), corpus.document_attachment(), corpus.grant_platform_capability(uuid,text,text),
--     corpus.has_capability(uuid,text), corpus.open_conflict(), corpus.platform_counterpart(text,uuid),
--     corpus.promote(text,uuid,text), corpus.record_manager_decision(text,uuid,text,text,date), corpus.review(text,uuid,text,text),
--     corpus.supersede_manager_decision(uuid,text), gov.log_access(text,text,text,text), inv.before_stand_record() ;
-- (b) spatial : core.check_mu_version_geo_feature() présente et SECURITY DEFINER si et seulement si 0020s est appliquée.
SELECT th.expect_value('S1-S02', 'Les 19 fonctions de lecture du corpus sont SECURITY INVOKER ; corpus.review, inv.before_stand_record, core.before_mu_version restent SECURITY DEFINER ; fonctions SECURITY DEFINER applicatives : 39 hors spatial (58 − 19), liste figée, identiques avec ou sans PostGIS ; seule fonction spatiale privilégiée core.check_mu_version_geo_feature (0020s), exigée si et seulement si 0020s est appliquée',
  $q$WITH app AS (
       SELECT p.oid::regprocedure::text AS sig FROM pg_proc p
        WHERE p.prosecdef
          AND NOT EXISTS (SELECT 1 FROM pg_depend d JOIN pg_extension e ON e.oid = d.refobjid
                           WHERE d.classid = 'pg_proc'::regclass AND d.objid = p.oid AND d.refclassid = 'pg_extension'::regclass
                             AND d.deptype = 'e' AND e.extnamespace = p.pronamespace))
     SELECT (SELECT count(*) FILTER (WHERE NOT prosecdef) || '/' || count(*) FROM pg_proc
              WHERE oid IN ('corpus.content_document(uuid)'::regprocedure, 'corpus.content_citation(uuid)'::regprocedure, 'corpus.content_term(uuid)'::regprocedure,
                            'corpus.content_variable(uuid)'::regprocedure, 'corpus.content_species_group(uuid)'::regprocedure, 'corpus.content_rule_version(uuid)'::regprocedure,
                            'corpus.document_key(uuid)'::regprocedure, 'corpus.citation_key(uuid)'::regprocedure,
                            'corpus.activation_check_document(uuid)'::regprocedure, 'corpus.activation_check_citation(uuid)'::regprocedure,
                            'corpus.activation_check_term(uuid)'::regprocedure, 'corpus.activation_check_variable(uuid)'::regprocedure,
                            'corpus.activation_check_species_group(uuid)'::regprocedure, 'corpus.activation_check_rule_version(uuid)'::regprocedure,
                            'corpus.policy_for(uuid)'::regprocedure, 'corpus.condition_operand(jsonb,uuid,text)'::regprocedure,
                            'corpus.check_condition(jsonb,uuid,text)'::regprocedure, 'corpus.rule_territory_applies(uuid,uuid[],date)'::regprocedure,
                            'corpus.check_exception_scope(uuid,uuid)'::regprocedure)) || '|' ||
            (SELECT string_agg(prosecdef::text, ',' ORDER BY oid::regprocedure::text COLLATE "C") FROM pg_proc
              WHERE oid IN ('corpus.review(text,uuid,text,text)'::regprocedure, 'inv.before_stand_record()'::regprocedure, 'core.before_mu_version()'::regprocedure)) || '|' ||
            (SELECT count(*) || ':' || md5(string_agg(sig, ',' ORDER BY sig COLLATE "C")) FROM app WHERE sig <> 'core.check_mu_version_geo_feature()') || '|' ||
            CASE WHEN (SELECT coalesce(string_agg(sig, ','), '') FROM app WHERE sig = 'core.check_mu_version_geo_feature()')
                      = CASE WHEN EXISTS (SELECT 1 FROM meta.schema_migration WHERE version = '0020s_mu_versions_spatial' AND status = 'APPLIED')
                             THEN 'core.check_mu_version_geo_feature()' ELSE '' END
                 THEN 'spatial conforme' ELSE 'spatial NON conforme' END$q$,
  '19/19|true,true,true|39:127341cfc2db147c3c3642c04a1fad2c|spatial conforme');
SELECT th.expect_value('S1-S03', 'Gardes SECURITY INVOKER actives, BEFORE ROW, déclenchées avant le contrôle historique : citation, document, 8 tables inv, version d''UG, 4 pièces sources',
  $q$SELECT count(*) || '|' || bool_and(NOT p.prosecdef AND t.tgenabled = 'O' AND (t.tgtype & 3) = 3) || '|' ||
            bool_and(t.tgname COLLATE "C" < CASE c.relname WHEN 'citation' THEN 'citation_check' WHEN 'source_document' THEN 'source_document_attachment'
                                                         ELSE c.relname || '_b_before' END COLLATE "C")
       FROM pg_trigger t JOIN pg_proc p ON p.oid = t.tgfoid JOIN pg_class c ON c.oid = t.tgrelid
      WHERE NOT t.tgisinternal AND (t.tgname LIKE '%\_a\_access' OR t.tgname LIKE '%\_a\_source')$q$,
  '15|true|true');
SELECT th.expect_value('S1-S04', 'Lecture des liens de pièces jointes : politique tenant_read liée à la visibilité de la pièce et de l''objet ; fonction de visibilité SECURITY INVOKER',
  $q$SELECT (pg_get_expr(polqual, polrelid) ~ 'core\.attachment a' AND pg_get_expr(polqual, polrelid) ~ 'attachment_link_entity_visible')::text || '|' ||
            (SELECT prosecdef FROM pg_proc WHERE oid = 'core.attachment_link_entity_visible(text,uuid)'::regprocedure)::text
       FROM pg_policy WHERE polrelid = 'core.attachment_link'::regclass AND polname = 'tenant_read'$q$,
  'true|false');

------------------------------------------------------------------------------
-- Données
------------------------------------------------------------------------------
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

-- Données de sonde 5D-S1 (inventaire, sol, UG, liens). Préfixe 5e2…. À inclure dans une transaction annulée.
-- A : PA1 (Carol en écriture), PA2 (Carol sans droit ; Dave en lecture) ; B : PB. Versions d'UG : x0 remplacée par x2 (A, PA2) / b0 par b1 (B).
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES
  ('5e200000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'S1 PA1 (test)'),
  ('5e200000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'S1 PA2 (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES
  ('5e201000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', 'P1'),
  ('5e201000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('5e202000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e201000-0000-0000-0000-0000000000a1', 'U1'),
  ('5e202000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e201000-0000-0000-0000-0000000000a2', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis) VALUES
  ('5e210000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e202000-0000-0000-0000-0000000000a1', '5e201000-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'U1', 'document'),
  ('5e210000-0000-0000-0000-0000000000a0', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e202000-0000-0000-0000-0000000000a2', '5e201000-0000-0000-0000-0000000000a2', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, supersedes_version_id, supersedes_record_no, supersede_reason) VALUES
  ('5e210000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e202000-0000-0000-0000-0000000000a2', '5e201000-0000-0000-0000-0000000000a2', 1, 2, '2020-01-01', 'U1', 'document',
   '5e210000-0000-0000-0000-0000000000a0', 1, 'rectification (test)');
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', id, 'write' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a3';
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', id, 'read' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a4';
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence) VALUES
  ('5e220000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', 'x', '2026-05-01', 'LOW'),
  ('5e220000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e210000-0000-0000-0000-0000000000a2', 'OTHER', 'x', '2026-05-01', 'LOW');
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence) VALUES
  ('5e230000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-01', 'LOW'),
  ('5e230000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e210000-0000-0000-0000-0000000000a2', 'OTHER', '2026-05-01', 'LOW'),
  ('5e230000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e210000-0000-0000-0000-0000000000a2', 'OTHER', '2026-05-01', 'LOW');
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, supersedes_id, supersede_reason) VALUES
  ('5e230000-0000-0000-0000-0000000000a4', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e210000-0000-0000-0000-0000000000a2', 'OTHER', '2026-05-02', 'LOW',
   '5e230000-0000-0000-0000-0000000000a3', 'relecture (test)');
-- Liens (Alice, gestionnaire) : pièce confidentielle → SA1 (PA1) ; pièce publique → SA1, SA2 (PA2), ST2 (PA2).
INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a2', 'soil_observation', '5e220000-0000-0000-0000-0000000000a1'),
  ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', '5e220000-0000-0000-0000-0000000000a1'),
  ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_observation', '5e220000-0000-0000-0000-0000000000a2'),
  ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'stand_state', '5e230000-0000-0000-0000-0000000000a2');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('5e200000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'S1 PB (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES
  ('5e201000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5e200000-0000-0000-0000-0000000000b1', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('5e202000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5e200000-0000-0000-0000-0000000000b1', '5e201000-0000-0000-0000-0000000000b1', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis) VALUES
  ('5e210000-0000-0000-0000-0000000000b0', '00000000-0000-0000-0000-0000000000b1', '5e200000-0000-0000-0000-0000000000b1', '5e202000-0000-0000-0000-0000000000b1', '5e201000-0000-0000-0000-0000000000b1', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, supersedes_version_id, supersedes_record_no, supersede_reason) VALUES
  ('5e210000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5e200000-0000-0000-0000-0000000000b1', '5e202000-0000-0000-0000-0000000000b1', '5e201000-0000-0000-0000-0000000000b1', 1, 2, '2020-01-01', 'U1', 'document',
   '5e210000-0000-0000-0000-0000000000b0', 1, 'rectification (test)');
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence) VALUES
  ('5e230000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5e200000-0000-0000-0000-0000000000b1', '5e210000-0000-0000-0000-0000000000b1', 'OTHER', '2026-05-01', 'LOW');
INSERT INTO inv.species_label (id, organization_id, label_as_written) VALUES ('5e240000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'Chêne secret de B');
RESET ROLE;

-- Complément : habilitations corpus dans A (Alice et Carol transcriptrices, Alice vérificatrice), libellé d'espèce de A,
-- version d'UG active de PA1 remplacée par une correction légitime de Carol plus bas.
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', 'transcriber'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', 'checker'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', 'transcriber');
INSERT INTO inv.species_label (id, organization_id, label_as_written) VALUES ('5e240000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Chêne de A');
RESET ROLE;
-- Instantané (propriétaire, hors RLS) des objets de B et de PA2 qui ne doivent jamais être modifiés.
CREATE TEMP TABLE s1_snap AS
  SELECT 'mu' AS k, id::text, coalesce(superseded_at::text, '-') AS v FROM core.management_unit_version WHERE id::text LIKE '5e21%'
  UNION ALL SELECT 'stand', id::text, coalesce(superseded_at::text, '-') FROM inv.stand_state WHERE id::text LIKE '5e23%'
  UNION ALL SELECT 'doc', id::text, status || '/' || review_status FROM corpus.source_document WHERE id::text LIKE '5e11%';
SET LOCAL ROLE foret_app;

------------------------------------------------------------------------------
-- S1-C — fonctions de lecture du corpus (Dave : lecture seule, aucune habilitation corpus)
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1-C01', 'document_key / content_document : document privé de B (actif, brouillon), brouillon commun, brouillon de A invisible, inexistant → aucune donnée (identique)',
  $q$SELECT pg_temp.each('SELECT coalesce(corpus.document_key(%1$L)::text, ''-'') || ''/'' || coalesce(corpus.content_document(%1$L)::text, ''-'')',
       ARRAY['5e110000-0000-0000-0000-0000000000b1', '5e110000-0000-0000-0000-0000000000b2', '5e110000-0000-0000-0000-0000000000c2',
             '5e110000-0000-0000-0000-0000000000a1', '5e110000-0000-0000-0000-0000000000ff'])$q$,
  'IDENTIQUES : OK -/-');
SELECT th.expect_value('S1-C02', 'Corpus commun publié toujours lisible : clé, titre, empreinte du fichier ; contenu de la version de règle commune',
  $q$SELECT (corpus.document_key('5e110000-0000-0000-0000-0000000000c1') ->> 'code') || '|' || (corpus.content_document('5e110000-0000-0000-0000-0000000000c1') ->> 'title') || '|' ||
            left(corpus.content_document('5e110000-0000-0000-0000-0000000000c1') ->> 'attachment_sha256', 4) || '|' ||
            (corpus.content_rule_version('5e160000-0000-0000-0000-0000000000c1') ->> 'code') || '|' || (corpus.content_citation('5e120000-0000-0000-0000-0000000000c1') ->> 'excerpt')$q$,
  'PLATEFORME_ACTIF|Document commun publié (test)|eeee|REGLE_P|Extrait public (test)');
SELECT th.expect_value('S1-C03', 'content_citation / citation_key / content_term / content_variable / content_rule_version : objets de B → aucune donnée, comme un inexistant',
  $q$SELECT pg_temp.same(ARRAY[coalesce(corpus.content_citation('5e120000-0000-0000-0000-0000000000b1')::text, '-'), coalesce(corpus.citation_key('5e120000-0000-0000-0000-0000000000b1')::text, '-'),
                               coalesce(corpus.content_term('5e130000-0000-0000-0000-0000000000b1')::text, '-'), coalesce(corpus.content_variable('5e140000-0000-0000-0000-0000000000b1')::text, '-'),
                               coalesce(corpus.content_rule_version('5e160000-0000-0000-0000-0000000000b1')::text, '-'), coalesce(corpus.content_citation('5e120000-0000-0000-0000-0000000000ff')::text, '-')])$q$,
  'IDENTIQUES : -');
SELECT th.expect_value('S1-C04', 'activation_check_document : document de B (avec fichier), brouillon de B, inexistant → même réponse',
  $q$SELECT pg_temp.each('SELECT corpus.activation_check_document(%L)::text',
       ARRAY['5e110000-0000-0000-0000-0000000000b1', '5e110000-0000-0000-0000-0000000000b2', '5e110000-0000-0000-0000-0000000000ff'])$q$,
  'IDENTIQUES : 23514 Document sans fichier source (empreinte)');
SELECT th.expect_value('S1-C05', 'policy_for : politique de B (3 personnes) non lue ; même valeur qu''une organisation inexistante',
  $q$SELECT pg_temp.each('SELECT corpus.policy_for(%L)::text', ARRAY['00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000ff'])$q$,
  'IDENTIQUES : OK 2');
SELECT th.expect_value('S1-C06', 'condition_operand / check_condition sur une version de B : paramètre et variable de B non révélés (réponse d''une version inexistante)',
  $q$SELECT pg_temp.each($t$SELECT corpus.condition_operand('{"param":"seuil_b"}', %L, '$')$t$, ARRAY['5e160000-0000-0000-0000-0000000000b1', '5e160000-0000-0000-0000-0000000000ff']) || '|' ||
            pg_temp.each($t$SELECT corpus.check_condition('{"is_known":{"var":"variable_b"}}', %L, '$')::text$t$, ARRAY['5e160000-0000-0000-0000-0000000000b1', '5e160000-0000-0000-0000-0000000000ff'])$q$,
  'IDENTIQUES : 23514 Condition $ : paramètre inconnu (seuil_b)|IDENTIQUES : 23514 Condition $.is_known : variable inconnue ou non ACTIVE (variable_b)');
SELECT th.expect_value('S1-C07', 'rule_territory_applies : version de B et inexistante → false ; version commune → true (accès légitime conservé)',
  $q$SELECT pg_temp.each($t$SELECT corpus.rule_territory_applies(%L, ARRAY['5e100000-0000-0000-0000-000000000001'::uuid], '2026-01-01')::text$t$,
       ARRAY['5e160000-0000-0000-0000-0000000000b1', '5e160000-0000-0000-0000-0000000000ff']) || '|' ||
            corpus.rule_territory_applies('5e160000-0000-0000-0000-0000000000c1', ARRAY['5e100000-0000-0000-0000-000000000001'::uuid], '2026-01-01')::text$q$,
  'IDENTIQUES : OK false|true');
SELECT th.expect_value('S1-C08', 'check_exception_scope : versions de B → même réponse que des versions inexistantes (famille non révélée)',
  $q$SELECT pg_temp.same(ARRAY[pg_temp.t($t$SELECT corpus.check_exception_scope('5e160000-0000-0000-0000-0000000000b1', '5e160000-0000-0000-0000-0000000000b2')::text$t$),
                               pg_temp.t($t$SELECT corpus.check_exception_scope('5e160000-0000-0000-0000-0000000000fe', '5e160000-0000-0000-0000-0000000000ff')::text$t$)])$q$,
  'IDENTIQUES : 23503 exception_of : version <uuid> ou <uuid> absente');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1-C09', 'Portée de relecture conservée : Carol (transcriptrice de A) lit le brouillon de A, pas celui de B',
  $q$SELECT coalesce(corpus.content_document('5e110000-0000-0000-0000-0000000000a1') ->> 'title', '-') || '|' || coalesce(corpus.content_document('5e110000-0000-0000-0000-0000000000b2') ->> 'title', '-')$q$,
  'Brouillon de A (test)|-');

------------------------------------------------------------------------------
-- S1-R — corpus.review
------------------------------------------------------------------------------
SELECT th.expect_value('S1-R01', 'Carol : relecture d''un document de B (actif, brouillon), d''un brouillon commun invisible, d''un inexistant → même code, même message',
  $q$SELECT pg_temp.each($t$SELECT corpus.review('document', %L, 'check')$t$,
       ARRAY['5e110000-0000-0000-0000-0000000000b1', '5e110000-0000-0000-0000-0000000000b2', '5e110000-0000-0000-0000-0000000000c2', '5e110000-0000-0000-0000-0000000000ff'])$q$,
  'IDENTIQUES : 42501 Relecture : objet absent ou hors de la portée de l''utilisateur');
INSERT INTO corpus.source_document (id, rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, scope, organization_id)
  VALUES ('5e110000-0000-0000-0000-0000000000a3', 'regulatory', 'x', 'S1_CAROL', '1', 'srgs', 'Document de Carol (test)', 'in_force', 'organization', '00000000-0000-0000-0000-0000000000a1');
SELECT pg_temp.rec('r02a', corpus.review('document', '5e110000-0000-0000-0000-0000000000a3', 'transcribe'));
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT pg_temp.rec('r02b', corpus.review('document', '5e110000-0000-0000-0000-0000000000a3', 'check'));
SELECT th.expect_value('S1-R02', 'Circuit légitime conservé : Carol transcrit son document, Alice le vérifie',
  $q$SELECT pg_temp.got('r02')$q$, 'transcribed|checked');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1-R03', 'Refus métier conservé : vérification par le transcripteur toujours refusée',
  $q$SELECT pg_temp.t($t$SELECT corpus.review('document', '5e110000-0000-0000-0000-0000000000a1', 'transcribe')$t$)$q$,
  '42501 Transcription : réservée au transcripteur habilité de l''objet');

------------------------------------------------------------------------------
-- S1-W — déclencheurs d'écriture du corpus
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1-W01', 'Alice (transcriptrice de A) : citation d''un document de B (actif, brouillon), d''un brouillon commun invisible, inexistant → même réponse',
  $q$SELECT pg_temp.each($t$INSERT INTO corpus.citation (document_id, article, extraction_method, scope, organization_id) VALUES (%L, 'Art. 1', 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1') RETURNING 'insérée'$t$,
       ARRAY['5e110000-0000-0000-0000-0000000000b1', '5e110000-0000-0000-0000-0000000000b2', '5e110000-0000-0000-0000-0000000000c2', '5e110000-0000-0000-0000-0000000000ff'])$q$,
  'IDENTIQUES : 23503 Document <uuid> absent');
SELECT th.expect_value('S1-W02', 'Contrôles historiques conservés : document commun publié → « portées différentes » ; document de A → citation insérée',
  $q$SELECT pg_temp.t($t$INSERT INTO corpus.citation (document_id, article, extraction_method, scope, organization_id) VALUES ('5e110000-0000-0000-0000-0000000000c1', 'Art. 1', 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1') RETURNING 'insérée'$t$) || '|' ||
            pg_temp.t($t$INSERT INTO corpus.citation (document_id, article, extraction_method, scope, organization_id) VALUES ('5e110000-0000-0000-0000-0000000000a1', 'Art. 1', 'manual_transcription', 'organization', '00000000-0000-0000-0000-0000000000a1') RETURNING 'insérée'$t$)$q$,
  '23514 Citation et document de portées différentes|OK insérée');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1-W03', 'Carol (transcriptrice, non gestionnaire) : document avec pièce confidentielle invisible, inexistante, de B → même refus ; aucune empreinte de la pièce confidentielle recopiée',
  $q$SELECT pg_temp.each($t$INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, scope, organization_id, attachment_id) VALUES ('regulatory', 'x', 'S1_W03', '1', 'srgs', 'x', 'in_force', 'organization', '00000000-0000-0000-0000-0000000000a1', %L) RETURNING 'inséré'$t$,
       ARRAY['10000000-0000-0000-0000-0000000000a2', '10000000-0000-0000-0000-0000000000ff', '10000000-0000-0000-0000-0000000000b1']) || '|' ||
            (SELECT count(*) FROM corpus.source_document WHERE document_code = 'S1_W03')::text$q$,
  'IDENTIQUES : 42501 Pièce jointe d''une autre organisation|0');
SELECT pg_temp.rec('w04a', pg_temp.t($t$INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, scope, organization_id, attachment_id) VALUES ('regulatory', 'x', 'S1_W04C', '1', 'srgs', 'x', 'in_force', 'organization', '00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1') RETURNING 'inséré'$t$));
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT pg_temp.rec('w04b', pg_temp.t($t$INSERT INTO corpus.source_document (rule_family, issuer, document_code, edition_as_written, document_type, title, legal_status, scope, organization_id, attachment_id) VALUES ('regulatory', 'x', 'S1_W04A', '1', 'srgs', 'x', 'in_force', 'organization', '00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a2') RETURNING attachment_sha256$t$));
SELECT th.expect_value('S1-W04', 'Opérations légitimes : Carol avec la pièce publique ; Alice (gestionnaire) avec la pièce confidentielle (empreinte recopiée)',
  $q$SELECT pg_temp.got('w04')$q$, 'OK inséré|OK bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb');

------------------------------------------------------------------------------
-- S1-I — inventaire de peuplement (Carol : écriture sur PA1 seulement)
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1-I01', 'État cité par une observation : inexistant, actif de B, actif de PA2, remplacé de PA2 → même code, même message',
  $q$SELECT pg_temp.each($t$INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, quality_value_as_written, confidence) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', %L, 'STAND', 'x', 'LOW')$t$,
       ARRAY['5e230000-0000-0000-0000-0000000000ff', '5e230000-0000-0000-0000-0000000000b1', '5e230000-0000-0000-0000-0000000000a2', '5e230000-0000-0000-0000-0000000000a3'])$q$,
  'IDENTIQUES : 23503 inv.stand_quality_observation : état de peuplement absent de cette propriété');
SELECT th.expect_value('S1-I02', 'Observation légitime sur l''état actif de PA1 acceptée',
  $q$SELECT pg_temp.t($t$INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, quality_value_as_written, confidence) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e230000-0000-0000-0000-0000000000a1', 'STAND', 'bonne (test)', 'LOW')$t$)$q$,
  'OK NULL');
SELECT th.expect_value('S1-I03', 'Correction d''un état : inexistant, actif de B, actif de PA2, remplacé de PA2 → même réponse (aucune lecture ni verrou hors portée)',
  $q$SELECT pg_temp.each($t$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, supersedes_id, supersede_reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-02', 'LOW', %L, 'sonde')$t$,
       ARRAY['5e230000-0000-0000-0000-0000000000ff', '5e230000-0000-0000-0000-0000000000b1', '5e230000-0000-0000-0000-0000000000a2', '5e230000-0000-0000-0000-0000000000a3'])$q$,
  'IDENTIQUES : 23503 inv.stand_state : enregistrement remplacé absent de cette propriété');
SELECT th.expect_value('S1-I04', 'Correction légitime de l''état de PA1 acceptée (ancien clos) ; seconde correction refusée (chaîne linéaire, 23514)',
  $q$SELECT pg_temp.t($t$INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, supersedes_id, supersede_reason) VALUES ('5e230000-0000-0000-0000-0000000000a5', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-02', 'LOW', '5e230000-0000-0000-0000-0000000000a1', 'relecture (test)')$t$) || '|' ||
            left(pg_temp.t($t$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, supersedes_id, supersede_reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-03', 'LOW', '5e230000-0000-0000-0000-0000000000a1', 'autre (test)')$t$), 5)$q$,
  'OK NULL|23514');
SELECT th.expect_value('S1-I05', 'Pièce source d''un état : inexistante, de B, confidentielle invisible → même refus ; publique acceptée',
  $q$SELECT pg_temp.each($t$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-03', 'LOW', %L)$t$,
       ARRAY['10000000-0000-0000-0000-0000000000ff', '10000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000a2']) || '|' ||
            pg_temp.t($t$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-03', 'LOW', '10000000-0000-0000-0000-0000000000a1')$t$)$q$,
  'IDENTIQUES : 42501 inv.stand_state : pièce source hors de l''organisation|OK NULL');
SELECT th.expect_value('S1-I06', 'Libellé d''espèce cité : inexistant, de B avec son texte exact, de B avec un autre texte → même réponse ; libellé de A accepté',
  $q$SELECT pg_temp.same(ARRAY[
     pg_temp.t($t$INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, role, species_label_id, species_label_as_written, value_status, confidence) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e230000-0000-0000-0000-0000000000a5', 'MAIN', '5e240000-0000-0000-0000-0000000000ff', 'Chêne secret de B', 'NOT_MEASURED', 'LOW')$t$),
     pg_temp.t($t$INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, role, species_label_id, species_label_as_written, value_status, confidence) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e230000-0000-0000-0000-0000000000a5', 'MAIN', '5e240000-0000-0000-0000-0000000000b1', 'Chêne secret de B', 'NOT_MEASURED', 'LOW')$t$),
     pg_temp.t($t$INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, role, species_label_id, species_label_as_written, value_status, confidence) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e230000-0000-0000-0000-0000000000a5', 'MAIN', '5e240000-0000-0000-0000-0000000000b1', 'Autre texte', 'NOT_MEASURED', 'LOW')$t$)]) || '|' ||
            pg_temp.t($t$INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, role, species_label_id, species_label_as_written, value_status, confidence) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e230000-0000-0000-0000-0000000000a5', 'MAIN', '5e240000-0000-0000-0000-0000000000a1', 'Chêne de A', 'NOT_MEASURED', 'LOW')$t$)$q$,
  'IDENTIQUES : 23514 inv.stand_composition_entry : le libellé tel qu''écrit doit être celui du libellé cité|OK NULL');
SELECT pg_temp.rec('i07a', pg_temp.t($t$INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, quality_value_as_written, confidence) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e230000-0000-0000-0000-0000000000a2', 'STAND', 'x', 'LOW')$t$));
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT pg_temp.rec('i07b', pg_temp.t($t$INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, quality_value_as_written, confidence) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e230000-0000-0000-0000-0000000000a2', 'STAND', 'x', 'LOW')$t$));
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT pg_temp.rec('i07c', pg_temp.t($t$INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, quality_value_as_written, confidence) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e230000-0000-0000-0000-0000000000a5', 'STAND', 'x', 'LOW')$t$));
SELECT pg_temp.rec('i07d', pg_temp.t($t$INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, quality_value_as_written, confidence) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e230000-0000-0000-0000-0000000000ff', 'STAND', 'x', 'LOW')$t$));
SELECT th.expect_value('S1-I07', 'Écriture hors des droits : Carol dans PA2, Dave (lecture seule sur PA2), Bob déclarant A (état existant ou inexistant) → même refus 42501',
  $q$SELECT pg_temp.same_of('i07')$q$, 'IDENTIQUES : 42501 inv.stand_quality_observation : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)');

------------------------------------------------------------------------------
-- S1-SA — pièces sources des observations C1 (Carol, PA1)
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1-SA01', 'soil_observation, site_topography_observation, soil_measurement : pièce source inexistante, de B, confidentielle invisible → même refus par table',
  $q$SELECT pg_temp.each($t$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-03', 'LOW', %L)$t$,
       ARRAY['10000000-0000-0000-0000-0000000000ff', '10000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000a2']) || '|' ||
            pg_temp.each($t$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, slope_value, slope_unit, slope_method, confidence, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', 'x', '2026-05-03', 10, 'deg', 'MAP', 'LOW', %L)$t$,
       ARRAY['10000000-0000-0000-0000-0000000000ff', '10000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000a2']) || '|' ||
            pg_temp.each($t$INSERT INTO core.soil_measurement (organization_id, property_id, soil_observation_id, measurement_source_kind, measurement_type, value, method_kind, method_as_written, medium, measured_on, confidence, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e220000-0000-0000-0000-0000000000a1', 'FIELD_MEASUREMENT', 'PH', 5, 'FIELD_METER', 'pH-mètre (test)', 'WATER', '2026-05-12', 'LOW', %L)$t$,
       ARRAY['10000000-0000-0000-0000-0000000000ff', '10000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-0000000000a2'])$q$,
  'IDENTIQUES : 42501 core.soil_observation : pièce source hors de l''organisation|IDENTIQUES : 42501 core.site_topography_observation : pièce source hors de l''organisation|IDENTIQUES : 42501 core.soil_measurement : pièce source hors de l''organisation');
SELECT pg_temp.rec('sa02a', pg_temp.t($t$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e210000-0000-0000-0000-0000000000a1', 'OTHER', '2026-05-03', 'LOW', '10000000-0000-0000-0000-0000000000a1')$t$));
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT pg_temp.rec('sa02b', pg_temp.t($t$INSERT INTO core.soil_observation (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence, source_attachment_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e210000-0000-0000-0000-0000000000a2', 'OTHER', '2026-05-03', 'LOW', '10000000-0000-0000-0000-0000000000a2')$t$));
SELECT th.expect_value('S1-SA02', 'Légitime : Carol avec la pièce publique ; Alice (gestionnaire) avec la pièce confidentielle',
  $q$SELECT pg_temp.got('sa02')$q$, 'OK NULL|OK NULL');

------------------------------------------------------------------------------
-- S1-U — versions d'UG (Carol, PA1)
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1-U01', 'Version remplacée : inexistante, active de B, remplacée de B, active de PA2, remplacée de PA2 → même code, même message (avant l''index unique)',
  $q$SELECT pg_temp.each($t$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, supersedes_version_id, supersedes_record_no, supersede_reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e202000-0000-0000-0000-0000000000a1', '5e201000-0000-0000-0000-0000000000a1', 1, 2, '2020-01-01', 'U1', 'document', %L, 1, 'sonde')$t$,
       ARRAY['5e210000-0000-0000-0000-0000000000ff', '5e210000-0000-0000-0000-0000000000b1', '5e210000-0000-0000-0000-0000000000b0', '5e210000-0000-0000-0000-0000000000a2', '5e210000-0000-0000-0000-0000000000a0'])$q$,
  'IDENTIQUES : 23503 core.management_unit_version : version remplacée absente de cette propriété');
SELECT pg_temp.rec('u02a', pg_temp.t($t$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, supersedes_version_id, supersedes_record_no, supersede_reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e202000-0000-0000-0000-0000000000a2', '5e201000-0000-0000-0000-0000000000a2', 1, 3, '2020-01-01', 'U1', 'document', '5e210000-0000-0000-0000-0000000000a2', 2, 'sonde')$t$));
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT pg_temp.rec('u02b', pg_temp.t($t$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, supersedes_version_id, supersedes_record_no, supersede_reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a2', '5e202000-0000-0000-0000-0000000000a2', '5e201000-0000-0000-0000-0000000000a2', 1, 3, '2020-01-01', 'U1', 'document', '5e210000-0000-0000-0000-0000000000a2', 2, 'sonde')$t$));
SELECT th.expect_value('S1-U02', 'Écriture hors des droits : Carol dans PA2 et Bob déclarant A → même refus 42501',
  $q$SELECT pg_temp.same_of('u02')$q$, 'IDENTIQUES : 42501 core.management_unit_version : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1-U03', 'Légitime : correction de la version de PA1 acceptée ; seconde correction (déjà remplacée) 23514 ; auto-supersession 23514 (CHECK historique)',
  $q$SELECT pg_temp.t($t$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, supersedes_version_id, supersedes_record_no, supersede_reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e202000-0000-0000-0000-0000000000a1', '5e201000-0000-0000-0000-0000000000a1', 1, 2, '2020-01-01', 'U1', 'document', '5e210000-0000-0000-0000-0000000000a1', 1, 'rectification (test)')$t$) || '|' ||
            left(pg_temp.t($t$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, supersedes_version_id, supersedes_record_no, supersede_reason) VALUES ('00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e202000-0000-0000-0000-0000000000a1', '5e201000-0000-0000-0000-0000000000a1', 1, 2, '2020-01-01', 'U1', 'document', '5e210000-0000-0000-0000-0000000000a1', 1, 'autre (test)')$t$), 5) || '|' ||
            left(pg_temp.t($t$INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, supersedes_version_id, supersedes_record_no, supersede_reason) VALUES ('5e210000-0000-0000-0000-0000000000a7', '00000000-0000-0000-0000-0000000000a1', '5e200000-0000-0000-0000-0000000000a1', '5e202000-0000-0000-0000-0000000000a1', '5e201000-0000-0000-0000-0000000000a1', 1, 3, '2020-01-01', 'U1', 'document', '5e210000-0000-0000-0000-0000000000a7', 2, 'soi-même (test)')$t$), 5)$q$,
  'OK NULL|23514|23514');

------------------------------------------------------------------------------
-- S1-L — lecture des liens de pièces jointes
------------------------------------------------------------------------------
SELECT th.expect_value('S1-L01', 'Carol (collaboratrice, PA1) : aucun lien vers la pièce confidentielle ni vers un objet de PA2 ; son lien légitime (pièce publique → SA1) visible',
  $q$SELECT (SELECT count(*) FROM core.attachment_link WHERE attachment_id = '10000000-0000-0000-0000-0000000000a2') || '|' ||
            (SELECT count(*) FROM core.attachment_link WHERE entity_id IN ('5e220000-0000-0000-0000-0000000000a2', '5e230000-0000-0000-0000-0000000000a2')) || '|' ||
            (SELECT count(*) FROM core.attachment_link WHERE entity_id = '5e220000-0000-0000-0000-0000000000a1' AND attachment_id = '10000000-0000-0000-0000-0000000000a1')$q$,
  '0|0|1');
SELECT th.expect_value('S1-L02', 'Carol : la mise à jour d''un lien invisible n''affecte aucune ligne (lien inchangé, voir N01)',
  $q$SELECT pg_temp.t($t$WITH u AS (UPDATE core.attachment_link SET entity_id = '5e220000-0000-0000-0000-0000000000a1' WHERE attachment_id = '10000000-0000-0000-0000-0000000000a2' RETURNING 1) SELECT count(*)::text FROM u$t$)$q$,
  'OK 0');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1-L03', 'Dave (lecture seule, lecture sur PA2) : liens publics vers les objets de PA2 visibles (2), aucun vers PA1 ni vers la pièce confidentielle',
  $q$SELECT count(*) FILTER (WHERE entity_id IN ('5e220000-0000-0000-0000-0000000000a2', '5e230000-0000-0000-0000-0000000000a2')) || '|' ||
            count(*) FILTER (WHERE entity_id = '5e220000-0000-0000-0000-0000000000a1' OR attachment_id = '10000000-0000-0000-0000-0000000000a2')
       FROM core.attachment_link WHERE entity_id::text LIKE '5e2%'$q$,
  '2|0');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1-L04', 'Alice (gestionnaire) : accès inchangé, les 4 liens de la sonde visibles',
  $q$SELECT count(*)::text FROM core.attachment_link WHERE entity_id::text LIKE '5e2%'$q$, '4');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('S1-L05', 'Bob (autre organisation) : aucun lien de A', $q$SELECT count(*)::text FROM core.attachment_link WHERE entity_id::text LIKE '5e2%'$q$, '0');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('S1-L06', 'Types non vérifiés depuis 0005 (property) : comportement inchangé, lien vers une propriété inexistante accepté (constat documenté, décision ouverte)',
  $q$SELECT pg_temp.t($t$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'property', '5e200000-0000-0000-0000-0000000000ff') RETURNING 'inséré'$t$)$q$,
  'OK inséré');
SELECT th.expect_value('S1-L06b', 'Ce lien reste lisible dès que la pièce est visible (seule la pièce compte pour ces types)',
  $q$SELECT count(*)::text FROM core.attachment_link WHERE entity_type = 'property' AND entity_id = '5e200000-0000-0000-0000-0000000000ff'$q$, '1');

------------------------------------------------------------------------------
-- S1-N — aucune modification par les tentatives refusées ; S1-X — non-régression des gardes 0027, 0028, 0029
------------------------------------------------------------------------------
RESET ROLE;
SELECT th.expect_value('S1-N01', 'Objets de B et de PA2 inchangés (clôtures, statuts) ; seules les écritures légitimes ont eu lieu (versions, états, liens)',
  $q$SELECT (SELECT count(*) FROM s1_snap s WHERE s.v IS DISTINCT FROM CASE s.k
               WHEN 'mu' THEN (SELECT coalesce(superseded_at::text, '-') FROM core.management_unit_version WHERE id = s.id::uuid)
               WHEN 'stand' THEN (SELECT coalesce(superseded_at::text, '-') FROM inv.stand_state WHERE id = s.id::uuid)
               ELSE (SELECT status || '/' || review_status FROM corpus.source_document WHERE id = s.id::uuid) END
               AND s.id NOT IN ('5e210000-0000-0000-0000-0000000000a1', '5e230000-0000-0000-0000-0000000000a1'))::text || '|' ||
            (SELECT count(*) FROM core.management_unit_version WHERE property_id = '5e200000-0000-0000-0000-0000000000a1')::text || '|' ||
            (SELECT count(*) FROM inv.stand_state WHERE property_id = '5e200000-0000-0000-0000-0000000000a1')::text || '|' ||
            (SELECT count(*) FROM corpus.citation WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND document_id::text LIKE '5e11%')::text || '|' ||
            (SELECT count(*) FROM core.attachment_link WHERE attachment_id = '10000000-0000-0000-0000-0000000000a2' AND entity_id::text LIKE '5e2%')::text$q$,
  '0|2|3|1|1');
SELECT th.expect_value('S1-X01', 'Gardes 0027 (6 tables), 0028 (9 tables), 0029 (liens) toujours actives et SECURITY INVOKER ; check_attachment_link_org inchangée',
  $q$SELECT (SELECT string_agg(p.proname || ':' || n, ',' ORDER BY p.proname COLLATE "C") FROM (
              SELECT t.tgfoid, count(*)::text || ':' || bool_and(t.tgenabled = 'O') AS n FROM pg_trigger t WHERE t.tgname LIKE '%\_a\_scope' GROUP BY t.tgfoid) x
              JOIN pg_proc p ON p.oid = x.tgfoid WHERE NOT p.prosecdef) || '|' ||
            (SELECT md5(prosrc) FROM pg_proc WHERE oid = 'core.check_attachment_link_org()'::regprocedure)$q$,
  'guard_attachment_link_scope:1:true,guard_pedo_write_scope:9:true,guard_soil_write_scope:6:true|c9be07406888345800a4bd4c11cbc483');

SELECT th.expect_value('S1-99', 'Transaction de test annulée (aucune donnée persistée)', $q$SELECT 'ok'$q$, 'ok');
ROLLBACK;
