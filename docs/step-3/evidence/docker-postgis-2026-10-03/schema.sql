--
-- PostgreSQL database dump
--

\restrict SwYQGKjxqwDx9Ud6qwWlDVKe8gSeZ3MToIG7NTCqEV4rr5oaqedBjm3JeUXV9yp

-- Dumped from database version 16.4 (Debian 16.4-1.pgdg110+2)
-- Dumped by pg_dump version 16.15 (Debian 16.15-1.pgdg12+2)

SET statement_timeout = 0;
SET lock_timeout = 0;
SET idle_in_transaction_session_timeout = 0;
SET client_encoding = 'UTF8';
SET standard_conforming_strings = on;
SELECT pg_catalog.set_config('search_path', '', false);
SET check_function_bodies = false;
SET xmloption = content;
SET client_min_messages = warning;
SET row_security = off;

--
-- Name: app; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA app;


--
-- Name: audit; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA audit;


--
-- Name: core; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA core;


--
-- Name: geo; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA geo;


--
-- Name: gov; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA gov;


--
-- Name: meta; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA meta;


--
-- Name: ref; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA ref;


--
-- Name: btree_gist; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA public;


--
-- Name: EXTENSION btree_gist; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION btree_gist IS 'support for indexing common datatypes in GiST';


--
-- Name: citext; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS citext WITH SCHEMA public;


--
-- Name: EXTENSION citext; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION citext IS 'data type for case-insensitive character strings';


--
-- Name: pgcrypto; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA public;


--
-- Name: EXTENSION pgcrypto; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION pgcrypto IS 'cryptographic functions';


--
-- Name: postgis; Type: EXTENSION; Schema: -; Owner: -
--

CREATE EXTENSION IF NOT EXISTS postgis WITH SCHEMA public;


--
-- Name: EXTENSION postgis; Type: COMMENT; Schema: -; Owner: -
--

COMMENT ON EXTENSION postgis IS 'PostGIS geometry and geography spatial types and functions';


--
-- Name: attachment_kind; Type: TYPE; Schema: core; Owner: -
--

CREATE TYPE core.attachment_kind AS ENUM (
    'photo',
    'document',
    'cadastral_extract',
    'deed',
    'map',
    'gis_source',
    'export',
    'other'
);


--
-- Name: member_role; Type: TYPE; Schema: core; Owner: -
--

CREATE TYPE core.member_role AS ENUM (
    'platform_admin',
    'manager',
    'collaborator',
    'owner',
    'read_only'
);


--
-- Name: sensitivity; Type: TYPE; Schema: core; Owner: -
--

CREATE TYPE core.sensitivity AS ENUM (
    'public',
    'personal',
    'confidential'
);


--
-- Name: multipolygon_l93; Type: DOMAIN; Schema: geo; Owner: -
--

CREATE DOMAIN geo.multipolygon_l93 AS public.geometry(MultiPolygon,2154)
	CONSTRAINT multipolygon_l93_check CHECK (((VALUE IS NULL) OR public.st_isvalid(VALUE)));


--
-- Name: point_l93; Type: DOMAIN; Schema: geo; Owner: -
--

CREATE DOMAIN geo.point_l93 AS public.geometry(Point,2154)
	CONSTRAINT point_l93_check CHECK (((VALUE IS NULL) OR public.st_isvalid(VALUE)));


--
-- Name: can_access_property(uuid, text); Type: FUNCTION; Schema: app; Owner: -
--

CREATE FUNCTION app.can_access_property(p_property_id uuid, p_level text DEFAULT 'read'::text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT app.can_manage()
      OR EXISTS (
           SELECT 1 FROM core.property_access pa
             JOIN core.membership m ON m.id = pa.membership_id
            WHERE pa.property_id = p_property_id
              AND m.user_id = app.current_user_id()
              AND m.organization_id = app.current_org_id()
              AND m.revoked_at IS NULL
              AND (p_level = 'read' OR (pa.level = 'write' AND app.can_write())))
$$;


--
-- Name: can_manage(); Type: FUNCTION; Schema: app; Owner: -
--

CREATE FUNCTION app.can_manage() RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT coalesce(app.current_member_role() IN ('platform_admin', 'manager'), false);
$$;


--
-- Name: can_write(); Type: FUNCTION; Schema: app; Owner: -
--

CREATE FUNCTION app.can_write() RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT coalesce(app.current_member_role() IN ('platform_admin', 'manager', 'collaborator'), false);
$$;


--
-- Name: clear_context(); Type: FUNCTION; Schema: app; Owner: -
--

CREATE FUNCTION app.clear_context() RETURNS void
    LANGUAGE sql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  DELETE FROM app.session_context WHERE backend_pid = pg_backend_pid();
$$;


--
-- Name: current_member_role(); Type: FUNCTION; Schema: app; Owner: -
--

CREATE FUNCTION app.current_member_role() RETURNS core.member_role
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT role FROM app.session_context
   WHERE backend_pid = pg_backend_pid() AND xact_id = pg_current_xact_id_if_assigned();
$$;


--
-- Name: current_org_id(); Type: FUNCTION; Schema: app; Owner: -
--

CREATE FUNCTION app.current_org_id() RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT organization_id FROM app.session_context
   WHERE backend_pid = pg_backend_pid() AND xact_id = pg_current_xact_id_if_assigned();
$$;


--
-- Name: current_user_id(); Type: FUNCTION; Schema: app; Owner: -
--

CREATE FUNCTION app.current_user_id() RETURNS uuid
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT user_id FROM app.session_context
   WHERE backend_pid = pg_backend_pid() AND xact_id = pg_current_xact_id_if_assigned();
$$;


--
-- Name: set_context(uuid, uuid); Type: FUNCTION; Schema: app; Owner: -
--

CREATE FUNCTION app.set_context(p_user_id uuid, p_organization_id uuid) RETURNS core.member_role
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE
  v_role core.member_role;
BEGIN
  SELECT m.role INTO v_role
    FROM core.membership m
    JOIN core.app_user u ON u.id = m.user_id
    JOIN core.organization o ON o.id = m.organization_id
   WHERE m.user_id = p_user_id AND m.organization_id = p_organization_id
     AND m.revoked_at IS NULL AND u.disabled_at IS NULL AND o.archived_at IS NULL;
  IF v_role IS NULL THEN
    RAISE EXCEPTION 'Aucune appartenance active de l''utilisateur % à l''organisation %', p_user_id, p_organization_id
      USING ERRCODE = '42501';
  END IF;
  DELETE FROM app.session_context WHERE backend_pid = pg_backend_pid();
  INSERT INTO app.session_context (backend_pid, xact_id, user_id, organization_id, role)
  VALUES (pg_backend_pid(), pg_current_xact_id(), p_user_id, p_organization_id, v_role);
  RETURN v_role;
END $$;


--
-- Name: set_context_for_subject(text, text, uuid); Type: FUNCTION; Schema: app; Owner: -
--

CREATE FUNCTION app.set_context_for_subject(p_issuer text, p_subject text, p_organization_id uuid) RETURNS TABLE(user_id uuid, role core.member_role)
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE
  v_user core.app_user%ROWTYPE;
  v_role core.member_role;
BEGIN
  IF p_issuer IS NULL OR p_subject IS NULL OR length(p_issuer) = 0 OR length(p_subject) = 0 THEN
    RAISE EXCEPTION 'Identité incomplète' USING ERRCODE = '42501';
  END IF;
  SELECT * INTO v_user FROM core.app_user u WHERE u.auth_issuer = p_issuer AND u.auth_subject = p_subject;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Identité inconnue' USING ERRCODE = '42501';
  END IF;
  IF v_user.disabled_at IS NOT NULL THEN
    RAISE EXCEPTION 'Utilisateur désactivé' USING ERRCODE = '42501';
  END IF;
  v_role := app.set_context(v_user.id, p_organization_id);  -- contrôle appartenance, révocation, archivage
  user_id := v_user.id;
  role := v_role;
  RETURN NEXT;
END $$;


--
-- Name: capture(); Type: FUNCTION; Schema: audit; Owner: -
--

CREATE FUNCTION audit.capture() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE
  v_old jsonb := CASE WHEN TG_OP IN ('UPDATE', 'DELETE') THEN to_jsonb(OLD) END;
  v_new jsonb := CASE WHEN TG_OP IN ('INSERT', 'UPDATE') THEN to_jsonb(NEW) END;
  v_row jsonb := coalesce(v_new, v_old);
BEGIN
  INSERT INTO audit.audit_event (organization_id, actor_user_id, table_schema, table_name, row_id, operation, old_row, new_row, reason)
  VALUES (
    coalesce((v_row ->> 'organization_id')::uuid, CASE WHEN TG_TABLE_NAME = 'organization' THEN (v_row ->> 'id')::uuid END),
    app.current_user_id(),
    TG_TABLE_SCHEMA, TG_TABLE_NAME, v_row ->> 'id', TG_OP, v_old, v_new,
    nullif(current_setting('app.change_reason', true), '')
  );
  RETURN NULL;
END $$;


--
-- Name: ensure_month_partition(date); Type: FUNCTION; Schema: audit; Owner: -
--

CREATE FUNCTION audit.ensure_month_partition(p_month date) RETURNS text
    LANGUAGE plpgsql
    AS $$
DECLARE
  v_start date := date_trunc('month', p_month)::date;
  v_name  text := format('audit_event_%s', to_char(v_start, 'YYYY_MM'));
BEGIN
  IF to_regclass('audit.' || v_name) IS NULL THEN
    EXECUTE format('CREATE TABLE audit.%I PARTITION OF audit.audit_event FOR VALUES FROM (%L) TO (%L)',
                   v_name, v_start, (v_start + interval '1 month')::date);
    PERFORM audit.secure_partition(v_name);
  END IF;
  RETURN v_name;
END $$;


--
-- Name: forbid_mutation(); Type: FUNCTION; Schema: audit; Owner: -
--

CREATE FUNCTION audit.forbid_mutation() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'Le journal % est en ajout seul', TG_TABLE_NAME USING ERRCODE = '42501';
END $$;


--
-- Name: secure_partition(text); Type: FUNCTION; Schema: audit; Owner: -
--

CREATE FUNCTION audit.secure_partition(p_name text) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
  EXECUTE format('ALTER TABLE audit.%I ENABLE ROW LEVEL SECURITY', p_name);
  EXECUTE format('ALTER TABLE audit.%I FORCE ROW LEVEL SECURITY', p_name);
  EXECUTE format('CREATE POLICY audit_read ON audit.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage())', p_name);
  EXECUTE format('CREATE POLICY audit_owner ON audit.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', p_name);
END $$;


--
-- Name: check_attachment_link_org(); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.check_attachment_link_org() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = NEW.attachment_id AND a.organization_id = NEW.organization_id) THEN
    RAISE EXCEPTION 'Pièce jointe % hors de l''organisation %', NEW.attachment_id, NEW.organization_id USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;


--
-- Name: check_forest_parcel_overlaps(uuid, double precision); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.check_forest_parcel_overlaps(p_property_id uuid, p_min_area_m2 double precision) RETURNS TABLE(fp_a uuid, code_a text, fp_b uuid, code_b text, overlap_ha double precision)
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT a.id, a.code, b.id, b.code, ST_Area(ST_Intersection(a.geom, b.geom)) / 10000.0
    FROM core.forest_parcel a
    JOIN core.forest_parcel b ON b.property_id = a.property_id AND a.id < b.id AND ST_Intersects(a.geom, b.geom)
   WHERE a.property_id = p_property_id AND ST_Area(ST_Intersection(a.geom, b.geom)) > p_min_area_m2
$$;


