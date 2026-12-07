-- Étape 5D-D2c, lot G1 — référentiel des unités de volume empilé (stère, migration 0039). Non spatial.
-- Décisions D2C-D10 et R-10 (option A, 2026-12-07). Tout le fichier s'exécute dans UNE transaction annulée (ROLLBACK).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

------------------------------------------------------------------------------
-- LGS-00 — structure après migration, compatibilité
------------------------------------------------------------------------------
SELECT th.expect_value('LGS-00a', 'Migration 0039 appliquée ; 0001 → 0038 inchangées (49 fichiers antérieurs)',
  $q$SELECT (SELECT count(*) FROM meta.schema_migration WHERE version = '0039_stacked_volume_unit' AND status = 'APPLIED') || '|' ||
            (SELECT count(*) FROM meta.schema_migration WHERE version < '0039')$q$, '1|49');
SELECT th.expect_value('LGS-00b', 'Référentiel du volume empilé : RLS activée et forcée, lecture seule pour foret_app, immuable, audité',
  $q$SELECT c.relrowsecurity::text || c.relforcerowsecurity::text || '|' ||
            (SELECT string_agg(t.tgname, ',' ORDER BY t.tgname COLLATE "C") FROM pg_trigger t WHERE t.tgrelid = c.oid AND NOT t.tgisinternal) || '|' ||
            has_table_privilege('foret_app', c.oid, 'SELECT')::text || has_table_privilege('foret_app', c.oid, 'INSERT')::text ||
            has_table_privilege('foret_app', c.oid, 'UPDATE')::text || has_table_privilege('foret_app', c.oid, 'DELETE')::text
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname = 'ref' AND c.relname = 'stacked_volume_unit'$q$,
  'truetrue|stacked_volume_unit_audit,stacked_volume_unit_immutable|truefalsefalsefalse');
SELECT th.expect_value('LGS-00c', 'ref.unit inchangé : 22 unités, aucun stère parmi les unités de bois plein ; aucune colonne de facteur de conversion dans le nouveau référentiel',
  $q$SELECT (SELECT count(*) FROM ref.unit) || '|' || (SELECT count(*) FROM ref.unit WHERE code ~* 'st[eè]re') || '|' ||
            (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'ref' AND table_name = 'stacked_volume_unit' AND column_name ~ 'factor|coef')$q$, '22|0|0');

------------------------------------------------------------------------------
-- LGS-01 — contenu
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT th.expect_value('LGS-01a', 'Le stère, volume empilé, est lisible par l''application, même sans contexte d''organisation',
  $q$SELECT string_agg(code || ':' || label || ':' || symbol || ':' || quantity, ',' ORDER BY code COLLATE "C") FROM ref.stacked_volume_unit$q$, 'stere:stère:st:STACKED_VOLUME');

------------------------------------------------------------------------------
-- LGS-02 — référentiel figé
------------------------------------------------------------------------------
SELECT th.expect_error('LGS-02a', 'Ajout d''une unité par l''application refusé',
  $q$INSERT INTO ref.stacked_volume_unit (code, label, symbol, quantity, note) VALUES ('corde', 'corde', 'cd', 'STACKED_VOLUME', 'x')$q$, '42501');
RESET ROLE;
SELECT th.expect_error('LGS-02b', 'Modification du stère refusée, même pour le propriétaire du schéma (immuable)',
  $q$UPDATE ref.stacked_volume_unit SET note = 'détourné' WHERE code = 'stere'$q$, '42501');
SELECT th.expect_error('LGS-02c', 'Une unité d''une autre grandeur (bois plein) refusée dans ce référentiel',
  $q$INSERT INTO ref.stacked_volume_unit (code, label, symbol, quantity, note) VALUES ('m3_plein', 'm³', 'm³', 'VOLUME', 'x')$q$, '23514');
SELECT th.expect_error('LGS-02d', 'Suppression du stère refusée (immuable)',
  $q$DELETE FROM ref.stacked_volume_unit WHERE code = 'stere'$q$, '42501');

ROLLBACK;
