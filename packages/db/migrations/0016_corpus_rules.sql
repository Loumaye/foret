-- 0016 — Règles du corpus (étape 5A) : variables, règles et versions, portées (clauses territoriales, essences,
-- stades, stations), paramètres (les seuils, toujours cités), conditions sans aucune valeur, relations.
-- Sémantique territoriale : une version s'applique à un lieu si le lieu est dans le territoire de chaque document
-- cité (statement) ET, pour chaque clause, dans au moins un territoire de la clause. `intersects` n'étend rien.
-- Aucune donnée réelle.

SET ROLE foret_owner;

-- Variables ---------------------------------------------------------------------------------------------------
CREATE TABLE corpus.variable (
  id             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code           text NOT NULL CHECK (code ~ '^[a-z][a-z0-9_]*$'),
  version        integer NOT NULL CHECK (version > 0),
  value_type     text NOT NULL CHECK (value_type IN ('quantity', 'boolean', 'category', 'date')),
  canonical_unit text REFERENCES ref.unit(code),
  origin         text NOT NULL CHECK (origin IN ('inventory_metric', 'property_attribute', 'stand_attribute', 'manual_input')),
  metric_code    text REFERENCES ref.metric(code),
  definition     text NOT NULL CHECK (length(btrim(definition)) > 0),
  citation_id    uuid REFERENCES corpus.citation(id),
  CONSTRAINT variable_metric CHECK ((origin = 'inventory_metric') = (metric_code IS NOT NULL)),
  CONSTRAINT variable_quantity CHECK ((value_type = 'quantity') = (canonical_unit IS NOT NULL))
);
CALL corpus.add_reviewed_columns('corpus.variable');
CREATE UNIQUE INDEX variable_natural ON corpus.variable (coalesce(organization_id, '00000000-0000-0000-0000-000000000000'::uuid), code, version);