--
-- Name: check_missing_geometries(uuid); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.check_missing_geometries(p_property_id uuid) RETURNS TABLE(entity_type text, entity_id uuid, code text)
    LANGUAGE sql STABLE
    AS $$
  SELECT 'cadastral_parcel', id, concat_ws(' ', coalesce(insee_code, commune_name), prefix, section, number) FROM core.cadastral_parcel WHERE property_id = p_property_id AND geom IS NULL
  UNION ALL SELECT 'forest_parcel', id, code FROM core.forest_parcel WHERE property_id = p_property_id AND geom IS NULL
  UNION ALL SELECT 'management_unit', id, code FROM core.management_unit WHERE property_id = p_property_id AND geom IS NULL AND status = 'active'
$$;


--
-- Name: check_mu_cadastral_coverage(uuid, double precision); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.check_mu_cadastral_coverage(p_property_id uuid, p_min_area_m2 double precision) RETURNS TABLE(management_unit_id uuid, code text, uncovered_ha double precision)
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT mu.id, mu.code, ST_Area(d.rest) / 10000.0
    FROM core.management_unit mu
    CROSS JOIN LATERAL (
      SELECT ST_Difference(mu.geom, coalesce(ST_Union(cp.geom), ST_GeomFromText('POLYGON EMPTY', 2154))) AS rest
        FROM core.mu_cadastral_link l JOIN core.cadastral_parcel cp ON cp.id = l.cadastral_parcel_id
       WHERE l.management_unit_id = mu.id AND cp.geom IS NOT NULL
    ) d
   WHERE mu.property_id = p_property_id AND mu.geom IS NOT NULL AND mu.status = 'active' AND ST_Area(d.rest) > p_min_area_m2
$$;


--
-- Name: check_mu_gaps(uuid, double precision); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.check_mu_gaps(p_property_id uuid, p_min_area_m2 double precision) RETURNS TABLE(forest_parcel_id uuid, code text, gap_ha double precision, gap public.geometry)
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT fp.id, fp.code, ST_Area(d.gap) / 10000.0, d.gap
    FROM core.forest_parcel fp
    CROSS JOIN LATERAL (
      SELECT ST_Difference(fp.geom, coalesce(ST_Union(mu.geom), ST_GeomFromText('POLYGON EMPTY', 2154))) AS gap
        FROM core.management_unit mu
       WHERE mu.forest_parcel_id = fp.id AND mu.status = 'active' AND mu.geom IS NOT NULL
    ) d
   WHERE fp.property_id = p_property_id AND fp.geom IS NOT NULL AND ST_Area(d.gap) > p_min_area_m2
$$;


--
-- Name: check_mu_outside_forest_parcel(uuid, double precision); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.check_mu_outside_forest_parcel(p_property_id uuid, p_min_area_m2 double precision) RETURNS TABLE(management_unit_id uuid, code text, outside_ha double precision)
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT mu.id, mu.code, ST_Area(ST_Difference(mu.geom, fp.geom)) / 10000.0
    FROM core.management_unit mu
    JOIN core.forest_parcel fp ON fp.id = mu.forest_parcel_id
   WHERE mu.property_id = p_property_id AND mu.geom IS NOT NULL AND fp.geom IS NOT NULL
     AND ST_Area(ST_Difference(mu.geom, fp.geom)) > p_min_area_m2
$$;


--
-- Name: check_mu_overlaps(uuid, double precision); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.check_mu_overlaps(p_property_id uuid, p_min_area_m2 double precision) RETURNS TABLE(mu_a uuid, code_a text, mu_b uuid, code_b text, overlap_ha double precision)
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT a.id, a.code, b.id, b.code, ST_Area(ST_Intersection(a.geom, b.geom)) / 10000.0
    FROM core.management_unit a
    JOIN core.management_unit b ON b.property_id = a.property_id AND a.id < b.id AND ST_Intersects(a.geom, b.geom)
   WHERE a.property_id = p_property_id AND a.status = 'active' AND b.status = 'active'
     AND ST_Area(ST_Intersection(a.geom, b.geom)) > p_min_area_m2
$$;


--
-- Name: confirm_commune_insee(uuid, text, text, text); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.confirm_commune_insee(p_property_id uuid, p_commune_name text, p_insee text, p_statement text) RETURNS integer
    LANGUAGE plpgsql
    AS $_$
DECLARE
  v_dept text;
  v_user uuid := app.current_user_id();
  v_n integer;
BEGIN
  IF v_user IS NULL THEN RAISE EXCEPTION 'Contexte utilisateur absent' USING ERRCODE = '42501'; END IF;
  IF p_insee IS NULL OR p_insee !~ '^([0-9]{5}|2[AB][0-9]{3})$' THEN
    RAISE EXCEPTION 'Code INSEE invalide : %', p_insee USING ERRCODE = '22023';
  END IF;
  IF p_statement IS NULL OR length(btrim(p_statement)) = 0 THEN
    RAISE EXCEPTION 'Déclaration de l''utilisateur requise' USING ERRCODE = '22023';
  END IF;
  SELECT department_code INTO v_dept FROM core.property WHERE id = p_property_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Propriété inaccessible' USING ERRCODE = '42501'; END IF;
  IF v_dept IS NOT NULL AND left(p_insee, length(v_dept)) <> v_dept THEN
    RAISE EXCEPTION 'Code INSEE % hors du département % de la propriété', p_insee, v_dept USING ERRCODE = '22023';
  END IF;
  IF EXISTS (SELECT 1 FROM core.cadastral_parcel WHERE property_id = p_property_id AND lower(commune_name) = lower(p_commune_name)
              AND insee_code IS NOT NULL AND insee_code <> p_insee) THEN
    RAISE EXCEPTION 'Un code INSEE différent est déjà renseigné pour %', p_commune_name USING ERRCODE = '23514';
  END IF;

  WITH upd AS (
    UPDATE core.cadastral_parcel SET insee_code = p_insee
     WHERE property_id = p_property_id AND lower(commune_name) = lower(p_commune_name) AND insee_code IS NULL
    RETURNING id, organization_id
  ), prov AS (
    INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, value_text, source_attachment_id, page, locator, excerpt, method, status, recorded_by)
    SELECT organization_id, p_property_id, 'cadastral_parcel', id, 'insee_code', p_insee, NULL, NULL,
           'Déclaration utilisateur (commune « ' || p_commune_name || ' »)', p_statement, 'user_statement', 'validated', v_user
      FROM upd
    RETURNING 1
  )
  SELECT count(*) INTO v_n FROM prov;

  IF v_n = 0 AND NOT EXISTS (SELECT 1 FROM core.cadastral_parcel WHERE property_id = p_property_id AND lower(commune_name) = lower(p_commune_name)) THEN
    RAISE EXCEPTION 'Aucune parcelle de la commune % dans la propriété', p_commune_name USING ERRCODE = 'P0002';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM core.cadastral_parcel WHERE property_id = p_property_id AND insee_code IS NULL) THEN
    UPDATE core.reconstruction_finding
       SET status = 'resolved', resolution_note = 'Codes INSEE renseignés sur déclaration de l''utilisateur (provenance user_statement)',
           resolved_at = now(), resolved_by = v_user
     WHERE property_id = p_property_id AND code = 'INSEE_CODE_MISSING' AND status = 'open';
  END IF;
  RETURN v_n;
END $_$;


--
-- Name: import_geojson_polygon(uuid, text, text, boolean); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.import_geojson_polygon(p_geo_import_id uuid, p_feature_ref text, p_geojson_geometry text, p_allow_repair boolean) RETURNS uuid
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $_$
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
END $_$;


--
-- Name: mu_cadastral_intersections(uuid); Type: FUNCTION; Schema: core; Owner: -
--

CREATE FUNCTION core.mu_cadastral_intersections(p_property_id uuid) RETURNS TABLE(link_id uuid, management_unit_id uuid, cadastral_parcel_id uuid, area_declared_ha numeric, area_sig_ha double precision)
    LANGUAGE sql STABLE
    AS $$
  SELECT l.id, l.management_unit_id, l.cadastral_parcel_id, l.area_declared_ha,
         CASE WHEN mu.geom IS NULL OR cp.geom IS NULL THEN NULL ELSE geo.intersection_area_ha(mu.geom, cp.geom) END
    FROM core.mu_cadastral_link l
    JOIN core.management_unit mu ON mu.id = l.management_unit_id
    JOIN core.cadastral_parcel cp ON cp.id = l.cadastral_parcel_id
   WHERE l.property_id = p_property_id
$$;


--
-- Name: area_ha(public.geometry); Type: FUNCTION; Schema: geo; Owner: -
--

CREATE FUNCTION geo.area_ha(g public.geometry) RETURNS double precision
    LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
    AS $$
  SELECT CASE WHEN public.ST_SRID(g) = 2154 THEN public.ST_Area(g) / 10000.0 ELSE NULL END
$$;


--
-- Name: intersection_area_ha(public.geometry, public.geometry); Type: FUNCTION; Schema: geo; Owner: -
--

CREATE FUNCTION geo.intersection_area_ha(a public.geometry, b public.geometry) RETURNS double precision
    LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
    AS $$
  SELECT CASE WHEN public.ST_SRID(a) = 2154 AND public.ST_SRID(b) = 2154 AND public.ST_Intersects(a, b)
              THEN public.ST_Area(public.ST_Intersection(a, b)) / 10000.0 ELSE 0 END
$$;


--
-- Name: to_l93(public.geometry); Type: FUNCTION; Schema: geo; Owner: -
--

CREATE FUNCTION geo.to_l93(g public.geometry) RETURNS public.geometry
    LANGUAGE sql IMMUTABLE STRICT PARALLEL SAFE
    AS $$
  SELECT CASE WHEN public.ST_SRID(g) = 0 THEN NULL ELSE public.ST_Transform(g, 2154) END
$$;


--
-- Name: log_access(text, text, text, text); Type: FUNCTION; Schema: gov; Owner: -
--

CREATE FUNCTION gov.log_access(p_action text, p_entity_type text, p_entity_id text, p_channel text) RETURNS bigint
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE
  v_id bigint;
BEGIN
  IF app.current_org_id() IS NULL THEN
    RAISE EXCEPTION 'Contexte d''organisation absent' USING ERRCODE = '42501';
  END IF;
  INSERT INTO gov.access_log (organization_id, user_id, action, entity_type, entity_id, channel)
  VALUES (app.current_org_id(), app.current_user_id(), p_action, p_entity_type, p_entity_id, p_channel)
  RETURNING id INTO v_id;
  RETURN v_id;
END $$;


--
-- Name: check_metric_kind(); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.check_metric_kind() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM ref.unit u WHERE u.code = NEW.canonical_unit AND u.kind = NEW.kind) THEN
    RAISE EXCEPTION 'Unité % incompatible avec la nature %', NEW.canonical_unit, NEW.kind USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;


SET default_tablespace = '';

SET default_table_access_method = heap;

--
-- Name: commune; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.commune (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    insee_code character(5) NOT NULL,
    name text NOT NULL,
    department_code text NOT NULL,
    region_code text NOT NULL,
    former_region_code text,
    validity daterange NOT NULL,
    source_label text NOT NULL,
    imported_at timestamp with time zone DEFAULT now() NOT NULL,
    geom geo.multipolygon_l93,
    CONSTRAINT commune_insee_code_check CHECK ((insee_code ~ '^[0-9][0-9AB][0-9]{3}$'::text))
);


--
-- Name: communes_at(public.geometry, date); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.communes_at(p_point public.geometry, p_date date) RETURNS SETOF ref.commune
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'public', 'pg_temp'
    AS $$
  SELECT c.* FROM ref.commune c
   WHERE c.validity @> p_date AND c.geom IS NOT NULL AND ST_Intersects(c.geom, p_point)
$$;


--
-- Name: forbid_stable_code_change(); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.forbid_stable_code_change() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF NEW.stable_code IS DISTINCT FROM OLD.stable_code THEN
    RAISE EXCEPTION 'stable_code immuable (% → %)', OLD.stable_code, NEW.stable_code USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;


