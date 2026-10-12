-- Étape 5D-C2b2a — référentiels sûrs et extensions pédologiques minimales (0024). Partie NON spatiale.
-- Unité g/cm³ ; couches organiques OL / OF / OH (table additive) ; critère SOL réglementaire des zones humides (arrêté du
-- 24 juin 2008 modifié, annexe I) ; statuts non exécutables de D-19, Bruand 2004, RP 2008, WRB, Humusica.
-- Données SYNTHÉTIQUES (préfixe cb2a…) ; aucune donnée réelle des Combes ; une seule transaction annulée (C2B2A-99).
\set ON_ERROR_STOP 1
SET client_min_messages = notice;

BEGIN;
SET CONSTRAINTS ALL IMMEDIATE;

------------------------------------------------------------------------------
-- C2B2A-U — unité g/cm³ et migrations antérieures
------------------------------------------------------------------------------
SELECT th.expect_value('C2B2A-U01', 'g/cm³ présent : code g_cm3, nature mass_density, canonique, facteur 1, symbole g/cm³',
  $q$SELECT kind || '|' || factor_to_canonical || '|' || is_canonical || '|' || symbol FROM ref.unit WHERE code = 'g_cm3'$q$, 'mass_density|1|true|g/cm³');
SELECT th.expect_value('C2B2A-U02', 'Catalogue : 22 unités, une seule de nature mass_density, une seule canonique par nature',
  $q$SELECT (SELECT count(*) FROM ref.unit) || '|' || (SELECT count(*) FROM ref.unit WHERE kind = 'mass_density') || '|' ||
            (SELECT count(*) FROM (SELECT kind FROM ref.unit GROUP BY kind HAVING count(*) FILTER (WHERE is_canonical) <> 1) x)$q$, '22|1|0');
SELECT th.expect_value('C2B2A-U03', 'Les 21 unités historiques (0004b) sont inchangées (empreinte de tous les champs)',
  $q$SELECT md5(string_agg(code || ':' || kind || ':' || factor_to_canonical || ':' || is_canonical || ':' || label || ':' || symbol, '|' ORDER BY code COLLATE "C"))
     FROM ref.unit WHERE code <> 'g_cm3'$q$, '9d18fac74e9edb2b5de4580cf79292b4');
SELECT th.expect_value('C2B2A-U04', 'Migrations antérieures inchangées : 0021, 0022, 0022s, 0023 et empreinte de l''ensemble 0001 → 0023',
  $q$SELECT (SELECT string_agg(left(sha256, 8), ',' ORDER BY version COLLATE "C") FROM meta.schema_migration
              WHERE version IN ('0021_stand_observations', '0022_soil_observations', '0022s_soil_observations_spatial', '0023_pedo_foundation')) || '|' ||
            (SELECT md5(string_agg(version || ':' || sha256, '|' ORDER BY version COLLATE "C")) FROM meta.schema_migration WHERE version < '0024')$q$,
  'b2f03e42,c20794c3,521bc625,59855b66|90d3f6eade71be23c41e286708d07227');

------------------------------------------------------------------------------
-- C2B2A-M — statuts non exécutables (D-19, Bruand, RP 2008, WRB, Humusica)
------------------------------------------------------------------------------
SELECT th.expect_value('C2B2A-M01', 'D-19 : AISNE_JAMAGNE_15 METADATA_ONLY, VARIANT_UNRESOLVED / NON_EXECUTABLE ; méthode de classe non exécutable ; aucune table de géométrie',
  $q$SELECT (SELECT content_status || '|' || (notes ~ 'VARIANT_UNRESOLVED')::text || '|' || (notes ~ 'NON_EXECUTABLE')::text FROM ref.pedo_vocabulary WHERE code = 'aisne_jamagne_15') || '|' ||
            (SELECT content_status || ':' || coalesce(specification ->> 'sum_tolerance', 'null') FROM ref.pedo_method_version WHERE method_code = 'texture_class_aisne_jamagne_15') || '|' ||
            (SELECT count(*) FROM ref.pedo_vocabulary_term t JOIN ref.pedo_vocabulary v ON v.id = t.vocabulary_id WHERE v.subject = 'TEXTURE_TRIANGLE') || '|' ||
            (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname IN ('core', 'ref', 'inv') AND c.relname ~ '(triangle|texture|polygon)')$q$,
  'METADATA_ONLY|true|true|METADATA_ONLY:null|0|0');
SELECT th.expect_value('C2B2A-M02', 'Bruand 2004 : exactement les 2 méthodes de 0023, METADATA_ONLY, RIGHTS_REVIEW_REQUIRED ; aucune variante θ insérée ; aucune table numérique',
  $q$SELECT (SELECT count(*) || ':' || count(*) FILTER (WHERE content_status = 'METADATA_ONLY' AND source_status = 'RIGHTS_REVIEW_REQUIRED')
               FROM ref.pedo_method_version WHERE method_code ~ 'bruand') || '|' ||
            (SELECT count(*) FROM ref.pedo_method_version WHERE method_code ~ 'theta' OR title ~ 'θ') || '|' ||
            (SELECT count(*) FROM ref.pedo_method_version WHERE specification ?| ARRAY['table', 'rows', 'values', 'theta'])$q$, '2:2|0|0');
SELECT th.expect_value('C2B2A-M03', 'RP 2008 : 4 référentiels METADATA_ONLY, RIGHTS_REVIEW_REQUIRED, aucun code chargé',
  $q$SELECT count(*) || '|' || count(*) FILTER (WHERE content_status = 'METADATA_ONLY' AND source_status = 'RIGHTS_REVIEW_REQUIRED') || '|' ||
            (SELECT count(*) FROM ref.pedo_vocabulary_term t JOIN ref.pedo_vocabulary v ON v.id = t.vocabulary_id WHERE v.code LIKE 'rp2008%')
     FROM ref.pedo_vocabulary WHERE code LIKE 'rp2008%'$q$, '4|4|0');
SELECT th.expect_value('C2B2A-M04', 'WRB et Humusica : correspondance secondaire, METADATA_ONLY, métadonnées bibliographiques en notes ; 11 référentiels (aucun ajouté)',
  $q$SELECT (SELECT project_role || ':' || content_status || ':' || (notes ~ 'WRB 2022, 4e édition')::text FROM ref.pedo_vocabulary WHERE code = 'wrb') || '|' ||
            (SELECT project_role || ':' || content_status || ':' || (notes ~ 'doi:10\.1016/j\.apsoil\.2017\.06\.012')::text FROM ref.pedo_vocabulary WHERE code = 'humusica') || '|' ||
            (SELECT count(*) FROM ref.pedo_vocabulary)$q$,
  'SECONDARY_CROSSWALK_REFERENCE:METADATA_ONLY:true|SECONDARY_CROSSWALK_REFERENCE:METADATA_ONLY:true|11');

