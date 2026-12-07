-- Étape 5D-D2c, lot C — catalogue scientifique (R-06), arrondis scientifiques (R-09), profils d'écorce de campagne (D2C-D7),
-- campagnes de terrain et archives (R-07), protocoles de campagne versionnés, exceptions de hauteur de mesure (D2C-D2),
-- décisions d'arbre limite (D2C-D13) et désignation du volume de référence. Non spatial.
-- Documentation : docs/step-5/5D_D2C_LOT_C_CATALOGUE_PROTOCOLES.md. Moteurs purs : @foret/cubage, @foret/caliper-inventory.
-- Principes :
--   * aucune migration existante n'est modifiée ; aucune colonne n'est ajoutée à une table existante ; ref.content_hash n'est
--     pas modifiée (les nouvelles têtes versionnées relèvent de sa branche générale) ; aucune donnée existante n'est réécrite ;
--   * trois dimensions DISTINCTES pour une méthode de cubage : état technique (cycle commun DRAFT / ACTIVE / ARCHIVED, 0010),
--     droits (colonnes de 0036) et statut de VALIDATION SCIENTIFIQUE (nouvelle table de qualifications, acte humain, preuves) ;
--     aucune ne se déduit d'une autre ; aucune méthode n'est qualifiée par la migration ;
--   * les arbres et placettes existants (inv.tree_measurement, inv.plot) ne sont pas modifiés (définition inchangée) ; la
--     garde des nouvelles acquisitions de terrain porte sur inv.plot_revision et ne concerne que les campagnes DÉCLARÉES
--     « acquisition de terrain » : les archives et les campagnes non déclarées (antérieures au lot C) ne reçoivent aucune
--     obligation rétroactive ;
--   * seule évolution d'une table de 0036 : la contrainte de spécification de inv.volume_calculation_run admet aussi
--     « cubage-input/d2c-lot-c.1 » (qualifications, profil d'écorce et catégories d'essences dans les entrées canoniques) ; les
--     exécutions « cubage-input/1 » restent valides ;
--   * deux profils d'écorce de plateforme sont chargés (décision D2C-D7 du gestionnaire) : aucun n'est appliqué par défaut ;
--   * aucune fonction SECURITY DEFINER ; toute garde s'exécute avec les droits de l'appelant (RLS comprise) et fixe son
--     search_path.
SET ROLE foret_owner;

-- 0. Outils communs ----------------------------------------------------------------------------------------------------------
CREATE FUNCTION ref.forbid_mutation() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  RAISE EXCEPTION 'ref.% : enregistrement immuable (correction = nouvelle ligne qui remplace)', TG_TABLE_NAME USING ERRCODE = '42501';
END $$;

-- 1. R-09 : arrondis scientifiques d'une version de méthode (enfant figé avec la version) -----------------------------------
CREATE TABLE ref.volume_method_rounding (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  method_version_id uuid NOT NULL UNIQUE REFERENCES ref.volume_method_version(id),
  rounding_status   text NOT NULL CHECK (rounding_status IN ('NONE_PRESCRIBED', 'PRESCRIBED', 'PRESCRIBED_UNDOCUMENTED')),
  rules             jsonb NOT NULL CHECK (jsonb_typeof(rules) = 'array'),
  source_locator    text,
  note              text,
  CONSTRAINT volume_rounding_rules CHECK ((rounding_status = 'PRESCRIBED') = (jsonb_array_length(rules) > 0)),
  CONSTRAINT volume_rounding_source CHECK (rounding_status = 'PRESCRIBED_UNDOCUMENTED' OR length(btrim(coalesce(source_locator, ''))) > 0),
  CONSTRAINT volume_rounding_note CHECK (rounding_status <> 'PRESCRIBED_UNDOCUMENTED' OR length(btrim(coalesce(note, ''))) > 0)
);
CALL ref.setup_child('volume_method_rounding', 'volume_method_version', 'method_version_id');
COMMENT ON TABLE ref.volume_method_rounding IS '5D-D2c lot C (R-09) : arrondis scientifiques PRESCRITS PAR LA SOURCE d''une version de méthode (étape INPUT ou RESULT, grandeur, unité, pas décimal écrit, mode, localisation) ; modifiable seulement tant que la version est DRAFT (garde commune) ; absence de ligne = non examiné (NOT_ASSESSED). Aucun arrondi par défaut.';

CREATE FUNCTION ref.check_volume_method_rounding() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE m record; r jsonb; keys text[] := '{}'; k text; inp jsonb;
BEGIN
  SELECT v.inputs, v.output_unit INTO m FROM ref.volume_method_version v WHERE v.id = NEW.method_version_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Arrondi de méthode : version de méthode inexistante ou non visible' USING ERRCODE = '23503';
  END IF;
  FOR r IN SELECT e FROM jsonb_array_elements(NEW.rules) e LOOP
    IF jsonb_typeof(r) <> 'object' OR coalesce(r ->> 'stage', '') NOT IN ('INPUT', 'RESULT') THEN
      RAISE EXCEPTION 'Arrondi de méthode : étape d''arrondi absente ou non prise en charge (INPUT ou RESULT seulement)' USING ERRCODE = '23514';
    END IF;
    IF coalesce(r ->> 'mode', '') NOT IN ('HALF_UP', 'HALF_EVEN', 'DOWN', 'UP') THEN
      RAISE EXCEPTION 'Arrondi de méthode : mode d''arrondi inconnu (%)', coalesce(r ->> 'mode', 'absent') USING ERRCODE = '23514';
    END IF;
    IF coalesce(r ->> 'increment', '') !~ '^(0|[1-9][0-9]*)(\.[0-9]+)?$' OR (r ->> 'increment') !~ '[1-9]' THEN
      RAISE EXCEPTION 'Arrondi de méthode : pas décimal invalide (%)', coalesce(r ->> 'increment', 'absent') USING ERRCODE = '23514';
    END IF;
    IF length(btrim(coalesce(r ->> 'source_locator', ''))) = 0 THEN
      RAISE EXCEPTION 'Arrondi de méthode : règle sans localisation dans la source' USING ERRCODE = '23514';
    END IF;
    k := (r ->> 'stage') || ':' || coalesce(r ->> 'target', '');
    IF k = ANY (keys) THEN
      RAISE EXCEPTION 'Arrondi de méthode : deux règles pour %', k USING ERRCODE = '23514';
    END IF;
    keys := keys || k;
    IF r ->> 'stage' = 'INPUT' THEN
      SELECT e INTO inp FROM jsonb_array_elements(m.inputs) e WHERE e ->> 'name' = r ->> 'target';
      IF inp IS NULL THEN
        RAISE EXCEPTION 'Arrondi de méthode : entrée % inconnue de la méthode', coalesce(r ->> 'target', 'absente') USING ERRCODE = '23514';
      END IF;
      IF (inp ->> 'unit') IS DISTINCT FROM (r ->> 'unit') THEN
        RAISE EXCEPTION 'Arrondi de méthode : unité % différente de celle de l''entrée %', coalesce(r ->> 'unit', 'absente'), r ->> 'target' USING ERRCODE = '23514';
      END IF;
    ELSE
      IF r ->> 'target' IS DISTINCT FROM 'RESULT' OR (r ->> 'unit') IS DISTINCT FROM m.output_unit THEN
        RAISE EXCEPTION 'Arrondi de méthode : arrondi du résultat sur la cible RESULT, dans l''unité de sortie %', m.output_unit USING ERRCODE = '23514';
      END IF;
    END IF;
  END LOOP;
  RETURN NEW;
