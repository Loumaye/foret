/**
 * 5D-D2c.1 — tests du moteur pur de l'inventaire au compas. Données SYNTHÉTIQUES : classes C10…C25, seuil, surfaces et
 * diamètres sont des valeurs de test calculables à la main, jamais des références forestières.
 */
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { describe, it, check, EST_MEAN_PER_PLOT, P_FIXED_500, TEST_SPECIES } from '@foret/testing';
import { computeInventoryUnit } from '@foret/dendro';
import type { DbhClassScheme, EstimatorStructure } from '@foret/inventory-protocol';
import {
  computeCaliperInventory, findRow, plainDecimal, type CaliperInventoryInput, type FixedAreaPlot, type CaliperMetric, type CaliperResult, type CaliperTree, type GroupKey,
} from '@foret/caliper-inventory';

const OAK = 'quercus_petraea';
const BEECH = 'fagus_sylvatica';
const SCHEME: DbhClassScheme = {
  code: 'SYNTH_CLASSES',
  classes: [
    { code: 'C10', minCm: 7.5, maxCm: 12.5 },
    { code: 'C15', minCm: 12.5, maxCm: 17.5 },
    { code: 'C20', minCm: 17.5, maxCm: 22.5 },
    { code: 'C25', minCm: 22.5, maxCm: null },
  ],
};
const RATIO: EstimatorStructure = {
  kind: 'area_weighted', weighting: 'plot_area', emptyPlots: 'include_as_zero', nEstimator: 'ratio_estimator', gEstimator: 'ratio_estimator',
  distributionEstimator: 'ratio_estimator', standardError: 'srs_between_plots', finitePopulationCorrection: { applied: false }, stratification: { kind: 'none' },
};
const MEAN: EstimatorStructure = { ...EST_MEAN_PER_PLOT };

const tr = (id: string, sp: string | null, d: number | null, extra: Partial<CaliperTree> = {}): CaliperTree => ({
  id, plotId: null, speciesCode: sp, diameter: d === null ? { kind: 'NONE' } : { kind: 'MEASURED', valueCm: d }, measurementHeight: { status: 'NOMINAL' }, totalHeightM: null, ...extra,
});
const cls = (id: string, sp: string, code: string, extra: Partial<CaliperTree> = {}): CaliperTree => tr(id, sp, null, { diameter: { kind: 'CLASS_READING', classCode: code }, ...extra });

const BASE: CaliperInventoryInput = {
  inventoryRef: { campaign: 'CAMP-SYNTH', stand: 'UG-SYNTH', protocol: 'PROTO-SYNTH@1' },
  speciesCatalog: [...TEST_SPECIES],
  design: { kind: 'full_census', inventoriedAreaHa: 0.5, areaBasis: 'HORIZONTAL' },
  threshold: { status: 'DECLARED', valueCm: 7.5, operator: 'GTE', sourceRef: 'PROTO-SYNTH@1' },
  nominalMeasurementHeightM: 1.3,
  classScheme: SCHEME,
  representativeConvention: null,
  trees: [tr('t1', OAK, 20), tr('t2', OAK, 30), tr('t3', BEECH, 10)],
};
const run = (o: Partial<CaliperInventoryInput> = {}) => computeCaliperInventory({ ...BASE, ...o });

/** Valeur d'une ligne : nombre, ou « NE:motif », ou « ABSENT ». */
function val(r: CaliperResult, metric: CaliperMetric, group: GroupKey = { kind: 'total' }): number | string {
  if (r.status !== 'COMPUTED') return `INVALID:${r.issues.map((i) => i.code).join(',')}`;
  const row = findRow(r.rows, metric, group);
  if (row === undefined) return 'ABSENT';
  return row.value.status === 'COMPUTED' ? row.value.value : `NE:${row.value.reason}`;
}
const g = (d: number) => (Math.PI * (d / 100) ** 2) / 4;
const sp = (key: string): GroupKey => ({ kind: 'species', key });
const cl = (code: string): GroupKey => ({ kind: 'class', code });
const codes = (r: CaliperResult) => r.issues.map((i) => i.code);