------------------------------------------------------------------------------
-- C2B2A-W00 — méthode et règles réglementaires (provenance)
------------------------------------------------------------------------------
SELECT th.expect_value('C2B2A-W00a', 'Méthode critère sol : version 2009-11-25, exécutable, texte public sous Licence Ouverte, transcription non revue, moteur déclaré',
  $q$SELECT method_version || '|' || content_status || '|' || rights_basis || '|' || source_status || '|' || (specification ->> 'engine') || '|' || array_to_string(produces, ',')
     FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'$q$,
  '2009-11-25|SPECIFICATION_LOADED|PUBLIC_REGULATORY_TEXT|OFFICIAL_SOURCE_TRANSCRIBED_UNREVIEWED|core.wetland_soil_criterion_2008|WETLAND_SOIL_CRITERION');
SELECT th.expect_value('C2B2A-W00b', 'Règles : 6 conditions localisées (acte, NOR, version, annexe, URL Légifrance, date de récupération, statut de transcription), aucun fichier archivé',
  $q$SELECT count(*) || '|' || string_agg(rule_code, ',' ORDER BY rule_code COLLATE "C") || '|' ||
            count(*) FILTER (WHERE act_nor = 'DEVO0813942A' AND act_version_in_force_from = '2009-11-25' AND locator LIKE 'Annexe I,%'
                               AND source_url LIKE 'https://www.legifrance.gouv.fr/%' AND retrieved_on = '2026-10-07'
                               AND transcription_status = 'TRANSCRIBED_FROM_OFFICIAL_SOURCE_UNREVIEWED' AND source_file_sha256 IS NULL)
     FROM ref.wetland_soil_rule$q$,
  '6|ABSENCE_1_2_2,H_HISTIC,IVD_REDOXIC_LT_50_REDUCTIC_80_120,SPECIAL_1_1_2,VI_REDUCTIC_LT_50,V_REDOXIC_LT_25|6');
SELECT th.expect_error('C2B2A-W00c', 'Propriétaire : règle réglementaire non réécrivable',
  $q$UPDATE ref.wetland_soil_rule SET condition_summary = 'autre' WHERE rule_code = 'H_HISTIC'$q$, '42501');
SELECT th.expect_value('C2B2A-W00d', 'Aucune validation humaine ou juridique fictive ; aucun verdict global de zone humide (colonnes, tables, statuts)',
  $q$SELECT (SELECT count(*) FROM information_schema.columns WHERE table_schema IN ('core', 'ref')
               AND table_name IN ('soil_organic_horizon', 'wetland_soil_criterion_assessment', 'wetland_soil_rule')
               AND column_name ~ '(human_validated|legal_validated|scientist_approved|pedologist_reviewed|is_wetland|legal_wetland|zone_humide|wetland_confirmed|wetland_status)') || '|' ||
            (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname IN ('core', 'ref', 'inv')
               AND c.relname ~ '(legal_wetland|wetland_delineation|zone_humide|wetland_zone)') || '|' ||
            (SELECT pg_get_constraintdef(oid) ~ 'WETLAND_CONFIRMED|ZONE_HUMIDE|LEGAL_WETLAND|PROPERTY_IS_WETLAND' FROM pg_constraint
              WHERE conrelid = 'core.wetland_soil_criterion_assessment'::regclass AND conname = 'wetland_soil_criterion_assessment_result_status_check')::text$q$, '0|0|false');
SELECT th.expect_value('C2B2A-W00e', 'Structure : RLS forcée, 5 politiques, audit, garde, ajout seul (SELECT, INSERT) pour foret_app sur les 2 nouvelles tables ; vue en security_invoker',
  $q$SELECT count(*) || '/' || count(*) FILTER (WHERE c.relrowsecurity AND c.relforcerowsecurity
            AND has_table_privilege('foret_app', c.oid, 'SELECT') AND has_table_privilege('foret_app', c.oid, 'INSERT')
            AND NOT has_table_privilege('foret_app', c.oid, 'UPDATE') AND NOT has_table_privilege('foret_app', c.oid, 'DELETE')
            AND (SELECT count(*) FROM pg_policy p WHERE p.polrelid = c.oid) = 5
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_audit')
            AND EXISTS (SELECT 1 FROM pg_trigger t WHERE t.tgrelid = c.oid AND t.tgname = c.relname || '_guard')) || '|' ||
            (SELECT coalesce(reloptions @> ARRAY['security_invoker=true'], false)::text FROM pg_class WHERE oid = 'core.soil_organic_horizon_current'::regclass)
     FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = 'core' AND c.relname IN ('soil_organic_horizon', 'wetland_soil_criterion_assessment')$q$, '2/2|true');

