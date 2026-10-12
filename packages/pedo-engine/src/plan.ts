/**
 * Plan d'exécution de la conversion de pente : contrôle de la méthode (version, exécutabilité, adoption, formule),
 * puis, pour chaque relevé topographique ACTIF, une valeur SLOPE_DEGREE et une valeur SLOPE_PERCENT (COMPUTED ou
 * NON_EVALUABLE avec motif), avec les empreintes que la base doit retrouver (inputs_hash 0023, calculation_fingerprint
 * 0026). Le plan est pur : l'orchestrateur lit la base, appelle buildSlopePlan, puis écrit par le chemin applicatif.
 */
import { convertSlope, ROUNDING_DECIMALS, SLOPE_METHOD, type SlopeOutcome } from './slope.ts';
import { pgJsonbSha256 } from './pg-json.ts';

export const ENGINE = { name: '@foret/pedo-engine', version: 'c2c.1' } as const;

/** Version de méthode telle que lue dans ref.pedo_method_version. */
export interface MethodRow {
  readonly id: string;
  readonly methodCode: string;
  readonly methodVersion: string;
  readonly kind: string;
  readonly contentStatus: string;
  readonly lifecycleStatus: string;
  readonly produces: readonly string[];
  readonly specification: Readonly<Record<string, unknown>>;
}

/** Relevé topographique ACTIF (core.site_topography_observation, superseded_at IS NULL), valeur numérique en texte. */
export interface TopographyRow {
  readonly id: string;
  readonly lineageId: string;
  readonly organizationId: string;
  readonly propertyId: string;
  readonly slopeValue: string | null;
  readonly slopeUnit: string | null;
  readonly slopeMethod: string | null;
  readonly observedOn: string | null;
}

/** Valeur calculée ACTIVE existante (core.pedo_calculated_value) pour la méthode, issue d'un relevé topographique. */
export interface ExistingValueRow {
  readonly id: string;
  readonly quantity: string;
  readonly sourceRecordId: string;
  readonly sourceLineageId: string;
  readonly calculationFingerprint: string | null;
}

export interface SlopeExport {
  readonly organizationId: string;
  readonly propertyId: string;
  readonly method: MethodRow | null;
  readonly adopted: boolean;
  readonly observations: readonly TopographyRow[];
  readonly existing: readonly ExistingValueRow[];
}

export interface PlannedValue {
  readonly quantity: 'SLOPE_DEGREE' | 'SLOPE_PERCENT';
  readonly sourceRecordId: string;
  readonly sourceLineageId: string;
  readonly valueStatus: 'COMPUTED' | 'NON_EVALUABLE';
  readonly valueNumeric: string | null;
  readonly unitCode: 'deg' | 'slope_pct' | null;
  readonly reasonCode: string | null;
  readonly missingCriteria: readonly string[];
  readonly inputsSnapshot: Readonly<Record<string, string | null>>;
  readonly intermediates: Readonly<Record<string, string>>;
  readonly assumptions: readonly string[];
  readonly expectedInputsHash: string;
  readonly expectedFingerprint: string;
  readonly supersedesId: string | null;
  readonly supersedeReason: string | null;
}

export interface SlopePlan {
  readonly refusals: readonly string[];
  readonly values: readonly PlannedValue[];
  readonly unchanged: number;
  readonly runParameters: Readonly<Record<string, never>>;
}

/** Refus avant toute écriture : méthode absente, non exécutable, remplacée, non adoptée, ou différente de celle implémentée. */
export function checkSlopeMethod(method: MethodRow | null, adopted: boolean): string[] {
  if (method === null) return [`METHOD_NOT_FOUND : ${SLOPE_METHOD.code}@${SLOPE_METHOD.version} absente du référentiel`];
  const r: string[] = [];
  if (method.methodCode !== SLOPE_METHOD.code || method.methodVersion !== SLOPE_METHOD.version) r.push(`METHOD_MISMATCH : ${method.methodCode}@${method.methodVersion}`);
  if (method.kind !== 'CALCULATION') r.push(`METHOD_NOT_CALCULATION : ${method.kind}`);
  if (method.contentStatus !== 'SPECIFICATION_LOADED') r.push(`METHOD_NOT_EXECUTABLE : ${method.contentStatus}`);
  if (method.lifecycleStatus === 'REPLACED' || method.lifecycleStatus === 'DEPRECATED') r.push(`METHOD_${method.lifecycleStatus} : utiliser la version courante`);
  if (!adopted) r.push(`METHOD_NOT_ADOPTED : ${SLOPE_METHOD.code}@${SLOPE_METHOD.version} non adoptée par l'organisation`);
  for (const q of SLOPE_METHOD.quantities) if (!method.produces.includes(q)) r.push(`METHOD_DOES_NOT_PRODUCE : ${q}`);
  const spec = method.specification;
  if (spec['formula'] !== SLOPE_METHOD.formula) r.push('METHOD_FORMULA_MISMATCH : la formule déclarée diffère de celle implémentée par le moteur');
  const units = spec['units'] as { in?: unknown; out?: unknown } | undefined;
  const same = (a: unknown, b: readonly string[]) => Array.isArray(a) && a.length === b.length && b.every((x) => (a as unknown[]).includes(x));
  if (units === undefined || !same(units.in, SLOPE_METHOD.unitsIn) || !same(units.out, SLOPE_METHOD.unitsOut)) r.push('METHOD_UNITS_MISMATCH : unités déclarées différentes de celles implémentées');
  if (spec['parameters'] !== undefined) r.push('METHOD_PARAMETERS_UNSUPPORTED : la méthode déclare des paramètres que ce moteur ne gère pas');
  return r;
}

