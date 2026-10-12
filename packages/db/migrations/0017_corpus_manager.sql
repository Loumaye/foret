-- 0017 — Décisions du gestionnaire, conflits de conformité, promotion organisation → plateforme (étape 5A).
-- Une décision du gestionnaire est toujours enregistrée (auteur, date, motif). Un conflit de conformité naît
-- UNIQUEMENT d'une relation humaine explicite `contradicts_regulatory` ; la base ne détecte aucune contradiction
-- sémantique et ne neutralise jamais une règle réglementaire. Aucune donnée réelle.

SET ROLE foret_owner;

-- Décisions du gestionnaire ------------------------------------------------------------------------------------
CREATE TABLE corpus.manager_decision (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id uuid NOT NULL REFERENCES core.organization(id),
  property_id     uuid,
  rule_version_id uuid NOT NULL UNIQUE REFERENCES corpus.rule_version(id),
  decided_by      uuid NOT NULL REFERENCES core.app_user(id),
  decided_at      timestamptz NOT NULL DEFAULT now(),
  motive          text NOT NULL CHECK (length(btrim(motive)) > 0),
  superseded_at   timestamptz,
  superseded_note text,
  FOREIGN KEY (property_id, organization_id) REFERENCES core.property (id, organization_id),
  CHECK ((superseded_at IS NULL) = (superseded_note IS NULL))
);
CREATE FUNCTION corpus.guard_manager_decision() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' OR current_user <> 'foret_owner'
     OR to_jsonb(NEW) - ARRAY['superseded_at', 'superseded_note'] <> to_jsonb(OLD) - ARRAY['superseded_at', 'superseded_note']
     OR OLD.superseded_at IS NOT NULL THEN
    RAISE EXCEPTION 'Décision du gestionnaire : seul le remplacement (une fois) est permis' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER manager_decision_guard BEFORE UPDATE OR DELETE ON corpus.manager_decision FOR EACH ROW EXECUTE FUNCTION corpus.guard_manager_decision();
ALTER TABLE corpus.manager_decision ENABLE ROW LEVEL SECURITY;
ALTER TABLE corpus.manager_decision FORCE ROW LEVEL SECURITY;
CREATE POLICY read_org ON corpus.manager_decision FOR SELECT TO foret_app USING (organization_id = app.current_org_id());
CREATE POLICY owner_all ON corpus.manager_decision FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT ON corpus.manager_decision TO foret_app;
CREATE TRIGGER manager_decision_audit AFTER INSERT OR UPDATE OR DELETE ON corpus.manager_decision FOR EACH ROW EXECUTE FUNCTION audit.capture();

-- Enregistre une décision : règle de famille manager_decision (créée si besoin), version ACTIVE « decided »,
-- décision liée. Aucune relecture à deux personnes : c'est la décision propre du gestionnaire, signée par lui.
CREATE FUNCTION corpus.record_manager_decision(p_rule_code text, p_property_id uuid, p_statement text, p_motive text, p_effective_from date)
  RETURNS uuid LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE uid uuid := app.current_user_id(); org uuid := app.current_org_id(); rid uuid; vid uuid; did uuid; nv int;