describe('5D-D2c.1 — inventaire au compas : périmètre et hectare (inventaire en plein)', () => {
  it('CAL-01 totaux et valeurs à l’hectare', () => {
    const r = run();
    const gt = g(20) + g(30) + g(10);
    check({
      id: 'CAL-01', title: 'Plein 0,5 ha : N = 3, G = π/4·0,14 m², N/ha = 6, G/ha = 2G, Dg/ha = √(10000·0,28/6)', input: BASE.trees,
      expected: { n: 3, g: gt, nha: 6, gha: 2 * gt, dgha: Math.sqrt((10000 * 0.28) / 6), dm: 20, dg: Math.sqrt(1400 / 3), min: 10, max: 30 },
      obtained: { n: val(r, 'n'), g: val(r, 'g'), nha: val(r, 'n_ha'), gha: val(r, 'g_ha'), dgha: val(r, 'dg_ha'), dm: val(r, 'sample_dm'), dg: val(r, 'sample_dg'), min: val(r, 'sample_dbh_min'), max: val(r, 'sample_dbh_max') },
      compare: { kind: 'close', relTol: 1e-12 },
    });
  });
  it('CAL-02 effectifs par essence et par classe', () => {
    const r = run();
    check({
      id: 'CAL-02', title: 'Chêne 2, hêtre 1 ; classes C10 1, C15 0, C20 1, C25 1 (bornes inf. incluses, sup. exclues)', input: BASE.trees,
      expected: { oak: 2, beech: 1, C10: 1, C15: 0, C20: 1, C25: 1, oakC25: 1, oakC10: 'ABSENT', gC15: 0 },
      obtained: { oak: val(r, 'n', sp(OAK)), beech: val(r, 'n', sp(BEECH)), C10: val(r, 'n', cl('C10')), C15: val(r, 'n', cl('C15')), C20: val(r, 'n', cl('C20')), C25: val(r, 'n', cl('C25')), oakC25: val(r, 'n', { kind: 'species_class', key: OAK, code: 'C25' }), oakC10: val(r, 'n', { kind: 'species_class', key: OAK, code: 'C10' }), gC15: val(r, 'g', cl('C15')) },
    });
  });
  it('CAL-03 bornes de classe', () => {
    const r = run({ trees: [tr('a', OAK, 12.5), tr('b', OAK, 12.4999), tr('c', OAK, 7.5)] });
    check({ id: 'CAL-03', title: '12,5 → C15 ; 12,4999 → C10 ; 7,5 → C10', input: [12.5, 12.4999, 7.5], expected: { C10: 2, C15: 1 }, obtained: { C10: val(r, 'n', cl('C10')), C15: val(r, 'n', cl('C15')) } });
  });
  it('CAL-04 surface inventoriée absente', () => {
    const r = run({ design: { kind: 'full_census', inventoriedAreaHa: null, areaBasis: 'HORIZONTAL' } });
    check({ id: 'CAL-04', title: 'Sans surface : totaux calculés, valeurs à l’hectare NON_EVALUABLE', input: { inventoriedAreaHa: null }, expected: { n: 3, nha: 'NE:INVENTORIED_AREA_MISSING', gha: 'NE:INVENTORIED_AREA_MISSING' }, obtained: { n: val(r, 'n'), nha: val(r, 'n_ha'), gha: val(r, 'g_ha') } });
  });
  it('CAL-05 surface non horizontale', () => {
    const r = run({ design: { kind: 'full_census', inventoriedAreaHa: 0.5, areaBasis: 'ALONG_SLOPE_UNCORRECTED' } });
    check({ id: 'CAL-05', title: 'Surface le long de la pente : aucune extrapolation (correction de pente = D2b.3)', input: { areaBasis: 'ALONG_SLOPE_UNCORRECTED' }, expected: 'NE:AREA_NOT_HORIZONTAL', obtained: val(r, 'n_ha') });
  });
  it('CAL-06 seuil de précomptage absent', () => {
    const r = run({ threshold: { status: 'UNDECLARED' } });
    check({ id: 'CAL-06', title: 'Seuil non déclaré : totaux des arbres relevés, aucune extrapolation, avertissement', input: { threshold: 'UNDECLARED' }, expected: { n: 3, nha: 'NE:THRESHOLD_UNDECLARED', warn: true }, obtained: { n: val(r, 'n'), nha: val(r, 'n_ha'), warn: codes(r).includes('THRESHOLD_UNDECLARED') } });
  });
  it('CAL-07 arbre sous le seuil', () => {
    const r = run({ trees: [...BASE.trees, tr('t4', OAK, 7.4)] });
    check({ id: 'CAL-07', title: 'Arbre de 7,4 cm (seuil ≥ 7,5) : relevé et conservé, hors population', input: { t4: 7.4 }, expected: { recorded: 4, n: 3, nha: 6, warn: true }, obtained: { recorded: val(r, 'recorded_count'), n: val(r, 'n'), nha: val(r, 'n_ha'), warn: codes(r).includes('TREES_BELOW_THRESHOLD') } });
  });
  it('CAL-08 opérateur strict', () => {
    const r = run({ threshold: { status: 'DECLARED', valueCm: 10, operator: 'GT', sourceRef: 'P' } });
    check({ id: 'CAL-08', title: 'Seuil > 10 : l’arbre de 10 cm est hors population', input: { operator: 'GT', valueCm: 10 }, expected: 2, obtained: val(r, 'n') });
  });
});

