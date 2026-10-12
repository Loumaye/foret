-- Étape 5D-C2b2b (lot technique) — paramètres explicites des calculs pédologiques et empreinte du calcul.
-- Documentation : docs/step-5/5D_C2B2B_CALCULATION_PARAMETERS.md.
-- Constat (5D-C2b2b § F.2, § F.7) : core.pedo_calculation_run.parameters (0023) n'était contrôlé par rien, et
-- ni les paramètres ni la version de méthode n'étaient figés dans le résultat ; inputs_hash ne couvre que inputs_snapshot.
-- La décision P1 (Bruand, 2026-10-08) exige un paramètre fc_potential versionné, obligatoire quand la méthode sera
-- exécutable, sans valeur par défaut, figé dans le résultat et dans son empreinte.
-- Ce lot pose le MÉCANISME générique, sans aucune donnée scientifique :
--   1. déclaration des paramètres dans la spécification d'une version de méthode (specification.parameters),
--      contrôlée à l'insertion : nom, required (booléen), allowed (liste non vide de codes distincts), AUCUNE valeur par
--      défaut (clé « default » refusée), réservée aux méthodes de calcul ;
--   2. contrôle des paramètres d'une exécution : aucun paramètre non déclaré, valeur parmi allowed, paramètre requis
--      présent si la méthode est exécutable (SPECIFICATION_LOADED) ; pour une méthode METADATA_ONLY (seul NON_EVALUABLE
--      possible), un paramètre fourni doit être valide mais n'est pas exigé ;
--   3. contexte de calcul figé dans chaque valeur calculée (méthode, version, statut de contenu, moteur, paramètres) et
--      empreinte du calcul (entrées + contexte), posés par la base, jamais fournis ;
--   4. cohérence : une correction garde les mêmes paramètres (un autre paramètre = un autre calcul) ; une RU de profil
--      ne somme que des RU d'horizon calculées avec les mêmes paramètres (pas de mélange θ1,5 / θ2,0).
-- Aucune méthode n'est ajoutée, modifiée ou rendue exécutable ; D-19 et Bruand restent METADATA_ONLY ; aucun
-- paramètre fc_potential n'est déclaré sur une méthode existante (le contenu des versions de méthode est immuable :
-- la future version exécutable de Bruand le déclarera).
-- 0001 → 0025 inchangées. Aucune donnée créée ou modifiée. Aucune fonction SECURITY DEFINER.
SET ROLE foret_owner;

