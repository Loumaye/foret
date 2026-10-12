-- Étape 5D-D2c — inventaire au compas et module de cubage indépendant : catalogue versionné des méthodes de cubage, choix
-- explicites et motivés, volumes saisis manuellement, exécutions et valeurs de cubage. Non spatial.
-- Documentation : docs/step-5/5D_D2C_COMPAS_CUBAGE.md. Moteurs purs : @foret/caliper-inventory, @foret/cubage.
-- Principes :
--   * aucune migration existante n'est modifiée ; aucune colonne n'est ajoutée à une table existante ; ref.content_hash
--     n'est pas modifiée (la nouvelle table relève de sa branche générale : toutes les colonnes de contenu sont hachées) ;
--   * aucune méthode, aucun coefficient, aucun barème ni aucune table de cubage n'est chargé par la migration ;
--   * une méthode est créée DRAFT et n'est activée que par un humain habilité (garde commune 0010 : source obligatoire,
--     empreinte posée par la base) ; l'activation exige droits d'usage, statut scientifique suffisant, contenu chargé et
--     tests fournis ; elle ne rend jamais une méthode « recommandée » ni « sélectionnée » ;
--   * le choix d'une méthode est un acte humain, motivé et immuable (remplacement = nouvelle ligne qui remplace) ; aucun
--     choix implicite ; un volume saisi est identifié comme tel ;
--   * les exécutions et valeurs sont immuables ; l'empreinte des entrées est recalculée par la base ; les mesures brutes
--     (inv.tree_measurement, inv.tree_measurement_detail) ne sont jamais lues ni modifiées par écriture ;
--   * aucune fonction SECURITY DEFINER ; toute garde s'exécute avec les droits de l'appelant (RLS comprise) et fixe son
--     search_path.
SET ROLE foret_owner;

