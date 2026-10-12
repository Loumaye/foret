-- 0019 — Effet d'un dépassement (M1) et lien d'exception (M4) (étape 5C). Générique : aucune région, aucun code,
-- aucune date, aucune valeur réglementaire n'est codé ici.
--
-- M1 — corpus.rule_version.breach_effect : ce que déclenche, selon la source, une condition réglementaire non
--   satisfaite. Vocabulaire contrôlé initial (extensible par migration future, jamais propre à une région) :
--     avis_defavorable_instructeur  l'instructeur émet un avis défavorable ; l'instance décisionnaire décide ;
--     refus_agrement_possible       la source dit que l'agrément « pourra » être refusé ;
--     attention_conseil             la source annonce seulement une attention particulière de l'instance ;
--     argumentaire_requis           un argumentaire est exigé (acceptation possible) ;
--     avis_externe_requis           l'avis d'un service extérieur est demandé ;
--     autorisation_requise          une autorisation extérieure est nécessaire ;
--     non_conformite                la source qualifie explicitement le manquement de non-conformité ;
--     exclusion_document_gestion    la source exclut explicitement l'élément du document de gestion (« exclus du document ») ;
--     renvoi                        la règle renvoie à une autre disposition.
--   NULL = effet non (encore) établi : permis en brouillon ; JAMAIS lu comme « non_conformite » (aucune valeur par défaut).
--   Règle définitive (décision utilisateur 5C) : effet connu → sourcé (au moins une citation de rôle « effect », exigée
--   à l'activation) ; effet non établi par la source → NULL, légitime y compris pour une règle ACTIVE, restitué
--   EFFECT_NOT_ESTABLISHED ; aucune conséquence implicite, jamais « non_conformite » par défaut.
--   Empreinte : contenu « rule-content-v2 » = « rule-content-v1 » + breach_effect, utilisé SEULEMENT si l'effet est
--   renseigné. Une version sans effet garde exactement son contenu et son empreinte « rule-content-v1 » (5A inchangé).
--   Promotion : l'effet est recopié sur la cible (sinon l'empreinte de la cible différerait de celle de la source).
--
-- M4 — corpus.rule_relation.relation = 'exception_of' : la version source (l'exception) modifie la version cible (la
--   règle de base) dans un cas qu'elle décrit par sa propre condition. Contrôles (insertion ET activation) :
--     deux versions réglementaires ; même organisation (ou plateforme des deux côtés) ; condition propre, non vide,
--     différente de celle de la règle ; au moins une citation d'énoncé, dans le même document que la règle ou dans un
--     document de la même famille documentaire (parent / annexe) ; AUCUN élargissement : territoire inclus dans celui
--     de la règle (une exception plus étroite est permise), période incluse, essences / stades / stations inclus.
--   Une inclusion non démontrable est refusée (jamais supposée). L'interprétation (exception inconnue → NOT_EVALUABLE,
--   jamais levée de la règle) est portée par @foret/rule-corpus (evaluateWithExceptions).

SET ROLE foret_owner;

-- M1 ---------------------------------------------------------------------------------------------------------------
ALTER TABLE corpus.rule_version
  ADD COLUMN breach_effect text
    CONSTRAINT rule_version_breach_effect CHECK (breach_effect IN ('avis_defavorable_instructeur', 'refus_agrement_possible', 'attention_conseil',
      'argumentaire_requis', 'avis_externe_requis', 'autorisation_requise', 'non_conformite', 'exclusion_document_gestion', 'renvoi')),
  ADD CONSTRAINT rule_version_breach_effect_family CHECK (breach_effect IS NULL OR rule_family = 'regulatory');

ALTER TABLE corpus.rule_citation DROP CONSTRAINT rule_citation_role_check;
ALTER TABLE corpus.rule_citation ADD CONSTRAINT rule_citation_role_check CHECK (role IN ('statement', 'scope', 'definition', 'effect'));

