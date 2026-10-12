-- Étape 5D-C2b2a — référentiels sûrs et extensions pédologiques minimales (non spatial).
-- Audit : docs/step-5/5D_C2B1_PEDO_REFERENCE_AUDIT.md ; implémentation : docs/step-5/5D_C2B2A_SAFE_PEDO_REFERENCES_IMPLEMENTATION.md.
-- Périmètre (arbitrages utilisateur après C2b1) :
--   1. unité g/cm³ (nature mass_density) ;
--   2. horizons organiques OL / OF / OH : table ADDITIVE (option D) ; aucune table C1 modifiée ;
--   3. critère SOL réglementaire des zones humides (arrêté du 24 juin 2008 modifié, annexe I) : évaluation du critère seul,
--      jamais une qualification de zone humide ; méthode et adoption C2a réutilisées ;
--   4. métadonnées WRB / Humusica et statut D-19 : notes seulement (aucun contenu protégé, aucune frontière) ;
--   5. Bruand 2004 : AUCUNE nouvelle méthode (variantes θ1,5 / θ2,0 non insérées : modèle à arbitrer, voir la documentation).
-- 0001 → 0023 inchangées. Aucune donnée réelle, aucun diagnostic stationnel, aucune recommandation d'essence.
SET ROLE foret_owner;

-- 1. Unité g/cm³ -------------------------------------------------------------------------------------------------------
-- Nature propre (mass_density), unité canonique de cette nature ; aucune conversion vers une autre nature.
-- Le catalogue TypeScript (@foret/units) porte la même unité, marquée « seededBy » 0024 (exclue du seed généré 0004b).
INSERT INTO ref.unit (code, kind, factor_to_canonical, is_canonical, label, symbol)
  VALUES ('g_cm3', 'mass_density', 1, true, 'gramme par centimètre cube', 'g/cm³');

