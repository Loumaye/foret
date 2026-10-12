/**
 * Étape 5D-D2b.1 — moteur PUR des calculs de mesure : conversion d = c/π, moyenne de deux lectures, test de seuil,
 * classement dans un référentiel de catégories. Chaque résultat est COMPUTED ou NON_EVALUABLE avec un motif (§ 11.3) ;
 * aucune valeur n'est inventée, aucune donnée n'est corrigée, aucune catégorie ni aucun seuil n'est codé ici.
 *
 * Sémantique (documentée dans docs/step-5/5D_D2B1_IMPLEMENTATION.md) :
 *   - la valeur comparée est la valeur RELEVÉE (brute, ou moyenne exacte de deux lectures), en décimal exact ;
 *   - arrondi UNKNOWN : NON_EVALUABLE (ROUNDING_RULE_UNKNOWN) si la résolution est inconnue ou si un seuil / une borne se
 *     trouve dans [v − r/2 ; v + r] (lecture arrondie ou tronquée : on ne sait pas de quel côté était l'arbre) ;
 *   - arrondi NEAREST avec règle de mi-pas UNSPECIFIED (PC-23) : NON_EVALUABLE (ROUNDING_TIE_RULE_UNSPECIFIED) si un seuil
 *     ou une borne est exactement à un demi-pas de la lecture ET qu'un arbre situé exactement sur ce seuil serait classé
 *     autrement que la lecture (le mi-pas est alors décisif) ;
 *   - arrondi CLASS : jamais traité comme une mesure exacte (INV-30) → CLASS_READING_NOT_A_MEASURE ;
 *   - π est le π mathématique (Math.PI, double IEEE-754) ; jamais 3,14 (S2, INV-05).
 */
import type {
  CategoryDefinitionInput, MeasurementCalcInput, MeasurementCalculationKind, MeasurementMethodInput, MeasurementReasonCode, MeasurementResult,
  ThresholdCandidateInput,
} from '@foret/inventory-protocol';
import { add, cmp, dec, decToNumber, decToString, divExact, half, mul, sub, type Dec } from './decimal.ts';

export const MEASUREMENT_ENGINE = { name: '@foret/measurement-engine', version: '5d-d2b1.1' } as const;

/** Versions de méthode chargées par 0034 (une par nature de calcul). */
export const MEASUREMENT_METHODS: Readonly<Record<MeasurementCalculationKind, { readonly code: string; readonly version: string; readonly kind: MeasurementMethodInput['kind'] }>> = {
  DIAMETER_FROM_CIRCUMFERENCE: { code: 'circumference_to_diameter_pi', version: '1', kind: 'CONVERSION' },
  READING_MEAN: { code: 'reading_arithmetic_mean', version: '1', kind: 'READING_AGGREGATION' },
  THRESHOLD_STATUS: { code: 'threshold_test', version: '1', kind: 'THRESHOLD_TEST' },
  SIZE_CATEGORY: { code: 'size_category_assignment', version: '1', kind: 'CATEGORY_ASSIGNMENT' },
};

type Intermediates = Record<string, string | null>;

function nonEvaluable(reasonCode: MeasurementReasonCode, missingCriteria: readonly string[], intermediates: Intermediates = {}): MeasurementResult {
  return { status: 'NON_EVALUABLE', reasonCode, missingCriteria, intermediates, assumptions: [] };
}
function isResult(x: unknown): x is MeasurementResult {
  return typeof x === 'object' && x !== null && 'status' in x;
}

export function methodExecutable(m: MeasurementMethodInput): boolean {
  return m.lifecycle_status === 'ACTIVE' && m.content_status === 'SPECIFICATION_LOADED';
}

function factor(input: MeasurementCalcInput, unit: string | null): Dec | null {
  if (unit === null) return null;
  const f = input.units[unit];
  return f === undefined ? null : dec(f);
}

// Valeur relevée -----------------------------------------------------------------------------------------------------------
interface Recorded {
  readonly value: Dec;
  readonly unit: string;
  readonly canonical: Dec;
  readonly source: 'raw_value' | 'dbh_cm' | 'reading_mean';
}

