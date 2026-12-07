-- Étape 5D-D2c, lot F (partie F2) — validation explicite de la surface d'une version d'UG par le gestionnaire. Non spatial.
-- Décision de François du 2026-12-07 (§ 4 quater de 5D_D2C_DECISIONS_METIER.md et question 3 du soir) : le volume TOTAL d'une UG
-- inventoriée par placettes (volume à l'hectare × surface) n'est calculé qu'avec une surface VALIDÉE explicitement, UG par UG ;
-- la surface déclarée de l'UG (PSG, cadastre) ne sert qu'après cette validation.
-- Principes :
--   * acte humain tracé : version d'UG en vigueur, surface (ha), origine (surface déclarée de la version, ou autre surface avec sa
--     source écrite), motif, auteur et date posés par la base ; une seule validation en vigueur par version d'UG ; correction =
--     nouvelle validation qui remplace ; immuable, auditée, RLS forcée, garde de portée ;
--   * origine DECLARED_IN_VERSION : la surface doit être exactement la surface déclarée de la version d'UG (aucune autre valeur) ;
--   * aucune table existante modifiée ; aucune fonction SECURITY DEFINER.
SET ROLE foret_owner;

CREATE TABLE inv.management_unit_area_validation (
  id                         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id            uuid NOT NULL,
  property_id                uuid NOT NULL,
  management_unit_version_id uuid NOT NULL,
  validated_area_ha          numeric NOT NULL CHECK (validated_area_ha > 0),
  area_origin                text NOT NULL CHECK (area_origin IN ('DECLARED_IN_VERSION', 'OTHER_SOURCE')),
  source_note                text,
  reason                     text NOT NULL CHECK (length(btrim(reason)) > 0),
  supersedes_id              uuid UNIQUE REFERENCES inv.management_unit_area_validation(id),
  validated_by               uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  validated_at               timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (management_unit_version_id, property_id) REFERENCES core.management_unit_version (id, property_id),
  CONSTRAINT mu_area_validation_source CHECK (area_origin <> 'OTHER_SOURCE' OR length(btrim(coalesce(source_note, ''))) > 0)
);
COMMENT ON TABLE inv.management_unit_area_validation IS '5D-D2c lot F2 : surface d''une version d''UG VALIDÉE explicitement par le gestionnaire (origine, source, motif, auteur, date). Seule voie vers un volume total d''UG extrapolé depuis des placettes. Correction = nouvelle validation. Immuable.';

CREATE VIEW inv.management_unit_area_validation_current WITH (security_invoker = true) AS
  SELECT a.* FROM inv.management_unit_area_validation a
   WHERE NOT EXISTS (SELECT 1 FROM inv.management_unit_area_validation n WHERE n.supersedes_id = a.id);

CREATE FUNCTION inv.check_management_unit_area_validation() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE v record; prev record;
BEGIN
  SELECT x.area_declared_ha INTO v FROM core.management_unit_version x
   WHERE x.id = NEW.management_unit_version_id AND x.property_id = NEW.property_id AND x.superseded_at IS NULL
     AND NOT EXISTS (SELECT 1 FROM core.management_unit_version s WHERE s.supersedes_version_id = x.id);
  IF NOT FOUND THEN
    RAISE EXCEPTION 'inv.management_unit_area_validation : version d''UG absente, d''une autre propriété ou remplacée' USING ERRCODE = '23514';
  END IF;
  IF NEW.area_origin = 'DECLARED_IN_VERSION' AND (v.area_declared_ha IS NULL OR NEW.validated_area_ha <> v.area_declared_ha) THEN
    RAISE EXCEPTION 'inv.management_unit_area_validation : la surface validée doit être exactement la surface déclarée de la version d''UG' USING ERRCODE = '23514';
  END IF;
  IF NEW.supersedes_id IS NULL THEN
    IF EXISTS (SELECT 1 FROM inv.management_unit_area_validation_current c WHERE c.management_unit_version_id = NEW.management_unit_version_id AND c.property_id = NEW.property_id) THEN
      RAISE EXCEPTION 'inv.management_unit_area_validation : une surface est déjà validée pour cette UG ; la nouvelle doit la remplacer' USING ERRCODE = '23514';
    END IF;
  ELSE
    SELECT a.management_unit_version_id INTO prev FROM inv.management_unit_area_validation a WHERE a.id = NEW.supersedes_id AND a.property_id = NEW.property_id;
    IF NOT FOUND OR prev.management_unit_version_id IS DISTINCT FROM NEW.management_unit_version_id THEN
      RAISE EXCEPTION 'inv.management_unit_area_validation : la validation remplacée doit porter sur la même version d''UG' USING ERRCODE = '23514';
    END IF;
  END IF;
  NEW.validated_at := now();
  IF current_user = 'foret_app' THEN NEW.validated_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

DO $$
DECLARE t text := 'management_unit_area_validation';
BEGIN
  CALL inv.setup_property_table(t);
  EXECUTE format('CREATE TRIGGER %1$s_a_write_scope BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.guard_volume_write_scope()', t);
  EXECUTE format('CREATE TRIGGER %1$s_b_check BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.check_%1$s()', t);
  CALL inv.make_immutable(t);
  EXECUTE format('REVOKE UPDATE, DELETE ON inv.%I FROM foret_app', t);
END $$;
GRANT SELECT ON inv.management_unit_area_validation_current TO foret_app;

RESET ROLE;
