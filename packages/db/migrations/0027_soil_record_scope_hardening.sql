-- Étape 5D-C2e (correctif de sécurité) — insertion des observations C1 : aucune divulgation d'existence hors des droits.
-- Documentation : docs/step-5/5D_C2E_SLOPE_OBSERVATION_ENTRY.md § H.
-- Constat (reproduit par step5d_c2e_soil_record_scope.test.sql) : core.before_soil_record (0022) est SECURITY DEFINER et
-- lit, SANS filtre d'organisation ni de propriété (RLS non appliquée), les enregistrements cités par une insertion :
--   * version remplacée (supersedes_id) : « absent » (23503) si l'identifiant n'existe pas, « une correction reste dans
--     la même propriété » (23514) s'il existe ailleurs, « déjà remplacé » (23514) s'il existe ailleurs et est clos ;
--     et, si la propriété de la ligne est hors des droits de l'utilisateur, la version visée est verrouillée et close par
--     le trigger avant que la RLS refuse la ligne (refus 42501, effet annulé) ;
--   * observation de sol liée (soil_observation_id) et enregistrement parent (horizon, élément, mesure, géomorphologie) :
--     message du trigger si l'identifiant n'existe pas, message de clé étrangère s'il existe dans une autre propriété.
-- Un utilisateur pouvait donc établir, par des insertions directes en foret_app, l'existence et l'état de correction
-- d'enregistrements d'une autre organisation ou d'une propriété non autorisée.
-- Correctif minimal, sans changer le modèle ni les règles :
--   1. garde de portée SECURITY INVOKER, exécutée AVANT le trigger SECURITY DEFINER (déclencheurs « a_scope ») : pour
--      foret_app, la ligne doit appartenir à l'organisation du contexte et à une propriété accessible en écriture —
--      exactement la condition de la politique tenant_insert, simplement vérifiée plus tôt (refus 42501, message fixe,
--      sans lecture d'aucun autre enregistrement) ;
--   2. core.before_soil_record remplacée À L'IDENTIQUE, sauf ses lectures, désormais limitées à l'organisation ET à la
--      propriété de la ligne insérée, avec un message fixe sans identifiant : un enregistrement d'ailleurs est traité
--      exactement comme un enregistrement inexistant (même code, même message).
-- Inchangés : RLS, droits (SELECT, INSERT seulement), clés composites, motif obligatoire, chaîne linéaire de corrections,
-- verrou des corrections concurrentes, clôture par la base, garde d'immuabilité, audit. 0001 → 0026 inchangées.
-- Aucune donnée créée ou modifiée. Aucune nouvelle fonction SECURITY DEFINER (la fonction remplacée l'était déjà).
SET ROLE foret_owner;

-- 1. Garde de portée (SECURITY INVOKER : current_user est le rôle appelant) -------------------------------------------
CREATE FUNCTION core.guard_soil_write_scope() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF current_user = 'foret_app'
     AND NOT (NEW.organization_id IS NOT DISTINCT FROM app.current_org_id() AND coalesce(app.can_access_property(NEW.property_id, 'write'), false)) THEN
    RAISE EXCEPTION 'core.% : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION core.guard_soil_write_scope() FROM PUBLIC;
COMMENT ON FUNCTION core.guard_soil_write_scope() IS
  'Condition de la politique tenant_insert vérifiée AVANT core.before_soil_record (SECURITY DEFINER) : aucune lecture hors des droits de l''utilisateur.';

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement',
                           'site_topography_observation', 'site_geomorphology_observation'] LOOP
    -- Ordre des déclencheurs BEFORE (alphabétique) : a_scope < a_stamp < a_validation < b_before < guard.
    EXECUTE format('CREATE TRIGGER %1$s_a_scope BEFORE INSERT ON core.%1$I FOR EACH ROW EXECUTE FUNCTION core.guard_soil_write_scope()', t);
  END LOOP;
END $$;

-- 2. Lectures limitées à l'organisation et à la propriété de la ligne --------------------------------------------------
CREATE OR REPLACE FUNCTION core.before_soil_record() RETURNS trigger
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
    -- 0027 : observation de sol de la MÊME organisation et de la MÊME propriété seulement.
    IF (j ->> 'soil_observation_id') IS NOT NULL AND NOT EXISTS (
         SELECT 1 FROM core.soil_observation s WHERE s.id = (j ->> 'soil_observation_id')::uuid AND s.superseded_at IS NULL
            AND s.organization_id = NEW.organization_id AND s.property_id = NEW.property_id) THEN
      RAISE EXCEPTION 'core.% : observation de sol absente de cette propriété ou remplacée', TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
  ELSE
    IF TG_TABLE_NAME = 'site_geomorphology_observation' THEN
      parent_table := 'site_topography_observation'; parent_col := 'site_topography_observation_id';
    ELSE
      parent_table := 'soil_observation'; parent_col := 'soil_observation_id';
    END IF;
    -- 0027 : parent de la MÊME organisation et de la MÊME propriété seulement ; message sans identifiant.
    EXECUTE format('SELECT to_jsonb(x) FROM core.%I x WHERE x.id = $1 AND x.organization_id = $2 AND x.property_id = $3', parent_table)
      INTO parent USING (j ->> parent_col)::uuid, NEW.organization_id, NEW.property_id;
    IF parent IS NULL THEN
      RAISE EXCEPTION 'core.% : enregistrement parent absent de cette propriété (aucun enregistrement orphelin)', TG_TABLE_NAME USING ERRCODE = '23503';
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
    -- 0027 : version remplacée cherchée dans la MÊME organisation et la MÊME propriété seulement (verrou conservé) ;
    -- un identifiant d'ailleurs est traité comme un identifiant inexistant (même code, même message, aucun verrou posé).
    EXECUTE format('SELECT to_jsonb(x) FROM core.%I x WHERE x.id = $1 AND x.organization_id = $2 AND x.property_id = $3 FOR UPDATE', TG_TABLE_NAME)
      INTO old USING NEW.supersedes_id, NEW.organization_id, NEW.property_id;
    IF old IS NULL THEN
      RAISE EXCEPTION 'core.% : enregistrement remplacé absent de cette propriété', TG_TABLE_NAME USING ERRCODE = '23503';
    END IF;
    IF old ->> 'superseded_at' IS NOT NULL THEN
      RAISE EXCEPTION 'core.% : l''enregistrement % est déjà remplacé', TG_TABLE_NAME, NEW.supersedes_id USING ERRCODE = '23514';
    END IF;
    IF old ? 'parent_lineage_id' AND old ->> 'parent_lineage_id' IS DISTINCT FROM to_jsonb(NEW) ->> 'parent_lineage_id' THEN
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

RESET ROLE;
