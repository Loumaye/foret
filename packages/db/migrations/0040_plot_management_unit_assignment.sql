-- Étape 5D-D2c, lot F (D2c.4) — rattachement placette → unité de gestion (R-05, option A validée par François le 2026-12-07).
-- Non spatial. Documentation : docs/step-5/5D_D2C_LOT_F_LIAISON_BASE_MOTEUR.md. Moteur pur : @foret/cubage (units.ts).
-- Principes :
--   * le lien est une DÉCISION HUMAINE par placette : version d'UG, motif, auteur et date posés par la base ; une correction est
--     une nouvelle décision qui remplace (immuable, auditée) ; une seule décision en vigueur par placette ;
--   * application à toute une strate en une fois : chaque placette reçoit sa propre décision (base STRATUM_BULK, strate citée,
--     la placette doit appartenir à la strate par l'un de ses relevés) ;
--   * la position cartographique n'est qu'une suggestion : la colonne map_suggestion_shown trace qu'une suggestion a été
--     présentée, elle ne crée jamais de lien ; aucun rattachement automatique ;
--   * la version d'UG est un enregistrement en vigueur (non remplacé) de la même propriété ;
--   * aucune migration existante, aucune table existante n'est modifiée (inv.plot, inv.tree_measurement inchangées : empreinte
--     D2C-00e) ; aucune fonction SECURITY DEFINER.
SET ROLE foret_owner;

CREATE TABLE inv.plot_management_unit_assignment (
  id                         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id            uuid NOT NULL,
  property_id                uuid NOT NULL,
  campaign_id                uuid NOT NULL,
  plot_id                    uuid NOT NULL,
  management_unit_version_id uuid NOT NULL,
  basis                      text NOT NULL CHECK (basis IN ('PLOT_DECISION', 'STRATUM_BULK')),
  stratum_id                 uuid,
  map_suggestion_shown       boolean NOT NULL DEFAULT false,
  reason                     text NOT NULL CHECK (length(btrim(reason)) > 0),
  supersedes_id              uuid UNIQUE REFERENCES inv.plot_management_unit_assignment(id),
  decided_by                 uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  decided_at                 timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  FOREIGN KEY (plot_id, campaign_id) REFERENCES inv.plot (id, campaign_id),
  FOREIGN KEY (management_unit_version_id, property_id) REFERENCES core.management_unit_version (id, property_id),
  FOREIGN KEY (stratum_id, campaign_id) REFERENCES inv.stratum (id, campaign_id),
  CONSTRAINT plot_mu_assignment_basis CHECK ((basis = 'STRATUM_BULK') = (stratum_id IS NOT NULL))
);
COMMENT ON TABLE inv.plot_management_unit_assignment IS '5D-D2c lot F (R-05, option A) : décision humaine rattachant une placette à une version d''UG (motif, auteur, date). Application possible à une strate entière, une décision par placette. La carte n''est qu''une suggestion (map_suggestion_shown), jamais un rattachement automatique. Correction = nouvelle décision qui remplace. Immuable.';

CREATE VIEW inv.plot_management_unit_assignment_current WITH (security_invoker = true) AS
  SELECT a.* FROM inv.plot_management_unit_assignment a
   WHERE NOT EXISTS (SELECT 1 FROM inv.plot_management_unit_assignment n WHERE n.supersedes_id = a.id);

CREATE FUNCTION inv.check_plot_management_unit_assignment() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE prev record;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM inv.plot p WHERE p.id = NEW.plot_id AND p.campaign_id = NEW.campaign_id AND p.property_id = NEW.property_id) THEN
    RAISE EXCEPTION 'inv.plot_management_unit_assignment : placette absente ou hors de la portée de la ligne' USING ERRCODE = '23503';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM core.management_unit_version v
                  WHERE v.id = NEW.management_unit_version_id AND v.property_id = NEW.property_id AND v.superseded_at IS NULL
                    AND NOT EXISTS (SELECT 1 FROM core.management_unit_version s WHERE s.supersedes_version_id = v.id)) THEN
    RAISE EXCEPTION 'inv.plot_management_unit_assignment : version d''UG absente, d''une autre propriété ou remplacée' USING ERRCODE = '23514';
  END IF;
  IF NEW.basis = 'STRATUM_BULK' AND NOT EXISTS (SELECT 1 FROM inv.plot_revision r WHERE r.plot_id = NEW.plot_id AND r.stratum_id = NEW.stratum_id AND r.property_id = NEW.property_id) THEN
    RAISE EXCEPTION 'inv.plot_management_unit_assignment : la placette n''appartient pas à la strate citée' USING ERRCODE = '23514';
  END IF;
  IF NEW.supersedes_id IS NULL THEN
    IF EXISTS (SELECT 1 FROM inv.plot_management_unit_assignment_current c WHERE c.plot_id = NEW.plot_id AND c.property_id = NEW.property_id) THEN
      RAISE EXCEPTION 'inv.plot_management_unit_assignment : une décision est déjà en vigueur pour cette placette ; la nouvelle doit la remplacer' USING ERRCODE = '23514';
    END IF;
  ELSE
    SELECT a.plot_id INTO prev FROM inv.plot_management_unit_assignment a WHERE a.id = NEW.supersedes_id AND a.property_id = NEW.property_id;
    IF NOT FOUND OR prev.plot_id IS DISTINCT FROM NEW.plot_id THEN
      RAISE EXCEPTION 'inv.plot_management_unit_assignment : la décision remplacée doit porter sur la même placette' USING ERRCODE = '23514';
    END IF;
  END IF;
  NEW.decided_at := now();
  IF current_user = 'foret_app' THEN NEW.decided_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

DO $$
DECLARE t text := 'plot_management_unit_assignment';
BEGIN
  CALL inv.setup_property_table(t);
  EXECUTE format('CREATE TRIGGER %1$s_a_write_scope BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.guard_volume_write_scope()', t);
  EXECUTE format('CREATE TRIGGER %1$s_b_check BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.check_%1$s()', t);
  CALL inv.make_immutable(t);
  EXECUTE format('REVOKE UPDATE, DELETE ON inv.%I FROM foret_app', t);
END $$;
GRANT SELECT ON inv.plot_management_unit_assignment_current TO foret_app;

RESET ROLE;
