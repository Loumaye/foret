-- Étape 5D-D2a — observations de peuplement (0021). Partie NON spatiale (0021 n'introduit aucune géométrie).
-- Plan D2A-01 à D2A-25 de la demande + contrôles complémentaires (D2A-00, D2A-26 à D2A-34) + E2E de démonstration.
-- Données SYNTHÉTIQUES uniquement (préfixe d2a…) : aucune donnée Combes réelle n'est lue ni écrite. Le scénario
-- E2E reprend seulement la STRUCTURE d'une jeune futaie de Douglas ; ses valeurs sont des valeurs de TEST.
-- Tout le fichier s'exécute dans UNE transaction annulée (ROLLBACK) : il ne laisse aucune ligne, ni dans les tables
-- D2a ni dans les tables D1b (les tests D1b et l'auto-contrôle D1 restent indépendants de ce fichier).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

------------------------------------------------------------------------------
-- D2A-00 — état après migration, avant toute écriture
------------------------------------------------------------------------------
SELECT th.expect_value('D2A-00a', 'Migration : aucune ligne dans les huit tables D2a',
  $q$SELECT (SELECT count(*) FROM inv.stand_state) + (SELECT count(*) FROM inv.stand_composition_entry) + (SELECT count(*) FROM inv.stand_regeneration_observation)
          + (SELECT count(*) FROM inv.stand_health_observation) + (SELECT count(*) FROM inv.stand_quality_observation) + (SELECT count(*) FROM inv.stand_observation)
          + (SELECT count(*) FROM inv.stand_deadwood_observation) + (SELECT count(*) FROM inv.crop_tree_event) || ''$q$, '0');
SELECT th.expect_value('D2A-00b', 'RLS forcée, 5 politiques, audit, garde, ajout seul (SELECT, INSERT) pour foret_app sur les 8 tables',
  $q$SELECT count(*) || '/' || count(*) FILTER (WHERE c.relrowsecurity AND c.relforcerowsecurity
            AND has_table_privilege('foret_app', c.oid, 'SELECT') AND has_table_privilege('foret_app', c.oid, 'INSERT')
            AND NOT has_table_privilege('foret_app', c.oid, 'UPDATE') AND NOT has_table_privilege('foret_app', c.oid, 'DELETE')
            AND (SELECT count(*) FROM pg_policy p WHERE p.polrelid = c.oid) = 5
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_audit')
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_guard'))
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'inv' AND c.relname IN ('stand_state', 'stand_composition_entry', 'stand_regeneration_observation', 'stand_health_observation',
                                              'stand_quality_observation', 'stand_observation', 'stand_deadwood_observation', 'crop_tree_event')$q$, '8/8');
SELECT th.expect_value('D2A-00c', 'Lectures en security_invoker (3 vues)',
  $q$SELECT count(*) FILTER (WHERE c.reloptions @> ARRAY['security_invoker=true']) || '/' || count(*)
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'inv' AND c.relname IN ('stand_state_active', 'stand_state_temporal_check', 'stand_composition_by_basis')$q$, '3/3');
SELECT th.expect_value('D2A-00d', 'Aucune table concurrente : pas de table photo, de métrique, de diagnostic ou de recommandation créée',
  $q$SELECT count(*)::text FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname IN ('inv', 'core') AND c.relkind = 'r'
      AND (c.relname ~ '(photo|image|stand_metric|diagnos|recommend|scenario|prescription)')$q$, '0');
SELECT th.expect_value('D2A-00e', 'Aucune colonne de diagnostic, recommandation ou décision dans les tables D2a',
  $q$SELECT count(*)::text FROM information_schema.columns
    WHERE table_schema = 'inv' AND table_name IN ('stand_state', 'stand_composition_entry', 'stand_regeneration_observation', 'stand_health_observation',
                                                  'stand_quality_observation', 'stand_observation', 'stand_deadwood_observation', 'crop_tree_event')
      AND column_name ~ '(diagnos|recommend|thinning|planned|scenario|prescri)'$q$, '0');
SELECT th.expect_value('D2A-00f', 'Tables inv.* et D1b existantes : structure inchangée (colonnes de tree_measurement, assignment_*, plot_revision)',
  $q$SELECT (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'inv' AND table_name = 'tree_measurement') || '/' ||
            (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'inv' AND table_name = 'assignment_group') || '/' ||
            (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'inv' AND table_name = 'assignment_target')$q$, '16/19/9');

-- Empreintes de l'inventaire existant (lecture superutilisateur), comparées en fin de fichier (D2A-25).
CREATE TEMP TABLE d2a_inv_hash ON COMMIT DROP AS
  SELECT 'inventory_campaign' AS t, md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) AS h FROM inv.inventory_campaign x UNION ALL
  SELECT 'plot_revision', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.plot_revision x UNION ALL
  SELECT 'tally', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tally x UNION ALL
  SELECT 'tree_measurement', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tree_measurement x UNION ALL
  SELECT 'historical_value', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.historical_value x UNION ALL
  SELECT 'assignment_group', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.assignment_group x UNION ALL
  SELECT 'computation_result', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.computation_result x;

------------------------------------------------------------------------------
-- Données de départ (synthétiques) : ORG_A (alice, manager) et ORG_B (bob, manager)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('d2a00000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'Propriété D2a-B (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('d2a00001-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'd2a00000-0000-0000-0000-0000000000b1', 'B-P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES ('d2a00002-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'd2a00000-0000-0000-0000-0000000000b1', 'd2a00001-0000-0000-0000-0000000000b1', 'UB');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('d2a00003-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'd2a00000-0000-0000-0000-0000000000b1', 'd2a00002-0000-0000-0000-0000000000b1', 'd2a00001-0000-0000-0000-0000000000b1', 1, 1, '2020-01-01', 'UB', 'document');
INSERT INTO core.field_visit (id, organization_id, property_id) VALUES ('d2a00006-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'd2a00000-0000-0000-0000-0000000000b1');
INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, observed_on)
  VALUES ('d2a00007-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'd2a00000-0000-0000-0000-0000000000b1', 'd2a00006-0000-0000-0000-0000000000b1', 1, '2026-05-12');
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, confidence, notes_raw)
  VALUES ('d2a10000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'd2a00000-0000-0000-0000-0000000000b1', 'd2a00003-0000-0000-0000-0000000000b1',
          'd2a00006-0000-0000-0000-0000000000b1', 'd2a00007-0000-0000-0000-0000000000b1', 'FIELD_OBSERVATION', 'MEDIUM', 'Note B (test)');

SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('d2a00000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété D2a-A (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('d2a00001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'A-P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('d2a00002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00001-0000-0000-0000-0000000000a1', 'U1'),
  ('d2a00002-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00001-0000-0000-0000-0000000000a1', 'U2'),
  ('d2a00002-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00001-0000-0000-0000-0000000000a1', 'U3');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('d2a00003-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00002-0000-0000-0000-000000000001', 'd2a00001-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.field_visit (id, organization_id, property_id) VALUES
  ('d2a00006-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1'),
  ('d2a00006-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1');
INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, observed_on, observer_as_written) VALUES
  ('d2a00007-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00006-0000-0000-0000-000000000001', 1, '2026-05-12', 'Observateur (test)'),
  ('d2a00007-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00006-0000-0000-0000-000000000002', 1, '2026-09-20', 'Observateur (test)');
INSERT INTO inv.inventory_campaign (id, organization_id, property_id, code, label, observed_from, observed_to)
  VALUES ('d2a00008-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'D2A_TEST', 'Campagne de test D2a', '2026-05-01', '2026-05-31');

------------------------------------------------------------------------------
-- D2A-01 à D2A-06 — état de peuplement, version d'UG, visite, même organisation
------------------------------------------------------------------------------
SELECT th.expect_value('D2A-01', 'Création d''un état valide (terrain : version d''UG + visite + révision)',
  $q$WITH i AS (INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, inventory_campaign_id,
                                         source_kind, structure_as_written, development_stage_as_written, age_status, age_years, notes_raw, confidence)
     VALUES ('d2a10000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001',
             'd2a00006-0000-0000-0000-000000000001', 'd2a00007-0000-0000-0000-000000000001', 'd2a00008-0000-0000-0000-000000000001',
             'FIELD_OBSERVATION', 'futaie régulière (tel qu''écrit)', 'perchis (tel qu''écrit)', 'KNOWN', 18, 'Ligne 1' || chr(10) || 'Ligne 2 : « remarque » ; 50% ?', 'MEDIUM')
     RETURNING recorded_by::text, validation_status) SELECT recorded_by || '|' || validation_status FROM i$q$,
  '00000000-0000-0000-0000-0000000000a2|UNREVIEWED');
SELECT th.expect_error('D2A-02', 'Version d''UG obligatoire (NULL refusé)',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', NULL, 'DOCUMENTARY', '2026-01-01', 'LOW')$q$, '23502');
SELECT th.expect_error('D2A-02b', 'Une UG (sans version) n''est pas acceptée comme version',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00002-0000-0000-0000-000000000001', 'DOCUMENTARY', 'p. 3', '2026-01-01', 'LOW')$q$, '23503');
SELECT th.expect_value('D2A-02c', 'Aucune colonne management_unit_id dans inv.stand_state (rattachement à la version seule)',
  $q$SELECT count(*)::text FROM information_schema.columns WHERE table_schema = 'inv' AND table_name = 'stand_state' AND column_name = 'management_unit_id'$q$, '0');
SELECT th.expect_error('D2A-03', 'Terrain sans révision de visite refusé',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', '2026-05-12', 'MEDIUM')$q$, '23514');
SELECT th.expect_error('D2A-03b', 'Révision de visite sans visite refusée',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, field_visit_revision_id, source_kind, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'd2a00007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'MEDIUM')$q$, '23514');
SELECT th.expect_error('D2A-03c', 'Révision d''une autre visite refusée',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'd2a00006-0000-0000-0000-000000000002', 'd2a00007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'MEDIUM')$q$, '23503');
SELECT th.expect_value('D2A-04', 'Documentaire sans visite accepté (pièce source de la même organisation)',
  $q$WITH i AS (INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, source_attachment_id, source_locator, date_as_written,
                                         structure_as_written, confidence)
     VALUES ('d2a10000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001',
             'DOCUMENTARY', '10000000-0000-0000-0000-0000000000a1', 'PSG p. 9 (test)', '2015', 'futaie (déclaré PSG, test)', 'LOW') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('D2A-04b', 'Import historique sans localisation (fichier, page ou cellule) refusé',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'HISTORICAL_IMPORT', '2024-05-01', 'LOW')$q$, '23514');
SELECT th.expect_error('D2A-04c', 'Document sans pièce ni localisation refusé',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'DOCUMENTARY', '2024-05-01', 'LOW')$q$, '23514');
SELECT th.expect_error('D2A-04d', 'État sans aucune date (ni date, ni période, ni date écrite, ni visite) refusé',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'USER_DECLARED', 'saisie', 'LOW')$q$, '23514');
SELECT th.expect_error('D2A-05', 'Même organisation : version d''UG d''une autre organisation refusée',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-0000000000b1', 'DOCUMENTARY', 'x', '2026-01-01', 'LOW')$q$, '23503');
SELECT th.expect_error('D2A-05b', 'Même organisation : écriture dans la propriété de B refusée (RLS)',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000b1', 'd2a00000-0000-0000-0000-0000000000b1', 'd2a00003-0000-0000-0000-0000000000b1', 'DOCUMENTARY', 'x', '2026-01-01', 'LOW')$q$, '42501');
SELECT th.expect_error('D2A-05c', 'Même organisation : pièce source d''une autre organisation refusée',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_attachment_id, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'DOCUMENTARY', '10000000-0000-0000-0000-0000000000b1', '2026-01-01', 'LOW')$q$, '42501');
SELECT th.expect_error('D2A-05d', 'Même organisation : campagne d''une autre propriété refusée',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, inventory_campaign_id, source_kind, source_locator, observed_on, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', '44000000-0000-0000-0000-000000000001', 'HISTORICAL_IMPORT', 'Feuille 1!B2', '2024-05-01', 'LOW')$q$, '23503');
SELECT th.expect_error('D2A-06', 'Même organisation : révision de visite d''une autre organisation refusée',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'd2a00006-0000-0000-0000-0000000000b1', 'd2a00007-0000-0000-0000-0000000000b1', 'FIELD_OBSERVATION', 'MEDIUM')$q$, '23503');

------------------------------------------------------------------------------
-- D2A-07 à D2A-09 — composition
------------------------------------------------------------------------------
SELECT th.expect_value('D2A-07', 'Composition : libellé source conservé tel qu''écrit, essence et taxon distincts',
  $q$WITH i AS (INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, species_label_as_written, forestry_species_code,
                                                     canonical_taxon_reference, canonical_taxon_version, canonical_taxon_id, role, value_status, proportion_value, proportion_unit, proportion_basis, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'Doulgas', 'pseudotsuga_menziesii',
             'TAXREF', '18.0', '116216', 'MAIN', 'VALUE', 70, 'pct', 'STEM_COUNT', 'comptage par placette (test)', 'MEDIUM')
     RETURNING species_label_as_written || '|' || forestry_species_code || '|' || canonical_taxon_id) SELECT * FROM i$q$, 'Doulgas|pseudotsuga_menziesii|116216');
SELECT th.expect_value('D2A-07b', 'Composition : libellé non rattaché (ni essence, ni taxon) accepté',
  $q$WITH i AS (INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, species_label_as_written, role, value_status, proportion_value, proportion_unit, proportion_basis, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'BOULOT', 'SECONDARY', 'VALUE', 30, 'pct', 'STEM_COUNT', 'comptage par placette (test)', 'LOW')
     RETURNING coalesce(forestry_species_code, 'NULL') || '|' || coalesce(canonical_taxon_id, 'NULL')) SELECT * FROM i$q$, 'NULL|NULL');
SELECT th.expect_error('D2A-07c', 'Composition : libellé source vide refusé',
  $q$INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, species_label_as_written, role, value_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', ' ', 'OTHER', 'UNKNOWN', 'LOW')$q$, '23514');
SELECT th.expect_error('D2A-07d', 'Composition : taxon canonique incomplet (sans version) refusé',
  $q$INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, species_label_as_written, canonical_taxon_reference, canonical_taxon_id, role, value_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'Chêne', 'TAXREF', '521658', 'OTHER', 'UNKNOWN', 'LOW')$q$, '23514');
SELECT th.expect_error('D2A-08', 'Proportion sans base refusée',
  $q$INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, species_label_as_written, role, value_status, proportion_value, proportion_unit, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'Douglas', 'MAIN', 'VALUE', 60, 'pct', 'estimation', 'LOW')$q$, '23514');
SELECT th.expect_error('D2A-08b', 'Proportion sans unité refusée',
  $q$INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, species_label_as_written, role, value_status, proportion_value, proportion_basis, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'Douglas', 'MAIN', 'VALUE', 60, 'VOLUME', 'estimation', 'LOW')$q$, '23514');
SELECT th.expect_error('D2A-08c', 'Proportion > 100 % refusée',
  $q$INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, species_label_as_written, role, value_status, proportion_value, proportion_unit, proportion_basis, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'Douglas', 'MAIN', 'VALUE', 120, 'pct', 'VOLUME', 'estimation', 'LOW')$q$, '23514');
SELECT th.expect_value('D2A-09', 'Bases différentes conservées séparément (60 % du volume ≠ 70 % des tiges ; aucune somme entre bases)',
  $q$WITH i AS (INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, species_label_as_written, role, value_status, proportion_value, proportion_unit, proportion_basis, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'Doulgas', 'MAIN', 'VALUE', 60, 'pct', 'VOLUME', 'estimation visuelle (test)', 'LOW') RETURNING 1)
     SELECT (SELECT count(*) FROM i) || ':' || (SELECT string_agg(proportion_basis || '=' || proportion_sum::text, ',' ORDER BY proportion_basis) FROM inv.stand_composition_by_basis
             WHERE stand_state_id = 'd2a10000-0000-0000-0000-000000000001')$q$, '1:STEM_COUNT=100.0000');
SELECT th.expect_value('D2A-09b', 'Vue par base après insertion : deux bases distinctes (VOLUME 60, STEM_COUNT 100)',
  $q$SELECT string_agg(proportion_basis || '=' || proportion_sum::text, ',' ORDER BY proportion_basis) FROM inv.stand_composition_by_basis
     WHERE stand_state_id = 'd2a10000-0000-0000-0000-000000000001'$q$, 'STEM_COUNT=100.0000,VOLUME=60.0000');

------------------------------------------------------------------------------
-- D2A-10 — régénération ; D2A-15 / D2A-16 — 0, inconnu, non mesuré
------------------------------------------------------------------------------
SELECT th.expect_error('D2A-10', 'Régénération chiffrée sans méthode refusée',
  $q$INSERT INTO inv.stand_regeneration_observation (organization_id, property_id, stand_state_id, species_label_as_written, density_status, density_value, density_unit, density_nature, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'Douglas', 'VALUE', 1500, 'stems_ha', 'ESTIMATED', 'LOW')$q$, '23514');
SELECT th.expect_error('D2A-10b', 'Régénération chiffrée sans nature (mesurée, comptée, estimée, déclarée) refusée',
  $q$INSERT INTO inv.stand_regeneration_observation (organization_id, property_id, stand_state_id, species_label_as_written, density_status, density_value, density_unit, density_method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'Douglas', 'VALUE', 1500, 'stems_ha', 'placeaux de 4 m² (test)', 'LOW')$q$, '23514');
SELECT th.expect_value('D2A-10c', 'Régénération chiffrée complète acceptée (valeur, unité, nature, méthode)',
  $q$WITH i AS (INSERT INTO inv.stand_regeneration_observation (organization_id, property_id, stand_state_id, species_label_as_written, origin, height_class_as_written,
                                                            density_status, density_value, density_unit, density_nature, density_method, damage_as_written, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'Douglas', 'SEED', '< 50 cm',
             'VALUE', 1500, 'stems_ha', 'COUNTED', 'placeaux de 4 m² (test)', 'abroutissement (test)', 'MEDIUM') RETURNING density_value::text || ' ' || density_unit || ' ' || density_nature) SELECT * FROM i$q$,
  '1500.000 stems_ha COUNTED');
SELECT th.expect_value('D2A-15', 'Zéro conservé comme vraie valeur (densité 0 comptée)',
  $q$WITH i AS (INSERT INTO inv.stand_regeneration_observation (organization_id, property_id, stand_state_id, species_label_as_written, density_status, density_value, density_unit, density_nature, density_method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'Chêne', 'VALUE', 0, 'stems_ha', 'COUNTED', 'placeaux de 4 m² (test)', 'MEDIUM')
     RETURNING density_status || ':' || density_value::text) SELECT * FROM i$q$, 'VALUE:0.000');
SELECT th.expect_value('D2A-15b', 'Zéro conservé (bois mort : 0 chandelle comptée)',
  $q$WITH i AS (INSERT INTO inv.stand_deadwood_observation (organization_id, property_id, stand_state_id, position, count_value, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'STANDING', 0, 'comptage sur placette (test)', 'MEDIUM')
     RETURNING count_value::text) SELECT * FROM i$q$, '0');
SELECT th.expect_error('D2A-16', 'UNKNOWN avec une valeur 0 refusé (inconnu ≠ 0)',
  $q$INSERT INTO inv.stand_regeneration_observation (organization_id, property_id, stand_state_id, density_status, density_value, density_unit, density_nature, density_method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'UNKNOWN', 0, 'stems_ha', 'ESTIMATED', 'x', 'LOW')$q$, '23514');
SELECT th.expect_error('D2A-16b', 'VALUE sans valeur refusé (valeur ≠ inconnu)',
  $q$INSERT INTO inv.stand_regeneration_observation (organization_id, property_id, stand_state_id, density_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'VALUE', 'LOW')$q$, '23514');
INSERT INTO inv.stand_regeneration_observation (organization_id, property_id, stand_state_id, species_label_as_written, density_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'Hêtre', 'NOT_MEASURED', 'LOW'),
            ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'Charme', 'UNKNOWN', 'LOW');
SELECT th.expect_value('D2A-16c', 'NOT_MEASURED et UNKNOWN acceptés sans valeur, distincts de 0',
  $q$SELECT '2|' || (SELECT string_agg(density_status || '=' || coalesce(density_value::text, 'NULL'), ',' ORDER BY density_status)
       FROM inv.stand_regeneration_observation WHERE stand_state_id = 'd2a10000-0000-0000-0000-000000000001' AND density_status <> 'VALUE')$q$, '2|NOT_MEASURED=NULL,UNKNOWN=NULL');
SELECT th.expect_value('D2A-16d', 'Statuts de non-calcul absents des observations (NOT_COMPUTABLE réservé au moteur 4C)',
  $q$SELECT count(*)::text FROM pg_constraint c JOIN pg_class t ON t.oid = c.conrelid JOIN pg_namespace n ON n.oid = t.relnamespace
    WHERE n.nspname = 'inv' AND t.relname LIKE 'stand_%' AND pg_get_constraintdef(c.oid) LIKE '%NOT_COMPUTABLE%'$q$, '0');

------------------------------------------------------------------------------
-- D2A-11 à D2A-14 — sanitaire, qualité, stabilité observée, bois mort
------------------------------------------------------------------------------
SELECT th.expect_value('D2A-11', 'Agent sanitaire inconnu accepté (NULL + UNKNOWN)',
  $q$WITH i AS (INSERT INTO inv.stand_health_observation (organization_id, property_id, stand_state_id, scope, symptom_as_written, agent_status, affected_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'STAND', 'rougissement d''aiguilles (test)', 'UNKNOWN', 'NOT_MEASURED', 'LOW')
     RETURNING agent_status || ':' || coalesce(agent_as_written, 'NULL')) SELECT * FROM i$q$, 'UNKNOWN:NULL');
SELECT th.expect_error('D2A-11b', 'Agent « inconnu » mais texte d''agent fourni refusé (pas d''agent inventé)',
  $q$INSERT INTO inv.stand_health_observation (organization_id, property_id, stand_state_id, scope, symptom_as_written, agent_status, agent_as_written, affected_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'STAND', 'rougissement', 'UNKNOWN', 'scolytes', 'NOT_MEASURED', 'LOW')$q$, '23514');
SELECT th.expect_error('D2A-11c', 'Code d''agent canonique avec agent inconnu refusé',
  $q$INSERT INTO inv.stand_health_observation (organization_id, property_id, stand_state_id, scope, symptom_as_written, agent_status, canonical_agent_code, affected_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'STAND', 'rougissement', 'UNKNOWN', 'ips_typographus', 'NOT_MEASURED', 'LOW')$q$, '23514');
SELECT th.expect_value('D2A-11d', 'Agent tel qu''écrit + proportion avec base acceptés',
  $q$WITH i AS (INSERT INTO inv.stand_health_observation (organization_id, property_id, stand_state_id, scope, symptom_as_written, agent_status, agent_as_written, severity_as_written,
                                                      affected_status, affected_proportion_value, affected_proportion_unit, affected_proportion_basis, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'STAND', 'écoulements de résine (test)', 'SUSPECTED', 'scolytes ? (tel qu''écrit)', 'faible',
             'VALUE', 5, 'pct', 'STEM_COUNT', 'estimation visuelle (test)', 'LOW') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_value('D2A-12', 'Qualité indépendante du sanitaire : qualité enregistrée seule ; aucune colonne croisée',
  $q$WITH i AS (INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, species_label_as_written, quality_value_as_written, defects_as_written, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'STAND', 'Douglas', 'tiges flexueuses, branchaison forte (test)', 'fourches', 'parcours (test)', 'LOW') RETURNING 1)
     SELECT (SELECT count(*) FROM i) || '|' ||
            (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'inv' AND table_name = 'stand_quality_observation' AND column_name ~ '(symptom|agent|severity|mortality|vigor)') || '|' ||
            (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'inv' AND table_name = 'stand_health_observation' AND column_name ~ '(quality|defect|pruned)')$q$, '1|0|0');
SELECT th.expect_error('D2A-12b', 'Qualité normalisée sans échelle de référence refusée (DA-13 ouverte)',
  $q$INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, quality_value_as_written, normalized_value, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'STAND', 'bonne', 'A', 'LOW')$q$, '23514');
SELECT th.expect_value('D2A-13', 'Stabilité observée (chablis, élancement) enregistrée comme observation',
  $q$WITH i AS (INSERT INTO inv.stand_observation (organization_id, property_id, stand_state_id, observation_type, value_status, value_class_as_written, value_numeric, value_unit, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'WINDTHROW', 'CLASS_AS_WRITTEN', 'chablis épars (test)', NULL, NULL, NULL, 'MEDIUM'),
            ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'SLENDERNESS', 'VALUE', NULL, 92, 'ratio', 'H/D sur 5 tiges (test)', 'LOW') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '2');
SELECT th.expect_error('D2A-13b', 'Jugement « INSTABLE » refusé comme observation (diagnostic D3)',
  $q$INSERT INTO inv.stand_observation (organization_id, property_id, stand_state_id, observation_type, value_status, value_class_as_written, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'ROOTING_STABILITY', 'CLASS_AS_WRITTEN', ' instable ', 'LOW')$q$, '23514');
SELECT th.expect_error('D2A-13c', 'Type « STABLE » / « UNSTABLE » inexistant',
  $q$INSERT INTO inv.stand_observation (organization_id, property_id, stand_state_id, observation_type, value_status, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'UNSTABLE', 'UNKNOWN', 'LOW')$q$, '23514');
SELECT th.expect_error('D2A-13d', 'Valeur numérique sans unité refusée',
  $q$INSERT INTO inv.stand_observation (organization_id, property_id, stand_state_id, observation_type, value_status, value_numeric, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'LEAN', 'VALUE', 12, 'clinomètre', 'LOW')$q$, '23514');
SELECT th.expect_value('D2A-13e', 'Sous-étage : présence, recouvrement, hauteur et libellés dominants (structure, pas un relevé B1)',
  $q$WITH i AS (INSERT INTO inv.stand_observation (organization_id, property_id, stand_state_id, observation_type, value_status, value_numeric, value_unit, presence, height_class_as_written, dominant_labels_as_written, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'UNDERSTOREY', 'VALUE', 25, 'pct', true, '2–5 m', ARRAY['noisetier (tel qu''écrit)'], 'estimation visuelle (test)', 'LOW')
     RETURNING array_length(dominant_labels_as_written, 1)::text) SELECT * FROM i$q$, '1');
SELECT th.expect_error('D2A-13f', 'Libellés dominants réservés au sous-étage (pas de cortège sur une autre observation)',
  $q$INSERT INTO inv.stand_observation (organization_id, property_id, stand_state_id, observation_type, value_status, dominant_labels_as_written, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'GAP', 'UNKNOWN', ARRAY['ronce'], 'LOW')$q$, '23514');
SELECT th.expect_value('D2A-13g', 'Aucune table ni colonne de diagnostic de stabilité',
  $q$SELECT count(*)::text FROM information_schema.columns WHERE table_schema = 'inv' AND column_name ~ '(stable|instab|diagnos)'$q$, '0');
SELECT th.expect_value('D2A-14', 'Bois mort sans volume accepté (volume NULL, jamais 0)',
  $q$WITH i AS (INSERT INTO inv.stand_deadwood_observation (organization_id, property_id, stand_state_id, position, diameter_class_as_written, decomposition_stage_as_written, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'DOWNED', '> 30 cm', 'écorce décollée (test)', 'parcours (test)', 'LOW')
     RETURNING coalesce(volume_value::text, 'NULL') || '|' || coalesce(count_value::text, 'NULL')) SELECT * FROM i$q$, 'NULL|NULL');
SELECT th.expect_error('D2A-14b', 'Volume de bois mort sans unité ni nature refusé',
  $q$INSERT INTO inv.stand_deadwood_observation (organization_id, property_id, stand_state_id, position, volume_value, method, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'DOWNED', 3.5, 'x', 'LOW')$q$, '23514');
SELECT th.expect_error('D2A-14c', 'Bois mort sans méthode refusé',
  $q$INSERT INTO inv.stand_deadwood_observation (organization_id, property_id, stand_state_id, position, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'STANDING', 'LOW')$q$, '23502');

------------------------------------------------------------------------------
-- D2A-19 — arbres d'avenir : historique ; D2A-20 — pas de fausse validation humaine
------------------------------------------------------------------------------
INSERT INTO inv.crop_tree_event (id, organization_id, property_id, stand_state_id, tree_ref_as_written, event_status, event_on, basis, confidence) VALUES
  ('d2a20000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'A12 (griffe)', 'CANDIDATE', '2026-05-12', 'written_on_sheet', 'MEDIUM');
INSERT INTO inv.crop_tree_event (id, organization_id, property_id, stand_state_id, tree_ref_as_written, event_status, event_on, basis, decided_by, decided_at, confidence) VALUES
  ('d2a20000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'A12 (griffe)', 'SELECTED', '2026-05-12', 'human_decision',
   '00000000-0000-0000-0000-0000000000a3', '2001-01-01', 'MEDIUM');
INSERT INTO inv.crop_tree_event (id, organization_id, property_id, stand_state_id, tree_ref_as_written, event_status, event_on, reason_as_written, basis, confidence) VALUES
  ('d2a20000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000001', 'A12 (griffe)', 'REMOVED_FROM_SELECTION', '2026-09-20', 'cassure de cime (test)', 'written_on_sheet', 'MEDIUM');
SELECT th.expect_value('D2A-19', 'Historique d''arbre d''avenir : trois événements conservés dans l''ordre',
  $q$SELECT string_agg(event_status, '>' ORDER BY event_on, id) FROM inv.crop_tree_event WHERE property_id = 'd2a00000-0000-0000-0000-0000000000a1' AND tree_ref_as_written = 'A12 (griffe)'$q$,
  'CANDIDATE>SELECTED>REMOVED_FROM_SELECTION');
SELECT th.expect_error('D2A-19b', 'Modifier un événement passé refusé (application)',
  $q$UPDATE inv.crop_tree_event SET event_status = 'SELECTED' WHERE id = 'd2a20000-0000-0000-0000-000000000003'$q$, '42501');
SELECT th.expect_value('D2A-19c', 'Identité d''arbre entre campagnes non imposée (aucune identité déduite)',
  $q$SELECT count(*) FILTER (WHERE tree_identity_ref IS NOT NULL) || '/' || count(*) FROM inv.crop_tree_event WHERE property_id = 'd2a00000-0000-0000-0000-0000000000a1'$q$, '0/3');
SELECT th.expect_value('D2A-20', 'Décision humaine : auteur et date posés par la base (pas l''auteur déclaré par le client)',
  $q$SELECT decided_by::text || '|' || (decided_at > '2001-01-02')::text FROM inv.crop_tree_event WHERE id = 'd2a20000-0000-0000-0000-000000000002'$q$,
  '00000000-0000-0000-0000-0000000000a2|true');
SELECT th.expect_value('D2A-20b', 'HUMAN_VALIDATED : validateur et date posés par la base (pas le validateur déclaré)',
  $q$WITH i AS (INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, validation_status, validated_by, validated_at)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'USER_DECLARED', 'saisie bureau (test)', '2026-06-01', 'LOW',
             'HUMAN_VALIDATED', '00000000-0000-0000-0000-0000000000a3', '2001-01-01') RETURNING validated_by::text || '|' || (validated_at > '2001-01-02')::text) SELECT * FROM i$q$,
  '00000000-0000-0000-0000-0000000000a2|true');
SELECT th.expect_error('D2A-20c', 'UNREVIEWED avec un validateur déclaré refusé',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, validated_by, validated_at)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'USER_DECLARED', 'x', '2026-06-01', 'LOW',
             '00000000-0000-0000-0000-0000000000a3', now())$q$, '23514');
