-- Étape 5D-D2c, lot M2 — échelle de qualité déclarée par le gestionnaire et note de qualité par arbre, en base. Non spatial.
-- Décision de François du 2026-12-08 (§ 4 quinquies de 5D_D2C_DECISIONS_METIER.md) : chaque gestionnaire déclare SA PROPRE
-- échelle (codes, libellés, ordre) ; la qualité est restituée telle quelle, JAMAIS interprétée (aucun effet sur le volume ni sur
-- un prix). Documentation : docs/step-5/5D_D2C_LOT_M2_MARTELAGE_EN_BASE.md. Moteur pur : @foret/cubage (marking.ts).
-- Principes :
--   * l'échelle est déclarée PAR CAMPAGNE (une campagne de martelage ou d'inventaire) : nom, notes ordonnées (code, libellé),
--     motif, auteur et date posés par la base ; une seule échelle en vigueur par campagne ; correction = nouvelle déclaration qui
--     remplace (les notes déjà données restent rattachées à l'ancienne échelle, jamais converties) ; immuable, auditée ;
--   * code vide, entouré d'espaces, en double, ou réservé (« non notée ») refusé ; libellé vide refusé ;
--   * la note d'un arbre est une décision humaine : arbre de la campagne, échelle EN VIGUEUR de cette campagne, code présent dans
--     cette échelle (à la casse près : « a » n'est pas « A ») ; une seule note en vigueur par arbre ; correction = nouvelle note
--     qui remplace ; aucune note supposée, aucune lecture automatique de quality_as_written ;
--   * aucune migration existante, aucune table existante n'est modifiée ; aucune fonction SECURITY DEFINER.
SET ROLE foret_owner;

CREATE TABLE inv.campaign_quality_scale (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  campaign_id     uuid NOT NULL,
  scale_name      text NOT NULL CHECK (length(btrim(scale_name)) > 0),
  grades          jsonb NOT NULL CHECK (jsonb_typeof(grades) = 'array'),
  reason          text NOT NULL CHECK (length(btrim(reason)) > 0),
  supersedes_id   uuid UNIQUE REFERENCES inv.campaign_quality_scale(id),
  declared_by     uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  declared_at     timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  UNIQUE (id, campaign_id)
);
COMMENT ON TABLE inv.campaign_quality_scale IS '5D-D2c lot M2 : échelle de qualité DÉCLARÉE par le gestionnaire pour une campagne (notes ordonnées code / libellé). Jamais interprétée par l''application. Correction = nouvelle déclaration qui remplace. Immuable.';

CREATE VIEW inv.campaign_quality_scale_current WITH (security_invoker = true) AS
  SELECT s.* FROM inv.campaign_quality_scale s
   WHERE NOT EXISTS (SELECT 1 FROM inv.campaign_quality_scale n WHERE n.supersedes_id = s.id);

CREATE FUNCTION inv.check_campaign_quality_scale() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE prev record; n integer; codes integer;
BEGIN
  n := jsonb_array_length(NEW.grades);
  IF n = 0 THEN
    RAISE EXCEPTION 'inv.campaign_quality_scale : échelle vide' USING ERRCODE = '23514';
  END IF;
  IF EXISTS (SELECT 1 FROM jsonb_array_elements(NEW.grades) g
              WHERE CASE WHEN jsonb_typeof(g) <> 'object' THEN true
                         ELSE jsonb_typeof(g -> 'code') IS DISTINCT FROM 'string' OR jsonb_typeof(g -> 'label') IS DISTINCT FROM 'string'
                              OR (SELECT count(*) FROM jsonb_object_keys(g)) <> 2 END) THEN
    RAISE EXCEPTION 'inv.campaign_quality_scale : chaque note est exactement {code, libellé} en texte' USING ERRCODE = '23514';
  END IF;
  IF EXISTS (SELECT 1 FROM jsonb_array_elements(NEW.grades) g
              WHERE g ->> 'code' = '' OR g ->> 'code' <> btrim(g ->> 'code') OR lower(g ->> 'code') = 'non notée' OR length(btrim(g ->> 'label')) = 0) THEN
    RAISE EXCEPTION 'inv.campaign_quality_scale : code vide, entouré d''espaces ou réservé (« non notée »), ou libellé vide' USING ERRCODE = '23514';
  END IF;
  SELECT count(DISTINCT g ->> 'code') INTO codes FROM jsonb_array_elements(NEW.grades) g;
  IF codes <> n THEN
    RAISE EXCEPTION 'inv.campaign_quality_scale : code en double' USING ERRCODE = '23514';
  END IF;
  IF NEW.supersedes_id IS NULL THEN
    IF EXISTS (SELECT 1 FROM inv.campaign_quality_scale_current c WHERE c.campaign_id = NEW.campaign_id AND c.property_id = NEW.property_id) THEN
      RAISE EXCEPTION 'inv.campaign_quality_scale : une échelle est déjà en vigueur pour cette campagne ; la nouvelle doit la remplacer' USING ERRCODE = '23514';
    END IF;
  ELSE
    SELECT s.campaign_id INTO prev FROM inv.campaign_quality_scale s WHERE s.id = NEW.supersedes_id AND s.property_id = NEW.property_id;
    IF NOT FOUND OR prev.campaign_id IS DISTINCT FROM NEW.campaign_id THEN
      RAISE EXCEPTION 'inv.campaign_quality_scale : l''échelle remplacée doit être celle de la même campagne' USING ERRCODE = '23514';
    END IF;
  END IF;
  NEW.declared_at := now();
  IF current_user = 'foret_app' THEN NEW.declared_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

CREATE TABLE inv.tree_quality_grade (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id     uuid NOT NULL,
  property_id         uuid NOT NULL,
  campaign_id         uuid NOT NULL,
  tree_measurement_id uuid NOT NULL REFERENCES inv.tree_measurement(id),
  scale_id            uuid NOT NULL,
  grade_code          text NOT NULL,
  note                text,
  supersedes_id       uuid UNIQUE REFERENCES inv.tree_quality_grade(id),
  graded_by           uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  graded_at           timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  FOREIGN KEY (scale_id, campaign_id) REFERENCES inv.campaign_quality_scale (id, campaign_id)
);
COMMENT ON TABLE inv.tree_quality_grade IS '5D-D2c lot M2 : note de qualité d''un arbre selon l''échelle EN VIGUEUR de sa campagne (décision humaine, code de l''échelle, jamais interprété). Correction = nouvelle note qui remplace. Immuable.';

CREATE VIEW inv.tree_quality_grade_current WITH (security_invoker = true) AS
  SELECT g.* FROM inv.tree_quality_grade g
   WHERE NOT EXISTS (SELECT 1 FROM inv.tree_quality_grade n WHERE n.supersedes_id = g.id);

CREATE FUNCTION inv.check_tree_quality_grade() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE prev record;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM inv.tree_measurement t JOIN inv.plot_revision r ON r.id = t.plot_revision_id
                  WHERE t.id = NEW.tree_measurement_id AND t.property_id = NEW.property_id AND r.campaign_id = NEW.campaign_id) THEN
    RAISE EXCEPTION 'inv.tree_quality_grade : arbre absent ou hors de la campagne de la note' USING ERRCODE = '23514';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM inv.campaign_quality_scale_current s WHERE s.id = NEW.scale_id AND s.campaign_id = NEW.campaign_id AND s.property_id = NEW.property_id) THEN
    RAISE EXCEPTION 'inv.tree_quality_grade : échelle absente, d''une autre campagne ou remplacée' USING ERRCODE = '23514';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM inv.campaign_quality_scale s CROSS JOIN LATERAL jsonb_array_elements(s.grades) g
                  WHERE s.id = NEW.scale_id AND g ->> 'code' = NEW.grade_code) THEN
    RAISE EXCEPTION 'inv.tree_quality_grade : note « % » absente de l''échelle déclarée (aucun rapprochement)', NEW.grade_code USING ERRCODE = '23514';
  END IF;
  IF NEW.supersedes_id IS NULL THEN
    IF EXISTS (SELECT 1 FROM inv.tree_quality_grade_current c WHERE c.tree_measurement_id = NEW.tree_measurement_id AND c.property_id = NEW.property_id) THEN
      RAISE EXCEPTION 'inv.tree_quality_grade : une note est déjà en vigueur pour cet arbre ; la nouvelle doit la remplacer' USING ERRCODE = '23514';
    END IF;
  ELSE
    SELECT g.tree_measurement_id INTO prev FROM inv.tree_quality_grade g WHERE g.id = NEW.supersedes_id AND g.property_id = NEW.property_id;
    IF NOT FOUND OR prev.tree_measurement_id IS DISTINCT FROM NEW.tree_measurement_id THEN
      RAISE EXCEPTION 'inv.tree_quality_grade : la note remplacée doit porter sur le même arbre' USING ERRCODE = '23514';
    END IF;
  END IF;
  NEW.graded_at := now();
  IF current_user = 'foret_app' THEN NEW.graded_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['campaign_quality_scale', 'tree_quality_grade'] LOOP
    CALL inv.setup_property_table(t);
    EXECUTE format('CREATE TRIGGER %1$s_a_write_scope BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.guard_volume_write_scope()', t);
    EXECUTE format('CREATE TRIGGER %1$s_b_check BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.check_%1$s()', t);
    CALL inv.make_immutable(t);
    EXECUTE format('REVOKE UPDATE, DELETE ON inv.%I FROM foret_app', t);
  END LOOP;
END $$;
GRANT SELECT ON inv.campaign_quality_scale_current, inv.tree_quality_grade_current TO foret_app;

RESET ROLE;
