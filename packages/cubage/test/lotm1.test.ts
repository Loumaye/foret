/**
 * 5D-D2c lot M1 — tests LM1-* : fiche de martelage avec l'échelle de qualité DÉCLARÉE par le gestionnaire (décision de
 * François du 2026-12-08). Arbres, volumes et échelles FICTIFS écrits pour le test.
 */
import { describe, it, check } from '@foret/testing';
import { buildMarkingSheet, NOT_GRADED, type MarkedTree, type MarkingRequest, type QualityScale } from '@foret/cubage';

const SCALE: QualityScale = { name: 'Échelle FICTIVE A-B-BC-C (test)', grades: [{ code: 'A', label: 'tranchage (test)' }, { code: 'B', label: 'menuiserie (test)' }, { code: 'BC', label: 'intermédiaire (test)' }, { code: 'C', label: 'charpente (test)' }] };
const D = [{ min: 17.5, max: 32.5 }, { min: 32.5, max: 47.5 }];
const LOW = 'LOWER_INCLUDED_UPPER_EXCLUDED' as const;
const V = (v: number) => ({ status: 'COMPUTED' as const, volumeM3: v });
const T = (ref: string, species: string | null, dCm: number | null, quality: string | null, volume?: MarkedTree['volume'], hM?: number | null): MarkedTree =>
  ({ ref, species, dCm, quality, ...(volume === undefined ? {} : { volume }), ...(hM === undefined ? {} : { hM }) });
const REQ = (trees: MarkedTree[], over: Partial<MarkingRequest> = {}): MarkingRequest => ({ trees, scale: SCALE, dClasses: D, bounds: LOW, volumeMethodText: 'Méthode FICTIVE (test)', ...over });
const cell = (r: ReturnType<typeof buildMarkingSheet>, s: string | null, d: number | null, q: string | null) => {
  if (!r.ok) return 'REFUS';
  const c = r.cells.find((x) => x.species === s && (d === null ? x.d === null : x.d?.min === d) && x.quality === q);
  if (c === undefined) return 'ABSENTE';
  const v = c.volume;
  return `${c.count}:${v.status}${v.status === 'NON_EVALUABLE' ? `:${v.reason}` : `:${Math.round(v.value * 1e9) / 1e9}`}${v.status === 'PARTIAL' ? `:${v.notComputed}` : ''}`;
};
const TREES = [T('1', 'CHS', 30, 'A', V(1.2)), T('2', 'CHS', 31, 'A', V(1.3)), T('3', 'CHS', 40, 'BC', V(2.0)), T('4', 'HET', 20, 'C', V(0.4)), T('5', 'HET', 35, null, V(1.1))];

