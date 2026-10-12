-- Outils de test (jamais dans les migrations). Chaque contrôle émet une NOTICE « CHECK {json} »
-- contenant la requête exécutée, le rôle, l'organisation de contexte, l'attendu, l'obtenu et le verdict.
CREATE SCHEMA th;
GRANT USAGE ON SCHEMA th TO foret_app, foret_owner;

CREATE FUNCTION th.report(p_id text, p_title text, p_query text, p_expected text, p_obtained text) RETURNS void
  LANGUAGE plpgsql AS $$
BEGIN
  RAISE NOTICE 'CHECK %', json_build_object(
    'id', p_id, 'title', p_title, 'input', p_query,
    'role', current_user, 'context_org', app.current_org_id(), 'context_role', app.current_member_role(),
    'expected', p_expected, 'obtained', p_obtained,
    'verdict', CASE WHEN p_expected IS NOT DISTINCT FROM p_obtained THEN 'PASS' ELSE 'FAIL' END)::text;
END $$;

-- Exécute une requête renvoyant une valeur ; une erreur est rapportée comme « ERROR <SQLSTATE> ».
CREATE FUNCTION th.expect_value(p_id text, p_title text, p_query text, p_expected text) RETURNS void
  LANGUAGE plpgsql AS $$
DECLARE v text;
BEGIN
  BEGIN
    EXECUTE p_query INTO v;
  EXCEPTION WHEN OTHERS THEN
    v := 'ERROR ' || SQLSTATE;
  END;
  PERFORM th.report(p_id, p_title, p_query, p_expected, v);
END $$;

-- Exécute une instruction qui doit échouer avec le SQLSTATE attendu (effets annulés dans tous les cas).
CREATE FUNCTION th.expect_error(p_id text, p_title text, p_stmt text, p_sqlstate text) RETURNS void
  LANGUAGE plpgsql AS $$
DECLARE v text;
BEGIN
  BEGIN
    EXECUTE p_stmt;
    v := 'NO_ERROR';
  EXCEPTION WHEN OTHERS THEN
    v := 'ERROR ' || SQLSTATE;
  END;
  PERFORM th.report(p_id, p_title, p_stmt, 'ERROR ' || p_sqlstate, v);
END $$;

GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA th TO foret_app, foret_owner;
