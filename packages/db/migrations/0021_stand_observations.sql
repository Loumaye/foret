-- 0021 — 5D-D2a. Observations de peuplement : état daté d'une version d'UG, composition, régénération, sanitaire,
-- qualité, observations typées (stabilité observée, sous-étage, trouées), bois mort, événements « arbre d'avenir ».
-- Conception : docs/step-5/5D_D2_PEUPLEMENT_INVENTAIRE.md ; implémentation : docs/step-5/5D_D2A_IMPLEMENTATION.md.
--
-- Ce lot DÉCRIT, il ne juge pas : aucun diagnostic (D3), aucune recommandation, aucune décision, aucun calcul de
-- métrique. Aucune donnée métier n'est créée. Aucune table existante n'est modifiée ; seule la fonction générique de
-- contrôle des pièces jointes (core.check_attachment_link_org, D1-17) est remplacée de façon ADDITIVE : les trois
-- cas D1b sont repris à l'identique et les huit nouveaux types d'objet D2a sont ajoutés.
--
-- Règles (contrôlées par la base) :
--   * tout état est rattaché à une VERSION d'UG (core.management_unit_version), jamais à l'UG seule ;
--   * une donnée de terrain (source_kind = FIELD_OBSERVATION) exige une révision de visite (core.field_visit_revision) ;
--     une donnée documentaire, importée ou déclarée peut ne pas en avoir ;
--   * même propriété (donc même organisation) pour l'état, la version d'UG, la visite, la campagne et les observations
--     filles : clés étrangères composites (…, property_id) ; pièces jointes et mesures citées : contrôle de trigger ;
--   * ajout seul pour l'application (SELECT, INSERT) ; aucune suppression ; une correction de saisie est un NOUVEL
--     enregistrement qui cite celui qu'il remplace (supersedes_id + motif) ; la base clôt l'ancien (superseded_at) ;
--     une nouvelle observation de terrain est un nouvel état (2026, 2031…), jamais une correction ;
--   * tel qu'écrit ≠ normalisé : les colonnes *_as_written conservent la source ; les normalisations sont facultatives
--     et citent leur vocabulaire versionné (D-9 ouverte) ;
--   * 0 est une vraie valeur ; l'absence de mesure est NULL avec un statut explicite (NOT_MEASURED / UNKNOWN) ;
--   * une validation humaine n'est jamais déclarative : la base pose l'auteur et la date (HUMAN_VALIDATED).

SET ROLE foret_owner;