describe('5D-D2c.1 — diamètre mesuré ≠ classe', () => {
  it('CAL-10 lecture de classe sans convention', () => {
    const r = run({ trees: [tr('t1', OAK, 20), cls('t5', OAK, 'C15')] });
    check({
      id: 'CAL-10', title: 'Classe lue C15 : comptée (classe et population), jamais une mesure : G NON_EVALUABLE', input: { t5: 'CLASS_READING C15' },
      expected: { n: 2, c15: 1, g: 'NE:BASAL_AREA_NOT_AVAILABLE', gc20: g(20), dm: 'NE:REAL_DIAMETER_NOT_AVAILABLE', gha: 'NE:BASAL_AREA_NOT_AVAILABLE', nha: 4, reason: 'CLASS_READING_NOT_A_MEASURE' },
      obtained: { n: val(r, 'n'), c15: val(r, 'n', cl('C15')), g: val(r, 'g'), gc20: val(r, 'g', cl('C20')), dm: val(r, 'sample_dm'), gha: val(r, 'g_ha'), nha: val(r, 'n_ha'), reason: r.status === 'COMPUTED' ? (r.trees.find((t) => t.id === 't5')?.dbh as { reason?: string }).reason : null },
      compare: { kind: 'close', relTol: 1e-12 },
    });
  });
  it('CAL-11 convention de diamètre représentatif ACTIVE', () => {
    const conv = { ref: 'CONV-SYNTH@1', status: 'ACTIVE' as const, schemeCode: 'SYNTH_CLASSES', representativeCm: { C10: 10, C15: 15, C20: 20, C25: 25 } };
    const r = run({ trees: [tr('t1', OAK, 20), cls('t5', OAK, 'C15')], representativeConvention: conv });
    const row = r.status === 'COMPUTED' ? findRow(r.rows, 'g', { kind: 'total' }) : undefined;
    check({
      id: 'CAL-11', title: 'Convention explicite : G = g(20) + g(15), marqué approximation et méthode tracée ; Dm d’échantillon toujours refusé', input: conv,
      expected: { g: g(20) + g(15), approx: true, method: 'tree_basal_area_sum_with_class_representative', dm: 'NE:REAL_DIAMETER_NOT_AVAILABLE', warn: true },
      obtained: { g: val(r, 'g'), approx: row?.value.status === 'COMPUTED' ? row.value.approximation : null, method: row?.value.status === 'COMPUTED' ? row.value.method : null, dm: val(r, 'sample_dm'), warn: codes(r).includes('CLASS_REPRESENTATIVE_DIAMETER_USED') },
      compare: { kind: 'close', relTol: 1e-12 },
    });
  });
  it('CAL-12 convention non ACTIVE', () => {
    const conv = { ref: 'CONV-SYNTH@1', status: 'DRAFT' as const, schemeCode: 'SYNTH_CLASSES', representativeCm: { C15: 15 } };
    const r = run({ trees: [cls('t5', OAK, 'C15')], representativeConvention: conv });
    check({ id: 'CAL-12', title: 'Convention DRAFT : aucun diamètre représentatif', input: conv, expected: 'REPRESENTATIVE_CONVENTION_NOT_ACTIVE', obtained: r.status === 'COMPUTED' ? (r.trees[0]?.dbh as { reason?: string }).reason : r.status });
  });
  it('CAL-13 classe à cheval sur le seuil', () => {
    const scheme: DbhClassScheme = { code: 'S2', classes: [{ code: 'A', minCm: 5, maxCm: 10 }, { code: 'B', minCm: 10, maxCm: null }, { code: 'Z', minCm: 0, maxCm: 5 }] };
    const th = { status: 'DECLARED' as const, valueCm: 7.5, operator: 'GTE' as const, sourceRef: 'P' };
    const straddle = run({ classScheme: scheme, threshold: th, trees: [cls('a', OAK, 'A'), cls('b', OAK, 'B')] });
    const clear = run({ classScheme: scheme, threshold: th, trees: [cls('b', OAK, 'B'), cls('z', OAK, 'Z')] });
    check({
      id: 'CAL-13', title: 'Classe [5;10) contre seuil 7,5 : non tranchable → population NON_EVALUABLE ; [10;∞) dedans, [0;5) dehors', input: { scheme, th },
      expected: { recorded: 2, n: 'NE:POPULATION_MEMBERSHIP_UNRESOLVED', nha: 'NE:POPULATION_MEMBERSHIP_UNRESOLVED', clearN: 1, clearNha: 2 },
      obtained: { recorded: val(straddle, 'recorded_count'), n: val(straddle, 'n'), nha: val(straddle, 'n_ha'), clearN: val(clear, 'n'), clearNha: val(clear, 'n_ha') },
    });
  });
  it('CAL-14 diamètre converti depuis la circonférence', () => {
    const t = tr('c1', OAK, null, { diameter: { kind: 'CONVERTED_FROM_CIRCUMFERENCE', valueCm: 20, circumferenceCm: 62.83, conversionRef: 'D2B1-RUN:synth' } });
    const r = run({ trees: [t] });
    const n = r.status === 'COMPUTED' ? r.trees[0] : undefined;
    const bad = run({ trees: [{ ...t, diameter: { kind: 'CONVERTED_FROM_CIRCUMFERENCE', valueCm: 20, circumferenceCm: 62.83, conversionRef: ' ' } }] });
    check({
      id: 'CAL-14', title: 'Diamètre issu d’un calcul D2b.1 : utilisé, origine et référence tracées ; sans référence : refusé', input: t,
      expected: { g: g(20), origin: 'CONVERTED_FROM_CIRCUMFERENCE', ref: 'D2B1-RUN:synth', bad: 'INVALID:CONVERSION_REF_MISSING' },
      obtained: { g: val(r, 'g'), origin: n?.dbh.status === 'AVAILABLE' ? n.dbh.origin : null, ref: n?.dbh.status === 'AVAILABLE' ? n.dbh.ref : null, bad: val(bad, 'n') },
      compare: { kind: 'close', relTol: 1e-12 },
    });
  });
});

