/**
 * 5D-D2c lot G1 — restitution des volumes par le moteur (décisions D2C-D8, D2C-D9, D2C-D10 ; R-04 et R-10 validées le
 * 2026-12-07). Module pur : il ne recalcule aucun volume, il présente le résultat de `computeCubage` sans le modifier.
 *
 * 1. Total partiel (D2C-D8, R-04) : quand une partie des arbres de la population n'est pas cubée, le volume des SEULS arbres
 *    cubés est restitué en m³, libellé « partiel », avec les effectifs (inventoriés, cubés, non cubés), les motifs par arbre et
 *    les limites de représentativité. Il n'est JAMAIS présenté comme le volume total du peuplement ; AUCUNE valeur à l'hectare
 *    n'est restituée dès qu'un arbre n'est pas cubé (R-04). Un résultat inconnu n'est pas zéro. Les lignes officielles de
 *    `computeCubage` (NON_EVALUABLE pour un agrégat incomplet) ne changent pas.
 * 2. Stère (D2C-D10, R-10, option A du 2026-12-07) : grandeur propre (volume apparent de bois empilé), dans un référentiel
 *    distinct des unités de bois plein ; jamais convertie automatiquement ; conversion seulement avec un coefficient choisi,
 *    sourcé, justifié et conservé avec le résultat (sens du coefficient explicite).
 * 3. Affichage : trois décimales exactement pour tout volume, m³ comme stère (D2C-D9, `display.ts`).
 */
import { groupEquals, speciesKey, type CaliperResult, type GroupKey, type NormalizedTree } from '@foret/caliper-inventory';
import { formatVolume } from './display.ts';
import { findCubageRow, type CubageResult, type CubageValue, type TreeVolume } from './engine.ts';
import type { VolumeDefinition } from './types.ts';

const cmp = (a: string, b: string): number => (a < b ? -1 : a > b ? 1 : 0);

/** Limites de représentativité d'un total partiel (codes stables, libellés pour l'écran). */
export const PARTIAL_LIMITS = {
  PARTIAL_TOTAL_NOT_STAND_VOLUME: 'Total partiel : volume des seuls arbres cubés, ce n’est pas le volume du peuplement',
  NO_PER_HA_WHEN_PARTIAL: 'Aucune valeur à l’hectare : un ou plusieurs arbres de la population ne sont pas cubés (R-04)',
  UNKNOWN_IS_NOT_ZERO: 'Les arbres non cubés ont un volume inconnu, jamais compté pour zéro',
} as const;
export const PARTIAL_LABEL = 'PARTIEL — arbres cubés seulement';
export const COMPLETE_LABEL = 'COMPLET';

export type VolumeSummaryValue =
  | { readonly status: 'COMPUTED'; readonly value: number; readonly unit: 'm3' | 'm3_ha'; readonly display: string; readonly definition: VolumeDefinition | null }
  | { readonly status: 'NON_EVALUABLE'; readonly reason: string; readonly missing: readonly string[] };

export interface VolumeSummary {
  readonly group: GroupKey;
  /**
   * COMPLETE : tous les arbres de la population sont cubés (valeurs identiques aux lignes de `computeCubage`) ;
   * PARTIAL : une partie seulement ; NONE : aucun arbre cubé ; NOT_AVAILABLE : cubage invalide.
   */
  readonly status: 'COMPLETE' | 'PARTIAL' | 'NONE' | 'NOT_AVAILABLE';
  readonly label: string;
  /** Arbres de la population (hors arbres sous le seuil et arbres exclus par le protocole), appartenance non résolue comprise. */
  readonly inventoried: number;
  readonly cubed: number;
  readonly notCubed: number;
  /** Motifs de l'absence de calcul, avec les arbres concernés (triés). */
  readonly reasons: readonly { readonly reason: string; readonly treeIds: readonly string[] }[];
  /** Volume des arbres cubés (total complet si COMPLETE, total partiel si PARTIAL). */
  readonly volume: VolumeSummaryValue;
  /** Volume à l'hectare : celui de `computeCubage` si COMPLETE ; jamais pour un total partiel (R-04). */
  readonly volumePerHa: VolumeSummaryValue;
  readonly limits: readonly (keyof typeof PARTIAL_LIMITS)[];
  readonly flags: { readonly manualTrees: number; readonly experimental: boolean; readonly synthetic: boolean; readonly approximation: boolean };
}

function inGroup(t: NormalizedTree, g: GroupKey): boolean {
  switch (g.kind) {
    case 'total': return true;
    case 'species': return speciesKey(t.species) === g.key;
    case 'class': return t.dbhClass.status === 'AVAILABLE' && t.dbhClass.code === g.code;
    case 'species_class': return speciesKey(t.species) === g.key && t.dbhClass.status === 'AVAILABLE' && t.dbhClass.code === g.code;
  }
}