/** Moyenne exacte de deux lectures perpendiculaires, dans l'unité de la première. */
function readingMean(input: MeasurementCalcInput): { value: Dec; unit: string } | MeasurementResult {
  const rs = [...(input.readings ?? [])].sort((a, b) => a.index - b.index);
  if (input.detail.reading_mode !== 'TWO_PERPENDICULAR' || rs.length !== 2) {
    return nonEvaluable('READINGS_INCOMPLETE', ['two_perpendicular_readings'], { readings: String(rs.length) });
  }
  const [r1, r2] = rs as [(typeof rs)[number], (typeof rs)[number]];
  const f1 = factor(input, r1.unit);
  const f2 = factor(input, r2.unit);
  if (f1 === null || f2 === null) return nonEvaluable('UNIT_UNKNOWN', ['reading_unit']);
  const ratio = divExact(f2, f1);
  if (ratio === null) return nonEvaluable('UNIT_UNKNOWN', ['exact_unit_alignment']);
  return { value: half(add(dec(r1.value), mul(dec(r2.value), ratio))), unit: r1.unit };
}

function recordedValue(input: MeasurementCalcInput): Recorded | MeasurementResult {
  const d = input.detail;
  let value: Dec;
  let unit: string;
  let source: Recorded['source'];
  if (d.reading_mode === 'TWO_PERPENDICULAR') {
    const m = readingMean(input);
    if (isResult(m)) return m;
    ({ value, unit } = m);
    source = 'reading_mean';
  } else if (d.raw_value !== null) {
    if (d.raw_unit === null) return nonEvaluable('UNIT_UNKNOWN', ['raw_unit']);
    value = dec(d.raw_value);
    unit = d.raw_unit;
    source = 'raw_value';
  } else if (d.measured_quantity === 'DIAMETER' && input.tree.dbh_cm !== null) {
    value = dec(input.tree.dbh_cm);
    unit = 'cm';
    source = 'dbh_cm';
  } else {
    return nonEvaluable('UNIT_UNKNOWN', ['raw_value']);
  }
  const f = factor(input, unit);
  if (f === null) return nonEvaluable('UNIT_UNKNOWN', [`unit:${unit}`]);
  return { value, unit, canonical: mul(value, f), source };
}

// Critères (seuils, bornes) dans l'espace de la grandeur mesurée ----------------------------------------------------------
/** Critère exact (même grandeur) ou approché (borne transposée par π : seulement si CONVERTED_VALUE_ALLOWED). */
interface Crit {
  readonly exact: Dec | null;
  readonly approx: number;
}
function exactCrit(d: Dec): Crit {
  return { exact: d, approx: decToNumber(d) };
}
function sign(x: number): number {
  return x < 0 ? -1 : x > 0 ? 1 : 0;
}
/** Signe de (a − b). */
function cmpCrit(a: Crit, b: Crit): number {
  if (a.exact !== null && b.exact !== null) return cmp(a.exact, b.exact);
  return sign(a.approx - b.approx);
}

type Membership = { readonly kind: 'ONE'; readonly code: string } | { readonly kind: 'UNKNOWN_AT_BOUND' } | { readonly kind: 'OVERLAP' } | { readonly kind: 'NONE' };

interface MappedDefinition {
  readonly def: CategoryDefinitionInput;
  readonly lower: Crit | null;
  readonly upper: Crit | null;
}

function membership(x: Crit, defs: readonly MappedDefinition[]): Membership {
  const inside: string[] = [];
  let unknownAt = false;
  for (const m of defs) {
    const side = (b: Crit | null, incl: string | null, lower: boolean): 'yes' | 'no' | 'unknown' => {
      if (b === null) return 'yes';
      const s = cmpCrit(x, b);
      if (s === 0) return incl === 'INCLUSIVE' ? 'yes' : incl === 'EXCLUSIVE' ? 'no' : 'unknown';
      return (lower ? s > 0 : s < 0) ? 'yes' : 'no';
    };
    const lo = side(m.lower, m.def.lower_inclusivity, true);
    const up = side(m.upper, m.def.upper_inclusivity, false);
    if (lo === 'no' || up === 'no') continue;
    if (lo === 'unknown' || up === 'unknown') unknownAt = true;
    else inside.push(m.def.code);
  }
  if (unknownAt) return { kind: 'UNKNOWN_AT_BOUND' };
  if (inside.length === 1) return { kind: 'ONE', code: inside[0]! };
  return inside.length > 1 ? { kind: 'OVERLAP' } : { kind: 'NONE' };
}
function sameMembership(a: Membership, b: Membership): boolean {
  return a.kind === 'ONE' && b.kind === 'ONE' && a.code === b.code;
}

