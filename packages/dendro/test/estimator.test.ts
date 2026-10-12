import { describe, it, check, EST_MEAN_PER_PLOT, P_FIXED_500, P_FULL } from '@foret/testing';
import type { EstimatorDefinition, InventoryProtocolVersion } from '@foret/inventory-protocol';
import { OAK, blockingCodes, metric, plot, runFull, runPlots, tree } from './helpers.ts';

const withEst = (e: Partial<EstimatorDefinition>): InventoryProtocolVersion => ({ ...P_FIXED_500, estimator: { ...EST_MEAN_PER_PLOT, ...e } as EstimatorDefinition });
const plots = () => [plot('A', [tree(OAK, 30)]), plot('B', [])];

describe('Estimateur explicite du protocole', () => {
  it('X01 estimateur absent', () => {
    const p = { ...P_FIXED_500, estimator: undefined } as unknown as InventoryProtocolVersion;
    check({ id: 'X01', title: 'Protocole sans estimateur : calcul refusé (aucun estimateur implicite)', input: { estimator: null }, expected: ['ESTIMATOR_MISSING'], obtained: blockingCodes(runPlots(p, plots())) });
  });
  for (const [id, kind] of [['X02', 'area_weighted'], ['X03', 'stratified'], ['X04', 'custom']] as const) {
    it(`${id} ${kind} déclaré non implémenté`, () =>
      check({ id, title: `Estimateur ${kind} déclaré : refus ESTIMATOR_NOT_IMPLEMENTED`, input: { kind }, expected: ['ESTIMATOR_NOT_IMPLEMENTED'], obtained: blockingCodes(runPlots(withEst({ kind }), plots())) }));
  }
  it('X05 correction de population finie non implémentée', () =>
    check({ id: 'X05', title: 'FPC déclarée : refus', input: { finitePopulationCorrection: 'applied' }, expected: ['ESTIMATOR_OPTION_NOT_IMPLEMENTED'], obtained: blockingCodes(runPlots(withEst({ finitePopulationCorrection: { applied: true, populationDefinition: 'x' } }), plots())) }));
  it('X06 stratification non implémentée', () =>
    check({ id: 'X06', title: 'Stratification déclarée : refus', input: { stratification: 'strata' }, expected: ['ESTIMATOR_OPTION_NOT_IMPLEMENTED'], obtained: blockingCodes(runPlots(withEst({ stratification: { kind: 'strata', strataDefinitionRef: 'x' } }), plots())) }));
  it('X07 estimateur incompatible avec la méthode', () =>
    check({ id: 'X07', title: 'Estimateur « census » sur placettes : refus', input: { method: 'fixed_area_plot', kind: 'census' }, expected: ['ESTIMATOR_METHOD_MISMATCH'], obtained: blockingCodes(runPlots(withEst({ kind: 'census' }), plots())) }));
  it('X08 option incohérente', () =>
    check({ id: 'X08', title: 'mean_per_plot avec pondération par surface : refus', input: { weighting: 'plot_area' }, expected: ['ESTIMATOR_OPTION_INCONSISTENT'], obtained: blockingCodes(runPlots(withEst({ weighting: 'plot_area' }), plots())) }));
  it('X09 placettes vides incluses (protocole de test actuel)', () =>
    check({ id: 'X09', title: 'include_as_zero : N = (20 + 0) / 2 = 10 (résultat Phase A inchangé)', input: { emptyPlots: 'include_as_zero' }, expected: 10, obtained: metric(runPlots(P_FIXED_500, plots()), 'n_ha'), compare: { kind: 'close' } }));
  it('X10 placettes vides exclues si le protocole le déclare', () =>
    check({ id: 'X10', title: 'exclude : N = 20 / 1 = 20 tiges/ha', input: { emptyPlots: 'exclude' }, expected: 20, obtained: metric(runPlots(withEst({ emptyPlots: 'exclude' }), plots()), 'n_ha'), compare: { kind: 'close' } }));
  it('X11 erreur-type non demandée', () => {
    const r = runPlots(withEst({ standardError: 'none' }), [plot('A', [tree(OAK, 30)]), plot('B', [tree(OAK, 30), tree(OAK, 40)])]);
    check({ id: 'X11', title: 'standardError = none : aucune incertitude attribuée', input: { standardError: 'none' }, expected: 'absente', obtained: r.status === 'computed' && r.metrics.n_ha.status === 'computed' && r.metrics.n_ha.value.uncertainty === undefined ? 'absente' : 'présente' });
  });
  it('X12 traçabilité de l’estimateur', () => {
    const r = runFull(P_FULL, 1, [tree(OAK, 30)]);
    check({ id: 'X12', title: 'Le résultat porte l’estimateur appliqué', input: 'P_FULL', expected: 'census:EST_SYNTH_CENSUS@1', obtained: r.status === 'computed' ? r.estimator : r.status });
  });
});
