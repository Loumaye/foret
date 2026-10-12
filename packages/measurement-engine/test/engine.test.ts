/**
 * 5D-D2b.1 — tests unitaires du moteur pur de mesure. Données SYNTHÉTIQUES : seuils, bornes et codes de catégorie (K1, K2…)
 * sont des valeurs de test, jamais des références (aucun référentiel réel n'est chargé ni codé).
 */
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { describe, it, check } from '@foret/testing';
import type { CategoryDefinitionInput, MeasurementCalcInput, MeasurementMethodInput, MeasurementResult, ThresholdCandidateInput } from '@foret/inventory-protocol';
import {
  assignCategory, calculationContext, calculationFingerprint, convertCircumference, dec, decToString, divExact, evaluateMeasurement, inputsHash, inputsSnapshot,
  meanOfReadings, MEASUREMENT_ENGINE, mul, cmp, testThreshold,
} from '@foret/measurement-engine';
import { pgJsonbText } from '@foret/pedo-engine';

const UNITS = { mm: '0.001', cm: '0.01', m: '1' };
const method = (kind: MeasurementMethodInput['kind'], extra: Partial<MeasurementMethodInput> = {}): MeasurementMethodInput => ({
  id: '00000000-0000-4000-8000-00000000d2b1', method_code: 'm', method_version: '1', kind, content_status: 'SPECIFICATION_LOADED', lifecycle_status: 'ACTIVE',
  assumptions: ['Hypothèse de test.'], ...extra,
});
const CONV = method('CONVERSION', { method_code: 'circumference_to_diameter_pi', assumptions: ['Section du tronc supposée circulaire (d = c / π).', 'Biais de forme non supprimé.'] });
const MEAN = method('READING_AGGREGATION');
const THR = method('THRESHOLD_TEST');
const CAT = method('CATEGORY_ASSIGNMENT');

type Profile = NonNullable<MeasurementCalcInput['profile']>;
const PROFILE: Profile = {
  id: 'p', status: 'ACTIVE', content_hash: 'h'.repeat(64), origin: 'DOCUMENTED', measured_quantity: 'DIAMETER', nominal_height_status: 'DECLARED',
  nominal_height_value: '130', nominal_height_unit: 'cm', rounding_rule: 'NONE', rounding_resolution_value: null, rounding_resolution_unit: null,
  rounding_tie_rule: null, category_selection: 'SELECTED', category_basis: 'MEASURED_QUANTITY_ONLY',
};
const thr = (value: string, unit: string, operator: ThresholdCandidateInput['operator'], extra: Partial<ThresholdCandidateInput> = {}): ThresholdCandidateInput => ({
  id: `t-${value}-${operator}`, quantity: 'DIAMETER', value, unit, class_label: null, operator, population_scope: 'ALL_STEMS', species_codes: null, compartment_code: null, ...extra,
});
function input(o: {
  q?: MeasurementCalcInput['detail']['measured_quantity']; raw?: string | null; unit?: string | null; dbh?: string | null; mode?: string; height?: MeasurementCalcInput['detail']['height_status'];
  actual?: string | null; profile?: Partial<Profile> | null; readings?: MeasurementCalcInput['readings']; thresholds?: ThresholdCandidateInput[]; inferences?: ThresholdCandidateInput[];
  facts?: MeasurementCalcInput['population_facts']; referential?: MeasurementCalcInput['referential']; conversion?: MeasurementCalcInput['conversion_method'];
} = {}): MeasurementCalcInput {
  return {
    detail: { id: 'd', measured_quantity: o.q ?? 'DIAMETER', raw_value: o.raw ?? null, raw_unit: o.unit ?? null, reading_mode: o.mode ?? 'SINGLE', height_status: o.height ?? 'NOMINAL' },
    tree: { id: 't', dbh_cm: o.dbh ?? null, dbh_measure_height_m: o.actual ?? null },
    profile: o.profile === null ? null : { ...PROFILE, ...(o.profile ?? {}) },
    units: UNITS, readings: o.readings ?? [], thresholds: o.thresholds ?? [], inferences: o.inferences ?? [],
    population_facts: o.facts ?? { species_code: null, stem_state: null, compartment_code: null },
    referential: o.referential === undefined ? null : o.referential, conversion_method: o.conversion === undefined ? { code: 'circumference_to_diameter_pi', version: '1' } : o.conversion,
  };
}
const out = (r: MeasurementResult): string => (r.status === 'COMPUTED' ? `${r.valueNumeric ?? r.valueCode}${r.unitCode === null ? '' : ` ${r.unitCode}`}` : `NE:${r.reasonCode}`);

