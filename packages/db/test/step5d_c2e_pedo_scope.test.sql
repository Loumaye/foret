-- Étape 5D-C2e (correctif 0028) — triggers pédologiques de 0023 et 0024 : aucune divulgation d'existence hors des droits.
-- Chemin applicatif réel (rôle foret_app, contexte de l'utilisateur, RLS). Compare le code ET le message des refus pour un
-- identifiant inexistant, d'une autre organisation, d'une propriété non autorisée de la même organisation, ou déjà
-- remplacé ; vérifie qu'aucune tentative refusée ne modifie de donnée et que les corrections légitimes fonctionnent.
-- Sans 0028, les contrôles P, O, W échouent (fuite démontrée) ; avec 0028, tous PASS.
-- Utilisateurs de rls_audit.test.sql : Alice (A, gestionnaire), Carol (A, collaboratrice), Dave (A, lecture seule),
-- Bob (B, gestionnaire). Adoptions de méthodes faites dans la transaction annulée (aucune méthode rendue exécutable).
-- Données SYNTHÉTIQUES (préfixe c2e6…) ; une seule transaction annulée (C2EP-99).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

CREATE FUNCTION pg_temp.try(p text) RETURNS text LANGUAGE plpgsql AS $$
BEGIN
  EXECUTE p;
  RETURN 'NO_ERROR';
EXCEPTION WHEN OTHERS THEN
  RETURN SQLSTATE || ' ' || SQLERRM;
END $$;
CREATE FUNCTION pg_temp.same3(a text, b text, c text) RETURNS text LANGUAGE sql AS $$
  SELECT CASE WHEN a = b AND b = c THEN 'IDENTIQUES : ' || a ELSE 'DIFFÉRENTES : ' || a || ' | ' || b || ' | ' || c END $$;
CREATE FUNCTION pg_temp.mid(code text) RETURNS uuid LANGUAGE sql AS $$ SELECT id FROM ref.pedo_method_version WHERE method_code = code $$;
-- Valeur calculée (NON_EVALUABLE) : organisation, propriété, exécution, relevé source, version remplacée (ou NULL).
CREATE FUNCTION pg_temp.val(org text, prop text, run text, src text, target text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.try(format($i$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id,
           value_status, reason_code, inputs_snapshot, supersedes_id, supersede_reason) VALUES (%L, %L, %L, 'SLOPE_DEGREE', 'site_topography_observation', %L,
           'NON_EVALUABLE', 'SONDE', '{}', %L, CASE WHEN %L IS NULL THEN NULL ELSE 'sonde (test)' END)$i$, org, prop, run, src, target, target)) $$;
-- Couche organique : organisation, propriété, observation de sol parente, version remplacée (ou NULL).
CREATE FUNCTION pg_temp.org_h(org text, prop text, soil text, target text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.try(format($i$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written,
           presence, confidence, supersedes_id, supersede_reason) VALUES (%L, %L, %L, 'OTHER', 1, 'OL (sonde)', 'PRESENT', 'LOW', %L, CASE WHEN %L IS NULL THEN NULL ELSE 'sonde (test)' END)$i$,
           org, prop, soil, target, target)) $$;
-- Critère sol des zones humides : organisation, propriété, observation de sol, version remplacée (ou NULL).
CREATE FUNCTION pg_temp.wet(org text, prop text, soil text, target text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.try(format($i$INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status,
           reductic_status, redoxic_status, special_context_1_1_2, confidence, supersedes_id, supersede_reason)
           VALUES (%L, %L, %L, %L, 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'LOW', %L, CASE WHEN %L IS NULL THEN NULL ELSE 'sonde (test)' END)$i$,
           org, prop, soil, pg_temp.mid('wetland_soil_criterion_arrete_2008'), target, target)) $$;
-- Exécution de calcul : organisation, propriété, code de méthode.
CREATE FUNCTION pg_temp.run(org text, prop text, method text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.try(format($i$INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version)
           VALUES (%L, %L, %L, 'sonde', '0')$i$, org, prop, pg_temp.mid(method))) $$;
-- Correction d'adoption : organisation, code de méthode, adoption remplacée.
CREATE FUNCTION pg_temp.adopt(org text, method text, target text) RETURNS text LANGUAGE sql AS $$
  SELECT pg_temp.try(format($i$INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, reason, supersedes_id, supersede_reason)
           VALUES (%L, %L, 'WITHDRAWN', 'sonde (test)', %L, 'sonde (test)')$i$, org, pg_temp.mid(method), target)) $$;
GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA pg_temp TO foret_app;