describe('5D-D2c.1 — hauteur de mesure', () => {
  const reason = (r: CaliperResult) => (r.status === 'COMPUTED' ? (r.trees[0]?.dbh as { reason?: string; status: string }) : null);
  it('CAL-20 hauteur réelle différente', () => {
    const r = run({ trees: [tr('h', OAK, 20, { measurementHeight: { status: 'ACTUAL', valueM: 1.5 } })] });
    check({ id: 'CAL-20', title: 'Mesuré à 1,50 m, nominal 1,30 m : diamètre inutilisable, G NON_EVALUABLE, population non tranchée', input: { valueM: 1.5 }, expected: { reason: 'MEASUREMENT_HEIGHT_MISMATCH', g: 'NE:POPULATION_MEMBERSHIP_UNRESOLVED', recorded: 1 }, obtained: { reason: reason(r)?.reason, g: val(r, 'g'), recorded: val(r, 'recorded_count') } });
  });
  it('CAL-21 hauteur réelle égale', () => {
    const r = run({ trees: [tr('h', OAK, 20, { measurementHeight: { status: 'ACTUAL', valueM: 1.3 } })] });
    check({ id: 'CAL-21', title: 'Hauteur réelle = hauteur nominale : diamètre utilisable', input: { valueM: 1.3 }, expected: g(20), obtained: val(r, 'g'), compare: { kind: 'close', relTol: 1e-12 } });
  });
  it('CAL-22 hauteur inconnue', () => {
    const r = run({ trees: [tr('h', OAK, 20, { measurementHeight: { status: 'UNKNOWN' } })] });
    check({ id: 'CAL-22', title: 'Hauteur de mesure inconnue : jamais supposée nominale', input: 'UNKNOWN', expected: 'MEASUREMENT_HEIGHT_UNKNOWN', obtained: reason(r)?.reason });
  });
  it('CAL-23 hauteur nominale non déclarée', () => {
    const r = run({ nominalMeasurementHeightM: null });
    check({ id: 'CAL-23', title: 'Hauteur nominale non déclarée : aucun diamètre utilisable, aucune hauteur supposée', input: { nominalMeasurementHeightM: null }, expected: { reason: 'REFERENCE_HEIGHT_UNDECLARED', recorded: 3 }, obtained: { reason: reason(r)?.reason, recorded: val(r, 'recorded_count') } });
  });
});