-- 2. Horizons organiques (OL / OF / OH) ----------------------------------------------------------------------------------
-- Référence verticale explicite : la SURFACE MINÉRALE. Chaque couche organique est décrite par son ordre vertical
-- (1 = couche la plus haute, croissant vers la surface minérale) et son épaisseur positive au-dessus de cette surface.
-- Aucune profondeur négative ; les profondeurs C1 (soil_horizon, >= 0) ne sont ni réutilisées ni modifiées.
CREATE TABLE core.soil_organic_horizon (
  id                          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lineage_id                  uuid NOT NULL,
  organization_id             uuid NOT NULL,
  property_id                 uuid NOT NULL,
  soil_observation_id         uuid NOT NULL,
  parent_lineage_id           uuid NOT NULL,
  management_unit_version_id  uuid NOT NULL,
  source_kind                 text NOT NULL CHECK (source_kind IN ('FIELD_OBSERVATION', 'DOCUMENT_TRANSCRIPTION', 'OTHER')),
  source_locator              text,
  vertical_order              integer NOT NULL CHECK (vertical_order >= 1),
  vertical_reference          text NOT NULL DEFAULT 'ABOVE_MINERAL_SURFACE' CHECK (vertical_reference = 'ABOVE_MINERAL_SURFACE'),
  designation_as_written      text NOT NULL CHECK (length(btrim(designation_as_written)) > 0),
  normalized_code             text CHECK (normalized_code IN ('OL', 'OF', 'OH')),
  normalized_vocabulary       text,
  presence                    text NOT NULL CHECK (presence IN ('PRESENT', 'ABSENT_OBSERVED', 'NOT_OBSERVED', 'UNKNOWN')),
  thickness_status            text NOT NULL DEFAULT 'UNKNOWN' CHECK (thickness_status IN ('VALUE', 'NOT_MEASURED', 'UNKNOWN')),
  thickness_value             numeric(6, 2) CHECK (thickness_value > 0),
  thickness_unit              text REFERENCES ref.unit(code) CHECK (thickness_unit IN ('mm', 'cm')),
  continuity                  text CHECK (continuity IN ('CONTINUOUS', 'DISCONTINUOUS', 'UNKNOWN')),
  notes_raw                   text,
  confidence                  text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW')),
  recorded_at                 timestamptz NOT NULL DEFAULT now(),
  recorded_by                 uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id               uuid UNIQUE REFERENCES core.soil_organic_horizon(id),
  supersede_reason            text,
  superseded_at               timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (soil_observation_id, property_id) REFERENCES core.soil_observation (id, property_id),
  FOREIGN KEY (management_unit_version_id, property_id) REFERENCES core.management_unit_version (id, property_id),
  UNIQUE (id, property_id),
  CONSTRAINT soil_organic_horizon_normalized CHECK (normalized_code IS NULL
      OR coalesce(normalized_vocabulary ~ '^[a-z][a-z0-9_.-]*@[0-9A-Za-z_.-]+$', false)),
  CONSTRAINT soil_organic_horizon_thickness CHECK ((thickness_status = 'VALUE') = (thickness_value IS NOT NULL)
      AND (thickness_value IS NULL) = (thickness_unit IS NULL)),
  CONSTRAINT soil_organic_horizon_presence CHECK (presence = 'PRESENT' OR (thickness_status <> 'VALUE' AND continuity IS NULL)),
  CONSTRAINT soil_organic_horizon_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT soil_organic_horizon_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE UNIQUE INDEX soil_organic_horizon_order_uq ON core.soil_organic_horizon (parent_lineage_id, vertical_order) WHERE superseded_at IS NULL;
COMMENT ON TABLE core.soil_organic_horizon IS 'Couches organiques (OL, OF, OH…) au-dessus de la surface minérale : ordre vertical (1 = en haut) et épaisseur positive. Observation seulement : aucune forme d''humus déduite.';
COMMENT ON COLUMN core.soil_organic_horizon.designation_as_written IS 'Désignation telle qu''écrite (brut). Le code normalisé OL / OF / OH est une information distincte, facultative.';

CREATE FUNCTION core.before_soil_organic_horizon() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE parent core.soil_observation; old core.soil_organic_horizon; prev_reason text := current_setting('app.change_reason', true);
BEGIN
  IF NEW.superseded_at IS NOT NULL THEN
    RAISE EXCEPTION 'core.soil_organic_horizon : superseded_at est posé par la base, jamais fourni' USING ERRCODE = '42501';
  END IF;
  SELECT * INTO parent FROM core.soil_observation o WHERE o.id = NEW.soil_observation_id;
  IF parent.id IS NULL OR parent.property_id <> NEW.property_id OR parent.organization_id <> NEW.organization_id THEN
    RAISE EXCEPTION 'core.soil_organic_horizon : observation absente ou hors de la propriété' USING ERRCODE = '23503';
  END IF;
  IF parent.superseded_at IS NOT NULL THEN
    RAISE EXCEPTION 'core.soil_organic_horizon : observation remplacée (rattacher à l''enregistrement actif)' USING ERRCODE = '23514';
  END IF;
  NEW.parent_lineage_id := parent.lineage_id;
  NEW.management_unit_version_id := parent.management_unit_version_id;
  IF NEW.supersedes_id IS NULL THEN
    NEW.lineage_id := NEW.id;
  ELSIF coalesce(length(btrim(NEW.supersede_reason)), 0) = 0 THEN
    RAISE EXCEPTION 'core.soil_organic_horizon : correction sans motif' USING ERRCODE = '23514';
  ELSE
    SELECT * INTO old FROM core.soil_organic_horizon x WHERE x.id = NEW.supersedes_id FOR UPDATE;
    IF old.id IS NULL THEN
      RAISE EXCEPTION 'core.soil_organic_horizon : enregistrement remplacé absent' USING ERRCODE = '23503';
    END IF;
    IF old.superseded_at IS NOT NULL THEN
      RAISE EXCEPTION 'core.soil_organic_horizon : enregistrement déjà remplacé' USING ERRCODE = '23514';
    END IF;
    IF old.organization_id <> NEW.organization_id OR old.parent_lineage_id <> NEW.parent_lineage_id THEN
      RAISE EXCEPTION 'core.soil_organic_horizon : une correction reste dans la même organisation et le même sondage' USING ERRCODE = '23514';
    END IF;
    NEW.lineage_id := old.lineage_id;
    PERFORM set_config('app.change_reason', 'Remplacé par ' || NEW.id || ' : ' || NEW.supersede_reason, true);
    PERFORM set_config('core.soil_supersede_id', NEW.supersedes_id::text, true);
    UPDATE core.soil_organic_horizon SET superseded_at = now() WHERE id = NEW.supersedes_id;
    PERFORM set_config('core.soil_supersede_id', '', true);
    PERFORM set_config('app.change_reason', coalesce(prev_reason, ''), true);
  END IF;
  RETURN NEW;
END $$;

CREATE VIEW core.soil_organic_horizon_current WITH (security_invoker = true) AS
  SELECT o.id AS current_soil_observation_id, h.*
    FROM core.soil_organic_horizon h JOIN core.soil_observation o ON o.lineage_id = h.parent_lineage_id AND o.superseded_at IS NULL
   WHERE h.superseded_at IS NULL;
COMMENT ON VIEW core.soil_organic_horizon_current IS 'Couches organiques actives, rattachées à l''enregistrement actif de leur sondage (lignée).';

-- 3. Critère SOL réglementaire des zones humides -------------------------------------------------------------------------
-- Méthode : registre et adoption C2a (ref.pedo_method_version, core.pedo_method_adoption). « produces » = WETLAND_SOIL_CRITERION,
-- valeur volontairement absente des sujets de core.pedo_assessment : l'évaluation réglementaire ne passe jamais par
-- l'interprétation pédologique (hydromorphie pédologique ≠ critère réglementaire).
INSERT INTO ref.pedo_method_version (method_code, method_version, kind, project_role, decision_ref, title, source_citation, source_year, produces, specification,
                                     content_status, lifecycle_status, territory_domain, rights_basis, license, distribution_status, corroboration_status, source_status, notes)
VALUES ('wetland_soil_criterion_arrete_2008', '2009-11-25', 'INTERPRETATION', 'PRIMARY_PROJECT_METHOD', 'C2b2a',
  'Critère sol des zones humides — arrêté du 24 juin 2008 modifié, annexe I (1.1.1, 1.1.2, 1.2.2)',
  'Arrêté du 24 juin 2008 précisant les critères de définition et de délimitation des zones humides en application des articles L. 214-7-1 et R. 211-108 du code de l''environnement (NOR DEVO0813942A), modifié par l''arrêté du 1er octobre 2009 ; annexe I en vigueur depuis le 25 novembre 2009 (Légifrance LEGIARTI000021331766)',
  2009, ARRAY['WETLAND_SOIL_CRITERION'],
  '{"engine": "core.wetland_soil_criterion_2008", "engine_version": "1",
    "act": "Arrêté du 24 juin 2008 modifié par l''arrêté du 1er octobre 2009", "nor": "DEVO0813942A",
    "annex": "Annexe I", "annex_in_force_from": "2009-11-25",
    "source_url": "https://www.legifrance.gouv.fr/loda/article_lc/LEGIARTI000021331766", "retrieved_on": "2026-10-07",
    "scope": "Critère sol seulement. Ne qualifie ni ne délimite une zone humide ; en l''absence des caractéristiques, le texte renvoie à l''examen de la végétation (1.2.2).",
    "depth_reference": "surface du sol (termes du texte), telle que déclarée ; non convertie depuis la surface minérale",
    "thresholds_cm": {"histic_top_lt": 50, "histic_thickness_ge": 50, "reductic_top_lt": 50, "redoxic_top_lt_case1": 25, "redoxic_top_lt_case2": 50, "reductic_case2_between": [80, 120]},
    "boundary_rules": {"moins de": "strict (<)", "au moins": "inclusif (>=)", "entre 80 et 120": "intérieur strict accepté ; 80 et 120 exactement : inclusivité non établie → EXPERT_REVIEW_REQUIRED",
                       "réductique débutant entre 50 et 80 cm": "non visé par le texte → EXPERT_REVIEW_REQUIRED"},
    "results": ["MEETS_SOIL_CRITERION", "DOES_NOT_MEET_SOIL_CRITERION", "NON_EVALUABLE", "EXPERT_REVIEW_REQUIRED"]}',
  'SPECIFICATION_LOADED', 'APPROVED_FOR_PROJECT', 'France métropolitaine et Corse', 'PUBLIC_REGULATORY_TEXT',
  'LICENCE_OUVERTE_ETALAB (jeu de données LEGI, data.gouv.fr)', 'PUBLIC', 'NOT_CORROBORATED', 'OFFICIAL_SOURCE_TRANSCRIBED_UNREVIEWED',
  'Transcription faite le 2026-10-07 depuis Légifrance ; aucune validation juridique humaine. Le diagramme GEPPA 1981 n''est pas reproduit (droits non établis). La méthode geppa_wetland_assessment@1 (0023) reste METADATA_ONLY.');