END $$;
CREATE TRIGGER volume_method_rounding_a_check BEFORE INSERT OR UPDATE ON ref.volume_method_rounding
  FOR EACH ROW EXECUTE FUNCTION ref.check_volume_method_rounding();

-- 2. R-06 : qualification scientifique (statut BROUILLON / EXPÉRIMENTAL / VALIDÉ), acte humain tracé -------------------------
CREATE TABLE ref.volume_method_qualification (
  id                            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  method_version_id             uuid NOT NULL REFERENCES ref.volume_method_version(id),
  organization_id               uuid REFERENCES core.organization(id),
  scientific_level              text NOT NULL CHECK (scientific_level IN ('BROUILLON', 'EXPERIMENTAL', 'VALIDE')),
  source_verified               boolean NOT NULL,
  source_verified_evidence      text,
  volume_definition_complete    boolean NOT NULL,
  volume_definition_evidence    text,
  validity_domain_documented    boolean NOT NULL,
  validity_domain_evidence      text,
  numerical_checks_ok           boolean NOT NULL,
  numerical_checks_evidence     text,
  provenance_rights_documented  boolean NOT NULL,
  provenance_rights_evidence    text,
  verified_by                   uuid REFERENCES core.app_user(id),
  note                          text NOT NULL CHECK (length(btrim(note)) > 0),
  supersedes_id                 uuid UNIQUE REFERENCES ref.volume_method_qualification(id),
  -- posés par la base, jamais fournis
  method_status                 text,
  method_content_hash           char(64),
  rounding_status               text,
  entered_by                    uuid REFERENCES core.app_user(id),
  self_verified                 boolean,
  qualified_by                  uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  qualified_at                  timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT volume_qualification_evidence CHECK (
        (NOT source_verified OR length(btrim(coalesce(source_verified_evidence, ''))) > 0)
    AND (NOT volume_definition_complete OR length(btrim(coalesce(volume_definition_evidence, ''))) > 0)
    AND (NOT validity_domain_documented OR length(btrim(coalesce(validity_domain_evidence, ''))) > 0)
    AND (NOT numerical_checks_ok OR length(btrim(coalesce(numerical_checks_evidence, ''))) > 0)
    AND (NOT provenance_rights_documented OR length(btrim(coalesce(provenance_rights_evidence, ''))) > 0))
);
COMMENT ON TABLE ref.volume_method_qualification IS '5D-D2c lot C (R-06, D2C-D6) : qualification scientifique d''une version de méthode — BROUILLON, EXPÉRIMENTAL (simulations internes seulement) ou VALIDÉ (cinq exigences prouvées, vérificateur nommé). Distincte de l''état technique (status) et des droits (rights_status). Immuable ; nouvelle qualification = nouvelle ligne qui remplace (historique conservé). Aucune qualification n''est créée par le code ni par une activation.';

CREATE VIEW ref.volume_method_qualification_current WITH (security_invoker = true) AS
  SELECT q.* FROM ref.volume_method_qualification q
   WHERE NOT EXISTS (SELECT 1 FROM ref.volume_method_qualification n WHERE n.supersedes_id = q.id);

CREATE FUNCTION ref.check_volume_method_qualification() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE v record; rnd record; prev record; i jsonb; n integer;
BEGIN
  IF NEW.method_status IS NOT NULL OR NEW.method_content_hash IS NOT NULL OR NEW.rounding_status IS NOT NULL
     OR NEW.entered_by IS NOT NULL OR NEW.self_verified IS NOT NULL THEN
    RAISE EXCEPTION 'Qualification scientifique : état, empreinte, arrondi, auteur de saisie et auto-vérification sont posés par la base, jamais fournis' USING ERRCODE = '42501';
  END IF;
  SELECT x.* INTO v FROM ref.volume_method_version x WHERE x.id = NEW.method_version_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Qualification scientifique : méthode inexistante ou non visible' USING ERRCODE = '23503';
  END IF;
  IF v.organization_id IS DISTINCT FROM NEW.organization_id THEN
    RAISE EXCEPTION 'Qualification scientifique : portée différente de celle de la méthode' USING ERRCODE = '23514';
  END IF;
  IF NEW.supersedes_id IS NOT NULL THEN
    SELECT q.method_version_id INTO prev FROM ref.volume_method_qualification q WHERE q.id = NEW.supersedes_id;
    IF NOT FOUND OR prev.method_version_id IS DISTINCT FROM NEW.method_version_id THEN
      RAISE EXCEPTION 'Qualification scientifique : la qualification remplacée doit porter sur la même version de méthode' USING ERRCODE = '23514';
    END IF;
  ELSIF EXISTS (SELECT 1 FROM ref.volume_method_qualification_current c WHERE c.method_version_id = NEW.method_version_id) THEN
    RAISE EXCEPTION 'Qualification scientifique : une qualification est déjà en vigueur ; la nouvelle doit la remplacer explicitement' USING ERRCODE = '23514';
  END IF;
  SELECT r.rounding_status INTO rnd FROM ref.volume_method_rounding r WHERE r.method_version_id = NEW.method_version_id;
  IF NEW.scientific_level IN ('EXPERIMENTAL', 'VALIDE') THEN
    IF v.status <> 'ACTIVE' THEN
      RAISE EXCEPTION 'Qualification scientifique : seule une version ACTIVE (figée) peut être EXPÉRIMENTALE ou VALIDÉE (état %)', v.status USING ERRCODE = '23514';
    END IF;
    IF v.content_kind = 'NOT_LOADED' THEN
      RAISE EXCEPTION 'Qualification scientifique : contenu non chargé' USING ERRCODE = '23514';
    END IF;
  END IF;
  IF NEW.scientific_level = 'VALIDE' THEN
    IF v.scientific_status IN ('NOT_ASSESSED', 'TRANSCRIBED_UNVERIFIED', 'SYNTHETIC_TEST_ONLY') THEN
      RAISE EXCEPTION 'Qualification scientifique : statut de transcription % incompatible avec VALIDÉ (une méthode synthétique n''est jamais validée)', v.scientific_status USING ERRCODE = '23514';
    END IF;
    IF v.family IN ('MANUAL_VOLUME', 'LOG_SCALING') THEN
      RAISE EXCEPTION 'Qualification scientifique : famille % non qualifiable', v.family USING ERRCODE = '23514';
    END IF;
    IF NOT (NEW.source_verified AND NEW.volume_definition_complete AND NEW.validity_domain_documented AND NEW.numerical_checks_ok AND NEW.provenance_rights_documented) THEN
      RAISE EXCEPTION 'Qualification scientifique : les cinq exigences D2C-D6 doivent être prouvées pour VALIDÉ' USING ERRCODE = '23514';
    END IF;
    IF NEW.verified_by IS NULL THEN
      RAISE EXCEPTION 'Qualification scientifique : responsable de la vérification obligatoire pour VALIDÉ' USING ERRCODE = '23514';
    END IF;
    IF v.bark_convention = 'UNSPECIFIED' OR v.top_cut_kind = 'NONE_DECLARED' THEN
      RAISE EXCEPTION 'Qualification scientifique : définition du volume incomplète (écorce ou découpe non précisée)' USING ERRCODE = '23514';
    END IF;
    FOR i IN SELECT e FROM jsonb_array_elements(v.inputs) e WHERE e ->> 'quantity' <> 'SELECTION_PARAMETER' LOOP
      IF jsonb_typeof(v.validity_domain -> (i ->> 'name') -> 'min') IS DISTINCT FROM 'number' OR jsonb_typeof(v.validity_domain -> (i ->> 'name') -> 'max') IS DISTINCT FROM 'number' THEN
        RAISE EXCEPTION 'Qualification scientifique : domaine de validité ouvert pour l''entrée %', i ->> 'name' USING ERRCODE = '23514';
      END IF;
    END LOOP;
    n := jsonb_array_length(v.tests);
    IF n < 3 THEN
      RAISE EXCEPTION 'Qualification scientifique : au moins trois valeurs de contrôle indépendantes (%)', n USING ERRCODE = '23514';
    END IF;
    IF rnd.rounding_status IS NULL OR rnd.rounding_status NOT IN ('NONE_PRESCRIBED', 'PRESCRIBED') THEN
      RAISE EXCEPTION 'Qualification scientifique : arrondis scientifiques non examinés ou non documentés (%)', coalesce(rnd.rounding_status, 'NOT_ASSESSED') USING ERRCODE = '23514';
    END IF;
  END IF;
  NEW.method_status := v.status;
  NEW.method_content_hash := v.content_hash;
  NEW.rounding_status := coalesce(rnd.rounding_status, 'NOT_ASSESSED');
  NEW.entered_by := v.created_by;
  NEW.qualified_at := now();
  IF current_user = 'foret_app' THEN NEW.qualified_by := app.current_user_id(); END IF;
  NEW.self_verified := NEW.verified_by IS NOT NULL AND (NEW.verified_by IS NOT DISTINCT FROM NEW.entered_by OR NEW.verified_by IS NOT DISTINCT FROM NEW.qualified_by);
  RETURN NEW;
