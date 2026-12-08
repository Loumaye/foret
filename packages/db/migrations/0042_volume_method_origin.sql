-- Étape 5D-D2c, lot H — origine déclarée d'un barème personnel du gestionnaire (Q-T4, Q-T6 ; plan § 7). Non spatial.
-- Documentation : docs/step-5/5D_D2C_LOT_H_BAREMES_PERSONNELS.md. Moteur pur : @foret/cubage (manager-tariff.ts).
-- Principes :
--   * une version de méthode d'ORGANISATION peut porter une déclaration d'origine : mesures du gestionnaire, ouvrage protégé
--     acquis par lui, ou source publique ; avec la référence écrite de la source (titre, édition, numéro de tarif, page ou carnet) ;
--     aucune clé nouvelle vers core.attachment (garde historique D116-S03 : 14 + 14 clés) ; déclarant et date posés par la base ; une seule déclaration par
--     version ; immuable, auditée ;
--   * cohérence avec les droits de la version (Q-T6 : acheter un livre n'autorise pas à le diffuser) : ouvrage protégé ⇒
--     « usage interne accordé » et « non diffusable » ; mesures du gestionnaire ⇒ « données propres » ; cette cohérence est
--     aussi vérifiée si la version encore BROUILLON est modifiée après la déclaration (déclencheur AJOUTÉ sur
--     ref.volume_method_version ; aucune fonction, contrainte ni déclencheur existant n'est modifié) ;
--   * aucune fonction SECURITY DEFINER.
SET ROLE foret_owner;

CREATE TABLE ref.volume_method_origin (
  id                   uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  method_version_id    uuid NOT NULL UNIQUE REFERENCES ref.volume_method_version(id),
  organization_id      uuid NOT NULL REFERENCES core.organization(id),
  tariff_origin        text NOT NULL CHECK (tariff_origin IN ('OWN_MEASUREMENTS', 'THIRD_PARTY_PROTECTED', 'PUBLIC_SOURCE')),
  tariff_source_reference text NOT NULL CONSTRAINT volume_method_origin_source CHECK (length(btrim(tariff_source_reference)) > 0),
  tariff_declared_by   uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  tariff_declared_at   timestamptz NOT NULL DEFAULT now()
);
COMMENT ON TABLE ref.volume_method_origin IS '5D-D2c lot H (Q-T4, Q-T6) : origine déclarée d''un barème du gestionnaire (mesures propres, ouvrage protégé acquis, source publique), source écrite. Ouvrage protégé : usage interne, jamais diffusable. Immuable.';

-- Contrôle commun : droits de la version cohérents avec l'origine déclarée.
CREATE FUNCTION ref.volume_method_origin_rights_ok(p_origin text, p_rights text, p_diffusion text) RETURNS boolean
  LANGUAGE sql IMMUTABLE SET search_path = pg_catalog, pg_temp AS $$
  SELECT CASE p_origin
    WHEN 'THIRD_PARTY_PROTECTED' THEN p_rights = 'INTERNAL_USE_GRANTED' AND p_diffusion = 'NOT_DIFFUSIBLE'
    WHEN 'OWN_MEASUREMENTS' THEN p_rights = 'OWN_DATA'
    ELSE true END;
$$;

CREATE FUNCTION ref.check_volume_method_origin() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE v record;
BEGIN
  SELECT x.organization_id, x.scope, x.rights_status, x.diffusion_status INTO v FROM ref.volume_method_version x WHERE x.id = NEW.method_version_id;
  IF NOT FOUND OR v.scope <> 'organization' OR v.organization_id IS DISTINCT FROM NEW.organization_id THEN
    RAISE EXCEPTION 'ref.volume_method_origin : méthode absente, de plateforme ou d''une autre organisation' USING ERRCODE = '23514';
  END IF;
  IF NOT ref.volume_method_origin_rights_ok(NEW.tariff_origin, v.rights_status, v.diffusion_status) THEN
    RAISE EXCEPTION 'ref.volume_method_origin : droits % / % incohérents avec l''origine % (ouvrage protégé : usage interne, jamais diffusable ; mesures propres : données propres)',
      v.rights_status, v.diffusion_status, NEW.tariff_origin USING ERRCODE = '23514';
  END IF;
  NEW.tariff_declared_at := now();
  IF current_user = 'foret_app' THEN NEW.tariff_declared_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER volume_method_origin_a_check BEFORE INSERT ON ref.volume_method_origin FOR EACH ROW EXECUTE FUNCTION ref.check_volume_method_origin();
CREATE TRIGGER volume_method_origin_immutable BEFORE UPDATE OR DELETE ON ref.volume_method_origin FOR EACH ROW EXECUTE FUNCTION ref.forbid_mutation();
ALTER TABLE ref.volume_method_origin ENABLE ROW LEVEL SECURITY;
ALTER TABLE ref.volume_method_origin FORCE ROW LEVEL SECURITY;
CREATE POLICY read_scope ON ref.volume_method_origin FOR SELECT TO foret_app
  USING (EXISTS (SELECT 1 FROM ref.volume_method_version v WHERE v.id = method_version_id));
CREATE POLICY write_org ON ref.volume_method_origin FOR INSERT TO foret_app
  WITH CHECK (organization_id = app.current_org_id() AND app.can_manage()
              AND EXISTS (SELECT 1 FROM ref.volume_method_version v WHERE v.id = method_version_id AND v.organization_id = app.current_org_id()));
CREATE POLICY owner_all ON ref.volume_method_origin FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT, INSERT ON ref.volume_method_origin TO foret_app;
CREATE TRIGGER volume_method_origin_audit AFTER INSERT OR UPDATE OR DELETE ON ref.volume_method_origin FOR EACH ROW EXECUTE FUNCTION audit.capture();

-- Déclencheur AJOUTÉ sur la version de méthode : une modification de ses droits ne peut pas contredire l'origine déclarée.
CREATE FUNCTION ref.check_volume_method_rights_vs_origin() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE o text;
BEGIN
  SELECT x.tariff_origin INTO o FROM ref.volume_method_origin x WHERE x.method_version_id = NEW.id;
  IF FOUND AND NOT ref.volume_method_origin_rights_ok(o, NEW.rights_status, NEW.diffusion_status) THEN
    RAISE EXCEPTION 'Méthode de cubage : droits % / % incohérents avec l''origine déclarée % (Q-T6)', NEW.rights_status, NEW.diffusion_status, o USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER volume_method_version_b_origin BEFORE UPDATE ON ref.volume_method_version FOR EACH ROW EXECUTE FUNCTION ref.check_volume_method_rights_vs_origin();

RESET ROLE;
