-- 0020 — 5D-D1b. Versions d'unités de gestion (états datés, corrections), successions, visite terrain
-- commune (identité + révisions immuables), extension des rattachements incertains (inv.assignment_*),
-- contrôle des pièces jointes des nouveaux objets (D1-17), lectures temporelles.
-- Schéma validé : docs/step-5/5D_D1_SCHEMA_PROPOSE.md (D1a R2). Partie non spatiale ; 0020s ajoute les géométries.
--
-- Aucune donnée métier n'est créée : aucune version, succession, visite ni rattachement. Seul effet sur l'existant :
-- inv.assignment_group.purpose = 'observed_location' par DEFAULT (backfill technique déterministe).
--
-- Règles de lecture :
--   * valid_from NULL = DÉBUT NON ÉTABLI (jamais « depuis toujours ») : validity est alors NULL et la version
--     n'est jamais retenue par une lecture à date ;
--   * version_no = état métier ; record_no = numéro de correction de cet état (1, 2, 3…) ;
--   * valid_to_recorded_at = instant où la base a connu valid_to (posé par la base, jamais par le client).
--
-- Privilèges : foret_app reçoit SELECT et INSERT seulement sur les six nouvelles tables (patron corpus) ; les
-- écritures tardives (clôture, remplacement) passent par des fonctions et triggers SECURITY DEFINER contrôlés.
-- Les triggers de garde refusent toute autre modification, y compris par le propriétaire (défense en profondeur).

SET ROLE foret_owner;

-- Fonctions communes d'immuabilité propres à core (D1-12) ----------------------------------------------------------
CREATE FUNCTION core.forbid_mutation() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  RAISE EXCEPTION 'core.% : donnée immuable (correction = nouvelle révision ou nouvel enregistrement)', TG_TABLE_NAME USING ERRCODE = '42501';
END $$;

-- Horodatage d'écriture : imposé pour l'application ; auteur et date de décision humaine imposés.
-- Le propriétaire (reconstruction historique, tests) peut fournir recorded_at, jamais dans le futur.
CREATE FUNCTION core.stamp_recorded() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE j jsonb := to_jsonb(NEW);
BEGIN
  IF current_user = 'foret_app' THEN
    NEW := jsonb_populate_record(NEW, jsonb_build_object('recorded_at', now(), 'recorded_by', app.current_user_id()));
    IF j ? 'basis' AND j ->> 'basis' = 'human_decision' THEN
      NEW := jsonb_populate_record(NEW, jsonb_build_object('decided_by', app.current_user_id(), 'decided_at', now()));
    END IF;
  ELSIF (to_jsonb(NEW) ->> 'recorded_at')::timestamptz > now() THEN
    RAISE EXCEPTION 'core.% : recorded_at dans le futur refusé', TG_TABLE_NAME USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;

-- Versions d'unités de gestion ------------------------------------------------------------------------------------
CREATE TABLE core.management_unit_version (
  id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id       uuid NOT NULL,
  property_id           uuid NOT NULL,
  management_unit_id    uuid NOT NULL,
  forest_parcel_id      uuid NOT NULL,
  version_no            integer NOT NULL CHECK (version_no > 0),
  record_no             integer NOT NULL CHECK (record_no > 0),
  valid_from            date,
  valid_to              date,
  validity              daterange GENERATED ALWAYS AS
                          (CASE WHEN valid_from IS NULL THEN NULL ELSE daterange(valid_from, valid_to, '[)') END) STORED,
  valid_to_recorded_at  timestamptz,
  code                  text NOT NULL CHECK (length(btrim(code)) > 0),
  label                 text,
  area_declared_ha      numeric(12, 4) CHECK (area_declared_ha >= 0),
  basis                 text NOT NULL CHECK (basis IN ('document', 'human_decision', 'technical_import')),
  justification         text,
  decided_by            uuid REFERENCES core.app_user(id),
  decided_at            timestamptz,
  recorded_at           timestamptz NOT NULL DEFAULT now(),
  recorded_by           uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_version_id uuid UNIQUE,
  supersedes_record_no  integer,
  supersede_reason      text,
  superseded_at         timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (management_unit_id, property_id) REFERENCES core.management_unit (id, property_id),
  FOREIGN KEY (forest_parcel_id, property_id) REFERENCES core.forest_parcel (id, property_id),
  UNIQUE (id, property_id),
  UNIQUE (id, management_unit_id, property_id, version_no, record_no),
  UNIQUE (management_unit_id, version_no, record_no),
  -- Une correction vise un enregistrement de la même UG, de la même propriété et du même état métier.
  CONSTRAINT management_unit_version_supersedes_fk
    FOREIGN KEY (supersedes_version_id, management_unit_id, property_id, version_no, supersedes_record_no) REFERENCES core.management_unit_version (id, management_unit_id, property_id, version_no, record_no),
  CONSTRAINT management_unit_version_dates CHECK (valid_from IS NULL OR valid_to IS NULL OR valid_to > valid_from),
  CONSTRAINT management_unit_version_valid_to_known CHECK ((valid_to IS NULL) = (valid_to_recorded_at IS NULL)),
  CONSTRAINT management_unit_version_valid_to_after_record CHECK (valid_to_recorded_at IS NULL OR valid_to_recorded_at >= recorded_at),
  CONSTRAINT management_unit_version_decision CHECK ((basis = 'human_decision') = (decided_by IS NOT NULL AND decided_at IS NOT NULL)),
  CONSTRAINT management_unit_version_justification CHECK (basis <> 'human_decision' OR coalesce(length(btrim(justification)), 0) > 0),
  CONSTRAINT management_unit_version_supersedes_pair CHECK ((supersedes_version_id IS NULL) = (supersedes_record_no IS NULL)),
  CONSTRAINT management_unit_version_first_record CHECK ((supersedes_version_id IS NULL) = (record_no = 1)),
  CONSTRAINT management_unit_version_record_chain CHECK (supersedes_record_no IS NULL OR record_no = supersedes_record_no + 1),
  CONSTRAINT management_unit_version_not_self CHECK (supersedes_version_id IS NULL OR supersedes_version_id <> id),
  CONSTRAINT management_unit_version_supersede_reason CHECK (supersedes_version_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0),
  CONSTRAINT management_unit_version_superseded_after_record CHECK (superseded_at IS NULL OR superseded_at >= recorded_at),
  -- Deux versions actives évaluables d'une même UG ne se chevauchent pas (vérifié en fin de transaction :
  -- une correction insère le nouvel enregistrement avant que l'ancien soit clos).
  CONSTRAINT management_unit_version_no_overlap EXCLUDE USING gist (management_unit_id WITH =, validity WITH &&)
    WHERE (superseded_at IS NULL AND validity IS NOT NULL) DEFERRABLE INITIALLY DEFERRED
);
-- Nouvel état : version_no inédit pour l'UG.
CREATE UNIQUE INDEX management_unit_version_new_state ON core.management_unit_version (management_unit_id, version_no) WHERE record_no = 1;
CREATE INDEX management_unit_version_mu_idx ON core.management_unit_version (management_unit_id);
CREATE INDEX management_unit_version_property_idx ON core.management_unit_version (property_id);
CREATE INDEX management_unit_version_forest_parcel_idx ON core.management_unit_version (forest_parcel_id);

