-- 0014 — Territoires et relations territoriales (étape 5A). Ne dépend d'aucun objet postérieur.
-- Référentiel public versionné et sourcé (comme ref.commune) : lecture par foret_app, écriture par le propriétaire
-- (chargement sourcé, 5B). Aucune ligne réelle n'est insérée ici.
-- Les relations portent la géographie : `within` (inclusion entière), `intersects` (recouvrement partiel),
-- `equals`. Une inclusion n'est jamais déduite d'une hiérarchie implicite ; `intersects` n'étend jamais une portée.

SET ROLE foret_owner;

CREATE TABLE ref.territory (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  kind         text NOT NULL CHECK (kind IN ('country', 'region', 'department', 'sylvoecoregion', 'commune')),
  code         text NOT NULL CHECK (length(btrim(code)) > 0),
  name         text NOT NULL CHECK (length(btrim(name)) > 0),
  validity     daterange NOT NULL DEFAULT daterange(NULL, NULL),
  source_label text NOT NULL CHECK (length(btrim(source_label)) > 0),
  source_ref   jsonb NOT NULL CHECK (jsonb_typeof(source_ref) = 'object' AND source_ref ? 'kind' AND source_ref ? 'ref'),
  CONSTRAINT territory_code_format CHECK (CASE kind
    WHEN 'department' THEN code ~ '^([0-9]{2}|2[AB]|97[0-9])$'
    WHEN 'region' THEN code ~ '^[0-9]{2}$'
    WHEN 'commune' THEN code ~ '^[0-9][0-9AB][0-9]{3}$'
    ELSE true END),
  CONSTRAINT territory_no_overlap EXCLUDE USING gist (kind WITH =, code WITH =, validity WITH &&)
);

CREATE TABLE ref.territory_relation (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  subject_id   uuid NOT NULL REFERENCES ref.territory(id),
  object_id    uuid NOT NULL REFERENCES ref.territory(id),
  relation     text NOT NULL CHECK (relation IN ('within', 'intersects', 'equals')),
  validity     daterange NOT NULL DEFAULT daterange(NULL, NULL),
  source_label text NOT NULL CHECK (length(btrim(source_label)) > 0),
  source_ref   jsonb NOT NULL CHECK (jsonb_typeof(source_ref) = 'object' AND source_ref ? 'kind' AND source_ref ? 'ref'),
  CONSTRAINT territory_relation_distinct CHECK (subject_id <> object_id),
  CONSTRAINT territory_relation_no_overlap EXCLUDE USING gist (subject_id WITH =, object_id WITH =, relation WITH =, validity WITH &&)
);

-- Cohérence des types administratifs : une commune peut être dans un département, pas l'inverse.
CREATE FUNCTION ref.check_territory_relation() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE ks text; ko text; rs int; ro int;
BEGIN
  SELECT kind INTO ks FROM ref.territory WHERE id = NEW.subject_id;
  SELECT kind INTO ko FROM ref.territory WHERE id = NEW.object_id;
  rs := CASE ks WHEN 'commune' THEN 1 WHEN 'department' THEN 2 WHEN 'region' THEN 3 WHEN 'country' THEN 4 END;
  ro := CASE ko WHEN 'commune' THEN 1 WHEN 'department' THEN 2 WHEN 'region' THEN 3 WHEN 'country' THEN 4 END;
  IF NEW.relation = 'within' AND rs IS NOT NULL AND ro IS NOT NULL AND rs >= ro THEN
    RAISE EXCEPTION 'Relation « within » incohérente : % dans %', ks, ko USING ERRCODE = '23514';
  END IF;
  IF NEW.relation = 'equals' AND ks <> ko THEN
    RAISE EXCEPTION 'Relation « equals » entre types différents (% / %)', ks, ko USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER territory_relation_kinds BEFORE INSERT OR UPDATE ON ref.territory_relation FOR EACH ROW EXECUTE FUNCTION ref.check_territory_relation();

-- Inclusion à une date : fermeture transitive de `within` et `equals` (dans les deux sens pour `equals`).
-- Les deux territoires doivent être valides à cette date. `intersects` n'est jamais suivi.
CREATE FUNCTION ref.territory_within(p_a uuid, p_b uuid, p_at date) RETURNS boolean
  LANGUAGE sql STABLE SET search_path = pg_catalog, ref AS $$
  WITH RECURSIVE e AS (
    SELECT subject_id AS s, object_id AS o FROM ref.territory_relation WHERE relation IN ('within', 'equals') AND validity @> p_at
    UNION ALL
    SELECT object_id, subject_id FROM ref.territory_relation WHERE relation = 'equals' AND validity @> p_at
  ), up(id, depth) AS (
    SELECT p_a, 0
    UNION
    SELECT e.o, up.depth + 1 FROM up JOIN e ON e.s = up.id WHERE up.depth < 16
  )
  SELECT EXISTS (SELECT 1 FROM ref.territory WHERE id = p_a AND validity @> p_at)
     AND EXISTS (SELECT 1 FROM ref.territory WHERE id = p_b AND validity @> p_at)
     AND EXISTS (SELECT 1 FROM up WHERE id = p_b)
$$;

-- Outil de DIAGNOSTIC seulement (jamais condition suffisante d'une portée) : inclusion dans un sens ou l'autre,
-- ou relation `intersects` déclarée entre les deux territoires ou leurs englobants.
CREATE FUNCTION ref.territory_touches(p_a uuid, p_b uuid, p_at date) RETURNS boolean
  LANGUAGE sql STABLE SET search_path = pg_catalog, ref AS $$
  SELECT ref.territory_within(p_a, p_b, p_at) OR ref.territory_within(p_b, p_a, p_at)
      OR EXISTS (SELECT 1 FROM ref.territory_relation r
                  WHERE r.relation = 'intersects' AND r.validity @> p_at
                    AND ((ref.territory_within(p_a, r.subject_id, p_at) AND ref.territory_within(p_b, r.object_id, p_at))
                      OR (ref.territory_within(p_a, r.object_id, p_at) AND ref.territory_within(p_b, r.subject_id, p_at))
                      OR (ref.territory_within(r.subject_id, p_a, p_at) AND ref.territory_within(p_b, r.object_id, p_at))
                      OR (ref.territory_within(r.object_id, p_a, p_at) AND ref.territory_within(p_b, r.subject_id, p_at))
                      OR (ref.territory_within(p_a, r.subject_id, p_at) AND ref.territory_within(r.object_id, p_b, p_at))
                      OR (ref.territory_within(p_a, r.object_id, p_at) AND ref.territory_within(r.subject_id, p_b, p_at))))
$$;

GRANT SELECT ON ref.territory, ref.territory_relation TO foret_app;
GRANT EXECUTE ON FUNCTION ref.territory_within(uuid, uuid, date), ref.territory_touches(uuid, uuid, date) TO foret_app;
CREATE TRIGGER territory_audit AFTER INSERT OR UPDATE OR DELETE ON ref.territory FOR EACH ROW EXECUTE FUNCTION audit.capture();
CREATE TRIGGER territory_relation_audit AFTER INSERT OR UPDATE OR DELETE ON ref.territory_relation FOR EACH ROW EXECUTE FUNCTION audit.capture();

RESET ROLE;