-- Règles structurées et leur provenance réglementaire (une ligne par condition du texte).
CREATE TABLE ref.wetland_soil_rule (
  id                        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  method_version_id         uuid NOT NULL REFERENCES ref.pedo_method_version(id),
  rule_code                 text NOT NULL CHECK (rule_code ~ '^[A-Z0-9_]+$'),
  geppa_class_as_cited      text,
  act_title                 text NOT NULL,
  act_nor                   text NOT NULL,
  act_version_in_force_from date NOT NULL,
  locator                   text NOT NULL,
  source_url                text NOT NULL,
  retrieved_on              date NOT NULL,
  source_file_sha256        text CHECK (source_file_sha256 IS NULL OR source_file_sha256 ~ '^[0-9a-f]{64}$'),
  transcription_status      text NOT NULL CHECK (transcription_status IN ('TRANSCRIBED_FROM_OFFICIAL_SOURCE_UNREVIEWED')),
  condition_summary         text NOT NULL,
  engine_outcome            text NOT NULL,
  UNIQUE (method_version_id, rule_code)
);
COMMENT ON TABLE ref.wetland_soil_rule IS 'Conditions du critère sol (annexe I de l''arrêté du 24 juin 2008 modifié) et leur localisation dans le texte officiel. Transcription non revue juridiquement.';
INSERT INTO ref.wetland_soil_rule (method_version_id, rule_code, geppa_class_as_cited, act_title, act_nor, act_version_in_force_from, locator, source_url, retrieved_on,
                                   source_file_sha256, transcription_status, condition_summary, engine_outcome)
