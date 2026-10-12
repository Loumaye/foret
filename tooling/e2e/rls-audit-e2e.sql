-- Contrôles RLS / audit / immuabilité sur la base Combes réellement chargée (chaîne de bout en bout).
-- Exécuté en super-utilisateur ; tout est fait dans une transaction ANNULÉE à la fin (organisation témoin
-- comprise) ; un objet JSON est produit sur la sortie standard.
\set ON_ERROR_STOP 1
\pset tuples_only on
\pset format unaligned
\set ORG '0f0f0f0f-0000-4000-8000-000000000001'
\set ORG2 '0e2e0000-0000-4000-8000-000000000001'

-- 1. Rôle applicatif sans contexte : aucune ligne visible (ou refus)
BEGIN;
CREATE TEMP TABLE r (k text PRIMARY KEY, v jsonb) ON COMMIT DROP;
GRANT ALL ON r TO foret_app;
SET LOCAL ROLE foret_app;
DO $$
DECLARE n bigint;
BEGIN
  SELECT (SELECT count(*) FROM inv.tally) + (SELECT count(*) FROM inv.plot) + (SELECT count(*) FROM inv.computation_result) + (SELECT count(*) FROM inv.historical_value) INTO n;
  INSERT INTO r VALUES ('no_context_visible_rows', to_jsonb(n));
EXCEPTION WHEN others THEN INSERT INTO r VALUES ('no_context_visible_rows', to_jsonb('ERROR ' || SQLSTATE));
END $$;
RESET ROLE;
SELECT v::text FROM r WHERE k = 'no_context_visible_rows' \gset nc_
COMMIT;

BEGIN;
CREATE TEMP TABLE r (k text PRIMARY KEY, v jsonb) ON COMMIT DROP;
GRANT ALL ON r TO foret_app;
INSERT INTO r VALUES ('no_context_visible_rows', :'nc_v'::jsonb);

-- 2. Organisation témoin (annulée en fin de transaction) : rien de Combes ne doit être visible
INSERT INTO core.organization (id, name) VALUES (:'ORG2', 'Organisation témoin E2E');
INSERT INTO core.app_user (id, email, display_name, auth_issuer, auth_subject)
  VALUES ('0e2e0000-0000-4000-8000-000000000002', 'temoin@e2e.invalid', 'Témoin E2E', 'urn:foret:local-dev', 'local|e2e-intruder');
INSERT INTO core.membership (organization_id, user_id, role) VALUES (:'ORG2', '0e2e0000-0000-4000-8000-000000000002', 'manager');
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('urn:foret:local-dev', 'local|e2e-intruder', :'ORG2') \g /dev/null
INSERT INTO r SELECT 'foreign_visible', jsonb_build_object(
  'core.property', (SELECT count(*) FROM core.property), 'core.cadastral_parcel', (SELECT count(*) FROM core.cadastral_parcel),
  'inv.inventory_campaign', (SELECT count(*) FROM inv.inventory_campaign), 'inv.stratum', (SELECT count(*) FROM inv.stratum),
  'inv.plot', (SELECT count(*) FROM inv.plot), 'inv.plot_revision', (SELECT count(*) FROM inv.plot_revision), 'inv.plot_column', (SELECT count(*) FROM inv.plot_column),
  'inv.tally', (SELECT count(*) FROM inv.tally), 'inv.species_label', (SELECT count(*) FROM inv.species_label),
  'inv.species_label_interpretation', (SELECT count(*) FROM inv.species_label_interpretation), 'inv.assignment_group', (SELECT count(*) FROM inv.assignment_group),
  'inv.historical_value', (SELECT count(*) FROM inv.historical_value), 'inv.import_batch', (SELECT count(*) FROM inv.import_batch),
  'inv.import_finding', (SELECT count(*) FROM inv.import_finding), 'inv.computation_run', (SELECT count(*) FROM inv.computation_run),
  'inv.computation_result', (SELECT count(*) FROM inv.computation_result),
  'ref.inventory_protocol_version (organisation pilote)', (SELECT count(*) FROM ref.inventory_protocol_version WHERE organization_id = '0f0f0f0f-0000-4000-8000-000000000001'),
  'ref.estimator_definition (organisation pilote)', (SELECT count(*) FROM ref.estimator_definition WHERE organization_id = '0f0f0f0f-0000-4000-8000-000000000001'),
  'audit.audit_event (organisation pilote)', (SELECT count(*) FROM audit.audit_event WHERE organization_id = '0f0f0f0f-0000-4000-8000-000000000001'));
-- Écriture dans l'organisation pilote depuis l'organisation témoin : refusée
DO $$
BEGIN
  INSERT INTO inv.species_label (organization_id, label_as_written) VALUES ('0f0f0f0f-0000-4000-8000-000000000001', 'Intrus');
  INSERT INTO r VALUES ('foreign_insert', '"ALLOWED"');