RESET ROLE;
SET LOCAL ROLE foret_owner;
SELECT th.expect_error('D2A-20d', 'Propriétaire (import) : HUMAN_VALIDATED sans validateur refusé',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, validation_status)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'HISTORICAL_IMPORT', 'Feuille 1!A1', '2024-05-01', 'LOW', 'HUMAN_VALIDATED')$q$, '23514');
RESET ROLE;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

------------------------------------------------------------------------------
-- D2A-24 — note brute ; D2A-26 à D2A-29 — corrections, immuabilité, nouvelle observation
------------------------------------------------------------------------------
SELECT th.expect_value('D2A-24', 'Note brute conservée à l''identique (retours à la ligne, guillemets, symboles)',
  $q$SELECT (notes_raw = 'Ligne 1' || chr(10) || 'Ligne 2 : « remarque » ; 50% ?')::text FROM inv.stand_state WHERE id = 'd2a10000-0000-0000-0000-000000000001'$q$, 'true');
SELECT th.expect_error('D2A-24b', 'Réécriture de la note brute refusée (application)',
  $q$UPDATE inv.stand_state SET notes_raw = 'réécrit' WHERE id = 'd2a10000-0000-0000-0000-000000000001'$q$, '42501');
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, source_attachment_id, source_locator, date_as_written,
                                         structure_as_written, confidence, supersedes_id, supersede_reason)
     VALUES ('d2a10000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001',
             'DOCUMENTARY', '10000000-0000-0000-0000-0000000000a1', 'PSG p. 9 (test)', '2015', 'futaie régulière (déclaré PSG, test)', 'LOW',
             'd2a10000-0000-0000-0000-000000000002', 'faute de frappe sur la structure');
