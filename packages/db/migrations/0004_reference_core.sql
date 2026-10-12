-- 0004 — Référentiels plateforme : unités, métriques, essences, communes (partie non spatiale).
-- Lecture pour tous les rôles applicatifs, écriture réservée au propriétaire (migrations, administration).

SET ROLE foret_owner;

CREATE TABLE ref.unit (
  code                text PRIMARY KEY,
  kind                text NOT NULL,
  factor_to_canonical double precision NOT NULL CHECK (factor_to_canonical > 0),
  is_canonical        boolean NOT NULL,
  label               text NOT NULL,
  symbol              text NOT NULL
);
CREATE UNIQUE INDEX unit_one_canonical_per_kind ON ref.unit (kind) WHERE is_canonical;

CREATE TABLE ref.metric (
  code           text PRIMARY KEY,
  kind           text NOT NULL,
  canonical_unit text NOT NULL REFERENCES ref.unit(code),
  label          text NOT NULL
);

-- Une métrique doit avoir une unité canonique de même nature.
CREATE FUNCTION ref.check_metric_kind() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM ref.unit u WHERE u.code = NEW.canonical_unit AND u.kind = NEW.kind) THEN
    RAISE EXCEPTION 'Unité % incompatible avec la nature %', NEW.canonical_unit, NEW.kind USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER metric_kind BEFORE INSERT OR UPDATE ON ref.metric FOR EACH ROW EXECUTE FUNCTION ref.check_metric_kind();

CREATE TABLE ref.species (
  code         text PRIMARY KEY CHECK (code ~ '^[a-z][a-z0-9_]*$'),
  latin_name   text NOT NULL,
  french_name  text NOT NULL,
  species_group text NOT NULL CHECK (species_group IN ('conifer', 'broadleaf')),
  source_note  text NOT NULL,
  valid_from   date,
  valid_to     date
);

-- Communes : référentiel versionné (fusions, scissions). Géométrie ajoutée par 0004s.
CREATE TABLE ref.commune (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  insee_code         char(5) NOT NULL CHECK (insee_code ~ '^[0-9][0-9AB][0-9]{3}$'),
  name               text NOT NULL,
  department_code    text NOT NULL,
  region_code        text NOT NULL,
  former_region_code text,
  validity           daterange NOT NULL,
  source_label       text NOT NULL,
  imported_at        timestamptz NOT NULL DEFAULT now(),
  EXCLUDE USING gist (insee_code WITH =, validity WITH &&)
);

GRANT SELECT ON ref.unit, ref.metric, ref.species, ref.commune TO foret_app;

RESET ROLE;
