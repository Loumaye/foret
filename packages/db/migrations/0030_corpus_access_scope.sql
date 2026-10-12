-- Lot 5D-S1 (sécurité transversale des accès inter-organisations) — corpus. Documentation : docs/step-5/5D_S1_SECURITE_TRANSVERSALE.md.
-- Constats reproduits sous le rôle applicatif réel (foret_app + contexte + RLS), avant cette migration :
--   1. Fonctions SECURITY DEFINER de lecture, exécutables par foret_app (EXECUTE public ou accordé), qui lisent par
--      identifiant sans filtre : corpus.content_document / content_citation / content_term / content_variable /
--      content_species_group / content_rule_version, corpus.document_key, corpus.citation_key renvoient le CONTENU
--      (code, émetteur, édition, titre, extrait, énoncé, paramètres, empreinte du fichier) des objets privés d'une autre
--      organisation et des brouillons invisibles sous la RLS ; corpus.activation_check_* révèlent des métadonnées
--      (fichier source, territoires, parent) ; corpus.policy_for lit la politique de relecture d'une autre organisation ;
--      corpus.condition_operand / check_condition révèlent les paramètres et variables d'une version d'ailleurs ;
--      corpus.rule_territory_applies répond sur le territoire d'une version d'ailleurs ; corpus.check_exception_scope
--      révèle famille et conditions d'une version d'ailleurs.
--   2. corpus.review : lecture FOR UPDATE de l'objet AVANT le contrôle de portée ; « absent » (23503) pour un identifiant
--      inexistant, « Objet d'une autre organisation » (42501) sinon ; l'état de relecture d'un brouillon invisible
--      (plateforme) était aussi révélé.
--   3. Déclencheurs d'écriture : corpus.check_citation (citation d'un document d'ailleurs « portées différentes » 23514
--      contre « absent » 23503) ; corpus.document_attachment (pièce CONFIDENTIELLE invisible acceptée par un
--      transcripteur non gestionnaire et son empreinte sha256 recopiée dans le document, lisible par lui).
-- Correction minimale, sans contournement :
--   * les fonctions de lecture du point 1 passent en SECURITY INVOKER : appelées par l'application, elles lisent sous la
--     RLS de l'appelant (corpus commun publié et objets de sa propre organisation selon les politiques existantes) ;
--     appelées depuis corpus.review, corpus.record_manager_decision ou corpus.promote (SECURITY DEFINER, propriétaire),
--     elles gardent exactement leur comportement (empreintes inchangées) ;
--   * corpus.review : l'objet n'est lu (et verrouillé) que s'il est visible selon les règles de lecture du corpus
--     (ACTIVE de la plateforme ou de l'organisation du contexte, ou portée de relecture de l'utilisateur) ; sinon une
--     seule réponse, 42501, message fixe ; le reste du circuit est inchangé ;
--   * gardes SECURITY INVOKER (rôle foret_app seulement) : citation_a_access (document cité visible sous la RLS, sinon
--     la réponse « absent » du contrôle historique) et source_document_a_access (pièce jointe visible sous la RLS, sinon
--     la réponse « autre organisation » du contrôle historique).
-- Aucune donnée, aucune règle du corpus, aucune politique RLS, aucun droit d'écriture modifiés ; aucune migration
-- historique modifiée. corpus.check_term, check_rule_version, check_document_link : réponses déjà identiques (sondes).
SET ROLE foret_owner;

ALTER FUNCTION corpus.content_document(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.content_citation(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.content_term(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.content_variable(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.content_species_group(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.content_rule_version(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.document_key(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.citation_key(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.activation_check_document(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.activation_check_citation(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.activation_check_term(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.activation_check_variable(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.activation_check_species_group(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.activation_check_rule_version(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.policy_for(uuid) SECURITY INVOKER;
ALTER FUNCTION corpus.condition_operand(jsonb, uuid, text) SECURITY INVOKER;
ALTER FUNCTION corpus.check_condition(jsonb, uuid, text) SECURITY INVOKER;
ALTER FUNCTION corpus.rule_territory_applies(uuid, uuid[], date) SECURITY INVOKER;
ALTER FUNCTION corpus.check_exception_scope(uuid, uuid) SECURITY INVOKER;

-- Circuit de relecture : identique à 0015, sauf la lecture de l'objet (portée de lecture du corpus, message unique).
CREATE OR REPLACE FUNCTION corpus.review(p_kind text, p_id uuid, p_action text, p_note text DEFAULT NULL) RETURNS text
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
  -- 5D-S1 : seul un objet lisible par l'utilisateur (règles de lecture du corpus) est lu et verrouillé.
  EXECUTE format('SELECT organization_id, status, review_status, transcribed_by, checked_by FROM %s WHERE id = $1'
                 ' AND ((status = ''ACTIVE'' AND (organization_id IS NULL OR organization_id = app.current_org_id()))'
                 ' OR corpus.can_review_scope(organization_id)) FOR UPDATE', k.table_name)
    INTO v_org, v_status, v_rs, v_tb, v_cb USING p_id;
  IF v_status IS NULL THEN
    RAISE EXCEPTION 'Relecture : objet absent ou hors de la portée de l''utilisateur' USING ERRCODE = '42501';
  END IF;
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

-- Gardes de déclencheurs d'écriture (SECURITY INVOKER, rôle applicatif seulement ; le propriétaire et corpus.promote
-- gardent leur comportement). Elles ne lisent que sous la RLS de l'appelant et répondent comme le contrôle historique
-- répond pour un identifiant inexistant.
CREATE FUNCTION corpus.guard_citation_document() RETURNS trigger
  LANGUAGE plpgsql SECURITY INVOKER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF current_user = 'foret_app' AND NOT EXISTS (SELECT 1 FROM corpus.source_document d WHERE d.id = NEW.document_id) THEN
    RAISE EXCEPTION 'Document % absent', NEW.document_id USING ERRCODE = '23503';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER citation_a_access BEFORE INSERT OR UPDATE OF document_id ON corpus.citation
  FOR EACH ROW EXECUTE FUNCTION corpus.guard_citation_document();

CREATE FUNCTION corpus.guard_document_attachment() RETURNS trigger
  LANGUAGE plpgsql SECURITY INVOKER SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF current_user = 'foret_app' AND NEW.attachment_id IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM core.attachment a WHERE a.id = NEW.attachment_id) THEN
    RAISE EXCEPTION 'Pièce jointe d''une autre organisation' USING ERRCODE = '42501';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER source_document_a_access BEFORE INSERT OR UPDATE OF attachment_id ON corpus.source_document
  FOR EACH ROW EXECUTE FUNCTION corpus.guard_document_attachment();
REVOKE ALL ON FUNCTION corpus.guard_citation_document(), corpus.guard_document_attachment() FROM PUBLIC;

RESET ROLE;
