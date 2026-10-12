-- 0015 — Fondations du corpus de règles (étape 5A) : forme canonique et empreinte, habilitations et politique de
-- relecture, circuit de relecture unique, visibilité (RLS), groupes d'essences, documents, citations, termes.
-- Aucune donnée réelle. Les objets relus suivent : candidate → transcribed → checked → validated → ACTIVE
-- (citations : checked → ACTIVE). Les colonnes du circuit ne changent que par corpus.review().

SET ROLE foret_owner;

CREATE SCHEMA corpus;
GRANT USAGE ON SCHEMA corpus TO foret_app;

CREATE FUNCTION corpus.append_only() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION '%.% : ajout seul (ni modification ni suppression)', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
END $$;
CREATE FUNCTION corpus.forbid_delete() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION '%.% : suppression interdite', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
END $$;

-- Forme canonique (identique à @foret/canonical, spécification inputs-v1) ---------------------------------
CREATE FUNCTION corpus.normalize_decimal(p numeric) RETURNS text LANGUAGE sql IMMUTABLE AS $$
  SELECT CASE WHEN p IS NULL THEN NULL WHEN p = 0 THEN '0' ELSE trim_scale(p)::text END
$$;

CREATE FUNCTION corpus.canonical_json(p jsonb) RETURNS text LANGUAGE plpgsql IMMUTABLE AS $$
DECLARE t text; out text; n numeric;
BEGIN
  IF p IS NULL THEN RAISE EXCEPTION 'Forme canonique : valeur SQL NULL' USING ERRCODE = '22004'; END IF;
  t := jsonb_typeof(p);
  IF t = 'object' THEN
    IF EXISTS (SELECT 1 FROM jsonb_object_keys(p) k WHERE k !~ '^[ -~]*$') THEN
      RAISE EXCEPTION 'Forme canonique : clé non ASCII' USING ERRCODE = '22023';
    END IF;
    SELECT '{' || coalesce(string_agg(to_json(key)::text || ':' || corpus.canonical_json(value), ',' ORDER BY key COLLATE "C"), '') || '}'
      INTO out FROM jsonb_each(p);
  ELSIF t = 'array' THEN
    SELECT '[' || coalesce(string_agg(corpus.canonical_json(value), ',' ORDER BY ord), '') || ']'
      INTO out FROM jsonb_array_elements(p) WITH ORDINALITY AS a(value, ord);
  ELSIF t = 'string' THEN
    out := to_json(p #>> '{}')::text;
  ELSIF t = 'number' THEN
    n := (p #>> '{}')::numeric;
    IF n <> trunc(n) OR abs(n) > 9007199254740991 THEN
      RAISE EXCEPTION 'Forme canonique : nombre non entier ou hors plage (%), utiliser une chaîne décimale', n USING ERRCODE = '22023';
    END IF;
    out := (n::bigint)::text;
  ELSE
    out := p::text;   -- true, false, null
  END IF;
  RETURN out;
END $$;

CREATE FUNCTION corpus.content_hash(p jsonb) RETURNS char(64) LANGUAGE sql IMMUTABLE AS $$
  SELECT encode(sha256(convert_to(corpus.canonical_json(p), 'UTF8')), 'hex')
$$;

-- Plafond des extraits hors réglementaire : règle interne de prudence et de traçabilité (pas une garantie juridique).
CREATE FUNCTION corpus.excerpt_limit() RETURNS integer LANGUAGE sql IMMUTABLE AS $$ SELECT 300 $$;

-- Habilitations -------------------------------------------------------------------------------------------
CREATE TABLE corpus.reviewer_grant (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid REFERENCES core.organization(id),     -- NULL : habilitation plateforme
  user_id         uuid NOT NULL REFERENCES core.app_user(id),
  capability      text NOT NULL CHECK (capability IN ('transcriber', 'checker', 'validator')),
  granted_by      uuid REFERENCES core.app_user(id),
  granted_at      timestamptz NOT NULL DEFAULT now(),
  revoked_at      timestamptz,
  note            text
);
CREATE UNIQUE INDEX reviewer_grant_one_active ON corpus.reviewer_grant (coalesce(organization_id, '00000000-0000-0000-0000-000000000000'::uuid), user_id, capability) WHERE revoked_at IS NULL;

CREATE FUNCTION corpus.has_capability(p_org uuid, p_cap text) RETURNS boolean
  LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT EXISTS (SELECT 1 FROM corpus.reviewer_grant g
                  WHERE g.user_id = app.current_user_id() AND g.capability = p_cap AND g.revoked_at IS NULL
                    AND g.organization_id IS NOT DISTINCT FROM p_org
                    AND (p_org IS NULL OR p_org = app.current_org_id()))
$$;
CREATE FUNCTION corpus.can_review_scope(p_org uuid) RETURNS boolean
  LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT EXISTS (SELECT 1 FROM corpus.reviewer_grant g
                  WHERE g.user_id = app.current_user_id() AND g.revoked_at IS NULL
                    AND g.organization_id IS NOT DISTINCT FROM p_org
                    AND (p_org IS NULL OR p_org = app.current_org_id()))
$$;

CREATE FUNCTION corpus.stamp_grant() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF current_user = 'foret_app' THEN
      IF NEW.organization_id IS NULL THEN
        RAISE EXCEPTION 'Habilitation plateforme : corpus.grant_platform_capability (administrateur plateforme)' USING ERRCODE = '42501';
      END IF;
      NEW.granted_by := app.current_user_id();
      NEW.granted_at := now();
      NEW.revoked_at := NULL;
    END IF;
    RETURN NEW;
  END IF;
  IF to_jsonb(NEW) - 'revoked_at' <> to_jsonb(OLD) - 'revoked_at' OR OLD.revoked_at IS NOT NULL OR NEW.revoked_at IS NULL THEN
    RAISE EXCEPTION 'Habilitation : seule la révocation (une fois) est permise' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER reviewer_grant_stamp BEFORE INSERT OR UPDATE ON corpus.reviewer_grant FOR EACH ROW EXECUTE FUNCTION corpus.stamp_grant();
CREATE TRIGGER reviewer_grant_no_delete BEFORE DELETE ON corpus.reviewer_grant FOR EACH ROW EXECUTE FUNCTION corpus.forbid_delete();

CREATE FUNCTION corpus.grant_platform_capability(p_user uuid, p_cap text, p_note text) RETURNS uuid
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE v uuid;
BEGIN
  IF NOT coalesce((SELECT is_platform_admin FROM core.app_user WHERE id = app.current_user_id()), false) THEN
    RAISE EXCEPTION 'Habilitation plateforme réservée à un administrateur plateforme' USING ERRCODE = '42501';
  END IF;
  INSERT INTO corpus.reviewer_grant (organization_id, user_id, capability, granted_by, note)
  VALUES (NULL, p_user, p_cap, app.current_user_id(), p_note) RETURNING id INTO v;
  RETURN v;
END $$;

ALTER TABLE corpus.reviewer_grant ENABLE ROW LEVEL SECURITY;
ALTER TABLE corpus.reviewer_grant FORCE ROW LEVEL SECURITY;
CREATE POLICY read_own ON corpus.reviewer_grant FOR SELECT TO foret_app
  USING (organization_id = app.current_org_id() OR (organization_id IS NULL AND user_id = app.current_user_id()));
CREATE POLICY grant_org ON corpus.reviewer_grant FOR INSERT TO foret_app
  WITH CHECK (organization_id = app.current_org_id() AND app.can_manage());
CREATE POLICY revoke_org ON corpus.reviewer_grant FOR UPDATE TO foret_app
  USING (organization_id = app.current_org_id() AND app.can_manage()) WITH CHECK (organization_id = app.current_org_id());
CREATE POLICY owner_all ON corpus.reviewer_grant FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT, INSERT, UPDATE ON corpus.reviewer_grant TO foret_app;
CREATE TRIGGER reviewer_grant_audit AFTER INSERT OR UPDATE OR DELETE ON corpus.reviewer_grant FOR EACH ROW EXECUTE FUNCTION audit.capture();

-- Politique de relecture : 2 personnes (défaut) ou 3 -----------------------------------------------------------
CREATE TABLE corpus.review_policy (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id     uuid REFERENCES core.organization(id),   -- NULL : plateforme
  min_distinct_people integer NOT NULL CHECK (min_distinct_people IN (2, 3)),
  effective_from      timestamptz NOT NULL DEFAULT now(),
  set_by              uuid DEFAULT app.decision_author() REFERENCES core.app_user(id),
  note                text NOT NULL CHECK (length(btrim(note)) > 0)
);
CREATE FUNCTION corpus.policy_for(p_org uuid) RETURNS integer
  LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT coalesce((SELECT min_distinct_people FROM corpus.review_policy
                    WHERE organization_id IS NOT DISTINCT FROM p_org AND effective_from <= now()
                    ORDER BY effective_from DESC LIMIT 1), 2)
$$;
CREATE FUNCTION corpus.stamp_policy() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF current_user = 'foret_app' THEN
    IF NEW.organization_id IS NULL THEN RAISE EXCEPTION 'Politique plateforme : réservée au propriétaire' USING ERRCODE = '42501'; END IF;
    NEW.set_by := app.current_user_id();
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER review_policy_stamp BEFORE INSERT ON corpus.review_policy FOR EACH ROW EXECUTE FUNCTION corpus.stamp_policy();
CREATE TRIGGER review_policy_append_only BEFORE UPDATE OR DELETE ON corpus.review_policy FOR EACH ROW EXECUTE FUNCTION corpus.append_only();
ALTER TABLE corpus.review_policy ENABLE ROW LEVEL SECURITY;
ALTER TABLE corpus.review_policy FORCE ROW LEVEL SECURITY;
CREATE POLICY read_scope ON corpus.review_policy FOR SELECT TO foret_app USING (organization_id IS NULL OR organization_id = app.current_org_id());
CREATE POLICY set_org ON corpus.review_policy FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_manage());
CREATE POLICY owner_all ON corpus.review_policy FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT, INSERT ON corpus.review_policy TO foret_app;
CREATE TRIGGER review_policy_audit AFTER INSERT OR UPDATE OR DELETE ON corpus.review_policy FOR EACH ROW EXECUTE FUNCTION audit.capture();

-- Registre des objets relus et journal de relecture ---------------------------------------------------------
CREATE TABLE corpus.reviewed_kind (
  kind             text PRIMARY KEY,
  table_name       text NOT NULL,            -- schéma.table
  needs_validation boolean NOT NULL          -- false : activation dès « checked » (citations)
);
GRANT SELECT ON corpus.reviewed_kind TO foret_app;

CREATE TABLE corpus.review_event (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  object_kind     text NOT NULL REFERENCES corpus.reviewed_kind(kind),
  object_id       uuid NOT NULL,
  organization_id uuid REFERENCES core.organization(id),
  action          text NOT NULL CHECK (action IN ('transcribe', 'check', 'request_changes', 'validate', 'reject', 'mark_ambiguous',
                                                  'activate', 'archive', 'close_effective', 'promote', 'decide')),
  from_status     text,
  to_status       text,
  actor_id        uuid NOT NULL REFERENCES core.app_user(id),
  at              timestamptz NOT NULL DEFAULT now(),
  review_policy   integer,
  note            text
);
CREATE TRIGGER review_event_append_only BEFORE UPDATE OR DELETE ON corpus.review_event FOR EACH ROW EXECUTE FUNCTION corpus.append_only();
ALTER TABLE corpus.review_event ENABLE ROW LEVEL SECURITY;
ALTER TABLE corpus.review_event FORCE ROW LEVEL SECURITY;
CREATE POLICY read_scope ON corpus.review_event FOR SELECT TO foret_app
  USING (organization_id = app.current_org_id() OR (organization_id IS NULL AND corpus.can_review_scope(NULL)));
CREATE POLICY owner_all ON corpus.review_event FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT ON corpus.review_event TO foret_app;

-- Colonnes, gardes et visibilité communes des objets relus ---------------------------------------------------
CREATE PROCEDURE corpus.add_reviewed_columns(p_table text) LANGUAGE plpgsql AS $$
DECLARE n text := replace(p_table, '.', '_');
BEGIN
  EXECUTE format($f$ALTER TABLE %1$s
    ADD COLUMN organization_id uuid REFERENCES core.organization(id),
    ADD COLUMN scope text NOT NULL CHECK (scope IN ('platform', 'organization')),
    ADD COLUMN status text NOT NULL DEFAULT 'DRAFT' CHECK (status IN ('DRAFT', 'ACTIVE', 'ARCHIVED')),
    ADD COLUMN review_status text NOT NULL DEFAULT 'candidate'
      CHECK (review_status IN ('candidate', 'transcribed', 'checked', 'validated', 'ambiguous', 'rejected', 'decided')),
    ADD COLUMN content_hash char(64),
    ADD COLUMN transcribed_by uuid REFERENCES core.app_user(id),
    ADD COLUMN transcribed_at timestamptz,
    ADD COLUMN checked_by uuid REFERENCES core.app_user(id),
    ADD COLUMN checked_at timestamptz,
    ADD COLUMN validated_by uuid REFERENCES core.app_user(id),
    ADD COLUMN validated_at timestamptz,
    ADD COLUMN review_policy_applied integer CHECK (review_policy_applied IN (2, 3)),
    ADD COLUMN activated_at timestamptz,
    ADD COLUMN archived_at timestamptz,
    ADD COLUMN created_at timestamptz NOT NULL DEFAULT now(),
    ADD COLUMN promoted_from_id uuid,
    ADD CONSTRAINT %2$s_scope_org CHECK ((scope = 'platform') = (organization_id IS NULL)),
    ADD CONSTRAINT %2$s_hash_when_active CHECK ((status = 'DRAFT') = (content_hash IS NULL)),
    ADD CONSTRAINT %2$s_active_reviewed CHECK (status = 'DRAFT' OR review_status IN ('validated', 'checked', 'decided')),
    ADD CONSTRAINT %2$s_two_people CHECK ((checked_by IS NULL OR checked_by <> transcribed_by) AND (validated_by IS NULL OR validated_by <> transcribed_by))$f$,
    p_table, n);
  EXECUTE format('CREATE TRIGGER %1$s_guard BEFORE INSERT OR UPDATE OR DELETE ON %2$s FOR EACH ROW EXECUTE FUNCTION corpus.guard_reviewed()', split_part(p_table, '.', 2), p_table);
  EXECUTE format('ALTER TABLE %s ENABLE ROW LEVEL SECURITY', p_table);
  EXECUTE format('ALTER TABLE %s FORCE ROW LEVEL SECURITY', p_table);
  -- Usage normal : ACTIVE seulement ; brouillons, candidats et archives : personnes habilitées de la portée.
  EXECUTE format('CREATE POLICY read_active ON %s FOR SELECT TO foret_app USING ((status = ''ACTIVE'' AND (organization_id IS NULL OR organization_id = app.current_org_id())) OR corpus.can_review_scope(organization_id))', p_table);
  EXECUTE format('CREATE POLICY insert_transcriber ON %s FOR INSERT TO foret_app WITH CHECK (scope = ''organization'' AND organization_id = app.current_org_id() AND corpus.has_capability(organization_id, ''transcriber''))', p_table);
  EXECUTE format('CREATE POLICY update_reviewer ON %s FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND corpus.can_review_scope(organization_id)) WITH CHECK (organization_id = app.current_org_id())', p_table);
  EXECUTE format('CREATE POLICY delete_transcriber ON %s FOR DELETE TO foret_app USING (organization_id = app.current_org_id() AND corpus.has_capability(organization_id, ''transcriber''))', p_table);
  EXECUTE format('CREATE POLICY owner_all ON %s FOR ALL TO foret_owner USING (true) WITH CHECK (true)', p_table);
  EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON %s TO foret_app', p_table);
  EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON %2$s FOR EACH ROW EXECUTE FUNCTION audit.capture()', split_part(p_table, '.', 2), p_table);
END $$;

-- Garde des objets relus. Chemin applicatif (foret_app) : création en candidat par un transcripteur habilité,
-- contenu modifiable par lui seul tant que l'objet n'est pas vérifié ; colonnes du circuit jamais modifiables
-- directement. Fonctions du circuit (propriétaire) : transitions contrôlées par corpus.review(). Pour tous :
-- portée immuable ; ACTIVE figé (seuls ACTIVE → ARCHIVED et la clôture de effective_to) ; ARCHIVED figé.
CREATE FUNCTION corpus.guard_reviewed() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  wf text[] := ARRAY['status', 'review_status', 'content_hash', 'transcribed_by', 'transcribed_at', 'checked_by', 'checked_at',
                     'validated_by', 'validated_at', 'review_policy_applied', 'activated_at', 'archived_at', 'promoted_from_id'];
  o jsonb; n jsonb;
BEGIN
  IF TG_OP = 'INSERT' THEN
    IF current_user <> 'foret_owner' THEN
      NEW.status := 'DRAFT'; NEW.review_status := 'candidate'; NEW.content_hash := NULL;
      NEW.transcribed_by := app.current_user_id(); NEW.transcribed_at := NULL;
      NEW.checked_by := NULL; NEW.checked_at := NULL; NEW.validated_by := NULL; NEW.validated_at := NULL;
      NEW.review_policy_applied := NULL; NEW.activated_at := NULL; NEW.archived_at := NULL; NEW.promoted_from_id := NULL;
      IF NEW.transcribed_by IS NULL THEN RAISE EXCEPTION 'Aucun utilisateur dans le contexte' USING ERRCODE = '42501'; END IF;
    END IF;
    RETURN NEW;
  END IF;
  IF TG_OP = 'DELETE' THEN
    IF OLD.status <> 'DRAFT' OR OLD.review_status NOT IN ('candidate', 'transcribed') THEN
      RAISE EXCEPTION '%.% : seul un brouillon non vérifié peut être supprimé', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    IF current_user <> 'foret_owner' AND app.current_user_id() IS DISTINCT FROM OLD.transcribed_by THEN
      RAISE EXCEPTION 'Seul le transcripteur supprime son brouillon' USING ERRCODE = '42501';
    END IF;
    RETURN OLD;
  END IF;
  -- UPDATE
  IF NEW.organization_id IS DISTINCT FROM OLD.organization_id OR NEW.scope IS DISTINCT FROM OLD.scope THEN
    RAISE EXCEPTION '%.% : portée immuable (promotion = nouvel objet)', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
  END IF;
  IF OLD.status = 'ARCHIVED' THEN
    RAISE EXCEPTION '%.% : objet ARCHIVED figé', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
  END IF;
  IF OLD.status = 'ACTIVE' THEN
    -- « effective » : intervalle généré à partir de effective_from/effective_to (rule_version).
    o := to_jsonb(OLD) - ARRAY['status', 'archived_at', 'effective_to', 'effective'];
    n := to_jsonb(NEW) - ARRAY['status', 'archived_at', 'effective_to', 'effective'];
    IF current_user <> 'foret_owner' OR o <> n
       OR NOT ((NEW.status = 'ARCHIVED' AND (to_jsonb(NEW) ->> 'effective_to') IS NOT DISTINCT FROM (to_jsonb(OLD) ->> 'effective_to'))
            OR (NEW.status = 'ACTIVE' AND (to_jsonb(OLD) ->> 'effective_to') IS NULL AND (to_jsonb(NEW) ->> 'effective_to') IS NOT NULL)) THEN
      RAISE EXCEPTION '%.% : objet ACTIVE figé (correction = nouvelle version)', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
    END IF;
    RETURN NEW;
  END IF;
  IF current_user = 'foret_owner' THEN RETURN NEW; END IF;
  IF EXISTS (SELECT 1 FROM unnest(wf) k WHERE (to_jsonb(NEW) -> k) IS DISTINCT FROM (to_jsonb(OLD) -> k)) THEN
    RAISE EXCEPTION 'Circuit de relecture : utiliser corpus.review()' USING ERRCODE = '42501';
  END IF;
  IF OLD.review_status NOT IN ('candidate', 'transcribed') THEN
    RAISE EXCEPTION '%.% : contenu figé dès la vérification', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
  END IF;
  IF app.current_user_id() IS DISTINCT FROM OLD.transcribed_by THEN
    RAISE EXCEPTION 'Seul le transcripteur modifie le contenu' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;

-- Tables filles d'un objet relu : modifiables seulement avec le parent, en brouillon non vérifié, par son transcripteur.
-- SECURITY INVOKER volontaire : current_user doit désigner l'appelant réel (un déclencheur SECURITY DEFINER verrait toujours
-- le propriétaire, et le drapeau corpus.copying, réglable par n'importe quelle session, suffirait alors à contourner la garde).
CREATE FUNCTION corpus.guard_child() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE pid uuid; st text; rs text; tb uuid;
BEGIN
  pid := CASE WHEN TG_OP = 'DELETE' THEN (to_jsonb(OLD) ->> TG_ARGV[1])::uuid ELSE (to_jsonb(NEW) ->> TG_ARGV[1])::uuid END;
  IF TG_OP = 'UPDATE' AND (to_jsonb(NEW) ->> TG_ARGV[1]) IS DISTINCT FROM (to_jsonb(OLD) ->> TG_ARGV[1]) THEN
    RAISE EXCEPTION '%.% : changement de parent interdit', TG_TABLE_SCHEMA, TG_TABLE_NAME USING ERRCODE = '23514';
  END IF;
  EXECUTE format('SELECT status, review_status, transcribed_by FROM %s WHERE id = $1', TG_ARGV[0]) INTO st, rs, tb USING pid;
  IF st IS NULL THEN RAISE EXCEPTION '%.% : parent % absent', TG_TABLE_SCHEMA, TG_TABLE_NAME, pid USING ERRCODE = '23503'; END IF;
  IF current_user = 'foret_owner' AND current_setting('corpus.copying', true) = 'on' THEN
    NULL;  -- copie de promotion (fonction du propriétaire) : contrôlée par corpus.promote()
  ELSIF st <> 'DRAFT' OR rs NOT IN ('candidate', 'transcribed') THEN
    RAISE EXCEPTION '%.% : parent figé (statut %, relecture %)', TG_TABLE_SCHEMA, TG_TABLE_NAME, st, rs USING ERRCODE = '23514';
  ELSIF app.current_user_id() IS DISTINCT FROM tb THEN
    RAISE EXCEPTION 'Seul le transcripteur du parent modifie ses éléments' USING ERRCODE = '42501';
  END IF;
  RETURN CASE WHEN TG_OP = 'DELETE' THEN OLD ELSE NEW END;
END $$;

CREATE PROCEDURE corpus.setup_child(p_table text, p_parent text, p_col text) LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE format('CREATE TRIGGER %1$s_guard BEFORE INSERT OR UPDATE OR DELETE ON %2$s FOR EACH ROW EXECUTE FUNCTION corpus.guard_child(%3$L, %4$L)', split_part(p_table, '.', 2), p_table, p_parent, p_col);
  EXECUTE format('ALTER TABLE %s ENABLE ROW LEVEL SECURITY', p_table);
  EXECUTE format('ALTER TABLE %s FORCE ROW LEVEL SECURITY', p_table);
  EXECUTE format('CREATE POLICY read_parent ON %s FOR SELECT TO foret_app USING (EXISTS (SELECT 1 FROM %s p WHERE p.id = %I))', p_table, p_parent, p_col);
  EXECUTE format('CREATE POLICY write_parent ON %s FOR ALL TO foret_app USING (EXISTS (SELECT 1 FROM %s p WHERE p.id = %I AND p.organization_id = app.current_org_id() AND corpus.has_capability(p.organization_id, ''transcriber''))) WITH CHECK (EXISTS (SELECT 1 FROM %s p WHERE p.id = %I AND p.organization_id = app.current_org_id() AND corpus.has_capability(p.organization_id, ''transcriber'')))', p_table, p_parent, p_col, p_parent, p_col);
  EXECUTE format('CREATE POLICY owner_all ON %s FOR ALL TO foret_owner USING (true) WITH CHECK (true)', p_table);
  EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON %s TO foret_app', p_table);
  EXECUTE format('CREATE TRIGGER %1$s_audit AFTER INSERT OR UPDATE OR DELETE ON %2$s FOR EACH ROW EXECUTE FUNCTION audit.capture()', split_part(p_table, '.', 2), p_table);
END $$;

-- Groupes d'essences (ref), versionnés, sourcés, relus ----------------------------------------------------------
CREATE TABLE ref.species_group (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code       text NOT NULL CHECK (code ~ '^[a-z][a-z0-9_]*$'),
  version    integer NOT NULL CHECK (version > 0),
  label      text NOT NULL CHECK (length(btrim(label)) > 0),
  definition text NOT NULL CHECK (length(btrim(definition)) > 0),
  source_ref jsonb CHECK (source_ref IS NULL OR (jsonb_typeof(source_ref) = 'object' AND source_ref ? 'kind' AND source_ref ? 'ref'))
);
CALL corpus.add_reviewed_columns('ref.species_group');
CREATE UNIQUE INDEX species_group_natural ON ref.species_group (coalesce(organization_id, '00000000-0000-0000-0000-000000000000'::uuid), code, version);

CREATE TABLE ref.species_group_member (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id     uuid NOT NULL REFERENCES ref.species_group(id),
  species_code text NOT NULL REFERENCES ref.species(stable_code),
  UNIQUE (group_id, species_code)
);
CALL corpus.setup_child('ref.species_group_member', 'ref.species_group', 'group_id');

-- Documents sources -------------------------------------------------------------------------------------------
CREATE TABLE corpus.source_document (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  rule_family            text NOT NULL CONSTRAINT document_family CHECK (rule_family IN ('regulatory', 'cnpf_technical', 'other_technical')),
  issuer                 text NOT NULL CHECK (length(btrim(issuer)) > 0),
  document_code          text NOT NULL CHECK (document_code ~ '^[A-Za-z0-9_.-]+$'),
  edition_as_written     text NOT NULL CHECK (length(btrim(edition_as_written)) > 0),
  document_type          text NOT NULL CONSTRAINT document_type CHECK (document_type IN ('code_forestier', 'srgs', 'approval_act', 'annex', 'glossary', 'guide_sylvicole',
                                                                     'fiche_essence', 'catalogue_stations', 'tarif', 'publication', 'other')),
  title                  text NOT NULL CHECK (length(btrim(title)) > 0),
  publication_date       date,
  approval_act_ref       text,
  approval_date          date,
  in_force_from          date,
  in_force_to            date,
  legal_status           text NOT NULL CONSTRAINT document_legal_status CHECK (legal_status IN ('in_force', 'superseded', 'repealed', 'draft_text', 'unknown')),
  parent_document_id     uuid REFERENCES corpus.source_document(id),
  supersedes_document_id uuid REFERENCES corpus.source_document(id),
  attachment_id          uuid REFERENCES core.attachment(id),
  attachment_sha256      char(64) CHECK (attachment_sha256 IS NULL OR attachment_sha256 ~ '^[0-9a-f]{64}$'),
  url                    text,
  retrieved_at           date,
  is_synthetic           boolean NOT NULL DEFAULT false,
  requires_file_page     boolean NOT NULL DEFAULT false,
  CONSTRAINT document_dates CHECK (in_force_to IS NULL OR in_force_from IS NULL OR in_force_to > in_force_from),
  CONSTRAINT document_not_own_parent CHECK (parent_document_id IS DISTINCT FROM id AND supersedes_document_id IS DISTINCT FROM id)
);
CALL corpus.add_reviewed_columns('corpus.source_document');
CREATE UNIQUE INDEX source_document_natural ON corpus.source_document
  (coalesce(organization_id, '00000000-0000-0000-0000-000000000000'::uuid), issuer, document_code, edition_as_written);

-- Empreinte du fichier recopiée depuis la pièce jointe (même organisation).
CREATE FUNCTION corpus.document_attachment() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE a core.attachment%ROWTYPE;
BEGIN
  IF NEW.attachment_id IS NOT NULL AND (TG_OP = 'INSERT' OR NEW.attachment_id IS DISTINCT FROM OLD.attachment_id) THEN
    SELECT * INTO a FROM core.attachment WHERE id = NEW.attachment_id;
    IF a.organization_id IS DISTINCT FROM NEW.organization_id THEN
      RAISE EXCEPTION 'Pièce jointe d''une autre organisation' USING ERRCODE = '42501';
    END IF;
    NEW.attachment_sha256 := a.sha256;
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER source_document_attachment BEFORE INSERT OR UPDATE ON corpus.source_document FOR EACH ROW EXECUTE FUNCTION corpus.document_attachment();

CREATE TABLE corpus.document_territory (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  document_id  uuid NOT NULL REFERENCES corpus.source_document(id),
  territory_id uuid NOT NULL REFERENCES ref.territory(id),
  UNIQUE (document_id, territory_id)
);
CALL corpus.setup_child('corpus.document_territory', 'corpus.source_document', 'document_id');

-- Citations : au moins un localisateur exploitable ; page de fichier exigée si le document l'impose -----------
CREATE TABLE corpus.citation (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  document_id        uuid NOT NULL REFERENCES corpus.source_document(id),
  file_page_from     integer CHECK (file_page_from >= 1),
  file_page_to       integer,
  printed_page_from  text CHECK (printed_page_from IS NULL OR length(btrim(printed_page_from)) > 0),
  printed_page_to    text CHECK (printed_page_to IS NULL OR length(btrim(printed_page_to)) > 0),
  article            text CHECK (article IS NULL OR length(btrim(article)) > 0),
  section            text CHECK (section IS NULL OR length(btrim(section)) > 0),
  locator            text CHECK (locator IS NULL OR length(btrim(locator)) > 0),
  excerpt            text CHECK (excerpt IS NULL OR length(btrim(excerpt)) > 0),
  extraction_method  text NOT NULL CHECK (extraction_method IN ('manual_transcription', 'pdf_text', 'ocr', 'ai_candidate')),
  CONSTRAINT citation_file_range CHECK (file_page_to IS NULL OR (file_page_from IS NOT NULL AND file_page_to >= file_page_from)),
  CONSTRAINT citation_printed_range CHECK (printed_page_to IS NULL OR printed_page_from IS NOT NULL),
  CONSTRAINT citation_has_locator CHECK (num_nonnulls(file_page_from, printed_page_from, article, section, locator) > 0)
);
CALL corpus.add_reviewed_columns('corpus.citation');

CREATE FUNCTION corpus.check_citation() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE d corpus.source_document%ROWTYPE;
BEGIN
  SELECT * INTO d FROM corpus.source_document WHERE id = NEW.document_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'Document % absent', NEW.document_id USING ERRCODE = '23503'; END IF;
  IF d.organization_id IS DISTINCT FROM NEW.organization_id THEN
    RAISE EXCEPTION 'Citation et document de portées différentes' USING ERRCODE = '23514';
  END IF;
  IF d.requires_file_page AND NEW.file_page_from IS NULL THEN
    RAISE EXCEPTION 'Ce document exige une page de fichier pour chaque citation' USING ERRCODE = '23514';
  END IF;
  IF d.rule_family <> 'regulatory' AND length(coalesce(NEW.excerpt, '')) > corpus.excerpt_limit() THEN
    RAISE EXCEPTION 'Extrait hors réglementaire limité à % caractères (règle interne)', corpus.excerpt_limit() USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER citation_check BEFORE INSERT OR UPDATE ON corpus.citation FOR EACH ROW EXECUTE FUNCTION corpus.check_citation();

-- Termes : glossaire, stades, structures, stations (stations liées à leur catalogue) ----------------------------
CREATE TABLE corpus.term (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  code                   text NOT NULL CHECK (code ~ '^[a-z][a-z0-9_]*$'),
  version                integer NOT NULL CHECK (version > 0),
  term_kind              text NOT NULL CHECK (term_kind IN ('stage', 'structure', 'station', 'treatment', 'other')),
  label_as_written       text NOT NULL CHECK (length(btrim(label_as_written)) > 0),
  definition_excerpt     text,
  vocabulary_document_id uuid REFERENCES corpus.source_document(id),
  citation_id            uuid NOT NULL REFERENCES corpus.citation(id),
  CONSTRAINT term_station_catalog CHECK (term_kind <> 'station' OR vocabulary_document_id IS NOT NULL)
);
CALL corpus.add_reviewed_columns('corpus.term');
CREATE UNIQUE INDEX term_natural ON corpus.term (coalesce(organization_id, '00000000-0000-0000-0000-000000000000'::uuid), code, version);

CREATE FUNCTION corpus.check_term() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE c corpus.citation%ROWTYPE;
BEGIN
  IF NEW.citation_id IS NULL THEN RETURN NEW; END IF;  -- la contrainte NOT NULL signale l'absence
  SELECT * INTO c FROM corpus.citation WHERE id = NEW.citation_id;
  IF c.organization_id IS DISTINCT FROM NEW.organization_id THEN
    RAISE EXCEPTION 'Terme et citation de portées différentes' USING ERRCODE = '23514';
  END IF;
  IF NEW.vocabulary_document_id IS NOT NULL AND c.document_id <> NEW.vocabulary_document_id THEN
    RAISE EXCEPTION 'La citation du terme doit appartenir à son document de vocabulaire (catalogue)' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER term_check BEFORE INSERT OR UPDATE ON corpus.term FOR EACH ROW EXECUTE FUNCTION corpus.check_term();

-- Contenu métier canonique (clés naturelles) ------------------------------------------------------------------
CREATE FUNCTION corpus.document_key(p_id uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT jsonb_build_object('issuer', issuer, 'code', document_code, 'edition', edition_as_written) FROM corpus.source_document WHERE id = p_id
$$;
CREATE FUNCTION corpus.citation_key(p_id uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT jsonb_build_object(
    'document', corpus.document_key(document_id),
    'file_pages', CASE WHEN file_page_from IS NULL THEN NULL ELSE jsonb_build_array(file_page_from, coalesce(file_page_to, file_page_from)) END,
    'printed_pages', CASE WHEN printed_page_from IS NULL THEN NULL ELSE jsonb_build_array(printed_page_from, coalesce(printed_page_to, printed_page_from)) END,
    'article', article, 'section', section, 'locator', locator, 'excerpt', excerpt)
  FROM corpus.citation WHERE id = p_id
$$;
CREATE FUNCTION corpus.territory_key(p_id uuid) RETURNS text LANGUAGE sql STABLE AS $$
  SELECT kind || ':' || code FROM ref.territory WHERE id = p_id
$$;
CREATE FUNCTION corpus.date_text(d date) RETURNS text LANGUAGE sql IMMUTABLE AS $$ SELECT to_char(d, 'YYYY-MM-DD') $$;

CREATE FUNCTION corpus.content_document(p_id uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT jsonb_build_object('spec', 'document-v1', 'family', d.rule_family, 'issuer', d.issuer, 'code', d.document_code, 'edition', d.edition_as_written,
    'type', d.document_type, 'title', d.title, 'publication_date', corpus.date_text(d.publication_date), 'approval_act_ref', d.approval_act_ref,
    'approval_date', corpus.date_text(d.approval_date), 'in_force_from', corpus.date_text(d.in_force_from), 'in_force_to', corpus.date_text(d.in_force_to),
    'legal_status', d.legal_status, 'parent', corpus.document_key(d.parent_document_id), 'supersedes', corpus.document_key(d.supersedes_document_id),
    'attachment_sha256', d.attachment_sha256, 'is_synthetic', d.is_synthetic, 'requires_file_page', d.requires_file_page,
    'territories', coalesce((SELECT jsonb_agg(corpus.territory_key(t.territory_id) ORDER BY corpus.territory_key(t.territory_id) COLLATE "C")
                               FROM corpus.document_territory t WHERE t.document_id = d.id), '[]'::jsonb))
  FROM corpus.source_document d WHERE d.id = p_id
$$;
CREATE FUNCTION corpus.content_citation(p_id uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT corpus.citation_key(p_id) || jsonb_build_object('spec', 'citation-v1', 'extraction_method', extraction_method) FROM corpus.citation WHERE id = p_id
$$;
CREATE FUNCTION corpus.content_term(p_id uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT jsonb_build_object('spec', 'term-v1', 'code', code, 'version', version, 'kind', term_kind, 'label', label_as_written, 'definition', definition_excerpt,
    'vocabulary', corpus.document_key(vocabulary_document_id), 'citation', corpus.citation_key(citation_id))
  FROM corpus.term WHERE id = p_id
$$;
CREATE FUNCTION corpus.content_species_group(p_id uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT jsonb_build_object('spec', 'species-group-v1', 'code', g.code, 'version', g.version, 'label', g.label, 'definition', g.definition, 'source_ref', g.source_ref,
    'members', coalesce((SELECT jsonb_agg(m.species_code ORDER BY m.species_code COLLATE "C") FROM ref.species_group_member m WHERE m.group_id = g.id), '[]'::jsonb))
  FROM ref.species_group g WHERE g.id = p_id
$$;

-- Prérequis d'activation (lèvent une erreur explicite) -----------------------------------------------------------
CREATE FUNCTION corpus.activation_check_document(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE d corpus.source_document%ROWTYPE; p corpus.source_document%ROWTYPE;
BEGIN
  SELECT * INTO d FROM corpus.source_document WHERE id = p_id;
  IF d.attachment_sha256 IS NULL THEN RAISE EXCEPTION 'Document sans fichier source (empreinte)' USING ERRCODE = '23514'; END IF;
  IF NOT EXISTS (SELECT 1 FROM corpus.document_territory WHERE document_id = p_id) THEN
    RAISE EXCEPTION 'Document sans territoire d''application' USING ERRCODE = '23514';
  END IF;
  IF d.parent_document_id IS NOT NULL THEN
    SELECT * INTO p FROM corpus.source_document WHERE id = d.parent_document_id;
    IF p.status <> 'ACTIVE' THEN RAISE EXCEPTION 'Document principal non ACTIVE' USING ERRCODE = '23514'; END IF;
    IF p.rule_family <> d.rule_family THEN RAISE EXCEPTION 'Annexe et document principal de familles différentes' USING ERRCODE = '23514'; END IF;
    IF p.organization_id IS DISTINCT FROM d.organization_id THEN RAISE EXCEPTION 'Annexe et document principal de portées différentes' USING ERRCODE = '23514'; END IF;
  END IF;
END $$;
CREATE FUNCTION corpus.activation_check_citation(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF (SELECT d.status FROM corpus.citation c JOIN corpus.source_document d ON d.id = c.document_id WHERE c.id = p_id) <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Citation d''un document non ACTIVE' USING ERRCODE = '23514';
  END IF;
END $$;
CREATE FUNCTION corpus.activation_check_term(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE t corpus.term%ROWTYPE;
BEGIN
  SELECT * INTO t FROM corpus.term WHERE id = p_id;
  IF (SELECT status FROM corpus.citation WHERE id = t.citation_id) <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Terme : citation non ACTIVE' USING ERRCODE = '23514';
  END IF;
  IF t.vocabulary_document_id IS NOT NULL AND (SELECT status FROM corpus.source_document WHERE id = t.vocabulary_document_id) <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Terme : document de vocabulaire non ACTIVE' USING ERRCODE = '23514';
  END IF;
END $$;
CREATE FUNCTION corpus.activation_check_species_group(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF (SELECT source_ref FROM ref.species_group WHERE id = p_id) IS NULL THEN
    RAISE EXCEPTION 'Groupe d''essences sans source' USING ERRCODE = '23514';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM ref.species_group_member WHERE group_id = p_id) THEN
    RAISE EXCEPTION 'Groupe d''essences sans membre' USING ERRCODE = '23514';
  END IF;
END $$;

INSERT INTO corpus.reviewed_kind (kind, table_name, needs_validation) VALUES
  ('document', 'corpus.source_document', true), ('citation', 'corpus.citation', false),
  ('term', 'corpus.term', true), ('species_group', 'ref.species_group', true);

-- Circuit de relecture : seul chemin des transitions ----------------------------------------------------------------
CREATE FUNCTION corpus.review(p_kind text, p_id uuid, p_action text, p_note text DEFAULT NULL) RETURNS text
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
  k corpus.reviewed_kind%ROWTYPE;
  v_org uuid; v_status text; v_rs text; v_tb uuid; v_cb uuid; v_new text; v_policy int; v_hash char(64);
  uid uuid := app.current_user_id();
  needs_note boolean := p_action IN ('reject', 'mark_ambiguous', 'request_changes');
BEGIN
  SELECT * INTO k FROM corpus.reviewed_kind WHERE kind = p_kind;
  IF NOT FOUND THEN RAISE EXCEPTION 'Type d''objet inconnu : %', p_kind USING ERRCODE = '22023'; END IF;
  IF uid IS NULL THEN RAISE EXCEPTION 'Aucun utilisateur dans le contexte' USING ERRCODE = '42501'; END IF;
  EXECUTE format('SELECT organization_id, status, review_status, transcribed_by, checked_by FROM %s WHERE id = $1 FOR UPDATE', k.table_name)
    INTO v_org, v_status, v_rs, v_tb, v_cb USING p_id;
  IF v_status IS NULL THEN RAISE EXCEPTION '% % absent', p_kind, p_id USING ERRCODE = '23503'; END IF;
  IF v_org IS NOT NULL AND v_org IS DISTINCT FROM app.current_org_id() THEN
    RAISE EXCEPTION 'Objet d''une autre organisation' USING ERRCODE = '42501';
  END IF;
  IF needs_note AND coalesce(length(btrim(p_note)), 0) = 0 THEN
    RAISE EXCEPTION 'Action % : note obligatoire', p_action USING ERRCODE = '23514';
  END IF;
  v_policy := corpus.policy_for(v_org);
  CASE p_action
    WHEN 'transcribe' THEN
      IF v_rs <> 'candidate' THEN RAISE EXCEPTION 'transcribe depuis %', v_rs USING ERRCODE = '23514'; END IF;
      IF NOT corpus.has_capability(v_org, 'transcriber') OR uid IS DISTINCT FROM v_tb THEN
        RAISE EXCEPTION 'Transcription : réservée au transcripteur habilité de l''objet' USING ERRCODE = '42501';
      END IF;
      v_new := 'transcribed';
      EXECUTE format('UPDATE %s SET review_status = $2, transcribed_at = now() WHERE id = $1', k.table_name) USING p_id, v_new;
    WHEN 'check' THEN
      IF v_rs <> 'transcribed' THEN RAISE EXCEPTION 'check depuis %', v_rs USING ERRCODE = '23514'; END IF;
      IF NOT corpus.has_capability(v_org, 'checker') THEN RAISE EXCEPTION 'Vérification : habilitation « checker » requise' USING ERRCODE = '42501'; END IF;
      IF uid = v_tb THEN RAISE EXCEPTION 'Vérification par le transcripteur interdite' USING ERRCODE = '42501'; END IF;
      v_new := 'checked';
      EXECUTE format('UPDATE %s SET review_status = $2, checked_by = $3, checked_at = now() WHERE id = $1', k.table_name) USING p_id, v_new, uid;
    WHEN 'request_changes' THEN
      IF v_rs <> 'checked' OR v_status <> 'DRAFT' THEN RAISE EXCEPTION 'request_changes depuis %', v_rs USING ERRCODE = '23514'; END IF;
      IF NOT (corpus.has_capability(v_org, 'checker') OR corpus.has_capability(v_org, 'validator')) THEN
        RAISE EXCEPTION 'Demande de correction : habilitation requise' USING ERRCODE = '42501';
      END IF;
      v_new := 'transcribed';
      EXECUTE format('UPDATE %s SET review_status = $2, checked_by = NULL, checked_at = NULL WHERE id = $1', k.table_name) USING p_id, v_new;
    WHEN 'validate' THEN
      IF NOT k.needs_validation THEN RAISE EXCEPTION '% : pas d''étape de validation (activation après vérification)', p_kind USING ERRCODE = '23514'; END IF;
      IF v_rs <> 'checked' THEN RAISE EXCEPTION 'validate depuis %', v_rs USING ERRCODE = '23514'; END IF;
      IF NOT corpus.has_capability(v_org, 'validator') THEN RAISE EXCEPTION 'Validation : habilitation « validator » requise' USING ERRCODE = '42501'; END IF;
      IF uid = v_tb THEN RAISE EXCEPTION 'Validation par le transcripteur interdite' USING ERRCODE = '42501'; END IF;
      IF v_policy = 3 AND uid = v_cb THEN RAISE EXCEPTION 'Politique à 3 personnes : le validateur doit différer du vérificateur' USING ERRCODE = '42501'; END IF;
      v_new := 'validated';
      EXECUTE format('UPDATE %s SET review_status = $2, validated_by = $3, validated_at = now(), review_policy_applied = $4 WHERE id = $1', k.table_name) USING p_id, v_new, uid, v_policy;
    WHEN 'reject', 'mark_ambiguous' THEN
      IF v_rs NOT IN ('candidate', 'transcribed', 'checked') OR v_status <> 'DRAFT' THEN RAISE EXCEPTION '% depuis %', p_action, v_rs USING ERRCODE = '23514'; END IF;
      IF NOT (corpus.has_capability(v_org, 'checker') OR corpus.has_capability(v_org, 'validator')) THEN
        RAISE EXCEPTION '% : habilitation requise', p_action USING ERRCODE = '42501';
      END IF;
      v_new := CASE p_action WHEN 'reject' THEN 'rejected' ELSE 'ambiguous' END;
      EXECUTE format('UPDATE %s SET review_status = $2 WHERE id = $1', k.table_name) USING p_id, v_new;
    WHEN 'activate' THEN
      IF v_status <> 'DRAFT' THEN RAISE EXCEPTION 'Activation depuis %', v_status USING ERRCODE = '23514'; END IF;
      IF v_rs <> (CASE WHEN k.needs_validation THEN 'validated' ELSE 'checked' END) THEN
        RAISE EXCEPTION 'Activation impossible : relecture « % »', v_rs USING ERRCODE = '23514';
      END IF;
      IF NOT corpus.has_capability(v_org, CASE WHEN k.needs_validation THEN 'validator' ELSE 'checker' END) THEN
        RAISE EXCEPTION 'Activation : habilitation requise' USING ERRCODE = '42501';
      END IF;
      EXECUTE format('SELECT corpus.activation_check_%s($1)', p_kind) USING p_id;
      EXECUTE format('SELECT corpus.content_hash(corpus.content_%s($1))', p_kind) INTO v_hash USING p_id;
      IF to_regprocedure('corpus.check_promotion_target(text,uuid,character)') IS NOT NULL THEN
        EXECUTE 'SELECT corpus.check_promotion_target($1, $2, $3)' USING p_kind, p_id, v_hash;
      END IF;
      EXECUTE format('UPDATE %s SET status = ''ACTIVE'', content_hash = $2, activated_at = now() WHERE id = $1', k.table_name) USING p_id, v_hash;
      v_new := v_rs;
    WHEN 'archive' THEN
      IF v_status <> 'ACTIVE' THEN RAISE EXCEPTION 'Archivage depuis %', v_status USING ERRCODE = '23514'; END IF;
      IF NOT corpus.has_capability(v_org, 'validator') THEN RAISE EXCEPTION 'Archivage : habilitation « validator » requise' USING ERRCODE = '42501'; END IF;
      EXECUTE format('UPDATE %s SET status = ''ARCHIVED'', archived_at = now() WHERE id = $1', k.table_name) USING p_id;
      v_new := v_rs;
    ELSE
      RAISE EXCEPTION 'Action inconnue : %', p_action USING ERRCODE = '22023';
  END CASE;
  INSERT INTO corpus.review_event (object_kind, object_id, organization_id, action, from_status, to_status, actor_id, review_policy, note)
  VALUES (p_kind, p_id, v_org, p_action, v_rs || '/' || v_status, v_new, uid, v_policy, p_note);
  RETURN v_new;
END $$;
REVOKE ALL ON FUNCTION corpus.review(text, uuid, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION corpus.review(text, uuid, text, text), corpus.grant_platform_capability(uuid, text, text),
                          corpus.has_capability(uuid, text), corpus.can_review_scope(uuid), corpus.policy_for(uuid),
                          corpus.canonical_json(jsonb), corpus.content_hash(jsonb), corpus.normalize_decimal(numeric), corpus.excerpt_limit() TO foret_app;

RESET ROLE;
