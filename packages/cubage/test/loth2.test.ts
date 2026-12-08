/**
 * 5D-D2c lot H2 — tests LH2-* : aide à construire un barème personnel depuis les arbres mesurés (moyenne par classe, décision
 * de François du 2026-12-08). Mesures FICTIVES écrites pour le test, jamais des données réelles.
 */
import { describe, it, check } from '@foret/testing';
import { buildManagerTariff, buildTariffFromMeasurements, parseTariffCsv, type ManagerTariffMeta, type MeasuredTree } from '@foret/cubage';

const T = (ref: string, dCm: number | null, volumeM3: number | null, hM?: number | null): MeasuredTree => ({ ref, dCm, volumeM3, ...(hM === undefined ? {} : { hM }) });
const D = [{ min: 17.5, max: 22.5 }, { min: 22.5, max: 27.5 }];
const TREES = [T('t1', 18, 0.40), T('t2', 21, 0.50), T('t3', 22.5, 0.70), T('t4', 26, 0.80), T('t5', 25, 0.75)];
const LOW = 'LOWER_INCLUDED_UPPER_EXCLUDED' as const;
const META: ManagerTariffMeta = {
  id: 'h2', code: 'BAREME_MESURES', version: 1, name: 'Barème FICTIF tiré de mesures (test)', origin: 'OWN_MEASUREMENTS', sourceDocument: 'Mesures FICTIVES (test)',
  author: 'gestionnaire-test', speciesScope: ['quercus_petraea'], bounds: LOW,
  volumeDefinition: { kind: 'BOIS_FORT_TIGE', sourceLabel: 'Volume fictif (test)', bark: 'OVER_BARK', topCut: { kind: 'DIAMETER', valueCm: 7 }, unit: 'm3' }, checks: [],
};
const row = (r: ReturnType<typeof buildTariffFromMeasurements>) => r.cells.map((c) => `${c.d.min}-${c.d.max}${c.h === null ? '' : `|${c.h.min}-${c.h.max}`}:${c.count}:${c.mean === null ? 'VIDE' : Math.round(c.mean * 1e9) / 1e9}`).join(',');