END $$;
CREATE TRIGGER volume_method_qualification_a_check BEFORE INSERT ON ref.volume_method_qualification
  FOR EACH ROW EXECUTE FUNCTION ref.check_volume_method_qualification();
CREATE TRIGGER volume_method_qualification_immutable BEFORE UPDATE OR DELETE ON ref.volume_method_qualification
  FOR EACH ROW EXECUTE FUNCTION ref.forbid_mutation();
ALTER TABLE ref.volume_method_qualification ENABLE ROW LEVEL SECURITY;
ALTER TABLE ref.volume_method_qualification FORCE ROW LEVEL SECURITY;
CREATE POLICY read_scope ON ref.volume_method_qualification FOR SELECT TO foret_app
  USING (EXISTS (SELECT 1 FROM ref.volume_method_version v WHERE v.id = method_version_id));
CREATE POLICY write_org ON ref.volume_method_qualification FOR INSERT TO foret_app
  WITH CHECK (organization_id = app.current_org_id() AND app.can_manage()
              AND EXISTS (SELECT 1 FROM ref.volume_method_version v WHERE v.id = method_version_id AND v.organization_id = app.current_org_id()));
CREATE POLICY owner_all ON ref.volume_method_qualification FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT, INSERT ON ref.volume_method_qualification TO foret_app;
GRANT SELECT ON ref.volume_method_qualification_current TO foret_app;
CREATE TRIGGER volume_method_qualification_audit AFTER INSERT OR UPDATE OR DELETE ON ref.volume_method_qualification
  FOR EACH ROW EXECUTE FUNCTION audit.capture();

-- 3. D2C-D7 : profils d'écorce (têtes versionnées) ----------------------------------------------------------------------------
CREATE TABLE ref.bark_profile (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code               text NOT NULL CHECK (code ~ '^[A-Za-z0-9][A-Za-z0-9_.-]*$'),
  version            integer NOT NULL CHECK (version > 0),
  label              text NOT NULL CHECK (length(btrim(label)) > 0),
  profile_kind       text NOT NULL CHECK (profile_kind IN ('USUAL', 'IGN', 'CUSTOM')),
  broadleaf_bark     text NOT NULL CHECK (broadleaf_bark IN ('OVER_BARK', 'UNDER_BARK')),
  conifer_bark       text NOT NULL CHECK (conifer_bark IN ('OVER_BARK', 'UNDER_BARK')),
  species_exceptions jsonb NOT NULL CHECK (jsonb_typeof(species_exceptions) = 'object'),
  description        text,
  CONSTRAINT bark_profile_usual CHECK (profile_kind <> 'USUAL' OR (broadleaf_bark = 'OVER_BARK' AND conifer_bark = 'UNDER_BARK' AND species_exceptions = '{}'::jsonb)),
  CONSTRAINT bark_profile_ign CHECK (profile_kind <> 'IGN' OR (broadleaf_bark = 'OVER_BARK' AND conifer_bark = 'OVER_BARK' AND species_exceptions = '{}'::jsonb))
);
CALL ref.add_versioned_columns('bark_profile');
CREATE UNIQUE INDEX bark_profile_code_version ON ref.bark_profile (coalesce(organization_id, '00000000-0000-0000-0000-000000000000'::uuid), code, version);
COMMENT ON TABLE ref.bark_profile IS '5D-D2c lot C (D2C-D7) : convention d''écorce exigée par catégorie (feuillus, résineux) et exceptions par essence. USUAL = profil habituel du gestionnaire (feuillus sur écorce, résineux sous écorce : préférence de travail, pas une loi scientifique) ; IGN = feuillus et résineux sur écorce (convention d''écorce seulement : nature du volume et découpe restent celles du tarif) ; CUSTOM = profil d''une organisation. Aucun profil n''est appliqué par défaut ; aucune conversion d''écorce n''existe.';