describe('5D-D2c.1 — essences', () => {
  it('CAL-30 essence absente ou inconnue', () => {
    const r = run({ trees: [tr('a', OAK, 20), tr('b', null, 20), tr('c', 'essence_x', 20)] });
    check({
      id: 'CAL-30', title: 'Essence absente ou hors référentiel : comptée à part, jamais rattachée, avertissement, aucun blocage', input: ['quercus_petraea', null, 'essence_x'],
      expected: { n: 3, oak: 1, missing: 1, unknown: 1, warn: ['SPECIES_MISSING', 'SPECIES_UNKNOWN'] },
      obtained: { n: val(r, 'n'), oak: val(r, 'n', sp(OAK)), missing: val(r, 'n', sp('__SPECIES_MISSING__')), unknown: val(r, 'n', sp('__SPECIES_UNKNOWN__:essence_x')), warn: codes(r).filter((c) => c.startsWith('SPECIES_')) },
    });
  });
});

describe('5D-D2c.1 — placettes de surface fixe', () => {
  const plots: FixedAreaPlot[] = [
    { id: 'P1', areaHa: 0.1, areaBasis: 'HORIZONTAL' },
    { id: 'P2', areaHa: 0.1, areaBasis: 'HORIZONTAL' },
    { id: 'P3', areaHa: 0.05, areaBasis: 'HORIZONTAL' },
  ];
  const trees = [tr('p1a', OAK, 20, { plotId: 'P1' }), tr('p1b', OAK, 30, { plotId: 'P1' }), tr('p2a', BEECH, 10, { plotId: 'P2' })];
  const fixed = (estimator: { ref: string; structure: EstimatorStructure } | null, ps = plots) =>
    run({ design: { kind: 'fixed_area_plot', plots: ps, estimator }, trees });
  it('CAL-40 estimateur par le rapport', () => {
    const r = fixed({ ref: 'EST-RATIO@1', structure: RATIO });
    const y = [2, 1, 0];
    const a = [0.1, 0.1, 0.05];
    const R = 3 / 0.25;
    const se = Math.sqrt(y.reduce((s, yi, i) => s + (yi - R * a[i]!) ** 2, 0) / (2 * 3 * (0.25 / 3) ** 2));
    const row = r.status === 'COMPUTED' ? findRow(r.rows, 'n_ha', { kind: 'total' }) : undefined;
    check({
      id: 'CAL-40', title: 'Rapport Σy/Σa : N/ha = 3/0,25 = 12 ; G/ha = π/4·0,14/0,25 ; placette vide P3 comptée à zéro ; e.-t. de 4C', input: { plots, trees },
      expected: { nha: 12, gha: (g(20) + g(30) + g(10)) / 0.25, se, beech: 4 },
      obtained: { nha: val(r, 'n_ha'), gha: val(r, 'g_ha'), se: row?.value.status === 'COMPUTED' ? row.value.uncertainty.standardError : null, beech: val(r, 'n_ha', sp(BEECH)) },
      compare: { kind: 'close', relTol: 1e-12 },
    });
  });
  it('CAL-41 moyenne des placettes', () => {
    const r = fixed({ ref: 'EST-MPP@1', structure: MEAN });
    check({ id: 'CAL-41', title: 'Moyenne des densités : (20 + 10 + 0)/3 = 10 tiges/ha', input: { plots, trees }, expected: 10, obtained: val(r, 'n_ha'), compare: { kind: 'close', relTol: 1e-12 } });
  });
  it('CAL-42 cohérence avec @foret/dendro', () => {
    const ps = [{ id: 'A', areaHa: 0.05, areaBasis: 'HORIZONTAL' as const }, { id: 'B', areaHa: 0.05, areaBasis: 'HORIZONTAL' as const }];
    const ts = [tr('a1', OAK, 20, { plotId: 'A' }), tr('a2', BEECH, 35, { plotId: 'A' }), tr('b1', OAK, 12, { plotId: 'B' })];
    const r = run({ design: { kind: 'fixed_area_plot', plots: ps, estimator: { ref: 'EST_SYNTH_MPP@1', structure: MEAN } }, trees: ts });
    const d = computeInventoryUnit({
      inventoryUnitId: 'X', protocol: P_FIXED_500, speciesCatalog: TEST_SPECIES,
      plots: [{ id: 'A', trees: [{ id: 'a1', speciesCode: OAK, dbhCm: 20 }, { id: 'a2', speciesCode: BEECH, dbhCm: 35 }] }, { id: 'B', trees: [{ id: 'b1', speciesCode: OAK, dbhCm: 12 }] }],
    });
    const dv = (k: 'n_ha' | 'g_ha') => (d.status === 'computed' && d.metrics[k].status === 'computed' ? d.metrics[k].value.value : null);
    check({ id: 'CAL-42', title: 'Mêmes arbres, placettes de 500 m², moyenne par placette : N/ha et G/ha identiques à dendro (aucun calcul divergent)', input: ts, expected: { nha: dv('n_ha'), gha: dv('g_ha') }, obtained: { nha: val(r, 'n_ha'), gha: val(r, 'g_ha') }, compare: { kind: 'close', relTol: 1e-12 } });
  });
  it('CAL-43 prérequis de l’extrapolation', () => {
    const noArea = fixed({ ref: 'E', structure: RATIO }, [plots[0]!, { ...plots[1]!, areaHa: null }, plots[2]!]);
    const slope = fixed({ ref: 'E', structure: RATIO }, [plots[0]!, plots[1]!, { ...plots[2]!, areaBasis: 'UNKNOWN' }]);
    const noEst = fixed(null);
    const badEst = fixed({ ref: 'E', structure: { ...MEAN, weighting: 'plot_area' } });
    const excl = fixed({ ref: 'E', structure: { ...MEAN, emptyPlots: 'exclude' } });
    check({
      id: 'CAL-43', title: 'Surface de placette absente, non horizontale, estimateur absent, incohérent ou non implémenté : NON_EVALUABLE ; totaux conservés', input: 'variantes',
      expected: { noArea: 'NE:PLOT_AREA_MISSING', slope: 'NE:AREA_NOT_HORIZONTAL', noEst: 'NE:ESTIMATOR_MISSING', badEst: 'NE:ESTIMATOR_OPTION_INCONSISTENT', excl: 'NE:ESTIMATOR_OPTION_NOT_IMPLEMENTED', n: 3 },
      obtained: { noArea: val(noArea, 'n_ha'), slope: val(slope, 'n_ha'), noEst: val(noEst, 'n_ha'), badEst: val(badEst, 'n_ha'), excl: val(excl, 'n_ha'), n: val(noArea, 'n') },
    });
  });
  it('CAL-44 incertitude', () => {
    const full = run();
    const row = full.status === 'COMPUTED' ? findRow(full.rows, 'n_ha', { kind: 'total' }) : undefined;
    check({ id: 'CAL-44', title: 'Inventaire en plein : pas d’erreur d’échantillonnage (not_applicable)', input: 'plein', expected: 'not_applicable', obtained: row?.value.status === 'COMPUTED' ? row.value.uncertainty.status : null });
  });
});

