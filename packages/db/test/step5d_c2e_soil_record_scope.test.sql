-- Étape 5D-C2e (correctif 0027) — insertion des observations C1 : aucune divulgation d'existence hors des droits.
-- Reproduit par le chemin applicatif réel (rôle foret_app, contexte de l'utilisateur, RLS) la fuite constatée sur
-- core.before_soil_record (0022) et vérifie le correctif 0027 : réponses identiques pour un identifiant inexistant, d'une
-- autre organisation ou d'une propriété non autorisée ; correction légitime, motif, chaîne, immuabilité, droits inchangés.
-- Utilisateurs de rls_audit.test.sql : Alice (A, gestionnaire), Carol (A, collaboratrice), Dave (A, lecture seule),
-- Bob (B, gestionnaire). Données SYNTHÉTIQUES (préfixe c2e5…) ; une seule transaction annulée (C2ES-99).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

-- Tentative d'instruction : « NO_ERROR » ou « SQLSTATE message » ; effets annulés dans tous les cas (sous-transaction).
CREATE FUNCTION pg_temp.try(p text) RETURNS text LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE p;
  RETURN 'NO_ERROR';
EXCEPTION WHEN OTHERS THEN
  RETURN SQLSTATE || ' ' || SQLERRM;
END $$;
-- Trois réponses identiques → « IDENTIQUES : <réponse> » ; sinon les trois réponses.
CREATE FUNCTION pg_temp.same3(a text, b text, c text) RETURNS text LANGUAGE sql AS $$
  SELECT CASE WHEN a = b AND b = c THEN 'IDENTIQUES : ' || a ELSE 'DIFFÉRENTES : ' || a || ' | ' || b || ' | ' || c END $$;
GRANT EXECUTE ON FUNCTION pg_temp.try(text), pg_temp.same3(text, text, text) TO foret_app;

------------------------------------------------------------------------------
-- C2ES-S — structure
------------------------------------------------------------------------------
SELECT th.expect_value('C2ES-S01', 'Migration 0027 appliquée ; 0001 → 0026 inchangées (empreinte de l''ensemble) ; 0022 inchangée',
  $q$SELECT (SELECT status FROM meta.schema_migration WHERE version = '0027_soil_record_scope_hardening') || '|' ||
            (SELECT md5(string_agg(version || ':' || sha256, '|' ORDER BY version COLLATE "C")) FROM meta.schema_migration WHERE version < '0027') || '|' ||
            (SELECT left(sha256, 8) FROM meta.schema_migration WHERE version = '0022_soil_observations')$q$,
  'APPLIED|bb7969eb5cf80d57c77982af24fce4bd|c20794c3');
SELECT th.expect_value('C2ES-S02', 'Garde de portée « a_scope » active, BEFORE INSERT, SECURITY INVOKER, sur les six tables C1, exécutée avant b_before',
  $q$SELECT count(*) || '|' || bool_and(t.tgenabled = 'O' AND (t.tgtype & 2 > 0) AND (t.tgtype & 4 > 0) AND NOT p.prosecdef
                                          AND t.tgname COLLATE "C" < (c.relname || '_b_before') COLLATE "C")
     FROM pg_trigger t JOIN pg_proc p ON p.oid = t.tgfoid JOIN pg_class c ON c.oid = t.tgrelid
    WHERE t.tgname LIKE '%\_a\_scope' AND p.proname = 'guard_soil_write_scope'$q$, '6|true');
SELECT th.expect_value('C2ES-S03', 'core.before_soil_record : lectures filtrées par organisation et propriété, verrou des corrections conservé ; aucune autre fonction SECURITY DEFINER ajoutée',
  $q$SELECT (position('x.id = $1 AND x.organization_id = $2 AND x.property_id = $3 FOR UPDATE' IN pg_get_functiondef('core.before_soil_record()'::regprocedure)) > 0)::text || '|' ||
            (position('s.organization_id = NEW.organization_id AND s.property_id = NEW.property_id' IN pg_get_functiondef('core.before_soil_record()'::regprocedure)) > 0)::text || '|' ||
            (SELECT prosecdef FROM pg_proc WHERE oid = 'core.before_soil_record()'::regprocedure)::text || '|' ||
            (SELECT prosecdef FROM pg_proc WHERE oid = 'core.guard_soil_write_scope()'::regprocedure)::text$q$, 'true|true|true|false');

------------------------------------------------------------------------------
-- Données : A (deux propriétés ; Carol habilitée en écriture sur PA1 seulement), B (une propriété)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES
  ('c2e50000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'C2E PA1 (test)'),
  ('c2e50000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'C2E PA2 (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES
  ('c2e50001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a1', 'P1'),
  ('c2e50001-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('c2e50002-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a1', 'c2e50001-0000-0000-0000-0000000000a1', 'U1'),
  ('c2e50002-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50001-0000-0000-0000-0000000000a2', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis) VALUES
  ('c2e50003-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a1', 'c2e50002-0000-0000-0000-0000000000a1',
   'c2e50001-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'U1', 'document'),
  ('c2e50003-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50002-0000-0000-0000-0000000000a2',
   'c2e50001-0000-0000-0000-0000000000a2', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a1', id, 'write' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a3';
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', id, 'read' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a4';
-- PA2 : relevé T0 (corrigé, clos) → T1 (en vigueur) ; observation de sol S1.
INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on,
                                              slope_value, slope_unit, slope_method, confidence) VALUES
  ('c2e51000-0000-0000-0000-000000000000', '00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2',
   'DOCUMENT_TRANSCRIPTION', 'fiche (test)', '2026-05-01', 12.5, 'slope_pct', 'CLINOMETER', 'MEDIUM');
INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on,
                                              slope_value, slope_unit, slope_method, confidence, supersedes_id, supersede_reason) VALUES
  ('c2e51000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2',
   'DOCUMENT_TRANSCRIPTION', 'fiche (test)', '2026-05-01', 14, 'slope_pct', 'CLINOMETER', 'MEDIUM', 'c2e51000-0000-0000-0000-000000000000', 'erreur de lecture (test)');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence) VALUES
  ('c2e52000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2',
   'OTHER', 'fiche (test)', '2026-05-01', 'LOW');
RESET ROLE;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('c2e50000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'C2E PB (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('c2e50001-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('c2e50002-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e50001-0000-0000-0000-0000000000b1', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis) VALUES
  ('c2e50003-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e50002-0000-0000-0000-0000000000b1',
   'c2e50001-0000-0000-0000-0000000000b1', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence) VALUES
  ('c2e52000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e50003-0000-0000-0000-0000000000b1',
   'OTHER', 'fiche (test)', '2026-05-01', 'LOW');
RESET ROLE;
CREATE TEMP TABLE c2es_raw ON COMMIT DROP AS
  SELECT id, md5((to_jsonb(t) - 'superseded_at')::text) AS h, superseded_at IS NULL AS active FROM core.site_topography_observation t WHERE id::text LIKE 'c2e51%';
GRANT SELECT ON c2es_raw TO foret_app;

-- Insertion de correction de relevé : organisation, propriété, version d'UG, identifiant cité.
CREATE FUNCTION pg_temp.corr(org text, prop text, mu text, target text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.try(format($i$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator,
           observed_on, confidence, supersedes_id, supersede_reason) VALUES (%L, %L, %L, 'OTHER', 'sonde', '2026-06-01', 'LOW', %L, 'sonde (test)')$i$, org, prop, mu, target)) $$;
GRANT EXECUTE ON FUNCTION pg_temp.corr(text, text, text, text) TO foret_app;

------------------------------------------------------------------------------
-- C2ES-R — refus indiscernables
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('C2ES-R01', 'Identifiant inexistant refusé (23503, message fixe sans identifiant)',
  $q$SELECT pg_temp.corr('00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e50003-0000-0000-0000-0000000000b1', 'c2e59999-0000-0000-0000-000000000000')$q$,
  '23503 core.site_topography_observation : enregistrement remplacé absent de cette propriété');
SELECT th.expect_value('C2ES-R02', 'B sur SA propriété : identifiant inexistant, relevé ACTIF de A, relevé CLOS de A → réponses identiques (code et message)',
  $q$SELECT pg_temp.same3(
     pg_temp.corr('00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e50003-0000-0000-0000-0000000000b1', 'c2e59999-0000-0000-0000-000000000000'),
     pg_temp.corr('00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e50003-0000-0000-0000-0000000000b1', 'c2e51000-0000-0000-0000-000000000001'),
     pg_temp.corr('00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e50003-0000-0000-0000-0000000000b1', 'c2e51000-0000-0000-0000-000000000000'))$q$,
  'IDENTIQUES : 23503 core.site_topography_observation : enregistrement remplacé absent de cette propriété');
SELECT th.expect_value('C2ES-R03', 'B écrivant dans l''organisation A : refus 42501 identique quel que soit l''identifiant cité (inexistant, actif, clos)',
  $q$SELECT pg_temp.same3(
     pg_temp.corr('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2', 'c2e59999-0000-0000-0000-000000000000'),
     pg_temp.corr('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2', 'c2e51000-0000-0000-0000-000000000001'),
     pg_temp.corr('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2', 'c2e51000-0000-0000-0000-000000000000'))$q$,
  'IDENTIQUES : 42501 core.site_topography_observation : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)');
SELECT th.expect_value('C2ES-R04', 'Observation de sol liée : inexistante ou de A → réponses identiques',
  $q$SELECT pg_temp.same3(
     pg_temp.try($i$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, soil_observation_id)
       VALUES ('00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e50003-0000-0000-0000-0000000000b1', 'OTHER', 'x', '2026-06-01', 'LOW', 'c2e59999-0000-0000-0000-000000000000')$i$),
     pg_temp.try($i$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, soil_observation_id)
       VALUES ('00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e50003-0000-0000-0000-0000000000b1', 'OTHER', 'x', '2026-06-01', 'LOW', 'c2e52000-0000-0000-0000-000000000001')$i$),
     pg_temp.try($i$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, soil_observation_id)
       VALUES ('00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e50003-0000-0000-0000-0000000000b1', 'OTHER', 'x', '2026-06-01', 'LOW', 'c2e59998-0000-0000-0000-000000000000')$i$))$q$,
  'IDENTIQUES : 23514 core.site_topography_observation : observation de sol absente de cette propriété ou remplacée');
SELECT th.expect_value('C2ES-R05', 'Enregistrement parent (horizon) : inexistant ou observation de A → réponses identiques',
  $q$SELECT pg_temp.same3(
     pg_temp.try($i$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, confidence)
       VALUES ('00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e59999-0000-0000-0000-000000000000', 1, 'LOW')$i$),
     pg_temp.try($i$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, confidence)
       VALUES ('00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e52000-0000-0000-0000-000000000001', 1, 'LOW')$i$),
     pg_temp.try($i$INSERT INTO core.soil_horizon (organization_id, property_id, soil_observation_id, horizon_order, confidence)
       VALUES ('00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e59998-0000-0000-0000-000000000000', 1, 'LOW')$i$))$q$,
  'IDENTIQUES : 23503 core.soil_horizon : enregistrement parent absent de cette propriété (aucun enregistrement orphelin)');
RESET ROLE;

SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2ES-R06', 'Même organisation, propriété non autorisée : Carol sur PA1 (autorisée) citant inexistant / relevé actif de PA2 / relevé clos de PA2 → réponses identiques',
  $q$SELECT pg_temp.same3(
     pg_temp.corr('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a1', 'c2e50003-0000-0000-0000-0000000000a1', 'c2e59999-0000-0000-0000-000000000000'),
     pg_temp.corr('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a1', 'c2e50003-0000-0000-0000-0000000000a1', 'c2e51000-0000-0000-0000-000000000001'),
     pg_temp.corr('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a1', 'c2e50003-0000-0000-0000-0000000000a1', 'c2e51000-0000-0000-0000-000000000000'))$q$,
  'IDENTIQUES : 23503 core.site_topography_observation : enregistrement remplacé absent de cette propriété');
SELECT th.expect_value('C2ES-R07', 'Même organisation, propriété non autorisée : Carol écrivant dans PA2 → refus 42501 identique (inexistant, actif, clos)',
  $q$SELECT pg_temp.same3(
     pg_temp.corr('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2', 'c2e59999-0000-0000-0000-000000000000'),
     pg_temp.corr('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2', 'c2e51000-0000-0000-0000-000000000001'),
     pg_temp.corr('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2', 'c2e51000-0000-0000-0000-000000000000'))$q$,
  'IDENTIQUES : 42501 core.site_topography_observation : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)');
SELECT th.expect_value('C2ES-R08', 'Carol ne lit toujours pas PA2 (RLS inchangée) ; habilitée, elle crée un relevé sur PA1',
  $q$SELECT (SELECT count(*) FROM core.site_topography_observation WHERE property_id = 'c2e50000-0000-0000-0000-0000000000a2') || '|' ||
            pg_temp.try($i$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence)
              VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a1', 'c2e50003-0000-0000-0000-0000000000a1', 'OTHER', 'x', '2026-06-01', 'LOW')$i$)$q$,
  '0|NO_ERROR');
RESET ROLE;

SELECT th.expect_value('C2ES-R09', 'Aucune sonde n''a verrouillé, clos ni modifié les relevés de PA2 (contenu et état identiques)',
  $q$SELECT count(*) || '|' || count(*) FILTER (WHERE r.h = md5((to_jsonb(t) - 'superseded_at')::text) AND r.active = (t.superseded_at IS NULL))
     FROM c2es_raw r JOIN core.site_topography_observation t ON t.id = r.id$q$, '2|2');

------------------------------------------------------------------------------
-- C2ES-L — corrections légitimes et règles inchangées
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2ES-L01', 'Lecture seule (Dave, lecture sur PA2) : lit le relevé, correction refusée (42501), relevé inchangé',
  $q$SELECT (SELECT count(*) FROM core.site_topography_observation WHERE property_id = 'c2e50000-0000-0000-0000-0000000000a2') || '|' ||
            left(pg_temp.corr('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2', 'c2e51000-0000-0000-0000-000000000001'), 5)$q$,
  '2|42501');
