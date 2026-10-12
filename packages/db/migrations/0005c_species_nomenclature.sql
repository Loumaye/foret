-- 0005c — Référentiel d'essences versionné.
--
-- Les règles, protocoles, tarifs et inventaires référencent UNIQUEMENT ref.species.stable_code,
-- code interne immuable. Les noms (scientifique, français) sont des données datées et sourcées :
-- ils peuvent changer sans casser aucune référence.
--
-- La liste actuelle reste un seed provisoire de développement (nomenclature DEV_PROVISIONAL).
-- Aucune migration vers un référentiel officiel n'est faite tant qu'il n'a pas été choisi.

SET ROLE foret_owner;

CREATE TABLE ref.species_nomenclature (
  id          text PRIMARY KEY,
  name        text NOT NULL,
  version     text NOT NULL,
  status      text NOT NULL CHECK (status IN ('provisional_dev', 'candidate', 'official', 'retired')),
  source      text NOT NULL,
  adopted_at  date,
  CHECK (status <> 'official' OR adopted_at IS NOT NULL)
);

INSERT INTO ref.species_nomenclature (id, name, version, status, source) VALUES
  ('DEV_PROVISIONAL', 'Seed provisoire de développement', '2026-10', 'provisional_dev',
   'Nomenclature botanique usuelle, liste initiale du projet (packages/db/reference/species.json). Non officielle.');

ALTER TABLE ref.species RENAME COLUMN code TO stable_code;
ALTER TABLE ref.species
  ADD COLUMN nomenclature_id text NOT NULL DEFAULT 'DEV_PROVISIONAL' REFERENCES ref.species_nomenclature(id),
  ADD COLUMN taxon_rank text NOT NULL DEFAULT 'species' CHECK (taxon_rank IN ('genus', 'species', 'subspecies', 'hybrid', 'group')),
  ADD COLUMN taxonomic_parent_code text REFERENCES ref.species(stable_code),
  ADD COLUMN replaced_by_code text REFERENCES ref.species(stable_code),
  ADD COLUMN deprecated_at date;
ALTER TABLE ref.species ALTER COLUMN nomenclature_id DROP DEFAULT;

-- Rang taxonomique des entrées du seed provisoire, déduit de leur nom scientifique.
UPDATE ref.species SET taxon_rank = 'hybrid' WHERE latin_name LIKE '%×%';
UPDATE ref.species SET taxon_rank = 'subspecies' WHERE latin_name LIKE '%subsp.%';
UPDATE ref.species SET taxon_rank = 'genus' WHERE latin_name LIKE '% spp.';

-- Noms datés et sourcés ; un seul nom accepté par type et par période.
CREATE TABLE ref.species_name (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  stable_code text NOT NULL REFERENCES ref.species(stable_code),
  name_kind   text NOT NULL CHECK (name_kind IN ('scientific', 'vernacular_fr')),
  name        text NOT NULL CHECK (length(btrim(name)) > 0),
  is_accepted boolean NOT NULL,
  validity    daterange NOT NULL DEFAULT daterange(NULL, NULL),
  source      text NOT NULL,
  EXCLUDE USING gist (stable_code WITH =, name_kind WITH =, validity WITH &&) WHERE (is_accepted)
);

CREATE TABLE ref.species_synonym (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  stable_code text NOT NULL REFERENCES ref.species(stable_code),
  synonym     text NOT NULL,
  name_kind   text NOT NULL CHECK (name_kind IN ('scientific', 'vernacular_fr', 'code')),
  source      text NOT NULL,
  UNIQUE (stable_code, synonym, name_kind)
);

-- Reprise des noms du seed dans la table versionnée, puis suppression des colonnes de noms.
INSERT INTO ref.species_name (stable_code, name_kind, name, is_accepted, source)
  SELECT stable_code, 'scientific', latin_name, true, source_note FROM ref.species;
INSERT INTO ref.species_name (stable_code, name_kind, name, is_accepted, source)
  SELECT stable_code, 'vernacular_fr', french_name, true, source_note FROM ref.species;
ALTER TABLE ref.species DROP COLUMN latin_name, DROP COLUMN french_name;

-- Le code stable ne change jamais.
CREATE FUNCTION ref.forbid_stable_code_change() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.stable_code IS DISTINCT FROM OLD.stable_code THEN
    RAISE EXCEPTION 'stable_code immuable (% → %)', OLD.stable_code, NEW.stable_code USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER species_stable_code_immutable BEFORE UPDATE ON ref.species FOR EACH ROW EXECUTE FUNCTION ref.forbid_stable_code_change();

-- Noms en vigueur à une date donnée.
CREATE FUNCTION ref.species_names_at(p_date date)
  RETURNS TABLE (stable_code text, scientific_name text, french_name text, nomenclature_id text)
  LANGUAGE sql STABLE AS $$
  SELECT s.stable_code,
         (SELECT n.name FROM ref.species_name n WHERE n.stable_code = s.stable_code AND n.name_kind = 'scientific' AND n.is_accepted AND n.validity @> p_date),
         (SELECT n.name FROM ref.species_name n WHERE n.stable_code = s.stable_code AND n.name_kind = 'vernacular_fr' AND n.is_accepted AND n.validity @> p_date),
         s.nomenclature_id
    FROM ref.species s
$$;

GRANT SELECT ON ref.species_nomenclature, ref.species_name, ref.species_synonym TO foret_app;
GRANT EXECUTE ON FUNCTION ref.species_names_at(date) TO foret_app;

RESET ROLE;
