-- Étape 5D-C2e (correctif de sécurité complémentaire) — triggers pédologiques de 0023 et 0024 : aucune divulgation
-- d'existence hors des droits. Documentation : docs/step-5/5D_C2E_SLOPE_OBSERVATION_ENTRY.md § J.
-- Même principe que 0027 (observations C1), adapté à chaque mécanisme. Constats (reproduits par
-- step5d_c2e_pedo_scope.test.sql sur une base sans 0028, chemin applicatif réel foret_app + contexte + RLS) :
--   1. core.before_pedo_record (0023, SECURITY DEFINER) : version remplacée lue SANS filtre de portée (« absent » 23503 /
--      « déjà remplacé » 23514 / « même organisation et même source » 23514) ; exécution de calcul lue sans filtre
--      (« absente » contre poursuite des contrôles puis « exécution d'une autre propriété ») ; interprétation citée par une
--      preuve et protocole granulométrique lus sans filtre (message du trigger contre message de clé étrangère) ;
--   2. core.before_soil_organic_horizon (0024, SECURITY DEFINER) : version remplacée lue sans filtre (trois réponses) ;
--   3. core.before_wetland_soil_criterion (0024, SECURITY DEFINER) : version remplacée lue sans filtre (trois réponses) ;
--   4. pour les trois : les contrôles s'exécutent AVANT la RLS (tenant_insert) ; avec l'organisation ou la propriété
--      d'un autre, ils révélaient l'état des enregistrements cités et l'adoption des méthodes par l'autre organisation ;
--   5. lié et direct : core.pedo_method_is_adopted (0023) est SECURITY DEFINER et accordée à foret_app : un utilisateur
--      pouvait demander si N'IMPORTE QUELLE organisation avait adopté une méthode.
-- Correctif minimal :
--   a. garde de portée SECURITY INVOKER (déclencheurs « a_scope », avant « b_before ») sur les neuf tables concernées :
--      pour foret_app, organisation du contexte (et propriété accessible en écriture si la table en porte une) — la
--      condition des politiques tenant_insert, vérifiée plus tôt, sans aucune lecture ;
--   b. les trois fonctions remplacées À L'IDENTIQUE, sauf les lectures listées ci-dessus, limitées à l'organisation et
--      à la propriété de la ligne, avec messages fixes : un enregistrement d'ailleurs = un enregistrement inexistant ;
--      les lectures déjà indiscernables (source, parent, preuves C1 : condition combinée « absent ou hors de la
--      propriété ») sont laissées telles quelles ;
--   c. core.pedo_method_is_adopted passe en SECURITY INVOKER : la RLS de core.pedo_method_adoption limite l'application
--      à sa propre organisation ; appelée par les triggers (propriétaire), elle garde son comportement.
-- Inchangés : RLS, droits, clés, motifs, chaînes de corrections, verrous FOR UPDATE, clôture par la base, gardes
-- d'immuabilité, audit, contrôles de méthode (exécutabilité, adoption, METADATA_ONLY). 0001 → 0027 inchangées.
-- Aucune donnée créée ou modifiée ; aucune méthode rendue exécutable ; aucune nouvelle fonction SECURITY DEFINER.
SET ROLE foret_owner;

-- a. Garde de portée ----------------------------------------------------------------------------------------------------
CREATE FUNCTION core.guard_pedo_write_scope() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE j jsonb := to_jsonb(NEW);
BEGIN
  IF current_user = 'foret_app'
     AND (NEW.organization_id IS DISTINCT FROM app.current_org_id()
          OR (j ? 'property_id' AND NOT coalesce(app.can_access_property((j ->> 'property_id')::uuid, 'write'), false))) THEN
    RAISE EXCEPTION 'core.% : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION core.guard_pedo_write_scope() FROM PUBLIC;
COMMENT ON FUNCTION core.guard_pedo_write_scope() IS
  'Condition des politiques tenant_insert vérifiée AVANT les triggers SECURITY DEFINER de 0023 et 0024 : aucune lecture hors des droits de l''utilisateur.';

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['pedo_method_adoption', 'pedo_granulometry_protocol', 'pedo_normalization', 'pedo_calculation_run', 'pedo_calculated_value',
                           'pedo_assessment', 'pedo_evidence', 'soil_organic_horizon', 'wetland_soil_criterion_assessment'] LOOP
    -- Ordre des déclencheurs BEFORE (alphabétique) : a_decision < a_scope < a_stamp < b_before < c_… (0026).
    EXECUTE format('CREATE TRIGGER %1$s_a_scope BEFORE INSERT ON core.%1$I FOR EACH ROW EXECUTE FUNCTION core.guard_pedo_write_scope()', t);
  END LOOP;
END $$;

-- c. Adoption : lecture soumise à la RLS de l'appelant --------------------------------------------------------------------
ALTER FUNCTION core.pedo_method_is_adopted(uuid, uuid) SECURITY INVOKER;

-- b. Lectures limitées à l'organisation et à la propriété de la ligne -----------------------------------------------------
CREATE OR REPLACE FUNCTION core.before_pedo_record() RETURNS trigger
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
      -- 0028 : exécution de la MÊME organisation et de la MÊME propriété seulement (une exécution d'ailleurs = absente).
      SELECT to_jsonb(r) INTO run FROM core.pedo_calculation_run r WHERE r.id = (j ->> 'calculation_run_id')::uuid
         AND r.organization_id = NEW.organization_id AND r.property_id = NEW.property_id;
      IF run IS NULL THEN
        RAISE EXCEPTION 'core.pedo_calculated_value : exécution de calcul absente de cette propriété' USING ERRCODE = '23503';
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
        -- 0028 : protocole de la MÊME organisation et de la MÊME propriété (un protocole d'ailleurs = absent).
        IF NOT EXISTS (SELECT 1 FROM core.pedo_granulometry_protocol p WHERE p.id = NEW.granulometry_protocol_id
                          AND p.organization_id = NEW.organization_id AND p.property_id = NEW.property_id) THEN
          RAISE EXCEPTION 'core.pedo_calculated_value : protocole granulométrique absent de cette propriété' USING ERRCODE = '23503';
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
    -- 0028 : interprétation de la MÊME organisation et de la MÊME propriété seulement.
    IF NOT EXISTS (SELECT 1 FROM core.pedo_assessment a WHERE a.id = NEW.assessment_id AND a.superseded_at IS NULL
                      AND a.organization_id = NEW.organization_id AND a.property_id = NEW.property_id) THEN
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
    -- 0028 : version remplacée cherchée dans la MÊME organisation (et la MÊME propriété si la table en porte une) ;
    -- un identifiant d'ailleurs est traité comme un identifiant inexistant (même code, même message, aucun verrou posé).
    IF j ? 'property_id' THEN
      EXECUTE format('SELECT to_jsonb(x) FROM core.%I x WHERE x.id = $1 AND x.organization_id = $2 AND x.property_id = $3 FOR UPDATE', TG_TABLE_NAME)
        INTO old USING NEW.supersedes_id, (j ->> 'organization_id')::uuid, (j ->> 'property_id')::uuid;
    ELSE
      EXECUTE format('SELECT to_jsonb(x) FROM core.%I x WHERE x.id = $1 AND x.organization_id = $2 FOR UPDATE', TG_TABLE_NAME)
        INTO old USING NEW.supersedes_id, (j ->> 'organization_id')::uuid;
    END IF;
    IF old IS NULL THEN
      RAISE EXCEPTION 'core.% : enregistrement remplacé absent de cette %', TG_TABLE_NAME, CASE WHEN j ? 'property_id' THEN 'propriété' ELSE 'organisation' END
        USING ERRCODE = '23503';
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


CREATE OR REPLACE FUNCTION core.before_soil_organic_horizon() RETURNS trigger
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
    -- 0028 : version remplacée de la MÊME organisation et de la MÊME propriété seulement (verrou conservé).
    SELECT * INTO old FROM core.soil_organic_horizon x WHERE x.id = NEW.supersedes_id
       AND x.organization_id = NEW.organization_id AND x.property_id = NEW.property_id FOR UPDATE;
    IF old.id IS NULL THEN
      RAISE EXCEPTION 'core.soil_organic_horizon : enregistrement remplacé absent de cette propriété' USING ERRCODE = '23503';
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


CREATE OR REPLACE FUNCTION core.before_wetland_soil_criterion() RETURNS trigger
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
    -- 0028 : version remplacée de la MÊME organisation et de la MÊME propriété seulement (verrou conservé).
    SELECT * INTO old FROM core.wetland_soil_criterion_assessment x WHERE x.id = NEW.supersedes_id
       AND x.organization_id = NEW.organization_id AND x.property_id = NEW.property_id FOR UPDATE;
    IF old.id IS NULL THEN
      RAISE EXCEPTION 'core.wetland_soil_criterion_assessment : enregistrement remplacé absent de cette propriété' USING ERRCODE = '23503';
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


RESET ROLE;