CREATE FUNCTION corpus.content_variable(p_id uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT jsonb_build_object('spec', 'variable-v1', 'code', code, 'version', version, 'value_type', value_type, 'canonical_unit', canonical_unit,
    'origin', origin, 'metric_code', metric_code, 'definition', definition,
    'citation', CASE WHEN citation_id IS NULL THEN NULL ELSE corpus.citation_key(citation_id) END)
  FROM corpus.variable WHERE id = p_id
$$;
CREATE FUNCTION corpus.activation_check_variable(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE c uuid;
BEGIN
  SELECT citation_id INTO c FROM corpus.variable WHERE id = p_id;
  IF c IS NOT NULL AND (SELECT status FROM corpus.citation WHERE id = c) <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Variable : citation non ACTIVE' USING ERRCODE = '23514';
  END IF;
END $$;

-- Citations d'un groupe d'essences (figées avec le groupe) ; le contenu du groupe les inclut.
CREATE TABLE corpus.species_group_citation (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  species_group_id uuid NOT NULL REFERENCES ref.species_group(id),
  citation_id      uuid NOT NULL REFERENCES corpus.citation(id),
  UNIQUE (species_group_id, citation_id)
);
CALL corpus.setup_child('corpus.species_group_citation', 'ref.species_group', 'species_group_id');
CREATE OR REPLACE FUNCTION corpus.content_species_group(p_id uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT jsonb_build_object('spec', 'species-group-v1', 'code', g.code, 'version', g.version, 'label', g.label, 'definition', g.definition, 'source_ref', g.source_ref,
    'members', coalesce((SELECT jsonb_agg(m.species_code ORDER BY m.species_code COLLATE "C") FROM ref.species_group_member m WHERE m.group_id = g.id), '[]'::jsonb),
    'citations', coalesce((SELECT jsonb_agg(corpus.citation_key(c.citation_id) ORDER BY corpus.canonical_json(corpus.citation_key(c.citation_id)) COLLATE "C")
                             FROM corpus.species_group_citation c WHERE c.species_group_id = g.id), '[]'::jsonb))
  FROM ref.species_group g WHERE g.id = p_id
$$;

-- Règles et versions --------------------------------------------------------------------------------------------
CREATE TABLE corpus.rule (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code            text NOT NULL CHECK (code ~ '^[A-Za-z0-9_.-]+$'),
  scope           text NOT NULL CHECK (scope IN ('platform', 'organization')),
  organization_id uuid REFERENCES core.organization(id),
  rule_family     text NOT NULL CHECK (rule_family IN ('regulatory', 'cnpf_technical', 'other_technical', 'manager_decision')),
  created_by      uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  created_at      timestamptz NOT NULL DEFAULT now(),
  promoted_from_id uuid,
  CONSTRAINT rule_scope_org CHECK ((scope = 'platform') = (organization_id IS NULL)),
  CONSTRAINT rule_manager_org CHECK (rule_family <> 'manager_decision' OR scope = 'organization')
);
CREATE UNIQUE INDEX rule_natural ON corpus.rule (coalesce(organization_id, '00000000-0000-0000-0000-000000000000'::uuid), code);
CREATE TRIGGER rule_append_only BEFORE UPDATE OR DELETE ON corpus.rule FOR EACH ROW EXECUTE FUNCTION corpus.append_only();
CREATE FUNCTION corpus.stamp_rule() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF current_user = 'foret_app' THEN NEW.created_by := app.current_user_id(); NEW.promoted_from_id := NULL; END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER rule_stamp BEFORE INSERT ON corpus.rule FOR EACH ROW EXECUTE FUNCTION corpus.stamp_rule();
ALTER TABLE corpus.rule ENABLE ROW LEVEL SECURITY;
ALTER TABLE corpus.rule FORCE ROW LEVEL SECURITY;
CREATE POLICY read_scope ON corpus.rule FOR SELECT TO foret_app USING (organization_id IS NULL OR organization_id = app.current_org_id());
CREATE POLICY insert_transcriber ON corpus.rule FOR INSERT TO foret_app
  WITH CHECK (scope = 'organization' AND organization_id = app.current_org_id() AND rule_family <> 'manager_decision' AND corpus.has_capability(organization_id, 'transcriber'));
CREATE POLICY owner_all ON corpus.rule FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT, INSERT ON corpus.rule TO foret_app;
CREATE TRIGGER rule_audit AFTER INSERT OR UPDATE OR DELETE ON corpus.rule FOR EACH ROW EXECUTE FUNCTION audit.capture();

CREATE TABLE corpus.rule_version (
  id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  rule_id               uuid NOT NULL REFERENCES corpus.rule(id),
  version               integer NOT NULL CHECK (version > 0),
  rule_family           text NOT NULL CHECK (rule_family IN ('regulatory', 'cnpf_technical', 'other_technical', 'manager_decision')),
  normative_force       text NOT NULL CHECK (normative_force IN ('obligation', 'prohibition', 'conformity_condition', 'recommendation', 'reference_value', 'method', 'manager_choice')),
  rule_kind             text NOT NULL CHECK (rule_kind IN ('threshold', 'range', 'eligibility', 'itinerary_step', 'rotation', 'documentation_requirement', 'other')),
  statement_as_written  text NOT NULL CHECK (length(btrim(statement_as_written)) > 0),
  effective_from        date,
  effective_to          date,
  effective             daterange GENERATED ALWAYS AS (daterange(effective_from, effective_to, '[)')) STORED,
  species_scope_mode    text NOT NULL CHECK (species_scope_mode IN ('listed', 'group', 'all')),
  stage_scope_mode      text NOT NULL CHECK (stage_scope_mode IN ('listed', 'all')),
  station_scope_mode    text NOT NULL CHECK (station_scope_mode IN ('listed', 'not_restricted')),
  condition             jsonb NOT NULL,
  interpretation_note   text,
  supersedes_version_id uuid REFERENCES corpus.rule_version(id),
  is_synthetic          boolean,
  CONSTRAINT rule_version_force_family CHECK (
       (rule_family = 'regulatory' AND normative_force IN ('obligation', 'prohibition', 'conformity_condition'))
    OR (rule_family IN ('cnpf_technical', 'other_technical') AND normative_force IN ('recommendation', 'reference_value', 'method'))
    OR (rule_family = 'manager_decision' AND normative_force = 'manager_choice')),
  CONSTRAINT rule_version_dates CHECK (effective_to IS NULL OR (effective_from IS NOT NULL AND effective_to > effective_from)),
  -- Aucune valeur dans une condition : tout nœud JSON numérique est refusé, à n'importe quelle profondeur.
  CONSTRAINT rule_version_condition_shape CHECK (jsonb_typeof(condition) = 'object'
    AND NOT jsonb_path_exists(condition, 'strict $.** ? (@.type() == "number")')),
  UNIQUE (rule_id, version)
);
CALL corpus.add_reviewed_columns('corpus.rule_version');
-- Deux versions ACTIVE d'une même règle ne se recouvrent jamais.
ALTER TABLE corpus.rule_version ADD CONSTRAINT rule_version_no_overlap EXCLUDE USING gist (rule_id WITH =, effective WITH &&) WHERE (status = 'ACTIVE');

CREATE FUNCTION corpus.check_rule_version() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE r corpus.rule%ROWTYPE;
BEGIN
  SELECT * INTO r FROM corpus.rule WHERE id = NEW.rule_id;
  IF r.organization_id IS DISTINCT FROM NEW.organization_id THEN RAISE EXCEPTION 'Version et règle de portées différentes' USING ERRCODE = '23514'; END IF;
  IF r.rule_family <> NEW.rule_family THEN RAISE EXCEPTION 'Famille de la version ≠ famille de la règle' USING ERRCODE = '23514'; END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER rule_version_check BEFORE INSERT OR UPDATE ON corpus.rule_version FOR EACH ROW EXECUTE FUNCTION corpus.check_rule_version();

-- Tables filles (figées avec la version)
CREATE TABLE corpus.rule_territory (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  rule_version_id uuid NOT NULL REFERENCES corpus.rule_version(id),
  clause_no       integer NOT NULL CHECK (clause_no >= 1),
  territory_id    uuid NOT NULL REFERENCES ref.territory(id),
  UNIQUE (rule_version_id, clause_no, territory_id)
);
CREATE TABLE corpus.rule_species (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), rule_version_id uuid NOT NULL REFERENCES corpus.rule_version(id),
  species_code text NOT NULL REFERENCES ref.species(stable_code), UNIQUE (rule_version_id, species_code)
);
CREATE TABLE corpus.rule_species_group (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), rule_version_id uuid NOT NULL REFERENCES corpus.rule_version(id),
  species_group_id uuid NOT NULL REFERENCES ref.species_group(id), UNIQUE (rule_version_id, species_group_id)
);
CREATE TABLE corpus.rule_stage (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), rule_version_id uuid NOT NULL REFERENCES corpus.rule_version(id),
  term_id uuid NOT NULL REFERENCES corpus.term(id), UNIQUE (rule_version_id, term_id)
);
CREATE TABLE corpus.rule_station (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), rule_version_id uuid NOT NULL REFERENCES corpus.rule_version(id),
  term_id uuid NOT NULL REFERENCES corpus.term(id), UNIQUE (rule_version_id, term_id)
);
CREATE TABLE corpus.rule_parameter (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  rule_version_id uuid NOT NULL REFERENCES corpus.rule_version(id),
  name            text NOT NULL CHECK (name ~ '^[a-z][a-z0-9_]*$'),
  value_type      text NOT NULL CHECK (value_type IN ('quantity', 'category')),
  unit            text REFERENCES ref.unit(code),
  value_min       numeric,
  value_max       numeric,
  min_inclusive   boolean,
  max_inclusive   boolean,
  category_values text[],
  value_as_written text NOT NULL CHECK (length(btrim(value_as_written)) > 0),
  citation_id     uuid NOT NULL REFERENCES corpus.citation(id),
  UNIQUE (rule_version_id, name),
  CONSTRAINT parameter_unit CHECK ((value_type = 'quantity') = (unit IS NOT NULL)),
  CONSTRAINT parameter_bounds CHECK (value_min IS NULL OR value_max IS NULL OR value_min <= value_max),
  CONSTRAINT parameter_inclusive CHECK ((value_min IS NULL) = (min_inclusive IS NULL) AND (value_max IS NULL) = (max_inclusive IS NULL)),
  CONSTRAINT parameter_value_present CHECK (
       (value_type = 'quantity' AND num_nonnulls(value_min, value_max) > 0 AND category_values IS NULL)
    OR (value_type = 'category' AND coalesce(cardinality(category_values), 0) > 0 AND num_nonnulls(value_min, value_max) = 0))
);
CREATE TABLE corpus.rule_citation (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(), rule_version_id uuid NOT NULL REFERENCES corpus.rule_version(id),
  citation_id uuid NOT NULL REFERENCES corpus.citation(id),
  role text NOT NULL CHECK (role IN ('statement', 'scope', 'definition')),
  UNIQUE (rule_version_id, citation_id, role)
);
CALL corpus.setup_child('corpus.rule_territory', 'corpus.rule_version', 'rule_version_id');
CALL corpus.setup_child('corpus.rule_species', 'corpus.rule_version', 'rule_version_id');
CALL corpus.setup_child('corpus.rule_species_group', 'corpus.rule_version', 'rule_version_id');
CALL corpus.setup_child('corpus.rule_stage', 'corpus.rule_version', 'rule_version_id');
CALL corpus.setup_child('corpus.rule_station', 'corpus.rule_version', 'rule_version_id');
CALL corpus.setup_child('corpus.rule_parameter', 'corpus.rule_version', 'rule_version_id');
CALL corpus.setup_child('corpus.rule_citation', 'corpus.rule_version', 'rule_version_id');

