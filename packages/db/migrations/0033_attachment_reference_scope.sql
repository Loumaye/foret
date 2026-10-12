-- Lot 5D-S1 (sécurité transversale des accès inter-organisations) — références directes à core.attachment.
-- Documentation : docs/step-5/5D_S1_SECURITE_TRANSVERSALE.md (§ J).
-- Constats reproduits (rôle applicatif réel, base 0001 → 0032), sur huit des neuf références hors périmètre initial :
--   core.geo_import.original_attachment_id, core.property_commitment.attachment_id, core.data_provenance.source_attachment_id,
--   core.reconstruction_finding.source_attachment_id, core.declared_stand_description.source_attachment_id,
--   inv.inventory_campaign.source_attachment_id, inv.import_batch.source_attachment_id, inv.plot_revision.source_attachment_id :
--   (1) rattachement : un collaborateur ayant le droit d'écrire la ligne pouvait y citer une pièce CONFIDENTIELLE qu'il ne
--       voit pas (INSERT, et UPDATE là où la mise à jour est permise) ;
--   (2) révélation d'existence : le nom de la clé violée distinguait une pièce d'une autre organisation (*_same_org_fkey)
--       d'une pièce inexistante (*_id_fkey), pour tout écrivain, gestionnaires compris ; pour un non-gestionnaire,
--       l'acceptation d'une pièce confidentielle la distinguait aussi d'une pièce inexistante.
--   gov.data_export.attachment_id (9e référence) : écriture réservée aux gestionnaires, seule la clé composite existe :
--   réponse identique pour une pièce de B et une pièce inexistante ; aucun défaut confirmé, table non modifiée.
-- Correction : garde SECURITY INVOKER core.guard_attachment_reference(colonne, portée), déclencheur
-- <table>_zz_attachment_scope BEFORE INSERT OR UPDATE OF <colonne>, nommé pour s'exécuter APRÈS les déclencheurs BEFORE
-- existants (gardes du lot, de la révision, du protocole : leurs réponses sont conservées). Pour foret_app seulement :
--   * si la ligne ne satisfait pas la politique d'écriture de la table (même expression que la RLS : organisation
--     courante ET droit d'écriture sur la propriété, ou app.can_write() pour core.geo_import), la garde ne dit rien :
--     la RLS refuse ensuite (42501, réponse historique) ;
--   * sinon, une pièce non NULL, nouvelle ou modifiée, doit être visible sous la RLS de l'appelant ; à défaut, 23503 avec
--     un message fixe, identique pour une pièce confidentielle non visible, d'une autre organisation ou inexistante.
-- Les gestionnaires voient toutes les pièces de leur organisation : leurs écritures légitimes sont inchangées.
-- Inchangés : migrations 0001 → 0032 (dont 0030, épinglée), RLS, droits, clés (14 simples, 14 composites), immuabilité,
-- audit, données. La lecture de l'identifiant d'une pièce confidentielle dans une ligne lisible n'est PAS traitée ici
-- (masquage de colonnes : refonte, décision demandée, § J.5).
SET ROLE foret_owner;

CREATE FUNCTION core.guard_attachment_reference() RETURNS trigger
  LANGUAGE plpgsql SECURITY INVOKER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
  col   text := TG_ARGV[0];
  scope text := TG_ARGV[1];
  r     jsonb := to_jsonb(NEW);
  a     uuid := (r ->> col)::uuid;
  writable boolean;
BEGIN
  IF current_user <> 'foret_app' OR a IS NULL THEN
    RETURN NEW;
  END IF;
  IF TG_OP = 'UPDATE' AND a IS NOT DISTINCT FROM (to_jsonb(OLD) ->> col)::uuid THEN
    RETURN NEW;
  END IF;
  IF scope = 'org_write' THEN
    writable := (r ->> 'organization_id')::uuid IS NOT DISTINCT FROM app.current_org_id() AND coalesce(app.can_write(), false);
  ELSIF scope = 'property_write' THEN
    writable := (r ->> 'organization_id')::uuid IS NOT DISTINCT FROM app.current_org_id()
                AND coalesce(app.can_access_property((r ->> 'property_id')::uuid, 'write'), false);
  ELSE
    RAISE EXCEPTION 'core.guard_attachment_reference : portée inconnue %', scope USING ERRCODE = '39000';
  END IF;
  IF NOT writable THEN
    RETURN NEW;  -- la politique d'écriture refuse ensuite (réponse historique)
  END IF;
  IF NOT EXISTS (SELECT 1 FROM core.attachment x WHERE x.id = a) THEN
    RAISE EXCEPTION '%.% : pièce jointe absente ou hors de la portée de l''utilisateur', TG_TABLE_SCHEMA, TG_TABLE_NAME
      USING ERRCODE = '23503';
  END IF;
  RETURN NEW;
END $$;
REVOKE ALL ON FUNCTION core.guard_attachment_reference() FROM PUBLIC;

CREATE TRIGGER geo_import_zz_attachment_scope BEFORE INSERT OR UPDATE OF original_attachment_id ON core.geo_import
  FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_reference('original_attachment_id', 'org_write');
CREATE TRIGGER property_commitment_zz_attachment_scope BEFORE INSERT OR UPDATE OF attachment_id ON core.property_commitment
  FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_reference('attachment_id', 'property_write');
CREATE TRIGGER data_provenance_zz_attachment_scope BEFORE INSERT OR UPDATE OF source_attachment_id ON core.data_provenance
  FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_reference('source_attachment_id', 'property_write');
CREATE TRIGGER reconstruction_finding_zz_attachment_scope BEFORE INSERT OR UPDATE OF source_attachment_id ON core.reconstruction_finding
  FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_reference('source_attachment_id', 'property_write');
CREATE TRIGGER declared_stand_description_zz_attachment_scope BEFORE INSERT OR UPDATE OF source_attachment_id ON core.declared_stand_description
  FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_reference('source_attachment_id', 'property_write');
CREATE TRIGGER inventory_campaign_zz_attachment_scope BEFORE INSERT OR UPDATE OF source_attachment_id ON inv.inventory_campaign
  FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_reference('source_attachment_id', 'property_write');
CREATE TRIGGER import_batch_zz_attachment_scope BEFORE INSERT OR UPDATE OF source_attachment_id ON inv.import_batch
  FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_reference('source_attachment_id', 'property_write');
CREATE TRIGGER plot_revision_zz_attachment_scope BEFORE INSERT OR UPDATE OF source_attachment_id ON inv.plot_revision
  FOR EACH ROW EXECUTE FUNCTION core.guard_attachment_reference('source_attachment_id', 'property_write');

RESET ROLE;