CREATE FUNCTION ref.check_bark_profile() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE k text; b text;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.status <> 'DRAFT' THEN RETURN NEW; END IF;
  IF NEW.profile_kind IN ('USUAL', 'IGN') AND NEW.scope <> 'platform' THEN
    RAISE EXCEPTION 'Profil d''écorce : les profils USUAL et IGN sont des profils de plateforme (un profil d''organisation est CUSTOM)' USING ERRCODE = '23514';
  END IF;
  IF NEW.profile_kind = 'CUSTOM' AND NEW.scope <> 'organization' THEN
    RAISE EXCEPTION 'Profil d''écorce : un profil personnalisé appartient à une organisation' USING ERRCODE = '23514';
  END IF;
  FOR k, b IN SELECT key, value #>> '{}' FROM jsonb_each(NEW.species_exceptions) LOOP
    IF NOT EXISTS (SELECT 1 FROM ref.species s WHERE s.stable_code = k) THEN
      RAISE EXCEPTION 'Profil d''écorce : essence % inconnue du référentiel', k USING ERRCODE = '23503';
    END IF;
    IF b IS NULL OR b NOT IN ('OVER_BARK', 'UNDER_BARK') THEN
      RAISE EXCEPTION 'Profil d''écorce : convention % inconnue pour %', coalesce(b, 'absente'), k USING ERRCODE = '23514';
    END IF;
  END LOOP;
  RETURN NEW;
END $$;
CREATE TRIGGER bark_profile_a_check BEFORE INSERT OR UPDATE ON ref.bark_profile FOR EACH ROW EXECUTE FUNCTION ref.check_bark_profile();

INSERT INTO ref.bark_profile (id, organization_id, scope, code, version, label, profile_kind, broadleaf_bark, conifer_bark, species_exceptions, description) VALUES
  ('d2cc0000-0000-0000-0000-0000000000b1', NULL, 'platform', 'BARK_USUAL', 1, 'Profil habituel du gestionnaire', 'USUAL', 'OVER_BARK', 'UNDER_BARK', '{}',
   'Feuillus : volume sur écorce ; résineux : volume sous écorce. Préférence de travail du gestionnaire (décision D2C-D7), jamais appliquée par défaut.'),
  ('d2cc0000-0000-0000-0000-0000000000b2', NULL, 'platform', 'BARK_IGN', 1, 'Profil IGN — bois fort tige (écorce)', 'IGN', 'OVER_BARK', 'OVER_BARK', '{}',
   'Feuillus et résineux : volume sur écorce. Ne porte que la convention d''écorce : nature du volume (bois fort tige) et découpe (7 cm) sont celles du tarif choisi.');
UPDATE ref.bark_profile SET status = 'ACTIVE', source_ref = '{"kind": "user_decision", "ref": "D2C-D7 (décision du gestionnaire, 2026-10-13) — docs/step-5/5D_D2C_DECISIONS_METIER.md"}'
 WHERE id = 'd2cc0000-0000-0000-0000-0000000000b1';
UPDATE ref.bark_profile SET status = 'ACTIVE', source_ref = '{"kind": "user_decision", "ref": "D2C-D7 (2026-10-13) ; convention sur écorce du volume bois fort tige IGN : IGN 2014, FCBA-IGN 2019 p. 12 (docs/step-5/5D_D2C_CATALOGUE_SOURCES.md S-02, S-03)"}'
 WHERE id = 'd2cc0000-0000-0000-0000-0000000000b2';

-- 4. D2C-D2 : règles d'exception de hauteur de mesure d'un profil (têtes versionnées) ------------------------------------------
CREATE TABLE ref.measurement_exception_rule_set (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  profile_id      uuid NOT NULL REFERENCES ref.inventory_measurement_profile(id),
  code            text NOT NULL CHECK (code ~ '^[A-Za-z0-9][A-Za-z0-9_.-]*$'),
  version         integer NOT NULL CHECK (version > 0),
  label           text NOT NULL CHECK (length(btrim(label)) > 0),
  rules           jsonb NOT NULL CHECK (jsonb_typeof(rules) = 'array' AND jsonb_array_length(rules) > 0),
  source_locator  text NOT NULL CHECK (length(btrim(source_locator)) > 0)
);
CALL ref.add_versioned_columns('measurement_exception_rule_set');
COMMENT ON TABLE ref.measurement_exception_rule_set IS '5D-D2c lot C (D2C-D2) : exceptions de hauteur de mesure prévues par un protocole documenté (motif FORK / DEFECT_AT_HEIGHT / OTHER, bornes de hauteur réelle, usages couverts : POPULATION, CLASS, BASAL_AREA, VOLUME). Le diamètre est accepté tel quel pour les usages couverts : aucune correction de hauteur.';

CREATE FUNCTION ref.check_measurement_exception_rule_set() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE p record; r jsonb; u text;
BEGIN
  IF TG_OP = 'UPDATE' AND OLD.status <> 'DRAFT' THEN RETURN NEW; END IF;
  SELECT x.organization_id, x.scope, x.status, x.profile_origin INTO p FROM ref.inventory_measurement_profile x WHERE x.id = NEW.profile_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Exceptions de hauteur : profil de mesure inexistant ou non visible' USING ERRCODE = '23503';
  END IF;
  IF p.scope IS DISTINCT FROM NEW.scope OR p.organization_id IS DISTINCT FROM NEW.organization_id THEN
    RAISE EXCEPTION 'Exceptions de hauteur : portée différente de celle du profil' USING ERRCODE = '23514';
  END IF;
  FOR r IN SELECT e FROM jsonb_array_elements(NEW.rules) e LOOP
    IF coalesce(r ->> 'reason', '') NOT IN ('FORK', 'DEFECT_AT_HEIGHT', 'OTHER')
       OR jsonb_typeof(r -> 'min_height_m') IS DISTINCT FROM 'number' OR jsonb_typeof(r -> 'max_height_m') IS DISTINCT FROM 'number'
       OR (r ->> 'min_height_m')::numeric <= 0 OR (r ->> 'max_height_m')::numeric < (r ->> 'min_height_m')::numeric
       OR jsonb_typeof(r -> 'applies_to') IS DISTINCT FROM 'array' OR jsonb_array_length(r -> 'applies_to') = 0
       OR length(btrim(coalesce(r ->> 'source_locator', ''))) = 0 THEN
      RAISE EXCEPTION 'Exceptions de hauteur : règle invalide (motif, bornes, usages, localisation)' USING ERRCODE = '23514';
    END IF;
    FOR u IN SELECT jsonb_array_elements_text(r -> 'applies_to') LOOP
      IF u NOT IN ('POPULATION', 'CLASS', 'BASAL_AREA', 'VOLUME') THEN
        RAISE EXCEPTION 'Exceptions de hauteur : usage % inconnu', u USING ERRCODE = '23514';
      END IF;
    END LOOP;
  END LOOP;
  IF TG_OP = 'UPDATE' AND NEW.status = 'ACTIVE' AND (p.status <> 'ACTIVE' OR p.profile_origin <> 'DOCUMENTED') THEN
    RAISE EXCEPTION 'Exceptions de hauteur : le profil doit être ACTIVE et documenté' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER measurement_exception_rule_set_a_check BEFORE INSERT OR UPDATE ON ref.measurement_exception_rule_set
  FOR EACH ROW EXECUTE FUNCTION ref.check_measurement_exception_rule_set();

