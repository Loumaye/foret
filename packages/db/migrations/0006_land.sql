-- 0006 — Foncier (partie non spatiale) : propriétaires, propriétés, parcelles cadastrales,
-- parcelles forestières, unités de gestion, liens UG ↔ cadastre, accès par propriété.
-- Les géométries, surfaces SIG et contrôles topologiques sont ajoutés par 0006s (PostGIS).
--
-- Intégrité structurelle par clés composées : une UG, sa parcelle forestière et ses parcelles
-- cadastrales liées appartiennent toujours à la même propriété (et donc à la même organisation).

SET ROLE foret_owner;

-- Propriétaires ---------------------------------------------------------------
CREATE TABLE core.owner (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES core.organization(id),
  kind            text NOT NULL CHECK (kind IN ('natural_person', 'legal_entity', 'joint_ownership')),
  display_name    text NOT NULL CHECK (length(btrim(display_name)) > 0),
  created_at      timestamptz NOT NULL DEFAULT now()
);

-- Données personnelles séparées ; lisibles par les seuls gestionnaires.
-- Chiffrement par colonne : prévu avec la gestion de clés (Phase B), non activé ici.
CREATE TABLE core.owner_private (
  owner_id        uuid PRIMARY KEY REFERENCES core.owner(id),
  organization_id uuid NOT NULL REFERENCES core.organization(id),
  legal_name      text NOT NULL,
  address_line    text,
  postal_code     text,
  city            text,
  email           citext,
  phone           text,
  updated_at      timestamptz NOT NULL DEFAULT now()
);

-- Propriétés -----------------------------------------------------------------
CREATE TABLE core.property (
  id                          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id             uuid NOT NULL REFERENCES core.organization(id),
  name                        text NOT NULL CHECK (length(btrim(name)) > 0),
  manager_user_id             uuid REFERENCES core.app_user(id),
  psg_start                   date,
  psg_end                     date,
  area_cadastral_declared_ha  numeric(12, 4) CHECK (area_cadastral_declared_ha >= 0),
  area_wooded_declared_ha     numeric(12, 4) CHECK (area_wooded_declared_ha >= 0),
  area_psg_declared_ha        numeric(12, 4) CHECK (area_psg_declared_ha >= 0),
  declared_area_source        text,
  notes                       text,
  created_at                  timestamptz NOT NULL DEFAULT now(),
  archived_at                 timestamptz,
  UNIQUE (id, organization_id),
  CHECK (psg_end IS NULL OR psg_start IS NULL OR psg_end > psg_start),
  CHECK (area_psg_declared_ha IS NULL OR area_cadastral_declared_ha IS NULL OR area_psg_declared_ha <= area_cadastral_declared_ha)
);

CREATE TABLE core.property_owner (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  owner_id        uuid NOT NULL REFERENCES core.owner(id),
  ownership_right text NOT NULL CHECK (ownership_right IN ('full', 'usufruct', 'bare', 'joint_share')),
  share           numeric(9, 8) CHECK (share > 0 AND share <= 1),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  UNIQUE (property_id, owner_id, ownership_right)
);

CREATE TABLE core.property_commitment (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  kind            text NOT NULL CHECK (kind IN ('fiscal', 'certification', 'easement', 'other')),
  label           text NOT NULL,
  starts_on       date,
  ends_on         date,
  attachment_id   uuid REFERENCES core.attachment(id),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  CHECK (ends_on IS NULL OR starts_on IS NULL OR ends_on >= starts_on)
);

-- Accès par propriété pour les rôles non gestionnaires.
ALTER TABLE core.membership ADD CONSTRAINT membership_id_org_uq UNIQUE (id, organization_id);
CREATE TABLE core.property_access (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  membership_id   uuid NOT NULL,
  level           text NOT NULL CHECK (level IN ('read', 'write')),
  granted_at      timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (membership_id, organization_id) REFERENCES core.membership (id, organization_id),
  UNIQUE (property_id, membership_id)
);