SELECT m.id, r.code, r.geppa, 'Arrêté du 24 juin 2008 modifié par l''arrêté du 1er octobre 2009', 'DEVO0813942A', DATE '2009-11-25', r.loc,
       'https://www.legifrance.gouv.fr/loda/article_lc/LEGIARTI000021331766', DATE '2026-10-07', NULL, 'TRANSCRIBED_FROM_OFFICIAL_SOURCE_UNREVIEWED', r.cond, r.outcome
  FROM ref.pedo_method_version m
 CROSS JOIN (VALUES
   ('H_HISTIC', 'H', 'Annexe I, 1.1.1 (histosols) et 1.2.2 (sondage)',
    'Horizons histiques (ou tourbeux) débutant à moins de 50 cm de la surface du sol et d''une épaisseur d''au moins 50 cm.',
    'MEETS si début < 50 et épaisseur >= 50 ; épaisseur < 50 non conclusive si le sondage s''arrête dans l''horizon'),
   ('VI_REDUCTIC_LT_50', 'VI c et d', 'Annexe I, 1.1.1 (réductisols) et 1.2.2',
    'Traits réductiques débutant à moins de 50 cm de profondeur dans le sol.', 'MEETS si début < 50 ; 50 exactement : non satisfait'),
   ('V_REDOXIC_LT_25', 'V a, b, c, d', 'Annexe I, 1.1.1 (autres sols, cas 1) et 1.2.2',
    'Traits rédoxiques débutant à moins de 25 cm de profondeur dans le sol et se prolongeant ou s''intensifiant en profondeur.',
    'MEETS si début < 25 et prolongement / intensification = OUI'),
   ('IVD_REDOXIC_LT_50_REDUCTIC_80_120', 'IV d', 'Annexe I, 1.1.1 (autres sols, cas 2) et 1.2.2',
    'Traits rédoxiques débutant à moins de 50 cm, se prolongeant ou s''intensifiant en profondeur, et traits réductiques apparaissant entre 80 et 120 cm.',
    'MEETS si rédoxique < 50 et prolongement = OUI et réductique débutant strictement entre 80 et 120 ; 80 ou 120 exactement, ou réductique débutant entre 50 et 80 : EXPERT_REVIEW_REQUIRED'),
   ('SPECIAL_1_1_2', NULL, 'Annexe I, 1.1.2 (cas particuliers)',
    'Fluviosols et podzosols : l''excès d''eau peut ne pas se traduire par les traits habituels ; expertise des conditions hydrogéomorphologiques (saturation prolongée dans les 50 premiers cm).',
    'Si aucune condition n''est satisfaite et contexte 1.1.2 = OUI : EXPERT_REVIEW_REQUIRED ; contexte inconnu : NON_EVALUABLE'),
   ('ABSENCE_1_2_2', NULL, 'Annexe I, 1.2.2 (protocole de terrain)',
    'En l''absence des caractéristiques du sol, vérifier les indications fournies par l''examen de la végétation ; sondage de l''ordre de 1,20 m si possible.',
    'DOES_NOT_MEET_SOIL_CRITERION signifie seulement que le critère sol n''est pas satisfait ; aucune conclusion sur la zone humide')
 ) AS r(code, geppa, loc, cond, outcome)
 WHERE m.method_code = 'wetland_soil_criterion_arrete_2008' AND m.method_version = '2009-11-25';

-- Évaluation pure (déterministe) du critère sol. Logique à trois valeurs par condition : T (satisfaite), F (non satisfaite),
-- U (non évaluable : donnée manquante), E (expertise). Une donnée manquante n'est jamais une absence.
CREATE FUNCTION core.wetland_soil_criterion_2008(
    p_histic_status text, p_histic_top numeric, p_histic_thickness numeric,
    p_reductic_status text, p_reductic_top numeric,
    p_redoxic_status text, p_redoxic_top numeric, p_redoxic_continues text,
    p_special_context text, p_observed_depth numeric,
    OUT result_status text, OUT matched_rules text[], OUT missing_criteria text[], OUT expert_reasons text[])
  LANGUAGE plpgsql IMMUTABLE SET search_path = pg_catalog, pg_temp AS $$