const defn = (code: string, order: number, lower: string | null, li: CategoryDefinitionInput['lower_inclusivity'], upper: string | null, ui: CategoryDefinitionInput['upper_inclusivity']): CategoryDefinitionInput =>
  ({ code, order, lower, lower_inclusivity: li, upper, upper_inclusivity: ui });
const REF = (defs: CategoryDefinitionInput[], extra: Partial<NonNullable<MeasurementCalcInput['referential']>> = {}): NonNullable<MeasurementCalcInput['referential']> => ({
  id: 'r', status: 'ACTIVE', content_status: 'DEFINITIONS_LOADED', content_hash: 'c'.repeat(64), reference_quantity: 'DIAMETER', reference_unit: 'cm',
  reference_height_status: 'DECLARED', reference_height_value: '1.3', reference_height_unit: 'm', definitions: defs, ...extra,
});
const STD = [defn('K1', 1, '7.5', 'INCLUSIVE', '22.5', 'EXCLUSIVE'), defn('K2', 2, '22.5', 'INCLUSIVE', '42.5', 'EXCLUSIVE'), defn('K3', 3, '42.5', 'INCLUSIVE', null, null)];

describe('5D-D2b.1 — décimaux exacts', () => {
  it('D2B1U-01 aucune erreur binaire, division exacte ou refusée', () => {
    check({ id: 'D2B1U-01a', title: '123 mm et 12,3 cm sont égaux en mètres (alors que 12,3 × 0,01 ≠ 123 × 0,001 en double)', input: ['123 mm', '12.3 cm'], expected: [0, false],
      obtained: [cmp(mul(dec('123'), dec('0.001')), mul(dec('12.3'), dec('0.01'))), 12.3 * 0.01 === 123 * 0.001] });
    check({ id: 'D2B1U-01b', title: 'Écriture canonique ; quotient exact ou null (jamais arrondi)', input: ['7.500', '0.0750', '1/4', '1/3'], expected: ['7.5', '0.075', '0.25', null],
      obtained: [decToString(dec('7.500')), decToString(dec('0.0750')), decToString(divExact(dec('1'), dec('4'))!), divExact(dec('1'), dec('3'))] });
  });
});

