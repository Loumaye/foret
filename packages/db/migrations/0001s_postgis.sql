-- 0001s — SPATIAL. Exige l'extension PostGIS.
-- Statut Phase A : NOT_EXECUTED_MISSING_POSTGIS (extension absente de l'environnement).

CREATE EXTENSION IF NOT EXISTS postgis;

-- Le système de référence cible doit exister dans spatial_ref_sys.
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM spatial_ref_sys WHERE srid = 2154) THEN
    RAISE EXCEPTION 'EPSG:2154 (RGF93 v1 / Lambert-93) absent de spatial_ref_sys';
  END IF;
END $$;

SET ROLE foret_owner;

-- Géométries normalisées : Lambert-93, valides.
CREATE DOMAIN geo.multipolygon_l93 AS geometry(MultiPolygon, 2154)
  CHECK (VALUE IS NULL OR ST_IsValid(VALUE));
CREATE DOMAIN geo.point_l93 AS geometry(Point, 2154)
  CHECK (VALUE IS NULL OR ST_IsValid(VALUE));

-- Reprojection vers Lambert-93 (la géométrie source doit porter son SRID).
CREATE FUNCTION geo.to_l93(g geometry) RETURNS geometry
  LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
  SELECT CASE WHEN ST_SRID(g) = 0 THEN NULL ELSE ST_Transform(g, 2154) END
$$;

-- Surface en hectares, toujours calculée sur la géométrie normalisée.
CREATE FUNCTION geo.area_ha(g geometry) RETURNS double precision
  LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
  SELECT CASE WHEN ST_SRID(g) = 2154 THEN ST_Area(g) / 10000.0 ELSE NULL END
$$;

-- Surface d'intersection en hectares (deux géométries Lambert-93).
CREATE FUNCTION geo.intersection_area_ha(a geometry, b geometry) RETURNS double precision
  LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
  SELECT CASE WHEN ST_SRID(a) = 2154 AND ST_SRID(b) = 2154 AND ST_Intersects(a, b)
              THEN ST_Area(ST_Intersection(a, b)) / 10000.0 ELSE 0 END
$$;

GRANT EXECUTE ON FUNCTION geo.to_l93(geometry), geo.area_ha(geometry), geo.intersection_area_ha(geometry, geometry) TO foret_app;

RESET ROLE;