SELECT th.expect_value('D2A-26', 'Correction de saisie : nouvel enregistrement qui cite l''ancien ; l''ancien est clos par la base',
  $q$SELECT '1|' || (SELECT (superseded_at IS NOT NULL)::text FROM inv.stand_state WHERE id = 'd2a10000-0000-0000-0000-000000000002')
            || '|' || (SELECT count(*) FROM inv.stand_state_active WHERE id IN ('d2a10000-0000-0000-0000-000000000002', 'd2a10000-0000-0000-0000-000000000003'))$q$, '1|true|1');
SELECT th.expect_error('D2A-26b', 'Seconde correction du même enregistrement refusée (chaîne linéaire)',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, date_as_written, confidence, supersedes_id, supersede_reason)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'DOCUMENTARY', 'PSG p. 9', '2015', 'LOW',
             'd2a10000-0000-0000-0000-000000000002', 'autre correction')$q$, '23514');
SELECT th.expect_error('D2A-26c', 'Correction sans motif refusée',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, date_as_written, confidence, supersedes_id)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'DOCUMENTARY', 'PSG p. 9', '2015', 'LOW',
             'd2a10000-0000-0000-0000-000000000003')$q$, '23514');
SELECT th.expect_error('D2A-26d', 'superseded_at fourni par le client refusé',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, date_as_written, confidence, superseded_at)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'DOCUMENTARY', 'PSG p. 9', '2015', 'LOW', now())$q$, '42501');
SELECT th.expect_error('D2A-26e', 'Correction d''une observation vers un autre état refusée',
  $q$INSERT INTO inv.stand_health_observation (organization_id, property_id, stand_state_id, scope, symptom_as_written, agent_status, affected_status, confidence, supersedes_id, supersede_reason)
     SELECT organization_id, property_id, 'd2a10000-0000-0000-0000-000000000003', scope, symptom_as_written, agent_status, affected_status, confidence, id, 'déplacement'
       FROM inv.stand_health_observation WHERE stand_state_id = 'd2a10000-0000-0000-0000-000000000001' AND agent_status = 'UNKNOWN'$q$, '23514');