describe('5D-D2b.1 — conversion d = c/π (S2, INV-05)', () => {
  it('D2B1U-02 π mathématique, unité conservée, hypothèses de forme portées', () => {
    const r = convertCircumference(input({ q: 'CIRCUMFERENCE', raw: '120', unit: 'cm', profile: { measured_quantity: 'CIRCUMFERENCE' } }), CONV);
    check({ id: 'D2B1U-02a', title: 'c = 120 cm → 120 / Math.PI cm', input: '120 cm', expected: `${String(120 / Math.PI)} cm`, obtained: out(r) });
    check({ id: 'D2B1U-02b', title: 'Contre-épreuve : la valeur n\'est pas c / 3,14', input: '120 cm', expected: true, obtained: r.status === 'COMPUTED' && r.valueNumeric !== String(120 / 3.14) });
    check({ id: 'D2B1U-02c', title: 'Hypothèses de la méthode reprises (section circulaire, biais de forme)', input: CONV.assumptions, expected: CONV.assumptions, obtained: r.assumptions });
    const r2 = convertCircumference(input({ q: 'CIRCUMFERENCE', raw: '1200', unit: 'mm', profile: { measured_quantity: 'CIRCUMFERENCE' } }), CONV);
    check({ id: 'D2B1U-02d', title: 'Même entrée ⇒ même sortie ; unité de la circonférence conservée (mm)', input: '1200 mm',
      expected: [out(r2), `${String(1200 / Math.PI)} mm`], obtained: [out(convertCircumference(input({ q: 'CIRCUMFERENCE', raw: '1200', unit: 'mm', profile: { measured_quantity: 'CIRCUMFERENCE' } }), CONV)), out(r2)] });
  });
  it('D2B1U-03 NON_EVALUABLE de la conversion', () => {
    check({ id: 'D2B1U-03', title: 'NE-04 diamètre ; NE-02 grandeur inconnue ; NE-21 lecture de classe ; NE-19 méthode inactive ; NE-01 profil absent',
      input: ['DIAMETER', 'UNKNOWN', 'CLASS', 'METADATA_ONLY', 'profil null'],
      expected: ['NE:CONVERSION_SOURCE_NOT_CIRCUMFERENCE', 'NE:MEASURED_QUANTITY_UNKNOWN', 'NE:CLASS_READING_NOT_A_MEASURE', 'NE:CONVERSION_METHOD_NOT_ACTIVE', 'NE:MEASUREMENT_PROFILE_MISSING'],
      obtained: [
        out(convertCircumference(input({ q: 'DIAMETER', raw: '30', unit: 'mm' }), CONV)),
        out(convertCircumference(input({ q: 'UNKNOWN', raw: '30', unit: 'cm', profile: { origin: 'HISTORICAL_RECONSTRUCTION' } }), CONV)),
        out(convertCircumference(input({ q: 'CIRCUMFERENCE', raw: '120', unit: 'cm', profile: { rounding_rule: 'CLASS', rounding_resolution_value: '5', rounding_resolution_unit: 'cm' } }), CONV)),
        out(convertCircumference(input({ q: 'CIRCUMFERENCE', raw: '120', unit: 'cm' }), { ...CONV, content_status: 'METADATA_ONLY' })),
        out(convertCircumference(input({ q: 'CIRCUMFERENCE', raw: '120', unit: 'cm', profile: null }), CONV)),
      ] });
  });
});

describe('5D-D2b.1 — moyenne de deux lectures (PC-07)', () => {
  it('D2B1U-04 moyenne exacte, unités alignées exactement, lectures incomplètes', () => {
    const rd = (i: number, v: string, u: string) => ({ index: i, value: v, unit: u });
    check({ id: 'D2B1U-04', title: '(30,1 + 30,4) / 2 = 30,25 cm ; (301 mm + 30,4 cm) / 2 = 302,5 mm ; une seule lecture → NE-20',
      input: ['30.1 cm + 30.4 cm', '301 mm + 30.4 cm', '30.1 cm'],
      expected: ['30.25 cm', '302.5 mm', 'NE:READINGS_INCOMPLETE'],
      obtained: [
        out(meanOfReadings(input({ mode: 'TWO_PERPENDICULAR', readings: [rd(1, '30.1', 'cm'), rd(2, '30.4', 'cm')] }), MEAN)),
        out(meanOfReadings(input({ mode: 'TWO_PERPENDICULAR', readings: [rd(1, '301', 'mm'), rd(2, '30.4', 'cm')] }), MEAN)),
        out(meanOfReadings(input({ mode: 'TWO_PERPENDICULAR', readings: [rd(1, '30.1', 'cm')] }), MEAN)),
      ] });
  });
});