-- Contenu canonique : v1 inchangé sans effet ; v2 = v1 + breach_effect (spécification explicite).
CREATE OR REPLACE FUNCTION corpus.content_rule_version(p_id uuid) RETURNS jsonb LANGUAGE sql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
  SELECT CASE WHEN v.breach_effect IS NULL THEN c.j
              ELSE c.j || jsonb_build_object('spec', 'rule-content-v2', 'breach_effect', v.breach_effect) END
    FROM corpus.rule_version v,
         LATERAL (SELECT jsonb_build_object(
    'spec', 'rule-content-v1', 'family', v.rule_family, 'code', r.code, 'version', v.version,
    'normative_force', v.normative_force, 'rule_kind', v.rule_kind, 'statement', v.statement_as_written,
    'effective_from', corpus.date_text(v.effective_from),
    'species', jsonb_build_object('mode', v.species_scope_mode,
       'codes', coalesce((SELECT jsonb_agg(s.species_code ORDER BY s.species_code COLLATE "C") FROM corpus.rule_species s WHERE s.rule_version_id = v.id), '[]'::jsonb),
       'groups', coalesce((SELECT jsonb_agg(g.code || '@' || g.version ORDER BY (g.code || '@' || g.version) COLLATE "C")
                             FROM corpus.rule_species_group x JOIN ref.species_group g ON g.id = x.species_group_id WHERE x.rule_version_id = v.id), '[]'::jsonb)),
    'stages', jsonb_build_object('mode', v.stage_scope_mode,
       'terms', coalesce((SELECT jsonb_agg(t.code || '@' || t.version ORDER BY (t.code || '@' || t.version) COLLATE "C")
                            FROM corpus.rule_stage x JOIN corpus.term t ON t.id = x.term_id WHERE x.rule_version_id = v.id), '[]'::jsonb)),
    'stations', jsonb_build_object('mode', v.station_scope_mode,
       'terms', coalesce((SELECT jsonb_agg(t.code || '@' || t.version ORDER BY (t.code || '@' || t.version) COLLATE "C")
                            FROM corpus.rule_station x JOIN corpus.term t ON t.id = x.term_id WHERE x.rule_version_id = v.id), '[]'::jsonb)),
    'territories', coalesce((SELECT jsonb_agg(c.clause ORDER BY corpus.canonical_json(c.clause) COLLATE "C") FROM (
        SELECT jsonb_agg(corpus.territory_key(t.territory_id) ORDER BY corpus.territory_key(t.territory_id) COLLATE "C") AS clause
          FROM corpus.rule_territory t WHERE t.rule_version_id = v.id GROUP BY t.clause_no) c), '[]'::jsonb),
    'condition', v.condition,
    'parameters', coalesce((SELECT jsonb_agg(jsonb_build_object('name', p.name, 'value_type', p.value_type, 'unit', p.unit,
         'min', corpus.normalize_decimal(p.value_min), 'max', corpus.normalize_decimal(p.value_max),
         'min_inclusive', p.min_inclusive, 'max_inclusive', p.max_inclusive,
         'categories', (SELECT jsonb_agg(c ORDER BY c COLLATE "C") FROM unnest(p.category_values) c),
         'as_written', p.value_as_written, 'citation', corpus.citation_key(p.citation_id)) ORDER BY p.name COLLATE "C")
       FROM corpus.rule_parameter p WHERE p.rule_version_id = v.id), '[]'::jsonb),
    'citations', coalesce((SELECT jsonb_agg(x.j ORDER BY corpus.canonical_json(x.j) COLLATE "C") FROM (
        SELECT jsonb_build_object('role', c.role, 'citation', corpus.citation_key(c.citation_id)) AS j
          FROM corpus.rule_citation c WHERE c.rule_version_id = v.id) x), '[]'::jsonb)) AS j
      FROM corpus.rule r WHERE r.id = v.rule_id) c
   WHERE v.id = p_id
$$;

-- Promotion : l'effet suit la version recopiée (copie contrôlée par corpus.promote, drapeau corpus.copying).
CREATE FUNCTION corpus.copy_breach_effect() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
BEGIN
  IF current_user = 'foret_owner' AND current_setting('corpus.copying', true) = 'on' AND NEW.promoted_from_id IS NOT NULL AND NEW.breach_effect IS NULL THEN
    NEW.breach_effect := (SELECT breach_effect FROM corpus.rule_version WHERE id = NEW.promoted_from_id);
  END IF;
  RETURN NEW;
END $$;
CREATE TRIGGER rule_version_breach_effect_copy BEFORE INSERT ON corpus.rule_version FOR EACH ROW EXECUTE FUNCTION corpus.copy_breach_effect();