/** Contexte figé par 0026 (sans identifiant d'exécution) : sert à recalculer l'empreinte du calcul. */
export function calculationContext(method: MethodRow, parameters: Readonly<Record<string, string>>): Record<string, unknown> {
  return {
    spec: 'pedo-calc-context/1', method_version_id: method.id, method_code: method.methodCode, method_version: method.methodVersion,
    method_content_status: method.contentStatus, engine_name: ENGINE.name, engine_version: ENGINE.version, parameters,
  };
}

export function calculationFingerprint(inputsHash: string, context: Record<string, unknown>): string {
  return pgJsonbSha256({ spec: 'pedo-calc-fingerprint/1', inputs_hash: inputsHash, context });
}

export function slopeInputsSnapshot(o: TopographyRow): Record<string, string | null> {
  return {
    spec: 'pedo-slope-input/1', source_entity: 'site_topography_observation', source_record_id: o.id, source_lineage_id: o.lineageId,
    slope_value: o.slopeValue, slope_unit: o.slopeUnit, slope_method: o.slopeMethod, observed_on: o.observedOn,
  };
}

function toPlanned(out: SlopeOutcome, o: TopographyRow, context: Record<string, unknown>): Omit<PlannedValue, 'supersedesId' | 'supersedeReason'> {
  const inputsSnapshot = slopeInputsSnapshot(o);
  const expectedInputsHash = pgJsonbSha256(inputsSnapshot);
  const base = { quantity: out.quantity, sourceRecordId: o.id, sourceLineageId: o.lineageId, inputsSnapshot, expectedInputsHash,
                 expectedFingerprint: calculationFingerprint(expectedInputsHash, context) };
  if (out.status === 'NON_EVALUABLE') {
    return { ...base, valueStatus: 'NON_EVALUABLE', valueNumeric: null, unitCode: null, reasonCode: out.reason, missingCriteria: out.missing, intermediates: {}, assumptions: [] };
  }
  return {
    ...base, valueStatus: 'COMPUTED', valueNumeric: out.value, unitCode: out.unit, reasonCode: null, missingCriteria: [],
    intermediates: { conversion: out.conversion, formula: SLOPE_METHOD.formula, degrees_unrounded: out.degreesExact },
    assumptions: [`arrondi technique à ${ROUNDING_DECIMALS} décimales (échelle de la colonne), aucune autre transformation`],
  };
}

/**
 * Plan complet. Relevés d'une autre organisation ou propriété : refus (jamais mélangés). Idempotence : une valeur
 * active de même lignée, même quantité, même relevé source et même empreinte n'est pas recalculée ; sinon la nouvelle
 * valeur remplace l'ancienne (correction motivée, mêmes paramètres : aucun).
 */
export function buildSlopePlan(x: SlopeExport): SlopePlan {
  const refusals = checkSlopeMethod(x.method, x.adopted);
  for (const o of x.observations) {
    if (o.organizationId !== x.organizationId || o.propertyId !== x.propertyId) refusals.push(`SOURCE_OUT_OF_SCOPE : relevé ${o.id} d'une autre organisation ou propriété`);
  }
  if (refusals.length > 0 || x.method === null) return { refusals, values: [], unchanged: 0, runParameters: {} };
  const context = calculationContext(x.method, {});
  const active = new Map<string, ExistingValueRow>();
  for (const e of x.existing) active.set(`${e.sourceLineageId}|${e.quantity}`, e);
  const values: PlannedValue[] = [];
  let unchanged = 0;
  const sorted = [...x.observations].sort((a, b) => (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
  for (const o of sorted) {
    for (const out of convertSlope(o.slopeValue, o.slopeUnit)) {
      const p = toPlanned(out, o, context);
      const prev = active.get(`${o.lineageId}|${p.quantity}`);
      if (prev !== undefined && prev.sourceRecordId === o.id && prev.calculationFingerprint === p.expectedFingerprint) {
        unchanged++;
        continue;
      }
      const why = prev === undefined ? null
        : prev.sourceRecordId !== o.id ? `Recalcul ${ENGINE.name}@${ENGINE.version} : relevé source corrigé (${prev.sourceRecordId} → ${o.id})`
        : `Recalcul ${ENGINE.name}@${ENGINE.version} : empreinte du calcul différente (moteur ou méthode)`;
      values.push({ ...p, supersedesId: prev?.id ?? null, supersedeReason: why });
    }
  }
  return { refusals, values, unchanged, runParameters: {} };
}