INSERT INTO inv.stand_health_observation (organization_id, property_id, stand_state_id, scope, symptom_as_written, agent_status, affected_status, confidence, supersedes_id, supersede_reason)
     SELECT organization_id, property_id, stand_state_id, scope, 'rougissement d''aiguilles en cime (test)', agent_status, affected_status, confidence, id, 'précision du symptôme'
       FROM inv.stand_health_observation WHERE stand_state_id = 'd2a10000-0000-0000-0000-000000000001' AND agent_status = 'UNKNOWN';
SELECT th.expect_value('D2A-26f', 'Correction d''une observation dans le même état acceptée ; l''ancienne reste consultable, close',
  $q$SELECT count(*) || '|' || count(*) FILTER (WHERE superseded_at IS NOT NULL) || '|' || count(*) FILTER (WHERE supersedes_id IS NOT NULL)
     FROM inv.stand_health_observation WHERE stand_state_id = 'd2a10000-0000-0000-0000-000000000001'$q$, '3|1|1');
SELECT th.expect_error('D2A-28', 'Observation rattachée à un état remplacé refusée',
  $q$INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, quality_value_as_written, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-000000000002', 'STAND', 'moyenne', 'LOW')$q$, '23514');
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, structure_as_written, confidence)
     VALUES ('d2a10000-0000-0000-0000-000000000004', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001',
             'd2a00006-0000-0000-0000-000000000002', 'd2a00007-0000-0000-0000-000000000002', 'FIELD_OBSERVATION', 'futaie régulière (test, visite 2)', 'MEDIUM');
