import { issue, hasBlocking, type Issue } from '@foret/core-types';
import { evaluateExpression, validateExpression, type ExprErrorCode } from '@foret/expression';
import { convertValue, isUnitOfKind } from '@foret/units';
import type { VolumeTariffVersion } from './types.ts';

const EXPECTED_UNIT_KIND = { 'tree.dbh_cm': 'length', 'tree.height_m': 'length' } as const;

export function validateTariffStructure(v: VolumeTariffVersion): Issue[] {
  const out: Issue[] = [];
  const names = new Set<string>();
  v.requiredInputs.forEach((ri, i) => {
    const p = `requiredInputs[${i}]`;
    if (names.has(ri.name)) out.push(issue('TARIFF_INPUT_DUPLICATE', 'blocking', `Entrée dupliquée : ${ri.name}`, p));
    names.add(ri.name);
    if (!isUnitOfKind(ri.unit, EXPECTED_UNIT_KIND[ri.source])) out.push(issue('TARIFF_INPUT_UNIT', 'blocking', `Unité ${ri.unit} incohérente pour ${ri.source}`, p));
    const dom = v.validityDomain[ri.name];
    if (dom === undefined) out.push(issue('TARIFF_DOMAIN_MISSING', 'blocking', `Domaine de validité absent pour ${ri.name}`, `validityDomain.${ri.name}`));
    else if (dom.min !== null && dom.max !== null && dom.max < dom.min) out.push(issue('TARIFF_DOMAIN_INVALID', 'blocking', `Domaine incohérent pour ${ri.name}`, `validityDomain.${ri.name}`));
  });
  if (v.requiredInputs.length === 0) out.push(issue('TARIFF_NO_INPUT', 'blocking', 'Aucune entrée déclarée', 'requiredInputs'));
  for (const e of validateExpression(v.formula, names, 'formula')) out.push(issue(`EXPR_${e.code}`, 'blocking', e.message, e.path));
  if (!isUnitOfKind(v.output.unit, 'volume')) out.push(issue('TARIFF_OUTPUT_UNIT', 'blocking', `Unité de sortie non volumique : ${v.output.unit}`, 'output.unit'));
  if (v.output.volumeKind.length === 0) out.push(issue('TARIFF_VOLUME_KIND_MISSING', 'blocking', 'Nature du volume non précisée (définie par la source)', 'output.volumeKind'));
  if (v.speciesScope.length === 0) out.push(issue('TARIFF_SPECIES_SCOPE_EMPTY', 'blocking', 'Aucune essence couverte', 'speciesScope'));
  if (v.geographicScope.kind === 'regions' && v.geographicScope.codes.length === 0) {
    out.push(issue('TARIFF_GEO_SCOPE_EMPTY', 'blocking', 'Portée géographique vide', 'geographicScope'));
  }
  return out;
}

export interface TariffTestResult {
  readonly index: number;
  readonly inputs: Readonly<Record<string, number>>;
  readonly expected: number;
  readonly obtained: number | null;
  readonly error?: string;
  readonly pass: boolean;
}

/** Rejoue les tests fournis avec le tarif (valeurs issues de la source du tarif). */
export function runTariffTests(v: VolumeTariffVersion): TariffTestResult[] {
  return v.tests.map((t, index) => {
    const r = evaluateExpression(v.formula, new Map(Object.entries(t.inputs)));
    if (!r.ok) return { index, inputs: t.inputs, expected: t.expected, obtained: null, error: r.code, pass: false };
    return { index, inputs: t.inputs, expected: t.expected, obtained: r.value, pass: Math.abs(r.value - t.expected) <= t.tolerance };
  });
}

/** Un tarif ne peut être ACTIVE que s'il est structurellement valide, sourcé et testé avec succès. */
export function tariffActivationIssues(v: VolumeTariffVersion): Issue[] {
  const out = validateTariffStructure(v);
  if (v.sourceRef === null) out.push(issue('TARIFF_SOURCE_MISSING', 'blocking', 'Tarif non sourcé', 'sourceRef'));
  if (v.tests.length === 0) out.push(issue('TARIFF_TESTS_MISSING', 'blocking', 'Aucun test fourni', 'tests'));
  for (const r of runTariffTests(v)) {
    if (!r.pass) out.push(issue('TARIFF_TEST_FAILED', 'blocking', `Test ${r.index} en échec (attendu ${r.expected}, obtenu ${String(r.obtained)})`, `tests[${r.index}]`));
  }
  return out;
}

