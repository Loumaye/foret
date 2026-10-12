-- 5D-C2e : STRUCTURE synthétique du parcours de saisie (base jetable uniquement). Aucune donnée réelle.
-- Cette fixture ne crée AUCUNE observation : organisations, utilisateurs, habilitations, propriétés, unités de gestion,
-- visites et révisions seulement. Toutes les observations de pente du parcours sont saisies par la commande réelle
-- enter-slope-observation.ts.
--  - A : Alice (gestionnaire), Erin (collaboratrice, écriture sur la propriété), Dave (lecture seule, lecture sur la
--    propriété), Carol (collaboratrice sans habilitation sur la propriété) ;
--  - B : Bob (gestionnaire) ;
--  - visite A : révision 1 remplacée par la révision 2 (seule en vigueur).
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_owner;
INSERT INTO core.organization (id, name) VALUES ('00000000-0000-0000-0000-0000000000a1', 'ORG_A'), ('00000000-0000-0000-0000-0000000000b1', 'ORG_B');
INSERT INTO core.app_user (id, email, display_name, auth_issuer, auth_subject) VALUES
  ('00000000-0000-0000-0000-0000000000a2', 'alice@a.test', 'Alice', 'https://idp.test', 'oidc|alice'),
  ('00000000-0000-0000-0000-0000000000a3', 'erin@a.test', 'Erin', 'https://idp.test', 'oidc|erin'),
  ('00000000-0000-0000-0000-0000000000a4', 'dave@a.test', 'Dave', 'https://idp.test', 'oidc|dave'),
  ('00000000-0000-0000-0000-0000000000a5', 'carol@a.test', 'Carol', 'https://idp.test', 'oidc|carol'),
  ('00000000-0000-0000-0000-0000000000b2', 'bob@b.test', 'Bob', 'https://idp.test', 'oidc|bob');
INSERT INTO core.membership (organization_id, user_id, role) VALUES
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a2', 'manager'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a3', 'collaborator'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a4', 'read_only'),
  ('00000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a5', 'collaborator'),
  ('00000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b2', 'manager');
COMMIT;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('5c2e0000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété 5D-C2e A (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('5c2e0001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5c2e0000-0000-0000-0000-0000000000a1', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('5c2e0002-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5c2e0000-0000-0000-0000-0000000000a1', '5c2e0001-0000-0000-0000-0000000000a1', 'UA1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('5c2e0003-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5c2e0000-0000-0000-0000-0000000000a1', '5c2e0002-0000-0000-0000-0000000000a1',
          '5c2e0001-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'UA1', 'document');
INSERT INTO core.field_visit (id, organization_id, property_id) VALUES ('5c2e0006-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5c2e0000-0000-0000-0000-0000000000a1');
INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, observed_on, observer_as_written)
  VALUES ('5c2e0007-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '5c2e0000-0000-0000-0000-0000000000a1', '5c2e0006-0000-0000-0000-0000000000a1', 1, '2026-05-12', 'Observateur (test)');
INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, supersedes_revision_id, supersedes_revision_no, revision_reason, observed_on, observer_as_written)
  VALUES ('5c2e0007-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '5c2e0000-0000-0000-0000-0000000000a1', '5c2e0006-0000-0000-0000-0000000000a1', 2,
          '5c2e0007-0000-0000-0000-0000000000a1', 1, 'date corrigée (test)', '2026-05-13', 'Observateur (test)');
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', '5c2e0000-0000-0000-0000-0000000000a1', id, CASE user_id WHEN '00000000-0000-0000-0000-0000000000a3' THEN 'write' ELSE 'read' END
    FROM core.membership WHERE organization_id = '00000000-0000-0000-0000-0000000000a1'
     AND user_id IN ('00000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000a4');
COMMIT;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('5c2e0000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'Propriété 5D-C2e B (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('5c2e0001-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5c2e0000-0000-0000-0000-0000000000b1', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('5c2e0002-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5c2e0000-0000-0000-0000-0000000000b1', '5c2e0001-0000-0000-0000-0000000000b1', 'UB1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('5c2e0003-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '5c2e0000-0000-0000-0000-0000000000b1', '5c2e0002-0000-0000-0000-0000000000b1',
          '5c2e0001-0000-0000-0000-0000000000b1', 1, 1, '2020-01-01', 'UB1', 'document');
COMMIT;
