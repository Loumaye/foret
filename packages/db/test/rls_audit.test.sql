-- Tests réels d'isolation multi-organisation, de RLS, d'audit et de gouvernance (sans PostGIS).
-- Exécuté par un superutilisateur ; chaque bloc applicatif passe en rôle foret_app (soumis à la RLS).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

-- Identifiants fixes
--   ORG_A 00000000-0000-0000-0000-0000000000a1   ORG_B 00000000-0000-0000-0000-0000000000b1
--   alice (A, manager)      …00a2   carol (A, collaborator) …00a3   dave (A, read_only) …00a4
--   bob   (B, manager)      …00b2   erin  (B, collaborator) …00b3

------------------------------------------------------------------------------
-- Données de départ (propriétaire)
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_owner;
INSERT INTO core.organization (id, name) VALUES
  ('00000000-0000-0000-0000-0000000000a1', 'ORG_A'),
  ('00000000-0000-0000-0000-0000000000b1', 'ORG_B');
INSERT INTO core.app_user (id, email, display_name, auth_issuer, auth_subject) VALUES
  ('00000000-0000-0000-0000-0000000000a2', 'alice@a.test', 'Alice', 'https://idp.test', 'oidc|alice'),
  ('00000000-0000-0000-0000-0000000000a3', 'carol@a.test', 'Carol', 'https://idp.test', 'oidc|carol'),
  ('00000000-0000-0000-0000-0000000000a4', 'dave@a.test', 'Dave', 'https://idp.test', 'oidc|dave'),
  ('00000000-0000-0000-0000-0000000000b2', 'bob@b.test', 'Bob', 'https://idp.test', 'oidc|bob'),
  ('00000000-0000-0000-0000-0000000000b3', 'erin@b.test', 'Erin', 'https://idp.test', 'oidc|erin');
INSERT INTO core.membership (organization_id, user_id, role) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', 'manager'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', 'collaborator'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a4', 'read_only'),
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b2', 'manager'),
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b3', 'collaborator');
COMMIT;

