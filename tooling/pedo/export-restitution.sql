-- 5D-C2d : lecture des données pédologiques d'une propriété pour la restitution métier (LECTURE SEULE).
-- Chemin applicatif : rôle foret_app, contexte de l'utilisateur (app.set_context_for_subject), RLS et habilitations par
-- propriété (app.can_access_property). Aucun SECURITY DEFINER ajouté, aucune vue ou fonction créée.
-- La transaction se termine par ROLLBACK : rien n'est conservé, pas même la trace de contexte de session.
-- Variables : issuer, subject, org, property. Sortie : un objet JSON sur une ligne.
-- Aucune donnée n'est calculée ici : les valeurs sont relues telles qu'enregistrées (nombres en texte, sans arrondi).
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null
\pset tuples_only on
\pset format unaligned
WITH p AS (SELECT pr.id, pr.name FROM core.property pr WHERE pr.id = :'property'::uuid)
SELECT json_build_object(
  'spec', 'pedo-restitution-export/1',
  'propertyVisible', EXISTS (SELECT 1 FROM p),
  'property', (SELECT json_build_object('id', p.id, 'name', p.name) FROM p),
  'topography', coalesce((
    SELECT json_agg(json_build_object(
             'id', t.id, 'lineageId', t.lineage_id, 'supersedesId', t.supersedes_id, 'supersedeReason', t.supersede_reason,
             'supersededAt', t.superseded_at::text, 'recordedAt', t.recorded_at::text, 'recordedByName', u.display_name,
             'sourceKind', t.source_kind, 'sourceLocator', t.source_locator, 'hasSourceAttachment', t.source_attachment_id IS NOT NULL,
             'recordNumberAsWritten', t.record_number_as_written, 'locationAsWritten', t.location_as_written,
             'observedOn', t.observed_on::text, 'dateAsWritten', t.date_as_written, 'authorAsWritten', t.author_as_written,
             'managementUnitCode', mu.code, 'managementUnitVersionNo', mu.version_no,
             'fieldVisitId', t.field_visit_id, 'visitRevisionNo', vr.revision_no, 'visitObservedOn', vr.observed_on::text,
             'visitObserverAsWritten', vr.observer_as_written, 'soilObservationId', t.soil_observation_id,
             'slopeValue', t.slope_value::text, 'slopeUnit', t.slope_unit, 'slopeMethod', t.slope_method,
             'altitudeValue', t.altitude_value::text, 'altitudeUnit', t.altitude_unit, 'altitudeMethod', t.altitude_method,
             'aspectAsWritten', t.aspect_as_written, 'aspectAzimuthValue', t.aspect_azimuth_value::text, 'aspectAzimuthUnit', t.aspect_azimuth_unit,
             'slopePositionAsWritten', t.slope_position_as_written, 'topographicPositionAsWritten', t.topographic_position_as_written,
             'geologyAsWritten', t.geology_as_written, 'remarksRaw', t.remarks_raw, 'confidence', t.confidence)
           ORDER BY t.recorded_at, t.id)
      FROM core.site_topography_observation t
      LEFT JOIN core.management_unit_version mu ON mu.id = t.management_unit_version_id
      LEFT JOIN core.field_visit_revision vr ON vr.id = t.field_visit_revision_id
      LEFT JOIN core.app_user u ON u.id = t.recorded_by
     WHERE t.property_id = (SELECT id FROM p)), '[]'::json),
  'soilObservations', coalesce((
    SELECT json_agg(json_build_object(
             'id', o.id, 'lineageId', o.lineage_id, 'supersedesId', o.supersedes_id, 'supersedeReason', o.supersede_reason,
             'supersededAt', o.superseded_at::text, 'recordedAt', o.recorded_at::text, 'recordedByName', u.display_name,
             'sourceKind', o.source_kind, 'sourceLocator', o.source_locator, 'hasSourceAttachment', o.source_attachment_id IS NOT NULL,
             'labelAsWritten', o.observation_label_as_written, 'observationType', o.observation_type, 'observationTypeAsWritten', o.observation_type_as_written,
             'observedOn', o.observed_on::text, 'dateAsWritten', o.date_as_written, 'operatorAsWritten', o.operator_as_written,
             'managementUnitCode', mu.code, 'managementUnitVersionNo', mu.version_no,
             'fieldVisitId', o.field_visit_id, 'visitRevisionNo', vr.revision_no, 'visitObservedOn', vr.observed_on::text,
             'visitObserverAsWritten', vr.observer_as_written,
             'observedDepthStatus', o.observed_depth_status, 'observedDepthValue', o.observed_depth_value::text, 'observedDepthUnit', o.observed_depth_unit,
             'stoppingReason', o.stopping_reason, 'stoppingReasonAsWritten', o.stopping_reason_as_written,
             'waterTableStatus', o.water_table_status, 'waterTableDepthValue', o.water_table_depth_value::text, 'waterTableDepthUnit', o.water_table_depth_unit,
             'litterAsWritten', o.litter_as_written, 'humusAsWritten', o.humus_as_written, 'classificationAsWritten', o.classification_as_written,
             'classificationSourceAsWritten', o.classification_source_as_written, 'remarksRaw', o.remarks_raw, 'confidence', o.confidence)
           ORDER BY o.recorded_at, o.id)
      FROM core.soil_observation o
      LEFT JOIN core.management_unit_version mu ON mu.id = o.management_unit_version_id
      LEFT JOIN core.field_visit_revision vr ON vr.id = o.field_visit_revision_id
      LEFT JOIN core.app_user u ON u.id = o.recorded_by
     WHERE o.property_id = (SELECT id FROM p)), '[]'::json),
  'horizons', coalesce((
    SELECT json_agg(json_build_object(
             'id', h.id, 'lineageId', h.lineage_id, 'soilObservationId', h.soil_observation_id, 'parentLineageId', h.parent_lineage_id,
             'supersedesId', h.supersedes_id, 'supersedeReason', h.supersede_reason, 'supersededAt', h.superseded_at::text,
             'horizonOrder', h.horizon_order, 'upperDepthValue', h.upper_depth_value::text, 'lowerDepthValue', h.lower_depth_value::text,
             'depthUnit', h.depth_unit, 'lowerBoundaryStatus', h.lower_boundary_status, 'horizonCodeAsWritten', h.horizon_code_as_written,
             'colorAsWritten', h.color_as_written, 'munsellCode', h.munsell_code, 'textureAsWritten', h.texture_as_written, 'textureMethod', h.texture_method,
             'structureAsWritten', h.structure_as_written, 'coarseFragmentsAsWritten', h.coarse_fragments_as_written,
             'coarseFragmentsValue', h.coarse_fragments_value::text, 'coarseFragmentsUnit', h.coarse_fragments_unit, 'coarseFragmentsBasis', h.coarse_fragments_basis,
             'rootPresence', h.root_presence, 'carbonateStatus', h.carbonate_status, 'moistureAsWritten', h.moisture_as_written,
             'notesRaw', h.notes_raw, 'confidence', h.confidence)
           ORDER BY h.horizon_order, h.recorded_at, h.id)
      FROM core.soil_horizon h
     WHERE h.property_id = (SELECT id FROM p)), '[]'::json),
  'values', coalesce((
    SELECT json_agg(json_build_object(
             'id', v.id, 'lineageId', v.lineage_id, 'quantity', v.quantity, 'sourceEntity', v.source_entity,
             'sourceRecordId', v.source_record_id, 'sourceLineageId', v.source_lineage_id, 'sourceIsCurrent', s.superseded_at IS NULL AND s.id IS NOT NULL,
             'valueStatus', v.value_status, 'valueNumeric', v.value_numeric::text, 'unitCode', v.unit_code,
             'reasonCode', v.reason_code, 'missingCriteria', v.missing_criteria, 'inputsSnapshot', v.inputs_snapshot, 'inputsHash', v.inputs_hash,
             'intermediates', v.intermediates, 'assumptions', v.assumptions,
             'calculationContext', v.calculation_context, 'calculationFingerprint', v.calculation_fingerprint,
             'supersedesId', v.supersedes_id, 'supersedeReason', v.supersede_reason, 'supersededAt', v.superseded_at::text, 'recordedAt', v.recorded_at::text,
             'run', json_build_object('id', r.id, 'runAt', r.run_at::text, 'engineName', r.engine_name, 'engineVersion', r.engine_version, 'parameters', r.parameters),
             'method', json_build_object('code', m.method_code, 'version', m.method_version, 'title', m.title, 'kind', m.kind,
                                         'contentStatus', m.content_status, 'lifecycleStatus', m.lifecycle_status,
                                         'replacedBy', CASE WHEN mr.id IS NULL THEN NULL ELSE mr.method_code || '@' || mr.method_version END))
           ORDER BY v.recorded_at, v.id)
      FROM core.pedo_calculated_value v
      JOIN core.pedo_calculation_run r ON r.id = v.calculation_run_id
      JOIN ref.pedo_method_version m ON m.id = r.method_version_id
      LEFT JOIN ref.pedo_method_version mr ON mr.id = m.replaced_by_id
      LEFT JOIN core.site_topography_observation s ON s.id = v.source_record_id
     WHERE v.property_id = (SELECT id FROM p) AND v.source_entity = 'site_topography_observation'), '[]'::json)
);
ROLLBACK;