describe('5D-D2c lot M1 — fiche de martelage', () => {
  it('LM1-01 effectifs et volumes par essence × classe × qualité, dans l’ordre déclaré', () => {
    const r = buildMarkingSheet(REQ(TREES));
    check({ id: 'LM1-01', title: 'CHS [17,5 ; 32,5[ A : 2 arbres, 2,5 m³ ; CHS BC : 1 ; HET non notée : 1 ; total 5 arbres, 6,0 m³ complet ; 32,5 cm dans [32,5 ; 47,5[ (borne basse incluse)', input: TREES,
      expected: { a: '2:COMPLETE:2.5', bc: '1:COMPLETE:2', ng: '1:COMPLETE:1.1', chs: '3:COMPLETE:4.5', qA: '2:COMPLETE:2.5', total: '5:COMPLETE:6', order: ['A', 'BC', 'toutes'], bound: '1:COMPLETE:1' },
      obtained: { a: cell(r, 'CHS', 17.5, 'A'), bc: cell(r, 'CHS', 32.5, 'BC'), ng: cell(r, 'HET', 32.5, NOT_GRADED), chs: cell(r, 'CHS', null, null), qA: cell(r, null, null, 'A'), total: cell(r, null, null, null),
        order: r.ok ? r.cells.filter((c) => c.species === 'CHS' && c.d === null).map((c) => c.quality ?? 'toutes') : [],
        bound: cell(buildMarkingSheet(REQ([T('b', 'CHS', 32.5, 'A', V(1))])), 'CHS', 32.5, 'A') } });
  });
  it('LM1-02 la qualité n’est jamais interprétée', () => {
    const other: QualityScale = { name: 'Échelle FICTIVE 1-2-3 (test)', grades: [{ code: '3', label: 'trois' }, { code: '1', label: 'un' }, { code: '2', label: 'deux' }] };
    const t = [T('1', 'CHS', 30, '1', V(1)), T('2', 'CHS', 30, '3', V(1))];
    const a = buildMarkingSheet(REQ(t, { scale: other }));
    const b = buildMarkingSheet(REQ(t.map((x) => ({ ...x, quality: null }))));
    check({ id: 'LM1-02', title: 'Autre échelle (1, 2, 3 dans l’ordre 3-1-2) : ordre du gestionnaire respecté ; volumes identiques avec ou sans note', input: t,
      expected: { order: ['3', '1'], same: true },
      obtained: { order: a.ok ? a.cells.filter((c) => c.species === 'CHS' && c.d === null && c.quality !== null).map((c) => c.quality) : [], same: cell(a, null, null, null) === cell(b, null, null, null) } });
  });
  it('LM1-03 note hors échelle : écartée, jamais rapprochée', () => {
    const r = buildMarkingSheet(REQ([...TREES, T('6', 'CHS', 30, 'a', V(1)), T('7', 'CHS', 30, 'D', V(1)), T('8', null, 30, 'A', V(1)), T('9', 'CHS', 60, 'A', V(1)), T('1', 'CHS', 30, 'A', V(9)), T('10', 'CHS', 30, 'A', V(1), -2)]));
    check({ id: 'LM1-03', title: '« a » (minuscule), « D » (absent de l’échelle), essence absente, hors classes, double, hauteur négative : écartés avec motif ; totaux inchangés', input: '6 → 10',
      expected: { excluded: '6:QUALITY_NOT_IN_DECLARED_SCALE:a,7:QUALITY_NOT_IN_DECLARED_SCALE:D,8:SPECIES_MISSING,9:OUTSIDE_DECLARED_CLASSES,1:TREE_DUPLICATE,10:HEIGHT_INVALID', total: '5:COMPLETE:6' },
      obtained: { excluded: r.ok ? r.excluded.map((e) => `${e.ref}:${e.reason}`).join(',') : 'REFUS', total: cell(r, null, null, null) } });
  });
  it('LM1-04 volume inconnu jamais compté comme 0', () => {
    const t = [T('1', 'CHS', 30, 'A', V(1.2)), T('2', 'CHS', 31, 'A', { status: 'NON_EVALUABLE', reason: 'HEIGHT_REQUIRED_NOT_MEASURED' }), T('3', 'HET', 20, 'C')];
    const r = buildMarkingSheet(REQ(t));
    const none = buildMarkingSheet(REQ(t.map((x) => ({ ref: x.ref, species: x.species, dCm: x.dCm, quality: x.quality })), { volumeMethodText: null }));
    check({ id: 'LM1-04', title: 'Case avec un arbre non cubé : PARTIEL (1,2 m³, 1 non cubé) ; aucun cubage : NON ÉVALUABLE, jamais 0', input: t,
      expected: { a: '2:PARTIAL:1.2:1', het: '1:NON_EVALUABLE:VOLUME_NOT_COMPUTED', total: '3:PARTIAL:1.2:2', none: '3:NON_EVALUABLE:VOLUME_NOT_COMPUTED', zero: false },
      obtained: { a: cell(r, 'CHS', 17.5, 'A'), het: cell(r, 'HET', 17.5, 'C'), total: cell(r, null, null, null), none: cell(none, null, null, null),
        zero: none.ok && /;0,000;/.test(none.files['martelage.csv']!) } });
  });
  it('LM1-05 échelle et classes fautives : refus', () => {
    const bad = (s: QualityScale) => { const r = buildMarkingSheet(REQ(TREES, { scale: s })); return r.ok ? [] : r.issues; };
    check({ id: 'LM1-05', title: 'Échelle vide, code en double, code vide, code réservé, classes qui se chevauchent, convention absente : refus motivé', input: 'échelles et classes fautives',
      expected: { empty: ['QUALITY_SCALE_EMPTY'], dup: ['QUALITY_CODE_DUPLICATE:A'], blank: ['QUALITY_CODE_INVALID: A'], reserved: [`QUALITY_CODE_RESERVED:${NOT_GRADED}`], overlap: true, bounds: true },
      obtained: {
        empty: bad({ name: 'x', grades: [] }), dup: bad({ name: 'x', grades: [{ code: 'A', label: '' }, { code: 'A', label: '' }] }),
        blank: bad({ name: 'x', grades: [{ code: ' A', label: '' }] }), reserved: bad({ name: 'x', grades: [{ code: NOT_GRADED, label: '' }] }),
        overlap: (() => { const r = buildMarkingSheet(REQ(TREES, { dClasses: [{ min: 17.5, max: 35 }, { min: 32.5, max: 47.5 }] })); return !r.ok && r.issues.some((i) => i.startsWith('CLASSES_OVERLAP')); })(),
        bounds: (() => { const r = buildMarkingSheet(REQ(TREES, { bounds: '' as never })); return !r.ok && r.issues.includes('BOUNDS_CONVENTION_UNDECLARED'); })(),
      } });
  });
  it('LM1-06 fichiers Excel en français ; jamais « volume commercial »', () => {
    const r = buildMarkingSheet(REQ([...TREES, T('=x', 'CHS', 30, 'D', V(1))]));
    const f = r.ok ? r.files : {};
    const s = f['martelage.csv'] ?? '';
    const a = f['martelage-arbres.csv'] ?? '';
    check({ id: 'LM1-06', title: 'BOM, « ; », virgule, 3 décimales ; libellés de l’échelle ; arbre écarté listé, formule neutralisée ; aucun « commercial »', input: 'fichiers produits',
      expected: { bom: true, line: true, label: true, excluded: true, formula: true, commercial: false, readme: true },
      obtained: {
        bom: s.startsWith('﻿'), line: s.includes('\r\nCHS;17,5-32,5;A;tranchage (test);2;2,500;CALCULÉ;\r\n'), label: s.includes(';BC;intermédiaire (test);'),
        excluded: a.includes(";ÉCARTÉ;QUALITY_NOT_IN_DECLARED_SCALE:D"), formula: a.includes("\r\n'=x;"),
        commercial: Object.values(f).some((x) => /commercial/i.test(x)), readme: (f['lisez-moi.txt'] ?? '').includes('  3. BC : intermédiaire (test)'),
      } });
  });
});