--
-- Name: species_names_at(date); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.species_names_at(p_date date) RETURNS TABLE(stable_code text, scientific_name text, french_name text, nomenclature_id text)
    LANGUAGE sql STABLE
    AS $$
  SELECT s.stable_code,
         (SELECT n.name FROM ref.species_name n WHERE n.stable_code = s.stable_code AND n.name_kind = 'scientific' AND n.is_accepted AND n.validity @> p_date),
         (SELECT n.name FROM ref.species_name n WHERE n.stable_code = s.stable_code AND n.name_kind = 'vernacular_fr' AND n.is_accepted AND n.validity @> p_date),
         s.nomenclature_id
    FROM ref.species s
$$;


--
-- Name: session_context; Type: TABLE; Schema: app; Owner: -
--

CREATE UNLOGGED TABLE app.session_context (
    backend_pid integer NOT NULL,
    xact_id xid8 NOT NULL,
    user_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    role core.member_role NOT NULL,
    set_at timestamp with time zone DEFAULT now() NOT NULL
);


--
-- Name: audit_event; Type: TABLE; Schema: audit; Owner: -
--

CREATE TABLE audit.audit_event (
    id bigint NOT NULL,
    occurred_at timestamp with time zone DEFAULT now() NOT NULL,
    organization_id uuid,
    actor_user_id uuid,
    table_schema text NOT NULL,
    table_name text NOT NULL,
    row_id text,
    operation text NOT NULL,
    old_row jsonb,
    new_row jsonb,
    reason text,
    CONSTRAINT audit_event_operation_check CHECK ((operation = ANY (ARRAY['INSERT'::text, 'UPDATE'::text, 'DELETE'::text])))
)
PARTITION BY RANGE (occurred_at);

ALTER TABLE ONLY audit.audit_event FORCE ROW LEVEL SECURITY;


--
-- Name: audit_event_default; Type: TABLE; Schema: audit; Owner: -
--

CREATE TABLE audit.audit_event_default (
    id bigint NOT NULL,
    occurred_at timestamp with time zone DEFAULT now() NOT NULL,
    organization_id uuid,
    actor_user_id uuid,
    table_schema text NOT NULL,
    table_name text NOT NULL,
    row_id text,
    operation text NOT NULL,
    old_row jsonb,
    new_row jsonb,
    reason text,
    CONSTRAINT audit_event_operation_check CHECK ((operation = ANY (ARRAY['INSERT'::text, 'UPDATE'::text, 'DELETE'::text])))
);

ALTER TABLE ONLY audit.audit_event_default FORCE ROW LEVEL SECURITY;


--
-- Name: audit_event_id_seq; Type: SEQUENCE; Schema: audit; Owner: -
--

ALTER TABLE audit.audit_event ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME audit.audit_event_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: app_user; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.app_user (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    email public.citext NOT NULL,
    display_name text NOT NULL,
    auth_subject text,
    is_platform_admin boolean DEFAULT false NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    disabled_at timestamp with time zone,
    auth_issuer text,
    CONSTRAINT app_user_identity_pair CHECK (((auth_issuer IS NULL) = (auth_subject IS NULL)))
);

ALTER TABLE ONLY core.app_user FORCE ROW LEVEL SECURITY;


--
-- Name: cadastral_parcel; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.cadastral_parcel (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    insee_code character(5),
    prefix character(3),
    section character varying(2) NOT NULL,
    number character varying(4) NOT NULL,
    lieu_dit text,
    area_cadastral_m2 integer,
    cadastral_nature text,
    source text NOT NULL,
    imported_at timestamp with time zone DEFAULT now() NOT NULL,
    geom geo.multipolygon_l93,
    geo_import_feature_id uuid,
    area_sig_ha double precision GENERATED ALWAYS AS (geo.area_ha((geom)::public.geometry)) STORED,
    commune_name text,
    area_wooded_declared_ha numeric(12,4),
    geometry_status text DEFAULT 'absent'::text NOT NULL,
    geometry_note text,
    CONSTRAINT cadastral_parcel_area_cadastral_m2_check CHECK ((area_cadastral_m2 > 0)),
    CONSTRAINT cadastral_parcel_area_wooded_declared_ha_check CHECK ((area_wooded_declared_ha >= (0)::numeric)),
    CONSTRAINT cadastral_parcel_commune_known CHECK (((insee_code IS NOT NULL) OR (commune_name IS NOT NULL))),
    CONSTRAINT cadastral_parcel_geometry_status_check CHECK ((geometry_status = ANY (ARRAY['absent'::text, 'pending_gis_file'::text, 'present'::text]))),
    CONSTRAINT cadastral_parcel_geometry_status_consistent CHECK (((geometry_status = 'present'::text) = (geom IS NOT NULL))),
    CONSTRAINT cadastral_parcel_insee_code_check CHECK ((insee_code ~ '^[0-9][0-9AB][0-9]{3}$'::text)),
    CONSTRAINT cadastral_parcel_number_check CHECK (((number)::text ~ '^[0-9]{1,4}$'::text)),
    CONSTRAINT cadastral_parcel_prefix_check CHECK ((prefix ~ '^[0-9]{3}$'::text)),
    CONSTRAINT cadastral_parcel_section_check CHECK (((section)::text ~ '^[0-9A-Z]{1,2}$'::text))
);

ALTER TABLE ONLY core.cadastral_parcel FORCE ROW LEVEL SECURITY;


--
-- Name: forest_parcel; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.forest_parcel (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    code text NOT NULL,
    name text,
    area_declared_ha numeric(12,4),
    geom geo.multipolygon_l93,
    geo_import_feature_id uuid,
    area_sig_ha double precision GENERATED ALWAYS AS (geo.area_ha((geom)::public.geometry)) STORED,
    geometry_status text DEFAULT 'absent'::text NOT NULL,
    geometry_note text,
    CONSTRAINT forest_parcel_area_declared_ha_check CHECK ((area_declared_ha >= (0)::numeric)),
    CONSTRAINT forest_parcel_code_check CHECK ((length(btrim(code)) > 0)),
    CONSTRAINT forest_parcel_geometry_status_check CHECK ((geometry_status = ANY (ARRAY['absent'::text, 'pending_gis_file'::text, 'present'::text]))),
    CONSTRAINT forest_parcel_geometry_status_consistent CHECK (((geometry_status = 'present'::text) = (geom IS NOT NULL)))
);

ALTER TABLE ONLY core.forest_parcel FORCE ROW LEVEL SECURITY;


--
-- Name: management_unit; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.management_unit (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    forest_parcel_id uuid NOT NULL,
    code text NOT NULL,
    area_declared_ha numeric(12,4),
    status text DEFAULT 'active'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    geom geo.multipolygon_l93,
    geo_import_feature_id uuid,
    area_sig_ha double precision GENERATED ALWAYS AS (geo.area_ha((geom)::public.geometry)) STORED,
    geometry_status text DEFAULT 'absent'::text NOT NULL,
    geometry_note text,
    stand_type_code text,
    stand_type_label text,
    CONSTRAINT management_unit_area_declared_ha_check CHECK ((area_declared_ha >= (0)::numeric)),
    CONSTRAINT management_unit_code_check CHECK ((length(btrim(code)) > 0)),
    CONSTRAINT management_unit_geometry_status_check CHECK ((geometry_status = ANY (ARRAY['absent'::text, 'pending_gis_file'::text, 'present'::text]))),
    CONSTRAINT management_unit_geometry_status_consistent CHECK (((geometry_status = 'present'::text) = (geom IS NOT NULL))),
    CONSTRAINT management_unit_status_check CHECK ((status = ANY (ARRAY['active'::text, 'retired'::text])))
);

ALTER TABLE ONLY core.management_unit FORCE ROW LEVEL SECURITY;


--
-- Name: property; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.property (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    name text NOT NULL,
    manager_user_id uuid,
    psg_start date,
    psg_end date,
    area_cadastral_declared_ha numeric(12,4),
    area_wooded_declared_ha numeric(12,4),
    area_psg_declared_ha numeric(12,4),
    declared_area_source text,
    notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    archived_at timestamp with time zone,
    department_code text,
    CONSTRAINT property_area_cadastral_declared_ha_check CHECK ((area_cadastral_declared_ha >= (0)::numeric)),
    CONSTRAINT property_area_psg_declared_ha_check CHECK ((area_psg_declared_ha >= (0)::numeric)),
    CONSTRAINT property_area_wooded_declared_ha_check CHECK ((area_wooded_declared_ha >= (0)::numeric)),
    CONSTRAINT property_check CHECK (((psg_end IS NULL) OR (psg_start IS NULL) OR (psg_end > psg_start))),
    CONSTRAINT property_check1 CHECK (((area_psg_declared_ha IS NULL) OR (area_cadastral_declared_ha IS NULL) OR (area_psg_declared_ha <= area_cadastral_declared_ha))),
    CONSTRAINT property_department_code_check CHECK ((department_code ~ '^([0-9]{2}|2A|2B|9[78][0-9])$'::text)),
    CONSTRAINT property_name_check CHECK ((length(btrim(name)) > 0))
);

ALTER TABLE ONLY core.property FORCE ROW LEVEL SECURITY;


--
-- Name: area_declared_vs_sig; Type: VIEW; Schema: core; Owner: -
--

CREATE VIEW core.area_declared_vs_sig WITH (security_invoker='true') AS
 SELECT 'management_unit'::text AS level,
    mu.organization_id,
    mu.property_id,
    mu.id AS entity_id,
    mu.code,
    (mu.area_declared_ha)::double precision AS declared_ha,
    mu.area_sig_ha AS sig_ha,
    (mu.area_sig_ha - (mu.area_declared_ha)::double precision) AS diff_ha,
        CASE
            WHEN (mu.area_declared_ha > (0)::numeric) THEN ((mu.area_sig_ha - (mu.area_declared_ha)::double precision) / (mu.area_declared_ha)::double precision)
            ELSE NULL::double precision
        END AS diff_ratio
   FROM core.management_unit mu
UNION ALL
 SELECT 'forest_parcel'::text AS level,
    fp.organization_id,
    fp.property_id,
    fp.id AS entity_id,
    fp.code,
    (fp.area_declared_ha)::double precision AS declared_ha,
    fp.area_sig_ha AS sig_ha,
    (fp.area_sig_ha - (fp.area_declared_ha)::double precision) AS diff_ha,
        CASE
            WHEN (fp.area_declared_ha > (0)::numeric) THEN ((fp.area_sig_ha - (fp.area_declared_ha)::double precision) / (fp.area_declared_ha)::double precision)
            ELSE NULL::double precision
        END AS diff_ratio
   FROM core.forest_parcel fp
UNION ALL
 SELECT 'cadastral_parcel'::text AS level,
    cp.organization_id,
    cp.property_id,
    cp.id AS entity_id,
    concat_ws(' '::text, cp.insee_code, cp.prefix, cp.section, cp.number) AS code,
    ((cp.area_cadastral_m2)::numeric / 10000.0) AS declared_ha,
    cp.area_sig_ha AS sig_ha,
    (cp.area_sig_ha - (((cp.area_cadastral_m2)::numeric / 10000.0))::double precision) AS diff_ha,
        CASE
            WHEN (cp.area_cadastral_m2 > 0) THEN ((cp.area_sig_ha - (((cp.area_cadastral_m2)::numeric / 10000.0))::double precision) / (((cp.area_cadastral_m2)::numeric / 10000.0))::double precision)
            ELSE NULL::double precision
        END AS diff_ratio
   FROM core.cadastral_parcel cp