DECLARE h text; vi text; v text; iv text; r text; d text; d_reason text;
BEGIN
  matched_rules := '{}'; missing_criteria := '{}'; expert_reasons := '{}';
  -- H : horizons histiques débutant < 50 cm, épaisseur >= 50 cm.
  IF p_histic_status = 'PRESENT' THEN
    IF p_histic_top IS NULL OR p_histic_thickness IS NULL THEN
      h := 'U'; missing_criteria := array_append(missing_criteria, 'histic_top_and_thickness');
    ELSIF p_histic_top >= 50 THEN h := 'F';
    ELSIF p_histic_thickness >= 50 THEN h := 'T';
    ELSIF p_observed_depth IS NOT NULL AND p_histic_top + p_histic_thickness < p_observed_depth THEN h := 'F';
    ELSE h := 'U'; missing_criteria := array_append(missing_criteria, 'histic_lower_limit_not_reached');
    END IF;
  ELSIF p_histic_status = 'ABSENT' THEN
    IF p_observed_depth >= 50 THEN h := 'F'; ELSE h := 'U'; missing_criteria := array_append(missing_criteria, 'observed_depth_lt_50_for_histic_absence'); END IF;
  ELSE h := 'U'; missing_criteria := array_append(missing_criteria, 'histic_status');
  END IF;
  -- VI c/d : traits réductiques débutant < 50 cm.
  IF p_reductic_status = 'PRESENT' THEN
    IF p_reductic_top IS NULL THEN vi := 'U'; missing_criteria := array_append(missing_criteria, 'reductic_top');
    ELSIF p_reductic_top < 50 THEN vi := 'T'; ELSE vi := 'F'; END IF;
  ELSIF p_reductic_status = 'ABSENT' THEN
    IF p_observed_depth >= 50 THEN vi := 'F'; ELSE vi := 'U'; missing_criteria := array_append(missing_criteria, 'observed_depth_lt_50_for_reductic_absence'); END IF;
  ELSE vi := 'U'; missing_criteria := array_append(missing_criteria, 'reductic_status');
  END IF;
  -- V a-d : traits rédoxiques débutant < 25 cm, se prolongeant ou s'intensifiant.
  IF p_redoxic_status = 'PRESENT' THEN
    IF p_redoxic_top IS NULL THEN v := 'U'; missing_criteria := array_append(missing_criteria, 'redoxic_top');
    ELSIF p_redoxic_top >= 25 THEN v := 'F';
    ELSIF p_redoxic_continues = 'YES' THEN v := 'T';
    ELSIF p_redoxic_continues = 'NO' THEN v := 'F';
    ELSE v := 'U'; missing_criteria := array_append(missing_criteria, 'redoxic_continuation');
    END IF;
  ELSIF p_redoxic_status = 'ABSENT' THEN
    IF p_observed_depth >= 25 THEN v := 'F'; ELSE v := 'U'; missing_criteria := array_append(missing_criteria, 'observed_depth_lt_25_for_redoxic_absence'); END IF;
  ELSE v := 'U'; missing_criteria := array_append(missing_criteria, 'redoxic_status');
  END IF;
  -- IV d : rédoxique < 50 cm prolongé ET réductique apparaissant entre 80 et 120 cm.
  IF p_redoxic_status = 'PRESENT' THEN
    IF p_redoxic_top IS NULL THEN r := 'U';
    ELSIF p_redoxic_top >= 50 THEN r := 'F';
    ELSIF p_redoxic_continues = 'YES' THEN r := 'T';
    ELSIF p_redoxic_continues = 'NO' THEN r := 'F';
    ELSE r := 'U';
    END IF;
  ELSIF p_redoxic_status = 'ABSENT' THEN
    IF p_observed_depth >= 50 THEN r := 'F'; ELSE r := 'U'; END IF;
  ELSE r := 'U';
  END IF;
  IF p_reductic_status = 'PRESENT' THEN
    IF p_reductic_top IS NULL THEN d := 'U';
    ELSIF p_reductic_top > 80 AND p_reductic_top < 120 THEN d := 'T';
    ELSIF p_reductic_top = 80 OR p_reductic_top = 120 THEN d := 'E'; d_reason := 'reductic_top_at_80_or_120_inclusivity_not_established';
    ELSIF p_reductic_top > 120 THEN d := 'F';
    ELSIF p_reductic_top >= 50 THEN d := 'E'; d_reason := 'reductic_top_between_50_and_80_not_covered_by_text';
    ELSE d := 'F';  -- débute < 50 cm : condition VI c/d, traitée ci-dessus
    END IF;
  ELSIF p_reductic_status = 'ABSENT' THEN
    IF p_observed_depth >= 120 THEN d := 'F'; ELSE d := 'U'; END IF;
  ELSE d := 'U';
  END IF;
  iv := CASE WHEN r = 'F' OR d = 'F' THEN 'F' WHEN r = 'T' AND d = 'T' THEN 'T' WHEN r = 'T' AND d = 'E' THEN 'E' ELSE 'U' END;
  IF iv = 'U' AND r <> 'F' THEN missing_criteria := array_append(missing_criteria, 'ivd_reductic_80_120_or_redoxic_lt_50'); END IF;
  IF iv = 'E' THEN expert_reasons := array_append(expert_reasons, d_reason); END IF;

  IF h = 'T' THEN matched_rules := array_append(matched_rules, 'H_HISTIC'); END IF;
  IF vi = 'T' THEN matched_rules := array_append(matched_rules, 'VI_REDUCTIC_LT_50'); END IF;
  IF v = 'T' THEN matched_rules := array_append(matched_rules, 'V_REDOXIC_LT_25'); END IF;
  IF iv = 'T' THEN matched_rules := array_append(matched_rules, 'IVD_REDOXIC_LT_50_REDUCTIC_80_120'); END IF;

  IF cardinality(matched_rules) > 0 THEN
    result_status := 'MEETS_SOIL_CRITERION'; missing_criteria := '{}'; expert_reasons := '{}';
  ELSIF iv = 'E' THEN
    result_status := 'EXPERT_REVIEW_REQUIRED';
  ELSIF 'U' IN (h, vi, v, iv) THEN
    result_status := 'NON_EVALUABLE'; expert_reasons := '{}';
  ELSIF p_special_context = 'YES' THEN
    result_status := 'EXPERT_REVIEW_REQUIRED'; missing_criteria := '{}'; expert_reasons := ARRAY['special_context_1_1_2_hydrogeomorphological_expertise'];
  ELSIF p_special_context = 'NO' THEN
    result_status := 'DOES_NOT_MEET_SOIL_CRITERION'; missing_criteria := '{}'; expert_reasons := '{}';
  ELSE
    result_status := 'NON_EVALUABLE'; missing_criteria := ARRAY['special_context_1_1_2']; expert_reasons := '{}';
  END IF;
END $$;
COMMENT ON FUNCTION core.wetland_soil_criterion_2008 IS 'Critère sol de l''annexe I (arrêté du 24 juin 2008 modifié). Ne produit jamais une qualification de zone humide.';