const fromRow = (v: CubageValue | undefined): VolumeSummaryValue => (v === undefined
  ? { status: 'NON_EVALUABLE', reason: 'ROW_MISSING', missing: [] }
  : v.status === 'COMPUTED'
    ? { status: 'COMPUTED', value: v.value, unit: v.unit, display: formatVolume(v.value, v.unit), definition: v.definition }
    : { status: 'NON_EVALUABLE', reason: v.reason, missing: v.missing });

/**
 * Restitution d'un groupe (total, essence, classe) d'un cubage. `inventory` est l'inventaire au compas cubé (même empreinte).
 */
export function volumeSummary(inventory: CaliperResult, result: CubageResult, group: GroupKey): VolumeSummary {
  const none = (reason: string): VolumeSummary => ({
    group, status: 'NOT_AVAILABLE', label: reason, inventoried: 0, cubed: 0, notCubed: 0, reasons: [],
    volume: { status: 'NON_EVALUABLE', reason, missing: [] }, volumePerHa: { status: 'NON_EVALUABLE', reason, missing: [] }, limits: [],
    flags: { manualTrees: 0, experimental: false, synthetic: false, approximation: false },
  });
  if (inventory.status !== 'COMPUTED' || result.status !== 'COMPUTED') return none('CUBAGE_NOT_COMPUTED');
  if (inventory.inputsHash !== result.inventoryInputsHash) return none('INVENTORY_MISMATCH');
  const vols = new Map<string, TreeVolume>(result.trees.map((v) => [v.treeId, v]));
  const pop = inventory.trees.filter((t) => t.population !== 'BELOW_THRESHOLD' && t.population !== 'EXCLUDED_BY_PROTOCOL' && inGroup(t, group));
  const ok: (TreeVolume & { status: 'COMPUTED' })[] = [];
  const bad: Record<string, string[]> = {};
  for (const t of pop) {
    const v = vols.get(t.id);
    if (v !== undefined && v.status === 'COMPUTED') ok.push(v);
    else (bad[v === undefined ? 'TREE_VOLUME_MISSING' : v.status === 'NON_EVALUABLE' ? v.reason : 'POPULATION_MEMBERSHIP_UNRESOLVED'] ??= []).push(t.id);
  }
  const reasons = Object.entries(bad).map(([reason, ids]) => ({ reason, treeIds: [...ids].sort(cmp) })).sort((a, b) => cmp(a.reason, b.reason));
  const notCubed = pop.length - ok.length;
  const flags = {
    manualTrees: ok.filter((v) => v.origin === 'MANUAL').length, experimental: ok.some((v) => v.scientificLevel === 'EXPERIMENTAL'),
    synthetic: ok.some((v) => v.synthetic), approximation: ok.some((v) => v.approximation),
  };
  const base = { group, inventoried: pop.length, cubed: ok.length, notCubed, reasons, flags };
  if (notCubed === 0 && ok.length > 0) {
    return {
      ...base, status: 'COMPLETE', label: COMPLETE_LABEL, limits: [],
      volume: fromRow(findCubageRow(result.rows, 'volume', group)?.value), volumePerHa: fromRow(findCubageRow(result.rows, 'volume_ha', group)?.value),
    };
  }
  const noPerHa: VolumeSummaryValue = { status: 'NON_EVALUABLE', reason: 'PARTIAL_TOTAL_NO_PER_HA', missing: Object.values(bad).flat().sort(cmp) };
  if (ok.length === 0) {
    return { ...base, status: 'NONE', label: 'AUCUN ARBRE CUBÉ', limits: ['UNKNOWN_IS_NOT_ZERO'], volume: { status: 'NON_EVALUABLE', reason: 'NO_TREE_CUBED', missing: [] }, volumePerHa: noPerHa };
  }
  // Total partiel : somme des volumes internes (non arrondis) des seuls arbres cubés, à définition de volume identique.
  const keys = [...new Set(ok.map((v) => v.definitionKey))].sort(cmp);
  const limits: (keyof typeof PARTIAL_LIMITS)[] = ['PARTIAL_TOTAL_NOT_STAND_VOLUME', 'NO_PER_HA_WHEN_PARTIAL', 'UNKNOWN_IS_NOT_ZERO'];
  if (keys.length > 1) return { ...base, status: 'PARTIAL', label: PARTIAL_LABEL, limits, volume: { status: 'NON_EVALUABLE', reason: 'VOLUME_DEFINITIONS_HETEROGENEOUS', missing: keys }, volumePerHa: noPerHa };
  let total = 0;
  for (const v of [...ok].sort((a, b) => cmp(a.treeId, b.treeId))) total += v.volumeM3;
  return {
    ...base, status: 'PARTIAL', label: PARTIAL_LABEL, limits,
    volume: { status: 'COMPUTED', value: total, unit: 'm3', display: formatVolume(total, 'm3'), definition: ok[0]!.definition }, volumePerHa: noPerHa,
  };
}