UNION ALL
 SELECT 'property'::text AS level,
    p.organization_id,
    p.id AS property_id,
    p.id AS entity_id,
    p.name AS code,
    (p.area_psg_declared_ha)::double precision AS declared_ha,
    ( SELECT sum(mu.area_sig_ha) AS sum
           FROM core.management_unit mu
          WHERE ((mu.property_id = p.id) AND (mu.status = 'active'::text))) AS sig_ha,
    (( SELECT sum(mu.area_sig_ha) AS sum
           FROM core.management_unit mu
          WHERE ((mu.property_id = p.id) AND (mu.status = 'active'::text))) - (p.area_psg_declared_ha)::double precision) AS diff_ha,
        CASE
            WHEN (p.area_psg_declared_ha > (0)::numeric) THEN ((( SELECT sum(mu.area_sig_ha) AS sum
               FROM core.management_unit mu
              WHERE ((mu.property_id = p.id) AND (mu.status = 'active'::text))) - (p.area_psg_declared_ha)::double precision) / (p.area_psg_declared_ha)::double precision)
            ELSE NULL::double precision
        END AS diff_ratio
   FROM core.property p;


--
-- Name: attachment; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.attachment (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    kind core.attachment_kind NOT NULL,
    storage_key text NOT NULL,
    sha256 character(64) NOT NULL,
    mime_type text NOT NULL,
    size_bytes bigint NOT NULL,
    sensitivity core.sensitivity NOT NULL,
    caption text,
    taken_at timestamp with time zone,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    deleted_at timestamp with time zone,
    geom geo.point_l93,
    CONSTRAINT attachment_check CHECK (((kind <> ALL (ARRAY['cadastral_extract'::core.attachment_kind, 'deed'::core.attachment_kind])) OR (sensitivity = 'confidential'::core.sensitivity))),
    CONSTRAINT attachment_sha256_check CHECK ((sha256 ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT attachment_size_bytes_check CHECK ((size_bytes > 0))
);

ALTER TABLE ONLY core.attachment FORCE ROW LEVEL SECURITY;


--
-- Name: attachment_link; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.attachment_link (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    attachment_id uuid NOT NULL,
    entity_type text NOT NULL,
    entity_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT attachment_link_entity_type_check CHECK ((entity_type ~ '^[a-z_]+$'::text))
);

ALTER TABLE ONLY core.attachment_link FORCE ROW LEVEL SECURITY;


--
-- Name: forest_parcel_cadastral_link; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.forest_parcel_cadastral_link (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    forest_parcel_id uuid NOT NULL,
    cadastral_parcel_id uuid NOT NULL,
    area_declared_ha numeric(12,4),
    CONSTRAINT forest_parcel_cadastral_link_area_declared_ha_check CHECK ((area_declared_ha > (0)::numeric))
);

ALTER TABLE ONLY core.forest_parcel_cadastral_link FORCE ROW LEVEL SECURITY;


--
-- Name: cadastral_parcel_unassigned; Type: VIEW; Schema: core; Owner: -
--

CREATE VIEW core.cadastral_parcel_unassigned WITH (security_invoker='true') AS
 SELECT id,
    organization_id,
    property_id,
    insee_code,
    prefix,
    section,
    number,
    lieu_dit,
    area_cadastral_m2,
    cadastral_nature,
    source,
    imported_at,
    geom,
    geo_import_feature_id,
    area_sig_ha,
    commune_name,
    area_wooded_declared_ha,
    geometry_status,
    geometry_note
   FROM core.cadastral_parcel cp
  WHERE (NOT (EXISTS ( SELECT 1
           FROM core.forest_parcel_cadastral_link l
          WHERE (l.cadastral_parcel_id = cp.id))));


--
-- Name: data_provenance; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.data_provenance (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    entity_type text NOT NULL,
    entity_id uuid NOT NULL,
    field_name text NOT NULL,
    value_text text,
    source_attachment_id uuid,
    page integer,
    locator text NOT NULL,
    excerpt text,
    method text NOT NULL,
    status text DEFAULT 'extracted'::text NOT NULL,
    recorded_at timestamp with time zone DEFAULT now() NOT NULL,
    recorded_by uuid,
    CONSTRAINT data_provenance_entity_type_check CHECK ((entity_type ~ '^[a-z_]+$'::text)),
    CONSTRAINT data_provenance_method_check CHECK ((method = ANY (ARRAY['manual_transcription'::text, 'pdf_text_extraction'::text, 'visual_reading'::text, 'deduction'::text, 'user_statement'::text]))),
    CONSTRAINT data_provenance_page_check CHECK ((page > 0)),
    CONSTRAINT data_provenance_source_required CHECK (((method = 'user_statement'::text) OR (source_attachment_id IS NOT NULL))),
    CONSTRAINT data_provenance_status_check CHECK ((status = ANY (ARRAY['extracted'::text, 'validated'::text, 'rejected'::text]))),
    CONSTRAINT data_provenance_user_statement_complete CHECK (((method <> 'user_statement'::text) OR ((source_attachment_id IS NULL) AND (excerpt IS NOT NULL) AND (length(btrim(excerpt)) > 0) AND (recorded_by IS NOT NULL))))
);

ALTER TABLE ONLY core.data_provenance FORCE ROW LEVEL SECURITY;


--
-- Name: geo_import; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.geo_import (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    source_kind text NOT NULL,
    source_label text NOT NULL,
    original_attachment_id uuid,
    original_sha256 character(64),
    source_crs text NOT NULL,
    target_crs text NOT NULL,
    transformation text,
    stated_accuracy_m double precision,
    imported_at timestamp with time zone DEFAULT now() NOT NULL,
    operator_id uuid NOT NULL,
    CONSTRAINT geo_import_check CHECK (((source_kind = ANY (ARRAY['drawn'::text, 'gps'::text])) OR ((original_attachment_id IS NOT NULL) AND (original_sha256 IS NOT NULL)))),
    CONSTRAINT geo_import_check1 CHECK (((source_crs = target_crs) OR (transformation IS NOT NULL))),
    CONSTRAINT geo_import_original_sha256_check CHECK ((original_sha256 ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT geo_import_source_crs_check CHECK ((source_crs ~ '^EPSG:[0-9]+$'::text)),
    CONSTRAINT geo_import_source_kind_check CHECK ((source_kind = ANY (ARRAY['geojson'::text, 'shapefile'::text, 'geopackage'::text, 'cadastre'::text, 'gps'::text, 'drawn'::text]))),
    CONSTRAINT geo_import_stated_accuracy_m_check CHECK (((stated_accuracy_m IS NULL) OR (stated_accuracy_m >= (0)::double precision))),
    CONSTRAINT geo_import_target_crs_check CHECK ((target_crs = 'EPSG:2154'::text))
);

ALTER TABLE ONLY core.geo_import FORCE ROW LEVEL SECURITY;


--
-- Name: geo_import_feature; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.geo_import_feature (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    geo_import_id uuid NOT NULL,
    original_feature_ref text,
    original_geom public.geometry NOT NULL,
    normalized_geom public.geometry NOT NULL,
    validity_fixes jsonb DEFAULT '[]'::jsonb NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT geo_import_feature_normalized_geom_check CHECK (((public.st_srid(normalized_geom) = 2154) AND public.st_isvalid(normalized_geom))),
    CONSTRAINT geo_import_feature_original_geom_check CHECK ((public.st_srid(original_geom) <> 0))
);

ALTER TABLE ONLY core.geo_import_feature FORCE ROW LEVEL SECURITY;


--
-- Name: geo_import_feature_area; Type: VIEW; Schema: core; Owner: -
--

CREATE VIEW core.geo_import_feature_area WITH (security_invoker='true') AS
 SELECT id,
    organization_id,
    geo_import_id,
    geo.area_ha(normalized_geom) AS area_ha
   FROM core.geo_import_feature f;


--
-- Name: geo_import_feature_review; Type: VIEW; Schema: core; Owner: -
--

CREATE VIEW core.geo_import_feature_review WITH (security_invoker='true') AS
 SELECT id,
    organization_id,
    geo_import_id,
    original_feature_ref,
    validity_fixes
   FROM core.geo_import_feature f
  WHERE (jsonb_array_length(validity_fixes) > 0);


--
-- Name: membership; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.membership (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    user_id uuid NOT NULL,
    role core.member_role NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    revoked_at timestamp with time zone
);

ALTER TABLE ONLY core.membership FORCE ROW LEVEL SECURITY;


--
-- Name: mu_cadastral_link; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.mu_cadastral_link (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    management_unit_id uuid NOT NULL,
    cadastral_parcel_id uuid NOT NULL,
    area_declared_ha numeric(12,4),
    CONSTRAINT mu_cadastral_link_area_declared_ha_check CHECK ((area_declared_ha > (0)::numeric))
);

ALTER TABLE ONLY core.mu_cadastral_link FORCE ROW LEVEL SECURITY;


--
-- Name: organization; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.organization (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    name text NOT NULL,
    legal_id text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    archived_at timestamp with time zone,
    CONSTRAINT organization_name_check CHECK ((length(btrim(name)) > 0))
);

ALTER TABLE ONLY core.organization FORCE ROW LEVEL SECURITY;


--
-- Name: owner; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.owner (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    kind text NOT NULL,
    display_name text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT owner_display_name_check CHECK ((length(btrim(display_name)) > 0)),
    CONSTRAINT owner_kind_check CHECK ((kind = ANY (ARRAY['natural_person'::text, 'legal_entity'::text, 'joint_ownership'::text])))
);

ALTER TABLE ONLY core.owner FORCE ROW LEVEL SECURITY;


--
-- Name: owner_private; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.owner_private (
    owner_id uuid NOT NULL,
    organization_id uuid NOT NULL,
    legal_name text NOT NULL,
    address_line text,
    postal_code text,
    city text,
    email public.citext,
    phone text,
    updated_at timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY core.owner_private FORCE ROW LEVEL SECURITY;


--
-- Name: property_access; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.property_access (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    membership_id uuid NOT NULL,
    level text NOT NULL,
    granted_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT property_access_level_check CHECK ((level = ANY (ARRAY['read'::text, 'write'::text])))
);

ALTER TABLE ONLY core.property_access FORCE ROW LEVEL SECURITY;


--
-- Name: property_commitment; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.property_commitment (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    kind text NOT NULL,
    label text NOT NULL,
    starts_on date,
    ends_on date,
    attachment_id uuid,
    CONSTRAINT property_commitment_check CHECK (((ends_on IS NULL) OR (starts_on IS NULL) OR (ends_on >= starts_on))),
    CONSTRAINT property_commitment_kind_check CHECK ((kind = ANY (ARRAY['fiscal'::text, 'certification'::text, 'easement'::text, 'other'::text])))
);

ALTER TABLE ONLY core.property_commitment FORCE ROW LEVEL SECURITY;


--
-- Name: property_declared_area_check; Type: VIEW; Schema: core; Owner: -
--

CREATE VIEW core.property_declared_area_check WITH (security_invoker='true') AS
 SELECT id AS property_id,
    organization_id,
    area_psg_declared_ha,
    ( SELECT sum(mu.area_declared_ha) AS sum
           FROM core.management_unit mu
          WHERE ((mu.property_id = p.id) AND (mu.status = 'active'::text))) AS sum_mu_declared_ha,
    ( SELECT count(*) AS count
           FROM core.management_unit mu
          WHERE ((mu.property_id = p.id) AND (mu.status = 'active'::text) AND (mu.area_declared_ha IS NULL))) AS mu_without_declared_area,
    ( SELECT ((sum(cp.area_cadastral_m2))::numeric / 10000.0)
           FROM core.cadastral_parcel cp
          WHERE (cp.property_id = p.id)) AS sum_cadastral_declared_ha,
    area_cadastral_declared_ha
   FROM core.property p;


--
-- Name: property_declared_area_gap; Type: VIEW; Schema: core; Owner: -
--

CREATE VIEW core.property_declared_area_gap WITH (security_invoker='true') AS
 SELECT property_id,
    organization_id,
    area_psg_declared_ha,
    sum_mu_declared_ha,
    mu_without_declared_area,
    sum_cadastral_declared_ha,
    area_cadastral_declared_ha,
    (sum_mu_declared_ha - area_psg_declared_ha) AS mu_minus_psg_ha,
    (sum_cadastral_declared_ha - area_cadastral_declared_ha) AS cadastral_sum_minus_declared_ha
   FROM core.property_declared_area_check c;


--
-- Name: property_owner; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.property_owner (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    owner_id uuid NOT NULL,
    ownership_right text NOT NULL,
    share numeric(9,8),
    CONSTRAINT property_owner_ownership_right_check CHECK ((ownership_right = ANY (ARRAY['full'::text, 'usufruct'::text, 'bare'::text, 'joint_share'::text]))),
    CONSTRAINT property_owner_share_check CHECK (((share > (0)::numeric) AND (share <= (1)::numeric)))
);

ALTER TABLE ONLY core.property_owner FORCE ROW LEVEL SECURITY;


--
-- Name: reconstruction_finding; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.reconstruction_finding (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    kind text NOT NULL,
    code text NOT NULL,
    message text NOT NULL,
    details jsonb DEFAULT '{}'::jsonb NOT NULL,
    pages integer[] DEFAULT '{}'::integer[] NOT NULL,
    source_attachment_id uuid,
    status text DEFAULT 'open'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    resolution_note text,
    resolved_at timestamp with time zone,
    resolved_by uuid,
    CONSTRAINT reconstruction_finding_kind_check CHECK ((kind = ANY (ARRAY['extracted'::text, 'ambiguity'::text, 'missing'::text, 'area_difference'::text, 'refused_hypothesis'::text, 'requires_gis'::text, 'out_of_scope'::text]))),
    CONSTRAINT reconstruction_finding_resolution_complete CHECK (((status = 'open'::text) OR ((resolution_note IS NOT NULL) AND (length(btrim(resolution_note)) > 0) AND (resolved_at IS NOT NULL) AND (resolved_by IS NOT NULL)))),
    CONSTRAINT reconstruction_finding_status_check CHECK ((status = ANY (ARRAY['open'::text, 'resolved'::text, 'accepted'::text])))
);

ALTER TABLE ONLY core.reconstruction_finding FORCE ROW LEVEL SECURITY;


--
-- Name: access_log; Type: TABLE; Schema: gov; Owner: -
--

CREATE TABLE gov.access_log (
    id bigint NOT NULL,
    occurred_at timestamp with time zone DEFAULT now() NOT NULL,
    organization_id uuid NOT NULL,
    user_id uuid NOT NULL,
    action text NOT NULL,
    entity_type text NOT NULL,
    entity_id text,
    channel text NOT NULL,
    CONSTRAINT access_log_action_check CHECK ((action = ANY (ARRAY['read'::text, 'download'::text, 'export'::text, 'api_call'::text, 'print'::text]))),
    CONSTRAINT access_log_channel_check CHECK ((channel = ANY (ARRAY['ui'::text, 'api'::text, 'export'::text, 'job'::text])))
);

ALTER TABLE ONLY gov.access_log FORCE ROW LEVEL SECURITY;


--
-- Name: access_log_id_seq; Type: SEQUENCE; Schema: gov; Owner: -
--

ALTER TABLE gov.access_log ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME gov.access_log_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: data_export; Type: TABLE; Schema: gov; Owner: -
--

CREATE TABLE gov.data_export (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    requested_by uuid NOT NULL,
    scope jsonb NOT NULL,
    format text NOT NULL,
    status text DEFAULT 'requested'::text NOT NULL,
    sha256 character(64),
    attachment_id uuid,
    requested_at timestamp with time zone DEFAULT now() NOT NULL,
    expires_at timestamp with time zone,
    CONSTRAINT data_export_format_check CHECK ((format = ANY (ARRAY['json_full'::text, 'csv'::text, 'geojson'::text, 'docx'::text, 'pdf'::text]))),
    CONSTRAINT data_export_sha256_check CHECK ((sha256 ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT data_export_status_check CHECK ((status = ANY (ARRAY['requested'::text, 'running'::text, 'ready'::text, 'expired'::text, 'failed'::text])))
);

ALTER TABLE ONLY gov.data_export FORCE ROW LEVEL SECURITY;


--
-- Name: deletion_request; Type: TABLE; Schema: gov; Owner: -
--

CREATE TABLE gov.deletion_request (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    requested_by uuid NOT NULL,
    scope jsonb NOT NULL,
    legal_basis text NOT NULL,
    status text DEFAULT 'requested'::text NOT NULL,
    approved_by uuid,
    executed_at timestamp with time zone,
    proof_hash character(64),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT deletion_request_check CHECK (((status <> 'executed'::text) OR ((approved_by IS NOT NULL) AND (executed_at IS NOT NULL) AND (proof_hash IS NOT NULL)))),
    CONSTRAINT deletion_request_check1 CHECK (((approved_by IS NULL) OR (approved_by <> requested_by))),
    CONSTRAINT deletion_request_proof_hash_check CHECK ((proof_hash ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT deletion_request_status_check CHECK ((status = ANY (ARRAY['requested'::text, 'approved'::text, 'rejected'::text, 'executed'::text])))
);

ALTER TABLE ONLY gov.deletion_request FORCE ROW LEVEL SECURITY;


--
-- Name: retention_policy; Type: TABLE; Schema: gov; Owner: -
--

CREATE TABLE gov.retention_policy (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    data_class text NOT NULL,
    duration_months integer NOT NULL,
    action text NOT NULL,
    legal_basis text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT retention_policy_action_check CHECK ((action = ANY (ARRAY['archive'::text, 'anonymize'::text, 'delete'::text]))),
    CONSTRAINT retention_policy_duration_months_check CHECK ((duration_months > 0)),
    CONSTRAINT retention_policy_legal_basis_check CHECK ((length(btrim(legal_basis)) > 0))
);

ALTER TABLE ONLY gov.retention_policy FORCE ROW LEVEL SECURITY;


--
-- Name: schema_migration; Type: TABLE; Schema: meta; Owner: -
--

CREATE TABLE meta.schema_migration (
    version text NOT NULL,
    file text NOT NULL,
    sha256 character(64) NOT NULL,
    status text NOT NULL,
    applied_at timestamp with time zone,
    note text,
    CONSTRAINT schema_migration_status_check CHECK ((status = ANY (ARRAY['APPLIED'::text, 'NOT_EXECUTED_MISSING_POSTGIS'::text])))
);


--
-- Name: metric; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.metric (
    code text NOT NULL,
    kind text NOT NULL,
    canonical_unit text NOT NULL,
    label text NOT NULL
);


--
-- Name: species; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.species (
    stable_code text NOT NULL,
    species_group text NOT NULL,
    source_note text NOT NULL,
    valid_from date,
    valid_to date,
    nomenclature_id text NOT NULL,
    taxon_rank text DEFAULT 'species'::text NOT NULL,
    taxonomic_parent_code text,
    replaced_by_code text,
    deprecated_at date,
    CONSTRAINT species_code_check CHECK ((stable_code ~ '^[a-z][a-z0-9_]*$'::text)),
    CONSTRAINT species_species_group_check CHECK ((species_group = ANY (ARRAY['conifer'::text, 'broadleaf'::text]))),
    CONSTRAINT species_taxon_rank_check CHECK ((taxon_rank = ANY (ARRAY['genus'::text, 'species'::text, 'subspecies'::text, 'hybrid'::text, 'group'::text])))
);


--
-- Name: species_name; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.species_name (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    stable_code text NOT NULL,
    name_kind text NOT NULL,
    name text NOT NULL,
    is_accepted boolean NOT NULL,
    validity daterange DEFAULT daterange(NULL::date, NULL::date) NOT NULL,
    source text NOT NULL,
    CONSTRAINT species_name_name_check CHECK ((length(btrim(name)) > 0)),
    CONSTRAINT species_name_name_kind_check CHECK ((name_kind = ANY (ARRAY['scientific'::text, 'vernacular_fr'::text])))
);


--
-- Name: species_nomenclature; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.species_nomenclature (
    id text NOT NULL,
    name text NOT NULL,
    version text NOT NULL,
    status text NOT NULL,
    source text NOT NULL,
    adopted_at date,
    CONSTRAINT species_nomenclature_check CHECK (((status <> 'official'::text) OR (adopted_at IS NOT NULL))),
    CONSTRAINT species_nomenclature_status_check CHECK ((status = ANY (ARRAY['provisional_dev'::text, 'candidate'::text, 'official'::text, 'retired'::text])))
);


--
-- Name: species_synonym; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.species_synonym (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    stable_code text NOT NULL,
    synonym text NOT NULL,
    name_kind text NOT NULL,
    source text NOT NULL,
    CONSTRAINT species_synonym_name_kind_check CHECK ((name_kind = ANY (ARRAY['scientific'::text, 'vernacular_fr'::text, 'code'::text])))
);


--
-- Name: unit; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.unit (
    code text NOT NULL,
    kind text NOT NULL,
    factor_to_canonical double precision NOT NULL,
    is_canonical boolean NOT NULL,
    label text NOT NULL,
    symbol text NOT NULL,
    CONSTRAINT unit_factor_to_canonical_check CHECK ((factor_to_canonical > (0)::double precision))
);


--
-- Name: audit_event_default; Type: TABLE ATTACH; Schema: audit; Owner: -
--

ALTER TABLE ONLY audit.audit_event ATTACH PARTITION audit.audit_event_default DEFAULT;


--
-- Name: session_context session_context_pkey; Type: CONSTRAINT; Schema: app; Owner: -
--

ALTER TABLE ONLY app.session_context
    ADD CONSTRAINT session_context_pkey PRIMARY KEY (backend_pid);


--
-- Name: audit_event audit_event_pkey; Type: CONSTRAINT; Schema: audit; Owner: -
--

ALTER TABLE ONLY audit.audit_event
    ADD CONSTRAINT audit_event_pkey PRIMARY KEY (id, occurred_at);


--
-- Name: audit_event_default audit_event_default_pkey; Type: CONSTRAINT; Schema: audit; Owner: -
--

ALTER TABLE ONLY audit.audit_event_default
    ADD CONSTRAINT audit_event_default_pkey PRIMARY KEY (id, occurred_at);


--
-- Name: app_user app_user_email_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.app_user
    ADD CONSTRAINT app_user_email_key UNIQUE (email);


--
-- Name: app_user app_user_identity_uq; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.app_user
    ADD CONSTRAINT app_user_identity_uq UNIQUE (auth_issuer, auth_subject);


--
-- Name: app_user app_user_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.app_user
    ADD CONSTRAINT app_user_pkey PRIMARY KEY (id);


--
-- Name: attachment_link attachment_link_attachment_id_entity_type_entity_id_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.attachment_link
    ADD CONSTRAINT attachment_link_attachment_id_entity_type_entity_id_key UNIQUE (attachment_id, entity_type, entity_id);


--
-- Name: attachment_link attachment_link_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.attachment_link
    ADD CONSTRAINT attachment_link_pkey PRIMARY KEY (id);


--
-- Name: attachment attachment_organization_id_storage_key_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.attachment
    ADD CONSTRAINT attachment_organization_id_storage_key_key UNIQUE (organization_id, storage_key);


--
-- Name: attachment attachment_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.attachment
    ADD CONSTRAINT attachment_pkey PRIMARY KEY (id);


--
-- Name: cadastral_parcel cadastral_parcel_id_property_id_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.cadastral_parcel
    ADD CONSTRAINT cadastral_parcel_id_property_id_key UNIQUE (id, property_id);


--
-- Name: cadastral_parcel cadastral_parcel_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.cadastral_parcel
    ADD CONSTRAINT cadastral_parcel_pkey PRIMARY KEY (id);


--
-- Name: data_provenance data_provenance_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.data_provenance
    ADD CONSTRAINT data_provenance_pkey PRIMARY KEY (id);


--
-- Name: forest_parcel_cadastral_link forest_parcel_cadastral_link_forest_parcel_id_cadastral_par_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.forest_parcel_cadastral_link
    ADD CONSTRAINT forest_parcel_cadastral_link_forest_parcel_id_cadastral_par_key UNIQUE (forest_parcel_id, cadastral_parcel_id);


--
-- Name: forest_parcel_cadastral_link forest_parcel_cadastral_link_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.forest_parcel_cadastral_link
    ADD CONSTRAINT forest_parcel_cadastral_link_pkey PRIMARY KEY (id);


--
-- Name: forest_parcel forest_parcel_id_property_id_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.forest_parcel
    ADD CONSTRAINT forest_parcel_id_property_id_key UNIQUE (id, property_id);


--
-- Name: forest_parcel forest_parcel_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.forest_parcel
    ADD CONSTRAINT forest_parcel_pkey PRIMARY KEY (id);


--
-- Name: forest_parcel forest_parcel_property_id_code_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.forest_parcel
    ADD CONSTRAINT forest_parcel_property_id_code_key UNIQUE (property_id, code);


--
-- Name: geo_import_feature geo_import_feature_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.geo_import_feature
    ADD CONSTRAINT geo_import_feature_pkey PRIMARY KEY (id);


--
-- Name: geo_import geo_import_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.geo_import
    ADD CONSTRAINT geo_import_pkey PRIMARY KEY (id);


--
-- Name: management_unit management_unit_forest_parcel_id_code_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.management_unit
    ADD CONSTRAINT management_unit_forest_parcel_id_code_key UNIQUE (forest_parcel_id, code);


--
-- Name: management_unit management_unit_id_property_id_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.management_unit
    ADD CONSTRAINT management_unit_id_property_id_key UNIQUE (id, property_id);


--
-- Name: management_unit management_unit_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.management_unit
    ADD CONSTRAINT management_unit_pkey PRIMARY KEY (id);


--
-- Name: membership membership_id_org_uq; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.membership
    ADD CONSTRAINT membership_id_org_uq UNIQUE (id, organization_id);


--
-- Name: membership membership_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.membership
    ADD CONSTRAINT membership_pkey PRIMARY KEY (id);


--
-- Name: mu_cadastral_link mu_cadastral_link_management_unit_id_cadastral_parcel_id_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.mu_cadastral_link
    ADD CONSTRAINT mu_cadastral_link_management_unit_id_cadastral_parcel_id_key UNIQUE (management_unit_id, cadastral_parcel_id);


--
-- Name: mu_cadastral_link mu_cadastral_link_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.mu_cadastral_link
    ADD CONSTRAINT mu_cadastral_link_pkey PRIMARY KEY (id);


--
-- Name: organization organization_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.organization
    ADD CONSTRAINT organization_pkey PRIMARY KEY (id);


--
-- Name: owner owner_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.owner
    ADD CONSTRAINT owner_pkey PRIMARY KEY (id);


--
-- Name: owner_private owner_private_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.owner_private
    ADD CONSTRAINT owner_private_pkey PRIMARY KEY (owner_id);


--
-- Name: property_access property_access_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property_access
    ADD CONSTRAINT property_access_pkey PRIMARY KEY (id);


--
-- Name: property_access property_access_property_id_membership_id_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property_access
    ADD CONSTRAINT property_access_property_id_membership_id_key UNIQUE (property_id, membership_id);


--
-- Name: property_commitment property_commitment_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property_commitment
    ADD CONSTRAINT property_commitment_pkey PRIMARY KEY (id);


--
-- Name: property property_id_organization_id_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property
    ADD CONSTRAINT property_id_organization_id_key UNIQUE (id, organization_id);


--
-- Name: property_owner property_owner_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property_owner
    ADD CONSTRAINT property_owner_pkey PRIMARY KEY (id);


--
-- Name: property_owner property_owner_property_id_owner_id_ownership_right_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property_owner
    ADD CONSTRAINT property_owner_property_id_owner_id_ownership_right_key UNIQUE (property_id, owner_id, ownership_right);


--
-- Name: property property_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property
    ADD CONSTRAINT property_pkey PRIMARY KEY (id);


--
-- Name: reconstruction_finding reconstruction_finding_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.reconstruction_finding
    ADD CONSTRAINT reconstruction_finding_pkey PRIMARY KEY (id);


--
-- Name: access_log access_log_pkey; Type: CONSTRAINT; Schema: gov; Owner: -
--

ALTER TABLE ONLY gov.access_log
    ADD CONSTRAINT access_log_pkey PRIMARY KEY (id);


--
-- Name: data_export data_export_pkey; Type: CONSTRAINT; Schema: gov; Owner: -
--

ALTER TABLE ONLY gov.data_export
    ADD CONSTRAINT data_export_pkey PRIMARY KEY (id);


--
-- Name: deletion_request deletion_request_pkey; Type: CONSTRAINT; Schema: gov; Owner: -
--

ALTER TABLE ONLY gov.deletion_request
    ADD CONSTRAINT deletion_request_pkey PRIMARY KEY (id);


--
-- Name: retention_policy retention_policy_organization_id_data_class_key; Type: CONSTRAINT; Schema: gov; Owner: -
--

ALTER TABLE ONLY gov.retention_policy
    ADD CONSTRAINT retention_policy_organization_id_data_class_key UNIQUE (organization_id, data_class);


--
-- Name: retention_policy retention_policy_pkey; Type: CONSTRAINT; Schema: gov; Owner: -
--

ALTER TABLE ONLY gov.retention_policy
    ADD CONSTRAINT retention_policy_pkey PRIMARY KEY (id);


--
-- Name: schema_migration schema_migration_pkey; Type: CONSTRAINT; Schema: meta; Owner: -
--

ALTER TABLE ONLY meta.schema_migration
    ADD CONSTRAINT schema_migration_pkey PRIMARY KEY (version);


--
-- Name: commune commune_insee_code_validity_excl; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.commune
    ADD CONSTRAINT commune_insee_code_validity_excl EXCLUDE USING gist (insee_code WITH =, validity WITH &&);


--
-- Name: commune commune_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.commune
    ADD CONSTRAINT commune_pkey PRIMARY KEY (id);


--
-- Name: metric metric_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.metric
    ADD CONSTRAINT metric_pkey PRIMARY KEY (code);


--
-- Name: species_name species_name_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_name
    ADD CONSTRAINT species_name_pkey PRIMARY KEY (id);


--
-- Name: species_name species_name_stable_code_name_kind_validity_excl; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_name
    ADD CONSTRAINT species_name_stable_code_name_kind_validity_excl EXCLUDE USING gist (stable_code WITH =, name_kind WITH =, validity WITH &&) WHERE (is_accepted);


--
-- Name: species_nomenclature species_nomenclature_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_nomenclature
    ADD CONSTRAINT species_nomenclature_pkey PRIMARY KEY (id);


--
-- Name: species species_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species
    ADD CONSTRAINT species_pkey PRIMARY KEY (stable_code);


--
-- Name: species_synonym species_synonym_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_synonym
    ADD CONSTRAINT species_synonym_pkey PRIMARY KEY (id);


--
-- Name: species_synonym species_synonym_stable_code_synonym_name_kind_key; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_synonym
    ADD CONSTRAINT species_synonym_stable_code_synonym_name_kind_key UNIQUE (stable_code, synonym, name_kind);


--
-- Name: unit unit_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.unit
    ADD CONSTRAINT unit_pkey PRIMARY KEY (code);


--
-- Name: attachment_geom_gix; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX attachment_geom_gix ON core.attachment USING gist (geom);


--
-- Name: cadastral_parcel_geom_gix; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX cadastral_parcel_geom_gix ON core.cadastral_parcel USING gist (geom);


--
-- Name: cadastral_parcel_reference_uq; Type: INDEX; Schema: core; Owner: -
--

CREATE UNIQUE INDEX cadastral_parcel_reference_uq ON core.cadastral_parcel USING btree (organization_id, COALESCE(insee_code, ''::bpchar), COALESCE(lower(commune_name), ''::text), COALESCE(prefix, ''::bpchar), section, number);


--
-- Name: data_provenance_entity_idx; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX data_provenance_entity_idx ON core.data_provenance USING btree (entity_type, entity_id, field_name);


--
-- Name: forest_parcel_geom_gix; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX forest_parcel_geom_gix ON core.forest_parcel USING gist (geom);


--
-- Name: geo_import_feature_gix; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX geo_import_feature_gix ON core.geo_import_feature USING gist (normalized_geom);


--
-- Name: management_unit_geom_gix; Type: INDEX; Schema: core; Owner: -
--

CREATE INDEX management_unit_geom_gix ON core.management_unit USING gist (geom);


--
-- Name: membership_active_uq; Type: INDEX; Schema: core; Owner: -
--

CREATE UNIQUE INDEX membership_active_uq ON core.membership USING btree (organization_id, user_id) WHERE (revoked_at IS NULL);


--
-- Name: commune_geom_gix; Type: INDEX; Schema: ref; Owner: -
--

CREATE INDEX commune_geom_gix ON ref.commune USING gist (geom);


--
-- Name: unit_one_canonical_per_kind; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX unit_one_canonical_per_kind ON ref.unit USING btree (kind) WHERE is_canonical;


--
-- Name: audit_event_default_pkey; Type: INDEX ATTACH; Schema: audit; Owner: -
--

ALTER INDEX audit.audit_event_pkey ATTACH PARTITION audit.audit_event_default_pkey;


--
-- Name: audit_event audit_event_immutable; Type: TRIGGER; Schema: audit; Owner: -
--

CREATE TRIGGER audit_event_immutable BEFORE DELETE OR UPDATE ON audit.audit_event FOR EACH ROW EXECUTE FUNCTION audit.forbid_mutation();


--
-- Name: attachment attachment_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER attachment_audit AFTER INSERT OR DELETE OR UPDATE ON core.attachment FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: attachment_link attachment_link_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER attachment_link_audit AFTER INSERT OR DELETE OR UPDATE ON core.attachment_link FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: attachment_link attachment_link_org; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER attachment_link_org BEFORE INSERT OR UPDATE ON core.attachment_link FOR EACH ROW EXECUTE FUNCTION core.check_attachment_link_org();


--
-- Name: cadastral_parcel cadastral_parcel_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER cadastral_parcel_audit AFTER INSERT OR DELETE OR UPDATE ON core.cadastral_parcel FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: data_provenance data_provenance_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER data_provenance_audit AFTER INSERT OR DELETE OR UPDATE ON core.data_provenance FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: forest_parcel forest_parcel_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER forest_parcel_audit AFTER INSERT OR DELETE OR UPDATE ON core.forest_parcel FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: forest_parcel_cadastral_link forest_parcel_cadastral_link_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER forest_parcel_cadastral_link_audit AFTER INSERT OR DELETE OR UPDATE ON core.forest_parcel_cadastral_link FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: geo_import geo_import_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER geo_import_audit AFTER INSERT OR DELETE OR UPDATE ON core.geo_import FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: geo_import_feature geo_import_feature_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER geo_import_feature_audit AFTER INSERT OR DELETE OR UPDATE ON core.geo_import_feature FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: management_unit management_unit_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER management_unit_audit AFTER INSERT OR DELETE OR UPDATE ON core.management_unit FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: membership membership_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER membership_audit AFTER INSERT OR DELETE OR UPDATE ON core.membership FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: mu_cadastral_link mu_cadastral_link_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER mu_cadastral_link_audit AFTER INSERT OR DELETE OR UPDATE ON core.mu_cadastral_link FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: organization organization_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER organization_audit AFTER INSERT OR DELETE OR UPDATE ON core.organization FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: owner owner_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER owner_audit AFTER INSERT OR DELETE OR UPDATE ON core.owner FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: owner_private owner_private_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER owner_private_audit AFTER INSERT OR DELETE OR UPDATE ON core.owner_private FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: property_access property_access_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER property_access_audit AFTER INSERT OR DELETE OR UPDATE ON core.property_access FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: property property_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER property_audit AFTER INSERT OR DELETE OR UPDATE ON core.property FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: property_commitment property_commitment_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER property_commitment_audit AFTER INSERT OR DELETE OR UPDATE ON core.property_commitment FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: property_owner property_owner_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER property_owner_audit AFTER INSERT OR DELETE OR UPDATE ON core.property_owner FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: reconstruction_finding reconstruction_finding_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER reconstruction_finding_audit AFTER INSERT OR DELETE OR UPDATE ON core.reconstruction_finding FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: access_log access_log_immutable; Type: TRIGGER; Schema: gov; Owner: -
--

CREATE TRIGGER access_log_immutable BEFORE DELETE OR UPDATE ON gov.access_log FOR EACH ROW EXECUTE FUNCTION audit.forbid_mutation();


--
-- Name: data_export data_export_audit; Type: TRIGGER; Schema: gov; Owner: -
--

CREATE TRIGGER data_export_audit AFTER INSERT OR DELETE OR UPDATE ON gov.data_export FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: deletion_request deletion_request_audit; Type: TRIGGER; Schema: gov; Owner: -
--

CREATE TRIGGER deletion_request_audit AFTER INSERT OR DELETE OR UPDATE ON gov.deletion_request FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: retention_policy retention_policy_audit; Type: TRIGGER; Schema: gov; Owner: -
--

CREATE TRIGGER retention_policy_audit AFTER INSERT OR DELETE OR UPDATE ON gov.retention_policy FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: metric metric_kind; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER metric_kind BEFORE INSERT OR UPDATE ON ref.metric FOR EACH ROW EXECUTE FUNCTION ref.check_metric_kind();


--
-- Name: species species_stable_code_immutable; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER species_stable_code_immutable BEFORE UPDATE ON ref.species FOR EACH ROW EXECUTE FUNCTION ref.forbid_stable_code_change();


--
-- Name: attachment attachment_created_by_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.attachment
    ADD CONSTRAINT attachment_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.app_user(id);


--
-- Name: attachment_link attachment_link_attachment_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.attachment_link
    ADD CONSTRAINT attachment_link_attachment_id_fkey FOREIGN KEY (attachment_id) REFERENCES core.attachment(id);


--
-- Name: attachment_link attachment_link_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.attachment_link
    ADD CONSTRAINT attachment_link_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: attachment attachment_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.attachment
    ADD CONSTRAINT attachment_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: cadastral_parcel cadastral_parcel_geo_import_feature_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.cadastral_parcel
    ADD CONSTRAINT cadastral_parcel_geo_import_feature_id_fkey FOREIGN KEY (geo_import_feature_id) REFERENCES core.geo_import_feature(id);


--
-- Name: cadastral_parcel cadastral_parcel_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.cadastral_parcel
    ADD CONSTRAINT cadastral_parcel_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: data_provenance data_provenance_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.data_provenance
    ADD CONSTRAINT data_provenance_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: data_provenance data_provenance_recorded_by_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.data_provenance
    ADD CONSTRAINT data_provenance_recorded_by_fkey FOREIGN KEY (recorded_by) REFERENCES core.app_user(id);


--
-- Name: data_provenance data_provenance_source_attachment_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.data_provenance
    ADD CONSTRAINT data_provenance_source_attachment_id_fkey FOREIGN KEY (source_attachment_id) REFERENCES core.attachment(id);


--
-- Name: forest_parcel_cadastral_link forest_parcel_cadastral_link_cadastral_parcel_id_property__fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.forest_parcel_cadastral_link
    ADD CONSTRAINT forest_parcel_cadastral_link_cadastral_parcel_id_property__fkey FOREIGN KEY (cadastral_parcel_id, property_id) REFERENCES core.cadastral_parcel(id, property_id);


--
-- Name: forest_parcel_cadastral_link forest_parcel_cadastral_link_forest_parcel_id_property_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.forest_parcel_cadastral_link
    ADD CONSTRAINT forest_parcel_cadastral_link_forest_parcel_id_property_id_fkey FOREIGN KEY (forest_parcel_id, property_id) REFERENCES core.forest_parcel(id, property_id);


--
-- Name: forest_parcel_cadastral_link forest_parcel_cadastral_link_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.forest_parcel_cadastral_link
    ADD CONSTRAINT forest_parcel_cadastral_link_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: forest_parcel forest_parcel_geo_import_feature_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.forest_parcel
    ADD CONSTRAINT forest_parcel_geo_import_feature_id_fkey FOREIGN KEY (geo_import_feature_id) REFERENCES core.geo_import_feature(id);


--
-- Name: forest_parcel forest_parcel_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.forest_parcel
    ADD CONSTRAINT forest_parcel_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: geo_import_feature geo_import_feature_geo_import_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.geo_import_feature
    ADD CONSTRAINT geo_import_feature_geo_import_id_fkey FOREIGN KEY (geo_import_id) REFERENCES core.geo_import(id);


--
-- Name: geo_import_feature geo_import_feature_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.geo_import_feature
    ADD CONSTRAINT geo_import_feature_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: geo_import geo_import_operator_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.geo_import
    ADD CONSTRAINT geo_import_operator_id_fkey FOREIGN KEY (operator_id) REFERENCES core.app_user(id);


--
-- Name: geo_import geo_import_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.geo_import
    ADD CONSTRAINT geo_import_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: geo_import geo_import_original_attachment_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.geo_import
    ADD CONSTRAINT geo_import_original_attachment_id_fkey FOREIGN KEY (original_attachment_id) REFERENCES core.attachment(id);


--
-- Name: management_unit management_unit_forest_parcel_id_property_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.management_unit
    ADD CONSTRAINT management_unit_forest_parcel_id_property_id_fkey FOREIGN KEY (forest_parcel_id, property_id) REFERENCES core.forest_parcel(id, property_id);


--
-- Name: management_unit management_unit_geo_import_feature_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.management_unit
    ADD CONSTRAINT management_unit_geo_import_feature_id_fkey FOREIGN KEY (geo_import_feature_id) REFERENCES core.geo_import_feature(id);


--
-- Name: management_unit management_unit_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.management_unit
    ADD CONSTRAINT management_unit_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: membership membership_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.membership
    ADD CONSTRAINT membership_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: membership membership_user_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.membership
    ADD CONSTRAINT membership_user_id_fkey FOREIGN KEY (user_id) REFERENCES core.app_user(id);


--
-- Name: mu_cadastral_link mu_cadastral_link_cadastral_parcel_id_property_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.mu_cadastral_link
    ADD CONSTRAINT mu_cadastral_link_cadastral_parcel_id_property_id_fkey FOREIGN KEY (cadastral_parcel_id, property_id) REFERENCES core.cadastral_parcel(id, property_id);


--
-- Name: mu_cadastral_link mu_cadastral_link_management_unit_id_property_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.mu_cadastral_link
    ADD CONSTRAINT mu_cadastral_link_management_unit_id_property_id_fkey FOREIGN KEY (management_unit_id, property_id) REFERENCES core.management_unit(id, property_id);


--
-- Name: mu_cadastral_link mu_cadastral_link_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.mu_cadastral_link
    ADD CONSTRAINT mu_cadastral_link_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: owner owner_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.owner
    ADD CONSTRAINT owner_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: owner_private owner_private_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.owner_private
    ADD CONSTRAINT owner_private_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: owner_private owner_private_owner_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.owner_private
    ADD CONSTRAINT owner_private_owner_id_fkey FOREIGN KEY (owner_id) REFERENCES core.owner(id);


--
-- Name: property_access property_access_membership_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property_access
    ADD CONSTRAINT property_access_membership_id_organization_id_fkey FOREIGN KEY (membership_id, organization_id) REFERENCES core.membership(id, organization_id);


--
-- Name: property_access property_access_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property_access
    ADD CONSTRAINT property_access_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: property_commitment property_commitment_attachment_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property_commitment
    ADD CONSTRAINT property_commitment_attachment_id_fkey FOREIGN KEY (attachment_id) REFERENCES core.attachment(id);


--
-- Name: property_commitment property_commitment_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property_commitment
    ADD CONSTRAINT property_commitment_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: property property_manager_user_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property
    ADD CONSTRAINT property_manager_user_id_fkey FOREIGN KEY (manager_user_id) REFERENCES core.app_user(id);


--
-- Name: property property_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property
    ADD CONSTRAINT property_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: property_owner property_owner_owner_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property_owner
    ADD CONSTRAINT property_owner_owner_id_fkey FOREIGN KEY (owner_id) REFERENCES core.owner(id);


--
-- Name: property_owner property_owner_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.property_owner
    ADD CONSTRAINT property_owner_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: reconstruction_finding reconstruction_finding_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.reconstruction_finding
    ADD CONSTRAINT reconstruction_finding_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: reconstruction_finding reconstruction_finding_resolved_by_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.reconstruction_finding
    ADD CONSTRAINT reconstruction_finding_resolved_by_fkey FOREIGN KEY (resolved_by) REFERENCES core.app_user(id);


--
-- Name: reconstruction_finding reconstruction_finding_source_attachment_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.reconstruction_finding
    ADD CONSTRAINT reconstruction_finding_source_attachment_id_fkey FOREIGN KEY (source_attachment_id) REFERENCES core.attachment(id);


--
-- Name: access_log access_log_organization_id_fkey; Type: FK CONSTRAINT; Schema: gov; Owner: -
--

ALTER TABLE ONLY gov.access_log
    ADD CONSTRAINT access_log_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: access_log access_log_user_id_fkey; Type: FK CONSTRAINT; Schema: gov; Owner: -
--

ALTER TABLE ONLY gov.access_log
    ADD CONSTRAINT access_log_user_id_fkey FOREIGN KEY (user_id) REFERENCES core.app_user(id);


--
-- Name: data_export data_export_organization_id_fkey; Type: FK CONSTRAINT; Schema: gov; Owner: -
--

ALTER TABLE ONLY gov.data_export
    ADD CONSTRAINT data_export_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: data_export data_export_requested_by_fkey; Type: FK CONSTRAINT; Schema: gov; Owner: -
--

ALTER TABLE ONLY gov.data_export
    ADD CONSTRAINT data_export_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.app_user(id);


--
-- Name: deletion_request deletion_request_approved_by_fkey; Type: FK CONSTRAINT; Schema: gov; Owner: -
--

ALTER TABLE ONLY gov.deletion_request
    ADD CONSTRAINT deletion_request_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES core.app_user(id);


--
-- Name: deletion_request deletion_request_organization_id_fkey; Type: FK CONSTRAINT; Schema: gov; Owner: -
--

ALTER TABLE ONLY gov.deletion_request
    ADD CONSTRAINT deletion_request_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: deletion_request deletion_request_requested_by_fkey; Type: FK CONSTRAINT; Schema: gov; Owner: -
--

ALTER TABLE ONLY gov.deletion_request
    ADD CONSTRAINT deletion_request_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.app_user(id);


--
-- Name: retention_policy retention_policy_organization_id_fkey; Type: FK CONSTRAINT; Schema: gov; Owner: -
--

ALTER TABLE ONLY gov.retention_policy
    ADD CONSTRAINT retention_policy_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: metric metric_canonical_unit_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.metric
    ADD CONSTRAINT metric_canonical_unit_fkey FOREIGN KEY (canonical_unit) REFERENCES ref.unit(code);


--
-- Name: species_name species_name_stable_code_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_name
    ADD CONSTRAINT species_name_stable_code_fkey FOREIGN KEY (stable_code) REFERENCES ref.species(stable_code);


--
-- Name: species species_nomenclature_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species
    ADD CONSTRAINT species_nomenclature_id_fkey FOREIGN KEY (nomenclature_id) REFERENCES ref.species_nomenclature(id);


--
-- Name: species species_replaced_by_code_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species
    ADD CONSTRAINT species_replaced_by_code_fkey FOREIGN KEY (replaced_by_code) REFERENCES ref.species(stable_code);


--
-- Name: species_synonym species_synonym_stable_code_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_synonym
    ADD CONSTRAINT species_synonym_stable_code_fkey FOREIGN KEY (stable_code) REFERENCES ref.species(stable_code);


--
-- Name: species species_taxonomic_parent_code_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species
    ADD CONSTRAINT species_taxonomic_parent_code_fkey FOREIGN KEY (taxonomic_parent_code) REFERENCES ref.species(stable_code);


--
-- Name: audit_event; Type: ROW SECURITY; Schema: audit; Owner: -
--

ALTER TABLE audit.audit_event ENABLE ROW LEVEL SECURITY;

--
-- Name: audit_event_default; Type: ROW SECURITY; Schema: audit; Owner: -
--

ALTER TABLE audit.audit_event_default ENABLE ROW LEVEL SECURITY;

--
-- Name: audit_event audit_owner; Type: POLICY; Schema: audit; Owner: -
--

CREATE POLICY audit_owner ON audit.audit_event TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: audit_event_default audit_owner; Type: POLICY; Schema: audit; Owner: -
--

CREATE POLICY audit_owner ON audit.audit_event_default TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: audit_event audit_read; Type: POLICY; Schema: audit; Owner: -
--

CREATE POLICY audit_read ON audit.audit_event FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: audit_event_default audit_read; Type: POLICY; Schema: audit; Owner: -
--

CREATE POLICY audit_read ON audit.audit_event_default FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: app_user; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.app_user ENABLE ROW LEVEL SECURITY;

--
-- Name: app_user app_user_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY app_user_read ON core.app_user FOR SELECT TO foret_app USING ((id IN ( SELECT m.user_id
   FROM core.membership m
  WHERE (m.organization_id = app.current_org_id()))));


--
-- Name: attachment; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.attachment ENABLE ROW LEVEL SECURITY;

--
-- Name: attachment attachment_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY attachment_delete ON core.attachment FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: attachment attachment_insert; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY attachment_insert ON core.attachment FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_write() AND ((sensitivity <> 'confidential'::core.sensitivity) OR app.can_manage())));


--
-- Name: attachment_link; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.attachment_link ENABLE ROW LEVEL SECURITY;

--
-- Name: attachment attachment_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY attachment_read ON core.attachment FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND ((sensitivity <> 'confidential'::core.sensitivity) OR app.can_manage())));


--
-- Name: attachment attachment_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY attachment_update ON core.attachment FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_write() AND ((sensitivity <> 'confidential'::core.sensitivity) OR app.can_manage()))) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: cadastral_parcel; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.cadastral_parcel ENABLE ROW LEVEL SECURITY;

--
-- Name: data_provenance; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.data_provenance ENABLE ROW LEVEL SECURITY;

--
-- Name: forest_parcel; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.forest_parcel ENABLE ROW LEVEL SECURITY;

--
-- Name: forest_parcel_cadastral_link; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.forest_parcel_cadastral_link ENABLE ROW LEVEL SECURITY;

--
-- Name: geo_import; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.geo_import ENABLE ROW LEVEL SECURITY;

--
-- Name: geo_import_feature; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.geo_import_feature ENABLE ROW LEVEL SECURITY;

--
-- Name: management_unit; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.management_unit ENABLE ROW LEVEL SECURITY;

--
-- Name: membership; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.membership ENABLE ROW LEVEL SECURITY;

--
-- Name: membership membership_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY membership_read ON core.membership FOR SELECT TO foret_app USING ((organization_id = app.current_org_id()));


--
-- Name: mu_cadastral_link; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.mu_cadastral_link ENABLE ROW LEVEL SECURITY;

--
-- Name: organization; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.organization ENABLE ROW LEVEL SECURITY;

--
-- Name: organization organization_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY organization_read ON core.organization FOR SELECT TO foret_app USING ((id = app.current_org_id()));


--
-- Name: owner; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.owner ENABLE ROW LEVEL SECURITY;

--
-- Name: app_user owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.app_user TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: attachment owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.attachment TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: attachment_link owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.attachment_link TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: cadastral_parcel owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.cadastral_parcel TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: data_provenance owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.data_provenance TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: forest_parcel owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.forest_parcel TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: forest_parcel_cadastral_link owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.forest_parcel_cadastral_link TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: geo_import owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.geo_import TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: geo_import_feature owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.geo_import_feature TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: management_unit owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.management_unit TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: membership owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.membership TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: mu_cadastral_link owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.mu_cadastral_link TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: organization owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.organization TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: owner owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.owner TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: owner_private owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.owner_private TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: property owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.property TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: property_access owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.property_access TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: property_commitment owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.property_commitment TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: property_owner owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.property_owner TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: reconstruction_finding owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.reconstruction_finding TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: owner_private; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.owner_private ENABLE ROW LEVEL SECURITY;

--
-- Name: owner_private owner_private_manage; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_private_manage ON core.owner_private TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: owner owner_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_read ON core.owner FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND (app.can_manage() OR (EXISTS ( SELECT 1
   FROM core.property_owner po
  WHERE (po.owner_id = owner.id))))));


--
-- Name: owner owner_write; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_write ON core.owner TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: property; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.property ENABLE ROW LEVEL SECURITY;

--
-- Name: property_access; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.property_access ENABLE ROW LEVEL SECURITY;

--
-- Name: property_access property_access_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY property_access_read ON core.property_access FOR SELECT TO foret_app USING ((organization_id = app.current_org_id()));


--
-- Name: property_access property_access_write; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY property_access_write ON core.property_access TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: property_commitment; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.property_commitment ENABLE ROW LEVEL SECURITY;

--
-- Name: property property_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY property_delete ON core.property FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: property property_insert; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY property_insert ON core.property FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: property_owner; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.property_owner ENABLE ROW LEVEL SECURITY;

--
-- Name: property property_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY property_read ON core.property FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(id)));


