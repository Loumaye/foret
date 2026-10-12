-- Étape 5D-D2b.1 — protocole de mesure étendu, partie RÉFÉRENTIELS (règles). Non spatial.
-- Spécification : « Spécification 5D-D2b.1 » (§ 1 à § 22) + autorisation d'implémentation de François (2026-10-11),
-- qui la corrige (PC-06, PC-10, PC-17, PC-22, PC-23, observation FIXED_RADIUS_BOUNDARY, OTHER + texte, droits).
-- Documentation : docs/step-5/5D_D2B1_IMPLEMENTATION.md.
-- Principes :
--   * aucune migration existante n'est modifiée ; aucune colonne n'est ajoutée à une table existante ;
--   * ref.inventory_protocol_version est inchangée : le PROFIL DE MESURE est un objet compagnon versionné (PC-01), au plus un
--     profil non-DRAFT par version de protocole, à vie (PC-02) ;
--   * aucune valeur par défaut métier (seuil, opérateur, arrondi, hauteur, facteur, instrument, référentiel, inclusivité,
--     méthode de pente) : une absence se déclare (UNKNOWN historique, NONE_DECLARED) ou bloque l'activation ;
--   * aucun référentiel scientifique réel, aucun profil sourcé, aucun profil Combes n'est chargé (PC-18, INV-26) ;
--   * vocabulaires du § 9 chargés comme version 1, validés TECHNIQUEMENT par François (2026-10-11) — ni scientifiquement
--     ni juridiquement ; versions de méthode : relations mathématiques seulement (d = c/π, moyenne, comparaison, classement) ;
--   * aucune fonction SECURITY DEFINER ; toutes les gardes s'exécutent avec les droits de l'appelant (RLS comprise) ;
--   * ref.content_hash est remplacée par une version dont les branches existantes sont reproduites à l'identique ; seules
--     deux branches sont AJOUTÉES (profil de mesure, référentiel de catégories), entre les marqueurs « D2b.1 ».
SET ROLE foret_owner;

-- 0. Outils communs -------------------------------------------------------------------------------------------------------
-- Unité de nature longueur (ref.unit, 0004b) : aucune unité n'est ajoutée (R56).
CREATE FUNCTION ref.check_length_unit(p_unit text, p_what text) RETURNS void
  LANGUAGE plpgsql STABLE SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF p_unit IS NULL THEN RETURN; END IF;
  IF NOT EXISTS (SELECT 1 FROM ref.unit u WHERE u.code = p_unit AND u.kind = 'length') THEN
    RAISE EXCEPTION '% : unité % absente ou qui n''est pas une longueur', p_what, p_unit USING ERRCODE = '23514';
  END IF;
END $$;

-- Valeur exprimée en mètres (facteurs de ref.unit) ; NULL si une donnée manque.
CREATE FUNCTION ref.length_in_m(p_value numeric, p_unit text) RETURNS numeric
  LANGUAGE sql STABLE SET search_path = pg_catalog, pg_temp AS $$
  SELECT p_value * (SELECT u.factor_to_canonical::numeric FROM ref.unit u WHERE u.code = p_unit AND u.kind = 'length')
$$;

-- 1. Vocabulaires d'inventaire (globaux, versionnés, écrits par le propriétaire seulement) -----------------------------------
CREATE TABLE ref.inventory_vocabulary (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code              text NOT NULL CHECK (code ~ '^[a-z][a-z0-9_.-]*$'),
  version           text NOT NULL CHECK (length(btrim(version)) > 0),
  subject           text NOT NULL CHECK (subject IN ('INSTRUMENT', 'SLOPE_CORRECTION_METHOD', 'BORDERLINE_RULE', 'BORDERLINE_OBSERVATION',
                                                     'THRESHOLD_POPULATION', 'READING_MODE', 'RIGHTS_STATUS', 'MEASUREMENT_FINDING')),
  title             text NOT NULL CHECK (length(btrim(title)) > 0),
  source_citation   text NOT NULL CHECK (length(btrim(source_citation)) > 0),
  decision_ref      text NOT NULL CHECK (length(btrim(decision_ref)) > 0),
  validation_scope  text NOT NULL CHECK (validation_scope IN ('TECHNICAL_ONLY', 'TEST_ONLY')),
  content_status    text NOT NULL CHECK (content_status IN ('CODES_LOADING', 'CODES_LOADED')),
  lifecycle_status  text NOT NULL CHECK (lifecycle_status IN ('ACTIVE', 'REPLACED', 'DEPRECATED')),
  replaced_by_id    uuid REFERENCES ref.inventory_vocabulary(id),
  notes             text,
  created_at        timestamptz NOT NULL DEFAULT now(),
  UNIQUE (code, version),
  CONSTRAINT inventory_vocabulary_replaced CHECK ((lifecycle_status = 'REPLACED') = (replaced_by_id IS NOT NULL))
);
CREATE UNIQUE INDEX inventory_vocabulary_one_active ON ref.inventory_vocabulary (subject) WHERE lifecycle_status = 'ACTIVE';
COMMENT ON TABLE ref.inventory_vocabulary IS '5D-D2b.1 : vocabulaire contrôlé d''inventaire (instruments, méthodes de pente, arbres limites, population, lecture, droits, constats). Global, ajout seul ; toute évolution = nouvelle version. validation_scope = TECHNICAL_ONLY : aucune validation scientifique ni juridique.';

CREATE TABLE ref.inventory_vocabulary_term (
  vocabulary_id uuid NOT NULL REFERENCES ref.inventory_vocabulary(id),
  code          text NOT NULL CHECK (code ~ '^[A-Z][A-Z0-9_]*$'),
  label         text NOT NULL CHECK (length(btrim(label)) > 0),
  sort_order    integer NOT NULL,
  requires_text boolean NOT NULL,
  term_status   text NOT NULL CHECK (term_status IN ('ACTIVE', 'EXISTING_REPOSITORY_LOGIC', 'HISTORICAL')),
  attributes    jsonb NOT NULL CHECK (jsonb_typeof(attributes) = 'object'),
  PRIMARY KEY (vocabulary_id, code),
  UNIQUE (vocabulary_id, sort_order)
);
COMMENT ON TABLE ref.inventory_vocabulary_term IS '5D-D2b.1 : terme d''un vocabulaire (code, libellé court, attributs structurels). Immuable ; aucun terme ne porte de valeur numérique métier.';

CREATE FUNCTION ref.guard_inventory_vocabulary() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE st text;
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'ref.% : suppression interdite (historique des vocabulaires)', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  IF TG_TABLE_NAME = 'inventory_vocabulary_term' THEN
    IF TG_OP = 'UPDATE' THEN
      RAISE EXCEPTION 'ref.inventory_vocabulary_term : terme immuable (nouvelle version du vocabulaire)' USING ERRCODE = '42501';
    END IF;
    SELECT v.content_status INTO st FROM ref.inventory_vocabulary v WHERE v.id = NEW.vocabulary_id;
    IF st IS DISTINCT FROM 'CODES_LOADING' THEN
      RAISE EXCEPTION 'ref.inventory_vocabulary_term : vocabulaire scellé ou absent (nouvelle version du vocabulaire)' USING ERRCODE = '42501';
    END IF;
    IF NEW.requires_text <> (NEW.code = 'OTHER' OR NEW.code LIKE '%_OTHER') THEN
      RAISE EXCEPTION 'ref.inventory_vocabulary_term : seul un terme « autre » exige un texte' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
  END IF;
  IF TG_OP = 'INSERT' THEN
    IF NEW.content_status <> 'CODES_LOADING' THEN
      RAISE EXCEPTION 'ref.inventory_vocabulary : un vocabulaire est créé ouvert (CODES_LOADING) puis scellé' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
  END IF;
  IF (to_jsonb(OLD) - ARRAY['lifecycle_status', 'replaced_by_id', 'notes', 'content_status'])
     <> (to_jsonb(NEW) - ARRAY['lifecycle_status', 'replaced_by_id', 'notes', 'content_status']) THEN
    RAISE EXCEPTION 'ref.inventory_vocabulary : contenu immuable ; seul le cycle de vie évolue — créer une nouvelle version' USING ERRCODE = '42501';
  END IF;
  IF OLD.content_status = 'CODES_LOADED' AND NEW.content_status <> 'CODES_LOADED' THEN
    RAISE EXCEPTION 'ref.inventory_vocabulary : un vocabulaire scellé ne se rouvre pas' USING ERRCODE = '42501';
  END IF;
  IF NEW.content_status = 'CODES_LOADED' AND OLD.content_status = 'CODES_LOADING'
     AND NOT EXISTS (SELECT 1 FROM ref.inventory_vocabulary_term t WHERE t.vocabulary_id = NEW.id) THEN
    RAISE EXCEPTION 'ref.inventory_vocabulary : un vocabulaire sans terme ne peut pas être scellé' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;

-- Terme d'un vocabulaire ACTIF et scellé ; NULL s'il est absent (RV-16).
CREATE FUNCTION ref.inventory_term(p_subject text, p_code text) RETURNS jsonb
  LANGUAGE sql STABLE SET search_path = pg_catalog, pg_temp AS $$
  SELECT jsonb_build_object('code', t.code, 'requires_text', t.requires_text, 'term_status', t.term_status, 'attributes', t.attributes,
                            'vocabulary', v.code || '@' || v.version)
    FROM ref.inventory_vocabulary_term t JOIN ref.inventory_vocabulary v ON v.id = t.vocabulary_id
   WHERE v.subject = p_subject AND v.lifecycle_status = 'ACTIVE' AND v.content_status = 'CODES_LOADED' AND t.code = p_code
$$;

CREATE FUNCTION ref.require_inventory_term(p_subject text, p_code text, p_text text, p_what text) RETURNS jsonb
  LANGUAGE plpgsql STABLE SET search_path = pg_catalog, pg_temp AS $$
DECLARE t jsonb;
BEGIN
  IF p_code IS NULL THEN
    RAISE EXCEPTION '% : code obligatoire (vocabulaire %)', p_what, p_subject USING ERRCODE = '23514';
  END IF;
  t := ref.inventory_term(p_subject, p_code);
  IF t IS NULL THEN
    RAISE EXCEPTION '% : code % absent du vocabulaire actif %', p_what, p_code, p_subject USING ERRCODE = '23514';
  END IF;
  IF (t ->> 'requires_text')::boolean <> (coalesce(length(btrim(p_text)), 0) > 0) THEN
    RAISE EXCEPTION '% : le code % % un texte de précision', p_what, p_code,
      CASE WHEN (t ->> 'requires_text')::boolean THEN 'exige' ELSE 'n''admet pas' END USING ERRCODE = '23514';
  END IF;
  RETURN t;
END $$;