SELECT th.expect_value('D2A-29', 'Nouvelle observation de terrain (autre visite) : nouvel état, l''ancien reste actif',
  $q$SELECT '1|' || (SELECT count(*) FROM inv.stand_state_active WHERE management_unit_version_id = 'd2a00003-0000-0000-0000-000000000001' AND source_kind = 'FIELD_OBSERVATION')$q$, '1|2');
SELECT th.expect_error('D2A-30', 'Âge estimé sans méthode refusé',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, age_status, age_years)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'USER_DECLARED', 'x', '2026-06-01', 'LOW', 'ESTIMATED', 25)$q$, '23514');
SELECT th.expect_value('D2A-30b', 'Âge en intervalle accepté ; âge inconnu sans valeur accepté',
  $q$WITH i AS (INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, age_status, age_min_years, age_max_years, age_source_as_written)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'USER_DECLARED', 'x', '2026-06-01', 'LOW', 'RANGE', 15, 25, 'propriétaire (test)'),
            ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'USER_DECLARED', 'x', '2026-06-01', 'LOW', 'UNKNOWN', NULL, NULL, NULL) RETURNING 1)
     SELECT count(*)::text FROM i$q$, '2');
SELECT th.expect_error('D2A-30c', 'Âge inconnu avec une valeur refusé',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, age_status, age_years)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'USER_DECLARED', 'x', '2026-06-01', 'LOW', 'UNKNOWN', 0)$q$, '23514');
SELECT th.expect_error('D2A-31', 'Normalisation sans vocabulaire versionné refusée (D-9 ouverte)',
  $q$INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, structure_as_written, structure_normalized)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'USER_DECLARED', 'x', '2026-06-01', 'LOW', 'FR', 'REGULAR_HIGH_FOREST')$q$, '23514');
