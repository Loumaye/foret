-- Chargement d'une reconstruction foncière NON SPATIALE produite par un extracteur
-- (ex. tooling/reconstruction/combes-extract.ts). Chemin applicatif : rôle foret_app,
-- contexte établi depuis une identité, RLS et audit actifs. Tout ou rien.
--
-- Données jamais chargées : identité et coordonnées du propriétaire (owner_private non chiffré).
-- Géométries : aucune ; statut « absent » + note explicite sur chaque entité.
--
-- Usage : bash load-reconstruction.sh <base> <issuer> <subject> <organisation> <dossier out> <pdf source>
\set ON_ERROR_STOP 1

BEGIN;
SET LOCAL ROLE foret_app;
SELECT user_id, role FROM app.set_context_for_subject(:'issuer', :'subject', :'org');

CREATE TEMP TABLE s_property (name text, department_code text, psg_start date, psg_end date, area_psg_declared_ha numeric, area_wooded_declared_ha numeric, ownership_right text, declared_area_source text) ON COMMIT DROP;
CREATE TEMP TABLE s_cad (key text, commune_name text, section text, number text, lieu_dit text, area_cadastral_m2 integer, area_wooded_declared_ha numeric, cadastral_nature text, geometry_note text) ON COMMIT DROP;
CREATE TEMP TABLE s_fp (key text, code text, area_declared_ha numeric, geometry_note text) ON COMMIT DROP;
CREATE TEMP TABLE s_fpcl (fp_key text, cad_key text) ON COMMIT DROP;
CREATE TEMP TABLE s_mu (key text, fp_key text, code text, area_declared_ha numeric, stand_type_code text, stand_type_label text, geometry_note text) ON COMMIT DROP;
CREATE TEMP TABLE s_mucl (mu_key text, cad_key text) ON COMMIT DROP;
CREATE TEMP TABLE s_prov (entity_key text, field_name text, value_text text, page integer, locator text, excerpt text, method text) ON COMMIT DROP;
CREATE TEMP TABLE s_find (kind text, code text, message text, details jsonb, pages integer[]) ON COMMIT DROP;
CREATE TEMP TABLE s_keys (key text PRIMARY KEY, entity_type text NOT NULL, id uuid NOT NULL) ON COMMIT DROP;
CREATE TEMP TABLE s_ctx (property_id uuid, attachment_id uuid, owner_id uuid) ON COMMIT DROP;

\copy s_property FROM '__DIR__/property.csv' WITH (FORMAT csv, HEADER true)
\copy s_cad FROM '__DIR__/cadastral_parcels.csv' WITH (FORMAT csv, HEADER true)
\copy s_fp FROM '__DIR__/forest_parcels.csv' WITH (FORMAT csv, HEADER true)
\copy s_fpcl FROM '__DIR__/forest_parcel_cadastral_links.csv' WITH (FORMAT csv, HEADER true)
\copy s_mu FROM '__DIR__/management_units.csv' WITH (FORMAT csv, HEADER true)
\copy s_mucl FROM '__DIR__/mu_cadastral_links.csv' WITH (FORMAT csv, HEADER true)
\copy s_prov FROM '__DIR__/provenance.csv' WITH (FORMAT csv, HEADER true)
\copy s_find FROM '__DIR__/findings.csv' WITH (FORMAT csv, HEADER true)

DO $$
BEGIN
  IF (SELECT count(*) FROM s_property) <> 1 THEN RAISE EXCEPTION 'property.csv : une ligne attendue' USING ERRCODE = '22023'; END IF;
  IF EXISTS (SELECT 1 FROM core.property p JOIN s_property s ON p.name = s.name WHERE p.organization_id = app.current_org_id() AND p.archived_at IS NULL) THEN
    RAISE EXCEPTION 'Une propriété active de même nom existe déjà dans l''organisation : chargement refusé' USING ERRCODE = '23505';
  END IF;
END $$;