-- État de peuplement -----------------------------------------------------------------------------------------------
CREATE TABLE inv.stand_state (
  id                           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id              uuid NOT NULL,
  property_id                  uuid NOT NULL,
  management_unit_version_id   uuid NOT NULL,
  field_visit_id               uuid,
  field_visit_revision_id      uuid,
  inventory_campaign_id        uuid,
  source_kind                  text NOT NULL CHECK (source_kind IN ('FIELD_OBSERVATION', 'HISTORICAL_IMPORT', 'DOCUMENTARY', 'USER_DECLARED',
                                                                    'DERIVED_FROM_EXISTING_RECORD', 'OTHER')),
  source_attachment_id         uuid REFERENCES core.attachment(id),
  source_locator               text CHECK (source_locator IS NULL OR length(btrim(source_locator)) > 0),
  source_record_ref            jsonb CHECK (source_record_ref IS NULL OR jsonb_typeof(source_record_ref) = 'object'),
  observed_on                  date,
  period_start                 date,
  period_end                   date,
  date_as_written              text,
  operator_as_written          text,
  origin_as_written            text,
  origin_normalized            text,
  treatment_as_written         text,
  treatment_normalized         text,
  structure_as_written         text,
  structure_normalized         text,
  development_stage_as_written text,
  development_stage_normalized text,
  normalization_vocabulary     text CHECK (normalization_vocabulary IS NULL OR normalization_vocabulary ~ '^[a-z][a-z0-9_.-]*@[0-9A-Za-z_.-]+$'),
  age_status                   text NOT NULL DEFAULT 'NOT_ASSESSED' CHECK (age_status IN ('KNOWN', 'ESTIMATED', 'RANGE', 'UNKNOWN', 'NOT_ASSESSED')),
  age_years                    numeric(6, 1) CHECK (age_years >= 0),
  age_min_years                numeric(6, 1) CHECK (age_min_years >= 0),
  age_max_years                numeric(6, 1) CHECK (age_max_years >= 0),
  age_source_as_written        text,
  age_method                   text,
  heterogeneity_as_written     text,
  notes_raw                    text,
  confidence                   text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  validation_status            text NOT NULL DEFAULT 'UNREVIEWED' CHECK (validation_status IN ('UNREVIEWED', 'HUMAN_VALIDATED')),
  validated_by                 uuid REFERENCES core.app_user(id),
  validated_at                 timestamptz,
  recorded_at                  timestamptz NOT NULL DEFAULT now(),
  recorded_by                  uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id                uuid UNIQUE,
  supersede_reason             text,
  superseded_at                timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (management_unit_version_id, property_id) REFERENCES core.management_unit_version (id, property_id),
  FOREIGN KEY (field_visit_id, property_id) REFERENCES core.field_visit (id, property_id),
  FOREIGN KEY (field_visit_revision_id, field_visit_id) REFERENCES core.field_visit_revision (id, visit_id),
  FOREIGN KEY (inventory_campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  CONSTRAINT stand_state_supersedes_fk FOREIGN KEY (supersedes_id, property_id) REFERENCES inv.stand_state (id, property_id),
  UNIQUE (id, property_id),
  CONSTRAINT stand_state_field_needs_revision CHECK (source_kind <> 'FIELD_OBSERVATION' OR field_visit_revision_id IS NOT NULL),
  CONSTRAINT stand_state_revision_needs_visit CHECK (field_visit_revision_id IS NULL OR field_visit_id IS NOT NULL),
  CONSTRAINT stand_state_import_locator CHECK (source_kind <> 'HISTORICAL_IMPORT' OR source_locator IS NOT NULL),
  CONSTRAINT stand_state_document_source CHECK (source_kind <> 'DOCUMENTARY' OR num_nonnulls(source_attachment_id, source_locator) >= 1),
  CONSTRAINT stand_state_derived_ref CHECK (source_kind <> 'DERIVED_FROM_EXISTING_RECORD' OR source_record_ref IS NOT NULL),
  CONSTRAINT stand_state_dated CHECK (num_nonnulls(observed_on, period_start, date_as_written, field_visit_revision_id) >= 1),
  CONSTRAINT stand_state_period CHECK (period_end IS NULL OR period_start IS NULL OR period_end >= period_start),
  CONSTRAINT stand_state_normalization_vocabulary CHECK (num_nonnulls(origin_normalized, treatment_normalized, structure_normalized,
                                                                      development_stage_normalized) = 0 OR normalization_vocabulary IS NOT NULL),
  CONSTRAINT stand_state_age CHECK (CASE age_status
      WHEN 'KNOWN' THEN age_years IS NOT NULL AND age_min_years IS NULL AND age_max_years IS NULL
      WHEN 'ESTIMATED' THEN age_years IS NOT NULL AND age_min_years IS NULL AND age_max_years IS NULL AND coalesce(length(btrim(age_method)), 0) > 0
      WHEN 'RANGE' THEN age_years IS NULL AND age_min_years IS NOT NULL AND age_max_years IS NOT NULL AND age_min_years <= age_max_years
      ELSE num_nonnulls(age_years, age_min_years, age_max_years) = 0 END),
  CONSTRAINT stand_state_validation CHECK ((validation_status = 'HUMAN_VALIDATED') = (validated_by IS NOT NULL AND validated_at IS NOT NULL)),
  CONSTRAINT stand_state_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT stand_state_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX stand_state_mu_version_idx ON inv.stand_state (management_unit_version_id);
CREATE INDEX stand_state_visit_revision_idx ON inv.stand_state (field_visit_revision_id);
CREATE INDEX stand_state_property_idx ON inv.stand_state (property_id);
CREATE INDEX stand_state_campaign_idx ON inv.stand_state (inventory_campaign_id);
COMMENT ON TABLE inv.stand_state IS 'État OBSERVÉ / DÉCLARÉ d''un peuplement pour une version d''UG à une date ou période. Ni diagnostic, ni recommandation. Un nouvel état ne remplace pas l''ancien ; seule une correction (supersedes_id) le clôt.';
COMMENT ON COLUMN inv.stand_state.management_unit_version_id IS 'Version d''UG (D1b) : obligatoire ; jamais l''UG seule. Après une succession, l''état reste sur l''ancienne version (aucune recopie).';
COMMENT ON COLUMN inv.stand_state.field_visit_revision_id IS 'Révision de visite : obligatoire si source_kind = FIELD_OBSERVATION ; facultative pour une source documentaire, importée ou déclarée.';
COMMENT ON COLUMN inv.stand_state.source_kind IS 'Nature de la source (terrain, import historique, document, déclaration…) ; distincte de la confiance.';
COMMENT ON COLUMN inv.stand_state.structure_as_written IS 'Structure telle qu''écrite (source). structure_normalized est facultative et cite normalization_vocabulary (D-9 ouverte).';
COMMENT ON COLUMN inv.stand_state.development_stage_as_written IS 'Stade tel qu''écrit (source) ; aucun référentiel unique imposé (D-9).';
COMMENT ON COLUMN inv.stand_state.age_status IS 'KNOWN / ESTIMATED (méthode obligatoire) / RANGE (min–max) / UNKNOWN / NOT_ASSESSED ; âge en années.';
COMMENT ON COLUMN inv.stand_state.notes_raw IS 'Texte source brut, jamais réécrit ; une interprétation s''ajoute à côté (observations typées), jamais à la place.';
COMMENT ON COLUMN inv.stand_state.validation_status IS 'HUMAN_VALIDATED : auteur et date posés par la base (jamais déclaratifs pour l''application).';

-- Colonnes communes des observations filles (rattachées à un état actif) ------------------------------------------
--   id, organization_id, property_id, stand_state_id (même propriété), confidence, notes_raw, recorded_at,
--   recorded_by, supersedes_id / supersede_reason / superseded_at (correction tracée, même état).

CREATE TABLE inv.stand_composition_entry (
  id                        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id           uuid NOT NULL,
  property_id               uuid NOT NULL,
  stand_state_id            uuid NOT NULL,
  species_label_as_written  text NOT NULL CHECK (length(btrim(species_label_as_written)) > 0),
  species_label_id          uuid,
  forestry_species_code     text REFERENCES ref.species(stable_code),
  canonical_taxon_reference text CHECK (canonical_taxon_reference IS NULL OR canonical_taxon_reference IN ('TAXREF')),
  canonical_taxon_version   text,
  canonical_taxon_id        text CHECK (canonical_taxon_id IS NULL OR canonical_taxon_id ~ '^[0-9]+$'),
  role                      text NOT NULL CHECK (role IN ('MAIN', 'SECONDARY', 'SCATTERED', 'UNDERSTOREY', 'REGENERATION', 'OTHER', 'UNKNOWN')),
  value_status              text NOT NULL CHECK (value_status IN ('VALUE', 'NOT_MEASURED', 'UNKNOWN')),
  proportion_value          numeric(9, 4) CHECK (proportion_value >= 0),
  proportion_unit           text REFERENCES ref.unit(code) CHECK (proportion_unit IS NULL OR proportion_unit IN ('pct', 'ratio')),
  proportion_basis          text CHECK (proportion_basis IN ('STEM_COUNT', 'BASAL_AREA', 'VOLUME', 'CANOPY_COVER', 'VISUAL_ESTIMATE', 'OTHER')),
  method                    text,
  confidence                text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  notes_raw                 text,
  recorded_at               timestamptz NOT NULL DEFAULT now(),
  recorded_by               uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id             uuid UNIQUE REFERENCES inv.stand_composition_entry(id),
  supersede_reason          text,
  superseded_at             timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (stand_state_id, property_id) REFERENCES inv.stand_state (id, property_id),
  FOREIGN KEY (species_label_id, organization_id) REFERENCES inv.species_label (id, organization_id),
  CONSTRAINT stand_composition_value CHECK ((value_status = 'VALUE') = (proportion_value IS NOT NULL)),
  CONSTRAINT stand_composition_basis CHECK (proportion_value IS NULL OR (proportion_basis IS NOT NULL AND proportion_unit IS NOT NULL
                                                                      AND coalesce(length(btrim(method)), 0) > 0)),
  CONSTRAINT stand_composition_range CHECK (proportion_value IS NULL OR (proportion_unit = 'pct' AND proportion_value <= 100)
                                                                     OR (proportion_unit = 'ratio' AND proportion_value <= 1)),
  CONSTRAINT stand_composition_taxon CHECK (num_nonnulls(canonical_taxon_reference, canonical_taxon_version, canonical_taxon_id) IN (0, 3)),
  CONSTRAINT stand_composition_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT stand_composition_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX stand_composition_entry_state_idx ON inv.stand_composition_entry (stand_state_id);
COMMENT ON COLUMN inv.stand_composition_entry.species_label_as_written IS 'Libellé source, jamais remplacé. Trois notions distinctes : libellé source / taxon botanique canonique (canonical_taxon_*) / essence forestière (forestry_species_code → ref.species).';
COMMENT ON COLUMN inv.stand_composition_entry.proportion_basis IS 'Base obligatoire de toute proportion (tiges, surface terrière, volume, couvert, estimation visuelle…) ; deux bases ne sont jamais additionnées ni comparées.';
COMMENT ON COLUMN inv.stand_composition_entry.role IS 'Rôle dans le peuplement (vocabulaire extensible), pas une classification botanique.';

CREATE TABLE inv.stand_regeneration_observation (
  id                        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id           uuid NOT NULL,
  property_id               uuid NOT NULL,
  stand_state_id            uuid NOT NULL,
  species_label_as_written  text CHECK (species_label_as_written IS NULL OR length(btrim(species_label_as_written)) > 0),
  species_label_id          uuid,
  forestry_species_code     text REFERENCES ref.species(stable_code),
  canonical_taxon_reference text CHECK (canonical_taxon_reference IS NULL OR canonical_taxon_reference IN ('TAXREF')),
  canonical_taxon_version   text,
  canonical_taxon_id        text CHECK (canonical_taxon_id IS NULL OR canonical_taxon_id ~ '^[0-9]+$'),
  origin                    text NOT NULL DEFAULT 'UNKNOWN' CHECK (origin IN ('SEED', 'SPROUT', 'PLANTED', 'MIXED', 'UNKNOWN')),
  height_class_as_written   text,
  height_min_m              numeric(6, 2) CHECK (height_min_m >= 0),
  height_max_m              numeric(6, 2) CHECK (height_max_m >= 0),
  density_status            text NOT NULL CHECK (density_status IN ('VALUE', 'NOT_MEASURED', 'UNKNOWN')),
  density_value             numeric(12, 3) CHECK (density_value >= 0),
  density_unit              text REFERENCES ref.unit(code) CHECK (density_unit IS NULL OR density_unit IN ('stems_ha', 'stems_m2', 'count')),
  density_nature            text CHECK (density_nature IN ('MEASURED', 'COUNTED', 'ESTIMATED', 'DECLARED')),
  density_method            text,
  distribution_as_written   text,
  quality_as_written        text,
  damage_as_written         text,
  cover_pct                 numeric(5, 2) CHECK (cover_pct >= 0 AND cover_pct <= 100),
  cover_method              text,
  confidence                text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  notes_raw                 text,
  recorded_at               timestamptz NOT NULL DEFAULT now(),
  recorded_by               uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id             uuid UNIQUE REFERENCES inv.stand_regeneration_observation(id),
  supersede_reason          text,
  superseded_at             timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (stand_state_id, property_id) REFERENCES inv.stand_state (id, property_id),
  FOREIGN KEY (species_label_id, organization_id) REFERENCES inv.species_label (id, organization_id),
  CONSTRAINT stand_regeneration_density CHECK ((density_status = 'VALUE') = (density_value IS NOT NULL)),
  CONSTRAINT stand_regeneration_density_method CHECK (density_value IS NULL OR (density_unit IS NOT NULL AND density_nature IS NOT NULL
                                                                                AND coalesce(length(btrim(density_method)), 0) > 0)),
  CONSTRAINT stand_regeneration_cover_method CHECK (cover_pct IS NULL OR coalesce(length(btrim(cover_method)), 0) > 0),
  CONSTRAINT stand_regeneration_height CHECK (height_min_m IS NULL OR height_max_m IS NULL OR height_min_m <= height_max_m),
  CONSTRAINT stand_regeneration_taxon CHECK (num_nonnulls(canonical_taxon_reference, canonical_taxon_version, canonical_taxon_id) IN (0, 3)),
  CONSTRAINT stand_regeneration_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT stand_regeneration_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX stand_regeneration_observation_state_idx ON inv.stand_regeneration_observation (stand_state_id);
COMMENT ON COLUMN inv.stand_regeneration_observation.density_nature IS 'Une densité chiffrée exige sa nature (mesurée, comptée, estimée, déclarée), son unité et sa méthode ; 0 est une vraie valeur, l''absence de mesure est NOT_MEASURED.';

CREATE TABLE inv.stand_health_observation (
  id                          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id             uuid NOT NULL,
  property_id                 uuid NOT NULL,
  stand_state_id              uuid NOT NULL,
  scope                       text NOT NULL CHECK (scope IN ('TREE', 'PLOT', 'PATCH', 'STAND')),
  species_label_as_written    text,
  symptom_as_written          text NOT NULL CHECK (length(btrim(symptom_as_written)) > 0),
  agent_status                text NOT NULL CHECK (agent_status IN ('AS_WRITTEN', 'SUSPECTED', 'UNKNOWN')),
  agent_as_written            text,
  canonical_agent_code        text,
  severity_as_written         text,
  affected_status             text NOT NULL CHECK (affected_status IN ('VALUE', 'NOT_MEASURED', 'UNKNOWN')),
  affected_proportion_value   numeric(9, 4) CHECK (affected_proportion_value >= 0),
  affected_proportion_unit    text REFERENCES ref.unit(code) CHECK (affected_proportion_unit IS NULL OR affected_proportion_unit IN ('pct', 'ratio')),
  affected_proportion_basis   text CHECK (affected_proportion_basis IN ('STEM_COUNT', 'BASAL_AREA', 'VOLUME', 'CANOPY_COVER', 'VISUAL_ESTIMATE', 'OTHER')),
  mortality_observed          boolean,
  vigor_as_written            text,
  method                      text,
  confidence                  text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  notes_raw                   text,
  recorded_at                 timestamptz NOT NULL DEFAULT now(),
  recorded_by                 uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id               uuid UNIQUE REFERENCES inv.stand_health_observation(id),
  supersede_reason            text,
  superseded_at               timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (stand_state_id, property_id) REFERENCES inv.stand_state (id, property_id),
  CONSTRAINT stand_health_agent CHECK ((agent_status = 'UNKNOWN') = (agent_as_written IS NULL)),
  CONSTRAINT stand_health_canonical_agent CHECK (canonical_agent_code IS NULL OR agent_status <> 'UNKNOWN'),
  CONSTRAINT stand_health_affected CHECK ((affected_status = 'VALUE') = (affected_proportion_value IS NOT NULL)),
  CONSTRAINT stand_health_affected_basis CHECK (affected_proportion_value IS NULL OR (affected_proportion_unit IS NOT NULL AND affected_proportion_basis IS NOT NULL)),
  CONSTRAINT stand_health_affected_range CHECK (affected_proportion_value IS NULL OR (affected_proportion_unit = 'pct' AND affected_proportion_value <= 100)
                                                                               OR (affected_proportion_unit = 'ratio' AND affected_proportion_value <= 1)),
  CONSTRAINT stand_health_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT stand_health_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX stand_health_observation_state_idx ON inv.stand_health_observation (stand_state_id);
COMMENT ON TABLE inv.stand_health_observation IS 'Sanitaire OBSERVÉ (symptôme, agent si écrit). Distinct de la qualité technologique (inv.stand_quality_observation). Le diagnostic sanitaire relève de D3.';
COMMENT ON COLUMN inv.stand_health_observation.agent_as_written IS 'Agent tel qu''écrit ; NULL avec agent_status = UNKNOWN s''il est inconnu. Jamais inventé ; canonical_agent_code (vocabulaire futur) interdit si l''agent est inconnu.';

CREATE TABLE inv.stand_quality_observation (
  id                        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id           uuid NOT NULL,
  property_id               uuid NOT NULL,
  stand_state_id            uuid NOT NULL,
  scope                     text NOT NULL CHECK (scope IN ('TREE', 'PLOT', 'SPECIES', 'STAND')),
  species_label_as_written  text,
  quality_value_as_written  text NOT NULL CHECK (length(btrim(quality_value_as_written)) > 0),
  quality_scale_ref         text,
  normalized_value          text,
  defects_as_written        text,
  pruned_height_m           numeric(6, 2) CHECK (pruned_height_m >= 0),
  method                    text,
  confidence                text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  notes_raw                 text,
  recorded_at               timestamptz NOT NULL DEFAULT now(),
  recorded_by               uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id             uuid UNIQUE REFERENCES inv.stand_quality_observation(id),
  supersede_reason          text,
  superseded_at             timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (stand_state_id, property_id) REFERENCES inv.stand_state (id, property_id),
  CONSTRAINT stand_quality_normalized CHECK (normalized_value IS NULL OR quality_scale_ref IS NOT NULL),
  CONSTRAINT stand_quality_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT stand_quality_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX stand_quality_observation_state_idx ON inv.stand_quality_observation (stand_state_id);
COMMENT ON TABLE inv.stand_quality_observation IS 'Qualité technologique OBSERVÉE ; distincte du sanitaire. Aucune échelle imposée (DA-13 ouverte) : normalized_value exige quality_scale_ref.';

-- Observations typées : un petit nombre de phénomènes de même forme (valeur numérique + unité ou classe telle
-- qu'écrite). Choix justifié : stabilité observée, sous-étage et trouées partagent exactement cette forme ; une
-- table par phénomène dupliquerait 15 colonnes. Ce n'est pas un EAV : liste fermée de types (CHECK), colonnes
-- typées, unité de ref.unit, et contraintes par type (le sous-étage seul porte présence et libellés dominants).
CREATE TABLE inv.stand_observation (
  id                         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id            uuid NOT NULL,
  property_id                uuid NOT NULL,
  stand_state_id             uuid NOT NULL,
  observation_type           text NOT NULL CHECK (observation_type IN ('SLENDERNESS', 'WINDTHROW', 'UPROOTING', 'LEAN', 'ROOTING_STABILITY',
                                                                        'UNDERSTOREY', 'GAP', 'OTHER')),
  other_type_as_written      text,
  value_status               text NOT NULL CHECK (value_status IN ('VALUE', 'CLASS_AS_WRITTEN', 'NOT_MEASURED', 'UNKNOWN')),
  value_numeric              numeric(12, 4),
  value_unit                 text REFERENCES ref.unit(code),
  value_class_as_written     text,
  presence                   boolean,
  dominant_labels_as_written text[],
  height_class_as_written    text,
  method                     text,
  confidence                 text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  notes_raw                  text,
  recorded_at                timestamptz NOT NULL DEFAULT now(),
  recorded_by                uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id              uuid UNIQUE REFERENCES inv.stand_observation(id),
  supersede_reason           text,
  superseded_at              timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (stand_state_id, property_id) REFERENCES inv.stand_state (id, property_id),
  CONSTRAINT stand_observation_other CHECK ((observation_type = 'OTHER') = (coalesce(length(btrim(other_type_as_written)), 0) > 0)),
  CONSTRAINT stand_observation_value CHECK (CASE value_status
      WHEN 'VALUE' THEN value_numeric IS NOT NULL AND value_unit IS NOT NULL
      WHEN 'CLASS_AS_WRITTEN' THEN value_numeric IS NULL AND coalesce(length(btrim(value_class_as_written)), 0) > 0
      ELSE value_numeric IS NULL END),
  CONSTRAINT stand_observation_method CHECK (value_numeric IS NULL OR coalesce(length(btrim(method)), 0) > 0),
  CONSTRAINT stand_observation_understorey_only CHECK (observation_type = 'UNDERSTOREY'
                                                       OR num_nonnulls(presence, dominant_labels_as_written, height_class_as_written) = 0),
  -- Une observation n'est pas un jugement : STABLE / INSTABLE relève du diagnostic (D3).
  CONSTRAINT stand_observation_no_judgement CHECK (value_class_as_written IS NULL
                                                   OR upper(btrim(value_class_as_written)) NOT IN ('STABLE', 'INSTABLE', 'UNSTABLE')),
  CONSTRAINT stand_observation_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT stand_observation_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX stand_observation_state_idx ON inv.stand_observation (stand_state_id);
COMMENT ON TABLE inv.stand_observation IS 'Observations typées (stabilité OBSERVÉE : élancement, chablis, déracinement, inclinaison, ancrage ; sous-étage du peuplement ; trouées). Jamais un diagnostic STABLE / INSTABLE (D3). Le sous-étage décrit la structure du peuplement, pas un relevé floristique (B1).';

CREATE TABLE inv.stand_deadwood_observation (
  id                       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id          uuid NOT NULL,
  property_id              uuid NOT NULL,
  stand_state_id           uuid NOT NULL,
  position                 text NOT NULL CHECK (position IN ('STANDING', 'DOWNED', 'UNKNOWN')),
  diameter_cm              numeric(7, 2) CHECK (diameter_cm > 0),
  diameter_class_as_written text,
  count_value              integer CHECK (count_value >= 0),
  volume_value             numeric(12, 3) CHECK (volume_value >= 0),
  volume_unit              text REFERENCES ref.unit(code) CHECK (volume_unit IS NULL OR volume_unit IN ('m3', 'm3_ha')),
  volume_nature            text CHECK (volume_nature IN ('MEASURED', 'ESTIMATED', 'DECLARED')),
  decomposition_stage_as_written text,
  decomposition_scale_ref  text,
  method                   text NOT NULL CHECK (length(btrim(method)) > 0),
  confidence               text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  notes_raw                text,
  recorded_at              timestamptz NOT NULL DEFAULT now(),
  recorded_by              uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id            uuid UNIQUE REFERENCES inv.stand_deadwood_observation(id),
  supersede_reason         text,
  superseded_at            timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (stand_state_id, property_id) REFERENCES inv.stand_state (id, property_id),
  CONSTRAINT stand_deadwood_volume CHECK (volume_value IS NULL OR (volume_unit IS NOT NULL AND volume_nature IS NOT NULL)),
  CONSTRAINT stand_deadwood_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT stand_deadwood_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX stand_deadwood_observation_state_idx ON inv.stand_deadwood_observation (stand_state_id);
COMMENT ON COLUMN inv.stand_deadwood_observation.volume_value IS 'Facultatif : une absence de mesure reste NULL (jamais 0). Aucun volume n''est calculé dans ce lot.';

-- Arbres d'avenir : un événement par changement de statut, jamais de mise à jour du passé.
CREATE TABLE inv.crop_tree_event (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id      uuid NOT NULL,
  property_id          uuid NOT NULL,
  stand_state_id       uuid NOT NULL,
  tree_ref_as_written  text NOT NULL CHECK (length(btrim(tree_ref_as_written)) > 0),
  tree_identity_ref    text,
  tree_measurement_id  uuid REFERENCES inv.tree_measurement(id),
  species_label_as_written text,
  event_status         text NOT NULL CHECK (event_status IN ('CANDIDATE', 'SELECTED', 'REMOVED_FROM_SELECTION', 'OBSERVED_EXISTING', 'OTHER')),
  event_on             date,
  reason_as_written    text,
  marking_as_written   text,
  basis                text NOT NULL CHECK (basis IN ('written_on_sheet', 'document', 'import', 'human_decision')),
  decided_by           uuid REFERENCES core.app_user(id),
  decided_at           timestamptz,
  confidence           text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  notes_raw            text,
  recorded_at          timestamptz NOT NULL DEFAULT now(),
  recorded_by          uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id        uuid UNIQUE REFERENCES inv.crop_tree_event(id),
  supersede_reason     text,
  superseded_at        timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (stand_state_id, property_id) REFERENCES inv.stand_state (id, property_id),
  CONSTRAINT crop_tree_event_other_reason CHECK (event_status <> 'OTHER' OR coalesce(length(btrim(reason_as_written)), 0) > 0),
  CONSTRAINT crop_tree_event_decision CHECK ((basis = 'human_decision') = (decided_by IS NOT NULL AND decided_at IS NOT NULL)),
  CONSTRAINT crop_tree_event_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT crop_tree_event_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX crop_tree_event_state_idx ON inv.crop_tree_event (stand_state_id);
CREATE INDEX crop_tree_event_tree_ref_idx ON inv.crop_tree_event (property_id, tree_ref_as_written);
COMMENT ON COLUMN inv.crop_tree_event.tree_identity_ref IS 'Identité d''arbre suivie entre campagnes : préparée, jamais imposée ni déduite (essence + diamètre ne suffisent pas). Décision ouverte.';

-- Validation humaine posée par la base pour l'application. Fonction SANS SECURITY DEFINER : current_user doit être
-- le rôle appelant (dans une fonction SECURITY DEFINER, current_user serait le propriétaire et le contrôle serait inopérant).
CREATE FUNCTION inv.stamp_stand_validation() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF NEW.validation_status = 'HUMAN_VALIDATED' AND current_user = 'foret_app' THEN
    IF app.current_user_id() IS NULL THEN
      RAISE EXCEPTION 'inv.stand_state : validation humaine sans utilisateur identifié' USING ERRCODE = '42501';
    END IF;
    NEW.validated_by := app.current_user_id();
    NEW.validated_at := now();
  END IF;
  RETURN NEW;
END $$;

-- Insertion : horodatage (core.stamp_recorded, D1b), contrôles de même
-- organisation non exprimables en clé étrangère, état parent actif, correction (clôture de l'enregistrement remplacé).
-- SECURITY DEFINER : seule cette fonction de trigger pose superseded_at (l'application n'a pas le droit UPDATE).
CREATE FUNCTION inv.before_stand_record() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE j jsonb := to_jsonb(NEW); old jsonb; prev_reason text := current_setting('app.change_reason', true);
BEGIN
  IF NEW.superseded_at IS NOT NULL THEN
    RAISE EXCEPTION 'inv.% : superseded_at est posé par la base, jamais fourni', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  IF TG_TABLE_NAME = 'stand_state' THEN
    IF (j ->> 'source_attachment_id') IS NOT NULL AND NOT EXISTS (
         SELECT 1 FROM core.attachment a WHERE a.id = (j ->> 'source_attachment_id')::uuid AND a.organization_id = NEW.organization_id) THEN
      RAISE EXCEPTION 'inv.stand_state : pièce source hors de l''organisation' USING ERRCODE = '42501';
    END IF;
  ELSE
    IF NOT EXISTS (SELECT 1 FROM inv.stand_state s WHERE s.id = (j ->> 'stand_state_id')::uuid AND s.superseded_at IS NULL) THEN
      RAISE EXCEPTION 'inv.% : état de peuplement absent ou remplacé (rattacher à l''enregistrement actif)', TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    IF (j ->> 'species_label_id') IS NOT NULL AND NOT EXISTS (SELECT 1 FROM inv.species_label l WHERE l.id = (j ->> 'species_label_id')::uuid
                                                                 AND l.label_as_written = j ->> 'species_label_as_written') THEN
      RAISE EXCEPTION 'inv.% : le libellé tel qu''écrit doit être celui du libellé cité', TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    IF (j ->> 'tree_measurement_id') IS NOT NULL AND NOT EXISTS (
         SELECT 1 FROM inv.tree_measurement m WHERE m.id = (j ->> 'tree_measurement_id')::uuid AND m.property_id = NEW.property_id) THEN
      RAISE EXCEPTION 'inv.crop_tree_event : mesure d''arbre hors de la propriété' USING ERRCODE = '42501';
    END IF;
  END IF;
  -- Correction : enregistrement remplacé actif, de la même propriété (et du même état pour une observation fille).
  IF NEW.supersedes_id IS NOT NULL AND coalesce(length(btrim(NEW.supersede_reason)), 0) > 0 THEN
    EXECUTE format('SELECT to_jsonb(x) FROM inv.%I x WHERE x.id = $1 FOR UPDATE', TG_TABLE_NAME) INTO old USING NEW.supersedes_id;
    IF old IS NULL THEN
      RAISE EXCEPTION 'inv.% : enregistrement remplacé % absent', TG_TABLE_NAME, NEW.supersedes_id USING ERRCODE = '23503';
    END IF;
    IF old ->> 'superseded_at' IS NOT NULL THEN
      RAISE EXCEPTION 'inv.% : l''enregistrement % est déjà remplacé', TG_TABLE_NAME, NEW.supersedes_id USING ERRCODE = '23514';
    END IF;
    IF old ->> 'property_id' <> NEW.property_id::text OR old ->> 'organization_id' <> NEW.organization_id::text
       OR (TG_TABLE_NAME <> 'stand_state' AND old ->> 'stand_state_id' IS DISTINCT FROM j ->> 'stand_state_id') THEN
      RAISE EXCEPTION 'inv.% : une correction reste dans la même propriété et le même état', TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    PERFORM set_config('app.change_reason', 'Remplacé par ' || NEW.id || ' : ' || NEW.supersede_reason, true);
    PERFORM set_config('inv.stand_supersede_id', NEW.supersedes_id::text, true);
    EXECUTE format('UPDATE inv.%I SET superseded_at = now() WHERE id = $1', TG_TABLE_NAME) USING NEW.supersedes_id;
    PERFORM set_config('inv.stand_supersede_id', '', true);
    PERFORM set_config('app.change_reason', coalesce(prev_reason, ''), true);
  END IF;
  RETURN NEW;
END $$;

-- Garde : aucune suppression ; seule la clôture d'un enregistrement remplacé (par la fonction ci-dessus) est permise.
CREATE FUNCTION inv.guard_stand_record() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'inv.% : suppression interdite (historique)', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  IF coalesce(current_setting('inv.stand_supersede_id', true), '') = OLD.id::text
     AND OLD.superseded_at IS NULL AND NEW.superseded_at IS NOT NULL
     AND (to_jsonb(OLD) - 'superseded_at') = (to_jsonb(NEW) - 'superseded_at') THEN
    RETURN NEW;
  END IF;
  RAISE EXCEPTION 'inv.% : donnée immuable (correction = nouvel enregistrement qui cite celui qu''il remplace)', TG_TABLE_NAME USING ERRCODE = '42501';
END $$;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['stand_state', 'stand_composition_entry', 'stand_regeneration_observation', 'stand_health_observation',
                           'stand_quality_observation', 'stand_observation', 'stand_deadwood_observation', 'crop_tree_event'] LOOP
    EXECUTE format('CREATE TRIGGER %1$s_a_stamp BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION core.stamp_recorded()', t);
    EXECUTE format('CREATE TRIGGER %1$s_b_before BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.before_stand_record()', t);
    EXECUTE format('CREATE TRIGGER %1$s_guard BEFORE UPDATE OR DELETE ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.guard_stand_record()', t);
    EXECUTE format('ALTER TABLE inv.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE inv.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY tenant_read ON inv.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id))', t);
    EXECUTE format('CREATE POLICY tenant_insert ON inv.%I FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
    EXECUTE format('CREATE POLICY tenant_update ON inv.%I FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write'')) WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
    EXECUTE format('CREATE POLICY tenant_delete ON inv.%I FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage())', t);
    EXECUTE format('CREATE POLICY owner_all ON inv.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', t);
    -- Ajout seul pour l'application (patron D1b) : la clôture par correction passe par le trigger SECURITY DEFINER.
    EXECUTE format('GRANT SELECT, INSERT ON inv.%I TO foret_app', t);
    EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION audit.capture()', t);
  END LOOP;
END $$;
-- Ordre des triggers BEFORE (alphabétique) : a_stamp, a_validation, b_before, guard.
CREATE TRIGGER stand_state_a_validation BEFORE INSERT ON inv.stand_state FOR EACH ROW EXECUTE FUNCTION inv.stamp_stand_validation();

-- Lectures (SECURITY INVOKER : la RLS de l'appelant s'applique) -----------------------------------------------------
-- États actifs (non remplacés par une correction) : plusieurs états successifs d'une même version coexistent.
CREATE VIEW inv.stand_state_active WITH (security_invoker = true) AS
  SELECT s.* FROM inv.stand_state s WHERE s.superseded_at IS NULL;

-- Date effective de l'état comparée à la validité de sa version d'UG (lecture, jamais un rattachement automatique).
--   IN_VALIDITY | OUTSIDE_VALIDITY | VERSION_START_UNKNOWN | DATE_UNKNOWN
CREATE VIEW inv.stand_state_temporal_check WITH (security_invoker = true) AS
  SELECT s.id AS stand_state_id, s.management_unit_version_id, v.management_unit_id,
         coalesce(s.observed_on, r.observed_on, s.period_start) AS effective_date, v.valid_from, v.valid_to,
         CASE WHEN coalesce(s.observed_on, r.observed_on, s.period_start) IS NULL THEN 'DATE_UNKNOWN'
              WHEN v.valid_from IS NULL THEN 'VERSION_START_UNKNOWN'
              WHEN coalesce(s.observed_on, r.observed_on, s.period_start) >= v.valid_from
               AND (v.valid_to IS NULL OR coalesce(s.observed_on, r.observed_on, s.period_start) < v.valid_to) THEN 'IN_VALIDITY'
              ELSE 'OUTSIDE_VALIDITY' END AS temporal_status
    FROM inv.stand_state s
    JOIN core.management_unit_version v ON v.id = s.management_unit_version_id
    LEFT JOIN core.field_visit_revision r ON r.id = s.field_visit_revision_id
   WHERE s.superseded_at IS NULL;

-- Composition par base : les proportions ne sont additionnées qu'à base et unité identiques (jamais entre bases).
CREATE VIEW inv.stand_composition_by_basis WITH (security_invoker = true) AS
  SELECT c.stand_state_id, c.proportion_basis, c.proportion_unit, count(*) AS n_entries, sum(c.proportion_value) AS proportion_sum
    FROM inv.stand_composition_entry c
   WHERE c.superseded_at IS NULL AND c.value_status = 'VALUE'
   GROUP BY c.stand_state_id, c.proportion_basis, c.proportion_unit;

GRANT SELECT ON inv.stand_state_active, inv.stand_state_temporal_check, inv.stand_composition_by_basis TO foret_app;

-- Pièces jointes (D1-17) : remplacement ADDITIF du contrôle générique. Les trois cas D1b sont repris à l'identique ;
-- les huit objets D2a sont ajoutés (objet présent dans la même organisation).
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
  END IF;
  RETURN NEW;
END $$;