BEGIN
  IF uid IS NULL OR NOT app.can_manage() THEN RAISE EXCEPTION 'Décision du gestionnaire : réservée aux managers' USING ERRCODE = '42501'; END IF;
  IF coalesce(length(btrim(p_motive)), 0) = 0 THEN RAISE EXCEPTION 'Décision du gestionnaire : motif obligatoire' USING ERRCODE = '23514'; END IF;
  IF p_effective_from IS NULL THEN RAISE EXCEPTION 'Décision du gestionnaire : date d''effet obligatoire' USING ERRCODE = '23514'; END IF;
  SELECT id INTO rid FROM corpus.rule WHERE organization_id = org AND code = p_rule_code;
  IF rid IS NULL THEN
    INSERT INTO corpus.rule (code, scope, organization_id, rule_family, created_by) VALUES (p_rule_code, 'organization', org, 'manager_decision', uid) RETURNING id INTO rid;
  ELSIF (SELECT rule_family FROM corpus.rule WHERE id = rid) <> 'manager_decision' THEN
    RAISE EXCEPTION 'Code % : règle existante d''une autre famille', p_rule_code USING ERRCODE = '23514';
  END IF;
  SELECT coalesce(max(version), 0) + 1 INTO nv FROM corpus.rule_version WHERE rule_id = rid;
  INSERT INTO corpus.rule_version (rule_id, version, rule_family, normative_force, rule_kind, statement_as_written, effective_from,
                                   species_scope_mode, stage_scope_mode, station_scope_mode, condition, scope, organization_id, transcribed_by, transcribed_at)
  VALUES (rid, nv, 'manager_decision', 'manager_choice', 'other', p_statement, p_effective_from, 'all', 'all', 'not_restricted', '{}', 'organization', org, uid, now())
  RETURNING id INTO vid;
  UPDATE corpus.rule_version SET review_status = 'decided', status = 'ACTIVE', activated_at = now(),
         content_hash = corpus.content_hash(corpus.content_rule_version(vid)) WHERE id = vid;
  INSERT INTO corpus.manager_decision (organization_id, property_id, rule_version_id, decided_by, motive)
  VALUES (org, p_property_id, vid, uid, p_motive) RETURNING id INTO did;
  INSERT INTO corpus.review_event (object_kind, object_id, organization_id, action, from_status, to_status, actor_id, note)
  VALUES ('rule_version', vid, org, 'decide', NULL, 'decided', uid, p_motive);
  RETURN did;
END $$;

CREATE FUNCTION corpus.supersede_manager_decision(p_id uuid, p_note text) RETURNS void
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF NOT app.can_manage() OR NOT EXISTS (SELECT 1 FROM corpus.manager_decision WHERE id = p_id AND organization_id = app.current_org_id()) THEN
    RAISE EXCEPTION 'Remplacement : réservé aux managers de l''organisation' USING ERRCODE = '42501';
  END IF;
  IF coalesce(length(btrim(p_note)), 0) = 0 THEN RAISE EXCEPTION 'Remplacement : motif obligatoire' USING ERRCODE = '23514'; END IF;
  UPDATE corpus.manager_decision SET superseded_at = now(), superseded_note = p_note WHERE id = p_id;
END $$;

-- Conflits de conformité -------------------------------------------------------------------------------------
CREATE TABLE corpus.conformity_conflict (
  id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  organization_id       uuid NOT NULL REFERENCES core.organization(id),
  relation_id           uuid NOT NULL UNIQUE REFERENCES corpus.rule_relation(id),
  manager_decision_id   uuid NOT NULL REFERENCES corpus.manager_decision(id),
  regulatory_version_id uuid NOT NULL REFERENCES corpus.rule_version(id),
  status                text NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'acknowledged', 'closed')),
  opened_at             timestamptz NOT NULL DEFAULT now(),
  acknowledged_by       uuid REFERENCES core.app_user(id),
  acknowledged_at       timestamptz,
  acknowledged_note     text,
  closed_at             timestamptz,
  closed_reason         text CHECK (closed_reason IS NULL OR closed_reason IN ('decision_superseded', 'regulatory_version_archived', 'regulatory_version_closed')),
  CHECK ((status = 'closed') = (closed_at IS NOT NULL AND closed_reason IS NOT NULL)),
  CHECK ((acknowledged_at IS NULL) = (acknowledged_by IS NULL) AND (acknowledged_at IS NULL) = (acknowledged_note IS NULL))
);
CREATE FUNCTION corpus.guard_conflict() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
  IF TG_OP = 'DELETE' THEN RAISE EXCEPTION 'Conflit de conformité : suppression interdite' USING ERRCODE = '23514'; END IF;
  IF current_user <> 'foret_owner'
     OR to_jsonb(NEW) - ARRAY['status', 'acknowledged_by', 'acknowledged_at', 'acknowledged_note', 'closed_at', 'closed_reason']
        <> to_jsonb(OLD) - ARRAY['status', 'acknowledged_by', 'acknowledged_at', 'acknowledged_note', 'closed_at', 'closed_reason']
     OR OLD.status = 'closed'
     OR NOT ((OLD.status = 'open' AND NEW.status IN ('acknowledged', 'closed')) OR (OLD.status = 'acknowledged' AND NEW.status = 'closed'))
     OR (OLD.acknowledged_at IS NOT NULL AND NEW.acknowledged_at IS DISTINCT FROM OLD.acknowledged_at) THEN
    RAISE EXCEPTION 'Conflit de conformité : transition interdite' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER conformity_conflict_guard BEFORE UPDATE OR DELETE ON corpus.conformity_conflict FOR EACH ROW EXECUTE FUNCTION corpus.guard_conflict();
