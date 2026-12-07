-- Étape 5D-D2c, lot D — mesures dendrométriques supplémentaires et provenance des mesures (décision Q-T3). Non spatial.
-- Documentation : docs/step-5/5D_D2C_LOT_D_MESURES_SUPPLEMENTAIRES.md. Moteurs purs : @foret/caliper-inventory (SupplementaryMeasurements),
-- @foret/cubage (grandeurs CUT_HEIGHT, CIRCUMFERENCE, DMM ; provenances admises).
-- Principes :
--   * aucune migration existante n'est modifiée ; aucune colonne, aucun déclencheur ni aucune politique n'est ajouté à
--     inv.tree_measurement ou inv.plot (définition inchangée : empreintes D2B1-00d, D2C-00e, LCS-00d) ; aucune donnée
--     existante n'est réécrite ; aucune unité n'est ajoutée au référentiel (22 unités, D2C-00f) ;
--   * Q-T3 : les données restent FACULTATIVES pour un inventaire ordinaire au compas ; elles ne deviennent obligatoires que
--     pour l'arbre cubé par une méthode qui les déclare (contrôle du moteur @foret/cubage, au calcul) ;
--   * nouvelle table inv.tree_supplementary_measurement : hauteur de découpe ou marchande (avec la définition de la découpe),
--     décroissance métrique (DMM, unité du diamètre par unité de longueur, sans unité composée nouvelle) et PROVENANCE de la
--     hauteur totale déjà relevée dans inv.tree_measurement (la valeur n'est pas dupliquée : elle doit être égale) ;
--     provenance obligatoire (mesurée sur le terrain, estimée, calculée, importée), méthode obligatoire pour une valeur
--     estimée ou calculée, référence de la source obligatoire pour une valeur importée ; une seule ligne en vigueur par
--     arbre et par grandeur ; correction = nouvelle ligne motivée qui remplace (immuable, auditée) ;
--   * la circonférence réellement mesurée reste dans inv.tree_measurement_detail (0035, grandeur CIRCUMFERENCE, valeur brute,
--     statut de hauteur) : elle n'est pas dupliquée ici ;
--   * seule évolution d'un objet existant : ref.check_volume_method_version (0036) est remplacée par une version IDENTIQUE
--     qui admet en plus les grandeurs d'entrée CUT_HEIGHT (définition de découpe exigée), CIRCUMFERENCE (hauteur de mesure
--     exigée) et DMM (unité du dénominateur exigée), et les provenances admises par la source ; aucune autre règle ne change ;
--   * aucune fonction SECURITY DEFINER ; toute garde s'exécute avec les droits de l'appelant (RLS comprise) et fixe son
--     search_path.
SET ROLE foret_owner;

-- 1. Mesures supplémentaires d'un arbre (Q-T3) ----------------------------------------------------------------------------------
CREATE TABLE inv.tree_supplementary_measurement (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id     uuid NOT NULL,
  property_id         uuid NOT NULL,
  tree_measurement_id uuid NOT NULL REFERENCES inv.tree_measurement(id),
  quantity            text NOT NULL CHECK (quantity IN ('TOTAL_HEIGHT', 'CUT_HEIGHT', 'DMM')),
  value               numeric NOT NULL CHECK (value >= 0),
  value_unit          text NOT NULL REFERENCES ref.unit(code),
  per_length_unit     text REFERENCES ref.unit(code),
  cut_kind            text CHECK (cut_kind IN ('TOP_DIAMETER', 'DESCRIBED')),
  cut_diameter_value  numeric CHECK (cut_diameter_value > 0),
  cut_diameter_unit   text REFERENCES ref.unit(code),
  cut_description     text,
  provenance          text NOT NULL CHECK (provenance IN ('FIELD_MEASURED', 'ESTIMATED', 'CALCULATED', 'IMPORTED')),
  method_description  text,
  source_reference    text,
  source_locator      text NOT NULL CHECK (length(btrim(source_locator)) > 0),
  supersedes_id       uuid UNIQUE REFERENCES inv.tree_supplementary_measurement(id),
  correction_reason   text,
  recorded_by         uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  created_at          timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  CONSTRAINT tree_supplementary_value_positive CHECK (quantity = 'DMM' OR value > 0),
  CONSTRAINT tree_supplementary_per_length CHECK ((quantity = 'DMM') = (per_length_unit IS NOT NULL)),
  CONSTRAINT tree_supplementary_cut CHECK (CASE
      WHEN quantity <> 'CUT_HEIGHT' THEN cut_kind IS NULL AND cut_diameter_value IS NULL AND cut_diameter_unit IS NULL AND cut_description IS NULL
      WHEN cut_kind = 'TOP_DIAMETER' THEN cut_diameter_value IS NOT NULL AND cut_diameter_unit IS NOT NULL AND cut_description IS NULL
      WHEN cut_kind = 'DESCRIBED' THEN cut_diameter_value IS NULL AND cut_diameter_unit IS NULL AND length(btrim(coalesce(cut_description, ''))) > 0
      ELSE false END),
  CONSTRAINT tree_supplementary_method CHECK (provenance NOT IN ('ESTIMATED', 'CALCULATED') OR length(btrim(coalesce(method_description, ''))) > 0),
  CONSTRAINT tree_supplementary_source CHECK (provenance <> 'IMPORTED' OR length(btrim(coalesce(source_reference, ''))) > 0),
  CONSTRAINT tree_supplementary_correction CHECK ((supersedes_id IS NULL) = (correction_reason IS NULL) AND (correction_reason IS NULL OR length(btrim(correction_reason)) > 0))
);
COMMENT ON TABLE inv.tree_supplementary_measurement IS '5D-D2c lot D (Q-T3) : donnée dendrométrique supplémentaire d''un arbre relevé — hauteur de découpe ou marchande (avec la définition de la découpe), décroissance métrique (DMM), ou provenance de la hauteur totale déjà relevée (valeur égale exigée). Provenance obligatoire (mesurée, estimée, calculée, importée), méthode ou source selon la provenance. Facultative pour un inventaire ordinaire ; exigée seulement par une méthode de cubage qui la déclare. Le relevé d''arbre n''est jamais modifié. Correction = nouvelle ligne motivée. Immuable.';
COMMENT ON COLUMN inv.tree_supplementary_measurement.value IS 'Valeur telle que relevée, dans value_unit (longueur) ; pour DMM : longueur de diamètre par per_length_unit de longueur (ex. cm par m). Jamais convertie ni arrondie.';

