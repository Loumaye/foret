-- Chargement d'une propriété (partie non spatiale) depuis les gabarits CSV de
-- packages/db/reference/templates. Passe par le chemin applicatif : rôle foret_app,
-- contexte établi à partir d'une identité (issuer, subject), RLS et audit actifs.
-- Tout ou rien : une seule transaction ; toute référence non résolue arrête le chargement
-- avec la liste des lignes en cause.
--
-- Usage :
--   bash load-property-csv.sh <base> <issuer> <subject> <organisation_uuid> <dossier des CSV>
--   (le script remplace __DIR__ : psql n'interpole pas les variables dans \copy)
-- Les géométries sont importées séparément (GeoJSON → core.import_geojson_polygon, PostGIS requis).
\set ON_ERROR_STOP 1

BEGIN;
SET LOCAL ROLE foret_app;
SELECT user_id AS loader_user, role AS loader_role FROM app.set_context_for_subject(:'issuer', :'subject', :'org');

CREATE TEMP TABLE s_property (name text, psg_start date, psg_end date, area_cadastral_declared_ha numeric, area_psg_declared_ha numeric, declared_area_source text) ON COMMIT DROP;
CREATE TEMP TABLE s_cadastral (insee_code text, prefix text, section text, number text, lieu_dit text, area_cadastral_m2 integer, cadastral_nature text, source text) ON COMMIT DROP;
CREATE TEMP TABLE s_fp (code text, name text, area_declared_ha numeric) ON COMMIT DROP;
CREATE TEMP TABLE s_mu (forest_parcel_code text, code text, area_declared_ha numeric) ON COMMIT DROP;
CREATE TEMP TABLE s_links (forest_parcel_code text, mu_code text, insee_code text, prefix text, section text, number text, area_declared_ha numeric) ON COMMIT DROP;
CREATE TEMP TABLE s_ctx (property_id uuid) ON COMMIT DROP;

\copy s_property FROM '__DIR__/property.csv' WITH (FORMAT csv, HEADER true)
\copy s_cadastral FROM '__DIR__/cadastral_parcels.csv' WITH (FORMAT csv, HEADER true)
\copy s_fp FROM '__DIR__/forest_parcels.csv' WITH (FORMAT csv, HEADER true)
\copy s_mu FROM '__DIR__/management_units.csv' WITH (FORMAT csv, HEADER true)
\copy s_links FROM '__DIR__/mu_cadastral_links.csv' WITH (FORMAT csv, HEADER true)

DO $$
BEGIN
  IF (SELECT count(*) FROM s_property) <> 1 THEN
    RAISE EXCEPTION 'property.csv doit contenir exactement une ligne' USING ERRCODE = '22023';
  END IF;
END $$;

WITH p AS (
  INSERT INTO core.property (organization_id, name, psg_start, psg_end, area_cadastral_declared_ha, area_psg_declared_ha, declared_area_source)
  SELECT app.current_org_id(), name, psg_start, psg_end, area_cadastral_declared_ha, area_psg_declared_ha, declared_area_source FROM s_property
  RETURNING id
)
INSERT INTO s_ctx SELECT id FROM p;

INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, prefix, section, number, lieu_dit, area_cadastral_m2, cadastral_nature, source)
  SELECT app.current_org_id(), c.property_id, insee_code, nullif(prefix, ''), section, number, lieu_dit, area_cadastral_m2, cadastral_nature, source
    FROM s_cadastral, s_ctx c;

INSERT INTO core.forest_parcel (organization_id, property_id, code, name, area_declared_ha)
  SELECT app.current_org_id(), c.property_id, code, name, area_declared_ha FROM s_fp, s_ctx c;

DO $$
DECLARE v text;
BEGIN
  SELECT string_agg(format('UG %s → parcelle forestière %s', s.code, s.forest_parcel_code), '; ') INTO v
    FROM s_mu s, s_ctx c
   WHERE NOT EXISTS (SELECT 1 FROM core.forest_parcel fp WHERE fp.property_id = c.property_id AND fp.code = s.forest_parcel_code);
  IF v IS NOT NULL THEN
    RAISE EXCEPTION 'UG rattachées à une parcelle forestière absente : %', v USING ERRCODE = '22023';
  END IF;
END $$;

INSERT INTO core.management_unit (organization_id, property_id, forest_parcel_id, code, area_declared_ha)
  SELECT app.current_org_id(), c.property_id, fp.id, s.code, s.area_declared_ha
    FROM s_mu s CROSS JOIN s_ctx c
    JOIN core.forest_parcel fp ON fp.property_id = c.property_id AND fp.code = s.forest_parcel_code;

CREATE TEMP TABLE s_links_resolved ON COMMIT DROP AS
  SELECT s.*, mu.id AS mu_id, cp.id AS cp_id
    FROM s_links s CROSS JOIN s_ctx c
    LEFT JOIN core.forest_parcel fp ON fp.property_id = c.property_id AND fp.code = s.forest_parcel_code
    LEFT JOIN core.management_unit mu ON mu.forest_parcel_id = fp.id AND mu.code = s.mu_code
    LEFT JOIN core.cadastral_parcel cp ON cp.property_id = c.property_id AND cp.insee_code = s.insee_code
         AND cp.prefix IS NOT DISTINCT FROM nullif(s.prefix, '') AND cp.section = s.section AND cp.number = s.number;

DO $$
DECLARE v text;
BEGIN
  SELECT string_agg(format('UG %s/%s → %s %s %s %s', forest_parcel_code, mu_code, insee_code, nullif(prefix, ''), section, number), '; ') INTO v
    FROM s_links_resolved WHERE mu_id IS NULL OR cp_id IS NULL;
  IF v IS NOT NULL THEN
    RAISE EXCEPTION 'Liens UG ↔ parcelles cadastrales non résolus : %', v USING ERRCODE = '22023';
  END IF;
END $$;

INSERT INTO core.mu_cadastral_link (organization_id, property_id, management_unit_id, cadastral_parcel_id, area_declared_ha)
  SELECT app.current_org_id(), c.property_id, r.mu_id, r.cp_id, r.area_declared_ha FROM s_links_resolved r, s_ctx c;

SELECT c.property_id,
       (SELECT count(*) FROM core.cadastral_parcel WHERE property_id = c.property_id) AS cadastral_parcels,
       (SELECT count(*) FROM core.forest_parcel WHERE property_id = c.property_id) AS forest_parcels,
       (SELECT count(*) FROM core.management_unit WHERE property_id = c.property_id) AS management_units,
       (SELECT count(*) FROM core.mu_cadastral_link WHERE property_id = c.property_id) AS links
  FROM s_ctx c;
COMMIT;