--
-- Name: property property_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY property_update ON core.property FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(id, 'write'::text))) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: reconstruction_finding; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.reconstruction_finding ENABLE ROW LEVEL SECURITY;

--
-- Name: attachment_link tenant_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_delete ON core.attachment_link FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: cadastral_parcel tenant_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_delete ON core.cadastral_parcel FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: data_provenance tenant_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_delete ON core.data_provenance FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: forest_parcel tenant_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_delete ON core.forest_parcel FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: forest_parcel_cadastral_link tenant_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_delete ON core.forest_parcel_cadastral_link FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: geo_import tenant_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_delete ON core.geo_import FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: management_unit tenant_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_delete ON core.management_unit FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: mu_cadastral_link tenant_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_delete ON core.mu_cadastral_link FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: property_commitment tenant_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_delete ON core.property_commitment FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: property_owner tenant_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_delete ON core.property_owner FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: reconstruction_finding tenant_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_delete ON core.reconstruction_finding FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: cadastral_parcel tenant_insert; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_insert ON core.cadastral_parcel FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: data_provenance tenant_insert; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_insert ON core.data_provenance FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: forest_parcel tenant_insert; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_insert ON core.forest_parcel FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: forest_parcel_cadastral_link tenant_insert; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_insert ON core.forest_parcel_cadastral_link FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: management_unit tenant_insert; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_insert ON core.management_unit FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: mu_cadastral_link tenant_insert; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_insert ON core.mu_cadastral_link FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: property_commitment tenant_insert; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_insert ON core.property_commitment FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: property_owner tenant_insert; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_insert ON core.property_owner FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: reconstruction_finding tenant_insert; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_insert ON core.reconstruction_finding FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: attachment_link tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.attachment_link FOR SELECT TO foret_app USING ((organization_id = app.current_org_id()));