------------------------------------------------------------------------------
-- C2B2A-F — moteur du critère sol (fonction pure) : seuils, inclusivité, données manquantes, expertise
-- Arguments : histique (statut, début, épaisseur), réductique (statut, début), rédoxique (statut, début, prolongement),
-- contexte 1.1.2, profondeur atteinte (cm).
------------------------------------------------------------------------------
CREATE TEMP TABLE c2b2a_cases (id text PRIMARY KEY, title text, a text[], expected text) ON COMMIT DROP;
INSERT INTO c2b2a_cases VALUES
  ('C2B2A-F01', 'Rédoxique à 24,9 cm prolongé : critère satisfait (V)', ARRAY['ABSENT',NULL,NULL,'ABSENT',NULL,'PRESENT','24.9','YES','NO','130'], 'MEETS_SOIL_CRITERION|V_REDOXIC_LT_25||'),
  ('C2B2A-F02', 'Rédoxique à 25 cm exactement (« moins de 25 » strict) ; réductique absent jusqu''à 130 cm : non satisfait', ARRAY['ABSENT',NULL,NULL,'ABSENT',NULL,'PRESENT','25','YES','NO','130'], 'DOES_NOT_MEET_SOIL_CRITERION|||'),
  ('C2B2A-F03', 'Rédoxique à 25,1 cm : non satisfait', ARRAY['ABSENT',NULL,NULL,'ABSENT',NULL,'PRESENT','25.1','YES','NO','130'], 'DOES_NOT_MEET_SOIL_CRITERION|||'),
  ('C2B2A-F04', 'Réductique à 49,9 cm : critère satisfait (VI c/d)', ARRAY['ABSENT',NULL,NULL,'PRESENT','49.9','ABSENT',NULL,NULL,'NO','130'], 'MEETS_SOIL_CRITERION|VI_REDUCTIC_LT_50||'),
  ('C2B2A-F05', 'Réductique à 50 cm exactement, sans rédoxique : non satisfait (« moins de 50 » strict)', ARRAY['ABSENT',NULL,NULL,'PRESENT','50','ABSENT',NULL,NULL,'NO','130'], 'DOES_NOT_MEET_SOIL_CRITERION|||'),
  ('C2B2A-F06', 'IV d : rédoxique à 40 cm prolongé, réductique à 100 cm : satisfait', ARRAY['ABSENT',NULL,NULL,'PRESENT','100','PRESENT','40','YES','NO','130'], 'MEETS_SOIL_CRITERION|IVD_REDOXIC_LT_50_REDUCTIC_80_120||'),
  ('C2B2A-F07', 'IV d : réductique à 80 cm exactement → expertise (inclusivité non établie)', ARRAY['ABSENT',NULL,NULL,'PRESENT','80','PRESENT','40','YES','NO','130'], 'EXPERT_REVIEW_REQUIRED|||reductic_top_at_80_or_120_inclusivity_not_established'),
  ('C2B2A-F08', 'IV d : réductique à 120 cm exactement → expertise', ARRAY['ABSENT',NULL,NULL,'PRESENT','120','PRESENT','40','YES','NO','130'], 'EXPERT_REVIEW_REQUIRED|||reductic_top_at_80_or_120_inclusivity_not_established'),
  ('C2B2A-F09', 'IV d : réductique à 79,9 cm (entre 50 et 80, non visé par le texte) → expertise', ARRAY['ABSENT',NULL,NULL,'PRESENT','79.9','PRESENT','40','YES','NO','130'], 'EXPERT_REVIEW_REQUIRED|||reductic_top_between_50_and_80_not_covered_by_text'),
  ('C2B2A-F10', 'IV d : réductique à 80,1 cm : satisfait', ARRAY['ABSENT',NULL,NULL,'PRESENT','80.1','PRESENT','40','YES','NO','130'], 'MEETS_SOIL_CRITERION|IVD_REDOXIC_LT_50_REDUCTIC_80_120||'),
  ('C2B2A-F11', 'IV d : réductique à 120,1 cm : non satisfait', ARRAY['ABSENT',NULL,NULL,'PRESENT','120.1','PRESENT','40','YES','NO','130'], 'DOES_NOT_MEET_SOIL_CRITERION|||'),
  ('C2B2A-F12', 'Histique débutant à 10 cm, épaisseur 50 cm (« au moins » inclusif) : satisfait (H)', ARRAY['PRESENT','10','50','ABSENT',NULL,'ABSENT',NULL,NULL,'NO','130'], 'MEETS_SOIL_CRITERION|H_HISTIC||'),
  ('C2B2A-F13', 'Histique 10 cm, épaisseur 49 cm, limite basse observée : non satisfait', ARRAY['PRESENT','10','49','ABSENT',NULL,'ABSENT',NULL,NULL,'NO','130'], 'DOES_NOT_MEET_SOIL_CRITERION|||'),
  ('C2B2A-F14', 'Histique débutant à 50 cm exactement : non satisfait', ARRAY['PRESENT','50','60','ABSENT',NULL,'ABSENT',NULL,NULL,'NO','130'], 'DOES_NOT_MEET_SOIL_CRITERION|||'),
  ('C2B2A-F15', 'Histique 10 cm + 40 cm, sondage arrêté à 50 cm dans l''horizon : NON_EVALUABLE', ARRAY['PRESENT','10','40','ABSENT',NULL,'ABSENT',NULL,NULL,'NO','50'], 'NON_EVALUABLE||histic_lower_limit_not_reached|'),
  ('C2B2A-F16', 'Traits absents, sondage à 60 cm, contexte 1.1.2 = NON : non satisfait (rédoxique absent exclut IV d)', ARRAY['ABSENT',NULL,NULL,'ABSENT',NULL,'ABSENT',NULL,NULL,'NO','60'], 'DOES_NOT_MEET_SOIL_CRITERION|||'),
  ('C2B2A-F17', 'Traits absents mais sondage à 20 cm : NON_EVALUABLE (absence non établie)', ARRAY['ABSENT',NULL,NULL,'ABSENT',NULL,'ABSENT',NULL,NULL,'NO','20'], 'NON_EVALUABLE||observed_depth_lt_50_for_histic_absence,observed_depth_lt_50_for_reductic_absence,observed_depth_lt_25_for_redoxic_absence,ivd_reductic_80_120_or_redoxic_lt_50|'),
  ('C2B2A-F18', 'Rédoxique NON OBSERVÉ (≠ absent) : NON_EVALUABLE', ARRAY['ABSENT',NULL,NULL,'ABSENT',NULL,'NOT_OBSERVED',NULL,NULL,'NO','130'], 'NON_EVALUABLE||redoxic_status|'),
  ('C2B2A-F19', 'Rédoxique INCONNU : NON_EVALUABLE', ARRAY['ABSENT',NULL,NULL,'ABSENT',NULL,'UNKNOWN',NULL,NULL,'NO','130'], 'NON_EVALUABLE||redoxic_status|'),
  ('C2B2A-F20', 'Traits absents, contexte fluviosol / podzosol (1.1.2) : expertise', ARRAY['ABSENT',NULL,NULL,'ABSENT',NULL,'ABSENT',NULL,NULL,'YES','130'], 'EXPERT_REVIEW_REQUIRED|||special_context_1_1_2_hydrogeomorphological_expertise'),
  ('C2B2A-F21', 'Traits absents, contexte 1.1.2 inconnu : NON_EVALUABLE (jamais « non satisfait »)', ARRAY['ABSENT',NULL,NULL,'ABSENT',NULL,'ABSENT',NULL,NULL,'UNKNOWN','130'], 'NON_EVALUABLE||special_context_1_1_2|'),
  ('C2B2A-F22', 'Rédoxique à 10 cm, prolongement inconnu : NON_EVALUABLE', ARRAY['ABSENT',NULL,NULL,'ABSENT',NULL,'PRESENT','10','UNKNOWN','NO','130'], 'NON_EVALUABLE||redoxic_continuation|'),
  ('C2B2A-F23', 'Une condition satisfaite l''emporte sur une donnée manquante ailleurs', ARRAY['UNKNOWN',NULL,NULL,'UNKNOWN',NULL,'PRESENT','10','YES','UNKNOWN',NULL], 'MEETS_SOIL_CRITERION|V_REDOXIC_LT_25||'),
  ('C2B2A-F24', 'Profondeur atteinte inconnue et traits absents : NON_EVALUABLE', ARRAY['ABSENT',NULL,NULL,'ABSENT',NULL,'ABSENT',NULL,NULL,'NO',NULL], 'NON_EVALUABLE||observed_depth_lt_50_for_histic_absence,observed_depth_lt_50_for_reductic_absence,observed_depth_lt_25_for_redoxic_absence,ivd_reductic_80_120_or_redoxic_lt_50|'),
  ('C2B2A-F26', 'Réductique à 100 cm mais rédoxique non observé : IV d non évaluable', ARRAY['ABSENT',NULL,NULL,'PRESENT','100','NOT_OBSERVED',NULL,NULL,'NO','130'], 'NON_EVALUABLE||redoxic_status,ivd_reductic_80_120_or_redoxic_lt_50|'),
  ('C2B2A-F25', 'Rédoxique à 10 cm non prolongé (NON), réductique absent : non satisfait', ARRAY['ABSENT',NULL,NULL,'ABSENT',NULL,'PRESENT','10','NO','NO','130'], 'DOES_NOT_MEET_SOIL_CRITERION|||');