-- Grammaire des conditions (même grammaire que @foret/rule-corpus ; aucune valeur) -------------------------------
-- Renvoie « type|grandeur » d'un opérande ; lève une erreur sinon.
CREATE FUNCTION corpus.condition_operand(p jsonb, p_version uuid, p_path text) RETURNS text
  LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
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

CREATE FUNCTION corpus.condition_comparable(a text, b text, p_path text) RETURNS void LANGUAGE plpgsql IMMUTABLE AS $$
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

CREATE FUNCTION corpus.check_condition(p jsonb, p_version uuid, p_path text DEFAULT '$') RETURNS void
  LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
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
END $$;

-- Contenu canonique d'une version (identique à ruleVersionContent de @foret/rule-corpus) ------------------------
CREATE FUNCTION corpus.content_rule_version(p_id uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT jsonb_build_object(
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
          FROM corpus.rule_citation c WHERE c.rule_version_id = v.id) x), '[]'::jsonb))
  FROM corpus.rule_version v JOIN corpus.rule r ON r.id = v.rule_id WHERE v.id = p_id
$$;

-- Applicabilité territoriale : (territoires de chaque document cité) ET clause₁ ET clause₂… (OU dans une clause).
-- p_place : territoires connus contenant le lieu (commune, département, région, SER…).
CREATE FUNCTION corpus.rule_territory_applies(p_version uuid, p_place uuid[], p_at date) RETURNS boolean
  LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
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

