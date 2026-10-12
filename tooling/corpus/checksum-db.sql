-- Empreinte du contenu de toutes les tables des schémas core, inv et ref (contenu trié), sauf ce que l'étape 5B
-- écrit par construction : ref.territory, ref.territory_relation et, dans core.attachment, les pièces du corpus
-- (storage_key « corpus/… »). Une ligne « schéma.table|lignes|md5 » par table. Contrôle : un chargement documentaire
-- ne modifie aucune donnée Combes (étapes 3, 4B, 4C) ni aucun autre référentiel.
\set ON_ERROR_STOP 1
\pset tuples_only on
\pset format unaligned
CREATE FUNCTION pg_temp.cs(s text, t text) RETURNS text LANGUAGE plpgsql AS $$
DECLARE n bigint; h text; w text := CASE WHEN s = 'core' AND t = 'attachment' THEN 'WHERE x.storage_key NOT LIKE ''corpus/%''' ELSE '' END;
BEGIN
  EXECUTE format('SELECT count(*), md5(coalesce(string_agg(x::text, ''|'' ORDER BY x::text), '''')) FROM %I.%I x %s', s, t, w) INTO n, h;
  RETURN s || '.' || t || '|' || n || '|' || h;
END $$;
SELECT pg_temp.cs(table_schema, table_name) FROM information_schema.tables
 WHERE table_schema IN ('core', 'inv', 'ref') AND table_type = 'BASE TABLE'
   AND (table_schema, table_name) NOT IN (('ref', 'territory'), ('ref', 'territory_relation'))
 ORDER BY table_schema, table_name;
