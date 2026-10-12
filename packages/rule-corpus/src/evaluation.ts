/**
 * Contrat d'évaluation (types seulement en 5A ; l'évaluateur viendra en 5E, sans aucun seuil en dur).
 * Une variable dont la valeur d'inventaire est NOT_COMPUTABLE rend la règle NOT_EVALUABLE avec le motif d'origine.
 */
import { convertValue } from '@foret/units';

export type InputValue =
  | { readonly status: 'COMPUTED'; readonly value: number; readonly unit: string }
  | { readonly status: 'NOT_COMPUTABLE'; readonly reason: string };
export type VariableBinding =
  | { readonly known: true; readonly value: number; readonly unit: string }
  | { readonly known: false; readonly origin: 'NOT_COMPUTABLE' | 'MISSING'; readonly reason: string };
export type EvaluationOutcome =
  | { readonly status: 'NOT_APPLICABLE'; readonly reason: string }
  | { readonly status: 'NOT_EVALUABLE'; readonly reason: string; readonly origin: 'NOT_COMPUTABLE' | 'MISSING'; readonly variable: string }
  | { readonly status: 'SATISFIED' | 'NOT_SATISFIED'; readonly ruleHash: string; readonly effective: { readonly from: string; readonly to: string | null } };

export function bind(input: InputValue | undefined): VariableBinding {
  if (input === undefined) return { known: false, origin: 'MISSING', reason: 'VARIABLE_NOT_PROVIDED' };
  if (input.status === 'NOT_COMPUTABLE') return { known: false, origin: 'NOT_COMPUTABLE', reason: input.reason };
  return { known: true, value: input.value, unit: input.unit };
}

/** Variable inconnue → NOT_EVALUABLE, motif d'origine conservé tel quel. */
export function notEvaluable(variable: string, b: Extract<VariableBinding, { known: false }>): EvaluationOutcome {
  return { status: 'NOT_EVALUABLE', reason: b.reason, origin: b.origin, variable };
}

/** Conversion d'un paramètre vers l'unité canonique de la variable comparée (via @foret/units, jamais en dur). */
export function parameterInUnit(value: number, fromUnit: string, toUnit: string): { ok: true; value: number } | { ok: false; code: string } {
  const r = convertValue(value, fromUnit, toUnit);
  return r.ok ? { ok: true, value: r.value } : { ok: false, code: r.code };
}