ALTER TABLE corpus.conformity_conflict ENABLE ROW LEVEL SECURITY;
ALTER TABLE corpus.conformity_conflict FORCE ROW LEVEL SECURITY;
CREATE POLICY read_org ON corpus.conformity_conflict FOR SELECT TO foret_app USING (organization_id = app.current_org_id());
CREATE POLICY owner_all ON corpus.conformity_conflict FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT ON corpus.conformity_conflict TO foret_app;
CREATE TRIGGER conformity_conflict_audit AFTER INSERT OR UPDATE OR DELETE ON corpus.conformity_conflict FOR EACH ROW EXECUTE FUNCTION audit.capture();

-- Ouverture : à partir de la relation humaine seulement.
CREATE FUNCTION corpus.open_conflict() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE d corpus.manager_decision%ROWTYPE;
BEGIN
  SELECT * INTO d FROM corpus.manager_decision WHERE rule_version_id = NEW.from_version_id;
  IF NOT FOUND THEN RAISE EXCEPTION 'contradicts_regulatory : la version source n''est pas une décision enregistrée' USING ERRCODE = '23514'; END IF;
  INSERT INTO corpus.conformity_conflict (organization_id, relation_id, manager_decision_id, regulatory_version_id)
  VALUES (d.organization_id, NEW.id, d.id, NEW.to_version_id);
  RETURN NEW;
END $$;
CREATE TRIGGER rule_relation_opens_conflict AFTER INSERT ON corpus.rule_relation FOR EACH ROW
  WHEN (NEW.relation = 'contradicts_regulatory') EXECUTE FUNCTION corpus.open_conflict();

CREATE FUNCTION corpus.acknowledge_conflict(p_id uuid, p_note text) RETURNS void
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF NOT app.can_manage() OR NOT EXISTS (SELECT 1 FROM corpus.conformity_conflict WHERE id = p_id AND organization_id = app.current_org_id()) THEN
    RAISE EXCEPTION 'Accusé de réception : réservé aux managers de l''organisation' USING ERRCODE = '42501';
  END IF;
  IF coalesce(length(btrim(p_note)), 0) = 0 THEN RAISE EXCEPTION 'Accusé de réception : note obligatoire' USING ERRCODE = '23514'; END IF;
  UPDATE corpus.conformity_conflict SET status = 'acknowledged', acknowledged_by = app.current_user_id(), acknowledged_at = now(), acknowledged_note = p_note
   WHERE id = p_id AND status = 'open';
  IF NOT FOUND THEN RAISE EXCEPTION 'Accusé de réception : conflit non ouvert' USING ERRCODE = '23514'; END IF;
END $$;

-- Fermeture automatique seulement : décision remplacée, version réglementaire archivée ou close.
CREATE FUNCTION corpus.close_conflicts_on_decision() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  UPDATE corpus.conformity_conflict SET status = 'closed', closed_at = now(), closed_reason = 'decision_superseded'
   WHERE manager_decision_id = NEW.id AND status <> 'closed';
  RETURN NEW;
END $$;
CREATE TRIGGER manager_decision_closes_conflicts AFTER UPDATE OF superseded_at ON corpus.manager_decision FOR EACH ROW
  WHEN (OLD.superseded_at IS NULL AND NEW.superseded_at IS NOT NULL) EXECUTE FUNCTION corpus.close_conflicts_on_decision();
CREATE FUNCTION corpus.close_conflicts_on_regulatory() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  UPDATE corpus.conformity_conflict SET status = 'closed', closed_at = now(),
         closed_reason = CASE WHEN NEW.status = 'ARCHIVED' THEN 'regulatory_version_archived' ELSE 'regulatory_version_closed' END
   WHERE regulatory_version_id = NEW.id AND status <> 'closed';
  RETURN NEW;
