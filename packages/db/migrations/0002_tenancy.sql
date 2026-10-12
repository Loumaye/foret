-- 0002 — Multi-organisation, utilisateurs, appartenances, contexte d'exécution, RLS.
--
-- Authentification : déléguée à un fournisseur d'identité (OIDC) en Phase B.
-- La base ne stocke aucun mot de passe : seulement l'identifiant stable du sujet (`auth_subject`).
--
-- Contexte : l'API ouvre une transaction, appelle app.set_context(user, org), puis travaille.
-- Le contexte est stocké dans app.session_context (écriture réservée à app.set_context,
-- SECURITY DEFINER) et lié à la transaction courante : un `set_config` forgé par le rôle
-- applicatif ne donne accès à rien, et le contexte disparaît en fin de transaction.

SET ROLE foret_owner;

CREATE TYPE core.member_role AS ENUM ('platform_admin', 'manager', 'collaborator', 'owner', 'read_only');

CREATE TABLE core.organization (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name        text NOT NULL CHECK (length(btrim(name)) > 0),
  legal_id    text,
  created_at  timestamptz NOT NULL DEFAULT now(),
  archived_at timestamptz
);

CREATE TABLE core.app_user (
  id                uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email             citext NOT NULL UNIQUE,
  display_name      text NOT NULL,
  auth_subject      text UNIQUE,
  is_platform_admin boolean NOT NULL DEFAULT false,
  created_at        timestamptz NOT NULL DEFAULT now(),
  disabled_at       timestamptz
);

CREATE TABLE core.membership (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES core.organization(id),
  user_id         uuid NOT NULL REFERENCES core.app_user(id),
  role            core.member_role NOT NULL,
  created_at      timestamptz NOT NULL DEFAULT now(),
  revoked_at      timestamptz
);
CREATE UNIQUE INDEX membership_active_uq ON core.membership (organization_id, user_id) WHERE revoked_at IS NULL;

-- Contexte de transaction ----------------------------------------------------
CREATE UNLOGGED TABLE app.session_context (
  backend_pid     integer PRIMARY KEY,
  xact_id         xid8 NOT NULL,
  user_id         uuid NOT NULL,
  organization_id uuid NOT NULL,
  role            core.member_role NOT NULL,
  set_at          timestamptz NOT NULL DEFAULT now()
);
REVOKE ALL ON app.session_context FROM PUBLIC;

CREATE FUNCTION app.set_context(p_user_id uuid, p_organization_id uuid) RETURNS core.member_role
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
  v_role core.member_role;
BEGIN
  SELECT m.role INTO v_role
    FROM core.membership m
    JOIN core.app_user u ON u.id = m.user_id
    JOIN core.organization o ON o.id = m.organization_id
   WHERE m.user_id = p_user_id AND m.organization_id = p_organization_id
     AND m.revoked_at IS NULL AND u.disabled_at IS NULL AND o.archived_at IS NULL;
  IF v_role IS NULL THEN
    RAISE EXCEPTION 'Aucune appartenance active de l''utilisateur % à l''organisation %', p_user_id, p_organization_id
      USING ERRCODE = '42501';
  END IF;
  DELETE FROM app.session_context WHERE backend_pid = pg_backend_pid();
  INSERT INTO app.session_context (backend_pid, xact_id, user_id, organization_id, role)
  VALUES (pg_backend_pid(), pg_current_xact_id(), p_user_id, p_organization_id, v_role);
  RETURN v_role;
END $$;

CREATE FUNCTION app.clear_context() RETURNS void
  LANGUAGE sql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  DELETE FROM app.session_context WHERE backend_pid = pg_backend_pid();
$$;

-- Lecteurs : ne renvoient une valeur que pour la transaction qui a appelé set_context.
CREATE FUNCTION app.current_org_id() RETURNS uuid
  LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT organization_id FROM app.session_context
   WHERE backend_pid = pg_backend_pid() AND xact_id = pg_current_xact_id_if_assigned();
$$;

CREATE FUNCTION app.current_user_id() RETURNS uuid
  LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT user_id FROM app.session_context
   WHERE backend_pid = pg_backend_pid() AND xact_id = pg_current_xact_id_if_assigned();
$$;

CREATE FUNCTION app.current_member_role() RETURNS core.member_role
  LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT role FROM app.session_context
   WHERE backend_pid = pg_backend_pid() AND xact_id = pg_current_xact_id_if_assigned();
$$;

CREATE FUNCTION app.can_write() RETURNS boolean
  LANGUAGE sql STABLE SET search_path = pg_catalog, pg_temp AS $$
  SELECT coalesce(app.current_member_role() IN ('platform_admin', 'manager', 'collaborator'), false);
$$;

CREATE FUNCTION app.can_manage() RETURNS boolean
  LANGUAGE sql STABLE SET search_path = pg_catalog, pg_temp AS $$
  SELECT coalesce(app.current_member_role() IN ('platform_admin', 'manager'), false);
$$;

REVOKE ALL ON FUNCTION app.set_context(uuid, uuid), app.clear_context(), app.current_org_id(), app.current_user_id(),
  app.current_member_role(), app.can_write(), app.can_manage() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.set_context(uuid, uuid), app.clear_context(), app.current_org_id(), app.current_user_id(),
  app.current_member_role(), app.can_write(), app.can_manage() TO foret_app;

-- RLS ------------------------------------------------------------------------
GRANT SELECT ON core.organization TO foret_app;
GRANT SELECT ON core.membership TO foret_app;
GRANT SELECT ON core.app_user TO foret_app;

ALTER TABLE core.organization ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.organization FORCE ROW LEVEL SECURITY;
CREATE POLICY organization_read ON core.organization FOR SELECT TO foret_app
  USING (id = app.current_org_id());

ALTER TABLE core.membership ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.membership FORCE ROW LEVEL SECURITY;
CREATE POLICY membership_read ON core.membership FOR SELECT TO foret_app
  USING (organization_id = app.current_org_id());

-- Utilisateurs : visibles seulement s'ils sont membres de l'organisation courante.
ALTER TABLE core.app_user ENABLE ROW LEVEL SECURITY;
ALTER TABLE core.app_user FORCE ROW LEVEL SECURITY;
CREATE POLICY app_user_read ON core.app_user FOR SELECT TO foret_app
  USING (id IN (SELECT m.user_id FROM core.membership m WHERE m.organization_id = app.current_org_id()));

-- Le propriétaire des tables (migrations, administration) garde un accès complet malgré FORCE.
CREATE POLICY owner_all ON core.organization FOR ALL TO foret_owner USING (true) WITH CHECK (true);
CREATE POLICY owner_all ON core.membership FOR ALL TO foret_owner USING (true) WITH CHECK (true);
CREATE POLICY owner_all ON core.app_user FOR ALL TO foret_owner USING (true) WITH CHECK (true);

RESET ROLE;