-- 1. Catalogue des méthodes de cubage ---------------------------------------------------------------------------------------
CREATE TABLE ref.volume_method_version (
  id                         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code                       text NOT NULL CHECK (code ~ '^[A-Za-z0-9][A-Za-z0-9_.-]*$'),
  version                    integer NOT NULL CHECK (version > 0),
  name                       text NOT NULL CHECK (length(btrim(name)) > 0),
  family                     text NOT NULL CHECK (family IN ('ONE_ENTRY_TARIFF', 'TWO_ENTRY_TARIFF', 'MULTI_ENTRY_TARIFF', 'VOLUME_TABLE', 'VOLUME_EQUATION',
                                                             'LOG_SCALING', 'LOCAL_TARIFF', 'MANUAL_VOLUME')),
  author_or_body             text NOT NULL CHECK (length(btrim(author_or_body)) > 0),
  source_document            text NOT NULL CHECK (length(btrim(source_document)) > 0),
  source_edition             text,
  source_date_as_written     text,
  rights_status              text NOT NULL CHECK (rights_status IN ('UNKNOWN', 'NOT_GRANTED', 'INTERNAL_USE_GRANTED', 'REDISTRIBUTION_GRANTED', 'OPEN_LICENCE', 'OWN_DATA')),
  diffusion_status           text NOT NULL CHECK (diffusion_status IN ('NOT_DIFFUSIBLE', 'INTERNAL_ONLY', 'PUBLIC')),
  rights_note                text NOT NULL CHECK (length(btrim(rights_note)) > 0),
  scientific_status          text NOT NULL CHECK (scientific_status IN ('NOT_ASSESSED', 'TRANSCRIBED_UNVERIFIED', 'SOURCE_VERIFIED', 'HUMAN_VALIDATED',
                                                                       'PROVIDED_BY_MANAGER', 'SYNTHETIC_TEST_ONLY')),
  scientific_note            text NOT NULL CHECK (length(btrim(scientific_note)) > 0),
  species_scope              text[] NOT NULL,
  territorial_scope_kind     text NOT NULL CHECK (territorial_scope_kind IN ('NOT_RESTRICTED_BY_SOURCE', 'TERRITORIES')),
  territory_codes            text[],
  territorial_justification  text NOT NULL CHECK (length(btrim(territorial_justification)) > 0),
  site_condition_limits      text,
  inputs                     jsonb NOT NULL CHECK (jsonb_typeof(inputs) = 'array'),
  validity_domain            jsonb NOT NULL CHECK (jsonb_typeof(validity_domain) = 'object'),
  volume_kind                text NOT NULL CHECK (volume_kind IN ('BOIS_FORT_TIGE', 'BOIS_FORT_TOTAL', 'TOTAL_AERIAL', 'MERCHANTABLE_STEM', 'LOG', 'OTHER')),
  volume_source_label        text NOT NULL CHECK (length(btrim(volume_source_label)) > 0),
  bark_convention            text NOT NULL CHECK (bark_convention IN ('OVER_BARK', 'UNDER_BARK', 'UNSPECIFIED')),
  top_cut_kind               text NOT NULL CHECK (top_cut_kind IN ('DIAMETER', 'NONE_DECLARED', 'OTHER')),
  top_cut_value_cm           numeric(6, 2) CHECK (top_cut_value_cm > 0),
  top_cut_description        text,
  output_unit                text NOT NULL REFERENCES ref.unit(code),
  content_kind               text NOT NULL CHECK (content_kind IN ('NOT_LOADED', 'FORMULA', 'TABLE')),
  content_not_loaded_reason  text,
  formula                    jsonb CHECK (formula IS NULL OR jsonb_typeof(formula) = 'object'),
  table_content              jsonb CHECK (table_content IS NULL OR jsonb_typeof(table_content) = 'object'),
  tests                      jsonb NOT NULL CHECK (jsonb_typeof(tests) = 'array'),
  CONSTRAINT volume_method_territories CHECK ((territorial_scope_kind = 'TERRITORIES') = (territory_codes IS NOT NULL AND cardinality(territory_codes) > 0)),
  CONSTRAINT volume_method_top_cut CHECK (CASE top_cut_kind WHEN 'DIAMETER' THEN top_cut_value_cm IS NOT NULL AND top_cut_description IS NULL
                                                         WHEN 'OTHER' THEN top_cut_value_cm IS NULL AND length(btrim(coalesce(top_cut_description, ''))) > 0
                                                         ELSE top_cut_value_cm IS NULL AND top_cut_description IS NULL END),
  CONSTRAINT volume_method_content CHECK (CASE content_kind WHEN 'FORMULA' THEN formula IS NOT NULL AND table_content IS NULL AND content_not_loaded_reason IS NULL
                                                          WHEN 'TABLE' THEN table_content IS NOT NULL AND formula IS NULL AND content_not_loaded_reason IS NULL
                                                          ELSE formula IS NULL AND table_content IS NULL AND length(btrim(coalesce(content_not_loaded_reason, ''))) > 0 END),
  CONSTRAINT volume_method_species CHECK (family = 'MANUAL_VOLUME' OR cardinality(species_scope) > 0)
);
CALL ref.add_versioned_columns('volume_method_version');
COMMENT ON TABLE ref.volume_method_version IS '5D-D2c : version figée d''une méthode de cubage (tarif à une, deux ou plusieurs entrées, table, équation, cubage de grumes, tarif local, volume saisi) : source, droits, statut scientifique, essences, territoires, entrées, domaine de validité, définition exacte du volume, contenu seulement s''il est réellement disponible. Aucune méthode réelle n''est chargée par migration ; activation humaine seulement.';
COMMENT ON COLUMN ref.volume_method_version.tests IS 'Valeurs de contrôle issues de la source ({inputs, expected, tolerance, source}) ; rejouées par le moteur @foret/cubage à chaque calcul (METHOD_TEST_FAILED).';

