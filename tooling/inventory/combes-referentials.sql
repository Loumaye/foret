-- Référentiels d'organisation du protocole d'inventaire déduit du classeur Combes (étape 4B).
-- Exécuté avec le compte HUMAIN pilote (décisions D1, D2, D3 et D4 de l'utilisateur, transcrites ici).
-- Deux schémas de classes (grilles imprimées 10→90 et 5→85) et leurs conventions de classes (décision D4 de l'utilisateur),
-- un protocole « inferred » en deux versions, l'estimateur historique déduit du classeur.
-- Variables : issuer, subject, org, xlsx_sha, plot_total_sql (règle de total inférée du classeur, générée).
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM ref.inventory_protocol WHERE code = 'COMBES_XLSX_INFERRED' AND organization_id = app.current_org_id()) THEN
    RAISE EXCEPTION 'Référentiels Combes déjà créés : chargement refusé' USING ERRCODE = '23505';
  END IF;
END $$;

CREATE TEMP TABLE s_src ON COMMIT DROP AS
  SELECT jsonb_build_object('kind', 'organization_protocol', 'ref', 'Fiche d''inventaire.xlsx (SHA-256 ' || :'xlsx_sha' || ')',
                            'label', 'Déduit de la structure du classeur ; non documenté par écrit') AS src;

-- Grilles de classes telles qu'imprimées (libellés seulement ; bornes et diamètres représentatifs inconnus)
INSERT INTO ref.dbh_class_scheme (organization_id, scope, code, version, label, description)
  VALUES (app.current_org_id(), 'organization', 'COMBES_GRID_10', 1, 'Grille imprimée 10 → 90 (pas de 5)', 'Libellés de la colonne « Diamètres » des fiches mars–août 2024 ; convention de classe inconnue'),
         (app.current_org_id(), 'organization', 'COMBES_GRID_5', 1, 'Grille imprimée 5 → 85 (pas de 5)', 'Libellés de la colonne « Diamètres » des fiches de septembre 2024 ; convention de classe inconnue');
-- (instruction séparée : la RLS des classes vérifie la tête, qui doit déjà être visible)
WITH s AS (SELECT id, code FROM ref.dbh_class_scheme WHERE code IN ('COMBES_GRID_10', 'COMBES_GRID_5') AND organization_id = app.current_org_id())
INSERT INTO ref.dbh_class (scheme_id, label_as_written, sort_order)
SELECT s.id, g::text, row_number() OVER (PARTITION BY s.id ORDER BY g)
  FROM s, generate_series(CASE s.code WHEN 'COMBES_GRID_10' THEN 10 ELSE 5 END, CASE s.code WHEN 'COMBES_GRID_10' THEN 90 ELSE 85 END, 5) g;
UPDATE ref.dbh_class_scheme SET status = 'ACTIVE', source_ref = (SELECT src FROM s_src)
 WHERE code IN ('COMBES_GRID_10', 'COMBES_GRID_5') AND organization_id = app.current_org_id();

-- Conventions de classes (décision D4 de l'utilisateur, 2026-12-10) : chaque classe va de 2,5 cm sous son libellé à 2,5 cm
-- au-dessus (« la classe 10 cm va de 7,5 à 12,5, la 15 cm de 12,5 à 17,5 » ; même règle pour toutes les classes des deux
-- grilles, la dernière classe imprimée est fermée : des classes 100, 110, 120 existent exceptionnellement) ; le diamètre
-- représentatif est le centre de la classe (le libellé). Hauteur de mesure non précisée : laissée vide (rien n'est supposé).
INSERT INTO ref.dbh_class_convention (scheme_id, organization_id, scope, code, version, representative_rule, rule_description, source_ref)
SELECT s.id, app.current_org_id(), 'organization', CASE s.code WHEN 'COMBES_GRID_10' THEN 'COMBES_CLASSES_10' ELSE 'COMBES_CLASSES_5' END, 1, 'class_midpoint',
       'Classe = libellé ± 2,5 cm ; diamètre représentatif = centre de classe',
       jsonb_build_object('kind', 'organization_protocol', 'ref', 'Décision D4 de l''utilisateur (2026-12-10)', 'label', 'Bornes et centre de classe déclarés par l''utilisateur')
  FROM ref.dbh_class_scheme s WHERE s.code IN ('COMBES_GRID_10', 'COMBES_GRID_5') AND s.organization_id = app.current_org_id();
INSERT INTO ref.dbh_class_convention_value (convention_id, dbh_class_id, min_cm, max_cm, representative_dbh_cm)
SELECT v.id, c.id, c.label_as_written::numeric - 2.5, c.label_as_written::numeric + 2.5, c.label_as_written::numeric
  FROM ref.dbh_class_convention v JOIN ref.dbh_class c ON c.scheme_id = v.scheme_id
 WHERE v.code IN ('COMBES_CLASSES_10', 'COMBES_CLASSES_5') AND v.organization_id = app.current_org_id();
UPDATE ref.dbh_class_convention SET status = 'ACTIVE',
       validation_note = 'Décision D4 de l''utilisateur (2026-12-10) : classe = libellé ± 2,5 cm pour toutes les classes des deux grilles (la 10 va de 7,5 à 12,5, la 15 de 12,5 à 17,5) ; diamètre représentatif = centre de classe.'
 WHERE code IN ('COMBES_CLASSES_10', 'COMBES_CLASSES_5') AND organization_id = app.current_org_id();

-- Estimateur historique déduit des formules du classeur (Σ tiges / Σ surfaces, × surface de strate)
INSERT INTO ref.estimator_definition (organization_id, scope, code, version, label, definition)
VALUES (app.current_org_id(), 'organization', 'COMBES_XLSX_RATIO', 1, 'Rapport Σ tiges / Σ surfaces de placette (estimateur historique déduit du classeur)',
        '{"kind": "area_weighted", "weighting": "plot_area", "emptyPlots": "include_as_zero", "nEstimator": "ratio_estimator", "gEstimator": "ratio_estimator", "distributionEstimator": "ratio_estimator", "standardError": "none", "finitePopulationCorrection": {"applied": false}, "stratification": {"kind": "none"}}');
UPDATE ref.estimator_definition SET status = 'ACTIVE',
       source_ref = jsonb_build_object('kind', 'organization_protocol', 'ref', 'Formules d''extrapolation du classeur (ex. « Futaie douglas adulte!U42 = U12*$W$36/$W$6 »)', 'label', 'Estimateur historique, documentaire')
 WHERE code = 'COMBES_XLSX_RATIO' AND organization_id = app.current_org_id();

-- Protocole déduit, deux versions (grille 10 / grille 5)
INSERT INTO ref.inventory_protocol (organization_id, scope, code, label, description)
VALUES (app.current_org_id(), 'organization', 'COMBES_XLSX_INFERRED', 'Inventaire par placettes du classeur Combes (déduit)',
        'Placettes circulaires (surface saisie ou rayon 17,84 m), comptage par essence et classe de diamètre ; déduit, non documenté');
UPDATE ref.inventory_protocol SET status = 'ACTIVE', source_ref = (SELECT src FROM s_src)
 WHERE code = 'COMBES_XLSX_INFERRED' AND organization_id = app.current_org_id();

INSERT INTO ref.inventory_protocol_version (protocol_id, organization_id, scope, code, version, documentation_status, measurement_mode, sampling_method, plot_design,
                                            dbh_class_scheme_id, height_measurement, slope_correction, area_fraction_semantics, historical_estimator_id, description)
SELECT p.id, app.current_org_id(), 'organization', 'COMBES_XLSX_INFERRED', v.version, 'inferred', 'class_tally', 'fixed_area_plot', v.design::jsonb,
       (SELECT id FROM ref.dbh_class_scheme WHERE code = v.scheme AND organization_id = app.current_org_id()), 'none', 'unknown', v.fraction,
       (SELECT id FROM ref.estimator_definition WHERE code = 'COMBES_XLSX_RATIO' AND organization_id = app.current_org_id()), v.descr
  FROM ref.inventory_protocol p,
       (VALUES (1, 'COMBES_GRID_10', '{"kind": "fixed_area_plot", "area": "saisie sur chaque fiche (A, ligne au-dessus de « Essences »)"}', 'not_applicable',
                'v1 : fiches mars–août 2024, grille 10 → 90, surface de placette saisie'),
               (2, 'COMBES_GRID_5', '{"kind": "fixed_area_plot", "radiusM": "saisi sur chaque fiche (« Rayon Placette »)", "area": "formule Excel π·(R·(1+pente/100))²·fraction"}', 'retained_fraction',
                'v2 : fiches de septembre 2024, grille 5 → 85, rayon, pente et fraction saisis')) AS v(version, scheme, design, fraction, descr)
 WHERE p.code = 'COMBES_XLSX_INFERRED' AND p.organization_id = app.current_org_id();

-- Décisions humaines (transcrites) attachées aux versions avant activation
INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note)
SELECT v.id, 'empty_cell_semantics', 'zero',
       'Décision D1 de l''utilisateur (2026-10-03) : cellule vide dans une colonne d''essence imprimée = 0, uniquement pour ce protocole Combes ; colonne absente ≠ cellule vide.'
  FROM ref.inventory_protocol_version v WHERE v.code = 'COMBES_XLSX_INFERRED' AND v.organization_id = app.current_org_id();
INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note)
SELECT v.id, 'area_fraction_semantics', 'retained_fraction',
       'Décision D2 de l''utilisateur (2026-10-03) : la valeur « Perte de surface » est la fraction de placette réalisée (multipliée dans la formule) ; surface déterminable seulement sans pente.'
  FROM ref.inventory_protocol_version v WHERE v.code = 'COMBES_XLSX_INFERRED' AND v.version = 2 AND v.organization_id = app.current_org_id();
-- Pente (v2) : jusqu'au 2026-12-10, décision D2 « convention de pente non clarifiée » (valeur unknown, placettes en pente
-- PLOT_AREA_UNDETERMINED) ; puis décision D3 du 2026-12-10 (hypothèse : rayon corrigé R / √cos θ, surface à plat visée,
-- longueur tendue non retrouvée) ; remplacée le même jour par la décision D6 ci-dessous (lot 4C-D7), après que
-- l'utilisateur a fourni sa fiche de terrain « Classification » et confirmé qu'elle a servi sur ces placettes.
INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note)
SELECT v.id, 'slope_correction', 'along_ground_radius_lengthened_by_slope_pct_along_slope_only',
       'Décision D6 de l''utilisateur (2026-12-10), qui remplace la décision D3 du même jour (hypothèse du rayon corrigé R / √cos θ) : sa fiche de terrain « Classification » (rayon corrigé = rayon initial + rayon initial × pente en décimale, correctif appliqué perpendiculairement, « le cercle sera ovale ») a servi sur les placettes des Combes 2024 (« oui j''ai utiliser ça », 15:59 UTC). Rayon pris tel que saisi sur chaque fiche (17,84 m) ; ovale : R en travers de la pente, L = R × (1 + pente/100) le long du sol dans le sens de la pente ; surface à plat π R L cos θ × fraction réalisée. La formule du classeur (π (R (1 + pente))² × fraction, cercle entier rallongé) n''est pas reprise.'
  FROM ref.inventory_protocol_version v WHERE v.code = 'COMBES_XLSX_INFERRED' AND v.version = 2 AND v.organization_id = app.current_org_id();

