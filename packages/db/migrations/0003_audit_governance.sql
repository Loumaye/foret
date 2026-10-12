-- 0003 — Journal d'audit (ajout seul), journal d'accès, exports, conservation, suppression.

SET ROLE foret_owner;

-- Audit ----------------------------------------------------------------------
CREATE TABLE audit.audit_event (
  id              bigint GENERATED ALWAYS AS IDENTITY,
  occurred_at     timestamptz NOT NULL DEFAULT now(),
  organization_id uuid,
  actor_user_id   uuid,
  table_schema    text NOT NULL,
  table_name      text NOT NULL,
  row_id          text,
  operation       text NOT NULL CHECK (operation IN ('INSERT', 'UPDATE', 'DELETE')),
  old_row         jsonb,
  new_row         jsonb,
  reason          text,
  PRIMARY KEY (id, occurred_at)
) PARTITION BY RANGE (occurred_at);

-- Chaque partition porte aussi la RLS (défense en profondeur si une partition était lue directement).
-- Le trigger d'immuabilité, défini sur la table mère, est cloné automatiquement sur chaque partition.
CREATE FUNCTION audit.secure_partition(p_name text) RETURNS void
  LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE format('ALTER TABLE audit.%I ENABLE ROW LEVEL SECURITY', p_name);
  EXECUTE format('ALTER TABLE audit.%I FORCE ROW LEVEL SECURITY', p_name);
  EXECUTE format('CREATE POLICY audit_read ON audit.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage())', p_name);
  EXECUTE format('CREATE POLICY audit_owner ON audit.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', p_name);
END $$;

-- Création de partitions mensuelles (appelée par une tâche planifiée en Phase B).
CREATE FUNCTION audit.ensure_month_partition(p_month date) RETURNS text
  LANGUAGE plpgsql AS $$
DECLARE
  v_start date := date_trunc('month', p_month)::date;
  v_name  text := format('audit_event_%s', to_char(v_start, 'YYYY_MM'));
BEGIN
  IF to_regclass('audit.' || v_name) IS NULL THEN
    EXECUTE format('CREATE TABLE audit.%I PARTITION OF audit.audit_event FOR VALUES FROM (%L) TO (%L)',
                   v_name, v_start, (v_start + interval '1 month')::date);
    PERFORM audit.secure_partition(v_name);
  END IF;
  RETURN v_name;
END $$;

-- Motif optionnel d'une modification : SELECT set_config('app.change_reason', '…', true) avant l'écriture.
CREATE FUNCTION audit.capture() RETURNS trigger
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
  v_old jsonb := CASE WHEN TG_OP IN ('UPDATE', 'DELETE') THEN to_jsonb(OLD) END;
  v_new jsonb := CASE WHEN TG_OP IN ('INSERT', 'UPDATE') THEN to_jsonb(NEW) END;
  v_row jsonb := coalesce(v_new, v_old);
BEGIN
  INSERT INTO audit.audit_event (organization_id, actor_user_id, table_schema, table_name, row_id, operation, old_row, new_row, reason)
  VALUES (
    coalesce((v_row ->> 'organization_id')::uuid, CASE WHEN TG_TABLE_NAME = 'organization' THEN (v_row ->> 'id')::uuid END),
    app.current_user_id(),
    TG_TABLE_SCHEMA, TG_TABLE_NAME, v_row ->> 'id', TG_OP, v_old, v_new,
    nullif(current_setting('app.change_reason', true), '')
  );
  RETURN NULL;
END $$;

-- Immuabilité : aucune modification ni suppression, y compris par le propriétaire.
CREATE FUNCTION audit.forbid_mutation() RETURNS trigger
  LANGUAGE plpgsql AS $$
BEGIN
  RAISE EXCEPTION 'Le journal % est en ajout seul', TG_TABLE_NAME USING ERRCODE = '42501';
END $$;

CREATE TRIGGER audit_event_immutable BEFORE UPDATE OR DELETE ON audit.audit_event
  FOR EACH ROW EXECUTE FUNCTION audit.forbid_mutation();

ALTER TABLE audit.audit_event ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit.audit_event FORCE ROW LEVEL SECURITY;
CREATE POLICY audit_read ON audit.audit_event FOR SELECT TO foret_app
  USING (organization_id = app.current_org_id() AND app.can_manage());
CREATE POLICY audit_owner ON audit.audit_event FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT ON audit.audit_event TO foret_app;

CREATE TABLE audit.audit_event_default PARTITION OF audit.audit_event DEFAULT;
SELECT audit.secure_partition('audit_event_default');

CREATE TRIGGER organization_audit AFTER INSERT OR UPDATE OR DELETE ON core.organization FOR EACH ROW EXECUTE FUNCTION audit.capture();
CREATE TRIGGER membership_audit AFTER INSERT OR UPDATE OR DELETE ON core.membership FOR EACH ROW EXECUTE FUNCTION audit.capture();

