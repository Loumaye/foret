-- 0007 — Provenance des données foncières, liens parcelles forestières ↔ cadastre,
-- statut explicite des géométries, constats de reconstruction.
--
-- Motivé par la reconstruction du Domaine des Combes : un document peut ne pas donner le code
-- INSEE ni le préfixe cadastral. Le schéma ne doit pas forcer à les inventer.

SET ROLE foret_owner;

-- Parcelles cadastrales : INSEE et préfixe peuvent être absents de la source ---------------
ALTER TABLE core.cadastral_parcel ALTER COLUMN insee_code DROP NOT NULL;
ALTER TABLE core.cadastral_parcel ALTER COLUMN prefix DROP DEFAULT;
ALTER TABLE core.cadastral_parcel ALTER COLUMN prefix DROP NOT NULL;
ALTER TABLE core.cadastral_parcel
  ADD COLUMN commune_name text,
  ADD COLUMN area_wooded_declared_ha numeric(12, 4) CHECK (area_wooded_declared_ha >= 0),
  ADD CONSTRAINT cadastral_parcel_commune_known CHECK (insee_code IS NOT NULL OR commune_name IS NOT NULL);

DO $$
DECLARE c text;
BEGIN
  SELECT conname INTO c FROM pg_constraint
   WHERE conrelid = 'core.cadastral_parcel'::regclass AND contype = 'u'
     AND pg_get_constraintdef(oid) LIKE 'UNIQUE (organization_id, insee_code, prefix, section, number)';
  EXECUTE format('ALTER TABLE core.cadastral_parcel DROP CONSTRAINT %I', c);
END $$;
CREATE UNIQUE INDEX cadastral_parcel_reference_uq ON core.cadastral_parcel
  (organization_id, coalesce(insee_code, ''), coalesce(lower(commune_name), ''), coalesce(prefix, ''), section, number);

-- Statut explicite des géométries (aucune géométrie fictive) -------------------------------
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['cadastral_parcel', 'forest_parcel', 'management_unit'] LOOP
    EXECUTE format($f$ALTER TABLE core.%I
      ADD COLUMN geometry_status text NOT NULL DEFAULT 'absent'
        CHECK (geometry_status IN ('absent', 'pending_gis_file', 'present')),
      ADD COLUMN geometry_note text$f$, t);
  END LOOP;
END $$;

-- Typologie locale du document (libellé du PSG, pas un référentiel)
ALTER TABLE core.management_unit
  ADD COLUMN stand_type_code text,
  ADD COLUMN stand_type_label text;

ALTER TABLE core.property
  ADD COLUMN department_code text CHECK (department_code ~ '^([0-9]{2}|2A|2B|9[78][0-9])$');

-- Liens parcelles forestières ↔ parcelles cadastrales ---------------------------------------
CREATE TABLE core.forest_parcel_cadastral_link (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id     uuid NOT NULL,
  property_id         uuid NOT NULL,
  forest_parcel_id    uuid NOT NULL,
  cadastral_parcel_id uuid NOT NULL,
  area_declared_ha    numeric(12, 4) CHECK (area_declared_ha > 0),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (forest_parcel_id, property_id) REFERENCES core.forest_parcel (id, property_id),
  FOREIGN KEY (cadastral_parcel_id, property_id) REFERENCES core.cadastral_parcel (id, property_id),
  UNIQUE (forest_parcel_id, cadastral_parcel_id)
);

-- Provenance champ par champ ----------------------------------------------------------------
CREATE TABLE core.data_provenance (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id    uuid NOT NULL,
  property_id        uuid NOT NULL,
  entity_type        text NOT NULL CHECK (entity_type ~ '^[a-z_]+$'),
  entity_id          uuid NOT NULL,
  field_name         text NOT NULL,
  value_text         text,
  source_attachment_id uuid NOT NULL REFERENCES core.attachment(id),
  page               integer CHECK (page > 0),
  locator            text NOT NULL,
  excerpt            text,
  method             text NOT NULL CHECK (method IN ('manual_transcription', 'pdf_text_extraction', 'visual_reading', 'deduction')),
  status             text NOT NULL DEFAULT 'extracted' CHECK (status IN ('extracted', 'validated', 'rejected')),
  recorded_at        timestamptz NOT NULL DEFAULT now(),
  recorded_by        uuid REFERENCES core.app_user(id),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id)
);
CREATE INDEX data_provenance_entity_idx ON core.data_provenance (entity_type, entity_id, field_name);

-- Constats de reconstruction (ambiguïtés, manques, écarts, hypothèses refusées, besoins SIG) ----
CREATE TABLE core.reconstruction_finding (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  kind            text NOT NULL CHECK (kind IN ('extracted', 'ambiguity', 'missing', 'area_difference', 'refused_hypothesis', 'requires_gis', 'out_of_scope')),
  code            text NOT NULL,
  message         text NOT NULL,
  details         jsonb NOT NULL DEFAULT '{}'::jsonb,
  pages           integer[] NOT NULL DEFAULT '{}',
  source_attachment_id uuid REFERENCES core.attachment(id),
  status          text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'resolved', 'accepted')),
  created_at      timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id)
);

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['forest_parcel_cadastral_link', 'data_provenance', 'reconstruction_finding'] LOOP
    EXECUTE format('ALTER TABLE core.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE core.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY tenant_read ON core.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id))', t);
    EXECUTE format('CREATE POLICY tenant_insert ON core.%I FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
    EXECUTE format('CREATE POLICY tenant_update ON core.%I FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write'')) WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
    EXECUTE format('CREATE POLICY tenant_delete ON core.%I FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage())', t);
    EXECUTE format('CREATE POLICY owner_all ON core.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', t);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON core.%I TO foret_app', t);
    EXECUTE format('CREATE TRIGGER %I AFTER INSERT OR UPDATE OR DELETE ON core.%I FOR EACH ROW EXECUTE FUNCTION audit.capture()', t || '_audit', t);
  END LOOP;
END $$;

-- Lecture synthétique : parcelles cadastrales non rattachées à une parcelle forestière.
CREATE VIEW core.cadastral_parcel_unassigned WITH (security_invoker = true) AS
  SELECT cp.* FROM core.cadastral_parcel cp
   WHERE NOT EXISTS (SELECT 1 FROM core.forest_parcel_cadastral_link l WHERE l.cadastral_parcel_id = cp.id);
GRANT SELECT ON core.cadastral_parcel_unassigned TO foret_app;

RESET ROLE;
