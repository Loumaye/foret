-- 0010 — Référentiels d'inventaire versionnés (portée plateforme ou organisation) et descriptions
-- déclarées de peuplement (PSG). Aucune valeur préchargée.
--
-- Règles communes aux référentiels versionnés (« têtes ») :
--   * portée : platform (organization_id NULL, écrit par foret_owner seulement) ou organization ;
--   * statut DRAFT → ACTIVE → ARCHIVED ; seule une version DRAFT est modifiable ou supprimable ;
--   * l'activation exige une source et fige un content_hash (contenu canonique, enfants compris) ;
--   * une version ACTIVE ou ARCHIVED ne change plus, sauf ACTIVE → ARCHIVED ;
--   * les lignes enfants (classes, valeurs, décisions, types) suivent l'état de leur tête.

SET ROLE foret_owner;

-- Fonctions communes -----------------------------------------------------------------------

-- Auteur d'une décision : toujours l'utilisateur du contexte quand c'est l'application qui écrit.
CREATE FUNCTION app.decision_author() RETURNS uuid
  LANGUAGE sql STABLE AS $$ SELECT CASE WHEN current_user = 'foret_app' THEN app.current_user_id() END $$;

-- Garde des têtes versionnées.
CREATE FUNCTION ref.guard_versioned() RETURNS trigger LANGUAGE plpgsql AS $$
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

-- Garde des lignes enfants : écriture seulement si la tête est DRAFT.
CREATE FUNCTION ref.guard_child() RETURNS trigger LANGUAGE plpgsql AS $$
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
END $$;

-- Un référentiel référencé doit être de portée plateforme ou de la même organisation.
CREATE FUNCTION ref.check_same_scope(p_table text, p_id uuid, p_org uuid) RETURNS void LANGUAGE plpgsql AS $$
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
END $$;

-- Un référentiel utilisé doit être ACTIVE.
CREATE FUNCTION ref.check_active(p_table text, p_id uuid) RETURNS void LANGUAGE plpgsql AS $$
DECLARE st text;
BEGIN
  IF p_id IS NULL THEN RETURN; END IF;
  EXECUTE format('SELECT status FROM ref.%I WHERE id = $1', p_table) INTO st USING p_id;
  IF st IS DISTINCT FROM 'ACTIVE' THEN
    RAISE EXCEPTION 'ref.% % doit être ACTIVE pour être utilisé (statut : %)', p_table, p_id, coalesce(st, 'absent') USING ERRCODE = '23514';
  END IF;
END $$;

-- Colonnes communes, ajoutées par une procédure pour rester identiques partout.
CREATE PROCEDURE ref.add_versioned_columns(p_table text) LANGUAGE plpgsql AS $$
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
END $$;

-- RLS et garde d'une table enfant : visibilité et écriture déduites de la tête.
CREATE PROCEDURE ref.setup_child(p_table text, p_parent text, p_col text) LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE format('CREATE TRIGGER %1$s_guard BEFORE INSERT OR UPDATE OR DELETE ON ref.%1$I FOR EACH ROW EXECUTE FUNCTION ref.guard_child(%2$L, %3$L)', p_table, p_parent, p_col);
  EXECUTE format('ALTER TABLE ref.%I ENABLE ROW LEVEL SECURITY', p_table);
  EXECUTE format('ALTER TABLE ref.%I FORCE ROW LEVEL SECURITY', p_table);
  EXECUTE format('CREATE POLICY read_scope ON ref.%I FOR SELECT TO foret_app USING (EXISTS (SELECT 1 FROM ref.%I p WHERE p.id = %I))', p_table, p_parent, p_col);
  EXECUTE format('CREATE POLICY write_org ON ref.%I FOR ALL TO foret_app USING (EXISTS (SELECT 1 FROM ref.%I p WHERE p.id = %I AND p.organization_id = app.current_org_id() AND app.can_manage())) WITH CHECK (EXISTS (SELECT 1 FROM ref.%I p WHERE p.id = %I AND p.organization_id = app.current_org_id() AND app.can_manage()))', p_table, p_parent, p_col, p_parent, p_col);
  EXECUTE format('CREATE POLICY owner_all ON ref.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', p_table);
  EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON ref.%I TO foret_app', p_table);
  EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON ref.%1$I FOR EACH ROW EXECUTE FUNCTION audit.capture()', p_table);
END $$;