------------------------------------------------------------------------------
-- C2EP-S — structure
------------------------------------------------------------------------------
SELECT th.expect_value('C2EP-S01', 'Migration 0028 appliquée ; 0023 et 0024 inchangées ; 0027 inchangée',
  $q$SELECT (SELECT status FROM meta.schema_migration WHERE version = '0028_pedo_record_scope_hardening') || '|' ||
            (SELECT string_agg(left(sha256, 8), ',' ORDER BY version COLLATE "C") FROM meta.schema_migration
              WHERE version IN ('0023_pedo_foundation', '0024_safe_pedo_references', '0027_soil_record_scope_hardening'))$q$,
  'APPLIED|59855b66,e71a85e1,7274f967');
SELECT th.expect_value('C2EP-S02', 'Garde « a_scope » SECURITY INVOKER sur les neuf tables, avant b_before ; trois fonctions toujours SECURITY DEFINER avec verrou FOR UPDATE ; pedo_method_is_adopted en SECURITY INVOKER',
  $q$SELECT (SELECT count(*) || ':' || bool_and(t.tgenabled = 'O' AND NOT p.prosecdef AND t.tgname COLLATE "C" < (c.relname || '_b_before') COLLATE "C")
               FROM pg_trigger t JOIN pg_proc p ON p.oid = t.tgfoid JOIN pg_class c ON c.oid = t.tgrelid
              WHERE p.proname = 'guard_pedo_write_scope' AND t.tgname LIKE '%\_a\_scope') || '|' ||
            (SELECT string_agg(prosecdef::text || ':' || (position('FOR UPDATE' IN pg_get_functiondef(oid)) > 0)::text, ',' ORDER BY proname COLLATE "C")
               FROM pg_proc WHERE oid IN ('core.before_pedo_record()'::regprocedure, 'core.before_soil_organic_horizon()'::regprocedure,
                                          'core.before_wetland_soil_criterion()'::regprocedure)) || '|' ||
            (SELECT prosecdef FROM pg_proc WHERE oid = 'core.pedo_method_is_adopted(uuid, uuid)'::regprocedure)::text$q$,
  '9:true|true:true,true:true,true:true|false');