-- Insertion : valid_to_recorded_at n'est jamais fourni par le client ; il vaut recorded_at si la fin est connue.
-- Correction : l'enregistrement corrigé, actif, est clos (superseded_at = recorded_at de la correction) AVANT
-- l'insertion de la correction, dans la même instruction : l'EXCLUDE ne voit jamais deux enregistrements actifs,
-- que les contraintes soient différées (fin de transaction) ou immédiates. Si l'insertion échoue ensuite (FK
-- composite, CHECK, UNIQUE), l'instruction entière est annulée et la clôture avec elle.
-- SECURITY DEFINER : seule cette fonction de trigger (non appelable directement) pose superseded_at.
CREATE FUNCTION core.before_mu_version() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE old core.management_unit_version%ROWTYPE; prev_reason text := current_setting('app.change_reason', true);
BEGIN
  IF NEW.valid_to_recorded_at IS NOT NULL THEN
    RAISE EXCEPTION 'core.management_unit_version : valid_to_recorded_at est posé par la base, jamais fourni' USING ERRCODE = '42501';
  END IF;
  IF NEW.superseded_at IS NOT NULL THEN
    RAISE EXCEPTION 'core.management_unit_version : superseded_at est posé par la base, jamais fourni' USING ERRCODE = '42501';
  END IF;
  NEW.valid_to_recorded_at := CASE WHEN NEW.valid_to IS NOT NULL THEN NEW.recorded_at END;
  -- Sans motif, rien n'est clos : le CHECK management_unit_version_supersede_reason refuse la ligne.
  IF NEW.supersedes_version_id IS NOT NULL AND coalesce(length(btrim(NEW.supersede_reason)), 0) > 0 THEN
    SELECT * INTO old FROM core.management_unit_version WHERE id = NEW.supersedes_version_id FOR UPDATE;
    IF FOUND THEN
      IF old.superseded_at IS NOT NULL THEN
        RAISE EXCEPTION 'core.management_unit_version : l''enregistrement % est déjà remplacé', old.id USING ERRCODE = '23514';
      END IF;
      IF NEW.recorded_at < old.recorded_at THEN
        RAISE EXCEPTION 'core.management_unit_version : correction enregistrée avant l''enregistrement corrigé' USING ERRCODE = '23514';
      END IF;
      PERFORM set_config('app.change_reason', 'Remplacé par ' || NEW.id || ' : ' || NEW.supersede_reason, true);
      PERFORM set_config('core.mu_supersede_id', old.id::text, true);
      UPDATE core.management_unit_version SET superseded_at = NEW.recorded_at WHERE id = old.id;
      PERFORM set_config('core.mu_supersede_id', '', true);
      PERFORM set_config('app.change_reason', coalesce(prev_reason, ''), true);
    END IF;
    -- Enregistrement absent : la FK composite refuse la ligne.
  END IF;
  RETURN NEW;
END $$;
-- Ordre alphabétique des triggers BEFORE : « a_stamp » (horodatage) puis « b_before » (fin connue, remplacement).
CREATE TRIGGER management_unit_version_a_stamp BEFORE INSERT ON core.management_unit_version FOR EACH ROW EXECUTE FUNCTION core.stamp_recorded();
CREATE TRIGGER management_unit_version_b_before BEFORE INSERT ON core.management_unit_version FOR EACH ROW EXECUTE FUNCTION core.before_mu_version();

-- Garde : seules la clôture (fonction dédiée) et la pose de superseded_at (correction) sont permises, une fois.
CREATE FUNCTION core.guard_mu_version() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE volatile_keys text[] := ARRAY['validity', 'area_sig_ha'];
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'core.management_unit_version : suppression interdite' USING ERRCODE = '42501';
  END IF;
  -- Clôture : valid_to NULL → date, valid_to_recorded_at = now(), sur un enregistrement actif.
  IF coalesce(current_setting('core.mu_closure_id', true), '') = OLD.id::text
     AND OLD.valid_to IS NULL AND OLD.valid_to_recorded_at IS NULL AND OLD.superseded_at IS NULL
     AND NEW.valid_to IS NOT NULL AND NEW.valid_to_recorded_at = now()
     AND (to_jsonb(OLD) - volatile_keys - 'valid_to' - 'valid_to_recorded_at') = (to_jsonb(NEW) - volatile_keys - 'valid_to' - 'valid_to_recorded_at') THEN
    RETURN NEW;
  END IF;
  -- Remplacement : superseded_at NULL → valeur, posé uniquement par core.before_mu_version lors de l'insertion
  -- de la correction (même instruction : sans successeur inséré, tout est annulé).
  IF coalesce(current_setting('core.mu_supersede_id', true), '') = OLD.id::text
     AND OLD.superseded_at IS NULL AND NEW.superseded_at IS NOT NULL
     AND (to_jsonb(OLD) - volatile_keys - 'superseded_at') = (to_jsonb(NEW) - volatile_keys - 'superseded_at') THEN
    RETURN NEW;
  END IF;
  RAISE EXCEPTION 'core.management_unit_version : donnée immuable (seules une clôture par core.close_mu_version et le remplacement par correction sont permis)' USING ERRCODE = '42501';
END $$;
CREATE TRIGGER management_unit_version_guard BEFORE UPDATE OR DELETE ON core.management_unit_version FOR EACH ROW EXECUTE FUNCTION core.guard_mu_version();

-- Clôture : une seule, datée par la base, motivée (app.change_reason), par un utilisateur ayant l'écriture.
CREATE FUNCTION core.close_mu_version(p_version_id uuid, p_valid_to date, p_reason text) RETURNS void
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE v core.management_unit_version%ROWTYPE; prev_reason text := current_setting('app.change_reason', true);
BEGIN
  SELECT * INTO v FROM core.management_unit_version WHERE id = p_version_id FOR UPDATE;
  IF NOT FOUND OR v.organization_id IS DISTINCT FROM app.current_org_id() OR NOT app.can_access_property(v.property_id, 'write') THEN
    RAISE EXCEPTION 'Clôture : version % absente ou hors portée', p_version_id USING ERRCODE = '42501';
  END IF;
  IF coalesce(length(btrim(p_reason)), 0) = 0 THEN RAISE EXCEPTION 'Clôture : motif obligatoire' USING ERRCODE = '23514'; END IF;
  IF p_valid_to IS NULL THEN RAISE EXCEPTION 'Clôture : date de fin obligatoire' USING ERRCODE = '23514'; END IF;
  IF v.superseded_at IS NOT NULL THEN RAISE EXCEPTION 'Clôture : enregistrement remplacé (clore l''enregistrement actif)' USING ERRCODE = '23514'; END IF;
  IF v.valid_to IS NOT NULL THEN RAISE EXCEPTION 'Clôture : version déjà close (une seule clôture)' USING ERRCODE = '23514'; END IF;
  IF v.valid_from IS NOT NULL AND p_valid_to <= v.valid_from THEN RAISE EXCEPTION 'Clôture : fin avant ou égale au début' USING ERRCODE = '23514'; END IF;
  PERFORM set_config('app.change_reason', 'Clôture (fin ' || p_valid_to || ') : ' || p_reason, true);
  PERFORM set_config('core.mu_closure_id', v.id::text, true);
  UPDATE core.management_unit_version SET valid_to = p_valid_to, valid_to_recorded_at = now() WHERE id = v.id;
  PERFORM set_config('core.mu_closure_id', '', true);
  PERFORM set_config('app.change_reason', coalesce(prev_reason, ''), true);
