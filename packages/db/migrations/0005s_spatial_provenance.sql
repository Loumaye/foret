-- 0005s — SPATIAL. Géométrie des pièces jointes, entités importées avec géométrie originale conservée.
-- Statut Phase A : NOT_EXECUTED_MISSING_POSTGIS.

SET ROLE foret_owner;

ALTER TABLE core.attachment ADD COLUMN geom geo.point_l93;
CREATE INDEX attachment_geom_gix ON core.attachment USING gist (geom);

CREATE TABLE core.geo_import_feature (
  id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id       uuid NOT NULL REFERENCES core.organization(id),
  geo_import_id         uuid NOT NULL REFERENCES core.geo_import(id),
  original_feature_ref  text,
  -- Géométrie telle que reçue, dans son système d'origine (SRID obligatoire).
  original_geom         geometry NOT NULL CHECK (ST_SRID(original_geom) <> 0),
  -- Géométrie normalisée utilisée par le moteur et pour toutes les surfaces.
  normalized_geom       geometry NOT NULL CHECK (ST_SRID(normalized_geom) = 2154 AND ST_IsValid(normalized_geom)),
  validity_fixes        jsonb NOT NULL DEFAULT '[]'::jsonb,
  created_at            timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX geo_import_feature_gix ON core.geo_import_feature USING gist (normalized_geom);

-- La surface d'une entité est toujours dérivée de la géométrie normalisée.
CREATE VIEW core.geo_import_feature_area WITH (security_invoker = true) AS
  SELECT f.id, f.organization_id, f.geo_import_id, geo.area_ha(f.normalized_geom) AS area_ha
    FROM core.geo_import_feature f;

ALTER TABLE core.geo_import_feature ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.geo_import_feature FORCE ROW LEVEL SECURITY;
CREATE POLICY tenant_read ON core.geo_import_feature FOR SELECT TO foret_app USING (organization_id = app.current_org_id());
CREATE POLICY tenant_write ON core.geo_import_feature FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_write());
CREATE POLICY owner_all ON core.geo_import_feature FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT, INSERT ON core.geo_import_feature TO foret_app;
GRANT SELECT ON core.geo_import_feature_area TO foret_app;
CREATE TRIGGER geo_import_feature_audit AFTER INSERT OR UPDATE OR DELETE ON core.geo_import_feature FOR EACH ROW EXECUTE FUNCTION audit.capture();

RESET ROLE;