-- Données écrites par le chemin applicatif (foret_app + contexte)
BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1');
INSERT INTO core.attachment (id, organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES
  ('10000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'photo', 'a/photo-1.jpg', repeat('a', 64), 'image/jpeg', 1024, 'public'),
  ('10000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'cadastral_extract', 'a/releve.pdf', repeat('b', 64), 'application/pdf', 2048, 'confidential');
COMMIT;
BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1');
INSERT INTO core.attachment (id, organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES
  ('10000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'photo', 'b/photo-1.jpg', repeat('c', 64), 'image/jpeg', 4096, 'public');
SELECT gov.log_access('read', 'attachment', '10000000-0000-0000-0000-0000000000b1', 'ui');
COMMIT;

------------------------------------------------------------------------------
-- ORG_A (alice, manager)
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1');
SELECT th.expect_value('R01', 'A lit ses propres pièces jointes (2)', $q$SELECT count(*)::text FROM core.attachment$q$, '2');
SELECT th.expect_value('R02', 'A ne lit pas les données de B', $q$SELECT count(*)::text FROM core.attachment WHERE organization_id = '00000000-0000-0000-0000-0000000000b1'$q$, '0');
SELECT th.expect_value('R02b', 'A ne lit pas une pièce de B par son identifiant', $q$SELECT count(*)::text FROM core.attachment WHERE id = '10000000-0000-0000-0000-0000000000b1'$q$, '0');
SELECT th.expect_value('R03', 'A ne peut pas modifier les données de B (0 ligne touchée)', $q$WITH u AS (UPDATE core.attachment SET caption = 'piraté' WHERE organization_id = '00000000-0000-0000-0000-0000000000b1' RETURNING 1) SELECT count(*)::text FROM u$q$, '0');
SELECT th.expect_value('R04', 'A ne peut pas supprimer les données de B (0 ligne touchée)', $q$WITH d AS (DELETE FROM core.attachment WHERE organization_id = '00000000-0000-0000-0000-0000000000b1' RETURNING 1) SELECT count(*)::text FROM d$q$, '0');
SELECT th.expect_error('R05', 'A ne peut pas insérer une ligne au nom de B', $q$INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000b1', 'photo', 'x', repeat('d', 64), 'image/jpeg', 1, 'public')$q$, '42501');
SELECT th.expect_error('R06', 'A ne peut pas transférer sa ligne vers B (WITH CHECK)', $q$UPDATE core.attachment SET organization_id = '00000000-0000-0000-0000-0000000000b1' WHERE id = '10000000-0000-0000-0000-0000000000a1'$q$, '42501');
SELECT th.expect_value('R07', 'A ne voit que son organisation', $q$SELECT string_agg(name, ',' ORDER BY name) FROM core.organization$q$, 'ORG_A');
SELECT th.expect_value('R08', 'A ne voit que ses appartenances (3)', $q$SELECT count(*)::text FROM core.membership$q$, '3');
SELECT th.expect_value('R09', 'A ne voit que les utilisateurs de son organisation', $q$SELECT string_agg(display_name, ',' ORDER BY display_name) FROM core.app_user$q$, 'Alice,Carol,Dave');
SELECT th.expect_value('R10', 'Manager : pièce confidentielle visible', $q$SELECT count(*)::text FROM core.attachment WHERE sensitivity = 'confidential'$q$, '1');
SELECT th.expect_value('R11', 'Journal d''accès de B invisible pour A', $q$SELECT count(*)::text FROM gov.access_log$q$, '0');
SELECT th.expect_error('R12', 'Lien vers une pièce de B refusé', $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000b1', 'property', gen_random_uuid())$q$, '42501');
SELECT th.expect_value('R13', 'Audit : l''insertion d''une pièce par A est journalisée et visible par A', $q$SELECT count(*)::text FROM audit.audit_event WHERE table_name = 'attachment' AND operation = 'INSERT' AND row_id = '10000000-0000-0000-0000-0000000000a1' AND actor_user_id = '00000000-0000-0000-0000-0000000000a2'$q$, '1');
SELECT th.expect_value('R14', 'Audit : aucun événement de B visible par A', $q$SELECT count(*)::text FROM audit.audit_event WHERE organization_id = '00000000-0000-0000-0000-0000000000b1'$q$, '0');
SELECT th.expect_error('R15', 'Audit : modification refusée au rôle applicatif', $q$UPDATE audit.audit_event SET reason = 'x'$q$, '42501');
SELECT th.expect_error('R16', 'Audit : suppression refusée au rôle applicatif', $q$DELETE FROM audit.audit_event$q$, '42501');
SELECT th.expect_error('R17', 'Écriture directe du contexte de session refusée', $q$INSERT INTO app.session_context (backend_pid, xact_id, user_id, organization_id, role) VALUES (pg_backend_pid(), pg_current_xact_id(), '00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000b1', 'manager')$q$, '42501');
SELECT th.expect_error('R18', 'Empreinte SHA-256 invalide refusée', $q$INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000a1', 'photo', 'a/bad', 'xyz', 'image/jpeg', 1, 'public')$q$, '23514');
SELECT th.expect_error('R19', 'Relevé cadastral non confidentiel refusé', $q$INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000a1', 'cadastral_extract', 'a/r2', repeat('e', 64), 'application/pdf', 1, 'public')$q$, '23514');
SELECT th.expect_error('R20', 'Suppression exécutée sans approbation refusée', $q$INSERT INTO gov.deletion_request (organization_id, requested_by, scope, legal_basis, status, executed_at) VALUES ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', '{}', 'test', 'executed', now())$q$, '23514');
SELECT th.expect_error('R21', 'Auto-approbation d''une demande de suppression refusée', $q$INSERT INTO gov.deletion_request (organization_id, requested_by, scope, legal_basis, status, approved_by) VALUES ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', '{}', 'test', 'approved', '00000000-0000-0000-0000-0000000000a2')$q$, '23514');
SELECT th.expect_value('R22', 'Manager : politique de conservation créée', $q$WITH i AS (INSERT INTO gov.retention_policy (organization_id, data_class, duration_months, action, legal_basis) VALUES ('00000000-0000-0000-0000-0000000000a1', 'inventory_raw', 120, 'archive', 'Décision de l''organisation (test)') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('R23', 'Import SIG : CRS cible autre que EPSG:2154 refusé', $q$INSERT INTO core.geo_import (organization_id, source_kind, source_label, source_crs, target_crs, operator_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'gps', 'test', 'EPSG:4326', 'EPSG:4326', '00000000-0000-0000-0000-0000000000a2')$q$, '23514');
SELECT th.expect_error('R24', 'Import SIG : reprojection non décrite refusée', $q$INSERT INTO core.geo_import (organization_id, source_kind, source_label, source_crs, target_crs, operator_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'gps', 'test', 'EPSG:4326', 'EPSG:2154', '00000000-0000-0000-0000-0000000000a2')$q$, '23514');
SELECT th.expect_error('R25', 'Import SIG de fichier sans pièce d''origine ni empreinte refusé', $q$INSERT INTO core.geo_import (organization_id, source_kind, source_label, source_crs, target_crs, transformation, operator_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'geojson', 'test', 'EPSG:4326', 'EPSG:2154', 'EPSG:4326->EPSG:2154', '00000000-0000-0000-0000-0000000000a2')$q$, '23514');
SELECT th.expect_value('R26', 'Import SIG complet accepté', $q$WITH i AS (INSERT INTO core.geo_import (organization_id, source_kind, source_label, original_attachment_id, original_sha256, source_crs, target_crs, transformation, stated_accuracy_m, operator_id) VALUES ('00000000-0000-0000-0000-0000000000a1', 'geojson', 'limites.geojson', '10000000-0000-0000-0000-0000000000a1', repeat('a', 64), 'EPSG:4326', 'EPSG:2154', 'EPSG:4326->EPSG:2154 (PROJ)', 5, '00000000-0000-0000-0000-0000000000a2') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_value('R27', 'Journal d''accès : écriture par A', $q$SELECT (gov.log_access('read', 'attachment', '10000000-0000-0000-0000-0000000000a2', 'ui') > 0)::text$q$, 'true');
SELECT th.expect_value('R28', 'Journal d''accès : A voit sa ligne', $q$SELECT count(*)::text FROM gov.access_log$q$, '1');
SELECT th.expect_error('R29', 'Journal d''accès : modification refusée', $q$UPDATE gov.access_log SET channel = 'api'$q$, '42501');
ROLLBACK;

------------------------------------------------------------------------------
-- ORG_A (carol, collaborator) et (dave, read_only)
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1');
SELECT th.expect_value('R30', 'Collaborateur : pièce confidentielle invisible (1 visible sur 2)', $q$SELECT count(*)::text FROM core.attachment$q$, '1');
SELECT th.expect_error('R31', 'Collaborateur : création d''une pièce confidentielle refusée', $q$INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000a1', 'deed', 'a/acte.pdf', repeat('f', 64), 'application/pdf', 1, 'confidential')$q$, '42501');
SELECT th.expect_value('R32', 'Collaborateur : création d''une pièce publique acceptée', $q$WITH i AS (INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000a1', 'photo', 'a/p2.jpg', repeat('1', 64), 'image/jpeg', 10, 'public') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('R33', 'Collaborateur : politique de conservation refusée (gestionnaire requis)', $q$INSERT INTO gov.retention_policy (organization_id, data_class, duration_months, action, legal_basis) VALUES ('00000000-0000-0000-0000-0000000000a1', 'photos', 12, 'delete', 'x')$q$, '42501');
SELECT th.expect_value('R34', 'Collaborateur : journal d''audit non consultable', $q$SELECT count(*)::text FROM audit.audit_event$q$, '0');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1');
SELECT th.expect_value('R35', 'Lecture seule : lecture autorisée', $q$SELECT count(*)::text FROM core.attachment$q$, '1');
SELECT th.expect_error('R36', 'Lecture seule : écriture refusée', $q$INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000a1', 'photo', 'a/p3.jpg', repeat('2', 64), 'image/jpeg', 10, 'public')$q$, '42501');
SELECT th.expect_value('R37', 'Lecture seule : modification sans effet', $q$WITH u AS (UPDATE core.attachment SET caption = 'x' RETURNING 1) SELECT count(*)::text FROM u$q$, '0');
ROLLBACK;

------------------------------------------------------------------------------
-- ORG_B (bob, manager) : symétrie
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1');
SELECT th.expect_value('R38', 'B lit ses propres pièces (1)', $q$SELECT count(*)::text FROM core.attachment$q$, '1');
SELECT th.expect_value('R39', 'B ne lit pas les données de A', $q$SELECT count(*)::text FROM core.attachment WHERE organization_id = '00000000-0000-0000-0000-0000000000a1'$q$, '0');
SELECT th.expect_value('R40', 'B ne peut pas modifier A', $q$WITH u AS (UPDATE core.attachment SET caption = 'x' WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' RETURNING 1) SELECT count(*)::text FROM u$q$, '0');
SELECT th.expect_value('R41', 'B ne peut pas supprimer A', $q$WITH d AS (DELETE FROM core.attachment WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' RETURNING 1) SELECT count(*)::text FROM d$q$, '0');
SELECT th.expect_value('R42', 'B ne voit aucun événement d''audit de A', $q$SELECT count(*)::text FROM audit.audit_event WHERE organization_id = '00000000-0000-0000-0000-0000000000a1'$q$, '0');
SELECT th.expect_value('R43', 'B voit son propre journal d''accès', $q$SELECT count(*)::text FROM gov.access_log$q$, '1');
ROLLBACK;

------------------------------------------------------------------------------
-- Contexte absent, forgé, expiré, invalide
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT th.expect_value('R44', 'Sans contexte : aucune ligne lisible', $q$SELECT count(*)::text FROM core.attachment$q$, '0');
SELECT th.expect_value('R45', 'Sans contexte : aucune organisation visible', $q$SELECT count(*)::text FROM core.organization$q$, '0');
SELECT th.expect_error('R46', 'Sans contexte : insertion refusée', $q$INSERT INTO core.attachment (organization_id, kind, storage_key, sha256, mime_type, size_bytes, sensitivity) VALUES ('00000000-0000-0000-0000-0000000000a1', 'photo', 'x', repeat('3', 64), 'image/jpeg', 1, 'public')$q$, '42501');
SELECT th.expect_value('R47', 'Sans contexte : modification sans effet', $q$WITH u AS (UPDATE core.attachment SET caption = 'x' RETURNING 1) SELECT count(*)::text FROM u$q$, '0');
SELECT th.expect_error('R48', 'Sans contexte : journal d''accès refusé', $q$SELECT gov.log_access('read', 'x', 'y', 'ui')$q$, '42501');
SELECT set_config('app.org_id', '00000000-0000-0000-0000-0000000000a1', true);
SELECT set_config('app.user_id', '00000000-0000-0000-0000-0000000000a2', true);
SELECT th.expect_value('R49', 'Contexte forgé par set_config : aucun accès', $q$SELECT count(*)::text FROM core.attachment$q$, '0');
SELECT th.expect_error('R50', 'Contexte pour une organisation dont l''utilisateur n''est pas membre : refus', $q$SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000b1')$q$, '42501');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1');
COMMIT;
BEGIN;
SET LOCAL ROLE foret_app;
SELECT th.expect_value('R51', 'Contexte expiré : la transaction suivante ne voit rien', $q$SELECT count(*)::text FROM core.attachment$q$, '0');
ROLLBACK;

------------------------------------------------------------------------------
-- Propriétaire / référentiels / méta
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_owner;
SELECT th.expect_error('R52', 'Audit : modification refusée même au propriétaire', $q$UPDATE audit.audit_event SET reason = 'x'$q$, '42501');
SELECT th.expect_error('R53', 'Audit : suppression refusée même au propriétaire', $q$DELETE FROM audit.audit_event$q$, '42501');
SELECT th.expect_error('R54', 'Communes : périodes de validité chevauchantes refusées', $q$INSERT INTO ref.commune (insee_code, name, department_code, region_code, validity, source_label) VALUES ('71001', 'Test', '71', '27', daterange('2020-01-01', NULL), 'test'), ('71001', 'Test bis', '71', '27', daterange('2024-01-01', NULL), 'test')$q$, '23P01');
SELECT th.expect_error('R55', 'Métrique avec unité de nature différente refusée', $q$INSERT INTO ref.metric (code, kind, canonical_unit, label) VALUES ('bad', 'length', 'ha', 'x')$q$, '23514');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT th.expect_value('R56', 'Référentiels lisibles sans contexte : unités', $q$SELECT count(*)::text FROM ref.unit$q$, '22');
SELECT th.expect_value('R57', 'Référentiels lisibles sans contexte : essences (31 du seed + 3 ajouts de 0045, lot 4C-D6)', $q$SELECT count(*)::text FROM ref.species$q$, '34');
SELECT th.expect_error('R58', 'Référentiels non modifiables par l''application', $q$INSERT INTO ref.species (stable_code, species_group, source_note, nomenclature_id) VALUES ('x', 'conifer', 'x', 'DEV_PROVISIONAL')$q$, '42501');
ROLLBACK;

SELECT th.expect_value('R59', 'Toute table portant organization_id a la RLS activée et forcée',
  $q$SELECT count(*)::text FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
     WHERE n.nspname IN ('core', 'gov', 'audit') AND c.relkind IN ('r', 'p')
       AND EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = c.oid AND a.attname = 'organization_id' AND NOT a.attisdropped)
       AND NOT (c.relrowsecurity AND c.relforcerowsecurity)$q$, '0');
SELECT th.expect_value('R60', 'Toute table portant organization_id a une politique pour foret_app',
  $q$SELECT count(*)::text FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
     WHERE n.nspname IN ('core', 'gov', 'audit') AND c.relkind IN ('r', 'p')
       AND EXISTS (SELECT 1 FROM pg_attribute a WHERE a.attrelid = c.oid AND a.attname = 'organization_id' AND NOT a.attisdropped)
       AND NOT EXISTS (SELECT 1 FROM pg_policy p WHERE p.polrelid = c.oid AND (SELECT oid FROM pg_roles WHERE rolname = 'foret_app') = ANY (p.polroles))$q$, '0');
SELECT th.expect_value('R61', 'foret_app ne contourne pas la RLS et n''est pas superutilisateur',
  $q$SELECT (rolbypassrls OR rolsuper)::text FROM pg_roles WHERE rolname = 'foret_app'$q$, 'false');
SELECT th.expect_value('R62', 'Chaque migration spatiale a le statut conforme à la disponibilité de PostGIS (0 écart)',
  $q$SELECT count(*) FILTER (WHERE status <> CASE WHEN EXISTS (SELECT 1 FROM pg_available_extensions WHERE name = 'postgis') THEN 'APPLIED' ELSE 'NOT_EXECUTED_MISSING_POSTGIS' END)::text
     FROM meta.schema_migration WHERE version ~ '^[0-9]{4}s_'$q$, '0');