-- Document source (métadonnées ; le stockage objet arrive en Phase B)
WITH a AS (
  INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity, caption)
  VALUES (app.current_org_id(), 'document', 'import/' || :'src_name', :'src_sha', 'application/pdf', :'src_size'::bigint, 'confidential', 'PSG source de la reconstruction (version anonymisée)')
  RETURNING id
), p AS (
  INSERT INTO core.property (organization_id, name, department_code, psg_start, psg_end, area_psg_declared_ha, area_wooded_declared_ha, declared_area_source)
  SELECT app.current_org_id(), name, department_code, psg_start, psg_end, area_psg_declared_ha, area_wooded_declared_ha, declared_area_source FROM s_property
  RETURNING id
), o AS (
  INSERT INTO core.owner (organization_id, kind, display_name)
  VALUES (app.current_org_id(), 'natural_person', 'Propriétaire non identifié (identité anonymisée dans la source)')
  RETURNING id
)
INSERT INTO s_ctx SELECT p.id, a.id, o.id FROM p, a, o;

INSERT INTO s_keys SELECT 'property', 'property', property_id FROM s_ctx;

WITH po AS (
  INSERT INTO core.property_owner (organization_id, property_id, owner_id, ownership_right)
  SELECT app.current_org_id(), c.property_id, c.owner_id, s.ownership_right FROM s_ctx c, s_property s
  RETURNING id
)
INSERT INTO s_keys SELECT 'property_owner', 'property_owner', id FROM po;

-- Parcelles cadastrales : commune nommée, ni INSEE ni préfixe (absents de la source)
WITH ins AS (
  INSERT INTO core.cadastral_parcel (organization_id, property_id, commune_name, section, number, lieu_dit, area_cadastral_m2, area_wooded_declared_ha, cadastral_nature, source, geometry_status, geometry_note)
  SELECT app.current_org_id(), c.property_id, s.commune_name, s.section, s.number, s.lieu_dit, s.area_cadastral_m2, s.area_wooded_declared_ha, s.cadastral_nature, 'PSG (document joint)', 'absent', s.geometry_note
    FROM s_cad s, s_ctx c
  RETURNING id, commune_name, section, number
)
INSERT INTO s_keys SELECT 'cp:' || commune_name || '|' || section || '|' || number, 'cadastral_parcel', id FROM ins;

WITH ins AS (
  INSERT INTO core.forest_parcel (organization_id, property_id, code, area_declared_ha, geometry_status, geometry_note)
  SELECT app.current_org_id(), c.property_id, s.code, s.area_declared_ha, 'absent', s.geometry_note FROM s_fp s, s_ctx c
  RETURNING id, code
)
INSERT INTO s_keys SELECT 'fp:' || code, 'forest_parcel', id FROM ins;

WITH ins AS (
  INSERT INTO core.forest_parcel_cadastral_link (organization_id, property_id, forest_parcel_id, cadastral_parcel_id)
  SELECT app.current_org_id(), c.property_id, kf.id, kc.id
    FROM s_fpcl s CROSS JOIN s_ctx c
    JOIN s_keys kf ON kf.key = s.fp_key
    JOIN s_keys kc ON kc.key = s.cad_key
  RETURNING id, forest_parcel_id, cadastral_parcel_id
)
INSERT INTO s_keys
  SELECT 'fpcl:' || substring(kf.key FROM 4) || '|' || kc.key, 'forest_parcel_cadastral_link', ins.id
    FROM ins JOIN s_keys kf ON kf.id = ins.forest_parcel_id JOIN s_keys kc ON kc.id = ins.cadastral_parcel_id;

WITH ins AS (
  INSERT INTO core.management_unit (organization_id, property_id, forest_parcel_id, code, area_declared_ha, stand_type_code, stand_type_label, geometry_status, geometry_note)
  SELECT app.current_org_id(), c.property_id, kf.id, s.code, s.area_declared_ha, s.stand_type_code, s.stand_type_label, 'absent', s.geometry_note
    FROM s_mu s CROSS JOIN s_ctx c JOIN s_keys kf ON kf.key = s.fp_key
  RETURNING id, forest_parcel_id, code
)
INSERT INTO s_keys
  SELECT 'mu:' || substring(kf.key FROM 4) || '/' || ins.code, 'management_unit', ins.id
    FROM ins JOIN s_keys kf ON kf.id = ins.forest_parcel_id;