CREATE TABLE core.wetland_soil_criterion_assessment (
  id                          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  lineage_id                  uuid NOT NULL,
  organization_id             uuid NOT NULL,
  property_id                 uuid NOT NULL,
  management_unit_version_id  uuid NOT NULL,
  soil_observation_id         uuid NOT NULL,
  source_lineage_id           uuid NOT NULL,
  method_version_id           uuid NOT NULL REFERENCES ref.pedo_method_version(id),
  engine_name                 text NOT NULL,
  engine_version              text NOT NULL,
  basis                       text NOT NULL CHECK (basis = 'HUMAN_JUDGEMENT'),
  depth_reference             text NOT NULL DEFAULT 'SOIL_SURFACE_AS_DECLARED' CHECK (depth_reference = 'SOIL_SURFACE_AS_DECLARED'),
  observed_depth_cm           numeric(8, 2),
  histic_status               text NOT NULL CHECK (histic_status IN ('PRESENT', 'ABSENT', 'NOT_OBSERVED', 'UNKNOWN')),
  histic_top_cm               numeric(8, 2) CHECK (histic_top_cm >= 0),
  histic_thickness_cm         numeric(8, 2) CHECK (histic_thickness_cm > 0),
  reductic_status             text NOT NULL CHECK (reductic_status IN ('PRESENT', 'ABSENT', 'NOT_OBSERVED', 'UNKNOWN')),
  reductic_top_cm             numeric(8, 2) CHECK (reductic_top_cm >= 0),
  redoxic_status              text NOT NULL CHECK (redoxic_status IN ('PRESENT', 'ABSENT', 'NOT_OBSERVED', 'UNKNOWN')),
  redoxic_top_cm              numeric(8, 2) CHECK (redoxic_top_cm >= 0),
  redoxic_continues           text CHECK (redoxic_continues IN ('YES', 'NO', 'UNKNOWN')),
  special_context_1_1_2       text NOT NULL CHECK (special_context_1_1_2 IN ('NO', 'YES', 'UNKNOWN')),
  evidence_record_ids         uuid[] NOT NULL DEFAULT '{}',
  result_status               text NOT NULL CHECK (result_status IN ('MEETS_SOIL_CRITERION', 'DOES_NOT_MEET_SOIL_CRITERION', 'NON_EVALUABLE', 'EXPERT_REVIEW_REQUIRED')),
  matched_rules               text[] NOT NULL DEFAULT '{}',
  missing_criteria            text[] NOT NULL DEFAULT '{}',
  expert_reasons              text[] NOT NULL DEFAULT '{}',
  confidence                  text NOT NULL CHECK (confidence IN ('HIGH', 'MEDIUM', 'LOW', 'UNKNOWN')),
  decided_by                  uuid REFERENCES core.app_user(id),
  decided_at                  timestamptz,
  notes_raw                   text,
  recorded_at                 timestamptz NOT NULL DEFAULT now(),
  recorded_by                 uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_id               uuid UNIQUE REFERENCES core.wetland_soil_criterion_assessment(id),
  supersede_reason            text,
  superseded_at               timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (soil_observation_id, property_id) REFERENCES core.soil_observation (id, property_id),
  FOREIGN KEY (management_unit_version_id, property_id) REFERENCES core.management_unit_version (id, property_id),
  CONSTRAINT wetland_soil_histic_values CHECK (histic_status = 'PRESENT' OR (histic_top_cm IS NULL AND histic_thickness_cm IS NULL)),
  CONSTRAINT wetland_soil_reductic_values CHECK (reductic_status = 'PRESENT' OR reductic_top_cm IS NULL),
  CONSTRAINT wetland_soil_redoxic_values CHECK ((redoxic_status = 'PRESENT') = (redoxic_continues IS NOT NULL) AND (redoxic_status = 'PRESENT' OR redoxic_top_cm IS NULL)),
  CONSTRAINT wetland_soil_result CHECK (CASE result_status
      WHEN 'MEETS_SOIL_CRITERION' THEN cardinality(matched_rules) > 0
      WHEN 'NON_EVALUABLE' THEN cardinality(missing_criteria) > 0 AND cardinality(matched_rules) = 0
      WHEN 'EXPERT_REVIEW_REQUIRED' THEN cardinality(expert_reasons) > 0 AND cardinality(matched_rules) = 0
      ELSE cardinality(matched_rules) = 0 AND cardinality(missing_criteria) = 0 END),
  CONSTRAINT wetland_soil_decided CHECK (decided_by IS NOT NULL AND decided_at IS NOT NULL),
  CONSTRAINT wetland_soil_not_self CHECK (supersedes_id IS NULL OR supersedes_id <> id),
  CONSTRAINT wetland_soil_supersede_reason CHECK (supersedes_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0)
);
CREATE INDEX wetland_soil_criterion_assessment_source_idx ON core.wetland_soil_criterion_assessment (soil_observation_id);
COMMENT ON TABLE core.wetland_soil_criterion_assessment IS 'Évaluation du seul CRITÈRE SOL de l''annexe I de l''arrêté du 24 juin 2008 modifié, à partir de traits déclarés (jugement humain). Le résultat est calculé par la base. Ce n''est ni une qualification ni une délimitation de zone humide, ni une interprétation pédologique de l''hydromorphie.';

CREATE FUNCTION core.before_wetland_soil_criterion() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE src core.soil_observation; m ref.pedo_method_version; old core.wetland_soil_criterion_assessment; ev uuid; ok boolean;
  res record; prev_reason text := current_setting('app.change_reason', true);
