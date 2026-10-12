-- Export brut d'une campagne pour le moteur 4C, lu par le chemin applicatif (foret_app, RLS active).
-- Une seule ligne JSON (RawCampaignExport). Décimaux exportés en texte (aucune conversion flottante).
-- Variables : issuer, subject, org, campaign_code.
\set ON_ERROR_STOP 1
\pset tuples_only on
\pset format unaligned
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null
WITH c AS (SELECT * FROM inv.inventory_campaign WHERE code = :'campaign_code'),
pr AS (SELECT r.* FROM inv.plot_active_revision r JOIN c ON r.campaign_id = c.id),
pv AS (SELECT v.* FROM ref.inventory_protocol_version v WHERE v.id IN (SELECT protocol_version_id FROM pr)),
conv AS (SELECT * FROM ref.dbh_class_convention WHERE status = 'ACTIVE'),
sch AS (SELECT s.* FROM ref.dbh_class_scheme s WHERE s.id IN (SELECT dbh_class_scheme_id FROM pv UNION SELECT scheme_id FROM conv))
SELECT json_build_object(
  'campaign', (SELECT json_build_object('id', id, 'code', code, 'propertyId', property_id, 'organizationId', organization_id) FROM c),
  'strata', coalesce((SELECT json_agg(json_build_object('id', s.id, 'label', s.label_as_written) ORDER BY s.label_as_written) FROM inv.stratum s JOIN c ON s.campaign_id = c.id), '[]'),
  'protocols', coalesce((SELECT json_agg(json_build_object('id', v.id, 'code', v.code, 'version', v.version, 'contentHash', v.content_hash, 'measurementMode', v.measurement_mode,
      'samplingMethod', v.sampling_method, 'slopeCorrection', v.slope_correction, 'areaFractionSemantics', v.area_fraction_semantics, 'heightMeasurement', v.height_measurement,
      'dbhClassSchemeId', v.dbh_class_scheme_id,
      'decisions', coalesce((SELECT json_agg(json_build_object('id', d.id, 'aspect', d.aspect, 'value', d.value, 'note', d.note, 'decidedBy', d.decided_by, 'decidedAt', d.decided_at, 'basis', d.basis, 'evidence', d.evidence) ORDER BY d.aspect)
                             FROM ref.protocol_version_decision d WHERE d.protocol_version_id = v.id), '[]')) ORDER BY v.code, v.version) FROM pv v), '[]'),
  'schemes', coalesce((SELECT json_agg(json_build_object('id', s.id, 'code', s.code, 'version', s.version, 'contentHash', s.content_hash,
      'classes', (SELECT json_agg(json_build_object('id', k.id, 'label', k.label_as_written, 'sortOrder', k.sort_order) ORDER BY k.sort_order) FROM ref.dbh_class k WHERE k.scheme_id = s.id)) ORDER BY s.code) FROM sch s), '[]'),
  'conventions', coalesce((SELECT json_agg(json_build_object('id', v.id, 'code', v.code, 'version', v.version, 'contentHash', v.content_hash, 'schemeId', v.scheme_id,
      'representativeRule', v.representative_rule, 'validatedBy', v.validated_by, 'validatedAt', v.validated_at,
      'values', (SELECT json_agg(json_build_object('classId', x.dbh_class_id, 'minCm', x.min_cm::text, 'maxCm', x.max_cm::text, 'representativeDbhCm', x.representative_dbh_cm::text)) FROM ref.dbh_class_convention_value x WHERE x.convention_id = v.id))) FROM conv v), '[]'),
  'estimators', coalesce((SELECT json_agg(json_build_object('id', e.id, 'code', e.code, 'version', e.version, 'contentHash', e.content_hash, 'definition', e.definition) ORDER BY e.code, e.version)
      FROM ref.estimator_definition e WHERE e.status = 'ACTIVE'), '[]'),
  'plots', coalesce((SELECT json_agg(json_build_object('plotId', r.plot_id, 'revisionId', r.id, 'revisionNo', r.revision_no, 'ref', r.source_locator,
      'stratumId', r.stratum_id, 'stratum', (SELECT label_as_written FROM inv.stratum WHERE id = r.stratum_id), 'protocolVersionId', r.protocol_version_id,
      'areaEnteredHa', r.area_entered_ha::text, 'radiusM', r.radius_m_entered::text, 'slopePct', r.slope_pct_entered::text, 'areaFraction', r.area_fraction_entered::text,
      'columns', coalesce((SELECT json_agg(json_build_object('id', x.id, 'labelId', x.species_label_id, 'label', l.label_as_written) ORDER BY x.source_locator)
                           FROM inv.plot_column x JOIN inv.species_label l ON l.id = x.species_label_id WHERE x.plot_revision_id = r.id), '[]'),
      'tallies', coalesce((SELECT json_agg(json_build_object('id', t.id, 'labelId', t.species_label_id, 'label', l.label_as_written, 'classId', t.dbh_class_id, 'classLabel', k.label_as_written, 'count', t.stem_count) ORDER BY t.source_locator)
                           FROM inv.tally t JOIN inv.species_label l ON l.id = t.species_label_id JOIN ref.dbh_class k ON k.id = t.dbh_class_id WHERE t.plot_revision_id = r.id), '[]'),
      'treeMeasurements', (SELECT count(*) FROM inv.tree_measurement m WHERE m.plot_revision_id = r.id)) ORDER BY r.source_locator) FROM pr r), '[]'),
  'plotDecisions', coalesce((SELECT json_agg(json_build_object('id', d.id, 'plotId', d.plot_id, 'decision', d.decision, 'reason', d.reason, 'decidedBy', d.decided_by, 'decidedAt', d.decided_at) ORDER BY d.id)
      FROM inv.plot_calculation_decision d WHERE d.superseded_at IS NULL AND d.plot_id IN (SELECT plot_id FROM pr)), '[]'),
  'confirmedInterpretations', coalesce((SELECT json_agg(json_build_object('id', i.id, 'labelId', i.species_label_id, 'label', l.label_as_written, 'aspect', i.aspect,
      'value', coalesce(i.species_code, i.stem_state), 'decidedBy', i.decided_by, 'decidedAt', i.decided_at) ORDER BY i.id)
      FROM inv.species_label_interpretation i JOIN inv.species_label l ON l.id = i.species_label_id
      WHERE i.status = 'confirmed' AND i.superseded_at IS NULL
        AND i.species_label_id IN (SELECT species_label_id FROM inv.plot_column x JOIN pr ON pr.id = x.plot_revision_id)), '[]')
);
ROLLBACK;
