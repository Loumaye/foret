-- Étape 5D-D2b.1 — protocole de mesure étendu, partie TERRAIN et CALCUL (observation, constats, exécutions, valeurs).
-- Non spatial. Documentation : docs/step-5/5D_D2B1_IMPLEMENTATION.md.
-- Principes :
--   * inv.tree_measurement n'est PAS modifiée (16 colonnes, contraintes, déclencheurs, droits) : le détail de mesure est un
--     objet complémentaire 0..1, inséré seulement dans le lot d'import ouvert de la révision de placette (patron 4B) ;
--   * PC-06 : un diamètre lu en cm reste dans dbh_cm (aucun doublon dans le détail) ; une circonférence ou une autre unité
--     reste dans le détail, dbh_cm NULL — jamais de diamètre fictif, de zéro ni de valeur convertie dans dbh_cm. Si la mesure
--     d'arbre n'a aucune autre donnée, sa contrainte « au moins une donnée » (0011) est satisfaite par un MARQUEUR de nature
--     sans nombre dans extra_variables : {"measurement_detail": "D2B1_DETAIL", "measured_quantity": "<grandeur>"} ;
--   * PC-10 : constats d'observation dans une table dédiée liée au détail (inv.import_finding n'est pas réutilisée) ;
--   * calculs : exécution EXPLICITE (outil tooling/inventory/run-measurement-calculation.ts), jamais par déclencheur ; la base
--     recalcule l'instantané des entrées, pose l'empreinte des entrées, le contexte et l'empreinte du calcul, et vérifie les
--     valeurs vérifiables (d = c/π avec le π mathématique ; moyenne exacte) ;
--   * COMPUTED / NON_EVALUABLE + motif (S24) ; NOT_COMPUTABLE reste le contrat de 4C ;
--   * aucune fonction SECURITY DEFINER : toute lecture d'un déclencheur passe par la RLS de l'appelant (aucune lecture
--     inter-organisation, aucun oracle d'existence : message fixe).
SET ROLE foret_owner;

-- 1. Détail de mesure d'arbre (S23) ----------------------------------------------------------------------------------------
CREATE TABLE inv.tree_measurement_detail (
  id                         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id            uuid NOT NULL,
  property_id                uuid NOT NULL,
  tree_measurement_id        uuid NOT NULL UNIQUE REFERENCES inv.tree_measurement(id),
  profile_id                 uuid REFERENCES ref.inventory_measurement_profile(id),
  measured_quantity          text NOT NULL CHECK (measured_quantity IN ('DIAMETER', 'CIRCUMFERENCE', 'UNKNOWN')),
  raw_value                  numeric CHECK (raw_value > 0),
  raw_unit                   text REFERENCES ref.unit(code),
  raw_value_as_written       text,
  reading_mode               text NOT NULL,
  reading_mode_other_text    text,
  height_status              text NOT NULL CHECK (height_status IN ('NOMINAL', 'ACTUAL', 'UNKNOWN')),
  non_standard_reason        text CHECK (non_standard_reason IN ('FORK', 'DEFECT_AT_HEIGHT', 'OTHER')),
  non_standard_comment       text,
  instrument_used_code       text NOT NULL,
  instrument_used_other_text text,
  borderline_observation     text NOT NULL,
  source_locator             text NOT NULL CHECK (length(btrim(source_locator)) > 0),
  created_at                 timestamptz NOT NULL DEFAULT now(),
  recorded_by                uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  UNIQUE (id, property_id),
  CONSTRAINT tree_measurement_detail_raw_unit CHECK ((raw_value IS NULL) = (raw_unit IS NULL)),
  CONSTRAINT tree_measurement_detail_non_standard CHECK ((non_standard_reason = 'OTHER') = (coalesce(length(btrim(non_standard_comment)), 0) > 0)),
  CONSTRAINT tree_measurement_detail_comment_only_with_reason CHECK (non_standard_reason IS NOT NULL OR non_standard_comment IS NULL)
);
COMMENT ON TABLE inv.tree_measurement_detail IS '5D-D2b.1 : complément immuable d''une mesure d''arbre existante (grandeur, valeur brute selon PC-06, mode de lecture, statut de hauteur, instrument utilisé, observation d''arbre limite). Aucune catégorie n''y est jamais écrite.';
COMMENT ON COLUMN inv.tree_measurement_detail.raw_value IS 'Valeur brute telle que lue (jamais arrondie ni convertie). NULL pour un diamètre lu en cm (la valeur est dbh_cm) ou pour deux lectures perpendiculaires (inv.tree_measurement_reading).';

-- 2. Lectures (PC-07) ------------------------------------------------------------------------------------------------------
CREATE TABLE inv.tree_measurement_reading (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id    uuid NOT NULL,
  property_id        uuid NOT NULL,
  detail_id          uuid NOT NULL,
  reading_index      integer NOT NULL CHECK (reading_index > 0),
  reading_value      numeric NOT NULL CHECK (reading_value > 0),
  reading_unit       text NOT NULL REFERENCES ref.unit(code),
  reading_as_written text,
  created_at         timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (detail_id, property_id) REFERENCES inv.tree_measurement_detail (id, property_id),
  UNIQUE (detail_id, reading_index)
);
COMMENT ON TABLE inv.tree_measurement_reading IS '5D-D2b.1 : lecture brute d''un détail en deux diamètres perpendiculaires ; la moyenne est une valeur calculée, jamais stockée ici.';

-- 3. Exécutions et valeurs calculées ---------------------------------------------------------------------------------------
CREATE TABLE inv.measurement_calculation_run (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id   uuid NOT NULL,
  property_id       uuid NOT NULL,
  method_version_id uuid NOT NULL REFERENCES ref.measurement_method_version(id),
  engine_name       text NOT NULL CHECK (length(btrim(engine_name)) > 0),
  engine_version    text NOT NULL CHECK (length(btrim(engine_version)) > 0),
  parameters        jsonb NOT NULL CHECK (jsonb_typeof(parameters) = 'object'),
  run_at            timestamptz NOT NULL DEFAULT now(),
  recorded_by       uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  UNIQUE (id, property_id)
);

CREATE TABLE inv.measurement_calculated_value (
  id                       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id          uuid NOT NULL,
  property_id              uuid NOT NULL,
  calculation_run_id       uuid NOT NULL,
  detail_id                uuid NOT NULL,
  calculation_kind         text NOT NULL CHECK (calculation_kind IN ('DIAMETER_FROM_CIRCUMFERENCE', 'READING_MEAN', 'THRESHOLD_STATUS', 'SIZE_CATEGORY')),
  value_status             text NOT NULL CHECK (value_status IN ('COMPUTED', 'NON_EVALUABLE')),
  value_numeric            numeric,
  unit_code                text REFERENCES ref.unit(code),
  value_code               text,
  reason_code              text,
  missing_criteria         text[] NOT NULL,
  intermediates            jsonb NOT NULL CHECK (jsonb_typeof(intermediates) = 'object'),
  assumptions              text[] NOT NULL,
  inputs_snapshot          jsonb NOT NULL,
  inputs_hash              text,
  profile_id               uuid REFERENCES ref.inventory_measurement_profile(id),
  profile_content_hash     text,
  referential_id           uuid REFERENCES ref.size_category_referential(id),
  referential_content_hash text,
  calculation_context      jsonb,
  calculation_fingerprint  text,
  recorded_at              timestamptz NOT NULL DEFAULT now(),
  recorded_by              uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (calculation_run_id, property_id) REFERENCES inv.measurement_calculation_run (id, property_id),
  FOREIGN KEY (detail_id, property_id) REFERENCES inv.tree_measurement_detail (id, property_id),
  UNIQUE (calculation_run_id, detail_id, calculation_kind),
  UNIQUE (id, property_id),
  CONSTRAINT measurement_value_status CHECK (CASE value_status
      WHEN 'COMPUTED' THEN reason_code IS NULL AND cardinality(missing_criteria) = 0 AND (value_numeric IS NOT NULL OR value_code IS NOT NULL)
      ELSE value_numeric IS NULL AND value_code IS NULL AND unit_code IS NULL AND reason_code IS NOT NULL END),
  CONSTRAINT measurement_value_numeric_kind CHECK ((value_numeric IS NOT NULL) = (value_status = 'COMPUTED' AND calculation_kind IN ('DIAMETER_FROM_CIRCUMFERENCE', 'READING_MEAN'))),
  CONSTRAINT measurement_value_code_kind CHECK ((value_code IS NOT NULL) = (value_status = 'COMPUTED' AND calculation_kind IN ('THRESHOLD_STATUS', 'SIZE_CATEGORY'))),
  CONSTRAINT measurement_value_unit CHECK ((value_numeric IS NULL) = (unit_code IS NULL)),
  CONSTRAINT measurement_value_threshold_code CHECK (calculation_kind <> 'THRESHOLD_STATUS' OR value_code IS NULL OR value_code IN ('MEETS_THRESHOLD', 'BELOW_THRESHOLD')),
  CONSTRAINT measurement_value_conversion_assumptions CHECK (calculation_kind <> 'DIAMETER_FROM_CIRCUMFERENCE' OR value_status <> 'COMPUTED' OR cardinality(assumptions) > 0),
  CONSTRAINT measurement_value_reason CHECK (reason_code IS NULL OR reason_code IN (
      'MEASUREMENT_PROFILE_MISSING', 'MEASURED_QUANTITY_UNKNOWN', 'UNIT_UNKNOWN', 'CONVERSION_SOURCE_NOT_CIRCUMFERENCE',
      'THRESHOLD_UNDECLARED', 'THRESHOLD_INFERENCE_NOT_VALIDATED', 'THRESHOLD_OPERATOR_UNKNOWN', 'THRESHOLD_QUANTITY_MISMATCH',
      'THRESHOLD_CLASS_NOT_RESOLVABLE', 'THRESHOLD_POPULATION_UNRESOLVED', 'ROUNDING_RULE_UNKNOWN', 'ROUNDING_TIE_RULE_UNSPECIFIED',
      'CATEGORY_REFERENTIAL_MISSING', 'CLASS_BOUNDARY_RULE_UNKNOWN', 'CATEGORY_QUANTITY_MISMATCH', 'CATEGORY_BOUNDARY_OVERLAP',
      'CATEGORY_NOT_COVERED', 'MEASUREMENT_HEIGHT_UNKNOWN', 'MEASUREMENT_HEIGHT_MISMATCH', 'REFERENCE_HEIGHT_UNKNOWN',
      'CONVERSION_METHOD_NOT_ACTIVE', 'READINGS_INCOMPLETE', 'CLASS_READING_NOT_A_MEASURE')),
  CONSTRAINT measurement_value_fingerprint_format CHECK (calculation_fingerprint IS NULL OR calculation_fingerprint ~ '^[0-9a-f]{64}$')
);
COMMENT ON TABLE inv.measurement_calculated_value IS '5D-D2b.1 : valeur calculée (diamètre depuis une circonférence, moyenne de lectures, statut de seuil, catégorie) ou NON_EVALUABLE motivée. Entrées recalculées et empreintes posées par la base ; jamais réinjectée dans l''observation.';

-- 4. Constats d'observation (PC-10) ----------------------------------------------------------------------------------------
CREATE TABLE inv.tree_measurement_finding (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id      uuid NOT NULL,
  property_id          uuid NOT NULL,
  detail_id            uuid NOT NULL,
  tree_measurement_id  uuid NOT NULL REFERENCES inv.tree_measurement(id),
  calculated_value_id  uuid,
  finding_code         text NOT NULL CHECK (finding_code ~ '^[A-Z][A-Z0-9_]*$'),
  severity             text NOT NULL CHECK (severity IN ('info', 'warning', 'blocking')),
  message              text NOT NULL CHECK (length(btrim(message)) > 0),
  evidence             jsonb NOT NULL CHECK (jsonb_typeof(evidence) = 'object' AND evidence <> '{}'),
  status               text NOT NULL CHECK (status IN ('open', 'resolved', 'accepted')),
  resolution_note      text,
  resolved_by          uuid REFERENCES core.app_user(id),
  resolved_at          timestamptz,
  created_at           timestamptz NOT NULL DEFAULT now(),
  created_by           uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (detail_id, property_id) REFERENCES inv.tree_measurement_detail (id, property_id),
  FOREIGN KEY (calculated_value_id, property_id) REFERENCES inv.measurement_calculated_value (id, property_id),
  CONSTRAINT tree_measurement_finding_closure CHECK (status = 'open' OR (coalesce(length(btrim(resolution_note)), 0) > 0 AND resolved_by IS NOT NULL AND resolved_at IS NOT NULL)),
  CONSTRAINT tree_measurement_finding_open CHECK (status <> 'open' OR (resolution_note IS NULL AND resolved_by IS NULL AND resolved_at IS NULL))
);
COMMENT ON TABLE inv.tree_measurement_finding IS '5D-D2b.1 (PC-10) : constat d''observation lié au détail de mesure (instrument, grandeur, hauteur, mesure sous le seuil). Ne corrige rien ; seule la clôture humaine est permise.';

-- 5. Gardes ----------------------------------------------------------------------------------------------------------------
-- Portée d'écriture (patron 0031) : rôle applicatif, organisation du contexte, propriété accessible en écriture ; message fixe.
CREATE FUNCTION inv.guard_measurement_write_scope() RETURNS trigger
  LANGUAGE plpgsql SECURITY INVOKER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF current_user = 'foret_app'
     AND (NEW.organization_id IS DISTINCT FROM app.current_org_id()
          OR NOT coalesce(app.can_access_property(NEW.property_id, 'write'), false)) THEN
    RAISE EXCEPTION 'inv.% : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;

-- Détail : mesure visible dans la portée de la ligne, lot ouvert, profil ACTIVE déduit, cohérence PC-06, hauteur, codes.
CREATE FUNCTION inv.check_tree_measurement_detail() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE tm record; prof record; marker text;
BEGIN
  SELECT t.dbh_cm, t.dbh_measure_height_m, t.extra_variables, r.import_batch_id, r.protocol_version_id INTO tm
    FROM inv.tree_measurement t JOIN inv.plot_revision r ON r.id = t.plot_revision_id
   WHERE t.id = NEW.tree_measurement_id AND t.organization_id = NEW.organization_id AND t.property_id = NEW.property_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'inv.tree_measurement_detail : mesure d''arbre absente ou hors de la portée de la ligne' USING ERRCODE = '23503';
  END IF;
  PERFORM inv.check_batch_open(tm.import_batch_id);   -- RV-11
  SELECT p.id, p.profile_origin, p.measured_quantity, p.nominal_height_status INTO prof
    FROM ref.inventory_measurement_profile p WHERE p.protocol_version_id = tm.protocol_version_id AND p.status = 'ACTIVE';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'inv.tree_measurement_detail : aucun profil de mesure ACTIVE pour la version de protocole de la placette' USING ERRCODE = '23514';
  END IF;
  IF NEW.profile_id IS NOT NULL AND NEW.profile_id <> prof.id THEN
    RAISE EXCEPTION 'inv.tree_measurement_detail : profil différent de celui de la version de protocole de la placette' USING ERRCODE = '23514';
  END IF;
  NEW.profile_id := prof.id;
  NEW.created_at := now();
  IF current_user = 'foret_app' THEN NEW.recorded_by := app.current_user_id(); END IF;
  -- RV-01 : UNKNOWN réservé à un profil historique.
  IF NEW.measured_quantity = 'UNKNOWN' AND prof.profile_origin <> 'HISTORICAL_RECONSTRUCTION' THEN
    RAISE EXCEPTION 'inv.tree_measurement_detail : grandeur UNKNOWN refusée sous un profil documenté' USING ERRCODE = '23514';
  END IF;
  -- RV-16 / RV-04 : codes des vocabulaires actifs ; OTHER ⇔ texte.
  PERFORM ref.require_inventory_term('READING_MODE', NEW.reading_mode, NEW.reading_mode_other_text, 'Détail de mesure (mode de lecture)');
  PERFORM ref.require_inventory_term('INSTRUMENT', NEW.instrument_used_code, NEW.instrument_used_other_text, 'Détail de mesure (instrument utilisé)');
  PERFORM ref.require_inventory_term('BORDERLINE_OBSERVATION', NEW.borderline_observation, NULL, 'Détail de mesure (arbre limite)');
  -- RV-02 : unité de nature longueur.
  PERFORM ref.check_length_unit(NEW.raw_unit, 'Détail de mesure (valeur brute)');
  -- PC-06 : une seule source de la valeur brute, jamais de valeur fictive ou convertie dans dbh_cm.
  IF NEW.reading_mode = 'TWO_PERPENDICULAR' THEN
    IF NEW.measured_quantity <> 'DIAMETER' THEN
      RAISE EXCEPTION 'inv.tree_measurement_detail : deux lectures perpendiculaires portent sur des diamètres' USING ERRCODE = '23514';
    END IF;
    IF NEW.raw_value IS NOT NULL OR tm.dbh_cm IS NOT NULL THEN
      RAISE EXCEPTION 'inv.tree_measurement_detail : deux lectures perpendiculaires : valeurs dans les lectures seulement (ni valeur brute ni dbh_cm, la moyenne est calculée)' USING ERRCODE = '23514';
    END IF;
  ELSIF NEW.measured_quantity = 'DIAMETER' AND NEW.raw_unit IS NULL THEN
    IF tm.dbh_cm IS NULL THEN
      RAISE EXCEPTION 'inv.tree_measurement_detail : diamètre sans valeur (dbh_cm vide et aucune valeur brute)' USING ERRCODE = '23514';
    END IF;
  ELSIF NEW.measured_quantity = 'DIAMETER' AND NEW.raw_unit = 'cm' THEN
    RAISE EXCEPTION 'inv.tree_measurement_detail : un diamètre lu en cm reste dans dbh_cm, sans doublon dans le détail (PC-06)' USING ERRCODE = '23514';
  ELSE
    -- Circonférence, grandeur inconnue ou diamètre dans une autre unité : valeur brute dans le détail, dbh_cm vide (RV-17).
    IF NEW.raw_value IS NULL THEN
      RAISE EXCEPTION 'inv.tree_measurement_detail : valeur brute et unité obligatoires pour une % (ou une unité autre que le cm)', lower(NEW.measured_quantity) USING ERRCODE = '23514';
    END IF;
    IF tm.dbh_cm IS NOT NULL THEN
      RAISE EXCEPTION 'inv.tree_measurement_detail : dbh_cm renseigné alors que la valeur brute est une % ou une autre unité (incohérence RAW_VALUE_INCONSISTENT_WITH_TREE_MEASUREMENT)', lower(NEW.measured_quantity) USING ERRCODE = '23514';
    END IF;
  END IF;
  -- Marqueur de nature dans extra_variables : exact, sans nombre, cohérent avec la grandeur du détail.
  IF tm.extra_variables ? 'measurement_detail' OR tm.extra_variables ? 'measured_quantity' THEN
    marker := tm.extra_variables ->> 'measurement_detail';
    IF marker IS DISTINCT FROM 'D2B1_DETAIL' OR jsonb_typeof(tm.extra_variables -> 'measurement_detail') <> 'string'
       OR (tm.extra_variables -> 'measured_quantity') IS DISTINCT FROM to_jsonb(NEW.measured_quantity) THEN
      RAISE EXCEPTION 'inv.tree_measurement_detail : marqueur extra_variables invalide (attendu {"measurement_detail": "D2B1_DETAIL", "measured_quantity": "%"})', NEW.measured_quantity USING ERRCODE = '23514';
    END IF;
    -- Jamais de seconde source numérique : une mesure portant le marqueur n'a aucun nombre dans extra_variables.
    IF EXISTS (SELECT 1 FROM jsonb_each(tm.extra_variables) e WHERE jsonb_typeof(e.value) = 'number') THEN
      RAISE EXCEPTION 'inv.tree_measurement_detail : extra_variables porte un nombre à côté du marqueur (la valeur brute est dans le détail seulement)' USING ERRCODE = '23514';
    END IF;
  END IF;
  -- RV-05 : hauteur de mesure ; la hauteur réelle est la colonne existante dbh_measure_height_m (PC-08), jamais 1,30 m supposé.
  IF (NEW.height_status = 'ACTUAL') <> (tm.dbh_measure_height_m IS NOT NULL) THEN
    RAISE EXCEPTION 'inv.tree_measurement_detail : statut de hauteur % incohérent avec dbh_measure_height_m', NEW.height_status USING ERRCODE = '23514';
  END IF;
  IF NEW.height_status = 'NOMINAL' AND prof.nominal_height_status <> 'DECLARED' THEN
    RAISE EXCEPTION 'inv.tree_measurement_detail : hauteur NOMINAL alors que le profil n''a pas de hauteur nominale déclarée' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;

-- Lecture : détail visible, deux lectures perpendiculaires de diamètre, lot encore ouvert.
CREATE FUNCTION inv.check_tree_measurement_reading() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE d record;
BEGIN
  SELECT x.reading_mode, x.measured_quantity, r.import_batch_id INTO d
    FROM inv.tree_measurement_detail x JOIN inv.tree_measurement t ON t.id = x.tree_measurement_id JOIN inv.plot_revision r ON r.id = t.plot_revision_id
   WHERE x.id = NEW.detail_id AND x.organization_id = NEW.organization_id AND x.property_id = NEW.property_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'inv.tree_measurement_reading : détail absent ou hors de la portée de la ligne' USING ERRCODE = '23503';
  END IF;
  PERFORM inv.check_batch_open(d.import_batch_id);
  IF d.reading_mode <> 'TWO_PERPENDICULAR' OR NEW.reading_index > 2 THEN
    RAISE EXCEPTION 'inv.tree_measurement_reading : lectures réservées aux deux diamètres perpendiculaires (index 1 ou 2)' USING ERRCODE = '23514';
  END IF;
  PERFORM ref.check_length_unit(NEW.reading_unit, 'Lecture');
  NEW.created_at := now();
  RETURN NEW;
END $$;

-- Constats d'observation posés par la base à l'insertion d'un détail (divergences seulement, jamais de correction).
CREATE FUNCTION inv.raise_tree_measurement_findings() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE prof record; tm record;
BEGIN
  SELECT p.measured_quantity, p.nominal_height_status, p.nominal_height_value, p.nominal_height_unit INTO prof
    FROM ref.inventory_measurement_profile p WHERE p.id = NEW.profile_id;
  SELECT t.dbh_measure_height_m INTO tm FROM inv.tree_measurement t WHERE t.id = NEW.tree_measurement_id;
  -- Instrument utilisé absent des instruments prévus (comparaison impossible si l'un ou l'autre est UNKNOWN).
  IF NEW.instrument_used_code <> 'UNKNOWN'
     AND EXISTS (SELECT 1 FROM ref.measurement_profile_instrument i WHERE i.profile_id = NEW.profile_id AND i.instrument_code <> 'UNKNOWN')
     AND NOT EXISTS (SELECT 1 FROM ref.measurement_profile_instrument i WHERE i.profile_id = NEW.profile_id AND i.instrument_code = NEW.instrument_used_code
                        AND (NEW.instrument_used_code <> 'OTHER' OR btrim(i.instrument_other_text) = btrim(NEW.instrument_used_other_text))) THEN
    INSERT INTO inv.tree_measurement_finding (organization_id, property_id, detail_id, tree_measurement_id, finding_code, severity, message, evidence, status)
    VALUES (NEW.organization_id, NEW.property_id, NEW.id, NEW.tree_measurement_id, 'INSTRUMENT_PLANNED_VS_USED_DIVERGENCE', 'info',
            'Instrument utilisé absent des instruments prévus par le profil (aucune correction)',
            jsonb_build_object('used', NEW.instrument_used_code, 'used_other_text', NEW.instrument_used_other_text,
                               'planned', (SELECT jsonb_agg(i.instrument_code ORDER BY i.instrument_code) FROM ref.measurement_profile_instrument i WHERE i.profile_id = NEW.profile_id)), 'open');
  END IF;
  IF NEW.measured_quantity <> 'UNKNOWN' AND prof.measured_quantity <> 'UNKNOWN' AND NEW.measured_quantity <> prof.measured_quantity THEN
    INSERT INTO inv.tree_measurement_finding (organization_id, property_id, detail_id, tree_measurement_id, finding_code, severity, message, evidence, status)
    VALUES (NEW.organization_id, NEW.property_id, NEW.id, NEW.tree_measurement_id, 'MEASURED_QUANTITY_VS_PROTOCOL_DIVERGENCE', 'warning',
            'Grandeur mesurée différente de celle prévue par le profil (aucune correction)',
            jsonb_build_object('observed', NEW.measured_quantity, 'profile', prof.measured_quantity), 'open');
  END IF;
  IF NEW.height_status = 'ACTUAL' AND prof.nominal_height_status = 'DECLARED'
     AND tm.dbh_measure_height_m IS DISTINCT FROM ref.length_in_m(prof.nominal_height_value, prof.nominal_height_unit) THEN
    INSERT INTO inv.tree_measurement_finding (organization_id, property_id, detail_id, tree_measurement_id, finding_code, severity, message, evidence, status)
    VALUES (NEW.organization_id, NEW.property_id, NEW.id, NEW.tree_measurement_id, 'MEASUREMENT_HEIGHT_DIFFERS_FROM_NOMINAL', 'info',
            'Hauteur de mesure réelle différente de la hauteur nominale (fait documenté, pas une erreur)',
            jsonb_build_object('actual_m', tm.dbh_measure_height_m::text, 'nominal', prof.nominal_height_value::text || ' ' || prof.nominal_height_unit), 'open');
  END IF;
  RETURN NULL;
END $$;

-- Constat d'observation : code de niveau observation et gravité du vocabulaire, détail visible, clôture humaine seulement.
CREATE FUNCTION inv.guard_tree_measurement_finding() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE t jsonb; tmid uuid;
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'inv.tree_measurement_finding : suppression interdite' USING ERRCODE = '42501';
  END IF;
  IF TG_OP = 'INSERT' THEN
    t := ref.require_inventory_term('MEASUREMENT_FINDING', NEW.finding_code, NULL, 'Constat d''observation');
    IF t -> 'attributes' ->> 'level' <> 'observation' OR t -> 'attributes' ->> 'severity' <> NEW.severity THEN
      RAISE EXCEPTION 'Constat d''observation : code % de niveau % ou gravité attendue % (reçue %)', NEW.finding_code, t -> 'attributes' ->> 'level',
        t -> 'attributes' ->> 'severity', NEW.severity USING ERRCODE = '23514';
    END IF;
    IF NEW.status <> 'open' THEN
      RAISE EXCEPTION 'Constat d''observation : un constat est créé ouvert' USING ERRCODE = '23514';
    END IF;
    SELECT x.tree_measurement_id INTO tmid FROM inv.tree_measurement_detail x
     WHERE x.id = NEW.detail_id AND x.organization_id = NEW.organization_id AND x.property_id = NEW.property_id;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'inv.tree_measurement_finding : détail absent ou hors de la portée de la ligne' USING ERRCODE = '23503';
    END IF;
    NEW.tree_measurement_id := tmid;
    -- Une mesure sous le seuil se constate seulement depuis un test de seuil calculé « BELOW_THRESHOLD » du même détail.
    IF (NEW.finding_code = 'MEASURED_BELOW_DECLARED_THRESHOLD')
       <> (NEW.calculated_value_id IS NOT NULL AND EXISTS (SELECT 1 FROM inv.measurement_calculated_value v WHERE v.id = NEW.calculated_value_id
              AND v.detail_id = NEW.detail_id AND v.calculation_kind = 'THRESHOLD_STATUS' AND v.value_status = 'COMPUTED' AND v.value_code = 'BELOW_THRESHOLD')) THEN
      RAISE EXCEPTION 'Constat d''observation : MEASURED_BELOW_DECLARED_THRESHOLD exige (et lui seul) un test de seuil calculé BELOW_THRESHOLD du même détail' USING ERRCODE = '23514';
    END IF;
    NEW.created_at := now();
    IF current_user = 'foret_app' THEN NEW.created_by := app.current_user_id(); END IF;
    RETURN NEW;
  END IF;
  IF OLD.status <> 'open'
     OR (to_jsonb(OLD) - ARRAY['status', 'resolution_note', 'resolved_by', 'resolved_at']) <> (to_jsonb(NEW) - ARRAY['status', 'resolution_note', 'resolved_by', 'resolved_at']) THEN
    RAISE EXCEPTION 'inv.tree_measurement_finding : seule la clôture d''un constat ouvert est permise' USING ERRCODE = '42501';
  END IF;
  IF current_user = 'foret_app' THEN
    IF app.current_user_id() IS NULL THEN
      RAISE EXCEPTION 'inv.tree_measurement_finding : clôture sans utilisateur identifié' USING ERRCODE = '42501';
    END IF;
    NEW.resolved_by := app.current_user_id();
    NEW.resolved_at := now();
  END IF;
  RETURN NEW;
END $$;

-- 6. Entrées d'un calcul : projection canonique, lue sous la RLS de l'appelant (NULL si le détail n'est pas visible) ----------
-- Toutes les valeurs numériques sont portées en texte (aucune perte, empreinte reproductible côté moteur).
CREATE FUNCTION inv.measurement_calc_input(p_detail uuid, p_kind text) RETURNS jsonb
  LANGUAGE plpgsql STABLE SET search_path = pg_catalog, pg_temp AS $$
DECLARE d record; tm record; p record; res jsonb; ref_id uuid;
BEGIN
  SELECT * INTO d FROM inv.tree_measurement_detail x WHERE x.id = p_detail;
  IF NOT FOUND OR p_kind NOT IN ('DIAMETER_FROM_CIRCUMFERENCE', 'READING_MEAN', 'THRESHOLD_STATUS', 'SIZE_CATEGORY') THEN
    RETURN NULL;
  END IF;
  SELECT t.id, t.dbh_cm, t.dbh_measure_height_m, t.species_label_id INTO tm FROM inv.tree_measurement t WHERE t.id = d.tree_measurement_id;
  SELECT * INTO p FROM ref.inventory_measurement_profile q WHERE q.id = d.profile_id;
  res := jsonb_build_object(
    'detail', jsonb_build_object('id', d.id::text, 'measured_quantity', d.measured_quantity, 'raw_value', d.raw_value::text, 'raw_unit', d.raw_unit,
                                 'reading_mode', d.reading_mode, 'height_status', d.height_status),
    'tree', jsonb_build_object('id', tm.id::text, 'dbh_cm', tm.dbh_cm::text, 'dbh_measure_height_m', tm.dbh_measure_height_m::text),
    'profile', CASE WHEN p.id IS NULL THEN NULL ELSE jsonb_build_object(
                 'id', p.id::text, 'status', p.status, 'content_hash', p.content_hash::text, 'origin', p.profile_origin, 'measured_quantity', p.measured_quantity,
                 'nominal_height_status', p.nominal_height_status, 'nominal_height_value', p.nominal_height_value::text, 'nominal_height_unit', p.nominal_height_unit,
                 'rounding_rule', p.rounding_rule, 'rounding_resolution_value', p.rounding_resolution_value::text, 'rounding_resolution_unit', p.rounding_resolution_unit,
                 'rounding_tie_rule', p.rounding_tie_rule, 'category_selection', p.category_selection, 'category_basis', p.category_basis) END,
    'units', (SELECT jsonb_object_agg(u.code, u.factor_to_canonical::text) FROM ref.unit u WHERE u.kind = 'length'));
  IF p_kind <> 'DIAMETER_FROM_CIRCUMFERENCE' THEN
    res := res || jsonb_build_object('readings', (SELECT coalesce(jsonb_agg(jsonb_build_object('index', r.reading_index, 'value', r.reading_value::text, 'unit', r.reading_unit)
                                                            ORDER BY r.reading_index), '[]') FROM inv.tree_measurement_reading r WHERE r.detail_id = d.id));
  END IF;
  IF p_kind = 'THRESHOLD_STATUS' THEN
    res := res || jsonb_build_object(
      'thresholds', (SELECT coalesce(jsonb_agg(e ORDER BY e), '[]') FROM (
          SELECT jsonb_build_object('id', t.id::text, 'quantity', t.threshold_quantity, 'value', t.threshold_value::text, 'unit', t.threshold_unit,
                                    'class_label', t.threshold_class_label, 'operator', t.operator, 'population_scope', t.population_scope,
                                    'species_codes', (SELECT to_jsonb(array_agg(s ORDER BY s)) FROM unnest(t.population_species_codes) s),
                                    'compartment_code', t.population_compartment_code) AS e
            FROM ref.measurement_profile_threshold t WHERE t.profile_id = d.profile_id) x),
      'inferences', (SELECT coalesce(jsonb_agg(e ORDER BY e), '[]') FROM (
          SELECT jsonb_build_object('id', i.id::text, 'status', i.status, 'quantity', i.inferred_quantity, 'value', i.inferred_value::text, 'unit', i.inferred_unit,
                                    'class_label', i.inferred_class_label, 'operator', i.inferred_operator, 'population_scope', i.population_scope,
                                    'species_codes', (SELECT to_jsonb(array_agg(s ORDER BY s)) FROM unnest(i.population_species_codes) s),
                                    'compartment_code', i.population_compartment_code) AS e
            FROM ref.measurement_threshold_inference i WHERE i.profile_id = d.profile_id AND i.superseded_at IS NULL) x),
      -- Population : seules les interprétations CONFIRMÉES par un humain (0011) déterminent l'essence ou l'état de la tige.
      'population_facts', jsonb_build_object(
          'species_code', (SELECT s.species_code FROM inv.species_label_interpretation s WHERE s.species_label_id = tm.species_label_id
                             AND s.aspect = 'species' AND s.status = 'confirmed' AND s.superseded_at IS NULL),
          'stem_state', (SELECT s.stem_state FROM inv.species_label_interpretation s WHERE s.species_label_id = tm.species_label_id
                           AND s.aspect = 'stem_state' AND s.status = 'confirmed' AND s.superseded_at IS NULL),
          'compartment_code', NULL));
  END IF;
  IF p_kind = 'SIZE_CATEGORY' THEN
    ref_id := p.category_referential_id;
    res := res || jsonb_build_object(
      'referential', (SELECT jsonb_build_object('id', r.id::text, 'status', r.status, 'content_status', r.content_status, 'content_hash', r.content_hash::text,
                                                'reference_quantity', r.reference_quantity, 'reference_unit', r.reference_unit,
                                                'reference_height_status', r.reference_height_status, 'reference_height_value', r.reference_height_value::text,
                                                'reference_height_unit', r.reference_height_unit,
                                                'definitions', (SELECT coalesce(jsonb_agg(jsonb_build_object('code', c.category_code, 'order', c.sort_order,
                                                                   'lower', c.lower_bound_value::text, 'lower_inclusivity', c.lower_bound_inclusivity,
                                                                   'upper', c.upper_bound_value::text, 'upper_inclusivity', c.upper_bound_inclusivity) ORDER BY c.sort_order), '[]')
                                                                  FROM ref.size_category_definition c WHERE c.referential_id = r.id))
                        FROM ref.size_category_referential r WHERE r.id = ref_id),
      'conversion_method', (SELECT CASE WHEN count(*) = 1 THEN jsonb_build_object('code', min(m.method_code), 'version', min(m.method_version)) END
                              FROM ref.measurement_method_version m
                             WHERE m.kind = 'CONVERSION' AND m.lifecycle_status = 'ACTIVE' AND m.content_status = 'SPECIFICATION_LOADED'));
  END IF;
  RETURN res;
END $$;

-- Exécution : méthode existante (une méthode non exécutable ne produira que des NON_EVALUABLE, voir valeur).
CREATE FUNCTION inv.check_measurement_calculation_run() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM ref.measurement_method_version m WHERE m.id = NEW.method_version_id) THEN
    RAISE EXCEPTION 'inv.measurement_calculation_run : méthode inconnue' USING ERRCODE = '23503';
  END IF;
  NEW.run_at := now();
  IF current_user = 'foret_app' THEN NEW.recorded_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

-- Valeur : entrées recalculées par la base, méthode compatible et exécutable pour COMPUTED, valeurs vérifiables vérifiées,
-- empreintes et contexte posés par la base (patron 0026).
CREATE FUNCTION inv.check_measurement_calculated_value() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE run record; inp jsonb; expected jsonb; ctx jsonb; d record; r1 record; r2 record; f1 numeric; f2 numeric; mean numeric; want_kind text;
BEGIN
  IF NEW.inputs_hash IS NOT NULL OR NEW.calculation_context IS NOT NULL OR NEW.calculation_fingerprint IS NOT NULL
     OR NEW.profile_id IS NOT NULL OR NEW.profile_content_hash IS NOT NULL OR NEW.referential_id IS NOT NULL OR NEW.referential_content_hash IS NOT NULL THEN
    RAISE EXCEPTION 'inv.measurement_calculated_value : empreintes, contexte et dépendances sont posés par la base, jamais fournis' USING ERRCODE = '42501';
  END IF;
  SELECT x.organization_id, x.property_id, x.engine_name, x.engine_version, x.parameters, m.id AS method_id, m.method_code, m.method_version, m.kind,
         m.content_status, m.lifecycle_status, m.assumptions INTO run
    FROM inv.measurement_calculation_run x JOIN ref.measurement_method_version m ON m.id = x.method_version_id
   WHERE x.id = NEW.calculation_run_id AND x.organization_id = NEW.organization_id AND x.property_id = NEW.property_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'inv.measurement_calculated_value : exécution absente ou hors de la portée de la ligne' USING ERRCODE = '23503';
  END IF;
  want_kind := CASE NEW.calculation_kind WHEN 'DIAMETER_FROM_CIRCUMFERENCE' THEN 'CONVERSION' WHEN 'READING_MEAN' THEN 'READING_AGGREGATION'
                                         WHEN 'THRESHOLD_STATUS' THEN 'THRESHOLD_TEST' ELSE 'CATEGORY_ASSIGNMENT' END;
  IF run.kind <> want_kind THEN
    RAISE EXCEPTION 'inv.measurement_calculated_value : méthode de nature % incompatible avec %', run.kind, NEW.calculation_kind USING ERRCODE = '23514';
  END IF;
  SELECT x.measured_quantity, x.raw_value, x.raw_unit, x.reading_mode, x.profile_id INTO d FROM inv.tree_measurement_detail x
   WHERE x.id = NEW.detail_id AND x.organization_id = NEW.organization_id AND x.property_id = NEW.property_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'inv.measurement_calculated_value : détail absent ou hors de la portée de la ligne' USING ERRCODE = '23503';
  END IF;
  inp := inv.measurement_calc_input(NEW.detail_id, NEW.calculation_kind);
  expected := jsonb_build_object('spec', 'measurement-calc-input/1', 'calculation_kind', NEW.calculation_kind, 'input', inp);
  IF NEW.inputs_snapshot IS DISTINCT FROM expected THEN
    RAISE EXCEPTION 'inv.measurement_calculated_value : instantané des entrées différent des données actuelles (recalculer)' USING ERRCODE = '23514';
  END IF;
  NEW.profile_id := d.profile_id;
  NEW.profile_content_hash := inp -> 'profile' ->> 'content_hash';
  IF NEW.calculation_kind = 'SIZE_CATEGORY' AND jsonb_typeof(inp -> 'referential') = 'object' THEN
    NEW.referential_id := (inp -> 'referential' ->> 'id')::uuid;
    NEW.referential_content_hash := inp -> 'referential' ->> 'content_hash';
  END IF;
  IF NEW.value_status = 'COMPUTED' THEN
    -- NE-19 : une méthode non active ou non chargée ne produit que des NON_EVALUABLE.
    IF run.lifecycle_status <> 'ACTIVE' OR run.content_status <> 'SPECIFICATION_LOADED' THEN
      RAISE EXCEPTION 'inv.measurement_calculated_value : méthode %@% non exécutable : NON_EVALUABLE uniquement', run.method_code, run.method_version USING ERRCODE = '23514';
    END IF;
    IF NEW.calculation_kind = 'DIAMETER_FROM_CIRCUMFERENCE' THEN
      -- INV-05 : d = c/π, π mathématique (pi() en double précision, identique au moteur), même unité, hypothèses de la méthode portées.
      IF d.measured_quantity <> 'CIRCUMFERENCE' OR d.raw_value IS NULL OR NEW.unit_code IS DISTINCT FROM d.raw_unit
         OR NEW.value_numeric::float8 <> d.raw_value::float8 / pi() OR NOT (NEW.assumptions @> run.assumptions) THEN
        RAISE EXCEPTION 'inv.measurement_calculated_value : conversion incohérente (attendu c/π avec le π mathématique, unité de la circonférence, hypothèses de forme)' USING ERRCODE = '23514';
      END IF;
    ELSIF NEW.calculation_kind = 'READING_MEAN' THEN
      SELECT r.reading_value, r.reading_unit INTO r1 FROM inv.tree_measurement_reading r WHERE r.detail_id = NEW.detail_id AND r.reading_index = 1;
      SELECT r.reading_value, r.reading_unit INTO r2 FROM inv.tree_measurement_reading r WHERE r.detail_id = NEW.detail_id AND r.reading_index = 2;
      f1 := (SELECT u.factor_to_canonical::numeric FROM ref.unit u WHERE u.code = r1.reading_unit);
      f2 := (SELECT u.factor_to_canonical::numeric FROM ref.unit u WHERE u.code = r2.reading_unit);
      mean := (r1.reading_value + r2.reading_value * f2 / f1) / 2;
      IF d.reading_mode <> 'TWO_PERPENDICULAR' OR r1.reading_value IS NULL OR r2.reading_value IS NULL
         OR NEW.unit_code IS DISTINCT FROM r1.reading_unit OR NEW.value_numeric <> mean THEN
        RAISE EXCEPTION 'inv.measurement_calculated_value : moyenne incohérente avec les deux lectures' USING ERRCODE = '23514';
      END IF;
    ELSIF NEW.calculation_kind = 'SIZE_CATEGORY' THEN
      IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements(inp -> 'referential' -> 'definitions') e WHERE e ->> 'code' = NEW.value_code) THEN
        RAISE EXCEPTION 'inv.measurement_calculated_value : catégorie % absente du référentiel du profil', NEW.value_code USING ERRCODE = '23514';
      END IF;
    END IF;
  END IF;
  NEW.inputs_hash := encode(sha256(convert_to(NEW.inputs_snapshot::text, 'UTF8')), 'hex');
  ctx := jsonb_build_object('spec', 'measurement-calc-context/1', 'method_version_id', run.method_id::text, 'method_code', run.method_code,
                            'method_version', run.method_version, 'method_kind', run.kind, 'method_content_status', run.content_status,
                            'method_lifecycle_status', run.lifecycle_status, 'engine_name', run.engine_name, 'engine_version', run.engine_version,
                            'parameters', run.parameters);
  NEW.calculation_context := ctx || jsonb_build_object('calculation_run_id', NEW.calculation_run_id::text);
  NEW.calculation_fingerprint := encode(sha256(convert_to(jsonb_build_object('spec', 'measurement-calc-fingerprint/1', 'inputs_hash', NEW.inputs_hash,
                                                                              'context', ctx)::text, 'UTF8')), 'hex');
  NEW.recorded_at := now();
  IF current_user = 'foret_app' THEN NEW.recorded_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

