-- Migration 0007 : provenance, liens parcelles forestières ↔ cadastre, statut des géométries.
-- S'exécute après step3_land.test.sql (propriétés A1, A2 de ORG_A ; B1 de ORG_B).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1');
INSERT INTO core.cadastral_parcel (id, organization_id, property_id, commune_name, section, number, source)
  VALUES ('35000000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'Commune test', 'H', '4', 'test');
INSERT INTO core.forest_parcel_cadastral_link (organization_id, property_id, forest_parcel_id, cadastral_parcel_id)
  VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '33000000-0000-0000-0000-0000000000a1', '35000000-0000-0000-0000-0000000000a1');
INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, value_text, source_attachment_id, page, locator, excerpt, method)
  VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'cadastral_parcel', '35000000-0000-0000-0000-0000000000a1', 'number', '4', '10000000-0000-0000-0000-0000000000a1', 3, 'Tableau cadastral, ligne H 4', 'H 4', 'manual_transcription');
INSERT INTO core.reconstruction_finding (organization_id, property_id, kind, code, message)
  VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'missing', 'INSEE_MISSING', 'Code INSEE absent de la source');
COMMIT;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1');
SELECT th.expect_value('V01', 'Parcelle cadastrale sans INSEE ni préfixe acceptée si la commune est nommée (rien n''est inventé)', $q$SELECT coalesce(insee_code, '∅') || '/' || coalesce(prefix, '∅') || '/' || commune_name FROM core.cadastral_parcel WHERE id = '35000000-0000-0000-0000-0000000000a1'$q$, '∅/∅/Commune test');
SELECT th.expect_error('V02', 'Parcelle cadastrale sans INSEE ni commune refusée', $q$INSERT INTO core.cadastral_parcel (organization_id, property_id, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'H', '5', 'test')$q$, '23514');
SELECT th.expect_error('V03', 'Même référence (commune, section, numéro) en double refusée', $q$INSERT INTO core.cadastral_parcel (organization_id, property_id, commune_name, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a2', 'COMMUNE TEST', 'H', '4', 'test')$q$, '23505');
SELECT th.expect_value('V04', 'Géométrie absente par défaut, explicitement', $q$SELECT string_agg(DISTINCT geometry_status, ',') FROM core.cadastral_parcel$q$, 'absent');
SELECT th.expect_error('V05', 'Statut de géométrie inconnu refusé', $q$UPDATE core.forest_parcel SET geometry_status = 'approximate' WHERE id = '33000000-0000-0000-0000-0000000000a1'$q$, '23514');
SELECT th.expect_error('V06', 'Lien parcelle forestière ↔ cadastre entre deux propriétés refusé', $q$INSERT INTO core.forest_parcel_cadastral_link (organization_id, property_id, forest_parcel_id, cadastral_parcel_id) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '33000000-0000-0000-0000-0000000000a1', '32000000-0000-0000-0000-0000000000a2')$q$, '23503');
SELECT th.expect_error('V07', 'Provenance sans document source refusée', $q$INSERT INTO core.data_provenance (organization_id, property_id, entity_type, entity_id, field_name, locator, method) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'property', gen_random_uuid(), 'name', 'x', 'manual_transcription')$q$, '23514');
SELECT th.expect_value('V08', 'Parcelles cadastrales non rattachées à une parcelle forestière listées', $q$SELECT count(*)::text FROM core.cadastral_parcel_unassigned WHERE property_id = '30000000-0000-0000-0000-0000000000a1'$q$, '1');
ROLLBACK;

BEGIN;
SET LOCAL ROLE foret_app;
SELECT * FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1');
SELECT th.expect_value('V09', 'B ne voit ni la provenance, ni les constats, ni les liens de A', $q$SELECT (SELECT count(*) FROM core.data_provenance) || '/' || (SELECT count(*) FROM core.reconstruction_finding) || '/' || (SELECT count(*) FROM core.forest_parcel_cadastral_link)$q$, '0/0/0');
ROLLBACK;
