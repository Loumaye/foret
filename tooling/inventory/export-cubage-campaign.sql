-- 5D-D2c lot F (partie F2, D2c.4) : export d'une campagne pour les moteurs de cubage, lu par le chemin applicatif (foret_app,
-- contexte de l'utilisateur, RLS active). Lecture seule (transaction annulée). Sortie : UN document JSON
-- (spécification « cubage-campaign-export/1 », correspondance dans packages/cubage/src/campaign-input.ts).
-- Variables : issuer, subject, org, campaign_code, estimator_id (identifiant ou chaîne vide : aucun estimateur choisi).
-- Aucune valeur n'est supposée : une donnée absente est exportée nulle.
\set ON_ERROR_STOP 1
\pset format unaligned
\pset tuples_only on
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null
CREATE TEMP TABLE x_c ON COMMIT DROP AS SELECT id, code, property_id, primary_protocol_version_id FROM inv.inventory_campaign WHERE code = :'campaign_code';
CREATE TEMP TABLE x_rev ON COMMIT DROP AS SELECT r.* FROM inv.plot_active_revision r WHERE r.campaign_id = (SELECT id FROM x_c);
CREATE TEMP TABLE x_cpv ON COMMIT DROP AS SELECT v.* FROM inv.campaign_protocol_version_current v WHERE v.campaign_id = (SELECT id FROM x_c);
CREATE TEMP TABLE x_pv ON COMMIT DROP AS
  SELECT CASE WHEN (SELECT count(*) FROM x_cpv) > 0 THEN (SELECT protocol_version_id FROM x_cpv)
              WHEN (SELECT primary_protocol_version_id FROM x_c) IS NOT NULL THEN (SELECT primary_protocol_version_id FROM x_c)
              WHEN (SELECT count(DISTINCT protocol_version_id) FROM x_rev) = 1 THEN (SELECT min(protocol_version_id::text)::uuid FROM x_rev) END AS id,
         CASE WHEN (SELECT count(*) FROM x_cpv) > 0 THEN 'CAMPAIGN_PROTOCOL'
              WHEN (SELECT primary_protocol_version_id FROM x_c) IS NOT NULL THEN 'PRIMARY_PROTOCOL'
              WHEN (SELECT count(DISTINCT protocol_version_id) FROM x_rev) = 1 THEN 'REVISIONS' ELSE 'NONE' END AS source;
CREATE TEMP TABLE x_prof ON COMMIT DROP AS
  SELECT p.* FROM ref.inventory_measurement_profile p
   WHERE ((SELECT count(*) FROM x_cpv) > 0 AND p.id = (SELECT measurement_profile_id FROM x_cpv))
      OR ((SELECT count(*) FROM x_cpv) = 0 AND p.protocol_version_id = (SELECT id FROM x_pv) AND p.status = 'ACTIVE');
CREATE TEMP TABLE x_tm ON COMMIT DROP AS SELECT t.* FROM inv.tree_measurement t WHERE t.plot_revision_id IN (SELECT id FROM x_rev);
CREATE TEMP TABLE x_mv ON COMMIT DROP AS
  SELECT DISTINCT a.method_version_id AS id FROM inv.volume_method_assignment_current a WHERE a.campaign_id = (SELECT id FROM x_c);