// Arrondi -----------------------------------------------------------------------------------------------------------------
interface Resolution {
  readonly canonical: Dec | null;
}
function resolution(input: MeasurementCalcInput): Resolution | MeasurementResult {
  const p = input.profile!;
  if (p.rounding_resolution_value === null) return { canonical: null };
  const f = factor(input, p.rounding_resolution_unit);
  if (f === null) return nonEvaluable('UNIT_UNKNOWN', ['rounding_resolution_unit']);
  return { canonical: mul(dec(p.rounding_resolution_value), f) };
}

/**
 * Contrôles d'arrondi communs au seuil et au classement. `classify(c)` donne le classement d'une valeur exactement égale
 * au critère c ; `classifyValue` celui de la lecture. Renvoie un résultat NON_EVALUABLE ou null.
 */
function roundingCheck<T>(input: MeasurementCalcInput, v: Dec, criteria: readonly Crit[], classify: (c: Crit) => T,
                          valueClass: T, same: (a: T, b: T) => boolean): MeasurementResult | null {
  const p = input.profile!;
  const rule = p.rounding_rule;
  if (rule === 'CLASS') return nonEvaluable('CLASS_READING_NOT_A_MEASURE', ['continuous_measurement']);
  if (rule !== 'UNKNOWN' && !(rule === 'NEAREST' && p.rounding_tie_rule === 'UNSPECIFIED')) return null;
  const res = resolution(input);
  if (isResult(res)) return res;
  if (rule === 'UNKNOWN') {
    if (res.canonical === null) return nonEvaluable('ROUNDING_RULE_UNKNOWN', ['rounding_rule', 'rounding_resolution']);
    const lo = exactCrit(sub(v, half(res.canonical)));
    const hi = exactCrit(add(v, res.canonical));
    for (const c of criteria) if (cmpCrit(c, lo) >= 0 && cmpCrit(c, hi) <= 0) return nonEvaluable('ROUNDING_RULE_UNKNOWN', ['rounding_rule']);
    return null;
  }
  // NEAREST + UNSPECIFIED : mi-pas décisif ?
  const r2 = half(res.canonical!);
  for (const c of criteria) {
    const atMidStep = cmpCrit(c, exactCrit(sub(v, r2))) === 0 || cmpCrit(c, exactCrit(add(v, r2))) === 0;
    if (atMidStep && !same(classify(c), valueClass)) return nonEvaluable('ROUNDING_TIE_RULE_UNSPECIFIED', ['rounding_tie_rule']);
  }
  return null;
}

// 1. Conversion d = c/π ---------------------------------------------------------------------------------------------------
export function convertCircumference(input: MeasurementCalcInput, method: MeasurementMethodInput): MeasurementResult {
  if (input.profile === null) return nonEvaluable('MEASUREMENT_PROFILE_MISSING', ['measurement_profile']);
  if (!methodExecutable(method)) return nonEvaluable('CONVERSION_METHOD_NOT_ACTIVE', [`${method.method_code}@${method.method_version}`]);
  const d = input.detail;
  if (d.measured_quantity === 'UNKNOWN') return nonEvaluable('MEASURED_QUANTITY_UNKNOWN', ['measured_quantity']);
  if (d.measured_quantity !== 'CIRCUMFERENCE') return nonEvaluable('CONVERSION_SOURCE_NOT_CIRCUMFERENCE', ['circumference_reading']);
  if (input.profile.rounding_rule === 'CLASS') return nonEvaluable('CLASS_READING_NOT_A_MEASURE', ['continuous_measurement']);
  if (d.raw_value === null || d.raw_unit === null) return nonEvaluable('UNIT_UNKNOWN', ['raw_value', 'raw_unit']);
  const c = Number(d.raw_value);
  const diameter = c / Math.PI;   // π mathématique : même double que pi() de PostgreSQL
  return {
    status: 'COMPUTED', valueNumeric: String(diameter), unitCode: d.raw_unit, valueCode: null,
    intermediates: { circumference: d.raw_value, unit: d.raw_unit, pi: String(Math.PI), formula: 'd = c / pi' },
    assumptions: [...method.assumptions],
  };
}