CREATE FUNCTION ref.check_volume_method_version() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE i jsonb; names text[] := '{}'; nm text; q text; activating boolean := false; bad text;
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF OLD.status <> 'DRAFT' THEN
      RETURN NEW;   -- version figée : la garde commune (0010) n'admet que ACTIVE → ARCHIVED
    END IF;
    activating := NEW.status = 'ACTIVE';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM ref.unit u WHERE u.code = NEW.output_unit AND u.kind = 'volume') THEN
    RAISE EXCEPTION 'Méthode de cubage : unité de sortie % qui n''est pas un volume (le stère n''est jamais converti)', NEW.output_unit USING ERRCODE = '23514';
  END IF;
  SELECT string_agg(s, ', ') INTO bad FROM unnest(NEW.species_scope) s WHERE NOT EXISTS (SELECT 1 FROM ref.species r WHERE r.stable_code = s);
  IF bad IS NOT NULL THEN
    RAISE EXCEPTION 'Méthode de cubage : essences inconnues du référentiel (%)', bad USING ERRCODE = '23503';
  END IF;
  IF NEW.family <> 'MANUAL_VOLUME' AND jsonb_array_length(NEW.inputs) = 0 THEN
    RAISE EXCEPTION 'Méthode de cubage : aucune grandeur d''entrée' USING ERRCODE = '23514';
  END IF;
  FOR i IN SELECT e FROM jsonb_array_elements(NEW.inputs) e LOOP
    nm := i ->> 'name'; q := i ->> 'quantity';
    IF jsonb_typeof(i) <> 'object' OR coalesce(length(btrim(nm)), 0) = 0 OR nm = ANY (names) THEN
      RAISE EXCEPTION 'Méthode de cubage : entrée sans nom ou dupliquée' USING ERRCODE = '23514';
    END IF;
    names := names || nm;
    IF q IN ('DBH', 'TOTAL_HEIGHT') THEN
      IF NOT EXISTS (SELECT 1 FROM ref.unit u WHERE u.code = i ->> 'unit' AND u.kind = 'length') THEN
        RAISE EXCEPTION 'Méthode de cubage : unité de longueur attendue pour l''entrée %', nm USING ERRCODE = '23514';
      END IF;
    ELSIF q = 'SELECTION_PARAMETER' THEN
      IF coalesce(length(btrim(i ->> 'parameter_code')), 0) = 0 THEN
        RAISE EXCEPTION 'Méthode de cubage : paramètre de choix sans code (%)', nm USING ERRCODE = '23514';
      END IF;
    ELSE
      RAISE EXCEPTION 'Méthode de cubage : grandeur d''entrée inconnue (%)', coalesce(q, 'absente') USING ERRCODE = '23514';
    END IF;
    IF jsonb_typeof(NEW.validity_domain -> nm) IS DISTINCT FROM 'object' THEN
      RAISE EXCEPTION 'Méthode de cubage : domaine de validité absent pour %', nm USING ERRCODE = '23514';
    END IF;
  END LOOP;
  IF activating THEN
    IF NEW.family = 'MANUAL_VOLUME' THEN
      RAISE EXCEPTION 'Méthode de cubage : un volume saisi n''est pas une méthode activable (inv.volume_manual_entry)' USING ERRCODE = '23514';
    END IF;
    IF NEW.rights_status NOT IN ('INTERNAL_USE_GRANTED', 'REDISTRIBUTION_GRANTED', 'OPEN_LICENCE', 'OWN_DATA') THEN
      RAISE EXCEPTION 'Méthode de cubage : droits % insuffisants pour une activation', NEW.rights_status USING ERRCODE = '23514';
    END IF;
    IF NEW.scientific_status IN ('NOT_ASSESSED', 'TRANSCRIBED_UNVERIFIED') THEN
      RAISE EXCEPTION 'Méthode de cubage : statut scientifique % insuffisant pour une activation', NEW.scientific_status USING ERRCODE = '23514';
    END IF;
    IF NEW.scientific_status = 'PROVIDED_BY_MANAGER' AND (NEW.family <> 'LOCAL_TARIFF' OR NEW.rights_status <> 'OWN_DATA') THEN
      RAISE EXCEPTION 'Méthode de cubage : PROVIDED_BY_MANAGER réservé à un tarif local du gestionnaire (OWN_DATA)' USING ERRCODE = '23514';
    END IF;
    IF NEW.scientific_status = 'SYNTHETIC_TEST_ONLY' AND NEW.scope = 'platform' THEN
      RAISE EXCEPTION 'Méthode de cubage : une méthode synthétique de test n''est jamais publiée au niveau plateforme' USING ERRCODE = '23514';
    END IF;
    IF NEW.content_kind = 'NOT_LOADED' THEN
      RAISE EXCEPTION 'Méthode de cubage : contenu non chargé (%), activation impossible', NEW.content_not_loaded_reason USING ERRCODE = '23514';
    END IF;
    IF (NEW.family = 'VOLUME_TABLE' AND NEW.content_kind <> 'TABLE') OR (NEW.family = 'VOLUME_EQUATION' AND NEW.content_kind <> 'FORMULA') THEN
      RAISE EXCEPTION 'Méthode de cubage : contenu % incohérent avec la famille %', NEW.content_kind, NEW.family USING ERRCODE = '23514';
    END IF;
    IF jsonb_array_length(NEW.tests) = 0 THEN
      RAISE EXCEPTION 'Méthode de cubage : aucune valeur de contrôle issue de la source' USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER volume_method_version_a_check BEFORE INSERT OR UPDATE ON ref.volume_method_version
  FOR EACH ROW EXECUTE FUNCTION ref.check_volume_method_version();