RESET ROLE;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2ES-L02', 'Motif toujours obligatoire (23514) ; version déjà corrigée toujours refusée (23514) ; identifiant inexistant (23503)',
  $q$SELECT left(pg_temp.try($i$INSERT INTO core.site_topography_observation (organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence, supersedes_id)
              VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2', 'OTHER', 'x', '2026-06-01', 'LOW', 'c2e51000-0000-0000-0000-000000000001')$i$), 5) || '|' ||
            left(pg_temp.corr('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2', 'c2e51000-0000-0000-0000-000000000000'), 5) || '|' ||
            left(pg_temp.corr('00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2', 'c2e59999-0000-0000-0000-000000000000'), 5)$q$,
  '23514|23514|23503');
INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on,
                                              slope_value, slope_unit, slope_method, confidence, supersedes_id, supersede_reason) VALUES
  ('c2e51000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'c2e50000-0000-0000-0000-0000000000a2', 'c2e50003-0000-0000-0000-0000000000a2',
   'DOCUMENT_TRANSCRIPTION', 'fiche (test)', '2026-05-01', 15, 'slope_pct', 'CLINOMETER', 'MEDIUM', 'c2e51000-0000-0000-0000-000000000001', 'seconde lecture (test)');
SELECT th.expect_value('C2ES-L03', 'Correction légitime : même lignée, version remplacée close par la base, auteur posé par la base, chaîne T0 → T1 → T2',
  $q$SELECT string_agg(right(id::text, 1) || ':' || right(lineage_id::text, 1) || ':' || (superseded_at IS NULL) || ':' || coalesce(right(supersedes_id::text, 1), '-'), ',' ORDER BY id) || '|' ||
            (SELECT recorded_by FROM core.site_topography_observation WHERE id = 'c2e51000-0000-0000-0000-000000000002')
     FROM core.site_topography_observation WHERE id::text LIKE 'c2e51000%'$q$,
  '0:0:false:-,1:0:false:0,2:0:true:1|00000000-0000-0000-0000-0000000000a2');