-- 5. R-07 : nature de la campagne (acquisition de terrain ou archive importée) -------------------------------------------------
CREATE TABLE inv.campaign_acquisition (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id  uuid NOT NULL,
  property_id      uuid NOT NULL,
  campaign_id      uuid NOT NULL UNIQUE,
  acquisition_kind text NOT NULL CHECK (acquisition_kind IN ('FIELD_ACQUISITION', 'HISTORICAL_IMPORT')),
  justification    text NOT NULL CHECK (length(btrim(justification)) > 0),
  declared_by      uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  declared_at      timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id)
);
COMMENT ON TABLE inv.campaign_acquisition IS '5D-D2c lot C (R-07) : nature déclarée d''une campagne — FIELD_ACQUISITION (nouvelle acquisition de mesures sur le terrain : seuil, protocole complet et profil d''écorce obligatoires AVANT la première mesure) ou HISTORICAL_IMPORT (inventaire déjà réalisé, importé : conservé tel quel, informations manquantes explicites). La date de création n''est jamais le critère. Sans déclaration (campagnes antérieures au lot C) : archive, aucune obligation rétroactive. Immuable.';

CREATE FUNCTION inv.check_campaign_acquisition() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF NEW.acquisition_kind = 'FIELD_ACQUISITION'
     AND EXISTS (SELECT 1 FROM inv.plot_revision r WHERE r.campaign_id = NEW.campaign_id AND r.property_id = NEW.property_id) THEN
    RAISE EXCEPTION 'inv.campaign_acquisition : la campagne contient déjà des relevés ; une archive n''est jamais requalifiée en acquisition de terrain' USING ERRCODE = '23514';
  END IF;
  NEW.declared_at := now();
  IF current_user = 'foret_app' THEN NEW.declared_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

-- 6. D2C-D7 : choix du profil d'écorce de la campagne (une fois, au début ; instantané posé par la base) -----------------------
CREATE TABLE inv.campaign_bark_choice (
  id                        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id           uuid NOT NULL,
  property_id               uuid NOT NULL,
  campaign_id               uuid NOT NULL,
  bark_profile_id           uuid NOT NULL REFERENCES ref.bark_profile(id),
  reason                    text NOT NULL CHECK (length(btrim(reason)) > 0),
  supersedes_id             uuid UNIQUE REFERENCES inv.campaign_bark_choice(id),
  -- instantané posé par la base
  profile_code              text,
  profile_version           integer,
  profile_kind              text,
  profile_content_hash      char(64),
  broadleaf_bark            text,
  conifer_bark              text,
  species_exceptions        jsonb,
  protocol_version_id       uuid REFERENCES ref.inventory_protocol_version(id),
  chosen_after_measurements boolean,
  decided_by                uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  decided_at                timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id)
);
COMMENT ON TABLE inv.campaign_bark_choice IS '5D-D2c lot C (D2C-D7) : profil d''écorce choisi EXPLICITEMENT pour une campagne, une seule fois ; instantané (code, version, empreinte, conventions, exceptions, protocole principal) posé par la base, reproductible même si un modèle de profil évolue. Remplacement admis seulement avant toute mesure. Immuable.';

CREATE VIEW inv.campaign_bark_choice_current WITH (security_invoker = true) AS
  SELECT c.* FROM inv.campaign_bark_choice c WHERE NOT EXISTS (SELECT 1 FROM inv.campaign_bark_choice n WHERE n.supersedes_id = c.id);

CREATE FUNCTION inv.check_campaign_bark_choice() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE p record; measured boolean; prev record;
BEGIN
  IF NEW.profile_code IS NOT NULL OR NEW.profile_version IS NOT NULL OR NEW.profile_kind IS NOT NULL OR NEW.profile_content_hash IS NOT NULL
     OR NEW.broadleaf_bark IS NOT NULL OR NEW.conifer_bark IS NOT NULL OR NEW.species_exceptions IS NOT NULL OR NEW.protocol_version_id IS NOT NULL
     OR NEW.chosen_after_measurements IS NOT NULL THEN
    RAISE EXCEPTION 'inv.campaign_bark_choice : l''instantané du profil est posé par la base, jamais fourni' USING ERRCODE = '42501';
  END IF;
  SELECT b.* INTO p FROM ref.bark_profile b WHERE b.id = NEW.bark_profile_id;
  IF NOT FOUND OR (p.organization_id IS NOT NULL AND p.organization_id IS DISTINCT FROM NEW.organization_id) THEN
    RAISE EXCEPTION 'inv.campaign_bark_choice : profil d''écorce inexistant ou non visible' USING ERRCODE = '23503';
  END IF;
  IF p.status <> 'ACTIVE' THEN
    RAISE EXCEPTION 'inv.campaign_bark_choice : seul un profil ACTIVE peut être choisi (état %)', p.status USING ERRCODE = '23514';
  END IF;
  measured := EXISTS (SELECT 1 FROM inv.plot_revision r WHERE r.campaign_id = NEW.campaign_id AND r.property_id = NEW.property_id);
  IF NEW.supersedes_id IS NULL THEN
    IF EXISTS (SELECT 1 FROM inv.campaign_bark_choice_current c WHERE c.campaign_id = NEW.campaign_id AND c.property_id = NEW.property_id) THEN
      RAISE EXCEPTION 'inv.campaign_bark_choice : le profil d''écorce est choisi une seule fois par campagne' USING ERRCODE = '23514';
    END IF;
  ELSE
    SELECT c.campaign_id INTO prev FROM inv.campaign_bark_choice c WHERE c.id = NEW.supersedes_id AND c.property_id = NEW.property_id;
    IF NOT FOUND OR prev.campaign_id IS DISTINCT FROM NEW.campaign_id THEN
      RAISE EXCEPTION 'inv.campaign_bark_choice : le choix remplacé doit appartenir à la même campagne' USING ERRCODE = '23514';
    END IF;
    IF measured THEN
      RAISE EXCEPTION 'inv.campaign_bark_choice : des mesures existent ; le profil d''écorce de la campagne ne se change plus' USING ERRCODE = '23514';
    END IF;
  END IF;
  NEW.profile_code := p.code; NEW.profile_version := p.version; NEW.profile_kind := p.profile_kind; NEW.profile_content_hash := p.content_hash;
  NEW.broadleaf_bark := p.broadleaf_bark; NEW.conifer_bark := p.conifer_bark; NEW.species_exceptions := p.species_exceptions;
  NEW.protocol_version_id := (SELECT c.primary_protocol_version_id FROM inv.inventory_campaign c WHERE c.id = NEW.campaign_id);
  NEW.chosen_after_measurements := measured;
  NEW.decided_at := now();
  IF current_user = 'foret_app' THEN NEW.decided_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

-- 7. R-07 : protocole de mesure en vigueur d'une campagne de terrain (versions successives, justifiées) ------------------------
-- Lacunes d'un profil de mesure pour une acquisition de terrain (miroir de fieldProtocolGaps, @foret/caliper-inventory).
CREATE FUNCTION inv.field_profile_gaps(p_profile_id uuid) RETURNS text[]
  LANGUAGE plpgsql STABLE SET search_path = pg_catalog, pg_temp AS $$