DO $$
DECLARE c record; got text;
BEGIN
  FOR c IN SELECT * FROM c2b2a_cases ORDER BY id LOOP
    SELECT r.result_status || '|' || array_to_string(r.matched_rules, ',') || '|' || array_to_string(r.missing_criteria, ',') || '|' || array_to_string(r.expert_reasons, ',')
      INTO got FROM core.wetland_soil_criterion_2008(c.a[1], c.a[2]::numeric, c.a[3]::numeric, c.a[4], c.a[5]::numeric, c.a[6], c.a[7]::numeric, c.a[8], c.a[9], c.a[10]::numeric) r;
    PERFORM th.report(c.id, c.title, 'core.wetland_soil_criterion_2008(' || array_to_string(c.a, ', ', 'NULL') || ')', c.expected, got);
  END LOOP;
END $$;

------------------------------------------------------------------------------
-- Données de départ (synthétiques) : ORG_B (bob), puis ORG_A (alice)
------------------------------------------------------------------------------
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('cb2a0000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'Propriété C2b2a-B (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('cb2a0001-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'cb2a0000-0000-0000-0000-0000000000b1', 'CBB-P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES ('cb2a0002-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'cb2a0000-0000-0000-0000-0000000000b1', 'cb2a0001-0000-0000-0000-0000000000b1', 'CBUB');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('cb2a0003-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'cb2a0000-0000-0000-0000-0000000000b1', 'cb2a0002-0000-0000-0000-0000000000b1', 'cb2a0001-0000-0000-0000-0000000000b1', 1, 1, '2020-01-01', 'CBUB', 'document');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, source_kind, source_locator, observed_on, observation_type, confidence)
  VALUES ('cb2a1000-0000-0000-0000-0000000000b1', '00000000-0000-0000-0000-0000000000b1', 'cb2a0000-0000-0000-0000-0000000000b1', 'cb2a0003-0000-0000-0000-0000000000b1',
          'OTHER', 'fiche TEST', '2026-05-12', 'AUGER', 'LOW');

SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
INSERT INTO core.property (id, organization_id, name) VALUES ('cb2a0000-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'Propriété C2b2a-A (test synthétique)');
INSERT INTO core.forest_parcel (id, organization_id, property_id, code) VALUES ('cb2a0001-0000-0000-0000-0000000000a1', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'CBA-P1');
INSERT INTO core.management_unit (id, organization_id, property_id, forest_parcel_id, code) VALUES
  ('cb2a0002-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a0001-0000-0000-0000-0000000000a1', 'CBU1');
INSERT INTO core.management_unit_version (id, organization_id, property_id, management_unit_id, forest_parcel_id, version_no, record_no, valid_from, code, basis)
  VALUES ('cb2a0003-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a0002-0000-0000-0000-000000000001', 'cb2a0001-0000-0000-0000-0000000000a1', 1, 1, '2020-01-01', 'CBU1', 'document');
INSERT INTO core.field_visit (id, organization_id, property_id) VALUES ('cb2a0006-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1');
INSERT INTO core.field_visit_revision (id, organization_id, property_id, visit_id, revision_no, observed_on, observer_as_written)
  VALUES ('cb2a0007-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a0006-0000-0000-0000-000000000001', 1, '2026-03-12', 'Observateur (test)');
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_type,
                                   observed_depth_status, observed_depth_value, observed_depth_unit, stopping_reason, humus_as_written, litter_as_written, confidence)
  VALUES ('cb2a1000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a0003-0000-0000-0000-000000000001',
          'cb2a0006-0000-0000-0000-000000000001', 'cb2a0007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'AUGER', 'VALUE', 1.3, 'm', 'TOOL_LIMIT',
          'OL + OF minces (TEST)', 'feuilles de hêtre (TEST)', 'MEDIUM'),
         ('cb2a1000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a0003-0000-0000-0000-000000000001',
          'cb2a0006-0000-0000-0000-000000000001', 'cb2a0007-0000-0000-0000-000000000001', 'FIELD_OBSERVATION', 'AUGER', 'NOT_MEASURED', NULL, NULL, 'UNKNOWN',
          NULL, NULL, 'LOW');
INSERT INTO core.soil_horizon (id, organization_id, property_id, soil_observation_id, horizon_order, upper_depth_value, lower_depth_value, depth_unit, lower_boundary_status,
                               horizon_code_as_written, texture_as_written, texture_method, confidence) VALUES
  ('cb2a2000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', 1, 0, 30, 'cm', 'OBSERVED',
   'A (TEST)', 'LS (TEST)', 'FIELD_TACTILE', 'MEDIUM');
INSERT INTO core.soil_feature_observation (id, organization_id, property_id, soil_observation_id, soil_horizon_id, feature_type, feature_as_written, presence, appearance_depth_value, appearance_depth_unit, confidence)
  VALUES ('cb2a3000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
          'cb2a2000-0000-0000-0000-000000000001', 'MOTTLES', 'taches rouille (TEST)', 'PRESENT', 18, 'cm', 'MEDIUM');
INSERT INTO core.property_access (organization_id, property_id, membership_id, level)
  SELECT '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', id, CASE WHEN user_id = '00000000-0000-0000-0000-0000000000a3' THEN 'write' ELSE 'read' END
    FROM core.membership WHERE organization_id = '00000000-0000-0000-0000-0000000000a1' AND user_id IN ('00000000-0000-0000-0000-0000000000a3', '00000000-0000-0000-0000-0000000000a4');
RESET ROLE;
CREATE TEMP TABLE c2b2a_snapshot ON COMMIT DROP AS
  SELECT (SELECT md5(string_agg(to_jsonb(h)::text, '' ORDER BY h.id)) FROM core.soil_horizon h WHERE h.property_id = 'cb2a0000-0000-0000-0000-0000000000a1') AS horizons_md5,
         (SELECT count(*) FROM core.soil_horizon) AS horizons,
         (SELECT count(*) FROM core.pedo_assessment) AS assessments, (SELECT count(*) FROM core.pedo_normalization) AS normalizations;
GRANT SELECT ON c2b2a_snapshot TO foret_app;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|alice', '00000000-0000-0000-0000-0000000000a1') \g /dev/null

------------------------------------------------------------------------------
-- C2B2A-O — couches organiques OL / OF / OH
------------------------------------------------------------------------------
SELECT th.expect_value('C2B2A-O01', 'OL tel qu''écrit accepté : sondage, lignée et version d''UG posés par la base ; référence = au-dessus de la surface minérale',
  $q$WITH i AS (INSERT INTO core.soil_organic_horizon (id, organization_id, property_id, soil_observation_id, parent_lineage_id, management_unit_version_id, source_kind,
                                                    vertical_order, designation_as_written, normalized_code, normalized_vocabulary, presence, thickness_status, thickness_value, thickness_unit, continuity, confidence)
     VALUES ('cb2a4000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
             gen_random_uuid(), 'cb2a0003-0000-0000-0000-0000000000b1', 'FIELD_OBSERVATION', 1, 'OLn épars (TEST)', 'OL', 'organic_layer_ol_of_oh@1', 'PRESENT', 'VALUE', 1.5, 'cm', 'DISCONTINUOUS', 'MEDIUM')
     RETURNING designation_as_written || '|' || normalized_code || '|' || (parent_lineage_id = 'cb2a1000-0000-0000-0000-000000000001')::text || '|' ||
               management_unit_version_id || '|' || vertical_reference || '|' || (lineage_id = id)::text) SELECT * FROM i$q$,
  'OLn épars (TEST)|OL|true|cb2a0003-0000-0000-0000-000000000001|ABOVE_MINERAL_SURFACE|true');
SELECT th.expect_value('C2B2A-O02', 'OF et OH tels qu''écrits acceptés : trois couches ordonnées sur le même sondage',
  $q$WITH i AS (INSERT INTO core.soil_organic_horizon (id, organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written,
                                                    normalized_code, normalized_vocabulary, presence, thickness_status, thickness_value, thickness_unit, continuity, confidence) VALUES
       ('cb2a4000-0000-0000-0000-000000000002', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
        'FIELD_OBSERVATION', 2, 'OF (TEST)', 'OF', 'organic_layer_ol_of_oh@1', 'PRESENT', 'VALUE', 8, 'mm', 'CONTINUOUS', 'MEDIUM'),
       ('cb2a4000-0000-0000-0000-000000000003', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
        'FIELD_OBSERVATION', 3, 'OH ? (TEST)', NULL, NULL, 'PRESENT', 'NOT_MEASURED', NULL, NULL, 'UNKNOWN', 'LOW') RETURNING 1)
     SELECT (SELECT count(*) FROM i) || '|' || (SELECT string_agg(designation_as_written, ',' ORDER BY vertical_order) FROM core.soil_organic_horizon
                                                   WHERE parent_lineage_id = 'cb2a1000-0000-0000-0000-000000000001')$q$, '2|OLn épars (TEST)');
SELECT th.expect_value('C2B2A-O03', 'Trois couches ordonnées OL, OF, OH ? sur le sondage (lecture après insertion)',
  $q$SELECT string_agg(vertical_order || ':' || designation_as_written || ':' || coalesce(normalized_code, '—'), ',' ORDER BY vertical_order)
     FROM core.soil_organic_horizon WHERE parent_lineage_id = 'cb2a1000-0000-0000-0000-000000000001'$q$, '1:OLn épars (TEST):OL,2:OF (TEST):OF,3:OH ? (TEST):—');
SELECT th.expect_error('C2B2A-O04', 'Épaisseur nulle refusée',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, thickness_status, thickness_value, thickness_unit, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', 'OTHER', 9, 'OL', 'PRESENT', 'VALUE', 0, 'cm', 'LOW')$q$, '23514');
SELECT th.expect_error('C2B2A-O05', 'Épaisseur négative refusée (aucune profondeur négative)',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, thickness_status, thickness_value, thickness_unit, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', 'OTHER', 9, 'OL', 'PRESENT', 'VALUE', -2, 'cm', 'LOW')$q$, '23514');
SELECT th.expect_error('C2B2A-O06', 'Épaisseur sans unité refusée',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, thickness_status, thickness_value, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', 'OTHER', 9, 'OL', 'PRESENT', 'VALUE', 2, 'LOW')$q$, '23514');
SELECT th.expect_error('C2B2A-O07', 'Épaisseur en mètres refusée (couches minces : cm ou mm)',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, thickness_status, thickness_value, thickness_unit, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', 'OTHER', 9, 'OL', 'PRESENT', 'VALUE', 0.02, 'm', 'LOW')$q$, '23514');
SELECT th.expect_error('C2B2A-O08', 'Épaisseur pour une couche observée absente refusée',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, thickness_status, thickness_value, thickness_unit, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', 'OTHER', 9, 'OH', 'ABSENT_OBSERVED', 'VALUE', 1, 'cm', 'LOW')$q$, '23514');
SELECT th.expect_value('C2B2A-O09', 'Couche observée absente ≠ non observée : deux statuts distincts acceptés, sans épaisseur',
  $q$WITH i AS (INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence) VALUES
       ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000002', 'FIELD_OBSERVATION', 1, 'OL', 'ABSENT_OBSERVED', 'LOW'),
       ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000002', 'FIELD_OBSERVATION', 2, 'OH', 'NOT_OBSERVED', 'LOW')
     RETURNING presence || ':' || thickness_status AS v) SELECT string_agg(v, ',' ORDER BY v) FROM i$q$, 'ABSENT_OBSERVED:UNKNOWN,NOT_OBSERVED:UNKNOWN');
SELECT th.expect_error('C2B2A-O10', 'Deux couches actives au même rang vertical refusées',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', 'OTHER', 1, 'OL bis', 'PRESENT', 'LOW')$q$, '23505');
SELECT th.expect_error('C2B2A-O11', 'Rang vertical 0 refusé',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', 'OTHER', 0, 'OL', 'PRESENT', 'LOW')$q$, '23514');
SELECT th.expect_error('C2B2A-O12', 'Code normalisé hors OL / OF / OH (forme d''humus) refusé',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, normalized_code, normalized_vocabulary, presence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', 'OTHER', 9, 'mull', 'MULL', 'organic_layer_ol_of_oh@1', 'PRESENT', 'LOW')$q$, '23514');
SELECT th.expect_error('C2B2A-O13', 'Code normalisé sans référentiel versionné refusé',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, normalized_code, presence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', 'OTHER', 9, 'OL', 'OL', 'PRESENT', 'LOW')$q$, '23514');
SELECT th.expect_error('C2B2A-O14', 'Sondage d''une autre organisation refusé (même organisation)',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-0000000000b1', 'OTHER', 1, 'OL', 'PRESENT', 'LOW')$q$, '23503');
SELECT th.expect_value('C2B2A-O15', 'Aucune forme d''humus déduite : aucune normalisation ni interprétation créée ; aucune colonne de forme d''humus',
  $q$SELECT ((SELECT count(*) FROM core.pedo_assessment) = s.assessments)::text || '|' || ((SELECT count(*) FROM core.pedo_normalization) = s.normalizations)::text || '|' ||
            (SELECT count(*) FROM information_schema.columns WHERE table_schema = 'core' AND table_name = 'soil_organic_horizon'
               AND column_name ~ '(humus|mull|moder|mor$|amphi|form)')
     FROM c2b2a_snapshot s$q$, 'true|true|0');
SELECT th.expect_value('C2B2A-O16', 'Horizons minéraux C1 inchangés (aucun impact sur soil_horizon)',
  $q$SELECT ((SELECT md5(string_agg(to_jsonb(h)::text, '' ORDER BY h.id)) FROM core.soil_horizon h WHERE h.property_id = 'cb2a0000-0000-0000-0000-0000000000a1') = s.horizons_md5)::text || '|' ||
            ((SELECT count(*) FROM core.soil_horizon) = s.horizons)::text FROM c2b2a_snapshot s$q$, 'true|true');
INSERT INTO core.soil_organic_horizon (id, organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, normalized_code, normalized_vocabulary,
                                       presence, thickness_status, thickness_value, thickness_unit, continuity, confidence, supersedes_id, supersede_reason)
  VALUES ('cb2a4000-0000-0000-0000-000000000012', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
          'FIELD_OBSERVATION', 2, 'OF (TEST)', 'OF', 'organic_layer_ol_of_oh@1', 'PRESENT', 'VALUE', 12, 'mm', 'CONTINUOUS', 'MEDIUM',
          'cb2a4000-0000-0000-0000-000000000002', 'épaisseur relue : 12 mm (TEST)');
SELECT th.expect_value('C2B2A-O17', 'Correction append-only : nouvelle ligne même lignée et même rang ; l''ancienne close et conservée',
  $q$SELECT (SELECT (lineage_id = 'cb2a4000-0000-0000-0000-000000000002')::text || ':' || thickness_value FROM core.soil_organic_horizon WHERE id = 'cb2a4000-0000-0000-0000-000000000012') || '|' ||
            (SELECT (superseded_at IS NOT NULL)::text || ':' || thickness_value FROM core.soil_organic_horizon WHERE id = 'cb2a4000-0000-0000-0000-000000000002')$q$, 'true:12.00|true:8.00');
SELECT th.expect_error('C2B2A-O18', 'Correction sans motif refusée',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence, supersedes_id)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', 'OTHER', 2, 'OF', 'PRESENT', 'LOW', 'cb2a4000-0000-0000-0000-000000000012')$q$, '23514');
SELECT th.expect_error('C2B2A-O19', 'superseded_at fourni par le client refusé',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence, superseded_at)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', 'OTHER', 7, 'OF', 'PRESENT', 'LOW', now())$q$, '42501');
SELECT th.expect_error('C2B2A-O20', 'Application : modification directe refusée',
  $q$UPDATE core.soil_organic_horizon SET thickness_value = 99 WHERE id = 'cb2a4000-0000-0000-0000-000000000001'$q$, '42501');

------------------------------------------------------------------------------
-- C2B2A-W — évaluation du critère sol enregistrée (méthode adoptée, résultat calculé par la base)
------------------------------------------------------------------------------
SELECT th.expect_error('C2B2A-W01', 'Méthode non adoptée par l''organisation refusée',
  $q$INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status,
                                                          redoxic_status, redoxic_top_cm, redoxic_continues, special_context_1_1_2, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
             (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'PRESENT', 18, 'YES', 'NO', 'MEDIUM')$q$, '23514');
INSERT INTO core.pedo_method_adoption (organization_id, method_version_id, adoption_status, decision_ref, reason)
  SELECT '00000000-0000-0000-0000-0000000000a1', v.id, 'ADOPTED', 'TEST', 'adoption de test (C2b2a)' FROM ref.pedo_method_version v
   WHERE v.method_code IN ('wetland_soil_criterion_arrete_2008', 'geppa_wetland_assessment', 'rp2008_redox_interpretation');
SELECT th.expect_value('C2B2A-W02', 'Évaluation enregistrée : résultat calculé par la base (valeur client ignorée), profondeur copiée de C1 (1,3 m → 130 cm), décideur posé, moteur et version d''UG posés',
  $q$WITH i AS (INSERT INTO core.wetland_soil_criterion_assessment (id, organization_id, property_id, soil_observation_id, method_version_id, basis, observed_depth_cm,
                                                                  histic_status, reductic_status, redoxic_status, redoxic_top_cm, redoxic_continues, special_context_1_1_2,
                                                                  evidence_record_ids, result_status, matched_rules, confidence, decided_by, decided_at)
     VALUES ('cb2a5000-0000-0000-0000-000000000001', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
             (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 999,
             'ABSENT', 'ABSENT', 'PRESENT', 18, 'YES', 'NO', ARRAY['cb2a3000-0000-0000-0000-000000000001']::uuid[], 'DOES_NOT_MEET_SOIL_CRITERION', '{}', 'MEDIUM',
             '00000000-0000-0000-0000-0000000000a4', '2000-01-01')
     RETURNING result_status || '|' || array_to_string(matched_rules, ',') || '|' || observed_depth_cm || '|' || decided_by || '|' || engine_name || '@' || engine_version || '|' || management_unit_version_id)
     SELECT * FROM i$q$,
  'MEETS_SOIL_CRITERION|V_REDOXIC_LT_25|130.00|00000000-0000-0000-0000-0000000000a2|core.wetland_soil_criterion_2008@1|cb2a0003-0000-0000-0000-000000000001');
SELECT th.expect_value('C2B2A-W03', 'Données insuffisantes enregistrées comme NON_EVALUABLE (jamais « non satisfait ») : profondeur C1 non mesurée',
  $q$WITH i AS (INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis,
                                                                  histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000002',
             (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'LOW')
     RETURNING result_status || '|' || coalesce(observed_depth_cm::text, 'NULL') || '|' || (cardinality(missing_criteria) > 0)::text) SELECT * FROM i$q$, 'NON_EVALUABLE|NULL|true');
SELECT th.expect_value('C2B2A-W04', 'Cas d''expertise enregistré (réductique à 80 cm exactement)',
  $q$WITH i AS (INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status,
                                                                  reductic_status, reductic_top_cm, redoxic_status, redoxic_top_cm, redoxic_continues, special_context_1_1_2, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
             (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'PRESENT', 80, 'PRESENT', 40, 'YES', 'NO', 'LOW')
     RETURNING result_status || '|' || array_to_string(expert_reasons, ',')) SELECT * FROM i$q$, 'EXPERT_REVIEW_REQUIRED|reductic_top_at_80_or_120_inclusivity_not_established');
SELECT th.expect_error('C2B2A-W05', 'Méthode METADATA_ONLY (geppa_wetland_assessment@1) non prise en charge par le moteur',
  $q$INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
             (SELECT id FROM ref.pedo_method_version WHERE method_code = 'geppa_wetland_assessment'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'LOW')$q$, '23514');
SELECT th.expect_error('C2B2A-W06', 'Méthode inconnue refusée',
  $q$INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', gen_random_uuid(), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'LOW')$q$, '23503');
SELECT th.expect_error('C2B2A-W07', 'Sondage d''une autre organisation refusé',
  $q$INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-0000000000b1',
             (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'LOW')$q$, '23503');
SELECT th.expect_error('C2B2A-W08', 'Trait déclaré absent avec une profondeur refusé (entrées incohérentes)',
  $q$INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, reductic_top_cm, redoxic_status, special_context_1_1_2, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
             (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 40, 'ABSENT', 'NO', 'LOW')$q$, '23514');
SELECT th.expect_error('C2B2A-W09', 'Rédoxique présent sans indication de prolongement refusé',
  $q$INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, redoxic_top_cm, special_context_1_1_2, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
             (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'PRESENT', 18, 'NO', 'LOW')$q$, '23514');
SELECT th.expect_error('C2B2A-W10', 'Preuve d''une autre organisation refusée',
  $q$INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, evidence_record_ids, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
             (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO',
             ARRAY['cb2a1000-0000-0000-0000-0000000000b1']::uuid[], 'LOW')$q$, '23503');
SELECT th.expect_error('C2B2A-W11', 'Base autre que jugement humain refusée (les traits sont des interprétations déclarées)',
  $q$INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
             (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'RULE_METHOD', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'LOW')$q$, '23514');
SELECT th.expect_value('C2B2A-W12', 'Hydromorphie pédologique ≠ critère réglementaire : aucune interprétation pédologique créée ; la méthode réglementaire est refusée dans pedo_assessment',
  $q$SELECT ((SELECT count(*) FROM core.pedo_assessment) = s.assessments)::text FROM c2b2a_snapshot s$q$, 'true');
SELECT th.expect_error('C2B2A-W13', 'Méthode du critère sol inutilisable comme interprétation pédologique (sujet WETLAND_REGULATORY_ASSESSMENT)',
  $q$INSERT INTO core.pedo_assessment (organization_id, property_id, subject, source_entity, source_record_id, source_lineage_id, method_version_id, basis, result_status, reason_code, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'WETLAND_REGULATORY_ASSESSMENT', 'soil_observation', 'cb2a1000-0000-0000-0000-000000000001',
             gen_random_uuid(), (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'RULE_METHOD', 'NON_EVALUABLE', 'TEST', 'LOW')$q$, '23514');
INSERT INTO core.wetland_soil_criterion_assessment (id, organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status,
                                                    redoxic_status, redoxic_top_cm, redoxic_continues, special_context_1_1_2, confidence, supersedes_id, supersede_reason)
  VALUES ('cb2a5000-0000-0000-0000-000000000011', '00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
          (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'PRESENT', 30, 'YES', 'NO', 'MEDIUM',
          'cb2a5000-0000-0000-0000-000000000001', 'profondeur d''apparition relue : 30 cm (TEST)');
SELECT th.expect_value('C2B2A-W14', 'Correction : nouvelle évaluation recalculée, l''ancienne conservée et close (historique)',
  $q$SELECT (SELECT result_status || ':' || (lineage_id = 'cb2a5000-0000-0000-0000-000000000001')::text FROM core.wetland_soil_criterion_assessment WHERE id = 'cb2a5000-0000-0000-0000-000000000011') || '|' ||
            (SELECT result_status || ':' || (superseded_at IS NOT NULL)::text FROM core.wetland_soil_criterion_assessment WHERE id = 'cb2a5000-0000-0000-0000-000000000001')$q$,
  'DOES_NOT_MEET_SOIL_CRITERION:true|MEETS_SOIL_CRITERION:true');
SELECT th.expect_error('C2B2A-W15', 'Application : modification directe d''une évaluation refusée',
  $q$UPDATE core.wetland_soil_criterion_assessment SET result_status = 'MEETS_SOIL_CRITERION' WHERE id = 'cb2a5000-0000-0000-0000-000000000011'$q$, '42501');
-- Source C1 corrigée (mécanisme C1) : les couches organiques suivent la lignée ; aucune nouvelle évaluation sur l'ancien enregistrement.
INSERT INTO core.soil_observation (id, organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_type,
                                   observed_depth_status, observed_depth_value, observed_depth_unit, stopping_reason, humus_as_written, litter_as_written, confidence, supersedes_id, supersede_reason)
  SELECT 'cb2a1000-0000-0000-0000-000000000011', organization_id, property_id, management_unit_version_id, field_visit_id, field_visit_revision_id, source_kind, observation_type,
         observed_depth_status, 1.25, observed_depth_unit, stopping_reason, humus_as_written, litter_as_written, confidence, id, 'profondeur relue (TEST)'
    FROM core.soil_observation WHERE id = 'cb2a1000-0000-0000-0000-000000000001';
SELECT th.expect_value('C2B2A-W16', 'Source corrigée : couches organiques rattachées au sondage actif (vue) ; anciennes évaluations conservées',
  $q$SELECT (SELECT count(*) || ':' || min(current_soil_observation_id::text) FROM core.soil_organic_horizon_current WHERE parent_lineage_id = 'cb2a1000-0000-0000-0000-000000000001') || '|' ||
            (SELECT count(*) FROM core.wetland_soil_criterion_assessment WHERE soil_observation_id = 'cb2a1000-0000-0000-0000-000000000001')$q$,
  '3:cb2a1000-0000-0000-0000-000000000011|3');
SELECT th.expect_error('C2B2A-W17', 'Nouvelle évaluation citant le sondage remplacé refusée',
  $q$INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001',
             (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'LOW')$q$, '23514');
SELECT th.expect_error('C2B2A-W18', 'Nouvelle couche organique citant le sondage remplacé refusée',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000001', 'OTHER', 8, 'OL', 'PRESENT', 'LOW')$q$, '23514');
SELECT th.expect_value('C2B2A-W19', 'Pièces jointes : même organisation acceptée pour une couche et une évaluation',
  $q$WITH i AS (INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'soil_organic_horizon', 'cb2a4000-0000-0000-0000-000000000001'),
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'wetland_soil_criterion_assessment', 'cb2a5000-0000-0000-0000-000000000011') RETURNING 1)
     SELECT count(*)::text FROM i$q$, '2');
SELECT th.expect_error('C2B2A-W20', 'Pièce jointe vers une évaluation inexistante refusée',
  $q$INSERT INTO core.attachment_link (organization_id, attachment_id, entity_type, entity_id) VALUES
       ('00000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-0000000000a1', 'wetland_soil_criterion_assessment', gen_random_uuid())$q$, '23503');
SELECT th.expect_value('C2B2A-W21', 'Audit : insertions des couches et évaluations capturées',
  $q$SELECT ((SELECT count(*) FROM audit.audit_event WHERE table_schema = 'core' AND table_name IN ('soil_organic_horizon', 'wetland_soil_criterion_assessment') AND operation = 'INSERT') >= 8)::text$q$, 'true');

------------------------------------------------------------------------------
-- C2B2A-L — RLS
------------------------------------------------------------------------------
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|dave', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2B2A-L01', 'Lecture seule (dave) : lit les couches et évaluations de son organisation',
  $q$SELECT ((SELECT count(*) FROM core.soil_organic_horizon) > 0 AND (SELECT count(*) FROM core.wetland_soil_criterion_assessment) > 0)::text$q$, 'true');
SELECT th.expect_error('C2B2A-L02', 'Lecture seule (dave) : création d''une couche refusée',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000011', 'OTHER', 8, 'OL', 'PRESENT', 'LOW')$q$, '42501');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|bob', '00000000-0000-0000-0000-0000000000b1') \g /dev/null
SELECT th.expect_value('C2B2A-L03', 'Autre organisation (bob) : aucune couche, évaluation ni ligne de vue de l''organisation A',
  $q$SELECT ((SELECT count(*) FROM core.soil_organic_horizon) + (SELECT count(*) FROM core.wetland_soil_criterion_assessment) + (SELECT count(*) FROM core.soil_organic_horizon_current))::text$q$, '0');
SELECT th.expect_error('C2B2A-L04', 'Autre organisation (bob) : écriture dans la propriété de A refusée',
  $q$INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000011', 'OTHER', 8, 'OL', 'PRESENT', 'LOW')$q$, '42501');
SELECT th.expect_error('C2B2A-L05', 'Autre organisation (bob) : critère sol sans adoption de la méthode par son organisation refusé',
  $q$INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000b1', 'cb2a0000-0000-0000-0000-0000000000b1', 'cb2a1000-0000-0000-0000-0000000000b1',
             (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'LOW')$q$, '23514');
SELECT 1 FROM app.set_context_for_subject('https://idp.test', 'oidc|carol', '00000000-0000-0000-0000-0000000000a1') \g /dev/null
SELECT th.expect_value('C2B2A-L06', 'Collaboratrice (carol) : couche acceptée (écriture sur la propriété)',
  $q$WITH i AS (INSERT INTO core.soil_organic_horizon (organization_id, property_id, soil_observation_id, source_kind, vertical_order, designation_as_written, presence, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000011', 'FIELD_OBSERVATION', 4, 'OH (TEST)', 'PRESENT', 'LOW')
     RETURNING recorded_by::text) SELECT * FROM i$q$, '00000000-0000-0000-0000-0000000000a3');
RESET ROLE;
SELECT th.expect_error('C2B2A-L07', 'Propriétaire : modification d''une couche refusée (garde)',
  $q$UPDATE core.soil_organic_horizon SET designation_as_written = 'X' WHERE id = 'cb2a4000-0000-0000-0000-000000000001'$q$, '42501');
SELECT th.expect_error('C2B2A-L08', 'Propriétaire : suppression d''une évaluation refusée',
  $q$DELETE FROM core.wetland_soil_criterion_assessment WHERE id = 'cb2a5000-0000-0000-0000-000000000011'$q$, '42501');
SELECT th.expect_error('C2B2A-L09', 'Propriétaire : évaluation sans décideur humain refusée',
  $q$INSERT INTO core.wetland_soil_criterion_assessment (organization_id, property_id, soil_observation_id, method_version_id, basis, histic_status, reductic_status, redoxic_status, special_context_1_1_2, confidence)
     VALUES ('00000000-0000-0000-0000-0000000000a1', 'cb2a0000-0000-0000-0000-0000000000a1', 'cb2a1000-0000-0000-0000-000000000011',
             (SELECT id FROM ref.pedo_method_version WHERE method_code = 'wetland_soil_criterion_arrete_2008'), 'HUMAN_JUDGEMENT', 'ABSENT', 'ABSENT', 'ABSENT', 'NO', 'LOW')$q$, '23514');

------------------------------------------------------------------------------
-- E2E — aucun diagnostic, aucune station, aucune essence
------------------------------------------------------------------------------
SELECT th.expect_value('E2E-C2B2A-01', 'TEST : aucune table de station, diagnostic, recommandation ou score ; aucune donnée Combes touchée (propriétés de test seulement)',
  $q$SELECT (SELECT count(*) FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace WHERE n.nspname IN ('core', 'inv', 'ref')
               AND c.relname ~ '(station|diagnos|recommend|score|suitab)') || '|' ||
            (SELECT count(DISTINCT property_id) FROM core.soil_organic_horizon) || '|' || (SELECT count(DISTINCT property_id) FROM core.wetland_soil_criterion_assessment)$q$, '0|1|1');

ROLLBACK;

SELECT th.expect_value('C2B2A-99', 'Fichier sans effet résiduel : aucune couche, évaluation, adoption ni propriété de test après ROLLBACK',
  $q$SELECT (SELECT count(*) FROM core.soil_organic_horizon) + (SELECT count(*) FROM core.wetland_soil_criterion_assessment)
          + (SELECT count(*) FROM core.pedo_method_adoption) + (SELECT count(*) FROM core.property WHERE id::text LIKE 'cb2a0000-%') || ''$q$, '0');