-- Schémas de classes de diamètre : libellés tels qu'écrits, sans bornes -------------------------
CREATE TABLE ref.dbh_class_scheme (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code        text NOT NULL CHECK (length(btrim(code)) > 0),
  version     integer NOT NULL CHECK (version > 0),
  label       text NOT NULL,
  description text
);
CALL ref.add_versioned_columns('dbh_class_scheme');

CREATE TABLE ref.dbh_class (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  scheme_id        uuid NOT NULL REFERENCES ref.dbh_class_scheme(id),
  label_as_written text NOT NULL CHECK (length(btrim(label_as_written)) > 0),
  sort_order       integer NOT NULL,
  UNIQUE (scheme_id, label_as_written),
  UNIQUE (scheme_id, sort_order),
  UNIQUE (id, scheme_id)
);
CALL ref.setup_child('dbh_class', 'dbh_class_scheme', 'scheme_id');

-- Conventions de classes : bornes et diamètre représentatif, versionnés à part ---------------------
CREATE TABLE ref.dbh_class_convention (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  scheme_id           uuid NOT NULL REFERENCES ref.dbh_class_scheme(id),
  code                text NOT NULL,
  version             integer NOT NULL CHECK (version > 0),
  representative_rule text NOT NULL CHECK (representative_rule IN ('class_midpoint', 'declared_per_class', 'other')),
  rule_description    text NOT NULL CHECK (length(btrim(rule_description)) > 0),
  dbh_measure_height_m numeric(4, 2) CHECK (dbh_measure_height_m > 0),
  validated_by        uuid REFERENCES core.app_user(id),
  validated_at        timestamptz,
  validation_note     text,
  CHECK ((validated_by IS NULL) = (validated_at IS NULL))
);
CALL ref.add_versioned_columns('dbh_class_convention');

CREATE TABLE ref.dbh_class_convention_value (
  id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  convention_id         uuid NOT NULL REFERENCES ref.dbh_class_convention(id),
  dbh_class_id          uuid NOT NULL REFERENCES ref.dbh_class(id),
  min_cm                numeric(7, 2) NOT NULL CHECK (min_cm >= 0),
  max_cm                numeric(7, 2),
  representative_dbh_cm numeric(7, 2) NOT NULL CHECK (representative_dbh_cm > 0),
  UNIQUE (convention_id, dbh_class_id),
  CHECK (max_cm IS NULL OR max_cm > min_cm),
  CHECK (representative_dbh_cm >= min_cm AND (max_cm IS NULL OR representative_dbh_cm < max_cm))
);
CALL ref.setup_child('dbh_class_convention_value', 'dbh_class_convention', 'convention_id');

-- La classe doit appartenir au schéma de la convention.
CREATE FUNCTION ref.check_convention_value() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM ref.dbh_class c JOIN ref.dbh_class_convention v ON v.scheme_id = c.scheme_id
                  WHERE c.id = NEW.dbh_class_id AND v.id = NEW.convention_id) THEN
    RAISE EXCEPTION 'La classe % n''appartient pas au schéma de la convention', NEW.dbh_class_id USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER dbh_class_convention_value_scheme BEFORE INSERT OR UPDATE ON ref.dbh_class_convention_value
  FOR EACH ROW EXECUTE FUNCTION ref.check_convention_value();

-- Activation d'une convention : décision humaine, complétude, ordre sans chevauchement.
CREATE FUNCTION ref.check_convention_activation() RETURNS trigger LANGUAGE plpgsql AS $$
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
CREATE TRIGGER dbh_class_convention_activation BEFORE UPDATE ON ref.dbh_class_convention
  FOR EACH ROW EXECUTE FUNCTION ref.check_convention_activation();

CREATE FUNCTION ref.check_convention_scope() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  PERFORM ref.check_same_scope('dbh_class_scheme', NEW.scheme_id, NEW.organization_id);
  RETURN NEW;
END $$;
CREATE TRIGGER dbh_class_convention_scope BEFORE INSERT OR UPDATE ON ref.dbh_class_convention
  FOR EACH ROW EXECUTE FUNCTION ref.check_convention_scope();

-- Estimateurs, définitions de Hdom -----------------------------------------------------------
CREATE TABLE ref.estimator_definition (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code       text NOT NULL,
  version    integer NOT NULL CHECK (version > 0),
  label      text NOT NULL,
  definition jsonb NOT NULL CHECK (jsonb_typeof(definition) = 'object' AND definition ? 'kind')
);
CALL ref.add_versioned_columns('estimator_definition');

