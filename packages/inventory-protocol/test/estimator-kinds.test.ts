import { describe, it, check, EST_MEAN_PER_PLOT } from '@foret/testing';
import { IMPLEMENTED_ESTIMATORS, TALLY_ENGINE_ESTIMATORS, validateEstimator, validateEstimatorStructure, type EstimatorDefinition } from '@foret/inventory-protocol';

/** Estimateur par le rapport Σy/Σa, sous son type propre : moyenne pondérée par la surface. */
const AREA_WEIGHTED: EstimatorDefinition = {
  ...EST_MEAN_PER_PLOT, code: 'EST_SYNTH_AW', kind: 'area_weighted', weighting: 'plot_area',
  nEstimator: 'ratio_estimator', gEstimator: 'ratio_estimator', distributionEstimator: 'ratio_estimator',
};
const codes = (e: EstimatorDefinition, list = TALLY_ENGINE_ESTIMATORS) => validateEstimatorStructure(e, 'fixed_area_plot', list).map((i) => i.code);

describe('Types d’estimateur (étape 4C)', () => {
  it('PE01 area_weighted valide pour le moteur sur comptages', () =>
    check({ id: 'PE01', title: 'area_weighted (plot_area, ratio_estimator) : aucune erreur pour le moteur sur comptages', input: AREA_WEIGHTED, expected: [], obtained: codes(AREA_WEIGHTED) }));
  it('PE02 non-régression : mean_per_plot pondéré par la surface reste refusé', () => {
    const bad: EstimatorDefinition = { ...EST_MEAN_PER_PLOT, weighting: 'plot_area', nEstimator: 'ratio_estimator', gEstimator: 'ratio_estimator', distributionEstimator: 'ratio_estimator' };
    check({ id: 'PE02', title: 'mean_per_plot + plot_area + ratio_estimator : ESTIMATOR_OPTION_INCONSISTENT (moteur sur comptages et moteur arbre par arbre)', input: bad,
      expected: [['ESTIMATOR_OPTION_INCONSISTENT', 'ESTIMATOR_OPTION_INCONSISTENT', 'ESTIMATOR_OPTION_INCONSISTENT', 'ESTIMATOR_OPTION_INCONSISTENT'], ['ESTIMATOR_OPTION_INCONSISTENT', 'ESTIMATOR_OPTION_INCONSISTENT', 'ESTIMATOR_OPTION_INCONSISTENT', 'ESTIMATOR_OPTION_INCONSISTENT']],
      obtained: [codes(bad), validateEstimator(bad, 'fixed_area_plot').map((i) => i.code)] });
  });
  it('PE03 area_weighted reste refusé par le moteur arbre par arbre', () =>
    check({ id: 'PE03', title: 'Moteur arbre par arbre (liste par défaut) : area_weighted ESTIMATOR_NOT_IMPLEMENTED (X02 inchangé)', input: { implemented: IMPLEMENTED_ESTIMATORS }, expected: ['ESTIMATOR_NOT_IMPLEMENTED'], obtained: validateEstimator(AREA_WEIGHTED, 'fixed_area_plot').map((i) => i.code) }));
  it('PE04 area_weighted aux options d’une moyenne refusé', () => {
    const bad: EstimatorDefinition = { ...AREA_WEIGHTED, weighting: 'equal_plots', nEstimator: 'mean_of_plot_values' };
    check({ id: 'PE04', title: 'area_weighted avec equal_plots / mean_of_plot_values : ESTIMATOR_OPTION_INCONSISTENT', input: bad, expected: ['ESTIMATOR_OPTION_INCONSISTENT', 'ESTIMATOR_OPTION_INCONSISTENT'], obtained: codes(bad) });
  });
  it('PE05 mean_per_plot valide pour le moteur sur comptages', () =>
    check({ id: 'PE05', title: 'mean_per_plot (equal_plots, mean_of_plot_values) : aucune erreur', input: EST_MEAN_PER_PLOT, expected: [], obtained: codes(EST_MEAN_PER_PLOT) }));
  it('PE06 area_weighted sans placettes vides à zéro refusé', () =>
    check({ id: 'PE06', title: 'area_weighted avec emptyPlots = exclude : ESTIMATOR_OPTION_INCONSISTENT', input: { emptyPlots: 'exclude' }, expected: ['ESTIMATOR_OPTION_INCONSISTENT'], obtained: codes({ ...AREA_WEIGHTED, emptyPlots: 'exclude' }) }));
  it('PE07 area_weighted incompatible avec un recensement', () =>
    check({ id: 'PE07', title: 'area_weighted sur full_census : ESTIMATOR_METHOD_MISMATCH', input: { method: 'full_census' }, expected: ['ESTIMATOR_METHOD_MISMATCH'], obtained: validateEstimatorStructure(AREA_WEIGHTED, 'full_census', TALLY_ENGINE_ESTIMATORS).map((i) => i.code) }));
});