BEGIN
  IF NEW.superseded_at IS NOT NULL THEN
    RAISE EXCEPTION 'core.wetland_soil_criterion_assessment : superseded_at est posé par la base, jamais fourni' USING ERRCODE = '42501';
  END IF;
  SELECT * INTO src FROM core.soil_observation o WHERE o.id = NEW.soil_observation_id;
  IF src.id IS NULL OR src.property_id <> NEW.property_id OR src.organization_id <> NEW.organization_id THEN
    RAISE EXCEPTION 'core.wetland_soil_criterion_assessment : observation absente ou hors de la propriété' USING ERRCODE = '23503';
  END IF;
  IF src.superseded_at IS NOT NULL THEN
    RAISE EXCEPTION 'core.wetland_soil_criterion_assessment : observation remplacée (citer l''enregistrement actif)' USING ERRCODE = '23514';
  END IF;
  NEW.source_lineage_id := src.lineage_id;
  NEW.management_unit_version_id := src.management_unit_version_id;
  -- Profondeur atteinte : copiée de C1 (jamais fournie par le client), en cm.
  NEW.observed_depth_cm := CASE WHEN src.observed_depth_status = 'VALUE' THEN
                             CASE src.observed_depth_unit WHEN 'm' THEN src.observed_depth_value * 100 ELSE src.observed_depth_value END END;

  SELECT * INTO m FROM ref.pedo_method_version v WHERE v.id = NEW.method_version_id;
  IF m.id IS NULL THEN
    RAISE EXCEPTION 'core.wetland_soil_criterion_assessment : méthode inconnue' USING ERRCODE = '23503';
  END IF;
  IF m.kind <> 'INTERPRETATION' OR NOT ('WETLAND_SOIL_CRITERION' = ANY (m.produces)) OR m.specification ->> 'engine' IS DISTINCT FROM 'core.wetland_soil_criterion_2008' THEN
    RAISE EXCEPTION 'core.wetland_soil_criterion_assessment : méthode % non prise en charge par le moteur du critère sol', m.method_code USING ERRCODE = '23514';
  END IF;
  IF m.content_status <> 'SPECIFICATION_LOADED' OR m.lifecycle_status IN ('REPLACED', 'DEPRECATED') THEN
    RAISE EXCEPTION 'core.wetland_soil_criterion_assessment : méthode non exécutable ou remplacée' USING ERRCODE = '23514';
  END IF;
  IF NOT core.pedo_method_is_adopted(NEW.organization_id, m.id) THEN
    RAISE EXCEPTION 'core.wetland_soil_criterion_assessment : méthode non adoptée par l''organisation' USING ERRCODE = '23514';
  END IF;
  NEW.engine_name := m.specification ->> 'engine';
  NEW.engine_version := m.specification ->> 'engine_version';

  -- Preuves : enregistrements C1 (ou couches organiques) existants de la même propriété.
  FOREACH ev IN ARRAY NEW.evidence_record_ids LOOP
    ok := EXISTS (SELECT 1 FROM core.soil_feature_observation x WHERE x.id = ev AND x.property_id = NEW.property_id)
       OR EXISTS (SELECT 1 FROM core.soil_horizon x WHERE x.id = ev AND x.property_id = NEW.property_id)
       OR EXISTS (SELECT 1 FROM core.soil_measurement x WHERE x.id = ev AND x.property_id = NEW.property_id)
       OR EXISTS (SELECT 1 FROM core.soil_organic_horizon x WHERE x.id = ev AND x.property_id = NEW.property_id);
    IF NOT ok THEN
      RAISE EXCEPTION 'core.wetland_soil_criterion_assessment : preuve % absente ou hors de la propriété', ev USING ERRCODE = '23503';
    END IF;
  END LOOP;

  -- Résultat calculé par la base (toute valeur fournie par le client est remplacée).
  SELECT * INTO res FROM core.wetland_soil_criterion_2008(NEW.histic_status, NEW.histic_top_cm, NEW.histic_thickness_cm, NEW.reductic_status, NEW.reductic_top_cm,
                                                         NEW.redoxic_status, NEW.redoxic_top_cm, NEW.redoxic_continues, NEW.special_context_1_1_2, NEW.observed_depth_cm);
  NEW.result_status := res.result_status;
  NEW.matched_rules := res.matched_rules;
  NEW.missing_criteria := res.missing_criteria;
  NEW.expert_reasons := res.expert_reasons;

  IF NEW.supersedes_id IS NULL THEN
    NEW.lineage_id := NEW.id;
  ELSIF coalesce(length(btrim(NEW.supersede_reason)), 0) = 0 THEN
    RAISE EXCEPTION 'core.wetland_soil_criterion_assessment : correction sans motif' USING ERRCODE = '23514';
  ELSE
    SELECT * INTO old FROM core.wetland_soil_criterion_assessment x WHERE x.id = NEW.supersedes_id FOR UPDATE;
    IF old.id IS NULL THEN
      RAISE EXCEPTION 'core.wetland_soil_criterion_assessment : enregistrement remplacé absent' USING ERRCODE = '23503';
    END IF;
    IF old.superseded_at IS NOT NULL THEN
      RAISE EXCEPTION 'core.wetland_soil_criterion_assessment : enregistrement déjà remplacé' USING ERRCODE = '23514';
    END IF;
    IF old.organization_id <> NEW.organization_id OR old.source_lineage_id <> NEW.source_lineage_id THEN
      RAISE EXCEPTION 'core.wetland_soil_criterion_assessment : une correction reste dans la même organisation et le même sondage' USING ERRCODE = '23514';
    END IF;
    NEW.lineage_id := old.lineage_id;
    PERFORM set_config('app.change_reason', 'Remplacé par ' || NEW.id || ' : ' || NEW.supersede_reason, true);
    PERFORM set_config('core.soil_supersede_id', NEW.supersedes_id::text, true);
    UPDATE core.wetland_soil_criterion_assessment SET superseded_at = now() WHERE id = NEW.supersedes_id;
    PERFORM set_config('core.soil_supersede_id', '', true);
    PERFORM set_config('app.change_reason', coalesce(prev_reason, ''), true);
  END IF;
  RETURN NEW;