SELECT th.expect_value('C2ES-L04', 'Historique intact : versions T0 et T1 identiques hors clôture ; modification et suppression toujours refusées',
  $q$SELECT (SELECT count(*) FROM c2es_raw r JOIN core.site_topography_observation t ON t.id = r.id WHERE r.h = md5((to_jsonb(t) - 'superseded_at')::text)) || '|' ||
            left(pg_temp.try($i$UPDATE core.site_topography_observation SET slope_value = 1 WHERE id = 'c2e51000-0000-0000-0000-000000000000'$i$), 5) || '|' ||
            left(pg_temp.try($i$DELETE FROM core.site_topography_observation WHERE id = 'c2e51000-0000-0000-0000-000000000000'$i$), 5)$q$,
  '2|42501|42501');
RESET ROLE;
SELECT th.expect_value('C2ES-L05', 'Propriétaire : garde d''immuabilité inchangée (modification et suppression refusées) ; correction hors propriété refusée comme un inexistant',
  $q$SELECT left(pg_temp.try($i$UPDATE core.site_topography_observation SET slope_value = 1 WHERE id = 'c2e51000-0000-0000-0000-000000000000'$i$), 5) || '|' ||
            left(pg_temp.try($i$DELETE FROM core.site_topography_observation WHERE id = 'c2e51000-0000-0000-0000-000000000000'$i$), 5) || '|' ||
            pg_temp.same3(pg_temp.corr('00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e50003-0000-0000-0000-0000000000b1', 'c2e51000-0000-0000-0000-000000000002'),
                          pg_temp.corr('00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e50003-0000-0000-0000-0000000000b1', 'c2e59999-0000-0000-0000-000000000000'),
                          pg_temp.corr('00000000-0000-0000-0000-0000000000b1', 'c2e50000-0000-0000-0000-0000000000b1', 'c2e50003-0000-0000-0000-0000000000b1', 'c2e51000-0000-0000-0000-000000000000'))$q$,
  '42501|42501|IDENTIQUES : 23503 core.site_topography_observation : enregistrement remplacé absent de cette propriété');
SELECT th.expect_value('C2ES-L06', 'Correction concurrente : verrou de la version remplacée conservé (FOR UPDATE dans la lecture limitée) ; une seconde correction de T1 reste refusée',
  $q$SELECT (position('FOR UPDATE' IN pg_get_functiondef('core.before_soil_record()'::regprocedure)) > 0)::text || '|' ||
            (SELECT count(*) FROM core.site_topography_observation WHERE supersedes_id = 'c2e51000-0000-0000-0000-000000000001')$q$, 'true|1');

ROLLBACK;

SELECT th.expect_value('C2ES-99', 'Fichier sans effet résiduel : aucune propriété, observation ni habilitation de test après ROLLBACK',
  $q$SELECT (SELECT count(*) FROM core.property WHERE id::text LIKE 'c2e5%') || '|' || (SELECT count(*) FROM core.site_topography_observation WHERE id::text LIKE 'c2e5%') || '|' ||
            (SELECT count(*) FROM core.soil_observation WHERE id::text LIKE 'c2e5%')$q$, '0|0|0');