describe('5D-D2b.1 — test de seuil (S4, S5, PC-22, PC-23)', () => {
  it('D2B1U-05 opérateur explicite, jamais par défaut', () => {
    const at = (op: ThresholdCandidateInput['operator'], dbh: string) => out(testThreshold(input({ dbh, thresholds: [thr('7.5', 'cm', op)] }), THR));
    check({ id: 'D2B1U-05', title: 'À l\'égalité : GTE → atteint, GT → sous le seuil, UNKNOWN → NE-07 ; hors égalité, UNKNOWN décide',
      input: ['7.5 GTE', '7.5 GT', '7.5 UNKNOWN', '8 UNKNOWN', '7 UNKNOWN'],
      expected: ['MEETS_THRESHOLD', 'BELOW_THRESHOLD', 'NE:THRESHOLD_OPERATOR_UNKNOWN', 'MEETS_THRESHOLD', 'BELOW_THRESHOLD'],
      obtained: [at('GTE', '7.5'), at('GT', '7.5'), at('UNKNOWN', '7.5'), at('UNKNOWN', '8'), at('UNKNOWN', '7')] });
  });
  it('D2B1U-06 unités équivalentes comparées exactement', () => {
    check({ id: 'D2B1U-06', title: '123 mm (valeur brute) face à un seuil de 12,3 cm : égalité exacte (GTE → atteint, GT → sous le seuil)', input: ['123 mm ≥ 12.3 cm', '123 mm > 12.3 cm'],
      expected: ['MEETS_THRESHOLD', 'BELOW_THRESHOLD'],
      obtained: [out(testThreshold(input({ raw: '123', unit: 'mm', thresholds: [thr('12.3', 'cm', 'GTE')] }), THR)),
                 out(testThreshold(input({ raw: '123', unit: 'mm', thresholds: [thr('12.3', 'cm', 'GT')] }), THR))] });
  });
  it('D2B1U-07 seuil absent, inférence en attente, inférence validée, seuil explicite prioritaire', () => {
    const inf = (status: NonNullable<ThresholdCandidateInput['status']>, value: string) => ({ ...thr(value, 'cm', 'GTE'), id: `i-${value}`, status });
    check({ id: 'D2B1U-07', title: 'NE-05 sans seuil ; NE-06 inférence en attente ; inférence VALIDATED utilisée ; explicite (10) prévaut sur l\'inférence validée (5)',
      input: ['aucun', 'PENDING 5', 'VALIDATED 5 (d = 7)', 'explicite 10 + VALIDATED 5 (d = 7)'],
      expected: ['NE:THRESHOLD_UNDECLARED', 'NE:THRESHOLD_INFERENCE_NOT_VALIDATED', 'MEETS_THRESHOLD', 'BELOW_THRESHOLD'],
      obtained: [
        out(testThreshold(input({ dbh: '7' }), THR)),
        out(testThreshold(input({ dbh: '7', inferences: [inf('INFERRED_PENDING_VALIDATION', '5')] }), THR)),
        out(testThreshold(input({ dbh: '7', inferences: [inf('VALIDATED', '5')] }), THR)),
        out(testThreshold(input({ dbh: '7', thresholds: [thr('10', 'cm', 'GTE')], inferences: [inf('VALIDATED', '5')] }), THR)),
      ] });
  });
  it('D2B1U-08 population déterminable (PC-22)', () => {
    const sp = thr('7.5', 'cm', 'GTE', { population_scope: 'SPECIES_LIST', species_codes: ['QUERCUS_PETRAEA'] });
    const other = thr('7.5', 'cm', 'GTE', { population_scope: 'OTHER' });
    const live = thr('7.5', 'cm', 'GTE', { population_scope: 'LIVE_STEMS' });
    const comp = thr('7.5', 'cm', 'GTE', { population_scope: 'PLOT_COMPARTMENT', compartment_code: 'C1' });
    const facts = (species_code: string | null, stem_state: 'live' | 'dead_standing' | null = null) => ({ species_code, stem_state, compartment_code: null });
    check({ id: 'D2B1U-08', title: 'Essence non confirmée → non résolue ; essence de la liste → seuil appliqué ; essence hors liste → aucun seuil ; OTHER, compartiment non attribué, deux seuils applicables → non résolu ; tige vivante confirmée',
      input: ['liste/inconnue', 'liste/dans', 'liste/hors', 'OTHER', 'compartiment', 'deux ALL_STEMS', 'LIVE/live'],
      expected: ['NE:THRESHOLD_POPULATION_UNRESOLVED', 'MEETS_THRESHOLD', 'NE:THRESHOLD_UNDECLARED', 'NE:THRESHOLD_POPULATION_UNRESOLVED', 'NE:THRESHOLD_POPULATION_UNRESOLVED',
                 'NE:THRESHOLD_POPULATION_UNRESOLVED', 'MEETS_THRESHOLD'],
      obtained: [
        out(testThreshold(input({ dbh: '8', thresholds: [sp] }), THR)),
        out(testThreshold(input({ dbh: '8', thresholds: [sp], facts: facts('QUERCUS_PETRAEA') }), THR)),
        out(testThreshold(input({ dbh: '8', thresholds: [sp], facts: facts('FAGUS_SYLVATICA') }), THR)),
        out(testThreshold(input({ dbh: '8', thresholds: [other], facts: facts('QUERCUS_PETRAEA', 'live') }), THR)),
        out(testThreshold(input({ dbh: '8', thresholds: [comp] }), THR)),
        out(testThreshold(input({ dbh: '8', thresholds: [thr('7.5', 'cm', 'GTE'), { ...thr('10', 'cm', 'GTE'), id: 'x' }] }), THR)),
        out(testThreshold(input({ dbh: '8', thresholds: [live], facts: facts(null, 'live') }), THR)),
      ] });
  });
  it('D2B1U-09 grandeur différente, seuil en libellé de classe', () => {
    check({ id: 'D2B1U-09', title: 'NE-08 seuil en circonférence pour un diamètre ; NE-09 seuil « classe 20 » sans convention',
      input: ['CIRCUMFERENCE vs DIAMETER', 'CLASS_LABEL'], expected: ['NE:THRESHOLD_QUANTITY_MISMATCH', 'NE:THRESHOLD_CLASS_NOT_RESOLVABLE'],
      obtained: [
        out(testThreshold(input({ dbh: '8', thresholds: [thr('25', 'cm', 'GTE', { quantity: 'CIRCUMFERENCE' })] }), THR)),
        out(testThreshold(input({ dbh: '8', thresholds: [{ ...thr('1', 'cm', 'GTE'), quantity: 'CLASS_LABEL', value: null, unit: null, class_label: 'classe 20' }] }), THR)),
      ] });
  });
  it('D2B1U-10 arrondi inconnu (NE-10)', () => {
    const hist = { origin: 'HISTORICAL_RECONSTRUCTION' as const, rounding_rule: 'UNKNOWN' as const };
    check({ id: 'D2B1U-10', title: 'Résolution inconnue → NE-10 ; résolution 1 cm : 12 cm loin du seuil 7,5 → décidé ; 7 cm (seuil dans [6,5 ; 8]) → NE-10',
      input: ['12 cm sans résolution', '12 cm, r = 1 cm', '7 cm, r = 1 cm'], expected: ['NE:ROUNDING_RULE_UNKNOWN', 'MEETS_THRESHOLD', 'NE:ROUNDING_RULE_UNKNOWN'],
      obtained: [
        out(testThreshold(input({ dbh: '12', profile: hist, thresholds: [thr('7.5', 'cm', 'GTE')] }), THR)),
        out(testThreshold(input({ dbh: '12', profile: { ...hist, rounding_resolution_value: '1', rounding_resolution_unit: 'cm' }, thresholds: [thr('7.5', 'cm', 'GTE')] }), THR)),
        out(testThreshold(input({ dbh: '7', profile: { ...hist, rounding_resolution_value: '1', rounding_resolution_unit: 'cm' }, thresholds: [thr('7.5', 'cm', 'GTE')] }), THR)),
      ] });
  });
  it('D2B1U-11 règle de mi-pas (PC-23)', () => {
    const near = (tie: 'UP' | 'DOWN' | 'UNSPECIFIED') => ({ rounding_rule: 'NEAREST' as const, rounding_resolution_value: '1', rounding_resolution_unit: 'cm', rounding_tie_rule: tie });
    const t = (tie: 'UP' | 'DOWN' | 'UNSPECIFIED', dbh: string, op: 'GTE' | 'GT') => out(testThreshold(input({ dbh, profile: near(tie), thresholds: [thr('7.5', 'cm', op)] }), THR));
    check({ id: 'D2B1U-11', title: 'Seuil 7,5 au mi-pas d\'une graduation de 1 cm : UNSPECIFIED décisif → NE ; non décisif → décidé ; UP / DOWN déclarés → décidé',
      input: ['UNSPECIFIED 7 GTE', 'UNSPECIFIED 8 GTE', 'UNSPECIFIED 8 GT', 'UNSPECIFIED 7 GT', 'DOWN 7 GTE', 'UP 8 GT', 'UNSPECIFIED 12 GTE'],
      expected: ['NE:ROUNDING_TIE_RULE_UNSPECIFIED', 'MEETS_THRESHOLD', 'NE:ROUNDING_TIE_RULE_UNSPECIFIED', 'BELOW_THRESHOLD', 'BELOW_THRESHOLD', 'MEETS_THRESHOLD', 'MEETS_THRESHOLD'],
      obtained: [t('UNSPECIFIED', '7', 'GTE'), t('UNSPECIFIED', '8', 'GTE'), t('UNSPECIFIED', '8', 'GT'), t('UNSPECIFIED', '7', 'GT'), t('DOWN', '7', 'GTE'), t('UP', '8', 'GT'), t('UNSPECIFIED', '12', 'GTE')] });
  });
  it('D2B1U-12 lecture de classe, grandeur inconnue', () => {
    check({ id: 'D2B1U-12', title: 'Compas compensé (CLASS) jamais traité comme mesure exacte (INV-30) ; grandeur UNKNOWN → NE-02',
      input: ['CLASS', 'UNKNOWN'], expected: ['NE:CLASS_READING_NOT_A_MEASURE', 'NE:MEASURED_QUANTITY_UNKNOWN'],
      obtained: [
        out(testThreshold(input({ dbh: '20', profile: { rounding_rule: 'CLASS', rounding_resolution_value: '5', rounding_resolution_unit: 'cm' }, thresholds: [thr('7.5', 'cm', 'GTE')] }), THR)),
        out(testThreshold(input({ q: 'UNKNOWN', raw: '20', unit: 'cm', profile: { origin: 'HISTORICAL_RECONSTRUCTION' }, thresholds: [thr('7.5', 'cm', 'GTE')] }), THR)),
      ] });
  });
});

