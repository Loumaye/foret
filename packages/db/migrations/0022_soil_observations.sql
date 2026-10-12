-- Étape 5D-C1 — observation du sol et de la station : faits OBSERVÉS, MESURÉS ou ESTIMÉS, avec leur provenance.
-- Conception amont : docs/step-5/5D_C_STATION_SOL.md (B, sous conditions) ; implémentation : 5D_C1_SOIL_OBSERVATION_IMPLEMENTATION.md.
-- Principes :
--   * toute observation est rattachée à une VERSION d'UG (core.management_unit_version), jamais à l'UG seule ;
--   * une donnée de terrain exige une révision de visite (core.field_visit_revision, D1b) ;
--   * les valeurs telles qu'écrites sont conservées ; toute normalisation est facultative et cite un vocabulaire
--     versionné (« code@version ») — aucun référentiel pédologique, d'humus, de texture ni de topographie n'est choisi ;
--   * une estimation (planche visuelle comprise) n'est jamais une mesure ; une mesure exige méthode, date et confiance ;
--   * 0 est une valeur ; UNKNOWN, NOT_OBSERVED, NOT_TESTED, ABSENT et NULL sont distincts ;
--   * aucune interprétation (hydromorphie en classes, drainage, réserve utile, type de sol), aucun diagnostic
--     stationnel, aucun catalogue, aucune recommandation, aucune subdivision d'UG ; aucune donnée floristique (B1) ;
--   * ajout seul pour l'application ; correction = nouvel enregistrement qui cite l'ancien (même lignée) ;
--   * aucune géométrie ici : la position mesurée est ajoutée par 0022s (PostGIS), comme 0020 / 0020s.
SET ROLE foret_owner;