// 2. Moyenne de deux lectures ---------------------------------------------------------------------------------------------
export function meanOfReadings(input: MeasurementCalcInput, method: MeasurementMethodInput): MeasurementResult {
  if (input.profile === null) return nonEvaluable('MEASUREMENT_PROFILE_MISSING', ['measurement_profile']);
  if (!methodExecutable(method)) return nonEvaluable('CONVERSION_METHOD_NOT_ACTIVE', [`${method.method_code}@${method.method_version}`]);
  if (input.profile.rounding_rule === 'CLASS') return nonEvaluable('CLASS_READING_NOT_A_MEASURE', ['continuous_measurement']);
  const m = readingMean(input);
  if (isResult(m)) return m;
  return {
    status: 'COMPUTED', valueNumeric: decToString(m.value), unitCode: m.unit, valueCode: null,
    intermediates: { readings: (input.readings ?? []).map((r) => `${r.value} ${r.unit}`).join(' ; '), formula: '(r1 + r2) / 2' },
    assumptions: [...method.assumptions],
  };
}

// 3. Test de seuil --------------------------------------------------------------------------------------------------------
type Match = 'YES' | 'NO' | 'UNRESOLVED';
/** PC-22 : population déterminable seulement par des faits confirmés (essence, état de la tige, compartiment). */
export function populationMatch(t: ThresholdCandidateInput, facts: MeasurementCalcInput['population_facts']): Match {
  switch (t.population_scope) {
    case 'ALL_STEMS':
      return 'YES';
    case 'LIVE_STEMS':
    case 'DEAD_STANDING_STEMS': {
      const s = facts?.stem_state ?? null;
      if (s === null) return 'UNRESOLVED';
      return (t.population_scope === 'LIVE_STEMS') === (s === 'live') ? 'YES' : 'NO';
    }
    case 'SPECIES_LIST': {
      const sp = facts?.species_code ?? null;
      if (sp === null || t.species_codes === null) return 'UNRESOLVED';
      return t.species_codes.includes(sp) ? 'YES' : 'NO';
    }
    case 'PLOT_COMPARTMENT': {
      const c = facts?.compartment_code ?? null;
      if (c === null || t.compartment_code === null) return 'UNRESOLVED';
      return c === t.compartment_code ? 'YES' : 'NO';
    }
    default:
      return 'UNRESOLVED';   // OTHER : jamais de résultat de seuil valide
  }
}

function selectThreshold(input: MeasurementCalcInput): { t: ThresholdCandidateInput; origin: 'EXPLICIT' | 'VALIDATED_INFERENCE' } | MeasurementResult {
  const explicit = input.thresholds ?? [];
  const facts = input.population_facts;
  const pick = (cands: readonly ThresholdCandidateInput[], origin: 'EXPLICIT' | 'VALIDATED_INFERENCE') => {
    const m = cands.map((c) => ({ c, m: populationMatch(c, facts) }));
    const unresolved = m.filter((x) => x.m === 'UNRESOLVED');
    const yes = m.filter((x) => x.m === 'YES');
    if (unresolved.length > 0) return nonEvaluable('THRESHOLD_POPULATION_UNRESOLVED', [...new Set(unresolved.map((x) => `population:${x.c.population_scope}`))].sort());
    if (yes.length > 1) return nonEvaluable('THRESHOLD_POPULATION_UNRESOLVED', ['single_applicable_threshold']);
    if (yes.length === 0) return nonEvaluable('THRESHOLD_UNDECLARED', ['threshold_for_population']);
    return { t: yes[0]!.c, origin };
  };
  // INV-10 : le seuil explicite prévaut toujours sur une inférence, même validée.
  if (explicit.length > 0) return pick(explicit, 'EXPLICIT');
  const inferences = input.inferences ?? [];
  const validated = inferences.filter((i) => i.status === 'VALIDATED');
  if (validated.length > 0) return pick(validated, 'VALIDATED_INFERENCE');
  if (inferences.some((i) => i.status === 'INFERRED_PENDING_VALIDATION')) return nonEvaluable('THRESHOLD_INFERENCE_NOT_VALIDATED', ['human_validation']);
  return nonEvaluable('THRESHOLD_UNDECLARED', ['explicit_threshold']);
}