CREATE TABLE ref.hdom_definition (
  id      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code    text NOT NULL,
  version integer NOT NULL CHECK (version > 0),
  label   text NOT NULL,
  rule    jsonb NOT NULL CHECK (jsonb_typeof(rule) = 'object' AND rule ? 'kind')
);
CALL ref.add_versioned_columns('hdom_definition');

-- Protocoles d'inventaire --------------------------------------------------------------------
CREATE TABLE ref.inventory_protocol (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code        text NOT NULL,
  version     integer NOT NULL DEFAULT 1 CHECK (version = 1),  -- la tête n'est pas versionnée ; ses versions le sont
  label       text NOT NULL,
  description text
);
CALL ref.add_versioned_columns('inventory_protocol');

CREATE TABLE ref.inventory_protocol_version (
  id                      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  protocol_id             uuid NOT NULL REFERENCES ref.inventory_protocol(id),
  code                    text NOT NULL,
  version                 integer NOT NULL CHECK (version > 0),
  documentation_status    text NOT NULL CHECK (documentation_status IN ('documented', 'inferred', 'unknown')),
  measurement_mode        text NOT NULL CHECK (measurement_mode IN ('class_tally', 'individual_tree', 'typological', 'mixed')),
  sampling_method         text NOT NULL CHECK (sampling_method IN ('full_census', 'fixed_area_plot', 'concentric_plot', 'relascope', 'typological', 'custom', 'unknown')),
  plot_design             jsonb CHECK (plot_design IS NULL OR jsonb_typeof(plot_design) = 'object'),
  dbh_class_scheme_id     uuid REFERENCES ref.dbh_class_scheme(id),
  height_measurement      text NOT NULL CHECK (height_measurement IN ('none', 'all_trees', 'sample', 'designated_trees', 'unknown')),
  slope_correction        text NOT NULL CHECK (slope_correction IN ('none', 'horizontal_distances_measured', 'projected_area_cosine', 'excel_radius_plus_slope_pct', 'unknown')),
  area_fraction_semantics text NOT NULL CHECK (area_fraction_semantics IN ('retained_fraction', 'lost_fraction', 'not_applicable', 'unknown')),
  tree_variables          jsonb NOT NULL DEFAULT '[]' CHECK (jsonb_typeof(tree_variables) = 'array'),
  historical_estimator_id uuid REFERENCES ref.estimator_definition(id),
  hdom_definition_id      uuid REFERENCES ref.hdom_definition(id),
  description             text,
  CHECK (measurement_mode NOT IN ('class_tally', 'mixed') OR dbh_class_scheme_id IS NOT NULL)
);
CALL ref.add_versioned_columns('inventory_protocol_version');
CREATE UNIQUE INDEX inventory_protocol_version_uq ON ref.inventory_protocol_version (protocol_id, version);

-- Une version de protocole : même portée que son protocole, références visibles et de même portée.
CREATE FUNCTION ref.check_protocol_version() RETURNS trigger LANGUAGE plpgsql AS $$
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
CREATE TRIGGER inventory_protocol_version_check BEFORE INSERT OR UPDATE ON ref.inventory_protocol_version
  FOR EACH ROW EXECUTE FUNCTION ref.check_protocol_version();

-- Décisions humaines attachées à une version de protocole (ex. cellule vide = 0), figées avec elle.
CREATE TABLE ref.protocol_version_decision (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  protocol_version_id uuid NOT NULL REFERENCES ref.inventory_protocol_version(id),
  aspect              text NOT NULL CHECK (aspect IN ('empty_cell_semantics', 'slope_correction', 'area_fraction_semantics', 'other')),
  value               text NOT NULL CHECK (length(btrim(value)) > 0),
  note                text NOT NULL CHECK (length(btrim(note)) > 0),
  decided_by          uuid NOT NULL DEFAULT app.decision_author() REFERENCES core.app_user(id),
  decided_at          timestamptz NOT NULL DEFAULT now(),
  UNIQUE (protocol_version_id, aspect),
  CHECK (aspect <> 'empty_cell_semantics' OR value IN ('zero', 'unknown'))
);
CALL ref.setup_child('protocol_version_decision', 'inventory_protocol_version', 'protocol_version_id');

