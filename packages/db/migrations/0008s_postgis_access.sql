-- 0008s — SPATIAL. Accès de l'application à PostGIS, indépendamment du search_path de l'appelant.
--
-- Cause du premier échec réel (Docker, PostGIS 3.4) :
--   0001 révoque tous les droits sur le schéma public (REVOKE ALL ON SCHEMA public FROM PUBLIC),
--   et 0001s installe PostGIS dans public. Le rôle foret_app n'a donc pas USAGE sur public :
--   PostgreSQL ignore alors ce schéma dans le search_path, et le corps SQL de geo.area_ha (relu avec
--   les droits et le search_path de l'appelant, ici lors de l'inlining dans la colonne générée
--   area_sig_ha) ne trouve plus ST_SRID : « function st_srid(public.geometry) does not exist ».
--   Qualifier les appels ne suffit pas : sans USAGE, public.ST_SRID serait refusé de la même façon.
--
-- Correction :
--   1. foret_app reçoit USAGE (et seulement USAGE, jamais CREATE) sur le schéma de PostGIS ;
--   2. geo.to_l93, geo.area_ha, geo.intersection_area_ha : appels PostGIS qualifiés (public.ST_*),
--      types qualifiés ; restent inlinables (pas de SET search_path) ;
--   3. les autres fonctions qui utilisent PostGIS ont un search_path figé (pg_catalog, public, pg_temp) :
--      elles ne dépendent plus du search_path de l'appelant. Leurs références au schéma métier
--      sont déjà qualifiées (core., geo., ref.).
-- 0001s est déjà appliquée sur des bases existantes : elle n'est pas modifiée (immuabilité).

DO $$
DECLARE s text;
BEGIN
  SELECT n.nspname INTO s FROM pg_extension e JOIN pg_namespace n ON n.oid = e.extnamespace WHERE e.extname = 'postgis';
  IF s IS NULL THEN RAISE EXCEPTION 'Extension postgis absente'; END IF;
  IF s <> 'public' THEN
    RAISE EXCEPTION 'PostGIS attendu dans le schéma public (installé par 0001s), trouvé dans %', s;
  END IF;
END $$;

GRANT USAGE ON SCHEMA public TO foret_app;

SET ROLE foret_owner;

CREATE OR REPLACE FUNCTION geo.to_l93(g public.geometry) RETURNS public.geometry
  LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
  SELECT CASE WHEN public.ST_SRID(g) = 0 THEN NULL ELSE public.ST_Transform(g, 2154) END
$$;

CREATE OR REPLACE FUNCTION geo.area_ha(g public.geometry) RETURNS double precision
  LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
  SELECT CASE WHEN public.ST_SRID(g) = 2154 THEN public.ST_Area(g) / 10000.0 ELSE NULL END
$$;

CREATE OR REPLACE FUNCTION geo.intersection_area_ha(a public.geometry, b public.geometry) RETURNS double precision
  LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE AS $$
  SELECT CASE WHEN public.ST_SRID(a) = 2154 AND public.ST_SRID(b) = 2154 AND public.ST_Intersects(a, b)
              THEN public.ST_Area(public.ST_Intersection(a, b)) / 10000.0 ELSE 0 END
$$;

ALTER FUNCTION ref.communes_at(public.geometry, date) SET search_path = pg_catalog, public, pg_temp;
ALTER FUNCTION core.import_geojson_polygon(uuid, text, text, boolean) SET search_path = pg_catalog, public, pg_temp;
ALTER FUNCTION core.check_mu_overlaps(uuid, double precision) SET search_path = pg_catalog, public, pg_temp;
ALTER FUNCTION core.check_forest_parcel_overlaps(uuid, double precision) SET search_path = pg_catalog, public, pg_temp;
ALTER FUNCTION core.check_mu_gaps(uuid, double precision) SET search_path = pg_catalog, public, pg_temp;
ALTER FUNCTION core.check_mu_outside_forest_parcel(uuid, double precision) SET search_path = pg_catalog, public, pg_temp;
ALTER FUNCTION core.check_mu_cadastral_coverage(uuid, double precision) SET search_path = pg_catalog, public, pg_temp;

RESET ROLE;