END $$;
CREATE TRIGGER rule_version_closes_conflicts AFTER UPDATE OF status, effective_to ON corpus.rule_version FOR EACH ROW
  WHEN (OLD.status = 'ACTIVE' AND NEW.rule_family = 'regulatory' AND (NEW.status = 'ARCHIVED' OR (OLD.effective_to IS NULL AND NEW.effective_to IS NOT NULL)))
  EXECUTE FUNCTION corpus.close_conflicts_on_regulatory();

CREATE VIEW corpus.open_conformity_conflicts WITH (security_invoker = true) AS
  SELECT c.id, c.organization_id, c.status, c.opened_at, d.motive, d.decided_by, d.decided_at, d.property_id,
         r.code AS regulatory_rule_code, v.version AS regulatory_version, v.normative_force, v.statement_as_written AS regulatory_statement,
         rel.note AS relation_note, rel.created_by AS relation_created_by
    FROM corpus.conformity_conflict c
    JOIN corpus.manager_decision d ON d.id = c.manager_decision_id
    JOIN corpus.rule_relation rel ON rel.id = c.relation_id
    JOIN corpus.rule_version v ON v.id = c.regulatory_version_id
    JOIN corpus.rule r ON r.id = v.rule_id
   WHERE c.status <> 'closed';
GRANT SELECT ON corpus.open_conformity_conflicts TO foret_app;

-- Promotion organisation → plateforme ------------------------------------------------------------------------
CREATE TABLE corpus.promotion (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  source_kind            text NOT NULL REFERENCES corpus.reviewed_kind(kind),
  source_id              uuid NOT NULL,
  source_organization_id uuid NOT NULL REFERENCES core.organization(id),
  target_id              uuid NOT NULL UNIQUE,
  source_content_hash    char(64) NOT NULL,
  source_effective_from  date,
  source_effective_to    date,
  requested_by           uuid NOT NULL REFERENCES core.app_user(id),
  requested_at           timestamptz NOT NULL DEFAULT now(),
  note                   text NOT NULL CHECK (length(btrim(note)) > 0),
  UNIQUE (source_kind, source_id)
);
CREATE TRIGGER promotion_append_only BEFORE UPDATE OR DELETE ON corpus.promotion FOR EACH ROW EXECUTE FUNCTION corpus.append_only();
ALTER TABLE corpus.promotion ENABLE ROW LEVEL SECURITY;
ALTER TABLE corpus.promotion FORCE ROW LEVEL SECURITY;
CREATE POLICY read_scope ON corpus.promotion FOR SELECT TO foret_app USING (source_organization_id = app.current_org_id() OR corpus.can_review_scope(NULL));
CREATE POLICY owner_all ON corpus.promotion FOR ALL TO foret_owner USING (true) WITH CHECK (true);
GRANT SELECT ON corpus.promotion TO foret_app;
CREATE TRIGGER promotion_audit AFTER INSERT OR UPDATE OR DELETE ON corpus.promotion FOR EACH ROW EXECUTE FUNCTION audit.capture();

-- Équivalent plateforme ACTIVE d'une dépendance (promue auparavant). NULL accepté seulement si la source est NULL.
CREATE FUNCTION corpus.platform_counterpart(p_kind text, p_source uuid) RETURNS uuid
  LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE t uuid; st text; tbl text;
BEGIN
  IF p_source IS NULL THEN RETURN NULL; END IF;
  SELECT table_name INTO tbl FROM corpus.reviewed_kind WHERE kind = p_kind;
  EXECUTE format('SELECT organization_id IS NULL FROM %s WHERE id = $1', tbl) INTO st USING p_source;
  IF st = 'true' THEN RETURN p_source; END IF;   -- déjà en plateforme
  SELECT target_id INTO t FROM corpus.promotion WHERE source_kind = p_kind AND source_id = p_source;
  IF t IS NOT NULL THEN EXECUTE format('SELECT status FROM %s WHERE id = $1', tbl) INTO st USING t; END IF;
  IF t IS NULL OR st <> 'ACTIVE' THEN
    RAISE EXCEPTION 'Promotion : dépendance % % non promue (ou non ACTIVE) en plateforme', p_kind, p_source USING ERRCODE = '23514';
  END IF;
  RETURN t;