SELECT th.expect_value('D2A-31b', 'Normalisation avec vocabulaire versionné acceptée ; la valeur telle qu''écrite est conservée',
  $q$WITH i AS (INSERT INTO inv.stand_state (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, structure_as_written, structure_normalized, normalization_vocabulary)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'USER_DECLARED', 'x', '2026-06-01', 'LOW', 'FR', 'REGULAR_HIGH_FOREST', 'test_structure@1')
     RETURNING structure_as_written || '|' || structure_normalized) SELECT * FROM i$q$, 'FR|REGULAR_HIGH_FOREST');

------------------------------------------------------------------------------
-- D2A-17 / D2A-18 — succession : l'ancienne version garde ses états ; aucune redistribution
------------------------------------------------------------------------------
SELECT core.close_mu_version('d2a00003-0000-0000-0000-000000000001', '2027-01-01', 'Subdivision (test)') \g /dev/null
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis) VALUES
  ('d2a00003-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00002-0000-0000-0000-000000000002', 'd2a00001-0000-0000-0000-0000000000a1', 1, 1, '2027-01-01', 'U2', 'document'),
  ('d2a00003-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00002-0000-0000-0000-000000000003', 'd2a00001-0000-0000-0000-0000000000a1', 1, 1, '2027-01-01', 'U3', 'document');
