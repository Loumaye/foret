-- Lot 4C-D5 — une convention de classes par grille dans une exécution (0044). S'exécute après step4_inventory.test.sql
-- (grilles T_GRID_10 41000000…01 et T_GRID_5 41000000…02, convention ACTIVE T_CONV_OK 41100000…02 sur T_GRID_10,
-- campagne 44000000…01, révision de placette 45000001…01). Tout est annulé (ROLLBACK).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;
-- Les auto-contrôles par mutations des lots antérieurs rejouent step4*.test.sql sur un état préalable SANS 0044 :
-- les tests CC n'y ont pas de sens (colonne absente) et sont alors sautés, explicitement.
SELECT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema = 'inv' AND table_name = 'computation_run' AND column_name = 'dbh_class_convention_ids') AS has_0044 \gset
\if :has_0044

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
-- Convention ACTIVE de la grille 5 (classes 5 et 10, ± 2,5 cm, centre) ; seconde convention ACTIVE de la grille 10 ; brouillon.
INSERT INTO ref.dbh_class_convention (id, scheme_id, organization_id, scope, code, version, representative_rule, rule_description, source_ref) VALUES
  ('41100000-0000-0000-0000-000000000051', '41000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_CONV5', 1, 'class_midpoint', 'Classe centrée de 5 cm (test)', '{"kind":"fixture_synthetic","ref":"4c-d5"}'),
  ('41100000-0000-0000-0000-000000000052', '41000000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_CONV10_BIS', 1, 'class_midpoint', 'Seconde convention de la grille 10 (test)', '{"kind":"fixture_synthetic","ref":"4c-d5"}'),
  ('41100000-0000-0000-0000-000000000053', '41000000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'organization', 'T_CONV5_DRAFT', 1, 'class_midpoint', 'Brouillon (test)', '{"kind":"fixture_synthetic","ref":"4c-d5"}');
INSERT INTO ref.dbh_class_convention_value (convention_id, dbh_class_id, min_cm, max_cm, representative_dbh_cm) VALUES
  ('41100000-0000-0000-0000-000000000051', '41000002-0000-0000-0000-000000000005', 2.5, 7.5, 5),
  ('41100000-0000-0000-0000-000000000051', '41000002-0000-0000-0000-000000000010', 7.5, 12.5, 10),
  ('41100000-0000-0000-0000-000000000052', '41000001-0000-0000-0000-000000000010', 7.5, 12.5, 10),
  ('41100000-0000-0000-0000-000000000052', '41000001-0000-0000-0000-000000000015', 12.5, 17.5, 15),
  ('41100000-0000-0000-0000-000000000052', '41000001-0000-0000-0000-000000000020', 17.5, 22.5, 20);
UPDATE ref.dbh_class_convention SET status = 'ACTIVE', validation_note = 'Convention confirmée (test 4C-D5)'
 WHERE id IN ('41100000-0000-0000-0000-000000000051', '41100000-0000-0000-0000-000000000052');

CREATE TEMP TABLE d5 (k text PRIMARY KEY, canon text, prov jsonb) ON COMMIT DROP;
INSERT INTO d5 VALUES
  ('both', '{"spec":"inputs-v1","d5":"both"}', '{"conventions":{"T_CONV5@1":{"id":"41100000-0000-0000-0000-000000000051"},"T_CONV_OK@1":{"id":"41100000-0000-0000-0000-000000000002"}}}'),
  ('one',  '{"spec":"inputs-v1","d5":"one"}',  '{"conventions":{"T_CONV_OK@1":{"id":"41100000-0000-0000-0000-000000000002"}}}'),
  ('none', '{"spec":"inputs-v1","d5":"none"}', '{}');
CREATE FUNCTION pg_temp.d5_run(p_key text, p_ids uuid[], p_single uuid DEFAULT NULL) RETURNS uuid LANGUAGE sql AS $f$
  INSERT INTO inv.computation_run (organization_id, property_id, campaign_id, engine_version, hash_spec_version, inputs_canonical, inputs_hash, provenance_snapshot, requested, dbh_class_convention_id, dbh_class_convention_ids)
  SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', 'test-d5', 'inputs-v1', canon,
         encode(sha256(convert_to(canon, 'UTF8')), 'hex'), prov, '{}', p_single, p_ids FROM d5 WHERE k = p_key RETURNING id
$f$;
-- Lecture dans une fonction VOLATILE (nouvel instantané) : l'exécution insérée par d5_run dans la même instruction est visible.
CREATE FUNCTION pg_temp.d5_card(p_id uuid) RETURNS text LANGUAGE sql VOLATILE AS $f$
  SELECT cardinality(dbh_class_convention_ids)::text FROM inv.computation_run WHERE id = p_id
$f$;

SELECT th.expect_value('CC01', 'Deux conventions ACTIVE de grilles différentes, égales à la provenance : exécution acceptée',
  $q$SELECT pg_temp.d5_card(pg_temp.d5_run('both', ARRAY['41100000-0000-0000-0000-000000000051', '41100000-0000-0000-0000-000000000002']::uuid[]))$q$, '2');
SELECT th.expect_value('CC02', 'G/ha COMPUTED dans une exécution à conventions par grille : accepté',
  $q$WITH r AS (INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, metric_code, status, value, unit, method_code, input_provenance)
     SELECT organization_id, property_id, campaign_id, id, '45000001-0000-0000-0000-000000000001', 'g_ha', 'COMPUTED', 0.4712, 'm2_ha', 'plot_basal_area_from_class_representative', '{}'
       FROM inv.computation_run WHERE engine_version = 'test-d5' AND cardinality(dbh_class_convention_ids) = 2 RETURNING status) SELECT status FROM r$q$, 'COMPUTED');