DECLARE p record; out text[] := '{}';
BEGIN
  SELECT x.status, x.profile_origin, x.measured_quantity, x.nominal_height_status, x.protocol_version_id INTO p
    FROM ref.inventory_measurement_profile x WHERE x.id = p_profile_id;
  IF NOT FOUND THEN RETURN ARRAY['PROFILE_NOT_FOUND']; END IF;
  IF p.status <> 'ACTIVE' THEN out := out || 'PROFILE_NOT_ACTIVE'::text; END IF;
  IF p.profile_origin <> 'DOCUMENTED' THEN out := out || 'PROFILE_NOT_DOCUMENTED'::text; END IF;
  IF p.measured_quantity = 'UNKNOWN' THEN out := out || 'MEASURED_QUANTITY_UNKNOWN'::text; END IF;
  IF p.nominal_height_status <> 'DECLARED' THEN out := out || 'NOMINAL_HEIGHT_UNDECLARED'::text; END IF;
  IF NOT EXISTS (SELECT 1 FROM ref.measurement_profile_threshold t WHERE t.profile_id = p_profile_id AND t.threshold_quantity IN ('DIAMETER', 'CIRCUMFERENCE')
                  AND t.threshold_value IS NOT NULL AND t.threshold_unit IS NOT NULL) THEN
    out := out || 'NUMERIC_THRESHOLD_MISSING'::text;
  END IF;
  IF EXISTS (SELECT 1 FROM ref.measurement_profile_threshold t WHERE t.profile_id = p_profile_id AND t.operator = 'UNKNOWN') THEN out := out || 'THRESHOLD_OPERATOR_UNKNOWN'::text; END IF;
  IF NOT EXISTS (SELECT 1 FROM ref.inventory_protocol_version v WHERE v.id = p.protocol_version_id AND v.status = 'ACTIVE') THEN out := out || 'PROTOCOL_VERSION_NOT_ACTIVE'::text; END IF;
  RETURN out;
END $$;

CREATE TABLE inv.campaign_protocol_version (
  id                             uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id                uuid NOT NULL,
  property_id                    uuid NOT NULL,
  campaign_id                    uuid NOT NULL,
  sequence_no                    integer NOT NULL CHECK (sequence_no > 0),
  measurement_profile_id         uuid NOT NULL REFERENCES ref.inventory_measurement_profile(id),
  exception_rule_set_id          uuid REFERENCES ref.measurement_exception_rule_set(id),
  justification                  text,
  -- posés par la base
  protocol_version_id            uuid REFERENCES ref.inventory_protocol_version(id),
  profile_content_hash           char(64),
  exception_rule_set_content_hash char(64),
  decided_by                     uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  decided_at                     timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  UNIQUE (campaign_id, sequence_no)
);
COMMENT ON TABLE inv.campaign_protocol_version IS '5D-D2c lot C (R-07) : protocole de mesure en vigueur d''une campagne de TERRAIN (profil documenté ACTIVE complet : seuil numérique, unité, opérateur, hauteur nominale). Versions successives ; à partir de la deuxième, justification obligatoire. Les relevés restent rattachés à la version de protocole sous laquelle ils ont été faits ; aucune version n''est réécrite. Immuable.';

CREATE FUNCTION inv.check_campaign_protocol_version() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE kind text; gaps text[]; prof record; rs record; last integer;
BEGIN
  IF NEW.protocol_version_id IS NOT NULL OR NEW.profile_content_hash IS NOT NULL OR NEW.exception_rule_set_content_hash IS NOT NULL THEN
    RAISE EXCEPTION 'inv.campaign_protocol_version : protocole et empreintes sont posés par la base, jamais fournis' USING ERRCODE = '42501';
  END IF;
  SELECT a.acquisition_kind INTO kind FROM inv.campaign_acquisition a WHERE a.campaign_id = NEW.campaign_id AND a.property_id = NEW.property_id;
  IF kind IS DISTINCT FROM 'FIELD_ACQUISITION' THEN
    RAISE EXCEPTION 'inv.campaign_protocol_version : réservé aux campagnes déclarées « acquisition de terrain » (déclaration : %)', coalesce(kind, 'absente') USING ERRCODE = '23514';
  END IF;
  SELECT coalesce(max(v.sequence_no), 0) INTO last FROM inv.campaign_protocol_version v WHERE v.campaign_id = NEW.campaign_id;
  IF NEW.sequence_no <> last + 1 THEN
    RAISE EXCEPTION 'inv.campaign_protocol_version : version % attendue (reçue %)', last + 1, NEW.sequence_no USING ERRCODE = '23514';
  END IF;
  IF NEW.sequence_no > 1 AND length(btrim(coalesce(NEW.justification, ''))) = 0 THEN
    RAISE EXCEPTION 'inv.campaign_protocol_version : un changement de protocole ou de seuil exige une justification' USING ERRCODE = '23514';
  END IF;
  SELECT x.organization_id, x.protocol_version_id, x.content_hash INTO prof FROM ref.inventory_measurement_profile x WHERE x.id = NEW.measurement_profile_id;
  IF NOT FOUND OR (prof.organization_id IS NOT NULL AND prof.organization_id IS DISTINCT FROM NEW.organization_id) THEN
    RAISE EXCEPTION 'inv.campaign_protocol_version : profil de mesure inexistant ou non visible' USING ERRCODE = '23503';
  END IF;
  gaps := inv.field_profile_gaps(NEW.measurement_profile_id);
  IF cardinality(gaps) > 0 THEN
    RAISE EXCEPTION 'inv.campaign_protocol_version : protocole incomplet pour une acquisition de terrain (%)', array_to_string(gaps, ', ') USING ERRCODE = '23514';
  END IF;
  IF NEW.exception_rule_set_id IS NOT NULL THEN
    SELECT s.profile_id, s.status, s.content_hash INTO rs FROM ref.measurement_exception_rule_set s WHERE s.id = NEW.exception_rule_set_id;
    IF NOT FOUND OR rs.status <> 'ACTIVE' OR rs.profile_id IS DISTINCT FROM NEW.measurement_profile_id THEN
      RAISE EXCEPTION 'inv.campaign_protocol_version : exceptions de hauteur absentes, non ACTIVE ou d''un autre profil' USING ERRCODE = '23514';
    END IF;
    NEW.exception_rule_set_content_hash := rs.content_hash;
  END IF;
  NEW.protocol_version_id := prof.protocol_version_id;
  NEW.profile_content_hash := prof.content_hash;
  NEW.decided_at := now();
  IF current_user = 'foret_app' THEN NEW.decided_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

CREATE VIEW inv.campaign_protocol_version_current WITH (security_invoker = true) AS
  SELECT v.* FROM inv.campaign_protocol_version v
   WHERE v.sequence_no = (SELECT max(w.sequence_no) FROM inv.campaign_protocol_version w WHERE w.campaign_id = v.campaign_id);