--
-- Name: cadastral_parcel tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.cadastral_parcel FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: data_provenance tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.data_provenance FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: forest_parcel tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.forest_parcel FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: forest_parcel_cadastral_link tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.forest_parcel_cadastral_link FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: geo_import tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.geo_import FOR SELECT TO foret_app USING ((organization_id = app.current_org_id()));


--
-- Name: geo_import_feature tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.geo_import_feature FOR SELECT TO foret_app USING ((organization_id = app.current_org_id()));


--
-- Name: management_unit tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.management_unit FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: mu_cadastral_link tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.mu_cadastral_link FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: property_commitment tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.property_commitment FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: property_owner tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.property_owner FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: reconstruction_finding tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.reconstruction_finding FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: attachment_link tenant_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_update ON core.attachment_link FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_write())) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: cadastral_parcel tenant_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_update ON core.cadastral_parcel FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: data_provenance tenant_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_update ON core.data_provenance FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: forest_parcel tenant_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_update ON core.forest_parcel FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: forest_parcel_cadastral_link tenant_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_update ON core.forest_parcel_cadastral_link FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: geo_import tenant_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_update ON core.geo_import FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_write())) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: management_unit tenant_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_update ON core.management_unit FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: mu_cadastral_link tenant_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_update ON core.mu_cadastral_link FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: property_commitment tenant_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_update ON core.property_commitment FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: property_owner tenant_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_update ON core.property_owner FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: reconstruction_finding tenant_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_update ON core.reconstruction_finding FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: attachment_link tenant_write; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_write ON core.attachment_link FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_write()));


