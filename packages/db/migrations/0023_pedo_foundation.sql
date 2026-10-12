-- Étape 5D-C2a — socle des normalisations, méthodes et interprétations pédologiques (non spatial).
-- Conception : docs/step-5/5D_C2_PEDOLOGICAL_NORMALIZATION_CONCEPTION.md (+ arbitrages utilisateur du 2026-10-07) ;
-- implémentation : docs/step-5/5D_C2A_PEDO_FOUNDATION_IMPLEMENTATION.md.
-- Principes :
--   * RAW ≠ NORMALIZED ≠ CALCULATED ≠ INTERPRETED ≠ DIAGNOSED. C1 (0022 / 0022s, gelées) est en LECTURE SEULE :
--     aucune table C1 n'est modifiée, aucune clé de C1 vers C2, aucune colonne C1 écrite par C2 ;
--   * tout dérivé cite une méthode versionnée, adoptée par l'organisation (décision humaine tracée), et la source C1
--     exacte (enregistrement + lignée) ; la valeur source normalisée est copiée par la base (jamais fournie par le client) ;
--   * entrée requise absente ou méthode non chargée → NON_EVALUABLE avec critères manquants, jamais une valeur par défaut ;
--   * méthodes et référentiels scientifiques réels : MÉTADONNÉES SEULEMENT tant que spécification exacte et droits ne sont
--     pas établis (RP 2008, triangle AISNE_JAMAGNE_15, Bruand 2004, typologie humus) ;
--   * aucun diagnostic stationnel, aucune recommandation d'essence, aucun score ;
--   * noms préfixés pedo_ (compatibles avec les gardes de nommage figées de C1 / D2a).
SET ROLE foret_owner;

-- Référentiels (vocabulaires) : globaux, écrits par le propriétaire, lus par tous ------------------------------------
CREATE TABLE ref.pedo_vocabulary (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code                   text NOT NULL CHECK (code ~ '^[a-z][a-z0-9_.-]*$'),
  version                text NOT NULL CHECK (length(btrim(version)) > 0),
  subject                text NOT NULL CHECK (subject IN ('PEDOLOGICAL_REFERENCE', 'HORIZON', 'TEXTURE_TRIANGLE', 'STRUCTURE', 'HUMUS_FORM', 'HUMUS_SIMPLIFIED',
                                                          'HYDROMORPHY_PEDOLOGICAL', 'WETLAND_REGULATORY', 'DRAINAGE', 'TOPOGRAPHY', 'GEOMORPHOLOGY', 'LIGHT',
                                                          'CARBONATE_REACTION', 'PARENT_MATERIAL', 'COMPACTION')),
  project_role           text NOT NULL CHECK (project_role IN ('PRIMARY_PROJECT_REFERENCE', 'SECONDARY_CROSSWALK_REFERENCE', 'ALTERNATIVE_REFERENCE_VARIANT',
                                                               'CANDIDATE', 'LEGACY_REFERENCE', 'TEST_ONLY')),
  decision_ref           text,
  title                  text NOT NULL,
  source_citation        text NOT NULL,
  source_year            integer,
  content_status         text NOT NULL CHECK (content_status IN ('METADATA_ONLY', 'CODES_LOADED')),
  lifecycle_status       text NOT NULL CHECK (lifecycle_status IN ('CANDIDATE', 'REVIEWED', 'APPROVED_FOR_PROJECT', 'DEPRECATED', 'REPLACED', 'UNKNOWN')),
  replaced_by_id         uuid REFERENCES ref.pedo_vocabulary(id),
  rights_basis           text NOT NULL,
  license                text NOT NULL,
  distribution_status    text NOT NULL,
  corroboration_status   text NOT NULL,
  source_status          text NOT NULL,
  notes                  text,
  UNIQUE (code, version),
  CONSTRAINT pedo_vocabulary_replaced CHECK ((lifecycle_status = 'REPLACED') = (replaced_by_id IS NOT NULL))
);
COMMENT ON TABLE ref.pedo_vocabulary IS 'Référentiel versionné (pédologique, horizons, triangle, humus, hydromorphie, topographie…). METADATA_ONLY : aucun code chargé (droits ou spécification non établis). Jamais de définitions reproduites.';

CREATE TABLE ref.pedo_vocabulary_term (
  vocabulary_id  uuid NOT NULL REFERENCES ref.pedo_vocabulary(id),
  code           text NOT NULL CHECK (length(btrim(code)) > 0),
  label          text NOT NULL,
  parent_code    text,
  sort_order     integer,
  PRIMARY KEY (vocabulary_id, code)
);
COMMENT ON TABLE ref.pedo_vocabulary_term IS 'Codes et libellés courts d''un référentiel (jamais de définitions ni de clés reproduites).';

-- Méthodes versionnées (identité + version fusionnées) ----------------------------------------------------------------
CREATE TABLE ref.pedo_method_version (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  method_code            text NOT NULL CHECK (method_code ~ '^[a-z][a-z0-9_.-]*$'),
  method_version         text NOT NULL CHECK (length(btrim(method_version)) > 0),
  kind                   text NOT NULL CHECK (kind IN ('NORMALIZATION', 'CALCULATION', 'INTERPRETATION')),
  project_role           text NOT NULL CHECK (project_role IN ('PRIMARY_PROJECT_METHOD', 'METHOD_VARIANT', 'REFERENCE_METHOD_CANDIDATE', 'LEGACY_FORESTRY_REFERENCE',
                                                               'FUTURE_METHOD_CANDIDATE', 'CANDIDATE', 'TECHNICAL_CONVERSION', 'TEST_ONLY')),
  decision_ref           text,
  title                  text NOT NULL,
  source_citation        text NOT NULL,
  source_year            integer,
  produces               text[] NOT NULL CHECK (cardinality(produces) > 0),
  specification          jsonb NOT NULL DEFAULT '{}'::jsonb,
  content_status         text NOT NULL CHECK (content_status IN ('METADATA_ONLY', 'SPECIFICATION_LOADED')),
  lifecycle_status       text NOT NULL CHECK (lifecycle_status IN ('CANDIDATE', 'REVIEWED', 'APPROVED_FOR_PROJECT', 'DEPRECATED', 'REPLACED', 'UNKNOWN')),
  replaced_by_id         uuid REFERENCES ref.pedo_method_version(id),
  territory_domain       text,
  rights_basis           text NOT NULL,
  license                text NOT NULL,
  distribution_status    text NOT NULL,
  corroboration_status   text NOT NULL,
  source_status          text NOT NULL,
  notes                  text,
  UNIQUE (method_code, method_version),
  CONSTRAINT pedo_method_replaced CHECK ((lifecycle_status = 'REPLACED') = (replaced_by_id IS NOT NULL)),
  CONSTRAINT pedo_method_spec_object CHECK (jsonb_typeof(specification) = 'object')
);
COMMENT ON TABLE ref.pedo_method_version IS 'Méthode versionnée (normalisation, calcul, interprétation). METADATA_ONLY : non exécutable (spécification ou droits non établis) ; seuls des résultats NON_EVALUABLE peuvent la citer.';
COMMENT ON COLUMN ref.pedo_method_version.produces IS 'Quantités (calcul), attributs (normalisation) ou sujets (interprétation) que la méthode peut produire.';

-- Référentiels et méthodes : ajout et cycle de vie seulement (aucune réécriture de contenu, aucune suppression).
CREATE FUNCTION ref.guard_pedo_reference() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'ref.% : suppression interdite (historique des méthodes et référentiels)', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  IF TG_TABLE_NAME = 'pedo_vocabulary_term' THEN
    RAISE EXCEPTION 'ref.pedo_vocabulary_term : code immuable (nouvelle version du référentiel)' USING ERRCODE = '42501';
  END IF;
  IF (to_jsonb(OLD) - 'lifecycle_status' - 'replaced_by_id' - 'notes') <> (to_jsonb(NEW) - 'lifecycle_status' - 'replaced_by_id' - 'notes') THEN
    RAISE EXCEPTION 'ref.% : contenu immuable ; seul le cycle de vie (statut, remplacement) évolue — créer une nouvelle version', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;

