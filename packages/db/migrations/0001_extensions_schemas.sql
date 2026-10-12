-- 0001 — Extensions non spatiales, schémas, journal des migrations.
-- PostGIS est installé par 0001s_postgis.sql (migration spatiale séparée).
-- Exécuté par un superutilisateur (création d'extensions), puis objets attribués à foret_owner.

CREATE EXTENSION IF NOT EXISTS pgcrypto;
CREATE EXTENSION IF NOT EXISTS btree_gist;
CREATE EXTENSION IF NOT EXISTS citext;

CREATE SCHEMA IF NOT EXISTS app AUTHORIZATION foret_owner;   -- contexte d'exécution (organisation, utilisateur)
CREATE SCHEMA IF NOT EXISTS core AUTHORIZATION foret_owner;  -- données clients
CREATE SCHEMA IF NOT EXISTS ref AUTHORIZATION foret_owner;   -- référentiels plateforme
CREATE SCHEMA IF NOT EXISTS gov AUTHORIZATION foret_owner;   -- gouvernance des données
CREATE SCHEMA IF NOT EXISTS audit AUTHORIZATION foret_owner; -- journal d'audit
CREATE SCHEMA IF NOT EXISTS geo AUTHORIZATION foret_owner;   -- fonctions et domaines spatiaux (remplis par les migrations *s)

REVOKE ALL ON SCHEMA public FROM PUBLIC;
GRANT USAGE ON SCHEMA app, core, ref, gov, audit, geo TO foret_app;
