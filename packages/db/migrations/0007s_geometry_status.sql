-- 0007s — SPATIAL. Cohérence entre statut déclaré et géométrie réelle.
-- Statut tant que PostGIS est absent : NOT_EXECUTED_MISSING_POSTGIS.

SET ROLE foret_owner;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['cadastral_parcel', 'forest_parcel', 'management_unit'] LOOP
    EXECUTE format('ALTER TABLE core.%I ADD CONSTRAINT %I CHECK ((geometry_status = ''present'') = (geom IS NOT NULL))', t, t || '_geometry_status_consistent');
  END LOOP;
END $$;

-- Libellé des parcelles sans géométrie : commune nommée quand l'INSEE est absent (colonne créée en 0007).
CREATE OR REPLACE FUNCTION core.check_missing_geometries(p_property_id uuid)
  RETURNS TABLE (entity_type text, entity_id uuid, code text)
  LANGUAGE sql STABLE AS $$
  SELECT 'cadastral_parcel', id, concat_ws(' ', coalesce(insee_code, commune_name), prefix, section, number) FROM core.cadastral_parcel WHERE property_id = p_property_id AND geom IS NULL
  UNION ALL SELECT 'forest_parcel', id, code FROM core.forest_parcel WHERE property_id = p_property_id AND geom IS NULL
  UNION ALL SELECT 'management_unit', id, code FROM core.management_unit WHERE property_id = p_property_id AND geom IS NULL AND status = 'active'
$$;

RESET ROLE;