export function testThreshold(input: MeasurementCalcInput, method: MeasurementMethodInput): MeasurementResult {
  if (input.profile === null) return nonEvaluable('MEASUREMENT_PROFILE_MISSING', ['measurement_profile']);
  if (!methodExecutable(method)) return nonEvaluable('CONVERSION_METHOD_NOT_ACTIVE', [`${method.method_code}@${method.method_version}`]);
  const d = input.detail;
  if (d.measured_quantity === 'UNKNOWN') return nonEvaluable('MEASURED_QUANTITY_UNKNOWN', ['measured_quantity']);
  if (input.profile.rounding_rule === 'CLASS') return nonEvaluable('CLASS_READING_NOT_A_MEASURE', ['continuous_measurement']);
  const sel = selectThreshold(input);
  if (isResult(sel)) return sel;
  const t = sel.t;
  if (t.quantity === 'CLASS_LABEL') return nonEvaluable('THRESHOLD_CLASS_NOT_RESOLVABLE', ['validated_class_convention'], { threshold_id: t.id });
  if (t.quantity !== d.measured_quantity) return nonEvaluable('THRESHOLD_QUANTITY_MISMATCH', [`threshold_quantity:${t.quantity}`], { threshold_id: t.id });
  const ft = factor(input, t.unit);
  if (ft === null || t.value === null) return nonEvaluable('UNIT_UNKNOWN', ['threshold_unit']);
  const rec = recordedValue(input);
  if (isResult(rec)) return rec;
  const tc = exactCrit(mul(dec(t.value), ft));
  const v = exactCrit(rec.canonical);
  const decide = (s: number): 'MEETS_THRESHOLD' | 'BELOW_THRESHOLD' | 'UNDETERMINED' =>
    t.operator === 'GTE' ? (s >= 0 ? 'MEETS_THRESHOLD' : 'BELOW_THRESHOLD')
      : t.operator === 'GT' ? (s > 0 ? 'MEETS_THRESHOLD' : 'BELOW_THRESHOLD')
        : s === 0 ? 'UNDETERMINED' : s > 0 ? 'MEETS_THRESHOLD' : 'BELOW_THRESHOLD';
  const valueDecision = decide(cmpCrit(v, tc));
  const r = roundingCheck(input, rec.canonical, [tc], (c) => decide(cmpCrit(c, tc)), valueDecision, (a, b) => a === b && a !== 'UNDETERMINED');
  const inter: Intermediates = {
    threshold_id: t.id, threshold_origin: sel.origin, threshold: `${t.value} ${t.unit}`, operator: t.operator,
    compared_value: `${decToString(rec.value)} ${rec.unit}`, compared_value_source: rec.source,
  };
  if (r !== null) return { ...r, intermediates: inter };
  if (valueDecision === 'UNDETERMINED') return nonEvaluable('THRESHOLD_OPERATOR_UNKNOWN', ['threshold_operator'], inter);
  return { status: 'COMPUTED', valueNumeric: null, unitCode: null, valueCode: valueDecision, intermediates: inter, assumptions: [...method.assumptions] };
}