SELECT th.expect_error('CC03', 'Les deux formes à la fois (colonne historique et liste) refusées',
  $q$SELECT pg_temp.d5_run('one', ARRAY['41100000-0000-0000-0000-000000000051']::uuid[], '41100000-0000-0000-0000-000000000002')$q$, '23514');
SELECT th.expect_error('CC04', 'Convention citée deux fois refusée',
  $q$SELECT pg_temp.d5_run('one', ARRAY['41100000-0000-0000-0000-000000000002', '41100000-0000-0000-0000-000000000002']::uuid[])$q$, '23514');
SELECT th.expect_error('CC05', 'Deux conventions pour la même grille refusées (ambiguïté)',
  $q$SELECT pg_temp.d5_run('both', ARRAY['41100000-0000-0000-0000-000000000052', '41100000-0000-0000-0000-000000000002']::uuid[])$q$, '23514');
SELECT th.expect_error('CC06', 'Liste différente de la provenance du calcul refusée (une convention en trop)',
  $q$SELECT pg_temp.d5_run('one', ARRAY['41100000-0000-0000-0000-000000000051', '41100000-0000-0000-0000-000000000002']::uuid[])$q$, '23514');
SELECT th.expect_error('CC07', 'Liste sans provenance de conventions refusée',
  $q$SELECT pg_temp.d5_run('none', ARRAY['41100000-0000-0000-0000-000000000002']::uuid[])$q$, '23514');
SELECT th.expect_error('CC08', 'Convention encore DRAFT dans la liste refusée',
  $q$SELECT pg_temp.d5_run('both', ARRAY['41100000-0000-0000-0000-000000000053', '41100000-0000-0000-0000-000000000002']::uuid[])$q$, '23514');
SELECT th.expect_error('CC09', 'Valeur nulle dans la liste refusée',
  $q$SELECT pg_temp.d5_run('one', ARRAY[NULL, '41100000-0000-0000-0000-000000000002']::uuid[])$q$, '23514');
SELECT th.expect_value('CC10', 'Une seule convention en liste, égale à la provenance : acceptée',
  $q$SELECT pg_temp.d5_card(pg_temp.d5_run('one', ARRAY['41100000-0000-0000-0000-000000000002']::uuid[]))$q$, '1');
SELECT th.expect_error('CC11', 'Non-régression : G/ha COMPUTED sans aucune convention (liste vide) toujours refusé',
  $q$INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, metric_code, status, value, unit, method_code, input_provenance)
     VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '44000000-0000-0000-0000-000000000001', pg_temp.d5_run('none', '{}'::uuid[]),
             '45000001-0000-0000-0000-000000000001', 'g_ha', 'COMPUTED', 0.1, 'm2_ha', 'plot_basal_area_from_class_representative', '{}')$q$, '23514');
SELECT th.expect_error('CC12', 'Exécution immuable : la liste ne peut pas être modifiée après coup',
  $q$UPDATE inv.computation_run SET dbh_class_convention_ids = '{}' WHERE engine_version = 'test-d5'$q$, '42501');
ROLLBACK;
\else
\echo 'step4c_d5 : migration 0044 absente (état préalable d''un auto-contrôle) : tests CC01 à CC12 non exécutés'
\endif