WITH ins AS (
  INSERT INTO core.mu_cadastral_link (organization_id, property_id, management_unit_id, cadastral_parcel_id)
  SELECT app.current_org_id(), c.property_id, km.id, kc.id
    FROM s_mucl s CROSS JOIN s_ctx c
    JOIN s_keys km ON km.key = s.mu_key
    JOIN s_keys kc ON kc.key = s.cad_key
  RETURNING id, management_unit_id, cadastral_parcel_id
)
INSERT INTO s_keys
  SELECT 'mucl:' || substring(km.key FROM 4) || '|' || kc.key, 'mu_cadastral_link', ins.id
    FROM ins JOIN s_keys km ON km.id = ins.management_unit_id JOIN s_keys kc ON kc.id = ins.cadastral_parcel_id;

-- Toute référence non résolue arrête le chargement.
DO $$
DECLARE v text;
BEGIN
  SELECT string_agg(x, '; ') INTO v FROM (
    SELECT 'lien PF↔cadastre ' || fp_key || ' → ' || cad_key AS x FROM s_fpcl s
     WHERE NOT EXISTS (SELECT 1 FROM s_keys k WHERE k.key = 'fpcl:' || substring(s.fp_key FROM 4) || '|' || s.cad_key)
    UNION ALL SELECT 'UG ' || key FROM s_mu s WHERE NOT EXISTS (SELECT 1 FROM s_keys k WHERE k.key = s.key)
    UNION ALL SELECT 'lien UG↔cadastre ' || mu_key || ' → ' || cad_key FROM s_mucl s
     WHERE NOT EXISTS (SELECT 1 FROM s_keys k WHERE k.key = 'mucl:' || substring(s.mu_key FROM 4) || '|' || s.cad_key)
    UNION ALL SELECT 'provenance ' || entity_key FROM s_prov s WHERE NOT EXISTS (SELECT 1 FROM s_keys k WHERE k.key = s.entity_key)
  ) t;
  IF v IS NOT NULL THEN RAISE EXCEPTION 'Références non résolues : %', v USING ERRCODE = '22023'; END IF;
END $$;

INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, value_text, source_attachment_id, page, locator, excerpt, method, recorded_by)
  SELECT app.current_org_id(), c.property_id, k.entity_type, k.id, s.field_name, s.value_text, c.attachment_id, s.page, s.locator, nullif(s.excerpt, ''), s.method, app.current_user_id()
    FROM s_prov s CROSS JOIN s_ctx c JOIN s_keys k ON k.key = s.entity_key;

INSERT INTO core.reconstruction_finding (organization_id, property_id, kind, code, message, details, pages, source_attachment_id)
  SELECT app.current_org_id(), c.property_id, s.kind, s.code, s.message, s.details, s.pages, c.attachment_id FROM s_find s, s_ctx c;

SELECT c.property_id,
       (SELECT count(*) FROM core.cadastral_parcel WHERE property_id = c.property_id) AS cadastral_parcels,
       (SELECT count(*) FROM core.forest_parcel WHERE property_id = c.property_id) AS forest_parcels,
       (SELECT count(*) FROM core.forest_parcel_cadastral_link WHERE property_id = c.property_id) AS fp_links,
       (SELECT count(*) FROM core.management_unit WHERE property_id = c.property_id) AS management_units,
       (SELECT count(*) FROM core.mu_cadastral_link WHERE property_id = c.property_id) AS mu_links,
       (SELECT count(*) FROM core.data_provenance WHERE property_id = c.property_id) AS provenance,
       (SELECT count(*) FROM core.reconstruction_finding WHERE property_id = c.property_id) AS findings
  FROM s_ctx c;
COMMIT;