-- 2. Choix explicites (acte humain, motivé, immuable) --------------------------------------------------------------------------
CREATE TABLE inv.volume_method_assignment (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id      uuid NOT NULL,
  property_id          uuid NOT NULL,
  campaign_id          uuid NOT NULL,
  scope_kind           text NOT NULL CHECK (scope_kind IN ('ALL_TREES', 'SPECIES', 'TREE_GROUP')),
  species_codes        text[],
  tree_group_code      text,
  tree_measurement_ids uuid[],
  method_version_id    uuid NOT NULL REFERENCES ref.volume_method_version(id),
  parameters           jsonb NOT NULL CHECK (jsonb_typeof(parameters) = 'object'),
  reason               text NOT NULL CHECK (length(btrim(reason)) > 0),
  supersedes_id        uuid UNIQUE REFERENCES inv.volume_method_assignment(id),
  decided_by           uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  decided_at           timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  UNIQUE (id, campaign_id),
  CONSTRAINT volume_assignment_scope CHECK (CASE scope_kind
      WHEN 'ALL_TREES' THEN species_codes IS NULL AND tree_group_code IS NULL AND tree_measurement_ids IS NULL
      WHEN 'SPECIES' THEN coalesce(cardinality(species_codes), 0) > 0 AND tree_group_code IS NULL AND tree_measurement_ids IS NULL
      ELSE species_codes IS NULL AND length(btrim(coalesce(tree_group_code, ''))) > 0 AND coalesce(cardinality(tree_measurement_ids), 0) > 0 END)
);
COMMENT ON TABLE inv.volume_method_assignment IS '5D-D2c : choix explicite d''une méthode de cubage ACTIVE pour une campagne (tous les arbres, des essences ou un groupe d''arbres), motivé, daté, signé ; jamais déduit. Remplacement = nouvelle ligne (supersedes_id) ; les mesures ne changent jamais.';

CREATE VIEW inv.volume_method_assignment_current WITH (security_invoker = true) AS
  SELECT a.* FROM inv.volume_method_assignment a
   WHERE NOT EXISTS (SELECT 1 FROM inv.volume_method_assignment n WHERE n.supersedes_id = a.id);

CREATE FUNCTION inv.check_volume_method_assignment() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE m record; bad text; k text; prev record;
BEGIN
  SELECT v.id, v.organization_id, v.status, v.inputs INTO m FROM ref.volume_method_version v WHERE v.id = NEW.method_version_id;
  IF NOT FOUND OR (m.organization_id IS NOT NULL AND m.organization_id IS DISTINCT FROM NEW.organization_id) THEN
    RAISE EXCEPTION 'inv.volume_method_assignment : méthode inexistante ou non visible' USING ERRCODE = '23503';
  END IF;
  IF m.status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'inv.volume_method_assignment : seule une méthode ACTIVE peut être choisie (statut %)', m.status USING ERRCODE = '23514';
  END IF;
  SELECT string_agg(s, ', ') INTO bad FROM unnest(NEW.species_codes) s WHERE NOT EXISTS (SELECT 1 FROM ref.species r WHERE r.stable_code = s);
  IF bad IS NOT NULL THEN
    RAISE EXCEPTION 'inv.volume_method_assignment : essences inconnues du référentiel (%)', bad USING ERRCODE = '23503';
  END IF;
  IF NEW.tree_measurement_ids IS NOT NULL AND EXISTS (
       SELECT 1 FROM unnest(NEW.tree_measurement_ids) t
        WHERE NOT EXISTS (SELECT 1 FROM inv.tree_measurement x JOIN inv.plot_revision r ON r.id = x.plot_revision_id
                           WHERE x.id = t AND x.property_id = NEW.property_id AND r.campaign_id = NEW.campaign_id)) THEN
    RAISE EXCEPTION 'inv.volume_method_assignment : arbre absent de la campagne ou hors de la portée de la ligne' USING ERRCODE = '23503';
  END IF;
  FOR k IN SELECT jsonb_object_keys(NEW.parameters) LOOP
    IF jsonb_typeof(NEW.parameters -> k) <> 'number' THEN
      RAISE EXCEPTION 'inv.volume_method_assignment : paramètre % non numérique', k USING ERRCODE = '23514';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(m.inputs) e WHERE e ->> 'quantity' = 'SELECTION_PARAMETER' AND e ->> 'parameter_code' = k) THEN
      RAISE EXCEPTION 'inv.volume_method_assignment : paramètre % non déclaré par la méthode', k USING ERRCODE = '23514';
    END IF;
  END LOOP;
  IF NEW.supersedes_id IS NOT NULL THEN
    SELECT a.campaign_id INTO prev FROM inv.volume_method_assignment a WHERE a.id = NEW.supersedes_id AND a.property_id = NEW.property_id;
    IF NOT FOUND OR prev.campaign_id IS DISTINCT FROM NEW.campaign_id THEN
      RAISE EXCEPTION 'inv.volume_method_assignment : le choix remplacé doit appartenir à la même campagne' USING ERRCODE = '23514';
    END IF;
  END IF;
  NEW.decided_at := now();
  IF current_user = 'foret_app' THEN NEW.decided_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