-- Règle « total de fiche = Σ des colonnes imprimées » : inférée du classeur, seulement là où la preuve est complète
\i :plot_total_sql
-- v1 : le classeur ne porte aucun total de fiche (aucune inférence possible) ; règle tranchée par l'utilisateur (D3).
-- Si une inférence existait aussi pour v1, l'unicité (version, aspect) ferait échouer le script : jamais deux fondements.
INSERT INTO ref.protocol_version_decision (protocol_version_id, aspect, value, note)
SELECT v.id, 'plot_total_semantics', 'sum_of_printed_columns',
       'Décision D3 de l''utilisateur (2026-12-10) : sur les fiches v1 (mars–août 2024, sans total), le total d''une placette est la somme des comptages de toutes les colonnes d''essence imprimées (même règle que celle prouvée sur les fiches v2 par 277 totaux Excel concordants).'
  FROM ref.inventory_protocol_version v WHERE v.code = 'COMBES_XLSX_INFERRED' AND v.version = 1 AND v.organization_id = app.current_org_id();

UPDATE ref.inventory_protocol_version SET status = 'ACTIVE', source_ref = (SELECT src FROM s_src)
 WHERE code = 'COMBES_XLSX_INFERRED' AND organization_id = app.current_org_id();

SELECT v.version, v.status, s.code AS scheme, (SELECT count(*) FROM ref.dbh_class c WHERE c.scheme_id = s.id) AS classes,
       (SELECT string_agg(aspect || '=' || value || ' [' || basis || ']', ', ' ORDER BY aspect) FROM ref.protocol_version_decision d WHERE d.protocol_version_id = v.id) AS decisions
  FROM ref.inventory_protocol_version v JOIN ref.dbh_class_scheme s ON s.id = v.dbh_class_scheme_id
 WHERE v.code = 'COMBES_XLSX_INFERRED' ORDER BY v.version;
COMMIT;