export function isTariffUsable(v: VolumeTariffVersion): boolean {
  return v.status === 'ACTIVE' && !hasBlocking(tariffActivationIssues(v));
}

export type TariffSelection =
  | { readonly status: 'SELECTED'; readonly version: VolumeTariffVersion }
  | { readonly status: 'NO_ACTIVE_TARIFF'; readonly speciesCode: string; readonly regionCode: string | null }
  | { readonly status: 'AMBIGUOUS_TARIFF'; readonly candidateIds: readonly string[] };

/**
 * Sélection déterministe : seuls les tarifs ACTIVE, valides, couvrant l'essence
 * et la zone sont candidats. Aucun repli sur un tarif « proche ».
 */
export function selectTariff(
  versions: readonly VolumeTariffVersion[],
  query: { readonly speciesCode: string; readonly regionCode: string | null; readonly volumeKind?: string },
): TariffSelection {
  const candidates = versions.filter((v) => {
    if (!isTariffUsable(v)) return false;
    if (!v.speciesScope.includes(query.speciesCode)) return false;
    if (query.volumeKind !== undefined && v.output.volumeKind !== query.volumeKind) return false;
    if (v.geographicScope.kind === 'regions') return query.regionCode !== null && v.geographicScope.codes.includes(query.regionCode);
    return true;
  });
  if (candidates.length === 0) return { status: 'NO_ACTIVE_TARIFF', speciesCode: query.speciesCode, regionCode: query.regionCode };
  if (candidates.length > 1) return { status: 'AMBIGUOUS_TARIFF', candidateIds: candidates.map((c) => c.id).sort() };
  const only = candidates[0];
  if (only === undefined) return { status: 'NO_ACTIVE_TARIFF', speciesCode: query.speciesCode, regionCode: query.regionCode };
  return { status: 'SELECTED', version: only };
}

export type TreeVolumeResult =
  | { readonly status: 'OK'; readonly volumeM3: number }
  | { readonly status: 'MISSING_INPUT'; readonly inputs: readonly string[] }
  | { readonly status: 'OUT_OF_VALIDITY_DOMAIN'; readonly input: string; readonly value: number; readonly min: number | null; readonly max: number | null }
  | { readonly status: 'FORMULA_ERROR'; readonly code: ExprErrorCode };

/** Volume d'un arbre, en m³. Refuse toute extrapolation hors du domaine de validité. */
export function evaluateTreeVolume(v: VolumeTariffVersion, tree: { readonly dbhCm: number | null; readonly heightM?: number | null }): TreeVolumeResult {
  const bindings = new Map<string, number>();
  const missing: string[] = [];
  for (const ri of v.requiredInputs) {
    const raw = ri.source === 'tree.dbh_cm' ? { value: tree.dbhCm, unit: 'cm' } : { value: tree.heightM ?? null, unit: 'm' };
    if (raw.value === null || raw.value === undefined) {
      missing.push(ri.name);
      continue;
    }
    const conv = convertValue(raw.value, raw.unit, ri.unit);
    if (!conv.ok) {
      missing.push(ri.name);
      continue;
    }
    const dom = v.validityDomain[ri.name];
    if (dom !== undefined && ((dom.min !== null && conv.value < dom.min) || (dom.max !== null && conv.value > dom.max))) {
      return { status: 'OUT_OF_VALIDITY_DOMAIN', input: ri.name, value: conv.value, min: dom.min, max: dom.max };
    }
    bindings.set(ri.name, conv.value);
  }
  if (missing.length > 0) return { status: 'MISSING_INPUT', inputs: missing };
  const r = evaluateExpression(v.formula, bindings);
  if (!r.ok) return { status: 'FORMULA_ERROR', code: r.code };
  const m3 = convertValue(r.value, v.output.unit, 'm3');
  if (!m3.ok) return { status: 'FORMULA_ERROR', code: 'MALFORMED' };
  return { status: 'OK', volumeM3: m3.value };
}
