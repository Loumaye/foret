-- 0011 — Inventaire : campagnes, sessions, strates, placettes (identité + révisions immuables),
-- colonnes imprimées, comptages par classe, mesures arbre par arbre, interprétations des libellés,
-- groupes d'affectation, décisions de calcul, valeurs Excel historiques, lots et constats d'import.
-- Sans PostGIS : aucune position de placette ne peut être enregistrée (0011s l'ajoute).

SET ROLE foret_owner;

CREATE SCHEMA inv AUTHORIZATION foret_owner;
GRANT USAGE ON SCHEMA inv TO foret_app;

-- Fonctions communes ----------------------------------------------------------------------------
CREATE FUNCTION inv.forbid_mutation() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'inv.% : donnée immuable (correction = nouvelle révision ou nouvelle décision)', TG_TABLE_NAME USING ERRCODE = '42501';
END $$;

-- Seule la clôture d'une décision (superseded_at NULL → valeur) est permise ; tout le reste est figé.
CREATE FUNCTION inv.allow_only_supersede() RETURNS trigger LANGUAGE plpgsql AS $$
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

CREATE PROCEDURE inv.setup_property_table(p_table text) LANGUAGE plpgsql AS $$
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
END $$;

CREATE PROCEDURE inv.make_immutable(p_table text) LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE format('CREATE TRIGGER %1$s_immutable BEFORE UPDATE OR DELETE ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.forbid_mutation()', p_table);
END $$;

-- Campagnes, lots d'import, sessions, strates --------------------------------------------------
CREATE TABLE inv.inventory_campaign (
  id                          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id             uuid NOT NULL,
  property_id                 uuid NOT NULL,
  code                        text NOT NULL CHECK (length(btrim(code)) > 0),
  label                       text NOT NULL,
  primary_protocol_version_id uuid REFERENCES ref.inventory_protocol_version(id),
  source_attachment_id        uuid REFERENCES core.attachment(id),
  observed_from               date,
  observed_to                 date,
  status                      text NOT NULL DEFAULT 'importing' CHECK (status IN ('importing', 'imported', 'closed')),
  created_at                  timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  UNIQUE (property_id, code),
  UNIQUE (id, property_id),
  CHECK (observed_to IS NULL OR observed_from IS NULL OR observed_to >= observed_from)
);

CREATE TABLE inv.import_batch (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id      uuid NOT NULL,
  property_id          uuid NOT NULL,
  campaign_id          uuid NOT NULL,
  source_attachment_id uuid REFERENCES core.attachment(id),
  source_sha256        char(64) CHECK (source_sha256 ~ '^[0-9a-f]{64}$'),
  source_description   text NOT NULL CHECK (length(btrim(source_description)) > 0),
  parser_name          text NOT NULL,
  parser_version       text NOT NULL,
  imported_by          uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  imported_at          timestamptz NOT NULL DEFAULT now(),
  counts               jsonb NOT NULL DEFAULT '{}' CHECK (jsonb_typeof(counts) = 'object'),
  status               text NOT NULL DEFAULT 'in_progress' CHECK (status IN ('in_progress', 'committed')),
  committed_at         timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  UNIQUE (id, campaign_id),
  CHECK ((status = 'committed') = (committed_at IS NOT NULL))
);

-- Un lot validé est figé ; seul in_progress → committed est permis.
CREATE FUNCTION inv.guard_import_batch() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' OR OLD.status = 'committed'
     OR (to_jsonb(OLD) - ARRAY['status', 'committed_at', 'counts']) <> (to_jsonb(NEW) - ARRAY['status', 'committed_at', 'counts']) THEN
    RAISE EXCEPTION 'inv.import_batch : un lot n''est modifiable que pour être validé (in_progress → committed)' USING ERRCODE = '42501';
  END IF;
  RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END $$;
CREATE TRIGGER import_batch_guard BEFORE UPDATE OR DELETE ON inv.import_batch FOR EACH ROW EXECUTE FUNCTION inv.guard_import_batch();

CREATE FUNCTION inv.check_batch_open(p_batch uuid) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
  IF p_batch IS NULL THEN RETURN; END IF;
  IF NOT EXISTS (SELECT 1 FROM inv.import_batch WHERE id = p_batch AND status = 'in_progress') THEN
    RAISE EXCEPTION 'Lot d''import % validé ou inexistant : aucune ligne ne peut y être ajoutée', p_batch USING ERRCODE = '23514';
  END IF;
END $$;

CREATE TABLE inv.field_session (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id     uuid NOT NULL,
  property_id         uuid NOT NULL,
  campaign_id         uuid NOT NULL,
  observed_on         date,
  label_as_written    text,
  protocol_version_id uuid REFERENCES ref.inventory_protocol_version(id),
  source_locator      text,
  import_batch_id     uuid,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  FOREIGN KEY (import_batch_id, campaign_id) REFERENCES inv.import_batch (id, campaign_id),
  UNIQUE (id, campaign_id)
);

CREATE TABLE inv.stratum (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id     uuid NOT NULL,
  property_id         uuid NOT NULL,
  campaign_id         uuid NOT NULL,
  label_as_written    text NOT NULL CHECK (length(btrim(label_as_written)) > 0),
  protocol_version_id uuid REFERENCES ref.inventory_protocol_version(id),
  source_locator      text,
  import_batch_id     uuid,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  FOREIGN KEY (import_batch_id, campaign_id) REFERENCES inv.import_batch (id, campaign_id),
  UNIQUE (campaign_id, label_as_written),
  UNIQUE (id, campaign_id),
  UNIQUE (id, property_id)
);

-- Références de protocole des campagnes, sessions et strates : visibles, même portée.
CREATE FUNCTION inv.check_protocol_ref() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE pv uuid := (to_jsonb(NEW) ->> CASE WHEN TG_TABLE_NAME = 'inventory_campaign' THEN 'primary_protocol_version_id' ELSE 'protocol_version_id' END)::uuid;
BEGIN
  PERFORM ref.check_same_scope('inventory_protocol_version', pv, NEW.organization_id);
  PERFORM ref.check_active('inventory_protocol_version', pv);
  RETURN NEW;
END $$;
CREATE TRIGGER inventory_campaign_protocol BEFORE INSERT OR UPDATE ON inv.inventory_campaign FOR EACH ROW EXECUTE FUNCTION inv.check_protocol_ref();
CREATE TRIGGER field_session_protocol BEFORE INSERT OR UPDATE ON inv.field_session FOR EACH ROW EXECUTE FUNCTION inv.check_protocol_ref();
CREATE TRIGGER stratum_protocol BEFORE INSERT OR UPDATE ON inv.stratum FOR EACH ROW EXECUTE FUNCTION inv.check_protocol_ref();

-- Placettes : identité stable + révisions immuables ---------------------------------------------
CREATE TABLE inv.plot (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  campaign_id     uuid NOT NULL,
  created_at      timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  UNIQUE (id, campaign_id),
  UNIQUE (id, property_id)
);

CREATE TABLE inv.plot_revision (
  id                            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id               uuid NOT NULL,
  property_id                   uuid NOT NULL,
  campaign_id                   uuid NOT NULL,
  plot_id                       uuid NOT NULL,
  revision_no                   integer NOT NULL CHECK (revision_no > 0),
  supersedes_revision_id        uuid UNIQUE REFERENCES inv.plot_revision(id),
  revision_reason               text,
  import_batch_id               uuid NOT NULL,
  stratum_id                    uuid,
  field_session_id              uuid,
  protocol_version_id           uuid NOT NULL REFERENCES ref.inventory_protocol_version(id),
  protocol_basis                text NOT NULL CHECK (protocol_basis IN ('plot_sheet', 'field_session', 'stratum', 'campaign_primary')),
  protocol_basis_evidence       jsonb NOT NULL DEFAULT '{}' CHECK (jsonb_typeof(protocol_basis_evidence) = 'object'),
  field_sheet_number_as_written text,
  observed_on                   date,
  date_as_written               text,
  commune_as_written            text,
  cadastral_ref_as_written      text,
  remark_as_written             text,
  area_entered_ha               numeric(10, 6) CHECK (area_entered_ha > 0),
  radius_m_entered              numeric(8, 3) CHECK (radius_m_entered > 0),
  slope_pct_entered             numeric(6, 2) CHECK (slope_pct_entered >= 0),
  area_fraction_entered         numeric(6, 4) CHECK (area_fraction_entered > 0 AND area_fraction_entered <= 1),
  position_status               text NOT NULL DEFAULT 'unknown' CHECK (position_status IN ('unknown', 'measured', 'digitized')),
  position_source               text,
  position_method               text,
  source_attachment_id          uuid REFERENCES core.attachment(id),
  source_locator                text NOT NULL CHECK (length(btrim(source_locator)) > 0),
  created_at                    timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (plot_id, campaign_id) REFERENCES inv.plot (id, campaign_id),
  FOREIGN KEY (import_batch_id, campaign_id) REFERENCES inv.import_batch (id, campaign_id),
  FOREIGN KEY (stratum_id, campaign_id) REFERENCES inv.stratum (id, campaign_id),
  FOREIGN KEY (field_session_id, campaign_id) REFERENCES inv.field_session (id, campaign_id),
  UNIQUE (plot_id, revision_no),
  UNIQUE (id, property_id),
  UNIQUE (id, campaign_id),
  CHECK ((supersedes_revision_id IS NULL) = (revision_no = 1)),
  CHECK (supersedes_revision_id IS NULL OR coalesce(length(btrim(revision_reason)), 0) > 0),
  CHECK ((position_status = 'unknown') = (position_source IS NULL AND position_method IS NULL)),
  -- Sans PostGIS, aucune position ne peut être enregistrée ; 0011s remplace cette contrainte.
  CONSTRAINT plot_revision_position_needs_geometry CHECK (position_status = 'unknown')
);

CREATE FUNCTION inv.check_plot_revision() RETURNS trigger LANGUAGE plpgsql AS $$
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
CREATE TRIGGER plot_revision_check BEFORE INSERT ON inv.plot_revision FOR EACH ROW EXECUTE FUNCTION inv.check_plot_revision();

-- Révision active : celle qu'aucune autre ne remplace.
CREATE VIEW inv.plot_active_revision WITH (security_invoker = true) AS
  SELECT r.* FROM inv.plot_revision r
   WHERE NOT EXISTS (SELECT 1 FROM inv.plot_revision n WHERE n.supersedes_revision_id = r.id);

-- Libellés d'essence tels qu'écrits et leurs interprétations -----------------------------------
CREATE TABLE inv.species_label (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id  uuid NOT NULL REFERENCES core.organization(id),
  label_as_written text NOT NULL CHECK (length(label_as_written) > 0),
  created_at       timestamptz NOT NULL DEFAULT now(),
  UNIQUE (organization_id, label_as_written),
  UNIQUE (id, organization_id)
);

CREATE TABLE inv.species_label_interpretation (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id  uuid NOT NULL,
  species_label_id uuid NOT NULL,
  aspect           text NOT NULL CHECK (aspect IN ('species', 'stem_state')),
  species_code     text REFERENCES ref.species(stable_code),
  stem_state       text CHECK (stem_state IN ('live', 'dead_standing')),
  status           text NOT NULL CHECK (status IN ('candidate', 'confirmed', 'rejected')),
  basis            text NOT NULL CHECK (basis IN ('written_on_sheet', 'deduced', 'human_decision')),
  evidence         jsonb NOT NULL DEFAULT '{}' CHECK (jsonb_typeof(evidence) = 'object'),
  decided_by       uuid REFERENCES core.app_user(id),
  decided_at       timestamptz,
  decision_note    text,
  created_at       timestamptz NOT NULL DEFAULT now(),
  superseded_at    timestamptz,
  FOREIGN KEY (species_label_id, organization_id) REFERENCES inv.species_label (id, organization_id),
  CHECK ((aspect = 'species') = (species_code IS NOT NULL)),
  CHECK ((aspect = 'stem_state') = (stem_state IS NOT NULL)),
  CHECK ((status IN ('confirmed', 'rejected')) = (basis = 'human_decision')),
  CHECK ((basis = 'human_decision') = (decided_by IS NOT NULL AND decided_at IS NOT NULL AND coalesce(length(btrim(decision_note)), 0) > 0))
);
CREATE UNIQUE INDEX species_label_interpretation_one_confirmed ON inv.species_label_interpretation (species_label_id, aspect)
  WHERE status = 'confirmed' AND superseded_at IS NULL;

-- Décision humaine : auteur imposé (utilisateur du contexte), date imposée.
CREATE FUNCTION inv.stamp_decision() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF current_user = 'foret_app' AND NEW.basis = 'human_decision' THEN
    NEW.decided_by := app.current_user_id();
    NEW.decided_at := now();
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER species_label_interpretation_stamp BEFORE INSERT ON inv.species_label_interpretation FOR EACH ROW EXECUTE FUNCTION inv.stamp_decision();
CREATE TRIGGER species_label_interpretation_frozen BEFORE UPDATE OR DELETE ON inv.species_label_interpretation FOR EACH ROW EXECUTE FUNCTION inv.allow_only_supersede();

-- Colonnes imprimées, comptages, arbres ----------------------------------------------------------
CREATE TABLE inv.plot_column (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id  uuid NOT NULL,
  property_id      uuid NOT NULL,
  plot_revision_id uuid NOT NULL,
  species_label_id uuid NOT NULL,
  source_locator   text NOT NULL CHECK (length(btrim(source_locator)) > 0),
  FOREIGN KEY (plot_revision_id, property_id) REFERENCES inv.plot_revision (id, property_id),
  FOREIGN KEY (species_label_id, organization_id) REFERENCES inv.species_label (id, organization_id),
  UNIQUE (plot_revision_id, species_label_id)
);

CREATE TABLE inv.tally (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id  uuid NOT NULL,
  property_id      uuid NOT NULL,
  plot_revision_id uuid NOT NULL,
  species_label_id uuid NOT NULL,
  dbh_class_id     uuid NOT NULL REFERENCES ref.dbh_class(id),
  stem_count       integer NOT NULL CHECK (stem_count >= 0),
  source_locator   text NOT NULL CHECK (length(btrim(source_locator)) > 0),
  FOREIGN KEY (plot_revision_id, property_id) REFERENCES inv.plot_revision (id, property_id),
  FOREIGN KEY (plot_revision_id, species_label_id) REFERENCES inv.plot_column (plot_revision_id, species_label_id),
  UNIQUE (plot_revision_id, species_label_id, dbh_class_id)
);

CREATE TABLE inv.tree_measurement (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id      uuid NOT NULL,
  property_id          uuid NOT NULL,
  plot_revision_id     uuid NOT NULL,
  species_label_id     uuid NOT NULL,
  tree_ref_as_written  text,
  dbh_cm               numeric(7, 2) CHECK (dbh_cm > 0),
  dbh_measure_height_m numeric(4, 2) CHECK (dbh_measure_height_m > 0),
  total_height_m       numeric(6, 2) CHECK (total_height_m > 0),
  state_as_written     text,
  quality_as_written   text,
  distance_m           numeric(8, 3) CHECK (distance_m >= 0),
  azimuth_value        numeric(7, 3) CHECK (azimuth_value >= 0),
  azimuth_unit         text CHECK (azimuth_unit IN ('deg', 'gon')),
  extra_variables      jsonb NOT NULL DEFAULT '{}' CHECK (jsonb_typeof(extra_variables) = 'object'),
  source_locator       text NOT NULL CHECK (length(btrim(source_locator)) > 0),
  FOREIGN KEY (plot_revision_id, property_id) REFERENCES inv.plot_revision (id, property_id),
  FOREIGN KEY (species_label_id, organization_id) REFERENCES inv.species_label (id, organization_id),
  CHECK ((azimuth_value IS NULL) = (azimuth_unit IS NULL)),
  CHECK (azimuth_unit IS NULL OR (azimuth_unit = 'deg' AND azimuth_value < 360) OR (azimuth_unit = 'gon' AND azimuth_value < 400)),
  CHECK (dbh_cm IS NOT NULL OR total_height_m IS NOT NULL OR state_as_written IS NOT NULL OR quality_as_written IS NOT NULL OR extra_variables <> '{}')
);

-- Les lignes brutes suivent le mode de mesure et le schéma de classes du protocole de LEUR révision,
-- et ne s'ajoutent qu'à une révision dont le lot est encore ouvert.
CREATE FUNCTION inv.check_raw_line() RETURNS trigger LANGUAGE plpgsql AS $$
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
CREATE TRIGGER plot_column_check BEFORE INSERT ON inv.plot_column FOR EACH ROW EXECUTE FUNCTION inv.check_raw_line();
CREATE TRIGGER tally_check BEFORE INSERT ON inv.tally FOR EACH ROW EXECUTE FUNCTION inv.check_raw_line();
CREATE TRIGGER tree_measurement_check BEFORE INSERT ON inv.tree_measurement FOR EACH ROW EXECUTE FUNCTION inv.check_raw_line();

-- Groupes d'affectation (hypothèses) et leurs cibles ---------------------------------------------
CREATE TABLE inv.assignment_group (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  plot_id         uuid,
  stratum_id      uuid,
  level           text NOT NULL CHECK (level IN ('cadastral_parcel', 'forest_parcel', 'management_unit', 'declared_stand')),
  status          text NOT NULL CHECK (status IN ('confirmed', 'candidate', 'ambiguous', 'unknown')),
  basis           text NOT NULL CHECK (basis IN ('written_on_sheet', 'deduced', 'human_decision')),
  rule_code       text,
  evidence        jsonb NOT NULL DEFAULT '{}' CHECK (jsonb_typeof(evidence) = 'object'),
  import_batch_id uuid REFERENCES inv.import_batch(id),
  decided_by      uuid REFERENCES core.app_user(id),
  decided_at      timestamptz,
  decision_note   text,
  created_at      timestamptz NOT NULL DEFAULT now(),
  superseded_at   timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (plot_id, property_id) REFERENCES inv.plot (id, property_id),
  FOREIGN KEY (stratum_id, property_id) REFERENCES inv.stratum (id, property_id),
  UNIQUE (id, property_id),
  CHECK (num_nonnulls(plot_id, stratum_id) = 1),
  CHECK ((status = 'confirmed') = (basis = 'human_decision')),
  CHECK ((basis = 'human_decision') = (decided_by IS NOT NULL AND decided_at IS NOT NULL AND coalesce(length(btrim(decision_note)), 0) > 0)),
  CHECK (status <> 'confirmed' OR import_batch_id IS NULL)
);
CREATE UNIQUE INDEX assignment_group_one_confirmed ON inv.assignment_group (coalesce(plot_id, stratum_id), level)
  WHERE status = 'confirmed' AND superseded_at IS NULL;

CREATE TABLE inv.assignment_target (
  id                            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id               uuid NOT NULL,
  property_id                   uuid NOT NULL,
  group_id                      uuid NOT NULL,
  cadastral_parcel_id           uuid,
  forest_parcel_id              uuid,
  management_unit_id            uuid,
  declared_stand_description_id uuid,
  FOREIGN KEY (group_id, property_id) REFERENCES inv.assignment_group (id, property_id),
  FOREIGN KEY (cadastral_parcel_id, property_id) REFERENCES core.cadastral_parcel (id, property_id),
  FOREIGN KEY (forest_parcel_id, property_id) REFERENCES core.forest_parcel (id, property_id),
  FOREIGN KEY (management_unit_id, property_id) REFERENCES core.management_unit (id, property_id),
  FOREIGN KEY (declared_stand_description_id, property_id) REFERENCES core.declared_stand_description (id, property_id),
  CHECK (num_nonnulls(cadastral_parcel_id, forest_parcel_id, management_unit_id, declared_stand_description_id) = 1)
);
CREATE UNIQUE INDEX assignment_target_uq ON inv.assignment_target
  (group_id, coalesce(cadastral_parcel_id, forest_parcel_id, management_unit_id, declared_stand_description_id));

CREATE FUNCTION inv.check_assignment_target() RETURNS trigger LANGUAGE plpgsql AS $$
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
CREATE TRIGGER assignment_target_level BEFORE INSERT ON inv.assignment_target FOR EACH ROW EXECUTE FUNCTION inv.check_assignment_target();

-- Nombre de cibles selon le statut, vérifié en fin de transaction (le groupe et ses cibles
-- s'écrivent en plusieurs instructions).
CREATE FUNCTION inv.check_assignment_cardinality() RETURNS trigger LANGUAGE plpgsql AS $$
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
CREATE CONSTRAINT TRIGGER assignment_group_cardinality AFTER INSERT ON inv.assignment_group
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION inv.check_assignment_cardinality();
CREATE CONSTRAINT TRIGGER assignment_target_cardinality AFTER INSERT ON inv.assignment_target
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION inv.check_assignment_cardinality();

-- Écriture d'un groupe : auteur imposé ; un groupe importé ne peut être que déduit ou lu ;
-- une confirmation clôt les hypothèses non confirmées actives de la même portée et du même niveau.
CREATE FUNCTION inv.before_assignment_group() RETURNS trigger LANGUAGE plpgsql AS $$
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
CREATE TRIGGER assignment_group_before BEFORE INSERT ON inv.assignment_group FOR EACH ROW EXECUTE FUNCTION inv.before_assignment_group();

CREATE FUNCTION inv.after_assignment_confirmed() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.status = 'confirmed' THEN
    UPDATE inv.assignment_group g SET superseded_at = now()
     WHERE g.id <> NEW.id AND g.level = NEW.level AND g.superseded_at IS NULL AND g.status <> 'confirmed'
       AND g.plot_id IS NOT DISTINCT FROM NEW.plot_id AND g.stratum_id IS NOT DISTINCT FROM NEW.stratum_id;
  END IF;
  RETURN NULL;
END $$;
CREATE TRIGGER assignment_group_after AFTER INSERT ON inv.assignment_group FOR EACH ROW EXECUTE FUNCTION inv.after_assignment_confirmed();
CREATE TRIGGER assignment_group_frozen BEFORE UPDATE OR DELETE ON inv.assignment_group FOR EACH ROW EXECUTE FUNCTION inv.allow_only_supersede();

-- Décisions d'inclusion / exclusion d'une placette dans les calculs ---------------------------------
CREATE TABLE inv.plot_calculation_decision (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  plot_id         uuid NOT NULL,
  decision        text NOT NULL CHECK (decision IN ('exclude', 'include')),
  reason          text NOT NULL CHECK (length(btrim(reason)) > 0),
  basis           text NOT NULL DEFAULT 'human_decision' CHECK (basis = 'human_decision'),
  decided_by      uuid NOT NULL REFERENCES core.app_user(id),
  decided_at      timestamptz NOT NULL,
  superseded_at   timestamptz,
  FOREIGN KEY (plot_id, property_id) REFERENCES inv.plot (id, property_id),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id)
);
CREATE UNIQUE INDEX plot_calculation_decision_one_active ON inv.plot_calculation_decision (plot_id) WHERE superseded_at IS NULL;
CREATE TRIGGER plot_calculation_decision_stamp BEFORE INSERT ON inv.plot_calculation_decision FOR EACH ROW EXECUTE FUNCTION inv.stamp_decision();
CREATE TRIGGER plot_calculation_decision_frozen BEFORE UPDATE OR DELETE ON inv.plot_calculation_decision FOR EACH ROW EXECUTE FUNCTION inv.allow_only_supersede();

-- Valeurs Excel historiques (couche 2) : jamais lues par le moteur ------------------------------
CREATE TABLE inv.historical_value (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id  uuid NOT NULL,
  property_id      uuid NOT NULL,
  campaign_id      uuid NOT NULL,
  plot_id          uuid,
  stratum_id       uuid,
  metric_code      text NOT NULL CHECK (metric_code ~ '^[a-z][a-z0-9_]*$'),
  species_label_id uuid,
  dbh_class_id     uuid REFERENCES ref.dbh_class(id),
  value            numeric,
  value_as_cached  text,
  formula          text,
  flags            text[] NOT NULL DEFAULT '{}',
  source_locator   text NOT NULL CHECK (length(btrim(source_locator)) > 0),
  import_batch_id  uuid NOT NULL,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  FOREIGN KEY (plot_id, campaign_id) REFERENCES inv.plot (id, campaign_id),
  FOREIGN KEY (stratum_id, campaign_id) REFERENCES inv.stratum (id, campaign_id),
  FOREIGN KEY (species_label_id, organization_id) REFERENCES inv.species_label (id, organization_id),
  FOREIGN KEY (import_batch_id, campaign_id) REFERENCES inv.import_batch (id, campaign_id),
  CHECK (num_nonnulls(plot_id, stratum_id) <= 1),
  CHECK (value IS NOT NULL OR value_as_cached IS NOT NULL)
);
CREATE FUNCTION inv.check_historical_value() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  PERFORM inv.check_batch_open(NEW.import_batch_id);
  RETURN NEW;
END $$;
CREATE TRIGGER historical_value_check BEFORE INSERT ON inv.historical_value FOR EACH ROW EXECUTE FUNCTION inv.check_historical_value();

-- Constats d'import ---------------------------------------------------------------------------
CREATE TABLE inv.import_finding (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  campaign_id     uuid NOT NULL,
  plot_id         uuid,
  stratum_id      uuid,
  import_batch_id uuid,
  code            text NOT NULL CHECK (code ~ '^[A-Z][A-Z0-9_]*$'),
  severity        text NOT NULL CHECK (severity IN ('info', 'warning', 'blocking')),
  message         text NOT NULL,
  evidence        jsonb NOT NULL DEFAULT '{}' CHECK (jsonb_typeof(evidence) = 'object'),
  source_locator  text,
  status          text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'resolved', 'accepted')),
  resolution_note text,
  resolved_by     uuid REFERENCES core.app_user(id),
  resolved_at     timestamptz,
  created_at      timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  FOREIGN KEY (plot_id, campaign_id) REFERENCES inv.plot (id, campaign_id),
  FOREIGN KEY (stratum_id, campaign_id) REFERENCES inv.stratum (id, campaign_id),
  FOREIGN KEY (import_batch_id, campaign_id) REFERENCES inv.import_batch (id, campaign_id),
  CHECK (num_nonnulls(plot_id, stratum_id) <= 1),
  CHECK (status = 'open' OR (coalesce(length(btrim(resolution_note)), 0) > 0 AND resolved_by IS NOT NULL AND resolved_at IS NOT NULL))
);
CREATE FUNCTION inv.guard_import_finding() RETURNS trigger LANGUAGE plpgsql AS $$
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
CREATE TRIGGER import_finding_guard BEFORE UPDATE OR DELETE ON inv.import_finding FOR EACH ROW EXECUTE FUNCTION inv.guard_import_finding();