END $$;
REVOKE ALL ON FUNCTION core.close_mu_version(uuid, date, text) FROM PUBLIC;

-- Successions -----------------------------------------------------------------------------------------------------
CREATE TABLE core.management_unit_succession (
  id                       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id          uuid NOT NULL,
  property_id              uuid NOT NULL,
  kind                     text NOT NULL CHECK (kind IN ('subdivision', 'merge', 'rectification', 'recomposition')),
  effective_on             date,
  justification            text NOT NULL CHECK (length(btrim(justification)) > 0),
  basis                    text NOT NULL CHECK (basis IN ('document', 'human_decision')),
  decided_by               uuid REFERENCES core.app_user(id),
  decided_at               timestamptz,
  recorded_at              timestamptz NOT NULL DEFAULT now(),
  recorded_by              uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  supersedes_succession_id uuid UNIQUE,
  supersede_reason         text,
  superseded_at            timestamptz,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  UNIQUE (id, property_id),
  CONSTRAINT management_unit_succession_supersedes_fk FOREIGN KEY (supersedes_succession_id, property_id) REFERENCES core.management_unit_succession (id, property_id),
  CONSTRAINT management_unit_succession_not_self CHECK (supersedes_succession_id IS NULL OR supersedes_succession_id <> id),
  CONSTRAINT management_unit_succession_supersede_reason CHECK (supersedes_succession_id IS NULL OR coalesce(length(btrim(supersede_reason)), 0) > 0),
  CONSTRAINT management_unit_succession_decision CHECK ((basis = 'human_decision') = (decided_by IS NOT NULL AND decided_at IS NOT NULL)),
  CONSTRAINT management_unit_succession_superseded_after_record CHECK (superseded_at IS NULL OR superseded_at >= recorded_at)
);
CREATE INDEX management_unit_succession_property_idx ON core.management_unit_succession (property_id);

CREATE TABLE core.management_unit_succession_link (
  id                         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id            uuid NOT NULL,
  property_id                uuid NOT NULL,
  succession_id              uuid NOT NULL,
  management_unit_version_id uuid NOT NULL,
  role                       text NOT NULL CHECK (role IN ('source', 'target')),
  created_at                 timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (succession_id, property_id) REFERENCES core.management_unit_succession (id, property_id),
  FOREIGN KEY (management_unit_version_id, property_id) REFERENCES core.management_unit_version (id, property_id),
  UNIQUE (succession_id, management_unit_version_id)
);
CREATE INDEX management_unit_succession_link_version_idx ON core.management_unit_succession_link (management_unit_version_id);

CREATE TABLE core.management_unit_succession_reason (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  succession_id   uuid NOT NULL,
  reason_code     text CHECK (reason_code ~ '^[a-z][a-z0-9_]*$'),
  reason_text     text CHECK (length(btrim(reason_text)) > 0),
  created_at      timestamptz NOT NULL DEFAULT now(),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (succession_id, property_id) REFERENCES core.management_unit_succession (id, property_id),
  CONSTRAINT management_unit_succession_reason_present CHECK (num_nonnulls(reason_code, reason_text) >= 1)
);
CREATE INDEX management_unit_succession_reason_succession_idx ON core.management_unit_succession_reason (succession_id);

CREATE FUNCTION core.before_mu_succession() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF NEW.superseded_at IS NOT NULL THEN
    RAISE EXCEPTION 'core.management_unit_succession : superseded_at est posé par la base, jamais fourni' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER management_unit_succession_a_stamp BEFORE INSERT ON core.management_unit_succession FOR EACH ROW EXECUTE FUNCTION core.stamp_recorded();
CREATE TRIGGER management_unit_succession_b_before BEFORE INSERT ON core.management_unit_succession FOR EACH ROW EXECUTE FUNCTION core.before_mu_succession();

CREATE FUNCTION core.after_mu_succession() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE old core.management_unit_succession%ROWTYPE; prev_reason text := current_setting('app.change_reason', true);
BEGIN
  IF NEW.supersedes_succession_id IS NULL THEN RETURN NULL; END IF;
  SELECT * INTO old FROM core.management_unit_succession WHERE id = NEW.supersedes_succession_id FOR UPDATE;
  IF NOT FOUND OR old.superseded_at IS NOT NULL THEN
    RAISE EXCEPTION 'core.management_unit_succession : la succession % n''est pas active (déjà remplacée)', NEW.supersedes_succession_id USING ERRCODE = '23514';
  END IF;
  IF NEW.recorded_at < old.recorded_at THEN
    RAISE EXCEPTION 'core.management_unit_succession : correction enregistrée avant la succession corrigée' USING ERRCODE = '23514';
  END IF;
  PERFORM set_config('app.change_reason', 'Remplacée par ' || NEW.id || ' : ' || NEW.supersede_reason, true);
  PERFORM set_config('core.succession_supersede_id', old.id::text, true);
  UPDATE core.management_unit_succession SET superseded_at = NEW.recorded_at WHERE id = old.id;
  PERFORM set_config('core.succession_supersede_id', '', true);
  PERFORM set_config('app.change_reason', coalesce(prev_reason, ''), true);
  RETURN NULL;
END $$;
CREATE TRIGGER management_unit_succession_after AFTER INSERT ON core.management_unit_succession FOR EACH ROW EXECUTE FUNCTION core.after_mu_succession();

CREATE FUNCTION core.guard_mu_succession() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN
    RAISE EXCEPTION 'core.management_unit_succession : suppression interdite' USING ERRCODE = '42501';
  END IF;
  IF coalesce(current_setting('core.succession_supersede_id', true), '') = OLD.id::text
     AND OLD.superseded_at IS NULL AND NEW.superseded_at IS NOT NULL
     AND EXISTS (SELECT 1 FROM core.management_unit_succession s WHERE s.supersedes_succession_id = OLD.id)
     AND (to_jsonb(OLD) - 'superseded_at') = (to_jsonb(NEW) - 'superseded_at') THEN
    RETURN NEW;
  END IF;
  RAISE EXCEPTION 'core.management_unit_succession : donnée immuable (seul le remplacement par correction est permis)' USING ERRCODE = '42501';
END $$;
CREATE TRIGGER management_unit_succession_guard BEFORE UPDATE OR DELETE ON core.management_unit_succession FOR EACH ROW EXECUTE FUNCTION core.guard_mu_succession();

-- Lien : seulement vers une succession active et un enregistrement de version actif.
CREATE FUNCTION core.before_mu_succession_link() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF EXISTS (SELECT 1 FROM core.management_unit_succession s WHERE s.id = NEW.succession_id AND s.superseded_at IS NOT NULL) THEN
    RAISE EXCEPTION 'Lien de succession : la succession % est remplacée' , NEW.succession_id USING ERRCODE = '23514';
  END IF;
  IF EXISTS (SELECT 1 FROM core.management_unit_version v WHERE v.id = NEW.management_unit_version_id AND v.superseded_at IS NOT NULL) THEN
    RAISE EXCEPTION 'Lien de succession : l''enregistrement de version % est remplacé', NEW.management_unit_version_id USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER management_unit_succession_link_before BEFORE INSERT ON core.management_unit_succession_link FOR EACH ROW EXECUTE FUNCTION core.before_mu_succession_link();