CREATE VIEW inv.tree_supplementary_measurement_current WITH (security_invoker = true) AS
  SELECT s.* FROM inv.tree_supplementary_measurement s
   WHERE NOT EXISTS (SELECT 1 FROM inv.tree_supplementary_measurement n WHERE n.supersedes_id = s.id);

CREATE FUNCTION inv.check_tree_supplementary_measurement() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE t record; prev record; f numeric;
BEGIN
  SELECT x.total_height_m INTO t FROM inv.tree_measurement x WHERE x.id = NEW.tree_measurement_id AND x.property_id = NEW.property_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'inv.tree_supplementary_measurement : arbre absent ou hors de la portée de la ligne' USING ERRCODE = '23503';
  END IF;
  SELECT u.factor_to_canonical INTO f FROM ref.unit u WHERE u.code = NEW.value_unit AND u.kind = 'length';
  IF NOT FOUND THEN
    RAISE EXCEPTION 'inv.tree_supplementary_measurement : unité de longueur attendue (%)', NEW.value_unit USING ERRCODE = '23514';
  END IF;
  IF NEW.per_length_unit IS NOT NULL AND NOT EXISTS (SELECT 1 FROM ref.unit u WHERE u.code = NEW.per_length_unit AND u.kind = 'length') THEN
    RAISE EXCEPTION 'inv.tree_supplementary_measurement : unité de longueur attendue au dénominateur de la DMM (%)', NEW.per_length_unit USING ERRCODE = '23514';
  END IF;
  IF NEW.cut_diameter_unit IS NOT NULL AND NOT EXISTS (SELECT 1 FROM ref.unit u WHERE u.code = NEW.cut_diameter_unit AND u.kind = 'length') THEN
    RAISE EXCEPTION 'inv.tree_supplementary_measurement : unité de longueur attendue pour le diamètre de découpe (%)', NEW.cut_diameter_unit USING ERRCODE = '23514';
  END IF;
  IF NEW.quantity = 'TOTAL_HEIGHT' THEN
    -- Provenance de la hauteur totale déjà relevée : la valeur n'est jamais dupliquée ni remplacée ici.
    IF t.total_height_m IS NULL THEN
      RAISE EXCEPTION 'inv.tree_supplementary_measurement : provenance d''une hauteur totale non relevée' USING ERRCODE = '23514';
    END IF;
    IF NEW.value * f <> t.total_height_m THEN
      RAISE EXCEPTION 'inv.tree_supplementary_measurement : la valeur doit être celle de la hauteur totale relevée (aucune autre valeur)' USING ERRCODE = '23514';
    END IF;
  ELSIF NEW.quantity = 'CUT_HEIGHT' AND t.total_height_m IS NOT NULL AND NEW.value * f > t.total_height_m THEN
    RAISE EXCEPTION 'inv.tree_supplementary_measurement : hauteur de découpe supérieure à la hauteur totale relevée' USING ERRCODE = '23514';
  END IF;
  IF NEW.supersedes_id IS NULL THEN
    IF EXISTS (SELECT 1 FROM inv.tree_supplementary_measurement_current c
                WHERE c.tree_measurement_id = NEW.tree_measurement_id AND c.property_id = NEW.property_id AND c.quantity = NEW.quantity) THEN
      RAISE EXCEPTION 'inv.tree_supplementary_measurement : une valeur est déjà en vigueur pour cet arbre et cette grandeur ; la nouvelle doit la remplacer' USING ERRCODE = '23514';
    END IF;
  ELSE
    SELECT s.tree_measurement_id, s.quantity INTO prev FROM inv.tree_supplementary_measurement s WHERE s.id = NEW.supersedes_id AND s.property_id = NEW.property_id;
    IF NOT FOUND OR prev.tree_measurement_id IS DISTINCT FROM NEW.tree_measurement_id OR prev.quantity IS DISTINCT FROM NEW.quantity THEN
      RAISE EXCEPTION 'inv.tree_supplementary_measurement : la valeur remplacée doit porter sur le même arbre et la même grandeur' USING ERRCODE = '23514';
    END IF;
  END IF;
  NEW.created_at := now();
  IF current_user = 'foret_app' THEN NEW.recorded_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