--
-- Name: geo_import tenant_write; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_write ON core.geo_import FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_write()));


--
-- Name: geo_import_feature tenant_write; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_write ON core.geo_import_feature FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_write()));


--
-- Name: access_log; Type: ROW SECURITY; Schema: gov; Owner: -
--

ALTER TABLE gov.access_log ENABLE ROW LEVEL SECURITY;

--
-- Name: access_log access_log_owner; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY access_log_owner ON gov.access_log TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: access_log access_log_read; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY access_log_read ON gov.access_log FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: data_export; Type: ROW SECURITY; Schema: gov; Owner: -
--

ALTER TABLE gov.data_export ENABLE ROW LEVEL SECURITY;

--
-- Name: deletion_request; Type: ROW SECURITY; Schema: gov; Owner: -
--

ALTER TABLE gov.deletion_request ENABLE ROW LEVEL SECURITY;

--
-- Name: data_export owner_all; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY owner_all ON gov.data_export TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: deletion_request owner_all; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY owner_all ON gov.deletion_request TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: retention_policy owner_all; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY owner_all ON gov.retention_policy TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: retention_policy; Type: ROW SECURITY; Schema: gov; Owner: -
--

ALTER TABLE gov.retention_policy ENABLE ROW LEVEL SECURITY;

