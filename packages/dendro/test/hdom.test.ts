import { describe, it, check, P_FIXED_500, SYNTHETIC_SOURCE } from '@foret/testing';
import type { HdomRule, InventoryProtocolVersion } from '@foret/inventory-protocol';
import { OAK, describeTrees, metric, plot, runPlots, tree } from './helpers.ts';

/** Définitions SYNTHÉTIQUES : nPerHa choisi pour le calcul à la main, sans valeur de référence. */
function withHdom(rule: HdomRule): InventoryProtocolVersion {
  return { ...P_FIXED_500, heightMeasurement: { mode: 'all_trees' }, hdomDefinition: { code: 'HDOM_SYNTH', version: 1, rule, sourceRef: SYNTHETIC_SOURCE } };
}
const largest = (nPerHa: number, partialTree: 'weighted' | 'whole_only', insufficientTrees: 'use_available' | 'not_computable' = 'use_available'): HdomRule => ({
  kind: 'largest_n_per_ha',
  nPerHa,
  rankBy: 'dbh',
  aggregation: 'per_plot_mean',
  partialTree,
  insufficientTrees,
});
const close = { kind: 'close' as const, relTol: 1e-12 };

describe('Hauteur dominante', () => {
  const trees = [tree(OAK, 40, { heightM: 30 }), tree(OAK, 35, { heightM: 28 }), tree(OAK, 30, { heightM: 25 })];
  const input = { placette: '500 m² (EF 20)', arbres: describeTrees(trees) };
  it('D45 sans définition : non calculable', () =>
    check({ id: 'D45', title: 'Protocole sans définition de Hdom', input: { hdomDefinition: null }, expected: 'NOT_COMPUTABLE:HDOM_DEFINITION_MISSING', obtained: metric(runPlots(P_FIXED_500, [plot('A', trees)]), 'hdom') }));
  it('D46 plus gros arbres, nPerHa synthétique 40', () =>
    check({ id: 'D46', title: '40 tiges/ha = 2 arbres de EF 20 : (30 + 28) / 2 = 29 m', input, expected: 29, obtained: metric(runPlots(withHdom(largest(40, 'weighted')), [plot('A', trees)]), 'hdom'), compare: close }));
  it('D47 dernier arbre pondéré', () =>
    check({ id: 'D47', title: '30 tiges/ha, pondéré : (20·30 + 10·28) / 30 = 29,333 m', input, expected: 880 / 30, obtained: metric(runPlots(withHdom(largest(30, 'weighted')), [plot('A', trees)]), 'hdom'), compare: close }));
  it('D48 dernier arbre entier', () =>
    check({ id: 'D48', title: '30 tiges/ha, arbres entiers : (30 + 28) / 2 = 29 m', input, expected: 29, obtained: metric(runPlots(withHdom(largest(30, 'whole_only')), [plot('A', trees)]), 'hdom'), compare: close }));
  it('D49 hauteur manquante sur un arbre retenu', () => {
    const t2 = [tree(OAK, 40, { heightM: 30 }), tree(OAK, 35)];
    const r = runPlots(withHdom(largest(40, 'weighted')), [plot('A', t2)]);
    check({ id: 'D49', title: 'Hauteur absente d’un arbre sélectionné : non calculable', input: describeTrees(t2), expected: 'NOT_COMPUTABLE:HEIGHTS_MISSING', obtained: metric(r, 'hdom') });
  });
  it('D50 arbres insuffisants selon la définition', () => {
    const one = [tree(OAK, 40, { heightM: 30 })];
    check({
      id: 'D50',
      title: 'Placette sous nPerHa : la définition décide (« use_available » → 30 m ; « not_computable » → refus)',
      input: { arbres: describeTrees(one), nPerHa: 40 },
      expected: { use_available: 30, not_computable: 'NOT_COMPUTABLE:HDOM_INSUFFICIENT_TREES' },
      obtained: {
        use_available: metric(runPlots(withHdom(largest(40, 'weighted', 'use_available')), [plot('A', one)]), 'hdom'),
        not_computable: metric(runPlots(withHdom(largest(40, 'weighted', 'not_computable')), [plot('A', one)]), 'hdom'),
      },
    });
  });
  it('D51 arbres désignés', () => {
    const t3 = [tree(OAK, 40, { heightM: 31, designatedDominant: true }), tree(OAK, 38, { heightM: 29, designatedDominant: true }), tree(OAK, 20, { heightM: 18 })];
    const r = runPlots(withHdom({ kind: 'designated_trees', aggregation: 'mean_of_designated' }), [plot('A', t3)]);
    check({ id: 'D51', title: 'Moyenne des hauteurs des arbres désignés : (31 + 29)/2 = 30 m', input: describeTrees(t3), expected: 30, obtained: metric(r, 'hdom'), compare: close });
  });
  it('D52 traçabilité de la définition', () => {
    const r = runPlots(withHdom(largest(40, 'weighted')), [plot('A', trees)]);
    check({
      id: 'D52',
      title: 'La mesure porte la définition versionnée et sa source',
      input: { definition: 'HDOM_SYNTH@1' },
      expected: { method: 'HDOM:HDOM_SYNTH@1', sourceRef: 'FIXTURE-SYNTHETIC' },
      obtained: r.status === 'computed' && r.metrics.hdom.status === 'computed' ? { method: r.metrics.hdom.value.method, sourceRef: r.metrics.hdom.value.sourceRef } : r.status,
    });
  });
});
