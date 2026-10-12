-- Étape 5D-D1b — versions d'UG, successions, visite terrain, rattachements étendus (0020). Partie NON spatiale.
-- Plan UV de docs/step-5/5D_D1_SCHEMA_PROPOSE.md § 14 ; correspondance des identifiants dans
-- docs/step-5/5D_D1_IMPLEMENTATION.md. Données SYNTHÉTIQUES uniquement (préfixe d1…) : aucune donnée Combes.
-- Propriétés dédiées : D1 (d1…a1) et D1-bis (d1…a2) dans ORG_A, D1-B (d1…b1) dans ORG_B.
-- Sauf mention, chaque bloc s'exécute dans une transaction annulée (ROLLBACK), contraintes différées vérifiées
-- à la fin de chaque instruction (SET CONSTRAINTS ALL IMMEDIATE).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

------------------------------------------------------------------------------
-- UV60 — état après migration, avant toute écriture de ce fichier
------------------------------------------------------------------------------
SELECT th.expect_value('UV60a', 'Migration : aucune ligne dans les six nouvelles tables',
  $q$SELECT (SELECT count(*) FROM core.management_unit_version) + (SELECT count(*) FROM core.management_unit_succession)
          + (SELECT count(*) FROM core.management_unit_succession_link) + (SELECT count(*) FROM core.management_unit_succession_reason)
          + (SELECT count(*) FROM core.field_visit) + (SELECT count(*) FROM core.field_visit_revision) || ''$q$, '0');
SELECT th.expect_value('UV60b', 'Migration : purpose = observed_location pour tous les groupes existants (DEFAULT, seul backfill)',
  $q$SELECT (SELECT count(*) FROM inv.assignment_group WHERE purpose <> 'observed_location') || '/' ||
            (SELECT pg_get_expr(d.adbin, d.adrelid) FROM pg_attrdef d JOIN pg_attribute a ON a.attrelid = d.adrelid AND a.attnum = d.adnum
              WHERE d.adrelid = 'inv.assignment_group'::regclass AND a.attname = 'purpose')$q$, '0/''observed_location''::text');
SELECT th.expect_value('UV60c', 'Migration : aucun groupe ni cible ne cite une visite ou une version',
  $q$SELECT (SELECT count(*) FROM inv.assignment_group WHERE field_visit_id IS NOT NULL OR field_visit_revision_id IS NOT NULL)
          + (SELECT count(*) FROM inv.assignment_target WHERE management_unit_version_id IS NOT NULL) || ''$q$, '0');
SELECT th.expect_value('UV60d', 'Migration : ancien index COALESCE supprimé, trois index partiels présents',
  $q$SELECT string_agg(indexname, ',' ORDER BY indexname) FROM pg_indexes WHERE schemaname = 'inv' AND indexname LIKE 'assignment_group_one_confirmed%'$q$,
  'assignment_group_one_confirmed_plot,assignment_group_one_confirmed_stratum,assignment_group_one_confirmed_visit');
SELECT th.expect_value('UV60e', 'Migration : RLS forcée et ajout seul (SELECT, INSERT) pour foret_app sur les six tables',
  $q$SELECT count(*) || '/' || count(*) FILTER (WHERE c.relrowsecurity AND c.relforcerowsecurity
            AND has_table_privilege('foret_app', c.oid, 'SELECT') AND has_table_privilege('foret_app', c.oid, 'INSERT')
            AND NOT has_table_privilege('foret_app', c.oid, 'UPDATE') AND NOT has_table_privilege('foret_app', c.oid, 'DELETE')
            AND (SELECT count(*) FROM pg_policy p WHERE p.polrelid = c.oid) = 5
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_audit'))
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'core' AND c.relname IN ('management_unit_version', 'management_unit_succession', 'management_unit_succession_link',
                                               'management_unit_succession_reason', 'field_visit', 'field_visit_revision')$q$, '6/6');
SELECT th.expect_value('UV60f', 'Lectures en security_invoker (7 vues)',
  $q$SELECT count(*) FILTER (WHERE c.reloptions @> ARRAY['security_invoker=true']) || '/' || count(*)
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE (n.nspname, c.relname) IN (('core', 'mu_version_history'), ('core', 'mu_version_active'), ('core', 'field_visit_active_revision'),
                                     ('core', 'field_visit_by_mu_version'), ('inv', 'assignment_unresolved'), ('core', 'mu_temporal_issues'),
                                     ('core', 'mu_legacy_vs_version'))$q$, '7/7');
SELECT th.expect_value('UV60g', 'Fonctions de lecture SECURITY INVOKER',
  $q$SELECT count(*) FILTER (WHERE NOT p.prosecdef) || '/' || count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'core' AND p.proname IN ('mu_version_at', 'property_mu_state_at', 'mu_version_lineage')$q$, '3/3');

------------------------------------------------------------------------------
-- Outils de ce fichier (schéma th, jamais dans les migrations) : une instruction = un objet complet
------------------------------------------------------------------------------
CREATE FUNCTION th.d1_ver(p_id uuid, p_mu uuid, p_fp uuid, p_vno integer, p_rno integer, p_from date, p_to date, p_code text,
                          p_sup uuid DEFAULT NULL, p_sup_no integer DEFAULT NULL, p_reason text DEFAULT NULL,
                          p_recorded timestamptz DEFAULT NULL, p_basis text DEFAULT 'document', p_justif text DEFAULT NULL,
                          p_area numeric DEFAULT NULL)
  RETURNS uuid LANGUAGE sql AS $$
  INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no,
                                            valid_from, valid_to, code, supersedes_version_id, supersedes_record_no, supersede_reason,
                                            recorded_at, basis, justification, area_declared_ha)
  SELECT p_id, mu.organization_id, mu.property_id, p_mu, p_fp, p_vno, p_rno, p_from, p_to, p_code, p_sup, p_sup_no, p_reason,
         coalesce(p_recorded, now()), p_basis, p_justif, p_area
    FROM core.management_unit mu WHERE mu.id = p_mu
  RETURNING id
$$;
CREATE FUNCTION th.d1_succ(p_id uuid, p_kind text, p_sources uuid[], p_targets uuid[], p_sup uuid DEFAULT NULL, p_reason text DEFAULT NULL,
                           p_on date DEFAULT NULL)
  RETURNS uuid LANGUAGE sql AS $$
  WITH s AS (
    INSERT INTO core.management_unit_succession (id, organization_id, property_id, kind, effective_on, justification, basis, supersedes_succession_id, supersede_reason)
    SELECT p_id, v.organization_id, v.property_id, p_kind, p_on, 'Justification de test', 'document', p_sup, p_reason
      FROM core.management_unit_version v WHERE v.id = coalesce(p_sources[1], p_targets[1])
    RETURNING id, organization_id, property_id
  ), l AS (
    INSERT INTO core.management_unit_succession_link (organization_id, property_id, succession_id, management_unit_version_id, role)
    SELECT s.organization_id, s.property_id, s.id, x.vid, x.role
      FROM s CROSS JOIN (SELECT unnest(p_sources) AS vid, 'source' AS role UNION ALL SELECT unnest(p_targets), 'target') x
    RETURNING 1
  )
  SELECT id FROM s
$$;
CREATE FUNCTION th.d1_visit(p_id uuid, p_property uuid) RETURNS uuid LANGUAGE sql AS $$
  INSERT INTO core.field_visit (id, organization_id, property_id) SELECT p_id, p.organization_id, p.id FROM core.property p WHERE p.id = p_property RETURNING id
$$;
CREATE FUNCTION th.d1_rev(p_id uuid, p_visit uuid, p_no integer, p_sup uuid DEFAULT NULL, p_sup_no integer DEFAULT NULL, p_reason text DEFAULT NULL,
                          p_on date DEFAULT NULL, p_observer text DEFAULT NULL, p_place text DEFAULT NULL)
  RETURNS uuid LANGUAGE sql AS $$
  INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, supersedes_revision_id, supersedes_revision_no,
                                         revision_reason, observed_on, observer_as_written, place_as_written)
  SELECT p_id, v.organization_id, v.property_id, p_visit, p_no, p_sup, p_sup_no, p_reason, p_on, p_observer, p_place
    FROM core.field_visit v WHERE v.id = p_visit
  RETURNING id
$$;
-- Groupe de rattachement d'une visite vers des versions d'UG (niveau management_unit_version).
CREATE FUNCTION th.d1_group(p_id uuid, p_visit uuid, p_rev uuid, p_status text, p_purpose text, p_targets uuid[], p_basis text DEFAULT NULL,
                            p_batch uuid DEFAULT NULL)
  RETURNS uuid LANGUAGE sql AS $$
  WITH g AS (
    INSERT INTO inv.assignment_group (id, organization_id, property_id, field_visit_id, field_visit_revision_id, level, status, basis, purpose,
                                      decision_note, import_batch_id)
    SELECT p_id, v.organization_id, v.property_id, p_visit, p_rev, 'management_unit_version', p_status,
           coalesce(p_basis, CASE WHEN p_status = 'confirmed' THEN 'human_decision' ELSE 'deduced' END), p_purpose,
           CASE WHEN coalesce(p_basis, CASE WHEN p_status = 'confirmed' THEN 'human_decision' END) = 'human_decision' THEN 'Décision de test' END,
           p_batch
      FROM core.field_visit v WHERE v.id = p_visit
    RETURNING id, organization_id, property_id
  ), t AS (
    INSERT INTO inv.assignment_target (organization_id, property_id, group_id, management_unit_version_id)
    SELECT g.organization_id, g.property_id, g.id, x FROM g CROSS JOIN unnest(p_targets) x
    RETURNING 1
  )
  SELECT id FROM g
$$;
GRANT EXECUTE ON FUNCTION th.d1_ver(uuid, uuid, uuid, integer, integer, date, date, text, uuid, integer, text, timestamptz, text, text, numeric),
  th.d1_succ(uuid, text, uuid[], uuid[], uuid, text, date), th.d1_visit(uuid, uuid),
  th.d1_rev(uuid, uuid, integer, uuid, integer, text, date, text, text),
  th.d1_group(uuid, uuid, uuid, text, text, uuid[], text, uuid) TO foret_app, foret_owner;

