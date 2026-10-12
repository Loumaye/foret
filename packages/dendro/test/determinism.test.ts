import { describe, it, check, P_CONCENTRIC, P_FIXED_500, SYNTHETIC_SOURCE } from '@foret/testing';
import type { PlotRecord } from '@foret/dendro';
import { BEECH, DOUGLAS, OAK, plot, runPlots, tree } from './helpers.ts';

function deepFreeze<T>(o: T): T {
  if (o !== null && typeof o === 'object') {
    Object.freeze(o);
    for (const v of Object.values(o)) deepFreeze(v);
  }
  return o;
}

/** Jeu pseudo-aléatoire déterministe (générateur congruentiel), sans Math.random. */
function dataset(): PlotRecord[] {
  let s = 42;
  const next = () => {
    s = (s * 1103515245 + 12345) % 2147483648;
    return s / 2147483648;
  };
  const species = [OAK, BEECH, DOUGLAS];
  return Array.from({ length: 6 }, (_, i) =>
    plot(`P${i}`, Array.from({ length: 8 + i }, () => tree(species[Math.floor(next() * 3)] ?? OAK, 7.5 + Math.round(next() * 600) / 10, { heightM: 10 + Math.round(next() * 250) / 10 }))),
  );
}

const proto = { ...P_FIXED_500, heightMeasurement: { mode: 'all_trees' as const }, hdomDefinition: { code: 'HDOM_SYNTH', version: 1, sourceRef: SYNTHETIC_SOURCE, rule: { kind: 'largest_n_per_ha' as const, nPerHa: 50, rankBy: 'dbh' as const, aggregation: 'per_plot_mean' as const, partialTree: 'weighted' as const, insufficientTrees: 'use_available' as const } } };

describe('Déterminisme', () => {
  const data = dataset();
  const summary = { placettes: data.length, arbres: data.reduce((s, p) => s + p.trees.length, 0), protocole: 'P_FIXED_500 + Hdom synthétique' };
  it('D61 deux exécutions identiques', () => {
    const a = runPlots(proto, data);
    const b = runPlots(proto, data);
    check({ id: 'D61', title: 'Même entrée, même résultat complet (égalité profonde)', input: summary, expected: true, obtained: JSON.stringify(a) === JSON.stringify(b) });
  });
  it('D62 ordre des arbres et des placettes sans effet', () => {
    const a = runPlots(proto, data);
    const shuffled = [...data].reverse().map((p) => ({ ...p, trees: [...p.trees].reverse() }));
    const b = runPlots(proto, shuffled);
    check({ id: 'D62', title: 'Placettes et arbres en ordre inverse : résultat identique au bit près', input: summary, expected: true, obtained: JSON.stringify(a) === JSON.stringify(b) });
  });
  it('D63 entrées non modifiées', () => {
    const frozen = deepFreeze(dataset());
    let error: string | null = null;
    try {
      runPlots(proto, frozen);
      runPlots(P_CONCENTRIC, deepFreeze([plot('Z', [tree(OAK, 12), tree(BEECH, 45)])]));
    } catch (e) {
      error = String(e);
    }
    check({ id: 'D63', title: 'Calcul sur entrées gelées : aucune mutation tentée', input: 'Object.freeze profond', expected: null, obtained: error });
  });
});