describe('5D-D2c lot H2 — barème construit depuis les mesures du gestionnaire', () => {
  it('LH2-01 une entrée : moyenne par classe, effectifs, borne déclarée', () => {
    const r = buildTariffFromMeasurements({ trees: TREES, dClasses: D, bounds: LOW });
    check({ id: 'LH2-01', title: '[17,5 ; 22,5[ : t1, t2 → 0,45 ; [22,5 ; 27,5[ : t3 (borne basse incluse), t4, t5 → 0,75 ; fichier d’import « ; » et virgule', input: TREES,
      expected: { ok: true, cells: '17.5-22.5:2:0.45,22.5-27.5:3:0.75', csv: 'd_min;d_max;volume\r\n17,5;22,5;0,450\r\n22,5;27,5;0,750\r\n' },
      obtained: { ok: r.ok, cells: row(r), csv: r.ok ? r.csv : null } });
  });
  it('LH2-02 classe vide : aucun barème, aucune interpolation', () => {
    const r = buildTariffFromMeasurements({ trees: TREES.slice(0, 2), dClasses: D, bounds: LOW });
    check({ id: 'LH2-02', title: 'Classe [22,5 ; 27,5[ sans arbre : refus motivé, rapport conservé avec la classe vide', input: 't1, t2 seulement',
      expected: { ok: false, issues: ['CLASS_WITHOUT_TREE:D22.5-27.5'], cells: '17.5-22.5:2:0.45,22.5-27.5:0:VIDE', report: true },
      obtained: { ok: r.ok, issues: r.ok ? [] : r.issues, cells: row(r), report: r.reportCsv.includes('22,5;27,5;0;;;;') } });
  });
  it('LH2-03 arbres écartés, jamais corrigés', () => {
    const r = buildTariffFromMeasurements({ trees: [...TREES, T('x1', null, 0.5), T('x2', 20, null), T('x3', 40, 1.2), T('x4', 20, -0.1), T('t1', 19, 0.9)], dClasses: D, bounds: LOW });
    check({ id: 'LH2-03', title: 'Diamètre absent, volume absent ou négatif, hors classes, arbre en double : écartés avec le motif ; moyennes inchangées', input: 'x1 → x4, t1 en double',
      expected: { cells: '17.5-22.5:2:0.45,22.5-27.5:3:0.75', excluded: 'x1:DIAMETER_MISSING_OR_INVALID,x2:VOLUME_MISSING_OR_INVALID,x3:OUTSIDE_DECLARED_CLASSES,x4:VOLUME_MISSING_OR_INVALID,t1:TREE_DUPLICATE' },
      obtained: { cells: row(r), excluded: r.excluded.map((e) => `${e.ref}:${e.reason}`).join(',') } });
  });
  it('LH2-04 deux entrées : hauteur exigée, grille complète', () => {
    const H = [{ min: 5, max: 10 }, { min: 10, max: 15 }];
    const trees = [T('a', 20, 0.3, 8), T('b', 20, 0.4, 12), T('c', 25, 0.5, 9), T('d', 25, 0.7, 14), T('e', 21, 0.5, 12), T('f', 25, 0.6, null)];
    const r = buildTariffFromMeasurements({ trees, dClasses: D, hClasses: H, bounds: LOW });
    check({ id: 'LH2-04', title: 'Moyennes par case diamètre × hauteur ; arbre sans hauteur écarté', input: trees,
      expected: { cells: '17.5-22.5|5-10:1:0.3,17.5-22.5|10-15:2:0.45,22.5-27.5|5-10:1:0.5,22.5-27.5|10-15:1:0.7', excluded: 'f:HEIGHT_MISSING_OR_INVALID', head: 'd_min;d_max;h_min;h_max;volume' },
      obtained: { cells: row(r), excluded: r.excluded.map((e) => `${e.ref}:${e.reason}`).join(','), head: r.ok ? r.csv.split('\r\n')[0] : null } });
  });
  it('LH2-05 classes déclarées : convention, chevauchement, trou', () => {
    const iss = (x: ReturnType<typeof buildTariffFromMeasurements>) => (x.ok ? [] : x.issues.filter((i) => !i.startsWith('CLASS_WITHOUT_TREE')));
    check({ id: 'LH2-05', title: 'Convention de bornes non déclarée, classes qui se chevauchent ou laissent un trou, aucune classe : refus', input: 'classes fautives',
      expected: { conv: ['BOUNDS_CONVENTION_UNDECLARED'], over: ['CLASSES_OVERLAP:D17.5-22.5/20-25'], gap: ['CLASSES_GAP:D22.5-25'], none: ['D_CLASSES_EMPTY'] },
      obtained: {
        conv: iss(buildTariffFromMeasurements({ trees: TREES, dClasses: D, bounds: 'X' as never })),
        over: iss(buildTariffFromMeasurements({ trees: TREES, dClasses: [{ min: 17.5, max: 22.5 }, { min: 20, max: 25 }], bounds: LOW })),
        gap: iss(buildTariffFromMeasurements({ trees: TREES, dClasses: [{ min: 17.5, max: 22.5 }, { min: 25, max: 30 }], bounds: LOW })),
        none: iss(buildTariffFromMeasurements({ trees: TREES, dClasses: [], bounds: LOW })),
      } });
  });
  it('LH2-06 le fichier produit est accepté tel quel par l’import du lot H (BROUILLON, données propres)', () => {
    const r = buildTariffFromMeasurements({ trees: TREES, dClasses: D, bounds: LOW });
    const m = r.ok ? buildManagerTariff(parseTariffCsv(r.csv), META) : null;
    check({ id: 'LH2-06', title: 'Barème lu par parseTariffCsv et construit : tarif local, BROUILLON, données propres', input: 'fichier LH2-01',
      expected: 'LOCAL_TARIFF|DRAFT|OWN_DATA|0.45,0.75', obtained: m?.ok ? `${m.method.family}|${m.method.lifecycle}|${m.method.rights.status}|${Object.values(m.method.content.kind === 'TABLE' ? m.method.content.cells : {}).join(',')}` : 'REFUS' });
  });
});
