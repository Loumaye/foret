import type { Measure } from '@foret/core-types';
import { isFiniteNumber } from '@foret/core-types';
import { getUnit, type QuantityKind } from './catalog.ts';

export type ConversionErrorCode = 'UNKNOWN_UNIT' | 'INCOMPATIBLE_DIMENSIONS' | 'NOT_A_FINITE_NUMBER';

export type ConversionResult =
  | { readonly ok: true; readonly value: number }
  | { readonly ok: false; readonly code: ConversionErrorCode; readonly message: string };

/** Convertit une valeur entre deux unités de même nature. Refuse toute conversion entre natures différentes. */
export function convertValue(value: number, fromUnit: string, toUnit: string): ConversionResult {
  if (!isFiniteNumber(value)) return { ok: false, code: 'NOT_A_FINITE_NUMBER', message: `Valeur non numérique : ${String(value)}` };
  const from = getUnit(fromUnit);
  const to = getUnit(toUnit);
  if (from === undefined) return { ok: false, code: 'UNKNOWN_UNIT', message: `Unité inconnue : ${fromUnit}` };
  if (to === undefined) return { ok: false, code: 'UNKNOWN_UNIT', message: `Unité inconnue : ${toUnit}` };
  if (from.kind !== to.kind) {
    return {
      ok: false,
      code: 'INCOMPATIBLE_DIMENSIONS',
      message: `Conversion refusée : ${from.code} (${from.kind}) vers ${to.code} (${to.kind})`,
    };
  }
  if (from.code === to.code) return { ok: true, value };
  return { ok: true, value: (value * from.factorToCanonical) / to.factorToCanonical };
}

/** Convertit une mesure en conservant provenance, méthode et source ; l'incertitude est convertie avec le même facteur. */
export function convertMeasure(measure: Measure, toUnit: string): { ok: true; measure: Measure } | { ok: false; code: ConversionErrorCode; message: string } {
  const r = convertValue(measure.value, measure.unit, toUnit);
  if (!r.ok) return r;
  let out: Measure = { ...measure, value: r.value, unit: toUnit };
  if (measure.uncertainty !== undefined) {
    const u = convertValue(measure.uncertainty.value, measure.unit, toUnit);
    if (!u.ok) return u;
    out = { ...out, uncertainty: { ...measure.uncertainty, value: u.value } };
  }
  return { ok: true, measure: out };
}

export function kindOf(unitCode: string): QuantityKind | undefined {
  return getUnit(unitCode)?.kind;
}

export function isUnitOfKind(unitCode: string, kind: QuantityKind): boolean {
  return kindOf(unitCode) === kind;
}

/**
 * Pente (%) vers angle (radians). Relation géométrique exacte : angle = atan(pente/100).
 * Pas une conversion d'unité : les deux grandeurs sont de natures différentes.
 */
export function slopePercentToRadians(slopePct: number): number {
  return Math.atan(slopePct / 100);
}