END $$;

-- Triggers, RLS, privilèges, audit (patrons C1 / C2a réutilisés) --------------------------------------------------------
CREATE TRIGGER wetland_soil_rule_guard BEFORE UPDATE OR DELETE ON ref.wetland_soil_rule FOR EACH ROW EXECUTE FUNCTION ref.guard_pedo_reference();
CREATE TRIGGER wetland_soil_rule_audit AFTER INSERT OR UPDATE OR DELETE ON ref.wetland_soil_rule FOR EACH ROW EXECUTE FUNCTION audit.capture();
GRANT SELECT ON ref.wetland_soil_rule TO foret_app;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['soil_organic_horizon', 'wetland_soil_criterion_assessment'] LOOP
    EXECUTE format('CREATE TRIGGER %1$s_a_stamp BEFORE INSERT ON core.%1$I FOR EACH ROW EXECUTE FUNCTION core.stamp_recorded()', t);
    IF t = 'wetland_soil_criterion_assessment' THEN
      EXECUTE format('CREATE TRIGGER %1$s_a_decision BEFORE INSERT ON core.%1$I FOR EACH ROW EXECUTE FUNCTION core.stamp_pedo_decision()', t);
      EXECUTE format('CREATE TRIGGER %1$s_b_before BEFORE INSERT ON core.%1$I FOR EACH ROW EXECUTE FUNCTION core.before_wetland_soil_criterion()', t);
    ELSE
      EXECUTE format('CREATE TRIGGER %1$s_b_before BEFORE INSERT ON core.%1$I FOR EACH ROW EXECUTE FUNCTION core.before_soil_organic_horizon()', t);
    END IF;
    EXECUTE format('CREATE TRIGGER %1$s_guard BEFORE UPDATE OR DELETE ON core.%1$I FOR EACH ROW EXECUTE FUNCTION core.guard_soil_record()', t);
    EXECUTE format('ALTER TABLE core.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE core.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY tenant_read ON core.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id))', t);
    EXECUTE format('CREATE POLICY tenant_insert ON core.%I FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
    EXECUTE format('CREATE POLICY tenant_update ON core.%I FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write'')) WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
    EXECUTE format('CREATE POLICY tenant_delete ON core.%I FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage())', t);
    EXECUTE format('CREATE POLICY owner_all ON core.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', t);
    EXECUTE format('GRANT SELECT, INSERT ON core.%I TO foret_app', t);
    EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON core.%1$I FOR EACH ROW EXECUTE FUNCTION audit.capture()', t);
  END LOOP;
END $$;
GRANT SELECT ON core.soil_organic_horizon_current TO foret_app;
REVOKE ALL ON FUNCTION core.wetland_soil_criterion_2008(text, numeric, numeric, text, numeric, text, numeric, text, text, numeric) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION core.wetland_soil_criterion_2008(text, numeric, numeric, text, numeric, text, numeric, text, text, numeric) TO foret_app;

-- Pièces jointes : remplacement ADDITIF (cas D1b, D2a, C1 et C2a repris à l'identique ; deux objets ajoutés).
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
                            'pedo_granulometry_protocol', 'pedo_normalization', 'pedo_calculated_value', 'pedo_assessment',
                            'soil_organic_horizon', 'wetland_soil_criterion_assessment') THEN
    EXECUTE format('SELECT EXISTS (SELECT 1 FROM core.%I x WHERE x.id = $1 AND x.organization_id = $2)', NEW.entity_type)
      INTO found_org USING NEW.entity_id, NEW.organization_id;
    IF NOT found_org THEN
      RAISE EXCEPTION 'Lien de pièce jointe : objet % % introuvable dans l''organisation %', NEW.entity_type, NEW.entity_id, NEW.organization_id USING ERRCODE = '23503';
    END IF;
  END IF;
  RETURN NEW;
END $$;

-- 4 / 5. Statuts documentaires (notes seulement : seul champ modifiable, avec le cycle de vie, par la garde des référentiels) --
UPDATE ref.pedo_vocabulary
   SET notes = notes || ' | C2b1 / C2b2a (2026-10-07) : VARIANT_UNRESOLVED (deux variantes historiques à 15 classes, n° 2 et n° 3, sous le même nom ; non équivalentes) ; SCIENTIFIC_SPEC_REQUIRED ; NON_EXECUTABLE. Aucune frontière ni aucun polygone chargé.'
 WHERE code = 'aisne_jamagne_15' AND version = '1';
UPDATE ref.pedo_vocabulary
   SET notes = notes || ' | C2b1 : édition établie = IUSS Working Group WRB 2022, 4e édition (IUSS, Vienne), version corrigée 2024 ; licence non indiquée (TO_VERIFY) ; aucune correspondance RP 2008 ↔ WRB.'
 WHERE code = 'wrb' AND version = 'unverified';
UPDATE ref.pedo_vocabulary
   SET notes = notes || ' | C2b1 : Humusica 1, Applied Soil Ecology 122 (2018) — article 4 p. 56-74, article 5 p. 75-86 (doi:10.1016/j.apsoil.2017.06.012), article 7 p. 92-102 ; licence non établie (RIGHTS_REVIEW_REQUIRED) ; métadonnées seulement.'
 WHERE code = 'humusica' AND version = '2018';

RESET ROLE;