------------------------------------------------------------------------------
-- Données : A (PA1 : Carol habilitée en écriture ; PA2 : non) ; B (PB). Adoptions slope et zones humides dans A et B.
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES
  ('c2e60000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'C2EP PA1 (test)'),
  ('c2e60000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'C2EP PA2 (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES
  ('c2e60001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'P1'),
  ('c2e60001-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('c2e60002-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'c2e60001-0000-0000-0000-0000000000a1', 'U1'),
  ('c2e60002-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e60001-0000-0000-0000-0000000000a2', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis) VALUES
  ('c2e60003-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'c2e60002-0000-0000-0000-0000000000a1',
   'c2e60001-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'U1', 'document'),
  ('c2e60003-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e60002-0000-0000-0000-0000000000a2',
   'c2e60001-0000-0000-0000-0000000000a2', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', id, 'write' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a3';
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', id, 'read' FROM core.membership
   WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id = '00000000-0000-0000-0000-0000000000a4';
INSERT INTO core.pedo_method_adoption (id, organization_id, method_version_id, adoption_status, reason) VALUES
  ('c2e69000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', pg_temp.mid('slope_unit_conversion'), 'ADOPTED', 'adoption (test 0028)'),
  ('c2e69000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', pg_temp.mid('wetland_soil_criterion_arrete_2008'), 'ADOPTED', 'adoption (test 0028)');
-- Relevés topographiques et observations de sol (PA1 et PA2) ; SX0 corrigée en SX1 (parent clos).
INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, slope_value, slope_unit, slope_method, confidence) VALUES
  ('c2e61000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'c2e60003-0000-0000-0000-0000000000a1', 'OTHER', 'x', '2026-05-01', 10, 'deg', 'MAP', 'LOW'),
  ('c2e61000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e60003-0000-0000-0000-0000000000a2', 'OTHER', 'x', '2026-05-01', 10, 'deg', 'MAP', 'LOW');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, observed_depth_status, observed_depth_value, observed_depth_unit, confidence) VALUES
  ('c2e62000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'c2e60003-0000-0000-0000-0000000000a1', 'OTHER', 'x', '2026-05-01', 'VALUE', 60, 'cm', 'LOW'),
  ('c2e62000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e60003-0000-0000-0000-0000000000a2', 'OTHER', 'x', '2026-05-01', 'VALUE', 60, 'cm', 'LOW'),
  ('c2e62000-0000-0000-0000-0000000000f0', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e60003-0000-0000-0000-0000000000a2', 'OTHER', 'x', '2026-05-01', 'VALUE', 50, 'cm', 'LOW');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, observed_depth_status, observed_depth_value, observed_depth_unit, confidence, supersedes_id, supersede_reason) VALUES
  ('c2e62000-0000-0000-0000-0000000000f1', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e60003-0000-0000-0000-0000000000a2', 'OTHER', 'x', '2026-05-01', 'VALUE', 55, 'cm', 'LOW',
   'c2e62000-0000-0000-0000-0000000000f0', 'profondeur relue (test)');
-- PA2 : couche organique OA0 → OA1 ; exécutions (PA1, PA2) ; valeur VA0 → VA1 ; critère zones humides WA0 → WA1.
INSERT INTO core.soil_organic_horizon (id, organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence) VALUES
  ('c2e63000-0000-0000-0000-000000000000', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2', 'OTHER', 1, 'OL', 'PRESENT', 'LOW');
INSERT INTO core.soil_organic_horizon (id, organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence, supersedes_id, supersede_reason) VALUES
  ('c2e63000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2', 'OTHER', 1, 'OF', 'PRESENT', 'LOW',
   'c2e63000-0000-0000-0000-000000000000', 'relecture (test)');
INSERT INTO core.pedo_calculation_run (id, organization_id, property_id, method_version_id, engine_name, engine_version) VALUES
  ('c2e64000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', pg_temp.mid('slope_unit_conversion'), 'test', '0'),
  ('c2e64000-0000-0000-0000-0000000000a2', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', pg_temp.mid('slope_unit_conversion'), 'test', '0');
INSERT INTO core.pedo_calculated_value (id, organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, value_status, reason_code, inputs_snapshot) VALUES
  ('c2e65000-0000-0000-0000-000000000000', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e64000-0000-0000-0000-0000000000a2', 'SLOPE_DEGREE',
   'site_topography_observation', 'c2e61000-0000-0000-0000-0000000000a2', 'NON_EVALUABLE', 'TEST', '{}');
INSERT INTO core.pedo_calculated_value (id, organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, value_status, reason_code, inputs_snapshot, supersedes_id, supersede_reason) VALUES
  ('c2e65000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e64000-0000-0000-0000-0000000000a2', 'SLOPE_DEGREE',
   'site_topography_observation', 'c2e61000-0000-0000-0000-0000000000a2', 'NON_EVALUABLE', 'TEST2', '{}', 'c2e65000-0000-0000-0000-000000000000', 'recalcul (test)');
INSERT INTO core.wetland_soil_criterion_assessment (id, organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence) VALUES
  ('c2e66000-0000-0000-0000-000000000000', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2',
   pg_temp.mid('wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'LOW');
INSERT INTO core.wetland_soil_criterion_assessment (id, organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence, supersedes_id, supersede_reason) VALUES
  ('c2e66000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2',
   pg_temp.mid('wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'MEDIUM', 'c2e66000-0000-0000-0000-000000000000', 'relecture (test)');
RESET ROLE;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('c2e60000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'C2EP PB (test)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('c2e60001-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('c2e60002-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e60001-0000-0000-0000-0000000000b1', 'U1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis) VALUES
  ('c2e60003-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e60002-0000-0000-0000-0000000000b1',
   'c2e60001-0000-0000-0000-0000000000b1', 1, 1, '2020-01-01', 'U1', 'document');
INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, reason) VALUES
  ('00000000-0000-0000-0000-0000000000b1', pg_temp.mid('slope_unit_conversion'), 'ADOPTED', 'adoption (test 0028)'),
  ('00000000-0000-0000-0000-0000000000b1', pg_temp.mid('wetland_soil_criterion_arrete_2008'), 'ADOPTED', 'adoption (test 0028)');
INSERT INTO core.site_topography_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, slope_value, slope_unit, slope_method, confidence) VALUES
  ('c2e61000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e60003-0000-0000-0000-0000000000b1', 'OTHER', 'x', '2026-05-01', 10, 'deg', 'MAP', 'LOW');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, confidence) VALUES
  ('c2e62000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e60003-0000-0000-0000-0000000000b1', 'OTHER', 'x', '2026-05-01', 'LOW');
INSERT INTO core.pedo_calculation_run (id, organization_id, property_id, method_version_id, engine_name, engine_version) VALUES
  ('c2e64000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', pg_temp.mid('slope_unit_conversion'), 'test', '0');
RESET ROLE;
CREATE TEMP TABLE c2ep_snap ON COMMIT DROP AS
  SELECT 'v' AS k, id, md5(to_jsonb(t)::text) AS h FROM core.pedo_calculated_value t WHERE id::text LIKE 'c2e6%'
  UNION ALL SELECT 'o', id, md5(to_jsonb(t)::text) FROM core.soil_organic_horizon t WHERE id::text LIKE 'c2e6%'
  UNION ALL SELECT 'w', id, md5(to_jsonb(t)::text) FROM core.wetland_soil_criterion_assessment t WHERE id::text LIKE 'c2e6%'
  UNION ALL SELECT 'a', id, md5(to_jsonb(t)::text) FROM core.pedo_method_adoption t WHERE organization_id = '00000000-0000-0000-0000-0000000000a1'
  UNION ALL SELECT 's', id, md5(to_jsonb(t)::text) FROM core.soil_observation t WHERE id::text LIKE 'c2e6%';
CREATE TEMP TABLE c2ep_counts ON COMMIT DROP AS
  SELECT (SELECT count(*) FROM core.pedo_calculation_run) AS runs, (SELECT count(*) FROM core.pedo_calculated_value) AS vals,
         (SELECT count(*) FROM core.soil_organic_horizon) AS orgs, (SELECT count(*) FROM core.wetland_soil_criterion_assessment) AS wets,
         (SELECT count(*) FROM core.pedo_method_adoption) AS adopts;

------------------------------------------------------------------------------
-- C2EP-P — core.before_pedo_record (0023) et core.pedo_method_is_adopted
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('C2EP-P01', 'Valeur calculée, B sur sa propriété : version remplacée inexistante / active de A / close de A → réponses identiques',
  $q$SELECT pg_temp.same3(
     pg_temp.val('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e64000-0000-0000-0000-0000000000b1', 'c2e61000-0000-0000-0000-0000000000b1', 'c2e69999-0000-0000-0000-000000000000'),
     pg_temp.val('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e64000-0000-0000-0000-0000000000b1', 'c2e61000-0000-0000-0000-0000000000b1', 'c2e65000-0000-0000-0000-000000000001'),
     pg_temp.val('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e64000-0000-0000-0000-0000000000b1', 'c2e61000-0000-0000-0000-0000000000b1', 'c2e65000-0000-0000-0000-000000000000'))$q$,
  'IDENTIQUES : 23503 core.pedo_calculated_value : enregistrement remplacé absent de cette propriété');
SELECT th.expect_value('C2EP-P02', 'Valeur calculée, B sur sa propriété : exécution inexistante / exécution de A → réponses identiques',
  $q$SELECT pg_temp.same3(
     pg_temp.val('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e69999-0000-0000-0000-000000000000', 'c2e61000-0000-0000-0000-0000000000b1', NULL),
     pg_temp.val('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e64000-0000-0000-0000-0000000000a2', 'c2e61000-0000-0000-0000-0000000000b1', NULL),
     pg_temp.val('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e69998-0000-0000-0000-000000000000', 'c2e61000-0000-0000-0000-0000000000b1', NULL))$q$,
  'IDENTIQUES : 23503 core.pedo_calculated_value : exécution de calcul absente de cette propriété');
SELECT th.expect_value('C2EP-P03', 'Exécution écrite par B dans l''organisation A : méthode adoptée par A / non adoptée (Bruand) / non adoptée (texture) → refus 42501 identique (adoptions de A non révélées)',
  $q$SELECT pg_temp.same3(
     pg_temp.run('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'slope_unit_conversion'),
     pg_temp.run('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'ru_bruand_2004_texture_horizon'),
     pg_temp.run('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'texture_class_aisne_jamagne_15'))$q$,
  'IDENTIQUES : 42501 core.pedo_calculation_run : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)');
SELECT th.expect_value('C2EP-P04', 'core.pedo_method_is_adopted appelée par B : adoptions de A non révélées (false, false) ; adoption de B lisible (true)',
  $q$SELECT core.pedo_method_is_adopted('00000000-0000-0000-0000-0000000000a1', pg_temp.mid('slope_unit_conversion')) || '|' ||
            core.pedo_method_is_adopted('00000000-0000-0000-0000-0000000000a1', pg_temp.mid('ru_bruand_2004_texture_horizon')) || '|' ||
            core.pedo_method_is_adopted('00000000-0000-0000-0000-0000000000b1', pg_temp.mid('slope_unit_conversion'))$q$, 'false|false|true');
SELECT th.expect_value('C2EP-P05', 'Correction d''adoption par B : identifiant inexistant / adoption active de A / autre inexistant → réponses identiques',
  $q$SELECT pg_temp.same3(
     pg_temp.adopt('00000000-0000-0000-0000-0000000000b1', 'slope_unit_conversion', 'c2e69999-0000-0000-0000-000000000000'),
     pg_temp.adopt('00000000-0000-0000-0000-0000000000b1', 'slope_unit_conversion', 'c2e69000-0000-0000-0000-0000000000a1'),
     pg_temp.adopt('00000000-0000-0000-0000-0000000000b1', 'slope_unit_conversion', 'c2e69998-0000-0000-0000-000000000000'))$q$,
  'IDENTIQUES : 23503 core.pedo_method_adoption : enregistrement remplacé absent de cette organisation');
RESET ROLE;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2EP-P06', 'Même organisation, propriété non autorisée : Carol sur PA1 citant inexistant / valeur active de PA2 / close de PA2 → réponses identiques',
  $q$SELECT pg_temp.same3(
     pg_temp.val('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'c2e64000-0000-0000-0000-0000000000a1', 'c2e61000-0000-0000-0000-0000000000a1', 'c2e69999-0000-0000-0000-000000000000'),
     pg_temp.val('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'c2e64000-0000-0000-0000-0000000000a1', 'c2e61000-0000-0000-0000-0000000000a1', 'c2e65000-0000-0000-0000-000000000001'),
     pg_temp.val('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'c2e64000-0000-0000-0000-0000000000a1', 'c2e61000-0000-0000-0000-0000000000a1', 'c2e65000-0000-0000-0000-000000000000'))$q$,
  'IDENTIQUES : 23503 core.pedo_calculated_value : enregistrement remplacé absent de cette propriété');
SELECT th.expect_value('C2EP-P07', 'Carol écrivant dans PA2 (non autorisée) : version remplacée inexistante / active / close → refus 42501 identique',
  $q$SELECT pg_temp.same3(
     pg_temp.val('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e64000-0000-0000-0000-0000000000a2', 'c2e61000-0000-0000-0000-0000000000a2', 'c2e69999-0000-0000-0000-000000000000'),
     pg_temp.val('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e64000-0000-0000-0000-0000000000a2', 'c2e61000-0000-0000-0000-0000000000a2', 'c2e65000-0000-0000-0000-000000000001'),
     pg_temp.val('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e64000-0000-0000-0000-0000000000a2', 'c2e61000-0000-0000-0000-0000000000a2', 'c2e65000-0000-0000-0000-000000000000'))$q$,
  'IDENTIQUES : 42501 core.pedo_calculated_value : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)');
RESET ROLE;

------------------------------------------------------------------------------
-- C2EP-O — core.before_soil_organic_horizon (0024)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('C2EP-O01', 'Couche organique, B sur sa propriété : version remplacée inexistante / active de A / close de A → réponses identiques',
  $q$SELECT pg_temp.same3(
     pg_temp.org_h('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e62000-0000-0000-0000-0000000000b1', 'c2e69999-0000-0000-0000-000000000000'),
     pg_temp.org_h('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e62000-0000-0000-0000-0000000000b1', 'c2e63000-0000-0000-0000-000000000001'),
     pg_temp.org_h('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e62000-0000-0000-0000-0000000000b1', 'c2e63000-0000-0000-0000-000000000000'))$q$,
  'IDENTIQUES : 23503 core.soil_organic_horizon : enregistrement remplacé absent de cette propriété');
SELECT th.expect_value('C2EP-O02', 'Couche organique, B sur sa propriété : observation parente inexistante / active de A / close de A → réponses identiques (contrôle combiné, déjà indiscernable avant 0028)',
  $q$SELECT pg_temp.same3(
     pg_temp.org_h('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e69999-0000-0000-0000-000000000000', NULL),
     pg_temp.org_h('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e62000-0000-0000-0000-0000000000a2', NULL),
     pg_temp.org_h('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e62000-0000-0000-0000-0000000000f0', NULL))$q$,
  'IDENTIQUES : 23503 core.soil_organic_horizon : observation absente ou hors de la propriété');
RESET ROLE;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2EP-O03', 'Carol écrivant dans PA2 (non autorisée) : observation parente inexistante / active / close → refus 42501 identique',
  $q$SELECT pg_temp.same3(
     pg_temp.org_h('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e69999-0000-0000-0000-000000000000', NULL),
     pg_temp.org_h('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2', NULL),
     pg_temp.org_h('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000f0', NULL))$q$,
  'IDENTIQUES : 42501 core.soil_organic_horizon : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)');
SELECT th.expect_value('C2EP-O04', 'Carol sur PA1 (autorisée) citant version remplacée inexistante / active de PA2 / close de PA2 → réponses identiques',
  $q$SELECT pg_temp.same3(
     pg_temp.org_h('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'c2e62000-0000-0000-0000-0000000000a1', 'c2e69999-0000-0000-0000-000000000000'),
     pg_temp.org_h('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'c2e62000-0000-0000-0000-0000000000a1', 'c2e63000-0000-0000-0000-000000000001'),
     pg_temp.org_h('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'c2e62000-0000-0000-0000-0000000000a1', 'c2e63000-0000-0000-0000-000000000000'))$q$,
  'IDENTIQUES : 23503 core.soil_organic_horizon : enregistrement remplacé absent de cette propriété');
RESET ROLE;

------------------------------------------------------------------------------
-- C2EP-W — core.before_wetland_soil_criterion (0024)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('C2EP-W01', 'Critère zones humides, B sur sa propriété : version remplacée inexistante / active de A / close de A → réponses identiques',
  $q$SELECT pg_temp.same3(
     pg_temp.wet('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e62000-0000-0000-0000-0000000000b1', 'c2e69999-0000-0000-0000-000000000000'),
     pg_temp.wet('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e62000-0000-0000-0000-0000000000b1', 'c2e66000-0000-0000-0000-000000000001'),
     pg_temp.wet('00000000-0000-0000-0000-0000000000b1', 'c2e60000-0000-0000-0000-0000000000b1', 'c2e62000-0000-0000-0000-0000000000b1', 'c2e66000-0000-0000-0000-000000000000'))$q$,
  'IDENTIQUES : 23503 core.wetland_soil_criterion_assessment : enregistrement remplacé absent de cette propriété');
SELECT th.expect_value('C2EP-W02', 'B écrivant dans l''organisation A : observation inexistante / active / close → refus 42501 identique (ni état des observations ni adoption de A révélés)',
  $q$SELECT pg_temp.same3(
     pg_temp.wet('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e69999-0000-0000-0000-000000000000', NULL),
     pg_temp.wet('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2', NULL),
     pg_temp.wet('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000f0', NULL))$q$,
  'IDENTIQUES : 42501 core.wetland_soil_criterion_assessment : écriture refusée (organisation ou propriété hors des droits de l''utilisateur)');
RESET ROLE;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2EP-W03', 'Carol sur PA1 (autorisée) citant version remplacée inexistante / active de PA2 / close de PA2 → réponses identiques',
  $q$SELECT pg_temp.same3(
     pg_temp.wet('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'c2e62000-0000-0000-0000-0000000000a1', 'c2e69999-0000-0000-0000-000000000000'),
     pg_temp.wet('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'c2e62000-0000-0000-0000-0000000000a1', 'c2e66000-0000-0000-0000-000000000001'),
     pg_temp.wet('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a1', 'c2e62000-0000-0000-0000-0000000000a1', 'c2e66000-0000-0000-0000-000000000000'))$q$,
  'IDENTIQUES : 23503 core.wetland_soil_criterion_assessment : enregistrement remplacé absent de cette propriété');
RESET ROLE;

SELECT th.expect_value('C2EP-N01', 'Aucune tentative refusée n''a modifié, clos ni ajouté de donnée (valeurs, couches, critères, adoptions, observations ; décomptes)',
  $q$SELECT (SELECT (count(*) > 0 AND count(*) = count(*) FILTER (WHERE s.h = CASE s.k
               WHEN 'v' THEN (SELECT md5(to_jsonb(t)::text) FROM core.pedo_calculated_value t WHERE t.id = s.id)
               WHEN 'o' THEN (SELECT md5(to_jsonb(t)::text) FROM core.soil_organic_horizon t WHERE t.id = s.id)
               WHEN 'w' THEN (SELECT md5(to_jsonb(t)::text) FROM core.wetland_soil_criterion_assessment t WHERE t.id = s.id)
               WHEN 'a' THEN (SELECT md5(to_jsonb(t)::text) FROM core.pedo_method_adoption t WHERE t.id = s.id)
               ELSE (SELECT md5(to_jsonb(t)::text) FROM core.soil_observation t WHERE t.id = s.id) END))::text FROM c2ep_snap s) || '|' ||
            ((SELECT row(runs, vals, orgs, wets, adopts)::text FROM c2ep_counts) = (SELECT row((SELECT count(*) FROM core.pedo_calculation_run), (SELECT count(*) FROM core.pedo_calculated_value),
               (SELECT count(*) FROM core.soil_organic_horizon), (SELECT count(*) FROM core.wetland_soil_criterion_assessment), (SELECT count(*) FROM core.pedo_method_adoption))::text))::text$q$,
  'true|true');

------------------------------------------------------------------------------
-- C2EP-L — corrections légitimes et règles inchangées
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2EP-L01', 'Lecture seule (Dave, lecture sur PA2) : lit les trois enregistrements en vigueur, corrections refusées (42501)',
  $q$SELECT (SELECT count(*) FROM core.pedo_calculated_value WHERE id::text LIKE 'c2e65%')::text || (SELECT count(*) FROM core.soil_organic_horizon WHERE id::text LIKE 'c2e63%')::text
            || (SELECT count(*) FROM core.wetland_soil_criterion_assessment WHERE id::text LIKE 'c2e66%')::text || '|' ||
            left(pg_temp.val('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e64000-0000-0000-0000-0000000000a2', 'c2e61000-0000-0000-0000-0000000000a2', 'c2e65000-0000-0000-0000-000000000001'), 5) || '|' ||
            left(pg_temp.org_h('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2', 'c2e63000-0000-0000-0000-000000000001'), 5) || '|' ||
            left(pg_temp.wet('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2', 'c2e66000-0000-0000-0000-000000000001'), 5)$q$,
  '222|42501|42501|42501');
RESET ROLE;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2EP-L02', 'Alice : motif obligatoire (23514) et version déjà remplacée refusée (23514) sur les trois tables',
  $q$SELECT left(pg_temp.try($i$INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, value_status, reason_code, inputs_snapshot, supersedes_id)
              VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e64000-0000-0000-0000-0000000000a2', 'SLOPE_DEGREE', 'site_topography_observation',
                      'c2e61000-0000-0000-0000-0000000000a2', 'NON_EVALUABLE', 'X', '{}', 'c2e65000-0000-0000-0000-000000000001')$i$), 5) || ',' ||
            left(pg_temp.val('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e64000-0000-0000-0000-0000000000a2', 'c2e61000-0000-0000-0000-0000000000a2', 'c2e65000-0000-0000-0000-000000000000'), 5) || '|' ||
            left(pg_temp.try($i$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence, supersedes_id)
              VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2', 'OTHER', 1, 'OL', 'PRESENT', 'LOW', 'c2e63000-0000-0000-0000-000000000001')$i$), 5) || ',' ||
            left(pg_temp.org_h('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2', 'c2e63000-0000-0000-0000-000000000000'), 5) || '|' ||
            left(pg_temp.try($i$INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence, supersedes_id)
              VALUES ('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2', pg_temp.mid('wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'LOW', 'c2e66000-0000-0000-0000-000000000001')$i$), 5) || ',' ||
            left(pg_temp.wet('00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2', 'c2e66000-0000-0000-0000-000000000000'), 5)$q$,
  '23514,23514|23514,23514|23514,23514');
-- Corrections légitimes écrites par Alice (instructions directes) : chaînes, lignées et clôtures vérifiées ensuite.
INSERT INTO core.pedo_calculated_value (id, organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, value_status, reason_code, inputs_snapshot, supersedes_id, supersede_reason) VALUES
  ('c2e65000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e64000-0000-0000-0000-0000000000a2', 'SLOPE_DEGREE',
   'site_topography_observation', 'c2e61000-0000-0000-0000-0000000000a2', 'NON_EVALUABLE', 'TEST3', '{}', 'c2e65000-0000-0000-0000-000000000001', 'recalcul 2 (test)');
INSERT INTO core.soil_organic_horizon (id, organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence, supersedes_id, supersede_reason) VALUES
  ('c2e63000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2', 'OTHER', 1, 'OH', 'PRESENT', 'LOW',
   'c2e63000-0000-0000-0000-000000000001', 'relecture 2 (test)');
INSERT INTO core.wetland_soil_criterion_assessment (id, organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence, supersedes_id, supersede_reason) VALUES
  ('c2e66000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'c2e60000-0000-0000-0000-0000000000a2', 'c2e62000-0000-0000-0000-0000000000a2',
   pg_temp.mid('wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'HIGH', 'c2e66000-0000-0000-0000-000000000001', 'relecture 2 (test)');
SELECT th.expect_value('C2EP-L03', 'Alice : corrections légitimes acceptées et écrites sur les trois tables (valeur, couche organique, critère zones humides)',
  $q$SELECT (SELECT count(*) FROM core.pedo_calculated_value WHERE id = 'c2e65000-0000-0000-0000-000000000002')::text || (SELECT count(*) FROM core.soil_organic_horizon WHERE id = 'c2e63000-0000-0000-0000-000000000002')::text
            || (SELECT count(*) FROM core.wetland_soil_criterion_assessment WHERE id = 'c2e66000-0000-0000-0000-000000000002')::text$q$, '111');
SELECT th.expect_value('C2EP-L04', 'Chaînes 0 → 1 → 2 sur les trois tables : même lignée, seule la dernière en vigueur, auteur posé par la base',
  $q$SELECT (SELECT string_agg(right(id::text, 1) || ':' || right(lineage_id::text, 1) || ':' || (superseded_at IS NULL)::text || ':' || (recorded_by = '00000000-0000-0000-0000-0000000000a2')::text, ',' ORDER BY id)
               FROM core.pedo_calculated_value WHERE id::text LIKE 'c2e65%') || '|' ||
            (SELECT string_agg(right(id::text, 1) || ':' || right(lineage_id::text, 1) || ':' || (superseded_at IS NULL)::text, ',' ORDER BY id) FROM core.soil_organic_horizon WHERE id::text LIKE 'c2e63%') || '|' ||
            (SELECT string_agg(right(id::text, 1) || ':' || right(lineage_id::text, 1) || ':' || (superseded_at IS NULL)::text, ',' ORDER BY id) FROM core.wetland_soil_criterion_assessment WHERE id::text LIKE 'c2e66%')$q$,
  '0:0:false:true,1:0:false:true,2:0:true:true|0:0:false,1:0:false,2:0:true|0:0:false,1:0:false,2:0:true');
SELECT th.expect_value('C2EP-L05', 'Historique non destructible : modification et suppression refusées à l''application sur les trois tables',
  $q$SELECT left(pg_temp.try($i$UPDATE core.pedo_calculated_value SET reason_code = 'Z' WHERE id = 'c2e65000-0000-0000-0000-000000000000'$i$), 5) || ',' ||
            left(pg_temp.try($i$DELETE FROM core.soil_organic_horizon WHERE id = 'c2e63000-0000-0000-0000-000000000000'$i$), 5) || ',' ||
            left(pg_temp.try($i$UPDATE core.wetland_soil_criterion_assessment SET confidence = 'HIGH' WHERE id = 'c2e66000-0000-0000-0000-000000000000'$i$), 5)$q$,
  '42501,42501,42501');
RESET ROLE;
SELECT th.expect_value('C2EP-L06', 'Propriétaire : gardes d''immuabilité inchangées (modification et suppression refusées)',
  $q$SELECT left(pg_temp.try($i$UPDATE core.pedo_calculated_value SET reason_code = 'Z' WHERE id = 'c2e65000-0000-0000-0000-000000000000'$i$), 5) || ',' ||
            left(pg_temp.try($i$DELETE FROM core.soil_organic_horizon WHERE id = 'c2e63000-0000-0000-0000-000000000000'$i$), 5) || ',' ||
            left(pg_temp.try($i$DELETE FROM core.wetland_soil_criterion_assessment WHERE id = 'c2e66000-0000-0000-0000-000000000000'$i$), 5)$q$,
  '42501,42501,42501');
SELECT th.expect_value('C2EP-L07', 'Non-régression 0027 : garde de portée des six tables C1 et lectures limitées de core.before_soil_record toujours en place',
  $q$SELECT (SELECT count(*) FROM pg_trigger t JOIN pg_proc p ON p.oid = t.tgfoid WHERE p.proname = 'guard_soil_write_scope') || '|' ||
            (position('x.id = $1 AND x.organization_id = $2 AND x.property_id = $3 FOR UPDATE' IN pg_get_functiondef('core.before_soil_record()'::regprocedure)) > 0)::text$q$, '6|true');

ROLLBACK;

SELECT th.expect_value('C2EP-99', 'Fichier sans effet résiduel : aucune propriété, adoption, exécution, valeur, couche ni critère de test après ROLLBACK',
  $q$SELECT (SELECT count(*) FROM core.property WHERE id::text LIKE 'c2e6%') || '|' || (SELECT count(*) FROM core.pedo_method_adoption WHERE reason = 'adoption (test 0028)') || '|' ||
            (SELECT count(*) FROM core.pedo_calculated_value WHERE id::text LIKE 'c2e6%') || '|' || (SELECT count(*) FROM core.soil_organic_horizon WHERE id::text LIKE 'c2e6%') || '|' ||
            (SELECT count(*) FROM core.wetland_soil_criterion_assessment WHERE id::text LIKE 'c2e6%')$q$, '0|0|0|0|0');
