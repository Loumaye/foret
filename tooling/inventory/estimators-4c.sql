-- Estimateurs de l'étape 4C : `area_weighted` (moyenne pondérée par la surface = rapport Σy/Σa) et `mean_per_plot` (référentiel d'organisation, compte humain pilote). Deux estimateurs distincts,
-- tous deux demandés explicitement par l'utilisateur ; aucun n'est implicite ni « officiel » pour le PSG.
-- Source : Cochran W.G. (1977), Sampling Techniques, 3e éd., Wiley — §2 (moyenne d'un échantillon aléatoire
-- simple et son erreur-type), §6 (estimateur par le quotient et approximation de sa variance).
-- Variables : issuer, subject, org.
\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \g /dev/null
INSERT INTO ref.estimator_definition (organization_id, scope, code, version, label, definition) VALUES
  (app.current_org_id(), 'organization', 'RATIO_SUM_N_SUM_AREA', 1, 'Estimateur par le rapport : Σ effectifs / Σ surfaces des placettes utilisées',
   '{"kind": "area_weighted", "weighting": "plot_area", "emptyPlots": "include_as_zero", "nEstimator": "ratio_estimator", "gEstimator": "ratio_estimator", "distributionEstimator": "ratio_estimator", "standardError": "srs_between_plots", "finitePopulationCorrection": {"applied": false}, "stratification": {"kind": "none"}}'),
  (app.current_org_id(), 'organization', 'MEAN_OF_PLOT_DENSITIES', 1, 'Moyenne arithmétique des densités par placette (y_i / a_i)',
   '{"kind": "mean_per_plot", "weighting": "equal_plots", "emptyPlots": "include_as_zero", "nEstimator": "mean_of_plot_values", "gEstimator": "mean_of_plot_values", "distributionEstimator": "mean_of_plot_values", "standardError": "srs_between_plots", "finitePopulationCorrection": {"applied": false}, "stratification": {"kind": "none"}}');
UPDATE ref.estimator_definition SET status = 'ACTIVE',
       source_ref = jsonb_build_object('kind', 'literature', 'ref', 'Cochran W.G. (1977), Sampling Techniques, 3e éd., Wiley, §2.4 et §6.2–6.4',
                                       'label', 'Estimateurs statistiques standard ; erreur-type entre placettes sans correction de population finie')
 WHERE code IN ('RATIO_SUM_N_SUM_AREA', 'MEAN_OF_PLOT_DENSITIES') AND organization_id = app.current_org_id() AND status = 'DRAFT';
COMMIT;
