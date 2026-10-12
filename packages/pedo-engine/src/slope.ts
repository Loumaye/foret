/**
 * Conversion mathématique de pente — méthode « slope_unit_conversion » version 1 (0023, SPECIFICATION_LOADED,
 * TECHNICAL_CONVERSION). Formule déclarée par la méthode, reprise à l'identique :
 *   pct = 100 * tan(radians(deg)) ; deg = degrees(atan(pct / 100)) ; deg = gon * 0.9
 * Unités d'entrée : slope_pct, deg, gon. Unités de sortie : deg (SLOPE_DEGREE), slope_pct (SLOPE_PERCENT).
 * Aucune valeur par défaut, aucune unité devinée, aucun seuil scientifique : seuls le domaine mathématique
 * (angle dans [0 ; 90[ degrés) et la lisibilité de la valeur sont contrôlés. Arrondi technique à 4 décimales
 * (échelle de la colonne value_numeric numeric(14,4)), appliqué au résultat seulement.
 */
import { normalizeDecimal } from '@foret/canonical';

export const SLOPE_METHOD = {
  code: 'slope_unit_conversion',
  version: '1',
  formula: 'pct = 100 * tan(radians(deg)); deg = degrees(atan(pct / 100)); deg = gon * 0.9',
  unitsIn: ['slope_pct', 'deg', 'gon'],
  unitsOut: ['deg', 'slope_pct'],
  quantities: ['SLOPE_DEGREE', 'SLOPE_PERCENT'],
} as const;

export type SlopeUnit = (typeof SLOPE_METHOD.unitsIn)[number];
export type SlopeQuantity = (typeof SLOPE_METHOD.quantities)[number];
export type SlopeConversion = 'IDENTITY' | 'PCT_TO_DEG' | 'GON_TO_DEG' | 'DEG_TO_PCT' | 'GON_TO_DEG_TO_PCT';
export type SlopeReason = 'SLOPE_NOT_OBSERVED' | 'SLOPE_UNIT_MISSING' | 'SLOPE_UNIT_NOT_SUPPORTED' | 'SLOPE_VALUE_INVALID' | 'SLOPE_ANGLE_OUT_OF_DOMAIN';

export type SlopeOutcome =
  | { readonly status: 'COMPUTED'; readonly quantity: SlopeQuantity; readonly unit: 'deg' | 'slope_pct'; readonly value: string; readonly conversion: SlopeConversion; readonly degreesExact: string }
  | { readonly status: 'NON_EVALUABLE'; readonly quantity: SlopeQuantity; readonly reason: SlopeReason; readonly missing: readonly string[] };

export const ROUNDING_DECIMALS = 4;

/** Valeur décimale arrondie à 4 décimales, normalisée (« 45.0000 » → « 45 »). */
export function roundDecimal(x: number, decimals = ROUNDING_DECIMALS): string {
  if (!Number.isFinite(x)) throw new Error(`Valeur non finie : ${String(x)}`);
  const r = x.toFixed(decimals);
  return normalizeDecimal(r === `-${(0).toFixed(decimals)}` ? (0).toFixed(decimals) : r);
}

export function isSlopeUnit(u: string): u is SlopeUnit {
  return (SLOPE_METHOD.unitsIn as readonly string[]).includes(u);
}

const DEG_PER_RAD = 180 / Math.PI;

/** Angle en degrés (valeur exacte en virgule flottante) depuis une valeur et son unité déclarée. */
export function toDegrees(value: number, unit: SlopeUnit): number {
  switch (unit) {
    case 'deg':
      return value;
    case 'gon':
      return value * 0.9;
    case 'slope_pct':
      return Math.atan(value / 100) * DEG_PER_RAD;
  }
}

/** Pente en pourcentage depuis un angle en degrés, défini sur [0 ; 90[. */
export function degreesToPercent(deg: number): number {
  return 100 * Math.tan(deg / DEG_PER_RAD);
}

/**
 * Convertit une pente observée en SLOPE_DEGREE et SLOPE_PERCENT.
 * @param valueAsRecorded valeur telle qu'enregistrée (texte décimal, ex. « 12.5 »), ou null si non observée
 * @param unit unité telle qu'enregistrée, ou null
 */
export function convertSlope(valueAsRecorded: string | null, unit: string | null): readonly [SlopeOutcome, SlopeOutcome] {
  const fail = (reason: SlopeReason, missing: readonly string[]): readonly [SlopeOutcome, SlopeOutcome] => [
    { status: 'NON_EVALUABLE', quantity: 'SLOPE_DEGREE', reason, missing },
    { status: 'NON_EVALUABLE', quantity: 'SLOPE_PERCENT', reason, missing },
  ];
  if (valueAsRecorded === null || valueAsRecorded.trim() === '') return fail('SLOPE_NOT_OBSERVED', ['slope_value']);
  if (unit === null || unit.trim() === '') return fail('SLOPE_UNIT_MISSING', ['slope_unit']);
  if (!isSlopeUnit(unit)) return fail('SLOPE_UNIT_NOT_SUPPORTED', [`slope_unit:${unit}`]);
  let norm: string;
  try {
    norm = normalizeDecimal(valueAsRecorded);
  } catch {
    return fail('SLOPE_VALUE_INVALID', ['slope_value']);
  }
  const v = Number(norm);
  if (!Number.isFinite(v) || v < 0) return fail('SLOPE_VALUE_INVALID', ['slope_value']);
  const deg = toDegrees(v, unit);
  if (!(deg < 90)) return fail('SLOPE_ANGLE_OUT_OF_DOMAIN', ['slope_angle_below_90_degrees']);
  const degConv: SlopeConversion = unit === 'deg' ? 'IDENTITY' : unit === 'gon' ? 'GON_TO_DEG' : 'PCT_TO_DEG';
  const pctConv: SlopeConversion = unit === 'slope_pct' ? 'IDENTITY' : unit === 'gon' ? 'GON_TO_DEG_TO_PCT' : 'DEG_TO_PCT';
  const pct = unit === 'slope_pct' ? v : degreesToPercent(deg);
  const degreesExact = String(deg);
  return [
    { status: 'COMPUTED', quantity: 'SLOPE_DEGREE', unit: 'deg', value: roundDecimal(deg), conversion: degConv, degreesExact },
    { status: 'COMPUTED', quantity: 'SLOPE_PERCENT', unit: 'slope_pct', value: roundDecimal(pct), conversion: pctConv, degreesExact },
  ];
}