-- 8. R-07 : garde des nouvelles acquisitions de terrain (révisions de placette) --------------------------------------------------
-- Ne concerne que les campagnes déclarées FIELD_ACQUISITION : archives et campagnes non déclarées inchangées (chaîne Combes).
CREATE FUNCTION inv.check_field_acquisition_plot_revision() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE kind text; cur record; prev record; gaps text[];
BEGIN
  SELECT a.acquisition_kind INTO kind FROM inv.campaign_acquisition a WHERE a.campaign_id = NEW.campaign_id AND a.property_id = NEW.property_id;
  IF kind IS DISTINCT FROM 'FIELD_ACQUISITION' THEN
    RETURN NEW;
  END IF;
  IF NEW.supersedes_revision_id IS NOT NULL THEN
    -- Correction documentaire d'un relevé : jamais une nouvelle acquisition ni un changement de protocole.
    SELECT r.protocol_version_id INTO prev FROM inv.plot_revision r WHERE r.id = NEW.supersedes_revision_id;
    IF NOT FOUND OR prev.protocol_version_id IS DISTINCT FROM NEW.protocol_version_id THEN
      RAISE EXCEPTION 'Acquisition de terrain : une correction conserve le protocole du relevé corrigé' USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
  END IF;
  SELECT v.* INTO cur FROM inv.campaign_protocol_version_current v WHERE v.campaign_id = NEW.campaign_id AND v.property_id = NEW.property_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Acquisition de terrain : aucun protocole de campagne (seuil explicite et protocole applicable obligatoires avant la première mesure)' USING ERRCODE = '23514';
  END IF;
  gaps := inv.field_profile_gaps(cur.measurement_profile_id);
  IF cardinality(gaps) > 0 THEN
    RAISE EXCEPTION 'Acquisition de terrain : protocole en vigueur incomplet (%) ; mesures bloquées jusqu''à clarification', array_to_string(gaps, ', ') USING ERRCODE = '23514';
  END IF;
  IF NEW.protocol_version_id IS DISTINCT FROM cur.protocol_version_id THEN
    RAISE EXCEPTION 'Acquisition de terrain : relevé sous un protocole différent du protocole en vigueur de la campagne (version %)', cur.sequence_no USING ERRCODE = '23514';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM inv.campaign_bark_choice_current c WHERE c.campaign_id = NEW.campaign_id AND c.property_id = NEW.property_id) THEN
    RAISE EXCEPTION 'Acquisition de terrain : profil d''écorce de campagne non choisi' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER plot_revision_y_field_acquisition BEFORE INSERT ON inv.plot_revision
  FOR EACH ROW EXECUTE FUNCTION inv.check_field_acquisition_plot_revision();

-- 9. D2C-D13 : décision d'arbre limite selon le protocole ---------------------------------------------------------------------
CREATE TABLE inv.tree_borderline_decision (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id     uuid NOT NULL,
  property_id         uuid NOT NULL,
  tree_measurement_id uuid NOT NULL REFERENCES inv.tree_measurement(id),
  borderline_status   text NOT NULL CHECK (borderline_status IN ('PROTOCOL_LIMIT_TREE', 'RELASCOPE_TANGENT', 'FIXED_RADIUS_BOUNDARY')),
  decision            text NOT NULL CHECK (decision IN ('RETAINED', 'EXCLUDED')),
  borderline_rule_id  uuid NOT NULL REFERENCES ref.measurement_profile_borderline_rule(id),
  justification       text NOT NULL CHECK (length(btrim(justification)) > 0),
  supersedes_id       uuid UNIQUE REFERENCES inv.tree_borderline_decision(id),
  decided_by          uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  decided_at          timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id)
);
COMMENT ON TABLE inv.tree_borderline_decision IS '5D-D2c lot C (D2C-D13) : décision du forestier (RETENU / EXCLU) pour un arbre limite, avec la règle d''arbre limite du protocole appliqué et la justification. Aucune décision automatique ; correction = nouvelle ligne. Les relevés ne sont jamais modifiés. Immuable.';

CREATE FUNCTION inv.check_tree_borderline_decision() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE t record; prev record;
BEGIN
  SELECT r.protocol_version_id INTO t FROM inv.tree_measurement x JOIN inv.plot_revision r ON r.id = x.plot_revision_id
   WHERE x.id = NEW.tree_measurement_id AND x.property_id = NEW.property_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'inv.tree_borderline_decision : arbre absent ou hors de la portée de la ligne' USING ERRCODE = '23503';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM ref.measurement_profile_borderline_rule b JOIN ref.inventory_measurement_profile p ON p.id = b.profile_id
                  WHERE b.id = NEW.borderline_rule_id AND p.protocol_version_id = t.protocol_version_id AND p.status <> 'DRAFT'
                    AND b.borderline_meaning = NEW.borderline_status) THEN
    RAISE EXCEPTION 'inv.tree_borderline_decision : la règle citée n''est pas une règle d''arbre limite de ce type dans le protocole du relevé' USING ERRCODE = '23514';
  END IF;
  IF NEW.supersedes_id IS NULL THEN
    IF EXISTS (SELECT 1 FROM inv.tree_borderline_decision d WHERE d.tree_measurement_id = NEW.tree_measurement_id
                AND NOT EXISTS (SELECT 1 FROM inv.tree_borderline_decision n WHERE n.supersedes_id = d.id)) THEN
      RAISE EXCEPTION 'inv.tree_borderline_decision : une décision est déjà en vigueur pour cet arbre ; la nouvelle doit la remplacer' USING ERRCODE = '23514';
    END IF;
  ELSE
    SELECT d.tree_measurement_id INTO prev FROM inv.tree_borderline_decision d WHERE d.id = NEW.supersedes_id AND d.property_id = NEW.property_id;
    IF NOT FOUND OR prev.tree_measurement_id IS DISTINCT FROM NEW.tree_measurement_id THEN
      RAISE EXCEPTION 'inv.tree_borderline_decision : la décision remplacée doit porter sur le même arbre' USING ERRCODE = '23514';
    END IF;
  END IF;
  NEW.decided_at := now();
  IF current_user = 'foret_app' THEN NEW.decided_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

-- 10. R-06 : désignation du volume de RÉFÉRENCE (seul chemin vers des volumes officiels) ----------------------------------------
-- Identifiant « cubage-input/d2c-lot-c.1 » (et non « cubage-input/2 ») : le test historique D2C-05c (0036) emploie
-- « cubage-input/2 » comme exemple de spécification inconnue ; il reste inchangé et doit continuer d'être refusé.
ALTER TABLE inv.volume_calculation_run DROP CONSTRAINT volume_run_spec;
ALTER TABLE inv.volume_calculation_run ADD CONSTRAINT volume_run_spec CHECK ((inputs_canonical::jsonb ->> 'spec') IN ('cubage-input/1', 'cubage-input/d2c-lot-c.1'));