-- Parcelles cadastrales -------------------------------------------------------
CREATE TABLE core.cadastral_parcel (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id     uuid NOT NULL,
  property_id         uuid NOT NULL,
  insee_code          char(5) NOT NULL CHECK (insee_code ~ '^[0-9][0-9AB][0-9]{3}$'),
  prefix              char(3) NOT NULL DEFAULT '000' CHECK (prefix ~ '^[0-9]{3}$'),
  section             varchar(2) NOT NULL CHECK (section ~ '^[0-9A-Z]{1,2}$'),
  number              varchar(4) NOT NULL CHECK (number ~ '^[0-9]{1,4}$'),
  lieu_dit            text,
  area_cadastral_m2   integer CHECK (area_cadastral_m2 > 0),
  cadastral_nature    text,
  source              text NOT NULL,
  imported_at         timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  UNIQUE (id, property_id),
  UNIQUE (organization_id, insee_code, prefix, section, number)
);

-- Parcelles forestières et unités de gestion --------------------------------------
CREATE TABLE core.forest_parcel (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  code            text NOT NULL CHECK (length(btrim(code)) > 0),
  name            text,
  area_declared_ha numeric(12, 4) CHECK (area_declared_ha >= 0),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  UNIQUE (property_id, code),
  UNIQUE (id, property_id)
);

CREATE TABLE core.management_unit (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id  uuid NOT NULL,
  property_id      uuid NOT NULL,
  forest_parcel_id uuid NOT NULL,
  code             text NOT NULL CHECK (length(btrim(code)) > 0),
  area_declared_ha numeric(12, 4) CHECK (area_declared_ha >= 0),
  status           text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'retired')),
  created_at       timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (forest_parcel_id, property_id) REFERENCES core.forest_parcel (id, property_id),
  UNIQUE (forest_parcel_id, code),
  UNIQUE (id, property_id)
);

CREATE TABLE core.mu_cadastral_link (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id     uuid NOT NULL,
  property_id         uuid NOT NULL,
  management_unit_id  uuid NOT NULL,
  cadastral_parcel_id uuid NOT NULL,
  area_declared_ha    numeric(12, 4) CHECK (area_declared_ha > 0),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (management_unit_id, property_id) REFERENCES core.management_unit (id, property_id),
  FOREIGN KEY (cadastral_parcel_id, property_id) REFERENCES core.cadastral_parcel (id, property_id),
  UNIQUE (management_unit_id, cadastral_parcel_id)
);

-- Contrôle des surfaces DÉCLARÉES (le contrôle SIG est en 0006s). Aucun seuil : écarts affichés.
CREATE VIEW core.property_declared_area_check WITH (security_invoker = true) AS
  SELECT p.id AS property_id,
         p.organization_id,
         p.area_psg_declared_ha,
         (SELECT sum(mu.area_declared_ha) FROM core.management_unit mu WHERE mu.property_id = p.id AND mu.status = 'active') AS sum_mu_declared_ha,
         (SELECT count(*) FROM core.management_unit mu WHERE mu.property_id = p.id AND mu.status = 'active' AND mu.area_declared_ha IS NULL) AS mu_without_declared_area,
         (SELECT sum(cp.area_cadastral_m2) / 10000.0 FROM core.cadastral_parcel cp WHERE cp.property_id = p.id) AS sum_cadastral_declared_ha,
         p.area_cadastral_declared_ha
    FROM core.property p;

CREATE VIEW core.property_declared_area_gap WITH (security_invoker = true) AS
  SELECT c.*,
         c.sum_mu_declared_ha - c.area_psg_declared_ha AS mu_minus_psg_ha,
         c.sum_cadastral_declared_ha - c.area_cadastral_declared_ha AS cadastral_sum_minus_declared_ha
    FROM core.property_declared_area_check c;