-- 2. Versions de méthode de mesure (globales, contenu immuable) --------------------------------------------------------------
CREATE TABLE ref.measurement_method_version (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  method_code      text NOT NULL CHECK (method_code ~ '^[a-z][a-z0-9_.-]*$'),
  method_version   text NOT NULL CHECK (length(btrim(method_version)) > 0),
  kind             text NOT NULL CHECK (kind IN ('CONVERSION', 'READING_AGGREGATION', 'THRESHOLD_TEST', 'CATEGORY_ASSIGNMENT')),
  title            text NOT NULL CHECK (length(btrim(title)) > 0),
  specification    jsonb NOT NULL CHECK (jsonb_typeof(specification) = 'object'),
  assumptions      text[] NOT NULL,
  content_status   text NOT NULL CHECK (content_status IN ('METADATA_ONLY', 'SPECIFICATION_LOADED')),
  lifecycle_status text NOT NULL CHECK (lifecycle_status IN ('ACTIVE', 'REPLACED', 'DEPRECATED')),
  replaced_by_id   uuid REFERENCES ref.measurement_method_version(id),
  source_citation  text NOT NULL CHECK (length(btrim(source_citation)) > 0),
  rights_basis     text NOT NULL CHECK (length(btrim(rights_basis)) > 0),
  license          text NOT NULL CHECK (length(btrim(license)) > 0),
  notes            text,
  created_at       timestamptz NOT NULL DEFAULT now(),
  UNIQUE (method_code, method_version),
  CONSTRAINT measurement_method_replaced CHECK ((lifecycle_status = 'REPLACED') = (replaced_by_id IS NOT NULL))
);
COMMENT ON TABLE ref.measurement_method_version IS '5D-D2b.1 : version de méthode de calcul de mesure (conversion d = c/π, moyenne de lectures, test de seuil, classement). Contenu immuable ; seul le cycle de vie évolue.';

CREATE FUNCTION ref.guard_measurement_method() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'ref.measurement_method_version : suppression interdite' USING ERRCODE = '42501';
  END IF;
  IF (to_jsonb(OLD) - ARRAY['lifecycle_status', 'replaced_by_id', 'notes']) <> (to_jsonb(NEW) - ARRAY['lifecycle_status', 'replaced_by_id', 'notes']) THEN
    RAISE EXCEPTION 'ref.measurement_method_version : contenu immuable ; créer une nouvelle version' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;

-- 3. Référentiel de catégories de grosseur (versionné, sourcé, droits) ------------------------------------------------------
CREATE TABLE ref.size_category_referential (
  id                      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code                    text NOT NULL CHECK (length(btrim(code)) > 0),
  version                 integer NOT NULL CHECK (version > 0),
  title                   text NOT NULL CHECK (length(btrim(title)) > 0),
  source_citation         text NOT NULL CHECK (length(btrim(source_citation)) > 0),
  source_locator          text NOT NULL CHECK (length(btrim(source_locator)) > 0),
  content_status          text NOT NULL CHECK (content_status IN ('METADATA_ONLY', 'DEFINITIONS_LOADED')),
  rights_status           text NOT NULL,
  commercial_use_assumed  text NOT NULL CHECK (commercial_use_assumed = 'YES'),
  rights_note             text NOT NULL CHECK (length(btrim(rights_note)) > 0),
  reference_quantity      text NOT NULL CHECK (reference_quantity IN ('DIAMETER', 'CIRCUMFERENCE')),
  reference_unit          text NOT NULL REFERENCES ref.unit(code),
  reference_height_status text NOT NULL CHECK (reference_height_status IN ('DECLARED', 'UNKNOWN')),
  reference_height_value  numeric(6, 3) CHECK (reference_height_value > 0),
  reference_height_unit   text REFERENCES ref.unit(code),
  description             text,
  CONSTRAINT size_category_referential_height CHECK ((reference_height_status = 'DECLARED') = (reference_height_value IS NOT NULL AND reference_height_unit IS NOT NULL)),
  CONSTRAINT size_category_referential_height_null CHECK (reference_height_status = 'DECLARED' OR (reference_height_value IS NULL AND reference_height_unit IS NULL))
);
CALL ref.add_versioned_columns('size_category_referential');
COMMENT ON TABLE ref.size_category_referential IS '5D-D2b.1 : référentiel de catégories de grosseur, propre à une source et versionné. Aucune catégorie n''est universelle ; DEFINITIONS_LOADED exige des droits compatibles (PC-15).';

CREATE TABLE ref.size_category_definition (
  id                      uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  referential_id          uuid NOT NULL REFERENCES ref.size_category_referential(id),
  category_code           text NOT NULL CHECK (length(btrim(category_code)) > 0),
  label_as_written        text NOT NULL CHECK (length(btrim(label_as_written)) > 0),
  sort_order              integer NOT NULL,
  lower_bound_value       numeric(9, 3) CHECK (lower_bound_value >= 0),
  lower_bound_inclusivity text CHECK (lower_bound_inclusivity IN ('INCLUSIVE', 'EXCLUSIVE', 'UNKNOWN')),
  upper_bound_value       numeric(9, 3) CHECK (upper_bound_value > 0),
  upper_bound_inclusivity text CHECK (upper_bound_inclusivity IN ('INCLUSIVE', 'EXCLUSIVE', 'UNKNOWN')),
  source_locator          text NOT NULL CHECK (length(btrim(source_locator)) > 0),
  UNIQUE (referential_id, category_code),
  UNIQUE (referential_id, sort_order),
  CONSTRAINT size_category_lower_inclusivity CHECK ((lower_bound_value IS NULL) = (lower_bound_inclusivity IS NULL)),
  CONSTRAINT size_category_upper_inclusivity CHECK ((upper_bound_value IS NULL) = (upper_bound_inclusivity IS NULL)),
  CONSTRAINT size_category_bounds_order CHECK (lower_bound_value IS NULL OR upper_bound_value IS NULL OR upper_bound_value > lower_bound_value),
  CONSTRAINT size_category_some_bound CHECK (lower_bound_value IS NOT NULL OR upper_bound_value IS NOT NULL)
);
CALL ref.setup_child('size_category_definition', 'size_category_referential', 'referential_id');

CREATE FUNCTION ref.check_size_category_referential() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE n integer; bad integer;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.status <> 'DRAFT' THEN
    RETURN NEW;   -- version figée : la garde commune (0010) n'admet que ACTIVE → ARCHIVED
  END IF;
  PERFORM ref.check_length_unit(NEW.reference_unit, 'Référentiel de catégories (unité des bornes)');
  PERFORM ref.check_length_unit(NEW.reference_height_unit, 'Référentiel de catégories (hauteur de référence)');
  PERFORM ref.require_inventory_term('RIGHTS_STATUS', NEW.rights_status, NULL, 'Référentiel de catégories (droits)');
  IF TG_OP = 'UPDATE' AND OLD.status = 'DRAFT' AND NEW.status = 'ACTIVE' THEN
    SELECT count(*) INTO n FROM ref.size_category_definition d WHERE d.referential_id = NEW.id;
    IF NEW.content_status = 'DEFINITIONS_LOADED' THEN
      -- PC-15 / INV-26 : droits inconnus ou incompatibles → aucun contenu exploité.
      IF NOT coalesce((ref.inventory_term('RIGHTS_STATUS', NEW.rights_status) -> 'attributes' ->> 'allows_loaded_content')::boolean, false) THEN
        RAISE EXCEPTION 'Référentiel de catégories : droits % incompatibles avec un contenu chargé (METADATA_ONLY seulement)', NEW.rights_status USING ERRCODE = '23514';
      END IF;
      IF n = 0 THEN
        RAISE EXCEPTION 'Référentiel de catégories : DEFINITIONS_LOADED sans aucune définition' USING ERRCODE = '23514';
      END IF;
      -- PC-12 : seul un chevauchement d'intervalles ouverts est refusé ; bornes partagées et lacunes restent (NE-14 / NE-15).
      SELECT count(*) INTO bad FROM ref.size_category_definition a JOIN ref.size_category_definition b
          ON b.referential_id = a.referential_id AND b.id <> a.id AND a.sort_order < b.sort_order
       WHERE a.referential_id = NEW.id
         AND coalesce(a.lower_bound_value, -1) < coalesce(b.upper_bound_value, 1e12)
         AND coalesce(b.lower_bound_value, -1) < coalesce(a.upper_bound_value, 1e12)
         AND NOT (a.upper_bound_value IS NOT NULL AND b.lower_bound_value IS NOT NULL AND a.upper_bound_value <= b.lower_bound_value)
         AND NOT (b.upper_bound_value IS NOT NULL AND a.lower_bound_value IS NOT NULL AND b.upper_bound_value <= a.lower_bound_value);
      IF bad > 0 THEN
        RAISE EXCEPTION 'Référentiel de catégories : intervalles chevauchants (% cas)', bad USING ERRCODE = '23514';
      END IF;
    ELSIF n > 0 THEN
      RAISE EXCEPTION 'Référentiel de catégories : METADATA_ONLY ne porte aucune définition' USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER size_category_referential_a_check BEFORE INSERT OR UPDATE ON ref.size_category_referential
  FOR EACH ROW EXECUTE FUNCTION ref.check_size_category_referential();