-- 2. Catalogue des méthodes : nouvelles grandeurs d'entrée (Q-T3) ------------------------------------------------------------
-- Remplacement de ref.check_volume_method_version (0036) : texte IDENTIQUE, sauf le contrôle des grandeurs d'entrée, qui
-- admet en plus CUT_HEIGHT, CIRCUMFERENCE et DMM avec leurs précisions obligatoires, et les provenances admises.
CREATE OR REPLACE FUNCTION ref.check_volume_method_version() RETURNS trigger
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
    IF q IN ('DBH', 'TOTAL_HEIGHT', 'CUT_HEIGHT', 'CIRCUMFERENCE', 'DMM') THEN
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
    -- Lot D (Q-T3) : précisions propres aux nouvelles grandeurs, réservées à elles ; aucune valeur par défaut.
    IF (q = 'CUT_HEIGHT') <> (i ? 'cut') THEN
      RAISE EXCEPTION 'Méthode de cubage : définition de découpe exigée pour une hauteur de découpe, et réservée à elle (%)', nm USING ERRCODE = '23514';
    END IF;
    IF q = 'CUT_HEIGHT' AND NOT (CASE i -> 'cut' ->> 'kind'
        WHEN 'TOP_DIAMETER' THEN jsonb_typeof(i -> 'cut' -> 'value_cm') = 'number' AND (i -> 'cut' ->> 'value_cm')::numeric > 0
        WHEN 'DESCRIBED' THEN length(btrim(coalesce(i -> 'cut' ->> 'description', ''))) > 0
        ELSE false END) THEN
      RAISE EXCEPTION 'Méthode de cubage : définition de découpe invalide (%)', nm USING ERRCODE = '23514';
    END IF;
    IF (q = 'CIRCUMFERENCE') <> (i ? 'reference_height_m')
       OR (q = 'CIRCUMFERENCE' AND NOT (jsonb_typeof(i -> 'reference_height_m') = 'number' AND (i ->> 'reference_height_m')::numeric > 0)) THEN
      RAISE EXCEPTION 'Méthode de cubage : hauteur de mesure exigée pour une circonférence, et réservée à elle (%)', nm USING ERRCODE = '23514';
    END IF;
    IF (q = 'DMM') <> (i ? 'per_unit')
       OR (q = 'DMM' AND NOT EXISTS (SELECT 1 FROM ref.unit u WHERE u.code = i ->> 'per_unit' AND u.kind = 'length')) THEN
      RAISE EXCEPTION 'Méthode de cubage : unité de longueur du dénominateur exigée pour une DMM, et réservée à elle (%)', nm USING ERRCODE = '23514';
    END IF;
    IF i ? 'accepted_provenance' AND (q NOT IN ('TOTAL_HEIGHT', 'CUT_HEIGHT', 'CIRCUMFERENCE', 'DMM')
       OR jsonb_typeof(i -> 'accepted_provenance') <> 'array' OR jsonb_array_length(i -> 'accepted_provenance') = 0
       OR EXISTS (SELECT 1 FROM jsonb_array_elements_text(i -> 'accepted_provenance') p WHERE p NOT IN ('FIELD_MEASURED', 'ESTIMATED', 'CALCULATED', 'IMPORTED'))) THEN
      RAISE EXCEPTION 'Méthode de cubage : provenances admises vides, inconnues ou sans objet (%)', nm USING ERRCODE = '23514';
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

-- 3. RLS, privilèges, audit, gardes, immuabilité ---------------------------------------------------------------------------------
DO $$
DECLARE t text := 'tree_supplementary_measurement';
BEGIN
  CALL inv.setup_property_table(t);
  EXECUTE format('CREATE TRIGGER %1$s_a_write_scope BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.guard_volume_write_scope()', t);
  EXECUTE format('CREATE TRIGGER %1$s_b_check BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.check_%1$s()', t);
  CALL inv.make_immutable(t);
  EXECUTE format('REVOKE UPDATE, DELETE ON inv.%I FROM foret_app', t);
END $$;
GRANT SELECT ON inv.tree_supplementary_measurement_current TO foret_app;

RESET ROLE;
