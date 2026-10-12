-- 0029 — Étape 5D-C2e : liens de pièces jointes (core.attachment_link) sans divulgation d'existence hors des droits.
--
-- Constat (reproduit sous le rôle applicatif réel, voir docs/step-5/evidence/local-5d-c2e-0029-2026-10-09/) :
-- core.check_attachment_link_org() (SECURITY DEFINER, dernière version 0024) vérifie la pièce jointe et l'objet lié en
-- contournant la RLS, uniquement par organisation, AVANT la clause WITH CHECK de la politique tenant_write. Selon que
-- l'identifiant fourni existe ou non hors des droits de l'appelant, la réponse diffère :
--   * collaborateur : une pièce CONFIDENTIELLE invisible de sa propre organisation est ACCEPTÉE (lien créé, verrou FOR KEY
--     SHARE posé par la clé étrangère), alors qu'un identifiant inexistant est refusé (42501) ;
--   * collaborateur : un objet lié d'une propriété NON AUTORISÉE de sa propre organisation est ACCEPTÉ, alors qu'un
--     identifiant inexistant est refusé (23503) ;
--   * lecture seule ou organisation déclarée étrangère : pièce existante → 42501 « new row violates row-level security
--     policy… » ; pièce inexistante → 42501 « Pièce jointe … hors de l'organisation … » (messages différents).
--
-- Correctif minimal, sur le modèle de 0027 et 0028 :
--   * garde SECURITY INVOKER core.guard_attachment_link_scope(), trigger attachment_link_a_scope (BEFORE INSERT OR
--     UPDATE, exécuté avant attachment_link_org par ordre alphabétique), active seulement pour le rôle foret_app :
--       1. organisation déclarée = organisation du contexte ET droit d'écriture, sinon 42501 (message fixe) ;
--       2. si l'appelant n'est PAS gestionnaire : la pièce jointe doit être visible sous sa RLS (organisation et
--          confidentialité), sinon 42501 (message fixe) ; pour les types d'objets vérifiés par
--          check_attachment_link_org, l'objet doit être visible sous sa RLS (organisation et propriété), sinon 23503
--          (message fixe). Inexistant, autre organisation et inaccessible donnent donc exactement la même réponse ;
--       3. gestionnaire : la RLS de lecture de core.attachment et des tables d'objets se réduit alors à « même
--          organisation » (app.can_manage() rend app.can_access_property vrai et lève la restriction de confidentialité),
--          ce que check_attachment_link_org vérifie déjà ; la garde n'ajoute rien et laisse ce contrôle répondre
--          (messages historiques inchangés, mutations historiques D2a M09 toujours détectables).
--   * codes SQLSTATE inchangés par rapport aux refus antérieurs (42501 pièce, 23503 objet) ;
--   * core.check_attachment_link_org(), les clés étrangères (0025), la RLS, l'audit et les privilèges ne sont PAS
--     modifiés ; aucune fonction SECURITY DEFINER ajoutée ; aucune migration historique modifiée.
-- La garde ne lit que sous la RLS de l'appelant : aucune lecture ni aucun verrou sur un objet hors de ses droits avant
-- le refus. Les types d'objets non vérifiés par check_attachment_link_org (ex. property, management_unit) restent non
-- vérifiés (comportement de 0005, documenté comme risque ouvert, hors périmètre).

CREATE FUNCTION core.guard_attachment_link_scope() RETURNS trigger
  LANGUAGE plpgsql SECURITY INVOKER SET search_path = pg_catalog, pg_temp AS $$
DECLARE visible boolean;
BEGIN
  IF current_user <> 'foret_app' THEN
    RETURN NEW;
  END IF;
  IF NEW.organization_id IS DISTINCT FROM app.current_org_id() OR NOT coalesce(app.can_write(), false) THEN
    RAISE EXCEPTION 'core.attachment_link : écriture refusée (organisation hors des droits de l''utilisateur)' USING ERRCODE = '42501';
  END IF;
  IF coalesce(app.can_manage(), false) THEN
    RETURN NEW;
  END IF;
  -- Pièce jointe : lecture sous la RLS de l'appelant (organisation, confidentialité).
  IF NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = NEW.attachment_id) THEN
    RAISE EXCEPTION 'core.attachment_link : pièce jointe introuvable ou hors des droits de l''utilisateur' USING ERRCODE = '42501';
  END IF;
  -- Objet lié : mêmes listes de types que core.check_attachment_link_org (0024) ; lecture sous la RLS de l'appelant.
  IF NEW.entity_type IN ('management_unit_version', 'management_unit_succession', 'field_visit_revision',
                         'soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement',
                         'site_topography_observation', 'site_geomorphology_observation',
                         'pedo_granulometry_protocol', 'pedo_normalization', 'pedo_calculated_value', 'pedo_assessment',
                         'soil_organic_horizon', 'wetland_soil_criterion_assessment') THEN
    EXECUTE format('SELECT EXISTS (SELECT 1 FROM core.%I x WHERE x.id = $1)', NEW.entity_type) INTO visible USING NEW.entity_id;
  ELSIF NEW.entity_type IN ('stand_state', 'stand_composition_entry', 'stand_regeneration_observation', 'stand_health_observation',
                            'stand_quality_observation', 'stand_observation', 'stand_deadwood_observation', 'crop_tree_event') THEN
    EXECUTE format('SELECT EXISTS (SELECT 1 FROM inv.%I x WHERE x.id = $1)', NEW.entity_type) INTO visible USING NEW.entity_id;
  ELSE
    visible := true;
  END IF;
  IF NOT visible THEN
    RAISE EXCEPTION 'core.attachment_link : objet lié introuvable ou hors des droits de l''utilisateur' USING ERRCODE = '23503';
  END IF;
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION core.guard_attachment_link_scope() FROM PUBLIC;

CREATE TRIGGER attachment_link_a_scope BEFORE INSERT OR UPDATE ON core.attachment_link
  FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_link_scope();
