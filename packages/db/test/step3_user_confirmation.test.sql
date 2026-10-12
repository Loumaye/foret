-- Migration 0008 : valeurs déclarées par un utilisateur (codes INSEE) et résolution des constats.
-- S'exécute après step3_provenance.test.sql (propriété A1 de ORG_A, parcelle « Commune test » H 4 sans INSEE).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1');
UPDATE core.property SET department_code = '71' WHERE id = '30000000-0000-0000-0000-0000000000a1';
INSERT INTO core.cadastral_parcel (id, organization_id, property_id, commune_name, section, number, source) VALUES
  ('36000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'Commune test', 'H', '7', 'test'),
  ('36000000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'Autre commune', 'C', '1', 'test');
INSERT INTO core.reconstruction_finding (id, organization_id, property_id, kind, code, message)
  VALUES ('37000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'missing', 'INSEE_CODE_MISSING', 'Code INSEE absent de la source');

SELECT th.expect_error('U01', 'Code INSEE au mauvais format refusé', $q$SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune test', '7142', 'vérifié')$q$, '22023');
SELECT th.expect_error('U02', 'Code INSEE hors du département de la propriété refusé', $q$SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune test', '21426', 'vérifié')$q$, '22023');
SELECT th.expect_error('U03', 'Déclaration vide refusée', $q$SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune test', '71426', '  ')$q$, '22023');
SELECT th.expect_error('U04', 'Commune sans parcelle dans la propriété refusée', $q$SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune inconnue', '71426', 'vérifié')$q$, 'P0002');
-- Appel et contrôle de l'état séparés : une requête ne voit pas les écritures d'une fonction qu'elle appelle.
SELECT th.expect_value('U05', 'Renseignement d''une commune nommée (casse du nom ignorée) : 2 parcelles', $q$SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'COMMUNE TEST', '71426', 'Codes vérifiés par l''utilisateur')::text$q$, '2');
SELECT th.expect_value('U05b', 'Toutes les parcelles de la commune portent le code', $q$SELECT string_agg(coalesce(insee_code, '∅'), ',' ORDER BY number) FROM core.cadastral_parcel WHERE commune_name = 'Commune test'$q$, '71426,71426');
SELECT th.expect_value('U06', 'Préfixe non touché', $q$SELECT count(*)::text FROM core.cadastral_parcel WHERE commune_name = 'Commune test' AND prefix IS NOT NULL$q$, '0');
SELECT th.expect_value('U07', 'Provenance user_statement par parcelle : sans pièce, déclaration et auteur conservés', $q$SELECT count(*)::text || '/' || bool_and(source_attachment_id IS NULL AND excerpt = 'Codes vérifiés par l''utilisateur' AND recorded_by = app.current_user_id() AND value_text = '71426') FROM core.data_provenance WHERE field_name = 'insee_code' AND method = 'user_statement'$q$, '2/true');
SELECT th.expect_value('U08', 'Constat INSEE toujours ouvert tant qu''une commune reste sans code', $q$SELECT status FROM core.reconstruction_finding WHERE id = '37000000-0000-0000-0000-0000000000a1'$q$, 'open');
SELECT th.expect_error('U09', 'Code différent pour une commune déjà renseignée refusé', $q$SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune test', '71115', 'vérifié')$q$, '23514');
SELECT th.expect_value('U10', 'Reconfirmer le même code ne crée rien', $q$SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune test', '71426', 'vérifié')::text$q$, '0');
SELECT th.expect_value('U11', 'Dernière commune renseignée : 1 parcelle', $q$SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Autre commune', '71115', 'vérifié')::text$q$, '1');
SELECT th.expect_value('U11b', 'Plus aucune parcelle sans INSEE : constat résolu avec note, date et auteur', $q$SELECT status || '/' || (resolution_note IS NOT NULL AND resolved_at IS NOT NULL AND resolved_by = app.current_user_id()) FROM core.reconstruction_finding WHERE id = '37000000-0000-0000-0000-0000000000a1'$q$, 'resolved/true');
SELECT th.expect_error('U12', 'Provenance user_statement sans déclaration refusée', $q$INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, locator, method, recorded_by) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'property', gen_random_uuid(), 'name', 'x', 'user_statement', app.current_user_id())$q$, '23514');
SELECT th.expect_error('U13', 'Constat clos sans note de résolution refusé', $q$UPDATE core.reconstruction_finding SET status = 'accepted', resolution_note = NULL, resolved_at = NULL, resolved_by = NULL WHERE id = '37000000-0000-0000-0000-0000000000a1'$q$, '23514');
SELECT th.expect_value('U14', 'Changements audités (parcelles et constat)', $q$SELECT (count(*) FILTER (WHERE table_name = 'cadastral_parcel' AND operation = 'UPDATE') >= 3 AND count(*) FILTER (WHERE table_name = 'reconstruction_finding' AND operation = 'UPDATE') >= 1)::text FROM audit.audit_event WHERE actor_user_id = app.current_user_id()$q$, 'true');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1');
SELECT th.expect_error('U15', 'B ne peut pas renseigner l''INSEE d''une propriété de A', $q$SELECT core.confirm_commune_insee('30000000-0000-0000-0000-0000000000a1', 'Commune test', '71426', 'vérifié')$q$, '42501');
ROLLBACK;
