import { describe, it, check, P_FIXED_500, P_FULL } from '@foret/testing';
import { BEECH, OAK, describeTrees, metric, plot, runFull, runPlots, tree } from './helpers.ts';

const close = { kind: 'close' as const, relTol: 1e-12 };

describe('Composition en essences', () => {
  const trees = [tree(OAK, 20), tree(OAK, 40), tree(BEECH, 30)];
  const r = runFull(P_FULL, 0.5, trees);
  const input = { surfaceHa: 0.5, arbres: describeTrees(trees) };
  const comp = r.status === 'computed' && r.composition.status === 'computed' ? r.composition.value : [];
  it('D21 parts en nombre et en surface terrière', () =>
    check({
      id: 'D21',
      title: 'Chêne : 2/3 des tiges, (0,04+0,16)/0,29 de G ; hêtre : 1/3, 0,09/0,29',
      input,
      expected: [
        { species: BEECH, shareN: 1 / 3, shareG: 0.09 / 0.29 },
        { species: OAK, shareN: 2 / 3, shareG: 0.2 / 0.29 },
      ],
      obtained: comp.map((c) => ({ species: c.speciesCode, shareN: c.shareN?.value, shareG: c.shareG?.value })),
      compare: { kind: 'close', relTol: 1e-12 },
    }));
  it('D22 somme des parts', () =>
    check({ id: 'D22', title: 'Somme des parts = 1', input, expected: { n: 1, g: 1 }, obtained: { n: comp.reduce((s, c) => s + (c.shareN?.value ?? 0), 0), g: comp.reduce((s, c) => s + (c.shareG?.value ?? 0), 0) }, compare: close }));
});

describe('Classes de diamètre', () => {
  const scheme = { code: 'SYNTH', classes: [{ code: 'c0_20', minCm: 0, maxCm: 20 }, { code: 'c20_40', minCm: 20, maxCm: 40 }, { code: 'c40p', minCm: 40, maxCm: null }] };
  const trees = [tree(OAK, 20), tree(BEECH, 30), tree(OAK, 40)];
  const r = runFull({ ...P_FULL, dbhClasses: scheme }, 0.5, trees);
  it('D23 répartition par classe (borne inférieure incluse)', () =>
    check({
      id: 'D23',
      title: 'Classes [0;20[, [20;40[, [40;∞[ : N = 0, 4, 2 tiges/ha',
      input: { classes: scheme.classes, arbres: describeTrees(trees), surfaceHa: 0.5 },
      expected: { c0_20: 0, c20_40: 4, c40p: 2, unclassified: 0 },
      obtained:
        r.status === 'computed' && r.dbhClasses.status === 'computed'
          ? { ...Object.fromEntries(r.dbhClasses.value.rows.map((x) => [x.classCode, x.nHa.value])), unclassified: r.dbhClasses.value.unclassified.nHa.value }
          : r.status,
      compare: close,
    }));
  it('D24 pas de schéma de classes', () => {
    const r2 = runFull(P_FULL, 1, [tree(OAK, 30)]);
    check({ id: 'D24', title: 'Aucun schéma dans le protocole : classes non calculables', input: { dbhClasses: null }, expected: 'NO_DBH_CLASS_SCHEME', obtained: r2.status === 'computed' && r2.dbhClasses.status === 'not_computable' ? r2.dbhClasses.reason : r2.status });
  });
  it('D25 arbres hors classes signalés', () => {
    const s2 = { code: 'S2', classes: [{ code: 'c25p', minCm: 25, maxCm: null }] };
    const r3 = runFull({ ...P_FULL, dbhClasses: s2 }, 1, [tree(OAK, 20), tree(OAK, 30)]);
    check({
      id: 'D25',
      title: 'Arbre de 20 cm hors du schéma [25;∞[ : avertissement + non classé = 1 tige/ha',
      input: { classes: s2.classes, arbres: ['20 cm', '30 cm'] },
      expected: { warning: 'TREES_OUTSIDE_DBH_CLASSES', unclassified: 1 },
      obtained: r3.status === 'computed' && r3.dbhClasses.status === 'computed' ? { warning: r3.dbhClasses.issues[0]?.code, unclassified: r3.dbhClasses.value.unclassified.nHa.value } : r3.status,
    });
  });
});

describe('Cas limites', () => {
  it('D26 aucun arbre', () => {
    const r = runPlots(P_FIXED_500, [plot('A', []), plot('B', [])]);
    check({
      id: 'D26',
      title: 'Placettes vides : N = 0, G = 0, Dm et Dg non calculables, composition vide, volume 0',
      input: { placettes: 2, arbres: 0 },
      expected: { n: 0, g: 0, dm: 'NOT_COMPUTABLE:NO_TREES', dg: 'NOT_COMPUTABLE:NO_TREES', composition: [], v: 0 },
      obtained: { n: metric(r, 'n_ha'), g: metric(r, 'g_ha'), dm: metric(r, 'dm'), dg: metric(r, 'dg'), composition: r.status === 'computed' && r.composition.status === 'computed' ? r.composition.value : null, v: metric(r, 'v_ha') },
    });
  });
  it('D27 arbre unique', () => {
    const trees = [tree(OAK, 35)];
    const r = runFull(P_FULL, 1, trees);
    check({
      id: 'D27',
      title: 'Un arbre de 35 cm sur 1 ha : N = 1, G = π·0,35²/4, Dm = Dg = 35',
      input: describeTrees(trees),
      expected: { n: 1, g: (Math.PI * 0.35 * 0.35) / 4, dm: 35, dg: 35 },
      obtained: { n: metric(r, 'n_ha'), g: metric(r, 'g_ha'), dm: metric(r, 'dm'), dg: metric(r, 'dg') },
      compare: close,
    });
  });
  it('D28 identité Dg = √(40 000·G / (π·N))', () => {
    const r = runPlots(P_FIXED_500, [plot('A', [tree(OAK, 12.5), tree(BEECH, 47.3), tree(OAK, 33.1)]), plot('B', [tree(OAK, 21.9)])]);
    const n = metric(r, 'n_ha') as number;
    const g = metric(r, 'g_ha') as number;
    check({ id: 'D28', title: 'Cohérence interne Dg / G / N', input: { arbres: [12.5, 47.3, 33.1, 21.9] }, expected: Math.sqrt((40000 * g) / (Math.PI * n)), obtained: metric(r, 'dg'), compare: { kind: 'close', relTol: 1e-12 } });
  });
});