-- Prérequis d'activation d'une version ---------------------------------------------------------------------------
CREATE FUNCTION corpus.activation_check_rule_version(p_id uuid) RETURNS void
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE v corpus.rule_version%ROWTYPE; bad text; n int; synth boolean[];
BEGIN
  SELECT * INTO v FROM corpus.rule_version WHERE id = p_id;
  IF v.rule_family = 'manager_decision' THEN
    RAISE EXCEPTION 'Décision du gestionnaire : corpus.record_manager_decision()' USING ERRCODE = '23514';
  END IF;
  IF v.effective_from IS NULL THEN RAISE EXCEPTION 'Activation : effective_from obligatoire' USING ERRCODE = '23514'; END IF;
  -- Citations : au moins un énoncé ; toutes ACTIVE, documents ACTIVE, même famille, en vigueur sur la période.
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
  -- Territoires : au moins une clause ; chaque clause touche chaque document cité (diagnostic nécessaire).
  IF NOT EXISTS (SELECT 1 FROM corpus.rule_territory WHERE rule_version_id = p_id) THEN
    RAISE EXCEPTION 'Activation : aucune clause territoriale' USING ERRCODE = '23514';
  END IF;
  SELECT count(*) INTO n FROM (SELECT DISTINCT clause_no FROM corpus.rule_territory WHERE rule_version_id = p_id) k,
         (SELECT DISTINCT c.document_id FROM corpus.rule_citation rc JOIN corpus.citation c ON c.id = rc.citation_id WHERE rc.rule_version_id = p_id AND rc.role = 'statement') doc
   WHERE NOT EXISTS (SELECT 1 FROM corpus.rule_territory t JOIN corpus.document_territory dt ON dt.document_id = doc.document_id
                      WHERE t.rule_version_id = p_id AND t.clause_no = k.clause_no AND ref.territory_touches(t.territory_id, dt.territory_id, v.effective_from));
  IF n > 0 THEN RAISE EXCEPTION 'Activation : clause territoriale sans lien avec le territoire du document (portée vide)' USING ERRCODE = '23514'; END IF;
  -- Portées essences, stades, stations : explicites.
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
  -- Condition : grammaire complète, variables ACTIVE, paramètres existants, grandeurs compatibles.
  PERFORM corpus.check_condition(v.condition, p_id);
  UPDATE corpus.rule_version SET is_synthetic = synth[1] WHERE id = p_id;