-- Cardinalités par type (fin de transaction) ; un même état ne peut pas être à la fois source et cible.
CREATE FUNCTION core.check_mu_succession_cardinality() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE sid uuid := (to_jsonb(NEW) ->> CASE WHEN TG_TABLE_NAME = 'management_unit_succession' THEN 'id' ELSE 'succession_id' END)::uuid;
        k text; ns integer; nt integer; both_roles integer;
BEGIN
  SELECT kind INTO k FROM core.management_unit_succession WHERE id = sid;
  SELECT count(*) FILTER (WHERE role = 'source'), count(*) FILTER (WHERE role = 'target') INTO ns, nt
    FROM core.management_unit_succession_link WHERE succession_id = sid;
  IF (k = 'subdivision' AND NOT (ns = 1 AND nt >= 2))
     OR (k = 'merge' AND NOT (ns >= 2 AND nt = 1))
     OR (k = 'rectification' AND NOT (ns = 1 AND nt = 1))
     OR (k = 'recomposition' AND NOT (ns >= 2 AND nt >= 2)) THEN
    RAISE EXCEPTION 'Succession % (%) : % source(s), % cible(s) (subdivision 1 → ≥ 2, merge ≥ 2 → 1, rectification 1 → 1, recomposition ≥ 2 → ≥ 2)', sid, k, ns, nt USING ERRCODE = '23514';
  END IF;
  SELECT count(*) INTO both_roles FROM (
    SELECT v.management_unit_id, v.version_no
      FROM core.management_unit_succession_link l JOIN core.management_unit_version v ON v.id = l.management_unit_version_id
     WHERE l.succession_id = sid
     GROUP BY v.management_unit_id, v.version_no HAVING count(DISTINCT l.role) > 1 OR count(*) > 1) t;
  IF both_roles > 0 THEN
    RAISE EXCEPTION 'Succession % : un même état de version est cité deux fois (source = cible ou doublon)', sid USING ERRCODE = '23514';
  END IF;
  RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER management_unit_succession_cardinality AFTER INSERT ON core.management_unit_succession
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION core.check_mu_succession_cardinality();
CREATE CONSTRAINT TRIGGER management_unit_succession_link_cardinality AFTER INSERT ON core.management_unit_succession_link
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION core.check_mu_succession_cardinality();

-- Unicité par état (management_unit_id, version_no) : au plus une succession active comme source et une comme
-- cible. Les enregistrements de l'état sont verrouillés avant le décompte : deux transactions concurrentes qui
-- visent le même état sont sérialisées (la seconde voit la première validée).
CREATE FUNCTION core.check_mu_succession_state() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE st record; n integer;
BEGIN
  FOR st IN
    SELECT DISTINCT v.management_unit_id, v.version_no, l.role
      FROM core.management_unit_succession_link l JOIN core.management_unit_version v ON v.id = l.management_unit_version_id
     WHERE (TG_TABLE_NAME = 'management_unit_succession_link' AND l.id = (to_jsonb(NEW) ->> 'id')::uuid)
        OR (TG_TABLE_NAME = 'management_unit_succession' AND l.succession_id = (to_jsonb(NEW) ->> 'id')::uuid)
     ORDER BY 1, 2, 3
  LOOP
    PERFORM 1 FROM core.management_unit_version
      WHERE management_unit_id = st.management_unit_id AND version_no = st.version_no ORDER BY id FOR UPDATE;
    SELECT count(DISTINCT s.id) INTO n
      FROM core.management_unit_succession_link l
      JOIN core.management_unit_succession s ON s.id = l.succession_id
      JOIN core.management_unit_version v ON v.id = l.management_unit_version_id
     WHERE v.management_unit_id = st.management_unit_id AND v.version_no = st.version_no
       AND l.role = st.role AND s.superseded_at IS NULL;
    IF n > 1 THEN
      RAISE EXCEPTION 'État de version (UG %, version %) : % successions actives comme % (au plus une)', st.management_unit_id, st.version_no, n, st.role USING ERRCODE = '23514';
    END IF;
  END LOOP;
  RETURN NULL;
END $$;
CREATE CONSTRAINT TRIGGER management_unit_succession_link_state AFTER INSERT ON core.management_unit_succession_link
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION core.check_mu_succession_state();
CREATE CONSTRAINT TRIGGER management_unit_succession_state AFTER UPDATE OF superseded_at ON core.management_unit_succession
  DEFERRABLE INITIALLY DEFERRED FOR EACH ROW EXECUTE FUNCTION core.check_mu_succession_state();

CREATE TRIGGER management_unit_succession_link_immutable BEFORE UPDATE OR DELETE ON core.management_unit_succession_link FOR EACH ROW EXECUTE FUNCTION core.forbid_mutation();
CREATE TRIGGER management_unit_succession_reason_immutable BEFORE UPDATE OR DELETE ON core.management_unit_succession_reason FOR EACH ROW EXECUTE FUNCTION core.forbid_mutation();

-- Visite terrain commune : identité stable + révisions immuables (modèle B) ------------------------------------------
CREATE TABLE core.field_visit (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL,
  property_id     uuid NOT NULL,
  created_at      timestamptz NOT NULL DEFAULT now(),
  created_by      uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  UNIQUE (id, property_id)
);
CREATE INDEX field_visit_property_idx ON core.field_visit (property_id);

CREATE FUNCTION core.stamp_field_visit() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF current_user = 'foret_app' THEN
    NEW.created_at := now();
    NEW.created_by := app.current_user_id();
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER field_visit_stamp BEFORE INSERT ON core.field_visit FOR EACH ROW EXECUTE FUNCTION core.stamp_field_visit();
CREATE TRIGGER field_visit_immutable BEFORE UPDATE OR DELETE ON core.field_visit FOR EACH ROW EXECUTE FUNCTION core.forbid_mutation();

CREATE TABLE core.field_visit_revision (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id        uuid NOT NULL,
  property_id            uuid NOT NULL,
  visit_id               uuid NOT NULL,
  revision_no            integer NOT NULL CHECK (revision_no > 0),
  supersedes_revision_id uuid UNIQUE,
  supersedes_revision_no integer,
  revision_reason        text,
  observed_on            date,
  observed_time          time,
  date_as_written        text,
  observer_user_id       uuid REFERENCES core.app_user(id),
  observer_as_written    text,
  visit_ref_as_written   text,
  form_as_written        text,
  place_as_written       text,
  coordinates_as_written text,
  position_status        text NOT NULL DEFAULT 'unknown' CHECK (position_status IN ('unknown', 'measured', 'digitized')),
  position_source        text,
  position_method        text,
  note                   text,
  capture_channel        text CHECK (capture_channel IN ('office_entry', 'import', 'mobile_device')),
  device_ref             text,
  recorded_at            timestamptz NOT NULL DEFAULT now(),
  recorded_by            uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  FOREIGN KEY (visit_id, property_id) REFERENCES core.field_visit (id, property_id),
  UNIQUE (id, property_id),
  UNIQUE (id, visit_id),
  UNIQUE (id, visit_id, revision_no),
  UNIQUE (visit_id, revision_no),
  -- Une révision ne remplace qu'une révision de la même visite, de numéro immédiatement inférieur.
  CONSTRAINT field_visit_revision_supersedes_fk FOREIGN KEY (supersedes_revision_id, visit_id, supersedes_revision_no) REFERENCES core.field_visit_revision (id, visit_id, revision_no),
  CONSTRAINT field_visit_revision_supersedes_pair CHECK ((supersedes_revision_id IS NULL) = (supersedes_revision_no IS NULL)),
  CONSTRAINT field_visit_revision_first CHECK ((supersedes_revision_id IS NULL) = (revision_no = 1)),
  CONSTRAINT field_visit_revision_chain CHECK (supersedes_revision_no IS NULL OR revision_no = supersedes_revision_no + 1),
  CONSTRAINT field_visit_revision_not_self CHECK (supersedes_revision_id IS NULL OR supersedes_revision_id <> id),
  CONSTRAINT field_visit_revision_reason CHECK (supersedes_revision_id IS NULL OR coalesce(length(btrim(revision_reason)), 0) > 0),
  CONSTRAINT field_visit_revision_position_described CHECK ((position_status = 'unknown') = (position_source IS NULL AND position_method IS NULL)),
  -- Sans PostGIS, aucune position ne peut être enregistrée ; 0020s remplace cette contrainte.
  CONSTRAINT field_visit_revision_position_needs_geometry CHECK (position_status = 'unknown')
);
CREATE INDEX field_visit_revision_visit_idx ON core.field_visit_revision (visit_id);
CREATE INDEX field_visit_revision_observed_idx ON core.field_visit_revision (property_id, observed_on);