-- 7. Déclencheurs, RLS, privilèges, audit, immuabilité -------------------------------------------------------------------------
-- Nom « <table>_a_write_scope » : s'exécute avant « _b_check » ; il ne reprend ni le suffixe « _a_access » / « _a_source »
-- (inventaire figé S1-S03) ni « _a_scope » (inventaires figés C2EA-R01 / S1-X01), que ces contrôles historiques comptent.
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['tree_measurement_detail', 'tree_measurement_reading', 'measurement_calculation_run', 'measurement_calculated_value',
                           'tree_measurement_finding'] LOOP
    CALL inv.setup_property_table(t);
    EXECUTE format('CREATE TRIGGER %1$s_a_write_scope BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.guard_measurement_write_scope()', t);
  END LOOP;
  FOREACH t IN ARRAY ARRAY['tree_measurement_detail', 'tree_measurement_reading', 'measurement_calculation_run', 'measurement_calculated_value'] LOOP
    CALL inv.make_immutable(t);
    EXECUTE format('REVOKE UPDATE, DELETE ON inv.%I FROM foret_app', t);
  END LOOP;
END $$;
REVOKE DELETE ON inv.tree_measurement_finding FROM foret_app;
CREATE TRIGGER tree_measurement_detail_b_check BEFORE INSERT ON inv.tree_measurement_detail FOR EACH ROW EXECUTE FUNCTION inv.check_tree_measurement_detail();
CREATE TRIGGER tree_measurement_detail_z_findings AFTER INSERT ON inv.tree_measurement_detail FOR EACH ROW EXECUTE FUNCTION inv.raise_tree_measurement_findings();
CREATE TRIGGER tree_measurement_reading_b_check BEFORE INSERT ON inv.tree_measurement_reading FOR EACH ROW EXECUTE FUNCTION inv.check_tree_measurement_reading();
CREATE TRIGGER measurement_calculation_run_b_check BEFORE INSERT ON inv.measurement_calculation_run FOR EACH ROW EXECUTE FUNCTION inv.check_measurement_calculation_run();
CREATE TRIGGER measurement_calculated_value_b_check BEFORE INSERT ON inv.measurement_calculated_value FOR EACH ROW EXECUTE FUNCTION inv.check_measurement_calculated_value();
CREATE TRIGGER tree_measurement_finding_b_guard BEFORE INSERT OR UPDATE OR DELETE ON inv.tree_measurement_finding FOR EACH ROW EXECUTE FUNCTION inv.guard_tree_measurement_finding();

REVOKE ALL ON FUNCTION inv.guard_measurement_write_scope(), inv.measurement_calc_input(uuid, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION inv.measurement_calc_input(uuid, text) TO foret_app;

RESET ROLE;