--
-- Name: data_export tenant_insert; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY tenant_insert ON gov.data_export FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: deletion_request tenant_insert; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY tenant_insert ON gov.deletion_request FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: retention_policy tenant_insert; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY tenant_insert ON gov.retention_policy FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: data_export tenant_read; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY tenant_read ON gov.data_export FOR SELECT TO foret_app USING ((organization_id = app.current_org_id()));


--
-- Name: deletion_request tenant_read; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY tenant_read ON gov.deletion_request FOR SELECT TO foret_app USING ((organization_id = app.current_org_id()));


--
-- Name: retention_policy tenant_read; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY tenant_read ON gov.retention_policy FOR SELECT TO foret_app USING ((organization_id = app.current_org_id()));


--
-- Name: data_export tenant_update; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY tenant_update ON gov.data_export FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: deletion_request tenant_update; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY tenant_update ON gov.deletion_request FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: retention_policy tenant_update; Type: POLICY; Schema: gov; Owner: -
--

CREATE POLICY tenant_update ON gov.retention_policy FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK ((organization_id = app.current_org_id()));


--
-- PostgreSQL database dump complete
--

\unrestrict SwYQGKjxqwDx9Ud6qwWlDVKe8gSeZ3MToIG7NTCqEV4rr5oaqedBjm3JeUXV9yp

