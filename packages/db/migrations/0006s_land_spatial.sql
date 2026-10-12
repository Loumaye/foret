-- 0006s — SPATIAL. Géométries du foncier, surfaces SIG, contrôles topologiques, import GeoJSON.
-- Statut tant que PostGIS est absent : NOT_EXECUTED_MISSING_POSTGIS / IMPLEMENTED_NOT_RUNTIME_TESTED.
--
-- Toutes les surfaces utilisées par le moteur sont calculées sur la géométrie normalisée (EPSG:2154).
-- Les contrôles ne portent aucun seuil métier : la tolérance de bruit numérique (m²) est un argument
-- obligatoire, fourni par le paramétrage de l'organisation.

SET ROLE foret_owner;

-- Géométries et surfaces calculées -------------------------------------------------
ALTER TABLE core.cadastral_parcel
  ADD COLUMN geom geo.multipolygon_l93,
  ADD COLUMN geo_import_feature_id uuid REFERENCES core.geo_import_feature(id),
  ADD COLUMN area_sig_ha double precision GENERATED ALWAYS AS (geo.area_ha(geom)) STORED;
ALTER TABLE core.forest_parcel
  ADD COLUMN geom geo.multipolygon_l93,
  ADD COLUMN geo_import_feature_id uuid REFERENCES core.geo_import_feature(id),
  ADD COLUMN area_sig_ha double precision GENERATED ALWAYS AS (geo.area_ha(geom)) STORED;
ALTER TABLE core.management_unit
  ADD COLUMN geom geo.multipolygon_l93,
  ADD COLUMN geo_import_feature_id uuid REFERENCES core.geo_import_feature(id),
  ADD COLUMN area_sig_ha double precision GENERATED ALWAYS AS (geo.area_ha(geom)) STORED;

CREATE INDEX cadastral_parcel_geom_gix ON core.cadastral_parcel USING gist (geom);
CREATE INDEX forest_parcel_geom_gix ON core.forest_parcel USING gist (geom);
CREATE INDEX management_unit_geom_gix ON core.management_unit USING gist (geom);

