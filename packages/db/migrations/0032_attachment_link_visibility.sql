-- Lot 5D-S1 (sécurité transversale des accès inter-organisations) — lecture des liens de pièces jointes.
-- Documentation : docs/step-5/5D_S1_SECURITE_TRANSVERSALE.md.
-- Constat reproduit (rôle applicatif réel) : la politique tenant_read de core.attachment_link (0005) ne filtrait que par
-- organisation ; un collaborateur lisait les liens vers une pièce CONFIDENTIELLE qu'il ne voit pas (identifiant de la
-- pièce, objet lié) et les liens vers des objets de propriétés non autorisées (identifiant et type de l'objet).
-- Correction : la lecture d'un lien exige, en plus de l'organisation, que la pièce soit visible sous la RLS de
-- l'appelant et, pour les 23 types d'objets vérifiés par core.check_attachment_link_org (0024) et la garde de 0029, que
-- l'objet lié le soit aussi (fonction SECURITY INVOKER : aucune lecture hors des droits). Les gestionnaires voient
-- toutes les pièces et toutes les propriétés de leur organisation : leurs accès sont inchangés. Les types non vérifiés
-- depuis 0005 (property, management_unit, …) ne sont soumis qu'à la visibilité de la pièce (comportement documenté).
-- Les politiques d'écriture, les gardes (0029), les clés (0025), l'audit et les données ne changent pas.
SET ROLE foret_owner;

CREATE FUNCTION core.attachment_link_entity_visible(p_entity_type text, p_entity_id uuid) RETURNS boolean
  LANGUAGE plpgsql STABLE SECURITY INVOKER SET search_path = pg_catalog, pg_temp AS $$
DECLARE visible boolean;
BEGIN
  -- Mêmes listes de types que core.check_attachment_link_org (0024) et core.guard_attachment_link_scope (0029).
  IF p_entity_type IN ('management_unit_version', 'management_unit_succession', 'field_visit_revision',
                       'soil_observation', 'soil_horizon', 'soil_feature_observation', 'soil_measurement',
                       'site_topography_observation', 'site_geomorphology_observation',
                       'pedo_granulometry_protocol', 'pedo_normalization', 'pedo_calculated_value', 'pedo_assessment',
                       'soil_organic_horizon', 'wetland_soil_criterion_assessment') THEN
    EXECUTE format('SELECT EXISTS (SELECT 1 FROM core.%I x WHERE x.id = $1)', p_entity_type) INTO visible USING p_entity_id;
  ELSIF p_entity_type IN ('stand_state', 'stand_composition_entry', 'stand_regeneration_observation', 'stand_health_observation',
                          'stand_quality_observation', 'stand_observation', 'stand_deadwood_observation', 'crop_tree_event') THEN
    EXECUTE format('SELECT EXISTS (SELECT 1 FROM inv.%I x WHERE x.id = $1)', p_entity_type) INTO visible USING p_entity_id;
  ELSE
    visible := true;
  END IF;
  RETURN visible;
END $$;
REVOKE ALL ON FUNCTION core.attachment_link_entity_visible(text, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION core.attachment_link_entity_visible(text, uuid) TO foret_app;

DROP POLICY tenant_read ON core.attachment_link;
CREATE POLICY tenant_read ON core.attachment_link FOR SELECT TO foret_app
  USING (organization_id = app.current_org_id()
         AND EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = attachment_link.attachment_id)
         AND core.attachment_link_entity_visible(entity_type, entity_id));

RESET ROLE;
