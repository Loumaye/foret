-- Lot 5D-S1 (sécurité transversale des accès inter-organisations) — inventaire de peuplement, pièces sources des
-- observations C1, versions d'UG. Documentation : docs/step-5/5D_S1_SECURITE_TRANSVERSALE.md.
-- Constats reproduits sous le rôle applicatif réel (foret_app + contexte + RLS), avant cette migration :
--   1. inv.before_stand_record (0021, SECURITY DEFINER), exécuté avant la RLS, lisait sans filtre de portée :
--      état cité (inexistant 23514 / actif ailleurs 23503 par la clé composite) ; version remplacée lue FOR UPDATE
--      (inexistante 23503 / ailleurs 23514 « même propriété » / remplacée 23514 « déjà remplacé ») ; libellé d'espèce
--      comparé au texte d'un libellé d'une autre organisation ; organisation déclarée étrangère : état existant → RLS,
--      inexistant → message du trigger ; pièce source CONFIDENTIELLE invisible acceptée (contrôle d'organisation seul) ;
--   2. core.before_soil_record (0027) : pièce source confidentielle invisible acceptée pour un collaborateur ;
--   3. core.before_mu_version (0020, SECURITY DEFINER) : version remplacée lue FOR UPDATE sans filtre ; cible déjà
--      remplacée ailleurs 23514 « déjà remplacé » contre 23503 (clé composite) pour un identifiant inexistant ; cible
--      active ailleurs verrouillée puis close (annulé ensuite par la clé composite).
-- Correction minimale (modèle 0027 / 0028 / 0029) :
--   * garde SECURITY INVOKER inv.guard_stand_write_scope (déclencheur <table>_a_access sur les 8 tables) et
--     core.guard_mu_write_scope (management_unit_version_a_access) : rôle foret_app, organisation du contexte et
--     propriété accessible en écriture, sinon 42501 à message fixe, sans aucune lecture ;
--   * garde SECURITY INVOKER core.guard_source_attachment (déclencheur <table>_a_source) sur inv.stand_state,
--     core.soil_observation, core.soil_measurement, core.site_topography_observation : appelant non gestionnaire, la
--     pièce source doit être visible sous sa RLS (confidentialité), sinon la réponse du contrôle historique
--     (« pièce source hors de l'organisation », 42501). Gestionnaire : la RLS se réduit à l'organisation, déjà vérifiée ;
--   * inv.before_stand_record et core.before_mu_version remplacées à l'identique, sauf : état cité, libellé et version
--     remplacée cherchés dans l'organisation (et la propriété) de la ligne ; état cité absent de la propriété → 23503
--     (message fixe), état remplacé → 23514 (message historique). Verrous FOR UPDATE conservés, sur la portée seulement.
-- Inchangés : migrations 0001 → 0030, RLS, droits, clés, immuabilité, historiques, audit, données.
SET ROLE foret_owner;

CREATE FUNCTION inv.guard_stand_write_scope() RETURNS trigger
  LANGUAGE plpgsql SECURITY INVOKER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF current_user = 'foret_app'
     AND (NEW.organization_id IS DISTINCT FROM app.current_org_id()
          OR NOT coalesce(app.can_access_property(NEW.property_id, 'write'), false)) THEN
    RAISE EXCEPTION 'inv.% : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;

CREATE FUNCTION core.guard_mu_write_scope() RETURNS trigger
  LANGUAGE plpgsql SECURITY INVOKER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF current_user = 'foret_app'
     AND (NEW.organization_id IS DISTINCT FROM app.current_org_id()
          OR NOT coalesce(app.can_access_property(NEW.property_id, 'write'), false)) THEN
    RAISE EXCEPTION 'core.% : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)', TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;

CREATE FUNCTION core.guard_source_attachment() RETURNS trigger
  LANGUAGE plpgsql SECURITY INVOKER SET search_path = pg_catalog, pg_temp AS $$
DECLARE a uuid := (to_jsonb(NEW) ->> 'source_attachment_id')::uuid;
BEGIN
  IF current_user = 'foret_app' AND a IS NOT NULL AND NOT coalesce(app.can_manage(), false)
     AND NOT EXISTS (SELECT 1 FROM core.attachment x WHERE x.id = a) THEN
    RAISE EXCEPTION '%.% : pièce source hors de l''organisation', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION inv.guard_stand_write_scope(), core.guard_mu_write_scope(), core.guard_source_attachment() FROM PUBLIC;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['stand_state', 'stand_composition_entry', 'stand_regeneration_observation', 'stand_health_observation',
                           'stand_quality_observation', 'stand_observation', 'stand_deadwood_observation', 'crop_tree_event'] LOOP
    EXECUTE format('CREATE TRIGGER %1$s_a_access BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.guard_stand_write_scope()', t);
  END LOOP;
END $$;
CREATE TRIGGER management_unit_version_a_access BEFORE INSERT ON core.management_unit_version
  FOR EACH ROW EXECUTE FUNCTION core.guard_mu_write_scope();
CREATE TRIGGER stand_state_a_source BEFORE INSERT ON inv.stand_state FOR EACH ROW EXECUTE FUNCTION core.guard_source_attachment();
CREATE TRIGGER soil_observation_a_source BEFORE INSERT ON core.soil_observation FOR EACH ROW EXECUTE FUNCTION core.guard_source_attachment();
CREATE TRIGGER soil_measurement_a_source BEFORE INSERT ON core.soil_measurement FOR EACH ROW EXECUTE FUNCTION core.guard_source_attachment();
CREATE TRIGGER site_topography_observation_a_source BEFORE INSERT ON core.site_topography_observation FOR EACH ROW EXECUTE FUNCTION core.guard_source_attachment();

-- Identique à 0021, sauf : état cité, libellé d'espèce et enregistrement remplacé cherchés dans la portée de la ligne.
CREATE OR REPLACE FUNCTION inv.before_stand_record() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE j jsonb := to_jsonb(NEW); old jsonb; prev_reason text := current_setting('app.change_reason', true); parent_closed timestamptz;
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
    -- 5D-S1 : état cherché dans l'organisation et la propriété de la ligne (absent → 23503, remplacé → 23514).
    SELECT s.superseded_at INTO parent_closed FROM inv.stand_state s
     WHERE s.id = (j ->> 'stand_state_id')::uuid AND s.organization_id = NEW.organization_id AND s.property_id = NEW.property_id;
    IF NOT FOUND THEN
      RAISE EXCEPTION 'inv.% : état de peuplement absent de cette propriété', TG_TABLE_NAME USING ERRCODE = '23503';
    END IF;
    IF parent_closed IS NOT NULL THEN
      RAISE EXCEPTION 'inv.% : état de peuplement absent ou remplacé (rattacher à l''enregistrement actif)', TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    IF (j ->> 'species_label_id') IS NOT NULL AND NOT EXISTS (SELECT 1 FROM inv.species_label l WHERE l.id = (j ->> 'species_label_id')::uuid
                                                                 AND l.organization_id = NEW.organization_id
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
    EXECUTE format('SELECT to_jsonb(x) FROM inv.%I x WHERE x.id = $1 AND x.organization_id = $2 AND x.property_id = $3 FOR UPDATE', TG_TABLE_NAME)
      INTO old USING NEW.supersedes_id, NEW.organization_id, NEW.property_id;
    IF old IS NULL THEN
      RAISE EXCEPTION 'inv.% : enregistrement remplacé absent de cette propriété', TG_TABLE_NAME USING ERRCODE = '23503';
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

-- Identique à 0020, sauf : version remplacée cherchée (et verrouillée) dans l'organisation et la propriété de la ligne ;
-- absente ou hors portée : refus 23503 à message fixe (avant l'index unique, qui ne connaît pas la portée).
CREATE OR REPLACE FUNCTION core.before_mu_version() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE old core.management_unit_version%ROWTYPE; prev_reason text := current_setting('app.change_reason', true);
BEGIN
  IF NEW.valid_to_recorded_at IS NOT NULL THEN
    RAISE EXCEPTION 'core.management_unit_version : valid_to_recorded_at est posé par la base, jamais fourni' USING ERRCODE = '42501';
  END IF;
  IF NEW.superseded_at IS NOT NULL THEN
    RAISE EXCEPTION 'core.management_unit_version : superseded_at est posé par la base, jamais fourni' USING ERRCODE = '42501';
  END IF;
  NEW.valid_to_recorded_at := CASE WHEN NEW.valid_to IS NOT NULL THEN NEW.recorded_at END;
  -- Sans motif, rien n'est clos : le CHECK management_unit_version_supersede_reason refuse la ligne.
  IF NEW.supersedes_version_id IS NOT NULL AND coalesce(length(btrim(NEW.supersede_reason)), 0) > 0 THEN
    SELECT * INTO old FROM core.management_unit_version WHERE id = NEW.supersedes_version_id
       AND organization_id = NEW.organization_id AND property_id = NEW.property_id FOR UPDATE;
    IF FOUND THEN
      IF old.superseded_at IS NOT NULL THEN
        RAISE EXCEPTION 'core.management_unit_version : l''enregistrement % est déjà remplacé', old.id USING ERRCODE = '23514';
      END IF;
      IF NEW.recorded_at < old.recorded_at THEN
        RAISE EXCEPTION 'core.management_unit_version : correction enregistrée avant l''enregistrement corrigé' USING ERRCODE = '23514';
      END IF;
      PERFORM set_config('app.change_reason', 'Remplacé par ' || NEW.id || ' : ' || NEW.supersede_reason, true);
      PERFORM set_config('core.mu_supersede_id', old.id::text, true);
      UPDATE core.management_unit_version SET superseded_at = NEW.recorded_at WHERE id = old.id;
      PERFORM set_config('core.mu_supersede_id', '', true);
      PERFORM set_config('app.change_reason', coalesce(prev_reason, ''), true);
    ELSIF NEW.supersedes_version_id IS DISTINCT FROM NEW.id THEN
      -- 5D-S1 : absent ou hors de la portée de la ligne → refus ici, avant l'index unique sur supersedes_version_id
      -- (qui, lui, ne connaît pas la portée et révélait une version déjà remplacée ailleurs). Auto-supersession : le
      -- CHECK historique répond (23514).
      RAISE EXCEPTION 'core.management_unit_version : version remplacée absente de cette propriété' USING ERRCODE = '23503';
    END IF;
  END IF;
  RETURN NEW;
END $$;

RESET ROLE;