-- Journal d'accès ------------------------------------------------------------
CREATE TABLE gov.access_log (
  id              bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  occurred_at     timestamptz NOT NULL DEFAULT now(),
  organization_id uuid NOT NULL REFERENCES core.organization(id),
  user_id         uuid NOT NULL REFERENCES core.app_user(id),
  action          text NOT NULL CHECK (action IN ('read', 'download', 'export', 'api_call', 'print')),
  entity_type     text NOT NULL,
  entity_id       text,
  channel         text NOT NULL CHECK (channel IN ('ui', 'api', 'export', 'job'))
);
CREATE TRIGGER access_log_immutable BEFORE UPDATE OR DELETE ON gov.access_log FOR EACH ROW EXECUTE FUNCTION audit.forbid_mutation();

CREATE FUNCTION gov.log_access(p_action text, p_entity_type text, p_entity_id text, p_channel text) RETURNS bigint
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
  v_id bigint;
BEGIN
  IF app.current_org_id() IS NULL THEN
    RAISE EXCEPTION 'Contexte d''organisation absent' USING ERRCODE = '42501';
  END IF;
  INSERT INTO gov.access_log (organization_id, user_id, action, entity_type, entity_id, channel)
  VALUES (app.current_org_id(), app.current_user_id(), p_action, p_entity_type, p_entity_id, p_channel)
  RETURNING id INTO v_id;
  RETURN v_id;
END $$;
REVOKE ALL ON FUNCTION gov.log_access(text, text, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION gov.log_access(text, text, text, text) TO foret_app;

ALTER TABLE gov.access_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE gov.access_log FORCE ROW LEVEL SECURITY;
CREATE POLICY access_log_read ON gov.access_log FOR SELECT TO foret_app
  USING (organization_id = app.current_org_id() AND app.can_manage());
CREATE POLICY access_log_owner ON gov.access_log FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT ON gov.access_log TO foret_app;

-- Exports --------------------------------------------------------------------
CREATE TABLE gov.data_export (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES core.organization(id),
  requested_by    uuid NOT NULL REFERENCES core.app_user(id),
  scope           jsonb NOT NULL,
  format          text NOT NULL CHECK (format IN ('json_full', 'csv', 'geojson', 'docx', 'pdf')),
  status          text NOT NULL DEFAULT 'requested' CHECK (status IN ('requested', 'running', 'ready', 'expired', 'failed')),
  sha256          char(64) CHECK (sha256 ~ '^[0-9a-f]{64}$'),
  attachment_id   uuid,
  requested_at    timestamptz NOT NULL DEFAULT now(),
  expires_at      timestamptz
);

-- Conservation : durées fixées par l'organisation, aucune valeur par défaut.
CREATE TABLE gov.retention_policy (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES core.organization(id),
  data_class      text NOT NULL,
  duration_months integer NOT NULL CHECK (duration_months > 0),
  action          text NOT NULL CHECK (action IN ('archive', 'anonymize', 'delete')),
  legal_basis     text NOT NULL CHECK (length(btrim(legal_basis)) > 0),
  created_at      timestamptz NOT NULL DEFAULT now(),
  UNIQUE (organization_id, data_class)
);

CREATE TABLE gov.deletion_request (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES core.organization(id),
  requested_by    uuid NOT NULL REFERENCES core.app_user(id),
  scope           jsonb NOT NULL,
  legal_basis     text NOT NULL,
  status          text NOT NULL DEFAULT 'requested' CHECK (status IN ('requested', 'approved', 'rejected', 'executed')),
  approved_by     uuid REFERENCES core.app_user(id),
  executed_at     timestamptz,
  proof_hash      char(64) CHECK (proof_hash ~ '^[0-9a-f]{64}$'),
  created_at      timestamptz NOT NULL DEFAULT now(),
  CHECK (status <> 'executed' OR (approved_by IS NOT NULL AND executed_at IS NOT NULL AND proof_hash IS NOT NULL)),
  CHECK (approved_by IS NULL OR approved_by <> requested_by)
);

DO $$
DECLARE t text;
BEGIN
  FOREACH t IN ARRAY ARRAY['data_export', 'retention_policy', 'deletion_request'] LOOP
    EXECUTE format('ALTER TABLE gov.%I ENABLE ROW LEVEL SECURITY', t);
    EXECUTE format('ALTER TABLE gov.%I FORCE ROW LEVEL SECURITY', t);
    EXECUTE format('CREATE POLICY tenant_read ON gov.%I FOR SELECT TO foret_app USING (organization_id = app.current_org_id())', t);
    EXECUTE format('CREATE POLICY tenant_insert ON gov.%I FOR INSERT TO foret_app WITH CHECK (organization_id = app.current_org_id() AND app.can_manage())', t);
    EXECUTE format('CREATE POLICY tenant_update ON gov.%I FOR UPDATE TO foret_app USING (organization_id = app.current_org_id() AND app.can_manage()) WITH CHECK (organization_id = app.current_org_id())', t);
    EXECUTE format('CREATE POLICY owner_all ON gov.%I FOR ALL TO foret_owner USING (true) WITH CHECK (true)', t);
    EXECUTE format('GRANT SELECT, INSERT, UPDATE ON gov.%I TO foret_app', t);
    EXECUTE format('CREATE TRIGGER %I AFTER INSERT OR UPDATE OR DELETE ON gov.%I FOR EACH ROW EXECUTE FUNCTION audit.capture()', t || '_audit', t);
  END LOOP;
END $$;

RESET ROLE;
