-- 5D-C2c : lecture des données de la conversion de pente par le chemin applicatif (rôle foret_app, contexte, RLS).
-- Variables : issuer, subject, org, property, method_code, method_version. Sortie : un objet JSON sur une ligne.
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null
\pset tuples_only on
\pset format unaligned
WITH m AS (
  SELECT v.* FROM ref.pedo_method_version v WHERE v.method_code = :'method_code' AND v.method_version = :'method_version'
)
SELECT json_build_object(
  'organizationId', :'org',
  'propertyId', :'property',
  'propertyVisible', EXISTS (SELECT 1 FROM core.property p WHERE p.id = :'property'::uuid AND p.organization_id = :'org'::uuid),
  'method', (SELECT json_build_object('id', m.id, 'methodCode', m.method_code, 'methodVersion', m.method_version, 'kind', m.kind,
                                      'contentStatus', m.content_status, 'lifecycleStatus', m.lifecycle_status, 'produces', m.produces,
                                      'specification', m.specification) FROM m),
  'adopted', coalesce((SELECT core.pedo_method_is_adopted(:'org'::uuid, m.id) FROM m), false),
  'observations', coalesce((SELECT json_agg(json_build_object('id', t.id, 'lineageId', t.lineage_id, 'organizationId', t.organization_id,
                                      'propertyId', t.property_id, 'slopeValue', t.slope_value::text, 'slopeUnit', t.slope_unit,
                                      'slopeMethod', t.slope_method, 'observedOn', t.observed_on::text) ORDER BY t.id)
                              FROM core.site_topography_observation t
                             WHERE t.property_id = :'property'::uuid AND t.superseded_at IS NULL), '[]'::json),
  'existing', coalesce((SELECT json_agg(json_build_object('id', v.id, 'quantity', v.quantity, 'sourceRecordId', v.source_record_id,
                                      'sourceLineageId', v.source_lineage_id, 'calculationFingerprint', v.calculation_fingerprint) ORDER BY v.id)
                          FROM core.pedo_calculated_value v JOIN core.pedo_calculation_run r ON r.id = v.calculation_run_id JOIN m ON m.id = r.method_version_id
                         WHERE v.property_id = :'property'::uuid AND v.source_entity = 'site_topography_observation' AND v.superseded_at IS NULL), '[]'::json)
);
COMMIT;