-- Observation de sol : un point, profil, sondage ou coupe observé à un moment donné -------------------------------------
CREATE TABLE core.soil_observation (
  id                                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lineage_id                        uuid NOT NULL,
  organization_id                   uuid NOT NULL,
  property_id                       uuid NOT NULL,
  management_unit_version_id        uuid NOT NULL,
  field_visit_id                    uuid,
  field_visit_revision_id           uuid,
  source_kind                       text NOT NULL CHECK (source_kind IN ('FIELD_OBSERVATION', 'FIELD_MEASUREMENT', 'LAB_RESULT', 'DOCUMENT_TRANSCRIPTION', 'OTHER')),
  source_attachment_id              uuid REFERENCES core.attachment(id),
  source_locator                    text CHECK (source_locator IS NULL OR length(btrim(source_locator)) > 0),
  observation_label_as_written      text,
  observation_type                  text NOT NULL DEFAULT 'UNKNOWN'
                                    CHECK (observation_type IN ('SOIL_PIT', 'AUGER', 'ROAD_CUT', 'NATURAL_EXPOSURE', 'SURFACE_OBSERVATION', 'OTHER', 'UNKNOWN')),
  observation_type_as_written       text,
  observed_on                       date,
  date_as_written                   text,
  operator_user_id                  uuid REFERENCES core.app_user(id),
  operator_as_written               text,
  -- Position : point de la visite (sans copie de géométrie), position propre (0022s), description, ou inconnue.
  position_status                   text NOT NULL DEFAULT 'UNKNOWN' CHECK (position_status IN ('SAME_AS_VISIT', 'MEASURED', 'ESTIMATED', 'DESCRIBED', 'UNKNOWN')),
  position_method                   text CHECK (position_method IN ('GNSS', 'MAP_DIGITIZED', 'ESTIMATED_ON_MAP', 'SOURCE_COORDINATES_CONVERTED', 'OTHER')),
  position_source                   text,
  position_precision_m              numeric(8, 2) CHECK (position_precision_m >= 0),
  position_conversion_note          text,
  position_description_as_written   text,
  -- Coordonnées telles qu'écrites sur une fiche : jamais converties sans système de coordonnées établi.
  coordinate_x_as_written           text,
  coordinate_y_as_written           text,
  coordinate_crs_status             text NOT NULL DEFAULT 'UNKNOWN' CHECK (coordinate_crs_status IN ('UNKNOWN', 'AS_WRITTEN_IN_SOURCE', 'ESTABLISHED')),
  coordinate_crs_as_written         text,
  coordinate_crs_epsg               integer CHECK (coordinate_crs_epsg > 0),
  coordinate_crs_evidence           text,
  -- Profondeur atteinte par l'observation (≠ profondeur du sol) et motif d'arrêt.
  observed_depth_status             text NOT NULL DEFAULT 'UNKNOWN' CHECK (observed_depth_status IN ('VALUE', 'NOT_MEASURED', 'UNKNOWN')),
  observed_depth_value              numeric(8, 2) CHECK (observed_depth_value >= 0),
  observed_depth_unit               text REFERENCES ref.unit(code) CHECK (observed_depth_unit IN ('cm', 'm')),
  stopping_reason                   text CHECK (stopping_reason IN ('ROCK', 'STONE', 'COMPACTION', 'ROOT', 'WATER', 'TOOL_LIMIT', 'UNKNOWN', 'OTHER')),
  stopping_reason_as_written        text,
  -- Nappe / eau libre observée.
  water_table_status                text NOT NULL DEFAULT 'UNKNOWN' CHECK (water_table_status IN ('PRESENT', 'ABSENT', 'NOT_OBSERVED', 'UNKNOWN')),
  water_table_depth_value           numeric(8, 2) CHECK (water_table_depth_value >= 0),
  water_table_depth_unit            text REFERENCES ref.unit(code) CHECK (water_table_depth_unit IN ('cm', 'm')),
  water_table_method                text,
  water_table_observed_at           timestamptz,
  -- Litière et humus tels qu'observés ; normalisation facultative, vocabulaire non choisi (D-6 / humus ouvert).
  litter_as_written                 text,
  humus_as_written                  text,
  humus_normalized_code             text,
  humus_vocabulary_ref              text,
  humus_vocabulary_version          text,
  -- Classification écrite dans une source (jamais produite par le système).
  classification_as_written         text,
  classification_source_as_written  text,
  -- Représentativité : déclarée et justifiée, jamais calculée.
  representativeness_status         text NOT NULL DEFAULT 'UNKNOWN'
                                    CHECK (representativeness_status IN ('POINT_ONLY', 'LOCAL_PATCH', 'REPRESENTATIVE_OF_SUBUNIT', 'REPRESENTATIVE_OF_MU', 'UNKNOWN')),
  representativeness_declared_by    uuid REFERENCES core.app_user(id),
  representativeness_declared_at    timestamptz,
  representativeness_reason         text,
  remarks_raw                       text,
  confidence                        text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  recorded_at                       timestamptz NOT NULL DEFAULT now(),
  recorded_by                       uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id                     uuid UNIQUE,
  supersede_reason                  text,
  superseded_at                     timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (management_unit_version_id, property_id) REFERENCES core.management_unit_version (id, property_id),
  FOREIGN KEY (field_visit_id, property_id) REFERENCES core.field_visit (id, property_id),
  FOREIGN KEY (field_visit_revision_id, field_visit_id) REFERENCES core.field_visit_revision (id, visit_id),
  CONSTRAINT soil_observation_supersedes_fk FOREIGN KEY (supersedes_id, property_id) REFERENCES core.soil_observation (id, property_id),
  UNIQUE (id, property_id),
  CONSTRAINT soil_observation_field_needs_revision CHECK (source_kind NOT IN ('FIELD_OBSERVATION', 'FIELD_MEASUREMENT') OR field_visit_revision_id IS NOT NULL),
  CONSTRAINT soil_observation_revision_needs_visit CHECK (field_visit_revision_id IS NULL OR field_visit_id IS NOT NULL),
  CONSTRAINT soil_observation_document_not_visit CHECK (source_kind <> 'DOCUMENT_TRANSCRIPTION' OR (field_visit_id IS NULL AND field_visit_revision_id IS NULL)),
  CONSTRAINT soil_observation_non_field_source CHECK (source_kind IN ('FIELD_OBSERVATION', 'FIELD_MEASUREMENT') OR source_attachment_id IS NOT NULL OR source_locator IS NOT NULL),
  CONSTRAINT soil_observation_dated CHECK (num_nonnulls(observed_on, date_as_written, field_visit_revision_id) >= 1),
  CONSTRAINT soil_observation_type_other CHECK (observation_type <> 'OTHER' OR coalesce(length(btrim(observation_type_as_written)), 0) > 0),
  CONSTRAINT soil_observation_same_as_visit CHECK (position_status <> 'SAME_AS_VISIT' OR field_visit_revision_id IS NOT NULL),
  CONSTRAINT soil_observation_described CHECK (position_status <> 'DESCRIBED' OR coalesce(length(btrim(position_description_as_written)), 0) > 0),
  CONSTRAINT soil_observation_position_method CHECK ((position_status IN ('MEASURED', 'ESTIMATED')) = (position_method IS NOT NULL AND position_source IS NOT NULL)),
  CONSTRAINT soil_observation_position_kind CHECK (position_status <> 'MEASURED' OR position_method <> 'ESTIMATED_ON_MAP'),
  -- Sans PostGIS, aucune position propre ne peut être enregistrée ; 0022s remplace cette contrainte.
  CONSTRAINT soil_observation_position_needs_geometry CHECK (position_status NOT IN ('MEASURED', 'ESTIMATED')),
  CONSTRAINT soil_observation_crs CHECK (CASE coordinate_crs_status
      WHEN 'UNKNOWN' THEN coordinate_crs_epsg IS NULL AND coordinate_crs_as_written IS NULL
      WHEN 'AS_WRITTEN_IN_SOURCE' THEN coordinate_crs_epsg IS NULL AND coalesce(length(btrim(coordinate_crs_as_written)), 0) > 0
      ELSE coordinate_crs_epsg IS NOT NULL AND coalesce(length(btrim(coordinate_crs_evidence)), 0) > 0 END),
  CONSTRAINT soil_observation_conversion CHECK (position_method IS DISTINCT FROM 'SOURCE_COORDINATES_CONVERTED'
      OR (coordinate_crs_status = 'ESTABLISHED' AND coordinate_x_as_written IS NOT NULL AND coordinate_y_as_written IS NOT NULL
          AND coalesce(length(btrim(position_conversion_note)), 0) > 0)),
  CONSTRAINT soil_observation_depth CHECK ((observed_depth_status = 'VALUE') = (observed_depth_value IS NOT NULL)
      AND (observed_depth_value IS NULL) = (observed_depth_unit IS NULL)),
  CONSTRAINT soil_observation_stop_reason CHECK (stopping_reason IS NULL OR stopping_reason NOT IN ('ROCK', 'OTHER')
      OR coalesce(length(btrim(stopping_reason_as_written)), 0) > 0),
  CONSTRAINT soil_observation_water_table CHECK (
      (water_table_depth_value IS NULL OR water_table_status = 'PRESENT')
      AND (water_table_depth_value IS NULL) = (water_table_depth_unit IS NULL)
      AND (water_table_status NOT IN ('PRESENT', 'ABSENT') OR coalesce(length(btrim(water_table_method)), 0) > 0)
      AND (water_table_status IN ('PRESENT', 'ABSENT') OR (water_table_method IS NULL AND water_table_observed_at IS NULL))),
  CONSTRAINT soil_observation_humus_normalized CHECK (humus_normalized_code IS NULL
      OR (humus_vocabulary_ref IS NOT NULL AND humus_vocabulary_version IS NOT NULL AND humus_as_written IS NOT NULL)),
  CONSTRAINT soil_observation_classification_source CHECK (classification_as_written IS NULL
      OR coalesce(length(btrim(classification_source_as_written)), 0) > 0),
  CONSTRAINT soil_observation_representativeness CHECK (CASE WHEN representativeness_status IN ('POINT_ONLY', 'UNKNOWN')
      THEN representativeness_declared_by IS NULL AND representativeness_declared_at IS NULL
      ELSE representativeness_declared_by IS NOT NULL AND representativeness_declared_at IS NOT NULL
           AND coalesce(length(btrim(representativeness_reason)), 0) > 0 END),
  CONSTRAINT soil_observation_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT soil_observation_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX soil_observation_mu_version_idx ON core.soil_observation (management_unit_version_id);
CREATE INDEX soil_observation_visit_revision_idx ON core.soil_observation (field_visit_revision_id);
CREATE INDEX soil_observation_lineage_idx ON core.soil_observation (lineage_id);
COMMENT ON TABLE core.soil_observation IS 'Observation de sol (fosse, tarière, coupe, affleurement, surface) à une date ; faits observés, mesurés ou estimés. Jamais un diagnostic pédologique ni stationnel.';
COMMENT ON COLUMN core.soil_observation.lineage_id IS 'Identité stable de l''observation à travers ses corrections (posée par la base) ; horizons, mesures et traits restent rattachés à la lignée.';
COMMENT ON COLUMN core.soil_observation.observed_depth_value IS 'Profondeur atteinte par l''observation. Un arrêt de tarière n''est PAS la profondeur du sol.';
COMMENT ON COLUMN core.soil_observation.coordinate_crs_status IS 'UNKNOWN : coordonnées telles qu''écrites, système non établi, jamais converties. Conversion seulement si ESTABLISHED, tracée (position_conversion_note).';
COMMENT ON COLUMN core.soil_observation.classification_as_written IS 'Type de sol écrit dans une source citée (classification_source_as_written). Jamais produit par le système (aucun diagnostic).';
COMMENT ON COLUMN core.soil_observation.representativeness_status IS 'Déclarée par un humain (auteur et date posés par la base) avec motif ; jamais calculée ; ne modifie jamais une UG.';
COMMENT ON COLUMN core.soil_observation.water_table_status IS 'PRESENT / ABSENT observés (méthode exigée) ≠ NOT_OBSERVED ≠ UNKNOWN. Profondeur seulement si PRESENT.';
COMMENT ON COLUMN core.soil_observation.humus_as_written IS 'Humus tel qu''observé. Le vocabulaire B0c des préférences des plantes n''est pas un référentiel d''observation.';

-- Horizon : un horizon réellement observé, jamais généré ----------------------------------------------------------------
CREATE TABLE core.soil_horizon (
  id                               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lineage_id                       uuid NOT NULL,
  organization_id                  uuid NOT NULL,
  property_id                      uuid NOT NULL,
  soil_observation_id              uuid NOT NULL,
  parent_lineage_id                uuid NOT NULL,
  horizon_order                    integer NOT NULL CHECK (horizon_order > 0),
  upper_depth_value                numeric(8, 2) CHECK (upper_depth_value >= 0),
  lower_depth_value                numeric(8, 2),
  depth_unit                       text REFERENCES ref.unit(code) CHECK (depth_unit IN ('cm', 'm')),
  lower_boundary_status            text NOT NULL DEFAULT 'UNKNOWN' CHECK (lower_boundary_status IN ('OBSERVED', 'NOT_REACHED', 'UNKNOWN')),
  horizon_code_as_written          text,
  normalized_horizon_code          text,
  horizon_vocabulary               text,
  color_as_written                 text,
  munsell_code                     text CHECK (munsell_code ~ '^(N ?[0-9]+(\.[0-9]+)?/|[0-9]+(\.[0-9]+)?(R|YR|Y|GY|G|BG|B|PB|P|RP) ?[0-9]+(\.[0-9]+)?/[0-9]+(\.[0-9]+)?)$'),
  texture_as_written               text,
  texture_method                   text NOT NULL DEFAULT 'UNKNOWN' CHECK (texture_method IN ('FIELD_TACTILE', 'LABORATORY', 'DOCUMENTARY', 'UNKNOWN', 'OTHER')),
  texture_normalized_code          text,
  texture_vocabulary               text,
  structure_as_written             text,
  structure_normalized_code        text,
  structure_vocabulary             text,
  coarse_fragments_as_written      text,
  coarse_fragments_value           numeric(5, 2) CHECK (coarse_fragments_value BETWEEN 0 AND 100),
  coarse_fragments_unit            text REFERENCES ref.unit(code) CHECK (coarse_fragments_unit = 'pct'),
  coarse_fragments_basis           text CHECK (coarse_fragments_basis IN ('VISUAL_AREA', 'VOLUME', 'MASS', 'OTHER')),
  coarse_fragments_nature          text CHECK (coarse_fragments_nature IN ('MEASURED', 'ESTIMATED')),
  coarse_fragments_method          text CHECK (coarse_fragments_method IN ('VISUAL_PROPORTION_CHART', 'VISUAL_FREE', 'SIEVING', 'LABORATORY', 'OTHER')),
  coarse_fragments_reference       text,
  coarse_fragments_reference_page  text,
  coarse_fragments_confidence      text CHECK (coarse_fragments_confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  rooting_as_written               text,
  root_presence                    text NOT NULL DEFAULT 'UNKNOWN' CHECK (root_presence IN ('PRESENT', 'ABSENT', 'NOT_OBSERVED', 'UNKNOWN')),
  root_abundance_as_written        text,
  rooting_limitation_observed      boolean,
  compaction_as_written            text,
  moisture_as_written              text,
  biological_activity_as_written   text,
  carbonate_status                 text NOT NULL DEFAULT 'UNKNOWN' CHECK (carbonate_status IN ('POSITIVE', 'NEGATIVE', 'NOT_TESTED', 'UNKNOWN')),
  carbonate_evidence               text CHECK (carbonate_evidence IN ('ACID_TEST', 'LAB_ANALYSIS', 'DOCUMENTED_SOURCE')),
  carbonate_reaction_as_written    text,
  carbonate_method_as_written      text,
  carbonate_source_as_written      text,
  notes_raw                        text,
  confidence                       text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  recorded_at                      timestamptz NOT NULL DEFAULT now(),
  recorded_by                      uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id                    uuid UNIQUE REFERENCES core.soil_horizon(id),
  supersede_reason                 text,
  superseded_at                    timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (soil_observation_id, property_id) REFERENCES core.soil_observation (id, property_id),
  UNIQUE (id, property_id),
  CONSTRAINT soil_horizon_depths CHECK (lower_depth_value IS NULL OR upper_depth_value IS NULL OR lower_depth_value > upper_depth_value),
  CONSTRAINT soil_horizon_depth_unit CHECK ((depth_unit IS NULL) = (upper_depth_value IS NULL AND lower_depth_value IS NULL)),
  CONSTRAINT soil_horizon_lower_boundary CHECK ((lower_boundary_status = 'OBSERVED') = (lower_depth_value IS NOT NULL)),
  CONSTRAINT soil_horizon_code_normalized CHECK (normalized_horizon_code IS NULL OR (coalesce(horizon_vocabulary ~ '^[a-z][a-z0-9_.-]*@[0-9A-Za-z_.-]+$', false) AND horizon_code_as_written IS NOT NULL)),
  CONSTRAINT soil_horizon_texture_normalized CHECK (texture_normalized_code IS NULL OR (coalesce(texture_vocabulary ~ '^[a-z][a-z0-9_.-]*@[0-9A-Za-z_.-]+$', false) AND texture_as_written IS NOT NULL)),
  CONSTRAINT soil_horizon_structure_normalized CHECK (structure_normalized_code IS NULL OR (coalesce(structure_vocabulary ~ '^[a-z][a-z0-9_.-]*@[0-9A-Za-z_.-]+$', false) AND structure_as_written IS NOT NULL)),
  CONSTRAINT soil_horizon_coarse_value CHECK (coarse_fragments_value IS NULL OR (coarse_fragments_unit IS NOT NULL AND coarse_fragments_basis IS NOT NULL
      AND coarse_fragments_nature IS NOT NULL AND coarse_fragments_method IS NOT NULL AND coarse_fragments_confidence IS NOT NULL)),
  CONSTRAINT soil_horizon_coarse_estimate CHECK (coarse_fragments_method IS NULL OR coarse_fragments_method NOT IN ('VISUAL_PROPORTION_CHART', 'VISUAL_FREE')
      OR coarse_fragments_nature = 'ESTIMATED'),
  CONSTRAINT soil_horizon_coarse_chart CHECK (coarse_fragments_method IS DISTINCT FROM 'VISUAL_PROPORTION_CHART'
      OR (coalesce(length(btrim(coarse_fragments_reference)), 0) > 0 AND coalesce(length(btrim(coarse_fragments_reference_page)), 0) > 0)),
  CONSTRAINT soil_horizon_carbonate CHECK (CASE WHEN carbonate_status IN ('POSITIVE', 'NEGATIVE') THEN carbonate_evidence IS NOT NULL
      ELSE carbonate_evidence IS NULL AND carbonate_reaction_as_written IS NULL END),
  CONSTRAINT soil_horizon_carbonate_test CHECK (carbonate_evidence IS DISTINCT FROM 'ACID_TEST'
      OR (coalesce(length(btrim(carbonate_reaction_as_written)), 0) > 0 AND coalesce(length(btrim(carbonate_method_as_written)), 0) > 0)),
  CONSTRAINT soil_horizon_carbonate_source CHECK (carbonate_evidence NOT IN ('LAB_ANALYSIS', 'DOCUMENTED_SOURCE') OR carbonate_evidence IS NULL
      OR coalesce(length(btrim(carbonate_source_as_written)), 0) > 0),
  CONSTRAINT soil_horizon_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT soil_horizon_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
-- Ordre unique parmi les horizons actifs d'une même observation (lignée).
CREATE UNIQUE INDEX soil_horizon_order_uq ON core.soil_horizon (parent_lineage_id, horizon_order) WHERE superseded_at IS NULL;
CREATE INDEX soil_horizon_observation_idx ON core.soil_horizon (soil_observation_id);
COMMENT ON TABLE core.soil_horizon IS 'Horizon réellement observé (jamais généré). Code, couleur, texture, structure tels qu''écrits ; normalisation facultative et versionnée.';
COMMENT ON COLUMN core.soil_horizon.texture_as_written IS 'Texture telle qu''observée. Aucune granulométrie ni réserve utile n''en est déduite ; triangle de texture non choisi (REFERENCE_CANDIDATE).';
COMMENT ON COLUMN core.soil_horizon.coarse_fragments_method IS 'VISUAL_PROPORTION_CHART : comparaison à une planche (source et page exigées) = ESTIMATED, jamais MEASURED.';
COMMENT ON COLUMN core.soil_horizon.biological_activity_as_written IS 'Activité biologique observée (ex. vers de terre, galeries) telle qu''écrite ; aucune interprétation (décomposition, fertilité).';
COMMENT ON COLUMN core.soil_horizon.munsell_code IS 'Seulement si relevé sur une charte Munsell ; jamais converti depuis une couleur décrite.';
COMMENT ON COLUMN core.soil_horizon.carbonate_status IS 'POSITIVE / NEGATIVE exigent une preuve (test acide, laboratoire, source citée). NOT_TESTED ≠ NEGATIVE. Jamais déduit de la flore.';

-- Traits observés (hydromorphie et assimilés), répétables par horizon : table typée, pas un modèle EAV -----------------
CREATE TABLE core.soil_feature_observation (
  id                         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lineage_id                 uuid NOT NULL,
  organization_id            uuid NOT NULL,
  property_id                uuid NOT NULL,
  soil_observation_id        uuid NOT NULL,
  parent_lineage_id          uuid NOT NULL,
  soil_horizon_id            uuid,
  feature_type               text NOT NULL CHECK (feature_type IN ('MOTTLES', 'MARBLING', 'DISCOLORATION', 'CONCRETIONS', 'REDUCED_MATRIX', 'FREE_WATER', 'OTHER')),
  feature_as_written         text NOT NULL CHECK (length(btrim(feature_as_written)) > 0),
  presence                   text NOT NULL CHECK (presence IN ('PRESENT', 'ABSENT', 'NOT_OBSERVED', 'UNKNOWN')),
  abundance_as_written       text,
  color_as_written           text,
  proportion_value           numeric(5, 2) CHECK (proportion_value BETWEEN 0 AND 100),
  proportion_unit            text REFERENCES ref.unit(code) CHECK (proportion_unit = 'pct'),
  proportion_nature          text CHECK (proportion_nature IN ('MEASURED', 'ESTIMATED')),
  proportion_method          text CHECK (proportion_method IN ('VISUAL_PROPORTION_CHART', 'VISUAL_FREE', 'IMAGE_ANALYSIS', 'OTHER')),
  proportion_reference       text,
  proportion_reference_page  text,
  appearance_depth_value     numeric(8, 2) CHECK (appearance_depth_value >= 0),
  appearance_depth_unit      text REFERENCES ref.unit(code) CHECK (appearance_depth_unit IN ('cm', 'm')),
  method                     text,
  notes_raw                  text,
  confidence                 text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  recorded_at                timestamptz NOT NULL DEFAULT now(),
  recorded_by                uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id              uuid UNIQUE REFERENCES core.soil_feature_observation(id),
  supersede_reason           text,
  superseded_at              timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (soil_observation_id, property_id) REFERENCES core.soil_observation (id, property_id),
  FOREIGN KEY (soil_horizon_id, property_id) REFERENCES core.soil_horizon (id, property_id),
  CONSTRAINT soil_feature_other CHECK (feature_type <> 'OTHER' OR length(btrim(feature_as_written)) > 0),
  CONSTRAINT soil_feature_proportion CHECK (proportion_value IS NULL OR (presence = 'PRESENT' AND proportion_unit IS NOT NULL
      AND proportion_nature IS NOT NULL AND proportion_method IS NOT NULL)),
  CONSTRAINT soil_feature_estimate CHECK (proportion_method IS NULL OR proportion_method NOT IN ('VISUAL_PROPORTION_CHART', 'VISUAL_FREE')
      OR proportion_nature = 'ESTIMATED'),
  CONSTRAINT soil_feature_chart CHECK (proportion_method IS DISTINCT FROM 'VISUAL_PROPORTION_CHART'
      OR (coalesce(length(btrim(proportion_reference)), 0) > 0 AND coalesce(length(btrim(proportion_reference_page)), 0) > 0)),
  CONSTRAINT soil_feature_depth CHECK ((appearance_depth_value IS NULL) = (appearance_depth_unit IS NULL)
      AND (appearance_depth_value IS NULL OR presence = 'PRESENT')),
  CONSTRAINT soil_feature_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT soil_feature_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX soil_feature_observation_idx ON core.soil_feature_observation (soil_observation_id);
COMMENT ON TABLE core.soil_feature_observation IS 'Indices bruts observés (taches, marbrures, décolorations, concrétions, matrice réduite, eau libre). Aucune classe d''hydromorphie (faible / moyenne / forte) : table de correspondance ouverte.';

-- Mesure : valeur numérique réellement mesurée (terrain instrumenté ou laboratoire) ----------------------------------
CREATE TABLE core.soil_measurement (
  id                       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lineage_id               uuid NOT NULL,
  organization_id          uuid NOT NULL,
  property_id              uuid NOT NULL,
  soil_observation_id      uuid NOT NULL,
  parent_lineage_id        uuid NOT NULL,
  soil_horizon_id          uuid,
  measurement_source_kind  text NOT NULL CHECK (measurement_source_kind IN ('FIELD_MEASUREMENT', 'LAB_RESULT', 'DOCUMENT_TRANSCRIPTION')),
  measurement_type         text NOT NULL CHECK (measurement_type IN ('PH', 'CLAY_PERCENT', 'SILT_PERCENT', 'SAND_PERCENT', 'ORGANIC_MATTER',
                                                                     'CARBONATE_CONTENT', 'BULK_DENSITY', 'WATER_TABLE_DEPTH', 'PENETRATION_RESISTANCE', 'OTHER')),
  measurement_type_as_written text,
  data_nature              text NOT NULL DEFAULT 'MEASURED' CHECK (data_nature = 'MEASURED'),
  value                    numeric(12, 4) NOT NULL,
  unit_code                text REFERENCES ref.unit(code),
  unit_as_written          text,
  method_kind              text NOT NULL CHECK (method_kind IN ('FIELD_KIT', 'FIELD_METER', 'FIELD_INSTRUMENT', 'LABORATORY', 'OTHER_INSTRUMENT')),
  method_as_written        text NOT NULL CHECK (length(btrim(method_as_written)) > 0),
  medium                   text CHECK (medium IN ('WATER', 'KCL', 'CACL2', 'OTHER', 'UNKNOWN')),
  device_or_lab            text,
  precision_as_written     text,
  measured_on              date,
  date_as_written          text,
  sample_ref_as_written    text,
  source_attachment_id     uuid REFERENCES core.attachment(id),
  source_locator           text,
  notes_raw                text,
  confidence               text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  recorded_at              timestamptz NOT NULL DEFAULT now(),
  recorded_by              uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id            uuid UNIQUE REFERENCES core.soil_measurement(id),
  supersede_reason         text,
  superseded_at            timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (soil_observation_id, property_id) REFERENCES core.soil_observation (id, property_id),
  FOREIGN KEY (soil_horizon_id, property_id) REFERENCES core.soil_horizon (id, property_id),
  CONSTRAINT soil_measurement_dated CHECK (num_nonnulls(measured_on, date_as_written) >= 1),
  CONSTRAINT soil_measurement_unit CHECK (CASE WHEN measurement_type = 'PH' THEN unit_code IS NULL AND unit_as_written IS NULL
      ELSE unit_code IS NOT NULL OR coalesce(length(btrim(unit_as_written)), 0) > 0 END),
  CONSTRAINT soil_measurement_ph CHECK (measurement_type <> 'PH' OR (value BETWEEN 0 AND 14 AND medium IS NOT NULL)),
  CONSTRAINT soil_measurement_percent CHECK (measurement_type NOT IN ('CLAY_PERCENT', 'SILT_PERCENT', 'SAND_PERCENT', 'ORGANIC_MATTER', 'CARBONATE_CONTENT')
      OR (unit_code = 'pct' AND value BETWEEN 0 AND 100)),
  CONSTRAINT soil_measurement_depth CHECK (measurement_type <> 'WATER_TABLE_DEPTH' OR (unit_code IN ('cm', 'm') AND value >= 0)),
  CONSTRAINT soil_measurement_lab CHECK (measurement_source_kind <> 'LAB_RESULT' OR coalesce(length(btrim(device_or_lab)), 0) > 0),
  CONSTRAINT soil_measurement_document CHECK (measurement_source_kind <> 'DOCUMENT_TRANSCRIPTION' OR source_attachment_id IS NOT NULL OR source_locator IS NOT NULL),
  CONSTRAINT soil_measurement_other CHECK (measurement_type <> 'OTHER' OR coalesce(length(btrim(measurement_type_as_written)), 0) > 0),
  CONSTRAINT soil_measurement_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT soil_measurement_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX soil_measurement_observation_idx ON core.soil_measurement (soil_observation_id);
COMMENT ON TABLE core.soil_measurement IS 'Mesure réellement effectuée (instrument de terrain ou laboratoire) : valeur, unité, méthode, date, confiance. Aucune estimation, aucune valeur déduite (pH jamais tiré de la végétation, de l''humus, de la géologie ni d''une impression).';
COMMENT ON COLUMN core.soil_measurement.unit_code IS 'ref.unit. pH : sans unité (échelle pH). Unités absentes de ref.unit (ex. g/cm³) : unit_as_written, ref.unit non étendu (décision reportée).';

-- Topographie et variables du relevé stationnel (fiche « relevé des variables stationnelles ») -------------------------
CREATE TABLE core.site_topography_observation (
  id                                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lineage_id                        uuid NOT NULL,
  organization_id                   uuid NOT NULL,
  property_id                       uuid NOT NULL,
  management_unit_version_id        uuid NOT NULL,
  field_visit_id                    uuid,
  field_visit_revision_id           uuid,
  soil_observation_id               uuid,
  source_kind                       text NOT NULL CHECK (source_kind IN ('FIELD_OBSERVATION', 'FIELD_MEASUREMENT', 'LAB_RESULT', 'DOCUMENT_TRANSCRIPTION', 'OTHER')),
  source_attachment_id              uuid REFERENCES core.attachment(id),
  source_locator                    text,
  record_number_as_written          text,
  location_as_written               text,
  map_as_written                    text,
  observed_on                       date,
  date_as_written                   text,
  author_as_written                 text,
  coordinate_x_as_written           text,
  coordinate_y_as_written           text,
  coordinate_crs_status             text NOT NULL DEFAULT 'UNKNOWN' CHECK (coordinate_crs_status IN ('UNKNOWN', 'AS_WRITTEN_IN_SOURCE', 'ESTABLISHED')),
  coordinate_crs_as_written         text,
  coordinate_crs_epsg               integer CHECK (coordinate_crs_epsg > 0),
  coordinate_crs_evidence           text,
  altitude_value                    numeric(7, 1),
  altitude_unit                     text REFERENCES ref.unit(code) CHECK (altitude_unit = 'm'),
  altitude_method                   text CHECK (altitude_method IN ('GNSS', 'DEM', 'MAP', 'ALTIMETER', 'DECLARED', 'UNKNOWN')),
  altitude_source_as_written        text,
  slope_value                       numeric(6, 1) CHECK (slope_value >= 0),
  slope_unit                        text REFERENCES ref.unit(code) CHECK (slope_unit IN ('slope_pct', 'deg', 'gon')),
  slope_method                      text CHECK (slope_method IN ('CLINOMETER', 'DEM', 'MAP', 'VISUAL_ESTIMATE', 'DECLARED', 'OTHER')),
  aspect_as_written                 text,
  aspect_azimuth_value              numeric(6, 2),
  aspect_azimuth_unit               text REFERENCES ref.unit(code) CHECK (aspect_azimuth_unit IN ('deg', 'gon')),
  aspect_method                     text CHECK (aspect_method IN ('COMPASS', 'DEM', 'MAP', 'NORMALIZED_FROM_CLASS', 'DECLARED', 'OTHER')),
  aspect_normalization_rule         text,
  slope_position_as_written         text,
  topographic_position_as_written   text,
  topographic_position_normalized   text,
  topographic_position_vocabulary   text,
  longitudinal_profile_as_written   text,
  contour_position_as_written       text,
  confinement_as_written            text,
  lateral_flow_as_written           text,
  lateral_flow_normalized           text,
  lateral_flow_vocabulary           text,
  light_at_ground_class_as_written  text,
  light_at_ground_normalized_class  text,
  light_at_ground_vocabulary        text,
  light_at_ground_method            text,
  geology_as_written                text,
  geology_source_kind               text CHECK (geology_source_kind IN ('FIELD_OBSERVATION', 'MAP', 'DOCUMENT', 'GEODATA', 'OTHER')),
  geology_source_reference          text,
  geology_confidence                text CHECK (geology_confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  remarks_raw                       text,
  confidence                        text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  recorded_at                       timestamptz NOT NULL DEFAULT now(),
  recorded_by                       uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id                     uuid UNIQUE,
  supersede_reason                  text,
  superseded_at                     timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (management_unit_version_id, property_id) REFERENCES core.management_unit_version (id, property_id),
  FOREIGN KEY (field_visit_id, property_id) REFERENCES core.field_visit (id, property_id),
  FOREIGN KEY (field_visit_revision_id, field_visit_id) REFERENCES core.field_visit_revision (id, visit_id),
  FOREIGN KEY (soil_observation_id, property_id) REFERENCES core.soil_observation (id, property_id),
  CONSTRAINT site_topography_supersedes_fk FOREIGN KEY (supersedes_id, property_id) REFERENCES core.site_topography_observation (id, property_id),
  UNIQUE (id, property_id),
  CONSTRAINT site_topography_field_needs_revision CHECK (source_kind NOT IN ('FIELD_OBSERVATION', 'FIELD_MEASUREMENT') OR field_visit_revision_id IS NOT NULL),
  CONSTRAINT site_topography_revision_needs_visit CHECK (field_visit_revision_id IS NULL OR field_visit_id IS NOT NULL),
  CONSTRAINT site_topography_document_not_visit CHECK (source_kind <> 'DOCUMENT_TRANSCRIPTION' OR (field_visit_id IS NULL AND field_visit_revision_id IS NULL)),
  CONSTRAINT site_topography_non_field_source CHECK (source_kind IN ('FIELD_OBSERVATION', 'FIELD_MEASUREMENT') OR source_attachment_id IS NOT NULL OR source_locator IS NOT NULL),
  CONSTRAINT site_topography_dated CHECK (num_nonnulls(observed_on, date_as_written, field_visit_revision_id) >= 1),
  CONSTRAINT site_topography_crs CHECK (CASE coordinate_crs_status
      WHEN 'UNKNOWN' THEN coordinate_crs_epsg IS NULL AND coordinate_crs_as_written IS NULL
      WHEN 'AS_WRITTEN_IN_SOURCE' THEN coordinate_crs_epsg IS NULL AND coalesce(length(btrim(coordinate_crs_as_written)), 0) > 0
      ELSE coordinate_crs_epsg IS NOT NULL AND coalesce(length(btrim(coordinate_crs_evidence)), 0) > 0 END),
  CONSTRAINT site_topography_altitude CHECK (altitude_value IS NULL OR (altitude_unit IS NOT NULL AND altitude_method IS NOT NULL AND altitude_method <> 'UNKNOWN')),
  CONSTRAINT site_topography_slope CHECK (slope_value IS NULL OR (slope_unit IS NOT NULL AND slope_method IS NOT NULL)),
  CONSTRAINT site_topography_aspect CHECK (aspect_azimuth_value IS NULL OR (aspect_azimuth_unit IS NOT NULL AND aspect_method IS NOT NULL
      AND aspect_azimuth_value >= 0 AND aspect_azimuth_value < CASE aspect_azimuth_unit WHEN 'gon' THEN 400 ELSE 360 END)),
  CONSTRAINT site_topography_aspect_rule CHECK (aspect_method IS DISTINCT FROM 'NORMALIZED_FROM_CLASS'
      OR (aspect_as_written IS NOT NULL AND coalesce(length(btrim(aspect_normalization_rule)), 0) > 0)),
  CONSTRAINT site_topography_position_normalized CHECK (topographic_position_normalized IS NULL
      OR (coalesce(topographic_position_vocabulary ~ '^[a-z][a-z0-9_.-]*@[0-9A-Za-z_.-]+$', false) AND (topographic_position_as_written IS NOT NULL OR slope_position_as_written IS NOT NULL))),
  CONSTRAINT site_topography_lateral_flow_normalized CHECK (lateral_flow_normalized IS NULL
      OR (coalesce(lateral_flow_vocabulary ~ '^[a-z][a-z0-9_.-]*@[0-9A-Za-z_.-]+$', false) AND lateral_flow_as_written IS NOT NULL)),
  CONSTRAINT site_topography_light_normalized CHECK (light_at_ground_normalized_class IS NULL
      OR (coalesce(light_at_ground_vocabulary ~ '^[a-z][a-z0-9_.-]*@[0-9A-Za-z_.-]+$', false) AND light_at_ground_class_as_written IS NOT NULL)),
  CONSTRAINT site_topography_geology CHECK (geology_as_written IS NULL OR (geology_source_kind IS NOT NULL AND geology_confidence IS NOT NULL)),
  CONSTRAINT site_topography_geology_source CHECK (geology_source_kind IS NULL OR geology_source_kind IN ('FIELD_OBSERVATION', 'OTHER')
      OR coalesce(length(btrim(geology_source_reference)), 0) > 0),
  CONSTRAINT site_topography_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT site_topography_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX site_topography_mu_version_idx ON core.site_topography_observation (management_unit_version_id);
CREATE INDEX site_topography_visit_revision_idx ON core.site_topography_observation (field_visit_revision_id);
COMMENT ON TABLE core.site_topography_observation IS 'Variables topographiques et stationnelles observées au point du relevé (pente, altitude, exposition, situation, profil, courbes de niveau, confinement, circulations latérales, éclairement au sol, géologie). Observation, jamais diagnostic stationnel.';
COMMENT ON COLUMN core.site_topography_observation.slope_value IS 'Pente au point d''observation ; distincte de la pente de placette d''inventaire (inv.plot_revision), jamais recopiée.';
COMMENT ON COLUMN core.site_topography_observation.aspect_azimuth_value IS 'Azimut seulement s''il est relevé, ou normalisé depuis la classe écrite avec une règle tracée (aspect_normalization_rule).';
COMMENT ON COLUMN core.site_topography_observation.lateral_flow_as_written IS 'Bilan des circulations latérales tel qu''écrit (− / 0 / + sur la fiche) ; légende non établie, aucune interprétation hydrologique.';
COMMENT ON COLUMN core.site_topography_observation.light_at_ground_class_as_written IS 'Éclairement direct au sol ESTIMÉ sur le site (> 80 %, 20 à 80 %, < 20 %, nul). Sans rapport avec la préférence lumineuse d''un taxon.';
COMMENT ON COLUMN core.site_topography_observation.confinement_as_written IS 'Confinement tel qu''écrit ; signification quantitative non établie, aucune valeur dérivée.';
COMMENT ON COLUMN core.site_topography_observation.coordinate_crs_status IS 'X / Y de la fiche tels qu''écrits ; système de coordonnées UNKNOWN tant qu''il n''est pas établi ; aucune conversion.';

-- Géomorphologie à plusieurs échelles (une ligne par forme × échelle cochée) -----------------------------------------
CREATE TABLE core.site_geomorphology_observation (
  id                              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lineage_id                      uuid NOT NULL,
  organization_id                 uuid NOT NULL,
  property_id                     uuid NOT NULL,
  site_topography_observation_id  uuid NOT NULL,
  parent_lineage_id               uuid NOT NULL,
  form_as_written                 text NOT NULL CHECK (length(btrim(form_as_written)) > 0),
  observation_scale_as_written    text,
  form_normalized_code            text,
  form_vocabulary                 text,
  notes_raw                       text,
  confidence                      text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  recorded_at                     timestamptz NOT NULL DEFAULT now(),
  recorded_by                     uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id                   uuid UNIQUE REFERENCES core.site_geomorphology_observation(id),
  supersede_reason                text,
  superseded_at                   timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (site_topography_observation_id, property_id) REFERENCES core.site_topography_observation (id, property_id),
  CONSTRAINT site_geomorphology_normalized CHECK (form_normalized_code IS NULL OR coalesce(form_vocabulary ~ '^[a-z][a-z0-9_.-]*@[0-9A-Za-z_.-]+$', false)),
  CONSTRAINT site_geomorphology_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT site_geomorphology_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX site_geomorphology_topography_idx ON core.site_geomorphology_observation (site_topography_observation_id);
COMMENT ON TABLE core.site_geomorphology_observation IS 'Forme géomorphologique telle qu''écrite et échelle d''observation telle qu''écrite (dam, hm, km) ; plusieurs lignes par relevé ; aucun référentiel figé.';

-- Insertion : lignée, contrôles de même organisation, parent actif, correction ----------------------------------------
-- SECURITY DEFINER (pose superseded_at, lit membres et pièces). Les tampons d'auteur (déclaration) sont dans une
-- fonction SANS SECURITY DEFINER (current_user doit y être le rôle appelant ; leçon D2a).
CREATE FUNCTION core.before_soil_record() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE j jsonb := to_jsonb(NEW); old jsonb; parent jsonb; parent_table text; parent_col text; prev_reason text := current_setting('app.change_reason', true);
BEGIN
  IF NEW.superseded_at IS NOT NULL THEN
    RAISE EXCEPTION 'core.% : superseded_at est posé par la base, jamais fourni', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  IF TG_TABLE_NAME IN ('soil_observation', 'site_topography_observation') THEN
    IF (j ->> 'source_attachment_id') IS NOT NULL AND NOT EXISTS (
         SELECT 1 FROM core.attachment a WHERE a.id = (j ->> 'source_attachment_id')::uuid AND a.organization_id = NEW.organization_id) THEN
      RAISE EXCEPTION 'core.% : pièce source hors de l''organisation', TG_TABLE_NAME USING ERRCODE = '42501';
    END IF;
    IF (j ->> 'operator_user_id') IS NOT NULL AND NOT EXISTS (
         SELECT 1 FROM core.membership m WHERE m.user_id = (j ->> 'operator_user_id')::uuid AND m.organization_id = NEW.organization_id) THEN
      RAISE EXCEPTION 'core.% : opérateur hors de l''organisation', TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    IF (j ->> 'soil_observation_id') IS NOT NULL AND NOT EXISTS (
         SELECT 1 FROM core.soil_observation s WHERE s.id = (j ->> 'soil_observation_id')::uuid AND s.superseded_at IS NULL) THEN
      RAISE EXCEPTION 'core.% : observation de sol absente ou remplacée', TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
  ELSE
    IF TG_TABLE_NAME = 'site_geomorphology_observation' THEN
      parent_table := 'site_topography_observation'; parent_col := 'site_topography_observation_id';
    ELSE
      parent_table := 'soil_observation'; parent_col := 'soil_observation_id';
    END IF;
    EXECUTE format('SELECT to_jsonb(x) FROM core.%I x WHERE x.id = $1', parent_table) INTO parent USING (j ->> parent_col)::uuid;
    IF parent IS NULL THEN
      RAISE EXCEPTION 'core.% : enregistrement parent % absent (aucun enregistrement orphelin)', TG_TABLE_NAME, j ->> parent_col USING ERRCODE = '23503';
    END IF;
    IF parent ->> 'superseded_at' IS NOT NULL THEN
      RAISE EXCEPTION 'core.% : enregistrement parent remplacé (rattacher à l''enregistrement actif)', TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    NEW := jsonb_populate_record(NEW, jsonb_build_object('parent_lineage_id', parent ->> 'lineage_id'));
    IF (j ->> 'soil_horizon_id') IS NOT NULL AND NOT EXISTS (
         SELECT 1 FROM core.soil_horizon h WHERE h.id = (j ->> 'soil_horizon_id')::uuid AND h.parent_lineage_id = (parent ->> 'lineage_id')::uuid
            AND h.superseded_at IS NULL) THEN
      RAISE EXCEPTION 'core.% : horizon absent, remplacé ou d''une autre observation', TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
  END IF;
  -- Lignée : un nouvel enregistrement ouvre sa lignée ; une correction hérite de celle de l'enregistrement remplacé.
  IF NEW.supersedes_id IS NULL THEN
    NEW.lineage_id := NEW.id;
  ELSIF coalesce(length(btrim(NEW.supersede_reason)), 0) = 0 THEN
    RAISE EXCEPTION 'core.% : correction sans motif', TG_TABLE_NAME USING ERRCODE = '23514';
  ELSE
    EXECUTE format('SELECT to_jsonb(x) FROM core.%I x WHERE x.id = $1 FOR UPDATE', TG_TABLE_NAME) INTO old USING NEW.supersedes_id;
    IF old IS NULL THEN
      RAISE EXCEPTION 'core.% : enregistrement remplacé % absent', TG_TABLE_NAME, NEW.supersedes_id USING ERRCODE = '23503';
    END IF;
    IF old ->> 'superseded_at' IS NOT NULL THEN
      RAISE EXCEPTION 'core.% : l''enregistrement % est déjà remplacé', TG_TABLE_NAME, NEW.supersedes_id USING ERRCODE = '23514';
    END IF;
    IF old ->> 'property_id' <> NEW.property_id::text OR old ->> 'organization_id' <> NEW.organization_id::text
       OR (old ? 'parent_lineage_id' AND old ->> 'parent_lineage_id' IS DISTINCT FROM to_jsonb(NEW) ->> 'parent_lineage_id') THEN
      RAISE EXCEPTION 'core.% : une correction reste dans la même propriété et la même observation', TG_TABLE_NAME USING ERRCODE = '23514';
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

-- Garde : aucune suppression ; seule la clôture d'un enregistrement remplacé (fonction ci-dessus) est permise.
CREATE FUNCTION core.guard_soil_record() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'core.% : suppression interdite (historique)', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  IF coalesce(current_setting('core.soil_supersede_id', true), '') = OLD.id::text
     AND OLD.superseded_at IS NULL AND NEW.superseded_at IS NOT NULL
     AND (to_jsonb(OLD) - 'superseded_at') = (to_jsonb(NEW) - 'superseded_at') THEN
    RETURN NEW;
  END IF;
  RAISE EXCEPTION 'core.% : donnée immuable (correction = nouvel enregistrement qui cite celui qu''il remplace)', TG_TABLE_NAME USING ERRCODE = '42501';
END $$;

-- Déclaration de représentativité : auteur et date posés par la base pour l'application (jamais déclaratifs).
CREATE FUNCTION core.stamp_soil_declaration() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF NEW.representativeness_status NOT IN ('POINT_ONLY', 'UNKNOWN') AND current_user = 'foret_app' THEN
    IF app.current_user_id() IS NULL THEN
      RAISE EXCEPTION 'core.soil_observation : représentativité déclarée sans utilisateur identifié' USING ERRCODE = '42501';
    END IF;
    NEW.representativeness_declared_by := app.current_user_id();
    NEW.representativeness_declared_at := now();
  END IF;
  RETURN NEW;
END $$;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement',
                           'site_topography_observation', 'site_geomorphology_observation'] LOOP
    EXECUTE format('CREATE TRIGGER %1$s_a_stamp BEFORE INSERT ON core.%1$I FOR EACH ROW EXECUTE FUNCTION core.stamp_recorded()', t);
    EXECUTE format('CREATE TRIGGER %1$s_b_before BEFORE INSERT ON core.%1$I FOR EACH ROW EXECUTE FUNCTION core.before_soil_record()', t);
    EXECUTE format('CREATE TRIGGER %1$s_guard BEFORE UPDATE OR DELETE ON core.%1$I FOR EACH ROW EXECUTE FUNCTION core.guard_soil_record()', t);
    EXECUTE format('ALTER TABLE core.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE core.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY tenant_read ON core.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id))', t);
    EXECUTE format('CREATE POLICY tenant_insert ON core.%I FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
    EXECUTE format('CREATE POLICY tenant_update ON core.%I FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write'')) WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
    EXECUTE format('CREATE POLICY tenant_delete ON core.%I FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage())', t);
    EXECUTE format('CREATE POLICY owner_all ON core.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', t);
    -- Ajout seul pour l'application (patron D1b / D2a) : la clôture par correction passe par le trigger SECURITY DEFINER.
    EXECUTE format('GRANT SELECT, INSERT ON core.%I TO foret_app', t);
    EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON core.%1$I FOR EACH ROW EXECUTE FUNCTION audit.capture()', t);
  END LOOP;
END $$;
-- Ordre des triggers BEFORE (alphabétique) : a_stamp, a_validation, b_before, guard.
CREATE TRIGGER soil_observation_a_validation BEFORE INSERT ON core.soil_observation FOR EACH ROW EXECUTE FUNCTION core.stamp_soil_declaration();

-- Lectures (SECURITY INVOKER) : enregistrements actifs, rattachés par lignée à l'observation courante ------------------
CREATE VIEW core.soil_observation_current WITH (security_invoker = true) AS
  SELECT o.* FROM core.soil_observation o WHERE o.superseded_at IS NULL;
CREATE VIEW core.soil_horizon_current WITH (security_invoker = true) AS
  SELECT o.id AS current_soil_observation_id, h.*
    FROM core.soil_horizon h JOIN core.soil_observation o ON o.lineage_id = h.parent_lineage_id AND o.superseded_at IS NULL
   WHERE h.superseded_at IS NULL;
CREATE VIEW core.site_topography_current WITH (security_invoker = true) AS
  SELECT t.* FROM core.site_topography_observation t WHERE t.superseded_at IS NULL;
GRANT SELECT ON core.soil_observation_current, core.soil_horizon_current, core.site_topography_current TO foret_app;

-- Pièces jointes : remplacement ADDITIF du contrôle générique. Cas D1b et D2a repris à l'identique ; six objets C1 ajoutés.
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
                            'site_topography_observation', 'site_geomorphology_observation') THEN
    EXECUTE format('SELECT EXISTS (SELECT 1 FROM core.%I x WHERE x.id = $1 AND x.organization_id = $2)', NEW.entity_type)
      INTO found_org USING NEW.entity_id, NEW.organization_id;
    IF NOT found_org THEN
      RAISE EXCEPTION 'Lien de pièce jointe : objet % % introuvable dans l''organisation %', NEW.entity_type, NEW.entity_id, NEW.organization_id USING ERRCODE = '23503';
    END IF;
  END IF;
  RETURN NEW;
END $$;

RESET ROLE;