-- 3. Volumes saisis manuellement (identifiés comme tels) -------------------------------------------------------------------------
CREATE TABLE inv.volume_manual_entry (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id      uuid NOT NULL,
  property_id          uuid NOT NULL,
  campaign_id          uuid NOT NULL,
  tree_measurement_id  uuid NOT NULL REFERENCES inv.tree_measurement(id),
  value                numeric NOT NULL CHECK (value >= 0),
  unit                 text NOT NULL REFERENCES ref.unit(code),
  volume_kind          text NOT NULL CHECK (volume_kind IN ('BOIS_FORT_TIGE', 'BOIS_FORT_TOTAL', 'TOTAL_AERIAL', 'MERCHANTABLE_STEM', 'LOG', 'OTHER')),
  volume_source_label  text NOT NULL CHECK (length(btrim(volume_source_label)) > 0),
  bark_convention      text NOT NULL CHECK (bark_convention IN ('OVER_BARK', 'UNDER_BARK', 'UNSPECIFIED')),
  top_cut_kind         text NOT NULL CHECK (top_cut_kind IN ('DIAMETER', 'NONE_DECLARED', 'OTHER')),
  top_cut_value_cm     numeric(6, 2) CHECK (top_cut_value_cm > 0),
  top_cut_description  text,
  note                 text NOT NULL CHECK (length(btrim(note)) > 0),
  supersedes_id        uuid UNIQUE REFERENCES inv.volume_manual_entry(id),
  entered_by           uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  entered_at           timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  UNIQUE (id, campaign_id),
  CONSTRAINT volume_manual_top_cut CHECK (CASE top_cut_kind WHEN 'DIAMETER' THEN top_cut_value_cm IS NOT NULL AND top_cut_description IS NULL
                                                         WHEN 'OTHER' THEN top_cut_value_cm IS NULL AND length(btrim(coalesce(top_cut_description, ''))) > 0
                                                         ELSE top_cut_value_cm IS NULL AND top_cut_description IS NULL END)
);
COMMENT ON TABLE inv.volume_manual_entry IS '5D-D2c : volume saisi manuellement pour un arbre, avec sa définition (nature, écorce, découpe) et une note ; jamais confondu avec un volume calculé. Correction = nouvelle ligne (supersedes_id).';

CREATE FUNCTION inv.check_volume_manual_entry() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE prev record;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM ref.unit u WHERE u.code = NEW.unit AND u.kind = 'volume') THEN
    RAISE EXCEPTION 'inv.volume_manual_entry : unité % qui n''est pas un volume (le stère n''est jamais converti)', NEW.unit USING ERRCODE = '23514';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM inv.tree_measurement x JOIN inv.plot_revision r ON r.id = x.plot_revision_id
                  WHERE x.id = NEW.tree_measurement_id AND x.property_id = NEW.property_id AND r.campaign_id = NEW.campaign_id) THEN
    RAISE EXCEPTION 'inv.volume_manual_entry : arbre absent de la campagne ou hors de la portée de la ligne' USING ERRCODE = '23503';
  END IF;
  IF NEW.supersedes_id IS NOT NULL THEN
    SELECT e.tree_measurement_id INTO prev FROM inv.volume_manual_entry e WHERE e.id = NEW.supersedes_id AND e.property_id = NEW.property_id;
    IF NOT FOUND OR prev.tree_measurement_id IS DISTINCT FROM NEW.tree_measurement_id THEN
      RAISE EXCEPTION 'inv.volume_manual_entry : la saisie remplacée doit porter sur le même arbre' USING ERRCODE = '23514';
    END IF;
  END IF;
  NEW.entered_at := now();
  IF current_user = 'foret_app' THEN NEW.entered_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

-- 4. Exécutions de cubage (simulations conservées) --------------------------------------------------------------------------------
CREATE TABLE inv.volume_calculation_run (
  id                         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id            uuid NOT NULL,
  property_id                uuid NOT NULL,
  campaign_id                uuid NOT NULL,
  label                      text NOT NULL CHECK (length(btrim(label)) > 0),
  engine_name                text NOT NULL CHECK (length(btrim(engine_name)) > 0),
  engine_version             text NOT NULL CHECK (length(btrim(engine_version)) > 0),
  inventory_inputs_hash      char(64) NOT NULL CHECK (inventory_inputs_hash ~ '^[0-9a-f]{64}$'),
  inputs_canonical           text NOT NULL,
  inputs_hash                char(64) NOT NULL,
  assignment_ids             uuid[] NOT NULL,
  manual_entry_ids           uuid[] NOT NULL,
  method_version_ids         uuid[] NOT NULL,
  method_content_hashes      jsonb,
  synthetic                  boolean,
  territory_code             text,
  accept_class_representative boolean NOT NULL,
  created_by                 uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  created_at                 timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  UNIQUE (id, campaign_id),
  UNIQUE (id, property_id),
  CONSTRAINT volume_run_hash CHECK (inputs_hash = encode(sha256(convert_to(inputs_canonical, 'UTF8')), 'hex')),
  CONSTRAINT volume_run_spec CHECK ((inputs_canonical::jsonb ->> 'spec') = 'cubage-input/1'),
  CONSTRAINT volume_run_inventory CHECK ((inputs_canonical::jsonb ->> 'inventoryInputsHash') = inventory_inputs_hash::text)
);
COMMENT ON TABLE inv.volume_calculation_run IS '5D-D2c : exécution (simulation) de cubage d''un inventaire : entrées canoniques et empreinte vérifiée par la base, choix, volumes saisis et versions de méthode cités (empreintes de contenu posées par la base). Immuable ; l''historique des simulations est la liste des exécutions.';