EXCEPTION WHEN others THEN INSERT INTO r VALUES ('foreign_insert', to_jsonb('ERROR ' || SQLSTATE));
END $$;
RESET ROLE;

-- 3. Compte d'import de l'organisation pilote : données visibles ; immuabilité des données brutes et des résultats
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('urn:foret:local-dev', 'local|import', :'ORG') \g /dev/null
INSERT INTO r SELECT 'own_visible', jsonb_build_object('inv.plot', (SELECT count(*) FROM inv.plot), 'inv.tally', (SELECT count(*) FROM inv.tally),
  'stems', (SELECT sum(stem_count) FROM inv.tally), 'inv.computation_run', (SELECT count(*) FROM inv.computation_run), 'inv.computation_result', (SELECT count(*) FROM inv.computation_result));
CREATE TEMP TABLE att (op text, outcome text) ON COMMIT DROP;
DO $$
DECLARE n bigint; t text;
BEGIN
  FOREACH t IN ARRAY ARRAY[
    'UPDATE inv.tally SET stem_count = stem_count + 1',
    'DELETE FROM inv.tally',
    'UPDATE inv.plot_revision SET area_entered_ha = 1 WHERE area_entered_ha IS NOT NULL',
    'UPDATE inv.historical_value SET value = 0 WHERE value IS NOT NULL',
    'UPDATE inv.computation_result SET value = 0 WHERE value IS NOT NULL',
    'DELETE FROM inv.computation_result',
    'UPDATE inv.computation_run SET inputs_hash = inputs_hash',
    'DELETE FROM inv.computation_run',
    'UPDATE audit.audit_event SET reason = ''x''',
    'DELETE FROM audit.audit_event'] LOOP
    BEGIN
      EXECUTE t;
      GET DIAGNOSTICS n = ROW_COUNT;
      INSERT INTO r VALUES ('attempt: ' || t, to_jsonb(CASE WHEN n = 0 THEN 'NO_ROW_AFFECTED' ELSE 'ROWS_AFFECTED ' || n END));
    EXCEPTION WHEN others THEN
      INSERT INTO r VALUES ('attempt: ' || t, to_jsonb('ERROR ' || SQLSTATE));
    END;
  END LOOP;
END $$;
INSERT INTO r SELECT 'own_visible_after_attempts', jsonb_build_object('inv.tally', (SELECT count(*) FROM inv.tally), 'stems', (SELECT sum(stem_count) FROM inv.tally),
  'inv.computation_result', (SELECT count(*) FROM inv.computation_result));
RESET ROLE;

-- 4. Audit : un événement INSERT par ligne chargée, auteur = compte qui a écrit
INSERT INTO r SELECT 'audit_inserts', jsonb_object_agg(t, jsonb_build_object('rows', n_rows, 'insert_events', n_ev, 'actors', actors)) FROM (
  SELECT t.t, (xpath('/row/c/text()', query_to_xml(format('SELECT count(*) AS c FROM inv.%I', t.t), false, true, '')))[1]::text::bigint AS n_rows,
         (SELECT count(*) FROM audit.audit_event e WHERE e.table_schema = 'inv' AND e.table_name = t.t AND e.operation = 'INSERT') AS n_ev,
         (SELECT jsonb_agg(DISTINCT u.auth_subject) FROM audit.audit_event e JOIN core.app_user u ON u.id = e.actor_user_id WHERE e.table_schema = 'inv' AND e.table_name = t.t AND e.operation = 'INSERT') AS actors
    FROM unnest(ARRAY['inventory_campaign', 'stratum', 'plot', 'plot_revision', 'plot_column', 'tally', 'historical_value', 'import_finding', 'assignment_group', 'computation_run', 'computation_result']) AS t(t)) x;
INSERT INTO r SELECT 'audit_other_operations_on_inv', coalesce((SELECT jsonb_object_agg(k, n) FROM (SELECT table_name || '/' || operation AS k, count(*) AS n FROM audit.audit_event WHERE table_schema = 'inv' AND operation <> 'INSERT' GROUP BY 1) x), '{}');
INSERT INTO r SELECT 'audit_events_without_actor_on_inv', to_jsonb((SELECT count(*) FROM audit.audit_event WHERE table_schema = 'inv' AND actor_user_id IS NULL));
INSERT INTO r SELECT 'decision_authors', jsonb_build_object(
  'protocol_version_decision', (SELECT jsonb_object_agg(d.aspect || '/' || d.basis || '/v' || v.version, u.auth_subject) FROM ref.protocol_version_decision d JOIN ref.inventory_protocol_version v ON v.id = d.protocol_version_id JOIN core.app_user u ON u.id = d.decided_by),
  'computation_run', (SELECT jsonb_agg(DISTINCT u.auth_subject) FROM inv.computation_run r2 JOIN core.app_user u ON u.id = r2.created_by));
SELECT jsonb_pretty(jsonb_object_agg(k, v)) FROM r;
ROLLBACK;
