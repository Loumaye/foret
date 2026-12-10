-- Lot 4C-D5 — une convention de classes de diamètre PAR GRILLE dans une même exécution de calcul. Non spatial.
-- Besoin : une strate peut mêler des fiches de deux grilles imprimées (Combes : grille 10 → 90 et grille 5 → 85) ; le moteur
-- 4c.4 applique à chaque placette la convention de SA grille. La colonne historique dbh_class_convention_id (une seule
-- convention) est conservée telle quelle ; la nouvelle colonne dbh_class_convention_ids porte une ou plusieurs conventions.
-- Documentation : docs/step-5/4C_D5_CLASSES_DIAMETRE_COMBES.md.
-- Principes :
--   * une seule des deux formes par exécution (colonne historique OU liste) ; aucune valeur nulle ni doublon dans la liste ;
--   * chaque convention de la liste : même portée, ACTIVE (donc validée par un humain, 0010) ; jamais deux pour une même grille ;
--   * la liste est exactement celle du ProvenanceSnapshot de l'exécution (provenance_snapshot -> conventions -> * -> id) ;
--   * G/ha, Dg et part en G calculés exigent une convention (colonne historique ou liste non vide), comme en 0012 ;
--   * aucune migration existante n'est modifiée ; les deux fonctions de 0012 sont remplacées à l'identique, plus la liste.
SET ROLE foret_owner;

ALTER TABLE inv.computation_run ADD COLUMN dbh_class_convention_ids uuid[] NOT NULL DEFAULT '{}';
ALTER TABLE inv.computation_run
  ADD CONSTRAINT computation_run_convention_single_form CHECK (dbh_class_convention_id IS NULL OR cardinality(dbh_class_convention_ids) = 0),
  ADD CONSTRAINT computation_run_convention_ids_not_null CHECK (array_position(dbh_class_convention_ids, NULL) IS NULL);

CREATE OR REPLACE FUNCTION inv.check_run_refs() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE t uuid; n integer; prov text[];
BEGIN
  IF current_user = 'foret_app' THEN NEW.created_by := app.current_user_id(); END IF;
  PERFORM ref.check_same_scope('dbh_class_convention', NEW.dbh_class_convention_id, NEW.organization_id);
  PERFORM ref.check_active('dbh_class_convention', NEW.dbh_class_convention_id);
  PERFORM ref.check_same_scope('hdom_definition', NEW.hdom_definition_id, NEW.organization_id);
  PERFORM ref.check_active('hdom_definition', NEW.hdom_definition_id);
  FOREACH t IN ARRAY NEW.tariff_version_ids LOOP
    PERFORM ref.check_same_scope('volume_tariff_version', t, NEW.organization_id);
    PERFORM ref.check_active('volume_tariff_version', t);
  END LOOP;
  -- 0044 : conventions par grille.
  n := cardinality(NEW.dbh_class_convention_ids);
  IF n > 0 THEN
    FOREACH t IN ARRAY NEW.dbh_class_convention_ids LOOP
      PERFORM ref.check_same_scope('dbh_class_convention', t, NEW.organization_id);
      PERFORM ref.check_active('dbh_class_convention', t);
    END LOOP;
    IF (SELECT count(DISTINCT x) FROM unnest(NEW.dbh_class_convention_ids) x) <> n THEN
      RAISE EXCEPTION 'Exécution : convention de classes citée deux fois' USING ERRCODE = '23514';
    END IF;
    IF (SELECT count(DISTINCT c.scheme_id) FROM ref.dbh_class_convention c WHERE c.id = ANY (NEW.dbh_class_convention_ids)) <> n THEN
      RAISE EXCEPTION 'Exécution : deux conventions de classes pour une même grille (ambiguïté refusée)' USING ERRCODE = '23514';
    END IF;
    SELECT array_agg(v ->> 'id' ORDER BY v ->> 'id') INTO prov
      FROM jsonb_each(CASE WHEN jsonb_typeof(NEW.provenance_snapshot -> 'conventions') = 'object' THEN NEW.provenance_snapshot -> 'conventions' ELSE '{}'::jsonb END) e(k, v);
    IF prov IS DISTINCT FROM (SELECT array_agg(x::text ORDER BY x::text) FROM unnest(NEW.dbh_class_convention_ids) x) THEN
      RAISE EXCEPTION 'Exécution : conventions de classes différentes de celles de la provenance du calcul' USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
END $$;

CREATE OR REPLACE FUNCTION inv.check_result() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE r inv.computation_run%ROWTYPE;
BEGIN
  SELECT * INTO r FROM inv.computation_run WHERE id = NEW.run_id;
  PERFORM ref.check_same_scope('estimator_definition', NEW.estimator_id, NEW.organization_id);
  PERFORM ref.check_active('estimator_definition', NEW.estimator_id);
  IF NEW.status = 'COMPUTED' THEN
    -- Sur des comptages par classe, G et Dg exigent une convention ACTIVE (colonne historique ou liste par grille, 0044) ;
    -- seules les méthodes fondées sur des diamètres mesurés arbre par arbre (method_code « tree_… ») en sont dispensées.
    IF NEW.metric_code IN ('g_ha', 'dg', 'share_g') AND r.dbh_class_convention_id IS NULL AND cardinality(r.dbh_class_convention_ids) = 0
       AND NEW.method_code NOT LIKE 'tree\_%' THEN
      RAISE EXCEPTION '% calculé sans convention de classes ACTIVE (DBH_CLASS_CONVENTION_NOT_VALIDATED)', NEW.metric_code USING ERRCODE = '23514';
    END IF;
    IF NEW.metric_code = 'hdom' AND r.hdom_definition_id IS NULL THEN
      RAISE EXCEPTION 'Hdom calculée sans définition de Hdom (NO_HDOM_DEFINITION)' USING ERRCODE = '23514';
    END IF;
    IF NEW.metric_code = 'v_ha' AND cardinality(r.tariff_version_ids) = 0 THEN
      RAISE EXCEPTION 'Volume calculé sans tarif ACTIVE (NO_ACTIVE_TARIFF)' USING ERRCODE = '23514';
    END IF;
  END IF;
  RETURN NEW;
END $$;

RESET ROLE;