-- Accès ----------------------------------------------------------------------
CREATE FUNCTION app.can_access_property(p_property_id uuid, p_level text DEFAULT 'read') RETURNS boolean
  LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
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
REVOKE ALL ON FUNCTION app.can_access_property(uuid, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.can_access_property(uuid, text) TO foret_app;

-- RLS : tables portées par une propriété.
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['property_owner', 'property_commitment', 'cadastral_parcel', 'forest_parcel', 'management_unit', 'mu_cadastral_link'] LOOP
    EXECUTE format('ALTER TABLE core.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE core.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY tenant_read ON core.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id))', t);
    EXECUTE format('CREATE POLICY tenant_insert ON core.%I FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
    EXECUTE format('CREATE POLICY tenant_update ON core.%I FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write'')) WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
    EXECUTE format('CREATE POLICY tenant_delete ON core.%I FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage())', t);
    EXECUTE format('CREATE POLICY owner_all ON core.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', t);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON core.%I TO foret_app', t);
  END LOOP;
END $$;

ALTER TABLE core.property ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.property FORCE ROW LEVEL SECURITY;
CREATE POLICY property_read ON core.property FOR SELECT TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(id));
CREATE POLICY property_insert ON core.property FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_manage());
CREATE POLICY property_update ON core.property FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(id, 'write')) WITH CHECK (organization_id = app.current_org_id());
CREATE POLICY property_delete ON core.property FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage());
CREATE POLICY owner_all ON core.property FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT, INSERT, UPDATE, DELETE ON core.property TO foret_app;

ALTER TABLE core.property_access ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.property_access FORCE ROW LEVEL SECURITY;
CREATE POLICY property_access_read ON core.property_access FOR SELECT TO foret_app USING (organization_id = app.current_org_id());
CREATE POLICY property_access_write ON core.property_access FOR ALL TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage()) WITH CHECK (organization_id = app.current_org_id() AND app.can_manage());
CREATE POLICY owner_all ON core.property_access FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT, INSERT, UPDATE, DELETE ON core.property_access TO foret_app;

-- Propriétaires : nom affiché visible des gestionnaires et des membres ayant accès à une propriété liée.
ALTER TABLE core.owner ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.owner FORCE ROW LEVEL SECURITY;
CREATE POLICY owner_read ON core.owner FOR SELECT TO foret_app USING (
  organization_id = app.current_org_id()
  AND (app.can_manage() OR EXISTS (SELECT 1 FROM core.property_owner po WHERE po.owner_id = owner.id)));
CREATE POLICY owner_write ON core.owner FOR ALL TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage()) WITH CHECK (organization_id = app.current_org_id() AND app.can_manage());
CREATE POLICY owner_all ON core.owner FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT, INSERT, UPDATE, DELETE ON core.owner TO foret_app;

ALTER TABLE core.owner_private ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.owner_private FORCE ROW LEVEL SECURITY;
CREATE POLICY owner_private_manage ON core.owner_private FOR ALL TO foret_app
  USING (organization_id = app.current_org_id() AND app.can_manage())
  WITH CHECK (organization_id = app.current_org_id() AND app.can_manage());
CREATE POLICY owner_all ON core.owner_private FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT, INSERT, UPDATE, DELETE ON core.owner_private TO foret_app;

GRANT SELECT ON core.property_declared_area_check, core.property_declared_area_gap TO foret_app;

-- Audit ----------------------------------------------------------------------
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['owner', 'owner_private', 'property', 'property_owner', 'property_commitment', 'property_access',
                           'cadastral_parcel', 'forest_parcel', 'management_unit', 'mu_cadastral_link'] LOOP
    EXECUTE format('CREATE TRIGGER %I AFTER INSERT OR UPDATE OR DELETE ON core.%I FOR EACH ROW EXECUTE FUNCTION audit.capture()', t || '_audit', t);
  END LOOP;
END $$;

RESET ROLE;