-- Import GeoJSON (une géométrie) -----------------------------------------------------
-- Le CRS source vient de core.geo_import (déclaré à l'import, conservé). La géométrie originale
-- est conservée telle que reçue ; une réparation n'a lieu que si elle est explicitement autorisée,
-- et elle est alors consignée dans validity_fixes (à relire).
CREATE FUNCTION core.import_geojson_polygon(p_geo_import_id uuid, p_feature_ref text, p_geojson_geometry text, p_allow_repair boolean)
  RETURNS uuid LANGUAGE plpgsql AS $$
DECLARE
  v_import core.geo_import%ROWTYPE;
  v_srid   integer;
  v_orig   geometry;
  v_work   geometry;
  v_norm   geometry;
  v_fixes  jsonb := '[]'::jsonb;
  v_id     uuid;
BEGIN
  SELECT * INTO v_import FROM core.geo_import WHERE id = p_geo_import_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Import SIG inconnu ou inaccessible' USING ERRCODE = '42501';
  END IF;
  v_srid := substring(v_import.source_crs FROM '^EPSG:([0-9]+)$')::integer;
  v_orig := ST_SetSRID(ST_GeomFromGeoJSON(p_geojson_geometry), v_srid);
  v_work := v_orig;
  IF NOT ST_IsValid(v_work) THEN
    IF NOT p_allow_repair THEN
      RAISE EXCEPTION 'Géométrie invalide (%) : %', p_feature_ref, ST_IsValidReason(v_work) USING ERRCODE = '22023';
    END IF;
    v_fixes := v_fixes || jsonb_build_array(jsonb_build_object('fix', 'ST_MakeValid', 'reason', ST_IsValidReason(v_work)));
    v_work := ST_MakeValid(v_work);
  END IF;
  v_norm := ST_Multi(ST_CollectionExtract(ST_Transform(v_work, 2154), 3));
  IF ST_IsEmpty(v_norm) THEN
    RAISE EXCEPTION 'Aucun polygone exploitable (%)', p_feature_ref USING ERRCODE = '22023';
  END IF;
  IF NOT ST_IsValid(v_norm) THEN
    RAISE EXCEPTION 'Géométrie invalide après reprojection (%) : %', p_feature_ref, ST_IsValidReason(v_norm) USING ERRCODE = '22023';
  END IF;
  INSERT INTO core.geo_import_feature (organization_id, geo_import_id, original_feature_ref, original_geom, normalized_geom, validity_fixes)
  VALUES (v_import.organization_id, v_import.id, p_feature_ref, v_orig, v_norm, v_fixes)
  RETURNING id INTO v_id;
  RETURN v_id;
END $$;

-- Géométries réparées à relire.
CREATE VIEW core.geo_import_feature_review WITH (security_invoker = true) AS
  SELECT f.id, f.organization_id, f.geo_import_id, f.original_feature_ref, f.validity_fixes
    FROM core.geo_import_feature f
   WHERE jsonb_array_length(f.validity_fixes) > 0;

-- Contrôles topologiques (exécutés avec les droits de l'appelant : la RLS s'applique) ----------
CREATE FUNCTION core.check_mu_overlaps(p_property_id uuid, p_min_area_m2 double precision)
  RETURNS TABLE (mu_a uuid, code_a text, mu_b uuid, code_b text, overlap_ha double precision)
  LANGUAGE sql STABLE AS $$
  SELECT a.id, a.code, b.id, b.code, ST_Area(ST_Intersection(a.geom, b.geom)) / 10000.0
    FROM core.management_unit a
    JOIN core.management_unit b ON b.property_id = a.property_id AND a.id < b.id AND ST_Intersects(a.geom, b.geom)
   WHERE a.property_id = p_property_id AND a.status = 'active' AND b.status = 'active'
     AND ST_Area(ST_Intersection(a.geom, b.geom)) > p_min_area_m2
$$;

CREATE FUNCTION core.check_forest_parcel_overlaps(p_property_id uuid, p_min_area_m2 double precision)
  RETURNS TABLE (fp_a uuid, code_a text, fp_b uuid, code_b text, overlap_ha double precision)
  LANGUAGE sql STABLE AS $$
  SELECT a.id, a.code, b.id, b.code, ST_Area(ST_Intersection(a.geom, b.geom)) / 10000.0
    FROM core.forest_parcel a
    JOIN core.forest_parcel b ON b.property_id = a.property_id AND a.id < b.id AND ST_Intersects(a.geom, b.geom)
   WHERE a.property_id = p_property_id AND ST_Area(ST_Intersection(a.geom, b.geom)) > p_min_area_m2
$$;

-- Trous : partie d'une parcelle forestière couverte par aucune UG active.
CREATE FUNCTION core.check_mu_gaps(p_property_id uuid, p_min_area_m2 double precision)
  RETURNS TABLE (forest_parcel_id uuid, code text, gap_ha double precision, gap geometry)
  LANGUAGE sql STABLE AS $$
  SELECT fp.id, fp.code, ST_Area(d.gap) / 10000.0, d.gap
    FROM core.forest_parcel fp
    CROSS JOIN LATERAL (
      SELECT ST_Difference(fp.geom, coalesce(ST_Union(mu.geom), ST_GeomFromText('POLYGON EMPTY', 2154))) AS gap
        FROM core.management_unit mu
       WHERE mu.forest_parcel_id = fp.id AND mu.status = 'active' AND mu.geom IS NOT NULL
    ) d
   WHERE fp.property_id = p_property_id AND fp.geom IS NOT NULL AND ST_Area(d.gap) > p_min_area_m2
$$;

-- UG débordant de sa parcelle forestière.
CREATE FUNCTION core.check_mu_outside_forest_parcel(p_property_id uuid, p_min_area_m2 double precision)
  RETURNS TABLE (management_unit_id uuid, code text, outside_ha double precision)
  LANGUAGE sql STABLE AS $$
  SELECT mu.id, mu.code, ST_Area(ST_Difference(mu.geom, fp.geom)) / 10000.0
    FROM core.management_unit mu
    JOIN core.forest_parcel fp ON fp.id = mu.forest_parcel_id
   WHERE mu.property_id = p_property_id AND mu.geom IS NOT NULL AND fp.geom IS NOT NULL
     AND ST_Area(ST_Difference(mu.geom, fp.geom)) > p_min_area_m2
$$;

-- Entités sans géométrie.
CREATE FUNCTION core.check_missing_geometries(p_property_id uuid)
  RETURNS TABLE (entity_type text, entity_id uuid, code text)
  LANGUAGE sql STABLE AS $$
  SELECT 'cadastral_parcel', id, concat_ws(' ', insee_code, prefix, section, number) FROM core.cadastral_parcel WHERE property_id = p_property_id AND geom IS NULL
  UNION ALL SELECT 'forest_parcel', id, code FROM core.forest_parcel WHERE property_id = p_property_id AND geom IS NULL
  UNION ALL SELECT 'management_unit', id, code FROM core.management_unit WHERE property_id = p_property_id AND geom IS NULL AND status = 'active'
$$;

-- Surfaces SIG des liens UG ↔ parcelles cadastrales, et part d'UG non couverte par ses parcelles liées.
CREATE FUNCTION core.mu_cadastral_intersections(p_property_id uuid)
  RETURNS TABLE (link_id uuid, management_unit_id uuid, cadastral_parcel_id uuid, area_declared_ha numeric, area_sig_ha double precision)
  LANGUAGE sql STABLE AS $$
  SELECT l.id, l.management_unit_id, l.cadastral_parcel_id, l.area_declared_ha,
         CASE WHEN mu.geom IS NULL OR cp.geom IS NULL THEN NULL ELSE geo.intersection_area_ha(mu.geom, cp.geom) END
    FROM core.mu_cadastral_link l
    JOIN core.management_unit mu ON mu.id = l.management_unit_id
    JOIN core.cadastral_parcel cp ON cp.id = l.cadastral_parcel_id
   WHERE l.property_id = p_property_id
$$;

CREATE FUNCTION core.check_mu_cadastral_coverage(p_property_id uuid, p_min_area_m2 double precision)
  RETURNS TABLE (management_unit_id uuid, code text, uncovered_ha double precision)
  LANGUAGE sql STABLE AS $$
  SELECT mu.id, mu.code, ST_Area(d.rest) / 10000.0
    FROM core.management_unit mu
    CROSS JOIN LATERAL (
      SELECT ST_Difference(mu.geom, coalesce(ST_Union(cp.geom), ST_GeomFromText('POLYGON EMPTY', 2154))) AS rest
        FROM core.mu_cadastral_link l JOIN core.cadastral_parcel cp ON cp.id = l.cadastral_parcel_id
       WHERE l.management_unit_id = mu.id AND cp.geom IS NOT NULL
    ) d
   WHERE mu.property_id = p_property_id AND mu.geom IS NOT NULL AND mu.status = 'active' AND ST_Area(d.rest) > p_min_area_m2
$$;

-- Comparaison surface déclarée / surface SIG : écarts affichés, aucun verdict.
CREATE VIEW core.area_declared_vs_sig WITH (security_invoker = true) AS
  SELECT 'management_unit'::text AS level, mu.organization_id, mu.property_id, mu.id AS entity_id, mu.code,
         mu.area_declared_ha::double precision AS declared_ha, mu.area_sig_ha AS sig_ha,
         mu.area_sig_ha - mu.area_declared_ha::double precision AS diff_ha,
         CASE WHEN mu.area_declared_ha > 0 THEN (mu.area_sig_ha - mu.area_declared_ha::double precision) / mu.area_declared_ha::double precision END AS diff_ratio
    FROM core.management_unit mu
  UNION ALL
  SELECT 'forest_parcel', fp.organization_id, fp.property_id, fp.id, fp.code,
         fp.area_declared_ha::double precision, fp.area_sig_ha, fp.area_sig_ha - fp.area_declared_ha::double precision,
         CASE WHEN fp.area_declared_ha > 0 THEN (fp.area_sig_ha - fp.area_declared_ha::double precision) / fp.area_declared_ha::double precision END
    FROM core.forest_parcel fp
  UNION ALL
  SELECT 'cadastral_parcel', cp.organization_id, cp.property_id, cp.id, concat_ws(' ', cp.insee_code, cp.prefix, cp.section, cp.number),
         cp.area_cadastral_m2 / 10000.0, cp.area_sig_ha, cp.area_sig_ha - cp.area_cadastral_m2 / 10000.0,
         CASE WHEN cp.area_cadastral_m2 > 0 THEN (cp.area_sig_ha - cp.area_cadastral_m2 / 10000.0) / (cp.area_cadastral_m2 / 10000.0) END
    FROM core.cadastral_parcel cp
  UNION ALL
  SELECT 'property', p.organization_id, p.id, p.id, p.name,
         p.area_psg_declared_ha::double precision,
         (SELECT sum(mu.area_sig_ha) FROM core.management_unit mu WHERE mu.property_id = p.id AND mu.status = 'active'),
         (SELECT sum(mu.area_sig_ha) FROM core.management_unit mu WHERE mu.property_id = p.id AND mu.status = 'active') - p.area_psg_declared_ha::double precision,
         CASE WHEN p.area_psg_declared_ha > 0 THEN ((SELECT sum(mu.area_sig_ha) FROM core.management_unit mu WHERE mu.property_id = p.id AND mu.status = 'active') - p.area_psg_declared_ha::double precision) / p.area_psg_declared_ha::double precision END
    FROM core.property p;

GRANT EXECUTE ON FUNCTION core.import_geojson_polygon(uuid, text, text, boolean), core.check_mu_overlaps(uuid, double precision),
  core.check_forest_parcel_overlaps(uuid, double precision), core.check_mu_gaps(uuid, double precision),
  core.check_mu_outside_forest_parcel(uuid, double precision), core.check_missing_geometries(uuid),
  core.mu_cadastral_intersections(uuid), core.check_mu_cadastral_coverage(uuid, double precision) TO foret_app;
GRANT SELECT ON core.area_declared_vs_sig, core.geo_import_feature_review TO foret_app;

RESET ROLE;