CREATE FUNCTION inv.check_volume_calculation_run() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE canon jsonb := NEW.inputs_canonical::jsonb; ids text[]; bad integer;
BEGIN
  IF NEW.method_content_hashes IS NOT NULL OR NEW.synthetic IS NOT NULL THEN
    RAISE EXCEPTION 'inv.volume_calculation_run : empreintes de contenu et marque synthétique sont posées par la base, jamais fournies' USING ERRCODE = '42501';
  END IF;
  -- Choix cités : de la campagne, en vigueur, et exactement ceux des entrées canoniques.
  SELECT count(*) INTO bad FROM unnest(NEW.assignment_ids) a
   WHERE NOT EXISTS (SELECT 1 FROM inv.volume_method_assignment_current x WHERE x.id = a AND x.campaign_id = NEW.campaign_id AND x.property_id = NEW.property_id);
  IF bad > 0 THEN
    RAISE EXCEPTION 'inv.volume_calculation_run : choix absent, remplacé ou hors de la campagne' USING ERRCODE = '23514';
  END IF;
  SELECT coalesce(array_agg(e ->> 'id' ORDER BY e ->> 'id'), '{}') INTO ids FROM jsonb_array_elements(coalesce(canon -> 'assignments', '[]')) e;
  IF ids IS DISTINCT FROM (SELECT coalesce(array_agg(a::text ORDER BY a::text), '{}') FROM unnest(NEW.assignment_ids) a) THEN
    RAISE EXCEPTION 'inv.volume_calculation_run : choix cités différents de ceux des entrées canoniques' USING ERRCODE = '23514';
  END IF;
  SELECT count(*) INTO bad FROM unnest(NEW.manual_entry_ids) e
   WHERE NOT EXISTS (SELECT 1 FROM inv.volume_manual_entry x WHERE x.id = e AND x.campaign_id = NEW.campaign_id AND x.property_id = NEW.property_id
                       AND NOT EXISTS (SELECT 1 FROM inv.volume_manual_entry n WHERE n.supersedes_id = x.id));
  IF bad > 0 THEN
    RAISE EXCEPTION 'inv.volume_calculation_run : volume saisi absent, remplacé ou hors de la campagne' USING ERRCODE = '23514';
  END IF;
  -- Méthodes citées : visibles, ACTIVE, et au moins celles des choix cités.
  SELECT count(*) INTO bad FROM unnest(NEW.method_version_ids) mv
   WHERE NOT EXISTS (SELECT 1 FROM ref.volume_method_version v WHERE v.id = mv AND v.status = 'ACTIVE'
                       AND (v.organization_id IS NULL OR v.organization_id = NEW.organization_id));
  IF bad > 0 THEN
    RAISE EXCEPTION 'inv.volume_calculation_run : méthode citée inexistante, non visible ou non ACTIVE' USING ERRCODE = '23514';
  END IF;
  IF EXISTS (SELECT 1 FROM inv.volume_method_assignment x WHERE x.id = ANY (NEW.assignment_ids) AND NOT (x.method_version_id = ANY (NEW.method_version_ids))) THEN
    RAISE EXCEPTION 'inv.volume_calculation_run : méthode d''un choix cité absente de l''exécution' USING ERRCODE = '23514';
  END IF;
  SELECT jsonb_object_agg(v.id::text, v.content_hash::text), bool_or(v.scientific_status = 'SYNTHETIC_TEST_ONLY')
    INTO NEW.method_content_hashes, NEW.synthetic
    FROM ref.volume_method_version v WHERE v.id = ANY (NEW.method_version_ids);
  NEW.method_content_hashes := coalesce(NEW.method_content_hashes, '{}');
  NEW.synthetic := coalesce(NEW.synthetic, false);
  NEW.created_at := now();
  IF current_user = 'foret_app' THEN NEW.created_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

