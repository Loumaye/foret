-- 0005 — Pièces jointes (sensibilité, liens polymorphes) et provenance des imports SIG (métadonnées).
-- Les colonnes géométriques sont ajoutées par 0005s.

SET ROLE foret_owner;

CREATE TYPE core.attachment_kind AS ENUM ('photo', 'document', 'cadastral_extract', 'deed', 'map', 'gis_source', 'export', 'other');
CREATE TYPE core.sensitivity AS ENUM ('public', 'personal', 'confidential');

CREATE TABLE core.attachment (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES core.organization(id),
  kind            core.attachment_kind NOT NULL,
  storage_key     text NOT NULL,
  sha256          char(64) NOT NULL CHECK (sha256 ~ '^[0-9a-f]{64}$'),
  mime_type       text NOT NULL,
  size_bytes      bigint NOT NULL CHECK (size_bytes > 0),
  sensitivity     core.sensitivity NOT NULL,
  caption         text,
  taken_at        timestamptz,
  created_by      uuid REFERENCES core.app_user(id),
  created_at      timestamptz NOT NULL DEFAULT now(),
  deleted_at      timestamptz,
  UNIQUE (organization_id, storage_key),
  -- Relevés de propriété et actes : confidentiels par construction.
  CHECK (kind NOT IN ('cadastral_extract', 'deed') OR sensitivity = 'confidential')
);

CREATE TABLE core.attachment_link (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES core.organization(id),
  attachment_id   uuid NOT NULL REFERENCES core.attachment(id),
  entity_type     text NOT NULL CHECK (entity_type ~ '^[a-z_]+$'),
  entity_id       uuid NOT NULL,
  created_at      timestamptz NOT NULL DEFAULT now(),
  UNIQUE (attachment_id, entity_type, entity_id)
);

-- Un lien et sa pièce appartiennent à la même organisation.
CREATE FUNCTION core.check_attachment_link_org() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = NEW.attachment_id AND a.organization_id = NEW.organization_id) THEN
    RAISE EXCEPTION 'Pièce jointe % hors de l''organisation %', NEW.attachment_id, NEW.organization_id USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER attachment_link_org BEFORE INSERT OR UPDATE ON core.attachment_link FOR EACH ROW EXECUTE FUNCTION core.check_attachment_link_org();

-- Provenance SIG (N2) : un enregistrement par import ; les entités et géométries originales en 0005s.
CREATE TABLE core.geo_import (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id        uuid NOT NULL REFERENCES core.organization(id),
  source_kind            text NOT NULL CHECK (source_kind IN ('geojson', 'shapefile', 'geopackage', 'cadastre', 'gps', 'drawn')),
  source_label           text NOT NULL,
  original_attachment_id uuid REFERENCES core.attachment(id),
  original_sha256        char(64) CHECK (original_sha256 ~ '^[0-9a-f]{64}$'),
  source_crs             text NOT NULL CHECK (source_crs ~ '^EPSG:[0-9]+$'),
  target_crs             text NOT NULL CHECK (target_crs = 'EPSG:2154'),
  transformation         text,
  stated_accuracy_m      double precision CHECK (stated_accuracy_m IS NULL OR stated_accuracy_m >= 0),
  imported_at            timestamptz NOT NULL DEFAULT now(),
  operator_id            uuid NOT NULL REFERENCES core.app_user(id),
  -- Un fichier importé garde sa trace : pièce d'origine et empreinte, sauf saisie directe.
  CHECK (source_kind IN ('drawn', 'gps') OR (original_attachment_id IS NOT NULL AND original_sha256 IS NOT NULL)),
  -- Une reprojection doit être décrite.
  CHECK (source_crs = target_crs OR transformation IS NOT NULL)
);

-- RLS ------------------------------------------------------------------------
ALTER TABLE core.attachment ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.attachment FORCE ROW LEVEL SECURITY;
-- Les pièces confidentielles ne sont lisibles que par les gestionnaires.
CREATE POLICY attachment_read ON core.attachment FOR SELECT TO foret_app
  USING (organization_id = app.current_org_id() AND (sensitivity <> 'confidential' OR app.can_manage()));
CREATE POLICY attachment_insert ON core.attachment FOR INSERT TO foret_app
  WITH CHECK (organization_id = app.current_org_id() AND app.can_write() AND (sensitivity <> 'confidential' OR app.can_manage()));
CREATE POLICY attachment_update ON core.attachment FOR UPDATE TO foret_app
  USING (organization_id = app.current_org_id() AND app.can_write() AND (sensitivity <> 'confidential' OR app.can_manage()))
  WITH CHECK (organization_id = app.current_org_id());
CREATE POLICY attachment_delete ON core.attachment FOR DELETE TO foret_app
  USING (organization_id = app.current_org_id() AND app.can_manage());
CREATE POLICY owner_all ON core.attachment FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT, INSERT, UPDATE, DELETE ON core.attachment TO foret_app;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['attachment_link', 'geo_import'] LOOP
    EXECUTE format('ALTER TABLE core.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE core.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY tenant_read ON core.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id())', t);
    EXECUTE format('CREATE POLICY tenant_write ON core.%I FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_write())', t);
    EXECUTE format('CREATE POLICY tenant_update ON core.%I FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_write()) WITH CHECK (organization_id = app.current_org_id())', t);
    EXECUTE format('CREATE POLICY tenant_delete ON core.%I FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage())', t);
    EXECUTE format('CREATE POLICY owner_all ON core.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', t);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON core.%I TO foret_app', t);
  END LOOP;
  FOREACH t IN ARRAY ARRAY['attachment', 'attachment_link', 'geo_import'] LOOP
    EXECUTE format('CREATE TRIGGER %I AFTER INSERT OR UPDATE OR DELETE ON core.%I FOR EACH ROW EXECUTE FUNCTION audit.capture()', t || '_audit', t);
  END LOOP;
END $$;

RESET ROLE;