describe('5D-D2b.1 — classement (S7, S8, PC-12, PC-13, PC-21)', () => {
  it('D2B1U-13 inclusivité par borne, jamais imposée', () => {
    const k = (dbh: string, defs = STD) => out(assignCategory(input({ dbh, referential: REF(defs) }), CAT));
    check({ id: 'D2B1U-13', title: 'Bornes partagées [bas ; haut[ déclarées : 22,4 → K1 ; 22,5 → K2 ; 50 → K3 (ouverte) ; 5 → non couvert',
      input: ['22.4', '22.5', '50', '5'], expected: ['K1', 'K2', 'K3', 'NE:CATEGORY_NOT_COVERED'], obtained: [k('22.4'), k('22.5'), k('50'), k('5')] });
    const unknown = [defn('K1', 1, '7.5', 'INCLUSIVE', '22.5', 'UNKNOWN'), defn('K2', 2, '22.5', 'UNKNOWN', null, null)];
    const both = [defn('K1', 1, '7.5', 'INCLUSIVE', '22.5', 'INCLUSIVE'), defn('K2', 2, '22.5', 'INCLUSIVE', null, null)];
    const none = [defn('K1', 1, '7.5', 'INCLUSIVE', '22.5', 'EXCLUSIVE'), defn('K2', 2, '22.5', 'EXCLUSIVE', null, null)];
    const gap = [defn('K1', 1, '7.5', 'INCLUSIVE', '20', 'EXCLUSIVE'), defn('K2', 2, '22.5', 'INCLUSIVE', null, null)];
    check({ id: 'D2B1U-14', title: 'Sur la borne : UNKNOWN → NE-12 ; INCLUSIVE des deux côtés → NE-14 ; EXCLUSIVE des deux côtés → NE-15 ; lacune → NE-15 ; hors borne : UNKNOWN sans effet',
      input: ['22.5 UNKNOWN', '22.5 INCLUSIVE×2', '22.5 EXCLUSIVE×2', '21 lacune', '30 UNKNOWN'],
      expected: ['NE:CLASS_BOUNDARY_RULE_UNKNOWN', 'NE:CATEGORY_BOUNDARY_OVERLAP', 'NE:CATEGORY_NOT_COVERED', 'NE:CATEGORY_NOT_COVERED', 'K2'],
      obtained: [k('22.5', unknown), k('22.5', both), k('22.5', none), k('21', gap), k('30', unknown)] });
  });
  it('D2B1U-15 hauteurs (NE-16, NE-17, NE-18 ; PC-21)', () => {
    const k = (o: Parameters<typeof input>[0], ref = REF(STD)) => out(assignCategory(input({ dbh: '30', referential: ref, ...o }), CAT));
    check({ id: 'D2B1U-15', title: 'Nominale 130 cm = référence 1,3 m → classé ; réelle 1,5 m → NE-17 ; statut UNKNOWN → NE-16 ; référence UNKNOWN → NE-18 ; nominale UNKNOWN → NE-16',
      input: ['NOMINAL 130 cm', 'ACTUAL 1.5 m', 'UNKNOWN', 'ref UNKNOWN', 'profil nominal UNKNOWN'],
      expected: ['K2', 'NE:MEASUREMENT_HEIGHT_MISMATCH', 'NE:MEASUREMENT_HEIGHT_UNKNOWN', 'NE:REFERENCE_HEIGHT_UNKNOWN', 'NE:MEASUREMENT_HEIGHT_UNKNOWN'],
      obtained: [
        k({}), k({ height: 'ACTUAL', actual: '1.5' }), k({ height: 'UNKNOWN' }),
        k({}, REF(STD, { reference_height_status: 'UNKNOWN', reference_height_value: null, reference_height_unit: null })),
        k({ profile: { origin: 'HISTORICAL_RECONSTRUCTION', nominal_height_status: 'UNKNOWN', nominal_height_value: null, nominal_height_unit: null } }),
      ] });
  });
  it('D2B1U-16 grandeur du référentiel (PC-13) et référentiel absent', () => {
    const circ = { q: 'CIRCUMFERENCE' as const, raw: '100', unit: 'cm', profile: { measured_quantity: 'CIRCUMFERENCE' as const } };
    check({ id: 'D2B1U-16', title: 'Circonférence et référentiel en diamètre : MEASURED_QUANTITY_ONLY → NE-13 ; CONVERTED_VALUE_ALLOWED → 100/π ≈ 31,8 → K2 ; conversion inactive → NE-19 ; aucun référentiel → NE-11',
      input: ['MEASURED_QUANTITY_ONLY', 'CONVERTED_VALUE_ALLOWED', 'sans méthode de conversion', 'NONE_DECLARED'],
      expected: ['NE:CATEGORY_QUANTITY_MISMATCH', 'K2', 'NE:CONVERSION_METHOD_NOT_ACTIVE', 'NE:CATEGORY_REFERENTIAL_MISSING'],
      obtained: [
        out(assignCategory(input({ ...circ, referential: REF(STD) }), CAT)),
        out(assignCategory(input({ ...circ, profile: { ...circ.profile, category_basis: 'CONVERTED_VALUE_ALLOWED' }, referential: REF(STD) }), CAT)),
        out(assignCategory(input({ ...circ, profile: { ...circ.profile, category_basis: 'CONVERTED_VALUE_ALLOWED' }, referential: REF(STD), conversion: null }), CAT)),
        out(assignCategory(input({ dbh: '30', profile: { category_selection: 'NONE_DECLARED', category_basis: null } }), CAT)),
      ] });
  });
  it('D2B1U-17 arrondi et classement', () => {
    const near = { rounding_rule: 'NEAREST' as const, rounding_resolution_value: '1', rounding_resolution_unit: 'cm', rounding_tie_rule: 'UNSPECIFIED' as const };
    check({ id: 'D2B1U-17', title: 'Bornes au mi-pas (22,5) : 22 avec UNSPECIFIED → NE (un arbre de 22,5 serait K2) ; 23 → K2 ; lecture de classe → NE-21',
      input: ['22 UNSPECIFIED', '23 UNSPECIFIED', 'CLASS'], expected: ['NE:ROUNDING_TIE_RULE_UNSPECIFIED', 'K2', 'NE:CLASS_READING_NOT_A_MEASURE'],
      obtained: [
        out(assignCategory(input({ dbh: '22', profile: near, referential: REF(STD) }), CAT)),
        out(assignCategory(input({ dbh: '23', profile: near, referential: REF(STD) }), CAT)),
        out(assignCategory(input({ dbh: '25', profile: { rounding_rule: 'CLASS', rounding_resolution_value: '5', rounding_resolution_unit: 'cm' }, referential: REF(STD) }), CAT)),
      ] });
  });
});