-- Observateur désigné : membre de l'organisation de la visite.
CREATE FUNCTION core.before_field_visit_revision() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF NEW.observer_user_id IS NOT NULL AND NOT EXISTS (
       SELECT 1 FROM core.membership m WHERE m.user_id = NEW.observer_user_id AND m.organization_id = NEW.organization_id) THEN
    RAISE EXCEPTION 'Révision de visite : observateur hors de l''organisation' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER field_visit_revision_a_stamp BEFORE INSERT ON core.field_visit_revision FOR EACH ROW EXECUTE FUNCTION core.stamp_recorded();
CREATE TRIGGER field_visit_revision_b_before BEFORE INSERT ON core.field_visit_revision FOR EACH ROW EXECUTE FUNCTION core.before_field_visit_revision();
CREATE TRIGGER field_visit_revision_immutable BEFORE UPDATE OR DELETE ON core.field_visit_revision FOR EACH ROW EXECUTE FUNCTION core.forbid_mutation();

-- RLS, privilèges, audit des six nouvelles tables ------------------------------------------------------------------
DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['management_unit_version', 'management_unit_succession', 'management_unit_succession_link',
                           'management_unit_succession_reason', 'field_visit', 'field_visit_revision'] LOOP
    EXECUTE format('ALTER TABLE core.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE core.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY tenant_read ON core.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id))', t);
    EXECUTE format('CREATE POLICY tenant_insert ON core.%I FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
    EXECUTE format('CREATE POLICY tenant_update ON core.%I FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write'')) WITH CHECK (organization_id = app.current_org_id() AND app.can_access_property(property_id, ''write''))', t);
    EXECUTE format('CREATE POLICY tenant_delete ON core.%I FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage())', t);
    EXECUTE format('CREATE POLICY owner_all ON core.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', t);
    -- Ajout seul pour l'application : clôture et remplacement passent par des fonctions contrôlées.
    EXECUTE format('GRANT SELECT, INSERT ON core.%I TO foret_app', t);
    EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON core.%1$I FOR EACH ROW EXECUTE FUNCTION audit.capture()', t);
  END LOOP;
END $$;

-- Rattachements incertains : extension additive de inv.assignment_group / assignment_target --------------------------
ALTER TABLE inv.assignment_group
  ADD COLUMN field_visit_id uuid,
  ADD COLUMN field_visit_revision_id uuid,
  ADD COLUMN purpose text NOT NULL DEFAULT 'observed_location';
ALTER TABLE inv.assignment_group
  ADD CONSTRAINT assignment_group_purpose_check CHECK (purpose IN ('observed_location', 'analytic_projection')),
  ADD CONSTRAINT assignment_group_field_visit_fk FOREIGN KEY (field_visit_id, property_id) REFERENCES core.field_visit (id, property_id),
  ADD CONSTRAINT assignment_group_field_visit_revision_fk FOREIGN KEY (field_visit_revision_id, field_visit_id) REFERENCES core.field_visit_revision (id, visit_id),
  ADD CONSTRAINT assignment_group_revision_needs_visit CHECK (field_visit_revision_id IS NULL OR field_visit_id IS NOT NULL);
-- Sujet : exactement une placette, une strate ou une visite (même nom de contrainte qu'en 0011).
ALTER TABLE inv.assignment_group DROP CONSTRAINT assignment_group_check;
ALTER TABLE inv.assignment_group ADD CONSTRAINT assignment_group_check CHECK (num_nonnulls(plot_id, stratum_id, field_visit_id) = 1);
ALTER TABLE inv.assignment_group DROP CONSTRAINT assignment_group_level_check;
ALTER TABLE inv.assignment_group ADD CONSTRAINT assignment_group_level_check
  CHECK (level IN ('cadastral_parcel', 'forest_parcel', 'management_unit', 'declared_stand', 'management_unit_version'));

-- Unicité du confirmé : un index partiel par type de sujet (plus de COALESCE qui confond les types).
DROP INDEX inv.assignment_group_one_confirmed;
CREATE UNIQUE INDEX assignment_group_one_confirmed_plot ON inv.assignment_group (plot_id, level, purpose)
  WHERE status = 'confirmed' AND superseded_at IS NULL AND plot_id IS NOT NULL;
CREATE UNIQUE INDEX assignment_group_one_confirmed_stratum ON inv.assignment_group (stratum_id, level, purpose)
  WHERE status = 'confirmed' AND superseded_at IS NULL AND stratum_id IS NOT NULL;
CREATE UNIQUE INDEX assignment_group_one_confirmed_visit ON inv.assignment_group (field_visit_id, level, purpose)
  WHERE status = 'confirmed' AND superseded_at IS NULL AND field_visit_id IS NOT NULL;
CREATE INDEX assignment_group_field_visit_idx ON inv.assignment_group (field_visit_id);

-- Une confirmation clôt les hypothèses non confirmées actives du même sujet, du même niveau et du même objet.
CREATE OR REPLACE FUNCTION inv.after_assignment_confirmed() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF NEW.status = 'confirmed' THEN
    UPDATE inv.assignment_group g SET superseded_at = now()
     WHERE g.id <> NEW.id AND g.level = NEW.level AND g.purpose = NEW.purpose AND g.superseded_at IS NULL AND g.status <> 'confirmed'
       AND g.plot_id IS NOT DISTINCT FROM NEW.plot_id AND g.stratum_id IS NOT DISTINCT FROM NEW.stratum_id
       AND g.field_visit_id IS NOT DISTINCT FROM NEW.field_visit_id;
  END IF;
  RETURN NULL;
END $$;

ALTER TABLE inv.assignment_target ADD COLUMN management_unit_version_id uuid;
ALTER TABLE inv.assignment_target
  ADD CONSTRAINT assignment_target_mu_version_fk FOREIGN KEY (management_unit_version_id, property_id) REFERENCES core.management_unit_version (id, property_id);
ALTER TABLE inv.assignment_target DROP CONSTRAINT assignment_target_check;
ALTER TABLE inv.assignment_target ADD CONSTRAINT assignment_target_check
  CHECK (num_nonnulls(cadastral_parcel_id, forest_parcel_id, management_unit_id, declared_stand_description_id, management_unit_version_id) = 1);
DROP INDEX inv.assignment_target_uq;
CREATE UNIQUE INDEX assignment_target_uq ON inv.assignment_target
  (group_id, coalesce(cadastral_parcel_id, forest_parcel_id, management_unit_id, declared_stand_description_id, management_unit_version_id));
CREATE INDEX assignment_target_mu_version_idx ON inv.assignment_target (management_unit_version_id);

CREATE OR REPLACE FUNCTION inv.check_assignment_target() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE lvl text;
BEGIN
  SELECT level INTO lvl FROM inv.assignment_group WHERE id = NEW.group_id;
  IF (lvl = 'cadastral_parcel' AND NEW.cadastral_parcel_id IS NULL)
     OR (lvl = 'forest_parcel' AND NEW.forest_parcel_id IS NULL)
     OR (lvl = 'management_unit' AND NEW.management_unit_id IS NULL)
     OR (lvl = 'declared_stand' AND NEW.declared_stand_description_id IS NULL)
     OR (lvl = 'management_unit_version' AND NEW.management_unit_version_id IS NULL) THEN
    RAISE EXCEPTION 'Cible d''affectation : la colonne renseignée ne correspond pas au niveau % du groupe', lvl USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;

-- D1-17 : pièces jointes des nouveaux objets -----------------------------------------------------------------------
-- Mécanisme existant étendu (aucun système parallèle). Pour les entity_type créés par D1, l'objet cité doit exister
-- dans l'organisation du lien. Même erreur pour « absent » et « autre organisation » (aucun oracle d'existence).
-- La propriété n'est pas vérifiable : core.attachment ne porte pas de property_id. Types historiques inchangés.
CREATE OR REPLACE FUNCTION core.check_attachment_link_org() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE found_org boolean;
BEGIN
  IF NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = NEW.attachment_id AND a.organization_id = NEW.organization_id) THEN
    RAISE EXCEPTION 'Pièce jointe % hors de l''organisation %', NEW.attachment_id, NEW.organization_id USING ERRCODE = '42501';
  END IF;
  IF NEW.entity_type IN ('management_unit_version', 'management_unit_succession', 'field_visit_revision') THEN
    found_org := CASE NEW.entity_type
      WHEN 'management_unit_version' THEN EXISTS (SELECT 1 FROM core.management_unit_version x WHERE x.id = NEW.entity_id AND x.organization_id = NEW.organization_id)
      WHEN 'management_unit_succession' THEN EXISTS (SELECT 1 FROM core.management_unit_succession x WHERE x.id = NEW.entity_id AND x.organization_id = NEW.organization_id)
      WHEN 'field_visit_revision' THEN EXISTS (SELECT 1 FROM core.field_visit_revision x WHERE x.id = NEW.entity_id AND x.organization_id = NEW.organization_id)
    END;
    IF NOT found_org THEN
      RAISE EXCEPTION 'Lien de pièce jointe : objet % % introuvable dans l''organisation %', NEW.entity_type, NEW.entity_id, NEW.organization_id USING ERRCODE = '23503';
    END IF;
  END IF;
  RETURN NEW;