WITH s AS (
  INSERT INTO core.management_unit_succession (id, organization_id, property_id, kind, effective_on, justification, basis)
  VALUES ('d2a00009-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'subdivision', '2027-01-01', 'Subdivision de test', 'document')
  RETURNING id, organization_id, property_id
)
INSERT INTO core.management_unit_succession_link (organization_id, property_id, succession_id, management_unit_version_id, role)
SELECT s.organization_id, s.property_id, s.id, x.v, x.r FROM s CROSS JOIN (VALUES ('d2a00003-0000-0000-0000-000000000001'::uuid, 'source'),
  ('d2a00003-0000-0000-0000-000000000002'::uuid, 'target'), ('d2a00003-0000-0000-0000-000000000003'::uuid, 'target')) x(v, r);
SELECT th.expect_value('D2A-17', 'Après subdivision : les états restent sur l''ancienne version (close, conservée)',
  $q$SELECT (SELECT count(*) FROM inv.stand_state WHERE management_unit_version_id = 'd2a00003-0000-0000-0000-000000000001') || '|' ||
            (SELECT valid_to::text FROM core.management_unit_version WHERE id = 'd2a00003-0000-0000-0000-000000000001')$q$, '8|2027-01-01');
SELECT th.expect_value('D2A-18', 'Aucune redistribution automatique : aucun état ni observation sur les nouvelles versions',
  $q$SELECT (SELECT count(*) FROM inv.stand_state WHERE management_unit_version_id IN ('d2a00003-0000-0000-0000-000000000002', 'd2a00003-0000-0000-0000-000000000003')) || '|' ||
            (SELECT count(*) FROM inv.assignment_target WHERE management_unit_version_id IN ('d2a00003-0000-0000-0000-000000000002', 'd2a00003-0000-0000-0000-000000000003'))$q$, '0|0');
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence)
     VALUES ('d2a10000-0000-0000-0000-000000000005', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-000000000001', 'USER_DECLARED', 'saisie tardive (test)', '2028-03-01', 'LOW');
SELECT th.expect_value('D2A-18b', 'Contrôle temporel : visite 2026 dans la validité ; année seule (« 2015 ») non convertie en date',
  $q$SELECT (SELECT temporal_status FROM inv.stand_state_temporal_check WHERE stand_state_id = 'd2a10000-0000-0000-0000-000000000001') || '|' ||
            (SELECT temporal_status FROM inv.stand_state_temporal_check WHERE stand_state_id = 'd2a10000-0000-0000-0000-000000000003')$q$, 'IN_VALIDITY|DATE_UNKNOWN');
SELECT th.expect_value('D2A-18c', 'Contrôle temporel : un état daté après la clôture reste sur sa version et est signalé OUTSIDE_VALIDITY',
  $q$SELECT temporal_status FROM inv.stand_state_temporal_check WHERE stand_state_id = 'd2a10000-0000-0000-0000-000000000005'$q$, 'OUTSIDE_VALIDITY');

------------------------------------------------------------------------------
-- D2A-21 / D2A-22 — RLS ; D2A-23 — pièces jointes
------------------------------------------------------------------------------
SELECT th.expect_value('D2A-21', 'RLS : A ne lit pas les états ni les observations de B',
  $q$SELECT (SELECT count(*) FROM inv.stand_state WHERE organization_id = '00000000-0000-0000-0000-0000000000b1') + (SELECT count(*) FROM inv.stand_state WHERE id = 'd2a10000-0000-0000-0000-0000000000b1') || ''$q$, '0');
SELECT th.expect_error('D2A-22', 'RLS / privilèges : A ne modifie pas un état de B',
  $q$UPDATE inv.stand_state SET notes_raw = 'piraté' WHERE id = 'd2a10000-0000-0000-0000-0000000000b1'$q$, '42501');
SELECT th.expect_error('D2A-22b', 'A ne supprime pas un état de B',
  $q$DELETE FROM inv.stand_state WHERE id = 'd2a10000-0000-0000-0000-0000000000b1'$q$, '42501');
SELECT th.expect_error('D2A-22c', 'A n''ajoute pas d''observation à un état de B',
  $q$INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, quality_value_as_written, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000b1', 'd2a00000-0000-0000-0000-0000000000b1', 'd2a10000-0000-0000-0000-0000000000b1', 'STAND', 'x', 'LOW')$q$, '42501');
SELECT th.expect_error('D2A-22d', 'A ne rattache pas une observation de son organisation à un état de B (même propriété exigée)',
  $q$INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, quality_value_as_written, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-0000000000b1', 'STAND', 'x', 'LOW')$q$, '23503');
SELECT th.expect_value('D2A-23', 'Pièce jointe de la même organisation liée à un état et à une observation',
  $q$WITH i AS (INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'stand_state', 'd2a10000-0000-0000-0000-000000000001'),
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'crop_tree_event', 'd2a20000-0000-0000-0000-000000000001') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '2');
SELECT th.expect_error('D2A-23b', 'Pièce jointe liée à un état d''une autre organisation refusée',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'stand_state', 'd2a10000-0000-0000-0000-0000000000b1')$q$, '23503');
SELECT th.expect_error('D2A-23c', 'Pièce jointe d''une autre organisation refusée',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000b1', 'stand_state', 'd2a10000-0000-0000-0000-000000000001')$q$, '42501');
SELECT th.expect_error('D2A-23d', 'Pièce jointe liée à une observation inexistante refusée',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'stand_health_observation', gen_random_uuid())$q$, '23503');
SELECT th.expect_value('D2A-23e', 'Non-régression D1-17 : lien vers une version d''UG et une révision de visite toujours accepté',
  $q$WITH i AS (INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'management_unit_version', 'd2a00003-0000-0000-0000-000000000001'),
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'field_visit_revision', 'd2a00007-0000-0000-0000-000000000001') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '2');
SELECT th.expect_error('D2A-23f', 'Non-régression D1-17 : version d''UG d''une autre organisation toujours refusée',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'management_unit_version', 'd2a00003-0000-0000-0000-0000000000b1')$q$, '23503');

-- Vue de B : ses propres lignes, aucune de A.
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('D2A-21b', 'RLS : B lit son état et aucun état, observation ou événement de A',
  $q$SELECT (SELECT count(*) FROM inv.stand_state WHERE property_id IN ('d2a00000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000b1')) || '|' ||
            ((SELECT count(*) FROM inv.stand_composition_entry) + (SELECT count(*) FROM inv.stand_health_observation) + (SELECT count(*) FROM inv.crop_tree_event)
             + (SELECT count(*) FROM inv.stand_state_temporal_check WHERE stand_state_id <> 'd2a10000-0000-0000-0000-0000000000b1'))$q$, '1|0');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

------------------------------------------------------------------------------
-- D2A-27 — garde d'immuabilité (propriétaire compris) : mutations, suppression, changement d'organisation
------------------------------------------------------------------------------
RESET ROLE;
SET LOCAL ROLE foret_owner;
SELECT th.expect_error('D2A-27', 'Propriétaire : modification silencieuse d''une valeur refusée',
  $q$UPDATE inv.stand_regeneration_observation SET density_value = 9999 WHERE stand_state_id = 'd2a10000-0000-0000-0000-000000000001' AND density_status = 'VALUE'$q$, '42501');
SELECT th.expect_error('D2A-27b', 'Propriétaire : suppression d''un état refusée',
  $q$DELETE FROM inv.stand_state WHERE id = 'd2a10000-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('D2A-27c', 'Propriétaire : changement d''organisation refusé',
  $q$UPDATE inv.stand_state SET organization_id = '00000000-0000-0000-0000-0000000000b1' WHERE id = 'd2a10000-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('D2A-27d', 'Propriétaire : réouverture d''un enregistrement remplacé refusée',
  $q$UPDATE inv.stand_state SET superseded_at = NULL WHERE id = 'd2a10000-0000-0000-0000-000000000002'$q$, '42501');
SELECT th.expect_error('D2A-27e', 'Propriétaire : suppression d''un événement d''arbre d''avenir refusée',
  $q$DELETE FROM inv.crop_tree_event WHERE id = 'd2a20000-0000-0000-0000-000000000001'$q$, '42501');
RESET ROLE;

------------------------------------------------------------------------------
-- E2E — scénario de DÉMONSTRATION (structure Combes « jeune futaie de Douglas » ; valeurs de TEST, non issues du terrain)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('d2a00002-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00001-0000-0000-0000-0000000000a1', 'TEST-JFD');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, label, basis) VALUES
  ('d2a00003-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00002-0000-0000-0000-0000000000e1', 'd2a00001-0000-0000-0000-0000000000a1', 1, 1, '2026-01-01',
   'TEST-JFD', 'Jeune futaie de Douglas — DÉMONSTRATION (valeurs de test)', 'document');
INSERT INTO core.field_visit (id, organization_id, property_id) VALUES ('d2a00006-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1');
INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, observed_on, observer_as_written, note) VALUES
  ('d2a00007-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00006-0000-0000-0000-0000000000e1', 1, '2026-06-15', 'TEST', 'Visite de démonstration (test)');
