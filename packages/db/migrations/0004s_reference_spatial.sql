-- 0004s — SPATIAL. Géométrie des communes (Lambert-93, valide, index GiST).
-- Statut Phase A : NOT_EXECUTED_MISSING_POSTGIS.

SET ROLE foret_owner;

ALTER TABLE ref.commune ADD COLUMN geom geo.multipolygon_l93;
CREATE INDEX commune_geom_gix ON ref.commune USING gist (geom);

-- Commune(s) en vigueur à une date contenant un point Lambert-93.
CREATE FUNCTION ref.communes_at(p_point geometry, p_date date) RETURNS SETOF ref.commune
  LANGUAGE sql STABLE AS $$
  SELECT c.* FROM ref.commune c
   WHERE c.validity @> p_date AND c.geom IS NOT NULL AND ST_Intersects(c.geom, p_point)
$$;
GRANT EXECUTE ON FUNCTION ref.communes_at(geometry, date) TO foret_app;

RESET ROLE;