SELECT json_build_object(
  'spec', 'cubage-campaign-export/1',
  'campaign', (SELECT json_build_object('id', c.id, 'code', c.code, 'acquisition', (SELECT acquisition_kind FROM inv.campaign_acquisition WHERE campaign_id = c.id)) FROM x_c c),
  'protocol', json_build_object(
     'protocol_version_id', (SELECT id FROM x_pv),
     'protocol_ref', (SELECT v.code || '@' || v.version FROM ref.inventory_protocol_version v WHERE v.id = (SELECT id FROM x_pv)),
     'source', (SELECT source FROM x_pv),
     'sampling_method', (SELECT v.sampling_method FROM ref.inventory_protocol_version v WHERE v.id = (SELECT id FROM x_pv)),
     'slope_correction', (SELECT v.slope_correction FROM ref.inventory_protocol_version v WHERE v.id = (SELECT id FROM x_pv)),
     'mixed_protocols', (SELECT count(DISTINCT protocol_version_id) > 1 FROM x_rev)),
  'profile', json_build_object(
     'ref', (SELECT p.code || '@' || p.version FROM x_prof p WHERE (SELECT count(*) FROM x_prof) = 1),
     'nominal_height_status', (SELECT p.nominal_height_status FROM x_prof p WHERE (SELECT count(*) FROM x_prof) = 1),
     'nominal_height_value', (SELECT p.nominal_height_value FROM x_prof p WHERE (SELECT count(*) FROM x_prof) = 1),
     'nominal_height_unit', (SELECT p.nominal_height_unit FROM x_prof p WHERE (SELECT count(*) FROM x_prof) = 1),
     'thresholds', coalesce((SELECT json_agg(json_build_object('value', t.threshold_value, 'quantity', t.threshold_quantity, 'unit', t.threshold_unit, 'operator', t.operator) ORDER BY t.id)
                             FROM ref.measurement_profile_threshold t WHERE t.profile_id = (SELECT id FROM x_prof WHERE (SELECT count(*) FROM x_prof) = 1)), '[]'::json),
     'ambiguous', (SELECT count(*) > 1 FROM x_prof)),
  'exception_rules', coalesce((SELECT json_agg(json_build_object('ref', s.code || '@' || s.version || '#' || r.ord, 'reason', r.e ->> 'reason', 'min_height_m', (r.e ->> 'min_height_m')::numeric,
                                 'max_height_m', (r.e ->> 'max_height_m')::numeric, 'applies_to', r.e -> 'applies_to') ORDER BY r.ord)
                               FROM ref.measurement_exception_rule_set s CROSS JOIN LATERAL jsonb_array_elements(s.rules) WITH ORDINALITY AS r(e, ord)
                              WHERE s.id = (SELECT exception_rule_set_id FROM x_cpv)), '[]'::json),
  'estimator', (SELECT json_build_object('ref', d.code || '@' || d.version, 'definition', d.definition) FROM ref.estimator_definition d WHERE d.id::text = nullif(:'estimator_id', '')),
  'plots', coalesce((SELECT json_agg(json_build_object('plot_id', r.plot_id, 'revision_id', r.id, 'area_ha', r.area_entered_ha,
                       'protocol_sequence', (SELECT max(v.sequence_no) FROM inv.campaign_protocol_version v WHERE v.campaign_id = r.campaign_id AND v.protocol_version_id = r.protocol_version_id AND v.decided_at <= r.created_at)) ORDER BY r.plot_id)
                     FROM x_rev r), '[]'::json),
  'trees', coalesce((SELECT json_agg(json_build_object(
       'id', t.id, 'plot_id', r.plot_id,
       'species_code', (SELECT i.species_code FROM inv.species_label_interpretation i WHERE i.species_label_id = t.species_label_id AND i.aspect = 'species' AND i.status = 'confirmed' AND i.superseded_at IS NULL),
       'species_label', sl.label_as_written,
       'dbh_cm', t.dbh_cm, 'height_status', d.height_status, 'dbh_measure_height_m', t.dbh_measure_height_m, 'non_standard_reason', d.non_standard_reason, 'total_height_m', t.total_height_m,
       'recorded_at', (SELECT min(a.occurred_at) FROM audit.audit_event a WHERE a.table_schema = 'inv' AND a.table_name = 'tree_measurement' AND a.row_id = t.id::text AND a.operation = 'INSERT'),
       'borderline', (SELECT json_build_object('status', b.borderline_status, 'decision', b.decision, 'rule_ref', br.rule_code || '#' || b.borderline_rule_id, 'justification', b.justification)
                        FROM inv.tree_borderline_decision b JOIN ref.measurement_profile_borderline_rule br ON br.id = b.borderline_rule_id
                       WHERE b.tree_measurement_id = t.id AND NOT EXISTS (SELECT 1 FROM inv.tree_borderline_decision n WHERE n.supersedes_id = b.id)),
       'supplementary', coalesce((SELECT json_agg(json_build_object('quantity', s.quantity, 'value', s.value, 'value_unit', s.value_unit, 'per_length_unit', s.per_length_unit,
                                    'cut_kind', s.cut_kind, 'cut_diameter_value', s.cut_diameter_value, 'cut_diameter_unit', s.cut_diameter_unit, 'cut_description', s.cut_description,
                                    'provenance', s.provenance, 'method_description', s.method_description, 'source_reference', s.source_reference) ORDER BY s.quantity)
                                  FROM inv.tree_supplementary_measurement_current s WHERE s.tree_measurement_id = t.id), '[]'::json)) ORDER BY t.id)
     FROM x_tm t JOIN x_rev r ON r.id = t.plot_revision_id JOIN inv.species_label sl ON sl.id = t.species_label_id
     LEFT JOIN inv.tree_measurement_detail d ON d.tree_measurement_id = t.id), '[]'::json),
  'species', coalesce((SELECT json_agg(json_build_object('code', s.stable_code, 'group', s.species_group) ORDER BY s.stable_code) FROM ref.species s), '[]'::json),
  'units', coalesce((SELECT json_agg(json_build_object('code', u.code, 'kind', u.kind, 'factor', u.factor_to_canonical) ORDER BY u.code) FROM ref.unit u), '[]'::json),
  'bark_choice', (SELECT json_build_object('id', b.id, 'profile_code', b.profile_code, 'profile_version', b.profile_version, 'profile_kind', b.profile_kind,
                    'broadleaf_bark', b.broadleaf_bark, 'conifer_bark', b.conifer_bark, 'species_exceptions', b.species_exceptions)
                    FROM inv.campaign_bark_choice_current b WHERE b.campaign_id = (SELECT id FROM x_c)),
  'methods', coalesce((SELECT json_agg(to_jsonb(m) || jsonb_build_object('rounding_status', ro.rounding_status, 'rounding_rules', ro.rules, 'rounding_source_locator', ro.source_locator, 'rounding_note', ro.note) ORDER BY m.id)
                       FROM ref.volume_method_version m LEFT JOIN ref.volume_method_rounding ro ON ro.method_version_id = m.id WHERE m.id IN (SELECT id FROM x_mv)), '[]'::json),
  'qualifications', coalesce((SELECT json_agg(to_jsonb(q) ORDER BY q.id) FROM ref.volume_method_qualification q WHERE q.method_version_id IN (SELECT id FROM x_mv)), '[]'::json),
  'assignments', coalesce((SELECT json_agg(json_build_object('id', a.id, 'scope_kind', a.scope_kind, 'species_codes', a.species_codes, 'tree_group_code', a.tree_group_code,
                     'tree_measurement_ids', a.tree_measurement_ids, 'method_version_id', a.method_version_id, 'parameters', a.parameters, 'reason', a.reason,
                     'decided_by', a.decided_by, 'decided_at', a.decided_at) ORDER BY a.id)
                     FROM inv.volume_method_assignment_current a WHERE a.campaign_id = (SELECT id FROM x_c)), '[]'::json),
  'manual_volumes', coalesce((SELECT json_agg(json_build_object('tree_id', m.tree_measurement_id, 'value', m.value, 'unit', m.unit, 'volume_kind', m.volume_kind,
                     'volume_source_label', m.volume_source_label, 'bark_convention', m.bark_convention, 'top_cut_kind', m.top_cut_kind, 'top_cut_value_cm', m.top_cut_value_cm,
                     'top_cut_description', m.top_cut_description, 'note', m.note, 'entered_by', m.entered_by, 'entered_at', m.entered_at) ORDER BY m.id)
                     FROM inv.volume_manual_entry m WHERE m.campaign_id = (SELECT id FROM x_c) AND NOT EXISTS (SELECT 1 FROM inv.volume_manual_entry n WHERE n.supersedes_id = m.id)), '[]'::json),
  'unit_assignments', coalesce((SELECT json_agg(json_build_object('plot_id', a.plot_id, 'unit_ref', a.management_unit_version_id, 'decision_id', a.id) ORDER BY a.plot_id)
                     FROM inv.plot_management_unit_assignment_current a WHERE a.campaign_id = (SELECT id FROM x_c)), '[]'::json),
  'unit_areas', coalesce((SELECT json_agg(json_build_object('unit_ref', v.management_unit_version_id, 'area_ha', v.validated_area_ha) ORDER BY v.management_unit_version_id)
                     FROM inv.management_unit_area_validation_current v
                    WHERE v.management_unit_version_id IN (SELECT management_unit_version_id FROM inv.plot_management_unit_assignment_current WHERE campaign_id = (SELECT id FROM x_c))), '[]'::json),
  -- Lot F3 (décision du 2026-12-08) : groupes d'affectation 0011 EN VIGUEUR portant sur une placette de la campagne, au niveau UG ou
  -- version d'UG, avec leurs cibles et le rattachement 0040 en vigueur de la même placette. Lecture seule ; le moteur ne présente que
  -- les groupes confirmés, comme SUGGESTIONS (jamais un rattachement).
  'unit_suggestions', coalesce((SELECT json_agg(json_build_object('plot_id', g.plot_id, 'group_id', g.id, 'level', g.level, 'status', g.status, 'purpose', g.purpose,
                     'target_unit_id', coalesce(t.management_unit_id, tv.management_unit_id), 'target_unit_code', tu.code,
                     'target_version_id', t.management_unit_version_id, 'target_version_label', tv.code || ' v' || tv.version_no,
                     'decided_at', g.decided_at, 'decision_note', g.decision_note,
                     'link_version_id', l.management_unit_version_id, 'link_unit_id', lv.management_unit_id, 'link_version_label', lv.code || ' v' || lv.version_no)
                     ORDER BY g.plot_id, g.id, coalesce(t.management_unit_id, t.management_unit_version_id))
                     FROM inv.assignment_group g
                     LEFT JOIN inv.assignment_target t ON t.group_id = g.id
                     LEFT JOIN core.management_unit tu ON tu.id = t.management_unit_id
                     LEFT JOIN core.management_unit_version tv ON tv.id = t.management_unit_version_id
                     LEFT JOIN inv.plot_management_unit_assignment_current l ON l.plot_id = g.plot_id AND l.campaign_id = (SELECT id FROM x_c)
                     LEFT JOIN core.management_unit_version lv ON lv.id = l.management_unit_version_id
                    WHERE g.plot_id IN (SELECT plot_id FROM x_rev) AND g.superseded_at IS NULL AND g.level IN ('management_unit', 'management_unit_version')), '[]'::json),
  'protocol_versions', coalesce((SELECT json_agg(json_build_object('sequence', v.sequence_no, 'effective_at', v.decided_at) ORDER BY v.sequence_no)
                     FROM inv.campaign_protocol_version v WHERE v.campaign_id = (SELECT id FROM x_c)), '[]'::json)
);
ROLLBACK;