------------------------------------------------------------------------------
-- Données de départ (validées) : identités seulement, plus une version, une visite et une révision témoins
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES
  ('d1000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété D1 (test synthétique)'),
  ('d1000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'Propriété D1-bis (test synthétique)');
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT m.organization_id, 'd1000000-0000-0000-0000-0000000000a1', m.id, CASE m.user_id WHEN '00000000-0000-0000-0000-0000000000a3' THEN 'write' ELSE 'read' END
    FROM core.membership m WHERE m.organization_id = '00000000-0000-0000-0000-0000000000a1' AND m.user_id IN ('00000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000a4');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES
  ('d1000001-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'D1-P1'), ('d1000001-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'D1-P2'), ('d1000001-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a2', 'D1-PX');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code)
  SELECT ('d1000002-0000-0000-0000-0000000000' || lpad(i::text, 2, '0'))::uuid, '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000001-0000-0000-0000-000000000001', 'U' || lpad(i::text, 2, '0')
    FROM generate_series(1, 80) i;
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES ('d1000002-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a2', 'd1000001-0000-0000-0000-0000000000a2', 'UX');
SELECT th.d1_ver('d1000003-0000-0000-0000-0000000000a0', 'd1000002-0000-0000-0000-000000000080', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', NULL, 'U80') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-0000000000a2', 'd1000002-0000-0000-0000-0000000000a2', 'd1000001-0000-0000-0000-0000000000a2', 1, 1, '2020-01-01', NULL, 'UX') \g /dev/null
SELECT th.d1_visit('d1000006-0000-0000-0000-0000000000a0', 'd1000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.d1_rev('d1000007-0000-0000-0000-0000000000a0', 'd1000006-0000-0000-0000-0000000000a0', 1, p_on => '2026-05-12', p_observer => 'Observateur tel qu''écrit (test)') \g /dev/null
COMMIT;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('d1000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'Propriété D1-B (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('d1000001-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'd1000000-0000-0000-0000-0000000000b1', 'B-P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES ('d1000002-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'd1000000-0000-0000-0000-0000000000b1', 'd1000001-0000-0000-0000-0000000000b1', 'UB');
SELECT th.d1_ver('d1000003-0000-0000-0000-0000000000b1', 'd1000002-0000-0000-0000-0000000000b1', 'd1000001-0000-0000-0000-0000000000b1', 1, 1, '2026-01-01', NULL, 'UB') \g /dev/null
SELECT th.d1_visit('d1000006-0000-0000-0000-0000000000b1', 'd1000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.d1_rev('d1000007-0000-0000-0000-0000000000b1', 'd1000006-0000-0000-0000-0000000000b1', 1) \g /dev/null
COMMIT;

------------------------------------------------------------------------------
-- Versions et temporalité (UV01–UV18)
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;

SELECT th.expect_value('UV01a', 'Première version datée d''une UG acceptée', $q$SELECT (th.d1_ver('d1000003-0000-0000-0000-000000000001', 'd1000002-0000-0000-0000-000000000001', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', '2031-01-01', 'U01') IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV01b', 'validity = [from, to)', $q$SELECT validity::text FROM core.management_unit_version WHERE id = 'd1000003-0000-0000-0000-000000000001'$q$, '[2026-01-01,2031-01-01)');
SELECT th.expect_value('UV01c', 'Fin connue à l''insertion : valid_to_recorded_at = recorded_at ; auteur et heure imposés', $q$SELECT (valid_to_recorded_at = recorded_at AND recorded_at = now() AND recorded_by = '00000000-0000-0000-0000-0000000000a2')::text FROM core.management_unit_version WHERE id = 'd1000003-0000-0000-0000-000000000001'$q$, 'true');

SELECT th.d1_ver('d1000003-0000-0000-0000-000000000002', 'd1000002-0000-0000-0000-000000000002', 'd1000001-0000-0000-0000-000000000001', 1, 1, NULL, NULL, 'U02') \g /dev/null
SELECT th.expect_value('UV02a', 'Début non établi : validity NULL (jamais « depuis toujours »)', $q$SELECT coalesce(validity::text, 'NULL') FROM core.management_unit_version WHERE id = 'd1000003-0000-0000-0000-000000000002'$q$, 'NULL');
SELECT th.expect_value('UV02b', 'Début non établi visible dans l''historique', $q$SELECT start_status || '/' || coalesce(valid_from::text, '-') FROM core.mu_version_history WHERE management_unit_version_id = 'd1000003-0000-0000-0000-000000000002'$q$, 'NOT_ESTABLISHED/-');
SELECT th.expect_value('UV02c', 'mu_version_at ne retient jamais une version à début non établi (NOT_EVALUABLE à deux dates)',
  $q$SELECT a.status || '/' || coalesce(a.management_unit_version_id::text, '-') || '/' || cardinality(a.matching_version_ids) || '/' || b.status || '/' || a.has_temporal_uncertainty
     FROM core.mu_version_at('d1000002-0000-0000-0000-000000000002', '2026-06-01') a, core.mu_version_at('d1000002-0000-0000-0000-000000000002', '1900-01-01') b$q$, 'NOT_EVALUABLE/-/0/NOT_EVALUABLE/true');
SELECT th.expect_value('UV02d', 'NOT_EVALUABLE : version listée comme incertaine, code ONLY_UNDATED_VERSIONS',
  $q$SELECT (uncertain_version_ids = ARRAY['d1000003-0000-0000-0000-000000000002'::uuid])::text || '/' || array_to_string(temporal_warning_codes, ',') FROM core.mu_version_at('d1000002-0000-0000-0000-000000000002', '2026-06-01')$q$, 'true/ONLY_UNDATED_VERSIONS');

SELECT th.d1_ver('d1000003-0000-0000-0000-000000000003', 'd1000002-0000-0000-0000-000000000003', 'd1000001-0000-0000-0000-000000000001', 1, 1, NULL, '2027-01-01', 'U03') \g /dev/null
SELECT th.expect_value('UV03', 'Fin connue sans début : admise, toujours non évaluable', $q$SELECT coalesce(v.validity::text, 'NULL') || '/' || (v.valid_to_recorded_at IS NOT NULL) || '/' || a.status FROM core.management_unit_version v, core.mu_version_at('d1000002-0000-0000-0000-000000000003', '2026-06-01') a WHERE v.id = 'd1000003-0000-0000-0000-000000000003'$q$, 'NULL/true/NOT_EVALUABLE');

SELECT th.d1_ver('d1000003-0000-0000-0000-000000000004', 'd1000002-0000-0000-0000-000000000004', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', NULL, 'U04') \g /dev/null
SELECT core.close_mu_version('d1000003-0000-0000-0000-000000000004', '2026-01-01', 'Fin de période (test)') \g /dev/null
SELECT th.expect_value('UV04', 'Seconde version après clôture de la première', $q$SELECT (th.d1_ver('d1000003-0000-0000-0000-000000000005', 'd1000002-0000-0000-0000-000000000004', 'd1000001-0000-0000-0000-000000000001', 2, 1, '2026-01-01', NULL, 'U04') IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV05', 'Lecture à date : 1er janvier 2026 → version 2 ; 31 décembre 2025 → version 1',
  $q$SELECT a.version_no || '/' || b.version_no || '/' || a.status || '/' || a.has_temporal_uncertainty FROM core.mu_version_at('d1000002-0000-0000-0000-000000000004', '2026-01-01') a, core.mu_version_at('d1000002-0000-0000-0000-000000000004', '2025-12-31') b$q$, '2/1/MATCH/false');

SELECT th.expect_error('UV06a', 'valid_to = valid_from refusé', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000005', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', '2026-01-01', 'U05')$q$, '23514');
-- valid_to < valid_from : la colonne générée (daterange) échoue avant le CHECK (SQLSTATE 22000), refus dans les deux cas.
SELECT th.expect_error('UV06b', 'valid_to < valid_from refusé', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000005', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', '2025-01-01', 'U05')$q$, '22000');

SELECT th.d1_ver('d1000003-0000-0000-0000-000000000006', 'd1000002-0000-0000-0000-000000000006', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', '2030-01-01', 'U06') \g /dev/null
SELECT th.expect_error('UV07a', 'Deux versions actives datées qui se chevauchent : refus (EXCLUDE)', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000006', 'd1000001-0000-0000-0000-000000000001', 2, 1, '2025-01-01', NULL, 'U06')$q$, '23P01');
SELECT th.expect_value('UV07b', 'Versions datées contiguës acceptées ([2020,2030) puis [2030,…))', $q$SELECT (th.d1_ver('d1000003-0000-0000-0000-000000000007', 'd1000002-0000-0000-0000-000000000006', 'd1000001-0000-0000-0000-000000000001', 2, 1, '2030-01-01', NULL, 'U06') IS NOT NULL)::text$q$, 'true');
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000008', 'd1000002-0000-0000-0000-000000000007', 'd1000001-0000-0000-0000-000000000001', 1, 1, NULL, NULL, 'U07') \g /dev/null
SELECT th.expect_value('UV07c', 'Deux versions à début non établi hors exclusion : acceptées', $q$SELECT (th.d1_ver('d1000003-0000-0000-0000-000000000009', 'd1000002-0000-0000-0000-000000000007', 'd1000001-0000-0000-0000-000000000001', 2, 1, NULL, NULL, 'U07') IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV07d', 'Deux versions non évaluables signalées (MULTIPLE_UNDATED_ACTIVE)', $q$SELECT count(*)::text FROM core.mu_temporal_issues WHERE management_unit_id = 'd1000002-0000-0000-0000-000000000007' AND issue_code = 'MULTIPLE_UNDATED_ACTIVE'$q$, '1');

SELECT th.d1_ver('d1000003-0000-0000-0000-000000000010', 'd1000002-0000-0000-0000-000000000009', 'd1000001-0000-0000-0000-000000000001', 1, 1, NULL, NULL, 'U09') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000011', 'd1000002-0000-0000-0000-000000000009', 'd1000001-0000-0000-0000-000000000001', 2, 1, '2026-01-01', NULL, 'U09') \g /dev/null
SELECT th.expect_value('UV08a', 'Version non évaluable + version datée : acceptées et signalées (UNDATED_WITH_DATED)', $q$SELECT count(*)::text FROM core.mu_temporal_issues WHERE management_unit_id = 'd1000002-0000-0000-0000-000000000009' AND issue_code = 'UNDATED_WITH_DATED'$q$, '1');
SELECT th.expect_value('UV08b', 'Lecture à date : version datée seulement', $q$SELECT status || '/' || version_no || '/' || (matching_version_ids = ARRAY['d1000003-0000-0000-0000-000000000011'::uuid]) FROM core.mu_version_at('d1000002-0000-0000-0000-000000000009', '2026-06-01')$q$, 'MATCH/2/true');
SELECT th.expect_value('UV58a', 'MATCH daté avec version non évaluable coexistante : incertitude exposée dans le résultat',
  $q$SELECT status || '/' || has_temporal_uncertainty || '/' || array_to_string(temporal_warning_codes, ',') || '/' || (uncertain_version_ids = ARRAY['d1000003-0000-0000-0000-000000000010'::uuid]) FROM core.mu_version_at('d1000002-0000-0000-0000-000000000009', '2026-06-01')$q$,
  'MATCH/true/UNDATED_VERSION_COEXISTS/true');
SELECT th.expect_value('UV58b', 'MATCH sans version non évaluable : indicateur faux, aucun code, liste vide',
  $q$SELECT status || '/' || has_temporal_uncertainty || '/' || cardinality(temporal_warning_codes) || '/' || cardinality(uncertain_version_ids) FROM core.mu_version_at('d1000002-0000-0000-0000-000000000004', '2026-06-01')$q$, 'MATCH/false/0/0');
SELECT th.expect_value('UV58c', 'Aucune version enregistrée : NO_VERSION + NO_VERSION_RECORDED, sans incertitude',
  $q$SELECT status || '/' || has_temporal_uncertainty || '/' || array_to_string(temporal_warning_codes, ',') FROM core.mu_version_at('d1000002-0000-0000-0000-000000000070', '2026-06-01')$q$, 'NO_VERSION/false/NO_VERSION_RECORDED');
SELECT th.expect_value('UV58d', 'Date hors de toute version enregistrée : NO_VERSION sans code « aucune version »',
  $q$SELECT status || '/' || cardinality(temporal_warning_codes) FROM core.mu_version_at('d1000002-0000-0000-0000-000000000004', '2019-06-01')$q$, 'NO_VERSION/0');

SELECT th.expect_error('UV09a', 'valid_to_recorded_at fourni par le client : refusé',
  $q$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, valid_to, valid_to_recorded_at, code, basis)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000010', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', '2027-01-01', now(), 'U10', 'document')$q$, '42501');
SELECT th.expect_error('UV09b', 'superseded_at fourni par le client : refusé',
  $q$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, code, basis, superseded_at)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000010', 'd1000001-0000-0000-0000-000000000001', 1, 1, 'U10', 'document', now())$q$, '42501');

SELECT th.d1_ver('d1000003-0000-0000-0000-000000000012', 'd1000002-0000-0000-0000-000000000012', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', NULL, 'U12') \g /dev/null
SELECT th.expect_value('UV11a', 'Première clôture par la fonction dédiée acceptée', $q$SELECT 'ok:' || core.close_mu_version('d1000003-0000-0000-0000-000000000012', '2027-01-01', 'Fin (test)')::text$q$, 'ok:');
SELECT th.expect_value('UV11a2', 'Clôture : valid_to posé, valid_to_recorded_at = now()', $q$SELECT valid_to || '/' || (valid_to_recorded_at = now()) FROM core.management_unit_version WHERE id = 'd1000003-0000-0000-0000-000000000012'$q$, '2027-01-01/true');
SELECT th.expect_error('UV11b', 'Seconde clôture refusée', $q$SELECT core.close_mu_version('d1000003-0000-0000-0000-000000000012', '2028-01-01', 'Autre fin (test)')$q$, '23514');
SELECT th.expect_error('UV11c', 'Application : UPDATE du code refusé', $q$UPDATE core.management_unit_version SET code = 'X' WHERE id = 'd1000003-0000-0000-0000-000000000012'$q$, '42501');
SELECT th.expect_error('UV11d', 'Application : UPDATE de la parcelle refusé', $q$UPDATE core.management_unit_version SET forest_parcel_id = 'd1000001-0000-0000-0000-000000000002' WHERE id = 'd1000003-0000-0000-0000-000000000012'$q$, '42501');
SELECT th.expect_error('UV11e', 'Application : UPDATE de la surface refusé', $q$UPDATE core.management_unit_version SET area_declared_ha = 3 WHERE id = 'd1000003-0000-0000-0000-000000000012'$q$, '42501');
SELECT th.expect_error('UV11f', 'Application : UPDATE libre de valid_to refusé', $q$UPDATE core.management_unit_version SET valid_to = '2029-01-01' WHERE id = 'd1000003-0000-0000-0000-000000000012'$q$, '42501');
SELECT th.expect_error('UV11g', 'Application : DELETE refusé', $q$DELETE FROM core.management_unit_version WHERE id = 'd1000003-0000-0000-0000-000000000012'$q$, '42501');
SELECT th.expect_error('UV11h', 'Clôture sans motif refusée', $q$SELECT core.close_mu_version('d1000003-0000-0000-0000-000000000001', '2030-01-01', ' ')$q$, '23514');
SELECT th.expect_error('UV11i', 'Clôture avant le début refusée', $q$SELECT core.close_mu_version('d1000003-0000-0000-0000-000000000007', '2029-01-01', 'Fin (test)')$q$, '23514');

SELECT th.d1_ver('d1000003-0000-0000-0000-000000000013', 'd1000002-0000-0000-0000-000000000013', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', NULL, 'U13', p_area => 10) \g /dev/null
SELECT th.expect_error('UV12_noreason', 'Correction sans motif refusée', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000013', 'd1000001-0000-0000-0000-000000000001', 1, 2, '2026-01-01', NULL, 'U13', 'd1000003-0000-0000-0000-000000000013', 1, NULL, p_area => 12)$q$, '23514');
SELECT th.expect_value('UV12_ok', 'Correction motivée acceptée ; l''enregistrement corrigé est clos à l''instant de la correction',
  $q$SELECT (th.d1_ver('d1000003-0000-0000-0000-000000000014', 'd1000002-0000-0000-0000-000000000013', 'd1000001-0000-0000-0000-000000000001', 1, 2, '2026-01-01', NULL, 'U13', 'd1000003-0000-0000-0000-000000000013', 1, 'Surface mal saisie (test)', p_area => 12) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV12_closed', 'Enregistrement corrigé clos à l''instant d''enregistrement de la correction', $q$SELECT (superseded_at = now())::text FROM core.management_unit_version WHERE id = 'd1000003-0000-0000-0000-000000000013'$q$, 'true');
SELECT th.expect_value('UV12_active', 'Après correction : un seul enregistrement actif (r2), surface corrigée lue à date',
  $q$SELECT (SELECT string_agg(record_no::text, ',') FROM core.mu_version_active WHERE management_unit_id = 'd1000002-0000-0000-0000-000000000013') || '/' || (SELECT area_declared_ha::text FROM core.mu_version_at('d1000002-0000-0000-0000-000000000013', '2026-06-01'))$q$, '2/12.0000');
SELECT th.expect_value('UV12_audit', 'Audit : remplacement journalisé avec motif (app.change_reason)',
  $q$SELECT count(*)::text FROM audit.audit_event WHERE table_name = 'management_unit_version' AND row_id = 'd1000003-0000-0000-0000-000000000013' AND operation = 'UPDATE' AND reason LIKE 'Remplacé par % : Surface mal saisie (test)'$q$, '1');
SELECT th.expect_value('UV12c_chain', 'Chaîne 1 → 2 → 3 acceptée', $q$SELECT (th.d1_ver('d1000003-0000-0000-0000-000000000015', 'd1000002-0000-0000-0000-000000000013', 'd1000001-0000-0000-0000-000000000001', 1, 3, '2026-01-01', NULL, 'U13', 'd1000003-0000-0000-0000-000000000014', 2, 'Seconde correction (test)', p_area => 12.5) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_error('UV12c_branch', 'Seconde correction de r1 alors que r2 existe : refus', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000013', 'd1000001-0000-0000-0000-000000000001', 1, 2, '2026-01-01', NULL, 'U13', 'd1000003-0000-0000-0000-000000000013', 1, 'Branche (test)')$q$, '23514');

SELECT th.d1_ver('d1000003-0000-0000-0000-000000000016', 'd1000002-0000-0000-0000-000000000014', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', '2025-01-01', 'U14') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000017', 'd1000002-0000-0000-0000-000000000014', 'd1000001-0000-0000-0000-000000000001', 2, 1, '2025-01-01', NULL, 'U14') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000018', 'd1000002-0000-0000-0000-000000000014', 'd1000001-0000-0000-0000-000000000001', 2, 2, '2025-01-01', NULL, 'U14', 'd1000003-0000-0000-0000-000000000017', 1, 'Correction de l''état 2 (test)') \g /dev/null
SELECT th.expect_value('UV12a_sem', 'Sémantique : nouvel état = nouveau version_no, record_no 1 ; correction = même version_no, record_no + 1',
  $q$SELECT string_agg(version_no || '.' || record_no || CASE WHEN superseded_at IS NULL THEN '' ELSE '*' END, ',' ORDER BY version_no, record_no) FROM core.management_unit_version WHERE management_unit_id = 'd1000002-0000-0000-0000-000000000014'$q$, '1.1,2.1*,2.2');
SELECT th.expect_error('UV12b_vno', 'Correction qui change de version_no refusée (FK composite)', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000014', 'd1000001-0000-0000-0000-000000000001', 3, 3, '2025-01-01', NULL, 'U14', 'd1000003-0000-0000-0000-000000000018', 2, 'Changement d''état (test)')$q$, '23503');
SELECT th.expect_error('UV12b_skip', 'Correction record_no 1 → 3 refusée (FK composite : précédent déclaré r2 inexistant)', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000014', 'd1000001-0000-0000-0000-000000000001', 1, 3, '2020-01-01', '2025-01-01', 'U14', 'd1000003-0000-0000-0000-000000000016', 2, 'Saut (test)')$q$, '23503');
SELECT th.expect_error('UV12b_chk', 'Correction déclarant un précédent incohérent (record_no ≠ supersedes_record_no + 1) refusée', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000014', 'd1000001-0000-0000-0000-000000000001', 1, 3, '2020-01-01', '2025-01-01', 'U14', 'd1000003-0000-0000-0000-000000000016', 1, 'Saut (test)')$q$, '23514');
SELECT th.expect_error('UV12b_new', 'Nouvel état réutilisant un version_no existant refusé', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000014', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2030-01-01', NULL, 'U14')$q$, '23505');
SELECT th.expect_error('UV12b_r1sup', 'Enregistrement n° 1 avec supersession refusé', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000014', 'd1000001-0000-0000-0000-000000000001', 2, 1, '2025-01-01', NULL, 'U14', 'd1000003-0000-0000-0000-000000000018', 0, 'x')$q$, '23514');

SELECT th.expect_error('UV13a', 'Correction d''une version d''une autre UG refusée (FK composite)', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000015', 'd1000001-0000-0000-0000-000000000001', 1, 2, '2026-01-01', NULL, 'U15', 'd1000003-0000-0000-0000-000000000001', 1, 'Mauvaise UG (test)')$q$, '23503');
SELECT th.expect_error('UV13b', 'Correction d''une version d''une autre propriété refusée (FK composite)', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-0000000000a2', 'd1000001-0000-0000-0000-0000000000a2', 1, 2, '2026-01-01', NULL, 'UX', 'd1000003-0000-0000-0000-000000000001', 1, 'Autre propriété (test)')$q$, '23503');
SELECT th.expect_error('UV14a', 'Auto-supersession refusée', $q$SELECT th.d1_ver('d1000003-0000-0000-0000-000000000019', 'd1000002-0000-0000-0000-000000000016', 'd1000001-0000-0000-0000-000000000001', 1, 2, NULL, NULL, 'U16', 'd1000003-0000-0000-0000-000000000019', 1, 'Soi-même (test)')$q$, '23514');
SELECT th.expect_error('UV14b', 'Supersession d''un enregistrement déjà remplacé refusée', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000013', 'd1000001-0000-0000-0000-000000000001', 1, 2, '2026-01-01', NULL, 'U13', 'd1000003-0000-0000-0000-000000000013', 1, 'Déjà remplacé (test)')$q$, '23514');

SELECT th.d1_ver('d1000003-0000-0000-0000-000000000020', 'd1000002-0000-0000-0000-000000000016', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', '2026-01-01', 'U16') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000021', 'd1000002-0000-0000-0000-000000000016', 'd1000001-0000-0000-0000-000000000002', 2, 1, '2026-01-01', NULL, 'U16') \g /dev/null
SELECT th.d1_succ('d1000005-0000-0000-0000-000000000001', 'rectification', ARRAY['d1000003-0000-0000-0000-000000000020'::uuid], ARRAY['d1000003-0000-0000-0000-000000000021'::uuid], p_on => '2026-01-01') \g /dev/null
SELECT th.expect_value('UV15a', 'Parcelle par version : P1 puis P2, lue à date depuis la version (identité inchangée sur P1)',
  $q$SELECT (a.forest_parcel_id = 'd1000001-0000-0000-0000-000000000001') || '/' || (b.forest_parcel_id = 'd1000001-0000-0000-0000-000000000002') || '/' || (SELECT forest_parcel_id = 'd1000001-0000-0000-0000-000000000001' FROM core.management_unit WHERE id = 'd1000002-0000-0000-0000-000000000016')
     FROM core.mu_version_at('d1000002-0000-0000-0000-000000000016', '2025-01-01') a, core.mu_version_at('d1000002-0000-0000-0000-000000000016', '2027-01-01') b$q$, 'true/true/true');
SELECT th.expect_value('UV15b', 'Changement de parcelle avec rectification : non signalé', $q$SELECT count(*)::text FROM core.mu_temporal_issues WHERE management_unit_id = 'd1000002-0000-0000-0000-000000000016' AND issue_code = 'PARCEL_CHANGE_WITHOUT_RECTIFICATION'$q$, '0');
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000022', 'd1000002-0000-0000-0000-000000000017', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', '2026-01-01', 'U17') \g /dev/null
SELECT th.expect_value('UV16a', 'Changement de parcelle sans succession accepté', $q$SELECT (th.d1_ver('d1000003-0000-0000-0000-000000000023', 'd1000002-0000-0000-0000-000000000017', 'd1000001-0000-0000-0000-000000000002', 2, 1, '2026-01-01', NULL, 'U17') IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV16b', 'Changement de parcelle sans rectification signalé', $q$SELECT count(*)::text FROM core.mu_temporal_issues WHERE management_unit_id = 'd1000002-0000-0000-0000-000000000017' AND issue_code = 'PARCEL_CHANGE_WITHOUT_RECTIFICATION'$q$, '1');

SELECT th.d1_ver('d1000003-0000-0000-0000-000000000024', 'd1000002-0000-0000-0000-000000000018', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', NULL, 'U18', p_area => 4) \g /dev/null
SELECT th.expect_value('UV17a', 'État courant hérité modifiable (UPDATE core.management_unit : code, parcelle, surface)',
  $q$WITH u AS (UPDATE core.management_unit SET code = 'U18-modifié', forest_parcel_id = 'd1000001-0000-0000-0000-000000000002', area_declared_ha = 9 WHERE id = 'd1000002-0000-0000-0000-000000000018' RETURNING 1) SELECT count(*)::text FROM u$q$, '1');
SELECT th.expect_value('UV17b', 'Aucune version modifiée ; lecture temporelle inchangée',
  $q$SELECT v.code || '/' || (v.forest_parcel_id = 'd1000001-0000-0000-0000-000000000001') || '/' || v.area_declared_ha || '/' || a.code || '/' || (a.forest_parcel_id = 'd1000001-0000-0000-0000-000000000001')
     FROM core.management_unit_version v, core.mu_version_at('d1000002-0000-0000-0000-000000000018', current_date) a WHERE v.id = 'd1000003-0000-0000-0000-000000000024'$q$, 'U18/true/4.0000/U18/true');
SELECT th.expect_value('UV17c', 'Divergence visible dans mu_legacy_vs_version',
  $q$SELECT version_status || '/' || code_differs || '/' || forest_parcel_differs || '/' || area_declared_differs FROM core.mu_legacy_vs_version WHERE management_unit_id = 'd1000002-0000-0000-0000-000000000018'$q$, 'MATCH/true/true/true');
SELECT th.expect_error('UV18', 'Parcelle forestière d''une autre propriété refusée', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000019', 'd1000001-0000-0000-0000-0000000000a2', 1, 1, NULL, NULL, 'U19')$q$, '23503');
SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000020', 'd1000001-0000-0000-0000-000000000001', 3, 1, NULL, NULL, 'U20') \g /dev/null
SELECT th.expect_value('UV-T1', 'Écart de numérotation version_no signalé (VERSION_NO_GAP), jamais bloqué',
  $q$SELECT count(*)::text FROM core.mu_temporal_issues WHERE management_unit_id = 'd1000002-0000-0000-0000-000000000020' AND issue_code = 'VERSION_NO_GAP'$q$, '1');
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000025', 'd1000002-0000-0000-0000-000000000021', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', '2024-01-01', 'U21') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000026', 'd1000002-0000-0000-0000-000000000021', 'd1000001-0000-0000-0000-000000000001', 2, 1, '2025-01-01', NULL, 'U21') \g /dev/null
SELECT th.expect_value('UV-T2', 'Trou entre deux versions datées signalé (GAP), jamais bloqué', $q$SELECT string_agg(issue_code || ':' || detail, ',') FROM core.mu_temporal_issues WHERE management_unit_id = 'd1000002-0000-0000-0000-000000000021'$q$, 'GAP:2024-01-01 → 2025-01-01');
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000027', 'd1000002-0000-0000-0000-000000000023', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', NULL, 'U21') \g /dev/null
SELECT th.expect_value('UV-T3', 'Même code actif sur deux UG à la même date signalé (DUPLICATE_ACTIVE_CODE)', $q$SELECT count(*)::text FROM core.mu_temporal_issues WHERE issue_code = 'DUPLICATE_ACTIVE_CODE' AND 'd1000003-0000-0000-0000-000000000027' = ANY (version_ids)$q$, '2');
ROLLBACK;

-- Lecture « telle que connue à R » : le propriétaire peut fournir recorded_at (reconstruction historique) ;
-- l'application ne le peut pas (UV01c). La clôture est datée par la base (now()).
BEGIN;
SET LOCAL ROLE foret_owner;
SET CONSTRAINTS ALL IMMEDIATE;
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000028', 'd1000002-0000-0000-0000-000000000010', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', '2027-01-01', 'U10', p_recorded => '2026-03-01 00:00+00') \g /dev/null
SELECT th.expect_value('UV09c', 'Fin connue dès l''insertion : valid_to_recorded_at = recorded_at (posé par la base)', $q$SELECT (valid_to_recorded_at = recorded_at AND recorded_at = '2026-03-01 00:00+00')::text FROM core.management_unit_version WHERE id = 'd1000003-0000-0000-0000-000000000028'$q$, 'true');
SELECT th.expect_value('UV09d', 'Connue avant l''enregistrement : aucune version ; après : version, close à sa fin',
  $q$SELECT a.status || '/' || b.status || '/' || c.status FROM core.mu_version_at('d1000002-0000-0000-0000-000000000010', '2026-06-01', '2026-02-01 00:00+00') a,
       core.mu_version_at('d1000002-0000-0000-0000-000000000010', '2026-06-01', '2026-03-01 00:00+00') b, core.mu_version_at('d1000002-0000-0000-0000-000000000010', '2027-06-01', '2026-03-01 00:00+00') c$q$, 'NO_VERSION/MATCH/NO_VERSION');
SELECT th.expect_error('UV09e', 'recorded_at dans le futur refusé', $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000011', 'd1000001-0000-0000-0000-000000000001', 9, 1, NULL, NULL, 'U11', p_recorded => now() + interval '1 day')$q$, '23514');
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000029', 'd1000002-0000-0000-0000-000000000011', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', NULL, 'U11', p_recorded => '2026-01-10 00:00+00') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000030', 'd1000002-0000-0000-0000-000000000022', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', NULL, 'U22', p_recorded => '2026-01-10 00:00+00', p_area => 10) \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000031', 'd1000002-0000-0000-0000-000000000022', 'd1000001-0000-0000-0000-000000000001', 1, 2, '2026-01-01', NULL, 'U22', 'd1000003-0000-0000-0000-000000000030', 1, 'Surface corrigée (test)', p_recorded => '2026-02-10 00:00+00', p_area => 12) \g /dev/null
SELECT th.expect_value('UV12_known', 'Correction lue telle que connue avant / après : 10 puis 12 ; remplacement daté de la correction',
  $q$SELECT a.area_declared_ha || '/' || b.area_declared_ha || '/' || (SELECT superseded_at = '2026-02-10 00:00+00' FROM core.management_unit_version WHERE id = 'd1000003-0000-0000-0000-000000000030')
     FROM core.mu_version_at('d1000002-0000-0000-0000-000000000022', '2026-06-01', '2026-01-20 00:00+00') a, core.mu_version_at('d1000002-0000-0000-0000-000000000022', '2026-06-01', now()) b$q$, '10.0000/12.0000/true');
SELECT th.expect_error('UV11j', 'Propriétaire : UPDATE du code refusé (trigger de garde)', $q$UPDATE core.management_unit_version SET code = 'X' WHERE id = 'd1000003-0000-0000-0000-000000000029'$q$, '42501');
SELECT th.expect_error('UV11k', 'Propriétaire : UPDATE direct de valid_to hors fonction de clôture refusé', $q$UPDATE core.management_unit_version SET valid_to = '2031-01-01', valid_to_recorded_at = now() WHERE id = 'd1000003-0000-0000-0000-000000000029'$q$, '42501');
SELECT th.expect_error('UV11l', 'Propriétaire : UPDATE de valid_to_recorded_at refusé', $q$UPDATE core.management_unit_version SET valid_to_recorded_at = '2026-02-01' WHERE id = 'd1000003-0000-0000-0000-000000000028'$q$, '42501');
SELECT th.expect_error('UV11m', 'Propriétaire : DELETE refusé', $q$DELETE FROM core.management_unit_version WHERE id = 'd1000003-0000-0000-0000-000000000029'$q$, '42501');
SELECT th.expect_error('UV11n', 'Propriétaire : réouverture d''un enregistrement remplacé refusée', $q$UPDATE core.management_unit_version SET superseded_at = NULL WHERE id = 'd1000003-0000-0000-0000-000000000030'$q$, '42501');
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT core.close_mu_version('d1000003-0000-0000-0000-000000000029', '2031-01-01', 'Subdivision 2031 (test)') \g /dev/null
SELECT th.expect_value('UV10a', 'Clôture tardive : valid_to_recorded_at = instant de la clôture', $q$SELECT (valid_to_recorded_at = now() AND valid_to_recorded_at > recorded_at)::text FROM core.management_unit_version WHERE id = 'd1000003-0000-0000-0000-000000000029'$q$, 'true');
SELECT th.expect_value('UV10b', 'Connue avant la clôture : version ouverte en 2031 ; connue après : close',
  $q$SELECT a.status || '/' || coalesce(a.valid_to::text, 'ouverte') || '/' || b.status FROM core.mu_version_at('d1000002-0000-0000-0000-000000000011', '2031-06-01', '2026-06-01 00:00+00') a, core.mu_version_at('d1000002-0000-0000-0000-000000000011', '2031-06-01') b$q$, 'MATCH/ouverte/NO_VERSION');
SELECT th.expect_value('UV10c', 'Audit : clôture journalisée avec motif (app.change_reason)',
  $q$SELECT count(*)::text FROM audit.audit_event WHERE table_name = 'management_unit_version' AND row_id = 'd1000003-0000-0000-0000-000000000029' AND operation = 'UPDATE' AND reason = 'Clôture (fin 2031-01-01) : Subdivision 2031 (test)'$q$, '1');
SELECT th.expect_value('UV10d', 'Le motif ne reste pas posé après la clôture', $q$SELECT coalesce(nullif(current_setting('app.change_reason', true), ''), 'vide')$q$, 'vide');
ROLLBACK;

-- EXCLUDE différé : correction d'une version datée dans une transaction ordinaire (contraintes différées),
-- vérifiée explicitement avant la fin de la transaction.
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000032', 'd1000002-0000-0000-0000-000000000008', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', NULL, 'U08') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000033', 'd1000002-0000-0000-0000-000000000008', 'd1000001-0000-0000-0000-000000000001', 1, 2, '2019-01-01', NULL, 'U08', 'd1000003-0000-0000-0000-000000000032', 1, 'Début corrigé (test)') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;
SELECT th.expect_value('UV07e', 'EXCLUDE différé : correction d''une version datée acceptée en fin de transaction', $q$SELECT count(*)::text FROM core.mu_version_active WHERE management_unit_id = 'd1000002-0000-0000-0000-000000000008'$q$, '1');
ROLLBACK;

------------------------------------------------------------------------------
-- Successions (UV20–UV37) : une version W<n> (v1 r1, début non établi) par UG U<n>, n = 23…79 ;
-- chaque contrôle de cardinalité utilise des états qui lui sont propres (aucun refus « par accident »)
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;
SELECT count(th.d1_ver(('d1000004-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid, ('d1000002-0000-0000-0000-0000000000' || lpad(n::text, 2, '0'))::uuid,
                       'd1000001-0000-0000-0000-000000000001', 1, 1, NULL, NULL, 'U' || lpad(n::text, 2, '0')))
  FROM generate_series(23, 79) n \g /dev/null

SELECT th.expect_value('UV20', 'Subdivision 1 → 2 acceptée', $q$SELECT (th.d1_succ('d1000005-0000-0000-0000-000000000002', 'subdivision', ARRAY['d1000004-0000-0000-0000-000000000023'::uuid], ARRAY['d1000004-0000-0000-0000-000000000024', 'd1000004-0000-0000-0000-000000000025']::uuid[]) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_error('UV21', 'Subdivision 1 → 1 refusée', $q$SELECT th.d1_succ(gen_random_uuid(), 'subdivision', ARRAY['d1000004-0000-0000-0000-000000000026'::uuid], ARRAY['d1000004-0000-0000-0000-000000000027'::uuid])$q$, '23514');
SELECT th.expect_value('UV22', 'Fusion 2 → 1 acceptée', $q$SELECT (th.d1_succ('d1000005-0000-0000-0000-000000000003', 'merge', ARRAY['d1000004-0000-0000-0000-000000000026', 'd1000004-0000-0000-0000-000000000027']::uuid[], ARRAY['d1000004-0000-0000-0000-000000000028'::uuid]) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV23', 'Rectification 1 → 1 acceptée', $q$SELECT (th.d1_succ('d1000005-0000-0000-0000-000000000004', 'rectification', ARRAY['d1000004-0000-0000-0000-000000000029'::uuid], ARRAY['d1000004-0000-0000-0000-000000000030'::uuid]) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV24', 'Recomposition 2 → 2 acceptée', $q$SELECT (th.d1_succ('d1000005-0000-0000-0000-000000000005', 'recomposition', ARRAY['d1000004-0000-0000-0000-000000000031', 'd1000004-0000-0000-0000-000000000032']::uuid[], ARRAY['d1000004-0000-0000-0000-000000000033', 'd1000004-0000-0000-0000-000000000034']::uuid[]) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV25', 'Recomposition 2 → 3 acceptée', $q$SELECT (th.d1_succ('d1000005-0000-0000-0000-000000000006', 'recomposition', ARRAY['d1000004-0000-0000-0000-000000000035', 'd1000004-0000-0000-0000-000000000036']::uuid[], ARRAY['d1000004-0000-0000-0000-000000000037', 'd1000004-0000-0000-0000-000000000038', 'd1000004-0000-0000-0000-000000000039']::uuid[]) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_error('UV26a', 'Recomposition 1 → 2 refusée (relève de la subdivision)', $q$SELECT th.d1_succ(gen_random_uuid(), 'recomposition', ARRAY['d1000004-0000-0000-0000-000000000040'::uuid], ARRAY['d1000004-0000-0000-0000-000000000041', 'd1000004-0000-0000-0000-000000000042']::uuid[])$q$, '23514');
SELECT th.expect_error('UV26b', 'Recomposition 2 → 1 refusée (relève de la fusion)', $q$SELECT th.d1_succ(gen_random_uuid(), 'recomposition', ARRAY['d1000004-0000-0000-0000-000000000070', 'd1000004-0000-0000-0000-000000000071']::uuid[], ARRAY['d1000004-0000-0000-0000-000000000072'::uuid])$q$, '23514');
SELECT th.expect_error('UV26c', 'Fusion 1 → 1 refusée', $q$SELECT th.d1_succ(gen_random_uuid(), 'merge', ARRAY['d1000004-0000-0000-0000-000000000073'::uuid], ARRAY['d1000004-0000-0000-0000-000000000074'::uuid])$q$, '23514');
SELECT th.expect_error('UV26d', 'Rectification 1 → 2 refusée', $q$SELECT th.d1_succ(gen_random_uuid(), 'rectification', ARRAY['d1000004-0000-0000-0000-000000000075'::uuid], ARRAY['d1000004-0000-0000-0000-000000000076', 'd1000004-0000-0000-0000-000000000077']::uuid[])$q$, '23514');
SELECT th.expect_error('UV27a', 'Type « other » refusé', $q$SELECT th.d1_succ(gen_random_uuid(), 'other', ARRAY['d1000004-0000-0000-0000-000000000078'::uuid], ARRAY['d1000004-0000-0000-0000-000000000079'::uuid])$q$, '23514');
SELECT th.expect_error('UV27b', 'Type inconnu refusé', $q$SELECT th.d1_succ(gen_random_uuid(), 'division', ARRAY['d1000004-0000-0000-0000-000000000078'::uuid], ARRAY['d1000004-0000-0000-0000-000000000079', 'd1000004-0000-0000-0000-000000000077']::uuid[])$q$, '23514');
SELECT th.expect_error('UV28a', 'Source = cible (même enregistrement) refusée', $q$SELECT th.d1_succ(gen_random_uuid(), 'rectification', ARRAY['d1000004-0000-0000-0000-000000000040'::uuid], ARRAY['d1000004-0000-0000-0000-000000000040'::uuid])$q$, '23505');
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000034', 'd1000002-0000-0000-0000-000000000041', 'd1000001-0000-0000-0000-000000000001', 2, 1, NULL, NULL, 'U41') \g /dev/null
SELECT th.expect_error('UV28b', 'Même enregistrement cité deux fois comme source refusé', $q$SELECT th.d1_succ(gen_random_uuid(), 'merge', ARRAY['d1000004-0000-0000-0000-000000000040', 'd1000004-0000-0000-0000-000000000040']::uuid[], ARRAY['d1000004-0000-0000-0000-000000000042'::uuid])$q$, '23505');
SELECT th.expect_value('UV28c', 'États différents d''une même UG : source v1, cible v2 (rectification) acceptée', $q$SELECT (th.d1_succ('d1000005-0000-0000-0000-000000000007', 'rectification', ARRAY['d1000004-0000-0000-0000-000000000041'::uuid], ARRAY['d1000003-0000-0000-0000-000000000034'::uuid]) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_error('UV28d', 'Succession sans justification refusée',
  $q$INSERT INTO core.management_unit_succession (organization_id, property_id, kind, justification, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'merge', ' ', 'document')$q$, '23514');

SELECT th.expect_value('UV29a', 'Plusieurs motifs : code libre, code inédit, texte seul',
  $q$WITH i AS (INSERT INTO core.management_unit_succession_reason (organization_id, property_id, succession_id, reason_code, reason_text) VALUES
       ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000005-0000-0000-0000-000000000002', 'limite_reprise', NULL), ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000005-0000-0000-0000-000000000002', 'code_inedit_d1b', 'Précision'), ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000005-0000-0000-0000-000000000002', NULL, 'Texte seul (test)') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '3');
SELECT th.expect_error('UV29b', 'Motif vide (ni code ni texte) refusé', $q$INSERT INTO core.management_unit_succession_reason (organization_id, property_id, succession_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000005-0000-0000-0000-000000000002')$q$, '23514');
SELECT th.expect_error('UV29c', 'Texte de motif blanc refusé', $q$INSERT INTO core.management_unit_succession_reason (organization_id, property_id, succession_id, reason_text) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000005-0000-0000-0000-000000000002', '   ')$q$, '23514');
SELECT th.expect_error('UV29d', 'Code de motif non normalisé refusé', $q$INSERT INTO core.management_unit_succession_reason (organization_id, property_id, succession_id, reason_code) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000005-0000-0000-0000-000000000002', 'Limite Reprise')$q$, '23514');
SELECT th.expect_error('UV29e', 'Motif immuable', $q$UPDATE core.management_unit_succession_reason SET reason_text = 'x' WHERE succession_id = 'd1000005-0000-0000-0000-000000000002'$q$, '42501');

SELECT th.d1_succ('d1000005-0000-0000-0000-0000000000a2', 'rectification', ARRAY['d1000003-0000-0000-0000-0000000000a2'::uuid], ARRAY[th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-0000000000a2', 'd1000001-0000-0000-0000-0000000000a2', 2, 1, NULL, NULL, 'UX')]) \g /dev/null
SELECT th.expect_error('UV30', 'Correction d''une succession d''une autre propriété refusée (FK composite)',
  $q$SELECT th.d1_succ(gen_random_uuid(), 'rectification', ARRAY['d1000004-0000-0000-0000-000000000043'::uuid], ARRAY['d1000004-0000-0000-0000-000000000044'::uuid], 'd1000005-0000-0000-0000-0000000000a2', 'Autre propriété (test)')$q$, '23503');
SELECT th.expect_error('UV30b', 'Lien vers une version d''une autre propriété refusé (FK composite)',
  $q$INSERT INTO core.management_unit_succession_link (organization_id, property_id, succession_id, management_unit_version_id, role) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000005-0000-0000-0000-000000000002', 'd1000003-0000-0000-0000-0000000000a2', 'target')$q$, '23503');

SELECT th.d1_ver('d1000003-0000-0000-0000-000000000035', 'd1000002-0000-0000-0000-000000000045', 'd1000001-0000-0000-0000-000000000001', 2, 1, '2020-01-01', NULL, 'U45', p_area => 7) \g /dev/null
SELECT md5((to_jsonb(v) - 'valid_to' - 'valid_to_recorded_at' - 'validity')::text) AS h31 FROM core.management_unit_version v WHERE id = 'd1000003-0000-0000-0000-000000000035' \gset
SELECT core.close_mu_version('d1000003-0000-0000-0000-000000000035', '2031-01-01', 'Subdivision (test)') \g /dev/null
SELECT th.d1_succ('d1000005-0000-0000-0000-000000000008', 'subdivision', ARRAY['d1000003-0000-0000-0000-000000000035'::uuid], ARRAY['d1000004-0000-0000-0000-000000000046', 'd1000004-0000-0000-0000-000000000047']::uuid[], p_on => '2031-01-01') \g /dev/null
SELECT th.expect_value('UV31', 'Historique intact après subdivision : version source inchangée hors valid_to / valid_to_recorded_at',
  $q$SELECT md5((to_jsonb(v) - 'valid_to' - 'valid_to_recorded_at' - 'validity')::text) || '/' || v.valid_to FROM core.management_unit_version v WHERE id = 'd1000003-0000-0000-0000-000000000035'$q$, :'h31' || '/2031-01-01');

SELECT th.d1_succ('d1000005-0000-0000-0000-000000000009', 'subdivision', ARRAY['d1000004-0000-0000-0000-000000000048'::uuid], ARRAY['d1000004-0000-0000-0000-000000000049', 'd1000004-0000-0000-0000-000000000050']::uuid[]) \g /dev/null
SELECT th.d1_succ('d1000005-0000-0000-0000-000000000010', 'recomposition', ARRAY['d1000004-0000-0000-0000-000000000049', 'd1000004-0000-0000-0000-000000000050']::uuid[], ARRAY['d1000004-0000-0000-0000-000000000051', 'd1000004-0000-0000-0000-000000000052', 'd1000004-0000-0000-0000-000000000053']::uuid[]) \g /dev/null
SELECT th.expect_value('UV32a', 'Lignage : successeurs de U48 v1 (profondeur : états distincts)',
  $q$SELECT string_agg(d || ':' || n, ',' ORDER BY d) FROM (SELECT depth AS d, count(DISTINCT (to_management_unit_id, to_version_no)) AS n FROM core.mu_version_lineage('d1000004-0000-0000-0000-000000000048', 'successors') GROUP BY depth) t$q$, '1:2,2:3');
SELECT th.expect_value('UV32b', 'Lignage : prédécesseurs de U51 v1',
  $q$SELECT string_agg(d || ':' || n, ',' ORDER BY d) FROM (SELECT depth AS d, count(DISTINCT (to_management_unit_id, to_version_no)) AS n FROM core.mu_version_lineage('d1000004-0000-0000-0000-000000000051', 'predecessors') GROUP BY depth) t$q$, '1:2,2:1');
SELECT th.expect_error('UV32c', 'Lignage : direction inconnue refusée', $q$SELECT count(*) FROM core.mu_version_lineage('d1000004-0000-0000-0000-000000000051', 'sideways')$q$, '22023');

SELECT th.d1_succ('d1000005-0000-0000-0000-000000000011', 'subdivision', ARRAY['d1000004-0000-0000-0000-000000000054'::uuid], ARRAY['d1000004-0000-0000-0000-000000000055', 'd1000004-0000-0000-0000-000000000056']::uuid[]) \g /dev/null
SELECT th.expect_error('UV33', 'État source de deux successions actives (subdivision + rectification) refusé',
  $q$SELECT th.d1_succ(gen_random_uuid(), 'rectification', ARRAY['d1000004-0000-0000-0000-000000000054'::uuid], ARRAY['d1000004-0000-0000-0000-000000000057'::uuid])$q$, '23514');
SELECT th.d1_succ('d1000005-0000-0000-0000-000000000012', 'rectification', ARRAY['d1000004-0000-0000-0000-000000000058'::uuid], ARRAY['d1000004-0000-0000-0000-000000000059'::uuid]) \g /dev/null
SELECT th.expect_error('UV34', 'État cible de deux successions actives refusé',
  $q$SELECT th.d1_succ(gen_random_uuid(), 'rectification', ARRAY['d1000004-0000-0000-0000-000000000060'::uuid], ARRAY['d1000004-0000-0000-0000-000000000059'::uuid])$q$, '23514');
SELECT th.d1_succ('d1000005-0000-0000-0000-000000000013', 'subdivision', ARRAY['d1000004-0000-0000-0000-000000000061'::uuid], ARRAY['d1000004-0000-0000-0000-000000000062', 'd1000004-0000-0000-0000-000000000063']::uuid[]) \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000036', 'd1000002-0000-0000-0000-000000000061', 'd1000001-0000-0000-0000-000000000001', 1, 2, NULL, NULL, 'U61', 'd1000004-0000-0000-0000-000000000061', 1, 'Correction de l''état source (test)') \g /dev/null
SELECT th.expect_error('UV35', 'Règle non contournable par une correction : r2 du même état source d''une seconde succession refusé',
  $q$SELECT th.d1_succ(gen_random_uuid(), 'rectification', ARRAY['d1000003-0000-0000-0000-000000000036'::uuid], ARRAY['d1000004-0000-0000-0000-000000000064'::uuid])$q$, '23514');
SELECT th.expect_error('UV35b', 'Lien vers un enregistrement de version remplacé refusé', $q$SELECT th.d1_succ(gen_random_uuid(), 'rectification', ARRAY['d1000004-0000-0000-0000-000000000061'::uuid], ARRAY['d1000004-0000-0000-0000-000000000064'::uuid])$q$, '23514');

SELECT th.expect_value('UV36', 'Cible puis source : U47 v1 issu de U45 (UV31), puis U47 v1 → U65 + U66',
  $q$SELECT (th.d1_succ('d1000005-0000-0000-0000-000000000014', 'subdivision', ARRAY['d1000004-0000-0000-0000-000000000047'::uuid], ARRAY['d1000004-0000-0000-0000-000000000065', 'd1000004-0000-0000-0000-000000000066']::uuid[]) IS NOT NULL)::text$q$, 'true');

SELECT th.d1_succ('d1000005-0000-0000-0000-000000000015', 'rectification', ARRAY['d1000004-0000-0000-0000-000000000067'::uuid], ARRAY['d1000004-0000-0000-0000-000000000068'::uuid]) \g /dev/null
SELECT th.expect_value('UV37a', 'Succession remplacée puis nouvelle succession cohérente sur le même état : acceptée',
  $q$SELECT (th.d1_succ('d1000005-0000-0000-0000-000000000016', 'rectification', ARRAY['d1000004-0000-0000-0000-000000000067'::uuid], ARRAY['d1000004-0000-0000-0000-000000000069'::uuid], 'd1000005-0000-0000-0000-000000000015', 'Cible corrigée (test)') IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV37b', 'Succession remplacée close, ses liens conservés intacts',
  $q$SELECT (s.superseded_at IS NOT NULL) || '/' || (SELECT count(*) FROM core.management_unit_succession_link l WHERE l.succession_id = s.id) FROM core.management_unit_succession s WHERE s.id = 'd1000005-0000-0000-0000-000000000015'$q$, 'true/2');
SELECT th.expect_error('UV37c', 'Lien ajouté à une succession remplacée refusé',
  $q$INSERT INTO core.management_unit_succession_link (organization_id, property_id, succession_id, management_unit_version_id, role) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000005-0000-0000-0000-000000000015', 'd1000004-0000-0000-0000-000000000065', 'target')$q$, '23514');
SELECT th.expect_error('UV37d', 'Seconde correction de la même succession refusée',
  $q$SELECT th.d1_succ(gen_random_uuid(), 'rectification', ARRAY['d1000004-0000-0000-0000-000000000067'::uuid], ARRAY['d1000004-0000-0000-0000-000000000068'::uuid], 'd1000005-0000-0000-0000-000000000015', 'Branche (test)')$q$, '23505');
SELECT th.expect_error('UV37e', 'Succession : UPDATE refusé (application)', $q$UPDATE core.management_unit_succession SET kind = 'merge' WHERE id = 'd1000005-0000-0000-0000-000000000016'$q$, '42501');
SELECT th.expect_error('UV37f', 'Lien de succession : DELETE refusé (application)', $q$DELETE FROM core.management_unit_succession_link WHERE succession_id = 'd1000005-0000-0000-0000-000000000016'$q$, '42501');
SELECT th.expect_value('UV37g', 'Audit : remplacement de succession journalisé avec motif',
  $q$SELECT count(*)::text FROM audit.audit_event WHERE table_name = 'management_unit_succession' AND row_id = 'd1000005-0000-0000-0000-000000000015' AND operation = 'UPDATE' AND reason LIKE 'Remplacée par % : Cible corrigée (test)'$q$, '1');
SET LOCAL ROLE foret_owner;
SELECT th.expect_error('UV37h', 'Propriétaire : UPDATE d''une succession refusé (trigger de garde)', $q$UPDATE core.management_unit_succession SET justification = 'x' WHERE id = 'd1000005-0000-0000-0000-000000000016'$q$, '42501');
SELECT th.expect_error('UV37i', 'Propriétaire : DELETE d''une succession refusé', $q$DELETE FROM core.management_unit_succession WHERE id = 'd1000005-0000-0000-0000-000000000016'$q$, '42501');
SELECT th.expect_error('UV37j', 'Propriétaire : UPDATE d''un lien refusé', $q$UPDATE core.management_unit_succession_link SET role = 'source' WHERE succession_id = 'd1000005-0000-0000-0000-000000000016'$q$, '42501');
SELECT th.expect_error('UV37k', 'Propriétaire : DELETE d''un motif refusé', $q$DELETE FROM core.management_unit_succession_reason WHERE succession_id = 'd1000005-0000-0000-0000-000000000002'$q$, '42501');
ROLLBACK;

-- Remplacement d'une succession dans une transaction ultérieure (contraintes différées jusqu'à la fin) ;
-- la règle par état est vérifiée à la validation (COMMIT simulé par SET CONSTRAINTS ALL IMMEDIATE).
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000037', 'd1000002-0000-0000-0000-000000000070', 'd1000001-0000-0000-0000-000000000001', 1, 1, NULL, NULL, 'U70') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000038', 'd1000002-0000-0000-0000-000000000071', 'd1000001-0000-0000-0000-000000000001', 1, 1, NULL, NULL, 'U71') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000039', 'd1000002-0000-0000-0000-000000000072', 'd1000001-0000-0000-0000-000000000001', 1, 1, NULL, NULL, 'U72') \g /dev/null
INSERT INTO core.management_unit_succession (id, organization_id, property_id, kind, justification, basis) VALUES ('d1000005-0000-0000-0000-000000000017', '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'rectification', 'Première lecture (test)', 'document');
INSERT INTO core.management_unit_succession_link (organization_id, property_id, succession_id, management_unit_version_id, role) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000005-0000-0000-0000-000000000017', 'd1000003-0000-0000-0000-000000000037', 'source'), ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000005-0000-0000-0000-000000000017', 'd1000003-0000-0000-0000-000000000038', 'target');
SET CONSTRAINTS ALL IMMEDIATE;
SET CONSTRAINTS ALL DEFERRED;
INSERT INTO core.management_unit_succession (id, organization_id, property_id, kind, justification, basis, supersedes_succession_id, supersede_reason)
  VALUES ('d1000005-0000-0000-0000-000000000018', '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'rectification', 'Seconde lecture (test)', 'document', 'd1000005-0000-0000-0000-000000000017', 'Cible corrigée (test)');
INSERT INTO core.management_unit_succession_link (organization_id, property_id, succession_id, management_unit_version_id, role) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000005-0000-0000-0000-000000000018', 'd1000003-0000-0000-0000-000000000037', 'source'), ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000005-0000-0000-0000-000000000018', 'd1000003-0000-0000-0000-000000000039', 'target');
SET CONSTRAINTS ALL IMMEDIATE;
SELECT th.expect_value('UV37l', 'Correction ultérieure, instructions séparées, contraintes différées : acceptée en fin de transaction',
  $q$SELECT string_agg(s.id::text || ':' || (s.superseded_at IS NULL), ',' ORDER BY s.recorded_at, s.id) FROM core.management_unit_succession s WHERE s.id IN ('d1000005-0000-0000-0000-000000000017', 'd1000005-0000-0000-0000-000000000018')$q$,
  'd1000005-0000-0000-0000-000000000017:false,d1000005-0000-0000-0000-000000000018:true');
ROLLBACK;
------------------------------------------------------------------------------
-- Visites terrain (UV40–UV44)
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;
SELECT th.expect_value('UV40', 'Visite (identité) + révision 1 incomplète (sans date, auteur, lieu) acceptée',
  $q$SELECT (th.d1_visit('d1000006-0000-0000-0000-000000000001', 'd1000000-0000-0000-0000-0000000000a1') IS NOT NULL) || '/' || (th.d1_rev('d1000007-0000-0000-0000-000000000001', 'd1000006-0000-0000-0000-000000000001', 1) IS NOT NULL)$q$, 'true/true');
SELECT th.expect_value('UV40b', 'Identité de visite : auteur et date imposés', $q$SELECT (created_by = '00000000-0000-0000-0000-0000000000a2' AND created_at = now())::text FROM core.field_visit WHERE id = 'd1000006-0000-0000-0000-000000000001'$q$, 'true');
SELECT th.expect_value('UV40c', 'Audit : création de visite et de révision journalisées (auteur alice)',
  $q$SELECT count(*)::text FROM audit.audit_event WHERE operation = 'INSERT' AND actor_user_id = '00000000-0000-0000-0000-0000000000a2' AND ((table_name = 'field_visit' AND row_id = 'd1000006-0000-0000-0000-000000000001') OR (table_name = 'field_visit_revision' AND row_id = 'd1000007-0000-0000-0000-000000000001'))$q$, '2');
SELECT th.expect_error('UV41_noreason', 'Révision 2 sans motif refusée', $q$SELECT th.d1_rev(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000001', 2, 'd1000007-0000-0000-0000-000000000001', 1, NULL)$q$, '23514');
SELECT th.expect_value('UV41_ok', 'Révision 2 remplaçant la 1, motivée : acceptée', $q$SELECT (th.d1_rev('d1000007-0000-0000-0000-000000000002', 'd1000006-0000-0000-0000-000000000001', 2, 'd1000007-0000-0000-0000-000000000001', 1, 'Date relue (test)', '2026-05-12') IS NOT NULL)::text$q$, 'true');
SELECT th.expect_error('UV41_nosup', 'Révision 2 sans supersession refusée', $q$SELECT th.d1_rev(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000001', 2)$q$, '23514');
SELECT th.d1_visit('d1000006-0000-0000-0000-000000000002', 'd1000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.d1_rev('d1000007-0000-0000-0000-000000000003', 'd1000006-0000-0000-0000-000000000002', 1) \g /dev/null
SELECT th.d1_visit('d1000006-0000-0000-0000-000000000003', 'd1000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.d1_rev('d1000007-0000-0000-0000-000000000004', 'd1000006-0000-0000-0000-000000000003', 1) \g /dev/null
SELECT th.expect_error('UV41_othervisit', 'Supersession d''une révision d''une autre visite refusée (FK composite)', $q$SELECT th.d1_rev(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000003', 2, 'd1000007-0000-0000-0000-000000000003', 1, 'Mauvaise visite (test)')$q$, '23503');
SELECT th.expect_error('UV41a_skip', 'Révision 1 → 3 directement refusée (CHECK n + 1)', $q$SELECT th.d1_rev(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000002', 3, 'd1000007-0000-0000-0000-000000000003', 1, 'Saut (test)')$q$, '23514');
SELECT th.expect_error('UV41a_fk', 'Révision 3 déclarant un précédent r2 inexistant refusée (FK composite)', $q$SELECT th.d1_rev(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000002', 3, 'd1000007-0000-0000-0000-000000000003', 2, 'Saut (test)')$q$, '23503');
SELECT th.expect_value('UV41b_chain', 'Chaîne 1 → 2 → 3 acceptée ; révision active = 3',
  $q$SELECT (th.d1_rev('d1000007-0000-0000-0000-000000000005', 'd1000006-0000-0000-0000-000000000001', 3, 'd1000007-0000-0000-0000-000000000002', 2, 'Lieu relu (test)', '2026-05-12', NULL, 'Parcelle 4 telle qu''écrite') IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV41b_active', 'Révision active unique (3), révisions 1 et 2 conservées',
  $q$SELECT (SELECT string_agg(revision_no::text, ',') FROM core.field_visit_active_revision WHERE visit_id = 'd1000006-0000-0000-0000-000000000001') || '/' || (SELECT count(*) FROM core.field_visit_revision WHERE visit_id = 'd1000006-0000-0000-0000-000000000001')$q$, '3/3');
SELECT th.expect_error('UV41b_branch', 'Seconde révision remplaçant la 1 alors que la 2 existe refusée', $q$SELECT th.d1_rev(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000001', 2, 'd1000007-0000-0000-0000-000000000001', 1, 'Branche (test)')$q$, '23505');
SELECT th.expect_error('UV42a', 'Application : UPDATE d''une visite refusé', $q$UPDATE core.field_visit SET created_at = now() WHERE id = 'd1000006-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('UV42b', 'Application : DELETE d''une révision refusé', $q$DELETE FROM core.field_visit_revision WHERE id = 'd1000007-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('UV43a', 'Position connue sans source ni méthode refusée',
  $q$INSERT INTO core.field_visit_revision (organization_id, property_id, visit_id, revision_no, position_status) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000006-0000-0000-0000-000000000002', 2, 'measured')$q$, '23514');
SELECT th.expect_error('UV43b', 'Position connue sans géométrie refusée',
  $q$INSERT INTO core.field_visit_revision (organization_id, property_id, visit_id, revision_no, supersedes_revision_id, supersedes_revision_no, revision_reason, position_status, position_source, position_method) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000006-0000-0000-0000-000000000002', 2, 'd1000007-0000-0000-0000-000000000003', 1, 'GPS (test)', 'measured', 'gps', 'gnss')$q$, '23514');
SELECT th.d1_visit('d1000006-0000-0000-0000-000000000004', 'd1000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('UV44a', 'observer_as_written absent ou présent : les deux acceptés',
  $q$SELECT (th.d1_rev('d1000007-0000-0000-0000-000000000006', 'd1000006-0000-0000-0000-000000000004', 1, p_observer => 'J. D. (tel qu''écrit)') IS NOT NULL) || '/' || (SELECT count(*) FROM core.field_visit_revision WHERE visit_id = 'd1000006-0000-0000-0000-000000000001' AND observer_as_written IS NULL)$q$, 'true/3');
SELECT th.expect_error('UV44b', 'Observateur désigné hors de l''organisation refusé',
  $q$INSERT INTO core.field_visit_revision (organization_id, property_id, visit_id, revision_no, observer_user_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000006-0000-0000-0000-000000000002', 9, '00000000-0000-0000-0000-0000000000b2')$q$, '23514');
SELECT th.expect_error('UV44c', 'Canal de saisie hors liste refusé',
  $q$INSERT INTO core.field_visit_revision (organization_id, property_id, visit_id, revision_no, capture_channel) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000006-0000-0000-0000-000000000002', 9, 'fax')$q$, '23514');
SELECT th.expect_error('UV44d', 'Révision d''une visite d''une autre propriété refusée (FK composite)',
  $q$INSERT INTO core.field_visit_revision (organization_id, property_id, visit_id, revision_no, supersedes_revision_id, supersedes_revision_no, revision_reason) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a2', 'd1000006-0000-0000-0000-000000000004', 2, 'd1000007-0000-0000-0000-000000000006', 1, 'Autre propriété (test)')$q$, '23503');
SET LOCAL ROLE foret_owner;
SELECT th.expect_error('UV42c', 'Propriétaire : UPDATE d''une révision refusé (immuable)', $q$UPDATE core.field_visit_revision SET note = 'x' WHERE id = 'd1000007-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('UV42d', 'Propriétaire : DELETE d''une visite refusé (immuable)', $q$DELETE FROM core.field_visit WHERE id = 'd1000006-0000-0000-0000-000000000004'$q$, '42501');
ROLLBACK;

------------------------------------------------------------------------------
-- Rattachements de visites (UV45–UV51, UV54–UV55)
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000040', 'd1000002-0000-0000-0000-000000000073', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', NULL, 'U73') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000041', 'd1000002-0000-0000-0000-000000000074', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', NULL, 'U74') \g /dev/null
SELECT th.d1_visit('d1000006-0000-0000-0000-000000000005', 'd1000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.d1_rev('d1000007-0000-0000-0000-000000000007', 'd1000006-0000-0000-0000-000000000005', 1, p_on => '2026-05-12', p_place => 'Parcelle 4 (tel qu''écrit)') \g /dev/null
SELECT th.expect_value('UV45a', 'Visite : rattachement unknown (0 cible)', $q$SELECT (th.d1_group('d1000008-0000-0000-0000-000000000001', 'd1000006-0000-0000-0000-000000000005', NULL, 'unknown', 'observed_location', ARRAY[]::uuid[]) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV45b', 'Visite : rattachement candidate (1 cible)', $q$SELECT (th.d1_group('d1000008-0000-0000-0000-000000000002', 'd1000006-0000-0000-0000-000000000005', 'd1000007-0000-0000-0000-000000000007', 'candidate', 'observed_location', ARRAY['d1000003-0000-0000-0000-000000000040'::uuid]) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV45c', 'Visite : rattachement ambiguous (2 cibles)', $q$SELECT (th.d1_group('d1000008-0000-0000-0000-000000000003', 'd1000006-0000-0000-0000-000000000005', 'd1000007-0000-0000-0000-000000000007', 'ambiguous', 'observed_location', ARRAY['d1000003-0000-0000-0000-000000000040', 'd1000003-0000-0000-0000-000000000041']::uuid[]) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_error('UV45d', 'candidate sans cible refusé', $q$SELECT th.d1_group(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000005', NULL, 'candidate', 'observed_location', ARRAY[]::uuid[])$q$, '23514');
SELECT th.expect_error('UV45e', 'ambiguous à une cible refusé', $q$SELECT th.d1_group(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000005', NULL, 'ambiguous', 'observed_location', ARRAY['d1000003-0000-0000-0000-000000000040'::uuid])$q$, '23514');
SELECT th.expect_error('UV45f', 'unknown avec une cible refusé', $q$SELECT th.d1_group(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000005', NULL, 'unknown', 'observed_location', ARRAY['d1000003-0000-0000-0000-000000000040'::uuid])$q$, '23514');
SELECT th.expect_error('UV45g', 'Cible d''un autre niveau que management_unit_version refusée',
  $q$WITH g AS (INSERT INTO inv.assignment_group (id, organization_id, property_id, field_visit_id, level, status, basis) VALUES ('d1000008-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000006-0000-0000-0000-000000000005', 'management_unit_version', 'candidate', 'deduced') RETURNING id)
     INSERT INTO inv.assignment_target (organization_id, property_id, group_id, management_unit_id) SELECT '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', id, 'd1000002-0000-0000-0000-000000000073' FROM g$q$, '23514');
SELECT th.expect_value('UV45h', 'Visite : rattachement confirmed (1 cible, décision humaine)', $q$SELECT (th.d1_group('d1000008-0000-0000-0000-000000000005', 'd1000006-0000-0000-0000-000000000005', 'd1000007-0000-0000-0000-000000000007', 'confirmed', 'observed_location', ARRAY['d1000003-0000-0000-0000-000000000040'::uuid]) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV45i', 'Confirmation : hypothèses du même sujet, niveau et objet closes, jamais supprimées ; décision stampée',
  $q$SELECT string_agg(status || ':' || (superseded_at IS NULL), ',' ORDER BY status) || '/' || (SELECT (decided_by = '00000000-0000-0000-0000-0000000000a2')::text FROM inv.assignment_group WHERE id = 'd1000008-0000-0000-0000-000000000005')
     FROM inv.assignment_group WHERE field_visit_id = 'd1000006-0000-0000-0000-000000000005'$q$, 'ambiguous:false,candidate:false,confirmed:true,unknown:false/true');
SELECT th.expect_error('UV46a', 'confirmed sans décision humaine refusé', $q$SELECT th.d1_group(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000005', NULL, 'confirmed', 'analytic_projection', ARRAY['d1000003-0000-0000-0000-000000000041'::uuid], 'deduced')$q$, '23514');
SELECT th.expect_error('UV46b', 'confirmed dans un lot d''import refusé', $q$SELECT th.d1_group(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000005', NULL, 'confirmed', 'analytic_projection', ARRAY['d1000003-0000-0000-0000-000000000041'::uuid], NULL, '44000001-0000-0000-0000-000000000001')$q$, '23514');
SELECT th.expect_error('UV46c', 'purpose hors liste refusé', $q$SELECT th.d1_group(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000005', NULL, 'candidate', 'other', ARRAY['d1000003-0000-0000-0000-000000000041'::uuid])$q$, '23514');

SELECT th.d1_visit('d1000006-0000-0000-0000-000000000006', 'd1000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.d1_rev('d1000007-0000-0000-0000-000000000008', 'd1000006-0000-0000-0000-000000000006', 1) \g /dev/null
SELECT th.expect_value('UV47a', 'Rattachement citant une révision précise accepté', $q$SELECT (th.d1_group('d1000008-0000-0000-0000-000000000006', 'd1000006-0000-0000-0000-000000000006', 'd1000007-0000-0000-0000-000000000008', 'candidate', 'observed_location', ARRAY['d1000003-0000-0000-0000-000000000041'::uuid]) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_error('UV47b', 'Révision d''une autre visite refusée (FK composite)', $q$SELECT th.d1_group(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000006', 'd1000007-0000-0000-0000-000000000007', 'candidate', 'observed_location', ARRAY['d1000003-0000-0000-0000-000000000041'::uuid])$q$, '23503');
SELECT th.expect_error('UV47c', 'Révision sans visite refusée',
  $q$INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, field_visit_revision_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'd1000007-0000-0000-0000-000000000008', 'forest_parcel', 'unknown', 'deduced')$q$, '23514');
SELECT th.expect_error('UV47d', 'Deux sujets (placette et visite) refusé',
  $q$INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, field_visit_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'd1000006-0000-0000-0000-000000000006', 'forest_parcel', 'unknown', 'deduced')$q$, '23514');
SELECT md5(to_jsonb(g)::text) AS h48 FROM inv.assignment_group g WHERE id = 'd1000008-0000-0000-0000-000000000006' \gset
SELECT th.d1_rev('d1000007-0000-0000-0000-000000000009', 'd1000006-0000-0000-0000-000000000006', 2, 'd1000007-0000-0000-0000-000000000008', 1, 'Lieu relu (test)') \g /dev/null
SELECT th.expect_value('UV48a', 'Nouvelle révision après le rattachement : groupe inchangé', $q$SELECT md5(to_jsonb(g)::text) FROM inv.assignment_group g WHERE id = 'd1000008-0000-0000-0000-000000000006'$q$, :'h48');
SELECT th.expect_value('UV48b', 'Groupe signalé « révision non active »',
  $q$SELECT revision_is_active || '/' || array_to_string(issue_codes, ',') FROM inv.assignment_unresolved WHERE group_id = 'd1000008-0000-0000-0000-000000000006'$q$, 'false/NOT_CONFIRMED,REVISION_NOT_ACTIVE');
SELECT th.expect_value('UV48c', 'Vue des visites par version : révision citée non active visible',
  $q$SELECT cited_revision_is_active || '/' || (active_revision_id = 'd1000007-0000-0000-0000-000000000009') FROM core.field_visit_by_mu_version WHERE group_id = 'd1000008-0000-0000-0000-000000000006'$q$, 'false/true');

-- Exemple 2026 → 2031 : observation rattachée à V1, subdivision ultérieure, projection analytique.
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000042', 'd1000002-0000-0000-0000-000000000075', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', NULL, 'U75') \g /dev/null
SELECT th.d1_visit('d1000006-0000-0000-0000-000000000007', 'd1000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.d1_rev('d1000007-0000-0000-0000-000000000010', 'd1000006-0000-0000-0000-000000000007', 1, p_on => '2026-06-15') \g /dev/null
SELECT th.d1_group('d1000008-0000-0000-0000-000000000007', 'd1000006-0000-0000-0000-000000000007', 'd1000007-0000-0000-0000-000000000010', 'candidate', 'observed_location', ARRAY['d1000003-0000-0000-0000-000000000042'::uuid]) \g /dev/null
SELECT md5(string_agg(x, '|' ORDER BY x)) AS h49 FROM (SELECT to_jsonb(g)::text AS x FROM inv.assignment_group g WHERE g.field_visit_id = 'd1000006-0000-0000-0000-000000000007'
  UNION ALL SELECT to_jsonb(t)::text FROM inv.assignment_target t JOIN inv.assignment_group g ON g.id = t.group_id WHERE g.field_visit_id = 'd1000006-0000-0000-0000-000000000007'
  UNION ALL SELECT to_jsonb(r)::text FROM core.field_visit_revision r WHERE r.visit_id = 'd1000006-0000-0000-0000-000000000007') z \gset
SELECT core.close_mu_version('d1000003-0000-0000-0000-000000000042', '2031-01-01', 'Subdivision 2031 (test)') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000043', 'd1000002-0000-0000-0000-000000000076', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2031-01-01', NULL, 'U76') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000044', 'd1000002-0000-0000-0000-000000000077', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2031-01-01', NULL, 'U77') \g /dev/null
SELECT th.d1_succ('d1000005-0000-0000-0000-000000000019', 'subdivision', ARRAY['d1000003-0000-0000-0000-000000000042'::uuid], ARRAY['d1000003-0000-0000-0000-000000000043', 'd1000003-0000-0000-0000-000000000044']::uuid[], p_on => '2031-01-01') \g /dev/null
SELECT th.expect_value('UV49', 'Après subdivision 2031 : rattachement à V1 et révision de visite intacts',
  $q$SELECT md5(string_agg(x, '|' ORDER BY x)) FROM (SELECT to_jsonb(g)::text AS x FROM inv.assignment_group g WHERE g.field_visit_id = 'd1000006-0000-0000-0000-000000000007'
     UNION ALL SELECT to_jsonb(t)::text FROM inv.assignment_target t JOIN inv.assignment_group g ON g.id = t.group_id WHERE g.field_visit_id = 'd1000006-0000-0000-0000-000000000007'
     UNION ALL SELECT to_jsonb(r)::text FROM core.field_visit_revision r WHERE r.visit_id = 'd1000006-0000-0000-0000-000000000007') z$q$, :'h49');
SELECT th.expect_value('UV49b', 'Successions 2031 : dates cohérentes (aucun SUCCESSION_DATE_MISMATCH) ; visite dans la validité de V1',
  $q$SELECT count(*)::text FROM core.mu_temporal_issues WHERE management_unit_id IN ('d1000002-0000-0000-0000-000000000075', 'd1000002-0000-0000-0000-000000000076', 'd1000002-0000-0000-0000-000000000077') AND issue_code IN ('SUCCESSION_DATE_MISMATCH', 'VISIT_OUTSIDE_VALIDITY')$q$, '0');
SELECT th.expect_value('UV50a', 'Projection analytique vers A1 / A2 : nouveau groupe (ambiguous, 2 cibles)',
  $q$SELECT (th.d1_group('d1000008-0000-0000-0000-000000000008', 'd1000006-0000-0000-0000-000000000007', 'd1000007-0000-0000-0000-000000000010', 'ambiguous', 'analytic_projection', ARRAY['d1000003-0000-0000-0000-000000000043', 'd1000003-0000-0000-0000-000000000044']::uuid[]) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV50b', 'Groupe observed_location inchangé (actif, même cible V1)',
  $q$SELECT (g.superseded_at IS NULL) || '/' || (t.management_unit_version_id = 'd1000003-0000-0000-0000-000000000042') FROM inv.assignment_group g JOIN inv.assignment_target t ON t.group_id = g.id WHERE g.id = 'd1000008-0000-0000-0000-000000000007'$q$, 'true/true');
SELECT th.expect_value('UV50c', 'Un confirmé par objet : observed_location → V1 et analytic_projection → A1 coexistent',
  $q$SELECT (th.d1_group('d1000008-0000-0000-0000-000000000009', 'd1000006-0000-0000-0000-000000000007', 'd1000007-0000-0000-0000-000000000010', 'confirmed', 'observed_location', ARRAY['d1000003-0000-0000-0000-000000000042'::uuid]) IS NOT NULL) || '/' ||
            (th.d1_group('d1000008-0000-0000-0000-000000000010', 'd1000006-0000-0000-0000-000000000007', 'd1000007-0000-0000-0000-000000000010', 'confirmed', 'analytic_projection', ARRAY['d1000003-0000-0000-0000-000000000043'::uuid]) IS NOT NULL)$q$, 'true/true');
SELECT th.expect_value('UV50d', 'Chaque confirmation ne clôt que les hypothèses de son objet',
  $q$SELECT string_agg(purpose || ':' || status || ':' || (superseded_at IS NULL), ',' ORDER BY purpose, status) FROM inv.assignment_group WHERE field_visit_id = 'd1000006-0000-0000-0000-000000000007'$q$,
  'analytic_projection:ambiguous:false,analytic_projection:confirmed:true,observed_location:candidate:false,observed_location:confirmed:true');
SELECT th.expect_error('UV50e', 'Second confirmé pour le même sujet, niveau et objet refusé', $q$SELECT th.d1_group(gen_random_uuid(), 'd1000006-0000-0000-0000-000000000007', 'd1000007-0000-0000-0000-000000000010', 'confirmed', 'analytic_projection', ARRAY['d1000003-0000-0000-0000-000000000044'::uuid])$q$, '23505');
SELECT th.expect_value('UV50f', 'Visites par version : la visite 2026 reste rattachée à V1',
  $q$SELECT string_agg(purpose || ':' || status || ':' || version_no || ':' || (management_unit_version_id = 'd1000003-0000-0000-0000-000000000042'), ',' ORDER BY purpose, status, management_unit_version_id) FROM core.field_visit_by_mu_version WHERE field_visit_id = 'd1000006-0000-0000-0000-000000000007' AND group_active$q$,
  'analytic_projection:confirmed:1:false,observed_location:confirmed:1:true');

SELECT th.d1_ver('d1000003-0000-0000-0000-000000000045', 'd1000002-0000-0000-0000-000000000078', 'd1000001-0000-0000-0000-000000000001', 1, 1, NULL, NULL, 'U78') \g /dev/null
SELECT th.expect_value('UV51a', 'Cible = version à validity NULL : acceptée', $q$SELECT (th.d1_group('d1000008-0000-0000-0000-000000000011', 'd1000006-0000-0000-0000-000000000006', NULL, 'candidate', 'analytic_projection', ARRAY['d1000003-0000-0000-0000-000000000045'::uuid]) IS NOT NULL)::text$q$, 'true');
SELECT th.expect_value('UV51b', 'Cible non évaluable signalée (TARGET_NOT_EVALUABLE)', $q$SELECT count(*)::text FROM core.mu_temporal_issues WHERE management_unit_id = 'd1000002-0000-0000-0000-000000000078' AND issue_code = 'TARGET_NOT_EVALUABLE'$q$, '1');
SELECT th.d1_visit('d1000006-0000-0000-0000-000000000008', 'd1000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.d1_rev('d1000007-0000-0000-0000-000000000011', 'd1000006-0000-0000-0000-000000000008', 1, p_on => '2019-03-01') \g /dev/null
SELECT th.d1_group('d1000008-0000-0000-0000-000000000012', 'd1000006-0000-0000-0000-000000000008', NULL, 'candidate', 'observed_location', ARRAY['d1000003-0000-0000-0000-000000000040'::uuid]) \g /dev/null
SELECT th.expect_value('UV51c', 'Visite hors de la validité de sa version cible signalée (VISIT_OUTSIDE_VALIDITY)', $q$SELECT count(*)::text FROM core.mu_temporal_issues WHERE management_unit_id = 'd1000002-0000-0000-0000-000000000073' AND issue_code = 'VISIT_OUTSIDE_VALIDITY'$q$, '1');
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000046', 'd1000002-0000-0000-0000-000000000079', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', '2028-01-01', 'U79') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000047', 'd1000002-0000-0000-0000-000000000079', 'd1000001-0000-0000-0000-000000000001', 2, 1, '2028-01-01', NULL, 'U79') \g /dev/null
SELECT th.d1_succ('d1000005-0000-0000-0000-000000000020', 'rectification', ARRAY['d1000003-0000-0000-0000-000000000046'::uuid], ARRAY['d1000003-0000-0000-0000-000000000047'::uuid], p_on => '2027-06-01') \g /dev/null
SELECT th.expect_value('UV51d', 'Date de succession incohérente avec les bornes des versions signalée (SUCCESSION_DATE_MISMATCH)', $q$SELECT count(*)::text FROM core.mu_temporal_issues WHERE management_unit_id = 'd1000002-0000-0000-0000-000000000079' AND issue_code = 'SUCCESSION_DATE_MISMATCH'$q$, '2');

-- Rattachements existants (placette, strate, niveau management_unit) : comportement identique.
SELECT th.expect_value('UV54a', 'Placette : candidate au niveau management_unit (identité) toujours accepté, purpose par défaut',
  $q$WITH g AS (INSERT INTO inv.assignment_group (id, organization_id, property_id, plot_id, level, status, basis) VALUES ('d1000008-0000-0000-0000-000000000013', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'management_unit', 'candidate', 'deduced') RETURNING id, purpose),
          t AS (INSERT INTO inv.assignment_target (organization_id, property_id, group_id, management_unit_id) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', id, '34000000-0000-0000-0000-0000000000a1' FROM g RETURNING 1)
     SELECT purpose FROM g$q$, 'observed_location');
SELECT th.expect_value('UV54b', 'Placette : confirmation au niveau management_unit clôt la candidate du même sujet et niveau',
  $q$WITH g AS (INSERT INTO inv.assignment_group (id, organization_id, property_id, plot_id, level, status, basis, decision_note) VALUES ('d1000008-0000-0000-0000-000000000014', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '45000000-0000-0000-0000-000000000002', 'management_unit', 'confirmed', 'human_decision', 'Décision de test') RETURNING id),
          t AS (INSERT INTO inv.assignment_target (organization_id, property_id, group_id, management_unit_id) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', id, '34000000-0000-0000-0000-0000000000a1' FROM g RETURNING 1)
     SELECT count(*)::text FROM g$q$, '1');
SELECT th.expect_value('UV54c', 'Hypothèse placette close, confirmée active ; jamais convertie en rattachement de version',
  $q$SELECT string_agg(status || ':' || (superseded_at IS NULL), ',' ORDER BY status) || '/' || (SELECT count(*) FROM inv.assignment_target WHERE group_id IN ('d1000008-0000-0000-0000-000000000013', 'd1000008-0000-0000-0000-000000000014') AND management_unit_version_id IS NOT NULL)
     FROM inv.assignment_group WHERE id IN ('d1000008-0000-0000-0000-000000000013', 'd1000008-0000-0000-0000-000000000014')$q$, 'candidate:false,confirmed:true/0');
SELECT th.expect_value('UV54d', 'Groupe sans sujet refusé (exactement un sujet : placette, strate ou visite)',
  $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', NULL, 'management_unit_version', 'unknown', 'deduced') RETURNING id) SELECT count(*)::text FROM g$q$, 'ERROR 23514');
ROLLBACK;

-- UV55 : même UUID porté par une placette, une strate et une visite (données synthétiques à UUID fixés).
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;
INSERT INTO inv.plot (id, organization_id, property_id, campaign_id) VALUES ('d15a3e00-0000-0000-0000-000000000055', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001');
INSERT INTO inv.stratum (id, organization_id, property_id, campaign_id, label_as_written) VALUES ('d15a3e00-0000-0000-0000-000000000055', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'D1-UV55 (test)');
INSERT INTO core.field_visit (id, organization_id, property_id) VALUES ('d15a3e00-0000-0000-0000-000000000055', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1');
SELECT th.expect_value('UV55a', 'Même UUID : un confirmé par type de sujet, même niveau et même objet — trois acceptés',
  $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, stratum_id, field_visit_id, level, status, basis, decision_note)
                VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'd15a3e00-0000-0000-0000-000000000055', NULL, NULL, 'forest_parcel', 'confirmed', 'human_decision', 'Décision de test'),
                       ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', NULL, 'd15a3e00-0000-0000-0000-000000000055', NULL, 'forest_parcel', 'confirmed', 'human_decision', 'Décision de test'),
                       ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', NULL, NULL, 'd15a3e00-0000-0000-0000-000000000055', 'forest_parcel', 'confirmed', 'human_decision', 'Décision de test') RETURNING id),
          t AS (INSERT INTO inv.assignment_target (organization_id, property_id, group_id, forest_parcel_id) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', id, '33000000-0000-0000-0000-0000000000a1' FROM g RETURNING 1)
     SELECT count(*)::text FROM g$q$, '3');
SELECT th.expect_error('UV55b', 'Second confirmé pour la placette refusé',
  $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, plot_id, level, status, basis, decision_note) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'd15a3e00-0000-0000-0000-000000000055', 'forest_parcel', 'confirmed', 'human_decision', 'Décision de test') RETURNING id)
     INSERT INTO inv.assignment_target (organization_id, property_id, group_id, forest_parcel_id) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', id, '33000000-0000-0000-0000-0000000000a1' FROM g$q$, '23505');
SELECT th.expect_error('UV55c', 'Second confirmé pour la strate refusé',
  $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, stratum_id, level, status, basis, decision_note) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'd15a3e00-0000-0000-0000-000000000055', 'forest_parcel', 'confirmed', 'human_decision', 'Décision de test') RETURNING id)
     INSERT INTO inv.assignment_target (organization_id, property_id, group_id, forest_parcel_id) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', id, '33000000-0000-0000-0000-0000000000a1' FROM g$q$, '23505');
SELECT th.expect_error('UV55d', 'Second confirmé pour la visite refusé',
  $q$WITH g AS (INSERT INTO inv.assignment_group (organization_id, property_id, field_visit_id, level, status, basis, decision_note) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'd15a3e00-0000-0000-0000-000000000055', 'forest_parcel', 'confirmed', 'human_decision', 'Décision de test') RETURNING id)
     INSERT INTO inv.assignment_target (organization_id, property_id, group_id, forest_parcel_id) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', id, '33000000-0000-0000-0000-0000000000a1' FROM g$q$, '23505');
ROLLBACK;
------------------------------------------------------------------------------
-- Multi-organisation, rôles, décisions humaines (UV52–UV53)
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;
SELECT th.expect_error('UV52a', 'B : visite de B rattachée à une version de A refusée',
  $q$SELECT th.d1_group(gen_random_uuid(), 'd1000006-0000-0000-0000-0000000000b1', NULL, 'candidate', 'observed_location', ARRAY['d1000003-0000-0000-0000-0000000000a0'::uuid])$q$, '23503');
SELECT th.expect_value('UV53a', 'B ne lit ni les versions, ni les visites, ni les révisions, ni les successions de A',
  $q$SELECT (SELECT count(*) FROM core.management_unit_version WHERE organization_id = '00000000-0000-0000-0000-0000000000a1') || '/' || (SELECT count(*) FROM core.field_visit WHERE organization_id = '00000000-0000-0000-0000-0000000000a1')
     || '/' || (SELECT count(*) FROM core.field_visit_revision WHERE id = 'd1000007-0000-0000-0000-0000000000a0') || '/' || (SELECT count(*) FROM core.management_unit_succession WHERE organization_id = '00000000-0000-0000-0000-0000000000a1')
     || '/' || (SELECT count(*) FROM core.mu_version_history WHERE management_unit_version_id = 'd1000003-0000-0000-0000-0000000000a0')$q$, '0/0/0/0/0');
SELECT th.expect_value('UV53b', 'B : lecture à date d''une UG de A sans fuite (NO_VERSION, aucun identifiant)',
  $q$SELECT status || '/' || cardinality(uncertain_version_ids) || '/' || coalesce(management_unit_version_id::text, '-') FROM core.mu_version_at('d1000002-0000-0000-0000-000000000080', '2026-06-01')$q$, 'NO_VERSION/0/-');
SELECT th.expect_value('UV53c', 'B voit ses propres version, visite et révision', $q$SELECT (SELECT count(*) FROM core.management_unit_version) || '/' || (SELECT count(*) FROM core.field_visit) || '/' || (SELECT count(*) FROM core.field_visit_revision)$q$, '1/1/1');
SELECT th.expect_error('UV53d', 'B ne peut pas créer de version dans une propriété de A',
  $q$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, code, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000001', 'd1000001-0000-0000-0000-000000000001', 1, 1, 'U01', 'document')$q$, '42501');
SELECT th.expect_error('UV53e', 'B ne peut pas clore une version de A', $q$SELECT core.close_mu_version('d1000003-0000-0000-0000-0000000000a0', '2030-01-01', 'Intrusion (test)')$q$, '42501');
SELECT th.expect_error('UV53f', 'B ne peut pas citer une version de A dans une succession', $q$SELECT th.d1_succ(gen_random_uuid(), 'rectification', ARRAY['d1000003-0000-0000-0000-0000000000b1'::uuid], ARRAY['d1000003-0000-0000-0000-0000000000a0'::uuid])$q$, '23503');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;
SELECT th.expect_error('UV52b', 'A : groupe d''une propriété de A citant une visite de B refusé',
  $q$INSERT INTO inv.assignment_group (organization_id, property_id, field_visit_id, level, status, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000006-0000-0000-0000-0000000000b1', 'management_unit_version', 'unknown', 'deduced')$q$, '23503');
SELECT th.expect_error('UV52c', 'A : version déclarée dans l''organisation B refusée (RLS)',
  $q$INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, code, basis) VALUES ('00000000-0000-0000-0000-0000000000b1', 'd1000000-0000-0000-0000-0000000000b1', 'd1000002-0000-0000-0000-0000000000b1', 'd1000001-0000-0000-0000-0000000000b1', 2, 1, 'UB', 'document')$q$, '42501');
SELECT th.expect_error('UV52d', 'A : organisation incohérente avec la propriété refusée (FK composite)',
  $q$INSERT INTO core.field_visit (organization_id, property_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000b1')$q$, '23503');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('UV53g', 'Lecture seule : lecture des versions, visites et révisions de la propriété',
  $q$SELECT (SELECT count(*) FROM core.management_unit_version WHERE property_id = 'd1000000-0000-0000-0000-0000000000a1') || '/' || (SELECT count(*) FROM core.field_visit WHERE property_id = 'd1000000-0000-0000-0000-0000000000a1') || '/' || (SELECT count(*) FROM core.field_visit_revision WHERE property_id = 'd1000000-0000-0000-0000-0000000000a1')$q$, '1/1/1');
SELECT th.expect_value('UV53h', 'Lecture seule : observer_as_written lisible sous la RLS de la propriété', $q$SELECT observer_as_written FROM core.field_visit_revision WHERE id = 'd1000007-0000-0000-0000-0000000000a0'$q$, 'Observateur tel qu''écrit (test)');
SELECT th.expect_error('UV53i', 'Lecture seule : création de version refusée',
  $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000001', 'd1000001-0000-0000-0000-000000000001', 1, 1, NULL, NULL, 'U01')$q$, '42501');
SELECT th.expect_error('UV53j', 'Lecture seule : création de visite refusée', $q$SELECT th.d1_visit(gen_random_uuid(), 'd1000000-0000-0000-0000-0000000000a1')$q$, '42501');
SELECT th.expect_error('UV53k', 'Lecture seule : clôture refusée', $q$SELECT core.close_mu_version('d1000003-0000-0000-0000-0000000000a0', '2030-01-01', 'Lecture seule (test)')$q$, '42501');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;
SELECT th.expect_value('UV53l', 'Collaborateur avec écriture : version en décision humaine, auteur et date imposés (decided_by fourni ignoré)',
  $q$WITH i AS (INSERT INTO core.management_unit_version (organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis, justification, decided_by, decided_at, recorded_at)
               VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'd1000002-0000-0000-0000-000000000001', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2026-01-01', 'U01', 'human_decision', 'Limite retenue par le gestionnaire (test)', '00000000-0000-0000-0000-0000000000a2', '2000-01-01', '2000-01-01') RETURNING decided_by, decided_at, recorded_by, recorded_at)
     SELECT (decided_by = '00000000-0000-0000-0000-0000000000a3') || '/' || (decided_at = now()) || '/' || (recorded_by = '00000000-0000-0000-0000-0000000000a3') || '/' || (recorded_at = now()) FROM i$q$, 'true/true/true/true');
SELECT th.expect_error('UV53m', 'Décision humaine sans justification refusée',
  $q$SELECT th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000002', 'd1000001-0000-0000-0000-000000000001', 1, 1, NULL, NULL, 'U02', p_basis => 'human_decision')$q$, '23514');
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000048', 'd1000002-0000-0000-0000-000000000080', 'd1000001-0000-0000-0000-000000000001', 2, 1, NULL, NULL, 'U80') \g /dev/null
SELECT th.expect_value('UV53n', 'Collaborateur : succession en décision humaine, décision stampée',
  $q$WITH s AS (INSERT INTO core.management_unit_succession (organization_id, property_id, kind, justification, basis) VALUES ('00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', 'rectification', 'Rectification décidée (test)', 'human_decision') RETURNING id, decided_by, decided_at),
          l AS (INSERT INTO core.management_unit_succession_link (organization_id, property_id, succession_id, management_unit_version_id, role)
                SELECT '00000000-0000-0000-0000-0000000000a1', 'd1000000-0000-0000-0000-0000000000a1', s.id, x.v, x.r FROM s, (VALUES ('d1000003-0000-0000-0000-0000000000a0'::uuid, 'source'), ('d1000003-0000-0000-0000-000000000048'::uuid, 'target')) x(v, r) RETURNING 1)
     SELECT (decided_by = '00000000-0000-0000-0000-0000000000a3') || '/' || (decided_at = now()) FROM s$q$, 'true/true');
SELECT th.expect_value('UV53o', 'Collaborateur : clôture d''une version de sa propriété acceptée', $q$SELECT 'ok:' || core.close_mu_version('d1000003-0000-0000-0000-0000000000a0', '2030-01-01', 'Clôture collaborateur (test)')::text$q$, 'ok:');
ROLLBACK;

------------------------------------------------------------------------------
-- Pièces jointes des nouveaux objets (UV57, D1-17)
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;
SELECT th.d1_succ('d1000005-0000-0000-0000-000000000021', 'rectification', ARRAY['d1000003-0000-0000-0000-0000000000a0'::uuid], ARRAY[th.d1_ver(gen_random_uuid(), 'd1000002-0000-0000-0000-000000000080', 'd1000001-0000-0000-0000-000000000002', 2, 1, NULL, NULL, 'U80')]) \g /dev/null
SELECT th.expect_error('UV57a', 'Pièce d''une autre organisation liée à une version refusée (contrôle existant)',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000b1', 'management_unit_version', 'd1000003-0000-0000-0000-0000000000a0')$q$, '42501');
SELECT th.expect_value('UV57b', 'Pièce de A liée à une version de A acceptée',
  $q$WITH i AS (INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'management_unit_version', 'd1000003-0000-0000-0000-0000000000a0') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('UV57c', 'Lien vers une version inexistante refusé',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'management_unit_version', gen_random_uuid())$q$, '23503');
SELECT th.expect_error('UV57d', 'Lien vers une version d''une autre organisation refusé',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'management_unit_version', 'd1000003-0000-0000-0000-0000000000b1')$q$, '23503');
SELECT th.expect_value('UV57e', 'Pièce de A liée à une succession de A acceptée',
  $q$WITH i AS (INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'management_unit_succession', 'd1000005-0000-0000-0000-000000000021') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('UV57f', 'Lien vers une succession inexistante refusé',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'management_unit_succession', gen_random_uuid())$q$, '23503');
SELECT th.expect_value('UV57g', 'Pièce de A liée à une révision de visite de A acceptée',
  $q$WITH i AS (INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'field_visit_revision', 'd1000007-0000-0000-0000-0000000000a0') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('UV57h', 'Lien vers une révision de visite d''une autre organisation refusé',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'field_visit_revision', 'd1000007-0000-0000-0000-0000000000b1')$q$, '23503');
SELECT th.expect_error('UV57i', 'Lien vers une révision de visite inexistante refusé',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'field_visit_revision', gen_random_uuid())$q$, '23503');
SELECT th.expect_value('UV57j', 'Types historiques inchangés : entity_type « management_unit » non vérifié (comportement de 0005)',
  $q$WITH i AS (INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'management_unit', gen_random_uuid()) RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('UV57k', 'Mise à jour d''un lien vers une version d''une autre organisation refusée',
  $q$UPDATE core.attachment_link SET entity_id = 'd1000003-0000-0000-0000-0000000000b1' WHERE entity_type = 'management_unit_version' AND entity_id = 'd1000003-0000-0000-0000-0000000000a0'$q$, '23503');
ROLLBACK;

------------------------------------------------------------------------------
-- État d'une propriété à une date (UV59)
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SET CONSTRAINTS ALL IMMEDIATE;
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000049', 'd1000002-0000-0000-0000-000000000001', 'd1000001-0000-0000-0000-000000000001', 1, 1, '2020-01-01', NULL, 'U01') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000050', 'd1000002-0000-0000-0000-000000000002', 'd1000001-0000-0000-0000-000000000002', 1, 1, '2020-01-01', NULL, 'U02') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000051', 'd1000002-0000-0000-0000-000000000002', 'd1000001-0000-0000-0000-000000000001', 2, 1, NULL, NULL, 'U02') \g /dev/null
SELECT th.d1_ver('d1000003-0000-0000-0000-000000000052', 'd1000002-0000-0000-0000-000000000003', 'd1000001-0000-0000-0000-000000000001', 1, 1, NULL, NULL, 'U03') \g /dev/null
SELECT th.expect_value('UV59a', 'property_mu_state_at : une ligne par UG de la propriété',
  $q$SELECT (SELECT count(*) FROM core.property_mu_state_at('d1000000-0000-0000-0000-0000000000a1', '2026-06-01')) || '/' || (SELECT count(*) FROM core.management_unit WHERE property_id = 'd1000000-0000-0000-0000-0000000000a1')$q$, '80/80');
SELECT th.expect_value('UV59b', 'Statut et incertitude par UG : certaine, incertaine, non évaluable, sans version, version témoin',
  $q$SELECT string_agg(right(management_unit_id::text, 2) || ':' || status || ':' || has_temporal_uncertainty, ',' ORDER BY management_unit_id)
     FROM core.property_mu_state_at('d1000000-0000-0000-0000-0000000000a1', '2026-06-01') WHERE management_unit_id IN ('d1000002-0000-0000-0000-000000000001', 'd1000002-0000-0000-0000-000000000002', 'd1000002-0000-0000-0000-000000000003', 'd1000002-0000-0000-0000-000000000004', 'd1000002-0000-0000-0000-000000000080')$q$,
  '01:MATCH:false,02:MATCH:true,03:NOT_EVALUABLE:true,04:NO_VERSION:false,80:MATCH:false');
SELECT th.expect_value('UV59c', 'Parcelle forestière de la version (U02 : P2 par sa version, P1 par l''identité)',
  $q$SELECT (s.forest_parcel_id = 'd1000001-0000-0000-0000-000000000002') || '/' || (mu.forest_parcel_id = 'd1000001-0000-0000-0000-000000000001') FROM core.property_mu_state_at('d1000000-0000-0000-0000-0000000000a1', '2026-06-01') s JOIN core.management_unit mu ON mu.id = s.management_unit_id WHERE s.management_unit_id = 'd1000002-0000-0000-0000-000000000002'$q$, 'true/true');
SELECT th.expect_value('UV59d', 'Lecture telle que connue avant toute version : NO_VERSION partout',
  $q$SELECT string_agg(DISTINCT status, ',') FROM core.property_mu_state_at('d1000000-0000-0000-0000-0000000000a1', '2026-06-01', '2000-01-01')$q$, 'NO_VERSION');
ROLLBACK;