describe('5D-D2c.1 — contrôles, reproductibilité, pureté', () => {
  it('CAL-50 entrées incohérentes', () => {
    const dup = run({ trees: [tr('x', OAK, 20), tr('x', OAK, 25)] });
    const unknownPlot = run({ design: { kind: 'fixed_area_plot', plots: [{ id: 'P1', areaHa: 0.1, areaBasis: 'HORIZONTAL' }], estimator: null }, trees: [tr('x', OAK, 20, { plotId: 'P9' })] });
    const badClass = run({ trees: [cls('x', OAK, 'C99')] });
    const conv = run({ representativeConvention: { ref: 'C', status: 'ACTIVE', schemeCode: 'AUTRE', representativeCm: {} } });
    const other = run({ design: { kind: 'other', description: 'échantillonnage par bandes' } });
    const neg = run({ trees: [tr('x', OAK, -3)] });
    check({
      id: 'CAL-50', title: 'Doublon, placette inconnue, classe hors schéma, convention d’un autre schéma, plan non implémenté, diamètre négatif : refus explicite', input: 'variantes',
      expected: ['INVALID:TREE_ID_DUPLICATE', 'INVALID:TREE_PLOT_UNKNOWN', 'INVALID:CLASS_CODE_UNKNOWN', 'INVALID:CONVENTION_SCHEME_MISMATCH', 'INVALID:SAMPLING_DESIGN_NOT_IMPLEMENTED', 'INVALID:DIAMETER_INVALID'],
      obtained: [dup, unknownPlot, badClass, conv, other, neg].map((r) => val(r, 'n')),
    });
  });
  it('CAL-51 reproductibilité', () => {
    const a = run();
    const b = run({ trees: [...BASE.trees].reverse(), speciesCatalog: [...BASE.speciesCatalog].reverse() });
    const c = run({ trees: [tr('t1', OAK, 20.1), tr('t2', OAK, 30), tr('t3', BEECH, 10)] });
    const h = (r: CaliperResult) => (r.status === 'COMPUTED' ? r.inputsHash : r.status);
    check({
      id: 'CAL-51', title: 'Ordre de saisie indifférent (même empreinte, mêmes résultats) ; diamètre modifié → empreinte différente', input: 'permutation',
      expected: { sameHash: true, sameRows: true, changed: true, hexLen: 64 },
      obtained: { sameHash: h(a) === h(b), sameRows: JSON.stringify(a.status === 'COMPUTED' ? a.rows : null) === JSON.stringify(b.status === 'COMPUTED' ? b.rows : null), changed: h(a) !== h(c), hexLen: h(a).length },
    });
  });
  it('CAL-52 observation brute non modifiée', () => {
    const trees = [tr('t1', OAK, 20), cls('t5', OAK, 'C15')];
    const before = JSON.stringify(trees);
    run({ trees });
    check({ id: 'CAL-52', title: 'Le calcul ne modifie jamais les relevés fournis', input: trees, expected: before, obtained: JSON.stringify(trees) });
  });
  it('CAL-53 aucun paramètre forestier codé', () => {
    const dir = join(import.meta.dirname, '..', 'src');
    const src = readdirSync(dir).map((f) => readFileSync(join(dir, f), 'utf8')).join('\n');
    const found = ['1.3', '1,3', '130', '7.5', '17.5', 'selectTariff', 'volume'].filter((s) => src.includes(s));
    check({ id: 'CAL-53', title: 'Sources : ni hauteur nominale, ni seuil, ni borne de classe, ni cubage codés', input: 'src/*.ts', expected: [], obtained: found });
  });
  it('CAL-54 écriture décimale exacte pour l’empreinte', () => {
    check({ id: 'CAL-54', title: 'Notation exponentielle développée sans perte (aucun flottant dans l’empreinte)', input: [1e-12, 1.5e21, -2.5e-7, 0.1, 5], expected: ['0.000000000001', '1500000000000000000000', '-0.00000025', '0.1', '5'], obtained: [1e-12, 1.5e21, -2.5e-7, 0.1, 5].map(plainDecimal) });
  });
});