END $$;

-- Lectures (SECURITY INVOKER : la RLS de l'appelant s'applique) -----------------------------------------------------
-- Version d'une UG à la date p_on, telle que la base la connaissait à p_known_at. Toujours une ligne.
--   status : MATCH | NO_VERSION | NOT_EVALUABLE | CONFLICT
--   management_unit_version_id, version_no, record_no, forest_parcel_id, code, area_declared_ha, valid_from,
--   valid_to (fin connue à p_known_at) : renseignés seulement pour MATCH ;
--   has_temporal_uncertainty : vrai si une version active à début non établi existe (même avec MATCH) ou CONFLICT ;
--   temporal_warning_codes : UNDATED_VERSION_COEXISTS, ONLY_UNDATED_VERSIONS, MULTIPLE_MATCHES, NO_VERSION_RECORDED ;
--   uncertain_version_ids : enregistrements actifs à début non établi ; matching_version_ids : enregistrements retenus.
CREATE FUNCTION core.mu_version_at(p_management_unit_id uuid, p_on date, p_known_at timestamptz DEFAULT now())
  RETURNS TABLE (status text, management_unit_id uuid, management_unit_version_id uuid, version_no integer, record_no integer,
                 forest_parcel_id uuid, code text, area_declared_ha numeric, valid_from date, valid_to date,
                 has_temporal_uncertainty boolean, temporal_warning_codes text[], uncertain_version_ids uuid[], matching_version_ids uuid[])
  LANGUAGE sql STABLE SET search_path = pg_catalog, pg_temp AS $$
  WITH known AS (
    SELECT v.*, CASE WHEN v.valid_to_recorded_at <= p_known_at THEN v.valid_to END AS known_to
      FROM core.management_unit_version v
     WHERE v.management_unit_id = p_management_unit_id
       AND v.recorded_at <= p_known_at AND (v.superseded_at IS NULL OR v.superseded_at > p_known_at)
  ), m AS (
    SELECT * FROM known k WHERE k.valid_from IS NOT NULL AND p_on >= k.valid_from AND (k.known_to IS NULL OR p_on < k.known_to)
  ), agg AS (
    SELECT (SELECT count(*) FROM known) AS n_known,
           (SELECT count(*) FROM m) AS n_match,
           (SELECT coalesce(array_agg(k.id ORDER BY k.id), '{}') FROM known k WHERE k.valid_from IS NULL) AS undated,
           (SELECT coalesce(array_agg(x.id ORDER BY x.id), '{}') FROM m x) AS matching
  ), s AS (
    SELECT a.*, CASE WHEN a.n_match = 1 THEN 'MATCH' WHEN a.n_match > 1 THEN 'CONFLICT'
                     WHEN cardinality(a.undated) > 0 THEN 'NOT_EVALUABLE' ELSE 'NO_VERSION' END AS st
      FROM agg a
  )
  SELECT s.st, p_management_unit_id, x.id, x.version_no, x.record_no, x.forest_parcel_id, x.code, x.area_declared_ha, x.valid_from, x.known_to,
         (cardinality(s.undated) > 0 OR s.st = 'CONFLICT'),
         array_remove(ARRAY[
           CASE WHEN s.n_match >= 1 AND cardinality(s.undated) > 0 THEN 'UNDATED_VERSION_COEXISTS' END,
           CASE WHEN s.st = 'NOT_EVALUABLE' THEN 'ONLY_UNDATED_VERSIONS' END,
           CASE WHEN s.st = 'CONFLICT' THEN 'MULTIPLE_MATCHES' END,
           CASE WHEN s.n_known = 0 THEN 'NO_VERSION_RECORDED' END], NULL),
         s.undated, s.matching
    FROM s LEFT JOIN m x ON s.st = 'MATCH'
$$;

-- État des UG d'une propriété à une date : une ligne par UG, parcelle forestière de la version.
CREATE FUNCTION core.property_mu_state_at(p_property_id uuid, p_on date, p_known_at timestamptz DEFAULT now())
  RETURNS TABLE (status text, management_unit_id uuid, management_unit_version_id uuid, version_no integer, record_no integer,
                 forest_parcel_id uuid, code text, area_declared_ha numeric, valid_from date, valid_to date,
                 has_temporal_uncertainty boolean, temporal_warning_codes text[], uncertain_version_ids uuid[], matching_version_ids uuid[])
  LANGUAGE sql STABLE SET search_path = pg_catalog, pg_temp AS $$
  SELECT r.* FROM core.management_unit mu CROSS JOIN LATERAL core.mu_version_at(mu.id, p_on, p_known_at) r
   WHERE mu.property_id = p_property_id
   ORDER BY mu.id