// 4. Classement dans un référentiel de catégories -------------------------------------------------------------------------
export function assignCategory(input: MeasurementCalcInput, method: MeasurementMethodInput): MeasurementResult {
  const p = input.profile;
  if (p === null) return nonEvaluable('MEASUREMENT_PROFILE_MISSING', ['measurement_profile']);
  if (!methodExecutable(method)) return nonEvaluable('CONVERSION_METHOD_NOT_ACTIVE', [`${method.method_code}@${method.method_version}`]);
  const ref = input.referential ?? null;
  if (p.category_selection !== 'SELECTED' || ref === null || ref.status !== 'ACTIVE' || ref.content_status !== 'DEFINITIONS_LOADED' || ref.definitions.length === 0) {
    return nonEvaluable('CATEGORY_REFERENTIAL_MISSING', ['active_category_referential']);
  }
  const d = input.detail;
  if (d.measured_quantity === 'UNKNOWN') return nonEvaluable('MEASURED_QUANTITY_UNKNOWN', ['measured_quantity']);
  // PC-13 : grandeur du référentiel ≠ grandeur mesurée → seulement si la valeur convertie est admise (et la conversion active).
  let piFactor = 1;
  if (ref.reference_quantity !== d.measured_quantity) {
    if (p.category_basis !== 'CONVERTED_VALUE_ALLOWED') return nonEvaluable('CATEGORY_QUANTITY_MISMATCH', [`reference_quantity:${ref.reference_quantity}`]);
    if ((input.conversion_method ?? null) === null) return nonEvaluable('CONVERSION_METHOD_NOT_ACTIVE', ['circumference_to_diameter_pi']);
    piFactor = ref.reference_quantity === 'DIAMETER' ? Math.PI : 1 / Math.PI;   // borne en diamètre → circonférence (× π), et inversement
  }
  if (p.rounding_rule === 'CLASS') return nonEvaluable('CLASS_READING_NOT_A_MEASURE', ['continuous_measurement']);
  // Hauteurs (PC-21 : hauteur de référence inconnue → NON_EVALUABLE).
  if (ref.reference_height_status === 'UNKNOWN') return nonEvaluable('REFERENCE_HEIGHT_UNKNOWN', ['reference_height']);
  let effective: Dec | null = null;
  if (d.height_status === 'ACTUAL' && input.tree.dbh_measure_height_m !== null) {
    const fm = factor(input, 'm');
    effective = fm === null ? null : mul(dec(input.tree.dbh_measure_height_m), fm);
  } else if (d.height_status === 'NOMINAL' && p.nominal_height_status === 'DECLARED' && p.nominal_height_value !== null) {
    const fh = factor(input, p.nominal_height_unit);
    effective = fh === null ? null : mul(dec(p.nominal_height_value), fh);
  }
  if (effective === null) return nonEvaluable('MEASUREMENT_HEIGHT_UNKNOWN', ['measurement_height']);
  const fr = factor(input, ref.reference_height_unit);
  if (fr === null || ref.reference_height_value === null) return nonEvaluable('UNIT_UNKNOWN', ['reference_height_unit']);
  if (cmp(effective, mul(dec(ref.reference_height_value), fr)) !== 0) {
    return nonEvaluable('MEASUREMENT_HEIGHT_MISMATCH', ['reference_height'], { effective_height_m: decToString(effective), reference_height: `${ref.reference_height_value} ${ref.reference_height_unit}` });
  }
  const fu = factor(input, ref.reference_unit);
  if (fu === null) return nonEvaluable('UNIT_UNKNOWN', ['reference_unit']);
  const rec = recordedValue(input);
  if (isResult(rec)) return rec;
  const crit = (b: string | null): Crit | null => {
    if (b === null) return null;
    const c = mul(dec(b), fu);
    return piFactor === 1 ? exactCrit(c) : { exact: null, approx: decToNumber(c) * piFactor };
  };
  const defs: MappedDefinition[] = [...ref.definitions].sort((a, b) => a.order - b.order).map((def) => ({ def, lower: crit(def.lower), upper: crit(def.upper) }));
  const v = exactCrit(rec.canonical);
  const valueMembership = membership(v, defs);
  const bounds = defs.flatMap((m) => [m.lower, m.upper]).filter((b): b is Crit => b !== null);
  const inter: Intermediates = {
    referential_id: ref.id, compared_value: `${decToString(rec.value)} ${rec.unit}`, compared_value_source: rec.source,
    reference: `${ref.reference_quantity} ${ref.reference_unit}`, converted: piFactor === 1 ? 'false' : 'true',
  };
  const r = roundingCheck(input, rec.canonical, bounds, (c) => membership(c, defs), valueMembership, sameMembership);
  if (r !== null) return { ...r, intermediates: inter };
  switch (valueMembership.kind) {
    case 'UNKNOWN_AT_BOUND':
      return nonEvaluable('CLASS_BOUNDARY_RULE_UNKNOWN', ['bound_inclusivity'], inter);
    case 'OVERLAP':
      return nonEvaluable('CATEGORY_BOUNDARY_OVERLAP', ['unambiguous_bound'], inter);
    case 'NONE':
      return nonEvaluable('CATEGORY_NOT_COVERED', ['covering_category'], inter);
    default: {
      const assumptions = [...method.assumptions];
      if (piFactor !== 1) assumptions.push('Valeur convertie par d = c / π (section supposée circulaire ; biais de forme non supprimé).');
      return { status: 'COMPUTED', valueNumeric: null, unitCode: null, valueCode: valueMembership.code, intermediates: inter, assumptions };
    }
  }
}

/** Point d'entrée : un calcul d'une nature donnée sur un instantané d'entrée. */
export function evaluateMeasurement(kind: MeasurementCalculationKind, input: MeasurementCalcInput, method: MeasurementMethodInput): MeasurementResult {
  switch (kind) {
    case 'DIAMETER_FROM_CIRCUMFERENCE':
      return convertCircumference(input, method);
    case 'READING_MEAN':
      return meanOfReadings(input, method);
    case 'THRESHOLD_STATUS':
      return testThreshold(input, method);
    case 'SIZE_CATEGORY':
      return assignCategory(input, method);
  }
}
