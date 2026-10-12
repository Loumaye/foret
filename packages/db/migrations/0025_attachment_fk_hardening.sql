-- Étape 5D-D1-16 — durcissement des références vers core.attachment (non spatial).
-- Documentation : docs/step-5/5D_D1_16_ATTACHMENT_HARDENING.md (inventaire, choix, tests, limites).
-- Constat (D1-16, ouvert depuis 5D-D1a) : une clé étrangère simple REFERENCES core.attachment(id) vérifie seulement
-- l'existence de la pièce, quelle que soit son organisation ; elle ne lit pas les politiques RLS. Une ligne de
-- l'organisation A pouvait donc citer une pièce de l'organisation B partout où aucun trigger ne le refusait.
-- Garanties posées ici, de façon additive :
--   1. contrainte d'unicité (id, organization_id) sur core.attachment (id étant déjà la clé primaire, elle est
--      toujours satisfaite ; elle sert de cible aux clés composites) ;
--   2. pour 14 références : clé étrangère COMPOSITE (référence, organization_id) → core.attachment (id, organization_id),
--      MATCH SIMPLE (référence NULL = aucune pièce, aucun contrôle), NO ACTION, non différable ;
--      les clés simples existantes sont CONSERVÉES (aucune contrainte historique supprimée) ;
--   3. garde core.attachment_organization_immutable : l'organisation d'une pièce ne change jamais (refus 42501),
--      pour tous les rôles, propriétaire compris. Elle couvre aussi la référence du schéma des documents sources du
--      corpus réglementaire (source_document.attachment_id), qui n'est PAS modifiée ici : le périmètre de 5C est figé
--      (contrôle C51) et cette colonne est déjà vérifiée à l'écriture par son propre trigger.
-- Concurrence : le fichier est appliqué dans une seule transaction (migrate.sh, psql -1). Les verrous sont pris AVANT
-- le contrôle préalable et tenus jusqu'à la validation : aucune écriture concurrente ne peut introduire une
-- incohérence entre le contrôle et la pose des contraintes.
-- Données incohérentes préexistantes : arrêt de la migration (exception détaillée), aucune correction automatique.
-- 0001 → 0024 inchangées. Aucune donnée créée ou modifiée. Aucune méthode pédologique touchée.
SET ROLE foret_owner;