describe('5D-D2b.1 — empreintes et pureté', () => {
  it('D2B1U-18 empreinte des entrées et du calcul (vecteurs jsonb de PostgreSQL)', () => {
    const inp = input({ dbh: '30', thresholds: [thr('7.5', 'cm', 'GTE')] });
    const snap = inputsSnapshot('THRESHOLD_STATUS', inp);
    const h = inputsHash(snap);
    const ctx = calculationContext(THR, MEASUREMENT_ENGINE, {});
    check({ id: 'D2B1U-18a', title: 'inputs_hash = sha256(texte jsonb) ; déterministe ; change avec l\'entrée', input: 'snapshot',
      expected: [h, true, 64], obtained: [inputsHash(inputsSnapshot('THRESHOLD_STATUS', input({ dbh: '30', thresholds: [thr('7.5', 'cm', 'GTE')] }))),
        h !== inputsHash(inputsSnapshot('THRESHOLD_STATUS', input({ dbh: '30.1', thresholds: [thr('7.5', 'cm', 'GTE')] }))), h.length] });
    check({ id: 'D2B1U-18b', title: 'Texte jsonb : clés triées par longueur puis octets (vecteur 5D-C2c)', input: { spec: 'x', calculation_kind: 'y' },
      expected: '{"spec": "x", "calculation_kind": "y"}', obtained: pgJsonbText({ spec: 'x', calculation_kind: 'y' }) });
    check({ id: 'D2B1U-18c', title: 'Empreinte du calcul : dépend du moteur et de la méthode', input: 'context',
      expected: true, obtained: calculationFingerprint(h, ctx) !== calculationFingerprint(h, calculationContext({ ...THR, method_version: '2' }, MEASUREMENT_ENGINE, {})) });
  });
  it('D2B1U-19 aucun seuil, aucune borne, aucun π approché ni hauteur supposée dans le code', () => {
    const dir = join(import.meta.dirname, '..', 'src');
    const src = readdirSync(dir).filter((f) => f.endsWith('.ts')).map((f) => readFileSync(join(dir, f), 'utf8').replace(/^\s*(\*|\/\/|\/\*).*$/gm, '')).join('\n');
    check({ id: 'D2B1U-19', title: 'Recherche textuelle dans src/ (hors commentaires) : 3.14, 1.3, 1.30, codes de catégorie usuels, seuils chiffrés', input: 'src/*.ts',
      expected: [false, false, false], obtained: [/3\.14/.test(src), /\b1\.30?\b/.test(src), /\b(PB|BM|GB|TGB)\b/.test(src)] });
  });
  it('D2B1U-20 point d\'entrée unique', () => {
    const inp = input({ q: 'CIRCUMFERENCE', raw: '50', unit: 'cm', profile: { measured_quantity: 'CIRCUMFERENCE' } });
    check({ id: 'D2B1U-20', title: 'evaluateMeasurement délègue à chaque calcul', input: 'DIAMETER_FROM_CIRCUMFERENCE',
      expected: out(convertCircumference(inp, CONV)), obtained: out(evaluateMeasurement('DIAMETER_FROM_CIRCUMFERENCE', inp, CONV)) });
  });
});
