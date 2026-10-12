-- 0005b — Frontière d'identité OIDC.
--
-- Chaîne imposée :
--   token OIDC vérifié côté serveur (API, Phase B)
--   → (issuer, subject) du token
--   → résolution interne de core.app_user
--   → contrôle utilisateur actif + appartenance active + organisation non archivée
--   → organisation sélectionnée → transaction → contexte PostgreSQL.
--
-- Le rôle applicatif ne peut plus fournir un user_id : app.set_context(uuid, uuid) lui est retiré.
-- Seule app.set_context_for_subject(issuer, subject, organisation) lui reste accessible.
-- La base ne vérifie pas la signature du token : c'est la responsabilité exclusive de l'API,
-- qui ne doit transmettre que l'issuer et le subject extraits d'un token vérifié.

SET ROLE foret_owner;

ALTER TABLE core.app_user ADD COLUMN auth_issuer text;
ALTER TABLE core.app_user DROP CONSTRAINT app_user_auth_subject_key;
ALTER TABLE core.app_user ADD CONSTRAINT app_user_identity_uq UNIQUE (auth_issuer, auth_subject);
ALTER TABLE core.app_user ADD CONSTRAINT app_user_identity_pair CHECK ((auth_issuer IS NULL) = (auth_subject IS NULL));

CREATE FUNCTION app.set_context_for_subject(p_issuer text, p_subject text, p_organization_id uuid)
  RETURNS TABLE (user_id uuid, role core.member_role)
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
  v_user core.app_user%ROWTYPE;
  v_role core.member_role;
BEGIN
  IF p_issuer IS NULL OR p_subject IS NULL OR length(p_issuer) = 0 OR length(p_subject) = 0 THEN
    RAISE EXCEPTION 'Identité incomplète' USING ERRCODE = '42501';
  END IF;
  SELECT * INTO v_user FROM core.app_user u WHERE u.auth_issuer = p_issuer AND u.auth_subject = p_subject;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Identité inconnue' USING ERRCODE = '42501';
  END IF;
  IF v_user.disabled_at IS NOT NULL THEN
    RAISE EXCEPTION 'Utilisateur désactivé' USING ERRCODE = '42501';
  END IF;
  v_role := app.set_context(v_user.id, p_organization_id);  -- contrôle appartenance, révocation, archivage
  user_id := v_user.id;
  role := v_role;
  RETURN NEXT;
END $$;

REVOKE ALL ON FUNCTION app.set_context_for_subject(text, text, uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION app.set_context_for_subject(text, text, uuid) TO foret_app;

-- Le rôle applicatif ne peut plus choisir un user_id.
REVOKE EXECUTE ON FUNCTION app.set_context(uuid, uuid) FROM foret_app;

RESET ROLE;