-- M4 ---------------------------------------------------------------------------------------------------------------
ALTER TABLE corpus.rule_relation DROP CONSTRAINT rule_relation_relation_check;
ALTER TABLE corpus.rule_relation ADD CONSTRAINT rule_relation_relation_check
  CHECK (relation IN ('derived_from', 'refines', 'supersedes', 'conflicts_with', 'deviates_from', 'contradicts_regulatory', 'exception_of'));

-- Inclusion d'une exception dans sa règle. Lève une erreur (23514) si un élargissement est constaté ou si
-- l'inclusion n'est pas démontrable avec les données présentes.
CREATE FUNCTION corpus.check_exception_scope(p_from uuid, p_to uuid) RETURNS void
  LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE f corpus.rule_version%ROWTYPE; t corpus.rule_version%ROWTYPE; at date; n int;
BEGIN
  SELECT * INTO f FROM corpus.rule_version WHERE id = p_from;
  SELECT * INTO t FROM corpus.rule_version WHERE id = p_to;
  IF t.id IS NULL OR f.id IS NULL THEN
    RAISE EXCEPTION 'exception_of : version % ou % absente', p_from, p_to USING ERRCODE = '23503';
  END IF;
  IF f.rule_family <> 'regulatory' OR t.rule_family <> 'regulatory' THEN
    RAISE EXCEPTION 'exception_of : exception et règle doivent être réglementaires' USING ERRCODE = '23514';
  END IF;
  IF f.organization_id IS DISTINCT FROM t.organization_id THEN
    RAISE EXCEPTION 'exception_of : exception et règle de portées différentes' USING ERRCODE = '42501';
  END IF;
  IF f.condition = '{}'::jsonb OR f.condition = t.condition THEN
    RAISE EXCEPTION 'exception_of : l''exception doit porter sa propre condition (non vide, différente de la règle)' USING ERRCODE = '23514';
  END IF;
  -- Source : au moins une citation d'énoncé, dans un document de la règle ou de sa famille documentaire (parent / annexe).
  IF NOT EXISTS (SELECT 1 FROM corpus.rule_citation WHERE rule_version_id = p_from AND role = 'statement') THEN
    RAISE EXCEPTION 'exception_of : exception sans citation d''énoncé' USING ERRCODE = '23514';
  END IF;
  IF NOT EXISTS (
      SELECT 1 FROM corpus.rule_citation fc JOIN corpus.citation fcc ON fcc.id = fc.citation_id JOIN corpus.source_document fd ON fd.id = fcc.document_id,
                    corpus.rule_citation tc JOIN corpus.citation tcc ON tcc.id = tc.citation_id JOIN corpus.source_document td ON td.id = tcc.document_id
       WHERE fc.rule_version_id = p_from AND fc.role = 'statement' AND tc.rule_version_id = p_to AND tc.role = 'statement'
         AND (fd.id = td.id OR fd.parent_document_id = td.id OR td.parent_document_id = fd.id
              OR (fd.parent_document_id IS NOT NULL AND fd.parent_document_id = td.parent_document_id))) THEN
    RAISE EXCEPTION 'exception_of : exception et règle tirées de documents sans lien (même document ou même famille documentaire attendu)' USING ERRCODE = '23514';
  END IF;
  -- Période : incluse dans celle de la règle (bornes inconnues tolérées en brouillon, exigées à l'activation).
  IF t.effective_from IS NOT NULL AND f.effective_from IS NOT NULL AND f.effective_from < t.effective_from THEN
    RAISE EXCEPTION 'exception_of : l''exception commence avant la règle (élargissement)' USING ERRCODE = '23514';
  END IF;
  IF t.effective_to IS NOT NULL AND (f.effective_to IS NULL OR f.effective_to > t.effective_to) AND f.effective_from IS NOT NULL THEN
    RAISE EXCEPTION 'exception_of : l''exception dure au-delà de la règle (élargissement)' USING ERRCODE = '23514';
  END IF;
  -- Territoire : chaque clause de la règle contient une clause entière de l'exception (ET entre clauses, OU dans une clause).
  at := coalesce(f.effective_from, t.effective_from, CURRENT_DATE);
  IF EXISTS (SELECT 1 FROM corpus.rule_territory WHERE rule_version_id = p_to) THEN
    IF NOT EXISTS (SELECT 1 FROM corpus.rule_territory WHERE rule_version_id = p_from) THEN
      RAISE EXCEPTION 'exception_of : portée territoriale de l''exception non déclarée (élargissement non exclu)' USING ERRCODE = '23514';
    END IF;
    SELECT count(*) INTO n FROM (SELECT DISTINCT clause_no FROM corpus.rule_territory WHERE rule_version_id = p_to) k
     WHERE NOT EXISTS (
       SELECT 1 FROM (SELECT DISTINCT clause_no FROM corpus.rule_territory WHERE rule_version_id = p_from) j
        WHERE NOT EXISTS (
          SELECT 1 FROM corpus.rule_territory x WHERE x.rule_version_id = p_from AND x.clause_no = j.clause_no
             AND NOT EXISTS (SELECT 1 FROM corpus.rule_territory y WHERE y.rule_version_id = p_to AND y.clause_no = k.clause_no
                              AND (y.territory_id = x.territory_id OR ref.territory_within(x.territory_id, y.territory_id, at)))));
    IF n > 0 THEN RAISE EXCEPTION 'exception_of : territoire de l''exception non inclus dans celui de la règle (élargissement)' USING ERRCODE = '23514'; END IF;
  END IF;
  -- Essences, stades, stations : inclusion démontrable, sinon refus.
  IF t.species_scope_mode <> 'all' AND (f.species_scope_mode <> t.species_scope_mode
       OR (t.species_scope_mode = 'listed' AND EXISTS (SELECT species_code FROM corpus.rule_species WHERE rule_version_id = p_from
                                                     EXCEPT SELECT species_code FROM corpus.rule_species WHERE rule_version_id = p_to))
       OR (t.species_scope_mode = 'group' AND EXISTS (SELECT species_group_id FROM corpus.rule_species_group WHERE rule_version_id = p_from
                                                    EXCEPT SELECT species_group_id FROM corpus.rule_species_group WHERE rule_version_id = p_to))) THEN
    RAISE EXCEPTION 'exception_of : essences de l''exception non incluses dans celles de la règle' USING ERRCODE = '23514';
  END IF;
  IF t.stage_scope_mode = 'listed' AND (f.stage_scope_mode <> 'listed'
       OR EXISTS (SELECT term_id FROM corpus.rule_stage WHERE rule_version_id = p_from EXCEPT SELECT term_id FROM corpus.rule_stage WHERE rule_version_id = p_to)) THEN
    RAISE EXCEPTION 'exception_of : stades de l''exception non inclus dans ceux de la règle' USING ERRCODE = '23514';
  END IF;
  IF t.station_scope_mode = 'listed' AND (f.station_scope_mode <> 'listed'
       OR EXISTS (SELECT term_id FROM corpus.rule_station WHERE rule_version_id = p_from EXCEPT SELECT term_id FROM corpus.rule_station WHERE rule_version_id = p_to)) THEN
    RAISE EXCEPTION 'exception_of : stations de l''exception non incluses dans celles de la règle' USING ERRCODE = '23514';
  END IF;
END $$;

-- Contrôle des relations : version 5A + exception_of.
CREATE OR REPLACE FUNCTION corpus.check_relation() RETURNS trigger LANGUAGE plpgsql SET search_path = pg_catalog, pg_temp AS $$
DECLARE f corpus.rule_version%ROWTYPE; t corpus.rule_version%ROWTYPE;
BEGIN
  SELECT * INTO f FROM corpus.rule_version WHERE id = NEW.from_version_id;
  SELECT * INTO t FROM corpus.rule_version WHERE id = NEW.to_version_id;
  NEW.organization_id := f.organization_id;
  IF current_user = 'foret_app' THEN
    NEW.created_by := app.current_user_id();
    IF f.organization_id IS DISTINCT FROM app.current_org_id() THEN RAISE EXCEPTION 'Relation : version source hors de l''organisation' USING ERRCODE = '42501'; END IF;
    IF f.rule_family = 'manager_decision' AND NOT app.can_manage() THEN RAISE EXCEPTION 'Relation d''une décision : réservée aux managers' USING ERRCODE = '42501'; END IF;
    IF f.rule_family <> 'manager_decision' AND NOT corpus.has_capability(f.organization_id, 'transcriber') THEN
      RAISE EXCEPTION 'Relation : habilitation « transcriber » requise' USING ERRCODE = '42501';
    END IF;
  END IF;
  IF t.organization_id IS NOT NULL AND t.organization_id IS DISTINCT FROM f.organization_id THEN
    RAISE EXCEPTION 'Relation vers une version d''une autre organisation' USING ERRCODE = '42501';
  END IF;
  IF NEW.relation = 'contradicts_regulatory' AND NOT (f.rule_family = 'manager_decision' AND t.rule_family = 'regulatory' AND t.normative_force IN ('obligation', 'prohibition') AND t.status = 'ACTIVE') THEN
    RAISE EXCEPTION 'contradicts_regulatory : d''une décision du gestionnaire vers une obligation ou interdiction réglementaire ACTIVE' USING ERRCODE = '23514';
  END IF;
  IF NEW.relation = 'deviates_from' AND NOT (f.rule_family = 'manager_decision' AND t.rule_family IN ('cnpf_technical', 'other_technical')) THEN
    RAISE EXCEPTION 'deviates_from : d''une décision du gestionnaire vers une référence technique' USING ERRCODE = '23514';
  END IF;
  IF NEW.relation = 'exception_of' THEN
    PERFORM corpus.check_exception_scope(NEW.from_version_id, NEW.to_version_id);
  END IF;
  RETURN NEW;
END $$;

-- Activation : prérequis 5A inchangés + effet (M1) + exceptions revérifiées (M4).
CREATE OR REPLACE FUNCTION corpus.activation_check_rule_version(p_id uuid) RETURNS void
  LANGUAGE plpgsql SECURITY DEFINER SET search_path = pg_catalog, pg_temp AS $$
DECLARE v corpus.rule_version%ROWTYPE; bad text; n int; synth boolean[]; rel record;
BEGIN
  SELECT * INTO v FROM corpus.rule_version WHERE id = p_id;
  IF v.rule_family = 'manager_decision' THEN
    RAISE EXCEPTION 'Décision du gestionnaire : corpus.record_manager_decision()' USING ERRCODE = '23514';
  END IF;
  IF v.effective_from IS NULL THEN RAISE EXCEPTION 'Activation : effective_from obligatoire' USING ERRCODE = '23514'; END IF;
  IF NOT EXISTS (SELECT 1 FROM corpus.rule_citation WHERE rule_version_id = p_id AND role = 'statement') THEN
    RAISE EXCEPTION 'Activation : aucune citation d''énoncé' USING ERRCODE = '23514';
  END IF;
  WITH cits AS (
    SELECT citation_id FROM corpus.rule_citation WHERE rule_version_id = p_id
    UNION SELECT citation_id FROM corpus.rule_parameter WHERE rule_version_id = p_id)
  SELECT string_agg(DISTINCT CASE
      WHEN c.status <> 'ACTIVE' THEN 'citation non ACTIVE'
      WHEN d.status <> 'ACTIVE' THEN 'document non ACTIVE'
      WHEN d.rule_family <> v.rule_family THEN 'famille du document (' || d.rule_family || ') ≠ famille de la règle (' || v.rule_family || ')'
      WHEN d.legal_status IN ('superseded', 'repealed') THEN 'document ' || d.legal_status
      WHEN d.in_force_from IS NOT NULL AND v.effective_from < d.in_force_from THEN 'période avant la vigueur du document'
      WHEN d.in_force_to IS NOT NULL AND (v.effective_to IS NULL OR v.effective_to > d.in_force_to) THEN 'période au-delà de la vigueur du document'
    END, ' ; '), array_agg(DISTINCT d.is_synthetic)
    INTO bad, synth
    FROM cits JOIN corpus.citation c ON c.id = cits.citation_id JOIN corpus.source_document d ON d.id = c.document_id;
  IF bad IS NOT NULL THEN RAISE EXCEPTION 'Activation : %', bad USING ERRCODE = '23514'; END IF;
  IF cardinality(synth) > 1 THEN RAISE EXCEPTION 'Activation : documents synthétiques et réels mélangés' USING ERRCODE = '23514'; END IF;
  -- M1 : effet connu → sourcé (citation de rôle « effect ») ; effet NULL = non établi, légitime.
  IF v.breach_effect IS NOT NULL AND NOT EXISTS (SELECT 1 FROM corpus.rule_citation WHERE rule_version_id = p_id AND role = 'effect') THEN
    RAISE EXCEPTION 'Activation : effet % sans citation de rôle « effect »', v.breach_effect USING ERRCODE = '23514';
  END IF;
  IF NOT EXISTS (SELECT 1 FROM corpus.rule_territory WHERE rule_version_id = p_id) THEN
    RAISE EXCEPTION 'Activation : aucune clause territoriale' USING ERRCODE = '23514';
  END IF;
  SELECT count(*) INTO n FROM (SELECT DISTINCT clause_no FROM corpus.rule_territory WHERE rule_version_id = p_id) k,
         (SELECT DISTINCT c.document_id FROM corpus.rule_citation rc JOIN corpus.citation c ON c.id = rc.citation_id WHERE rc.rule_version_id = p_id AND rc.role = 'statement') doc
   WHERE NOT EXISTS (SELECT 1 FROM corpus.rule_territory t JOIN corpus.document_territory dt ON dt.document_id = doc.document_id
                      WHERE t.rule_version_id = p_id AND t.clause_no = k.clause_no AND ref.territory_touches(t.territory_id, dt.territory_id, v.effective_from));
  IF n > 0 THEN RAISE EXCEPTION 'Activation : clause territoriale sans lien avec le territoire du document (portée vide)' USING ERRCODE = '23514'; END IF;
  IF (v.species_scope_mode = 'listed') <> EXISTS (SELECT 1 FROM corpus.rule_species WHERE rule_version_id = p_id)
     OR (v.species_scope_mode = 'group') <> EXISTS (SELECT 1 FROM corpus.rule_species_group WHERE rule_version_id = p_id) THEN
    RAISE EXCEPTION 'Activation : portée essences incohérente avec le mode %', v.species_scope_mode USING ERRCODE = '23514';
  END IF;
  IF EXISTS (SELECT 1 FROM corpus.rule_species_group x JOIN ref.species_group g ON g.id = x.species_group_id
              WHERE x.rule_version_id = p_id AND (g.status <> 'ACTIVE' OR (g.organization_id IS NOT NULL AND g.organization_id IS DISTINCT FROM v.organization_id))) THEN
    RAISE EXCEPTION 'Activation : groupe d''essences non ACTIVE ou hors portée' USING ERRCODE = '23514';
  END IF;
  IF (v.stage_scope_mode = 'listed') <> EXISTS (SELECT 1 FROM corpus.rule_stage WHERE rule_version_id = p_id) THEN
    RAISE EXCEPTION 'Activation : portée stades incohérente avec le mode %', v.stage_scope_mode USING ERRCODE = '23514';
  END IF;
  IF EXISTS (SELECT 1 FROM corpus.rule_stage x JOIN corpus.term t ON t.id = x.term_id
              WHERE x.rule_version_id = p_id AND (t.status <> 'ACTIVE' OR t.term_kind NOT IN ('stage', 'structure'))) THEN
    RAISE EXCEPTION 'Activation : stade non ACTIVE ou terme d''un autre type' USING ERRCODE = '23514';
  END IF;
  IF (v.station_scope_mode = 'listed') <> EXISTS (SELECT 1 FROM corpus.rule_station WHERE rule_version_id = p_id) THEN
    RAISE EXCEPTION 'Activation : portée stations incohérente avec le mode %', v.station_scope_mode USING ERRCODE = '23514';
  END IF;
  IF EXISTS (SELECT 1 FROM corpus.rule_station x JOIN corpus.term t ON t.id = x.term_id
              WHERE x.rule_version_id = p_id AND (t.status <> 'ACTIVE' OR t.term_kind <> 'station')) THEN
    RAISE EXCEPTION 'Activation : station non ACTIVE ou terme d''un autre type' USING ERRCODE = '23514';
  END IF;
  PERFORM corpus.check_condition(v.condition, p_id);
  -- M4 : toutes les relations exception_of touchant cette version sont revérifiées, sortantes (elle est l'exception)
  -- et entrantes (elle est la règle de base) : l'une ou l'autre a pu changer en brouillon depuis la relation.
  FOR rel IN SELECT from_version_id, to_version_id FROM corpus.rule_relation
              WHERE relation = 'exception_of' AND (from_version_id = p_id OR to_version_id = p_id) LOOP
    PERFORM corpus.check_exception_scope(rel.from_version_id, rel.to_version_id);
  END LOOP;
  UPDATE corpus.rule_version SET is_synthetic = synth[1] WHERE id = p_id;
END $$;

GRANT EXECUTE ON FUNCTION corpus.check_exception_scope(uuid, uuid) TO foret_app;

RESET ROLE;