-- 5. Valeurs de cubage (arbre, agrégats) ------------------------------------------------------------------------------------------
CREATE TABLE inv.volume_calculated_value (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id      uuid NOT NULL,
  property_id          uuid NOT NULL,
  campaign_id          uuid NOT NULL,
  run_id               uuid NOT NULL,
  metric               text NOT NULL CHECK (metric IN ('volume', 'volume_ha')),
  scope_kind           text NOT NULL CHECK (scope_kind IN ('TREE', 'TOTAL', 'SPECIES', 'CLASS', 'PRODUCT')),
  tree_ref             text,
  tree_measurement_id  uuid REFERENCES inv.tree_measurement(id),
  species_key          text,
  class_code           text,
  product_code         text,
  status               text NOT NULL CHECK (status IN ('COMPUTED', 'NON_EVALUABLE', 'OUT_OF_POPULATION')),
  value                numeric,
  unit                 text CHECK (unit IN ('m3', 'm3_ha')),
  reason_code          text CHECK (reason_code ~ '^[A-Z][A-Z0-9_]*$'),
  missing              jsonb NOT NULL CHECK (jsonb_typeof(missing) = 'array'),
  origin               text CHECK (origin IN ('METHOD', 'MANUAL')),
  assignment_id        uuid REFERENCES inv.volume_method_assignment(id),
  method_version_id    uuid REFERENCES ref.volume_method_version(id),
  manual_entry_id      uuid REFERENCES inv.volume_manual_entry(id),
  definition_key       text,
  approximation        boolean NOT NULL,
  synthetic            boolean,
  uncertainty          jsonb CHECK (uncertainty IS NULL OR jsonb_typeof(uncertainty) = 'object'),
  provenance           jsonb NOT NULL CHECK (jsonb_typeof(provenance) = 'object'),
  recorded_at          timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (run_id, campaign_id) REFERENCES inv.volume_calculation_run (id, campaign_id),
  CONSTRAINT volume_value_scope CHECK (CASE scope_kind
      WHEN 'TREE' THEN tree_ref IS NOT NULL AND metric = 'volume' AND species_key IS NULL AND class_code IS NULL AND product_code IS NULL
      WHEN 'TOTAL' THEN tree_ref IS NULL AND tree_measurement_id IS NULL AND species_key IS NULL AND class_code IS NULL AND product_code IS NULL
      WHEN 'SPECIES' THEN tree_ref IS NULL AND tree_measurement_id IS NULL AND species_key IS NOT NULL AND class_code IS NULL AND product_code IS NULL
      WHEN 'CLASS' THEN tree_ref IS NULL AND tree_measurement_id IS NULL AND species_key IS NULL AND class_code IS NOT NULL AND product_code IS NULL
      ELSE tree_ref IS NULL AND tree_measurement_id IS NULL AND species_key IS NULL AND class_code IS NULL AND product_code IS NOT NULL END),
  CONSTRAINT volume_value_status CHECK (CASE status
      WHEN 'COMPUTED' THEN value IS NOT NULL AND value >= 0 AND unit IS NOT NULL AND reason_code IS NULL
      WHEN 'NON_EVALUABLE' THEN value IS NULL AND unit IS NULL AND reason_code IS NOT NULL
      ELSE scope_kind = 'TREE' AND value IS NULL AND unit IS NULL AND reason_code IS NULL END),
  CONSTRAINT volume_value_unit CHECK (unit IS NULL OR (metric = 'volume') = (unit = 'm3')),
  CONSTRAINT volume_value_product CHECK (scope_kind <> 'PRODUCT' OR status = 'NON_EVALUABLE'),
  CONSTRAINT volume_value_origin CHECK ((scope_kind = 'TREE' AND status = 'COMPUTED') = (origin IS NOT NULL)),
  CONSTRAINT volume_value_origin_refs CHECK (CASE origin
      WHEN 'METHOD' THEN assignment_id IS NOT NULL AND method_version_id IS NOT NULL AND manual_entry_id IS NULL
      WHEN 'MANUAL' THEN assignment_id IS NULL AND method_version_id IS NULL AND manual_entry_id IS NOT NULL
      ELSE assignment_id IS NULL AND manual_entry_id IS NULL END),
  CONSTRAINT volume_value_definition CHECK (status <> 'COMPUTED' OR value = 0 OR definition_key IS NOT NULL)
);
COMMENT ON TABLE inv.volume_calculated_value IS '5D-D2c : volume d''un arbre ou d''un agrégat (total, essence, classe, produit) d''une exécution, COMPUTED avec définition du volume, ou NON_EVALUABLE avec motif ; origine (méthode choisie ou saisie manuelle) tracée. Immuable ; jamais réinjecté dans les mesures.';

