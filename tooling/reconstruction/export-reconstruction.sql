-- Export JSON d'une reconstruction, lu avec le rôle applicatif (RLS active).
-- Variables : issuer, subject, org, property_name.
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null
\pset tuples_only on
\pset format unaligned
WITH p AS (SELECT * FROM core.property WHERE name = :'property_name' AND archived_at IS NULL)
SELECT json_build_object(
  'property', (SELECT row_to_json(x) FROM (SELECT id, name, department_code, psg_start, psg_end, area_psg_declared_ha, area_wooded_declared_ha, area_cadastral_declared_ha, declared_area_source FROM p) x),
  'owner', (SELECT json_agg(json_build_object('display_name', o.display_name, 'kind', o.kind, 'right', po.ownership_right)) FROM core.property_owner po JOIN core.owner o ON o.id = po.owner_id WHERE po.property_id = (SELECT id FROM p)),
  'owner_private_rows', (SELECT count(*) FROM core.owner_private),
  'source', (SELECT row_to_json(x) FROM (SELECT a.storage_key, a.sha256, a.size_bytes, a.sensitivity FROM core.attachment a WHERE a.id = (SELECT source_attachment_id FROM core.data_provenance WHERE property_id = (SELECT id FROM p) AND source_attachment_id IS NOT NULL LIMIT 1)) x),
  'cadastral', (SELECT json_agg(row_to_json(x) ORDER BY x.commune_name DESC, x.section, x.number::int) FROM (
      SELECT cp.commune_name, cp.insee_code, cp.prefix, cp.section, cp.number, cp.lieu_dit, cp.area_cadastral_m2, cp.area_wooded_declared_ha, cp.cadastral_nature, cp.geometry_status,
             (SELECT string_agg(fp.code, ', ' ORDER BY fp.code) FROM core.forest_parcel_cadastral_link l JOIN core.forest_parcel fp ON fp.id = l.forest_parcel_id WHERE l.cadastral_parcel_id = cp.id) AS forest_parcels,
             (SELECT count(*) FROM core.data_provenance d WHERE d.entity_id = cp.id) AS provenance_rows
        FROM core.cadastral_parcel cp WHERE cp.property_id = (SELECT id FROM p)) x),
  'forest_parcels', (SELECT json_agg(row_to_json(x) ORDER BY length(x.code), x.code) FROM (
      SELECT fp.code, fp.area_declared_ha, fp.geometry_status,
             (SELECT string_agg(cp.section || ' ' || cp.number, ', ' ORDER BY cp.section, cp.number::int) FROM core.forest_parcel_cadastral_link l JOIN core.cadastral_parcel cp ON cp.id = l.cadastral_parcel_id WHERE l.forest_parcel_id = fp.id) AS cadastral,
             (SELECT sum(mu.area_declared_ha) FROM core.management_unit mu WHERE mu.forest_parcel_id = fp.id) AS sum_mu_ha,
             (SELECT count(*) FROM core.management_unit mu WHERE mu.forest_parcel_id = fp.id) AS mu_count
        FROM core.forest_parcel fp WHERE fp.property_id = (SELECT id FROM p)) x),
  'units', (SELECT json_agg(row_to_json(x) ORDER BY length(x.fp), x.fp, x.type_num) FROM (
      SELECT fp.code AS fp, mu.code, mu.area_declared_ha, mu.stand_type_code, substring(mu.stand_type_code FROM 2)::int AS type_num, mu.stand_type_label, mu.geometry_status,
             (SELECT string_agg(cp.section || ' ' || cp.number, ', ') FROM core.mu_cadastral_link l JOIN core.cadastral_parcel cp ON cp.id = l.cadastral_parcel_id WHERE l.management_unit_id = mu.id) AS cadastral
        FROM core.management_unit mu JOIN core.forest_parcel fp ON fp.id = mu.forest_parcel_id WHERE mu.property_id = (SELECT id FROM p)) x),
  'declared_gap', (SELECT row_to_json(g) FROM core.property_declared_area_gap g WHERE g.property_id = (SELECT id FROM p)),
  'provenance_stats', (SELECT json_agg(row_to_json(x)) FROM (SELECT entity_type, method, count(*) AS n, array_agg(DISTINCT page ORDER BY page) AS pages FROM core.data_provenance WHERE property_id = (SELECT id FROM p) GROUP BY entity_type, method ORDER BY entity_type, method) x),
  'provenance_examples', (SELECT json_agg(row_to_json(x)) FROM (SELECT entity_type, field_name, value_text, page, locator, excerpt, method FROM core.data_provenance WHERE property_id = (SELECT id FROM p) AND field_name IN ('area_wooded_declared_ha', 'area_declared_ha', 'link', 'area_psg_declared_ha') ORDER BY entity_type, page LIMIT 400) x),
  'findings', (SELECT json_agg(row_to_json(x) ORDER BY x.kind, x.code) FROM (SELECT kind, code, message, details, pages, status, resolution_note FROM core.reconstruction_finding WHERE property_id = (SELECT id FROM p)) x),
  'checks', json_build_object(
     'geometry_statuses', (SELECT json_agg(DISTINCT s) FROM (SELECT geometry_status s FROM core.cadastral_parcel WHERE property_id = (SELECT id FROM p) UNION ALL SELECT geometry_status FROM core.forest_parcel WHERE property_id = (SELECT id FROM p) UNION ALL SELECT geometry_status FROM core.management_unit WHERE property_id = (SELECT id FROM p)) t),
     'entities_without_provenance', (SELECT count(*) FROM (
        SELECT id FROM core.cadastral_parcel WHERE property_id = (SELECT id FROM p) UNION ALL SELECT id FROM core.forest_parcel WHERE property_id = (SELECT id FROM p)
        UNION ALL SELECT id FROM core.management_unit WHERE property_id = (SELECT id FROM p) UNION ALL SELECT id FROM core.forest_parcel_cadastral_link WHERE property_id = (SELECT id FROM p)
        UNION ALL SELECT id FROM core.mu_cadastral_link WHERE property_id = (SELECT id FROM p)) e WHERE NOT EXISTS (SELECT 1 FROM core.data_provenance d WHERE d.entity_id = e.id)),
     'insee_filled', (SELECT count(*) FROM core.cadastral_parcel WHERE property_id = (SELECT id FROM p) AND insee_code IS NOT NULL),
     'insee_filled_with_user_statement', (SELECT count(*) FROM core.cadastral_parcel cp WHERE cp.property_id = (SELECT id FROM p) AND cp.insee_code IS NOT NULL
        AND EXISTS (SELECT 1 FROM core.data_provenance d WHERE d.entity_id = cp.id AND d.field_name = 'insee_code' AND d.method = 'user_statement' AND d.value_text = cp.insee_code)),
     'prefix_filled', (SELECT count(*) FROM core.cadastral_parcel WHERE property_id = (SELECT id FROM p) AND prefix IS NOT NULL),
     'user_statements', (SELECT json_agg(DISTINCT excerpt) FROM core.data_provenance WHERE property_id = (SELECT id FROM p) AND method = 'user_statement'),
     'audit_events', (SELECT count(*) FROM audit.audit_event WHERE actor_user_id = app.current_user_id())
  )
);
ROLLBACK;
