-- Étape 3 — foncier, partie NON spatiale (exécutable sans PostGIS).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

-- Données de départ, écrites par alice (gestionnaire A) et bob (gestionnaire B)
BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1');
INSERT INTO core.property (id, organization_id, name, psg_start, psg_end, area_cadastral_declared_ha, area_psg_declared_ha, declared_area_source)
  VALUES ('30000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété A1', '2027-01-01', '2047-01-01', 60, 50, 'test'),
         ('30000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'Propriété A2', NULL, NULL, NULL, NULL, NULL);
INSERT INTO core.owner (id, organization_id, kind, display_name) VALUES ('31000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'natural_person', 'Propriétaire A');
INSERT INTO core.owner_private (owner_id, organization_id, legal_name, city) VALUES ('31000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Nom légal test', 'Ville test');
INSERT INTO core.property_owner (organization_id, property_id, owner_id, ownership_right, share) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '31000000-0000-0000-0000-0000000000a1', 'full', 1);
INSERT INTO core.cadastral_parcel (id, organization_id, property_id, insee_code, section, number, area_cadastral_m2, source)
  VALUES ('32000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '71001', 'AB', '12', 250000, 'test'),
         ('32000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a2', '71001', 'AB', '13', 10000, 'test');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code, area_declared_ha)
  VALUES ('33000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '1', 45),
         ('33000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a2', '1', 1);
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code, area_declared_ha)
  VALUES ('34000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '33000000-0000-0000-0000-0000000000a1', '1a', 20),
         ('34000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '33000000-0000-0000-0000-0000000000a1', '1b', 25);
INSERT INTO core.mu_cadastral_link (organization_id, property_id, management_unit_id, cadastral_parcel_id, area_declared_ha)
  VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '34000000-0000-0000-0000-0000000000a1', '32000000-0000-0000-0000-0000000000a1', 20);
COMMIT;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1');
INSERT INTO core.property (id, organization_id, name) VALUES ('30000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'Propriété B1');
INSERT INTO core.cadastral_parcel (id, organization_id, property_id, insee_code, section, number, source)
  VALUES ('32000000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', '30000000-0000-0000-0000-0000000000b1', '71001', 'AB', '12', 'test');
COMMIT;

------------------------------------------------------------------------------
-- Gestionnaire A
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1');
SELECT th.expect_value('L01', 'A voit ses deux propriétés et aucune de B', $q$SELECT string_agg(name, ',' ORDER BY name) FROM core.property$q$, 'Propriété A1,Propriété A2');
SELECT th.expect_value('L02', 'A ne voit pas la parcelle cadastrale de B (même référence cadastrale, autre organisation)', $q$SELECT count(*)::text FROM core.cadastral_parcel WHERE id = '32000000-0000-0000-0000-0000000000b1'$q$, '0');
SELECT th.expect_value('L03', 'Gestionnaire : données personnelles du propriétaire visibles', $q$SELECT legal_name FROM core.owner_private$q$, 'Nom légal test');
SELECT th.expect_error('L04', 'Section cadastrale invalide (3 caractères) refusée par la longueur du champ', $q$INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '71001', 'abc', '1', 'test')$q$, '22001');
SELECT th.expect_error('L04b', 'Section cadastrale en minuscules refusée par le contrôle de format', $q$INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '71001', 'ab', '1', 'test')$q$, '23514');
SELECT th.expect_error('L05', 'Numéro de parcelle à 5 chiffres refusé par la longueur du champ', $q$INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '71001', 'A', '12345', 'test')$q$, '22001');
SELECT th.expect_error('L05b', 'Numéro de parcelle non numérique refusé par le contrôle de format', $q$INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '71001', 'A', '12a', 'test')$q$, '23514');
SELECT th.expect_error('L06', 'Code INSEE invalide refusé', $q$INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '7100X', 'A', '1', 'test')$q$, '23514');
SELECT th.expect_error('L07', 'Même parcelle cadastrale enregistrée deux fois dans l''organisation : refus', $q$INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a2', '71001', 'AB', '12', 'test')$q$, '23505');
SELECT th.expect_error('L08', 'UG rattachée à une parcelle forestière d''une autre propriété : refus', $q$INSERT INTO core.management_unit (organization_id, property_id, forest_parcel_id, code) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '33000000-0000-0000-0000-0000000000a2', 'X')$q$, '23503');
SELECT th.expect_error('L09', 'Lien UG ↔ parcelle cadastrale d''une autre propriété : refus', $q$INSERT INTO core.mu_cadastral_link (organization_id, property_id, management_unit_id, cadastral_parcel_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '34000000-0000-0000-0000-0000000000a2', '32000000-0000-0000-0000-0000000000a2')$q$, '23503');
SELECT th.expect_error('L10', 'Lien vers la parcelle cadastrale de B : refus', $q$INSERT INTO core.mu_cadastral_link (organization_id, property_id, management_unit_id, cadastral_parcel_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '34000000-0000-0000-0000-0000000000a2', '32000000-0000-0000-0000-0000000000b1')$q$, '23503');
SELECT th.expect_error('L11', 'Période de PSG incohérente refusée', $q$UPDATE core.property SET psg_end = '2020-01-01' WHERE id = '30000000-0000-0000-0000-0000000000a1'$q$, '23514');
SELECT th.expect_error('L12', 'Surface déclarée négative refusée', $q$UPDATE core.management_unit SET area_declared_ha = -1 WHERE code = '1a'$q$, '23514');
SELECT th.expect_error('L13', 'Quote-part de propriété > 1 refusée', $q$INSERT INTO core.property_owner (organization_id, property_id, owner_id, ownership_right, share) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a2', '31000000-0000-0000-0000-0000000000a1', 'joint_share', 1.5)$q$, '23514');
SELECT th.expect_error('L14', 'Rattacher un élément de A à une propriété de B : refus', $q$INSERT INTO core.forest_parcel (organization_id, property_id, code) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000b1', 'X')$q$, '23503');
SELECT th.expect_value('L15', 'Contrôle des surfaces déclarées : Σ UG − surface PSG = 45 − 50 = −5 ha (aucun verdict)',
  $q$SELECT sum_mu_declared_ha || '/' || area_psg_declared_ha || '/' || mu_minus_psg_ha FROM core.property_declared_area_gap WHERE property_id = '30000000-0000-0000-0000-0000000000a1'$q$, '45.0000/50.0000/-5.0000');
SELECT th.expect_value('L16', 'Contrôle des surfaces déclarées : Σ cadastre (25 ha) − surface cadastrale déclarée (60 ha)',
  $q$SELECT round(cadastral_sum_minus_declared_ha, 4)::text FROM core.property_declared_area_gap WHERE property_id = '30000000-0000-0000-0000-0000000000a1'$q$, '-35.0000');
SELECT th.expect_value('L17', 'Audit : création de la propriété journalisée', $q$SELECT count(*)::text FROM audit.audit_event WHERE table_name = 'property' AND operation = 'INSERT' AND row_id = '30000000-0000-0000-0000-0000000000a1'$q$, '1');
ROLLBACK;

------------------------------------------------------------------------------
-- Accès par propriété (carol, collaboratrice ; dave, lecture seule)
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1');
SELECT th.expect_value('L18', 'Collaboratrice sans accès accordé : aucune propriété visible', $q$SELECT count(*)::text FROM core.property$q$, '0');
SELECT th.expect_value('L19', 'Collaboratrice : données personnelles des propriétaires invisibles', $q$SELECT count(*)::text FROM core.owner_private$q$, '0');
SELECT th.expect_error('L20', 'Collaboratrice : ne peut pas s''accorder un accès', $q$INSERT INTO core.property_access (organization_id, property_id, membership_id, level) SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', id, 'write' FROM core.membership WHERE user_id = '00000000-0000-0000-0000-0000000000a3'$q$, '42501');
SELECT th.expect_error('L21', 'Collaboratrice : ne peut pas créer de propriété', $q$INSERT INTO core.property (organization_id, name) VALUES ('00000000-0000-0000-0000-0000000000a1', 'X')$q$, '42501');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1');
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', id, 'write' FROM core.membership WHERE user_id = '00000000-0000-0000-0000-0000000000a3' AND revoked_at IS NULL;
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', id, 'read' FROM core.membership WHERE user_id = '00000000-0000-0000-0000-0000000000a4' AND revoked_at IS NULL;
COMMIT;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1');
SELECT th.expect_value('L22', 'Collaboratrice avec accès en écriture à A1 : voit A1 seulement', $q$SELECT string_agg(name, ',') FROM core.property$q$, 'Propriété A1');
SELECT th.expect_value('L23', 'Collaboratrice : voit les UG de A1 seulement', $q$SELECT string_agg(code, ',' ORDER BY code) FROM core.management_unit$q$, '1a,1b');
SELECT th.expect_value('L24', 'Collaboratrice : peut créer une UG sur A1', $q$WITH i AS (INSERT INTO core.management_unit (organization_id, property_id, forest_parcel_id, code) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '33000000-0000-0000-0000-0000000000a1', '1c') RETURNING 1) SELECT count(*)::text FROM i$q$, '1');
SELECT th.expect_error('L25', 'Collaboratrice : ne peut pas écrire sur A2 (pas d''accès)', $q$INSERT INTO core.forest_parcel (organization_id, property_id, code) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a2', '2')$q$, '42501');
SELECT th.expect_value('L26', 'Collaboratrice : voit le nom du propriétaire de A1, pas ses données personnelles', $q$SELECT (SELECT count(*) FROM core.owner) || '/' || (SELECT count(*) FROM core.owner_private)$q$, '1/0');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1');
SELECT th.expect_value('L27', 'Lecture seule avec accès en lecture à A1 : lecture permise', $q$SELECT count(*)::text FROM core.management_unit$q$, '2');
SELECT th.expect_error('L28', 'Lecture seule : écriture refusée même avec accès', $q$INSERT INTO core.management_unit (organization_id, property_id, forest_parcel_id, code) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '33000000-0000-0000-0000-0000000000a1', '1d')$q$, '42501');
ROLLBACK;

------------------------------------------------------------------------------
-- Gestionnaire B
------------------------------------------------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1');
SELECT th.expect_value('L29', 'B ne voit que sa propriété', $q$SELECT string_agg(name, ',') FROM core.property$q$, 'Propriété B1');
SELECT th.expect_value('L30', 'B ne voit aucun propriétaire de A', $q$SELECT (SELECT count(*) FROM core.owner) || '/' || (SELECT count(*) FROM core.owner_private)$q$, '0/0');
SELECT th.expect_value('L31', 'B ne peut pas modifier une UG de A', $q$WITH u AS (UPDATE core.management_unit SET code = 'x' WHERE property_id = '30000000-0000-0000-0000-0000000000a1' RETURNING 1) SELECT count(*)::text FROM u$q$, '0');
SELECT th.expect_error('L32', 'B ne peut pas accorder à son membre un accès à une propriété de A', $q$INSERT INTO core.property_access (organization_id, property_id, membership_id, level) SELECT '00000000-0000-0000-0000-0000000000b1', '30000000-0000-0000-0000-0000000000a1', id, 'read' FROM core.membership WHERE user_id = '00000000-0000-0000-0000-0000000000b3'$q$, '23503');
ROLLBACK;
