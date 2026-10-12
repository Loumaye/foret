-- 0020s — SPATIAL (5D-D1b). Géométrie propre à chaque version d'UG (MultiPolygon Lambert-93) et position d'une
-- révision de visite (Point Lambert-93), index GiST, rapports spatiaux à tolérance obligatoire (jamais bloquants).
-- N'utilise que des objets créés par 0020 ou antérieurs. Statut tant que PostGIS est absent :
-- NOT_EXECUTED_MISSING_POSTGIS.
-- Limite : la parcelle forestière n'est pas versionnée ; « version hors de sa parcelle » compare la géométrie de la
-- version à la géométrie courante de SA parcelle (version.forest_parcel_id), jamais à celle de l'identité.

SET ROLE foret_owner;

-- Versions d'UG ---------------------------------------------------------------------------------------------------
ALTER TABLE core.management_unit_version
  ADD COLUMN geom geo.multipolygon_l93,
  ADD COLUMN geometry_status text NOT NULL DEFAULT 'absent' CHECK (geometry_status IN ('absent', 'pending_gis_file', 'present')),
  ADD COLUMN geometry_note text,
  ADD COLUMN geo_import_feature_id uuid REFERENCES core.geo_import_feature(id),
  ADD COLUMN area_sig_ha double precision GENERATED ALWAYS AS (geo.area_ha(geom)) STORED;
ALTER TABLE core.management_unit_version
  ADD CONSTRAINT management_unit_version_geometry_status_consistent CHECK ((geometry_status = 'present') = (geom IS NOT NULL));
CREATE INDEX management_unit_version_geom_gix ON core.management_unit_version USING gist (geom);