INSERT INTO inv.stand_state (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind,
                             origin_as_written, treatment_as_written, structure_as_written, development_stage_as_written, age_status, age_min_years, age_max_years, age_source_as_written,
                             notes_raw, confidence)
  VALUES ('d2a10000-0000-0000-0000-0000000000e1', '00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a00003-0000-0000-0000-0000000000e1',
          'd2a00006-0000-0000-0000-0000000000e1', 'd2a00007-0000-0000-0000-0000000000e1', 'FIELD_OBSERVATION',
          'plantation (TEST)', 'futaie régulière (TEST)', 'futaie régulière (TEST)', 'jeune futaie (TEST)', 'RANGE', 20, 30, 'déclaration (TEST)',
          'DONNÉES DE DÉMONSTRATION — ne proviennent pas du terrain', 'LOW');
INSERT INTO inv.stand_composition_entry (organization_id, property_id, stand_state_id, species_label_as_written, forestry_species_code, role, value_status, proportion_value, proportion_unit, proportion_basis, method, confidence) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-0000000000e1', 'Douglas (TEST)', 'pseudotsuga_menziesii', 'MAIN', 'VALUE', 85, 'pct', 'VISUAL_ESTIMATE', 'estimation visuelle (TEST)', 'LOW'),
  ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-0000000000e1', 'Chêne (TEST)', NULL, 'SECONDARY', 'VALUE', 15, 'pct', 'VISUAL_ESTIMATE', 'estimation visuelle (TEST)', 'LOW');
INSERT INTO inv.stand_regeneration_observation (organization_id, property_id, stand_state_id, species_label_as_written, origin, density_status, cover_pct, cover_method, confidence) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-0000000000e1', 'Douglas (TEST)', 'SEED', 'NOT_MEASURED', 5, 'estimation visuelle (TEST)', 'LOW');
INSERT INTO inv.stand_health_observation (organization_id, property_id, stand_state_id, scope, symptom_as_written, agent_status, affected_status, confidence) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-0000000000e1', 'STAND', 'aucun symptôme noté (TEST)', 'UNKNOWN', 'NOT_MEASURED', 'LOW');
INSERT INTO inv.stand_quality_observation (organization_id, property_id, stand_state_id, scope, species_label_as_written, quality_value_as_written, confidence) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-0000000000e1', 'SPECIES', 'Douglas (TEST)', 'élagage naturel faible (TEST)', 'LOW');
INSERT INTO inv.stand_observation (organization_id, property_id, stand_state_id, observation_type, value_status, value_class_as_written, confidence) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'd2a00000-0000-0000-0000-0000000000a1', 'd2a10000-0000-0000-0000-0000000000e1', 'WINDTHROW', 'CLASS_AS_WRITTEN', 'aucun chablis vu (TEST)', 'LOW');
SELECT th.expect_value('E2E-01', 'Démonstration : état + composition (2) + régénération + sanitaire + qualité + observation sur la version TEST',
  $q$SELECT (SELECT count(*) FROM inv.stand_state_active WHERE management_unit_version_id = 'd2a00003-0000-0000-0000-0000000000e1') || '|' ||
            (SELECT count(*) FROM inv.stand_composition_entry WHERE stand_state_id = 'd2a10000-0000-0000-0000-0000000000e1') || '|' ||
            (SELECT count(*) FROM inv.stand_regeneration_observation WHERE stand_state_id = 'd2a10000-0000-0000-0000-0000000000e1') || '|' ||
            (SELECT count(*) FROM inv.stand_health_observation WHERE stand_state_id = 'd2a10000-0000-0000-0000-0000000000e1') || '|' ||
            (SELECT count(*) FROM inv.stand_quality_observation WHERE stand_state_id = 'd2a10000-0000-0000-0000-0000000000e1') || '|' ||
            (SELECT count(*) FROM inv.stand_observation WHERE stand_state_id = 'd2a10000-0000-0000-0000-0000000000e1')$q$, '1|2|1|1|1|1');
SELECT th.expect_value('E2E-02', 'Démonstration : composition par base unique (VISUAL_ESTIMATE = 100) ; date effective de la visite dans la validité',
  $q$SELECT (SELECT string_agg(proportion_basis || '=' || proportion_sum::text, ',') FROM inv.stand_composition_by_basis WHERE stand_state_id = 'd2a10000-0000-0000-0000-0000000000e1') || '|' ||
            (SELECT temporal_status || ' ' || effective_date FROM inv.stand_state_temporal_check WHERE stand_state_id = 'd2a10000-0000-0000-0000-0000000000e1')$q$,
  'VISUAL_ESTIMATE=100.0000|IN_VALIDITY 2026-06-15');
SELECT th.expect_value('E2E-03', 'Démonstration : aucune donnée Combes réelle, aucun diagnostic, aucune recommandation produits (marqueur TEST partout)',
  $q$SELECT (SELECT count(*) FROM inv.stand_composition_entry WHERE stand_state_id = 'd2a10000-0000-0000-0000-0000000000e1' AND species_label_as_written NOT LIKE '%(TEST)') || '|' ||
            (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'inv' AND c.relname ~ '(diagnos|recommend)')$q$, '0|0');
RESET ROLE;

------------------------------------------------------------------------------
-- D2A-25 — l'inventaire historique (4B / 4C) n'est pas modifié ; D2A-32 audit
------------------------------------------------------------------------------
SELECT th.expect_value('D2A-25', 'Inventaire existant inchangé (campagnes hors test, révisions, comptages, mesures, valeurs historiques, affectations, résultats)',
  $q$SELECT string_agg(h.t || '=' || (h.h = n.h)::text, ',' ORDER BY h.t) FROM d2a_inv_hash h JOIN (
     SELECT 'inventory_campaign' AS t, md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) AS h FROM inv.inventory_campaign x WHERE x.code <> 'D2A_TEST' UNION ALL
     SELECT 'plot_revision', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.plot_revision x UNION ALL
     SELECT 'tally', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tally x UNION ALL
     SELECT 'tree_measurement', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.tree_measurement x UNION ALL
     SELECT 'historical_value', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.historical_value x UNION ALL
     SELECT 'assignment_group', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.assignment_group x UNION ALL
     SELECT 'computation_result', md5(coalesce(string_agg(x::text, '|' ORDER BY x::text), '')) FROM inv.computation_result x) n ON n.t = h.t$q$,
  'assignment_group=true,computation_result=true,historical_value=true,inventory_campaign=true,plot_revision=true,tally=true,tree_measurement=true');
SELECT th.expect_value('D2A-32', 'Audit : chaque insertion D2a et chaque clôture par correction sont journalisées',
  $q$SELECT (SELECT count(*) FROM audit.audit_event WHERE table_schema = 'inv' AND table_name = 'stand_state' AND operation = 'UPDATE' AND row_id = 'd2a10000-0000-0000-0000-000000000002') || '|' ||
            ((SELECT count(*) FROM audit.audit_event WHERE table_schema = 'inv' AND table_name LIKE 'stand_%' AND operation = 'INSERT') > 0)::text$q$, '1|true');

ROLLBACK;

-- Après annulation : aucune ligne laissée (le fichier est sans effet sur les autres suites).
SELECT th.expect_value('D2A-33', 'Fichier sans effet résiduel : aucune ligne D2a ni propriété de test après ROLLBACK',
  $q$SELECT (SELECT count(*) FROM inv.stand_state) + (SELECT count(*) FROM inv.crop_tree_event)
          + (SELECT count(*) FROM core.property WHERE id::text LIKE 'd2a00000-%') || ''$q$, '0');