$$;

-- Historique complet (tous les enregistrements, y compris remplacés).
CREATE VIEW core.mu_version_history WITH (security_invoker = true) AS
  SELECT v.organization_id, v.property_id, v.management_unit_id, v.id AS management_unit_version_id, v.version_no, v.record_no,
         v.code, v.label, v.forest_parcel_id, v.area_declared_ha,
         v.valid_from, CASE WHEN v.valid_from IS NULL THEN 'NOT_ESTABLISHED' ELSE 'ESTABLISHED' END AS start_status,
         v.valid_to, v.valid_to_recorded_at, v.validity, v.basis, v.justification, v.decided_by, v.decided_at,
         v.recorded_at, v.recorded_by, v.supersedes_version_id, v.supersede_reason, v.superseded_at,
         (v.superseded_at IS NULL) AS is_active_record
    FROM core.management_unit_version v;

CREATE VIEW core.mu_version_active WITH (security_invoker = true) AS
  SELECT v.* FROM core.management_unit_version v WHERE v.superseded_at IS NULL;

-- Prédécesseurs / successeurs par état (suit les corrections) ; successions remplacées ignorées.
CREATE FUNCTION core.mu_version_lineage(p_version_id uuid, p_direction text)
  RETURNS TABLE (depth integer, succession_id uuid, kind text, effective_on date,
                 from_management_unit_id uuid, from_version_no integer, to_management_unit_id uuid, to_version_no integer,
                 to_management_unit_version_id uuid)
  LANGUAGE plpgsql STABLE SET search_path = pg_catalog, pg_temp AS $$
DECLARE from_role text; to_role text;
BEGIN
  IF p_direction = 'successors' THEN from_role := 'source'; to_role := 'target';
  ELSIF p_direction = 'predecessors' THEN from_role := 'target'; to_role := 'source';
  ELSE RAISE EXCEPTION 'Lignage : direction « successors » ou « predecessors »' USING ERRCODE = '22023';
  END IF;
  RETURN QUERY
  WITH RECURSIVE edge AS (
    SELECT s.id AS sid, s.kind AS k, s.effective_on AS eff,
           vf.management_unit_id AS f_mu, vf.version_no AS f_no, vt.management_unit_id AS t_mu, vt.version_no AS t_no, vt.id AS t_id
      FROM core.management_unit_succession s
      JOIN core.management_unit_succession_link lf ON lf.succession_id = s.id AND lf.role = from_role
      JOIN core.management_unit_version vf ON vf.id = lf.management_unit_version_id
      JOIN core.management_unit_succession_link lt ON lt.succession_id = s.id AND lt.role = to_role
      JOIN core.management_unit_version vt ON vt.id = lt.management_unit_version_id
     WHERE s.superseded_at IS NULL
  ), walk AS (
    SELECT 1 AS d, e.*, ARRAY[e.f_mu::text || ':' || e.f_no, e.t_mu::text || ':' || e.t_no] AS seen
      FROM edge e JOIN core.management_unit_version start ON start.id = p_version_id
     WHERE e.f_mu = start.management_unit_id AND e.f_no = start.version_no
    UNION ALL
    SELECT w.d + 1, e.*, w.seen || (e.t_mu::text || ':' || e.t_no)
      FROM walk w JOIN edge e ON e.f_mu = w.t_mu AND e.f_no = w.t_no
     WHERE NOT (e.t_mu::text || ':' || e.t_no) = ANY (w.seen) AND w.d < 100
  )
  SELECT w.d, w.sid, w.k, w.eff, w.f_mu, w.f_no, w.t_mu, w.t_no, w.t_id FROM walk w ORDER BY w.d, w.t_mu, w.t_no;
END $$;

CREATE VIEW core.field_visit_active_revision WITH (security_invoker = true) AS
  SELECT r.* FROM core.field_visit_revision r
   WHERE NOT EXISTS (SELECT 1 FROM core.field_visit_revision n WHERE n.supersedes_revision_id = r.id);

-- Visites rattachées à une version (tous statuts, objets, groupes actifs ou clos).
CREATE VIEW core.field_visit_by_mu_version WITH (security_invoker = true) AS
  SELECT g.organization_id, g.property_id, g.field_visit_id, g.field_visit_revision_id AS cited_revision_id,
         ar.id AS active_revision_id,
         CASE WHEN g.field_visit_revision_id IS NULL THEN NULL ELSE g.field_visit_revision_id = ar.id END AS cited_revision_is_active,
         ar.observed_on, g.id AS group_id, g.status, g.basis, g.purpose, (g.superseded_at IS NULL) AS group_active,
         v.id AS management_unit_version_id, v.management_unit_id, v.version_no, v.record_no, (v.superseded_at IS NULL) AS version_record_active
    FROM inv.assignment_group g
    JOIN inv.assignment_target t ON t.group_id = g.id
    JOIN core.management_unit_version v ON v.id = t.management_unit_version_id
    LEFT JOIN core.field_visit_active_revision ar ON ar.visit_id = g.field_visit_id
   WHERE g.field_visit_id IS NOT NULL;

-- Rattachements non résolus (placette, strate, visite) et hypothèses fondées sur une révision devenue inactive.
CREATE VIEW inv.assignment_unresolved WITH (security_invoker = true) AS
  SELECT g.organization_id, g.property_id, g.id AS group_id,
         CASE WHEN g.plot_id IS NOT NULL THEN 'plot' WHEN g.stratum_id IS NOT NULL THEN 'stratum' ELSE 'field_visit' END AS subject_kind,
         coalesce(g.plot_id, g.stratum_id, g.field_visit_id) AS subject_id,
         g.level, g.purpose, g.status, g.basis,
         (SELECT count(*) FROM inv.assignment_target t WHERE t.group_id = g.id) AS target_count,
         g.field_visit_revision_id,
         CASE WHEN g.field_visit_revision_id IS NULL THEN NULL
              ELSE NOT EXISTS (SELECT 1 FROM core.field_visit_revision n WHERE n.supersedes_revision_id = g.field_visit_revision_id) END AS revision_is_active,
         array_remove(ARRAY[
           CASE WHEN g.status <> 'confirmed' THEN 'NOT_CONFIRMED' END,
           CASE WHEN g.field_visit_revision_id IS NOT NULL
                 AND EXISTS (SELECT 1 FROM core.field_visit_revision n WHERE n.supersedes_revision_id = g.field_visit_revision_id)
                THEN 'REVISION_NOT_ACTIVE' END], NULL) AS issue_codes
    FROM inv.assignment_group g
   WHERE g.superseded_at IS NULL
     AND (g.status <> 'confirmed'
          OR (g.field_visit_revision_id IS NOT NULL
              AND EXISTS (SELECT 1 FROM core.field_visit_revision n WHERE n.supersedes_revision_id = g.field_visit_revision_id)));