-- Tarifs de cubage ----------------------------------------------------------------------------
CREATE TABLE ref.volume_tariff (
  id      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code    text NOT NULL,
  version integer NOT NULL DEFAULT 1 CHECK (version = 1),
  label   text NOT NULL
);
CALL ref.add_versioned_columns('volume_tariff');

CREATE TABLE ref.volume_tariff_version (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tariff_id        uuid NOT NULL REFERENCES ref.volume_tariff(id),
  code             text NOT NULL,
  version          integer NOT NULL CHECK (version > 0),
  required_inputs  jsonb NOT NULL CHECK (jsonb_typeof(required_inputs) = 'array' AND jsonb_array_length(required_inputs) > 0),
  formula          jsonb NOT NULL CHECK (jsonb_typeof(formula) = 'object'),
  output_unit      text NOT NULL REFERENCES ref.unit(code),
  volume_kind      text NOT NULL,
  validity_domain  jsonb NOT NULL CHECK (jsonb_typeof(validity_domain) = 'object'),
  species_scope    text[] NOT NULL CHECK (cardinality(species_scope) > 0),
  geographic_scope jsonb NOT NULL CHECK (jsonb_typeof(geographic_scope) = 'object'),
  tests            jsonb NOT NULL DEFAULT '[]' CHECK (jsonb_typeof(tests) = 'array')
);
CALL ref.add_versioned_columns('volume_tariff_version');
ALTER TABLE ref.volume_tariff_version ADD CONSTRAINT volume_tariff_version_active_tested CHECK (status <> 'ACTIVE' OR jsonb_array_length(tests) > 0);

CREATE FUNCTION ref.check_tariff_version() RETURNS trigger LANGUAGE plpgsql AS $$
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
CREATE TRIGGER volume_tariff_version_check BEFORE INSERT OR UPDATE ON ref.volume_tariff_version
  FOR EACH ROW EXECUTE FUNCTION ref.check_tariff_version();

-- Typologies (inventaire typologique futur) -----------------------------------------------------
CREATE TABLE ref.typology (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code        text NOT NULL,
  version     integer NOT NULL CHECK (version > 0),
  label       text NOT NULL,
  description text
);
CALL ref.add_versioned_columns('typology');

CREATE TABLE ref.typology_type (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  typology_id uuid NOT NULL REFERENCES ref.typology(id),
  code        text NOT NULL,
  label       text NOT NULL,
  definition  jsonb NOT NULL DEFAULT '{}' CHECK (jsonb_typeof(definition) = 'object'),
  UNIQUE (typology_id, code)
);
CALL ref.setup_child('typology_type', 'typology', 'typology_id');

-- Hash de contenu d'une tête, enfants compris (canonique : jsonb trié par PostgreSQL) ---------------
CREATE FUNCTION ref.content_hash(p_table text, p_id uuid, p_row jsonb) RETURNS char(64) LANGUAGE plpgsql STABLE AS $$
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

-- Descriptions déclarées de peuplement (PSG) — jamais lues par le moteur de calcul ----------------
CREATE TABLE core.declared_stand_description (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id      uuid NOT NULL,
  property_id          uuid NOT NULL,
  source_attachment_id uuid NOT NULL REFERENCES core.attachment(id),
  type_code_as_written text NOT NULL CHECK (length(btrim(type_code_as_written)) > 0),
  label_as_written     text NOT NULL,
  declared_area_ha     numeric(12, 4) CHECK (declared_area_ha >= 0),
  description_text     text,
  page                 integer CHECK (page > 0),
  locator              text NOT NULL,
  created_at           timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  UNIQUE (property_id, source_attachment_id, type_code_as_written),
  UNIQUE (id, property_id)
);

CREATE TABLE core.declared_stand_value (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id     uuid NOT NULL,
  property_id         uuid NOT NULL,
  description_id      uuid NOT NULL,
  quantity_as_written text NOT NULL,
  value               numeric NOT NULL,
  unit_as_written     text NOT NULL,
  qualifier           text NOT NULL CHECK (qualifier IN ('exact', 'approx', 'unit_doubtful')),
  subject_as_written  text,
  page                integer CHECK (page > 0),
  locator             text NOT NULL,
  excerpt             text NOT NULL,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (description_id, property_id) REFERENCES core.declared_stand_description (id, property_id)
);

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['declared_stand_description', 'declared_stand_value'] LOOP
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

GRANT EXECUTE ON FUNCTION app.decision_author() TO foret_app;

RESET ROLE;