-- Immuabilité du brut et de l'historique ---------------------------------------------------------
CALL inv.make_immutable('plot');
CALL inv.make_immutable('plot_revision');
CALL inv.make_immutable('plot_column');
CALL inv.make_immutable('tally');
CALL inv.make_immutable('tree_measurement');
CALL inv.make_immutable('historical_value');
CALL inv.make_immutable('assignment_target');
CALL inv.make_immutable('field_session');
CALL inv.make_immutable('stratum');

-- RLS et audit ----------------------------------------------------------------------------------
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['inventory_campaign', 'import_batch', 'field_session', 'stratum', 'plot', 'plot_revision',
                           'plot_column', 'tally', 'tree_measurement', 'assignment_group', 'assignment_target',
                           'plot_calculation_decision', 'historical_value', 'import_finding'] LOOP
    CALL inv.setup_property_table(t);
  END LOOP;
END $$;

-- Tables d'organisation (sans propriété) : libellés et interprétations.
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['species_label', 'species_label_interpretation'] LOOP
    EXECUTE format('ALTER TABLE inv.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE inv.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY org_read ON inv.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id())', t);
    EXECUTE format('CREATE POLICY org_insert ON inv.%I FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_write())', t);
    EXECUTE format('CREATE POLICY org_update ON inv.%I FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_write()) WITH CHECK (organization_id = app.current_org_id())', t);
    EXECUTE format('CREATE POLICY owner_all ON inv.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', t);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE ON inv.%I TO foret_app', t);
    EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION audit.capture()', t);
  END LOOP;
END $$;
CALL inv.make_immutable('species_label');

GRANT SELECT ON inv.plot_active_revision TO foret_app;

RESET ROLE;