CREATE FUNCTION inv.check_volume_calculated_value() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE run record; a record;
BEGIN
  IF NEW.synthetic IS NOT NULL THEN
    RAISE EXCEPTION 'inv.volume_calculated_value : la marque synthétique est posée par la base, jamais fournie' USING ERRCODE = '42501';
  END IF;
  SELECT x.organization_id, x.property_id, x.assignment_ids, x.manual_entry_ids, x.method_version_ids, x.synthetic INTO run
    FROM inv.volume_calculation_run x WHERE x.id = NEW.run_id AND x.organization_id = NEW.organization_id AND x.property_id = NEW.property_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'inv.volume_calculated_value : exécution absente ou hors de la portée de la ligne' USING ERRCODE = '23503';
  END IF;
  IF NEW.tree_measurement_id IS NOT NULL AND NOT EXISTS (
       SELECT 1 FROM inv.tree_measurement x JOIN inv.plot_revision r ON r.id = x.plot_revision_id
        WHERE x.id = NEW.tree_measurement_id AND x.property_id = NEW.property_id AND r.campaign_id = NEW.campaign_id) THEN
    RAISE EXCEPTION 'inv.volume_calculated_value : arbre absent de la campagne ou hors de la portée de la ligne' USING ERRCODE = '23503';
  END IF;
  IF NEW.origin = 'METHOD' THEN
    SELECT x.method_version_id INTO a FROM inv.volume_method_assignment x WHERE x.id = NEW.assignment_id;
    IF NOT (NEW.assignment_id = ANY (run.assignment_ids)) OR a.method_version_id IS DISTINCT FROM NEW.method_version_id THEN
      RAISE EXCEPTION 'inv.volume_calculated_value : choix non cité par l''exécution ou méthode différente de celle du choix' USING ERRCODE = '23514';
    END IF;
    SELECT (v.scientific_status = 'SYNTHETIC_TEST_ONLY') INTO NEW.synthetic FROM ref.volume_method_version v WHERE v.id = NEW.method_version_id;
  ELSIF NEW.origin = 'MANUAL' THEN
    IF NOT (NEW.manual_entry_id = ANY (run.manual_entry_ids))
       OR NOT EXISTS (SELECT 1 FROM inv.volume_manual_entry e WHERE e.id = NEW.manual_entry_id AND e.tree_measurement_id IS NOT DISTINCT FROM NEW.tree_measurement_id) THEN
      RAISE EXCEPTION 'inv.volume_calculated_value : volume saisi non cité par l''exécution ou d''un autre arbre' USING ERRCODE = '23514';
    END IF;
    NEW.synthetic := false;
  ELSE
    NEW.synthetic := run.synthetic;
  END IF;
  IF NEW.method_version_id IS NOT NULL AND NOT (NEW.method_version_id = ANY (run.method_version_ids)) THEN
    RAISE EXCEPTION 'inv.volume_calculated_value : méthode non citée par l''exécution' USING ERRCODE = '23514';
  END IF;
  NEW.recorded_at := now();
  RETURN NEW;
END $$;

-- 6. RLS, privilèges, audit, gardes, immuabilité ------------------------------------------------------------------------------------
-- Garde de portée en écriture (patron de 0035, redéfini ici pour que 0036 ne dépende que des migrations 0001 → 0011) :
-- organisation courante et droit d'écriture sur la propriété, avant tout autre contrôle, message fixe.
CREATE FUNCTION inv.guard_volume_write_scope() RETURNS trigger
  LANGUAGE plpgsql SECURITY INVOKER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF current_user = 'foret_app'
     AND (NEW.organization_id IS DISTINCT FROM app.current_org_id()
          OR NOT coalesce(app.can_access_property(NEW.property_id, 'write'), false)) THEN
    RAISE EXCEPTION 'inv.% : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['volume_method_assignment', 'volume_manual_entry', 'volume_calculation_run', 'volume_calculated_value'] LOOP
    CALL inv.setup_property_table(t);
    EXECUTE format('CREATE TRIGGER %1$s_a_write_scope BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.guard_volume_write_scope()', t);
    EXECUTE format('CREATE TRIGGER %1$s_b_check BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.check_%1$s()', t);
    CALL inv.make_immutable(t);
    EXECUTE format('REVOKE UPDATE, DELETE ON inv.%I FROM foret_app', t);
  END LOOP;
END $$;
GRANT SELECT ON inv.volume_method_assignment_current TO foret_app;
REVOKE ALL ON FUNCTION inv.guard_volume_write_scope() FROM PUBLIC;

RESET ROLE;
