-- Non-régression : fonctions PostGIS du projet appelées par foret_app avec le search_path de l'application.
-- Exécuté UNIQUEMENT si PostGIS est disponible (après spatial_step3.test.sql).
-- Origine : premier passage Docker, « function st_srid(public.geometry) does not exist » dans geo.area_ha
-- (foret_app sans USAGE sur le schéma public où PostGIS est installé). Correction : 0008s.
-- Toutes les écritures sont annulées (ROLLBACK).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

-- search_path déclaré pour le rôle de connexion de l'application (bootstrap.sql), lu en superutilisateur.
-- S'il n'est pas défini, on retombe sur le défaut du serveur et SR03 échoue.
SELECT coalesce((SELECT substring(c FROM '^search_path=(.*)$')
                   FROM pg_db_role_setting s CROSS JOIN unnest(s.setconfig) c
                  WHERE s.setrole = 'foret_app'::regrole AND s.setdatabase = 0 AND c LIKE 'search_path=%'),
                '"$user", public') AS app_search_path \gset

SELECT th.expect_value('SR01', 'PostGIS installé dans le schéma public', $q$SELECT n.nspname::text FROM pg_extension e JOIN pg_namespace n ON n.oid = e.extnamespace WHERE e.extname = 'postgis'$q$, 'public');
SELECT th.expect_value('SR02', 'foret_app : USAGE sur le schéma de PostGIS, jamais CREATE', $q$SELECT has_schema_privilege('foret_app', 'public', 'USAGE') || '/' || has_schema_privilege('foret_app', 'public', 'CREATE')$q$, 'true/false');
SELECT th.expect_value('SR03', 'search_path de l''application déclaré sur le rôle foret_app', $q$SELECT coalesce((SELECT substring(c FROM '^search_path=(.*)$') FROM pg_db_role_setting s CROSS JOIN unnest(s.setconfig) c WHERE s.setrole = 'foret_app'::regrole AND s.setdatabase = 0 AND c LIKE 'search_path=%'), 'non défini')$q$, 'public');
SELECT th.expect_value('SR04', 'Aucune fonction métier n''appelle PostGIS sans qualification ni search_path figé', $q$SELECT coalesce(string_agg(p.oid::regprocedure::text, ', ' ORDER BY 1), 'aucune') FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace WHERE n.nspname IN ('app', 'core', 'ref', 'geo', 'gov', 'audit') AND p.prosrc ~* '(^|[^.[:alnum:]_])st_[a-z]' AND NOT coalesce(array_to_string(p.proconfig, ',') ~ 'search_path=', false)$q$, 'aucune');

-- 1. Rôle foret_app, search_path de l'application -----------------------------------------
BEGIN;
SET LOCAL ROLE foret_app;
SELECT set_config('search_path', :'app_search_path', true) \g /dev/null
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