-- 4. Profil de mesure (compagnon versionné d'une version de protocole) ------------------------------------------------------
CREATE TABLE ref.inventory_measurement_profile (
  id                         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  protocol_version_id        uuid NOT NULL REFERENCES ref.inventory_protocol_version(id),
  code                       text NOT NULL CHECK (length(btrim(code)) > 0),
  version                    integer NOT NULL CHECK (version > 0),
  label                      text NOT NULL CHECK (length(btrim(label)) > 0),
  profile_origin             text NOT NULL CHECK (profile_origin IN ('DOCUMENTED', 'HISTORICAL_RECONSTRUCTION')),
  measured_quantity          text NOT NULL CHECK (measured_quantity IN ('DIAMETER', 'CIRCUMFERENCE', 'UNKNOWN')),
  nominal_height_status      text NOT NULL CHECK (nominal_height_status IN ('DECLARED', 'UNKNOWN')),
  nominal_height_value       numeric(6, 3) CHECK (nominal_height_value > 0),
  nominal_height_unit        text REFERENCES ref.unit(code),
  rounding_rule              text NOT NULL CHECK (rounding_rule IN ('NONE', 'NEAREST', 'TRUNCATE', 'CLASS', 'UNKNOWN')),
  rounding_resolution_value  numeric(9, 4) CHECK (rounding_resolution_value > 0),
  rounding_resolution_unit   text REFERENCES ref.unit(code),
  rounding_tie_rule          text CHECK (rounding_tie_rule IN ('UP', 'DOWN', 'UNSPECIFIED')),
  category_selection         text NOT NULL CHECK (category_selection IN ('SELECTED', 'NONE_DECLARED')),
  category_referential_id    uuid REFERENCES ref.size_category_referential(id),
  category_basis             text CHECK (category_basis IN ('MEASURED_QUANTITY_ONLY', 'CONVERTED_VALUE_ALLOWED')),
  slope_correction_method    text NOT NULL,
  slope_correction_detail    text,
  rights_status              text NOT NULL,
  commercial_use_assumed     text NOT NULL CHECK (commercial_use_assumed = 'YES'),
  rights_note                text NOT NULL CHECK (length(btrim(rights_note)) > 0),
  source_locator             text,
  description                text,
  vocabulary_versions        jsonb,
  CONSTRAINT measurement_profile_height CHECK ((nominal_height_status = 'DECLARED') = (nominal_height_value IS NOT NULL AND nominal_height_unit IS NOT NULL)),
  CONSTRAINT measurement_profile_height_null CHECK (nominal_height_status = 'DECLARED' OR (nominal_height_value IS NULL AND nominal_height_unit IS NULL)),
  CONSTRAINT measurement_profile_resolution CHECK ((rounding_resolution_value IS NULL) = (rounding_resolution_unit IS NULL)),
  CONSTRAINT measurement_profile_resolution_needed CHECK (rounding_rule NOT IN ('NEAREST', 'TRUNCATE', 'CLASS') OR rounding_resolution_value IS NOT NULL),
  CONSTRAINT measurement_profile_resolution_none CHECK (rounding_rule <> 'NONE' OR rounding_resolution_value IS NULL),
  CONSTRAINT measurement_profile_tie CHECK ((rounding_rule = 'NEAREST') = (rounding_tie_rule IS NOT NULL)),
  CONSTRAINT measurement_profile_category CHECK ((category_selection = 'SELECTED') = (category_referential_id IS NOT NULL AND category_basis IS NOT NULL)),
  CONSTRAINT measurement_profile_category_null CHECK (category_selection = 'SELECTED' OR (category_referential_id IS NULL AND category_basis IS NULL)),
  CONSTRAINT measurement_profile_vocabularies CHECK (vocabulary_versions IS NULL OR jsonb_typeof(vocabulary_versions) = 'object')
);
CALL ref.add_versioned_columns('inventory_measurement_profile');
CREATE UNIQUE INDEX inventory_measurement_profile_one_per_version ON ref.inventory_measurement_profile (protocol_version_id) WHERE status <> 'DRAFT';
COMMENT ON TABLE ref.inventory_measurement_profile IS '5D-D2b.1 : règles de mesure d''une version de protocole (grandeur, hauteur nominale, arrondi, catégories, pente déclarée, droits). Un seul profil non-DRAFT par version de protocole, à vie (PC-02) ; ACTIVE figé.';
COMMENT ON COLUMN ref.inventory_measurement_profile.vocabulary_versions IS 'Posé par la base à l''activation : version (code@version) de chaque vocabulaire cité ; entre dans l''empreinte du profil.';

CREATE TABLE ref.measurement_profile_threshold (
  id                          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id                  uuid NOT NULL REFERENCES ref.inventory_measurement_profile(id),
  threshold_value             numeric(9, 3) CHECK (threshold_value > 0),
  threshold_quantity          text NOT NULL CHECK (threshold_quantity IN ('DIAMETER', 'CIRCUMFERENCE', 'CLASS_LABEL')),
  threshold_unit              text REFERENCES ref.unit(code),
  threshold_class_label       text,
  operator                    text NOT NULL CHECK (operator IN ('GTE', 'GT', 'UNKNOWN')),
  population_scope            text NOT NULL,
  population_species_codes    text[],
  population_compartment_code text,
  population_detail           text,
  source_locator              text NOT NULL CHECK (length(btrim(source_locator)) > 0),
  origin                      text NOT NULL CHECK (origin = 'EXPLICIT_SOURCE'),
  CONSTRAINT measurement_threshold_value CHECK ((threshold_quantity = 'CLASS_LABEL') = (threshold_value IS NULL AND threshold_unit IS NULL)),
  CONSTRAINT measurement_threshold_numeric CHECK (threshold_quantity = 'CLASS_LABEL' OR (threshold_value IS NOT NULL AND threshold_unit IS NOT NULL)),
  CONSTRAINT measurement_threshold_label CHECK ((threshold_quantity = 'CLASS_LABEL') = (coalesce(length(btrim(threshold_class_label)), 0) > 0))
);
CALL ref.setup_child('measurement_profile_threshold', 'inventory_measurement_profile', 'profile_id');

CREATE TABLE ref.measurement_profile_instrument (
  id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id            uuid NOT NULL REFERENCES ref.inventory_measurement_profile(id),
  instrument_code       text NOT NULL,
  instrument_other_text text,
  purpose               text NOT NULL CHECK (purpose IN ('DIAMETER', 'CIRCUMFERENCE', 'DISTANCE', 'SLOPE', 'ANGLE_COUNT', 'HEIGHT')),
  slope_self_correcting text CHECK (slope_self_correcting IN ('YES', 'NO', 'UNKNOWN')),
  source_locator        text,
  CONSTRAINT measurement_instrument_self_correcting CHECK ((purpose IN ('ANGLE_COUNT', 'DISTANCE')) = (slope_self_correcting IS NOT NULL))
);
CREATE UNIQUE INDEX measurement_profile_instrument_uq ON ref.measurement_profile_instrument (profile_id, instrument_code, purpose, coalesce(instrument_other_text, ''));
CALL ref.setup_child('measurement_profile_instrument', 'inventory_measurement_profile', 'profile_id');

CREATE TABLE ref.measurement_profile_borderline_rule (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id         uuid NOT NULL REFERENCES ref.inventory_measurement_profile(id),
  borderline_meaning text NOT NULL CHECK (borderline_meaning IN ('RELASCOPE_TANGENT', 'PROTOCOL_LIMIT_TREE', 'FIXED_RADIUS_BOUNDARY')),
  rule_code          text NOT NULL,
  rule_detail        text,
  applies_to         text,
  source_locator     text NOT NULL CHECK (length(btrim(source_locator)) > 0)
);
-- INV-29 : une règle par sens et par dispositif.
CREATE UNIQUE INDEX measurement_profile_borderline_uq ON ref.measurement_profile_borderline_rule (profile_id, borderline_meaning, coalesce(applies_to, ''));
CALL ref.setup_child('measurement_profile_borderline_rule', 'inventory_measurement_profile', 'profile_id');

-- PC-17 : plusieurs facteurs relascopiques possibles, chacun avec sa valeur, son unité et le dispositif visé.
CREATE TABLE ref.measurement_profile_baf (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id           uuid NOT NULL REFERENCES ref.inventory_measurement_profile(id),
  baf_value            numeric(8, 4) NOT NULL CHECK (baf_value > 0),
  baf_unit             text NOT NULL REFERENCES ref.unit(code),
  applies_to_component text NOT NULL CHECK (length(btrim(applies_to_component)) > 0),
  instrument_code      text,
  source_locator       text NOT NULL CHECK (length(btrim(source_locator)) > 0),
  UNIQUE (profile_id, applies_to_component)
);
CALL ref.setup_child('measurement_profile_baf', 'inventory_measurement_profile', 'profile_id');

-- Contrôles d'écriture des enfants (codes, unités, population déterminable).
CREATE FUNCTION ref.check_measurement_profile_child() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE t jsonb; bad text;
BEGIN
  IF TG_TABLE_NAME = 'measurement_profile_threshold' THEN
    PERFORM ref.check_length_unit(NEW.threshold_unit, 'Seuil de profil');
    t := ref.require_inventory_term('THRESHOLD_POPULATION', NEW.population_scope, NULL, 'Seuil de profil (population)');
    -- PC-22 : population déterminable ; OTHER exige un texte (et ne donnera jamais de résultat de seuil valide).
    IF (NEW.population_scope = 'SPECIES_LIST') <> (coalesce(cardinality(NEW.population_species_codes), 0) > 0) THEN
      RAISE EXCEPTION 'Seuil de profil : une liste d''essences structurée est exigée pour SPECIES_LIST, et seulement pour elle' USING ERRCODE = '23514';
    END IF;
    IF NEW.population_species_codes IS NOT NULL THEN
      SELECT string_agg(s, ', ') INTO bad FROM unnest(NEW.population_species_codes) s WHERE NOT EXISTS (SELECT 1 FROM ref.species r WHERE r.stable_code = s);
      IF bad IS NOT NULL THEN
        RAISE EXCEPTION 'Seuil de profil : essences inconnues du référentiel (%)', bad USING ERRCODE = '23503';
      END IF;
      IF (SELECT count(DISTINCT s) FROM unnest(NEW.population_species_codes) s) <> cardinality(NEW.population_species_codes) THEN
        RAISE EXCEPTION 'Seuil de profil : essence répétée dans la liste' USING ERRCODE = '23514';
      END IF;
    END IF;
    IF (NEW.population_scope = 'PLOT_COMPARTMENT') <> (coalesce(length(btrim(NEW.population_compartment_code)), 0) > 0) THEN
      RAISE EXCEPTION 'Seuil de profil : un compartiment identifiable est exigé pour PLOT_COMPARTMENT, et seulement pour lui' USING ERRCODE = '23514';
    END IF;
    IF NEW.population_scope = 'OTHER' AND coalesce(length(btrim(NEW.population_detail)), 0) = 0 THEN
      RAISE EXCEPTION 'Seuil de profil : population OTHER sans texte' USING ERRCODE = '23514';
    END IF;
  ELSIF TG_TABLE_NAME = 'measurement_profile_instrument' THEN
    t := ref.require_inventory_term('INSTRUMENT', NEW.instrument_code, NEW.instrument_other_text, 'Instrument prévu');
    IF NOT (t -> 'attributes' -> 'purposes' ? NEW.purpose) THEN
      RAISE EXCEPTION 'Instrument prévu : % n''est pas un usage de %', NEW.purpose, NEW.instrument_code USING ERRCODE = '23514';
    END IF;
  ELSIF TG_TABLE_NAME = 'measurement_profile_borderline_rule' THEN
    t := ref.require_inventory_term('BORDERLINE_RULE', NEW.rule_code, NEW.rule_detail, 'Règle d''arbre limite');
    IF NOT (t -> 'attributes' -> 'meanings' ? NEW.borderline_meaning) THEN
      RAISE EXCEPTION 'Règle d''arbre limite : % n''est pas une règle du sens %', NEW.rule_code, NEW.borderline_meaning USING ERRCODE = '23514';
    END IF;
  ELSIF TG_TABLE_NAME = 'measurement_profile_baf' THEN
    IF NOT EXISTS (SELECT 1 FROM ref.unit u WHERE u.code = NEW.baf_unit AND u.kind = 'basal_area_density') THEN
      RAISE EXCEPTION 'Facteur relascopique : unité % qui n''est pas une surface terrière à l''hectare', NEW.baf_unit USING ERRCODE = '23514';
    END IF;
    IF NEW.instrument_code IS NOT NULL THEN
      t := ref.require_inventory_term('INSTRUMENT', NEW.instrument_code, NULL, 'Facteur relascopique (instrument)');
      IF NOT (t -> 'attributes' -> 'purposes' ? 'ANGLE_COUNT') THEN
        RAISE EXCEPTION 'Facteur relascopique : % n''est pas un instrument de comptage angulaire', NEW.instrument_code USING ERRCODE = '23514';
      END IF;
    END IF;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER measurement_profile_threshold_a_check BEFORE INSERT OR UPDATE ON ref.measurement_profile_threshold FOR EACH ROW EXECUTE FUNCTION ref.check_measurement_profile_child();
CREATE TRIGGER measurement_profile_instrument_a_check BEFORE INSERT OR UPDATE ON ref.measurement_profile_instrument FOR EACH ROW EXECUTE FUNCTION ref.check_measurement_profile_child();
CREATE TRIGGER measurement_profile_borderline_rule_a_check BEFORE INSERT OR UPDATE ON ref.measurement_profile_borderline_rule FOR EACH ROW EXECUTE FUNCTION ref.check_measurement_profile_child();
CREATE TRIGGER measurement_profile_baf_a_check BEFORE INSERT OR UPDATE ON ref.measurement_profile_baf FOR EACH ROW EXECUTE FUNCTION ref.check_measurement_profile_child();

-- Contrôles du profil : portée, codes, unités ; à l'activation, complétude (RV-06 à RV-10) et versions de vocabulaire.
CREATE FUNCTION ref.check_measurement_profile() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE
  pv record; slope jsonb; documented boolean := NEW.profile_origin = 'DOCUMENTED'; n integer; ref_row record; activating boolean := false;
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF OLD.status <> 'DRAFT' THEN
      RETURN NEW;   -- version figée : la garde commune (0010) n'admet que ACTIVE → ARCHIVED
    END IF;
    activating := NEW.status = 'ACTIVE';
  END IF;
  IF NOT activating THEN
    NEW.vocabulary_versions := NULL;   -- posé par la base à l'activation seulement
  END IF;
  SELECT v.organization_id, v.scope, v.status, v.sampling_method, v.slope_correction INTO pv
    FROM ref.inventory_protocol_version v WHERE v.id = NEW.protocol_version_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profil de mesure : version de protocole inexistante ou non visible' USING ERRCODE = '23503';
  END IF;
  IF pv.scope IS DISTINCT FROM NEW.scope OR pv.organization_id IS DISTINCT FROM NEW.organization_id THEN
    RAISE EXCEPTION 'Profil de mesure : portée différente de celle de la version de protocole' USING ERRCODE = '23514';
  END IF;
  PERFORM ref.check_same_scope('size_category_referential', NEW.category_referential_id, NEW.organization_id);
  PERFORM ref.check_length_unit(NEW.nominal_height_unit, 'Profil de mesure (hauteur nominale)');
  PERFORM ref.check_length_unit(NEW.rounding_resolution_unit, 'Profil de mesure (résolution d''arrondi)');
  PERFORM ref.require_inventory_term('RIGHTS_STATUS', NEW.rights_status, NULL, 'Profil de mesure (droits)');
  slope := ref.require_inventory_term('SLOPE_CORRECTION_METHOD', NEW.slope_correction_method, NEW.slope_correction_detail, 'Profil de mesure (méthode de pente)');
  IF activating THEN
    -- RV-08 : version de protocole ACTIVE (la source du profil est exigée par la garde commune, 0010).
    IF pv.status <> 'ACTIVE' THEN
      RAISE EXCEPTION 'Profil de mesure : la version de protocole doit être ACTIVE (statut %)', pv.status USING ERRCODE = '23514';
    END IF;
    -- Droits : un contenu sourcé n'est exploité qu'avec des droits compatibles (PC-15, prompt d'autorisation).
    IF NOT coalesce((ref.inventory_term('RIGHTS_STATUS', NEW.rights_status) -> 'attributes' ->> 'allows_loaded_content')::boolean, false) THEN
      RAISE EXCEPTION 'Profil de mesure : droits % incompatibles avec l''activation de règles détaillées', NEW.rights_status USING ERRCODE = '23514';
    END IF;
    -- RV-06 : profil documenté complet, sans UNKNOWN.
    IF documented THEN
      IF NEW.measured_quantity = 'UNKNOWN' OR NEW.nominal_height_status = 'UNKNOWN' OR NEW.rounding_rule = 'UNKNOWN'
         OR NEW.slope_correction_method = 'UNKNOWN' OR coalesce(length(btrim(NEW.source_locator)), 0) = 0 THEN
        RAISE EXCEPTION 'Profil documenté : grandeur, hauteur nominale, arrondi, méthode de pente et localisation de la source sont obligatoires (UNKNOWN réservé à l''historique)' USING ERRCODE = '23514';
      END IF;
      IF slope ->> 'term_status' = 'HISTORICAL' THEN
        RAISE EXCEPTION 'Profil documenté : méthode de pente historique % non admise (INV-27)', NEW.slope_correction_method USING ERRCODE = '23514';
      END IF;
      IF EXISTS (SELECT 1 FROM ref.measurement_profile_threshold t WHERE t.profile_id = NEW.id AND t.operator = 'UNKNOWN')
         OR EXISTS (SELECT 1 FROM ref.measurement_profile_instrument i WHERE i.profile_id = NEW.id AND i.instrument_code = 'UNKNOWN')
         OR EXISTS (SELECT 1 FROM ref.measurement_profile_borderline_rule b WHERE b.profile_id = NEW.id AND b.rule_code = 'UNKNOWN') THEN
        RAISE EXCEPTION 'Profil documenté : opérateur de seuil, instrument ou règle d''arbre limite UNKNOWN refusé' USING ERRCODE = '23514';
      END IF;
    END IF;
    -- Cohérence avec la colonne existante de la version de protocole (§ 9.7), si elle n'est pas « unknown ».
    IF pv.slope_correction <> 'unknown' AND (slope -> 'attributes' ->> 'legacy_slope_correction') IS DISTINCT FROM pv.slope_correction THEN
      RAISE EXCEPTION 'Profil de mesure : méthode de pente % incohérente avec la version de protocole (%)', NEW.slope_correction_method, pv.slope_correction USING ERRCODE = '23514';
    END IF;
    -- S9 : au moins un instrument prévu (une ligne UNKNOWN pour l'historique).
    IF NOT EXISTS (SELECT 1 FROM ref.measurement_profile_instrument i WHERE i.profile_id = NEW.id) THEN
      RAISE EXCEPTION 'Profil de mesure : au moins un instrument prévu est exigé' USING ERRCODE = '23514';
    END IF;
    -- RV-07 / PC-17 : facteur(s) relascopique(s) obligatoire(s) en relascope, interdits sans instrument de comptage angulaire.
    SELECT count(*) INTO n FROM ref.measurement_profile_baf b WHERE b.profile_id = NEW.id;
    IF pv.sampling_method = 'relascope' AND n = 0 THEN
      RAISE EXCEPTION 'Profil de mesure : méthode relascope sans facteur relascopique déclaré (aucun facteur par défaut)' USING ERRCODE = '23514';
    END IF;
    IF n > 0 AND NOT EXISTS (SELECT 1 FROM ref.measurement_profile_instrument i WHERE i.profile_id = NEW.id AND i.purpose = 'ANGLE_COUNT') THEN
      RAISE EXCEPTION 'Profil de mesure : facteur relascopique sans instrument de comptage angulaire prévu' USING ERRCODE = '23514';
    END IF;
    IF n > 0 AND pv.sampling_method NOT IN ('relascope', 'custom') THEN
      RAISE EXCEPTION 'Profil de mesure : facteur relascopique interdit pour la méthode %', pv.sampling_method USING ERRCODE = '23514';
    END IF;
    -- § 5.4 : règle d'arbre limite exigée selon la méthode d'échantillonnage.
    IF pv.sampling_method = 'relascope' AND NOT EXISTS (SELECT 1 FROM ref.measurement_profile_borderline_rule b WHERE b.profile_id = NEW.id AND b.borderline_meaning = 'RELASCOPE_TANGENT') THEN
      RAISE EXCEPTION 'Profil de mesure : méthode relascope sans règle d''arbre tangent (RELASCOPE_TANGENT)' USING ERRCODE = '23514';
    END IF;
    IF pv.sampling_method IN ('fixed_area_plot', 'concentric_plot') AND NOT EXISTS (SELECT 1 FROM ref.measurement_profile_borderline_rule b WHERE b.profile_id = NEW.id AND b.borderline_meaning = 'FIXED_RADIUS_BOUNDARY') THEN
      RAISE EXCEPTION 'Profil de mesure : placette à rayon fixe sans règle d''arbre à la limite du rayon (FIXED_RADIUS_BOUNDARY)' USING ERRCODE = '23514';
    END IF;
    -- Catégories : référentiel ACTIVE, à contenu chargé (METADATA_ONLY ne permet pas d'activer des règles détaillées).
    IF NEW.category_selection = 'SELECTED' THEN
      SELECT r.status, r.content_status INTO ref_row FROM ref.size_category_referential r WHERE r.id = NEW.category_referential_id;
      IF ref_row.status IS DISTINCT FROM 'ACTIVE' OR ref_row.content_status IS DISTINCT FROM 'DEFINITIONS_LOADED' THEN
        RAISE EXCEPTION 'Profil de mesure : référentiel de catégories non ACTIVE ou sans définitions chargées' USING ERRCODE = '23514';
      END IF;
    END IF;
    -- Versions des vocabulaires cités, figées dans le profil (entrent dans l'empreinte).
    SELECT jsonb_object_agg(v.subject, v.code || '@' || v.version) INTO NEW.vocabulary_versions
      FROM ref.inventory_vocabulary v WHERE v.lifecycle_status = 'ACTIVE' AND v.content_status = 'CODES_LOADED';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER inventory_measurement_profile_a_check BEFORE INSERT OR UPDATE ON ref.inventory_measurement_profile
  FOR EACH ROW EXECUTE FUNCTION ref.check_measurement_profile();

-- 5. Constats de profil (niveau protocole) : ajout seul, clôture humaine ---------------------------------------------------
CREATE TABLE ref.measurement_profile_finding (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id      uuid NOT NULL REFERENCES ref.inventory_measurement_profile(id),
  finding_code    text NOT NULL CHECK (finding_code ~ '^[A-Z][A-Z0-9_]*$'),
  severity        text NOT NULL CHECK (severity IN ('info', 'warning', 'blocking')),
  message         text NOT NULL CHECK (length(btrim(message)) > 0),
  evidence        jsonb NOT NULL CHECK (jsonb_typeof(evidence) = 'object' AND evidence <> '{}'),
  status          text NOT NULL CHECK (status IN ('open', 'resolved', 'accepted')),
  resolution_note text,
  resolved_by     uuid REFERENCES core.app_user(id),
  resolved_at     timestamptz,
  created_at      timestamptz NOT NULL DEFAULT now(),
  created_by      uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  CONSTRAINT measurement_profile_finding_closure CHECK (status = 'open' OR (coalesce(length(btrim(resolution_note)), 0) > 0 AND resolved_by IS NOT NULL AND resolved_at IS NOT NULL)),
  CONSTRAINT measurement_profile_finding_open CHECK (status <> 'open' OR (resolution_note IS NULL AND resolved_by IS NULL AND resolved_at IS NULL))
);
COMMENT ON TABLE ref.measurement_profile_finding IS '5D-D2b.1 : constat de divergence au niveau du profil (seuil explicite / convention / inférence, hauteur nominale / convention). Ne corrige rien ; seule la clôture humaine est permise.';

-- 6. Inférences de seuil (S4) : ajout seul, validation ou rejet par un humain identifié, clôture -----------------------------
CREATE TABLE ref.measurement_threshold_inference (
  id                          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id                  uuid NOT NULL REFERENCES ref.inventory_measurement_profile(id),
  threshold_id                uuid REFERENCES ref.measurement_profile_threshold(id),
  inferred_value              numeric(9, 3) CHECK (inferred_value > 0),
  inferred_quantity           text NOT NULL CHECK (inferred_quantity IN ('DIAMETER', 'CIRCUMFERENCE', 'CLASS_LABEL')),
  inferred_unit               text REFERENCES ref.unit(code),
  inferred_class_label        text,
  inferred_operator           text NOT NULL CHECK (inferred_operator IN ('GTE', 'GT', 'UNKNOWN')),
  population_scope            text NOT NULL,
  population_species_codes    text[],
  population_compartment_code text,
  population_detail           text,
  population_key              text NOT NULL,
  evidence_kind               text NOT NULL CHECK (evidence_kind IN ('FIRST_CLASS_BOUND_OF_CONVENTION', 'FIRST_CLASS_LABEL_AS_WRITTEN', 'DOCUMENT_STATEMENT')),
  evidence                    jsonb NOT NULL CHECK (jsonb_typeof(evidence) = 'object' AND evidence <> '{}'),
  status                      text NOT NULL CHECK (status IN ('INFERRED_PENDING_VALIDATION', 'VALIDATED', 'REJECTED')),
  decided_by                  uuid REFERENCES core.app_user(id),
  decided_at                  timestamptz,
  decision_note               text,
  created_at                  timestamptz NOT NULL DEFAULT now(),
  created_by                  uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  superseded_at               timestamptz,
  CONSTRAINT threshold_inference_value CHECK ((inferred_quantity = 'CLASS_LABEL') = (inferred_value IS NULL AND inferred_unit IS NULL)),
  CONSTRAINT threshold_inference_numeric CHECK (inferred_quantity = 'CLASS_LABEL' OR (inferred_value IS NOT NULL AND inferred_unit IS NOT NULL)),
  CONSTRAINT threshold_inference_label CHECK ((inferred_quantity = 'CLASS_LABEL') = (coalesce(length(btrim(inferred_class_label)), 0) > 0)),
  CONSTRAINT threshold_inference_decision CHECK ((status = 'INFERRED_PENDING_VALIDATION') = (decided_by IS NULL AND decided_at IS NULL)),
  CONSTRAINT threshold_inference_decided CHECK (status = 'INFERRED_PENDING_VALIDATION'
                                                OR (decided_by IS NOT NULL AND decided_at IS NOT NULL AND coalesce(length(btrim(decision_note)), 0) > 0))
);
CREATE UNIQUE INDEX measurement_threshold_inference_one_validated ON ref.measurement_threshold_inference (profile_id, population_key)
  WHERE status = 'VALIDATED' AND superseded_at IS NULL;
COMMENT ON TABLE ref.measurement_threshold_inference IS '5D-D2b.1 (S4) : seuil inféré, jamais utilisable avant validation par un humain identifié (décideur et date posés par la base). Créée au statut INFERRED_PENDING_VALIDATION ; un import ou un outil ne crée jamais de VALIDATED.';

CREATE FUNCTION ref.guard_threshold_inference() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE prof record; bad text;
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'ref.measurement_threshold_inference : suppression interdite (ajout seul)' USING ERRCODE = '42501';
  END IF;
  IF TG_OP = 'INSERT' THEN
    -- INV-09 / INV-25 : création toujours en attente de validation, sans décideur ni clôture.
    IF NEW.status <> 'INFERRED_PENDING_VALIDATION' OR NEW.decided_by IS NOT NULL OR NEW.decided_at IS NOT NULL OR NEW.superseded_at IS NOT NULL THEN
      RAISE EXCEPTION 'ref.measurement_threshold_inference : une inférence est créée INFERRED_PENDING_VALIDATION ; la validation est une décision humaine ultérieure' USING ERRCODE = '42501';
    END IF;
    SELECT p.id INTO prof FROM ref.inventory_measurement_profile p WHERE p.id = NEW.profile_id;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'ref.measurement_threshold_inference : profil inexistant ou non visible' USING ERRCODE = '23503';
    END IF;
    IF NEW.threshold_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM ref.measurement_profile_threshold t WHERE t.id = NEW.threshold_id AND t.profile_id = NEW.profile_id) THEN
      RAISE EXCEPTION 'ref.measurement_threshold_inference : seuil cible d''un autre profil' USING ERRCODE = '23514';
    END IF;
    PERFORM ref.check_length_unit(NEW.inferred_unit, 'Inférence de seuil');
    PERFORM ref.require_inventory_term('THRESHOLD_POPULATION', NEW.population_scope, NULL, 'Inférence de seuil (population)');
    IF (NEW.population_scope = 'SPECIES_LIST') <> (coalesce(cardinality(NEW.population_species_codes), 0) > 0)
       OR (NEW.population_scope = 'PLOT_COMPARTMENT') <> (coalesce(length(btrim(NEW.population_compartment_code)), 0) > 0)
       OR (NEW.population_scope = 'OTHER' AND coalesce(length(btrim(NEW.population_detail)), 0) = 0) THEN
      RAISE EXCEPTION 'Inférence de seuil : population non déterminable (liste d''essences, compartiment ou texte manquant)' USING ERRCODE = '23514';
    END IF;
    IF NEW.population_species_codes IS NOT NULL THEN
      SELECT string_agg(s, ', ') INTO bad FROM unnest(NEW.population_species_codes) s WHERE NOT EXISTS (SELECT 1 FROM ref.species r WHERE r.stable_code = s);
      IF bad IS NOT NULL THEN
        RAISE EXCEPTION 'Inférence de seuil : essences inconnues du référentiel (%)', bad USING ERRCODE = '23503';
      END IF;
    END IF;
    -- Preuve structurée selon sa nature (pointeurs vérifiables).
    IF NEW.evidence_kind = 'FIRST_CLASS_BOUND_OF_CONVENTION'
       AND NOT EXISTS (SELECT 1 FROM ref.dbh_class_convention c WHERE c.id::text = NEW.evidence ->> 'convention_id' AND c.status = 'ACTIVE' AND c.validated_by IS NOT NULL) THEN
      RAISE EXCEPTION 'Inférence de seuil : preuve FIRST_CLASS_BOUND_OF_CONVENTION sans convention ACTIVE validée (evidence.convention_id)' USING ERRCODE = '23514';
    END IF;
    IF NEW.evidence_kind = 'FIRST_CLASS_LABEL_AS_WRITTEN'
       AND NOT EXISTS (SELECT 1 FROM ref.dbh_class c WHERE c.id::text = NEW.evidence ->> 'dbh_class_id') THEN
      RAISE EXCEPTION 'Inférence de seuil : preuve FIRST_CLASS_LABEL_AS_WRITTEN sans classe existante (evidence.dbh_class_id)' USING ERRCODE = '23514';
    END IF;
    IF NEW.evidence_kind = 'DOCUMENT_STATEMENT' AND coalesce(length(btrim(NEW.evidence ->> 'source_locator')), 0) = 0 THEN
      RAISE EXCEPTION 'Inférence de seuil : preuve DOCUMENT_STATEMENT sans localisation (evidence.source_locator)' USING ERRCODE = '23514';
    END IF;
    NEW.population_key := NEW.population_scope || '|' || coalesce((SELECT string_agg(s, ',' ORDER BY s) FROM unnest(NEW.population_species_codes) s), '')
                          || '|' || coalesce(btrim(NEW.population_compartment_code), '');
    NEW.created_at := now();
    IF current_user = 'foret_app' THEN NEW.created_by := app.current_user_id(); END IF;
    RETURN NEW;
  END IF;
  -- UPDATE : décision humaine (attente → VALIDATED / REJECTED) ou clôture (superseded_at), rien d'autre.
  IF (to_jsonb(OLD) - ARRAY['status', 'decided_by', 'decided_at', 'decision_note', 'superseded_at'])
     <> (to_jsonb(NEW) - ARRAY['status', 'decided_by', 'decided_at', 'decision_note', 'superseded_at']) THEN
    RAISE EXCEPTION 'ref.measurement_threshold_inference : contenu immuable' USING ERRCODE = '42501';
  END IF;
  IF OLD.superseded_at IS NOT NULL THEN
    RAISE EXCEPTION 'ref.measurement_threshold_inference : inférence close' USING ERRCODE = '42501';
  END IF;
  IF NEW.status IS DISTINCT FROM OLD.status THEN
    IF OLD.status <> 'INFERRED_PENDING_VALIDATION' OR NEW.status NOT IN ('VALIDATED', 'REJECTED') OR NEW.superseded_at IS NOT NULL THEN
      RAISE EXCEPTION 'ref.measurement_threshold_inference : seule une inférence en attente est validée ou rejetée' USING ERRCODE = '42501';
    END IF;
    IF current_user = 'foret_app' THEN
      IF app.current_user_id() IS NULL THEN
        RAISE EXCEPTION 'ref.measurement_threshold_inference : décision humaine sans utilisateur identifié' USING ERRCODE = '42501';
      END IF;
      NEW.decided_by := app.current_user_id();
      NEW.decided_at := now();
    END IF;
  ELSE
    IF NEW.decided_by IS DISTINCT FROM OLD.decided_by OR NEW.decided_at IS DISTINCT FROM OLD.decided_at OR NEW.decision_note IS DISTINCT FROM OLD.decision_note THEN
      RAISE EXCEPTION 'ref.measurement_threshold_inference : décision déjà prise, immuable' USING ERRCODE = '42501';
    END IF;
    IF NEW.superseded_at IS NULL THEN
      RAISE EXCEPTION 'ref.measurement_threshold_inference : aucune modification' USING ERRCODE = '42501';
    END IF;
    NEW.superseded_at := now();
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER measurement_threshold_inference_a_guard BEFORE INSERT OR UPDATE OR DELETE ON ref.measurement_threshold_inference
  FOR EACH ROW EXECUTE FUNCTION ref.guard_threshold_inference();

CREATE FUNCTION ref.guard_measurement_profile_finding() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE t jsonb;
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'ref.measurement_profile_finding : suppression interdite' USING ERRCODE = '42501';
  END IF;
  IF TG_OP = 'INSERT' THEN
    t := ref.require_inventory_term('MEASUREMENT_FINDING', NEW.finding_code, NULL, 'Constat de profil');
    IF t -> 'attributes' ->> 'level' <> 'profile' OR t -> 'attributes' ->> 'severity' <> NEW.severity THEN
      RAISE EXCEPTION 'Constat de profil : code % de niveau % ou gravité attendue % (reçue %)', NEW.finding_code, t -> 'attributes' ->> 'level',
        t -> 'attributes' ->> 'severity', NEW.severity USING ERRCODE = '23514';
    END IF;
    IF NEW.status <> 'open' THEN
      RAISE EXCEPTION 'Constat de profil : un constat est créé ouvert' USING ERRCODE = '23514';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM ref.inventory_measurement_profile p WHERE p.id = NEW.profile_id) THEN
      RAISE EXCEPTION 'Constat de profil : profil inexistant ou non visible' USING ERRCODE = '23503';
    END IF;
    NEW.created_at := now();
    IF current_user = 'foret_app' THEN NEW.created_by := app.current_user_id(); END IF;
    RETURN NEW;
  END IF;
  IF OLD.status <> 'open'
     OR (to_jsonb(OLD) - ARRAY['status', 'resolution_note', 'resolved_by', 'resolved_at']) <> (to_jsonb(NEW) - ARRAY['status', 'resolution_note', 'resolved_by', 'resolved_at']) THEN
    RAISE EXCEPTION 'ref.measurement_profile_finding : seule la clôture d''un constat ouvert est permise' USING ERRCODE = '42501';
  END IF;
  IF current_user = 'foret_app' THEN
    IF app.current_user_id() IS NULL THEN
      RAISE EXCEPTION 'ref.measurement_profile_finding : clôture sans utilisateur identifié' USING ERRCODE = '42501';
    END IF;
    NEW.resolved_by := app.current_user_id();
    NEW.resolved_at := now();
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER measurement_profile_finding_a_guard BEFORE INSERT OR UPDATE OR DELETE ON ref.measurement_profile_finding
  FOR EACH ROW EXECUTE FUNCTION ref.guard_measurement_profile_finding();

-- Constats de divergence posés par la base (jamais de correction) -----------------------------------------------------------
-- (a) à l'activation d'un profil : seuil explicite ≠ première borne d'une convention ACTIVE (validée) du schéma de la version
--     de protocole ; hauteur nominale ≠ hauteur de mesure de cette convention ;
-- (b) à la création d'une inférence : seuil explicite de même population ≠ inférence.
CREATE FUNCTION ref.raise_measurement_profile_findings() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE r record; scheme uuid;
BEGIN
  IF TG_TABLE_NAME = 'inventory_measurement_profile' THEN
    IF NOT (OLD.status = 'DRAFT' AND NEW.status = 'ACTIVE') THEN RETURN NULL; END IF;
    SELECT v.dbh_class_scheme_id INTO scheme FROM ref.inventory_protocol_version v WHERE v.id = NEW.protocol_version_id;
    FOR r IN
      SELECT c.id AS convention_id, c.code || '@' || c.version AS convention, t.id AS threshold_id, t.threshold_value, t.threshold_unit,
             (SELECT v.min_cm FROM ref.dbh_class_convention_value v JOIN ref.dbh_class k ON k.id = v.dbh_class_id
               WHERE v.convention_id = c.id ORDER BY k.sort_order LIMIT 1) AS first_min_cm
        FROM ref.dbh_class_convention c JOIN ref.measurement_profile_threshold t ON t.profile_id = NEW.id
       WHERE c.scheme_id = scheme AND c.status = 'ACTIVE' AND c.validated_by IS NOT NULL AND t.threshold_quantity = 'DIAMETER'
    LOOP
      IF r.first_min_cm IS NOT NULL AND ref.length_in_m(r.threshold_value, r.threshold_unit) IS DISTINCT FROM ref.length_in_m(r.first_min_cm, 'cm') THEN
        INSERT INTO ref.measurement_profile_finding (profile_id, finding_code, severity, message, evidence, status)
        VALUES (NEW.id, 'THRESHOLD_EXPLICIT_VS_CONVENTION_DIVERGENCE', 'warning',
                'Seuil explicite du profil différent de la première borne d''une convention de classes validée (aucune correction)',
                jsonb_build_object('threshold_id', r.threshold_id, 'threshold', r.threshold_value::text || ' ' || r.threshold_unit,
                                   'convention_id', r.convention_id, 'convention', r.convention, 'first_class_min', r.first_min_cm::text || ' cm'), 'open');
      END IF;
    END LOOP;
    IF NEW.nominal_height_status = 'DECLARED' THEN
      FOR r IN SELECT c.id AS convention_id, c.code || '@' || c.version AS convention, c.dbh_measure_height_m
                 FROM ref.dbh_class_convention c
                WHERE c.scheme_id = scheme AND c.status = 'ACTIVE' AND c.validated_by IS NOT NULL AND c.dbh_measure_height_m IS NOT NULL
      LOOP
        IF ref.length_in_m(NEW.nominal_height_value, NEW.nominal_height_unit) IS DISTINCT FROM r.dbh_measure_height_m THEN
          INSERT INTO ref.measurement_profile_finding (profile_id, finding_code, severity, message, evidence, status)
          VALUES (NEW.id, 'NOMINAL_HEIGHT_VS_CONVENTION_DIVERGENCE', 'warning',
                  'Hauteur nominale du profil différente de la hauteur de mesure d''une convention de classes validée (aucune correction)',
                  jsonb_build_object('nominal_height', NEW.nominal_height_value::text || ' ' || NEW.nominal_height_unit, 'convention_id', r.convention_id,
                                     'convention', r.convention, 'convention_height', r.dbh_measure_height_m::text || ' m'), 'open');
        END IF;
      END LOOP;
    END IF;
    RETURN NULL;
  END IF;
  -- Inférence créée.
  FOR r IN SELECT t.* FROM ref.measurement_profile_threshold t
            WHERE t.profile_id = NEW.profile_id
              AND t.population_scope || '|' || coalesce((SELECT string_agg(s, ',' ORDER BY s) FROM unnest(t.population_species_codes) s), '')
                  || '|' || coalesce(btrim(t.population_compartment_code), '') = NEW.population_key
  LOOP
    IF r.threshold_quantity IS DISTINCT FROM NEW.inferred_quantity
       OR (r.threshold_quantity = 'CLASS_LABEL' AND btrim(r.threshold_class_label) IS DISTINCT FROM btrim(NEW.inferred_class_label))
       OR (r.threshold_quantity <> 'CLASS_LABEL' AND ref.length_in_m(r.threshold_value, r.threshold_unit) IS DISTINCT FROM ref.length_in_m(NEW.inferred_value, NEW.inferred_unit))
       OR (NEW.inferred_operator <> 'UNKNOWN' AND r.operator IS DISTINCT FROM NEW.inferred_operator) THEN
      INSERT INTO ref.measurement_profile_finding (profile_id, finding_code, severity, message, evidence, status)
      VALUES (NEW.profile_id, 'THRESHOLD_EXPLICIT_VS_INFERENCE_DIVERGENCE', 'warning',
              'Seuil explicite différent du seuil inféré : le seuil explicite prévaut (INV-10), aucune correction',
              jsonb_build_object('threshold_id', r.id, 'inference_id', NEW.id,
                                 'explicit', jsonb_build_object('quantity', r.threshold_quantity, 'value', r.threshold_value::text, 'unit', r.threshold_unit,
                                                                'class_label', r.threshold_class_label, 'operator', r.operator),
                                 'inferred', jsonb_build_object('quantity', NEW.inferred_quantity, 'value', NEW.inferred_value::text, 'unit', NEW.inferred_unit,
                                                                'class_label', NEW.inferred_class_label, 'operator', NEW.inferred_operator)), 'open');
    END IF;
  END LOOP;
  RETURN NULL;
END $$;
CREATE TRIGGER inventory_measurement_profile_z_findings AFTER UPDATE ON ref.inventory_measurement_profile
  FOR EACH ROW EXECUTE FUNCTION ref.raise_measurement_profile_findings();
CREATE TRIGGER measurement_threshold_inference_z_findings AFTER INSERT ON ref.measurement_threshold_inference
  FOR EACH ROW EXECUTE FUNCTION ref.raise_measurement_profile_findings();

-- 7. Empreinte de contenu : branches existantes reproduites à l'identique, deux branches AJOUTÉES (PC-03) ------------------
CREATE OR REPLACE FUNCTION ref.content_hash(p_table text, p_id uuid, p_row jsonb) RETURNS char(64) LANGUAGE plpgsql STABLE AS $$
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
  -- D2b.1 début (branches ajoutées ; aucune branche existante n'est modifiée)
  ELSIF p_table = 'size_category_referential' THEN
    SELECT coalesce(jsonb_agg(e ORDER BY e), '[]') INTO children FROM (
      SELECT jsonb_build_object('code', category_code, 'label', label_as_written, 'order', sort_order, 'lower', lower_bound_value::text,
                                'lower_inclusivity', lower_bound_inclusivity, 'upper', upper_bound_value::text, 'upper_inclusivity', upper_bound_inclusivity,
                                'locator', source_locator) AS e
        FROM ref.size_category_definition WHERE referential_id = p_id) d;
    p_row := p_row - ARRAY['rights_status', 'commercial_use_assumed', 'rights_note'];
  ELSIF p_table = 'inventory_measurement_profile' THEN
    SELECT jsonb_build_object(
      'thresholds', (SELECT coalesce(jsonb_agg(e ORDER BY e), '[]') FROM (
         SELECT jsonb_build_object('value', threshold_value::text, 'quantity', threshold_quantity, 'unit', threshold_unit, 'class_label', threshold_class_label,
                                   'operator', operator, 'population', population_scope, 'species', to_jsonb(population_species_codes),
                                   'compartment', population_compartment_code, 'population_detail', population_detail, 'locator', source_locator, 'origin', origin) AS e
           FROM ref.measurement_profile_threshold WHERE profile_id = p_id) x),
      'instruments', (SELECT coalesce(jsonb_agg(e ORDER BY e), '[]') FROM (
         SELECT jsonb_build_object('code', instrument_code, 'other', instrument_other_text, 'purpose', purpose, 'self_correcting', slope_self_correcting,
                                   'locator', source_locator) AS e
           FROM ref.measurement_profile_instrument WHERE profile_id = p_id) x),
      'borderline_rules', (SELECT coalesce(jsonb_agg(e ORDER BY e), '[]') FROM (
         SELECT jsonb_build_object('meaning', borderline_meaning, 'rule', rule_code, 'detail', rule_detail, 'applies_to', applies_to, 'locator', source_locator) AS e
           FROM ref.measurement_profile_borderline_rule WHERE profile_id = p_id) x),
      'baf', (SELECT coalesce(jsonb_agg(e ORDER BY e), '[]') FROM (
         SELECT jsonb_build_object('value', baf_value::text, 'unit', baf_unit, 'component', applies_to_component, 'instrument', instrument_code, 'locator', source_locator) AS e
           FROM ref.measurement_profile_baf WHERE profile_id = p_id) x)) INTO children;
    p_row := p_row - ARRAY['rights_status', 'commercial_use_assumed', 'rights_note'];
    p_row := jsonb_set(p_row, '{protocol_version_id}', coalesce(to_jsonb((SELECT content_hash FROM ref.inventory_protocol_version WHERE id = (p_row ->> 'protocol_version_id')::uuid)), 'null'));
    p_row := jsonb_set(p_row, '{category_referential_id}', coalesce(to_jsonb((SELECT content_hash FROM ref.size_category_referential WHERE id = (p_row ->> 'category_referential_id')::uuid)), 'null'));
  -- D2b.1 fin
  END IF;
  p_row := p_row - ARRAY['organization_id', 'scope', 'source_ref'];
  RETURN encode(sha256(convert_to(jsonb_build_object('row', p_row, 'children', children)::text, 'UTF8')), 'hex');
END $$;

-- 8. RLS, privilèges, audit, gardes ------------------------------------------------------------------------------------------
-- Vocabulaires et méthodes : globaux, écrits par le propriétaire seulement, lus par l'application.
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['inventory_vocabulary', 'inventory_vocabulary_term', 'measurement_method_version'] LOOP
    EXECUTE format('CREATE TRIGGER %1$s_guard BEFORE INSERT OR UPDATE OR DELETE ON ref.%1$I FOR EACH ROW EXECUTE FUNCTION %2$s()', t,
                   CASE WHEN t = 'measurement_method_version' THEN 'ref.guard_measurement_method' ELSE 'ref.guard_inventory_vocabulary' END);
    EXECUTE format('ALTER TABLE ref.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE ref.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY read_all ON ref.%I FOR SELECT TO foret_app USING (true)', t);
    EXECUTE format('CREATE POLICY owner_all ON ref.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', t);
    EXECUTE format('GRANT SELECT ON ref.%I TO foret_app', t);
    EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON ref.%1$I FOR EACH ROW EXECUTE FUNCTION audit.capture()', t);
  END LOOP;
END $$;
-- La garde de méthode ne contrôle que les mises à jour et suppressions (l'insertion est réservée au propriétaire par la RLS).
DROP TRIGGER measurement_method_version_guard ON ref.measurement_method_version;
CREATE TRIGGER measurement_method_version_guard BEFORE UPDATE OR DELETE ON ref.measurement_method_version
  FOR EACH ROW EXECUTE FUNCTION ref.guard_measurement_method();

-- Inférences et constats de profil : visibles avec leur profil ; écrits par les gestionnaires de l'organisation du profil
-- (profil de plateforme : propriétaire seulement).
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['measurement_threshold_inference', 'measurement_profile_finding'] LOOP
    EXECUTE format('ALTER TABLE ref.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE ref.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY read_scope ON ref.%I FOR SELECT TO foret_app USING (EXISTS (SELECT 1 FROM ref.inventory_measurement_profile p WHERE p.id = profile_id))', t);
    EXECUTE format('CREATE POLICY write_org ON ref.%I FOR INSERT TO foret_app WITH CHECK (EXISTS (SELECT 1 FROM ref.inventory_measurement_profile p WHERE p.id = profile_id AND p.organization_id = app.current_org_id() AND app.can_manage()))', t);
    EXECUTE format('CREATE POLICY update_org ON ref.%I FOR UPDATE TO foret_app USING (EXISTS (SELECT 1 FROM ref.inventory_measurement_profile p WHERE p.id = profile_id AND p.organization_id = app.current_org_id() AND app.can_manage())) WITH CHECK (EXISTS (SELECT 1 FROM ref.inventory_measurement_profile p WHERE p.id = profile_id AND p.organization_id = app.current_org_id() AND app.can_manage()))', t);
    EXECUTE format('CREATE POLICY owner_all ON ref.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', t);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE ON ref.%I TO foret_app', t);
    EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON ref.%1$I FOR EACH ROW EXECUTE FUNCTION audit.capture()', t);
  END LOOP;
END $$;

REVOKE ALL ON FUNCTION ref.check_length_unit(text, text), ref.length_in_m(numeric, text), ref.inventory_term(text, text),
  ref.require_inventory_term(text, text, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION ref.check_length_unit(text, text), ref.length_in_m(numeric, text), ref.inventory_term(text, text),
  ref.require_inventory_term(text, text, text, text) TO foret_app;

-- 9. Chargement des vocabulaires (version 1, § 9 ; validation TECHNIQUE seulement) et des versions de méthode ----------------
CREATE TEMP TABLE d2b1_vocab (subject text, code text, title text) ON COMMIT DROP;
INSERT INTO d2b1_vocab VALUES
  ('INSTRUMENT', 'inventory_instrument', 'Instruments de mesure d''inventaire'),
  ('SLOPE_CORRECTION_METHOD', 'inventory_slope_correction_method', 'Méthodes déclarées de correction de pente'),
  ('BORDERLINE_RULE', 'inventory_borderline_rule', 'Règles d''arbres limites (trois sens distincts)'),
  ('BORDERLINE_OBSERVATION', 'inventory_borderline_observation', 'Observation d''arbre limite au détail de mesure'),
  ('THRESHOLD_POPULATION', 'inventory_threshold_population', 'Population visée par un seuil'),
  ('READING_MODE', 'inventory_reading_mode', 'Mode de lecture d''une mesure'),
  ('RIGHTS_STATUS', 'inventory_rights_status', 'Statut de droits d''un profil ou d''un référentiel'),
  ('MEASUREMENT_FINDING', 'inventory_measurement_finding', 'Types de constats de mesure');
INSERT INTO ref.inventory_vocabulary (code, version, subject, title, source_citation, decision_ref, validation_scope, content_status, lifecycle_status, notes)
SELECT code, '1', subject, title, 'Spécification 5D-D2b.1, § 9 (codes proposés, attestations du cahier D2b.0)',
       'Autorisation d''implémentation 5D-D2b.1 (François, 2026-10-11) : vocabulaires validés techniquement, sans validation scientifique ni juridique',
       'TECHNICAL_ONLY', 'CODES_LOADING', 'ACTIVE', NULL
  FROM d2b1_vocab;

CREATE TEMP TABLE d2b1_term (subject text, code text, label text, ord integer, term_status text, attributes jsonb) ON COMMIT DROP;
INSERT INTO d2b1_term VALUES
  -- § 9.6 instruments (purposes = usages admis ; self_correcting = information déclarative, à préciser au profil)
  ('INSTRUMENT', 'CALIPER', 'Compas forestier gradué', 1, 'ACTIVE', '{"purposes": ["DIAMETER"], "self_correcting": "NOT_APPLICABLE"}'),
  ('INSTRUMENT', 'CALIPER_CLASS_GRADUATED', 'Compas compensé (gradué en classes)', 2, 'ACTIVE', '{"purposes": ["DIAMETER"], "self_correcting": "NOT_APPLICABLE"}'),
  ('INSTRUMENT', 'DIAMETER_TAPE', 'Ruban gradué en diamètre', 3, 'ACTIVE', '{"purposes": ["DIAMETER"], "self_correcting": "NOT_APPLICABLE"}'),
  ('INSTRUMENT', 'CIRCUMFERENCE_TAPE', 'Mètre ruban (circonférence)', 4, 'ACTIVE', '{"purposes": ["CIRCUMFERENCE"], "self_correcting": "NOT_APPLICABLE"}'),
  ('INSTRUMENT', 'MIRROR_RELASCOPE', 'Relascope à miroirs', 5, 'ACTIVE', '{"purposes": ["ANGLE_COUNT"], "self_correcting": "YES"}'),
  ('INSTRUMENT', 'PRISM', 'Prisme relascopique', 6, 'ACTIVE', '{"purposes": ["ANGLE_COUNT"], "self_correcting": "NO"}'),
  ('INSTRUMENT', 'RELASCOPE_CHAIN_GAUGE', 'Chaînette ou jauge relascopique', 7, 'ACTIVE', '{"purposes": ["ANGLE_COUNT"], "self_correcting": "NO"}'),
  ('INSTRUMENT', 'STICK_OR_THUMB_GAUGE', 'Bâton à plaquette ou pouce', 8, 'ACTIVE', '{"purposes": ["ANGLE_COUNT"], "self_correcting": "NO"}'),
  ('INSTRUMENT', 'RANGEFINDER', 'Télémètre', 9, 'ACTIVE', '{"purposes": ["DISTANCE"], "self_correcting": "MODEL_DEPENDENT"}'),
  ('INSTRUMENT', 'ULTRASONIC_DISTANCE_HYPSOMETER', 'Dendromètre ou hypsomètre à ultrasons', 10, 'ACTIVE', '{"purposes": ["DISTANCE", "HEIGHT"], "self_correcting": "TO_DECLARE"}'),
  ('INSTRUMENT', 'DISTANCE_TAPE', 'Ruban de distance', 11, 'ACTIVE', '{"purposes": ["DISTANCE"], "self_correcting": "NO"}'),
  ('INSTRUMENT', 'CLINOMETER', 'Clinomètre', 12, 'ACTIVE', '{"purposes": ["SLOPE"], "self_correcting": "NOT_APPLICABLE"}'),
  ('INSTRUMENT', 'OTHER', 'Autre instrument (texte obligatoire)', 13, 'ACTIVE', '{"purposes": ["DIAMETER", "CIRCUMFERENCE", "DISTANCE", "SLOPE", "ANGLE_COUNT", "HEIGHT"], "self_correcting": "TO_DECLARE"}'),
  ('INSTRUMENT', 'UNKNOWN', 'Instrument non documenté', 14, 'ACTIVE', '{"purposes": ["DIAMETER", "CIRCUMFERENCE", "DISTANCE", "SLOPE", "ANGLE_COUNT", "HEIGHT"], "self_correcting": "UNKNOWN", "historical_only_in_documented_profile": true}'),
  -- § 9.7 méthodes de pente (legacy_slope_correction = valeur correspondante de la colonne existante, 0010)
  ('SLOPE_CORRECTION_METHOD', 'HORIZONTAL_DISTANCE_MEASURED', 'Distance horizontale mesurée', 1, 'ACTIVE', '{"legacy_slope_correction": "horizontal_distances_measured"}'),
  ('SLOPE_CORRECTION_METHOD', 'RADIUS_ON_SLOPE_SQRT_COS', 'Rayon matérialisé sur la pente (r/√cos α)', 2, 'ACTIVE', '{}'),
  ('SLOPE_CORRECTION_METHOD', 'LIMIT_DISTANCE_PER_TREE_COS', 'Distance limite par arbre (r/cos β)', 3, 'ACTIVE', '{}'),
  ('SLOPE_CORRECTION_METHOD', 'RELASCOPE_SELF_CORRECTING', 'Relascope autocorrecteur', 4, 'ACTIVE', '{}'),
  ('SLOPE_CORRECTION_METHOD', 'NON_SELF_CORRECTING_G_COS', 'Instrument non autocorrecteur : G/cos α', 5, 'ACTIVE', '{}'),
  ('SLOPE_CORRECTION_METHOD', 'NON_SELF_CORRECTING_PRISM_ROTATION', 'Prisme pivoté parallèlement à la pente', 6, 'ACTIVE', '{}'),
  ('SLOPE_CORRECTION_METHOD', 'NON_SELF_CORRECTING_OTHER', 'Autre correction propre à l''instrument (texte obligatoire)', 7, 'ACTIVE', '{}'),
  ('SLOPE_CORRECTION_METHOD', 'NONE', 'Aucune correction déclarée', 8, 'ACTIVE', '{"legacy_slope_correction": "none"}'),
  ('SLOPE_CORRECTION_METHOD', 'UNKNOWN', 'Méthode inconnue', 9, 'ACTIVE', '{"legacy_slope_correction": "unknown"}'),
  ('SLOPE_CORRECTION_METHOD', 'PROJECTED_AREA_COSINE', 'Surface projetée (logique existante du dépôt)', 10, 'EXISTING_REPOSITORY_LOGIC', '{"legacy_slope_correction": "projected_area_cosine"}'),
  ('SLOPE_CORRECTION_METHOD', 'HISTORICAL_EXCEL_RADIUS_PLUS_SLOPE_PCT', 'Formule historique du classeur (identification seulement)', 11, 'HISTORICAL', '{"legacy_slope_correction": "excel_radius_plus_slope_pct"}'),
  -- § 9.8 règles d'arbres limites (meanings = sens pour lesquels la règle est admise)
  ('BORDERLINE_RULE', 'COUNT_HALF', 'Arbre tangent compté pour moitié', 1, 'ACTIVE', '{"meanings": ["RELASCOPE_TANGENT"]}'),
  ('BORDERLINE_RULE', 'VERIFY_BY_DISTANCE', 'Arbre douteux vérifié par la distance', 2, 'ACTIVE', '{"meanings": ["RELASCOPE_TANGENT"]}'),
  ('BORDERLINE_RULE', 'FLAGGED_AND_MEASURED', 'Arbre limite signalé et mesuré', 3, 'ACTIVE', '{"meanings": ["PROTOCOL_LIMIT_TREE"]}'),
  ('BORDERLINE_RULE', 'FLAGGED_EXCLUDED_FROM_VOLUME_AND_INCREMENT', 'Arbre limite exclu des calculs de volume et d''accroissement', 4, 'ACTIVE', '{"meanings": ["PROTOCOL_LIMIT_TREE"]}'),
  ('BORDERLINE_RULE', 'INCLUDED_AT_EQUALITY', 'Inclus si la distance est égale au rayon', 5, 'ACTIVE', '{"meanings": ["FIXED_RADIUS_BOUNDARY"]}'),
  ('BORDERLINE_RULE', 'EXCLUDED_AT_EQUALITY', 'Exclu si la distance est égale au rayon', 6, 'ACTIVE', '{"meanings": ["FIXED_RADIUS_BOUNDARY"]}'),
  ('BORDERLINE_RULE', 'OTHER', 'Autre règle (texte obligatoire)', 7, 'ACTIVE', '{"meanings": ["RELASCOPE_TANGENT", "PROTOCOL_LIMIT_TREE"]}'),
  ('BORDERLINE_RULE', 'UNKNOWN', 'Règle non déclarée (historique seulement)', 8, 'ACTIVE', '{"meanings": ["RELASCOPE_TANGENT", "PROTOCOL_LIMIT_TREE", "FIXED_RADIUS_BOUNDARY"], "historical_only_in_documented_profile": true}'),
  -- § 9.9 observation d'arbre limite (+ FIXED_RADIUS_BOUNDARY, autorisation du 2026-10-11)
  ('BORDERLINE_OBSERVATION', 'NONE', 'Arbre non signalé comme limite', 1, 'ACTIVE', '{}'),
  ('BORDERLINE_OBSERVATION', 'RELASCOPE_TANGENT', 'Arbre noté tangent ou douteux au relascope', 2, 'ACTIVE', '{}'),
  ('BORDERLINE_OBSERVATION', 'PROTOCOL_LIMIT_TREE', 'Arbre noté « arbre limite » au sens du protocole', 3, 'ACTIVE', '{}'),
  ('BORDERLINE_OBSERVATION', 'FIXED_RADIUS_BOUNDARY', 'Arbre noté à la limite du rayon de la placette', 4, 'ACTIVE', '{}'),
  ('BORDERLINE_OBSERVATION', 'NOT_RECORDED', 'Information absente de la fiche', 5, 'ACTIVE', '{}'),
  -- § 9.14 population (PC-22 : déterminable ; OTHER ne donne jamais de résultat de seuil valide)
  ('THRESHOLD_POPULATION', 'ALL_STEMS', 'Toutes les tiges', 1, 'ACTIVE', '{"determinable": true}'),
  ('THRESHOLD_POPULATION', 'LIVE_STEMS', 'Tiges vivantes', 2, 'ACTIVE', '{"determinable": true, "requires": "stem_state"}'),
  ('THRESHOLD_POPULATION', 'DEAD_STANDING_STEMS', 'Tiges mortes sur pied', 3, 'ACTIVE', '{"determinable": true, "requires": "stem_state"}'),
  ('THRESHOLD_POPULATION', 'SPECIES_LIST', 'Liste structurée d''essences', 4, 'ACTIVE', '{"determinable": true, "requires": "species_code"}'),
  ('THRESHOLD_POPULATION', 'PLOT_COMPARTMENT', 'Compartiment identifiable de la placette', 5, 'ACTIVE', '{"determinable": true, "requires": "tree_compartment"}'),
  ('THRESHOLD_POPULATION', 'OTHER', 'Autre population (texte obligatoire, non déterminable)', 6, 'ACTIVE', '{"determinable": false}'),
  -- § 9.15 mode de lecture
  ('READING_MODE', 'SINGLE', 'Lecture unique', 1, 'ACTIVE', '{}'),
  ('READING_MODE', 'TWO_PERPENDICULAR', 'Deux diamètres perpendiculaires', 2, 'ACTIVE', '{}'),
  ('READING_MODE', 'OTHER', 'Autre mode (texte obligatoire)', 3, 'ACTIVE', '{}'),
  ('READING_MODE', 'UNKNOWN', 'Mode non documenté', 4, 'ACTIVE', '{}'),
  -- § 9.13 droits (allows_loaded_content : PC-15)
  ('RIGHTS_STATUS', 'RIGHTS_COMPATIBLE', 'Réutilisation commerciale établie et documentée', 1, 'ACTIVE', '{"allows_loaded_content": true}'),
  ('RIGHTS_STATUS', 'CREATED_FOR_APPLICATION', 'Créé et validé pour l''application', 2, 'ACTIVE', '{"allows_loaded_content": true}'),
  ('RIGHTS_STATUS', 'NON_COMMERCIAL_ONLY', 'Reproduction non commerciale seulement', 3, 'ACTIVE', '{"allows_loaded_content": false}'),
  ('RIGHTS_STATUS', 'RIGHTS_UNKNOWN', 'Droits non établis', 4, 'ACTIVE', '{"allows_loaded_content": false}'),
  ('RIGHTS_STATUS', 'NOT_APPLICABLE_FACTUAL_ONLY', 'Métadonnées seules, aucune reproduction', 5, 'ACTIVE', '{"allows_loaded_content": false}'),
  -- § 9.11 constats (level, severity proposée)
  ('MEASUREMENT_FINDING', 'THRESHOLD_EXPLICIT_VS_CONVENTION_DIVERGENCE', 'Seuil explicite différent de la première borne d''une convention', 1, 'ACTIVE', '{"level": "profile", "severity": "warning"}'),
  ('MEASUREMENT_FINDING', 'THRESHOLD_EXPLICIT_VS_INFERENCE_DIVERGENCE', 'Seuil explicite différent du seuil inféré', 2, 'ACTIVE', '{"level": "profile", "severity": "warning"}'),
  ('MEASUREMENT_FINDING', 'NOMINAL_HEIGHT_VS_CONVENTION_DIVERGENCE', 'Hauteur nominale différente de celle d''une convention', 3, 'ACTIVE', '{"level": "profile", "severity": "warning"}'),
  ('MEASUREMENT_FINDING', 'INSTRUMENT_PLANNED_VS_USED_DIVERGENCE', 'Instrument utilisé absent des instruments prévus', 4, 'ACTIVE', '{"level": "observation", "severity": "info"}'),
  ('MEASUREMENT_FINDING', 'MEASURED_QUANTITY_VS_PROTOCOL_DIVERGENCE', 'Grandeur mesurée différente de celle du profil', 5, 'ACTIVE', '{"level": "observation", "severity": "warning"}'),
  ('MEASUREMENT_FINDING', 'MEASUREMENT_HEIGHT_DIFFERS_FROM_NOMINAL', 'Hauteur de mesure réelle différente de la hauteur nominale', 6, 'ACTIVE', '{"level": "observation", "severity": "info"}'),
  ('MEASUREMENT_FINDING', 'MEASURED_BELOW_DECLARED_THRESHOLD', 'Arbre mesuré sous le seuil déclaré (conservé)', 7, 'ACTIVE', '{"level": "observation", "severity": "info"}'),
  ('MEASUREMENT_FINDING', 'RAW_VALUE_INCONSISTENT_WITH_TREE_MEASUREMENT', 'Valeur brute incohérente avec la mesure d''arbre', 8, 'ACTIVE', '{"level": "observation", "severity": "blocking"}');
INSERT INTO ref.inventory_vocabulary_term (vocabulary_id, code, label, sort_order, requires_text, term_status, attributes)
SELECT v.id, t.code, t.label, t.ord, (t.code = 'OTHER' OR t.code LIKE '%_OTHER'), t.term_status, t.attributes
  FROM d2b1_term t JOIN ref.inventory_vocabulary v ON v.subject = t.subject AND v.version = '1';
UPDATE ref.inventory_vocabulary SET content_status = 'CODES_LOADED' WHERE version = '1' AND code IN (SELECT code FROM d2b1_vocab);

INSERT INTO ref.measurement_method_version (method_code, method_version, kind, title, specification, assumptions, content_status, lifecycle_status,
                                            source_citation, rights_basis, license, notes) VALUES
  ('circumference_to_diameter_pi', '1', 'CONVERSION', 'Diamètre déduit d''une circonférence : d = c / π',
   '{"formula": "d = c / pi", "pi": "MATHEMATICAL_PI_FLOAT64", "approximation_3_14": "FORBIDDEN", "output_unit": "SAME_AS_INPUT", "storage_rounding": "NONE", "input": "CIRCUMFERENCE_SINGLE_READING"}',
   ARRAY['Section du tronc supposée circulaire (d = c / π).', 'La conversion ne supprime pas le biais de forme d''une section non circulaire.'],
   'SPECIFICATION_LOADED', 'ACTIVE',
   'Décision S2 (François) ; relation d = c/π attestée (CRPF, π arrondi par vulgarisation, non repris) ; limite de forme (Rondeux 2021)',
   'Relation mathématique (fait) ; aucune reproduction de texte ni de tableau', 'NOT_APPLICABLE', NULL),
  ('reading_arithmetic_mean', '1', 'READING_AGGREGATION', 'Moyenne arithmétique de deux diamètres perpendiculaires',
   '{"formula": "(r1 + r2) / 2", "applies_to": "TWO_PERPENDICULAR", "arithmetic": "EXACT_DECIMAL", "unit_alignment": "EXACT_DECIMAL_FACTORS"}',
   ARRAY['Les deux lectures sont des diamètres pris à la même hauteur.'],
   'SPECIFICATION_LOADED', 'ACTIVE', 'Pratique de lecture de deux diamètres perpendiculaires (spécification D2b.1, § 9.15)',
   'Opération arithmétique (fait)', 'NOT_APPLICABLE', NULL),
  ('threshold_test', '1', 'THRESHOLD_TEST', 'Test de seuil de la valeur relevée (opérateur déclaré, population déterminable)',
   '{"compared_value": "RECORDED_VALUE", "operators": ["GTE", "GT"], "explicit_threshold_prevails": true, "inference": "VALIDATED_ONLY", "class_reading": "NON_EVALUABLE", "rounding_unknown": "NON_EVALUABLE_WITHIN_ONE_RESOLUTION", "tie_rule_unspecified": "NON_EVALUABLE_AT_MID_STEP"}',
   ARRAY['Le seuil s''applique à la valeur relevée selon le protocole ; aucune valeur n''est arrondie par le calcul.'],
   'SPECIFICATION_LOADED', 'ACTIVE', 'Spécification 5D-D2b.1, § 9.3, § 11.3 (S5) ; PC-22, PC-23',
   'Règle de comparaison (fait)', 'NOT_APPLICABLE', NULL),
  ('size_category_assignment', '1', 'CATEGORY_ASSIGNMENT', 'Classement dans un référentiel de catégories sourcé (inclusivité par borne)',
   '{"compared_value": "RECORDED_VALUE", "bounds": "PER_BOUND_INCLUSIVITY", "unknown_inclusivity": "NON_EVALUABLE_AT_BOUND", "shared_inclusive_bound": "NON_EVALUABLE", "uncovered": "NON_EVALUABLE", "reference_height_unknown": "NON_EVALUABLE", "converted_value": "ONLY_IF_CONVERTED_VALUE_ALLOWED"}',
   ARRAY['La catégorie est un résultat calculé, jamais une donnée de terrain.'],
   'SPECIFICATION_LOADED', 'ACTIVE', 'Spécification 5D-D2b.1, § 5.5, § 9.5, § 11.3 (S7, S8) ; PC-12, PC-13, PC-21',
   'Règle de classement (fait) ; aucun référentiel chargé', 'NOT_APPLICABLE', NULL);

RESET ROLE;