-- Qualité temporelle : signalements, jamais de blocage ni de correction automatique.
-- (« version ouverte suivie d'une version datée postérieure » n'est pas un signalement : deux versions actives datées
-- d'une même UG ne peuvent pas se chevaucher, l'EXCLUDE le refuse déjà.)
CREATE VIEW core.mu_temporal_issues WITH (security_invoker = true) AS
  WITH a AS (SELECT * FROM core.management_unit_version WHERE superseded_at IS NULL),
  ordered AS (
    SELECT a.*, lead(a.id) OVER w AS next_id, lead(a.valid_from) OVER w AS next_from, lead(a.forest_parcel_id) OVER w AS next_parcel,
           lead(a.version_no) OVER w AS next_version_no
      FROM a WHERE a.valid_from IS NOT NULL
    WINDOW w AS (PARTITION BY a.management_unit_id ORDER BY a.valid_from, a.id)
  ), active_succ AS (
    SELECT s.id, s.kind, s.effective_on, l.role, v.management_unit_id, v.version_no, v.valid_from, v.valid_to
      FROM core.management_unit_succession s
      JOIN core.management_unit_succession_link l ON l.succession_id = s.id
      JOIN core.management_unit_version v ON v.id = l.management_unit_version_id
     WHERE s.superseded_at IS NULL
  )
  SELECT a.organization_id, a.property_id, a.management_unit_id, 'MULTIPLE_UNDATED_ACTIVE'::text AS issue_code,
         array_agg(a.id ORDER BY a.id) AS version_ids, NULL::text AS detail
    FROM a WHERE a.valid_from IS NULL GROUP BY 1, 2, 3 HAVING count(*) > 1
  UNION ALL
  SELECT a.organization_id, a.property_id, a.management_unit_id, 'UNDATED_WITH_DATED', array_agg(a.id ORDER BY a.id), NULL
    FROM a GROUP BY 1, 2, 3 HAVING bool_or(a.valid_from IS NULL) AND bool_or(a.valid_from IS NOT NULL)
  UNION ALL
  SELECT o.organization_id, o.property_id, o.management_unit_id, 'GAP', ARRAY[o.id, o.next_id], o.valid_to || ' → ' || o.next_from
    FROM ordered o WHERE o.valid_to IS NOT NULL AND o.next_from IS NOT NULL AND o.valid_to < o.next_from
  UNION ALL
  SELECT o.organization_id, o.property_id, o.management_unit_id, 'PARCEL_CHANGE_WITHOUT_RECTIFICATION', ARRAY[o.id, o.next_id], NULL
    FROM ordered o
   WHERE o.next_id IS NOT NULL AND o.next_parcel <> o.forest_parcel_id
     AND NOT EXISTS (SELECT 1 FROM active_succ src JOIN active_succ tgt ON tgt.id = src.id
                      WHERE src.kind = 'rectification' AND src.role = 'source' AND tgt.role = 'target'
                        AND src.management_unit_id = o.management_unit_id AND src.version_no = o.version_no
                        AND tgt.management_unit_id = o.management_unit_id AND tgt.version_no = o.next_version_no)
  UNION ALL
  SELECT DISTINCT v.organization_id, v.property_id, v.management_unit_id, 'SUCCESSION_DATE_MISMATCH', ARRAY[v.id], 'succession ' || s.id
    FROM active_succ s JOIN a v ON v.management_unit_id = s.management_unit_id AND v.version_no = s.version_no
   WHERE s.effective_on IS NOT NULL
     AND ((s.role = 'source' AND v.valid_to IS NOT NULL AND v.valid_to <> s.effective_on)
       OR (s.role = 'target' AND v.valid_from IS NOT NULL AND v.valid_from <> s.effective_on))
  UNION ALL
  SELECT v.organization_id, v.property_id, v.management_unit_id, 'VISIT_OUTSIDE_VALIDITY', ARRAY[v.id], 'visite ' || g.field_visit_id || ' du ' || r.observed_on
    FROM inv.assignment_group g
    JOIN inv.assignment_target t ON t.group_id = g.id
    JOIN core.management_unit_version v ON v.id = t.management_unit_version_id
    JOIN core.field_visit_revision r ON r.id = coalesce(g.field_visit_revision_id,
           (SELECT ar.id FROM core.field_visit_active_revision ar WHERE ar.visit_id = g.field_visit_id))
   WHERE g.superseded_at IS NULL AND g.field_visit_id IS NOT NULL AND r.observed_on IS NOT NULL
     AND v.validity IS NOT NULL AND NOT v.validity @> r.observed_on
  UNION ALL
  SELECT v.organization_id, v.property_id, v.management_unit_id, 'TARGET_NOT_EVALUABLE', ARRAY[v.id], 'groupe ' || g.id
    FROM inv.assignment_group g
    JOIN inv.assignment_target t ON t.group_id = g.id
    JOIN core.management_unit_version v ON v.id = t.management_unit_version_id
   WHERE g.superseded_at IS NULL AND v.validity IS NULL
  UNION ALL
  SELECT x.organization_id, x.property_id, x.management_unit_id, 'DUPLICATE_ACTIVE_CODE', ARRAY[x.id, y.id], x.code
    FROM a x JOIN a y ON y.property_id = x.property_id AND y.management_unit_id <> x.management_unit_id AND x.id < y.id
     AND y.code = x.code AND x.validity IS NOT NULL AND y.validity IS NOT NULL AND x.validity && y.validity
  UNION ALL
  SELECT n.organization_id, n.property_id, n.management_unit_id, 'VERSION_NO_GAP', n.ids, 'numéros ' || n.nos::text
    FROM (SELECT v.organization_id, v.property_id, v.management_unit_id, array_agg(v.id ORDER BY v.version_no) AS ids,
                 array_agg(v.version_no ORDER BY v.version_no) AS nos, max(v.version_no) AS mx, count(*) AS cnt
            FROM core.management_unit_version v WHERE v.record_no = 1 GROUP BY 1, 2, 3) n
   WHERE n.mx <> n.cnt;

-- Divergence entre l'état courant hérité (core.management_unit, étape 3) et la version en vigueur aujourd'hui.
CREATE VIEW core.mu_legacy_vs_version WITH (security_invoker = true) AS
  SELECT mu.organization_id, mu.property_id, mu.id AS management_unit_id,
         mu.code AS legacy_code, mu.forest_parcel_id AS legacy_forest_parcel_id, mu.area_declared_ha AS legacy_area_declared_ha,
         r.status AS version_status, r.management_unit_version_id, r.code AS version_code, r.forest_parcel_id AS version_forest_parcel_id,
         r.area_declared_ha AS version_area_declared_ha, r.has_temporal_uncertainty,
         CASE WHEN r.status = 'MATCH' THEN mu.code IS DISTINCT FROM r.code END AS code_differs,
         CASE WHEN r.status = 'MATCH' THEN mu.forest_parcel_id IS DISTINCT FROM r.forest_parcel_id END AS forest_parcel_differs,
         CASE WHEN r.status = 'MATCH' THEN mu.area_declared_ha IS DISTINCT FROM r.area_declared_ha END AS area_declared_differs
    FROM core.management_unit mu CROSS JOIN LATERAL core.mu_version_at(mu.id, current_date) r;

GRANT EXECUTE ON FUNCTION core.close_mu_version(uuid, date, text), core.mu_version_at(uuid, date, timestamptz),
  core.property_mu_state_at(uuid, date, timestamptz), core.mu_version_lineage(uuid, text) TO foret_app;
GRANT SELECT ON core.mu_version_history, core.mu_version_active, core.field_visit_active_revision, core.field_visit_by_mu_version,
  inv.assignment_unresolved, core.mu_temporal_issues, core.mu_legacy_vs_version TO foret_app;

RESET ROLE;
