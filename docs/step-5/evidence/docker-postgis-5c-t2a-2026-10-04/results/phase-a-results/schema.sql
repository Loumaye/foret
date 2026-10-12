--
-- PostgreSQL database dump
--

\restrict tzEe93bAxn1Wx6J37PFVIhgYatyycp1b84chCoApckeDclSDfwUyzsvabBjgBIU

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
-- Name: corpus; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA corpus;


--
-- Name: geo; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA geo;


--
-- Name: gov; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA gov;


--
-- Name: inv; Type: SCHEMA; Schema: -; Owner: -
--

CREATE SCHEMA inv;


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
-- Name: decision_author(); Type: FUNCTION; Schema: app; Owner: -
--

CREATE FUNCTION app.decision_author() RETURNS uuid
    LANGUAGE sql STABLE
    AS $$ SELECT CASE WHEN current_user = 'foret_app' THEN app.current_user_id() END $$;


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
-- Name: acknowledge_conflict(uuid, text); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.acknowledge_conflict(p_id uuid, p_note text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
  IF NOT app.can_manage() OR NOT EXISTS (SELECT 1 FROM corpus.conformity_conflict WHERE id = p_id AND organization_id = app.current_org_id()) THEN
    RAISE EXCEPTION 'Accusé de réception : réservé aux managers de l''organisation' USING ERRCODE = '42501';
  END IF;
  IF coalesce(length(btrim(p_note)), 0) = 0 THEN RAISE EXCEPTION 'Accusé de réception : note obligatoire' USING ERRCODE = '23514'; END IF;
  UPDATE corpus.conformity_conflict SET status = 'acknowledged', acknowledged_by = app.current_user_id(), acknowledged_at = now(), acknowledged_note = p_note
   WHERE id = p_id AND status = 'open';
  IF NOT FOUND THEN RAISE EXCEPTION 'Accusé de réception : conflit non ouvert' USING ERRCODE = '23514'; END IF;
END $$;


--
-- Name: activation_check_citation(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.activation_check_citation(p_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
  IF (SELECT d.status FROM corpus.citation c JOIN corpus.source_document d ON d.id = c.document_id WHERE c.id = p_id) <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Citation d''un document non ACTIVE' USING ERRCODE = '23514';
  END IF;
END $$;


--
-- Name: activation_check_document(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.activation_check_document(p_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE d corpus.source_document%ROWTYPE; p corpus.source_document%ROWTYPE;
BEGIN
  SELECT * INTO d FROM corpus.source_document WHERE id = p_id;
  IF d.attachment_sha256 IS NULL THEN RAISE EXCEPTION 'Document sans fichier source (empreinte)' USING ERRCODE = '23514'; END IF;
  IF NOT EXISTS (SELECT 1 FROM corpus.document_territory WHERE document_id = p_id) THEN
    RAISE EXCEPTION 'Document sans territoire d''application' USING ERRCODE = '23514';
  END IF;
  IF d.parent_document_id IS NOT NULL THEN
    SELECT * INTO p FROM corpus.source_document WHERE id = d.parent_document_id;
    IF p.status <> 'ACTIVE' THEN RAISE EXCEPTION 'Document principal non ACTIVE' USING ERRCODE = '23514'; END IF;
    IF p.rule_family <> d.rule_family THEN RAISE EXCEPTION 'Annexe et document principal de familles différentes' USING ERRCODE = '23514'; END IF;
    IF p.organization_id IS DISTINCT FROM d.organization_id THEN RAISE EXCEPTION 'Annexe et document principal de portées différentes' USING ERRCODE = '23514'; END IF;
  END IF;
  IF EXISTS (SELECT 1 FROM corpus.document_link l JOIN corpus.source_document t ON t.id = l.to_document_id
              WHERE l.from_document_id = p_id AND t.status <> 'ACTIVE' AND NOT (l.link_kind = 'supersedes' AND t.status = 'ARCHIVED')) THEN
    RAISE EXCEPTION 'Document lié (approbation, modification ou document remplacé) non ACTIVE' USING ERRCODE = '23514';
  END IF;
END $$;


--
-- Name: activation_check_rule_version(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.activation_check_rule_version(p_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE v corpus.rule_version%ROWTYPE; bad text; n int; synth boolean[]; rel record;
BEGIN
  SELECT * INTO v FROM corpus.rule_version WHERE id = p_id;
  IF v.rule_family = 'manager_decision' THEN
    RAISE EXCEPTION 'Décision du gestionnaire : corpus.record_manager_decision()' USING ERRCODE = '23514';
  END IF;
  IF v.effective_from IS NULL THEN RAISE EXCEPTION 'Activation : effective_from obligatoire' USING ERRCODE = '23514'; END IF;
  IF NOT EXISTS (SELECT 1 FROM corpus.rule_citation WHERE rule_version_id = p_id AND role = 'statement') THEN
    RAISE EXCEPTION 'Activation : aucune citation d''énoncé' USING ERRCODE = '23514';
  END IF;
  WITH cits AS (
    SELECT citation_id FROM corpus.rule_citation WHERE rule_version_id = p_id
    UNION SELECT citation_id FROM corpus.rule_parameter WHERE rule_version_id = p_id)
  SELECT string_agg(DISTINCT CASE
      WHEN c.status <> 'ACTIVE' THEN 'citation non ACTIVE'
      WHEN d.status <> 'ACTIVE' THEN 'document non ACTIVE'
      WHEN d.rule_family <> v.rule_family THEN 'famille du document (' || d.rule_family || ') ≠ famille de la règle (' || v.rule_family || ')'
      WHEN d.legal_status IN ('superseded', 'repealed') THEN 'document ' || d.legal_status
      WHEN d.in_force_from IS NOT NULL AND v.effective_from < d.in_force_from THEN 'période avant la vigueur du document'
      WHEN d.in_force_to IS NOT NULL AND (v.effective_to IS NULL OR v.effective_to > d.in_force_to) THEN 'période au-delà de la vigueur du document'
    END, ' ; '), array_agg(DISTINCT d.is_synthetic)
    INTO bad, synth
    FROM cits JOIN corpus.citation c ON c.id = cits.citation_id JOIN corpus.source_document d ON d.id = c.document_id;
  IF bad IS NOT NULL THEN RAISE EXCEPTION 'Activation : %', bad USING ERRCODE = '23514'; END IF;
  IF cardinality(synth) > 1 THEN RAISE EXCEPTION 'Activation : documents synthétiques et réels mélangés' USING ERRCODE = '23514'; END IF;
  -- M1 : effet connu → sourcé (citation de rôle « effect ») ; effet NULL = non établi, légitime.
  IF v.breach_effect IS NOT NULL AND NOT EXISTS (SELECT 1 FROM corpus.rule_citation WHERE rule_version_id = p_id AND role = 'effect') THEN
    RAISE EXCEPTION 'Activation : effet % sans citation de rôle « effect »', v.breach_effect USING ERRCODE = '23514';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM corpus.rule_territory WHERE rule_version_id = p_id) THEN
    RAISE EXCEPTION 'Activation : aucune clause territoriale' USING ERRCODE = '23514';
  END IF;
  SELECT count(*) INTO n FROM (SELECT DISTINCT clause_no FROM corpus.rule_territory WHERE rule_version_id = p_id) k,
         (SELECT DISTINCT c.document_id FROM corpus.rule_citation rc JOIN corpus.citation c ON c.id = rc.citation_id WHERE rc.rule_version_id = p_id AND rc.role = 'statement') doc
   WHERE NOT EXISTS (SELECT 1 FROM corpus.rule_territory t JOIN corpus.document_territory dt ON dt.document_id = doc.document_id
                      WHERE t.rule_version_id = p_id AND t.clause_no = k.clause_no AND ref.territory_touches(t.territory_id, dt.territory_id, v.effective_from));
  IF n > 0 THEN RAISE EXCEPTION 'Activation : clause territoriale sans lien avec le territoire du document (portée vide)' USING ERRCODE = '23514'; END IF;
  IF (v.species_scope_mode = 'listed') <> EXISTS (SELECT 1 FROM corpus.rule_species WHERE rule_version_id = p_id)
     OR (v.species_scope_mode = 'group') <> EXISTS (SELECT 1 FROM corpus.rule_species_group WHERE rule_version_id = p_id) THEN
    RAISE EXCEPTION 'Activation : portée essences incohérente avec le mode %', v.species_scope_mode USING ERRCODE = '23514';
  END IF;
  IF EXISTS (SELECT 1 FROM corpus.rule_species_group x JOIN ref.species_group g ON g.id = x.species_group_id
              WHERE x.rule_version_id = p_id AND (g.status <> 'ACTIVE' OR (g.organization_id IS NOT NULL AND g.organization_id IS DISTINCT FROM v.organization_id))) THEN
    RAISE EXCEPTION 'Activation : groupe d''essences non ACTIVE ou hors portée' USING ERRCODE = '23514';
  END IF;
  IF (v.stage_scope_mode = 'listed') <> EXISTS (SELECT 1 FROM corpus.rule_stage WHERE rule_version_id = p_id) THEN
    RAISE EXCEPTION 'Activation : portée stades incohérente avec le mode %', v.stage_scope_mode USING ERRCODE = '23514';
  END IF;
  IF EXISTS (SELECT 1 FROM corpus.rule_stage x JOIN corpus.term t ON t.id = x.term_id
              WHERE x.rule_version_id = p_id AND (t.status <> 'ACTIVE' OR t.term_kind NOT IN ('stage', 'structure'))) THEN
    RAISE EXCEPTION 'Activation : stade non ACTIVE ou terme d''un autre type' USING ERRCODE = '23514';
  END IF;
  IF (v.station_scope_mode = 'listed') <> EXISTS (SELECT 1 FROM corpus.rule_station WHERE rule_version_id = p_id) THEN
    RAISE EXCEPTION 'Activation : portée stations incohérente avec le mode %', v.station_scope_mode USING ERRCODE = '23514';
  END IF;
  IF EXISTS (SELECT 1 FROM corpus.rule_station x JOIN corpus.term t ON t.id = x.term_id
              WHERE x.rule_version_id = p_id AND (t.status <> 'ACTIVE' OR t.term_kind <> 'station')) THEN
    RAISE EXCEPTION 'Activation : station non ACTIVE ou terme d''un autre type' USING ERRCODE = '23514';
  END IF;
  PERFORM corpus.check_condition(v.condition, p_id);
  -- M4 : toutes les relations exception_of touchant cette version sont revérifiées, sortantes (elle est l'exception)
  -- et entrantes (elle est la règle de base) : l'une ou l'autre a pu changer en brouillon depuis la relation.
  FOR rel IN SELECT from_version_id, to_version_id FROM corpus.rule_relation
              WHERE relation = 'exception_of' AND (from_version_id = p_id OR to_version_id = p_id) LOOP
    PERFORM corpus.check_exception_scope(rel.from_version_id, rel.to_version_id);
  END LOOP;
  UPDATE corpus.rule_version SET is_synthetic = synth[1] WHERE id = p_id;
END $$;


--
-- Name: activation_check_species_group(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.activation_check_species_group(p_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
  IF (SELECT source_ref FROM ref.species_group WHERE id = p_id) IS NULL THEN
    RAISE EXCEPTION 'Groupe d''essences sans source' USING ERRCODE = '23514';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM ref.species_group_member WHERE group_id = p_id) THEN
    RAISE EXCEPTION 'Groupe d''essences sans membre' USING ERRCODE = '23514';
  END IF;
END $$;


--
-- Name: activation_check_term(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.activation_check_term(p_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE t corpus.term%ROWTYPE;
BEGIN
  SELECT * INTO t FROM corpus.term WHERE id = p_id;
  IF (SELECT status FROM corpus.citation WHERE id = t.citation_id) <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Terme : citation non ACTIVE' USING ERRCODE = '23514';
  END IF;
  IF t.vocabulary_document_id IS NOT NULL AND (SELECT status FROM corpus.source_document WHERE id = t.vocabulary_document_id) <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Terme : document de vocabulaire non ACTIVE' USING ERRCODE = '23514';
  END IF;
END $$;


--
-- Name: activation_check_variable(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.activation_check_variable(p_id uuid) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE c uuid;
BEGIN
  SELECT citation_id INTO c FROM corpus.variable WHERE id = p_id;
  IF c IS NOT NULL AND (SELECT status FROM corpus.citation WHERE id = c) <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Variable : citation non ACTIVE' USING ERRCODE = '23514';
  END IF;
END $$;


--
-- Name: add_reviewed_columns(text); Type: PROCEDURE; Schema: corpus; Owner: -
--

CREATE PROCEDURE corpus.add_reviewed_columns(IN p_table text)
    LANGUAGE plpgsql
    AS $_$
DECLARE n text := replace(p_table, '.', '_');
BEGIN
  EXECUTE format($f$ALTER TABLE %1$s
    ADD COLUMN organization_id uuid REFERENCES core.organization(id),
    ADD COLUMN scope text NOT NULL CHECK (scope IN ('platform', 'organization')),
    ADD COLUMN status text NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT', 'ACTIVE', 'ARCHIVED')),
    ADD COLUMN review_status text NOT NULL DEFAULT 'candidate'
      CHECK (review_status IN ('candidate', 'transcribed', 'checked', 'validated', 'ambiguous', 'rejected', 'decided')),
    ADD COLUMN content_hash char(64),
    ADD COLUMN transcribed_by uuid REFERENCES core.app_user(id),
    ADD COLUMN transcribed_at timestamptz,
    ADD COLUMN checked_by uuid REFERENCES core.app_user(id),
    ADD COLUMN checked_at timestamptz,
    ADD COLUMN validated_by uuid REFERENCES core.app_user(id),
    ADD COLUMN validated_at timestamptz,
    ADD COLUMN review_policy_applied integer CHECK (review_policy_applied IN (2, 3)),
    ADD COLUMN activated_at timestamptz,
    ADD COLUMN archived_at timestamptz,
    ADD COLUMN created_at timestamptz NOT NULL DEFAULT now(),
    ADD COLUMN promoted_from_id uuid,
    ADD CONSTRAINT %2$s_scope_org CHECK ((scope = 'platform') = (organization_id IS NULL)),
    ADD CONSTRAINT %2$s_hash_when_active CHECK ((status = 'DRAFT') = (content_hash IS NULL)),
    ADD CONSTRAINT %2$s_active_reviewed CHECK (status = 'DRAFT' OR review_status IN ('validated', 'checked', 'decided')),
    ADD CONSTRAINT %2$s_two_people CHECK ((checked_by IS NULL OR checked_by <> transcribed_by) AND (validated_by IS NULL OR validated_by <> transcribed_by))$f$,
    p_table, n);
  EXECUTE format('CREATE TRIGGER %1$s_guard BEFORE INSERT OR UPDATE OR DELETE ON %2$s FOR EACH ROW EXECUTE FUNCTION corpus.guard_reviewed()', split_part(p_table, '.', 2), p_table);
  EXECUTE format('ALTER TABLE %s ENABLE ROW LEVEL SECURITY', p_table);
  EXECUTE format('ALTER TABLE %s FORCE ROW LEVEL SECURITY', p_table);
  -- Usage normal : ACTIVE seulement ; brouillons, candidats et archives : personnes habilitées de la portée.
  EXECUTE format('CREATE POLICY read_active ON %s FOR SELECT TO foret_app USING ((status = ''ACTIVE'' AND (organization_id IS NULL OR organization_id = app.current_org_id())) OR corpus.can_review_scope(organization_id))', p_table);
  EXECUTE format('CREATE POLICY insert_transcriber ON %s FOR INSERT TO foret_app WITH CHECK (scope = ''organization'' AND organization_id = app.current_org_id() AND corpus.has_capability(organization_id, ''transcriber''))', p_table);
  EXECUTE format('CREATE POLICY update_reviewer ON %s FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND corpus.can_review_scope(organization_id)) WITH CHECK (organization_id = app.current_org_id())', p_table);
  EXECUTE format('CREATE POLICY delete_transcriber ON %s FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND corpus.has_capability(organization_id, ''transcriber''))', p_table);
  EXECUTE format('CREATE POLICY owner_all ON %s FOR ALL TO foret_owner USING (true) WITH CHECK (true)', p_table);
  EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON %s TO foret_app', p_table);
  EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON %2$s FOR EACH ROW EXECUTE FUNCTION audit.capture()', split_part(p_table, '.', 2), p_table);
END $_$;


--
-- Name: append_only(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.append_only() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION '%.% : ajout seul (ni modification ni suppression)', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
END $$;


--
-- Name: can_review_scope(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.can_review_scope(p_org uuid) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT EXISTS (SELECT 1 FROM corpus.reviewer_grant g
                  WHERE g.user_id = app.current_user_id() AND g.revoked_at IS NULL
                    AND g.organization_id IS NOT DISTINCT FROM p_org
                    AND (p_org IS NULL OR p_org = app.current_org_id()))
$$;


--
-- Name: candidate_documents(uuid, date, text, text); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.candidate_documents(p_place uuid, p_at date, p_family text DEFAULT 'regulatory'::text, p_type text DEFAULT NULL::text) RETURNS TABLE(document_id uuid, document_code text, edition_as_written text, document_type text, legal_status text, in_force_from date, in_force_to date, status text, review_status text, matched_territory uuid)
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT DISTINCT ON (d.id) d.id, d.document_code, d.edition_as_written, d.document_type, d.legal_status, d.in_force_from, d.in_force_to,
         d.status, d.review_status, dt.territory_id
    FROM corpus.source_document d
    JOIN corpus.document_territory dt ON dt.document_id = d.id
   WHERE d.rule_family = p_family
     AND (p_type IS NULL OR d.document_type = p_type)
     AND (dt.territory_id = p_place OR ref.territory_within(p_place, dt.territory_id, p_at))
     AND (d.in_force_from IS NULL OR d.in_force_from <= p_at)
     AND (d.in_force_to IS NULL OR p_at < d.in_force_to)
   ORDER BY d.id, dt.territory_id
$$;


--
-- Name: canonical_json(jsonb); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.canonical_json(p jsonb) RETURNS text
    LANGUAGE plpgsql IMMUTABLE
    AS $_$
DECLARE t text; out text; n numeric;
BEGIN
  IF p IS NULL THEN RAISE EXCEPTION 'Forme canonique : valeur SQL NULL' USING ERRCODE = '22004'; END IF;
  t := jsonb_typeof(p);
  IF t = 'object' THEN
    IF EXISTS (SELECT 1 FROM jsonb_object_keys(p) k WHERE k !~ '^[ -~]*$') THEN
      RAISE EXCEPTION 'Forme canonique : clé non ASCII' USING ERRCODE = '22023';
    END IF;
    SELECT '{' || coalesce(string_agg(to_json(key)::text || ':' || corpus.canonical_json(value), ',' ORDER BY key COLLATE "C"), '') || '}'
      INTO out FROM jsonb_each(p);
  ELSIF t = 'array' THEN
    SELECT '[' || coalesce(string_agg(corpus.canonical_json(value), ',' ORDER BY ord), '') || ']'
      INTO out FROM jsonb_array_elements(p) WITH ORDINALITY AS a(value, ord);
  ELSIF t = 'string' THEN
    out := to_json(p #>> '{}')::text;
  ELSIF t = 'number' THEN
    n := (p #>> '{}')::numeric;
    IF n <> trunc(n) OR abs(n) > 9007199254740991 THEN
      RAISE EXCEPTION 'Forme canonique : nombre non entier ou hors plage (%), utiliser une chaîne décimale', n USING ERRCODE = '22023';
    END IF;
    out := (n::bigint)::text;
  ELSE
    out := p::text;   -- true, false, null
  END IF;
  RETURN out;
END $_$;


--
-- Name: check_citation(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.check_citation() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE d corpus.source_document%ROWTYPE;
BEGIN
  SELECT * INTO d FROM corpus.source_document WHERE id = NEW.document_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Document % absent', NEW.document_id USING ERRCODE = '23503'; END IF;
  IF d.organization_id IS DISTINCT FROM NEW.organization_id THEN
    RAISE EXCEPTION 'Citation et document de portées différentes' USING ERRCODE = '23514';
  END IF;
  IF d.requires_file_page AND NEW.file_page_from IS NULL THEN
    RAISE EXCEPTION 'Ce document exige une page de fichier pour chaque citation' USING ERRCODE = '23514';
  END IF;
  IF d.rule_family <> 'regulatory' AND length(coalesce(NEW.excerpt, '')) > corpus.excerpt_limit() THEN
    RAISE EXCEPTION 'Extrait hors réglementaire limité à % caractères (règle interne)', corpus.excerpt_limit() USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;


--
-- Name: check_condition(jsonb, uuid, text); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.check_condition(p jsonb, p_version uuid, p_path text DEFAULT '$'::text) RETURNS void
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $_$
DECLARE keys text; x jsonb; i int := 0; l text; r text; h text;
BEGIN
  IF jsonb_typeof(p) <> 'object' THEN RAISE EXCEPTION 'Condition % : objet attendu', p_path USING ERRCODE = '23514'; END IF;
  IF jsonb_path_exists(p, 'strict $.** ? (@.type() == "number")') THEN
    RAISE EXCEPTION 'Condition % : valeur numérique interdite (paramètre cité obligatoire)', p_path USING ERRCODE = '23514';
  END IF;
  SELECT string_agg(k, ',' ORDER BY k) INTO keys FROM jsonb_object_keys(p) k;
  CASE keys
    WHEN 'and', 'or' THEN
      IF jsonb_typeof(p -> keys) <> 'array' OR jsonb_array_length(p -> keys) < 2 THEN
        RAISE EXCEPTION 'Condition % : % exige au moins deux conditions', p_path, keys USING ERRCODE = '23514';
      END IF;
      FOR x IN SELECT value FROM jsonb_array_elements(p -> keys) LOOP
        PERFORM corpus.check_condition(x, p_version, p_path || '.' || keys || '[' || i || ']'); i := i + 1;
      END LOOP;
    WHEN 'not' THEN PERFORM corpus.check_condition(p -> 'not', p_version, p_path || '.not');
    WHEN 'cmp,left,right' THEN
      IF p ->> 'cmp' NOT IN ('<', '<=', '=', '>=', '>', '<>') THEN RAISE EXCEPTION 'Condition % : comparateur inconnu', p_path USING ERRCODE = '23514'; END IF;
      l := corpus.condition_operand(p -> 'left', p_version, p_path || '.left');
      r := corpus.condition_operand(p -> 'right', p_version, p_path || '.right');
      IF split_part(l, '|', 1) IN ('boolean', 'category') AND p ->> 'cmp' NOT IN ('=', '<>') THEN
        RAISE EXCEPTION 'Condition % : ordre non défini sur ce type', p_path USING ERRCODE = '23514';
      END IF;
      PERFORM corpus.condition_comparable(l, r, p_path);
    WHEN 'between,high,low' THEN
      x := p -> 'between';
      l := corpus.condition_operand(x, p_version, p_path || '.between');
      PERFORM corpus.condition_comparable(l, corpus.condition_operand(p -> 'low', p_version, p_path || '.low'), p_path);
      PERFORM corpus.condition_comparable(l, corpus.condition_operand(p -> 'high', p_version, p_path || '.high'), p_path);
    WHEN 'in,set' THEN
      IF (SELECT string_agg(k, ',') FROM jsonb_object_keys(p -> 'set') k) <> 'param' THEN RAISE EXCEPTION 'Condition % : set = { param }', p_path USING ERRCODE = '23514'; END IF;
      l := corpus.condition_operand(p -> 'in', p_version, p_path || '.in');
      r := corpus.condition_operand(p -> 'set', p_version, p_path || '.set');
      IF split_part(l, '|', 1) <> 'category' OR split_part(r, '|', 1) <> 'category' THEN
        RAISE EXCEPTION 'Condition % : in exige une variable et un paramètre catégoriels', p_path USING ERRCODE = '23514';
      END IF;
    WHEN 'is_known' THEN
      IF (SELECT string_agg(k, ',') FROM jsonb_object_keys(p -> 'is_known') k) <> 'var' THEN RAISE EXCEPTION 'Condition % : is_known porte sur une variable', p_path USING ERRCODE = '23514'; END IF;
      h := corpus.condition_operand(p -> 'is_known', p_version, p_path || '.is_known');
    ELSE
      RAISE EXCEPTION 'Condition % : opérateur inconnu ou clés invalides (%)', p_path, keys USING ERRCODE = '23514';
  END CASE;
END $_$;


--
-- Name: check_document_link(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.check_document_link() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE f corpus.source_document%ROWTYPE; t corpus.source_document%ROWTYPE;
BEGIN
  SELECT * INTO f FROM corpus.source_document WHERE id = NEW.from_document_id;
  SELECT * INTO t FROM corpus.source_document WHERE id = NEW.to_document_id;
  IF f.organization_id IS DISTINCT FROM t.organization_id OR f.scope <> t.scope THEN
    RAISE EXCEPTION 'Lien entre documents de portées différentes' USING ERRCODE = '23514';
  END IF;
  IF NEW.link_kind = 'approved_by' AND t.document_type <> 'approval_act' THEN
    RAISE EXCEPTION 'approved_by : la cible doit être un acte d''approbation (document_type approval_act)' USING ERRCODE = '23514';
  END IF;
  IF NEW.link_kind = 'copy_of' AND f.document_type <> t.document_type THEN
    RAISE EXCEPTION 'copy_of : la copie et l''original doivent être du même type de document' USING ERRCODE = '23514';
  END IF;
  IF NEW.link_kind = 'supersedes' AND f.is_synthetic <> t.is_synthetic THEN
    RAISE EXCEPTION 'supersedes : documents synthétique et réel mélangés' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;


--
-- Name: check_exception_scope(uuid, uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.check_exception_scope(p_from uuid, p_to uuid) RETURNS void
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE f corpus.rule_version%ROWTYPE; t corpus.rule_version%ROWTYPE; at date; n int;
BEGIN
  SELECT * INTO f FROM corpus.rule_version WHERE id = p_from;
  SELECT * INTO t FROM corpus.rule_version WHERE id = p_to;
  IF t.id IS NULL OR f.id IS NULL THEN
    RAISE EXCEPTION 'exception_of : version % ou % absente', p_from, p_to USING ERRCODE = '23503';
  END IF;
  IF f.rule_family <> 'regulatory' OR t.rule_family <> 'regulatory' THEN
    RAISE EXCEPTION 'exception_of : exception et règle doivent être réglementaires' USING ERRCODE = '23514';
  END IF;
  IF f.organization_id IS DISTINCT FROM t.organization_id THEN
    RAISE EXCEPTION 'exception_of : exception et règle de portées différentes' USING ERRCODE = '42501';
  END IF;
  IF f.condition = '{}'::jsonb OR f.condition = t.condition THEN
    RAISE EXCEPTION 'exception_of : l''exception doit porter sa propre condition (non vide, différente de la règle)' USING ERRCODE = '23514';
  END IF;
  -- Source : au moins une citation d'énoncé, dans un document de la règle ou de sa famille documentaire (parent / annexe).
  IF NOT EXISTS (SELECT 1 FROM corpus.rule_citation WHERE rule_version_id = p_from AND role = 'statement') THEN
    RAISE EXCEPTION 'exception_of : exception sans citation d''énoncé' USING ERRCODE = '23514';
  END IF;
  IF NOT EXISTS (
      SELECT 1 FROM corpus.rule_citation fc JOIN corpus.citation fcc ON fcc.id = fc.citation_id JOIN corpus.source_document fd ON fd.id = fcc.document_id,
                    corpus.rule_citation tc JOIN corpus.citation tcc ON tcc.id = tc.citation_id JOIN corpus.source_document td ON td.id = tcc.document_id
       WHERE fc.rule_version_id = p_from AND fc.role = 'statement' AND tc.rule_version_id = p_to AND tc.role = 'statement'
         AND (fd.id = td.id OR fd.parent_document_id = td.id OR td.parent_document_id = fd.id
              OR (fd.parent_document_id IS NOT NULL AND fd.parent_document_id = td.parent_document_id))) THEN
    RAISE EXCEPTION 'exception_of : exception et règle tirées de documents sans lien (même document ou même famille documentaire attendu)' USING ERRCODE = '23514';
  END IF;
  -- Période : incluse dans celle de la règle (bornes inconnues tolérées en brouillon, exigées à l'activation).
  IF t.effective_from IS NOT NULL AND f.effective_from IS NOT NULL AND f.effective_from < t.effective_from THEN
    RAISE EXCEPTION 'exception_of : l''exception commence avant la règle (élargissement)' USING ERRCODE = '23514';
  END IF;
  IF t.effective_to IS NOT NULL AND (f.effective_to IS NULL OR f.effective_to > t.effective_to) AND f.effective_from IS NOT NULL THEN
    RAISE EXCEPTION 'exception_of : l''exception dure au-delà de la règle (élargissement)' USING ERRCODE = '23514';
  END IF;
  -- Territoire : chaque clause de la règle contient une clause entière de l'exception (ET entre clauses, OU dans une clause).
  at := coalesce(f.effective_from, t.effective_from, CURRENT_DATE);
  IF EXISTS (SELECT 1 FROM corpus.rule_territory WHERE rule_version_id = p_to) THEN
    IF NOT EXISTS (SELECT 1 FROM corpus.rule_territory WHERE rule_version_id = p_from) THEN
      RAISE EXCEPTION 'exception_of : portée territoriale de l''exception non déclarée (élargissement non exclu)' USING ERRCODE = '23514';
    END IF;
    SELECT count(*) INTO n FROM (SELECT DISTINCT clause_no FROM corpus.rule_territory WHERE rule_version_id = p_to) k
     WHERE NOT EXISTS (
       SELECT 1 FROM (SELECT DISTINCT clause_no FROM corpus.rule_territory WHERE rule_version_id = p_from) j
        WHERE NOT EXISTS (
          SELECT 1 FROM corpus.rule_territory x WHERE x.rule_version_id = p_from AND x.clause_no = j.clause_no
             AND NOT EXISTS (SELECT 1 FROM corpus.rule_territory y WHERE y.rule_version_id = p_to AND y.clause_no = k.clause_no
                              AND (y.territory_id = x.territory_id OR ref.territory_within(x.territory_id, y.territory_id, at)))));
    IF n > 0 THEN RAISE EXCEPTION 'exception_of : territoire de l''exception non inclus dans celui de la règle (élargissement)' USING ERRCODE = '23514'; END IF;
  END IF;
  -- Essences, stades, stations : inclusion démontrable, sinon refus.
  IF t.species_scope_mode <> 'all' AND (f.species_scope_mode <> t.species_scope_mode
       OR (t.species_scope_mode = 'listed' AND EXISTS (SELECT species_code FROM corpus.rule_species WHERE rule_version_id = p_from
                                                     EXCEPT SELECT species_code FROM corpus.rule_species WHERE rule_version_id = p_to))
       OR (t.species_scope_mode = 'group' AND EXISTS (SELECT species_group_id FROM corpus.rule_species_group WHERE rule_version_id = p_from
                                                    EXCEPT SELECT species_group_id FROM corpus.rule_species_group WHERE rule_version_id = p_to))) THEN
    RAISE EXCEPTION 'exception_of : essences de l''exception non incluses dans celles de la règle' USING ERRCODE = '23514';
  END IF;
  IF t.stage_scope_mode = 'listed' AND (f.stage_scope_mode <> 'listed'
       OR EXISTS (SELECT term_id FROM corpus.rule_stage WHERE rule_version_id = p_from EXCEPT SELECT term_id FROM corpus.rule_stage WHERE rule_version_id = p_to)) THEN
    RAISE EXCEPTION 'exception_of : stades de l''exception non inclus dans ceux de la règle' USING ERRCODE = '23514';
  END IF;
  IF t.station_scope_mode = 'listed' AND (f.station_scope_mode <> 'listed'
       OR EXISTS (SELECT term_id FROM corpus.rule_station WHERE rule_version_id = p_from EXCEPT SELECT term_id FROM corpus.rule_station WHERE rule_version_id = p_to)) THEN
    RAISE EXCEPTION 'exception_of : stations de l''exception non incluses dans celles de la règle' USING ERRCODE = '23514';
  END IF;
END $$;


--
-- Name: check_promotion_target(text, uuid, character); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.check_promotion_target(p_kind text, p_id uuid, p_hash character) RETURNS void
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE pr corpus.promotion%ROWTYPE; v corpus.rule_version%ROWTYPE;
BEGIN
  SELECT * INTO pr FROM corpus.promotion WHERE target_id = p_id;
  IF NOT FOUND THEN RETURN; END IF;
  IF pr.source_content_hash <> p_hash THEN
    RAISE EXCEPTION 'Promotion : empreinte de la cible ≠ empreinte de la source (contenu modifié)' USING ERRCODE = '23514';
  END IF;
  IF p_kind = 'rule_version' THEN
    SELECT * INTO v FROM corpus.rule_version WHERE id = p_id;
    IF v.effective_from IS DISTINCT FROM pr.source_effective_from OR v.effective_to IS DISTINCT FROM pr.source_effective_to THEN
      RAISE EXCEPTION 'Promotion : période de la cible ≠ période de la source' USING ERRCODE = '23514';
    END IF;
  END IF;
END $$;


--
-- Name: check_relation(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.check_relation() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE f corpus.rule_version%ROWTYPE; t corpus.rule_version%ROWTYPE;
BEGIN
  SELECT * INTO f FROM corpus.rule_version WHERE id = NEW.from_version_id;
  SELECT * INTO t FROM corpus.rule_version WHERE id = NEW.to_version_id;
  NEW.organization_id := f.organization_id;
  IF current_user = 'foret_app' THEN
    NEW.created_by := app.current_user_id();
    IF f.organization_id IS DISTINCT FROM app.current_org_id() THEN RAISE EXCEPTION 'Relation : version source hors de l''organisation' USING ERRCODE = '42501'; END IF;
    IF f.rule_family = 'manager_decision' AND NOT app.can_manage() THEN RAISE EXCEPTION 'Relation d''une décision : réservée aux managers' USING ERRCODE = '42501'; END IF;
    IF f.rule_family <> 'manager_decision' AND NOT corpus.has_capability(f.organization_id, 'transcriber') THEN
      RAISE EXCEPTION 'Relation : habilitation « transcriber » requise' USING ERRCODE = '42501';
    END IF;
  END IF;
  IF t.organization_id IS NOT NULL AND t.organization_id IS DISTINCT FROM f.organization_id THEN
    RAISE EXCEPTION 'Relation vers une version d''une autre organisation' USING ERRCODE = '42501';
  END IF;
  IF NEW.relation = 'contradicts_regulatory' AND NOT (f.rule_family = 'manager_decision' AND t.rule_family = 'regulatory' AND t.normative_force IN ('obligation', 'prohibition') AND t.status = 'ACTIVE') THEN
    RAISE EXCEPTION 'contradicts_regulatory : d''une décision du gestionnaire vers une obligation ou interdiction réglementaire ACTIVE' USING ERRCODE = '23514';
  END IF;
  IF NEW.relation = 'deviates_from' AND NOT (f.rule_family = 'manager_decision' AND t.rule_family IN ('cnpf_technical', 'other_technical')) THEN
    RAISE EXCEPTION 'deviates_from : d''une décision du gestionnaire vers une référence technique' USING ERRCODE = '23514';
  END IF;
  IF NEW.relation = 'exception_of' THEN
    PERFORM corpus.check_exception_scope(NEW.from_version_id, NEW.to_version_id);
  END IF;
  RETURN NEW;
END $$;


--
-- Name: check_rule_version(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.check_rule_version() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE r corpus.rule%ROWTYPE;
BEGIN
  SELECT * INTO r FROM corpus.rule WHERE id = NEW.rule_id;
  IF r.organization_id IS DISTINCT FROM NEW.organization_id THEN RAISE EXCEPTION 'Version et règle de portées différentes' USING ERRCODE = '23514'; END IF;
  IF r.rule_family <> NEW.rule_family THEN RAISE EXCEPTION 'Famille de la version ≠ famille de la règle' USING ERRCODE = '23514'; END IF;
  RETURN NEW;
END $$;


--
-- Name: check_term(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.check_term() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE c corpus.citation%ROWTYPE;
BEGIN
  IF NEW.citation_id IS NULL THEN RETURN NEW; END IF;  -- la contrainte NOT NULL signale l'absence
  SELECT * INTO c FROM corpus.citation WHERE id = NEW.citation_id;
  IF c.organization_id IS DISTINCT FROM NEW.organization_id THEN
    RAISE EXCEPTION 'Terme et citation de portées différentes' USING ERRCODE = '23514';
  END IF;
  IF NEW.vocabulary_document_id IS NOT NULL AND c.document_id <> NEW.vocabulary_document_id THEN
    RAISE EXCEPTION 'La citation du terme doit appartenir à son document de vocabulaire (catalogue)' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;


--
-- Name: citation_key(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.citation_key(p_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT jsonb_build_object(
    'document', corpus.document_key(document_id),
    'file_pages', CASE WHEN file_page_from IS NULL THEN NULL ELSE jsonb_build_array(file_page_from, coalesce(file_page_to, file_page_from)) END,
    'printed_pages', CASE WHEN printed_page_from IS NULL THEN NULL ELSE jsonb_build_array(printed_page_from, coalesce(printed_page_to, printed_page_from)) END,
    'article', article, 'section', section, 'locator', locator, 'excerpt', excerpt)
  FROM corpus.citation WHERE id = p_id
$$;


--
-- Name: close_conflicts_on_decision(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.close_conflicts_on_decision() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
  UPDATE corpus.conformity_conflict SET status = 'closed', closed_at = now(), closed_reason = 'decision_superseded'
   WHERE manager_decision_id = NEW.id AND status <> 'closed';
  RETURN NEW;
END $$;


--
-- Name: close_conflicts_on_regulatory(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.close_conflicts_on_regulatory() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
  UPDATE corpus.conformity_conflict SET status = 'closed', closed_at = now(),
         closed_reason = CASE WHEN NEW.status = 'ARCHIVED' THEN 'regulatory_version_archived' ELSE 'regulatory_version_closed' END
   WHERE regulatory_version_id = NEW.id AND status <> 'closed';
  RETURN NEW;
END $$;


--
-- Name: close_rule_version(uuid, date, text); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.close_rule_version(p_id uuid, p_to date, p_note text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE v corpus.rule_version%ROWTYPE;
BEGIN
  SELECT * INTO v FROM corpus.rule_version WHERE id = p_id FOR UPDATE;
  IF NOT FOUND OR (v.organization_id IS NOT NULL AND v.organization_id IS DISTINCT FROM app.current_org_id()) THEN
    RAISE EXCEPTION 'Version % absente ou hors portée', p_id USING ERRCODE = '42501';
  END IF;
  IF NOT corpus.has_capability(v.organization_id, 'validator') THEN RAISE EXCEPTION 'Clôture : habilitation « validator » requise' USING ERRCODE = '42501'; END IF;
  IF coalesce(length(btrim(p_note)), 0) = 0 THEN RAISE EXCEPTION 'Clôture : motif obligatoire' USING ERRCODE = '23514'; END IF;
  IF v.status <> 'ACTIVE' OR v.effective_to IS NOT NULL THEN RAISE EXCEPTION 'Clôture : version ACTIVE sans fin requise (une seule clôture)' USING ERRCODE = '23514'; END IF;
  IF p_to <= v.effective_from THEN RAISE EXCEPTION 'Clôture : date de fin avant le début' USING ERRCODE = '23514'; END IF;
  UPDATE corpus.rule_version SET effective_to = p_to WHERE id = p_id;
  INSERT INTO corpus.review_event (object_kind, object_id, organization_id, action, from_status, to_status, actor_id, note)
  VALUES ('rule_version', p_id, v.organization_id, 'close_effective', 'ACTIVE', 'ACTIVE', app.current_user_id(), p_note || ' (fin : ' || p_to || ')');
END $$;


--
-- Name: condition_comparable(text, text, text); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.condition_comparable(a text, b text, p_path text) RETURNS void
    LANGUAGE plpgsql IMMUTABLE
    AS $$
BEGIN
  IF split_part(a, '|', 1) <> split_part(b, '|', 1) THEN
    RAISE EXCEPTION 'Condition % : types incompatibles (% / %)', p_path, split_part(a, '|', 1), split_part(b, '|', 1) USING ERRCODE = '23514';
  END IF;
  IF split_part(a, '|', 1) = 'quantity' THEN
    IF split_part(a, '|', 2) = '' OR split_part(b, '|', 2) = '' THEN
      RAISE EXCEPTION 'Condition % : grandeur non vérifiable', p_path USING ERRCODE = '23514';
    END IF;
    IF split_part(a, '|', 2) <> split_part(b, '|', 2) THEN
      RAISE EXCEPTION 'Condition % : grandeurs incompatibles (% / %)', p_path, split_part(a, '|', 2), split_part(b, '|', 2) USING ERRCODE = '23514';
    END IF;
  END IF;
END $$;


--
-- Name: condition_operand(jsonb, uuid, text); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.condition_operand(p jsonb, p_version uuid, p_path text) RETURNS text
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE keys text; v corpus.variable%ROWTYPE; pr corpus.rule_parameter%ROWTYPE; org uuid; a jsonb; t text; kinds text[] := '{}'; fn text;
BEGIN
  IF jsonb_typeof(p) <> 'object' THEN RAISE EXCEPTION 'Condition % : opérande attendu', p_path USING ERRCODE = '23514'; END IF;
  SELECT string_agg(k, ',' ORDER BY k) INTO keys FROM jsonb_object_keys(p) k;
  SELECT organization_id INTO org FROM corpus.rule_version WHERE id = p_version;
  IF keys = 'var' THEN
    SELECT * INTO v FROM corpus.variable x WHERE x.code = p ->> 'var' AND x.status = 'ACTIVE' AND (x.organization_id IS NULL OR x.organization_id = org)
     ORDER BY x.organization_id NULLS LAST, x.version DESC LIMIT 1;
    IF NOT FOUND THEN RAISE EXCEPTION 'Condition % : variable inconnue ou non ACTIVE (%)', p_path, p ->> 'var' USING ERRCODE = '23514'; END IF;
    RETURN v.value_type || '|' || coalesce((SELECT kind FROM ref.unit WHERE code = v.canonical_unit), '');
  ELSIF keys = 'param' THEN
    SELECT * INTO pr FROM corpus.rule_parameter WHERE rule_version_id = p_version AND name = p ->> 'param';
    IF NOT FOUND THEN RAISE EXCEPTION 'Condition % : paramètre inconnu (%)', p_path, p ->> 'param' USING ERRCODE = '23514'; END IF;
    RETURN pr.value_type || '|' || coalesce((SELECT kind FROM ref.unit WHERE code = pr.unit), '');
  ELSIF keys = 'args,fn' THEN
    fn := p ->> 'fn';
    IF fn NOT IN ('add', 'sub', 'mul', 'div', 'pow', 'sqrt', 'ln', 'exp', 'min', 'max', 'abs', 'pi') THEN
      RAISE EXCEPTION 'Condition % : fonction inconnue (%)', p_path, fn USING ERRCODE = '23514';
    END IF;
    FOR a IN SELECT value FROM jsonb_array_elements(p -> 'args') LOOP
      t := corpus.condition_operand(a, p_version, p_path || '.args');
      IF split_part(t, '|', 1) <> 'quantity' THEN RAISE EXCEPTION 'Condition % : argument non numérique', p_path USING ERRCODE = '23514'; END IF;
      kinds := array_append(kinds, split_part(t, '|', 2));
    END LOOP;
    IF fn IN ('add', 'sub', 'min', 'max', 'abs') AND cardinality(kinds) > 0 AND (SELECT count(DISTINCT x) FROM unnest(kinds) x) = 1 AND kinds[1] <> '' THEN
      RETURN 'quantity|' || kinds[1];
    END IF;
    RETURN 'quantity|';
  END IF;
  RAISE EXCEPTION 'Condition % : opérande non reconnu (%)', p_path, keys USING ERRCODE = '23514';
END $$;


--
-- Name: content_citation(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.content_citation(p_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT corpus.citation_key(p_id) || jsonb_build_object('spec', 'citation-v1', 'extraction_method', extraction_method) FROM corpus.citation WHERE id = p_id
$$;


--
-- Name: content_document(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.content_document(p_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT jsonb_build_object('spec', 'document-v2', 'family', d.rule_family, 'issuer', d.issuer, 'code', d.document_code, 'edition', d.edition_as_written,
    'type', d.document_type, 'title', d.title, 'publication_date', corpus.date_text(d.publication_date), 'approval_act_ref', d.approval_act_ref,
    'approval_date', corpus.date_text(d.approval_date), 'in_force_from', corpus.date_text(d.in_force_from), 'in_force_to', corpus.date_text(d.in_force_to),
    'legal_status', d.legal_status, 'parent', corpus.document_key(d.parent_document_id), 'supersedes', corpus.document_key(d.supersedes_document_id),
    'attachment_sha256', d.attachment_sha256, 'is_synthetic', d.is_synthetic, 'requires_file_page', d.requires_file_page,
    'source_verification', d.source_verification, 'source_verification_note', d.source_verification_note,
    'territories', coalesce((SELECT jsonb_agg(corpus.territory_key(t.territory_id) ORDER BY corpus.territory_key(t.territory_id) COLLATE "C")
                               FROM corpus.document_territory t WHERE t.document_id = d.id), '[]'::jsonb),
    'links', coalesce((SELECT jsonb_agg(x.v ORDER BY x.s COLLATE "C")
                         FROM (SELECT jsonb_build_object('kind', l.link_kind, 'to', corpus.document_key(l.to_document_id)) AS v,
                                      corpus.canonical_json(jsonb_build_object('kind', l.link_kind, 'to', corpus.document_key(l.to_document_id))) AS s
                                 FROM corpus.document_link l WHERE l.from_document_id = d.id) x), '[]'::jsonb))
  FROM corpus.source_document d WHERE d.id = p_id
$$;


--
-- Name: content_hash(jsonb); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.content_hash(p jsonb) RETURNS character
    LANGUAGE sql IMMUTABLE
    AS $$
  SELECT encode(sha256(convert_to(corpus.canonical_json(p), 'UTF8')), 'hex')
$$;


--
-- Name: content_rule_version(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.content_rule_version(p_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT CASE WHEN v.breach_effect IS NULL THEN c.j
              ELSE c.j || jsonb_build_object('spec', 'rule-content-v2', 'breach_effect', v.breach_effect) END
    FROM corpus.rule_version v,
         LATERAL (SELECT jsonb_build_object(
    'spec', 'rule-content-v1', 'family', v.rule_family, 'code', r.code, 'version', v.version,
    'normative_force', v.normative_force, 'rule_kind', v.rule_kind, 'statement', v.statement_as_written,
    'effective_from', corpus.date_text(v.effective_from),
    'species', jsonb_build_object('mode', v.species_scope_mode,
       'codes', coalesce((SELECT jsonb_agg(s.species_code ORDER BY s.species_code COLLATE "C") FROM corpus.rule_species s WHERE s.rule_version_id = v.id), '[]'::jsonb),
       'groups', coalesce((SELECT jsonb_agg(g.code || '@' || g.version ORDER BY (g.code || '@' || g.version) COLLATE "C")
                             FROM corpus.rule_species_group x JOIN ref.species_group g ON g.id = x.species_group_id WHERE x.rule_version_id = v.id), '[]'::jsonb)),
    'stages', jsonb_build_object('mode', v.stage_scope_mode,
       'terms', coalesce((SELECT jsonb_agg(t.code || '@' || t.version ORDER BY (t.code || '@' || t.version) COLLATE "C")
                            FROM corpus.rule_stage x JOIN corpus.term t ON t.id = x.term_id WHERE x.rule_version_id = v.id), '[]'::jsonb)),
    'stations', jsonb_build_object('mode', v.station_scope_mode,
       'terms', coalesce((SELECT jsonb_agg(t.code || '@' || t.version ORDER BY (t.code || '@' || t.version) COLLATE "C")
                            FROM corpus.rule_station x JOIN corpus.term t ON t.id = x.term_id WHERE x.rule_version_id = v.id), '[]'::jsonb)),
    'territories', coalesce((SELECT jsonb_agg(c.clause ORDER BY corpus.canonical_json(c.clause) COLLATE "C") FROM (
        SELECT jsonb_agg(corpus.territory_key(t.territory_id) ORDER BY corpus.territory_key(t.territory_id) COLLATE "C") AS clause
          FROM corpus.rule_territory t WHERE t.rule_version_id = v.id GROUP BY t.clause_no) c), '[]'::jsonb),
    'condition', v.condition,
    'parameters', coalesce((SELECT jsonb_agg(jsonb_build_object('name', p.name, 'value_type', p.value_type, 'unit', p.unit,
         'min', corpus.normalize_decimal(p.value_min), 'max', corpus.normalize_decimal(p.value_max),
         'min_inclusive', p.min_inclusive, 'max_inclusive', p.max_inclusive,
         'categories', (SELECT jsonb_agg(c ORDER BY c COLLATE "C") FROM unnest(p.category_values) c),
         'as_written', p.value_as_written, 'citation', corpus.citation_key(p.citation_id)) ORDER BY p.name COLLATE "C")
       FROM corpus.rule_parameter p WHERE p.rule_version_id = v.id), '[]'::jsonb),
    'citations', coalesce((SELECT jsonb_agg(x.j ORDER BY corpus.canonical_json(x.j) COLLATE "C") FROM (
        SELECT jsonb_build_object('role', c.role, 'citation', corpus.citation_key(c.citation_id)) AS j
          FROM corpus.rule_citation c WHERE c.rule_version_id = v.id) x), '[]'::jsonb)) AS j
      FROM corpus.rule r WHERE r.id = v.rule_id) c
   WHERE v.id = p_id
$$;


--
-- Name: content_species_group(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.content_species_group(p_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT jsonb_build_object('spec', 'species-group-v1', 'code', g.code, 'version', g.version, 'label', g.label, 'definition', g.definition, 'source_ref', g.source_ref,
    'members', coalesce((SELECT jsonb_agg(m.species_code ORDER BY m.species_code COLLATE "C") FROM ref.species_group_member m WHERE m.group_id = g.id), '[]'::jsonb),
    'citations', coalesce((SELECT jsonb_agg(corpus.citation_key(c.citation_id) ORDER BY corpus.canonical_json(corpus.citation_key(c.citation_id)) COLLATE "C")
                             FROM corpus.species_group_citation c WHERE c.species_group_id = g.id), '[]'::jsonb))
  FROM ref.species_group g WHERE g.id = p_id
$$;


--
-- Name: content_term(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.content_term(p_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT jsonb_build_object('spec', 'term-v1', 'code', code, 'version', version, 'kind', term_kind, 'label', label_as_written, 'definition', definition_excerpt,
    'vocabulary', corpus.document_key(vocabulary_document_id), 'citation', corpus.citation_key(citation_id))
  FROM corpus.term WHERE id = p_id
$$;


--
-- Name: content_variable(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.content_variable(p_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT jsonb_build_object('spec', 'variable-v1', 'code', code, 'version', version, 'value_type', value_type, 'canonical_unit', canonical_unit,
    'origin', origin, 'metric_code', metric_code, 'definition', definition,
    'citation', CASE WHEN citation_id IS NULL THEN NULL ELSE corpus.citation_key(citation_id) END)
  FROM corpus.variable WHERE id = p_id
$$;


--
-- Name: copy_breach_effect(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.copy_breach_effect() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
  IF current_user = 'foret_owner' AND current_setting('corpus.copying', true) = 'on' AND NEW.promoted_from_id IS NOT NULL AND NEW.breach_effect IS NULL THEN
    NEW.breach_effect := (SELECT breach_effect FROM corpus.rule_version WHERE id = NEW.promoted_from_id);
  END IF;
  RETURN NEW;
END $$;


--
-- Name: copy_document_links_on_promotion(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.copy_document_links_on_promotion() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE l record; c uuid;
BEGIN
  FOR l IN SELECT * FROM corpus.document_link WHERE from_document_id = NEW.promoted_from_id LOOP
    c := corpus.platform_counterpart('document', l.to_document_id);
    IF c IS NULL THEN
      RAISE EXCEPTION 'Promotion : document lié % non promu en plateforme', l.to_document_id USING ERRCODE = '23514';
    END IF;
    INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind, note) VALUES (NEW.id, c, l.link_kind, l.note);
  END LOOP;
  RETURN NULL;
END $$;


--
-- Name: copy_document_verification_on_promotion(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.copy_document_verification_on_promotion() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
  SELECT s.source_verification, s.source_verification_note INTO NEW.source_verification, NEW.source_verification_note
    FROM corpus.source_document s WHERE s.id = NEW.promoted_from_id;
  RETURN NEW;
END $$;


--
-- Name: date_text(date); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.date_text(d date) RETURNS text
    LANGUAGE sql IMMUTABLE
    AS $$ SELECT to_char(d, 'YYYY-MM-DD') $$;


--
-- Name: document_attachment(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.document_attachment() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE a core.attachment%ROWTYPE;
BEGIN
  IF NEW.attachment_id IS NOT NULL AND (TG_OP = 'INSERT' OR NEW.attachment_id IS DISTINCT FROM OLD.attachment_id) THEN
    SELECT * INTO a FROM core.attachment WHERE id = NEW.attachment_id;
    IF a.organization_id IS DISTINCT FROM NEW.organization_id THEN
      RAISE EXCEPTION 'Pièce jointe d''une autre organisation' USING ERRCODE = '42501';
    END IF;
    NEW.attachment_sha256 := a.sha256;
  END IF;
  RETURN NEW;
END $$;


--
-- Name: document_key(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.document_key(p_id uuid) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT jsonb_build_object('issuer', issuer, 'code', document_code, 'edition', edition_as_written) FROM corpus.source_document WHERE id = p_id
$$;


--
-- Name: excerpt_limit(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.excerpt_limit() RETURNS integer
    LANGUAGE sql IMMUTABLE
    AS $$ SELECT 300 $$;


--
-- Name: forbid_delete(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.forbid_delete() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION '%.% : suppression interdite', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
END $$;


--
-- Name: grant_platform_capability(uuid, text, text); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.grant_platform_capability(p_user uuid, p_cap text, p_note text) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE v uuid;
BEGIN
  IF NOT coalesce((SELECT is_platform_admin FROM core.app_user WHERE id = app.current_user_id()), false) THEN
    RAISE EXCEPTION 'Habilitation plateforme réservée à un administrateur plateforme' USING ERRCODE = '42501';
  END IF;
  INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability, granted_by, note)
  VALUES (NULL, p_user, p_cap, app.current_user_id(), p_note) RETURNING id INTO v;
  RETURN v;
END $$;


--
-- Name: guard_child(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.guard_child() RETURNS trigger
    LANGUAGE plpgsql
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $_$
DECLARE pid uuid; st text; rs text; tb uuid;
BEGIN
  pid := CASE WHEN TG_OP = 'DELETE' THEN (to_jsonb(OLD) ->> TG_ARGV[1])::uuid ELSE (to_jsonb(NEW) ->> TG_ARGV[1])::uuid END;
  IF TG_OP = 'UPDATE' AND (to_jsonb(NEW) ->> TG_ARGV[1]) IS DISTINCT FROM (to_jsonb(OLD) ->> TG_ARGV[1]) THEN
    RAISE EXCEPTION '%.% : changement de parent interdit', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
  END IF;
  EXECUTE format('SELECT status, review_status, transcribed_by FROM %s WHERE id = $1', TG_ARGV[0]) INTO st, rs, tb USING pid;
  IF st IS NULL THEN RAISE EXCEPTION '%.% : parent % absent', TG_TABLE_SCHEMA, TG_TABLE_NAME, pid USING ERRCODE = '23503'; END IF;
  IF current_user = 'foret_owner' AND current_setting('corpus.copying', true) = 'on' THEN
    NULL;  -- copie de promotion (fonction du propriétaire) : contrôlée par corpus.promote()
  ELSIF st <> 'DRAFT' OR rs NOT IN ('candidate', 'transcribed') THEN
    RAISE EXCEPTION '%.% : parent figé (statut %, relecture %)', TG_TABLE_SCHEMA, TG_TABLE_NAME, st, rs USING ERRCODE = '23514';
  ELSIF app.current_user_id() IS DISTINCT FROM tb THEN
    RAISE EXCEPTION 'Seul le transcripteur du parent modifie ses éléments' USING ERRCODE = '42501';
  END IF;
  RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END $_$;


--
-- Name: guard_conflict(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.guard_conflict() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN RAISE EXCEPTION 'Conflit de conformité : suppression interdite' USING ERRCODE = '23514'; END IF;
  IF current_user <> 'foret_owner'
     OR to_jsonb(NEW) - ARRAY['status', 'acknowledged_by', 'acknowledged_at', 'acknowledged_note', 'closed_at', 'closed_reason']
        <> to_jsonb(OLD) - ARRAY['status', 'acknowledged_by', 'acknowledged_at', 'acknowledged_note', 'closed_at', 'closed_reason']
     OR OLD.status = 'closed'
     OR NOT ((OLD.status = 'open' AND NEW.status IN ('acknowledged', 'closed')) OR (OLD.status = 'acknowledged' AND NEW.status = 'closed'))
     OR (OLD.acknowledged_at IS NOT NULL AND NEW.acknowledged_at IS DISTINCT FROM OLD.acknowledged_at) THEN
    RAISE EXCEPTION 'Conflit de conformité : transition interdite' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;


--
-- Name: guard_manager_decision(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.guard_manager_decision() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'DELETE' OR current_user <> 'foret_owner'
     OR to_jsonb(NEW) - ARRAY['superseded_at', 'superseded_note'] <> to_jsonb(OLD) - ARRAY['superseded_at', 'superseded_note']
     OR OLD.superseded_at IS NOT NULL THEN
    RAISE EXCEPTION 'Décision du gestionnaire : seul le remplacement (une fois) est permis' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;


--
-- Name: guard_reviewed(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.guard_reviewed() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  wf text[] := ARRAY['status', 'review_status', 'content_hash', 'transcribed_by', 'transcribed_at', 'checked_by', 'checked_at',
                     'validated_by', 'validated_at', 'review_policy_applied', 'activated_at', 'archived_at', 'promoted_from_id'];
  o jsonb; n jsonb;
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF current_user <> 'foret_owner' THEN
      NEW.status := 'DRAFT'; NEW.review_status := 'candidate'; NEW.content_hash := NULL;
      NEW.transcribed_by := app.current_user_id(); NEW.transcribed_at := NULL;
      NEW.checked_by := NULL; NEW.checked_at := NULL; NEW.validated_by := NULL; NEW.validated_at := NULL;
      NEW.review_policy_applied := NULL; NEW.activated_at := NULL; NEW.archived_at := NULL; NEW.promoted_from_id := NULL;
      IF NEW.transcribed_by IS NULL THEN RAISE EXCEPTION 'Aucun utilisateur dans le contexte' USING ERRCODE = '42501'; END IF;
    END IF;
    RETURN NEW;
  END IF;
  IF TG_OP = 'DELETE' THEN
    IF OLD.status <> 'DRAFT' OR OLD.review_status NOT IN ('candidate', 'transcribed') THEN
      RAISE EXCEPTION '%.% : seul un brouillon non vérifié peut être supprimé', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    IF current_user <> 'foret_owner' AND app.current_user_id() IS DISTINCT FROM OLD.transcribed_by THEN
      RAISE EXCEPTION 'Seul le transcripteur supprime son brouillon' USING ERRCODE = '42501';
    END IF;
    RETURN OLD;
  END IF;
  -- UPDATE
  IF NEW.organization_id IS DISTINCT FROM OLD.organization_id OR NEW.scope IS DISTINCT FROM OLD.scope THEN
    RAISE EXCEPTION '%.% : portée immuable (promotion = nouvel objet)', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
  END IF;
  IF OLD.status = 'ARCHIVED' THEN
    RAISE EXCEPTION '%.% : objet ARCHIVED figé', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
  END IF;
  IF OLD.status = 'ACTIVE' THEN
    -- « effective » : intervalle généré à partir de effective_from/effective_to (rule_version).
    o := to_jsonb(OLD) - ARRAY['status', 'archived_at', 'effective_to', 'effective'];
    n := to_jsonb(NEW) - ARRAY['status', 'archived_at', 'effective_to', 'effective'];
    IF current_user <> 'foret_owner' OR o <> n
       OR NOT ((NEW.status = 'ARCHIVED' AND (to_jsonb(NEW) ->> 'effective_to') IS NOT DISTINCT FROM (to_jsonb(OLD) ->> 'effective_to'))
            OR (NEW.status = 'ACTIVE' AND (to_jsonb(OLD) ->> 'effective_to') IS NULL AND (to_jsonb(NEW) ->> 'effective_to') IS NOT NULL)) THEN
      RAISE EXCEPTION '%.% : objet ACTIVE figé (correction = nouvelle version)', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
  END IF;
  IF current_user = 'foret_owner' THEN RETURN NEW; END IF;
  IF EXISTS (SELECT 1 FROM unnest(wf) k WHERE (to_jsonb(NEW) -> k) IS DISTINCT FROM (to_jsonb(OLD) -> k)) THEN
    RAISE EXCEPTION 'Circuit de relecture : utiliser corpus.review()' USING ERRCODE = '42501';
  END IF;
  IF OLD.review_status NOT IN ('candidate', 'transcribed') THEN
    RAISE EXCEPTION '%.% : contenu figé dès la vérification', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
  END IF;
  IF app.current_user_id() IS DISTINCT FROM OLD.transcribed_by THEN
    RAISE EXCEPTION 'Seul le transcripteur modifie le contenu' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;


--
-- Name: has_capability(uuid, text); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.has_capability(p_org uuid, p_cap text) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT EXISTS (SELECT 1 FROM corpus.reviewer_grant g
                  WHERE g.user_id = app.current_user_id() AND g.capability = p_cap AND g.revoked_at IS NULL
                    AND g.organization_id IS NOT DISTINCT FROM p_org
                    AND (p_org IS NULL OR p_org = app.current_org_id()))
$$;


--
-- Name: normalize_decimal(numeric); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.normalize_decimal(p numeric) RETURNS text
    LANGUAGE sql IMMUTABLE
    AS $$
  SELECT CASE WHEN p IS NULL THEN NULL WHEN p = 0 THEN '0' ELSE trim_scale(p)::text END
$$;


--
-- Name: open_conflict(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.open_conflict() RETURNS trigger
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE d corpus.manager_decision%ROWTYPE;
BEGIN
  SELECT * INTO d FROM corpus.manager_decision WHERE rule_version_id = NEW.from_version_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'contradicts_regulatory : la version source n''est pas une décision enregistrée' USING ERRCODE = '23514'; END IF;
  INSERT INTO corpus.conformity_conflict (organization_id, relation_id, manager_decision_id, regulatory_version_id)
  VALUES (d.organization_id, NEW.id, d.id, NEW.to_version_id);
  RETURN NEW;
END $$;


--
-- Name: platform_counterpart(text, uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.platform_counterpart(p_kind text, p_source uuid) RETURNS uuid
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $_$
DECLARE t uuid; st text; tbl text;
BEGIN
  IF p_source IS NULL THEN RETURN NULL; END IF;
  SELECT table_name INTO tbl FROM corpus.reviewed_kind WHERE kind = p_kind;
  EXECUTE format('SELECT organization_id IS NULL FROM %s WHERE id = $1', tbl) INTO st USING p_source;
  IF st = 'true' THEN RETURN p_source; END IF;   -- déjà en plateforme
  SELECT target_id INTO t FROM corpus.promotion WHERE source_kind = p_kind AND source_id = p_source;
  IF t IS NOT NULL THEN EXECUTE format('SELECT status FROM %s WHERE id = $1', tbl) INTO st USING t; END IF;
  IF t IS NULL OR st <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Promotion : dépendance % % non promue (ou non ACTIVE) en plateforme', p_kind, p_source USING ERRCODE = '23514';
  END IF;
  RETURN t;
END $_$;


--
-- Name: policy_for(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.policy_for(p_org uuid) RETURNS integer
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT coalesce((SELECT min_distinct_people FROM corpus.review_policy
                    WHERE organization_id IS NOT DISTINCT FROM p_org AND effective_from <= now()
                    ORDER BY effective_from DESC LIMIT 1), 2)
$$;


--
-- Name: promote(text, uuid, text); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.promote(p_kind text, p_id uuid, p_note text) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $_$
DECLARE
  uid uuid := app.current_user_id(); org uuid := app.current_org_id(); tbl text; tid uuid := gen_random_uuid();
  s_org uuid; s_status text; s_hash char(64); synth boolean; ef date; et date; rid uuid; v corpus.rule_version%ROWTYPE;
BEGIN
  IF NOT corpus.has_capability(NULL, 'validator') THEN RAISE EXCEPTION 'Promotion : habilitation « validator » plateforme requise' USING ERRCODE = '42501'; END IF;
  IF coalesce(length(btrim(p_note)), 0) = 0 THEN RAISE EXCEPTION 'Promotion : motif obligatoire' USING ERRCODE = '23514'; END IF;
  SELECT table_name INTO tbl FROM corpus.reviewed_kind WHERE kind = p_kind;
  IF tbl IS NULL THEN RAISE EXCEPTION 'Promotion : type inconnu %', p_kind USING ERRCODE = '22023'; END IF;
  EXECUTE format('SELECT organization_id, status, content_hash FROM %s WHERE id = $1', tbl) INTO s_org, s_status, s_hash USING p_id;
  IF s_status IS NULL OR s_org IS DISTINCT FROM org THEN RAISE EXCEPTION 'Promotion : source absente ou hors de l''organisation' USING ERRCODE = '42501'; END IF;
  IF s_status <> 'ACTIVE' THEN RAISE EXCEPTION 'Promotion : source non ACTIVE' USING ERRCODE = '23514'; END IF;
  synth := CASE p_kind
    WHEN 'document' THEN (SELECT is_synthetic FROM corpus.source_document WHERE id = p_id)
    WHEN 'citation' THEN (SELECT d.is_synthetic FROM corpus.citation c JOIN corpus.source_document d ON d.id = c.document_id WHERE c.id = p_id)
    WHEN 'term' THEN (SELECT d.is_synthetic FROM corpus.term t JOIN corpus.citation c ON c.id = t.citation_id JOIN corpus.source_document d ON d.id = c.document_id WHERE t.id = p_id)
    WHEN 'rule_version' THEN (SELECT coalesce(is_synthetic, false) FROM corpus.rule_version WHERE id = p_id)
    ELSE false END;
  IF synth THEN RAISE EXCEPTION 'Promotion : objet synthétique (test) jamais promu' USING ERRCODE = '23514'; END IF;
  IF p_kind = 'rule_version' AND (SELECT rule_family FROM corpus.rule_version WHERE id = p_id) = 'manager_decision' THEN
    RAISE EXCEPTION 'Promotion : une décision du gestionnaire n''est jamais promue' USING ERRCODE = '23514';
  END IF;
  PERFORM set_config('corpus.copying', 'on', true);
  CASE p_kind
    WHEN 'document' THEN
      INSERT INTO corpus.source_document (id, rule_family, issuer, document_code, edition_as_written, document_type, title, publication_date, approval_act_ref, approval_date,
             in_force_from, in_force_to, legal_status, parent_document_id, supersedes_document_id, attachment_id, attachment_sha256, url, retrieved_at, is_synthetic, requires_file_page,
             scope, organization_id, review_status, transcribed_by, transcribed_at, checked_by, checked_at, promoted_from_id)
      SELECT tid, rule_family, issuer, document_code, edition_as_written, document_type, title, publication_date, approval_act_ref, approval_date,
             in_force_from, in_force_to, legal_status, corpus.platform_counterpart('document', parent_document_id), corpus.platform_counterpart('document', supersedes_document_id),
             NULL, attachment_sha256, url, retrieved_at, is_synthetic, requires_file_page,
             'platform', NULL, 'checked', transcribed_by, transcribed_at, checked_by, checked_at, id
        FROM corpus.source_document WHERE id = p_id;
      INSERT INTO corpus.document_territory (document_id, territory_id) SELECT tid, territory_id FROM corpus.document_territory WHERE document_id = p_id;
    WHEN 'citation' THEN
      INSERT INTO corpus.citation (id, document_id, file_page_from, file_page_to, printed_page_from, printed_page_to, article, section, locator, excerpt, extraction_method,
             scope, organization_id, review_status, transcribed_by, transcribed_at, checked_by, checked_at, promoted_from_id)
      SELECT tid, corpus.platform_counterpart('document', document_id), file_page_from, file_page_to, printed_page_from, printed_page_to, article, section, locator, excerpt, extraction_method,
             'platform', NULL, 'checked', transcribed_by, transcribed_at, checked_by, checked_at, id
        FROM corpus.citation WHERE id = p_id;
    WHEN 'term' THEN
      INSERT INTO corpus.term (id, code, version, term_kind, label_as_written, definition_excerpt, vocabulary_document_id, citation_id,
             scope, organization_id, review_status, transcribed_by, transcribed_at, checked_by, checked_at, promoted_from_id)
      SELECT tid, code, version, term_kind, label_as_written, definition_excerpt, corpus.platform_counterpart('document', vocabulary_document_id), corpus.platform_counterpart('citation', citation_id),
             'platform', NULL, 'checked', transcribed_by, transcribed_at, checked_by, checked_at, id
        FROM corpus.term WHERE id = p_id;
    WHEN 'variable' THEN
      INSERT INTO corpus.variable (id, code, version, value_type, canonical_unit, origin, metric_code, definition, citation_id,
             scope, organization_id, review_status, transcribed_by, transcribed_at, checked_by, checked_at, promoted_from_id)
      SELECT tid, code, version, value_type, canonical_unit, origin, metric_code, definition, corpus.platform_counterpart('citation', citation_id),
             'platform', NULL, 'checked', transcribed_by, transcribed_at, checked_by, checked_at, id
        FROM corpus.variable WHERE id = p_id;
    WHEN 'species_group' THEN
      INSERT INTO ref.species_group (id, code, version, label, definition, source_ref,
             scope, organization_id, review_status, transcribed_by, transcribed_at, checked_by, checked_at, promoted_from_id)
      SELECT tid, code, version, label, definition, source_ref, 'platform', NULL, 'checked', transcribed_by, transcribed_at, checked_by, checked_at, id
        FROM ref.species_group WHERE id = p_id;
      INSERT INTO ref.species_group_member (group_id, species_code) SELECT tid, species_code FROM ref.species_group_member WHERE group_id = p_id;
      INSERT INTO corpus.species_group_citation (species_group_id, citation_id)
        SELECT tid, corpus.platform_counterpart('citation', citation_id) FROM corpus.species_group_citation WHERE species_group_id = p_id;
    WHEN 'rule_version' THEN
      SELECT * INTO v FROM corpus.rule_version WHERE id = p_id;
      ef := v.effective_from; et := v.effective_to;
      SELECT id INTO rid FROM corpus.rule WHERE organization_id IS NULL AND code = (SELECT code FROM corpus.rule WHERE id = v.rule_id);
      IF rid IS NULL THEN
        INSERT INTO corpus.rule (code, scope, organization_id, rule_family, created_by, promoted_from_id)
        SELECT code, 'platform', NULL, rule_family, uid, id FROM corpus.rule WHERE id = v.rule_id RETURNING id INTO rid;
      ELSIF (SELECT rule_family FROM corpus.rule WHERE id = rid) <> v.rule_family THEN
        RAISE EXCEPTION 'Promotion : règle plateforme de même code et d''une autre famille' USING ERRCODE = '23514';
      END IF;
      INSERT INTO corpus.rule_version (id, rule_id, version, rule_family, normative_force, rule_kind, statement_as_written, effective_from, effective_to,
             species_scope_mode, stage_scope_mode, station_scope_mode, condition, interpretation_note, supersedes_version_id,
             scope, organization_id, review_status, transcribed_by, transcribed_at, checked_by, checked_at, promoted_from_id)
      VALUES (tid, rid, v.version, v.rule_family, v.normative_force, v.rule_kind, v.statement_as_written, v.effective_from, v.effective_to,
             v.species_scope_mode, v.stage_scope_mode, v.station_scope_mode, v.condition, v.interpretation_note, NULL,
             'platform', NULL, 'checked', v.transcribed_by, v.transcribed_at, v.checked_by, v.checked_at, v.id);
      INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) SELECT tid, clause_no, territory_id FROM corpus.rule_territory WHERE rule_version_id = p_id;
      INSERT INTO corpus.rule_species (rule_version_id, species_code) SELECT tid, species_code FROM corpus.rule_species WHERE rule_version_id = p_id;
      INSERT INTO corpus.rule_species_group (rule_version_id, species_group_id) SELECT tid, corpus.platform_counterpart('species_group', species_group_id) FROM corpus.rule_species_group WHERE rule_version_id = p_id;
      INSERT INTO corpus.rule_stage (rule_version_id, term_id) SELECT tid, corpus.platform_counterpart('term', term_id) FROM corpus.rule_stage WHERE rule_version_id = p_id;
      INSERT INTO corpus.rule_station (rule_version_id, term_id) SELECT tid, corpus.platform_counterpart('term', term_id) FROM corpus.rule_station WHERE rule_version_id = p_id;
      INSERT INTO corpus.rule_parameter (rule_version_id, name, value_type, unit, value_min, value_max, min_inclusive, max_inclusive, category_values, value_as_written, citation_id)
        SELECT tid, name, value_type, unit, value_min, value_max, min_inclusive, max_inclusive, category_values, value_as_written, corpus.platform_counterpart('citation', citation_id)
          FROM corpus.rule_parameter WHERE rule_version_id = p_id;
      INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role)
        SELECT tid, corpus.platform_counterpart('citation', citation_id), role FROM corpus.rule_citation WHERE rule_version_id = p_id;
    ELSE
      RAISE EXCEPTION 'Promotion : type % non promouvable', p_kind USING ERRCODE = '23514';
  END CASE;
  PERFORM set_config('corpus.copying', 'off', true);
  INSERT INTO corpus.promotion (source_kind, source_id, source_organization_id, target_id, source_content_hash, source_effective_from, source_effective_to, requested_by, note)
  VALUES (p_kind, p_id, org, tid, s_hash, ef, et, uid, p_note);
  INSERT INTO corpus.review_event (object_kind, object_id, organization_id, action, from_status, to_status, actor_id, note)
  VALUES (p_kind, p_id, org, 'promote', 'ACTIVE', 'platform:' || tid, uid, p_note);
  RETURN tid;
END $_$;


--
-- Name: record_manager_decision(text, uuid, text, text, date); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.record_manager_decision(p_rule_code text, p_property_id uuid, p_statement text, p_motive text, p_effective_from date) RETURNS uuid
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
DECLARE uid uuid := app.current_user_id(); org uuid := app.current_org_id(); rid uuid; vid uuid; did uuid; nv int;
BEGIN
  IF uid IS NULL OR NOT app.can_manage() THEN RAISE EXCEPTION 'Décision du gestionnaire : réservée aux managers' USING ERRCODE = '42501'; END IF;
  IF coalesce(length(btrim(p_motive)), 0) = 0 THEN RAISE EXCEPTION 'Décision du gestionnaire : motif obligatoire' USING ERRCODE = '23514'; END IF;
  IF p_effective_from IS NULL THEN RAISE EXCEPTION 'Décision du gestionnaire : date d''effet obligatoire' USING ERRCODE = '23514'; END IF;
  SELECT id INTO rid FROM corpus.rule WHERE organization_id = org AND code = p_rule_code;
  IF rid IS NULL THEN
    INSERT INTO corpus.rule (code, scope, organization_id, rule_family, created_by) VALUES (p_rule_code, 'organization', org, 'manager_decision', uid) RETURNING id INTO rid;
  ELSIF (SELECT rule_family FROM corpus.rule WHERE id = rid) <> 'manager_decision' THEN
    RAISE EXCEPTION 'Code % : règle existante d''une autre famille', p_rule_code USING ERRCODE = '23514';
  END IF;
  SELECT coalesce(max(version), 0) + 1 INTO nv FROM corpus.rule_version WHERE rule_id = rid;
  INSERT INTO corpus.rule_version (rule_id, version, rule_family, normative_force, rule_kind, statement_as_written, effective_from,
                                   species_scope_mode, stage_scope_mode, station_scope_mode, condition, scope, organization_id, transcribed_by, transcribed_at)
  VALUES (rid, nv, 'manager_decision', 'manager_choice', 'other', p_statement, p_effective_from, 'all', 'all', 'not_restricted', '{}', 'organization', org, uid, now())
  RETURNING id INTO vid;
  UPDATE corpus.rule_version SET review_status = 'decided', status = 'ACTIVE', activated_at = now(),
         content_hash = corpus.content_hash(corpus.content_rule_version(vid)) WHERE id = vid;
  INSERT INTO corpus.manager_decision (organization_id, property_id, rule_version_id, decided_by, motive)
  VALUES (org, p_property_id, vid, uid, p_motive) RETURNING id INTO did;
  INSERT INTO corpus.review_event (object_kind, object_id, organization_id, action, from_status, to_status, actor_id, note)
  VALUES ('rule_version', vid, org, 'decide', NULL, 'decided', uid, p_motive);
  RETURN did;
END $$;


--
-- Name: review(text, uuid, text, text); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.review(p_kind text, p_id uuid, p_action text, p_note text DEFAULT NULL::text) RETURNS text
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $_$
DECLARE
  k corpus.reviewed_kind%ROWTYPE;
  v_org uuid; v_status text; v_rs text; v_tb uuid; v_cb uuid; v_new text; v_policy int; v_hash char(64);
  uid uuid := app.current_user_id();
  needs_note boolean := p_action IN ('reject', 'mark_ambiguous', 'request_changes');
BEGIN
  SELECT * INTO k FROM corpus.reviewed_kind WHERE kind = p_kind;
  IF NOT FOUND THEN RAISE EXCEPTION 'Type d''objet inconnu : %', p_kind USING ERRCODE = '22023'; END IF;
  IF uid IS NULL THEN RAISE EXCEPTION 'Aucun utilisateur dans le contexte' USING ERRCODE = '42501'; END IF;
  EXECUTE format('SELECT organization_id, status, review_status, transcribed_by, checked_by FROM %s WHERE id = $1 FOR UPDATE', k.table_name)
    INTO v_org, v_status, v_rs, v_tb, v_cb USING p_id;
  IF v_status IS NULL THEN RAISE EXCEPTION '% % absent', p_kind, p_id USING ERRCODE = '23503'; END IF;
  IF v_org IS NOT NULL AND v_org IS DISTINCT FROM app.current_org_id() THEN
    RAISE EXCEPTION 'Objet d''une autre organisation' USING ERRCODE = '42501';
  END IF;
  IF needs_note AND coalesce(length(btrim(p_note)), 0) = 0 THEN
    RAISE EXCEPTION 'Action % : note obligatoire', p_action USING ERRCODE = '23514';
  END IF;
  v_policy := corpus.policy_for(v_org);
  CASE p_action
    WHEN 'transcribe' THEN
      IF v_rs <> 'candidate' THEN RAISE EXCEPTION 'transcribe depuis %', v_rs USING ERRCODE = '23514'; END IF;
      IF NOT corpus.has_capability(v_org, 'transcriber') OR uid IS DISTINCT FROM v_tb THEN
        RAISE EXCEPTION 'Transcription : réservée au transcripteur habilité de l''objet' USING ERRCODE = '42501';
      END IF;
      v_new := 'transcribed';
      EXECUTE format('UPDATE %s SET review_status = $2, transcribed_at = now() WHERE id = $1', k.table_name) USING p_id, v_new;
    WHEN 'check' THEN
      IF v_rs <> 'transcribed' THEN RAISE EXCEPTION 'check depuis %', v_rs USING ERRCODE = '23514'; END IF;
      IF NOT corpus.has_capability(v_org, 'checker') THEN RAISE EXCEPTION 'Vérification : habilitation « checker » requise' USING ERRCODE = '42501'; END IF;
      IF uid = v_tb THEN RAISE EXCEPTION 'Vérification par le transcripteur interdite' USING ERRCODE = '42501'; END IF;
      v_new := 'checked';
      EXECUTE format('UPDATE %s SET review_status = $2, checked_by = $3, checked_at = now() WHERE id = $1', k.table_name) USING p_id, v_new, uid;
    WHEN 'request_changes' THEN
      IF v_rs <> 'checked' OR v_status <> 'DRAFT' THEN RAISE EXCEPTION 'request_changes depuis %', v_rs USING ERRCODE = '23514'; END IF;
      IF NOT (corpus.has_capability(v_org, 'checker') OR corpus.has_capability(v_org, 'validator')) THEN
        RAISE EXCEPTION 'Demande de correction : habilitation requise' USING ERRCODE = '42501';
      END IF;
      v_new := 'transcribed';
      EXECUTE format('UPDATE %s SET review_status = $2, checked_by = NULL, checked_at = NULL WHERE id = $1', k.table_name) USING p_id, v_new;
    WHEN 'validate' THEN
      IF NOT k.needs_validation THEN RAISE EXCEPTION '% : pas d''étape de validation (activation après vérification)', p_kind USING ERRCODE = '23514'; END IF;
      IF v_rs <> 'checked' THEN RAISE EXCEPTION 'validate depuis %', v_rs USING ERRCODE = '23514'; END IF;
      IF NOT corpus.has_capability(v_org, 'validator') THEN RAISE EXCEPTION 'Validation : habilitation « validator » requise' USING ERRCODE = '42501'; END IF;
      IF uid = v_tb THEN RAISE EXCEPTION 'Validation par le transcripteur interdite' USING ERRCODE = '42501'; END IF;
      IF v_policy = 3 AND uid = v_cb THEN RAISE EXCEPTION 'Politique à 3 personnes : le validateur doit différer du vérificateur' USING ERRCODE = '42501'; END IF;
      v_new := 'validated';
      EXECUTE format('UPDATE %s SET review_status = $2, validated_by = $3, validated_at = now(), review_policy_applied = $4 WHERE id = $1', k.table_name) USING p_id, v_new, uid, v_policy;
    WHEN 'reject', 'mark_ambiguous' THEN
      IF v_rs NOT IN ('candidate', 'transcribed', 'checked') OR v_status <> 'DRAFT' THEN RAISE EXCEPTION '% depuis %', p_action, v_rs USING ERRCODE = '23514'; END IF;
      IF NOT (corpus.has_capability(v_org, 'checker') OR corpus.has_capability(v_org, 'validator')) THEN
        RAISE EXCEPTION '% : habilitation requise', p_action USING ERRCODE = '42501';
      END IF;
      v_new := CASE p_action WHEN 'reject' THEN 'rejected' ELSE 'ambiguous' END;
      EXECUTE format('UPDATE %s SET review_status = $2 WHERE id = $1', k.table_name) USING p_id, v_new;
    WHEN 'activate' THEN
      IF v_status <> 'DRAFT' THEN RAISE EXCEPTION 'Activation depuis %', v_status USING ERRCODE = '23514'; END IF;
      IF v_rs <> (CASE WHEN k.needs_validation THEN 'validated' ELSE 'checked' END) THEN
        RAISE EXCEPTION 'Activation impossible : relecture « % »', v_rs USING ERRCODE = '23514';
      END IF;
      IF NOT corpus.has_capability(v_org, CASE WHEN k.needs_validation THEN 'validator' ELSE 'checker' END) THEN
        RAISE EXCEPTION 'Activation : habilitation requise' USING ERRCODE = '42501';
      END IF;
      EXECUTE format('SELECT corpus.activation_check_%s($1)', p_kind) USING p_id;
      EXECUTE format('SELECT corpus.content_hash(corpus.content_%s($1))', p_kind) INTO v_hash USING p_id;
      IF to_regprocedure('corpus.check_promotion_target(text,uuid,character)') IS NOT NULL THEN
        EXECUTE 'SELECT corpus.check_promotion_target($1, $2, $3)' USING p_kind, p_id, v_hash;
      END IF;
      EXECUTE format('UPDATE %s SET status = ''ACTIVE'', content_hash = $2, activated_at = now() WHERE id = $1', k.table_name) USING p_id, v_hash;
      v_new := v_rs;
    WHEN 'archive' THEN
      IF v_status <> 'ACTIVE' THEN RAISE EXCEPTION 'Archivage depuis %', v_status USING ERRCODE = '23514'; END IF;
      IF NOT corpus.has_capability(v_org, 'validator') THEN RAISE EXCEPTION 'Archivage : habilitation « validator » requise' USING ERRCODE = '42501'; END IF;
      EXECUTE format('UPDATE %s SET status = ''ARCHIVED'', archived_at = now() WHERE id = $1', k.table_name) USING p_id;
      v_new := v_rs;
    ELSE
      RAISE EXCEPTION 'Action inconnue : %', p_action USING ERRCODE = '22023';
  END CASE;
  INSERT INTO corpus.review_event (object_kind, object_id, organization_id, action, from_status, to_status, actor_id, review_policy, note)
  VALUES (p_kind, p_id, v_org, p_action, v_rs || '/' || v_status, v_new, uid, v_policy, p_note);
  RETURN v_new;
END $_$;


--
-- Name: rule_territory_applies(uuid, uuid[], date); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.rule_territory_applies(p_version uuid, p_place uuid[], p_at date) RETURNS boolean
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
  SELECT EXISTS (SELECT 1 FROM corpus.rule_territory WHERE rule_version_id = p_version)
     AND NOT EXISTS (   -- un document cité dont aucun territoire ne contient le lieu
       SELECT 1 FROM corpus.rule_citation rc JOIN corpus.citation c ON c.id = rc.citation_id
        WHERE rc.rule_version_id = p_version AND rc.role = 'statement'
          AND NOT EXISTS (SELECT 1 FROM corpus.document_territory dt, unnest(p_place) s
                           WHERE dt.document_id = c.document_id AND ref.territory_within(s, dt.territory_id, p_at)))
     AND NOT EXISTS (   -- une clause dont aucun territoire ne contient le lieu
       SELECT 1 FROM (SELECT DISTINCT clause_no FROM corpus.rule_territory WHERE rule_version_id = p_version) k
        WHERE NOT EXISTS (SELECT 1 FROM corpus.rule_territory t, unnest(p_place) s
                           WHERE t.rule_version_id = p_version AND t.clause_no = k.clause_no AND ref.territory_within(s, t.territory_id, p_at)))
$$;


--
-- Name: setup_child(text, text, text); Type: PROCEDURE; Schema: corpus; Owner: -
--

CREATE PROCEDURE corpus.setup_child(IN p_table text, IN p_parent text, IN p_col text)
    LANGUAGE plpgsql
    AS $_$
BEGIN
  EXECUTE format('CREATE TRIGGER %1$s_guard BEFORE INSERT OR UPDATE OR DELETE ON %2$s FOR EACH ROW EXECUTE FUNCTION corpus.guard_child(%3$L, %4$L)', split_part(p_table, '.', 2), p_table, p_parent, p_col);
  EXECUTE format('ALTER TABLE %s ENABLE ROW LEVEL SECURITY', p_table);
  EXECUTE format('ALTER TABLE %s FORCE ROW LEVEL SECURITY', p_table);
  EXECUTE format('CREATE POLICY read_parent ON %s FOR SELECT TO foret_app USING (EXISTS (SELECT 1 FROM %s p WHERE p.id = %I))', p_table, p_parent, p_col);
  EXECUTE format('CREATE POLICY write_parent ON %s FOR ALL TO foret_app USING (EXISTS (SELECT 1 FROM %s p WHERE p.id = %I AND p.organization_id = app.current_org_id() AND corpus.has_capability(p.organization_id, ''transcriber''))) WITH CHECK (EXISTS (SELECT 1 FROM %s p WHERE p.id = %I AND p.organization_id = app.current_org_id() AND corpus.has_capability(p.organization_id, ''transcriber'')))', p_table, p_parent, p_col, p_parent, p_col);
  EXECUTE format('CREATE POLICY owner_all ON %s FOR ALL TO foret_owner USING (true) WITH CHECK (true)', p_table);
  EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON %s TO foret_app', p_table);
  EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON %2$s FOR EACH ROW EXECUTE FUNCTION audit.capture()', split_part(p_table, '.', 2), p_table);
END $_$;


--
-- Name: stamp_grant(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.stamp_grant() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF current_user = 'foret_app' THEN
      IF NEW.organization_id IS NULL THEN
        RAISE EXCEPTION 'Habilitation plateforme : corpus.grant_platform_capability (administrateur plateforme)' USING ERRCODE = '42501';
      END IF;
      NEW.granted_by := app.current_user_id();
      NEW.granted_at := now();
      NEW.revoked_at := NULL;
    END IF;
    RETURN NEW;
  END IF;
  IF to_jsonb(NEW) - 'revoked_at' <> to_jsonb(OLD) - 'revoked_at' OR OLD.revoked_at IS NOT NULL OR NEW.revoked_at IS NULL THEN
    RAISE EXCEPTION 'Habilitation : seule la révocation (une fois) est permise' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;


--
-- Name: stamp_policy(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.stamp_policy() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF current_user = 'foret_app' THEN
    IF NEW.organization_id IS NULL THEN RAISE EXCEPTION 'Politique plateforme : réservée au propriétaire' USING ERRCODE = '42501'; END IF;
    NEW.set_by := app.current_user_id();
  END IF;
  RETURN NEW;
END $$;


--
-- Name: stamp_rule(); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.stamp_rule() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF current_user = 'foret_app' THEN NEW.created_by := app.current_user_id(); NEW.promoted_from_id := NULL; END IF;
  RETURN NEW;
END $$;


--
-- Name: supersede_manager_decision(uuid, text); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.supersede_manager_decision(p_id uuid, p_note text) RETURNS void
    LANGUAGE plpgsql SECURITY DEFINER
    SET search_path TO 'pg_catalog', 'pg_temp'
    AS $$
BEGIN
  IF NOT app.can_manage() OR NOT EXISTS (SELECT 1 FROM corpus.manager_decision WHERE id = p_id AND organization_id = app.current_org_id()) THEN
    RAISE EXCEPTION 'Remplacement : réservé aux managers de l''organisation' USING ERRCODE = '42501';
  END IF;
  IF coalesce(length(btrim(p_note)), 0) = 0 THEN RAISE EXCEPTION 'Remplacement : motif obligatoire' USING ERRCODE = '23514'; END IF;
  UPDATE corpus.manager_decision SET superseded_at = now(), superseded_note = p_note WHERE id = p_id;
END $$;


--
-- Name: territory_key(uuid); Type: FUNCTION; Schema: corpus; Owner: -
--

CREATE FUNCTION corpus.territory_key(p_id uuid) RETURNS text
    LANGUAGE sql STABLE
    AS $$
  SELECT kind || ':' || code FROM ref.territory WHERE id = p_id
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
-- Name: after_assignment_confirmed(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.after_assignment_confirmed() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF NEW.status = 'confirmed' THEN
    UPDATE inv.assignment_group g SET superseded_at = now()
     WHERE g.id <> NEW.id AND g.level = NEW.level AND g.superseded_at IS NULL AND g.status <> 'confirmed'
       AND g.plot_id IS NOT DISTINCT FROM NEW.plot_id AND g.stratum_id IS NOT DISTINCT FROM NEW.stratum_id;
  END IF;
  RETURN NULL;
END $$;


--
-- Name: allow_only_supersede(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.allow_only_supersede() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'inv.% : suppression interdite', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  IF OLD.superseded_at IS NOT NULL OR NEW.superseded_at IS NULL
     OR (to_jsonb(OLD) - 'superseded_at') <> (to_jsonb(NEW) - 'superseded_at') THEN
    RAISE EXCEPTION 'inv.% : seule la clôture (superseded_at) d''une ligne active est permise', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;


--
-- Name: before_assignment_group(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.before_assignment_group() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF NEW.import_batch_id IS NOT NULL THEN
    PERFORM inv.check_batch_open(NEW.import_batch_id);
    IF NEW.basis = 'human_decision' THEN
      RAISE EXCEPTION 'Un import ne crée jamais de décision humaine ni de rattachement confirmé' USING ERRCODE = '23514';
    END IF;
  END IF;
  IF current_user = 'foret_app' AND NEW.basis = 'human_decision' THEN
    NEW.decided_by := app.current_user_id();
    NEW.decided_at := now();
  END IF;
  RETURN NEW;
END $$;


--
-- Name: check_assignment_cardinality(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.check_assignment_cardinality() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE gid uuid := (to_jsonb(NEW) ->> CASE WHEN TG_TABLE_NAME = 'assignment_group' THEN 'id' ELSE 'group_id' END)::uuid;
        st text; n integer;
BEGIN
  SELECT status INTO st FROM inv.assignment_group WHERE id = gid;
  SELECT count(*) INTO n FROM inv.assignment_target WHERE group_id = gid;
  IF (st = 'unknown' AND n <> 0) OR (st IN ('candidate', 'confirmed') AND n <> 1) OR (st = 'ambiguous' AND n < 2) THEN
    RAISE EXCEPTION 'Groupe d''affectation % : % cible(s) pour le statut % (unknown = 0, candidate/confirmed = 1, ambiguous ≥ 2)', gid, n, st USING ERRCODE = '23514';
  END IF;
  RETURN NULL;
END $$;


--
-- Name: check_assignment_target(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.check_assignment_target() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE lvl text;
BEGIN
  SELECT level INTO lvl FROM inv.assignment_group WHERE id = NEW.group_id;
  IF (lvl = 'cadastral_parcel' AND NEW.cadastral_parcel_id IS NULL)
     OR (lvl = 'forest_parcel' AND NEW.forest_parcel_id IS NULL)
     OR (lvl = 'management_unit' AND NEW.management_unit_id IS NULL)
     OR (lvl = 'declared_stand' AND NEW.declared_stand_description_id IS NULL) THEN
    RAISE EXCEPTION 'Cible d''affectation : la colonne renseignée ne correspond pas au niveau % du groupe', lvl USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;


--
-- Name: check_batch_open(uuid); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.check_batch_open(p_batch uuid) RETURNS void
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF p_batch IS NULL THEN RETURN; END IF;
  IF NOT EXISTS (SELECT 1 FROM inv.import_batch WHERE id = p_batch AND status = 'in_progress') THEN
    RAISE EXCEPTION 'Lot d''import % validé ou inexistant : aucune ligne ne peut y être ajoutée', p_batch USING ERRCODE = '23514';
  END IF;
END $$;


--
-- Name: check_historical_value(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.check_historical_value() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  PERFORM inv.check_batch_open(NEW.import_batch_id);
  RETURN NEW;
END $$;


--
-- Name: check_plot_revision(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.check_plot_revision() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE prev inv.plot_revision%ROWTYPE; ref_pv uuid; mode text;
BEGIN
  PERFORM inv.check_batch_open(NEW.import_batch_id);
  PERFORM ref.check_same_scope('inventory_protocol_version', NEW.protocol_version_id, NEW.organization_id);
  PERFORM ref.check_active('inventory_protocol_version', NEW.protocol_version_id);
  -- Chaîne de révisions linéaire, même placette, sans saut.
  IF NEW.supersedes_revision_id IS NOT NULL THEN
    SELECT * INTO prev FROM inv.plot_revision WHERE id = NEW.supersedes_revision_id;
    IF prev.plot_id IS DISTINCT FROM NEW.plot_id OR prev.revision_no <> NEW.revision_no - 1 THEN
      RAISE EXCEPTION 'Révision : doit remplacer la révision n-1 de la même placette' USING ERRCODE = '23514';
    END IF;
  END IF;
  -- Cohérence du protocole avec le niveau dont il est censé venir.
  ref_pv := CASE NEW.protocol_basis
    WHEN 'stratum' THEN (SELECT protocol_version_id FROM inv.stratum WHERE id = NEW.stratum_id)
    WHEN 'field_session' THEN (SELECT protocol_version_id FROM inv.field_session WHERE id = NEW.field_session_id)
    WHEN 'campaign_primary' THEN (SELECT primary_protocol_version_id FROM inv.inventory_campaign WHERE id = NEW.campaign_id)
    ELSE NEW.protocol_version_id END;
  IF ref_pv IS DISTINCT FROM NEW.protocol_version_id THEN
    RAISE EXCEPTION 'Protocole de la placette incohérent avec sa source déclarée (%)', NEW.protocol_basis USING ERRCODE = '23514';
  END IF;
  SELECT measurement_mode INTO mode FROM ref.inventory_protocol_version WHERE id = NEW.protocol_version_id;
  IF mode = 'typological' THEN
    NULL; -- observations typologiques : structure dédiée à venir ; la placette reste enregistrable
  END IF;
  RETURN NEW;
END $$;


--
-- Name: check_protocol_ref(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.check_protocol_ref() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE pv uuid := (to_jsonb(NEW) ->> CASE WHEN TG_TABLE_NAME = 'inventory_campaign' THEN 'primary_protocol_version_id' ELSE 'protocol_version_id' END)::uuid;
BEGIN
  PERFORM ref.check_same_scope('inventory_protocol_version', pv, NEW.organization_id);
  PERFORM ref.check_active('inventory_protocol_version', pv);
  RETURN NEW;
END $$;


--
-- Name: check_raw_line(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.check_raw_line() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE r inv.plot_revision%ROWTYPE; mode text; scheme uuid;
BEGIN
  SELECT * INTO r FROM inv.plot_revision WHERE id = NEW.plot_revision_id;
  PERFORM inv.check_batch_open(r.import_batch_id);
  SELECT measurement_mode, dbh_class_scheme_id INTO mode, scheme FROM ref.inventory_protocol_version WHERE id = r.protocol_version_id;
  IF TG_TABLE_NAME IN ('tally', 'plot_column') THEN
    IF mode NOT IN ('class_tally', 'mixed') THEN
      RAISE EXCEPTION 'Comptage par classe (ou colonne de fiche de comptage) refusé : protocole de la placette en mode %', mode USING ERRCODE = '23514';
    END IF;
    IF TG_TABLE_NAME = 'tally' THEN
      IF NOT EXISTS (SELECT 1 FROM ref.dbh_class WHERE id = (to_jsonb(NEW) ->> 'dbh_class_id')::uuid AND scheme_id = scheme) THEN
        RAISE EXCEPTION 'Classe % absente du schéma de classes du protocole de la placette', to_jsonb(NEW) ->> 'dbh_class_id' USING ERRCODE = '23514';
      END IF;
    END IF;
  ELSIF TG_TABLE_NAME = 'tree_measurement' THEN
    IF mode NOT IN ('individual_tree', 'mixed') THEN
      RAISE EXCEPTION 'Mesure arbre par arbre refusée : protocole de la placette en mode %', mode USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
END $$;


--
-- Name: check_result(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.check_result() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE r inv.computation_run%ROWTYPE;
BEGIN
  SELECT * INTO r FROM inv.computation_run WHERE id = NEW.run_id;
  PERFORM ref.check_same_scope('estimator_definition', NEW.estimator_id, NEW.organization_id);
  PERFORM ref.check_active('estimator_definition', NEW.estimator_id);
  IF NEW.status = 'COMPUTED' THEN
    -- Sur des comptages par classe, G et Dg exigent une convention ACTIVE ; seules les méthodes
    -- fondées sur des diamètres mesurés arbre par arbre (method_code « tree_… ») en sont dispensées.
    IF NEW.metric_code IN ('g_ha', 'dg', 'share_g') AND r.dbh_class_convention_id IS NULL AND NEW.method_code NOT LIKE 'tree\_%' THEN
      RAISE EXCEPTION '% calculé sans convention de classes ACTIVE (DBH_CLASS_CONVENTION_NOT_VALIDATED)', NEW.metric_code USING ERRCODE = '23514';
    END IF;
    IF NEW.metric_code = 'hdom' AND r.hdom_definition_id IS NULL THEN
      RAISE EXCEPTION 'Hdom calculée sans définition de Hdom (NO_HDOM_DEFINITION)' USING ERRCODE = '23514';
    END IF;
    IF NEW.metric_code = 'v_ha' AND cardinality(r.tariff_version_ids) = 0 THEN
      RAISE EXCEPTION 'Volume calculé sans tarif ACTIVE (NO_ACTIVE_TARIFF)' USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
END $$;


--
-- Name: check_result_policy(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.check_result_policy() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF NEW.coverage_policy IS NOT NULL AND NEW.coverage_policy <> (SELECT coverage_policy FROM inv.computation_run WHERE id = NEW.run_id) THEN
    RAISE EXCEPTION 'Politique de couverture du résultat différente de celle de son exécution' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;


--
-- Name: check_run_refs(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.check_run_refs() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE t uuid;
BEGIN
  IF current_user = 'foret_app' THEN NEW.created_by := app.current_user_id(); END IF;
  PERFORM ref.check_same_scope('dbh_class_convention', NEW.dbh_class_convention_id, NEW.organization_id);
  PERFORM ref.check_active('dbh_class_convention', NEW.dbh_class_convention_id);
  PERFORM ref.check_same_scope('hdom_definition', NEW.hdom_definition_id, NEW.organization_id);
  PERFORM ref.check_active('hdom_definition', NEW.hdom_definition_id);
  FOREACH t IN ARRAY NEW.tariff_version_ids LOOP
    PERFORM ref.check_same_scope('volume_tariff_version', t, NEW.organization_id);
    PERFORM ref.check_active('volume_tariff_version', t);
  END LOOP;
  RETURN NEW;
END $$;


--
-- Name: forbid_mutation(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.forbid_mutation() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  RAISE EXCEPTION 'inv.% : donnée immuable (correction = nouvelle révision ou nouvelle décision)', TG_TABLE_NAME USING ERRCODE = '42501';
END $$;


--
-- Name: guard_import_batch(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.guard_import_batch() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'DELETE' OR OLD.status = 'committed'
     OR (to_jsonb(OLD) - ARRAY['status', 'committed_at', 'counts']) <> (to_jsonb(NEW) - ARRAY['status', 'committed_at', 'counts']) THEN
    RAISE EXCEPTION 'inv.import_batch : un lot n''est modifiable que pour être validé (in_progress → committed)' USING ERRCODE = '42501';
  END IF;
  RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END $$;


--
-- Name: guard_import_finding(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.guard_import_finding() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF TG_OP = 'DELETE' OR OLD.status <> 'open'
     OR (to_jsonb(OLD) - ARRAY['status', 'resolution_note', 'resolved_by', 'resolved_at']) <> (to_jsonb(NEW) - ARRAY['status', 'resolution_note', 'resolved_by', 'resolved_at']) THEN
    RAISE EXCEPTION 'inv.import_finding : seule la clôture d''un constat ouvert est permise' USING ERRCODE = '42501';
  END IF;
  IF current_user = 'foret_app' THEN
    NEW.resolved_by := app.current_user_id();
    NEW.resolved_at := now();
  END IF;
  RETURN NEW;
END $$;


--
-- Name: make_immutable(text); Type: PROCEDURE; Schema: inv; Owner: -
--

CREATE PROCEDURE inv.make_immutable(IN p_table text)
    LANGUAGE plpgsql
    AS $_$
BEGIN
  EXECUTE format('CREATE TRIGGER %1$s_immutable BEFORE UPDATE OR DELETE ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation()', p_table);
END $_$;


--
-- Name: setup_property_table(text); Type: PROCEDURE; Schema: inv; Owner: -
--

CREATE PROCEDURE inv.setup_property_table(IN p_table text)
    LANGUAGE plpgsql
    AS $_$
BEGIN
  EXECUTE format('ALTER TABLE inv.%I ENABLE ROW LEVEL SECURITY', p_table);
  EXECUTE format('ALTER TABLE inv.%I FORCE ROW LEVEL SECURITY', p_table);
  EXECUTE format('CREATE POLICY tenant_read ON inv.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id))', p_table);
  EXECUTE format('CREATE POLICY tenant_insert ON inv.%I FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', p_table);
  EXECUTE format('CREATE POLICY tenant_update ON inv.%I FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write'')) WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', p_table);
  EXECUTE format('CREATE POLICY tenant_delete ON inv.%I FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage())', p_table);
  EXECUTE format('CREATE POLICY owner_all ON inv.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', p_table);
  EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON inv.%I TO foret_app', p_table);
  EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION audit.capture()', p_table);
END $_$;


--
-- Name: stamp_decision(); Type: FUNCTION; Schema: inv; Owner: -
--

CREATE FUNCTION inv.stamp_decision() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF current_user = 'foret_app' AND NEW.basis = 'human_decision' THEN
    NEW.decided_by := app.current_user_id();
    NEW.decided_at := now();
  END IF;
  RETURN NEW;
END $$;


--
-- Name: add_versioned_columns(text); Type: PROCEDURE; Schema: ref; Owner: -
--

CREATE PROCEDURE ref.add_versioned_columns(IN p_table text)
    LANGUAGE plpgsql
    AS $_$
BEGIN
  EXECUTE format($f$ALTER TABLE ref.%1$I
    ADD COLUMN organization_id uuid REFERENCES core.organization(id),
    ADD COLUMN scope text NOT NULL CHECK (scope IN ('platform', 'organization')),
    ADD COLUMN status text NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT', 'ACTIVE', 'ARCHIVED')),
    ADD COLUMN source_ref jsonb CHECK (source_ref IS NULL OR (jsonb_typeof(source_ref) = 'object' AND source_ref ? 'kind' AND source_ref ? 'ref')),
    ADD COLUMN content_hash char(64),
    ADD COLUMN created_at timestamptz NOT NULL DEFAULT now(),
    ADD COLUMN created_by uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
    ADD COLUMN activated_at timestamptz,
    ADD COLUMN archived_at timestamptz,
    ADD CONSTRAINT %1$s_scope_org CHECK ((scope = 'platform') = (organization_id IS NULL)),
    ADD CONSTRAINT %1$s_hash_when_active CHECK ((status = 'DRAFT') = (content_hash IS NULL))$f$, p_table);
  EXECUTE format('CREATE TRIGGER %1$s_guard BEFORE INSERT OR UPDATE OR DELETE ON ref.%1$I FOR EACH ROW EXECUTE FUNCTION ref.guard_versioned()', p_table);
  EXECUTE format('ALTER TABLE ref.%I ENABLE ROW LEVEL SECURITY', p_table);
  EXECUTE format('ALTER TABLE ref.%I FORCE ROW LEVEL SECURITY', p_table);
  EXECUTE format('CREATE POLICY read_scope ON ref.%I FOR SELECT TO foret_app USING (organization_id IS NULL OR organization_id = app.current_org_id())', p_table);
  EXECUTE format('CREATE POLICY write_org ON ref.%I FOR INSERT TO foret_app WITH CHECK (scope = ''organization'' AND organization_id = app.current_org_id() AND app.can_manage())', p_table);
  EXECUTE format('CREATE POLICY update_org ON ref.%I FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage()) WITH CHECK (scope = ''organization'' AND organization_id = app.current_org_id())', p_table);
  EXECUTE format('CREATE POLICY delete_org ON ref.%I FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage())', p_table);
  EXECUTE format('CREATE POLICY owner_all ON ref.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', p_table);
  EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON ref.%I TO foret_app', p_table);
  EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON ref.%1$I FOR EACH ROW EXECUTE FUNCTION audit.capture()', p_table);
  EXECUTE format('CREATE UNIQUE INDEX %1$s_platform_uq ON ref.%1$I (code, version) WHERE scope = ''platform''', p_table);
  EXECUTE format('CREATE UNIQUE INDEX %1$s_org_uq ON ref.%1$I (organization_id, code, version) WHERE scope = ''organization''', p_table);
END $_$;


--
-- Name: check_active(text, uuid); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.check_active(p_table text, p_id uuid) RETURNS void
    LANGUAGE plpgsql
    AS $_$
DECLARE st text;
BEGIN
  IF p_id IS NULL THEN RETURN; END IF;
  EXECUTE format('SELECT status FROM ref.%I WHERE id = $1', p_table) INTO st USING p_id;
  IF st IS DISTINCT FROM 'ACTIVE' THEN
    RAISE EXCEPTION 'ref.% % doit être ACTIVE pour être utilisé (statut : %)', p_table, p_id, coalesce(st, 'absent') USING ERRCODE = '23514';
  END IF;
END $_$;


--
-- Name: check_convention_activation(); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.check_convention_activation() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE missing integer; bad integer;
BEGIN
  IF NEW.status = 'ACTIVE' AND OLD.status = 'DRAFT' THEN
    PERFORM ref.check_active('dbh_class_scheme', NEW.scheme_id);
    IF current_user = 'foret_app' THEN
      NEW.validated_by := app.current_user_id();
      NEW.validated_at := now();
    END IF;
    IF NEW.validated_by IS NULL OR NEW.validation_note IS NULL OR length(btrim(NEW.validation_note)) = 0 THEN
      RAISE EXCEPTION 'Convention de classes : validation humaine (auteur et note) obligatoire' USING ERRCODE = '23514';
    END IF;
    SELECT count(*) INTO missing FROM ref.dbh_class c
     WHERE c.scheme_id = NEW.scheme_id
       AND NOT EXISTS (SELECT 1 FROM ref.dbh_class_convention_value v WHERE v.convention_id = NEW.id AND v.dbh_class_id = c.id);
    IF missing > 0 THEN
      RAISE EXCEPTION 'Convention de classes incomplète : % classe(s) sans bornes ni diamètre représentatif', missing USING ERRCODE = '23514';
    END IF;
    SELECT count(*) INTO bad FROM (
      SELECT v.min_cm, v.max_cm, lead(v.min_cm) OVER (ORDER BY c.sort_order) AS next_min,
             lead(c.sort_order) OVER (ORDER BY c.sort_order) AS next_order
        FROM ref.dbh_class_convention_value v JOIN ref.dbh_class c ON c.id = v.dbh_class_id
       WHERE v.convention_id = NEW.id) t
     WHERE t.next_order IS NOT NULL AND (t.max_cm IS NULL OR t.max_cm > t.next_min);
    IF bad > 0 THEN
      RAISE EXCEPTION 'Convention de classes : bornes non ordonnées ou chevauchantes (% cas)', bad USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
END $$;


--
-- Name: check_convention_scope(); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.check_convention_scope() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  PERFORM ref.check_same_scope('dbh_class_scheme', NEW.scheme_id, NEW.organization_id);
  RETURN NEW;
END $$;


--
-- Name: check_convention_value(); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.check_convention_value() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM ref.dbh_class c JOIN ref.dbh_class_convention v ON v.scheme_id = c.scheme_id
                  WHERE c.id = NEW.dbh_class_id AND v.id = NEW.convention_id) THEN
    RAISE EXCEPTION 'La classe % n''appartient pas au schéma de la convention', NEW.dbh_class_id USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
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


--
-- Name: check_protocol_version(); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.check_protocol_version() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE p_org uuid; p_scope text;
BEGIN
  SELECT organization_id, scope INTO p_org, p_scope FROM ref.inventory_protocol WHERE id = NEW.protocol_id;
  IF p_scope IS DISTINCT FROM NEW.scope OR p_org IS DISTINCT FROM NEW.organization_id THEN
    RAISE EXCEPTION 'Version de protocole : portée différente de celle du protocole' USING ERRCODE = '23514';
  END IF;
  PERFORM ref.check_same_scope('dbh_class_scheme', NEW.dbh_class_scheme_id, NEW.organization_id);
  PERFORM ref.check_same_scope('estimator_definition', NEW.historical_estimator_id, NEW.organization_id);
  PERFORM ref.check_same_scope('hdom_definition', NEW.hdom_definition_id, NEW.organization_id);
  IF NEW.status = 'ACTIVE' THEN
    PERFORM ref.check_active('dbh_class_scheme', NEW.dbh_class_scheme_id);
  END IF;
  RETURN NEW;
END $$;


--
-- Name: check_same_scope(text, uuid, uuid); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.check_same_scope(p_table text, p_id uuid, p_org uuid) RETURNS void
    LANGUAGE plpgsql
    AS $_$
DECLARE r_org uuid; found_it boolean;
BEGIN
  IF p_id IS NULL THEN RETURN; END IF;
  EXECUTE format('SELECT true, organization_id FROM ref.%I WHERE id = $1', p_table) INTO found_it, r_org USING p_id;
  IF found_it IS NULL THEN
    RAISE EXCEPTION 'ref.% % inexistant ou non visible', p_table, p_id USING ERRCODE = '23503';
  END IF;
  IF r_org IS NOT NULL AND r_org IS DISTINCT FROM p_org THEN
    RAISE EXCEPTION 'ref.% % appartient à une autre organisation', p_table, p_id USING ERRCODE = '42501';
  END IF;
END $_$;


--
-- Name: check_tariff_version(); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.check_tariff_version() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE p_org uuid; p_scope text; bad text;
BEGIN
  SELECT organization_id, scope INTO p_org, p_scope FROM ref.volume_tariff WHERE id = NEW.tariff_id;
  IF p_scope IS DISTINCT FROM NEW.scope OR p_org IS DISTINCT FROM NEW.organization_id THEN
    RAISE EXCEPTION 'Version de tarif : portée différente de celle du tarif' USING ERRCODE = '23514';
  END IF;
  SELECT string_agg(s, ', ') INTO bad FROM unnest(NEW.species_scope) s WHERE NOT EXISTS (SELECT 1 FROM ref.species r WHERE r.stable_code = s);
  IF bad IS NOT NULL THEN
    RAISE EXCEPTION 'Tarif : essences inconnues du référentiel (%)', bad USING ERRCODE = '23503';
  END IF;
  RETURN NEW;
END $$;


--
-- Name: check_territory_relation(); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.check_territory_relation() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE ks text; ko text; rs int; ro int;
BEGIN
  SELECT kind INTO ks FROM ref.territory WHERE id = NEW.subject_id;
  SELECT kind INTO ko FROM ref.territory WHERE id = NEW.object_id;
  rs := CASE ks WHEN 'commune' THEN 1 WHEN 'department' THEN 2 WHEN 'region' THEN 3 WHEN 'country' THEN 4 END;
  ro := CASE ko WHEN 'commune' THEN 1 WHEN 'department' THEN 2 WHEN 'region' THEN 3 WHEN 'country' THEN 4 END;
  IF NEW.relation = 'within' AND rs IS NOT NULL AND ro IS NOT NULL AND rs >= ro THEN
    RAISE EXCEPTION 'Relation « within » incohérente : % dans %', ks, ko USING ERRCODE = '23514';
  END IF;
  IF NEW.relation = 'equals' AND ks <> ko THEN
    RAISE EXCEPTION 'Relation « equals » entre types différents (% / %)', ks, ko USING ERRCODE = '23514';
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
-- Name: content_hash(text, uuid, jsonb); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.content_hash(p_table text, p_id uuid, p_row jsonb) RETURNS character
    LANGUAGE plpgsql STABLE
    AS $$
DECLARE children jsonb := 'null'::jsonb;
BEGIN
  IF p_table = 'dbh_class_scheme' THEN
    SELECT coalesce(jsonb_agg(jsonb_build_object('label', label_as_written, 'order', sort_order) ORDER BY sort_order), '[]') INTO children
      FROM ref.dbh_class WHERE scheme_id = p_id;
  ELSIF p_table = 'dbh_class_convention' THEN
    SELECT coalesce(jsonb_agg(jsonb_build_object('label', c.label_as_written, 'min', v.min_cm::text, 'max', v.max_cm::text, 'rep', v.representative_dbh_cm::text) ORDER BY c.sort_order), '[]') INTO children
      FROM ref.dbh_class_convention_value v JOIN ref.dbh_class c ON c.id = v.dbh_class_id WHERE v.convention_id = p_id;
    p_row := p_row - ARRAY['validated_by', 'validated_at', 'validation_note'];
    p_row := jsonb_set(p_row, '{scheme_id}', to_jsonb((SELECT content_hash FROM ref.dbh_class_scheme WHERE id = (p_row ->> 'scheme_id')::uuid)));
  ELSIF p_table = 'inventory_protocol_version' THEN
    SELECT coalesce(jsonb_agg(jsonb_build_object('aspect', aspect, 'value', value) ORDER BY aspect), '[]') INTO children
      FROM ref.protocol_version_decision WHERE protocol_version_id = p_id;
    p_row := jsonb_set(p_row, '{dbh_class_scheme_id}', coalesce(to_jsonb((SELECT content_hash FROM ref.dbh_class_scheme WHERE id = (p_row ->> 'dbh_class_scheme_id')::uuid)), 'null'));
    p_row := jsonb_set(p_row, '{hdom_definition_id}', coalesce(to_jsonb((SELECT content_hash FROM ref.hdom_definition WHERE id = (p_row ->> 'hdom_definition_id')::uuid)), 'null'));
    p_row := p_row - ARRAY['protocol_id', 'historical_estimator_id'];
  ELSIF p_table = 'typology' THEN
    SELECT coalesce(jsonb_agg(jsonb_build_object('code', code, 'label', label, 'definition', definition) ORDER BY code), '[]') INTO children
      FROM ref.typology_type WHERE typology_id = p_id;
  ELSIF p_table = 'volume_tariff_version' THEN
    p_row := p_row - 'tariff_id';
  END IF;
  p_row := p_row - ARRAY['organization_id', 'scope', 'source_ref'];
  RETURN encode(sha256(convert_to(jsonb_build_object('row', p_row, 'children', children)::text, 'UTF8')), 'hex');
END $$;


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
-- Name: guard_child(); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.guard_child() RETURNS trigger
    LANGUAGE plpgsql
    AS $_$
DECLARE
  parent_table text := TG_ARGV[0];
  parent_col   text := TG_ARGV[1];
  pid uuid; st text;
BEGIN
  pid := CASE WHEN TG_OP = 'DELETE' THEN (to_jsonb(OLD) ->> parent_col)::uuid ELSE (to_jsonb(NEW) ->> parent_col)::uuid END;
  EXECUTE format('SELECT status FROM ref.%I WHERE id = $1', parent_table) INTO st USING pid;
  IF st IS DISTINCT FROM 'DRAFT' THEN
    RAISE EXCEPTION 'ref.% : la tête ref.% est % ; ses lignes ne sont plus modifiables', TG_TABLE_NAME, parent_table, coalesce(st, 'absente') USING ERRCODE = '23514';
  END IF;
  IF TG_OP = 'UPDATE' AND (to_jsonb(OLD) ->> parent_col) <> (to_jsonb(NEW) ->> parent_col) THEN
    RAISE EXCEPTION 'ref.% : changement de tête interdit', TG_TABLE_NAME USING ERRCODE = '23514';
  END IF;
  RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END $_$;


--
-- Name: guard_versioned(); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.guard_versioned() RETURNS trigger
    LANGUAGE plpgsql
    AS $$
DECLARE
  o jsonb; n jsonb;
  volatile_keys text[] := ARRAY['status', 'activated_at', 'content_hash', 'archived_at'];
BEGIN
  IF TG_OP = 'DELETE' THEN
    IF OLD.status <> 'DRAFT' THEN
      RAISE EXCEPTION '%.% : une version % ne peut pas être supprimée', TG_TABLE_SCHEMA, TG_TABLE_NAME, OLD.status USING ERRCODE = '23514';
    END IF;
    RETURN OLD;
  END IF;
  IF TG_OP = 'INSERT' THEN
    IF NEW.status <> 'DRAFT' THEN
      RAISE EXCEPTION '%.% : une version est créée en DRAFT puis activée', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    NEW.content_hash := NULL;
    RETURN NEW;
  END IF;
  -- UPDATE
  o := to_jsonb(OLD) - volatile_keys; n := to_jsonb(NEW) - volatile_keys;
  IF OLD.status <> 'DRAFT' THEN
    IF o <> n OR NEW.content_hash IS DISTINCT FROM OLD.content_hash
       OR NOT (OLD.status = 'ACTIVE' AND NEW.status IN ('ACTIVE', 'ARCHIVED')) THEN
      RAISE EXCEPTION '%.% : version % figée (seul le passage ACTIVE → ARCHIVED est permis)', TG_TABLE_SCHEMA, TG_TABLE_NAME, OLD.status USING ERRCODE = '23514';
    END IF;
    IF NEW.status = 'ARCHIVED' AND OLD.status = 'ACTIVE' THEN NEW.archived_at := now(); END IF;
    RETURN NEW;
  END IF;
  IF NEW.status = 'ARCHIVED' THEN
    RAISE EXCEPTION '%.% : une version DRAFT est activée avant d''être archivée', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
  END IF;
  IF NEW.status = 'ACTIVE' THEN
    IF NEW.source_ref IS NULL THEN
      RAISE EXCEPTION '%.% : une source est obligatoire pour activer une version', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    NEW.activated_at := now();
    NEW.content_hash := ref.content_hash(TG_TABLE_NAME, NEW.id, to_jsonb(NEW) - (volatile_keys || ARRAY['id', 'created_at', 'created_by']));
  ELSE
    NEW.content_hash := NULL;
  END IF;
  RETURN NEW;
END $$;


--
-- Name: setup_child(text, text, text); Type: PROCEDURE; Schema: ref; Owner: -
--

CREATE PROCEDURE ref.setup_child(IN p_table text, IN p_parent text, IN p_col text)
    LANGUAGE plpgsql
    AS $_$
BEGIN
  EXECUTE format('CREATE TRIGGER %1$s_guard BEFORE INSERT OR UPDATE OR DELETE ON ref.%1$I FOR EACH ROW EXECUTE FUNCTION ref.guard_child(%2$L, %3$L)', p_table, p_parent, p_col);
  EXECUTE format('ALTER TABLE ref.%I ENABLE ROW LEVEL SECURITY', p_table);
  EXECUTE format('ALTER TABLE ref.%I FORCE ROW LEVEL SECURITY', p_table);
  EXECUTE format('CREATE POLICY read_scope ON ref.%I FOR SELECT TO foret_app USING (EXISTS (SELECT 1 FROM ref.%I p WHERE p.id = %I))', p_table, p_parent, p_col);
  EXECUTE format('CREATE POLICY write_org ON ref.%I FOR ALL TO foret_app USING (EXISTS (SELECT 1 FROM ref.%I p WHERE p.id = %I AND p.organization_id = app.current_org_id() AND app.can_manage())) WITH CHECK (EXISTS (SELECT 1 FROM ref.%I p WHERE p.id = %I AND p.organization_id = app.current_org_id() AND app.can_manage()))', p_table, p_parent, p_col, p_parent, p_col);
  EXECUTE format('CREATE POLICY owner_all ON ref.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', p_table);
  EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON ref.%I TO foret_app', p_table);
  EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON ref.%1$I FOR EACH ROW EXECUTE FUNCTION audit.capture()', p_table);
END $_$;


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
-- Name: territory_touches(uuid, uuid, date); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.territory_touches(p_a uuid, p_b uuid, p_at date) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'ref'
    AS $$
  SELECT ref.territory_within(p_a, p_b, p_at) OR ref.territory_within(p_b, p_a, p_at)
      OR EXISTS (SELECT 1 FROM ref.territory_relation r
                  WHERE r.relation = 'intersects' AND r.validity @> p_at
                    AND ((ref.territory_within(p_a, r.subject_id, p_at) AND ref.territory_within(p_b, r.object_id, p_at))
                      OR (ref.territory_within(p_a, r.object_id, p_at) AND ref.territory_within(p_b, r.subject_id, p_at))
                      OR (ref.territory_within(r.subject_id, p_a, p_at) AND ref.territory_within(p_b, r.object_id, p_at))
                      OR (ref.territory_within(r.object_id, p_a, p_at) AND ref.territory_within(p_b, r.subject_id, p_at))
                      OR (ref.territory_within(p_a, r.subject_id, p_at) AND ref.territory_within(r.object_id, p_b, p_at))
                      OR (ref.territory_within(p_a, r.object_id, p_at) AND ref.territory_within(r.subject_id, p_b, p_at))))
$$;


--
-- Name: territory_within(uuid, uuid, date); Type: FUNCTION; Schema: ref; Owner: -
--

CREATE FUNCTION ref.territory_within(p_a uuid, p_b uuid, p_at date) RETURNS boolean
    LANGUAGE sql STABLE
    SET search_path TO 'pg_catalog', 'ref'
    AS $$
  WITH RECURSIVE e AS (
    SELECT subject_id AS s, object_id AS o FROM ref.territory_relation WHERE relation IN ('within', 'equals') AND validity @> p_at
    UNION ALL
    SELECT object_id, subject_id FROM ref.territory_relation WHERE relation = 'equals' AND validity @> p_at
  ), up(id, depth) AS (
    SELECT p_a, 0
    UNION
    SELECT e.o, up.depth + 1 FROM up JOIN e ON e.s = up.id WHERE up.depth < 16
  )
  SELECT EXISTS (SELECT 1 FROM ref.territory WHERE id = p_a AND validity @> p_at)
     AND EXISTS (SELECT 1 FROM ref.territory WHERE id = p_b AND validity @> p_at)
     AND EXISTS (SELECT 1 FROM up WHERE id = p_b)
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
-- Name: declared_stand_description; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.declared_stand_description (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    source_attachment_id uuid NOT NULL,
    type_code_as_written text NOT NULL,
    label_as_written text NOT NULL,
    declared_area_ha numeric(12,4),
    description_text text,
    page integer,
    locator text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT declared_stand_description_declared_area_ha_check CHECK ((declared_area_ha >= (0)::numeric)),
    CONSTRAINT declared_stand_description_page_check CHECK ((page > 0)),
    CONSTRAINT declared_stand_description_type_code_as_written_check CHECK ((length(btrim(type_code_as_written)) > 0))
);

ALTER TABLE ONLY core.declared_stand_description FORCE ROW LEVEL SECURITY;


--
-- Name: declared_stand_value; Type: TABLE; Schema: core; Owner: -
--

CREATE TABLE core.declared_stand_value (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    description_id uuid NOT NULL,
    quantity_as_written text NOT NULL,
    value numeric NOT NULL,
    unit_as_written text NOT NULL,
    qualifier text NOT NULL,
    subject_as_written text,
    page integer,
    locator text NOT NULL,
    excerpt text NOT NULL,
    CONSTRAINT declared_stand_value_page_check CHECK ((page > 0)),
    CONSTRAINT declared_stand_value_qualifier_check CHECK ((qualifier = ANY (ARRAY['exact'::text, 'approx'::text, 'unit_doubtful'::text])))
);

ALTER TABLE ONLY core.declared_stand_value FORCE ROW LEVEL SECURITY;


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
-- Name: citation; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.citation (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    document_id uuid NOT NULL,
    file_page_from integer,
    file_page_to integer,
    printed_page_from text,
    printed_page_to text,
    article text,
    section text,
    locator text,
    excerpt text,
    extraction_method text NOT NULL,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    review_status text DEFAULT 'candidate'::text NOT NULL,
    content_hash character(64),
    transcribed_by uuid,
    transcribed_at timestamp with time zone,
    checked_by uuid,
    checked_at timestamp with time zone,
    validated_by uuid,
    validated_at timestamp with time zone,
    review_policy_applied integer,
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    promoted_from_id uuid,
    CONSTRAINT citation_article_check CHECK (((article IS NULL) OR (length(btrim(article)) > 0))),
    CONSTRAINT citation_excerpt_check CHECK (((excerpt IS NULL) OR (length(btrim(excerpt)) > 0))),
    CONSTRAINT citation_extraction_method_check CHECK ((extraction_method = ANY (ARRAY['manual_transcription'::text, 'pdf_text'::text, 'ocr'::text, 'ai_candidate'::text]))),
    CONSTRAINT citation_file_page_from_check CHECK ((file_page_from >= 1)),
    CONSTRAINT citation_file_range CHECK (((file_page_to IS NULL) OR ((file_page_from IS NOT NULL) AND (file_page_to >= file_page_from)))),
    CONSTRAINT citation_has_locator CHECK ((num_nonnulls(file_page_from, printed_page_from, article, section, locator) > 0)),
    CONSTRAINT citation_locator_check CHECK (((locator IS NULL) OR (length(btrim(locator)) > 0))),
    CONSTRAINT citation_printed_page_from_check CHECK (((printed_page_from IS NULL) OR (length(btrim(printed_page_from)) > 0))),
    CONSTRAINT citation_printed_page_to_check CHECK (((printed_page_to IS NULL) OR (length(btrim(printed_page_to)) > 0))),
    CONSTRAINT citation_printed_range CHECK (((printed_page_to IS NULL) OR (printed_page_from IS NOT NULL))),
    CONSTRAINT citation_review_policy_applied_check CHECK ((review_policy_applied = ANY (ARRAY[2, 3]))),
    CONSTRAINT citation_review_status_check CHECK ((review_status = ANY (ARRAY['candidate'::text, 'transcribed'::text, 'checked'::text, 'validated'::text, 'ambiguous'::text, 'rejected'::text, 'decided'::text]))),
    CONSTRAINT citation_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT citation_section_check CHECK (((section IS NULL) OR (length(btrim(section)) > 0))),
    CONSTRAINT citation_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT corpus_citation_active_reviewed CHECK (((status = 'DRAFT'::text) OR (review_status = ANY (ARRAY['validated'::text, 'checked'::text, 'decided'::text])))),
    CONSTRAINT corpus_citation_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT corpus_citation_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT corpus_citation_two_people CHECK ((((checked_by IS NULL) OR (checked_by <> transcribed_by)) AND ((validated_by IS NULL) OR (validated_by <> transcribed_by))))
);

ALTER TABLE ONLY corpus.citation FORCE ROW LEVEL SECURITY;


--
-- Name: conformity_conflict; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.conformity_conflict (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    relation_id uuid NOT NULL,
    manager_decision_id uuid NOT NULL,
    regulatory_version_id uuid NOT NULL,
    status text DEFAULT 'open'::text NOT NULL,
    opened_at timestamp with time zone DEFAULT now() NOT NULL,
    acknowledged_by uuid,
    acknowledged_at timestamp with time zone,
    acknowledged_note text,
    closed_at timestamp with time zone,
    closed_reason text,
    CONSTRAINT conformity_conflict_check CHECK (((status = 'closed'::text) = ((closed_at IS NOT NULL) AND (closed_reason IS NOT NULL)))),
    CONSTRAINT conformity_conflict_check1 CHECK ((((acknowledged_at IS NULL) = (acknowledged_by IS NULL)) AND ((acknowledged_at IS NULL) = (acknowledged_note IS NULL)))),
    CONSTRAINT conformity_conflict_closed_reason_check CHECK (((closed_reason IS NULL) OR (closed_reason = ANY (ARRAY['decision_superseded'::text, 'regulatory_version_archived'::text, 'regulatory_version_closed'::text])))),
    CONSTRAINT conformity_conflict_status_check CHECK ((status = ANY (ARRAY['open'::text, 'acknowledged'::text, 'closed'::text])))
);

ALTER TABLE ONLY corpus.conformity_conflict FORCE ROW LEVEL SECURITY;


--
-- Name: document_link; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.document_link (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    from_document_id uuid NOT NULL,
    to_document_id uuid NOT NULL,
    link_kind text NOT NULL,
    note text,
    CONSTRAINT document_link_distinct CHECK ((from_document_id <> to_document_id)),
    CONSTRAINT document_link_link_kind_check CHECK ((link_kind = ANY (ARRAY['supersedes'::text, 'approved_by'::text, 'amended_by'::text, 'copy_of'::text])))
);

ALTER TABLE ONLY corpus.document_link FORCE ROW LEVEL SECURITY;


--
-- Name: document_territory; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.document_territory (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    document_id uuid NOT NULL,
    territory_id uuid NOT NULL
);

ALTER TABLE ONLY corpus.document_territory FORCE ROW LEVEL SECURITY;


--
-- Name: manager_decision; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.manager_decision (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid,
    rule_version_id uuid NOT NULL,
    decided_by uuid NOT NULL,
    decided_at timestamp with time zone DEFAULT now() NOT NULL,
    motive text NOT NULL,
    superseded_at timestamp with time zone,
    superseded_note text,
    CONSTRAINT manager_decision_check CHECK (((superseded_at IS NULL) = (superseded_note IS NULL))),
    CONSTRAINT manager_decision_motive_check CHECK ((length(btrim(motive)) > 0))
);

ALTER TABLE ONLY corpus.manager_decision FORCE ROW LEVEL SECURITY;


--
-- Name: rule; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.rule (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    scope text NOT NULL,
    organization_id uuid,
    rule_family text NOT NULL,
    created_by uuid DEFAULT app.decision_author(),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    promoted_from_id uuid,
    CONSTRAINT rule_code_check CHECK ((code ~ '^[A-Za-z0-9_.-]+$'::text)),
    CONSTRAINT rule_manager_org CHECK (((rule_family <> 'manager_decision'::text) OR (scope = 'organization'::text))),
    CONSTRAINT rule_rule_family_check CHECK ((rule_family = ANY (ARRAY['regulatory'::text, 'cnpf_technical'::text, 'other_technical'::text, 'manager_decision'::text]))),
    CONSTRAINT rule_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT rule_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL)))
);

ALTER TABLE ONLY corpus.rule FORCE ROW LEVEL SECURITY;


--
-- Name: rule_relation; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.rule_relation (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    from_version_id uuid NOT NULL,
    to_version_id uuid NOT NULL,
    relation text NOT NULL,
    note text,
    organization_id uuid,
    created_by uuid,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT relation_distinct CHECK ((from_version_id <> to_version_id)),
    CONSTRAINT relation_note CHECK (((relation <> ALL (ARRAY['conflicts_with'::text, 'deviates_from'::text, 'contradicts_regulatory'::text])) OR (COALESCE(length(btrim(note)), 0) > 0))),
    CONSTRAINT rule_relation_relation_check CHECK ((relation = ANY (ARRAY['derived_from'::text, 'refines'::text, 'supersedes'::text, 'conflicts_with'::text, 'deviates_from'::text, 'contradicts_regulatory'::text, 'exception_of'::text])))
);

ALTER TABLE ONLY corpus.rule_relation FORCE ROW LEVEL SECURITY;


--
-- Name: rule_version; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.rule_version (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    rule_id uuid NOT NULL,
    version integer NOT NULL,
    rule_family text NOT NULL,
    normative_force text NOT NULL,
    rule_kind text NOT NULL,
    statement_as_written text NOT NULL,
    effective_from date,
    effective_to date,
    effective daterange GENERATED ALWAYS AS (daterange(effective_from, effective_to, '[)'::text)) STORED,
    species_scope_mode text NOT NULL,
    stage_scope_mode text NOT NULL,
    station_scope_mode text NOT NULL,
    condition jsonb NOT NULL,
    interpretation_note text,
    supersedes_version_id uuid,
    is_synthetic boolean,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    review_status text DEFAULT 'candidate'::text NOT NULL,
    content_hash character(64),
    transcribed_by uuid,
    transcribed_at timestamp with time zone,
    checked_by uuid,
    checked_at timestamp with time zone,
    validated_by uuid,
    validated_at timestamp with time zone,
    review_policy_applied integer,
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    promoted_from_id uuid,
    breach_effect text,
    CONSTRAINT corpus_rule_version_active_reviewed CHECK (((status = 'DRAFT'::text) OR (review_status = ANY (ARRAY['validated'::text, 'checked'::text, 'decided'::text])))),
    CONSTRAINT corpus_rule_version_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT corpus_rule_version_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT corpus_rule_version_two_people CHECK ((((checked_by IS NULL) OR (checked_by <> transcribed_by)) AND ((validated_by IS NULL) OR (validated_by <> transcribed_by)))),
    CONSTRAINT rule_version_breach_effect CHECK ((breach_effect = ANY (ARRAY['avis_defavorable_instructeur'::text, 'refus_agrement_possible'::text, 'attention_conseil'::text, 'argumentaire_requis'::text, 'avis_externe_requis'::text, 'autorisation_requise'::text, 'non_conformite'::text, 'exclusion_document_gestion'::text, 'renvoi'::text]))),
    CONSTRAINT rule_version_breach_effect_family CHECK (((breach_effect IS NULL) OR (rule_family = 'regulatory'::text))),
    CONSTRAINT rule_version_condition_shape CHECK (((jsonb_typeof(condition) = 'object'::text) AND (NOT jsonb_path_exists(condition, 'strict $.**?(@.type() == "number")'::jsonpath)))),
    CONSTRAINT rule_version_dates CHECK (((effective_to IS NULL) OR ((effective_from IS NOT NULL) AND (effective_to > effective_from)))),
    CONSTRAINT rule_version_force_family CHECK ((((rule_family = 'regulatory'::text) AND (normative_force = ANY (ARRAY['obligation'::text, 'prohibition'::text, 'conformity_condition'::text]))) OR ((rule_family = ANY (ARRAY['cnpf_technical'::text, 'other_technical'::text])) AND (normative_force = ANY (ARRAY['recommendation'::text, 'reference_value'::text, 'method'::text]))) OR ((rule_family = 'manager_decision'::text) AND (normative_force = 'manager_choice'::text)))),
    CONSTRAINT rule_version_normative_force_check CHECK ((normative_force = ANY (ARRAY['obligation'::text, 'prohibition'::text, 'conformity_condition'::text, 'recommendation'::text, 'reference_value'::text, 'method'::text, 'manager_choice'::text]))),
    CONSTRAINT rule_version_review_policy_applied_check CHECK ((review_policy_applied = ANY (ARRAY[2, 3]))),
    CONSTRAINT rule_version_review_status_check CHECK ((review_status = ANY (ARRAY['candidate'::text, 'transcribed'::text, 'checked'::text, 'validated'::text, 'ambiguous'::text, 'rejected'::text, 'decided'::text]))),
    CONSTRAINT rule_version_rule_family_check CHECK ((rule_family = ANY (ARRAY['regulatory'::text, 'cnpf_technical'::text, 'other_technical'::text, 'manager_decision'::text]))),
    CONSTRAINT rule_version_rule_kind_check CHECK ((rule_kind = ANY (ARRAY['threshold'::text, 'range'::text, 'eligibility'::text, 'itinerary_step'::text, 'rotation'::text, 'documentation_requirement'::text, 'other'::text]))),
    CONSTRAINT rule_version_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT rule_version_species_scope_mode_check CHECK ((species_scope_mode = ANY (ARRAY['listed'::text, 'group'::text, 'all'::text]))),
    CONSTRAINT rule_version_stage_scope_mode_check CHECK ((stage_scope_mode = ANY (ARRAY['listed'::text, 'all'::text]))),
    CONSTRAINT rule_version_statement_as_written_check CHECK ((length(btrim(statement_as_written)) > 0)),
    CONSTRAINT rule_version_station_scope_mode_check CHECK ((station_scope_mode = ANY (ARRAY['listed'::text, 'not_restricted'::text]))),
    CONSTRAINT rule_version_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT rule_version_version_check CHECK ((version > 0))
);

ALTER TABLE ONLY corpus.rule_version FORCE ROW LEVEL SECURITY;


--
-- Name: open_conformity_conflicts; Type: VIEW; Schema: corpus; Owner: -
--

CREATE VIEW corpus.open_conformity_conflicts WITH (security_invoker='true') AS
 SELECT c.id,
    c.organization_id,
    c.status,
    c.opened_at,
    d.motive,
    d.decided_by,
    d.decided_at,
    d.property_id,
    r.code AS regulatory_rule_code,
    v.version AS regulatory_version,
    v.normative_force,
    v.statement_as_written AS regulatory_statement,
    rel.note AS relation_note,
    rel.created_by AS relation_created_by
   FROM ((((corpus.conformity_conflict c
     JOIN corpus.manager_decision d ON ((d.id = c.manager_decision_id)))
     JOIN corpus.rule_relation rel ON ((rel.id = c.relation_id)))
     JOIN corpus.rule_version v ON ((v.id = c.regulatory_version_id)))
     JOIN corpus.rule r ON ((r.id = v.rule_id)))
  WHERE (c.status <> 'closed'::text);


--
-- Name: promotion; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.promotion (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    source_kind text NOT NULL,
    source_id uuid NOT NULL,
    source_organization_id uuid NOT NULL,
    target_id uuid NOT NULL,
    source_content_hash character(64) NOT NULL,
    source_effective_from date,
    source_effective_to date,
    requested_by uuid NOT NULL,
    requested_at timestamp with time zone DEFAULT now() NOT NULL,
    note text NOT NULL,
    CONSTRAINT promotion_note_check CHECK ((length(btrim(note)) > 0))
);

ALTER TABLE ONLY corpus.promotion FORCE ROW LEVEL SECURITY;


--
-- Name: review_event; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.review_event (
    id bigint NOT NULL,
    object_kind text NOT NULL,
    object_id uuid NOT NULL,
    organization_id uuid,
    action text NOT NULL,
    from_status text,
    to_status text,
    actor_id uuid NOT NULL,
    at timestamp with time zone DEFAULT now() NOT NULL,
    review_policy integer,
    note text,
    CONSTRAINT review_event_action_check CHECK ((action = ANY (ARRAY['transcribe'::text, 'check'::text, 'request_changes'::text, 'validate'::text, 'reject'::text, 'mark_ambiguous'::text, 'activate'::text, 'archive'::text, 'close_effective'::text, 'promote'::text, 'decide'::text])))
);

ALTER TABLE ONLY corpus.review_event FORCE ROW LEVEL SECURITY;


--
-- Name: review_event_id_seq; Type: SEQUENCE; Schema: corpus; Owner: -
--

ALTER TABLE corpus.review_event ALTER COLUMN id ADD GENERATED ALWAYS AS IDENTITY (
    SEQUENCE NAME corpus.review_event_id_seq
    START WITH 1
    INCREMENT BY 1
    NO MINVALUE
    NO MAXVALUE
    CACHE 1
);


--
-- Name: review_policy; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.review_policy (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid,
    min_distinct_people integer NOT NULL,
    effective_from timestamp with time zone DEFAULT now() NOT NULL,
    set_by uuid DEFAULT app.decision_author(),
    note text NOT NULL,
    CONSTRAINT review_policy_min_distinct_people_check CHECK ((min_distinct_people = ANY (ARRAY[2, 3]))),
    CONSTRAINT review_policy_note_check CHECK ((length(btrim(note)) > 0))
);

ALTER TABLE ONLY corpus.review_policy FORCE ROW LEVEL SECURITY;


--
-- Name: reviewed_kind; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.reviewed_kind (
    kind text NOT NULL,
    table_name text NOT NULL,
    needs_validation boolean NOT NULL
);


--
-- Name: reviewer_grant; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.reviewer_grant (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid,
    user_id uuid NOT NULL,
    capability text NOT NULL,
    granted_by uuid,
    granted_at timestamp with time zone DEFAULT now() NOT NULL,
    revoked_at timestamp with time zone,
    note text,
    CONSTRAINT reviewer_grant_capability_check CHECK ((capability = ANY (ARRAY['transcriber'::text, 'checker'::text, 'validator'::text])))
);

ALTER TABLE ONLY corpus.reviewer_grant FORCE ROW LEVEL SECURITY;


--
-- Name: rule_citation; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.rule_citation (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    rule_version_id uuid NOT NULL,
    citation_id uuid NOT NULL,
    role text NOT NULL,
    CONSTRAINT rule_citation_role_check CHECK ((role = ANY (ARRAY['statement'::text, 'scope'::text, 'definition'::text, 'effect'::text])))
);

ALTER TABLE ONLY corpus.rule_citation FORCE ROW LEVEL SECURITY;


--
-- Name: rule_parameter; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.rule_parameter (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    rule_version_id uuid NOT NULL,
    name text NOT NULL,
    value_type text NOT NULL,
    unit text,
    value_min numeric,
    value_max numeric,
    min_inclusive boolean,
    max_inclusive boolean,
    category_values text[],
    value_as_written text NOT NULL,
    citation_id uuid NOT NULL,
    CONSTRAINT parameter_bounds CHECK (((value_min IS NULL) OR (value_max IS NULL) OR (value_min <= value_max))),
    CONSTRAINT parameter_inclusive CHECK ((((value_min IS NULL) = (min_inclusive IS NULL)) AND ((value_max IS NULL) = (max_inclusive IS NULL)))),
    CONSTRAINT parameter_unit CHECK (((value_type = 'quantity'::text) = (unit IS NOT NULL))),
    CONSTRAINT parameter_value_present CHECK ((((value_type = 'quantity'::text) AND (num_nonnulls(value_min, value_max) > 0) AND (category_values IS NULL)) OR ((value_type = 'category'::text) AND (COALESCE(cardinality(category_values), 0) > 0) AND (num_nonnulls(value_min, value_max) = 0)))),
    CONSTRAINT rule_parameter_name_check CHECK ((name ~ '^[a-z][a-z0-9_]*$'::text)),
    CONSTRAINT rule_parameter_value_as_written_check CHECK ((length(btrim(value_as_written)) > 0)),
    CONSTRAINT rule_parameter_value_type_check CHECK ((value_type = ANY (ARRAY['quantity'::text, 'category'::text])))
);

ALTER TABLE ONLY corpus.rule_parameter FORCE ROW LEVEL SECURITY;


--
-- Name: rule_species; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.rule_species (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    rule_version_id uuid NOT NULL,
    species_code text NOT NULL
);

ALTER TABLE ONLY corpus.rule_species FORCE ROW LEVEL SECURITY;


--
-- Name: rule_species_group; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.rule_species_group (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    rule_version_id uuid NOT NULL,
    species_group_id uuid NOT NULL
);

ALTER TABLE ONLY corpus.rule_species_group FORCE ROW LEVEL SECURITY;


--
-- Name: rule_stage; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.rule_stage (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    rule_version_id uuid NOT NULL,
    term_id uuid NOT NULL
);

ALTER TABLE ONLY corpus.rule_stage FORCE ROW LEVEL SECURITY;


--
-- Name: rule_station; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.rule_station (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    rule_version_id uuid NOT NULL,
    term_id uuid NOT NULL
);

ALTER TABLE ONLY corpus.rule_station FORCE ROW LEVEL SECURITY;


--
-- Name: rule_territory; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.rule_territory (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    rule_version_id uuid NOT NULL,
    clause_no integer NOT NULL,
    territory_id uuid NOT NULL,
    CONSTRAINT rule_territory_clause_no_check CHECK ((clause_no >= 1))
);

ALTER TABLE ONLY corpus.rule_territory FORCE ROW LEVEL SECURITY;


--
-- Name: source_document; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.source_document (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    rule_family text NOT NULL,
    issuer text NOT NULL,
    document_code text NOT NULL,
    edition_as_written text NOT NULL,
    document_type text NOT NULL,
    title text NOT NULL,
    publication_date date,
    approval_act_ref text,
    approval_date date,
    in_force_from date,
    in_force_to date,
    legal_status text NOT NULL,
    parent_document_id uuid,
    supersedes_document_id uuid,
    attachment_id uuid,
    attachment_sha256 character(64),
    url text,
    retrieved_at date,
    is_synthetic boolean DEFAULT false NOT NULL,
    requires_file_page boolean DEFAULT false NOT NULL,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    review_status text DEFAULT 'candidate'::text NOT NULL,
    content_hash character(64),
    transcribed_by uuid,
    transcribed_at timestamp with time zone,
    checked_by uuid,
    checked_at timestamp with time zone,
    validated_by uuid,
    validated_at timestamp with time zone,
    review_policy_applied integer,
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    promoted_from_id uuid,
    source_verification text DEFAULT 'unknown'::text NOT NULL,
    source_verification_note text,
    CONSTRAINT corpus_source_document_active_reviewed CHECK (((status = 'DRAFT'::text) OR (review_status = ANY (ARRAY['validated'::text, 'checked'::text, 'decided'::text])))),
    CONSTRAINT corpus_source_document_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT corpus_source_document_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT corpus_source_document_two_people CHECK ((((checked_by IS NULL) OR (checked_by <> transcribed_by)) AND ((validated_by IS NULL) OR (validated_by <> transcribed_by)))),
    CONSTRAINT document_dates CHECK (((in_force_to IS NULL) OR (in_force_from IS NULL) OR (in_force_to > in_force_from))),
    CONSTRAINT document_family CHECK ((rule_family = ANY (ARRAY['regulatory'::text, 'cnpf_technical'::text, 'other_technical'::text]))),
    CONSTRAINT document_legal_status CHECK ((legal_status = ANY (ARRAY['in_force'::text, 'superseded'::text, 'repealed'::text, 'draft_text'::text, 'unknown'::text]))),
    CONSTRAINT document_metadata_only_no_file CHECK (((source_verification <> ALL (ARRAY['metadata_only'::text, 'secondary_official_mention'::text, 'official_notice'::text])) OR (attachment_id IS NULL))),
    CONSTRAINT document_not_own_parent CHECK (((parent_document_id IS DISTINCT FROM id) AND (supersedes_document_id IS DISTINCT FROM id))),
    CONSTRAINT document_notice_url CHECK (((source_verification <> 'official_notice'::text) OR (COALESCE(length(btrim(url)), 0) > 0))),
    CONSTRAINT document_source_verification CHECK ((source_verification = ANY (ARRAY['verified_official_source'::text, 'official_copy'::text, 'official_notice'::text, 'secondary_official_mention'::text, 'metadata_only'::text, 'unknown'::text]))),
    CONSTRAINT document_type CHECK ((document_type = ANY (ARRAY['code_forestier'::text, 'srgs'::text, 'approval_act'::text, 'annex'::text, 'glossary'::text, 'guide_sylvicole'::text, 'fiche_essence'::text, 'catalogue_stations'::text, 'tarif'::text, 'publication'::text, 'other'::text]))),
    CONSTRAINT document_verification_note CHECK (((source_verification = 'unknown'::text) OR (COALESCE(length(btrim(source_verification_note)), 0) > 0))),
    CONSTRAINT source_document_attachment_sha256_check CHECK (((attachment_sha256 IS NULL) OR (attachment_sha256 ~ '^[0-9a-f]{64}$'::text))),
    CONSTRAINT source_document_document_code_check CHECK ((document_code ~ '^[A-Za-z0-9_.-]+$'::text)),
    CONSTRAINT source_document_edition_as_written_check CHECK ((length(btrim(edition_as_written)) > 0)),
    CONSTRAINT source_document_issuer_check CHECK ((length(btrim(issuer)) > 0)),
    CONSTRAINT source_document_review_policy_applied_check CHECK ((review_policy_applied = ANY (ARRAY[2, 3]))),
    CONSTRAINT source_document_review_status_check CHECK ((review_status = ANY (ARRAY['candidate'::text, 'transcribed'::text, 'checked'::text, 'validated'::text, 'ambiguous'::text, 'rejected'::text, 'decided'::text]))),
    CONSTRAINT source_document_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT source_document_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT source_document_title_check CHECK ((length(btrim(title)) > 0))
);

ALTER TABLE ONLY corpus.source_document FORCE ROW LEVEL SECURITY;


--
-- Name: species_group_citation; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.species_group_citation (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    species_group_id uuid NOT NULL,
    citation_id uuid NOT NULL
);

ALTER TABLE ONLY corpus.species_group_citation FORCE ROW LEVEL SECURITY;


--
-- Name: term; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.term (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    version integer NOT NULL,
    term_kind text NOT NULL,
    label_as_written text NOT NULL,
    definition_excerpt text,
    vocabulary_document_id uuid,
    citation_id uuid NOT NULL,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    review_status text DEFAULT 'candidate'::text NOT NULL,
    content_hash character(64),
    transcribed_by uuid,
    transcribed_at timestamp with time zone,
    checked_by uuid,
    checked_at timestamp with time zone,
    validated_by uuid,
    validated_at timestamp with time zone,
    review_policy_applied integer,
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    promoted_from_id uuid,
    CONSTRAINT corpus_term_active_reviewed CHECK (((status = 'DRAFT'::text) OR (review_status = ANY (ARRAY['validated'::text, 'checked'::text, 'decided'::text])))),
    CONSTRAINT corpus_term_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT corpus_term_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT corpus_term_two_people CHECK ((((checked_by IS NULL) OR (checked_by <> transcribed_by)) AND ((validated_by IS NULL) OR (validated_by <> transcribed_by)))),
    CONSTRAINT term_code_check CHECK ((code ~ '^[a-z][a-z0-9_]*$'::text)),
    CONSTRAINT term_label_as_written_check CHECK ((length(btrim(label_as_written)) > 0)),
    CONSTRAINT term_review_policy_applied_check CHECK ((review_policy_applied = ANY (ARRAY[2, 3]))),
    CONSTRAINT term_review_status_check CHECK ((review_status = ANY (ARRAY['candidate'::text, 'transcribed'::text, 'checked'::text, 'validated'::text, 'ambiguous'::text, 'rejected'::text, 'decided'::text]))),
    CONSTRAINT term_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT term_station_catalog CHECK (((term_kind <> 'station'::text) OR (vocabulary_document_id IS NOT NULL))),
    CONSTRAINT term_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT term_term_kind_check CHECK ((term_kind = ANY (ARRAY['stage'::text, 'structure'::text, 'station'::text, 'treatment'::text, 'other'::text]))),
    CONSTRAINT term_version_check CHECK ((version > 0))
);

ALTER TABLE ONLY corpus.term FORCE ROW LEVEL SECURITY;


--
-- Name: variable; Type: TABLE; Schema: corpus; Owner: -
--

CREATE TABLE corpus.variable (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    version integer NOT NULL,
    value_type text NOT NULL,
    canonical_unit text,
    origin text NOT NULL,
    metric_code text,
    definition text NOT NULL,
    citation_id uuid,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    review_status text DEFAULT 'candidate'::text NOT NULL,
    content_hash character(64),
    transcribed_by uuid,
    transcribed_at timestamp with time zone,
    checked_by uuid,
    checked_at timestamp with time zone,
    validated_by uuid,
    validated_at timestamp with time zone,
    review_policy_applied integer,
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    promoted_from_id uuid,
    CONSTRAINT corpus_variable_active_reviewed CHECK (((status = 'DRAFT'::text) OR (review_status = ANY (ARRAY['validated'::text, 'checked'::text, 'decided'::text])))),
    CONSTRAINT corpus_variable_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT corpus_variable_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT corpus_variable_two_people CHECK ((((checked_by IS NULL) OR (checked_by <> transcribed_by)) AND ((validated_by IS NULL) OR (validated_by <> transcribed_by)))),
    CONSTRAINT variable_code_check CHECK ((code ~ '^[a-z][a-z0-9_]*$'::text)),
    CONSTRAINT variable_definition_check CHECK ((length(btrim(definition)) > 0)),
    CONSTRAINT variable_metric CHECK (((origin = 'inventory_metric'::text) = (metric_code IS NOT NULL))),
    CONSTRAINT variable_origin_check CHECK ((origin = ANY (ARRAY['inventory_metric'::text, 'property_attribute'::text, 'stand_attribute'::text, 'manual_input'::text]))),
    CONSTRAINT variable_quantity CHECK (((value_type = 'quantity'::text) = (canonical_unit IS NOT NULL))),
    CONSTRAINT variable_review_policy_applied_check CHECK ((review_policy_applied = ANY (ARRAY[2, 3]))),
    CONSTRAINT variable_review_status_check CHECK ((review_status = ANY (ARRAY['candidate'::text, 'transcribed'::text, 'checked'::text, 'validated'::text, 'ambiguous'::text, 'rejected'::text, 'decided'::text]))),
    CONSTRAINT variable_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT variable_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT variable_value_type_check CHECK ((value_type = ANY (ARRAY['quantity'::text, 'boolean'::text, 'category'::text, 'date'::text]))),
    CONSTRAINT variable_version_check CHECK ((version > 0))
);

ALTER TABLE ONLY corpus.variable FORCE ROW LEVEL SECURITY;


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
-- Name: assignment_group; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.assignment_group (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    plot_id uuid,
    stratum_id uuid,
    level text NOT NULL,
    status text NOT NULL,
    basis text NOT NULL,
    rule_code text,
    evidence jsonb DEFAULT '{}'::jsonb NOT NULL,
    import_batch_id uuid,
    decided_by uuid,
    decided_at timestamp with time zone,
    decision_note text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    superseded_at timestamp with time zone,
    CONSTRAINT assignment_group_basis_check CHECK ((basis = ANY (ARRAY['written_on_sheet'::text, 'deduced'::text, 'human_decision'::text]))),
    CONSTRAINT assignment_group_check CHECK ((num_nonnulls(plot_id, stratum_id) = 1)),
    CONSTRAINT assignment_group_check1 CHECK (((status = 'confirmed'::text) = (basis = 'human_decision'::text))),
    CONSTRAINT assignment_group_check2 CHECK (((basis = 'human_decision'::text) = ((decided_by IS NOT NULL) AND (decided_at IS NOT NULL) AND (COALESCE(length(btrim(decision_note)), 0) > 0)))),
    CONSTRAINT assignment_group_check3 CHECK (((status <> 'confirmed'::text) OR (import_batch_id IS NULL))),
    CONSTRAINT assignment_group_evidence_check CHECK ((jsonb_typeof(evidence) = 'object'::text)),
    CONSTRAINT assignment_group_level_check CHECK ((level = ANY (ARRAY['cadastral_parcel'::text, 'forest_parcel'::text, 'management_unit'::text, 'declared_stand'::text]))),
    CONSTRAINT assignment_group_status_check CHECK ((status = ANY (ARRAY['confirmed'::text, 'candidate'::text, 'ambiguous'::text, 'unknown'::text])))
);

ALTER TABLE ONLY inv.assignment_group FORCE ROW LEVEL SECURITY;


--
-- Name: assignment_target; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.assignment_target (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    group_id uuid NOT NULL,
    cadastral_parcel_id uuid,
    forest_parcel_id uuid,
    management_unit_id uuid,
    declared_stand_description_id uuid,
    CONSTRAINT assignment_target_check CHECK ((num_nonnulls(cadastral_parcel_id, forest_parcel_id, management_unit_id, declared_stand_description_id) = 1))
);

ALTER TABLE ONLY inv.assignment_target FORCE ROW LEVEL SECURITY;


--
-- Name: computation_result; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.computation_result (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    campaign_id uuid NOT NULL,
    run_id uuid NOT NULL,
    plot_revision_id uuid,
    stratum_id uuid,
    metric_code text NOT NULL,
    estimator_id uuid,
    species_label_id uuid,
    species_code text,
    stem_state text,
    dbh_class_id uuid,
    status text NOT NULL,
    value numeric,
    unit text,
    reason_code text,
    method_code text NOT NULL,
    input_provenance jsonb NOT NULL,
    uncertainty_status text DEFAULT 'not_computed'::text NOT NULL,
    standard_error numeric,
    ci_lower numeric,
    ci_upper numeric,
    ci_level numeric,
    uncertainty_method text,
    uncertainty_parameters jsonb,
    n_plots integer,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    coverage_policy text,
    coverage_status text,
    plots_expected integer,
    plots_used integer,
    plots_unusable integer,
    plots_excluded integer,
    coverage_details jsonb,
    CONSTRAINT computation_result_check CHECK ((num_nonnulls(plot_revision_id, stratum_id) <= 1)),
    CONSTRAINT computation_result_check1 CHECK (((status = 'COMPUTED'::text) = ((value IS NOT NULL) AND (unit IS NOT NULL)))),
    CONSTRAINT computation_result_check2 CHECK (((status = 'NOT_COMPUTABLE'::text) = (reason_code IS NOT NULL))),
    CONSTRAINT computation_result_check3 CHECK ((((ci_lower IS NULL) = (ci_upper IS NULL)) AND ((ci_lower IS NULL) = (ci_level IS NULL)))),
    CONSTRAINT computation_result_check4 CHECK (((ci_lower IS NULL) OR (ci_lower <= ci_upper))),
    CONSTRAINT computation_result_check5 CHECK (((uncertainty_status = 'computed'::text) OR ((standard_error IS NULL) AND (ci_lower IS NULL) AND (uncertainty_method IS NULL) AND (uncertainty_parameters IS NULL)))),
    CONSTRAINT computation_result_check6 CHECK (((uncertainty_status <> 'computed'::text) OR ((status = 'COMPUTED'::text) AND (COALESCE(length(btrim(uncertainty_method)), 0) > 0) AND ((standard_error IS NOT NULL) OR (ci_lower IS NOT NULL))))),
    CONSTRAINT computation_result_ci_level_check CHECK (((ci_level > (0)::numeric) AND (ci_level < (1)::numeric))),
    CONSTRAINT computation_result_coverage_details CHECK (((coverage_details IS NULL) OR (jsonb_array_length(coverage_details) = (plots_unusable + plots_excluded)))),
    CONSTRAINT computation_result_coverage_details_check CHECK (((coverage_details IS NULL) OR (jsonb_typeof(coverage_details) = 'array'::text))),
    CONSTRAINT computation_result_coverage_policy_check CHECK ((coverage_policy = ANY (ARRAY['strict'::text, 'usable_plots_only'::text]))),
    CONSTRAINT computation_result_coverage_present CHECK ((((plot_revision_id IS NOT NULL) AND (coverage_status IS NULL) AND (plots_expected IS NULL)) OR ((plot_revision_id IS NULL) AND (coverage_policy IS NOT NULL) AND (coverage_status IS NOT NULL) AND (plots_expected IS NOT NULL) AND (plots_used IS NOT NULL) AND (plots_unusable IS NOT NULL) AND (plots_excluded IS NOT NULL) AND (coverage_details IS NOT NULL)))),
    CONSTRAINT computation_result_coverage_status CHECK (((coverage_status IS NULL) OR ((coverage_status = 'complete'::text) AND (plots_unusable = 0) AND (plots_used > 0)) OR ((coverage_status = 'partial'::text) AND (plots_unusable > 0) AND (plots_used > 0) AND (coverage_policy = 'usable_plots_only'::text)) OR ((coverage_status = 'insufficient'::text) AND (status = 'NOT_COMPUTABLE'::text)))),
    CONSTRAINT computation_result_coverage_status_check CHECK ((coverage_status = ANY (ARRAY['complete'::text, 'partial'::text, 'insufficient'::text]))),
    CONSTRAINT computation_result_coverage_sum CHECK (((plots_expected IS NULL) OR (((plots_used + plots_unusable) + plots_excluded) = plots_expected))),
    CONSTRAINT computation_result_input_provenance_check CHECK ((jsonb_typeof(input_provenance) = ANY (ARRAY['object'::text, 'array'::text]))),
    CONSTRAINT computation_result_method_code_check CHECK ((method_code ~ '^[a-z][a-z0-9_]*$'::text)),
    CONSTRAINT computation_result_n_plots_check CHECK ((n_plots >= 0)),
    CONSTRAINT computation_result_plots_excluded_check CHECK ((plots_excluded >= 0)),
    CONSTRAINT computation_result_plots_expected_check CHECK ((plots_expected >= 0)),
    CONSTRAINT computation_result_plots_unusable_check CHECK ((plots_unusable >= 0)),
    CONSTRAINT computation_result_plots_used_check CHECK ((plots_used >= 0)),
    CONSTRAINT computation_result_reason_code_check CHECK ((reason_code ~ '^[A-Z][A-Z0-9_]*$'::text)),
    CONSTRAINT computation_result_standard_error_check CHECK ((standard_error >= (0)::numeric)),
    CONSTRAINT computation_result_status_check CHECK ((status = ANY (ARRAY['COMPUTED'::text, 'NOT_COMPUTABLE'::text]))),
    CONSTRAINT computation_result_stem_state_check CHECK ((stem_state = ANY (ARRAY['live'::text, 'dead_standing'::text]))),
    CONSTRAINT computation_result_strict_complete CHECK (((coverage_policy IS DISTINCT FROM 'strict'::text) OR (status = 'NOT_COMPUTABLE'::text) OR (coverage_status = 'complete'::text))),
    CONSTRAINT computation_result_uncertainty_parameters_check CHECK (((uncertainty_parameters IS NULL) OR (jsonb_typeof(uncertainty_parameters) = 'object'::text))),
    CONSTRAINT computation_result_uncertainty_status_check CHECK ((uncertainty_status = ANY (ARRAY['computed'::text, 'not_computed'::text, 'not_applicable'::text])))
);

ALTER TABLE ONLY inv.computation_result FORCE ROW LEVEL SECURITY;


--
-- Name: computation_run; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.computation_run (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    campaign_id uuid NOT NULL,
    engine_version text NOT NULL,
    hash_spec_version text NOT NULL,
    inputs_canonical text NOT NULL,
    inputs_hash character(64) NOT NULL,
    provenance_snapshot jsonb NOT NULL,
    requested jsonb NOT NULL,
    dbh_class_convention_id uuid,
    hdom_definition_id uuid,
    tariff_version_ids uuid[] DEFAULT '{}'::uuid[] NOT NULL,
    created_by uuid DEFAULT app.decision_author(),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    coverage_policy text DEFAULT 'strict'::text NOT NULL,
    CONSTRAINT computation_run_check CHECK (((inputs_hash)::text = encode(sha256(convert_to(inputs_canonical, 'UTF8'::name)), 'hex'::text))),
    CONSTRAINT computation_run_coverage_policy_check CHECK ((coverage_policy = ANY (ARRAY['strict'::text, 'usable_plots_only'::text]))),
    CONSTRAINT computation_run_engine_version_check CHECK ((length(btrim(engine_version)) > 0)),
    CONSTRAINT computation_run_hash_spec_version_check CHECK ((hash_spec_version = 'inputs-v1'::text)),
    CONSTRAINT computation_run_inputs_canonical_check CHECK (((inputs_canonical)::jsonb ? 'spec'::text)),
    CONSTRAINT computation_run_provenance_snapshot_check CHECK ((jsonb_typeof(provenance_snapshot) = 'object'::text)),
    CONSTRAINT computation_run_requested_check CHECK ((jsonb_typeof(requested) = 'object'::text))
);

ALTER TABLE ONLY inv.computation_run FORCE ROW LEVEL SECURITY;


--
-- Name: field_session; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.field_session (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    campaign_id uuid NOT NULL,
    observed_on date,
    label_as_written text,
    protocol_version_id uuid,
    source_locator text,
    import_batch_id uuid
);

ALTER TABLE ONLY inv.field_session FORCE ROW LEVEL SECURITY;


--
-- Name: historical_value; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.historical_value (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    campaign_id uuid NOT NULL,
    plot_id uuid,
    stratum_id uuid,
    metric_code text NOT NULL,
    species_label_id uuid,
    dbh_class_id uuid,
    value numeric,
    value_as_cached text,
    formula text,
    flags text[] DEFAULT '{}'::text[] NOT NULL,
    source_locator text NOT NULL,
    import_batch_id uuid NOT NULL,
    CONSTRAINT historical_value_check CHECK ((num_nonnulls(plot_id, stratum_id) <= 1)),
    CONSTRAINT historical_value_check1 CHECK (((value IS NOT NULL) OR (value_as_cached IS NOT NULL))),
    CONSTRAINT historical_value_metric_code_check CHECK ((metric_code ~ '^[a-z][a-z0-9_]*$'::text)),
    CONSTRAINT historical_value_source_locator_check CHECK ((length(btrim(source_locator)) > 0))
);

ALTER TABLE ONLY inv.historical_value FORCE ROW LEVEL SECURITY;


--
-- Name: plot_revision; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.plot_revision (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    campaign_id uuid NOT NULL,
    plot_id uuid NOT NULL,
    revision_no integer NOT NULL,
    supersedes_revision_id uuid,
    revision_reason text,
    import_batch_id uuid NOT NULL,
    stratum_id uuid,
    field_session_id uuid,
    protocol_version_id uuid NOT NULL,
    protocol_basis text NOT NULL,
    protocol_basis_evidence jsonb DEFAULT '{}'::jsonb NOT NULL,
    field_sheet_number_as_written text,
    observed_on date,
    date_as_written text,
    commune_as_written text,
    cadastral_ref_as_written text,
    remark_as_written text,
    area_entered_ha numeric(10,6),
    radius_m_entered numeric(8,3),
    slope_pct_entered numeric(6,2),
    area_fraction_entered numeric(6,4),
    position_status text DEFAULT 'unknown'::text NOT NULL,
    position_source text,
    position_method text,
    source_attachment_id uuid,
    source_locator text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    geom geo.point_l93,
    CONSTRAINT plot_revision_area_entered_ha_check CHECK ((area_entered_ha > (0)::numeric)),
    CONSTRAINT plot_revision_area_fraction_entered_check CHECK (((area_fraction_entered > (0)::numeric) AND (area_fraction_entered <= (1)::numeric))),
    CONSTRAINT plot_revision_check CHECK (((supersedes_revision_id IS NULL) = (revision_no = 1))),
    CONSTRAINT plot_revision_check1 CHECK (((supersedes_revision_id IS NULL) OR (COALESCE(length(btrim(revision_reason)), 0) > 0))),
    CONSTRAINT plot_revision_check2 CHECK (((position_status = 'unknown'::text) = ((position_source IS NULL) AND (position_method IS NULL)))),
    CONSTRAINT plot_revision_position_geometry CHECK (((position_status = 'unknown'::text) = (geom IS NULL))),
    CONSTRAINT plot_revision_position_status_check CHECK ((position_status = ANY (ARRAY['unknown'::text, 'measured'::text, 'digitized'::text]))),
    CONSTRAINT plot_revision_protocol_basis_check CHECK ((protocol_basis = ANY (ARRAY['plot_sheet'::text, 'field_session'::text, 'stratum'::text, 'campaign_primary'::text]))),
    CONSTRAINT plot_revision_protocol_basis_evidence_check CHECK ((jsonb_typeof(protocol_basis_evidence) = 'object'::text)),
    CONSTRAINT plot_revision_radius_m_entered_check CHECK ((radius_m_entered > (0)::numeric)),
    CONSTRAINT plot_revision_revision_no_check CHECK ((revision_no > 0)),
    CONSTRAINT plot_revision_slope_pct_entered_check CHECK ((slope_pct_entered >= (0)::numeric)),
    CONSTRAINT plot_revision_source_locator_check CHECK ((length(btrim(source_locator)) > 0))
);

ALTER TABLE ONLY inv.plot_revision FORCE ROW LEVEL SECURITY;


--
-- Name: historical_comparison; Type: VIEW; Schema: inv; Owner: -
--

CREATE VIEW inv.historical_comparison WITH (security_invoker='true') AS
 WITH map(historical_metric, result_metric) AS (
         VALUES ('plot_area_ha'::text,'area'::text), ('n_ha'::text,'n_ha'::text)
        )
 SELECT h.campaign_id,
    h.plot_id,
    h.stratum_id,
    h.metric_code AS historical_metric,
    h.value AS historical_value,
    h.source_locator AS historical_locator,
    h.flags AS historical_flags,
    r.run_id,
    r.metric_code AS result_metric,
    r.status AS result_status,
    r.value AS result_value,
    r.reason_code,
    r.method_code,
        CASE
            WHEN ((r.status = 'COMPUTED'::text) AND (h.value IS NOT NULL)) THEN (r.value - h.value)
            ELSE NULL::numeric
        END AS difference
   FROM ((inv.historical_value h
     JOIN map ON ((map.historical_metric = h.metric_code)))
     JOIN inv.computation_result r ON (((r.metric_code = map.result_metric) AND (r.campaign_id = h.campaign_id) AND (NOT (r.species_label_id IS DISTINCT FROM h.species_label_id)) AND (NOT (r.dbh_class_id IS DISTINCT FROM h.dbh_class_id)) AND (NOT (r.stratum_id IS DISTINCT FROM h.stratum_id)) AND (((h.plot_id IS NULL) AND (r.plot_revision_id IS NULL)) OR (EXISTS ( SELECT 1
           FROM inv.plot_revision pr
          WHERE ((pr.id = r.plot_revision_id) AND (pr.plot_id = h.plot_id))))))));


--
-- Name: import_batch; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.import_batch (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    campaign_id uuid NOT NULL,
    source_attachment_id uuid,
    source_sha256 character(64),
    source_description text NOT NULL,
    parser_name text NOT NULL,
    parser_version text NOT NULL,
    imported_by uuid DEFAULT app.decision_author(),
    imported_at timestamp with time zone DEFAULT now() NOT NULL,
    counts jsonb DEFAULT '{}'::jsonb NOT NULL,
    status text DEFAULT 'in_progress'::text NOT NULL,
    committed_at timestamp with time zone,
    CONSTRAINT import_batch_check CHECK (((status = 'committed'::text) = (committed_at IS NOT NULL))),
    CONSTRAINT import_batch_counts_check CHECK ((jsonb_typeof(counts) = 'object'::text)),
    CONSTRAINT import_batch_source_description_check CHECK ((length(btrim(source_description)) > 0)),
    CONSTRAINT import_batch_source_sha256_check CHECK ((source_sha256 ~ '^[0-9a-f]{64}$'::text)),
    CONSTRAINT import_batch_status_check CHECK ((status = ANY (ARRAY['in_progress'::text, 'committed'::text])))
);

ALTER TABLE ONLY inv.import_batch FORCE ROW LEVEL SECURITY;


--
-- Name: import_finding; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.import_finding (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    campaign_id uuid NOT NULL,
    plot_id uuid,
    stratum_id uuid,
    import_batch_id uuid,
    code text NOT NULL,
    severity text NOT NULL,
    message text NOT NULL,
    evidence jsonb DEFAULT '{}'::jsonb NOT NULL,
    source_locator text,
    status text DEFAULT 'open'::text NOT NULL,
    resolution_note text,
    resolved_by uuid,
    resolved_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT import_finding_check CHECK ((num_nonnulls(plot_id, stratum_id) <= 1)),
    CONSTRAINT import_finding_check1 CHECK (((status = 'open'::text) OR ((COALESCE(length(btrim(resolution_note)), 0) > 0) AND (resolved_by IS NOT NULL) AND (resolved_at IS NOT NULL)))),
    CONSTRAINT import_finding_code_check CHECK ((code ~ '^[A-Z][A-Z0-9_]*$'::text)),
    CONSTRAINT import_finding_evidence_check CHECK ((jsonb_typeof(evidence) = 'object'::text)),
    CONSTRAINT import_finding_severity_check CHECK ((severity = ANY (ARRAY['info'::text, 'warning'::text, 'blocking'::text]))),
    CONSTRAINT import_finding_status_check CHECK ((status = ANY (ARRAY['open'::text, 'resolved'::text, 'accepted'::text])))
);

ALTER TABLE ONLY inv.import_finding FORCE ROW LEVEL SECURITY;


--
-- Name: inventory_campaign; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.inventory_campaign (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    code text NOT NULL,
    label text NOT NULL,
    primary_protocol_version_id uuid,
    source_attachment_id uuid,
    observed_from date,
    observed_to date,
    status text DEFAULT 'importing'::text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT inventory_campaign_check CHECK (((observed_to IS NULL) OR (observed_from IS NULL) OR (observed_to >= observed_from))),
    CONSTRAINT inventory_campaign_code_check CHECK ((length(btrim(code)) > 0)),
    CONSTRAINT inventory_campaign_status_check CHECK ((status = ANY (ARRAY['importing'::text, 'imported'::text, 'closed'::text])))
);

ALTER TABLE ONLY inv.inventory_campaign FORCE ROW LEVEL SECURITY;


--
-- Name: plot; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.plot (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    campaign_id uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL
);

ALTER TABLE ONLY inv.plot FORCE ROW LEVEL SECURITY;


--
-- Name: plot_active_revision; Type: VIEW; Schema: inv; Owner: -
--

CREATE VIEW inv.plot_active_revision WITH (security_invoker='true') AS
 SELECT id,
    organization_id,
    property_id,
    campaign_id,
    plot_id,
    revision_no,
    supersedes_revision_id,
    revision_reason,
    import_batch_id,
    stratum_id,
    field_session_id,
    protocol_version_id,
    protocol_basis,
    protocol_basis_evidence,
    field_sheet_number_as_written,
    observed_on,
    date_as_written,
    commune_as_written,
    cadastral_ref_as_written,
    remark_as_written,
    area_entered_ha,
    radius_m_entered,
    slope_pct_entered,
    area_fraction_entered,
    position_status,
    position_source,
    position_method,
    source_attachment_id,
    source_locator,
    created_at,
    geom
   FROM inv.plot_revision r
  WHERE (NOT (EXISTS ( SELECT 1
           FROM inv.plot_revision n
          WHERE (n.supersedes_revision_id = r.id))));


--
-- Name: plot_calculation_decision; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.plot_calculation_decision (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    plot_id uuid NOT NULL,
    decision text NOT NULL,
    reason text NOT NULL,
    basis text DEFAULT 'human_decision'::text NOT NULL,
    decided_by uuid NOT NULL,
    decided_at timestamp with time zone NOT NULL,
    superseded_at timestamp with time zone,
    CONSTRAINT plot_calculation_decision_basis_check CHECK ((basis = 'human_decision'::text)),
    CONSTRAINT plot_calculation_decision_decision_check CHECK ((decision = ANY (ARRAY['exclude'::text, 'include'::text]))),
    CONSTRAINT plot_calculation_decision_reason_check CHECK ((length(btrim(reason)) > 0))
);

ALTER TABLE ONLY inv.plot_calculation_decision FORCE ROW LEVEL SECURITY;


--
-- Name: plot_column; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.plot_column (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    plot_revision_id uuid NOT NULL,
    species_label_id uuid NOT NULL,
    source_locator text NOT NULL,
    CONSTRAINT plot_column_source_locator_check CHECK ((length(btrim(source_locator)) > 0))
);

ALTER TABLE ONLY inv.plot_column FORCE ROW LEVEL SECURITY;


--
-- Name: result_validation; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.result_validation (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    result_id uuid,
    run_id uuid,
    decision text NOT NULL,
    note text NOT NULL,
    basis text DEFAULT 'human_decision'::text NOT NULL,
    decided_by uuid NOT NULL,
    decided_at timestamp with time zone NOT NULL,
    superseded_at timestamp with time zone,
    CONSTRAINT result_validation_basis_check CHECK ((basis = 'human_decision'::text)),
    CONSTRAINT result_validation_check CHECK ((num_nonnulls(result_id, run_id) = 1)),
    CONSTRAINT result_validation_decision_check CHECK ((decision = ANY (ARRAY['validated'::text, 'rejected'::text, 'needs_review'::text]))),
    CONSTRAINT result_validation_note_check CHECK ((length(btrim(note)) > 0))
);

ALTER TABLE ONLY inv.result_validation FORCE ROW LEVEL SECURITY;


--
-- Name: species_label; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.species_label (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    label_as_written text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT species_label_label_as_written_check CHECK ((length(label_as_written) > 0))
);

ALTER TABLE ONLY inv.species_label FORCE ROW LEVEL SECURITY;


--
-- Name: species_label_interpretation; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.species_label_interpretation (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    species_label_id uuid NOT NULL,
    aspect text NOT NULL,
    species_code text,
    stem_state text,
    status text NOT NULL,
    basis text NOT NULL,
    evidence jsonb DEFAULT '{}'::jsonb NOT NULL,
    decided_by uuid,
    decided_at timestamp with time zone,
    decision_note text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    superseded_at timestamp with time zone,
    CONSTRAINT species_label_interpretation_aspect_check CHECK ((aspect = ANY (ARRAY['species'::text, 'stem_state'::text]))),
    CONSTRAINT species_label_interpretation_basis_check CHECK ((basis = ANY (ARRAY['written_on_sheet'::text, 'deduced'::text, 'human_decision'::text]))),
    CONSTRAINT species_label_interpretation_check CHECK (((aspect = 'species'::text) = (species_code IS NOT NULL))),
    CONSTRAINT species_label_interpretation_check1 CHECK (((aspect = 'stem_state'::text) = (stem_state IS NOT NULL))),
    CONSTRAINT species_label_interpretation_check2 CHECK (((status = ANY (ARRAY['confirmed'::text, 'rejected'::text])) = (basis = 'human_decision'::text))),
    CONSTRAINT species_label_interpretation_check3 CHECK (((basis = 'human_decision'::text) = ((decided_by IS NOT NULL) AND (decided_at IS NOT NULL) AND (COALESCE(length(btrim(decision_note)), 0) > 0)))),
    CONSTRAINT species_label_interpretation_evidence_check CHECK ((jsonb_typeof(evidence) = 'object'::text)),
    CONSTRAINT species_label_interpretation_status_check CHECK ((status = ANY (ARRAY['candidate'::text, 'confirmed'::text, 'rejected'::text]))),
    CONSTRAINT species_label_interpretation_stem_state_check CHECK ((stem_state = ANY (ARRAY['live'::text, 'dead_standing'::text])))
);

ALTER TABLE ONLY inv.species_label_interpretation FORCE ROW LEVEL SECURITY;


--
-- Name: stratum; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.stratum (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    campaign_id uuid NOT NULL,
    label_as_written text NOT NULL,
    protocol_version_id uuid,
    source_locator text,
    import_batch_id uuid,
    CONSTRAINT stratum_label_as_written_check CHECK ((length(btrim(label_as_written)) > 0))
);

ALTER TABLE ONLY inv.stratum FORCE ROW LEVEL SECURITY;


--
-- Name: tally; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.tally (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    plot_revision_id uuid NOT NULL,
    species_label_id uuid NOT NULL,
    dbh_class_id uuid NOT NULL,
    stem_count integer NOT NULL,
    source_locator text NOT NULL,
    CONSTRAINT tally_source_locator_check CHECK ((length(btrim(source_locator)) > 0)),
    CONSTRAINT tally_stem_count_check CHECK ((stem_count >= 0))
);

ALTER TABLE ONLY inv.tally FORCE ROW LEVEL SECURITY;


--
-- Name: tree_measurement; Type: TABLE; Schema: inv; Owner: -
--

CREATE TABLE inv.tree_measurement (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    organization_id uuid NOT NULL,
    property_id uuid NOT NULL,
    plot_revision_id uuid NOT NULL,
    species_label_id uuid NOT NULL,
    tree_ref_as_written text,
    dbh_cm numeric(7,2),
    dbh_measure_height_m numeric(4,2),
    total_height_m numeric(6,2),
    state_as_written text,
    quality_as_written text,
    distance_m numeric(8,3),
    azimuth_value numeric(7,3),
    azimuth_unit text,
    extra_variables jsonb DEFAULT '{}'::jsonb NOT NULL,
    source_locator text NOT NULL,
    CONSTRAINT tree_measurement_azimuth_unit_check CHECK ((azimuth_unit = ANY (ARRAY['deg'::text, 'gon'::text]))),
    CONSTRAINT tree_measurement_azimuth_value_check CHECK ((azimuth_value >= (0)::numeric)),
    CONSTRAINT tree_measurement_check CHECK (((azimuth_value IS NULL) = (azimuth_unit IS NULL))),
    CONSTRAINT tree_measurement_check1 CHECK (((azimuth_unit IS NULL) OR ((azimuth_unit = 'deg'::text) AND (azimuth_value < (360)::numeric)) OR ((azimuth_unit = 'gon'::text) AND (azimuth_value < (400)::numeric)))),
    CONSTRAINT tree_measurement_check2 CHECK (((dbh_cm IS NOT NULL) OR (total_height_m IS NOT NULL) OR (state_as_written IS NOT NULL) OR (quality_as_written IS NOT NULL) OR (extra_variables <> '{}'::jsonb))),
    CONSTRAINT tree_measurement_dbh_cm_check CHECK ((dbh_cm > (0)::numeric)),
    CONSTRAINT tree_measurement_dbh_measure_height_m_check CHECK ((dbh_measure_height_m > (0)::numeric)),
    CONSTRAINT tree_measurement_distance_m_check CHECK ((distance_m >= (0)::numeric)),
    CONSTRAINT tree_measurement_extra_variables_check CHECK ((jsonb_typeof(extra_variables) = 'object'::text)),
    CONSTRAINT tree_measurement_source_locator_check CHECK ((length(btrim(source_locator)) > 0)),
    CONSTRAINT tree_measurement_total_height_m_check CHECK ((total_height_m > (0)::numeric))
);

ALTER TABLE ONLY inv.tree_measurement FORCE ROW LEVEL SECURITY;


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
-- Name: dbh_class; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.dbh_class (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    scheme_id uuid NOT NULL,
    label_as_written text NOT NULL,
    sort_order integer NOT NULL,
    CONSTRAINT dbh_class_label_as_written_check CHECK ((length(btrim(label_as_written)) > 0))
);

ALTER TABLE ONLY ref.dbh_class FORCE ROW LEVEL SECURITY;


--
-- Name: dbh_class_convention; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.dbh_class_convention (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    scheme_id uuid NOT NULL,
    code text NOT NULL,
    version integer NOT NULL,
    representative_rule text NOT NULL,
    rule_description text NOT NULL,
    dbh_measure_height_m numeric(4,2),
    validated_by uuid,
    validated_at timestamp with time zone,
    validation_note text,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    source_ref jsonb,
    content_hash character(64),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    created_by uuid DEFAULT app.decision_author(),
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    CONSTRAINT dbh_class_convention_check CHECK (((validated_by IS NULL) = (validated_at IS NULL))),
    CONSTRAINT dbh_class_convention_dbh_measure_height_m_check CHECK ((dbh_measure_height_m > (0)::numeric)),
    CONSTRAINT dbh_class_convention_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT dbh_class_convention_representative_rule_check CHECK ((representative_rule = ANY (ARRAY['class_midpoint'::text, 'declared_per_class'::text, 'other'::text]))),
    CONSTRAINT dbh_class_convention_rule_description_check CHECK ((length(btrim(rule_description)) > 0)),
    CONSTRAINT dbh_class_convention_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT dbh_class_convention_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT dbh_class_convention_source_ref_check CHECK (((source_ref IS NULL) OR ((jsonb_typeof(source_ref) = 'object'::text) AND (source_ref ? 'kind'::text) AND (source_ref ? 'ref'::text)))),
    CONSTRAINT dbh_class_convention_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT dbh_class_convention_version_check CHECK ((version > 0))
);

ALTER TABLE ONLY ref.dbh_class_convention FORCE ROW LEVEL SECURITY;


--
-- Name: dbh_class_convention_value; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.dbh_class_convention_value (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    convention_id uuid NOT NULL,
    dbh_class_id uuid NOT NULL,
    min_cm numeric(7,2) NOT NULL,
    max_cm numeric(7,2),
    representative_dbh_cm numeric(7,2) NOT NULL,
    CONSTRAINT dbh_class_convention_value_check CHECK (((max_cm IS NULL) OR (max_cm > min_cm))),
    CONSTRAINT dbh_class_convention_value_check1 CHECK (((representative_dbh_cm >= min_cm) AND ((max_cm IS NULL) OR (representative_dbh_cm < max_cm)))),
    CONSTRAINT dbh_class_convention_value_min_cm_check CHECK ((min_cm >= (0)::numeric)),
    CONSTRAINT dbh_class_convention_value_representative_dbh_cm_check CHECK ((representative_dbh_cm > (0)::numeric))
);

ALTER TABLE ONLY ref.dbh_class_convention_value FORCE ROW LEVEL SECURITY;


--
-- Name: dbh_class_scheme; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.dbh_class_scheme (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    version integer NOT NULL,
    label text NOT NULL,
    description text,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    source_ref jsonb,
    content_hash character(64),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    created_by uuid DEFAULT app.decision_author(),
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    CONSTRAINT dbh_class_scheme_code_check CHECK ((length(btrim(code)) > 0)),
    CONSTRAINT dbh_class_scheme_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT dbh_class_scheme_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT dbh_class_scheme_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT dbh_class_scheme_source_ref_check CHECK (((source_ref IS NULL) OR ((jsonb_typeof(source_ref) = 'object'::text) AND (source_ref ? 'kind'::text) AND (source_ref ? 'ref'::text)))),
    CONSTRAINT dbh_class_scheme_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT dbh_class_scheme_version_check CHECK ((version > 0))
);

ALTER TABLE ONLY ref.dbh_class_scheme FORCE ROW LEVEL SECURITY;


--
-- Name: estimator_definition; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.estimator_definition (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    version integer NOT NULL,
    label text NOT NULL,
    definition jsonb NOT NULL,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    source_ref jsonb,
    content_hash character(64),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    created_by uuid DEFAULT app.decision_author(),
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    CONSTRAINT estimator_definition_definition_check CHECK (((jsonb_typeof(definition) = 'object'::text) AND (definition ? 'kind'::text))),
    CONSTRAINT estimator_definition_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT estimator_definition_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT estimator_definition_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT estimator_definition_source_ref_check CHECK (((source_ref IS NULL) OR ((jsonb_typeof(source_ref) = 'object'::text) AND (source_ref ? 'kind'::text) AND (source_ref ? 'ref'::text)))),
    CONSTRAINT estimator_definition_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT estimator_definition_version_check CHECK ((version > 0))
);

ALTER TABLE ONLY ref.estimator_definition FORCE ROW LEVEL SECURITY;


--
-- Name: hdom_definition; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.hdom_definition (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    version integer NOT NULL,
    label text NOT NULL,
    rule jsonb NOT NULL,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    source_ref jsonb,
    content_hash character(64),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    created_by uuid DEFAULT app.decision_author(),
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    CONSTRAINT hdom_definition_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT hdom_definition_rule_check CHECK (((jsonb_typeof(rule) = 'object'::text) AND (rule ? 'kind'::text))),
    CONSTRAINT hdom_definition_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT hdom_definition_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT hdom_definition_source_ref_check CHECK (((source_ref IS NULL) OR ((jsonb_typeof(source_ref) = 'object'::text) AND (source_ref ? 'kind'::text) AND (source_ref ? 'ref'::text)))),
    CONSTRAINT hdom_definition_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT hdom_definition_version_check CHECK ((version > 0))
);

ALTER TABLE ONLY ref.hdom_definition FORCE ROW LEVEL SECURITY;


--
-- Name: inventory_protocol; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.inventory_protocol (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    label text NOT NULL,
    description text,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    source_ref jsonb,
    content_hash character(64),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    created_by uuid DEFAULT app.decision_author(),
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    CONSTRAINT inventory_protocol_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT inventory_protocol_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT inventory_protocol_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT inventory_protocol_source_ref_check CHECK (((source_ref IS NULL) OR ((jsonb_typeof(source_ref) = 'object'::text) AND (source_ref ? 'kind'::text) AND (source_ref ? 'ref'::text)))),
    CONSTRAINT inventory_protocol_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT inventory_protocol_version_check CHECK ((version = 1))
);

ALTER TABLE ONLY ref.inventory_protocol FORCE ROW LEVEL SECURITY;


--
-- Name: inventory_protocol_version; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.inventory_protocol_version (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    protocol_id uuid NOT NULL,
    code text NOT NULL,
    version integer NOT NULL,
    documentation_status text NOT NULL,
    measurement_mode text NOT NULL,
    sampling_method text NOT NULL,
    plot_design jsonb,
    dbh_class_scheme_id uuid,
    height_measurement text NOT NULL,
    slope_correction text NOT NULL,
    area_fraction_semantics text NOT NULL,
    tree_variables jsonb DEFAULT '[]'::jsonb NOT NULL,
    historical_estimator_id uuid,
    hdom_definition_id uuid,
    description text,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    source_ref jsonb,
    content_hash character(64),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    created_by uuid DEFAULT app.decision_author(),
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    CONSTRAINT inventory_protocol_version_area_fraction_semantics_check CHECK ((area_fraction_semantics = ANY (ARRAY['retained_fraction'::text, 'lost_fraction'::text, 'not_applicable'::text, 'unknown'::text]))),
    CONSTRAINT inventory_protocol_version_check1 CHECK (((measurement_mode <> ALL (ARRAY['class_tally'::text, 'mixed'::text])) OR (dbh_class_scheme_id IS NOT NULL))),
    CONSTRAINT inventory_protocol_version_documentation_status_check CHECK ((documentation_status = ANY (ARRAY['documented'::text, 'inferred'::text, 'unknown'::text]))),
    CONSTRAINT inventory_protocol_version_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT inventory_protocol_version_height_measurement_check CHECK ((height_measurement = ANY (ARRAY['none'::text, 'all_trees'::text, 'sample'::text, 'designated_trees'::text, 'unknown'::text]))),
    CONSTRAINT inventory_protocol_version_measurement_mode_check CHECK ((measurement_mode = ANY (ARRAY['class_tally'::text, 'individual_tree'::text, 'typological'::text, 'mixed'::text]))),
    CONSTRAINT inventory_protocol_version_plot_design_check CHECK (((plot_design IS NULL) OR (jsonb_typeof(plot_design) = 'object'::text))),
    CONSTRAINT inventory_protocol_version_sampling_method_check CHECK ((sampling_method = ANY (ARRAY['full_census'::text, 'fixed_area_plot'::text, 'concentric_plot'::text, 'relascope'::text, 'typological'::text, 'custom'::text, 'unknown'::text]))),
    CONSTRAINT inventory_protocol_version_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT inventory_protocol_version_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT inventory_protocol_version_slope_correction_check CHECK ((slope_correction = ANY (ARRAY['none'::text, 'horizontal_distances_measured'::text, 'projected_area_cosine'::text, 'excel_radius_plus_slope_pct'::text, 'unknown'::text]))),
    CONSTRAINT inventory_protocol_version_source_ref_check CHECK (((source_ref IS NULL) OR ((jsonb_typeof(source_ref) = 'object'::text) AND (source_ref ? 'kind'::text) AND (source_ref ? 'ref'::text)))),
    CONSTRAINT inventory_protocol_version_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT inventory_protocol_version_tree_variables_check CHECK ((jsonb_typeof(tree_variables) = 'array'::text)),
    CONSTRAINT inventory_protocol_version_version_check CHECK ((version > 0))
);

ALTER TABLE ONLY ref.inventory_protocol_version FORCE ROW LEVEL SECURITY;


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
-- Name: protocol_version_decision; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.protocol_version_decision (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    protocol_version_id uuid NOT NULL,
    aspect text NOT NULL,
    value text NOT NULL,
    note text NOT NULL,
    decided_by uuid DEFAULT app.decision_author() NOT NULL,
    decided_at timestamp with time zone DEFAULT now() NOT NULL,
    basis text DEFAULT 'human_decision'::text NOT NULL,
    evidence jsonb,
    CONSTRAINT protocol_version_decision_aspect_check CHECK ((aspect = ANY (ARRAY['empty_cell_semantics'::text, 'slope_correction'::text, 'area_fraction_semantics'::text, 'plot_total_semantics'::text, 'other'::text]))),
    CONSTRAINT protocol_version_decision_basis_check CHECK ((basis = ANY (ARRAY['human_decision'::text, 'inferred_from_source'::text]))),
    CONSTRAINT protocol_version_decision_check CHECK (((aspect <> 'empty_cell_semantics'::text) OR (value = ANY (ARRAY['zero'::text, 'unknown'::text])))),
    CONSTRAINT protocol_version_decision_evidence_check CHECK (((evidence IS NULL) OR (jsonb_typeof(evidence) = 'object'::text))),
    CONSTRAINT protocol_version_decision_evidence_iff_inferred CHECK (((basis = 'inferred_from_source'::text) = (evidence IS NOT NULL))),
    CONSTRAINT protocol_version_decision_inferred_aspect CHECK (((basis <> 'inferred_from_source'::text) OR (aspect = 'plot_total_semantics'::text))),
    CONSTRAINT protocol_version_decision_inferred_evidence CHECK (((basis <> 'inferred_from_source'::text) OR ((evidence ? 'source_sha256'::text) AND (evidence ? 'matches'::text) AND (evidence ? 'mismatches'::text) AND (jsonb_typeof((evidence -> 'matches'::text)) = 'number'::text) AND (jsonb_typeof((evidence -> 'mismatches'::text)) = 'number'::text) AND (((evidence ->> 'matches'::text))::numeric > (0)::numeric) AND (((evidence ->> 'mismatches'::text))::numeric = (0)::numeric)))),
    CONSTRAINT protocol_version_decision_note_check CHECK ((length(btrim(note)) > 0)),
    CONSTRAINT protocol_version_decision_plot_total_value CHECK (((aspect <> 'plot_total_semantics'::text) OR (value = ANY (ARRAY['sum_of_printed_columns'::text, 'unknown'::text])))),
    CONSTRAINT protocol_version_decision_value_check CHECK ((length(btrim(value)) > 0))
);

ALTER TABLE ONLY ref.protocol_version_decision FORCE ROW LEVEL SECURITY;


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
-- Name: species_group; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.species_group (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    version integer NOT NULL,
    label text NOT NULL,
    definition text NOT NULL,
    source_ref jsonb,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    review_status text DEFAULT 'candidate'::text NOT NULL,
    content_hash character(64),
    transcribed_by uuid,
    transcribed_at timestamp with time zone,
    checked_by uuid,
    checked_at timestamp with time zone,
    validated_by uuid,
    validated_at timestamp with time zone,
    review_policy_applied integer,
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    promoted_from_id uuid,
    CONSTRAINT ref_species_group_active_reviewed CHECK (((status = 'DRAFT'::text) OR (review_status = ANY (ARRAY['validated'::text, 'checked'::text, 'decided'::text])))),
    CONSTRAINT ref_species_group_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT ref_species_group_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT ref_species_group_two_people CHECK ((((checked_by IS NULL) OR (checked_by <> transcribed_by)) AND ((validated_by IS NULL) OR (validated_by <> transcribed_by)))),
    CONSTRAINT species_group_code_check CHECK ((code ~ '^[a-z][a-z0-9_]*$'::text)),
    CONSTRAINT species_group_definition_check CHECK ((length(btrim(definition)) > 0)),
    CONSTRAINT species_group_label_check CHECK ((length(btrim(label)) > 0)),
    CONSTRAINT species_group_review_policy_applied_check CHECK ((review_policy_applied = ANY (ARRAY[2, 3]))),
    CONSTRAINT species_group_review_status_check CHECK ((review_status = ANY (ARRAY['candidate'::text, 'transcribed'::text, 'checked'::text, 'validated'::text, 'ambiguous'::text, 'rejected'::text, 'decided'::text]))),
    CONSTRAINT species_group_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT species_group_source_ref_check CHECK (((source_ref IS NULL) OR ((jsonb_typeof(source_ref) = 'object'::text) AND (source_ref ? 'kind'::text) AND (source_ref ? 'ref'::text)))),
    CONSTRAINT species_group_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT species_group_version_check CHECK ((version > 0))
);

ALTER TABLE ONLY ref.species_group FORCE ROW LEVEL SECURITY;


--
-- Name: species_group_member; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.species_group_member (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    group_id uuid NOT NULL,
    species_code text NOT NULL
);

ALTER TABLE ONLY ref.species_group_member FORCE ROW LEVEL SECURITY;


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
-- Name: territory; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.territory (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    kind text NOT NULL,
    code text NOT NULL,
    name text NOT NULL,
    validity daterange DEFAULT daterange(NULL::date, NULL::date) NOT NULL,
    source_label text NOT NULL,
    source_ref jsonb NOT NULL,
    CONSTRAINT territory_code_check CHECK ((length(btrim(code)) > 0)),
    CONSTRAINT territory_code_format CHECK (
CASE kind
    WHEN 'department'::text THEN (code ~ '^([0-9]{2}|2[AB]|97[0-9])$'::text)
    WHEN 'region'::text THEN (code ~ '^[0-9]{2}$'::text)
    WHEN 'commune'::text THEN (code ~ '^[0-9][0-9AB][0-9]{3}$'::text)
    ELSE true
END),
    CONSTRAINT territory_kind_check CHECK ((kind = ANY (ARRAY['country'::text, 'region'::text, 'department'::text, 'sylvoecoregion'::text, 'commune'::text]))),
    CONSTRAINT territory_name_check CHECK ((length(btrim(name)) > 0)),
    CONSTRAINT territory_source_label_check CHECK ((length(btrim(source_label)) > 0)),
    CONSTRAINT territory_source_ref_check CHECK (((jsonb_typeof(source_ref) = 'object'::text) AND (source_ref ? 'kind'::text) AND (source_ref ? 'ref'::text)))
);


--
-- Name: territory_relation; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.territory_relation (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    subject_id uuid NOT NULL,
    object_id uuid NOT NULL,
    relation text NOT NULL,
    validity daterange DEFAULT daterange(NULL::date, NULL::date) NOT NULL,
    source_label text NOT NULL,
    source_ref jsonb NOT NULL,
    CONSTRAINT territory_relation_distinct CHECK ((subject_id <> object_id)),
    CONSTRAINT territory_relation_relation_check CHECK ((relation = ANY (ARRAY['within'::text, 'intersects'::text, 'equals'::text]))),
    CONSTRAINT territory_relation_source_label_check CHECK ((length(btrim(source_label)) > 0)),
    CONSTRAINT territory_relation_source_ref_check CHECK (((jsonb_typeof(source_ref) = 'object'::text) AND (source_ref ? 'kind'::text) AND (source_ref ? 'ref'::text)))
);


--
-- Name: typology; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.typology (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    version integer NOT NULL,
    label text NOT NULL,
    description text,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    source_ref jsonb,
    content_hash character(64),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    created_by uuid DEFAULT app.decision_author(),
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    CONSTRAINT typology_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT typology_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT typology_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT typology_source_ref_check CHECK (((source_ref IS NULL) OR ((jsonb_typeof(source_ref) = 'object'::text) AND (source_ref ? 'kind'::text) AND (source_ref ? 'ref'::text)))),
    CONSTRAINT typology_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT typology_version_check CHECK ((version > 0))
);

ALTER TABLE ONLY ref.typology FORCE ROW LEVEL SECURITY;


--
-- Name: typology_type; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.typology_type (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    typology_id uuid NOT NULL,
    code text NOT NULL,
    label text NOT NULL,
    definition jsonb DEFAULT '{}'::jsonb NOT NULL,
    CONSTRAINT typology_type_definition_check CHECK ((jsonb_typeof(definition) = 'object'::text))
);

ALTER TABLE ONLY ref.typology_type FORCE ROW LEVEL SECURITY;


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
-- Name: volume_tariff; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.volume_tariff (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    code text NOT NULL,
    version integer DEFAULT 1 NOT NULL,
    label text NOT NULL,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    source_ref jsonb,
    content_hash character(64),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    created_by uuid DEFAULT app.decision_author(),
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    CONSTRAINT volume_tariff_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT volume_tariff_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT volume_tariff_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT volume_tariff_source_ref_check CHECK (((source_ref IS NULL) OR ((jsonb_typeof(source_ref) = 'object'::text) AND (source_ref ? 'kind'::text) AND (source_ref ? 'ref'::text)))),
    CONSTRAINT volume_tariff_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT volume_tariff_version_check CHECK ((version = 1))
);

ALTER TABLE ONLY ref.volume_tariff FORCE ROW LEVEL SECURITY;


--
-- Name: volume_tariff_version; Type: TABLE; Schema: ref; Owner: -
--

CREATE TABLE ref.volume_tariff_version (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    tariff_id uuid NOT NULL,
    code text NOT NULL,
    version integer NOT NULL,
    required_inputs jsonb NOT NULL,
    formula jsonb NOT NULL,
    output_unit text NOT NULL,
    volume_kind text NOT NULL,
    validity_domain jsonb NOT NULL,
    species_scope text[] NOT NULL,
    geographic_scope jsonb NOT NULL,
    tests jsonb DEFAULT '[]'::jsonb NOT NULL,
    organization_id uuid,
    scope text NOT NULL,
    status text DEFAULT 'DRAFT'::text NOT NULL,
    source_ref jsonb,
    content_hash character(64),
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    created_by uuid DEFAULT app.decision_author(),
    activated_at timestamp with time zone,
    archived_at timestamp with time zone,
    CONSTRAINT volume_tariff_version_active_tested CHECK (((status <> 'ACTIVE'::text) OR (jsonb_array_length(tests) > 0))),
    CONSTRAINT volume_tariff_version_formula_check CHECK ((jsonb_typeof(formula) = 'object'::text)),
    CONSTRAINT volume_tariff_version_geographic_scope_check CHECK ((jsonb_typeof(geographic_scope) = 'object'::text)),
    CONSTRAINT volume_tariff_version_hash_when_active CHECK (((status = 'DRAFT'::text) = (content_hash IS NULL))),
    CONSTRAINT volume_tariff_version_required_inputs_check CHECK (((jsonb_typeof(required_inputs) = 'array'::text) AND (jsonb_array_length(required_inputs) > 0))),
    CONSTRAINT volume_tariff_version_scope_check CHECK ((scope = ANY (ARRAY['platform'::text, 'organization'::text]))),
    CONSTRAINT volume_tariff_version_scope_org CHECK (((scope = 'platform'::text) = (organization_id IS NULL))),
    CONSTRAINT volume_tariff_version_source_ref_check CHECK (((source_ref IS NULL) OR ((jsonb_typeof(source_ref) = 'object'::text) AND (source_ref ? 'kind'::text) AND (source_ref ? 'ref'::text)))),
    CONSTRAINT volume_tariff_version_species_scope_check CHECK ((cardinality(species_scope) > 0)),
    CONSTRAINT volume_tariff_version_status_check CHECK ((status = ANY (ARRAY['DRAFT'::text, 'ACTIVE'::text, 'ARCHIVED'::text]))),
    CONSTRAINT volume_tariff_version_tests_check CHECK ((jsonb_typeof(tests) = 'array'::text)),
    CONSTRAINT volume_tariff_version_validity_domain_check CHECK ((jsonb_typeof(validity_domain) = 'object'::text)),
    CONSTRAINT volume_tariff_version_version_check CHECK ((version > 0))
);

ALTER TABLE ONLY ref.volume_tariff_version FORCE ROW LEVEL SECURITY;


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
-- Name: declared_stand_description declared_stand_description_id_property_id_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.declared_stand_description
    ADD CONSTRAINT declared_stand_description_id_property_id_key UNIQUE (id, property_id);


--
-- Name: declared_stand_description declared_stand_description_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.declared_stand_description
    ADD CONSTRAINT declared_stand_description_pkey PRIMARY KEY (id);


--
-- Name: declared_stand_description declared_stand_description_property_id_source_attachment_id_key; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.declared_stand_description
    ADD CONSTRAINT declared_stand_description_property_id_source_attachment_id_key UNIQUE (property_id, source_attachment_id, type_code_as_written);


--
-- Name: declared_stand_value declared_stand_value_pkey; Type: CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.declared_stand_value
    ADD CONSTRAINT declared_stand_value_pkey PRIMARY KEY (id);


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
-- Name: citation citation_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.citation
    ADD CONSTRAINT citation_pkey PRIMARY KEY (id);


--
-- Name: conformity_conflict conformity_conflict_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.conformity_conflict
    ADD CONSTRAINT conformity_conflict_pkey PRIMARY KEY (id);


--
-- Name: conformity_conflict conformity_conflict_relation_id_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.conformity_conflict
    ADD CONSTRAINT conformity_conflict_relation_id_key UNIQUE (relation_id);


--
-- Name: document_link document_link_from_document_id_to_document_id_link_kind_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.document_link
    ADD CONSTRAINT document_link_from_document_id_to_document_id_link_kind_key UNIQUE (from_document_id, to_document_id, link_kind);


--
-- Name: document_link document_link_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.document_link
    ADD CONSTRAINT document_link_pkey PRIMARY KEY (id);


--
-- Name: document_territory document_territory_document_id_territory_id_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.document_territory
    ADD CONSTRAINT document_territory_document_id_territory_id_key UNIQUE (document_id, territory_id);


--
-- Name: document_territory document_territory_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.document_territory
    ADD CONSTRAINT document_territory_pkey PRIMARY KEY (id);


--
-- Name: manager_decision manager_decision_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.manager_decision
    ADD CONSTRAINT manager_decision_pkey PRIMARY KEY (id);


--
-- Name: manager_decision manager_decision_rule_version_id_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.manager_decision
    ADD CONSTRAINT manager_decision_rule_version_id_key UNIQUE (rule_version_id);


--
-- Name: promotion promotion_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.promotion
    ADD CONSTRAINT promotion_pkey PRIMARY KEY (id);


--
-- Name: promotion promotion_source_kind_source_id_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.promotion
    ADD CONSTRAINT promotion_source_kind_source_id_key UNIQUE (source_kind, source_id);


--
-- Name: promotion promotion_target_id_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.promotion
    ADD CONSTRAINT promotion_target_id_key UNIQUE (target_id);


--
-- Name: review_event review_event_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.review_event
    ADD CONSTRAINT review_event_pkey PRIMARY KEY (id);


--
-- Name: review_policy review_policy_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.review_policy
    ADD CONSTRAINT review_policy_pkey PRIMARY KEY (id);


--
-- Name: reviewed_kind reviewed_kind_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.reviewed_kind
    ADD CONSTRAINT reviewed_kind_pkey PRIMARY KEY (kind);


--
-- Name: reviewer_grant reviewer_grant_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.reviewer_grant
    ADD CONSTRAINT reviewer_grant_pkey PRIMARY KEY (id);


--
-- Name: rule_citation rule_citation_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_citation
    ADD CONSTRAINT rule_citation_pkey PRIMARY KEY (id);


--
-- Name: rule_citation rule_citation_rule_version_id_citation_id_role_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_citation
    ADD CONSTRAINT rule_citation_rule_version_id_citation_id_role_key UNIQUE (rule_version_id, citation_id, role);


--
-- Name: rule_parameter rule_parameter_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_parameter
    ADD CONSTRAINT rule_parameter_pkey PRIMARY KEY (id);


--
-- Name: rule_parameter rule_parameter_rule_version_id_name_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_parameter
    ADD CONSTRAINT rule_parameter_rule_version_id_name_key UNIQUE (rule_version_id, name);


--
-- Name: rule rule_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule
    ADD CONSTRAINT rule_pkey PRIMARY KEY (id);


--
-- Name: rule_relation rule_relation_from_version_id_to_version_id_relation_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_relation
    ADD CONSTRAINT rule_relation_from_version_id_to_version_id_relation_key UNIQUE (from_version_id, to_version_id, relation);


--
-- Name: rule_relation rule_relation_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_relation
    ADD CONSTRAINT rule_relation_pkey PRIMARY KEY (id);


--
-- Name: rule_species_group rule_species_group_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_species_group
    ADD CONSTRAINT rule_species_group_pkey PRIMARY KEY (id);


--
-- Name: rule_species_group rule_species_group_rule_version_id_species_group_id_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_species_group
    ADD CONSTRAINT rule_species_group_rule_version_id_species_group_id_key UNIQUE (rule_version_id, species_group_id);


--
-- Name: rule_species rule_species_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_species
    ADD CONSTRAINT rule_species_pkey PRIMARY KEY (id);


--
-- Name: rule_species rule_species_rule_version_id_species_code_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_species
    ADD CONSTRAINT rule_species_rule_version_id_species_code_key UNIQUE (rule_version_id, species_code);


--
-- Name: rule_stage rule_stage_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_stage
    ADD CONSTRAINT rule_stage_pkey PRIMARY KEY (id);


--
-- Name: rule_stage rule_stage_rule_version_id_term_id_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_stage
    ADD CONSTRAINT rule_stage_rule_version_id_term_id_key UNIQUE (rule_version_id, term_id);


--
-- Name: rule_station rule_station_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_station
    ADD CONSTRAINT rule_station_pkey PRIMARY KEY (id);


--
-- Name: rule_station rule_station_rule_version_id_term_id_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_station
    ADD CONSTRAINT rule_station_rule_version_id_term_id_key UNIQUE (rule_version_id, term_id);


--
-- Name: rule_territory rule_territory_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_territory
    ADD CONSTRAINT rule_territory_pkey PRIMARY KEY (id);


--
-- Name: rule_territory rule_territory_rule_version_id_clause_no_territory_id_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_territory
    ADD CONSTRAINT rule_territory_rule_version_id_clause_no_territory_id_key UNIQUE (rule_version_id, clause_no, territory_id);


--
-- Name: rule_version rule_version_no_overlap; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_version
    ADD CONSTRAINT rule_version_no_overlap EXCLUDE USING gist (rule_id WITH =, effective WITH &&) WHERE ((status = 'ACTIVE'::text));


--
-- Name: rule_version rule_version_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_version
    ADD CONSTRAINT rule_version_pkey PRIMARY KEY (id);


--
-- Name: rule_version rule_version_rule_id_version_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_version
    ADD CONSTRAINT rule_version_rule_id_version_key UNIQUE (rule_id, version);


--
-- Name: source_document source_document_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.source_document
    ADD CONSTRAINT source_document_pkey PRIMARY KEY (id);


--
-- Name: species_group_citation species_group_citation_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.species_group_citation
    ADD CONSTRAINT species_group_citation_pkey PRIMARY KEY (id);


--
-- Name: species_group_citation species_group_citation_species_group_id_citation_id_key; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.species_group_citation
    ADD CONSTRAINT species_group_citation_species_group_id_citation_id_key UNIQUE (species_group_id, citation_id);


--
-- Name: term term_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.term
    ADD CONSTRAINT term_pkey PRIMARY KEY (id);


--
-- Name: variable variable_pkey; Type: CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.variable
    ADD CONSTRAINT variable_pkey PRIMARY KEY (id);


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
-- Name: assignment_group assignment_group_id_property_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.assignment_group
    ADD CONSTRAINT assignment_group_id_property_id_key UNIQUE (id, property_id);


--
-- Name: assignment_group assignment_group_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.assignment_group
    ADD CONSTRAINT assignment_group_pkey PRIMARY KEY (id);


--
-- Name: assignment_target assignment_target_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.assignment_target
    ADD CONSTRAINT assignment_target_pkey PRIMARY KEY (id);


--
-- Name: computation_result computation_result_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_result
    ADD CONSTRAINT computation_result_pkey PRIMARY KEY (id);


--
-- Name: computation_run computation_run_id_campaign_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_run
    ADD CONSTRAINT computation_run_id_campaign_id_key UNIQUE (id, campaign_id);


--
-- Name: computation_run computation_run_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_run
    ADD CONSTRAINT computation_run_pkey PRIMARY KEY (id);


--
-- Name: field_session field_session_id_campaign_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.field_session
    ADD CONSTRAINT field_session_id_campaign_id_key UNIQUE (id, campaign_id);


--
-- Name: field_session field_session_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.field_session
    ADD CONSTRAINT field_session_pkey PRIMARY KEY (id);


--
-- Name: historical_value historical_value_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.historical_value
    ADD CONSTRAINT historical_value_pkey PRIMARY KEY (id);


--
-- Name: import_batch import_batch_id_campaign_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.import_batch
    ADD CONSTRAINT import_batch_id_campaign_id_key UNIQUE (id, campaign_id);


--
-- Name: import_batch import_batch_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.import_batch
    ADD CONSTRAINT import_batch_pkey PRIMARY KEY (id);


--
-- Name: import_finding import_finding_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.import_finding
    ADD CONSTRAINT import_finding_pkey PRIMARY KEY (id);


--
-- Name: inventory_campaign inventory_campaign_id_property_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.inventory_campaign
    ADD CONSTRAINT inventory_campaign_id_property_id_key UNIQUE (id, property_id);


--
-- Name: inventory_campaign inventory_campaign_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.inventory_campaign
    ADD CONSTRAINT inventory_campaign_pkey PRIMARY KEY (id);


--
-- Name: inventory_campaign inventory_campaign_property_id_code_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.inventory_campaign
    ADD CONSTRAINT inventory_campaign_property_id_code_key UNIQUE (property_id, code);


--
-- Name: plot_calculation_decision plot_calculation_decision_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_calculation_decision
    ADD CONSTRAINT plot_calculation_decision_pkey PRIMARY KEY (id);


--
-- Name: plot_column plot_column_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_column
    ADD CONSTRAINT plot_column_pkey PRIMARY KEY (id);


--
-- Name: plot_column plot_column_plot_revision_id_species_label_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_column
    ADD CONSTRAINT plot_column_plot_revision_id_species_label_id_key UNIQUE (plot_revision_id, species_label_id);


--
-- Name: plot plot_id_campaign_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot
    ADD CONSTRAINT plot_id_campaign_id_key UNIQUE (id, campaign_id);


--
-- Name: plot plot_id_property_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot
    ADD CONSTRAINT plot_id_property_id_key UNIQUE (id, property_id);


--
-- Name: plot plot_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot
    ADD CONSTRAINT plot_pkey PRIMARY KEY (id);


--
-- Name: plot_revision plot_revision_id_campaign_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_revision
    ADD CONSTRAINT plot_revision_id_campaign_id_key UNIQUE (id, campaign_id);


--
-- Name: plot_revision plot_revision_id_property_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_revision
    ADD CONSTRAINT plot_revision_id_property_id_key UNIQUE (id, property_id);


--
-- Name: plot_revision plot_revision_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_revision
    ADD CONSTRAINT plot_revision_pkey PRIMARY KEY (id);


--
-- Name: plot_revision plot_revision_plot_id_revision_no_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_revision
    ADD CONSTRAINT plot_revision_plot_id_revision_no_key UNIQUE (plot_id, revision_no);


--
-- Name: plot_revision plot_revision_supersedes_revision_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_revision
    ADD CONSTRAINT plot_revision_supersedes_revision_id_key UNIQUE (supersedes_revision_id);


--
-- Name: result_validation result_validation_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.result_validation
    ADD CONSTRAINT result_validation_pkey PRIMARY KEY (id);


--
-- Name: species_label species_label_id_organization_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.species_label
    ADD CONSTRAINT species_label_id_organization_id_key UNIQUE (id, organization_id);


--
-- Name: species_label_interpretation species_label_interpretation_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.species_label_interpretation
    ADD CONSTRAINT species_label_interpretation_pkey PRIMARY KEY (id);


--
-- Name: species_label species_label_organization_id_label_as_written_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.species_label
    ADD CONSTRAINT species_label_organization_id_label_as_written_key UNIQUE (organization_id, label_as_written);


--
-- Name: species_label species_label_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.species_label
    ADD CONSTRAINT species_label_pkey PRIMARY KEY (id);


--
-- Name: stratum stratum_campaign_id_label_as_written_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.stratum
    ADD CONSTRAINT stratum_campaign_id_label_as_written_key UNIQUE (campaign_id, label_as_written);


--
-- Name: stratum stratum_id_campaign_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.stratum
    ADD CONSTRAINT stratum_id_campaign_id_key UNIQUE (id, campaign_id);


--
-- Name: stratum stratum_id_property_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.stratum
    ADD CONSTRAINT stratum_id_property_id_key UNIQUE (id, property_id);


--
-- Name: stratum stratum_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.stratum
    ADD CONSTRAINT stratum_pkey PRIMARY KEY (id);


--
-- Name: tally tally_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.tally
    ADD CONSTRAINT tally_pkey PRIMARY KEY (id);


--
-- Name: tally tally_plot_revision_id_species_label_id_dbh_class_id_key; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.tally
    ADD CONSTRAINT tally_plot_revision_id_species_label_id_dbh_class_id_key UNIQUE (plot_revision_id, species_label_id, dbh_class_id);


--
-- Name: tree_measurement tree_measurement_pkey; Type: CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.tree_measurement
    ADD CONSTRAINT tree_measurement_pkey PRIMARY KEY (id);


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
-- Name: dbh_class_convention dbh_class_convention_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class_convention
    ADD CONSTRAINT dbh_class_convention_pkey PRIMARY KEY (id);


--
-- Name: dbh_class_convention_value dbh_class_convention_value_convention_id_dbh_class_id_key; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class_convention_value
    ADD CONSTRAINT dbh_class_convention_value_convention_id_dbh_class_id_key UNIQUE (convention_id, dbh_class_id);


--
-- Name: dbh_class_convention_value dbh_class_convention_value_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class_convention_value
    ADD CONSTRAINT dbh_class_convention_value_pkey PRIMARY KEY (id);


--
-- Name: dbh_class dbh_class_id_scheme_id_key; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class
    ADD CONSTRAINT dbh_class_id_scheme_id_key UNIQUE (id, scheme_id);


--
-- Name: dbh_class dbh_class_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class
    ADD CONSTRAINT dbh_class_pkey PRIMARY KEY (id);


--
-- Name: dbh_class dbh_class_scheme_id_label_as_written_key; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class
    ADD CONSTRAINT dbh_class_scheme_id_label_as_written_key UNIQUE (scheme_id, label_as_written);


--
-- Name: dbh_class dbh_class_scheme_id_sort_order_key; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class
    ADD CONSTRAINT dbh_class_scheme_id_sort_order_key UNIQUE (scheme_id, sort_order);


--
-- Name: dbh_class_scheme dbh_class_scheme_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class_scheme
    ADD CONSTRAINT dbh_class_scheme_pkey PRIMARY KEY (id);


--
-- Name: estimator_definition estimator_definition_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.estimator_definition
    ADD CONSTRAINT estimator_definition_pkey PRIMARY KEY (id);


--
-- Name: hdom_definition hdom_definition_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.hdom_definition
    ADD CONSTRAINT hdom_definition_pkey PRIMARY KEY (id);


--
-- Name: inventory_protocol inventory_protocol_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.inventory_protocol
    ADD CONSTRAINT inventory_protocol_pkey PRIMARY KEY (id);


--
-- Name: inventory_protocol_version inventory_protocol_version_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.inventory_protocol_version
    ADD CONSTRAINT inventory_protocol_version_pkey PRIMARY KEY (id);


--
-- Name: metric metric_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.metric
    ADD CONSTRAINT metric_pkey PRIMARY KEY (code);


--
-- Name: protocol_version_decision protocol_version_decision_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.protocol_version_decision
    ADD CONSTRAINT protocol_version_decision_pkey PRIMARY KEY (id);


--
-- Name: protocol_version_decision protocol_version_decision_protocol_version_id_aspect_key; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.protocol_version_decision
    ADD CONSTRAINT protocol_version_decision_protocol_version_id_aspect_key UNIQUE (protocol_version_id, aspect);


--
-- Name: species_group_member species_group_member_group_id_species_code_key; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_group_member
    ADD CONSTRAINT species_group_member_group_id_species_code_key UNIQUE (group_id, species_code);


--
-- Name: species_group_member species_group_member_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_group_member
    ADD CONSTRAINT species_group_member_pkey PRIMARY KEY (id);


--
-- Name: species_group species_group_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_group
    ADD CONSTRAINT species_group_pkey PRIMARY KEY (id);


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
-- Name: territory territory_no_overlap; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.territory
    ADD CONSTRAINT territory_no_overlap EXCLUDE USING gist (kind WITH =, code WITH =, validity WITH &&);


--
-- Name: territory territory_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.territory
    ADD CONSTRAINT territory_pkey PRIMARY KEY (id);


--
-- Name: territory_relation territory_relation_no_overlap; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.territory_relation
    ADD CONSTRAINT territory_relation_no_overlap EXCLUDE USING gist (subject_id WITH =, object_id WITH =, relation WITH =, validity WITH &&);


--
-- Name: territory_relation territory_relation_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.territory_relation
    ADD CONSTRAINT territory_relation_pkey PRIMARY KEY (id);


--
-- Name: typology typology_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.typology
    ADD CONSTRAINT typology_pkey PRIMARY KEY (id);


--
-- Name: typology_type typology_type_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.typology_type
    ADD CONSTRAINT typology_type_pkey PRIMARY KEY (id);


--
-- Name: typology_type typology_type_typology_id_code_key; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.typology_type
    ADD CONSTRAINT typology_type_typology_id_code_key UNIQUE (typology_id, code);


--
-- Name: unit unit_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.unit
    ADD CONSTRAINT unit_pkey PRIMARY KEY (code);


--
-- Name: volume_tariff volume_tariff_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.volume_tariff
    ADD CONSTRAINT volume_tariff_pkey PRIMARY KEY (id);


--
-- Name: volume_tariff_version volume_tariff_version_pkey; Type: CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.volume_tariff_version
    ADD CONSTRAINT volume_tariff_version_pkey PRIMARY KEY (id);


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
-- Name: reviewer_grant_one_active; Type: INDEX; Schema: corpus; Owner: -
--

CREATE UNIQUE INDEX reviewer_grant_one_active ON corpus.reviewer_grant USING btree (COALESCE(organization_id, '00000000-0000-0000-0000-000000000000'::uuid), user_id, capability) WHERE (revoked_at IS NULL);


--
-- Name: rule_natural; Type: INDEX; Schema: corpus; Owner: -
--

CREATE UNIQUE INDEX rule_natural ON corpus.rule USING btree (COALESCE(organization_id, '00000000-0000-0000-0000-000000000000'::uuid), code);


--
-- Name: source_document_natural; Type: INDEX; Schema: corpus; Owner: -
--

CREATE UNIQUE INDEX source_document_natural ON corpus.source_document USING btree (COALESCE(organization_id, '00000000-0000-0000-0000-000000000000'::uuid), issuer, document_code, edition_as_written);


--
-- Name: term_natural; Type: INDEX; Schema: corpus; Owner: -
--

CREATE UNIQUE INDEX term_natural ON corpus.term USING btree (COALESCE(organization_id, '00000000-0000-0000-0000-000000000000'::uuid), code, version);


--
-- Name: variable_natural; Type: INDEX; Schema: corpus; Owner: -
--

CREATE UNIQUE INDEX variable_natural ON corpus.variable USING btree (COALESCE(organization_id, '00000000-0000-0000-0000-000000000000'::uuid), code, version);


--
-- Name: assignment_group_one_confirmed; Type: INDEX; Schema: inv; Owner: -
--

CREATE UNIQUE INDEX assignment_group_one_confirmed ON inv.assignment_group USING btree (COALESCE(plot_id, stratum_id), level) WHERE ((status = 'confirmed'::text) AND (superseded_at IS NULL));


--
-- Name: assignment_target_uq; Type: INDEX; Schema: inv; Owner: -
--

CREATE UNIQUE INDEX assignment_target_uq ON inv.assignment_target USING btree (group_id, COALESCE(cadastral_parcel_id, forest_parcel_id, management_unit_id, declared_stand_description_id));


--
-- Name: plot_calculation_decision_one_active; Type: INDEX; Schema: inv; Owner: -
--

CREATE UNIQUE INDEX plot_calculation_decision_one_active ON inv.plot_calculation_decision USING btree (plot_id) WHERE (superseded_at IS NULL);


--
-- Name: plot_revision_geom_gix; Type: INDEX; Schema: inv; Owner: -
--

CREATE INDEX plot_revision_geom_gix ON inv.plot_revision USING gist (geom);


--
-- Name: species_label_interpretation_one_confirmed; Type: INDEX; Schema: inv; Owner: -
--

CREATE UNIQUE INDEX species_label_interpretation_one_confirmed ON inv.species_label_interpretation USING btree (species_label_id, aspect) WHERE ((status = 'confirmed'::text) AND (superseded_at IS NULL));


--
-- Name: commune_geom_gix; Type: INDEX; Schema: ref; Owner: -
--

CREATE INDEX commune_geom_gix ON ref.commune USING gist (geom);


--
-- Name: dbh_class_convention_org_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX dbh_class_convention_org_uq ON ref.dbh_class_convention USING btree (organization_id, code, version) WHERE (scope = 'organization'::text);


--
-- Name: dbh_class_convention_platform_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX dbh_class_convention_platform_uq ON ref.dbh_class_convention USING btree (code, version) WHERE (scope = 'platform'::text);


--
-- Name: dbh_class_scheme_org_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX dbh_class_scheme_org_uq ON ref.dbh_class_scheme USING btree (organization_id, code, version) WHERE (scope = 'organization'::text);


--
-- Name: dbh_class_scheme_platform_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX dbh_class_scheme_platform_uq ON ref.dbh_class_scheme USING btree (code, version) WHERE (scope = 'platform'::text);


--
-- Name: estimator_definition_org_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX estimator_definition_org_uq ON ref.estimator_definition USING btree (organization_id, code, version) WHERE (scope = 'organization'::text);


--
-- Name: estimator_definition_platform_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX estimator_definition_platform_uq ON ref.estimator_definition USING btree (code, version) WHERE (scope = 'platform'::text);


--
-- Name: hdom_definition_org_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX hdom_definition_org_uq ON ref.hdom_definition USING btree (organization_id, code, version) WHERE (scope = 'organization'::text);


--
-- Name: hdom_definition_platform_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX hdom_definition_platform_uq ON ref.hdom_definition USING btree (code, version) WHERE (scope = 'platform'::text);


--
-- Name: inventory_protocol_org_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX inventory_protocol_org_uq ON ref.inventory_protocol USING btree (organization_id, code, version) WHERE (scope = 'organization'::text);


--
-- Name: inventory_protocol_platform_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX inventory_protocol_platform_uq ON ref.inventory_protocol USING btree (code, version) WHERE (scope = 'platform'::text);


--
-- Name: inventory_protocol_version_org_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX inventory_protocol_version_org_uq ON ref.inventory_protocol_version USING btree (organization_id, code, version) WHERE (scope = 'organization'::text);


--
-- Name: inventory_protocol_version_platform_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX inventory_protocol_version_platform_uq ON ref.inventory_protocol_version USING btree (code, version) WHERE (scope = 'platform'::text);


--
-- Name: inventory_protocol_version_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX inventory_protocol_version_uq ON ref.inventory_protocol_version USING btree (protocol_id, version);


--
-- Name: species_group_natural; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX species_group_natural ON ref.species_group USING btree (COALESCE(organization_id, '00000000-0000-0000-0000-000000000000'::uuid), code, version);


--
-- Name: typology_org_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX typology_org_uq ON ref.typology USING btree (organization_id, code, version) WHERE (scope = 'organization'::text);


--
-- Name: typology_platform_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX typology_platform_uq ON ref.typology USING btree (code, version) WHERE (scope = 'platform'::text);


--
-- Name: unit_one_canonical_per_kind; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX unit_one_canonical_per_kind ON ref.unit USING btree (kind) WHERE is_canonical;


--
-- Name: volume_tariff_org_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX volume_tariff_org_uq ON ref.volume_tariff USING btree (organization_id, code, version) WHERE (scope = 'organization'::text);


--
-- Name: volume_tariff_platform_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX volume_tariff_platform_uq ON ref.volume_tariff USING btree (code, version) WHERE (scope = 'platform'::text);


--
-- Name: volume_tariff_version_org_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX volume_tariff_version_org_uq ON ref.volume_tariff_version USING btree (organization_id, code, version) WHERE (scope = 'organization'::text);


--
-- Name: volume_tariff_version_platform_uq; Type: INDEX; Schema: ref; Owner: -
--

CREATE UNIQUE INDEX volume_tariff_version_platform_uq ON ref.volume_tariff_version USING btree (code, version) WHERE (scope = 'platform'::text);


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
-- Name: declared_stand_description declared_stand_description_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER declared_stand_description_audit AFTER INSERT OR DELETE OR UPDATE ON core.declared_stand_description FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: declared_stand_value declared_stand_value_audit; Type: TRIGGER; Schema: core; Owner: -
--

CREATE TRIGGER declared_stand_value_audit AFTER INSERT OR DELETE OR UPDATE ON core.declared_stand_value FOR EACH ROW EXECUTE FUNCTION audit.capture();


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
-- Name: citation citation_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER citation_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.citation FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: citation citation_check; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER citation_check BEFORE INSERT OR UPDATE ON corpus.citation FOR EACH ROW EXECUTE FUNCTION corpus.check_citation();


--
-- Name: citation citation_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER citation_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.citation FOR EACH ROW EXECUTE FUNCTION corpus.guard_reviewed();


--
-- Name: conformity_conflict conformity_conflict_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER conformity_conflict_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.conformity_conflict FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: conformity_conflict conformity_conflict_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER conformity_conflict_guard BEFORE DELETE OR UPDATE ON corpus.conformity_conflict FOR EACH ROW EXECUTE FUNCTION corpus.guard_conflict();


--
-- Name: document_link document_link_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER document_link_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.document_link FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: document_link document_link_check; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER document_link_check BEFORE INSERT OR UPDATE ON corpus.document_link FOR EACH ROW EXECUTE FUNCTION corpus.check_document_link();


--
-- Name: document_link document_link_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER document_link_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.document_link FOR EACH ROW EXECUTE FUNCTION corpus.guard_child('corpus.source_document', 'from_document_id');


--
-- Name: document_territory document_territory_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER document_territory_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.document_territory FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: document_territory document_territory_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER document_territory_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.document_territory FOR EACH ROW EXECUTE FUNCTION corpus.guard_child('corpus.source_document', 'document_id');


--
-- Name: manager_decision manager_decision_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER manager_decision_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.manager_decision FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: manager_decision manager_decision_closes_conflicts; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER manager_decision_closes_conflicts AFTER UPDATE OF superseded_at ON corpus.manager_decision FOR EACH ROW WHEN (((old.superseded_at IS NULL) AND (new.superseded_at IS NOT NULL))) EXECUTE FUNCTION corpus.close_conflicts_on_decision();


--
-- Name: manager_decision manager_decision_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER manager_decision_guard BEFORE DELETE OR UPDATE ON corpus.manager_decision FOR EACH ROW EXECUTE FUNCTION corpus.guard_manager_decision();


--
-- Name: promotion promotion_append_only; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER promotion_append_only BEFORE DELETE OR UPDATE ON corpus.promotion FOR EACH ROW EXECUTE FUNCTION corpus.append_only();


--
-- Name: promotion promotion_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER promotion_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.promotion FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: review_event review_event_append_only; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER review_event_append_only BEFORE DELETE OR UPDATE ON corpus.review_event FOR EACH ROW EXECUTE FUNCTION corpus.append_only();


--
-- Name: review_policy review_policy_append_only; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER review_policy_append_only BEFORE DELETE OR UPDATE ON corpus.review_policy FOR EACH ROW EXECUTE FUNCTION corpus.append_only();


--
-- Name: review_policy review_policy_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER review_policy_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.review_policy FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: review_policy review_policy_stamp; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER review_policy_stamp BEFORE INSERT ON corpus.review_policy FOR EACH ROW EXECUTE FUNCTION corpus.stamp_policy();


--
-- Name: reviewer_grant reviewer_grant_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER reviewer_grant_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.reviewer_grant FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: reviewer_grant reviewer_grant_no_delete; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER reviewer_grant_no_delete BEFORE DELETE ON corpus.reviewer_grant FOR EACH ROW EXECUTE FUNCTION corpus.forbid_delete();


--
-- Name: reviewer_grant reviewer_grant_stamp; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER reviewer_grant_stamp BEFORE INSERT OR UPDATE ON corpus.reviewer_grant FOR EACH ROW EXECUTE FUNCTION corpus.stamp_grant();


--
-- Name: rule rule_append_only; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_append_only BEFORE DELETE OR UPDATE ON corpus.rule FOR EACH ROW EXECUTE FUNCTION corpus.append_only();


--
-- Name: rule rule_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.rule FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: rule_citation rule_citation_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_citation_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.rule_citation FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: rule_citation rule_citation_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_citation_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.rule_citation FOR EACH ROW EXECUTE FUNCTION corpus.guard_child('corpus.rule_version', 'rule_version_id');


--
-- Name: rule_parameter rule_parameter_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_parameter_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.rule_parameter FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: rule_parameter rule_parameter_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_parameter_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.rule_parameter FOR EACH ROW EXECUTE FUNCTION corpus.guard_child('corpus.rule_version', 'rule_version_id');


--
-- Name: rule_relation rule_relation_append_only; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_relation_append_only BEFORE DELETE OR UPDATE ON corpus.rule_relation FOR EACH ROW EXECUTE FUNCTION corpus.append_only();


--
-- Name: rule_relation rule_relation_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_relation_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.rule_relation FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: rule_relation rule_relation_check; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_relation_check BEFORE INSERT ON corpus.rule_relation FOR EACH ROW EXECUTE FUNCTION corpus.check_relation();


--
-- Name: rule_relation rule_relation_opens_conflict; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_relation_opens_conflict AFTER INSERT ON corpus.rule_relation FOR EACH ROW WHEN ((new.relation = 'contradicts_regulatory'::text)) EXECUTE FUNCTION corpus.open_conflict();


--
-- Name: rule_species rule_species_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_species_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.rule_species FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: rule_species_group rule_species_group_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_species_group_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.rule_species_group FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: rule_species_group rule_species_group_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_species_group_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.rule_species_group FOR EACH ROW EXECUTE FUNCTION corpus.guard_child('corpus.rule_version', 'rule_version_id');


--
-- Name: rule_species rule_species_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_species_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.rule_species FOR EACH ROW EXECUTE FUNCTION corpus.guard_child('corpus.rule_version', 'rule_version_id');


--
-- Name: rule_stage rule_stage_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_stage_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.rule_stage FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: rule_stage rule_stage_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_stage_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.rule_stage FOR EACH ROW EXECUTE FUNCTION corpus.guard_child('corpus.rule_version', 'rule_version_id');


--
-- Name: rule rule_stamp; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_stamp BEFORE INSERT ON corpus.rule FOR EACH ROW EXECUTE FUNCTION corpus.stamp_rule();


--
-- Name: rule_station rule_station_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_station_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.rule_station FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: rule_station rule_station_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_station_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.rule_station FOR EACH ROW EXECUTE FUNCTION corpus.guard_child('corpus.rule_version', 'rule_version_id');


--
-- Name: rule_territory rule_territory_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_territory_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.rule_territory FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: rule_territory rule_territory_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_territory_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.rule_territory FOR EACH ROW EXECUTE FUNCTION corpus.guard_child('corpus.rule_version', 'rule_version_id');


--
-- Name: rule_version rule_version_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_version_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.rule_version FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: rule_version rule_version_breach_effect_copy; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_version_breach_effect_copy BEFORE INSERT ON corpus.rule_version FOR EACH ROW EXECUTE FUNCTION corpus.copy_breach_effect();


--
-- Name: rule_version rule_version_check; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_version_check BEFORE INSERT OR UPDATE ON corpus.rule_version FOR EACH ROW EXECUTE FUNCTION corpus.check_rule_version();


--
-- Name: rule_version rule_version_closes_conflicts; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_version_closes_conflicts AFTER UPDATE OF status, effective_to ON corpus.rule_version FOR EACH ROW WHEN (((old.status = 'ACTIVE'::text) AND (new.rule_family = 'regulatory'::text) AND ((new.status = 'ARCHIVED'::text) OR ((old.effective_to IS NULL) AND (new.effective_to IS NOT NULL))))) EXECUTE FUNCTION corpus.close_conflicts_on_regulatory();


--
-- Name: rule_version rule_version_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER rule_version_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.rule_version FOR EACH ROW EXECUTE FUNCTION corpus.guard_reviewed();


--
-- Name: source_document source_document_attachment; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER source_document_attachment BEFORE INSERT OR UPDATE ON corpus.source_document FOR EACH ROW EXECUTE FUNCTION corpus.document_attachment();


--
-- Name: source_document source_document_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER source_document_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.source_document FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: source_document source_document_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER source_document_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.source_document FOR EACH ROW EXECUTE FUNCTION corpus.guard_reviewed();


--
-- Name: source_document source_document_promotion_links; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER source_document_promotion_links AFTER INSERT ON corpus.source_document FOR EACH ROW WHEN ((new.promoted_from_id IS NOT NULL)) EXECUTE FUNCTION corpus.copy_document_links_on_promotion();


--
-- Name: source_document source_document_promotion_verification; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER source_document_promotion_verification BEFORE INSERT ON corpus.source_document FOR EACH ROW WHEN ((new.promoted_from_id IS NOT NULL)) EXECUTE FUNCTION corpus.copy_document_verification_on_promotion();


--
-- Name: species_group_citation species_group_citation_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER species_group_citation_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.species_group_citation FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: species_group_citation species_group_citation_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER species_group_citation_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.species_group_citation FOR EACH ROW EXECUTE FUNCTION corpus.guard_child('ref.species_group', 'species_group_id');


--
-- Name: term term_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER term_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.term FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: term term_check; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER term_check BEFORE INSERT OR UPDATE ON corpus.term FOR EACH ROW EXECUTE FUNCTION corpus.check_term();


--
-- Name: term term_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER term_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.term FOR EACH ROW EXECUTE FUNCTION corpus.guard_reviewed();


--
-- Name: variable variable_audit; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER variable_audit AFTER INSERT OR DELETE OR UPDATE ON corpus.variable FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: variable variable_guard; Type: TRIGGER; Schema: corpus; Owner: -
--

CREATE TRIGGER variable_guard BEFORE INSERT OR DELETE OR UPDATE ON corpus.variable FOR EACH ROW EXECUTE FUNCTION corpus.guard_reviewed();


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
-- Name: assignment_group assignment_group_after; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER assignment_group_after AFTER INSERT ON inv.assignment_group FOR EACH ROW EXECUTE FUNCTION inv.after_assignment_confirmed();


--
-- Name: assignment_group assignment_group_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER assignment_group_audit AFTER INSERT OR DELETE OR UPDATE ON inv.assignment_group FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: assignment_group assignment_group_before; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER assignment_group_before BEFORE INSERT ON inv.assignment_group FOR EACH ROW EXECUTE FUNCTION inv.before_assignment_group();


--
-- Name: assignment_group assignment_group_cardinality; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE CONSTRAINT TRIGGER assignment_group_cardinality AFTER INSERT ON inv.assignment_group DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION inv.check_assignment_cardinality();


--
-- Name: assignment_group assignment_group_frozen; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER assignment_group_frozen BEFORE DELETE OR UPDATE ON inv.assignment_group FOR EACH ROW EXECUTE FUNCTION inv.allow_only_supersede();


--
-- Name: assignment_target assignment_target_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER assignment_target_audit AFTER INSERT OR DELETE OR UPDATE ON inv.assignment_target FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: assignment_target assignment_target_cardinality; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE CONSTRAINT TRIGGER assignment_target_cardinality AFTER INSERT ON inv.assignment_target DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION inv.check_assignment_cardinality();


--
-- Name: assignment_target assignment_target_immutable; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER assignment_target_immutable BEFORE DELETE OR UPDATE ON inv.assignment_target FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation();


--
-- Name: assignment_target assignment_target_level; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER assignment_target_level BEFORE INSERT ON inv.assignment_target FOR EACH ROW EXECUTE FUNCTION inv.check_assignment_target();


--
-- Name: computation_result computation_result_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER computation_result_audit AFTER INSERT OR DELETE OR UPDATE ON inv.computation_result FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: computation_result computation_result_check; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER computation_result_check BEFORE INSERT ON inv.computation_result FOR EACH ROW EXECUTE FUNCTION inv.check_result();


--
-- Name: computation_result computation_result_immutable; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER computation_result_immutable BEFORE DELETE OR UPDATE ON inv.computation_result FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation();


--
-- Name: computation_result computation_result_policy; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER computation_result_policy BEFORE INSERT ON inv.computation_result FOR EACH ROW EXECUTE FUNCTION inv.check_result_policy();


--
-- Name: computation_run computation_run_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER computation_run_audit AFTER INSERT OR DELETE OR UPDATE ON inv.computation_run FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: computation_run computation_run_immutable; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER computation_run_immutable BEFORE DELETE OR UPDATE ON inv.computation_run FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation();


--
-- Name: computation_run computation_run_refs; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER computation_run_refs BEFORE INSERT ON inv.computation_run FOR EACH ROW EXECUTE FUNCTION inv.check_run_refs();


--
-- Name: field_session field_session_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER field_session_audit AFTER INSERT OR DELETE OR UPDATE ON inv.field_session FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: field_session field_session_immutable; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER field_session_immutable BEFORE DELETE OR UPDATE ON inv.field_session FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation();


--
-- Name: field_session field_session_protocol; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER field_session_protocol BEFORE INSERT OR UPDATE ON inv.field_session FOR EACH ROW EXECUTE FUNCTION inv.check_protocol_ref();


--
-- Name: historical_value historical_value_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER historical_value_audit AFTER INSERT OR DELETE OR UPDATE ON inv.historical_value FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: historical_value historical_value_check; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER historical_value_check BEFORE INSERT ON inv.historical_value FOR EACH ROW EXECUTE FUNCTION inv.check_historical_value();


--
-- Name: historical_value historical_value_immutable; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER historical_value_immutable BEFORE DELETE OR UPDATE ON inv.historical_value FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation();


--
-- Name: import_batch import_batch_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER import_batch_audit AFTER INSERT OR DELETE OR UPDATE ON inv.import_batch FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: import_batch import_batch_guard; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER import_batch_guard BEFORE DELETE OR UPDATE ON inv.import_batch FOR EACH ROW EXECUTE FUNCTION inv.guard_import_batch();


--
-- Name: import_finding import_finding_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER import_finding_audit AFTER INSERT OR DELETE OR UPDATE ON inv.import_finding FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: import_finding import_finding_guard; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER import_finding_guard BEFORE DELETE OR UPDATE ON inv.import_finding FOR EACH ROW EXECUTE FUNCTION inv.guard_import_finding();


--
-- Name: inventory_campaign inventory_campaign_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER inventory_campaign_audit AFTER INSERT OR DELETE OR UPDATE ON inv.inventory_campaign FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: inventory_campaign inventory_campaign_protocol; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER inventory_campaign_protocol BEFORE INSERT OR UPDATE ON inv.inventory_campaign FOR EACH ROW EXECUTE FUNCTION inv.check_protocol_ref();


--
-- Name: plot plot_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER plot_audit AFTER INSERT OR DELETE OR UPDATE ON inv.plot FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: plot_calculation_decision plot_calculation_decision_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER plot_calculation_decision_audit AFTER INSERT OR DELETE OR UPDATE ON inv.plot_calculation_decision FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: plot_calculation_decision plot_calculation_decision_frozen; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER plot_calculation_decision_frozen BEFORE DELETE OR UPDATE ON inv.plot_calculation_decision FOR EACH ROW EXECUTE FUNCTION inv.allow_only_supersede();


--
-- Name: plot_calculation_decision plot_calculation_decision_stamp; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER plot_calculation_decision_stamp BEFORE INSERT ON inv.plot_calculation_decision FOR EACH ROW EXECUTE FUNCTION inv.stamp_decision();


--
-- Name: plot_column plot_column_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER plot_column_audit AFTER INSERT OR DELETE OR UPDATE ON inv.plot_column FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: plot_column plot_column_check; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER plot_column_check BEFORE INSERT ON inv.plot_column FOR EACH ROW EXECUTE FUNCTION inv.check_raw_line();


--
-- Name: plot_column plot_column_immutable; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER plot_column_immutable BEFORE DELETE OR UPDATE ON inv.plot_column FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation();


--
-- Name: plot plot_immutable; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER plot_immutable BEFORE DELETE OR UPDATE ON inv.plot FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation();


--
-- Name: plot_revision plot_revision_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER plot_revision_audit AFTER INSERT OR DELETE OR UPDATE ON inv.plot_revision FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: plot_revision plot_revision_check; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER plot_revision_check BEFORE INSERT ON inv.plot_revision FOR EACH ROW EXECUTE FUNCTION inv.check_plot_revision();


--
-- Name: plot_revision plot_revision_immutable; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER plot_revision_immutable BEFORE DELETE OR UPDATE ON inv.plot_revision FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation();


--
-- Name: result_validation result_validation_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER result_validation_audit AFTER INSERT OR DELETE OR UPDATE ON inv.result_validation FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: result_validation result_validation_frozen; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER result_validation_frozen BEFORE DELETE OR UPDATE ON inv.result_validation FOR EACH ROW EXECUTE FUNCTION inv.allow_only_supersede();


--
-- Name: result_validation result_validation_stamp; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER result_validation_stamp BEFORE INSERT ON inv.result_validation FOR EACH ROW EXECUTE FUNCTION inv.stamp_decision();


--
-- Name: species_label species_label_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER species_label_audit AFTER INSERT OR DELETE OR UPDATE ON inv.species_label FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: species_label species_label_immutable; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER species_label_immutable BEFORE DELETE OR UPDATE ON inv.species_label FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation();


--
-- Name: species_label_interpretation species_label_interpretation_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER species_label_interpretation_audit AFTER INSERT OR DELETE OR UPDATE ON inv.species_label_interpretation FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: species_label_interpretation species_label_interpretation_frozen; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER species_label_interpretation_frozen BEFORE DELETE OR UPDATE ON inv.species_label_interpretation FOR EACH ROW EXECUTE FUNCTION inv.allow_only_supersede();


--
-- Name: species_label_interpretation species_label_interpretation_stamp; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER species_label_interpretation_stamp BEFORE INSERT ON inv.species_label_interpretation FOR EACH ROW EXECUTE FUNCTION inv.stamp_decision();


--
-- Name: stratum stratum_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER stratum_audit AFTER INSERT OR DELETE OR UPDATE ON inv.stratum FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: stratum stratum_immutable; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER stratum_immutable BEFORE DELETE OR UPDATE ON inv.stratum FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation();


--
-- Name: stratum stratum_protocol; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER stratum_protocol BEFORE INSERT OR UPDATE ON inv.stratum FOR EACH ROW EXECUTE FUNCTION inv.check_protocol_ref();


--
-- Name: tally tally_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER tally_audit AFTER INSERT OR DELETE OR UPDATE ON inv.tally FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: tally tally_check; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER tally_check BEFORE INSERT ON inv.tally FOR EACH ROW EXECUTE FUNCTION inv.check_raw_line();


--
-- Name: tally tally_immutable; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER tally_immutable BEFORE DELETE OR UPDATE ON inv.tally FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation();


--
-- Name: tree_measurement tree_measurement_audit; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER tree_measurement_audit AFTER INSERT OR DELETE OR UPDATE ON inv.tree_measurement FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: tree_measurement tree_measurement_check; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER tree_measurement_check BEFORE INSERT ON inv.tree_measurement FOR EACH ROW EXECUTE FUNCTION inv.check_raw_line();


--
-- Name: tree_measurement tree_measurement_immutable; Type: TRIGGER; Schema: inv; Owner: -
--

CREATE TRIGGER tree_measurement_immutable BEFORE DELETE OR UPDATE ON inv.tree_measurement FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation();


--
-- Name: dbh_class dbh_class_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER dbh_class_audit AFTER INSERT OR DELETE OR UPDATE ON ref.dbh_class FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: dbh_class_convention dbh_class_convention_activation; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER dbh_class_convention_activation BEFORE UPDATE ON ref.dbh_class_convention FOR EACH ROW EXECUTE FUNCTION ref.check_convention_activation();


--
-- Name: dbh_class_convention dbh_class_convention_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER dbh_class_convention_audit AFTER INSERT OR DELETE OR UPDATE ON ref.dbh_class_convention FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: dbh_class_convention dbh_class_convention_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER dbh_class_convention_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.dbh_class_convention FOR EACH ROW EXECUTE FUNCTION ref.guard_versioned();


--
-- Name: dbh_class_convention dbh_class_convention_scope; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER dbh_class_convention_scope BEFORE INSERT OR UPDATE ON ref.dbh_class_convention FOR EACH ROW EXECUTE FUNCTION ref.check_convention_scope();


--
-- Name: dbh_class_convention_value dbh_class_convention_value_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER dbh_class_convention_value_audit AFTER INSERT OR DELETE OR UPDATE ON ref.dbh_class_convention_value FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: dbh_class_convention_value dbh_class_convention_value_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER dbh_class_convention_value_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.dbh_class_convention_value FOR EACH ROW EXECUTE FUNCTION ref.guard_child('dbh_class_convention', 'convention_id');


--
-- Name: dbh_class_convention_value dbh_class_convention_value_scheme; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER dbh_class_convention_value_scheme BEFORE INSERT OR UPDATE ON ref.dbh_class_convention_value FOR EACH ROW EXECUTE FUNCTION ref.check_convention_value();


--
-- Name: dbh_class dbh_class_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER dbh_class_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.dbh_class FOR EACH ROW EXECUTE FUNCTION ref.guard_child('dbh_class_scheme', 'scheme_id');


--
-- Name: dbh_class_scheme dbh_class_scheme_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER dbh_class_scheme_audit AFTER INSERT OR DELETE OR UPDATE ON ref.dbh_class_scheme FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: dbh_class_scheme dbh_class_scheme_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER dbh_class_scheme_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.dbh_class_scheme FOR EACH ROW EXECUTE FUNCTION ref.guard_versioned();


--
-- Name: estimator_definition estimator_definition_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER estimator_definition_audit AFTER INSERT OR DELETE OR UPDATE ON ref.estimator_definition FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: estimator_definition estimator_definition_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER estimator_definition_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.estimator_definition FOR EACH ROW EXECUTE FUNCTION ref.guard_versioned();


--
-- Name: hdom_definition hdom_definition_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER hdom_definition_audit AFTER INSERT OR DELETE OR UPDATE ON ref.hdom_definition FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: hdom_definition hdom_definition_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER hdom_definition_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.hdom_definition FOR EACH ROW EXECUTE FUNCTION ref.guard_versioned();


--
-- Name: inventory_protocol inventory_protocol_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER inventory_protocol_audit AFTER INSERT OR DELETE OR UPDATE ON ref.inventory_protocol FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: inventory_protocol inventory_protocol_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER inventory_protocol_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.inventory_protocol FOR EACH ROW EXECUTE FUNCTION ref.guard_versioned();


--
-- Name: inventory_protocol_version inventory_protocol_version_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER inventory_protocol_version_audit AFTER INSERT OR DELETE OR UPDATE ON ref.inventory_protocol_version FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: inventory_protocol_version inventory_protocol_version_check; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER inventory_protocol_version_check BEFORE INSERT OR UPDATE ON ref.inventory_protocol_version FOR EACH ROW EXECUTE FUNCTION ref.check_protocol_version();


--
-- Name: inventory_protocol_version inventory_protocol_version_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER inventory_protocol_version_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.inventory_protocol_version FOR EACH ROW EXECUTE FUNCTION ref.guard_versioned();


--
-- Name: metric metric_kind; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER metric_kind BEFORE INSERT OR UPDATE ON ref.metric FOR EACH ROW EXECUTE FUNCTION ref.check_metric_kind();


--
-- Name: protocol_version_decision protocol_version_decision_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER protocol_version_decision_audit AFTER INSERT OR DELETE OR UPDATE ON ref.protocol_version_decision FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: protocol_version_decision protocol_version_decision_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER protocol_version_decision_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.protocol_version_decision FOR EACH ROW EXECUTE FUNCTION ref.guard_child('inventory_protocol_version', 'protocol_version_id');


--
-- Name: species_group species_group_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER species_group_audit AFTER INSERT OR DELETE OR UPDATE ON ref.species_group FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: species_group species_group_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER species_group_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.species_group FOR EACH ROW EXECUTE FUNCTION corpus.guard_reviewed();


--
-- Name: species_group_member species_group_member_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER species_group_member_audit AFTER INSERT OR DELETE OR UPDATE ON ref.species_group_member FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: species_group_member species_group_member_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER species_group_member_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.species_group_member FOR EACH ROW EXECUTE FUNCTION corpus.guard_child('ref.species_group', 'group_id');


--
-- Name: species species_stable_code_immutable; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER species_stable_code_immutable BEFORE UPDATE ON ref.species FOR EACH ROW EXECUTE FUNCTION ref.forbid_stable_code_change();


--
-- Name: territory territory_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER territory_audit AFTER INSERT OR DELETE OR UPDATE ON ref.territory FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: territory_relation territory_relation_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER territory_relation_audit AFTER INSERT OR DELETE OR UPDATE ON ref.territory_relation FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: territory_relation territory_relation_kinds; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER territory_relation_kinds BEFORE INSERT OR UPDATE ON ref.territory_relation FOR EACH ROW EXECUTE FUNCTION ref.check_territory_relation();


--
-- Name: typology typology_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER typology_audit AFTER INSERT OR DELETE OR UPDATE ON ref.typology FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: typology typology_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER typology_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.typology FOR EACH ROW EXECUTE FUNCTION ref.guard_versioned();


--
-- Name: typology_type typology_type_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER typology_type_audit AFTER INSERT OR DELETE OR UPDATE ON ref.typology_type FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: typology_type typology_type_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER typology_type_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.typology_type FOR EACH ROW EXECUTE FUNCTION ref.guard_child('typology', 'typology_id');


--
-- Name: volume_tariff volume_tariff_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER volume_tariff_audit AFTER INSERT OR DELETE OR UPDATE ON ref.volume_tariff FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: volume_tariff volume_tariff_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER volume_tariff_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.volume_tariff FOR EACH ROW EXECUTE FUNCTION ref.guard_versioned();


--
-- Name: volume_tariff_version volume_tariff_version_audit; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER volume_tariff_version_audit AFTER INSERT OR DELETE OR UPDATE ON ref.volume_tariff_version FOR EACH ROW EXECUTE FUNCTION audit.capture();


--
-- Name: volume_tariff_version volume_tariff_version_check; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER volume_tariff_version_check BEFORE INSERT OR UPDATE ON ref.volume_tariff_version FOR EACH ROW EXECUTE FUNCTION ref.check_tariff_version();


--
-- Name: volume_tariff_version volume_tariff_version_guard; Type: TRIGGER; Schema: ref; Owner: -
--

CREATE TRIGGER volume_tariff_version_guard BEFORE INSERT OR DELETE OR UPDATE ON ref.volume_tariff_version FOR EACH ROW EXECUTE FUNCTION ref.guard_versioned();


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
-- Name: declared_stand_description declared_stand_description_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.declared_stand_description
    ADD CONSTRAINT declared_stand_description_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: declared_stand_description declared_stand_description_source_attachment_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.declared_stand_description
    ADD CONSTRAINT declared_stand_description_source_attachment_id_fkey FOREIGN KEY (source_attachment_id) REFERENCES core.attachment(id);


--
-- Name: declared_stand_value declared_stand_value_description_id_property_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.declared_stand_value
    ADD CONSTRAINT declared_stand_value_description_id_property_id_fkey FOREIGN KEY (description_id, property_id) REFERENCES core.declared_stand_description(id, property_id);


--
-- Name: declared_stand_value declared_stand_value_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: core; Owner: -
--

ALTER TABLE ONLY core.declared_stand_value
    ADD CONSTRAINT declared_stand_value_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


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
-- Name: citation citation_checked_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.citation
    ADD CONSTRAINT citation_checked_by_fkey FOREIGN KEY (checked_by) REFERENCES core.app_user(id);


--
-- Name: citation citation_document_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.citation
    ADD CONSTRAINT citation_document_id_fkey FOREIGN KEY (document_id) REFERENCES corpus.source_document(id);


--
-- Name: citation citation_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.citation
    ADD CONSTRAINT citation_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: citation citation_transcribed_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.citation
    ADD CONSTRAINT citation_transcribed_by_fkey FOREIGN KEY (transcribed_by) REFERENCES core.app_user(id);


--
-- Name: citation citation_validated_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.citation
    ADD CONSTRAINT citation_validated_by_fkey FOREIGN KEY (validated_by) REFERENCES core.app_user(id);


--
-- Name: conformity_conflict conformity_conflict_acknowledged_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.conformity_conflict
    ADD CONSTRAINT conformity_conflict_acknowledged_by_fkey FOREIGN KEY (acknowledged_by) REFERENCES core.app_user(id);


--
-- Name: conformity_conflict conformity_conflict_manager_decision_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.conformity_conflict
    ADD CONSTRAINT conformity_conflict_manager_decision_id_fkey FOREIGN KEY (manager_decision_id) REFERENCES corpus.manager_decision(id);


--
-- Name: conformity_conflict conformity_conflict_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.conformity_conflict
    ADD CONSTRAINT conformity_conflict_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: conformity_conflict conformity_conflict_regulatory_version_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.conformity_conflict
    ADD CONSTRAINT conformity_conflict_regulatory_version_id_fkey FOREIGN KEY (regulatory_version_id) REFERENCES corpus.rule_version(id);


--
-- Name: conformity_conflict conformity_conflict_relation_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.conformity_conflict
    ADD CONSTRAINT conformity_conflict_relation_id_fkey FOREIGN KEY (relation_id) REFERENCES corpus.rule_relation(id);


--
-- Name: document_link document_link_from_document_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.document_link
    ADD CONSTRAINT document_link_from_document_id_fkey FOREIGN KEY (from_document_id) REFERENCES corpus.source_document(id);


--
-- Name: document_link document_link_to_document_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.document_link
    ADD CONSTRAINT document_link_to_document_id_fkey FOREIGN KEY (to_document_id) REFERENCES corpus.source_document(id);


--
-- Name: document_territory document_territory_document_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.document_territory
    ADD CONSTRAINT document_territory_document_id_fkey FOREIGN KEY (document_id) REFERENCES corpus.source_document(id);


--
-- Name: document_territory document_territory_territory_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.document_territory
    ADD CONSTRAINT document_territory_territory_id_fkey FOREIGN KEY (territory_id) REFERENCES ref.territory(id);


--
-- Name: manager_decision manager_decision_decided_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.manager_decision
    ADD CONSTRAINT manager_decision_decided_by_fkey FOREIGN KEY (decided_by) REFERENCES core.app_user(id);


--
-- Name: manager_decision manager_decision_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.manager_decision
    ADD CONSTRAINT manager_decision_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: manager_decision manager_decision_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.manager_decision
    ADD CONSTRAINT manager_decision_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: manager_decision manager_decision_rule_version_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.manager_decision
    ADD CONSTRAINT manager_decision_rule_version_id_fkey FOREIGN KEY (rule_version_id) REFERENCES corpus.rule_version(id);


--
-- Name: promotion promotion_requested_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.promotion
    ADD CONSTRAINT promotion_requested_by_fkey FOREIGN KEY (requested_by) REFERENCES core.app_user(id);


--
-- Name: promotion promotion_source_kind_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.promotion
    ADD CONSTRAINT promotion_source_kind_fkey FOREIGN KEY (source_kind) REFERENCES corpus.reviewed_kind(kind);


--
-- Name: promotion promotion_source_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.promotion
    ADD CONSTRAINT promotion_source_organization_id_fkey FOREIGN KEY (source_organization_id) REFERENCES core.organization(id);


--
-- Name: review_event review_event_actor_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.review_event
    ADD CONSTRAINT review_event_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES core.app_user(id);


--
-- Name: review_event review_event_object_kind_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.review_event
    ADD CONSTRAINT review_event_object_kind_fkey FOREIGN KEY (object_kind) REFERENCES corpus.reviewed_kind(kind);


--
-- Name: review_event review_event_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.review_event
    ADD CONSTRAINT review_event_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: review_policy review_policy_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.review_policy
    ADD CONSTRAINT review_policy_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: review_policy review_policy_set_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.review_policy
    ADD CONSTRAINT review_policy_set_by_fkey FOREIGN KEY (set_by) REFERENCES core.app_user(id);


--
-- Name: reviewer_grant reviewer_grant_granted_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.reviewer_grant
    ADD CONSTRAINT reviewer_grant_granted_by_fkey FOREIGN KEY (granted_by) REFERENCES core.app_user(id);


--
-- Name: reviewer_grant reviewer_grant_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.reviewer_grant
    ADD CONSTRAINT reviewer_grant_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: reviewer_grant reviewer_grant_user_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.reviewer_grant
    ADD CONSTRAINT reviewer_grant_user_id_fkey FOREIGN KEY (user_id) REFERENCES core.app_user(id);


--
-- Name: rule_citation rule_citation_citation_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_citation
    ADD CONSTRAINT rule_citation_citation_id_fkey FOREIGN KEY (citation_id) REFERENCES corpus.citation(id);


--
-- Name: rule_citation rule_citation_rule_version_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_citation
    ADD CONSTRAINT rule_citation_rule_version_id_fkey FOREIGN KEY (rule_version_id) REFERENCES corpus.rule_version(id);


--
-- Name: rule rule_created_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule
    ADD CONSTRAINT rule_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.app_user(id);


--
-- Name: rule rule_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule
    ADD CONSTRAINT rule_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: rule_parameter rule_parameter_citation_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_parameter
    ADD CONSTRAINT rule_parameter_citation_id_fkey FOREIGN KEY (citation_id) REFERENCES corpus.citation(id);


--
-- Name: rule_parameter rule_parameter_rule_version_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_parameter
    ADD CONSTRAINT rule_parameter_rule_version_id_fkey FOREIGN KEY (rule_version_id) REFERENCES corpus.rule_version(id);


--
-- Name: rule_parameter rule_parameter_unit_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_parameter
    ADD CONSTRAINT rule_parameter_unit_fkey FOREIGN KEY (unit) REFERENCES ref.unit(code);


--
-- Name: rule_relation rule_relation_created_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_relation
    ADD CONSTRAINT rule_relation_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.app_user(id);


--
-- Name: rule_relation rule_relation_from_version_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_relation
    ADD CONSTRAINT rule_relation_from_version_id_fkey FOREIGN KEY (from_version_id) REFERENCES corpus.rule_version(id);


--
-- Name: rule_relation rule_relation_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_relation
    ADD CONSTRAINT rule_relation_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: rule_relation rule_relation_to_version_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_relation
    ADD CONSTRAINT rule_relation_to_version_id_fkey FOREIGN KEY (to_version_id) REFERENCES corpus.rule_version(id);


--
-- Name: rule_species_group rule_species_group_rule_version_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_species_group
    ADD CONSTRAINT rule_species_group_rule_version_id_fkey FOREIGN KEY (rule_version_id) REFERENCES corpus.rule_version(id);


--
-- Name: rule_species_group rule_species_group_species_group_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_species_group
    ADD CONSTRAINT rule_species_group_species_group_id_fkey FOREIGN KEY (species_group_id) REFERENCES ref.species_group(id);


--
-- Name: rule_species rule_species_rule_version_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_species
    ADD CONSTRAINT rule_species_rule_version_id_fkey FOREIGN KEY (rule_version_id) REFERENCES corpus.rule_version(id);


--
-- Name: rule_species rule_species_species_code_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_species
    ADD CONSTRAINT rule_species_species_code_fkey FOREIGN KEY (species_code) REFERENCES ref.species(stable_code);


--
-- Name: rule_stage rule_stage_rule_version_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_stage
    ADD CONSTRAINT rule_stage_rule_version_id_fkey FOREIGN KEY (rule_version_id) REFERENCES corpus.rule_version(id);


--
-- Name: rule_stage rule_stage_term_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_stage
    ADD CONSTRAINT rule_stage_term_id_fkey FOREIGN KEY (term_id) REFERENCES corpus.term(id);


--
-- Name: rule_station rule_station_rule_version_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_station
    ADD CONSTRAINT rule_station_rule_version_id_fkey FOREIGN KEY (rule_version_id) REFERENCES corpus.rule_version(id);


--
-- Name: rule_station rule_station_term_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_station
    ADD CONSTRAINT rule_station_term_id_fkey FOREIGN KEY (term_id) REFERENCES corpus.term(id);


--
-- Name: rule_territory rule_territory_rule_version_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_territory
    ADD CONSTRAINT rule_territory_rule_version_id_fkey FOREIGN KEY (rule_version_id) REFERENCES corpus.rule_version(id);


--
-- Name: rule_territory rule_territory_territory_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_territory
    ADD CONSTRAINT rule_territory_territory_id_fkey FOREIGN KEY (territory_id) REFERENCES ref.territory(id);


--
-- Name: rule_version rule_version_checked_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_version
    ADD CONSTRAINT rule_version_checked_by_fkey FOREIGN KEY (checked_by) REFERENCES core.app_user(id);


--
-- Name: rule_version rule_version_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_version
    ADD CONSTRAINT rule_version_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: rule_version rule_version_rule_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_version
    ADD CONSTRAINT rule_version_rule_id_fkey FOREIGN KEY (rule_id) REFERENCES corpus.rule(id);


--
-- Name: rule_version rule_version_supersedes_version_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_version
    ADD CONSTRAINT rule_version_supersedes_version_id_fkey FOREIGN KEY (supersedes_version_id) REFERENCES corpus.rule_version(id);


--
-- Name: rule_version rule_version_transcribed_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_version
    ADD CONSTRAINT rule_version_transcribed_by_fkey FOREIGN KEY (transcribed_by) REFERENCES core.app_user(id);


--
-- Name: rule_version rule_version_validated_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.rule_version
    ADD CONSTRAINT rule_version_validated_by_fkey FOREIGN KEY (validated_by) REFERENCES core.app_user(id);


--
-- Name: source_document source_document_attachment_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.source_document
    ADD CONSTRAINT source_document_attachment_id_fkey FOREIGN KEY (attachment_id) REFERENCES core.attachment(id);


--
-- Name: source_document source_document_checked_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.source_document
    ADD CONSTRAINT source_document_checked_by_fkey FOREIGN KEY (checked_by) REFERENCES core.app_user(id);


--
-- Name: source_document source_document_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.source_document
    ADD CONSTRAINT source_document_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: source_document source_document_parent_document_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.source_document
    ADD CONSTRAINT source_document_parent_document_id_fkey FOREIGN KEY (parent_document_id) REFERENCES corpus.source_document(id);


--
-- Name: source_document source_document_supersedes_document_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.source_document
    ADD CONSTRAINT source_document_supersedes_document_id_fkey FOREIGN KEY (supersedes_document_id) REFERENCES corpus.source_document(id);


--
-- Name: source_document source_document_transcribed_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.source_document
    ADD CONSTRAINT source_document_transcribed_by_fkey FOREIGN KEY (transcribed_by) REFERENCES core.app_user(id);


--
-- Name: source_document source_document_validated_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.source_document
    ADD CONSTRAINT source_document_validated_by_fkey FOREIGN KEY (validated_by) REFERENCES core.app_user(id);


--
-- Name: species_group_citation species_group_citation_citation_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.species_group_citation
    ADD CONSTRAINT species_group_citation_citation_id_fkey FOREIGN KEY (citation_id) REFERENCES corpus.citation(id);


--
-- Name: species_group_citation species_group_citation_species_group_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.species_group_citation
    ADD CONSTRAINT species_group_citation_species_group_id_fkey FOREIGN KEY (species_group_id) REFERENCES ref.species_group(id);


--
-- Name: term term_checked_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.term
    ADD CONSTRAINT term_checked_by_fkey FOREIGN KEY (checked_by) REFERENCES core.app_user(id);


--
-- Name: term term_citation_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.term
    ADD CONSTRAINT term_citation_id_fkey FOREIGN KEY (citation_id) REFERENCES corpus.citation(id);


--
-- Name: term term_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.term
    ADD CONSTRAINT term_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: term term_transcribed_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.term
    ADD CONSTRAINT term_transcribed_by_fkey FOREIGN KEY (transcribed_by) REFERENCES core.app_user(id);


--
-- Name: term term_validated_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.term
    ADD CONSTRAINT term_validated_by_fkey FOREIGN KEY (validated_by) REFERENCES core.app_user(id);


--
-- Name: term term_vocabulary_document_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.term
    ADD CONSTRAINT term_vocabulary_document_id_fkey FOREIGN KEY (vocabulary_document_id) REFERENCES corpus.source_document(id);


--
-- Name: variable variable_canonical_unit_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.variable
    ADD CONSTRAINT variable_canonical_unit_fkey FOREIGN KEY (canonical_unit) REFERENCES ref.unit(code);


--
-- Name: variable variable_checked_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.variable
    ADD CONSTRAINT variable_checked_by_fkey FOREIGN KEY (checked_by) REFERENCES core.app_user(id);


--
-- Name: variable variable_citation_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.variable
    ADD CONSTRAINT variable_citation_id_fkey FOREIGN KEY (citation_id) REFERENCES corpus.citation(id);


--
-- Name: variable variable_metric_code_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.variable
    ADD CONSTRAINT variable_metric_code_fkey FOREIGN KEY (metric_code) REFERENCES ref.metric(code);


--
-- Name: variable variable_organization_id_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.variable
    ADD CONSTRAINT variable_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: variable variable_transcribed_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.variable
    ADD CONSTRAINT variable_transcribed_by_fkey FOREIGN KEY (transcribed_by) REFERENCES core.app_user(id);


--
-- Name: variable variable_validated_by_fkey; Type: FK CONSTRAINT; Schema: corpus; Owner: -
--

ALTER TABLE ONLY corpus.variable
    ADD CONSTRAINT variable_validated_by_fkey FOREIGN KEY (validated_by) REFERENCES core.app_user(id);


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
-- Name: assignment_group assignment_group_decided_by_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.assignment_group
    ADD CONSTRAINT assignment_group_decided_by_fkey FOREIGN KEY (decided_by) REFERENCES core.app_user(id);


--
-- Name: assignment_group assignment_group_import_batch_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.assignment_group
    ADD CONSTRAINT assignment_group_import_batch_id_fkey FOREIGN KEY (import_batch_id) REFERENCES inv.import_batch(id);


--
-- Name: assignment_group assignment_group_plot_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.assignment_group
    ADD CONSTRAINT assignment_group_plot_id_property_id_fkey FOREIGN KEY (plot_id, property_id) REFERENCES inv.plot(id, property_id);


--
-- Name: assignment_group assignment_group_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.assignment_group
    ADD CONSTRAINT assignment_group_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: assignment_group assignment_group_stratum_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.assignment_group
    ADD CONSTRAINT assignment_group_stratum_id_property_id_fkey FOREIGN KEY (stratum_id, property_id) REFERENCES inv.stratum(id, property_id);


--
-- Name: assignment_target assignment_target_cadastral_parcel_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.assignment_target
    ADD CONSTRAINT assignment_target_cadastral_parcel_id_property_id_fkey FOREIGN KEY (cadastral_parcel_id, property_id) REFERENCES core.cadastral_parcel(id, property_id);


--
-- Name: assignment_target assignment_target_declared_stand_description_id_property_i_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.assignment_target
    ADD CONSTRAINT assignment_target_declared_stand_description_id_property_i_fkey FOREIGN KEY (declared_stand_description_id, property_id) REFERENCES core.declared_stand_description(id, property_id);


--
-- Name: assignment_target assignment_target_forest_parcel_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.assignment_target
    ADD CONSTRAINT assignment_target_forest_parcel_id_property_id_fkey FOREIGN KEY (forest_parcel_id, property_id) REFERENCES core.forest_parcel(id, property_id);


--
-- Name: assignment_target assignment_target_group_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.assignment_target
    ADD CONSTRAINT assignment_target_group_id_property_id_fkey FOREIGN KEY (group_id, property_id) REFERENCES inv.assignment_group(id, property_id);


--
-- Name: assignment_target assignment_target_management_unit_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.assignment_target
    ADD CONSTRAINT assignment_target_management_unit_id_property_id_fkey FOREIGN KEY (management_unit_id, property_id) REFERENCES core.management_unit(id, property_id);


--
-- Name: computation_result computation_result_dbh_class_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_result
    ADD CONSTRAINT computation_result_dbh_class_id_fkey FOREIGN KEY (dbh_class_id) REFERENCES ref.dbh_class(id);


--
-- Name: computation_result computation_result_estimator_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_result
    ADD CONSTRAINT computation_result_estimator_id_fkey FOREIGN KEY (estimator_id) REFERENCES ref.estimator_definition(id);


--
-- Name: computation_result computation_result_metric_code_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_result
    ADD CONSTRAINT computation_result_metric_code_fkey FOREIGN KEY (metric_code) REFERENCES ref.metric(code);


--
-- Name: computation_result computation_result_plot_revision_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_result
    ADD CONSTRAINT computation_result_plot_revision_id_campaign_id_fkey FOREIGN KEY (plot_revision_id, campaign_id) REFERENCES inv.plot_revision(id, campaign_id);


--
-- Name: computation_result computation_result_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_result
    ADD CONSTRAINT computation_result_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: computation_result computation_result_run_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_result
    ADD CONSTRAINT computation_result_run_id_campaign_id_fkey FOREIGN KEY (run_id, campaign_id) REFERENCES inv.computation_run(id, campaign_id);


--
-- Name: computation_result computation_result_species_code_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_result
    ADD CONSTRAINT computation_result_species_code_fkey FOREIGN KEY (species_code) REFERENCES ref.species(stable_code);


--
-- Name: computation_result computation_result_species_label_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_result
    ADD CONSTRAINT computation_result_species_label_id_organization_id_fkey FOREIGN KEY (species_label_id, organization_id) REFERENCES inv.species_label(id, organization_id);


--
-- Name: computation_result computation_result_stratum_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_result
    ADD CONSTRAINT computation_result_stratum_id_campaign_id_fkey FOREIGN KEY (stratum_id, campaign_id) REFERENCES inv.stratum(id, campaign_id);


--
-- Name: computation_result computation_result_unit_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_result
    ADD CONSTRAINT computation_result_unit_fkey FOREIGN KEY (unit) REFERENCES ref.unit(code);


--
-- Name: computation_run computation_run_campaign_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_run
    ADD CONSTRAINT computation_run_campaign_id_property_id_fkey FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign(id, property_id);


--
-- Name: computation_run computation_run_created_by_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_run
    ADD CONSTRAINT computation_run_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.app_user(id);


--
-- Name: computation_run computation_run_dbh_class_convention_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_run
    ADD CONSTRAINT computation_run_dbh_class_convention_id_fkey FOREIGN KEY (dbh_class_convention_id) REFERENCES ref.dbh_class_convention(id);


--
-- Name: computation_run computation_run_hdom_definition_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_run
    ADD CONSTRAINT computation_run_hdom_definition_id_fkey FOREIGN KEY (hdom_definition_id) REFERENCES ref.hdom_definition(id);


--
-- Name: computation_run computation_run_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.computation_run
    ADD CONSTRAINT computation_run_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: field_session field_session_campaign_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.field_session
    ADD CONSTRAINT field_session_campaign_id_property_id_fkey FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign(id, property_id);


--
-- Name: field_session field_session_import_batch_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.field_session
    ADD CONSTRAINT field_session_import_batch_id_campaign_id_fkey FOREIGN KEY (import_batch_id, campaign_id) REFERENCES inv.import_batch(id, campaign_id);


--
-- Name: field_session field_session_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.field_session
    ADD CONSTRAINT field_session_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: field_session field_session_protocol_version_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.field_session
    ADD CONSTRAINT field_session_protocol_version_id_fkey FOREIGN KEY (protocol_version_id) REFERENCES ref.inventory_protocol_version(id);


--
-- Name: historical_value historical_value_campaign_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.historical_value
    ADD CONSTRAINT historical_value_campaign_id_property_id_fkey FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign(id, property_id);


--
-- Name: historical_value historical_value_dbh_class_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.historical_value
    ADD CONSTRAINT historical_value_dbh_class_id_fkey FOREIGN KEY (dbh_class_id) REFERENCES ref.dbh_class(id);


--
-- Name: historical_value historical_value_import_batch_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.historical_value
    ADD CONSTRAINT historical_value_import_batch_id_campaign_id_fkey FOREIGN KEY (import_batch_id, campaign_id) REFERENCES inv.import_batch(id, campaign_id);


--
-- Name: historical_value historical_value_plot_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.historical_value
    ADD CONSTRAINT historical_value_plot_id_campaign_id_fkey FOREIGN KEY (plot_id, campaign_id) REFERENCES inv.plot(id, campaign_id);


--
-- Name: historical_value historical_value_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.historical_value
    ADD CONSTRAINT historical_value_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: historical_value historical_value_species_label_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.historical_value
    ADD CONSTRAINT historical_value_species_label_id_organization_id_fkey FOREIGN KEY (species_label_id, organization_id) REFERENCES inv.species_label(id, organization_id);


--
-- Name: historical_value historical_value_stratum_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.historical_value
    ADD CONSTRAINT historical_value_stratum_id_campaign_id_fkey FOREIGN KEY (stratum_id, campaign_id) REFERENCES inv.stratum(id, campaign_id);


--
-- Name: import_batch import_batch_campaign_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.import_batch
    ADD CONSTRAINT import_batch_campaign_id_property_id_fkey FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign(id, property_id);


--
-- Name: import_batch import_batch_imported_by_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.import_batch
    ADD CONSTRAINT import_batch_imported_by_fkey FOREIGN KEY (imported_by) REFERENCES core.app_user(id);


--
-- Name: import_batch import_batch_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.import_batch
    ADD CONSTRAINT import_batch_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: import_batch import_batch_source_attachment_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.import_batch
    ADD CONSTRAINT import_batch_source_attachment_id_fkey FOREIGN KEY (source_attachment_id) REFERENCES core.attachment(id);


--
-- Name: import_finding import_finding_campaign_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.import_finding
    ADD CONSTRAINT import_finding_campaign_id_property_id_fkey FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign(id, property_id);


--
-- Name: import_finding import_finding_import_batch_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.import_finding
    ADD CONSTRAINT import_finding_import_batch_id_campaign_id_fkey FOREIGN KEY (import_batch_id, campaign_id) REFERENCES inv.import_batch(id, campaign_id);


--
-- Name: import_finding import_finding_plot_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.import_finding
    ADD CONSTRAINT import_finding_plot_id_campaign_id_fkey FOREIGN KEY (plot_id, campaign_id) REFERENCES inv.plot(id, campaign_id);


--
-- Name: import_finding import_finding_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.import_finding
    ADD CONSTRAINT import_finding_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: import_finding import_finding_resolved_by_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.import_finding
    ADD CONSTRAINT import_finding_resolved_by_fkey FOREIGN KEY (resolved_by) REFERENCES core.app_user(id);


--
-- Name: import_finding import_finding_stratum_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.import_finding
    ADD CONSTRAINT import_finding_stratum_id_campaign_id_fkey FOREIGN KEY (stratum_id, campaign_id) REFERENCES inv.stratum(id, campaign_id);


--
-- Name: inventory_campaign inventory_campaign_primary_protocol_version_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.inventory_campaign
    ADD CONSTRAINT inventory_campaign_primary_protocol_version_id_fkey FOREIGN KEY (primary_protocol_version_id) REFERENCES ref.inventory_protocol_version(id);


--
-- Name: inventory_campaign inventory_campaign_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.inventory_campaign
    ADD CONSTRAINT inventory_campaign_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: inventory_campaign inventory_campaign_source_attachment_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.inventory_campaign
    ADD CONSTRAINT inventory_campaign_source_attachment_id_fkey FOREIGN KEY (source_attachment_id) REFERENCES core.attachment(id);


--
-- Name: plot_calculation_decision plot_calculation_decision_decided_by_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_calculation_decision
    ADD CONSTRAINT plot_calculation_decision_decided_by_fkey FOREIGN KEY (decided_by) REFERENCES core.app_user(id);


--
-- Name: plot_calculation_decision plot_calculation_decision_plot_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_calculation_decision
    ADD CONSTRAINT plot_calculation_decision_plot_id_property_id_fkey FOREIGN KEY (plot_id, property_id) REFERENCES inv.plot(id, property_id);


--
-- Name: plot_calculation_decision plot_calculation_decision_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_calculation_decision
    ADD CONSTRAINT plot_calculation_decision_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: plot plot_campaign_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot
    ADD CONSTRAINT plot_campaign_id_property_id_fkey FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign(id, property_id);


--
-- Name: plot_column plot_column_plot_revision_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_column
    ADD CONSTRAINT plot_column_plot_revision_id_property_id_fkey FOREIGN KEY (plot_revision_id, property_id) REFERENCES inv.plot_revision(id, property_id);


--
-- Name: plot_column plot_column_species_label_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_column
    ADD CONSTRAINT plot_column_species_label_id_organization_id_fkey FOREIGN KEY (species_label_id, organization_id) REFERENCES inv.species_label(id, organization_id);


--
-- Name: plot plot_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot
    ADD CONSTRAINT plot_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: plot_revision plot_revision_field_session_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_revision
    ADD CONSTRAINT plot_revision_field_session_id_campaign_id_fkey FOREIGN KEY (field_session_id, campaign_id) REFERENCES inv.field_session(id, campaign_id);


--
-- Name: plot_revision plot_revision_import_batch_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_revision
    ADD CONSTRAINT plot_revision_import_batch_id_campaign_id_fkey FOREIGN KEY (import_batch_id, campaign_id) REFERENCES inv.import_batch(id, campaign_id);


--
-- Name: plot_revision plot_revision_plot_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_revision
    ADD CONSTRAINT plot_revision_plot_id_campaign_id_fkey FOREIGN KEY (plot_id, campaign_id) REFERENCES inv.plot(id, campaign_id);


--
-- Name: plot_revision plot_revision_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_revision
    ADD CONSTRAINT plot_revision_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: plot_revision plot_revision_protocol_version_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_revision
    ADD CONSTRAINT plot_revision_protocol_version_id_fkey FOREIGN KEY (protocol_version_id) REFERENCES ref.inventory_protocol_version(id);


--
-- Name: plot_revision plot_revision_source_attachment_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_revision
    ADD CONSTRAINT plot_revision_source_attachment_id_fkey FOREIGN KEY (source_attachment_id) REFERENCES core.attachment(id);


--
-- Name: plot_revision plot_revision_stratum_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_revision
    ADD CONSTRAINT plot_revision_stratum_id_campaign_id_fkey FOREIGN KEY (stratum_id, campaign_id) REFERENCES inv.stratum(id, campaign_id);


--
-- Name: plot_revision plot_revision_supersedes_revision_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.plot_revision
    ADD CONSTRAINT plot_revision_supersedes_revision_id_fkey FOREIGN KEY (supersedes_revision_id) REFERENCES inv.plot_revision(id);


--
-- Name: result_validation result_validation_decided_by_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.result_validation
    ADD CONSTRAINT result_validation_decided_by_fkey FOREIGN KEY (decided_by) REFERENCES core.app_user(id);


--
-- Name: result_validation result_validation_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.result_validation
    ADD CONSTRAINT result_validation_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: result_validation result_validation_result_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.result_validation
    ADD CONSTRAINT result_validation_result_id_fkey FOREIGN KEY (result_id) REFERENCES inv.computation_result(id);


--
-- Name: result_validation result_validation_run_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.result_validation
    ADD CONSTRAINT result_validation_run_id_fkey FOREIGN KEY (run_id) REFERENCES inv.computation_run(id);


--
-- Name: species_label_interpretation species_label_interpretation_decided_by_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.species_label_interpretation
    ADD CONSTRAINT species_label_interpretation_decided_by_fkey FOREIGN KEY (decided_by) REFERENCES core.app_user(id);


--
-- Name: species_label_interpretation species_label_interpretation_species_code_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.species_label_interpretation
    ADD CONSTRAINT species_label_interpretation_species_code_fkey FOREIGN KEY (species_code) REFERENCES ref.species(stable_code);


--
-- Name: species_label_interpretation species_label_interpretation_species_label_id_organization_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.species_label_interpretation
    ADD CONSTRAINT species_label_interpretation_species_label_id_organization_fkey FOREIGN KEY (species_label_id, organization_id) REFERENCES inv.species_label(id, organization_id);


--
-- Name: species_label species_label_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.species_label
    ADD CONSTRAINT species_label_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: stratum stratum_campaign_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.stratum
    ADD CONSTRAINT stratum_campaign_id_property_id_fkey FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign(id, property_id);


--
-- Name: stratum stratum_import_batch_id_campaign_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.stratum
    ADD CONSTRAINT stratum_import_batch_id_campaign_id_fkey FOREIGN KEY (import_batch_id, campaign_id) REFERENCES inv.import_batch(id, campaign_id);


--
-- Name: stratum stratum_property_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.stratum
    ADD CONSTRAINT stratum_property_id_organization_id_fkey FOREIGN KEY (property_id, organization_id) REFERENCES core.property(id, organization_id);


--
-- Name: stratum stratum_protocol_version_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.stratum
    ADD CONSTRAINT stratum_protocol_version_id_fkey FOREIGN KEY (protocol_version_id) REFERENCES ref.inventory_protocol_version(id);


--
-- Name: tally tally_dbh_class_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.tally
    ADD CONSTRAINT tally_dbh_class_id_fkey FOREIGN KEY (dbh_class_id) REFERENCES ref.dbh_class(id);


--
-- Name: tally tally_plot_revision_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.tally
    ADD CONSTRAINT tally_plot_revision_id_property_id_fkey FOREIGN KEY (plot_revision_id, property_id) REFERENCES inv.plot_revision(id, property_id);


--
-- Name: tally tally_plot_revision_id_species_label_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.tally
    ADD CONSTRAINT tally_plot_revision_id_species_label_id_fkey FOREIGN KEY (plot_revision_id, species_label_id) REFERENCES inv.plot_column(plot_revision_id, species_label_id);


--
-- Name: tree_measurement tree_measurement_plot_revision_id_property_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.tree_measurement
    ADD CONSTRAINT tree_measurement_plot_revision_id_property_id_fkey FOREIGN KEY (plot_revision_id, property_id) REFERENCES inv.plot_revision(id, property_id);


--
-- Name: tree_measurement tree_measurement_species_label_id_organization_id_fkey; Type: FK CONSTRAINT; Schema: inv; Owner: -
--

ALTER TABLE ONLY inv.tree_measurement
    ADD CONSTRAINT tree_measurement_species_label_id_organization_id_fkey FOREIGN KEY (species_label_id, organization_id) REFERENCES inv.species_label(id, organization_id);


--
-- Name: dbh_class_convention dbh_class_convention_created_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class_convention
    ADD CONSTRAINT dbh_class_convention_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.app_user(id);


--
-- Name: dbh_class_convention dbh_class_convention_organization_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class_convention
    ADD CONSTRAINT dbh_class_convention_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: dbh_class_convention dbh_class_convention_scheme_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class_convention
    ADD CONSTRAINT dbh_class_convention_scheme_id_fkey FOREIGN KEY (scheme_id) REFERENCES ref.dbh_class_scheme(id);


--
-- Name: dbh_class_convention dbh_class_convention_validated_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class_convention
    ADD CONSTRAINT dbh_class_convention_validated_by_fkey FOREIGN KEY (validated_by) REFERENCES core.app_user(id);


--
-- Name: dbh_class_convention_value dbh_class_convention_value_convention_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class_convention_value
    ADD CONSTRAINT dbh_class_convention_value_convention_id_fkey FOREIGN KEY (convention_id) REFERENCES ref.dbh_class_convention(id);


--
-- Name: dbh_class_convention_value dbh_class_convention_value_dbh_class_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class_convention_value
    ADD CONSTRAINT dbh_class_convention_value_dbh_class_id_fkey FOREIGN KEY (dbh_class_id) REFERENCES ref.dbh_class(id);


--
-- Name: dbh_class_scheme dbh_class_scheme_created_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class_scheme
    ADD CONSTRAINT dbh_class_scheme_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.app_user(id);


--
-- Name: dbh_class dbh_class_scheme_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class
    ADD CONSTRAINT dbh_class_scheme_id_fkey FOREIGN KEY (scheme_id) REFERENCES ref.dbh_class_scheme(id);


--
-- Name: dbh_class_scheme dbh_class_scheme_organization_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.dbh_class_scheme
    ADD CONSTRAINT dbh_class_scheme_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: estimator_definition estimator_definition_created_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.estimator_definition
    ADD CONSTRAINT estimator_definition_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.app_user(id);


--
-- Name: estimator_definition estimator_definition_organization_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.estimator_definition
    ADD CONSTRAINT estimator_definition_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: hdom_definition hdom_definition_created_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.hdom_definition
    ADD CONSTRAINT hdom_definition_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.app_user(id);


--
-- Name: hdom_definition hdom_definition_organization_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.hdom_definition
    ADD CONSTRAINT hdom_definition_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: inventory_protocol inventory_protocol_created_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.inventory_protocol
    ADD CONSTRAINT inventory_protocol_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.app_user(id);


--
-- Name: inventory_protocol inventory_protocol_organization_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.inventory_protocol
    ADD CONSTRAINT inventory_protocol_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: inventory_protocol_version inventory_protocol_version_created_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.inventory_protocol_version
    ADD CONSTRAINT inventory_protocol_version_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.app_user(id);


--
-- Name: inventory_protocol_version inventory_protocol_version_dbh_class_scheme_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.inventory_protocol_version
    ADD CONSTRAINT inventory_protocol_version_dbh_class_scheme_id_fkey FOREIGN KEY (dbh_class_scheme_id) REFERENCES ref.dbh_class_scheme(id);


--
-- Name: inventory_protocol_version inventory_protocol_version_hdom_definition_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.inventory_protocol_version
    ADD CONSTRAINT inventory_protocol_version_hdom_definition_id_fkey FOREIGN KEY (hdom_definition_id) REFERENCES ref.hdom_definition(id);


--
-- Name: inventory_protocol_version inventory_protocol_version_historical_estimator_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.inventory_protocol_version
    ADD CONSTRAINT inventory_protocol_version_historical_estimator_id_fkey FOREIGN KEY (historical_estimator_id) REFERENCES ref.estimator_definition(id);


--
-- Name: inventory_protocol_version inventory_protocol_version_organization_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.inventory_protocol_version
    ADD CONSTRAINT inventory_protocol_version_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: inventory_protocol_version inventory_protocol_version_protocol_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.inventory_protocol_version
    ADD CONSTRAINT inventory_protocol_version_protocol_id_fkey FOREIGN KEY (protocol_id) REFERENCES ref.inventory_protocol(id);


--
-- Name: metric metric_canonical_unit_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.metric
    ADD CONSTRAINT metric_canonical_unit_fkey FOREIGN KEY (canonical_unit) REFERENCES ref.unit(code);


--
-- Name: protocol_version_decision protocol_version_decision_decided_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.protocol_version_decision
    ADD CONSTRAINT protocol_version_decision_decided_by_fkey FOREIGN KEY (decided_by) REFERENCES core.app_user(id);


--
-- Name: protocol_version_decision protocol_version_decision_protocol_version_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.protocol_version_decision
    ADD CONSTRAINT protocol_version_decision_protocol_version_id_fkey FOREIGN KEY (protocol_version_id) REFERENCES ref.inventory_protocol_version(id);


--
-- Name: species_group species_group_checked_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_group
    ADD CONSTRAINT species_group_checked_by_fkey FOREIGN KEY (checked_by) REFERENCES core.app_user(id);


--
-- Name: species_group_member species_group_member_group_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_group_member
    ADD CONSTRAINT species_group_member_group_id_fkey FOREIGN KEY (group_id) REFERENCES ref.species_group(id);


--
-- Name: species_group_member species_group_member_species_code_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_group_member
    ADD CONSTRAINT species_group_member_species_code_fkey FOREIGN KEY (species_code) REFERENCES ref.species(stable_code);


--
-- Name: species_group species_group_organization_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_group
    ADD CONSTRAINT species_group_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: species_group species_group_transcribed_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_group
    ADD CONSTRAINT species_group_transcribed_by_fkey FOREIGN KEY (transcribed_by) REFERENCES core.app_user(id);


--
-- Name: species_group species_group_validated_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.species_group
    ADD CONSTRAINT species_group_validated_by_fkey FOREIGN KEY (validated_by) REFERENCES core.app_user(id);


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
-- Name: territory_relation territory_relation_object_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.territory_relation
    ADD CONSTRAINT territory_relation_object_id_fkey FOREIGN KEY (object_id) REFERENCES ref.territory(id);


--
-- Name: territory_relation territory_relation_subject_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.territory_relation
    ADD CONSTRAINT territory_relation_subject_id_fkey FOREIGN KEY (subject_id) REFERENCES ref.territory(id);


--
-- Name: typology typology_created_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.typology
    ADD CONSTRAINT typology_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.app_user(id);


--
-- Name: typology typology_organization_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.typology
    ADD CONSTRAINT typology_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: typology_type typology_type_typology_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.typology_type
    ADD CONSTRAINT typology_type_typology_id_fkey FOREIGN KEY (typology_id) REFERENCES ref.typology(id);


--
-- Name: volume_tariff volume_tariff_created_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.volume_tariff
    ADD CONSTRAINT volume_tariff_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.app_user(id);


--
-- Name: volume_tariff volume_tariff_organization_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.volume_tariff
    ADD CONSTRAINT volume_tariff_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: volume_tariff_version volume_tariff_version_created_by_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.volume_tariff_version
    ADD CONSTRAINT volume_tariff_version_created_by_fkey FOREIGN KEY (created_by) REFERENCES core.app_user(id);


--
-- Name: volume_tariff_version volume_tariff_version_organization_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.volume_tariff_version
    ADD CONSTRAINT volume_tariff_version_organization_id_fkey FOREIGN KEY (organization_id) REFERENCES core.organization(id);


--
-- Name: volume_tariff_version volume_tariff_version_output_unit_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.volume_tariff_version
    ADD CONSTRAINT volume_tariff_version_output_unit_fkey FOREIGN KEY (output_unit) REFERENCES ref.unit(code);


--
-- Name: volume_tariff_version volume_tariff_version_tariff_id_fkey; Type: FK CONSTRAINT; Schema: ref; Owner: -
--

ALTER TABLE ONLY ref.volume_tariff_version
    ADD CONSTRAINT volume_tariff_version_tariff_id_fkey FOREIGN KEY (tariff_id) REFERENCES ref.volume_tariff(id);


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
-- Name: declared_stand_description; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.declared_stand_description ENABLE ROW LEVEL SECURITY;

--
-- Name: declared_stand_value; Type: ROW SECURITY; Schema: core; Owner: -
--

ALTER TABLE core.declared_stand_value ENABLE ROW LEVEL SECURITY;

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
-- Name: declared_stand_description owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.declared_stand_description TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: declared_stand_value owner_all; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY owner_all ON core.declared_stand_value TO foret_owner USING (true) WITH CHECK (true);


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
-- Name: declared_stand_description tenant_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_delete ON core.declared_stand_description FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: declared_stand_value tenant_delete; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_delete ON core.declared_stand_value FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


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
-- Name: declared_stand_description tenant_insert; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_insert ON core.declared_stand_description FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: declared_stand_value tenant_insert; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_insert ON core.declared_stand_value FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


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
-- Name: declared_stand_description tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.declared_stand_description FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: declared_stand_value tenant_read; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_read ON core.declared_stand_value FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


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
-- Name: declared_stand_description tenant_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_update ON core.declared_stand_description FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: declared_stand_value tenant_update; Type: POLICY; Schema: core; Owner: -
--

CREATE POLICY tenant_update ON core.declared_stand_value FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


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
-- Name: citation; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.citation ENABLE ROW LEVEL SECURITY;

--
-- Name: conformity_conflict; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.conformity_conflict ENABLE ROW LEVEL SECURITY;

--
-- Name: citation delete_transcriber; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY delete_transcriber ON corpus.citation FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND corpus.has_capability(organization_id, 'transcriber'::text)));


--
-- Name: rule_version delete_transcriber; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY delete_transcriber ON corpus.rule_version FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND corpus.has_capability(organization_id, 'transcriber'::text)));


--
-- Name: source_document delete_transcriber; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY delete_transcriber ON corpus.source_document FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND corpus.has_capability(organization_id, 'transcriber'::text)));


--
-- Name: term delete_transcriber; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY delete_transcriber ON corpus.term FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND corpus.has_capability(organization_id, 'transcriber'::text)));


--
-- Name: variable delete_transcriber; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY delete_transcriber ON corpus.variable FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND corpus.has_capability(organization_id, 'transcriber'::text)));


--
-- Name: document_link; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.document_link ENABLE ROW LEVEL SECURITY;

--
-- Name: document_territory; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.document_territory ENABLE ROW LEVEL SECURITY;

--
-- Name: reviewer_grant grant_org; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY grant_org ON corpus.reviewer_grant FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: rule_relation insert_org; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY insert_org ON corpus.rule_relation FOR INSERT TO foret_app WITH CHECK (true);


--
-- Name: citation insert_transcriber; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY insert_transcriber ON corpus.citation FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND corpus.has_capability(organization_id, 'transcriber'::text)));


--
-- Name: rule insert_transcriber; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY insert_transcriber ON corpus.rule FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND (rule_family <> 'manager_decision'::text) AND corpus.has_capability(organization_id, 'transcriber'::text)));


--
-- Name: rule_version insert_transcriber; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY insert_transcriber ON corpus.rule_version FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND corpus.has_capability(organization_id, 'transcriber'::text)));


--
-- Name: source_document insert_transcriber; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY insert_transcriber ON corpus.source_document FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND corpus.has_capability(organization_id, 'transcriber'::text)));


--
-- Name: term insert_transcriber; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY insert_transcriber ON corpus.term FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND corpus.has_capability(organization_id, 'transcriber'::text)));


--
-- Name: variable insert_transcriber; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY insert_transcriber ON corpus.variable FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND corpus.has_capability(organization_id, 'transcriber'::text)));


--
-- Name: manager_decision; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.manager_decision ENABLE ROW LEVEL SECURITY;

--
-- Name: citation owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.citation TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: conformity_conflict owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.conformity_conflict TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: document_link owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.document_link TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: document_territory owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.document_territory TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: manager_decision owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.manager_decision TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: promotion owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.promotion TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: review_event owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.review_event TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: review_policy owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.review_policy TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: reviewer_grant owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.reviewer_grant TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: rule owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.rule TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: rule_citation owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.rule_citation TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: rule_parameter owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.rule_parameter TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: rule_relation owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.rule_relation TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: rule_species owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.rule_species TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: rule_species_group owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.rule_species_group TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: rule_stage owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.rule_stage TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: rule_station owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.rule_station TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: rule_territory owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.rule_territory TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: rule_version owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.rule_version TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: source_document owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.source_document TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: species_group_citation owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.species_group_citation TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: term owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.term TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: variable owner_all; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY owner_all ON corpus.variable TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: promotion; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.promotion ENABLE ROW LEVEL SECURITY;

--
-- Name: citation read_active; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_active ON corpus.citation FOR SELECT TO foret_app USING ((((status = 'ACTIVE'::text) AND ((organization_id IS NULL) OR (organization_id = app.current_org_id()))) OR corpus.can_review_scope(organization_id)));


--
-- Name: rule_version read_active; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_active ON corpus.rule_version FOR SELECT TO foret_app USING ((((status = 'ACTIVE'::text) AND ((organization_id IS NULL) OR (organization_id = app.current_org_id()))) OR corpus.can_review_scope(organization_id)));


--
-- Name: source_document read_active; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_active ON corpus.source_document FOR SELECT TO foret_app USING ((((status = 'ACTIVE'::text) AND ((organization_id IS NULL) OR (organization_id = app.current_org_id()))) OR corpus.can_review_scope(organization_id)));


--
-- Name: term read_active; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_active ON corpus.term FOR SELECT TO foret_app USING ((((status = 'ACTIVE'::text) AND ((organization_id IS NULL) OR (organization_id = app.current_org_id()))) OR corpus.can_review_scope(organization_id)));


--
-- Name: variable read_active; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_active ON corpus.variable FOR SELECT TO foret_app USING ((((status = 'ACTIVE'::text) AND ((organization_id IS NULL) OR (organization_id = app.current_org_id()))) OR corpus.can_review_scope(organization_id)));


--
-- Name: rule_relation read_from; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_from ON corpus.rule_relation FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version v
  WHERE (v.id = rule_relation.from_version_id))));


--
-- Name: conformity_conflict read_org; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_org ON corpus.conformity_conflict FOR SELECT TO foret_app USING ((organization_id = app.current_org_id()));


--
-- Name: manager_decision read_org; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_org ON corpus.manager_decision FOR SELECT TO foret_app USING ((organization_id = app.current_org_id()));


--
-- Name: reviewer_grant read_own; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_own ON corpus.reviewer_grant FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) OR ((organization_id IS NULL) AND (user_id = app.current_user_id()))));


--
-- Name: document_link read_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_parent ON corpus.document_link FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.source_document p
  WHERE (p.id = document_link.from_document_id))));


--
-- Name: document_territory read_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_parent ON corpus.document_territory FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.source_document p
  WHERE (p.id = document_territory.document_id))));


--
-- Name: rule_citation read_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_parent ON corpus.rule_citation FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE (p.id = rule_citation.rule_version_id))));


--
-- Name: rule_parameter read_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_parent ON corpus.rule_parameter FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE (p.id = rule_parameter.rule_version_id))));


--
-- Name: rule_species read_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_parent ON corpus.rule_species FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE (p.id = rule_species.rule_version_id))));


--
-- Name: rule_species_group read_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_parent ON corpus.rule_species_group FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE (p.id = rule_species_group.rule_version_id))));


--
-- Name: rule_stage read_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_parent ON corpus.rule_stage FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE (p.id = rule_stage.rule_version_id))));


--
-- Name: rule_station read_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_parent ON corpus.rule_station FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE (p.id = rule_station.rule_version_id))));


--
-- Name: rule_territory read_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_parent ON corpus.rule_territory FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE (p.id = rule_territory.rule_version_id))));


--
-- Name: species_group_citation read_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_parent ON corpus.species_group_citation FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM ref.species_group p
  WHERE (p.id = species_group_citation.species_group_id))));


--
-- Name: promotion read_scope; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_scope ON corpus.promotion FOR SELECT TO foret_app USING (((source_organization_id = app.current_org_id()) OR corpus.can_review_scope(NULL::uuid)));


--
-- Name: review_event read_scope; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_scope ON corpus.review_event FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) OR ((organization_id IS NULL) AND corpus.can_review_scope(NULL::uuid))));


--
-- Name: review_policy read_scope; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_scope ON corpus.review_policy FOR SELECT TO foret_app USING (((organization_id IS NULL) OR (organization_id = app.current_org_id())));


--
-- Name: rule read_scope; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY read_scope ON corpus.rule FOR SELECT TO foret_app USING (((organization_id IS NULL) OR (organization_id = app.current_org_id())));


--
-- Name: review_event; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.review_event ENABLE ROW LEVEL SECURITY;

--
-- Name: review_policy; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.review_policy ENABLE ROW LEVEL SECURITY;

--
-- Name: reviewer_grant; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.reviewer_grant ENABLE ROW LEVEL SECURITY;

--
-- Name: reviewer_grant revoke_org; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY revoke_org ON corpus.reviewer_grant FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: rule; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.rule ENABLE ROW LEVEL SECURITY;

--
-- Name: rule_citation; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.rule_citation ENABLE ROW LEVEL SECURITY;

--
-- Name: rule_parameter; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.rule_parameter ENABLE ROW LEVEL SECURITY;

--
-- Name: rule_relation; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.rule_relation ENABLE ROW LEVEL SECURITY;

--
-- Name: rule_species; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.rule_species ENABLE ROW LEVEL SECURITY;

--
-- Name: rule_species_group; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.rule_species_group ENABLE ROW LEVEL SECURITY;

--
-- Name: rule_stage; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.rule_stage ENABLE ROW LEVEL SECURITY;

--
-- Name: rule_station; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.rule_station ENABLE ROW LEVEL SECURITY;

--
-- Name: rule_territory; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.rule_territory ENABLE ROW LEVEL SECURITY;

--
-- Name: rule_version; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.rule_version ENABLE ROW LEVEL SECURITY;

--
-- Name: review_policy set_org; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY set_org ON corpus.review_policy FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: source_document; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.source_document ENABLE ROW LEVEL SECURITY;

--
-- Name: species_group_citation; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.species_group_citation ENABLE ROW LEVEL SECURITY;

--
-- Name: term; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.term ENABLE ROW LEVEL SECURITY;

--
-- Name: citation update_reviewer; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY update_reviewer ON corpus.citation FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND corpus.can_review_scope(organization_id))) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: rule_version update_reviewer; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY update_reviewer ON corpus.rule_version FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND corpus.can_review_scope(organization_id))) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: source_document update_reviewer; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY update_reviewer ON corpus.source_document FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND corpus.can_review_scope(organization_id))) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: term update_reviewer; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY update_reviewer ON corpus.term FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND corpus.can_review_scope(organization_id))) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: variable update_reviewer; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY update_reviewer ON corpus.variable FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND corpus.can_review_scope(organization_id))) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: variable; Type: ROW SECURITY; Schema: corpus; Owner: -
--

ALTER TABLE corpus.variable ENABLE ROW LEVEL SECURITY;

--
-- Name: document_link write_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY write_parent ON corpus.document_link TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.source_document p
  WHERE ((p.id = document_link.from_document_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM corpus.source_document p
  WHERE ((p.id = document_link.from_document_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text)))));


--
-- Name: document_territory write_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY write_parent ON corpus.document_territory TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.source_document p
  WHERE ((p.id = document_territory.document_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM corpus.source_document p
  WHERE ((p.id = document_territory.document_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text)))));


--
-- Name: rule_citation write_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY write_parent ON corpus.rule_citation TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_citation.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_citation.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text)))));


--
-- Name: rule_parameter write_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY write_parent ON corpus.rule_parameter TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_parameter.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_parameter.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text)))));


--
-- Name: rule_species write_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY write_parent ON corpus.rule_species TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_species.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_species.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text)))));


--
-- Name: rule_species_group write_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY write_parent ON corpus.rule_species_group TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_species_group.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_species_group.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text)))));


--
-- Name: rule_stage write_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY write_parent ON corpus.rule_stage TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_stage.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_stage.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text)))));


--
-- Name: rule_station write_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY write_parent ON corpus.rule_station TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_station.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_station.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text)))));


--
-- Name: rule_territory write_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY write_parent ON corpus.rule_territory TO foret_app USING ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_territory.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM corpus.rule_version p
  WHERE ((p.id = rule_territory.rule_version_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text)))));


--
-- Name: species_group_citation write_parent; Type: POLICY; Schema: corpus; Owner: -
--

CREATE POLICY write_parent ON corpus.species_group_citation TO foret_app USING ((EXISTS ( SELECT 1
   FROM ref.species_group p
  WHERE ((p.id = species_group_citation.species_group_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM ref.species_group p
  WHERE ((p.id = species_group_citation.species_group_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text)))));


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
-- Name: assignment_group; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.assignment_group ENABLE ROW LEVEL SECURITY;

--
-- Name: assignment_target; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.assignment_target ENABLE ROW LEVEL SECURITY;

--
-- Name: computation_result; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.computation_result ENABLE ROW LEVEL SECURITY;

--
-- Name: computation_run; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.computation_run ENABLE ROW LEVEL SECURITY;

--
-- Name: field_session; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.field_session ENABLE ROW LEVEL SECURITY;

--
-- Name: historical_value; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.historical_value ENABLE ROW LEVEL SECURITY;

--
-- Name: import_batch; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.import_batch ENABLE ROW LEVEL SECURITY;

--
-- Name: import_finding; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.import_finding ENABLE ROW LEVEL SECURITY;

--
-- Name: inventory_campaign; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.inventory_campaign ENABLE ROW LEVEL SECURITY;

--
-- Name: species_label org_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY org_insert ON inv.species_label FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_write()));


--
-- Name: species_label_interpretation org_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY org_insert ON inv.species_label_interpretation FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_write()));


--
-- Name: species_label org_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY org_read ON inv.species_label FOR SELECT TO foret_app USING ((organization_id = app.current_org_id()));


--
-- Name: species_label_interpretation org_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY org_read ON inv.species_label_interpretation FOR SELECT TO foret_app USING ((organization_id = app.current_org_id()));


--
-- Name: species_label org_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY org_update ON inv.species_label FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_write())) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: species_label_interpretation org_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY org_update ON inv.species_label_interpretation FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_write())) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: assignment_group owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.assignment_group TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: assignment_target owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.assignment_target TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: computation_result owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.computation_result TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: computation_run owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.computation_run TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: field_session owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.field_session TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: historical_value owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.historical_value TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: import_batch owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.import_batch TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: import_finding owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.import_finding TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: inventory_campaign owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.inventory_campaign TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: plot owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.plot TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: plot_calculation_decision owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.plot_calculation_decision TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: plot_column owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.plot_column TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: plot_revision owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.plot_revision TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: result_validation owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.result_validation TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: species_label owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.species_label TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: species_label_interpretation owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.species_label_interpretation TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: stratum owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.stratum TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: tally owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.tally TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: tree_measurement owner_all; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY owner_all ON inv.tree_measurement TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: plot; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.plot ENABLE ROW LEVEL SECURITY;

--
-- Name: plot_calculation_decision; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.plot_calculation_decision ENABLE ROW LEVEL SECURITY;

--
-- Name: plot_column; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.plot_column ENABLE ROW LEVEL SECURITY;

--
-- Name: plot_revision; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.plot_revision ENABLE ROW LEVEL SECURITY;

--
-- Name: result_validation; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.result_validation ENABLE ROW LEVEL SECURITY;

--
-- Name: species_label; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.species_label ENABLE ROW LEVEL SECURITY;

--
-- Name: species_label_interpretation; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.species_label_interpretation ENABLE ROW LEVEL SECURITY;

--
-- Name: stratum; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.stratum ENABLE ROW LEVEL SECURITY;

--
-- Name: tally; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.tally ENABLE ROW LEVEL SECURITY;

--
-- Name: assignment_group tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.assignment_group FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: assignment_target tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.assignment_target FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: computation_result tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.computation_result FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: computation_run tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.computation_run FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: field_session tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.field_session FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: historical_value tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.historical_value FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: import_batch tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.import_batch FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: import_finding tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.import_finding FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: inventory_campaign tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.inventory_campaign FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: plot tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.plot FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: plot_calculation_decision tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.plot_calculation_decision FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: plot_column tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.plot_column FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: plot_revision tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.plot_revision FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: result_validation tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.result_validation FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: stratum tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.stratum FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: tally tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.tally FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: tree_measurement tenant_delete; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_delete ON inv.tree_measurement FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: assignment_group tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.assignment_group FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: assignment_target tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.assignment_target FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: computation_result tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.computation_result FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: computation_run tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.computation_run FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: field_session tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.field_session FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: historical_value tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.historical_value FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: import_batch tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.import_batch FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: import_finding tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.import_finding FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: inventory_campaign tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.inventory_campaign FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: plot tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.plot FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: plot_calculation_decision tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.plot_calculation_decision FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: plot_column tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.plot_column FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: plot_revision tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.plot_revision FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: result_validation tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.result_validation FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: stratum tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.stratum FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: tally tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.tally FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: tree_measurement tenant_insert; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_insert ON inv.tree_measurement FOR INSERT TO foret_app WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: assignment_group tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.assignment_group FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: assignment_target tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.assignment_target FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: computation_result tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.computation_result FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: computation_run tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.computation_run FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: field_session tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.field_session FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: historical_value tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.historical_value FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: import_batch tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.import_batch FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: import_finding tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.import_finding FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: inventory_campaign tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.inventory_campaign FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: plot tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.plot FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: plot_calculation_decision tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.plot_calculation_decision FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: plot_column tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.plot_column FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: plot_revision tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.plot_revision FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: result_validation tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.result_validation FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: stratum tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.stratum FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: tally tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.tally FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: tree_measurement tenant_read; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_read ON inv.tree_measurement FOR SELECT TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id)));


--
-- Name: assignment_group tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.assignment_group FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: assignment_target tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.assignment_target FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: computation_result tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.computation_result FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: computation_run tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.computation_run FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: field_session tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.field_session FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: historical_value tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.historical_value FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: import_batch tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.import_batch FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: import_finding tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.import_finding FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: inventory_campaign tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.inventory_campaign FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: plot tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.plot FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: plot_calculation_decision tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.plot_calculation_decision FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: plot_column tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.plot_column FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: plot_revision tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.plot_revision FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: result_validation tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.result_validation FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: stratum tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.stratum FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: tally tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.tally FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: tree_measurement tenant_update; Type: POLICY; Schema: inv; Owner: -
--

CREATE POLICY tenant_update ON inv.tree_measurement FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text))) WITH CHECK (((organization_id = app.current_org_id()) AND app.can_access_property(property_id, 'write'::text)));


--
-- Name: tree_measurement; Type: ROW SECURITY; Schema: inv; Owner: -
--

ALTER TABLE inv.tree_measurement ENABLE ROW LEVEL SECURITY;

--
-- Name: dbh_class; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.dbh_class ENABLE ROW LEVEL SECURITY;

--
-- Name: dbh_class_convention; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.dbh_class_convention ENABLE ROW LEVEL SECURITY;

--
-- Name: dbh_class_convention_value; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.dbh_class_convention_value ENABLE ROW LEVEL SECURITY;

--
-- Name: dbh_class_scheme; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.dbh_class_scheme ENABLE ROW LEVEL SECURITY;

--
-- Name: dbh_class_convention delete_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY delete_org ON ref.dbh_class_convention FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: dbh_class_scheme delete_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY delete_org ON ref.dbh_class_scheme FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: estimator_definition delete_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY delete_org ON ref.estimator_definition FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: hdom_definition delete_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY delete_org ON ref.hdom_definition FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: inventory_protocol delete_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY delete_org ON ref.inventory_protocol FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: inventory_protocol_version delete_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY delete_org ON ref.inventory_protocol_version FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: typology delete_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY delete_org ON ref.typology FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: volume_tariff delete_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY delete_org ON ref.volume_tariff FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: volume_tariff_version delete_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY delete_org ON ref.volume_tariff_version FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: species_group delete_transcriber; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY delete_transcriber ON ref.species_group FOR DELETE TO foret_app USING (((organization_id = app.current_org_id()) AND corpus.has_capability(organization_id, 'transcriber'::text)));


--
-- Name: estimator_definition; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.estimator_definition ENABLE ROW LEVEL SECURITY;

--
-- Name: hdom_definition; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.hdom_definition ENABLE ROW LEVEL SECURITY;

--
-- Name: species_group insert_transcriber; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY insert_transcriber ON ref.species_group FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND corpus.has_capability(organization_id, 'transcriber'::text)));


--
-- Name: inventory_protocol; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.inventory_protocol ENABLE ROW LEVEL SECURITY;

--
-- Name: inventory_protocol_version; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.inventory_protocol_version ENABLE ROW LEVEL SECURITY;

--
-- Name: dbh_class owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.dbh_class TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: dbh_class_convention owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.dbh_class_convention TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: dbh_class_convention_value owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.dbh_class_convention_value TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: dbh_class_scheme owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.dbh_class_scheme TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: estimator_definition owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.estimator_definition TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: hdom_definition owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.hdom_definition TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: inventory_protocol owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.inventory_protocol TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: inventory_protocol_version owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.inventory_protocol_version TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: protocol_version_decision owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.protocol_version_decision TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: species_group owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.species_group TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: species_group_member owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.species_group_member TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: typology owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.typology TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: typology_type owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.typology_type TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: volume_tariff owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.volume_tariff TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: volume_tariff_version owner_all; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY owner_all ON ref.volume_tariff_version TO foret_owner USING (true) WITH CHECK (true);


--
-- Name: protocol_version_decision; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.protocol_version_decision ENABLE ROW LEVEL SECURITY;

--
-- Name: species_group read_active; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_active ON ref.species_group FOR SELECT TO foret_app USING ((((status = 'ACTIVE'::text) AND ((organization_id IS NULL) OR (organization_id = app.current_org_id()))) OR corpus.can_review_scope(organization_id)));


--
-- Name: species_group_member read_parent; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_parent ON ref.species_group_member FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM ref.species_group p
  WHERE (p.id = species_group_member.group_id))));


--
-- Name: dbh_class read_scope; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_scope ON ref.dbh_class FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM ref.dbh_class_scheme p
  WHERE (p.id = dbh_class.scheme_id))));


--
-- Name: dbh_class_convention read_scope; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_scope ON ref.dbh_class_convention FOR SELECT TO foret_app USING (((organization_id IS NULL) OR (organization_id = app.current_org_id())));


--
-- Name: dbh_class_convention_value read_scope; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_scope ON ref.dbh_class_convention_value FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM ref.dbh_class_convention p
  WHERE (p.id = dbh_class_convention_value.convention_id))));


--
-- Name: dbh_class_scheme read_scope; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_scope ON ref.dbh_class_scheme FOR SELECT TO foret_app USING (((organization_id IS NULL) OR (organization_id = app.current_org_id())));


--
-- Name: estimator_definition read_scope; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_scope ON ref.estimator_definition FOR SELECT TO foret_app USING (((organization_id IS NULL) OR (organization_id = app.current_org_id())));


--
-- Name: hdom_definition read_scope; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_scope ON ref.hdom_definition FOR SELECT TO foret_app USING (((organization_id IS NULL) OR (organization_id = app.current_org_id())));


--
-- Name: inventory_protocol read_scope; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_scope ON ref.inventory_protocol FOR SELECT TO foret_app USING (((organization_id IS NULL) OR (organization_id = app.current_org_id())));


--
-- Name: inventory_protocol_version read_scope; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_scope ON ref.inventory_protocol_version FOR SELECT TO foret_app USING (((organization_id IS NULL) OR (organization_id = app.current_org_id())));


--
-- Name: protocol_version_decision read_scope; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_scope ON ref.protocol_version_decision FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM ref.inventory_protocol_version p
  WHERE (p.id = protocol_version_decision.protocol_version_id))));


--
-- Name: typology read_scope; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_scope ON ref.typology FOR SELECT TO foret_app USING (((organization_id IS NULL) OR (organization_id = app.current_org_id())));


--
-- Name: typology_type read_scope; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_scope ON ref.typology_type FOR SELECT TO foret_app USING ((EXISTS ( SELECT 1
   FROM ref.typology p
  WHERE (p.id = typology_type.typology_id))));


--
-- Name: volume_tariff read_scope; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_scope ON ref.volume_tariff FOR SELECT TO foret_app USING (((organization_id IS NULL) OR (organization_id = app.current_org_id())));


--
-- Name: volume_tariff_version read_scope; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY read_scope ON ref.volume_tariff_version FOR SELECT TO foret_app USING (((organization_id IS NULL) OR (organization_id = app.current_org_id())));


--
-- Name: species_group; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.species_group ENABLE ROW LEVEL SECURITY;

--
-- Name: species_group_member; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.species_group_member ENABLE ROW LEVEL SECURITY;

--
-- Name: typology; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.typology ENABLE ROW LEVEL SECURITY;

--
-- Name: typology_type; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.typology_type ENABLE ROW LEVEL SECURITY;

--
-- Name: dbh_class_convention update_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY update_org ON ref.dbh_class_convention FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id())));


--
-- Name: dbh_class_scheme update_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY update_org ON ref.dbh_class_scheme FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id())));


--
-- Name: estimator_definition update_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY update_org ON ref.estimator_definition FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id())));


--
-- Name: hdom_definition update_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY update_org ON ref.hdom_definition FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id())));


--
-- Name: inventory_protocol update_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY update_org ON ref.inventory_protocol FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id())));


--
-- Name: inventory_protocol_version update_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY update_org ON ref.inventory_protocol_version FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id())));


--
-- Name: typology update_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY update_org ON ref.typology FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id())));


--
-- Name: volume_tariff update_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY update_org ON ref.volume_tariff FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id())));


--
-- Name: volume_tariff_version update_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY update_org ON ref.volume_tariff_version FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND app.can_manage())) WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id())));


--
-- Name: species_group update_reviewer; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY update_reviewer ON ref.species_group FOR UPDATE TO foret_app USING (((organization_id = app.current_org_id()) AND corpus.can_review_scope(organization_id))) WITH CHECK ((organization_id = app.current_org_id()));


--
-- Name: volume_tariff; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.volume_tariff ENABLE ROW LEVEL SECURITY;

--
-- Name: volume_tariff_version; Type: ROW SECURITY; Schema: ref; Owner: -
--

ALTER TABLE ref.volume_tariff_version ENABLE ROW LEVEL SECURITY;

--
-- Name: dbh_class write_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_org ON ref.dbh_class TO foret_app USING ((EXISTS ( SELECT 1
   FROM ref.dbh_class_scheme p
  WHERE ((p.id = dbh_class.scheme_id) AND (p.organization_id = app.current_org_id()) AND app.can_manage())))) WITH CHECK ((EXISTS ( SELECT 1
   FROM ref.dbh_class_scheme p
  WHERE ((p.id = dbh_class.scheme_id) AND (p.organization_id = app.current_org_id()) AND app.can_manage()))));


--
-- Name: dbh_class_convention write_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_org ON ref.dbh_class_convention FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: dbh_class_convention_value write_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_org ON ref.dbh_class_convention_value TO foret_app USING ((EXISTS ( SELECT 1
   FROM ref.dbh_class_convention p
  WHERE ((p.id = dbh_class_convention_value.convention_id) AND (p.organization_id = app.current_org_id()) AND app.can_manage())))) WITH CHECK ((EXISTS ( SELECT 1
   FROM ref.dbh_class_convention p
  WHERE ((p.id = dbh_class_convention_value.convention_id) AND (p.organization_id = app.current_org_id()) AND app.can_manage()))));


--
-- Name: dbh_class_scheme write_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_org ON ref.dbh_class_scheme FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: estimator_definition write_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_org ON ref.estimator_definition FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: hdom_definition write_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_org ON ref.hdom_definition FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: inventory_protocol write_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_org ON ref.inventory_protocol FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: inventory_protocol_version write_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_org ON ref.inventory_protocol_version FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: protocol_version_decision write_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_org ON ref.protocol_version_decision TO foret_app USING ((EXISTS ( SELECT 1
   FROM ref.inventory_protocol_version p
  WHERE ((p.id = protocol_version_decision.protocol_version_id) AND (p.organization_id = app.current_org_id()) AND app.can_manage())))) WITH CHECK ((EXISTS ( SELECT 1
   FROM ref.inventory_protocol_version p
  WHERE ((p.id = protocol_version_decision.protocol_version_id) AND (p.organization_id = app.current_org_id()) AND app.can_manage()))));


--
-- Name: typology write_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_org ON ref.typology FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: typology_type write_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_org ON ref.typology_type TO foret_app USING ((EXISTS ( SELECT 1
   FROM ref.typology p
  WHERE ((p.id = typology_type.typology_id) AND (p.organization_id = app.current_org_id()) AND app.can_manage())))) WITH CHECK ((EXISTS ( SELECT 1
   FROM ref.typology p
  WHERE ((p.id = typology_type.typology_id) AND (p.organization_id = app.current_org_id()) AND app.can_manage()))));


--
-- Name: volume_tariff write_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_org ON ref.volume_tariff FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: volume_tariff_version write_org; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_org ON ref.volume_tariff_version FOR INSERT TO foret_app WITH CHECK (((scope = 'organization'::text) AND (organization_id = app.current_org_id()) AND app.can_manage()));


--
-- Name: species_group_member write_parent; Type: POLICY; Schema: ref; Owner: -
--

CREATE POLICY write_parent ON ref.species_group_member TO foret_app USING ((EXISTS ( SELECT 1
   FROM ref.species_group p
  WHERE ((p.id = species_group_member.group_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text))))) WITH CHECK ((EXISTS ( SELECT 1
   FROM ref.species_group p
  WHERE ((p.id = species_group_member.group_id) AND (p.organization_id = app.current_org_id()) AND corpus.has_capability(p.organization_id, 'transcriber'::text)))));


--
-- PostgreSQL database dump complete
--

\unrestrict tzEe93bAxn1Wx6J37PFVIhgYatyycp1b84chCoApckeDclSDfwUyzsvabBjgBIU