-- Entité SIG citée : même organisation (la FK simple ne voit pas l'organisation).
CREATE FUNCTION core.check_mu_version_geo_feature() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF NEW.geo_import_feature_id IS NOT NULL AND NOT EXISTS (
       SELECT 1 FROM core.geo_import_feature f WHERE f.id = NEW.geo_import_feature_id AND f.organization_id = NEW.organization_id) THEN
    RAISE EXCEPTION 'Version d''UG : entité SIG % introuvable dans l''organisation', NEW.geo_import_feature_id USING ERRCODE = '23503';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER management_unit_version_c_geo_feature BEFORE INSERT ON core.management_unit_version FOR EACH ROW EXECUTE FUNCTION core.check_mu_version_geo_feature();

-- Les vues « v.* » exposent les nouvelles colonnes (ajoutées en fin de liste).
CREATE OR REPLACE VIEW core.mu_version_active WITH (security_invoker = true) AS
  SELECT v.* FROM core.management_unit_version v WHERE v.superseded_at IS NULL;

-- Révisions de visite ---------------------------------------------------------------------------------------------
ALTER TABLE core.field_visit_revision DROP CONSTRAINT field_visit_revision_position_needs_geometry;
ALTER TABLE core.field_visit_revision ADD COLUMN geom geo.point_l93;
ALTER TABLE core.field_visit_revision ADD CONSTRAINT field_visit_revision_position_geometry
  CHECK ((position_status = 'unknown') = (geom IS NULL));
CREATE INDEX field_visit_revision_geom_gix ON core.field_visit_revision USING gist (geom);

CREATE OR REPLACE VIEW core.field_visit_active_revision WITH (security_invoker = true) AS
  SELECT r.* FROM core.field_visit_revision r
   WHERE NOT EXISTS (SELECT 1 FROM core.field_visit_revision n WHERE n.supersedes_revision_id = r.id);

-- Rapports (droits de l'appelant : la RLS s'applique ; tolérance en m² obligatoire et ≥ 0) ---------------------------
CREATE FUNCTION core.require_tolerance(p_min_area_m2 double precision) RETURNS void
  LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF p_min_area_m2 IS NULL OR p_min_area_m2 < 0 THEN
    RAISE EXCEPTION 'Rapport spatial : tolérance (m²) obligatoire et positive ou nulle' USING ERRCODE = '22023';
  END IF;
END $$;

-- Enregistrements de version actifs dont la géométrie déborde de leur propre parcelle forestière.
CREATE FUNCTION core.check_mu_version_outside_parcel(p_property_id uuid, p_min_area_m2 double precision)
  RETURNS TABLE (management_unit_version_id uuid, management_unit_id uuid, version_no integer, code text,
                 forest_parcel_id uuid, outside_ha double precision)
  LANGUAGE plpgsql STABLE SET search_path = pg_catalog, public, pg_temp AS $$
BEGIN
  PERFORM core.require_tolerance(p_min_area_m2);
  RETURN QUERY
  SELECT v.id, v.management_unit_id, v.version_no, v.code, v.forest_parcel_id, ST_Area(ST_Difference(v.geom, fp.geom)) / 10000.0
    FROM core.management_unit_version v
    JOIN core.forest_parcel fp ON fp.id = v.forest_parcel_id
   WHERE v.property_id = p_property_id AND v.superseded_at IS NULL AND v.geom IS NOT NULL AND fp.geom IS NOT NULL
     AND ST_Area(ST_Difference(v.geom, fp.geom)) > p_min_area_m2;
END $$;

-- Chevauchements entre versions d'UG différentes valables à la date p_on (état actuel de la base).
CREATE FUNCTION core.check_mu_version_overlaps(p_property_id uuid, p_on date, p_min_area_m2 double precision)
  RETURNS TABLE (version_a uuid, code_a text, version_b uuid, code_b text, overlap_ha double precision)
  LANGUAGE plpgsql STABLE SET search_path = pg_catalog, public, pg_temp AS $$
BEGIN
  PERFORM core.require_tolerance(p_min_area_m2);
  IF p_on IS NULL THEN RAISE EXCEPTION 'Rapport spatial : date obligatoire' USING ERRCODE = '22023'; END IF;
  RETURN QUERY
  WITH v AS (SELECT * FROM core.management_unit_version
              WHERE property_id = p_property_id AND superseded_at IS NULL AND validity IS NOT NULL AND validity @> p_on AND geom IS NOT NULL)
  SELECT a.id, a.code, b.id, b.code, ST_Area(ST_Intersection(a.geom, b.geom)) / 10000.0
    FROM v a JOIN v b ON a.id < b.id AND a.management_unit_id <> b.management_unit_id AND ST_Intersects(a.geom, b.geom)
   WHERE ST_Area(ST_Intersection(a.geom, b.geom)) > p_min_area_m2;
END $$;

-- Trous : partie d'une parcelle forestière couverte par aucune version valable à p_on rattachée à cette parcelle.
CREATE FUNCTION core.check_mu_version_gaps(p_property_id uuid, p_on date, p_min_area_m2 double precision)
  RETURNS TABLE (forest_parcel_id uuid, code text, gap_ha double precision, gap geometry)
  LANGUAGE plpgsql STABLE SET search_path = pg_catalog, public, pg_temp AS $$
BEGIN
  PERFORM core.require_tolerance(p_min_area_m2);
  IF p_on IS NULL THEN RAISE EXCEPTION 'Rapport spatial : date obligatoire' USING ERRCODE = '22023'; END IF;
  RETURN QUERY
  SELECT fp.id, fp.code, ST_Area(d.gap) / 10000.0, d.gap
    FROM core.forest_parcel fp
    CROSS JOIN LATERAL (
      SELECT ST_Difference(fp.geom, coalesce(ST_Union(v.geom), ST_GeomFromText('POLYGON EMPTY', 2154))) AS gap
        FROM core.management_unit_version v
       WHERE v.forest_parcel_id = fp.id AND v.superseded_at IS NULL AND v.validity IS NOT NULL AND v.validity @> p_on AND v.geom IS NOT NULL
    ) d
   WHERE fp.property_id = p_property_id AND fp.geom IS NOT NULL AND ST_Area(d.gap) > p_min_area_m2;
END $$;

GRANT EXECUTE ON FUNCTION core.require_tolerance(double precision), core.check_mu_version_outside_parcel(uuid, double precision),
  core.check_mu_version_overlaps(uuid, date, double precision), core.check_mu_version_gaps(uuid, date, double precision) TO foret_app;

RESET ROLE;