END $$;

CREATE FUNCTION corpus.promote(p_kind text, p_id uuid, p_note text) RETURNS uuid
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE
  uid uuid := app.current_user_id(); org uuid := app.current_org_id(); tbl text; tid uuid := gen_random_uuid();
  s_org uuid; s_status text; s_hash char(64); synth boolean; ef date; et date; rid uuid; v corpus.rule_version%ROWTYPE;
BEGIN
  IF NOT corpus.has_capability(NULL, 'validator') THEN RAISE EXCEPTION 'Promotion : habilitation « validator » plateforme requise' USING ERRCODE = '42501'; END IF;
  IF coalesce(length(btrim(p_note)), 0) = 0 THEN RAISE EXCEPTION 'Promotion : motif obligatoire' USING ERRCODE = '23514'; END IF;
  SELECT table_name INTO tbl FROM corpus.reviewed_kind WHERE kind = p_kind;
  IF tbl IS NULL THEN RAISE EXCEPTION 'Promotion : type inconnu %', p_kind USING ERRCODE = '22023'; END IF;
  EXECUTE format('SELECT organization_id, status, content_hash FROM %s WHERE id = $1', tbl) INTO s_org, s_status, s_hash USING p_id;
  IF s_status IS NULL OR s_org IS DISTINCT FROM org THEN RAISE EXCEPTION 'Promotion : source absente ou hors de l''organisation' USING ERRCODE = '42501'; END IF;
  IF s_status <> 'ACTIVE' THEN RAISE EXCEPTION 'Promotion : source non ACTIVE' USING ERRCODE = '23514'; END IF;
  synth := CASE p_kind
    WHEN 'document' THEN (SELECT is_synthetic FROM corpus.source_document WHERE id = p_id)
    WHEN 'citation' THEN (SELECT d.is_synthetic FROM corpus.citation c JOIN corpus.source_document d ON d.id = c.document_id WHERE c.id = p_id)
    WHEN 'term' THEN (SELECT d.is_synthetic FROM corpus.term t JOIN corpus.citation c ON c.id = t.citation_id JOIN corpus.source_document d ON d.id = c.document_id WHERE t.id = p_id)
    WHEN 'rule_version' THEN (SELECT coalesce(is_synthetic, false) FROM corpus.rule_version WHERE id = p_id)
    ELSE false END;
  IF synth THEN RAISE EXCEPTION 'Promotion : objet synthétique (test) jamais promu' USING ERRCODE = '23514'; END IF;
  IF p_kind = 'rule_version' AND (SELECT rule_family FROM corpus.rule_version WHERE id = p_id) = 'manager_decision' THEN
    RAISE EXCEPTION 'Promotion : une décision du gestionnaire n''est jamais promue' USING ERRCODE = '23514';
  END IF;
  PERFORM set_config('corpus.copying', 'on', true);
  CASE p_kind
    WHEN 'document' THEN
      INSERT INTO corpus.source_document (id, rule_family, issuer, document_code, edition_as_written, document_type, title, publication_date, approval_act_ref, approval_date,
             in_force_from, in_force_to, legal_status, parent_document_id, supersedes_document_id, attachment_id, attachment_sha256, url, retrieved_at, is_synthetic, requires_file_page,
             scope, organization_id, review_status, transcribed_by, transcribed_at, checked_by, checked_at, promoted_from_id)
      SELECT tid, rule_family, issuer, document_code, edition_as_written, document_type, title, publication_date, approval_act_ref, approval_date,
             in_force_from, in_force_to, legal_status, corpus.platform_counterpart('document', parent_document_id), corpus.platform_counterpart('document', supersedes_document_id),
             NULL, attachment_sha256, url, retrieved_at, is_synthetic, requires_file_page,
             'platform', NULL, 'checked', transcribed_by, transcribed_at, checked_by, checked_at, id
        FROM corpus.source_document WHERE id = p_id;
      INSERT INTO corpus.document_territory (document_id, territory_id) SELECT tid, territory_id FROM corpus.document_territory WHERE document_id = p_id;
    WHEN 'citation' THEN
      INSERT INTO corpus.citation (id, document_id, file_page_from, file_page_to, printed_page_from, printed_page_to, article, section, locator, excerpt, extraction_method,
             scope, organization_id, review_status, transcribed_by, transcribed_at, checked_by, checked_at, promoted_from_id)
      SELECT tid, corpus.platform_counterpart('document', document_id), file_page_from, file_page_to, printed_page_from, printed_page_to, article, section, locator, excerpt, extraction_method,
             'platform', NULL, 'checked', transcribed_by, transcribed_at, checked_by, checked_at, id
        FROM corpus.citation WHERE id = p_id;
    WHEN 'term' THEN
      INSERT INTO corpus.term (id, code, version, term_kind, label_as_written, definition_excerpt, vocabulary_document_id, citation_id,
             scope, organization_id, review_status, transcribed_by, transcribed_at, checked_by, checked_at, promoted_from_id)
      SELECT tid, code, version, term_kind, label_as_written, definition_excerpt, corpus.platform_counterpart('document', vocabulary_document_id), corpus.platform_counterpart('citation', citation_id),
             'platform', NULL, 'checked', transcribed_by, transcribed_at, checked_by, checked_at, id
        FROM corpus.term WHERE id = p_id;
    WHEN 'variable' THEN
      INSERT INTO corpus.variable (id, code, version, value_type, canonical_unit, origin, metric_code, definition, citation_id,
             scope, organization_id, review_status, transcribed_by, transcribed_at, checked_by, checked_at, promoted_from_id)
      SELECT tid, code, version, value_type, canonical_unit, origin, metric_code, definition, corpus.platform_counterpart('citation', citation_id),
             'platform', NULL, 'checked', transcribed_by, transcribed_at, checked_by, checked_at, id
        FROM corpus.variable WHERE id = p_id;
    WHEN 'species_group' THEN
      INSERT INTO ref.species_group (id, code, version, label, definition, source_ref,
             scope, organization_id, review_status, transcribed_by, transcribed_at, checked_by, checked_at, promoted_from_id)
      SELECT tid, code, version, label, definition, source_ref, 'platform', NULL, 'checked', transcribed_by, transcribed_at, checked_by, checked_at, id
        FROM ref.species_group WHERE id = p_id;
      INSERT INTO ref.species_group_member (group_id, species_code) SELECT tid, species_code FROM ref.species_group_member WHERE group_id = p_id;
      INSERT INTO corpus.species_group_citation (species_group_id, citation_id)
        SELECT tid, corpus.platform_counterpart('citation', citation_id) FROM corpus.species_group_citation WHERE species_group_id = p_id;
    WHEN 'rule_version' THEN
      SELECT * INTO v FROM corpus.rule_version WHERE id = p_id;
      ef := v.effective_from; et := v.effective_to;
      SELECT id INTO rid FROM corpus.rule WHERE organization_id IS NULL AND code = (SELECT code FROM corpus.rule WHERE id = v.rule_id);
      IF rid IS NULL THEN
        INSERT INTO corpus.rule (code, scope, organization_id, rule_family, created_by, promoted_from_id)
        SELECT code, 'platform', NULL, rule_family, uid, id FROM corpus.rule WHERE id = v.rule_id RETURNING id INTO rid;
      ELSIF (SELECT rule_family FROM corpus.rule WHERE id = rid) <> v.rule_family THEN
        RAISE EXCEPTION 'Promotion : règle plateforme de même code et d''une autre famille' USING ERRCODE = '23514';
      END IF;
      INSERT INTO corpus.rule_version (id, rule_id, version, rule_family, normative_force, rule_kind, statement_as_written, effective_from, effective_to,
             species_scope_mode, stage_scope_mode, station_scope_mode, condition, interpretation_note, supersedes_version_id,
             scope, organization_id, review_status, transcribed_by, transcribed_at, checked_by, checked_at, promoted_from_id)
      VALUES (tid, rid, v.version, v.rule_family, v.normative_force, v.rule_kind, v.statement_as_written, v.effective_from, v.effective_to,
             v.species_scope_mode, v.stage_scope_mode, v.station_scope_mode, v.condition, v.interpretation_note, NULL,
             'platform', NULL, 'checked', v.transcribed_by, v.transcribed_at, v.checked_by, v.checked_at, v.id);
      INSERT INTO corpus.rule_territory (rule_version_id, clause_no, territory_id) SELECT tid, clause_no, territory_id FROM corpus.rule_territory WHERE rule_version_id = p_id;
      INSERT INTO corpus.rule_species (rule_version_id, species_code) SELECT tid, species_code FROM corpus.rule_species WHERE rule_version_id = p_id;
      INSERT INTO corpus.rule_species_group (rule_version_id, species_group_id) SELECT tid, corpus.platform_counterpart('species_group', species_group_id) FROM corpus.rule_species_group WHERE rule_version_id = p_id;
      INSERT INTO corpus.rule_stage (rule_version_id, term_id) SELECT tid, corpus.platform_counterpart('term', term_id) FROM corpus.rule_stage WHERE rule_version_id = p_id;
      INSERT INTO corpus.rule_station (rule_version_id, term_id) SELECT tid, corpus.platform_counterpart('term', term_id) FROM corpus.rule_station WHERE rule_version_id = p_id;
      INSERT INTO corpus.rule_parameter (rule_version_id, name, value_type, unit, value_min, value_max, min_inclusive, max_inclusive, category_values, value_as_written, citation_id)
        SELECT tid, name, value_type, unit, value_min, value_max, min_inclusive, max_inclusive, category_values, value_as_written, corpus.platform_counterpart('citation', citation_id)
          FROM corpus.rule_parameter WHERE rule_version_id = p_id;
      INSERT INTO corpus.rule_citation (rule_version_id, citation_id, role)
        SELECT tid, corpus.platform_counterpart('citation', citation_id), role FROM corpus.rule_citation WHERE rule_version_id = p_id;
    ELSE
      RAISE EXCEPTION 'Promotion : type % non promouvable', p_kind USING ERRCODE = '23514';
  END CASE;
  PERFORM set_config('corpus.copying', 'off', true);
  INSERT INTO corpus.promotion (source_kind, source_id, source_organization_id, target_id, source_content_hash, source_effective_from, source_effective_to, requested_by, note)
  VALUES (p_kind, p_id, org, tid, s_hash, ef, et, uid, p_note);
  INSERT INTO corpus.review_event (object_kind, object_id, organization_id, action, from_status, to_status, actor_id, note)
  VALUES (p_kind, p_id, org, 'promote', 'ACTIVE', 'platform:' || tid, uid, p_note);
  RETURN tid;