SELECT th.expect_value('SR05', 'Rôle et search_path effectifs = ceux de l''application', $q$SELECT current_user || ' / ' || current_setting('search_path')$q$, 'foret_app / public');
SELECT th.expect_value('SR06', 'geo.area_ha : carré de 100 m en Lambert-93 = 1 ha', $q$SELECT geo.area_ha(ST_MakeEnvelope(0, 0, 100, 100, 2154))::text$q$, '1');
SELECT th.expect_value('SR07', 'geo.area_ha : géométrie hors Lambert-93 → NULL', $q$SELECT coalesce(geo.area_ha(ST_MakeEnvelope(4.5, 46.6, 4.51, 46.61, 4326))::text, 'NULL')$q$, 'NULL');
SELECT th.expect_value('SR08', 'geo.area_ha inliné dans une requête (somme sur deux lignes : 1 + 2 ha)', $q$SELECT sum(geo.area_ha(g))::text FROM (VALUES (ST_MakeEnvelope(0, 0, 100, 100, 2154)), (ST_MakeEnvelope(0, 0, 200, 100, 2154))) t(g)$q$, '3');
SELECT th.expect_value('SR09', 'geo.to_l93 : point WGS84 (4,5° E ; 46,6° N) reprojeté en EPSG:2154, dans l''emprise Lambert-93', $q$SELECT ST_SRID(p) || '/' || (ST_X(p) BETWEEN 700000 AND 900000 AND ST_Y(p) BETWEEN 6500000 AND 6700000) FROM (SELECT geo.to_l93(ST_SetSRID(ST_MakePoint(4.5, 46.6), 4326)) AS p) t$q$, '2154/true');
SELECT th.expect_value('SR10', 'geo.to_l93 : géométrie sans SRID → NULL (aucun SRID supposé)', $q$SELECT coalesce(ST_AsText(geo.to_l93(ST_MakePoint(4.5, 46.6))), 'NULL')$q$, 'NULL');
SELECT th.expect_value('SR11', 'geo.intersection_area_ha : recouvrement de 50 m × 100 m = 0,5 ha ; disjoints = 0', $q$SELECT geo.intersection_area_ha(ST_MakeEnvelope(0, 0, 100, 100, 2154), ST_MakeEnvelope(50, 0, 150, 100, 2154)) || '/' || geo.intersection_area_ha(ST_MakeEnvelope(0, 0, 100, 100, 2154), ST_MakeEnvelope(500, 0, 600, 100, 2154))$q$, '0.5/0');
SELECT th.expect_value('SR12', 'Colonne générée area_sig_ha calculée à l''insertion par foret_app (cas de l''échec initial)', $q$WITH ins AS (INSERT INTO core.forest_parcel (organization_id, property_id, code, area_declared_ha, geom, geometry_status) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'SR-1', 1, ST_Multi(ST_MakeEnvelope(800000, 6600000, 800100, 6600100, 2154)), 'present') RETURNING area_sig_ha) SELECT area_sig_ha::text FROM ins$q$, '1');
SELECT th.expect_value('SR13', 'Parcelle cadastrale sans géométrie insérée par foret_app (area_sig_ha NULL)', $q$WITH ins AS (INSERT INTO core.cadastral_parcel (organization_id, property_id, insee_code, section, number, source) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', '71001', 'SR', '1', 'test') RETURNING area_sig_ha) SELECT coalesce(area_sig_ha::text, 'NULL') FROM ins$q$, 'NULL');

-- 2. Même rôle, search_path réduit à pg_catalog : les fonctions ne dépendent pas de celui de l'appelant ----
SELECT set_config('search_path', 'pg_catalog', true) \g /dev/null
SELECT th.expect_value('SR14', 'geo.area_ha avec search_path = pg_catalog', $q$SELECT geo.area_ha(public.ST_MakeEnvelope(0, 0, 100, 100, 2154))::text$q$, '1');
SELECT th.expect_value('SR15', 'geo.intersection_area_ha et geo.to_l93 avec search_path = pg_catalog', $q$SELECT geo.intersection_area_ha(public.ST_MakeEnvelope(0, 0, 100, 100, 2154), public.ST_MakeEnvelope(50, 0, 150, 100, 2154)) || '/' || public.ST_SRID(geo.to_l93(public.ST_SetSRID(public.ST_MakePoint(4.5, 46.6), 4326)))$q$, '0.5/2154');
SELECT th.expect_value('SR16', 'Colonne générée calculée avec search_path = pg_catalog', $q$WITH ins AS (INSERT INTO core.forest_parcel (organization_id, property_id, code, area_declared_ha, geom, geometry_status) VALUES ('00000000-0000-0000-0000-0000000000a1', '30000000-0000-0000-0000-0000000000a1', 'SR-2', 2, public.ST_Multi(public.ST_MakeEnvelope(800000, 6600000, 800200, 6600100, 2154)), 'present') RETURNING area_sig_ha) SELECT area_sig_ha::text FROM ins$q$, '2');
SELECT th.expect_value('SR17', 'Contrôle topologique (search_path figé) avec search_path = pg_catalog : recouvrement des deux parcelles de test = 1 ha', $q$SELECT count(*) || '/' || round(sum(overlap_ha)::numeric, 4) FROM core.check_forest_parcel_overlaps('30000000-0000-0000-0000-0000000000a1', 0)$q$, '1/1.0000');
SELECT th.expect_value('SR18', 'Import GeoJSON (search_path figé) avec search_path = pg_catalog : import inconnu refusé proprement', $q$SELECT core.import_geojson_polygon('00000000-0000-0000-0000-00000000dead', 'f', '{"type":"Polygon","coordinates":[[[0,0],[1,0],[1,1],[0,0]]]}', false)::text$q$, 'ERROR 42501');
ROLLBACK;
