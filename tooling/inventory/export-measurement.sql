-- 5D-D2b.1 : lecture des entrées des calculs de mesure par le chemin applicatif (rôle foret_app, contexte, RLS).
-- Variables : issuer, subject, org, property, detail (uuid ou chaîne vide = toute la propriété).
-- Sortie : un objet JSON sur une ligne. Les instantanés d'entrée sont ceux que la base recalcule à l'insertion (0035).
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null
\pset tuples_only on
\pset format unaligned
WITH d AS (
  SELECT x.id, x.measured_quantity, x.reading_mode FROM inv.tree_measurement_detail x
   WHERE x.property_id = :'property'::uuid AND (:'detail' = '' OR x.id::text = :'detail')
), k AS (
  SELECT unnest(ARRAY['DIAMETER_FROM_CIRCUMFERENCE', 'READING_MEAN', 'THRESHOLD_STATUS', 'SIZE_CATEGORY']) AS kind
)
SELECT json_build_object(
  'organizationId', :'org',
  'propertyId', :'property',
  'propertyVisible', EXISTS (SELECT 1 FROM core.property p WHERE p.id = :'property'::uuid AND p.organization_id = :'org'::uuid),
  'methods', (SELECT json_object_agg(m.method_code || '@' || m.method_version,
                                     json_build_object('id', m.id, 'method_code', m.method_code, 'method_version', m.method_version, 'kind', m.kind,
                                                       'content_status', m.content_status, 'lifecycle_status', m.lifecycle_status, 'assumptions', m.assumptions))
                FROM ref.measurement_method_version m),
  'details', coalesce((SELECT json_agg(json_build_object('detailId', d.id, 'measuredQuantity', d.measured_quantity, 'readingMode', d.reading_mode,
                         'inputs', (SELECT json_object_agg(k.kind, inv.measurement_calc_input(d.id, k.kind)) FROM k),
                         'existing', (SELECT json_object_agg(v.calculation_kind, v.calculation_fingerprint)
                                        FROM (SELECT DISTINCT ON (v.calculation_kind) v.calculation_kind, v.calculation_fingerprint
                                                FROM inv.measurement_calculated_value v WHERE v.detail_id = d.id
                                               ORDER BY v.calculation_kind, v.recorded_at DESC, v.id) v)) ORDER BY d.id) FROM d), '[]'::json)
);
COMMIT;