/** Restitution de tous les groupes de volume restitués par `computeCubage` (total, essences, classes), dans leur ordre. */
export function volumeSummaries(inventory: CaliperResult, result: CubageResult): VolumeSummary[] {
  if (result.status !== 'COMPUTED') return [volumeSummary(inventory, result, { kind: 'total' })];
  const groups: GroupKey[] = [];
  for (const r of result.rows) {
    if (r.metric !== 'volume' || r.group.kind === 'product') continue;
    const g = r.group;
    if (!groups.some((x) => groupEquals(x, g))) groups.push(g);
  }
  return groups.map((g) => volumeSummary(inventory, result, g));
}

// ---------------------------------------------------------------- R-10 : stère (volume apparent de bois empilé)
/**
 * Référentiel des unités de volume empilé (miroir de `ref.stacked_volume_unit`, migration 0039). Grandeur distincte du
 * m³ de bois plein : aucun facteur de conversion n'existe dans ce référentiel.
 */
export const STACKED_VOLUME_UNITS = [{ code: 'stere', label: 'stère', symbol: 'st', quantity: 'STACKED_VOLUME' }] as const;
export type StackedVolumeUnit = (typeof STACKED_VOLUME_UNITS)[number]['code'];

/**
 * Coefficient de conversion bois plein ↔ bois empilé, choisi par le gestionnaire (D2C-D10) : valeur, SENS explicite,
 * source ou méthode vérifiable, contexte (essence, longueur des bûches, rangement…), justification, auteur et date.
 * Aucun coefficient par défaut n'existe.
 */
export interface StackedConversionCoefficient {
  readonly value: number;
  readonly direction: 'STERE_PER_M3' | 'M3_PER_STERE';
  readonly source: string;
  readonly context: string;
  readonly justification: string;
  readonly chosenBy: string;
  readonly chosenAt: string;
}

export type StackedVolume =
  | {
      readonly status: 'CONVERTED';
      readonly value: number;
      readonly unit: StackedVolumeUnit;
      readonly display: string;
      /** Volume de bois plein d'origine (m³), conservé avec le résultat. */
      readonly fromSolidM3: number;
      /** Le volume d'origine était un total partiel : la conversion l'est aussi. */
      readonly partial: boolean;
      /** Coefficient conservé tel quel, pour reproduire la conversion. */
      readonly coefficient: StackedConversionCoefficient;
    }
  | { readonly status: 'NON_EVALUABLE'; readonly reason: string; readonly missing: readonly string[] };

/**
 * Conversion d'un volume de bois plein (m³) en stères, SEULEMENT avec un coefficient explicite (jamais automatique). Accepte
 * une valeur de `volumeSummary` (complète ou partielle) ; un volume non évaluable reste non évaluable.
 */
export function convertToStacked(volume: VolumeSummaryValue, partial: boolean, coefficient: StackedConversionCoefficient | null): StackedVolume {
  if (volume.status !== 'COMPUTED') return { status: 'NON_EVALUABLE', reason: 'SOLID_VOLUME_NOT_AVAILABLE', missing: [volume.reason] };
  if (volume.unit !== 'm3') return { status: 'NON_EVALUABLE', reason: 'SOLID_VOLUME_UNIT_NOT_M3', missing: [volume.unit] };
  if (coefficient === null) return { status: 'NON_EVALUABLE', reason: 'CONVERSION_COEFFICIENT_NOT_CHOSEN', missing: ['coefficient'] };
  const missing: string[] = [];
  if (!(typeof coefficient.value === 'number' && Number.isFinite(coefficient.value) && coefficient.value > 0)) missing.push('value');
  if (coefficient.direction !== 'STERE_PER_M3' && coefficient.direction !== 'M3_PER_STERE') missing.push('direction');
  for (const k of ['source', 'context', 'justification', 'chosenBy', 'chosenAt'] as const) if (coefficient[k].trim().length === 0) missing.push(k);
  if (missing.length > 0) return { status: 'NON_EVALUABLE', reason: 'CONVERSION_COEFFICIENT_INCOMPLETE', missing };
  const value = coefficient.direction === 'STERE_PER_M3' ? volume.value * coefficient.value : volume.value / coefficient.value;
  return { status: 'CONVERTED', value, unit: 'stere', display: formatVolume(value, 'stere'), fromSolidM3: volume.value, partial, coefficient };
}