-- 0. Verrous (pièces en exclusif : la contrainte d'unicité y est créée ; références en SHARE ROW EXCLUSIVE :
--    lectures permises, écritures bloquées jusqu'à la fin de la transaction).
LOCK TABLE core.attachment IN ACCESS EXCLUSIVE MODE;
LOCK TABLE core.attachment_link, core.geo_import, core.property_commitment, core.data_provenance,
           core.reconstruction_finding, core.declared_stand_description, inv.inventory_campaign, inv.import_batch,
           inv.plot_revision, inv.stand_state, core.soil_observation, core.soil_measurement,
           core.site_topography_observation, gov.data_export
  IN SHARE ROW EXCLUSIVE MODE;

-- 1. Contrôle préalable : toute référence non NULL doit désigner une pièce existante de la même organisation.
--    (gov.data_export.attachment_id n'avait aucune clé étrangère : une pièce inexistante y est aussi signalée.)
DO $pre$
DECLARE
  r record; n bigint; ids text; report text := '';
BEGIN
  FOR r IN SELECT * FROM (VALUES
      ('core', 'attachment_link', 'attachment_id'),
      ('core', 'geo_import', 'original_attachment_id'),
      ('core', 'property_commitment', 'attachment_id'),
      ('core', 'data_provenance', 'source_attachment_id'),
      ('core', 'reconstruction_finding', 'source_attachment_id'),
      ('core', 'declared_stand_description', 'source_attachment_id'),
      ('inv', 'inventory_campaign', 'source_attachment_id'),
      ('inv', 'import_batch', 'source_attachment_id'),
      ('inv', 'plot_revision', 'source_attachment_id'),
      ('inv', 'stand_state', 'source_attachment_id'),
      ('core', 'soil_observation', 'source_attachment_id'),
      ('core', 'soil_measurement', 'source_attachment_id'),
      ('core', 'site_topography_observation', 'source_attachment_id'),
      ('gov', 'data_export', 'attachment_id')) AS t(sch, tbl, col)
  LOOP
    EXECUTE format(
      'SELECT count(*), string_agg(x.id::text, '', '' ORDER BY x.id) FILTER (WHERE x.rn <= 20)
         FROM (SELECT t.id, row_number() OVER (ORDER BY t.id) AS rn FROM %I.%I t
                WHERE t.%I IS NOT NULL
                  AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = t.%I AND a.organization_id = t.organization_id)) x',
      r.sch, r.tbl, r.col, r.col) INTO n, ids;
    IF n > 0 THEN
      report := report || format(E'\n  %s.%s.%s : %s ligne(s) incohérente(s) ; identifiants (20 au plus) : %s', r.sch, r.tbl, r.col, n, ids);
    END IF;
  END LOOP;
  IF report <> '' THEN
    RAISE EXCEPTION 'D1-16 : références vers core.attachment incohérentes (pièce absente ou d''une autre organisation) ; migration arrêtée, aucune correction automatique :%', report
      USING ERRCODE = '23503';
  END IF;
  RAISE NOTICE 'D1-16 : contrôle préalable des 14 références : aucune incohérence';
END $pre$;

-- 2. Cible des clés composites.
ALTER TABLE core.attachment ADD CONSTRAINT attachment_id_organization_key UNIQUE (id, organization_id);

-- 3. Clés étrangères composites (une par référence).
ALTER TABLE core.attachment_link ADD CONSTRAINT attachment_link_attachment_same_org_fkey
  FOREIGN KEY (attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);
ALTER TABLE core.geo_import ADD CONSTRAINT geo_import_original_attachment_same_org_fkey
  FOREIGN KEY (original_attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);
ALTER TABLE core.property_commitment ADD CONSTRAINT property_commitment_attachment_same_org_fkey
  FOREIGN KEY (attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);
ALTER TABLE core.data_provenance ADD CONSTRAINT data_provenance_source_attachment_same_org_fkey
  FOREIGN KEY (source_attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);
ALTER TABLE core.reconstruction_finding ADD CONSTRAINT reconstruction_finding_source_attachment_same_org_fkey
  FOREIGN KEY (source_attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);
ALTER TABLE core.declared_stand_description ADD CONSTRAINT declared_stand_description_source_attachment_same_org_fkey
  FOREIGN KEY (source_attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);
ALTER TABLE inv.inventory_campaign ADD CONSTRAINT inventory_campaign_source_attachment_same_org_fkey
  FOREIGN KEY (source_attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);
ALTER TABLE inv.import_batch ADD CONSTRAINT import_batch_source_attachment_same_org_fkey
  FOREIGN KEY (source_attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);
ALTER TABLE inv.plot_revision ADD CONSTRAINT plot_revision_source_attachment_same_org_fkey
  FOREIGN KEY (source_attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);
ALTER TABLE inv.stand_state ADD CONSTRAINT stand_state_source_attachment_same_org_fkey
  FOREIGN KEY (source_attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);
ALTER TABLE core.soil_observation ADD CONSTRAINT soil_observation_source_attachment_same_org_fkey
  FOREIGN KEY (source_attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);
ALTER TABLE core.soil_measurement ADD CONSTRAINT soil_measurement_source_attachment_same_org_fkey
  FOREIGN KEY (source_attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);
ALTER TABLE core.site_topography_observation ADD CONSTRAINT site_topography_observation_source_attachment_same_org_fkey
  FOREIGN KEY (source_attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);
-- Référence sans clé étrangère jusqu'ici : la clé composite y ajoute aussi l'existence de la pièce.
ALTER TABLE gov.data_export ADD CONSTRAINT data_export_attachment_same_org_fkey
  FOREIGN KEY (attachment_id, organization_id) REFERENCES core.attachment (id, organization_id);

-- 4. Organisation d'une pièce immuable (tous rôles). Un transfert entre organisations n'est pas une fonction
--    prévue : il se fait par une nouvelle pièce. Code 42501 (même code que le refus RLS « WITH CHECK » préexistant).
--    SECURITY INVOKER : la fonction ne lit aucune autre table.
CREATE FUNCTION core.forbid_attachment_organization_change() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF NEW.organization_id IS DISTINCT FROM OLD.organization_id THEN
    RAISE EXCEPTION 'core.attachment : l''organisation d''une pièce est immuable (pièce %)', OLD.id USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER attachment_organization_immutable BEFORE UPDATE OF organization_id ON core.attachment
  FOR EACH ROW EXECUTE FUNCTION core.forbid_attachment_organization_change();

RESET ROLE;