-- Adoption d'une méthode par une organisation (décision humaine tracée) ----------------------------------------------
CREATE TABLE core.pedo_method_adoption (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lineage_id         uuid NOT NULL,
  organization_id    uuid NOT NULL REFERENCES core.organization(id),
  method_version_id  uuid NOT NULL REFERENCES ref.pedo_method_version(id),
  adoption_status    text NOT NULL CHECK (adoption_status IN ('ADOPTED', 'WITHDRAWN')),
  decision_ref       text,
  reason             text NOT NULL CHECK (length(btrim(reason)) > 0),
  decided_by         uuid REFERENCES core.app_user(id),
  decided_at         timestamptz,
  recorded_at        timestamptz NOT NULL DEFAULT now(),
  recorded_by        uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id      uuid UNIQUE REFERENCES core.pedo_method_adoption(id),
  supersede_reason   text,
  superseded_at      timestamptz,
  CONSTRAINT pedo_adoption_decided CHECK (decided_by IS NOT NULL AND decided_at IS NOT NULL),
  CONSTRAINT pedo_adoption_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT pedo_adoption_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE UNIQUE INDEX pedo_method_adoption_active_uq ON core.pedo_method_adoption (organization_id, method_version_id) WHERE superseded_at IS NULL;
COMMENT ON TABLE core.pedo_method_adoption IS 'Adoption (ou retrait) d''une version de méthode par une organisation : décideur et date posés par la base pour l''application.';

-- Déclaration de protocole granulométrique (définition des fractions d'une analyse) ------------------------------------
CREATE TABLE core.pedo_granulometry_protocol (
  id                           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lineage_id                   uuid NOT NULL,
  organization_id              uuid NOT NULL,
  property_id                  uuid NOT NULL,
  soil_observation_id          uuid NOT NULL,
  source_lineage_id            uuid NOT NULL,
  sample_ref_as_written        text,
  clay_upper_um                numeric(8, 3) NOT NULL CHECK (clay_upper_um > 0),
  silt_upper_um                numeric(8, 3) NOT NULL,
  sand_upper_um                numeric(8, 3) NOT NULL,
  fraction_basis               text NOT NULL CHECK (fraction_basis IN ('FINE_EARTH_LT_2MM', 'OTHER')),
  analysis_method_as_written   text NOT NULL CHECK (length(btrim(analysis_method_as_written)) > 0),
  protocol_ref                 text NOT NULL CHECK (length(btrim(protocol_ref)) > 0),
  protocol_version             text NOT NULL CHECK (length(btrim(protocol_version)) > 0),
  pretreatment_as_written      text,
  laboratory_as_written        text,
  confidence                   text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  recorded_at                  timestamptz NOT NULL DEFAULT now(),
  recorded_by                  uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id                uuid UNIQUE REFERENCES core.pedo_granulometry_protocol(id),
  supersede_reason             text,
  superseded_at                timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (soil_observation_id, property_id) REFERENCES core.soil_observation (id, property_id),
  UNIQUE (id, property_id),
  CONSTRAINT pedo_granulometry_fractions CHECK (clay_upper_um < silt_upper_um AND silt_upper_um < sand_upper_um),
  CONSTRAINT pedo_granulometry_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT pedo_granulometry_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
COMMENT ON TABLE core.pedo_granulometry_protocol IS 'Définition des fractions (limites en µm), méthode et protocole d''une analyse granulométrique. Sans elle, aucune classe de texture calculée.';

-- Normalisation : valeur source C1 (copiée par la base) → code d'un référentiel versionné -----------------------------
CREATE TABLE core.pedo_normalization (
  id                       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lineage_id               uuid NOT NULL,
  organization_id          uuid NOT NULL,
  property_id              uuid NOT NULL,
  source_entity            text NOT NULL CHECK (source_entity IN ('soil_observation', 'soil_horizon', 'site_topography_observation', 'site_geomorphology_observation')),
  source_record_id         uuid NOT NULL,
  source_lineage_id        uuid NOT NULL,
  attribute                text NOT NULL CHECK (attribute IN ('HORIZON_CODE', 'TEXTURE_FIELD', 'STRUCTURE', 'HUMUS_FORM', 'HUMUS_SIMPLIFIED', 'SLOPE_POSITION',
                                                              'TOPOGRAPHIC_POSITION', 'LONGITUDINAL_PROFILE', 'CONTOUR_POSITION', 'LIGHT_AT_GROUND',
                                                              'GEOMORPHOLOGY_FORM', 'CARBONATE_REACTION')),
  source_value_as_written  text,
  method_version_id        uuid NOT NULL REFERENCES ref.pedo_method_version(id),
  basis                    text NOT NULL CHECK (basis IN ('HUMAN_ASSIGNMENT', 'RULE_TABLE')),
  vocabulary_id            uuid REFERENCES ref.pedo_vocabulary(id),
  term_code                text,
  result_status            text NOT NULL CHECK (result_status IN ('NORMALIZED', 'NON_EVALUABLE')),
  reason_code              text,
  missing_criteria         text[] NOT NULL DEFAULT '{}',
  confidence               text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW', 'UNKNOWN')),
  decided_by               uuid REFERENCES core.app_user(id),
  decided_at               timestamptz,
  notes_raw                text,
  recorded_at              timestamptz NOT NULL DEFAULT now(),
  recorded_by              uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id            uuid UNIQUE REFERENCES core.pedo_normalization(id),
  supersede_reason         text,
  superseded_at            timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (vocabulary_id, term_code) REFERENCES ref.pedo_vocabulary_term (vocabulary_id, code),
  CONSTRAINT pedo_normalization_result CHECK (CASE result_status
      WHEN 'NORMALIZED' THEN vocabulary_id IS NOT NULL AND term_code IS NOT NULL AND reason_code IS NULL
      ELSE term_code IS NULL AND coalesce(length(btrim(reason_code)), 0) > 0 END),
  CONSTRAINT pedo_normalization_human CHECK ((basis = 'HUMAN_ASSIGNMENT') = (decided_by IS NOT NULL AND decided_at IS NOT NULL)),
  CONSTRAINT pedo_normalization_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT pedo_normalization_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX pedo_normalization_source_idx ON core.pedo_normalization (source_entity, source_record_id);
COMMENT ON COLUMN core.pedo_normalization.source_value_as_written IS 'Copie figée, posée par la base, de la valeur C1 telle qu''écrite au moment de la normalisation (jamais fournie par le client).';

-- Calculs : exécution (méthode, moteur, paramètres) et valeurs (COMPUTED / PARTIAL_RESULT / NON_EVALUABLE) ---------------
CREATE TABLE core.pedo_calculation_run (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id    uuid NOT NULL,
  property_id        uuid NOT NULL,
  method_version_id  uuid NOT NULL REFERENCES ref.pedo_method_version(id),
  engine_name        text NOT NULL CHECK (length(btrim(engine_name)) > 0),
  engine_version     text NOT NULL CHECK (length(btrim(engine_version)) > 0),
  parameters         jsonb NOT NULL DEFAULT '{}'::jsonb,
  run_at             timestamptz NOT NULL DEFAULT now(),
  recorded_at        timestamptz NOT NULL DEFAULT now(),
  recorded_by        uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  UNIQUE (id, property_id)
);

CREATE TABLE core.pedo_calculated_value (
  id                           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lineage_id                   uuid NOT NULL,
  organization_id              uuid NOT NULL,
  property_id                  uuid NOT NULL,
  calculation_run_id           uuid NOT NULL,
  quantity                     text NOT NULL CHECK (quantity IN ('TEXTURE_CLASS_FROM_GRANULOMETRY', 'SLOPE_DEGREE', 'SLOPE_PERCENT', 'FINE_EARTH_FRACTION',
                                                                  'RU_HORIZON', 'RU_PROFILE')),
  source_entity                text NOT NULL CHECK (source_entity IN ('soil_observation', 'soil_horizon', 'site_topography_observation')),
  source_record_id             uuid NOT NULL,
  source_lineage_id            uuid NOT NULL,
  value_status                 text NOT NULL CHECK (value_status IN ('COMPUTED', 'PARTIAL_RESULT', 'NON_EVALUABLE')),
  value_numeric                numeric(14, 4),
  unit_code                    text REFERENCES ref.unit(code),
  vocabulary_id                uuid REFERENCES ref.pedo_vocabulary(id),
  value_code                   text,
  uncertainty_low              numeric(14, 4),
  uncertainty_high             numeric(14, 4),
  reason_code                  text,
  missing_criteria             text[] NOT NULL DEFAULT '{}',
  inputs_snapshot              jsonb NOT NULL,
  inputs_hash                  text,
  intermediates                jsonb NOT NULL DEFAULT '{}'::jsonb,
  assumptions                  text[] NOT NULL DEFAULT '{}',
  input_measurement_ids        uuid[] NOT NULL DEFAULT '{}',
  granulometry_protocol_id     uuid,
  texture_source               text NOT NULL DEFAULT 'NOT_USED' CHECK (texture_source IN ('FIELD_NORMALIZED', 'GRANULOMETRY_CALCULATED', 'NOT_USED')),
  bulk_density_nature          text NOT NULL DEFAULT 'NOT_USED' CHECK (bulk_density_nature IN ('MEASURED_BULK_DENSITY', 'REFERENCE_BULK_DENSITY', 'ESTIMATED_BULK_DENSITY', 'NOT_USED')),
  coarse_fragments_basis_used  text NOT NULL DEFAULT 'NOT_USED' CHECK (coarse_fragments_basis_used IN ('VOLUME', 'MASS', 'VISUAL_AREA', 'NOT_AVAILABLE', 'NOT_USED')),
  depth_top_cm                 numeric(8, 2),
  depth_bottom_cm              numeric(8, 2),
  recorded_at                  timestamptz NOT NULL DEFAULT now(),
  recorded_by                  uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id                uuid UNIQUE REFERENCES core.pedo_calculated_value(id),
  supersede_reason             text,
  superseded_at                timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (calculation_run_id, property_id) REFERENCES core.pedo_calculation_run (id, property_id),
  FOREIGN KEY (granulometry_protocol_id, property_id) REFERENCES core.pedo_granulometry_protocol (id, property_id),
  FOREIGN KEY (vocabulary_id, value_code) REFERENCES ref.pedo_vocabulary_term (vocabulary_id, code),
  CONSTRAINT pedo_calc_value CHECK (CASE value_status
      WHEN 'NON_EVALUABLE' THEN value_numeric IS NULL AND value_code IS NULL AND (coalesce(length(btrim(reason_code)), 0) > 0 OR cardinality(missing_criteria) > 0)
      WHEN 'PARTIAL_RESULT' THEN (value_numeric IS NOT NULL OR value_code IS NOT NULL) AND cardinality(missing_criteria) > 0
      ELSE (value_numeric IS NOT NULL OR value_code IS NOT NULL) END),
  CONSTRAINT pedo_calc_unit CHECK (value_numeric IS NULL OR unit_code IS NOT NULL),
  CONSTRAINT pedo_calc_code CHECK ((value_code IS NULL) OR quantity = 'TEXTURE_CLASS_FROM_GRANULOMETRY'),
  -- Éléments grossiers : seule une proportion VOLUMIQUE entre dans un calcul de terre fine ou de RU (jamais la surface de la planche).
  CONSTRAINT pedo_calc_coarse_volume CHECK (quantity NOT IN ('RU_HORIZON', 'RU_PROFILE', 'FINE_EARTH_FRACTION') OR value_status = 'NON_EVALUABLE'
      OR coarse_fragments_basis_used = 'VOLUME'),
  CONSTRAINT pedo_calc_ru_texture CHECK (quantity NOT IN ('RU_HORIZON', 'RU_PROFILE') OR value_status = 'NON_EVALUABLE' OR texture_source <> 'NOT_USED'),
  CONSTRAINT pedo_calc_texture_granulometry CHECK (quantity <> 'TEXTURE_CLASS_FROM_GRANULOMETRY' OR value_status = 'NON_EVALUABLE' OR texture_source = 'GRANULOMETRY_CALCULATED'),
  CONSTRAINT pedo_calc_source_scope CHECK (CASE quantity WHEN 'RU_HORIZON' THEN source_entity = 'soil_horizon' WHEN 'FINE_EARTH_FRACTION' THEN source_entity = 'soil_horizon'
      WHEN 'RU_PROFILE' THEN source_entity = 'soil_observation' WHEN 'TEXTURE_CLASS_FROM_GRANULOMETRY' THEN source_entity IN ('soil_horizon', 'soil_observation')
      ELSE source_entity = 'site_topography_observation' END),
  CONSTRAINT pedo_calc_depths CHECK (depth_top_cm IS NULL OR depth_bottom_cm IS NULL OR depth_bottom_cm > depth_top_cm),
  CONSTRAINT pedo_calc_uncertainty CHECK (uncertainty_low IS NULL OR uncertainty_high IS NULL OR uncertainty_low <= uncertainty_high),
  CONSTRAINT pedo_calc_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT pedo_calc_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX pedo_calculated_value_source_idx ON core.pedo_calculated_value (source_entity, source_record_id);
COMMENT ON TABLE core.pedo_calculated_value IS 'Valeur calculée (ou NON_EVALUABLE) avec entrées figées, empreinte, intermédiaires, hypothèses, nature de la densité apparente et base des éléments grossiers. Jamais une mesure.';

-- Interprétations pédologiques (assessment) et preuves ------------------------------------------------------------------
CREATE TABLE core.pedo_assessment (
  id                          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lineage_id                  uuid NOT NULL,
  organization_id             uuid NOT NULL,
  property_id                 uuid NOT NULL,
  management_unit_version_id  uuid NOT NULL,
  subject                     text NOT NULL CHECK (subject IN ('PEDOLOGICAL_REFERENCE_CANDIDATE', 'HUMUS_FORM', 'HUMUS_SIMPLIFIED', 'HYDROMORPHY_PEDOLOGICAL',
                                                              'WETLAND_REGULATORY_ASSESSMENT', 'DRAINAGE', 'EFFECTIVE_DEPTH', 'CARBONATE_DEPTH',
                                                              'PARENT_MATERIAL', 'COMPACTION')),
  source_entity               text NOT NULL CHECK (source_entity IN ('soil_observation', 'site_topography_observation')),
  source_record_id            uuid NOT NULL,
  source_lineage_id           uuid NOT NULL,
  method_version_id           uuid NOT NULL REFERENCES ref.pedo_method_version(id),
  basis                       text NOT NULL CHECK (basis IN ('RULE_METHOD', 'HUMAN_JUDGEMENT')),
  result_status               text NOT NULL CHECK (result_status IN ('DETERMINED', 'PROBABLE', 'POSSIBLE', 'AMBIGUOUS', 'PARTIAL_MATCH', 'NON_EVALUABLE')),
  vocabulary_id               uuid REFERENCES ref.pedo_vocabulary(id),
  result_code                 text,
  result_value                numeric(10, 2) CHECK (result_value >= 0),
  result_unit                 text REFERENCES ref.unit(code) CHECK (result_unit IN ('cm', 'm')),
  alternative_group_id        uuid,
  reason_code                 text,
  missing_criteria            text[] NOT NULL DEFAULT '{}',
  confidence                  text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW', 'UNKNOWN')),
  decided_by                  uuid REFERENCES core.app_user(id),
  decided_at                  timestamptz,
  notes_raw                   text,
  recorded_at                 timestamptz NOT NULL DEFAULT now(),
  recorded_by                 uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id               uuid UNIQUE REFERENCES core.pedo_assessment(id),
  supersede_reason            text,
  superseded_at               timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (management_unit_version_id, property_id) REFERENCES core.management_unit_version (id, property_id),
  FOREIGN KEY (vocabulary_id, result_code) REFERENCES ref.pedo_vocabulary_term (vocabulary_id, code),
  UNIQUE (id, property_id),
  CONSTRAINT pedo_assessment_result CHECK (CASE
      WHEN result_status IN ('NON_EVALUABLE', 'AMBIGUOUS') THEN result_code IS NULL AND result_value IS NULL
           AND (result_status = 'AMBIGUOUS' OR coalesce(length(btrim(reason_code)), 0) > 0 OR cardinality(missing_criteria) > 0)
      WHEN subject IN ('EFFECTIVE_DEPTH', 'CARBONATE_DEPTH') THEN result_value IS NOT NULL AND result_unit IS NOT NULL AND result_code IS NULL
      ELSE result_code IS NOT NULL AND vocabulary_id IS NOT NULL AND result_value IS NULL END),
  CONSTRAINT pedo_assessment_partial CHECK (result_status <> 'PARTIAL_MATCH' OR cardinality(missing_criteria) > 0),
  CONSTRAINT pedo_assessment_human CHECK ((basis = 'HUMAN_JUDGEMENT') = (decided_by IS NOT NULL AND decided_at IS NOT NULL)),
  CONSTRAINT pedo_assessment_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT pedo_assessment_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX pedo_assessment_source_idx ON core.pedo_assessment (source_entity, source_record_id);
COMMENT ON TABLE core.pedo_assessment IS 'Interprétation pédologique (POSSIBLE / PROBABLE / AMBIGUOUS / PARTIAL_MATCH / NON_EVALUABLE…) avec méthode versionnée et preuves. Hydromorphie pédologique et qualification réglementaire « zone humide » sont deux sujets distincts, à référentiels distincts. Aucun diagnostic stationnel.';

CREATE TABLE core.pedo_evidence (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id     uuid NOT NULL,
  property_id         uuid NOT NULL,
  assessment_id       uuid NOT NULL,
  evidence_entity     text CHECK (evidence_entity IN ('soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement',
                                                     'site_topography_observation', 'site_geomorphology_observation', 'pedo_normalization', 'pedo_calculated_value')),
  evidence_record_id  uuid,
  evidence_role       text NOT NULL CHECK (evidence_role IN ('SUPPORTS', 'CONTRADICTS', 'CONTEXT', 'MISSING')),
  criterion_code      text NOT NULL CHECK (length(btrim(criterion_code)) > 0),
  notes_raw           text,
  recorded_at         timestamptz NOT NULL DEFAULT now(),
  recorded_by         uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  superseded_at       timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (assessment_id, property_id) REFERENCES core.pedo_assessment (id, property_id),
  CONSTRAINT pedo_evidence_missing CHECK ((evidence_role = 'MISSING') = (evidence_entity IS NULL AND evidence_record_id IS NULL))
);
CREATE INDEX pedo_evidence_assessment_idx ON core.pedo_evidence (assessment_id);

-- Fonctions -----------------------------------------------------------------------------------------------------------
-- Adoption active d'une version de méthode par une organisation.
CREATE FUNCTION core.pedo_method_is_adopted(p_org uuid, p_method uuid) RETURNS boolean
  LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT EXISTS (SELECT 1 FROM core.pedo_method_adoption a WHERE a.organization_id = p_org AND a.method_version_id = p_method
                    AND a.superseded_at IS NULL AND a.adoption_status = 'ADOPTED')
$$;

-- Auteur d'une décision humaine posé par la base pour l'application (SANS SECURITY DEFINER : current_user = rôle appelant).
CREATE FUNCTION core.stamp_pedo_decision() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE j jsonb := to_jsonb(NEW);
BEGIN
  IF current_user = 'foret_app' AND (TG_TABLE_NAME = 'pedo_method_adoption' OR j ->> 'basis' IN ('HUMAN_ASSIGNMENT', 'HUMAN_JUDGEMENT')) THEN
    IF app.current_user_id() IS NULL THEN
      RAISE EXCEPTION 'core.% : décision humaine sans utilisateur identifié', TG_TABLE_NAME USING ERRCODE = '42501';
    END IF;
    NEW := jsonb_populate_record(NEW, jsonb_build_object('decided_by', app.current_user_id(), 'decided_at', now()));
  ELSIF current_user = 'foret_app' AND j ? 'decided_by' AND (j ->> 'decided_by' IS NOT NULL OR j ->> 'decided_at' IS NOT NULL) THEN
    RAISE EXCEPTION 'core.% : décideur déclaré sans décision humaine', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;

-- Contrôles d'insertion (SECURITY DEFINER : lit C1, les référentiels et les adoptions ; pose la copie source, la lignée,
-- l'empreinte des entrées ; clôt l'enregistrement remplacé).
CREATE FUNCTION core.before_pedo_record() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
  j jsonb := to_jsonb(NEW); src jsonb; m jsonb; voc jsonb; old jsonb; run jsonb; ent text; col text; want_subject text; tol numeric; s numeric;
  prev_reason text := current_setting('app.change_reason', true); n int;
BEGIN
  IF (j ->> 'superseded_at') IS NOT NULL THEN
    RAISE EXCEPTION 'core.% : superseded_at est posé par la base, jamais fourni', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;

  -- Source C1 : existence dans la même propriété ; lignée et version d'UG posées par la base.
  IF j ? 'source_entity' OR TG_TABLE_NAME = 'pedo_granulometry_protocol' THEN
    ent := coalesce(j ->> 'source_entity', 'soil_observation');
    EXECUTE format('SELECT to_jsonb(x) FROM core.%I x WHERE x.id = $1', ent) INTO src
      USING coalesce(j ->> 'source_record_id', j ->> 'soil_observation_id')::uuid;
    IF src IS NULL OR src ->> 'property_id' <> j ->> 'property_id' OR src ->> 'organization_id' <> j ->> 'organization_id' THEN
      RAISE EXCEPTION 'core.% : enregistrement source % absent ou hors de la propriété', TG_TABLE_NAME, ent USING ERRCODE = '23503';
    END IF;
    IF src ->> 'superseded_at' IS NOT NULL THEN
      RAISE EXCEPTION 'core.% : enregistrement source remplacé (citer l''enregistrement actif de la lignée)', TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    NEW := jsonb_populate_record(NEW, jsonb_build_object('source_lineage_id', coalesce(src ->> 'lineage_id', src ->> 'id')));
    IF TG_TABLE_NAME = 'pedo_assessment' THEN
      NEW := jsonb_populate_record(NEW, jsonb_build_object('management_unit_version_id', src ->> 'management_unit_version_id'));
    END IF;
  END IF;

  -- Méthode : existante, du bon type, produisant la quantité / l'attribut / le sujet, adoptée par l'organisation, non remplacée.
  -- Adoption : la version adoptée existe et n'est ni remplacée ni abandonnée.
  IF TG_TABLE_NAME = 'pedo_method_adoption' THEN
    IF NEW.adoption_status = 'ADOPTED' AND NOT EXISTS (SELECT 1 FROM ref.pedo_method_version v WHERE v.id = NEW.method_version_id
                                                          AND v.lifecycle_status NOT IN ('REPLACED', 'DEPRECATED')) THEN
      RAISE EXCEPTION 'core.pedo_method_adoption : méthode inconnue, remplacée ou abandonnée' USING ERRCODE = '23514';
    END IF;
  ELSIF j ? 'method_version_id' OR TG_TABLE_NAME = 'pedo_calculated_value' THEN
    IF TG_TABLE_NAME = 'pedo_calculated_value' THEN
      SELECT to_jsonb(r) INTO run FROM core.pedo_calculation_run r WHERE r.id = (j ->> 'calculation_run_id')::uuid;
      IF run IS NULL THEN
        RAISE EXCEPTION 'core.pedo_calculated_value : exécution de calcul absente' USING ERRCODE = '23503';
      END IF;
      SELECT to_jsonb(v) INTO m FROM ref.pedo_method_version v WHERE v.id = (run ->> 'method_version_id')::uuid;
    ELSE
      SELECT to_jsonb(v) INTO m FROM ref.pedo_method_version v WHERE v.id = (j ->> 'method_version_id')::uuid;
    END IF;
    IF m IS NULL THEN
      RAISE EXCEPTION 'core.% : méthode inconnue', TG_TABLE_NAME USING ERRCODE = '23503';
    END IF;
    IF (TG_TABLE_NAME IN ('pedo_calculation_run', 'pedo_calculated_value') AND m ->> 'kind' <> 'CALCULATION')
       OR (TG_TABLE_NAME = 'pedo_normalization' AND m ->> 'kind' <> 'NORMALIZATION')
       OR (TG_TABLE_NAME = 'pedo_assessment' AND m ->> 'kind' <> 'INTERPRETATION') THEN
      RAISE EXCEPTION 'core.% : nature de méthode incompatible (%)', TG_TABLE_NAME, m ->> 'kind' USING ERRCODE = '23514';
    END IF;
    IF TG_TABLE_NAME <> 'pedo_calculation_run'
       AND NOT (coalesce(j ->> 'quantity', j ->> 'attribute', j ->> 'subject') = ANY (ARRAY(SELECT jsonb_array_elements_text(m -> 'produces')))) THEN
      RAISE EXCEPTION 'core.% : la méthode % ne produit pas %', TG_TABLE_NAME, m ->> 'method_code', coalesce(j ->> 'quantity', j ->> 'attribute', j ->> 'subject') USING ERRCODE = '23514';
    END IF;
    IF NOT core.pedo_method_is_adopted((j ->> 'organization_id')::uuid, (m ->> 'id')::uuid) THEN
      RAISE EXCEPTION 'core.% : méthode non adoptée par l''organisation', TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    IF m ->> 'lifecycle_status' IN ('REPLACED', 'DEPRECATED') THEN
      RAISE EXCEPTION 'core.% : méthode % remplacée ou abandonnée (utiliser la nouvelle version)', TG_TABLE_NAME, m ->> 'method_code' USING ERRCODE = '23514';
    END IF;
    -- Une méthode METADATA_ONLY n'est pas exécutable : seul NON_EVALUABLE peut la citer.
    IF m ->> 'content_status' <> 'SPECIFICATION_LOADED'
       AND coalesce(j ->> 'value_status', j ->> 'result_status', 'NON_EVALUABLE') <> 'NON_EVALUABLE' THEN
      RAISE EXCEPTION 'core.% : méthode % non exécutable (métadonnées seules) : résultat NON_EVALUABLE uniquement', TG_TABLE_NAME, m ->> 'method_code' USING ERRCODE = '23514';
    END IF;
  END IF;

  -- Normalisation : valeur source copiée par la base ; référentiel du bon sujet, codes chargés.
  IF TG_TABLE_NAME = 'pedo_normalization' THEN
    col := CASE j ->> 'attribute'
      WHEN 'HORIZON_CODE' THEN 'horizon_code_as_written' WHEN 'TEXTURE_FIELD' THEN 'texture_as_written' WHEN 'STRUCTURE' THEN 'structure_as_written'
      WHEN 'HUMUS_FORM' THEN 'humus_as_written' WHEN 'HUMUS_SIMPLIFIED' THEN 'humus_as_written' WHEN 'SLOPE_POSITION' THEN 'slope_position_as_written'
      WHEN 'TOPOGRAPHIC_POSITION' THEN 'topographic_position_as_written' WHEN 'LONGITUDINAL_PROFILE' THEN 'longitudinal_profile_as_written'
      WHEN 'CONTOUR_POSITION' THEN 'contour_position_as_written' WHEN 'LIGHT_AT_GROUND' THEN 'light_at_ground_class_as_written'
      WHEN 'GEOMORPHOLOGY_FORM' THEN 'form_as_written' WHEN 'CARBONATE_REACTION' THEN 'carbonate_reaction_as_written' END;
    want_subject := CASE j ->> 'attribute'
      WHEN 'HORIZON_CODE' THEN 'HORIZON' WHEN 'TEXTURE_FIELD' THEN 'TEXTURE_TRIANGLE' WHEN 'STRUCTURE' THEN 'STRUCTURE' WHEN 'HUMUS_FORM' THEN 'HUMUS_FORM'
      WHEN 'HUMUS_SIMPLIFIED' THEN 'HUMUS_SIMPLIFIED' WHEN 'LIGHT_AT_GROUND' THEN 'LIGHT' WHEN 'GEOMORPHOLOGY_FORM' THEN 'GEOMORPHOLOGY'
      WHEN 'CARBONATE_REACTION' THEN 'CARBONATE_REACTION' ELSE 'TOPOGRAPHY' END;
    IF NOT (src ? col) THEN
      RAISE EXCEPTION 'core.pedo_normalization : attribut % sans objet pour %', j ->> 'attribute', j ->> 'source_entity' USING ERRCODE = '23514';
    END IF;
    IF j ->> 'attribute' = 'TEXTURE_FIELD' AND src ->> 'texture_method' = 'LABORATORY' THEN
      RAISE EXCEPTION 'core.pedo_normalization : une texture de laboratoire passe par le calcul granulométrique, pas par la normalisation terrain' USING ERRCODE = '23514';
    END IF;
    NEW.source_value_as_written := src ->> col;
    IF NEW.source_value_as_written IS NULL AND NEW.result_status = 'NORMALIZED' THEN
      RAISE EXCEPTION 'core.pedo_normalization : valeur source vide, rien à normaliser (NON_EVALUABLE)' USING ERRCODE = '23514';
    END IF;
  END IF;

  -- Référentiel cité : sujet attendu, codes chargés.
  IF (j ->> 'vocabulary_id') IS NOT NULL THEN
    SELECT to_jsonb(v) INTO voc FROM ref.pedo_vocabulary v WHERE v.id = (j ->> 'vocabulary_id')::uuid;
    IF TG_TABLE_NAME = 'pedo_assessment' THEN
      want_subject := CASE j ->> 'subject' WHEN 'PEDOLOGICAL_REFERENCE_CANDIDATE' THEN 'PEDOLOGICAL_REFERENCE' WHEN 'WETLAND_REGULATORY_ASSESSMENT' THEN 'WETLAND_REGULATORY'
                        ELSE j ->> 'subject' END;
    ELSIF TG_TABLE_NAME = 'pedo_calculated_value' THEN
      want_subject := 'TEXTURE_TRIANGLE';
    END IF;
    IF voc ->> 'subject' <> want_subject THEN
      RAISE EXCEPTION 'core.% : référentiel % hors sujet (attendu %, reçu %)', TG_TABLE_NAME, voc ->> 'code', want_subject, voc ->> 'subject' USING ERRCODE = '23514';
    END IF;
    IF voc ->> 'content_status' <> 'CODES_LOADED' OR voc ->> 'lifecycle_status' IN ('REPLACED', 'DEPRECATED') THEN
      RAISE EXCEPTION 'core.% : référentiel % sans codes chargés ou remplacé', TG_TABLE_NAME, voc ->> 'code' USING ERRCODE = '23514';
    END IF;
  END IF;

  -- Calcul : contrôles spécifiques ; empreinte des entrées posée par la base.
  IF TG_TABLE_NAME = 'pedo_calculated_value' THEN
    IF run ->> 'property_id' <> j ->> 'property_id' THEN
      RAISE EXCEPTION 'core.pedo_calculated_value : exécution d''une autre propriété' USING ERRCODE = '23503';
    END IF;
    NEW.inputs_hash := encode(sha256(convert_to(NEW.inputs_snapshot::text, 'UTF8')), 'hex');
    IF NEW.value_status <> 'NON_EVALUABLE' THEN
      IF (m -> 'specification' ->> 'requires_bulk_density')::boolean IS TRUE AND NEW.bulk_density_nature = 'NOT_USED' THEN
        RAISE EXCEPTION 'core.pedo_calculated_value : la méthode exige une densité apparente de nature connue' USING ERRCODE = '23514';
      END IF;
      -- Éléments grossiers : la base VOLUME déclarée doit être celle de l'horizon source (jamais une surface de planche requalifiée).
      IF NEW.coarse_fragments_basis_used = 'VOLUME' AND NEW.source_entity = 'soil_horizon' AND src ->> 'coarse_fragments_basis' IS DISTINCT FROM 'VOLUME' THEN
        RAISE EXCEPTION 'core.pedo_calculated_value : proportion d''éléments grossiers de l''horizon non volumique (%) : NON_EVALUABLE', coalesce(src ->> 'coarse_fragments_basis', 'absente') USING ERRCODE = '23514';
      END IF;
      -- Texture utilisée : texture de terrain NORMALISÉE ou classe CALCULÉE depuis une granulométrie, active, de la même lignée.
      IF NEW.texture_source = 'FIELD_NORMALIZED' AND NEW.source_entity = 'soil_horizon' AND NOT EXISTS (SELECT 1 FROM core.pedo_normalization z WHERE z.source_lineage_id = NEW.source_lineage_id
            AND z.attribute = 'TEXTURE_FIELD' AND z.result_status = 'NORMALIZED' AND z.superseded_at IS NULL) THEN
        RAISE EXCEPTION 'core.pedo_calculated_value : aucune texture de terrain normalisée active pour cet horizon' USING ERRCODE = '23514';
      END IF;
      IF NEW.texture_source = 'GRANULOMETRY_CALCULATED' AND NEW.quantity <> 'TEXTURE_CLASS_FROM_GRANULOMETRY' AND NEW.source_entity = 'soil_horizon' AND NOT EXISTS (SELECT 1 FROM core.pedo_calculated_value z
            WHERE z.source_lineage_id = NEW.source_lineage_id AND z.quantity = 'TEXTURE_CLASS_FROM_GRANULOMETRY' AND z.value_status = 'COMPUTED' AND z.superseded_at IS NULL) THEN
        RAISE EXCEPTION 'core.pedo_calculated_value : aucune classe de texture calculée active pour cet horizon' USING ERRCODE = '23514';
      END IF;
      -- RU de profil : somme des seules RU d'horizon actives, citées dans les intermédiaires (aucune extrapolation).
      IF NEW.quantity = 'RU_PROFILE' AND NOT (NEW.intermediates ? 'summed_values' AND jsonb_array_length(NEW.intermediates -> 'summed_values') > 0
            AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements_text(NEW.intermediates -> 'summed_values') e
                             WHERE NOT EXISTS (SELECT 1 FROM core.pedo_calculated_value z JOIN core.soil_horizon h ON h.id = z.source_record_id
                                                WHERE z.id = e::uuid AND z.quantity = 'RU_HORIZON' AND z.value_status = 'COMPUTED' AND z.superseded_at IS NULL
                                                  AND h.parent_lineage_id = NEW.source_lineage_id))) THEN
        RAISE EXCEPTION 'core.pedo_calculated_value : RU de profil sans liste de RU d''horizon actives de ce profil (intermediates.summed_values)' USING ERRCODE = '23514';
      END IF;
      -- Densité apparente « mesurée » : une mesure BULK_DENSITY active de l'horizon doit exister (une valeur tabulée n'est jamais une mesure).
      IF NEW.bulk_density_nature = 'MEASURED_BULK_DENSITY' AND NOT EXISTS (SELECT 1 FROM core.soil_measurement x WHERE x.soil_horizon_id = NEW.source_record_id
            AND x.measurement_type = 'BULK_DENSITY' AND x.superseded_at IS NULL) THEN
        RAISE EXCEPTION 'core.pedo_calculated_value : densité apparente déclarée mesurée sans mesure de l''horizon' USING ERRCODE = '23514';
      END IF;
      IF NEW.quantity = 'TEXTURE_CLASS_FROM_GRANULOMETRY' THEN
        IF NEW.granulometry_protocol_id IS NULL OR cardinality(NEW.input_measurement_ids) <> 3 THEN
          RAISE EXCEPTION 'core.pedo_calculated_value : classe de texture calculée sans protocole granulométrique ni trois mesures (argile, limon, sable)' USING ERRCODE = '23514';
        END IF;
        SELECT count(DISTINCT x.measurement_type), sum(x.value) INTO n, s FROM core.soil_measurement x
         WHERE x.id = ANY (NEW.input_measurement_ids) AND x.superseded_at IS NULL AND x.property_id = NEW.property_id
           AND x.measurement_type IN ('CLAY_PERCENT', 'SILT_PERCENT', 'SAND_PERCENT') AND x.unit_code = 'pct'
           AND CASE NEW.source_entity WHEN 'soil_horizon' THEN x.soil_horizon_id = NEW.source_record_id
                                      WHEN 'soil_observation' THEN x.soil_observation_id = NEW.source_record_id ELSE false END;
        IF n IS DISTINCT FROM 3 THEN
          RAISE EXCEPTION 'core.pedo_calculated_value : entrées granulométriques invalides (argile, limon, sable mesurés, même observation)' USING ERRCODE = '23514';
        END IF;
        tol := (m -> 'specification' ->> 'sum_tolerance')::numeric;
        IF tol IS NULL OR abs(s - 100) > tol THEN
          RAISE EXCEPTION 'core.pedo_calculated_value : somme granulométrique % hors tolérance (ou tolérance non spécifiée par la méthode)', s USING ERRCODE = '23514';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM core.pedo_granulometry_protocol p WHERE p.id = NEW.granulometry_protocol_id AND p.superseded_at IS NULL) THEN
          RAISE EXCEPTION 'core.pedo_calculated_value : protocole granulométrique remplacé' USING ERRCODE = '23514';
        END IF;
      END IF;
    END IF;
  END IF;

  -- Interprétation : groupe d'alternatives (AMBIGUOUS = son propre groupe).
  IF TG_TABLE_NAME = 'pedo_assessment' THEN
    IF NEW.result_status = 'AMBIGUOUS' THEN
      NEW.alternative_group_id := NEW.id;
    END IF;
  END IF;

  -- Preuve : interprétation active ; preuve existante dans la même propriété.
  IF TG_TABLE_NAME = 'pedo_evidence' THEN
    IF NOT EXISTS (SELECT 1 FROM core.pedo_assessment a WHERE a.id = NEW.assessment_id AND a.superseded_at IS NULL) THEN
      RAISE EXCEPTION 'core.pedo_evidence : interprétation absente ou remplacée' USING ERRCODE = '23514';
    END IF;
    IF NEW.evidence_entity IS NOT NULL THEN
      EXECUTE format('SELECT to_jsonb(x) FROM core.%I x WHERE x.id = $1', NEW.evidence_entity) INTO src USING NEW.evidence_record_id;
      IF src IS NULL OR src ->> 'property_id' <> NEW.property_id::text THEN
        RAISE EXCEPTION 'core.pedo_evidence : preuve absente ou hors de la propriété' USING ERRCODE = '23503';
      END IF;
    END IF;
    RETURN NEW;
  END IF;

  IF TG_TABLE_NAME = 'pedo_calculation_run' THEN
    RETURN NEW;
  END IF;

  -- Lignée et correction (patron C1) : la correction reste dans la même source et la même organisation.
  IF NEW.supersedes_id IS NULL THEN
    NEW.lineage_id := NEW.id;
  ELSIF coalesce(length(btrim(NEW.supersede_reason)), 0) = 0 THEN
    RAISE EXCEPTION 'core.% : correction sans motif', TG_TABLE_NAME USING ERRCODE = '23514';
  ELSE
    EXECUTE format('SELECT to_jsonb(x) FROM core.%I x WHERE x.id = $1 FOR UPDATE', TG_TABLE_NAME) INTO old USING NEW.supersedes_id;
    IF old IS NULL THEN
      RAISE EXCEPTION 'core.% : enregistrement remplacé absent', TG_TABLE_NAME USING ERRCODE = '23503';
    END IF;
    IF old ->> 'superseded_at' IS NOT NULL THEN
      RAISE EXCEPTION 'core.% : enregistrement déjà remplacé', TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    IF old ->> 'organization_id' <> NEW.organization_id::text OR old ->> 'source_lineage_id' IS DISTINCT FROM to_jsonb(NEW) ->> 'source_lineage_id' THEN
      RAISE EXCEPTION 'core.% : une correction reste dans la même organisation et la même source', TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    NEW.lineage_id := (old ->> 'lineage_id')::uuid;
    PERFORM set_config('app.change_reason', 'Remplacé par ' || NEW.id || ' : ' || NEW.supersede_reason, true);
    PERFORM set_config('core.soil_supersede_id', NEW.supersedes_id::text, true);
    EXECUTE format('UPDATE core.%I SET superseded_at = now() WHERE id = $1', TG_TABLE_NAME) USING NEW.supersedes_id;
    PERFORM set_config('core.soil_supersede_id', '', true);
    PERFORM set_config('app.change_reason', coalesce(prev_reason, ''), true);
  END IF;
  RETURN NEW;
END $$;

-- Triggers, RLS, privilèges, audit -------------------------------------------------------------------------------------
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['pedo_vocabulary', 'pedo_vocabulary_term', 'pedo_method_version'] LOOP
    EXECUTE format('CREATE TRIGGER %1$s_guard BEFORE UPDATE OR DELETE ON ref.%1$I FOR EACH ROW EXECUTE FUNCTION ref.guard_pedo_reference()', t);
    EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON ref.%1$I FOR EACH ROW EXECUTE FUNCTION audit.capture()', t);
    EXECUTE format('GRANT SELECT ON ref.%I TO foret_app', t);
  END LOOP;
  FOREACH t IN ARRAY ARRAY['pedo_method_adoption', 'pedo_granulometry_protocol', 'pedo_normalization', 'pedo_calculation_run', 'pedo_calculated_value',
                           'pedo_assessment', 'pedo_evidence'] LOOP
    EXECUTE format('CREATE TRIGGER %1$s_a_stamp BEFORE INSERT ON core.%1$I FOR EACH ROW EXECUTE FUNCTION core.stamp_recorded()', t);
    EXECUTE format('CREATE TRIGGER %1$s_a_decision BEFORE INSERT ON core.%1$I FOR EACH ROW EXECUTE FUNCTION core.stamp_pedo_decision()', t);
    EXECUTE format('CREATE TRIGGER %1$s_b_before BEFORE INSERT ON core.%1$I FOR EACH ROW EXECUTE FUNCTION core.before_pedo_record()', t);
    EXECUTE format('CREATE TRIGGER %1$s_guard BEFORE UPDATE OR DELETE ON core.%1$I FOR EACH ROW EXECUTE FUNCTION %2$s()', t,
                   CASE WHEN t = 'pedo_calculation_run' THEN 'core.forbid_mutation' ELSE 'core.guard_soil_record' END);
    EXECUTE format('ALTER TABLE core.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE core.%I FORCE ROW LEVEL SECURITY', t);
    IF t = 'pedo_method_adoption' THEN
      EXECUTE format('CREATE POLICY tenant_read ON core.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id())', t);
      EXECUTE format('CREATE POLICY tenant_insert ON core.%I FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_manage())', t);
      EXECUTE format('CREATE POLICY tenant_update ON core.%I FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage()) WITH CHECK (organization_id = app.current_org_id() AND app.can_manage())', t);
      EXECUTE format('CREATE POLICY tenant_delete ON core.%I FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage())', t);
    ELSE
      EXECUTE format('CREATE POLICY tenant_read ON core.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id))', t);
      EXECUTE format('CREATE POLICY tenant_insert ON core.%I FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
      EXECUTE format('CREATE POLICY tenant_update ON core.%I FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write'')) WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
      EXECUTE format('CREATE POLICY tenant_delete ON core.%I FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage())', t);
    END IF;
    EXECUTE format('CREATE POLICY owner_all ON core.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', t);
    EXECUTE format('GRANT SELECT, INSERT ON core.%I TO foret_app', t);
    EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON core.%1$I FOR EACH ROW EXECUTE FUNCTION audit.capture()', t);
  END LOOP;
END $$;
REVOKE ALL ON FUNCTION core.pedo_method_is_adopted(uuid, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION core.pedo_method_is_adopted(uuid, uuid) TO foret_app;

-- Lectures (SECURITY INVOKER) : résultats actifs et fraîcheur de la source C1 (STALE_SOURCE si la lignée a été corrigée).
CREATE VIEW core.pedo_derived_source_status WITH (security_invoker = true) AS
  SELECT 'pedo_normalization'::text AS derived_table, d.id AS derived_id, d.source_entity, d.source_record_id, d.source_lineage_id,
         CASE WHEN d.source_entity = 'soil_observation' THEN (SELECT o.superseded_at IS NULL FROM core.soil_observation o WHERE o.id = d.source_record_id)
              WHEN d.source_entity = 'soil_horizon' THEN (SELECT h.superseded_at IS NULL FROM core.soil_horizon h WHERE h.id = d.source_record_id)
              WHEN d.source_entity = 'site_topography_observation' THEN (SELECT t.superseded_at IS NULL FROM core.site_topography_observation t WHERE t.id = d.source_record_id)
              ELSE (SELECT g.superseded_at IS NULL FROM core.site_geomorphology_observation g WHERE g.id = d.source_record_id) END AS source_is_current
    FROM core.pedo_normalization d WHERE d.superseded_at IS NULL
  UNION ALL
  SELECT 'pedo_calculated_value', d.id, d.source_entity, d.source_record_id, d.source_lineage_id,
         CASE WHEN d.source_entity = 'soil_observation' THEN (SELECT o.superseded_at IS NULL FROM core.soil_observation o WHERE o.id = d.source_record_id)
              WHEN d.source_entity = 'soil_horizon' THEN (SELECT h.superseded_at IS NULL FROM core.soil_horizon h WHERE h.id = d.source_record_id)
              ELSE (SELECT t.superseded_at IS NULL FROM core.site_topography_observation t WHERE t.id = d.source_record_id) END
    FROM core.pedo_calculated_value d WHERE d.superseded_at IS NULL
  UNION ALL
  SELECT 'pedo_assessment', d.id, d.source_entity, d.source_record_id, d.source_lineage_id,
         CASE WHEN d.source_entity = 'soil_observation' THEN (SELECT o.superseded_at IS NULL FROM core.soil_observation o WHERE o.id = d.source_record_id)
              ELSE (SELECT t.superseded_at IS NULL FROM core.site_topography_observation t WHERE t.id = d.source_record_id) END
    FROM core.pedo_assessment d WHERE d.superseded_at IS NULL;
COMMENT ON VIEW core.pedo_derived_source_status IS 'source_is_current = false : STALE_SOURCE (l''enregistrement C1 utilisé a été corrigé) ; le résultat n''est ni modifié ni effacé.';
GRANT SELECT ON core.pedo_derived_source_status TO foret_app;

-- Pièces jointes : remplacement ADDITIF du contrôle générique (cas D1b, D2a et C1 repris à l'identique ; objets C2a ajoutés).
CREATE OR REPLACE FUNCTION core.check_attachment_link_org() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE found_org boolean;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = NEW.attachment_id AND a.organization_id = NEW.organization_id) THEN
    RAISE EXCEPTION 'Pièce jointe % hors de l''organisation %', NEW.attachment_id, NEW.organization_id USING ERRCODE = '42501';
  END IF;
  IF NEW.entity_type IN ('management_unit_version', 'management_unit_succession', 'field_visit_revision') THEN
    found_org := CASE NEW.entity_type
      WHEN 'management_unit_version' THEN EXISTS (SELECT 1 FROM core.management_unit_version x WHERE x.id = NEW.entity_id AND x.organization_id = NEW.organization_id)
      WHEN 'management_unit_succession' THEN EXISTS (SELECT 1 FROM core.management_unit_succession x WHERE x.id = NEW.entity_id AND x.organization_id = NEW.organization_id)
      WHEN 'field_visit_revision' THEN EXISTS (SELECT 1 FROM core.field_visit_revision x WHERE x.id = NEW.entity_id AND x.organization_id = NEW.organization_id)
    END;
    IF NOT found_org THEN
      RAISE EXCEPTION 'Lien de pièce jointe : objet % % introuvable dans l''organisation %', NEW.entity_type, NEW.entity_id, NEW.organization_id USING ERRCODE = '23503';
    END IF;
  ELSIF NEW.entity_type IN ('stand_state', 'stand_composition_entry', 'stand_regeneration_observation', 'stand_health_observation',
                            'stand_quality_observation', 'stand_observation', 'stand_deadwood_observation', 'crop_tree_event') THEN
    EXECUTE format('SELECT EXISTS (SELECT 1 FROM inv.%I x WHERE x.id = $1 AND x.organization_id = $2)', NEW.entity_type)
      INTO found_org USING NEW.entity_id, NEW.organization_id;
    IF NOT found_org THEN
      RAISE EXCEPTION 'Lien de pièce jointe : objet % % introuvable dans l''organisation %', NEW.entity_type, NEW.entity_id, NEW.organization_id USING ERRCODE = '23503';
    END IF;
  ELSIF NEW.entity_type IN ('soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement',
                            'site_topography_observation', 'site_geomorphology_observation',
                            'pedo_granulometry_protocol', 'pedo_normalization', 'pedo_calculated_value', 'pedo_assessment') THEN
    EXECUTE format('SELECT EXISTS (SELECT 1 FROM core.%I x WHERE x.id = $1 AND x.organization_id = $2)', NEW.entity_type)
      INTO found_org USING NEW.entity_id, NEW.organization_id;
    IF NOT found_org THEN
      RAISE EXCEPTION 'Lien de pièce jointe : objet % % introuvable dans l''organisation %', NEW.entity_type, NEW.entity_id, NEW.organization_id USING ERRCODE = '23503';
    END IF;
  END IF;
  RETURN NEW;
END $$;

-- Amorçage : métadonnées des référentiels et méthodes arbitrés le 2026-10-07 (AUCUN contenu protégé, AUCUNE table numérique) --
INSERT INTO ref.pedo_vocabulary (code, version, subject, project_role, decision_ref, title, source_citation, source_year, content_status, lifecycle_status,
                                 rights_basis, license, distribution_status, corroboration_status, source_status, notes) VALUES
  ('rp2008_reference', '2008', 'PEDOLOGICAL_REFERENCE', 'PRIMARY_PROJECT_REFERENCE', 'D-6', 'Référentiel pédologique 2008 — références et qualificatifs',
   'Baize D., Girard M.-C. (coord.), Référentiel pédologique 2008, AFES, éditions Quæ', 2008, 'METADATA_ONLY', 'APPROVED_FOR_PROJECT',
   'PROTECTED_PUBLICATION', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'RIGHTS_REVIEW_REQUIRED',
   'PRIMARY_FRENCH_PEDOLOGICAL_REFERENCE (D-6, décision utilisateur 2026-10-07). Aucun type n''est attribué automatiquement.'),
  ('rp2008_horizon', '2008', 'HORIZON', 'PRIMARY_PROJECT_REFERENCE', 'D-6', 'Référentiel pédologique 2008 — horizons de référence',
   'Baize D., Girard M.-C. (coord.), Référentiel pédologique 2008, AFES, éditions Quæ', 2008, 'METADATA_ONLY', 'APPROVED_FOR_PROJECT',
   'PROTECTED_PUBLICATION', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'RIGHTS_REVIEW_REQUIRED', NULL),
  ('wrb', 'unverified', 'PEDOLOGICAL_REFERENCE', 'SECONDARY_CROSSWALK_REFERENCE', 'D-6', 'World Reference Base for Soil Resources (correspondance)',
   'IUSS Working Group WRB (édition non vérifiée)', NULL, 'METADATA_ONLY', 'CANDIDATE',
   'UNKNOWN', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'VERSION_TO_VERIFY', 'CROSSWALK_REFERENCE ; jamais fusionné avec le RP 2008.'),
  ('aisne_jamagne_15', '1', 'TEXTURE_TRIANGLE', 'PRIMARY_PROJECT_REFERENCE', 'D-19', 'Triangle de l''Aisne (Jamagne), variante forestière à 15 classes',
   'Jamagne M. 1967 (triangle de l''Aisne) ; variante à 15 classes décrite par Gaudin S., Texturothèque v1.2, CNPF Grand Est, 2025 ; tableau utilisateur (FIF-ENGREF 1990)', 1967,
   'METADATA_ONLY', 'APPROVED_FOR_PROJECT', 'UNKNOWN', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'BOUNDARIES_NOT_ESTABLISHED',
   'Baseline D-19 (décision utilisateur 2026-10-07). Frontières exactes non établies : aucune classification automatique.'),
  ('aisne_jamagne_16', '1', 'TEXTURE_TRIANGLE', 'ALTERNATIVE_REFERENCE_VARIANT', 'D-19', 'Triangle de l''Aisne (Jamagne), variante à 16 classes',
   'Richer de Forges A. et al. 2008, Étude et Gestion des Sols 15(2) (16 classes, initialement 14)', 2008,
   'METADATA_ONLY', 'CANDIDATE', 'UNKNOWN', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'BOUNDARIES_NOT_ESTABLISHED',
   'Jamais équivalente automatiquement à aisne_jamagne_15.'),
  ('rp2008_humus_forms', '2008', 'HUMUS_FORM', 'PRIMARY_PROJECT_REFERENCE', 'D-33', 'Typologie des formes d''humus forestières (Référentiel pédologique 2008, annexe 1)',
   'Baize D., Girard M.-C. (coord.), Référentiel pédologique 2008, annexe 1, AFES, éditions Quæ', 2008, 'METADATA_ONLY', 'APPROVED_FOR_PROJECT',
   'PROTECTED_PUBLICATION', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'RIGHTS_REVIEW_REQUIRED', 'PRIMARY_FRENCH_FOREST_HUMUS_REFERENCE (D-33).'),
  ('humus_simplified', '1', 'HUMUS_SIMPLIFIED', 'PRIMARY_PROJECT_REFERENCE', 'D-33', 'Niveau simplifié des formes d''humus (regroupement)',
   'Regroupement du projet (mull, moder, mor, amphi) de la typologie RP 2008', 2008, 'CODES_LOADED', 'APPROVED_FOR_PROJECT',
   'PROJECT_ORIGINAL', 'PROJECT_INTERNAL', 'INTERNAL', 'NOT_CORROBORATED', 'PROJECT_GROUPING',
   'Rattachement seulement si les critères le permettent ; jamais depuis le pH, l''essence, la flore ou la couleur de la litière.'),
  ('humusica', '2018', 'HUMUS_FORM', 'SECONDARY_CROSSWALK_REFERENCE', 'D-33', 'Humusica 1, article 5 — systèmes et formes d''humus terrestres',
   'Zanella A. et al., Applied Soil Ecology, 2018, doi:10.1016/j.apsoil.2017.06.012', 2018, 'METADATA_ONLY', 'CANDIDATE',
   'OPEN_ACCESS_PUBLICATION', 'TO_VERIFY', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'LICENSE_TO_VERIFY', 'Aucune équivalence automatique avec le RP 2008.'),
  ('rp2008_redox', '2008', 'HYDROMORPHY_PEDOLOGICAL', 'PRIMARY_PROJECT_REFERENCE', 'C-1', 'RP 2008 — horizons et caractères d''oxydoréduction',
   'Baize D., Girard M.-C. (coord.), Référentiel pédologique 2008, AFES, éditions Quæ', 2008, 'METADATA_ONLY', 'APPROVED_FOR_PROJECT',
   'PROTECTED_PUBLICATION', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'RIGHTS_REVIEW_REQUIRED', 'Interprétation pédologique ; aucune échelle faible / moyenne / forte.'),
  ('geppa_1981_wetland', '2009', 'WETLAND_REGULATORY', 'PRIMARY_PROJECT_REFERENCE', 'C-1', 'Classes d''hydromorphie GEPPA 1981 — arrêté du 24 juin 2008 modifié (zones humides)',
   'Arrêté du 24 juin 2008 modifié le 1er octobre 2009 (délimitation des zones humides), reprenant les classes GEPPA 1981', 2009, 'METADATA_ONLY', 'APPROVED_FOR_PROJECT',
   'PUBLIC_REGULATORY_TEXT', 'PUBLIC_REGULATORY_TEXT', 'PUBLIC', 'NOT_CORROBORATED', 'CRITERIA_NOT_LOADED',
   'Qualification RÉGLEMENTAIRE zone humide, distincte de l''hydromorphie pédologique.'),
  ('releve_variables_stationnelles', '1', 'TOPOGRAPHY', 'CANDIDATE', 'C-2', 'Vocabulaire source de la fiche « Relevé des variables stationnelles »',
   'Document utilisateur RELEVE DES VARIABLES STATIONNELLES.pdf (auteur et organisme non imprimés)', NULL, 'METADATA_ONLY', 'CANDIDATE',
   'USER_SUPPLIED', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'USER_SUPPLIED_REFERENCE', 'Vocabulaire cible topographique OPEN (à étudier avec C3).');
INSERT INTO ref.pedo_vocabulary_term (vocabulary_id, code, label, sort_order)
  SELECT v.id, x.code, x.label, x.ord FROM ref.pedo_vocabulary v
  CROSS JOIN (VALUES ('MULL', 'Mull', 1), ('MODER', 'Moder', 2), ('MOR', 'Mor', 3), ('AMPHI', 'Amphi', 4)) x(code, label, ord)
   WHERE v.code = 'humus_simplified' AND v.version = '1';

INSERT INTO ref.pedo_method_version (method_code, method_version, kind, project_role, decision_ref, title, source_citation, source_year, produces, specification,
                                     content_status, lifecycle_status, territory_domain, rights_basis, license, distribution_status, corroboration_status, source_status, notes) VALUES
  ('ru_bruand_2004_texture_horizon', '1', 'CALCULATION', 'PRIMARY_PROJECT_METHOD', 'RU',
   'RU — classes de pédotransfert Bruand, Duval, Cousin 2004 (classe de texture + type d''horizon)',
   'Bruand A., Duval O., Cousin I. 2004, Étude et Gestion des Sols 11(3) : 323-332 (base SOLHYDRO)', 2004, ARRAY['RU_HORIZON', 'RU_PROFILE'],
   '{"required_inputs": ["texture_class@aisne_jamagne_15", "horizon_type", "horizon_thickness_cm", "coarse_fragments_volume_pct"], "requires_bulk_density": false, "unit": "mm", "open_points": ["variante du triangle utilisée par la source à vérifier contre aisne_jamagne_15"]}',
   'METADATA_ONLY', 'APPROVED_FOR_PROJECT', 'France (SOLHYDRO, sols non ou peu calcaires)', 'SCIENTIFIC_PUBLICATION', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED',
   'RIGHTS_REVIEW_REQUIRED', 'PRIMARY_PROJECT_RU_METHOD (variante A). Table numérique non chargée.'),
  ('ru_bruand_2004_texture_horizon_bulk_density', '1', 'CALCULATION', 'METHOD_VARIANT', 'RU',
   'RU — classes de pédotransfert Bruand, Duval, Cousin 2004 (classe de texture + type d''horizon + densité apparente)',
   'Bruand A., Duval O., Cousin I. 2004, Étude et Gestion des Sols 11(3) : 323-332 (base SOLHYDRO)', 2004, ARRAY['RU_HORIZON', 'RU_PROFILE'],
   '{"required_inputs": ["texture_class@aisne_jamagne_15", "horizon_type", "bulk_density_with_nature", "horizon_thickness_cm", "coarse_fragments_volume_pct"], "requires_bulk_density": true, "unit": "mm"}',
   'METADATA_ONLY', 'APPROVED_FOR_PROJECT', 'France (SOLHYDRO, sols non ou peu calcaires)', 'SCIENTIFIC_PUBLICATION', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED',
   'RIGHTS_REVIEW_REQUIRED', 'Variante B : seulement avec une densité apparente de nature connue.'),
  ('ru_jamagne_baize_table', '1', 'CALCULATION', 'LEGACY_FORESTRY_REFERENCE', 'RU',
   'RU — tableau texture / eau utile / réserve utile (Jamagne et al. 1977, corrigé par Baize 1988 ; FIF-ENGREF, Jabiol 1990)',
   'Document utilisateur FallbackPDF.pdf (tableau du service de cartographie des sols de l''Aisne)', 1990, ARRAY['RU_HORIZON', 'RU_PROFILE'],
   '{"required_inputs": ["texture_class@aisne_jamagne_15", "horizon_thickness_cm", "coarse_fragments_volume_pct"], "unit": "mm"}',
   'METADATA_ONLY', 'CANDIDATE', 'Aisne (moyennes départementales)', 'USER_SUPPLIED', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED',
   'REFERENCE_METHOD_CANDIDATE', 'Comparaison, contrôle, compatibilité historique ; non principal ; non invalidé.'),
  ('ru_al_majou', 'candidate', 'CALCULATION', 'CANDIDATE', 'RU', 'RU — fonctions de pédotransfert Al Majou et al. (à étudier)',
   'Al Majou H. et al., Étude et Gestion des Sols (référence exacte à établir)', NULL, ARRAY['RU_HORIZON'], '{}',
   'METADATA_ONLY', 'CANDIDATE', NULL, 'UNKNOWN', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'NOT_STUDIED', 'RU_METHOD_CANDIDATE.'),
  ('coarse_fragments_tetegan', 'candidate', 'CALCULATION', 'FUTURE_METHOD_CANDIDATE', 'RU', 'Éléments grossiers — travaux de Tetegan et al. (à étudier)',
   'Tetegan M. et al. (référence exacte à établir)', NULL, ARRAY['FINE_EARTH_FRACTION'], '{}',
   'METADATA_ONLY', 'CANDIDATE', NULL, 'UNKNOWN', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'NOT_STUDIED', 'Jamais fusionné avec Bruand 2004.'),
  ('texture_class_aisne_jamagne_15', '1', 'CALCULATION', 'PRIMARY_PROJECT_METHOD', 'D-19', 'Classe de texture depuis la granulométrie — triangle AISNE_JAMAGNE_15',
   'Voir référentiel aisne_jamagne_15', 1967, ARRAY['TEXTURE_CLASS_FROM_GRANULOMETRY'],
   '{"vocabulary": "aisne_jamagne_15@1", "required_inputs": ["clay_pct", "silt_pct", "sand_pct", "granulometry_protocol"], "sum_tolerance": null}',
   'METADATA_ONLY', 'APPROVED_FOR_PROJECT', 'France', 'UNKNOWN', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'BOUNDARIES_NOT_ESTABLISHED',
   'Frontières exactes et tolérance de somme non établies : calcul NON_EVALUABLE.'),
  ('slope_unit_conversion', '1', 'CALCULATION', 'TECHNICAL_CONVERSION', NULL, 'Conversion de pente (pourcentage ↔ degrés ; grades → degrés)',
   'Trigonométrie : pct = 100 × tan(deg) ; deg = gon × 0,9', NULL, ARRAY['SLOPE_DEGREE', 'SLOPE_PERCENT'],
   '{"formula": "pct = 100 * tan(radians(deg)); deg = degrees(atan(pct / 100)); deg = gon * 0.9", "units": {"in": ["slope_pct", "deg", "gon"], "out": ["deg", "slope_pct"]}}',
   'SPECIFICATION_LOADED', 'APPROVED_FOR_PROJECT', NULL, 'MATHEMATICAL_IDENTITY', 'NOT_APPLICABLE', 'PUBLIC', 'NOT_APPLICABLE', 'EXACT_FORMULA', NULL),
  ('effective_depth', 'none', 'INTERPRETATION', 'CANDIDATE', 'PROF', 'Profondeur exploitable — aucune méthode adoptée',
   'Décision utilisateur 2026-10-07 : aucune formule générique automatique', NULL, ARRAY['EFFECTIVE_DEPTH'], '{}',
   'METADATA_ONLY', 'APPROVED_FOR_PROJECT', NULL, 'PROJECT_DECISION', 'NOT_APPLICABLE', 'INTERNAL', 'NOT_APPLICABLE', 'NO_METHOD',
   'Seul NON_EVALUABLE peut être enregistré tant qu''aucune méthode explicite n''est adoptée.'),
  ('rp2008_reference_attachment', '1', 'INTERPRETATION', 'PRIMARY_PROJECT_METHOD', 'D-6', 'Rattachement pédologique candidat au RP 2008',
   'Référentiel pédologique 2008 (critères non chargés)', 2008, ARRAY['PEDOLOGICAL_REFERENCE_CANDIDATE'], '{}',
   'METADATA_ONLY', 'APPROVED_FOR_PROJECT', 'France', 'PROTECTED_PUBLICATION', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'RIGHTS_REVIEW_REQUIRED', NULL),
  ('rp2008_humus_attachment', '1', 'INTERPRETATION', 'PRIMARY_PROJECT_METHOD', 'D-33', 'Rattachement aux formes d''humus RP 2008 (et niveau simplifié)',
   'Référentiel pédologique 2008, annexe 1 (critères non chargés)', 2008, ARRAY['HUMUS_FORM', 'HUMUS_SIMPLIFIED'], '{}',
   'METADATA_ONLY', 'APPROVED_FOR_PROJECT', 'France', 'PROTECTED_PUBLICATION', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'RIGHTS_REVIEW_REQUIRED', NULL),
  ('rp2008_redox_interpretation', '1', 'INTERPRETATION', 'PRIMARY_PROJECT_METHOD', 'C-1', 'Interprétation pédologique de l''hydromorphie (RP 2008)',
   'Référentiel pédologique 2008 (critères non chargés)', 2008, ARRAY['HYDROMORPHY_PEDOLOGICAL'], '{}',
   'METADATA_ONLY', 'APPROVED_FOR_PROJECT', 'France', 'PROTECTED_PUBLICATION', 'UNKNOWN', 'NOT_DISTRIBUTABLE', 'NOT_CORROBORATED', 'RIGHTS_REVIEW_REQUIRED', NULL),
  ('geppa_wetland_assessment', '1', 'INTERPRETATION', 'PRIMARY_PROJECT_METHOD', 'C-1', 'Qualification réglementaire zone humide (classes GEPPA, arrêté de 2008 modifié)',
   'Arrêté du 24 juin 2008 modifié le 1er octobre 2009', 2009, ARRAY['WETLAND_REGULATORY_ASSESSMENT'], '{}',
   'METADATA_ONLY', 'APPROVED_FOR_PROJECT', 'France métropolitaine et Corse', 'PUBLIC_REGULATORY_TEXT', 'PUBLIC_REGULATORY_TEXT', 'PUBLIC', 'NOT_CORROBORATED',
   'CRITERIA_NOT_LOADED', 'Distinct de l''hydromorphie pédologique.'),
  ('drainage', 'none', 'INTERPRETATION', 'CANDIDATE', 'DRAIN', 'Drainage interprété — aucune méthode adoptée',
   'METHOD_DEPENDENT (décision utilisateur 2026-10-07)', NULL, ARRAY['DRAINAGE'], '{}',
   'METADATA_ONLY', 'APPROVED_FOR_PROJECT', NULL, 'PROJECT_DECISION', 'NOT_APPLICABLE', 'INTERNAL', 'NOT_APPLICABLE', 'NO_METHOD', 'NON_EVALUABLE seulement.');

RESET ROLE;