CREATE TABLE inv.volume_reference_designation (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  campaign_id     uuid NOT NULL,
  run_id          uuid NOT NULL,
  reason          text NOT NULL CHECK (length(btrim(reason)) > 0),
  supersedes_id   uuid UNIQUE REFERENCES inv.volume_reference_designation(id),
  designated_by   uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  designated_at   timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (campaign_id, property_id) REFERENCES inv.inventory_campaign (id, property_id),
  FOREIGN KEY (run_id, campaign_id) REFERENCES inv.volume_calculation_run (id, campaign_id)
);
COMMENT ON TABLE inv.volume_reference_designation IS '5D-D2c lot C (R-06) : désignation explicite, par le gestionnaire, de l''exécution de cubage qui fournit les volumes de RÉFÉRENCE d''une campagne (PSG, totaux et volumes officiels à l''hectare, exports officiels). Admise seulement pour une exécution « cubage-input/d2c-lot-c.1 » non synthétique, sans volume saisi, dont toutes les méthodes sont ACTIVE, à droits d''usage, et VALIDÉES (qualification en vigueur, empreinte de contenu identique), avec le profil d''écorce en vigueur de la campagne. Une simulation expérimentale ne peut pas être désignée. Immuable.';

CREATE FUNCTION inv.check_volume_reference_designation() RETURNS trigger
  LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE run record; canon jsonb; bad integer; choice record; prev record;
BEGIN
  SELECT x.* INTO run FROM inv.volume_calculation_run x WHERE x.id = NEW.run_id AND x.campaign_id = NEW.campaign_id AND x.property_id = NEW.property_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'inv.volume_reference_designation : exécution absente ou hors de la portée de la ligne' USING ERRCODE = '23503';
  END IF;
  canon := run.inputs_canonical::jsonb;
  IF canon ->> 'spec' IS DISTINCT FROM 'cubage-input/d2c-lot-c.1' THEN
    RAISE EXCEPTION 'inv.volume_reference_designation : exécution % sans qualifications ni profil d''écorce (antérieure au lot C) : simulation seulement', canon ->> 'spec' USING ERRCODE = '23514';
  END IF;
  IF run.synthetic THEN
    RAISE EXCEPTION 'inv.volume_reference_designation : exécution avec méthode synthétique de test' USING ERRCODE = '23514';
  END IF;
  IF cardinality(run.manual_entry_ids) > 0 THEN
    RAISE EXCEPTION 'inv.volume_reference_designation : volumes saisis non qualifiés pour une référence' USING ERRCODE = '23514';
  END IF;
  IF cardinality(run.method_version_ids) = 0 THEN
    RAISE EXCEPTION 'inv.volume_reference_designation : aucune méthode citée' USING ERRCODE = '23514';
  END IF;
  SELECT count(*) INTO bad FROM unnest(run.method_version_ids) mv
   WHERE NOT EXISTS (
     SELECT 1 FROM ref.volume_method_version v JOIN ref.volume_method_qualification_current q ON q.method_version_id = v.id
      WHERE v.id = mv AND v.status = 'ACTIVE' AND v.rights_status IN ('INTERNAL_USE_GRANTED', 'REDISTRIBUTION_GRANTED', 'OPEN_LICENCE', 'OWN_DATA')
        AND q.scientific_level = 'VALIDE' AND q.method_content_hash = v.content_hash
        AND EXISTS (SELECT 1 FROM jsonb_array_elements(coalesce(canon -> 'qualifications', '[]')) e WHERE e ->> 'id' = q.id::text AND e ->> 'level' = 'VALIDE'));
  IF bad > 0 THEN
    RAISE EXCEPTION 'inv.volume_reference_designation : % méthode(s) non ACTIVE, sans droit d''usage ou non VALIDÉE (qualification en vigueur citée par l''exécution)', bad USING ERRCODE = '23514';
  END IF;
  SELECT c.id INTO choice FROM inv.campaign_bark_choice_current c WHERE c.campaign_id = NEW.campaign_id AND c.property_id = NEW.property_id;
  IF NOT FOUND OR (canon -> 'barkProfile' ->> 'choiceRef') IS DISTINCT FROM choice.id::text THEN
    RAISE EXCEPTION 'inv.volume_reference_designation : profil d''écorce de la campagne absent ou différent de celui de l''exécution' USING ERRCODE = '23514';
  END IF;
  IF NEW.supersedes_id IS NULL THEN
    IF EXISTS (SELECT 1 FROM inv.volume_reference_designation d WHERE d.campaign_id = NEW.campaign_id
                AND NOT EXISTS (SELECT 1 FROM inv.volume_reference_designation n WHERE n.supersedes_id = d.id)) THEN
      RAISE EXCEPTION 'inv.volume_reference_designation : une référence est déjà désignée ; la nouvelle doit la remplacer explicitement' USING ERRCODE = '23514';
    END IF;
  ELSE
    SELECT d.campaign_id INTO prev FROM inv.volume_reference_designation d WHERE d.id = NEW.supersedes_id AND d.property_id = NEW.property_id;
    IF NOT FOUND OR prev.campaign_id IS DISTINCT FROM NEW.campaign_id THEN
      RAISE EXCEPTION 'inv.volume_reference_designation : la désignation remplacée doit appartenir à la même campagne' USING ERRCODE = '23514';
    END IF;
  END IF;
  NEW.designated_at := now();
  IF current_user = 'foret_app' THEN NEW.designated_by := app.current_user_id(); END IF;
  RETURN NEW;
END $$;

-- Volumes officiels : seules les valeurs de l'exécution désignée en vigueur (contrat des futurs exports PSG).
CREATE VIEW inv.volume_reference_value WITH (security_invoker = true) AS
  SELECT d.id AS designation_id, v.*
    FROM inv.volume_reference_designation d
    JOIN inv.volume_calculated_value v ON v.run_id = d.run_id AND v.campaign_id = d.campaign_id
   WHERE NOT EXISTS (SELECT 1 FROM inv.volume_reference_designation n WHERE n.supersedes_id = d.id);

-- 11. RLS, privilèges, audit, gardes, immuabilité ---------------------------------------------------------------------------------
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['campaign_acquisition', 'campaign_bark_choice', 'campaign_protocol_version', 'tree_borderline_decision', 'volume_reference_designation'] LOOP
    CALL inv.setup_property_table(t);
    EXECUTE format('CREATE TRIGGER %1$s_a_write_scope BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.guard_volume_write_scope()', t);
    EXECUTE format('CREATE TRIGGER %1$s_b_check BEFORE INSERT ON inv.%1$I FOR EACH ROW EXECUTE FUNCTION inv.check_%1$s()', t);
    CALL inv.make_immutable(t);
    EXECUTE format('REVOKE UPDATE, DELETE ON inv.%I FROM foret_app', t);
  END LOOP;
END $$;
GRANT SELECT ON inv.campaign_bark_choice_current, inv.campaign_protocol_version_current, inv.volume_reference_value TO foret_app;
REVOKE ALL ON FUNCTION inv.field_profile_gaps(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION inv.field_profile_gaps(uuid) TO foret_app;
REVOKE ALL ON FUNCTION ref.forbid_mutation() FROM PUBLIC;

RESET ROLE;
