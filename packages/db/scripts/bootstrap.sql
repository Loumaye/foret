-- Rôles de cluster (idempotent). À exécuter par un superutilisateur avant la première migration.
-- foret_owner : propriétaire des objets (migrations, administration), sans connexion.
-- foret_app   : rôle de l'API, soumis à la RLS (NOBYPASSRLS), sans privilège d'administration.
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'foret_owner') THEN
    CREATE ROLE foret_owner NOLOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS;
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'foret_app') THEN
    CREATE ROLE foret_app LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE NOBYPASSRLS;
  END IF;
END $$;

-- search_path de l'application (connexion en foret_app) : défini ici, une seule fois, et relu par les tests.
-- pg_catalog est toujours consulté en premier ; les schémas métier (app, core, ref, gov, audit, geo) sont
-- toujours qualifiés dans le code ; public porte les extensions (PostGIS, citext, pgcrypto, btree_gist).
ALTER ROLE foret_app SET search_path = public;