END $$;

-- Contrôle à l'activation d'une cible promue : même empreinte de contenu ET même période (contrôles séparés).
CREATE FUNCTION corpus.check_promotion_target(p_kind text, p_id uuid, p_hash character) RETURNS void
  LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE pr corpus.promotion%ROWTYPE; v corpus.rule_version%ROWTYPE;
BEGIN
  SELECT * INTO pr FROM corpus.promotion WHERE target_id = p_id;
  IF NOT FOUND THEN RETURN; END IF;
  IF pr.source_content_hash <> p_hash THEN
    RAISE EXCEPTION 'Promotion : empreinte de la cible ≠ empreinte de la source (contenu modifié)' USING ERRCODE = '23514';
  END IF;
  IF p_kind = 'rule_version' THEN
    SELECT * INTO v FROM corpus.rule_version WHERE id = p_id;
    IF v.effective_from IS DISTINCT FROM pr.source_effective_from OR v.effective_to IS DISTINCT FROM pr.source_effective_to THEN
      RAISE EXCEPTION 'Promotion : période de la cible ≠ période de la source' USING ERRCODE = '23514';
    END IF;
  END IF;
END $$;

GRANT EXECUTE ON FUNCTION corpus.record_manager_decision(text, uuid, text, text, date), corpus.supersede_manager_decision(uuid, text),
                          corpus.acknowledge_conflict(uuid, text), corpus.promote(text, uuid, text) TO foret_app;

RESET ROLE;