-- 1. Déclaration des paramètres d'une version de méthode ------------------------------------------------------------
CREATE FUNCTION ref.check_pedo_method_parameters() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE p jsonb := NEW.specification -> 'parameters'; k text; d jsonb; extra text;
BEGIN
  IF p IS NULL THEN
    RETURN NEW;
  END IF;
  IF NEW.kind <> 'CALCULATION' THEN
    RAISE EXCEPTION 'ref.pedo_method_version : paramètres déclarés pour une méthode qui n''est pas un calcul (%)', NEW.kind USING ERRCODE = '23514';
  END IF;
  IF jsonb_typeof(p) <> 'object' OR p = '{}'::jsonb THEN
    RAISE EXCEPTION 'ref.pedo_method_version : specification.parameters doit être un objet non vide' USING ERRCODE = '23514';
  END IF;
  FOR k, d IN SELECT key, value FROM jsonb_each(p) LOOP
    IF k !~ '^[a-z][a-z0-9_]*$' THEN
      RAISE EXCEPTION 'ref.pedo_method_version : nom de paramètre invalide (%)', k USING ERRCODE = '23514';
    END IF;
    IF jsonb_typeof(d) <> 'object' THEN
      RAISE EXCEPTION 'ref.pedo_method_version : définition du paramètre % invalide', k USING ERRCODE = '23514';
    END IF;
    IF d ? 'default' THEN
      RAISE EXCEPTION 'ref.pedo_method_version : valeur par défaut interdite pour le paramètre % (choix explicite exigé)', k USING ERRCODE = '23514';
    END IF;
    SELECT string_agg(x, ', ') INTO extra FROM jsonb_object_keys(d) x WHERE x NOT IN ('required', 'allowed', 'description');
    IF extra IS NOT NULL THEN
      RAISE EXCEPTION 'ref.pedo_method_version : clé(s) inconnue(s) dans le paramètre % : %', k, extra USING ERRCODE = '23514';
    END IF;
    IF jsonb_typeof(d -> 'required') IS DISTINCT FROM 'boolean' THEN
      RAISE EXCEPTION 'ref.pedo_method_version : paramètre % sans « required » booléen', k USING ERRCODE = '23514';
    END IF;
    IF jsonb_typeof(d -> 'allowed') IS DISTINCT FROM 'array' OR jsonb_array_length(d -> 'allowed') = 0
       OR EXISTS (SELECT 1 FROM jsonb_array_elements(d -> 'allowed') e WHERE jsonb_typeof(e) <> 'string' OR (e #>> '{}') !~ '^[A-Za-z0-9_.-]+$')
       OR (SELECT count(DISTINCT e) FROM jsonb_array_elements_text(d -> 'allowed') e) <> jsonb_array_length(d -> 'allowed') THEN
      RAISE EXCEPTION 'ref.pedo_method_version : paramètre % : « allowed » doit être une liste non vide de codes distincts', k USING ERRCODE = '23514';
    END IF;
  END LOOP;
  RETURN NEW;
END $$;
CREATE TRIGGER pedo_method_version_parameters BEFORE INSERT ON ref.pedo_method_version
  FOR EACH ROW EXECUTE FUNCTION ref.check_pedo_method_parameters();

-- 2. Paramètres d'une exécution de calcul ------------------------------------------------------------------------------
CREATE FUNCTION core.check_pedo_run_parameters() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE m record; decl jsonb; k text; v jsonb;
BEGIN
  IF jsonb_typeof(NEW.parameters) IS DISTINCT FROM 'object' THEN
    RAISE EXCEPTION 'core.pedo_calculation_run : parameters doit être un objet' USING ERRCODE = '23514';
  END IF;
  SELECT v2.method_code, v2.method_version, v2.content_status, v2.specification INTO m FROM ref.pedo_method_version v2 WHERE v2.id = NEW.method_version_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'core.pedo_calculation_run : méthode inconnue' USING ERRCODE = '23503';
  END IF;
  decl := coalesce(m.specification -> 'parameters', '{}'::jsonb);
  FOR k, v IN SELECT key, value FROM jsonb_each(NEW.parameters) LOOP
    IF NOT decl ? k THEN
      RAISE EXCEPTION 'core.pedo_calculation_run : paramètre % non déclaré par la méthode %@%', k, m.method_code, m.method_version USING ERRCODE = '23514';
    END IF;
    IF jsonb_typeof(v) <> 'string' OR NOT (decl -> k -> 'allowed') @> jsonb_build_array(v) THEN
      RAISE EXCEPTION 'core.pedo_calculation_run : valeur % non admise pour le paramètre % (méthode %@%)', v, k, m.method_code, m.method_version USING ERRCODE = '23514';
    END IF;
  END LOOP;
  IF m.content_status = 'SPECIFICATION_LOADED' THEN
    FOR k IN SELECT key FROM jsonb_each(decl) WHERE (value ->> 'required')::boolean LOOP
      IF NOT NEW.parameters ? k THEN
        RAISE EXCEPTION 'core.pedo_calculation_run : paramètre obligatoire % absent (aucune valeur par défaut ; méthode %@%)', k, m.method_code, m.method_version USING ERRCODE = '23514';
      END IF;
    END LOOP;
  END IF;
  RETURN NEW;
END $$;
-- Après les contrôles de 0023 (adoption, nature, cycle de vie : déclencheur « b_before »), ordre alphabétique.
CREATE TRIGGER pedo_calculation_run_c_parameters BEFORE INSERT ON core.pedo_calculation_run
  FOR EACH ROW EXECUTE FUNCTION core.check_pedo_run_parameters();

-- 3. Contexte et empreinte figés dans chaque valeur calculée ------------------------------------------------------------
ALTER TABLE core.pedo_calculated_value
  ADD COLUMN calculation_context jsonb,
  ADD COLUMN calculation_fingerprint text,
  ADD CONSTRAINT pedo_calc_context_object CHECK (calculation_context IS NULL OR jsonb_typeof(calculation_context) = 'object'),
  ADD CONSTRAINT pedo_calc_fingerprint_format CHECK (calculation_fingerprint IS NULL OR calculation_fingerprint ~ '^[0-9a-f]{64}$');
COMMENT ON COLUMN core.pedo_calculated_value.calculation_context IS 'Posé par la base (0026) : méthode, version, statut de contenu, moteur et paramètres de l''exécution, figés au calcul. NULL seulement pour une valeur antérieure à 0026.';
COMMENT ON COLUMN core.pedo_calculated_value.calculation_fingerprint IS 'Posé par la base (0026) : SHA-256 de {spec pedo-calc-fingerprint/1, inputs_hash, contexte sans identifiant d''exécution}. Deux calculs identiques (entrées, méthode, moteur, paramètres) ont la même empreinte.';

CREATE FUNCTION core.freeze_pedo_calculation_context() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE r record; ctx jsonb; old_ctx jsonb; bad int;
BEGIN
  IF NEW.calculation_context IS NOT NULL OR NEW.calculation_fingerprint IS NOT NULL THEN
    RAISE EXCEPTION 'core.pedo_calculated_value : contexte et empreinte du calcul sont posés par la base, jamais fournis' USING ERRCODE = '42501';
  END IF;
  SELECT run.engine_name, run.engine_version, run.parameters, m.id AS method_id, m.method_code, m.method_version, m.content_status INTO r
    FROM core.pedo_calculation_run run JOIN ref.pedo_method_version m ON m.id = run.method_version_id
   WHERE run.id = NEW.calculation_run_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'core.pedo_calculated_value : exécution de calcul absente ou non lisible' USING ERRCODE = '23503';
  END IF;
  ctx := jsonb_build_object('spec', 'pedo-calc-context/1', 'method_version_id', r.method_id, 'method_code', r.method_code,
                            'method_version', r.method_version, 'method_content_status', r.content_status,
                            'engine_name', r.engine_name, 'engine_version', r.engine_version, 'parameters', r.parameters);
  NEW.calculation_context := ctx || jsonb_build_object('calculation_run_id', NEW.calculation_run_id);
  NEW.calculation_fingerprint := encode(sha256(convert_to(jsonb_build_object('spec', 'pedo-calc-fingerprint/1',
                                   'inputs_hash', NEW.inputs_hash, 'context', ctx)::text, 'UTF8')), 'hex');
  -- Correction : mêmes paramètres (un autre paramètre est un autre calcul, pas une correction).
  IF NEW.supersedes_id IS NOT NULL THEN
    SELECT z.calculation_context INTO old_ctx FROM core.pedo_calculated_value z WHERE z.id = NEW.supersedes_id;
    IF old_ctx IS NOT NULL AND (old_ctx -> 'parameters') IS DISTINCT FROM r.parameters THEN
      RAISE EXCEPTION 'core.pedo_calculated_value : une correction garde les paramètres du calcul remplacé (% → %) ; nouveau calcul requis', old_ctx -> 'parameters', r.parameters USING ERRCODE = '23514';
    END IF;
  END IF;
  -- RU de profil : seules des RU d'horizon calculées avec les mêmes paramètres sont sommées.
  IF NEW.quantity = 'RU_PROFILE' AND NEW.value_status <> 'NON_EVALUABLE' AND NEW.intermediates ? 'summed_values' THEN
    SELECT count(*) INTO bad FROM jsonb_array_elements_text(NEW.intermediates -> 'summed_values') e
      LEFT JOIN core.pedo_calculated_value z ON z.id = e::uuid
     WHERE z.id IS NULL OR z.calculation_context IS NULL OR (z.calculation_context -> 'parameters') IS DISTINCT FROM r.parameters;
    IF bad > 0 THEN
      RAISE EXCEPTION 'core.pedo_calculated_value : RU de profil sommant % RU d''horizon de paramètres différents ou sans contexte figé', bad USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
END $$;
-- Après « b_before » (0023), qui pose inputs_hash et contrôle méthode, adoption et exécutabilité.
CREATE TRIGGER pedo_calculated_value_c_context BEFORE INSERT ON core.pedo_calculated_value
  FOR EACH ROW EXECUTE FUNCTION core.freeze_pedo_calculation_context();

RESET ROLE;
