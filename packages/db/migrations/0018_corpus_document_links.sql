-- 0018 — Liens entre documents sources et sélection diagnostique des documents par lieu et par date (étape 5B).
-- Générique, valable pour tous les SRGS de France ; ajoute aussi le statut de vérification de la source d'un document : aucune région, aucun code, aucune date n'est codé ici.
--  * corpus.document_link : liens multiples, explicites et sourcés entre documents d'une même portée
--      supersedes   : le document remplace un document antérieur (plusieurs anciens SRGS → un SRGS régional) ;
--      approved_by  : le document est approuvé par un acte (document de type approval_act) ;
--      amended_by   : le document est modifié par un acte ou document ultérieur ;
--      copy_of      : le document (avec fichier) est une copie diffusée d'un original officiel (ex. copie CNPF d'un texte publié au JORF).
--    Élément du document source (figé avec lui, modifiable seulement en brouillon par son transcripteur) ;
--    inclus dans l'empreinte du document (spécification document-v2) et recopié lors d'une promotion.
--    La colonne historique supersedes_document_id (un seul document) est conservée telle quelle.
--  * corpus.candidate_documents(lieu, date, famille, type) : documents dont un territoire contient le lieu et
--    dont la période de vigueur couvre la date. DIAGNOSTIC : lecture sous RLS, statut et relecture renvoyés ;
--    ce n'est pas une sélection juridique (une règle de transition, comme la date de dépôt d'un PSG, reste à
--    appliquer par l'appelant). `intersects` n'étend jamais la portée : seul `within`/`equals` (ou l'identité) compte.

SET ROLE foret_owner;

-- Statut de vérification de la source d'un document (provenance, distinct du circuit de relecture) :
--   verified_official_source   fichier obtenu auprès de l'émetteur ou d'une publication officielle, contenu vérifié ;
--   official_copy              copie diffusée par un organisme officiel d'un texte publié ailleurs (ex. extrait JORF diffusé par le CNPF) ;
--   secondary_official_mention seulement mentionné par une source officielle secondaire (pas de fichier du document lui-même) ;
--   metadata_only              métadonnées vérifiées dans un autre document (aucun fichier ; jamais de page ni d'empreinte inventée) ;
--   official_notice            notice officielle vérifiée (ex. Légifrance / JORF : identifiant, titre, NOR) sans fichier téléchargé ;
--   unknown                    non qualifié.
ALTER TABLE corpus.source_document
  ADD COLUMN source_verification text NOT NULL DEFAULT 'unknown'
    CONSTRAINT document_source_verification CHECK (source_verification IN ('verified_official_source', 'official_copy', 'official_notice', 'secondary_official_mention', 'metadata_only', 'unknown')),
  ADD COLUMN source_verification_note text,
  ADD CONSTRAINT document_metadata_only_no_file CHECK (source_verification NOT IN ('metadata_only', 'secondary_official_mention', 'official_notice') OR attachment_id IS NULL),
  ADD CONSTRAINT document_notice_url CHECK (source_verification <> 'official_notice' OR coalesce(length(btrim(url)), 0) > 0),
  ADD CONSTRAINT document_verification_note CHECK (source_verification = 'unknown' OR coalesce(length(btrim(source_verification_note)), 0) > 0);

CREATE TABLE corpus.document_link (
  id               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  from_document_id uuid NOT NULL REFERENCES corpus.source_document(id),
  to_document_id   uuid NOT NULL REFERENCES corpus.source_document(id),
  link_kind        text NOT NULL CHECK (link_kind IN ('supersedes', 'approved_by', 'amended_by', 'copy_of')),
  note             text,
  CONSTRAINT document_link_distinct CHECK (from_document_id <> to_document_id),
  UNIQUE (from_document_id, to_document_id, link_kind)
);

-- Cohérence : même portée ; cible d'approbation = acte d'approbation. Lecture des documents sans RLS (contrôle).
CREATE FUNCTION corpus.check_document_link() RETURNS trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE f corpus.source_document%ROWTYPE; t corpus.source_document%ROWTYPE;
BEGIN
  SELECT * INTO f FROM corpus.source_document WHERE id = NEW.from_document_id;
  SELECT * INTO t FROM corpus.source_document WHERE id = NEW.to_document_id;
  IF f.organization_id IS DISTINCT FROM t.organization_id OR f.scope <> t.scope THEN
    RAISE EXCEPTION 'Lien entre documents de portées différentes' USING ERRCODE = '23514';
  END IF;
  IF NEW.link_kind = 'approved_by' AND t.document_type <> 'approval_act' THEN
    RAISE EXCEPTION 'approved_by : la cible doit être un acte d''approbation (document_type approval_act)' USING ERRCODE = '23514';
  END IF;
  IF NEW.link_kind = 'copy_of' AND f.document_type <> t.document_type THEN
    RAISE EXCEPTION 'copy_of : la copie et l''original doivent être du même type de document' USING ERRCODE = '23514';
  END IF;
  IF NEW.link_kind = 'supersedes' AND f.is_synthetic <> t.is_synthetic THEN
    RAISE EXCEPTION 'supersedes : documents synthétique et réel mélangés' USING ERRCODE = '23514';
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER document_link_check BEFORE INSERT OR UPDATE ON corpus.document_link FOR EACH ROW EXECUTE FUNCTION corpus.check_document_link();
CALL corpus.setup_child('corpus.document_link', 'corpus.source_document', 'from_document_id');

-- Empreinte du document : spécification document-v2 = document-v1 + liens (clés naturelles, triés).
CREATE OR REPLACE FUNCTION corpus.content_document(p_id uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT jsonb_build_object('spec', 'document-v2', 'family', d.rule_family, 'issuer', d.issuer, 'code', d.document_code, 'edition', d.edition_as_written,
    'type', d.document_type, 'title', d.title, 'publication_date', corpus.date_text(d.publication_date), 'approval_act_ref', d.approval_act_ref,
    'approval_date', corpus.date_text(d.approval_date), 'in_force_from', corpus.date_text(d.in_force_from), 'in_force_to', corpus.date_text(d.in_force_to),
    'legal_status', d.legal_status, 'parent', corpus.document_key(d.parent_document_id), 'supersedes', corpus.document_key(d.supersedes_document_id),
    'attachment_sha256', d.attachment_sha256, 'is_synthetic', d.is_synthetic, 'requires_file_page', d.requires_file_page,
    'source_verification', d.source_verification, 'source_verification_note', d.source_verification_note,
    'territories', coalesce((SELECT jsonb_agg(corpus.territory_key(t.territory_id) ORDER BY corpus.territory_key(t.territory_id) COLLATE "C")
                               FROM corpus.document_territory t WHERE t.document_id = d.id), '[]'::jsonb),
    'links', coalesce((SELECT jsonb_agg(x.v ORDER BY x.s COLLATE "C")
                         FROM (SELECT jsonb_build_object('kind', l.link_kind, 'to', corpus.document_key(l.to_document_id)) AS v,
                                      corpus.canonical_json(jsonb_build_object('kind', l.link_kind, 'to', corpus.document_key(l.to_document_id))) AS s
                                 FROM corpus.document_link l WHERE l.from_document_id = d.id) x), '[]'::jsonb))
  FROM corpus.source_document d WHERE d.id = p_id
$$;

-- Activation d'un document : les documents liés (approbation, remplacement, modification) doivent être ACTIVE.
CREATE OR REPLACE FUNCTION corpus.activation_check_document(p_id uuid) RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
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
  IF EXISTS (SELECT 1 FROM corpus.document_link l JOIN corpus.source_document t ON t.id = l.to_document_id
              WHERE l.from_document_id = p_id AND t.status <> 'ACTIVE' AND NOT (l.link_kind = 'supersedes' AND t.status = 'ARCHIVED')) THEN
    RAISE EXCEPTION 'Document lié (approbation, modification ou document remplacé) non ACTIVE' USING ERRCODE = '23514';
  END IF;
END $$;

-- Promotion : les liens suivent le document ; chaque cible doit déjà avoir sa contrepartie plateforme.
CREATE FUNCTION corpus.copy_document_links_on_promotion() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE l record; c uuid;
BEGIN
  FOR l IN SELECT * FROM corpus.document_link WHERE from_document_id = NEW.promoted_from_id LOOP
    c := corpus.platform_counterpart('document', l.to_document_id);
    IF c IS NULL THEN
      RAISE EXCEPTION 'Promotion : document lié % non promu en plateforme', l.to_document_id USING ERRCODE = '23514';
    END IF;
    INSERT INTO corpus.document_link (from_document_id, to_document_id, link_kind, note) VALUES (NEW.id, c, l.link_kind, l.note);
  END LOOP;
  RETURN NULL;
END $$;
CREATE TRIGGER source_document_promotion_links AFTER INSERT ON corpus.source_document
  FOR EACH ROW WHEN (NEW.promoted_from_id IS NOT NULL) EXECUTE FUNCTION corpus.copy_document_links_on_promotion();

-- Promotion : le statut de vérification suit le document (corpus.promote, 0017, ne connaît pas ces colonnes).
CREATE FUNCTION corpus.copy_document_verification_on_promotion() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  SELECT s.source_verification, s.source_verification_note INTO NEW.source_verification, NEW.source_verification_note
    FROM corpus.source_document s WHERE s.id = NEW.promoted_from_id;
  RETURN NEW;
END $$;
CREATE TRIGGER source_document_promotion_verification BEFORE INSERT ON corpus.source_document
  FOR EACH ROW WHEN (NEW.promoted_from_id IS NOT NULL) EXECUTE FUNCTION corpus.copy_document_verification_on_promotion();

-- Sélection diagnostique (SECURITY INVOKER : la RLS de l'appelant s'applique).
CREATE FUNCTION corpus.candidate_documents(p_place uuid, p_at date, p_family text DEFAULT 'regulatory', p_type text DEFAULT NULL)
  RETURNS TABLE (document_id uuid, document_code text, edition_as_written text, document_type text, legal_status text,
                 in_force_from date, in_force_to date, status text, review_status text, matched_territory uuid)
  LANGUAGE sql STABLE SET search_path = pg_catalog, pg_temp AS $$
  SELECT DISTINCT ON (d.id) d.id, d.document_code, d.edition_as_written, d.document_type, d.legal_status, d.in_force_from, d.in_force_to,
         d.status, d.review_status, dt.territory_id
    FROM corpus.source_document d
    JOIN corpus.document_territory dt ON dt.document_id = d.id
   WHERE d.rule_family = p_family
     AND (p_type IS NULL OR d.document_type = p_type)
     AND (dt.territory_id = p_place OR ref.territory_within(p_place, dt.territory_id, p_at))
     AND (d.in_force_from IS NULL OR d.in_force_from <= p_at)
     AND (d.in_force_to IS NULL OR p_at < d.in_force_to)
   ORDER BY d.id, dt.territory_id
$$;
GRANT EXECUTE ON FUNCTION corpus.candidate_documents(uuid, date, text, text) TO foret_app;

RESET ROLE;
