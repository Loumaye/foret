-- Frontière d'identité (0005b) et référentiel d'essences versionné (0005c).
-- S'exécute après rls_audit.test.sql (ORG_A, ORG_B, alice… déjà créés).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET LOCAL ROLE foret_owner;
INSERT INTO core.organization (id, name, archived_at) VALUES ('00000000-0000-0000-0000-0000000000c1', 'ORG_C_ARCHIVEE', now());
INSERT INTO core.app_user (id, email, display_name, auth_issuer, auth_subject, disabled_at) VALUES
  ('00000000-0000-0000-0000-0000000000a5', 'frank@a.test', 'Frank', 'https://idp.test', 'oidc|frank', NULL),
  ('00000000-0000-0000-0000-0000000000a6', 'gina@a.test', 'Gina', 'https://idp.test', 'oidc|gina', now()),
  ('00000000-0000-0000-0000-0000000000c2', 'hank@c.test', 'Hank', 'https://idp.test', 'oidc|hank', NULL),
  ('00000000-0000-0000-0000-0000000000d2', 'alice@autre-idp.test', 'Alice homonyme', 'https://autre-idp.test', 'oidc|alice', NULL);
INSERT INTO core.membership (organization_id, user_id, role, revoked_at) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a5', 'manager', now()),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a6', 'manager', NULL),
  ('00000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000c2', 'manager', NULL);
COMMIT;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT th.expect_error('I01', 'Le rôle applicatif ne peut pas fournir un user_id (set_context retiré)',
  $q$SELECT app.set_context('00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1')$q$, '42501');
SELECT th.expect_error('I02', 'Sujet inconnu : refus', $q$SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|inconnu', '00000000-0000-0000-0000-0000000000a1')$q$, '42501');
SELECT th.expect_error('I03', 'Utilisateur de A demandant le contexte de B : refus', $q$SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000b1')$q$, '42501');
SELECT th.expect_error('I04', 'Appartenance révoquée : refus', $q$SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|frank', '00000000-0000-0000-0000-0000000000a1')$q$, '42501');
SELECT th.expect_error('I05', 'Utilisateur désactivé : refus', $q$SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|gina', '00000000-0000-0000-0000-0000000000a1')$q$, '42501');
SELECT th.expect_error('I06', 'Organisation archivée : refus', $q$SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|hank', '00000000-0000-0000-0000-0000000000c1')$q$, '42501');
SELECT th.expect_error('I07', 'Même subject chez un autre fournisseur : aucune appartenance à A', $q$SELECT * FROM app.set_context_for_subject('https://autre-idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1')$q$, '42501');
SELECT th.expect_error('I08', 'Identité incomplète : refus', $q$SELECT * FROM app.set_context_for_subject('', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1')$q$, '42501');
SELECT th.expect_error('I09', 'Écriture directe d''un contexte forgé : refus', $q$INSERT INTO app.session_context (backend_pid, xact_id, user_id, organization_id, role) VALUES (pg_backend_pid(), pg_current_xact_id(), '00000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'manager')$q$, '42501');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT th.expect_value('I10', 'Identité résolue en interne : set_context_for_subject renvoie l''app_user du token',
  $q$SELECT (s.user_id = '00000000-0000-0000-0000-0000000000a2' AND s.role = 'manager')::text FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') s$q$, 'true');
SELECT th.expect_value('I11', 'Contexte établi : utilisateur et organisation proviennent de la résolution interne',
  $q$SELECT (app.current_user_id() = '00000000-0000-0000-0000-0000000000a2' AND app.current_org_id() = '00000000-0000-0000-0000-0000000000a1')::text$q$, 'true');
ROLLBACK;

-- Référentiel d'essences
BEGIN;
SET LOCAL ROLE foret_owner;
SELECT th.expect_error('SP01', 'Le code stable d''une essence ne peut pas être modifié', $q$UPDATE ref.species SET stable_code = 'quercus_sessiliflora' WHERE stable_code = 'quercus_petraea'$q$, '42501');
SELECT th.expect_error('SP02', 'Deux noms acceptés du même type sur une même période : refus', $q$INSERT INTO ref.species_name (stable_code, name_kind, name, is_accepted, source) VALUES ('quercus_petraea', 'scientific', 'Quercus sessiliflora', true, 'test')$q$, '23P01');
SELECT th.expect_value('SP03', 'Changement de nom daté : le code stable et l''historique sont conservés',
  $q$WITH closed AS (UPDATE ref.species_name SET validity = daterange(NULL, '2030-01-01') WHERE stable_code = 'quercus_petraea' AND name_kind = 'vernacular_fr' RETURNING 1),
          added AS (INSERT INTO ref.species_name (stable_code, name_kind, name, is_accepted, validity, source) SELECT 'quercus_petraea', 'vernacular_fr', 'Chêne rouvre (nom test)', true, daterange('2030-01-01', NULL), 'test' FROM closed RETURNING 1)
     SELECT (SELECT count(*) FROM added)::text$q$, '1');
SELECT th.expect_value('SP04', 'Nom en vigueur en 2029 puis en 2031 pour le même code stable',
  $q$SELECT (SELECT french_name FROM ref.species_names_at('2029-06-01') WHERE stable_code = 'quercus_petraea') || ' / ' || (SELECT french_name FROM ref.species_names_at('2031-06-01') WHERE stable_code = 'quercus_petraea')$q$, 'Chêne sessile / Chêne rouvre (nom test)');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT th.expect_value('SP05', 'Toutes les essences relèvent de la nomenclature provisoire (aucune bascule non choisie)',
  $q$SELECT string_agg(DISTINCT nomenclature_id, ',') || ' / ' || (SELECT status FROM ref.species_nomenclature WHERE id = 'DEV_PROVISIONAL') FROM ref.species$q$, 'DEV_PROVISIONAL / provisional_dev');
SELECT th.expect_value('SP06', 'Chaque essence a exactement un nom scientifique et un nom français acceptés aujourd''hui',
  $q$SELECT count(*)::text FROM ref.species_names_at(DATE '2026-10-03') WHERE scientific_name IS NULL OR french_name IS NULL$q$, '0');
SELECT th.expect_value('SP07', 'Rangs taxonomiques déduits du seed (hybrides, sous-espèces, genre), plus les 3 ajouts de 0045 (lot 4C-D6 : 1 espèce, 1 genre, 1 groupe)',
  $q$SELECT string_agg(taxon_rank || '=' || n, ',' ORDER BY taxon_rank) FROM (SELECT taxon_rank, count(*) n FROM ref.species GROUP BY taxon_rank) t$q$, 'genus=2,group=1,hybrid=2,species=27,subspecies=2');
ROLLBACK;