END $$;

INSERT INTO corpus.reviewed_kind (kind, table_name, needs_validation) VALUES ('variable', 'corpus.variable', true), ('rule_version', 'corpus.rule_version', true);

-- Clôture de la période d'une version ACTIVE (une fois, journalisée, hors empreinte) ------------------------------
CREATE FUNCTION corpus.close_rule_version(p_id uuid, p_to date, p_note text) RETURNS void
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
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

-- Relations entre versions (humaines, explicites, en ajout seul) --------------------------------------------------
CREATE TABLE corpus.rule_relation (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  from_version_id uuid NOT NULL REFERENCES corpus.rule_version(id),
  to_version_id   uuid NOT NULL REFERENCES corpus.rule_version(id),
  relation        text NOT NULL CHECK (relation IN ('derived_from', 'refines', 'supersedes', 'conflicts_with', 'deviates_from', 'contradicts_regulatory')),
  note            text,
  organization_id uuid REFERENCES core.organization(id),
  created_by      uuid REFERENCES core.app_user(id),
  created_at      timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT relation_distinct CHECK (from_version_id <> to_version_id),
  CONSTRAINT relation_note CHECK (relation NOT IN ('conflicts_with', 'deviates_from', 'contradicts_regulatory') OR coalesce(length(btrim(note)), 0) > 0),
  UNIQUE (from_version_id, to_version_id, relation)
);
-- SECURITY INVOKER volontaire : current_user = appelant réel (contrôles applicatifs ci-dessous) ; lecture des versions sous RLS.
CREATE FUNCTION corpus.check_relation() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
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
  RETURN NEW;
END $$;
CREATE TRIGGER rule_relation_check BEFORE INSERT ON corpus.rule_relation FOR EACH ROW EXECUTE FUNCTION corpus.check_relation();
CREATE TRIGGER rule_relation_append_only BEFORE UPDATE OR DELETE ON corpus.rule_relation FOR EACH ROW EXECUTE FUNCTION corpus.append_only();
ALTER TABLE corpus.rule_relation ENABLE ROW LEVEL SECURITY;
ALTER TABLE corpus.rule_relation FORCE ROW LEVEL SECURITY;
CREATE POLICY read_from ON corpus.rule_relation FOR SELECT TO foret_app USING (EXISTS (SELECT 1 FROM corpus.rule_version v WHERE v.id = from_version_id));
CREATE POLICY insert_org ON corpus.rule_relation FOR INSERT TO foret_app WITH CHECK (true);   -- contrôles dans corpus.check_relation()
CREATE POLICY owner_all ON corpus.rule_relation FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT, INSERT ON corpus.rule_relation TO foret_app;
CREATE TRIGGER rule_relation_audit AFTER INSERT OR UPDATE OR DELETE ON corpus.rule_relation FOR EACH ROW EXECUTE FUNCTION audit.capture();

GRANT EXECUTE ON FUNCTION corpus.close_rule_version(uuid, date, text), corpus.rule_territory_applies(uuid, uuid[], date),
                          corpus.check_condition(jsonb, uuid, text), corpus.content_rule_version(uuid) TO foret_app;

RESET ROLE;
