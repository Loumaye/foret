import { compareStrings, computed, notComputable, stableSum, type Measure, type Outcome, type Uncertainty, issue } from '@foret/core-types';
import type { DbhClassScheme } from '@foret/inventory-protocol';
import type { DbhClassRow, DbhClassTable, PlotSummary, SpeciesShare, WeightedTree } from './types.ts';

/**
 * Agrégation à l'hectare. Pour les méthodes par placette, l'estimation de
 * l'unité est la moyenne des valeurs par placette (placettes vides incluses,
 * à zéro). L'inventaire en plein est traité comme une placette unique.
 */
export interface AggregationContext {
  /** Identifiants de toutes les placettes, y compris vides. */
  readonly plotIds: readonly string[];
  readonly method: string;
  readonly observedAt?: string;
  /** Erreur d'échantillonnage calculée seulement pour les méthodes par placette. */
  readonly sampling: boolean;
}

function measure(value: number, unit: string, method: string, ctx: AggregationContext, uncertainty?: Uncertainty): Measure {
  const m: { value: number; unit: string; provenance: 'calculated'; method: string; observedAt?: string; uncertainty?: Uncertainty } = {
    value,
    unit,
    provenance: 'calculated',
    method,
  };
  if (ctx.observedAt !== undefined) m.observedAt = ctx.observedAt;
  if (uncertainty !== undefined) m.uncertainty = uncertainty;
  return m;
}

function groupByPlot(trees: readonly WeightedTree[], plotIds: readonly string[]): Map<string, WeightedTree[]> {
  const map = new Map<string, WeightedTree[]>();
  for (const id of [...plotIds].sort(compareStrings)) map.set(id, []);
  for (const t of trees) map.get(t.plotId)?.push(t);
  for (const list of map.values()) list.sort((a, b) => compareStrings(a.treeId, b.treeId));
  return map;
}

/** Moyenne sur placettes d'une quantité par arbre pondérée par le facteur d'expansion. */
function perPlotTotals(byPlot: Map<string, WeightedTree[]>, f: (t: WeightedTree) => number): number[] {
  return [...byPlot.values()].map((list) => stableSum(list.map((t) => t.expansionFactor * f(t))));
}

function mean(values: readonly number[]): number {
  return values.length === 0 ? 0 : stableSum(values) / values.length;
}

function standardError(values: readonly number[]): Uncertainty | undefined {
  const n = values.length;
  if (n < 2) return undefined;
  const m = mean(values);
  const variance = stableSum(values.map((v) => (v - m) * (v - m))) / (n - 1);
  return { kind: 'standard_error', value: Math.sqrt(variance / n), n };
}

export interface CoreIndicators {
  readonly n_ha: Outcome<Measure>;
  readonly g_ha: Outcome<Measure>;
  readonly dm: Outcome<Measure>;
  readonly dg: Outcome<Measure>;
  readonly perPlot: readonly PlotSummary[];
}

export function computeCoreIndicators(trees: readonly WeightedTree[], ctx: AggregationContext, formula: string): CoreIndicators {
  const byPlot = groupByPlot(trees, ctx.plotIds);
  const nPlot = perPlotTotals(byPlot, () => 1);
  const gPlot = perPlotTotals(byPlot, (t) => t.basalAreaM2);
  const dPlot = perPlotTotals(byPlot, (t) => t.dbhCm);
  const d2Plot = perPlotTotals(byPlot, (t) => t.dbhCm * t.dbhCm);
  const n = mean(nPlot);
  const g = mean(gPlot);
  const perPlot: PlotSummary[] = [...byPlot.entries()].map(([plotId, list], i) => ({
    plotId,
    nHa: nPlot[i] ?? 0,
    gHa: gPlot[i] ?? 0,
    countedTrees: list.length,
  }));
  const seN = ctx.sampling ? standardError(nPlot) : undefined;
  const seG = ctx.sampling ? standardError(gPlot) : undefined;
  const nOut = computed(measure(n, 'stems_ha', `N_HA[${formula}]`, ctx, seN));
  const gOut = computed(measure(g, 'm2_ha', `G_HA[${formula}]`, ctx, seG));
  if (n === 0) {
    const nc = notComputable('NO_TREES', [], [issue('NO_TREES', 'info', 'Aucun arbre compté : diamètres moyens non calculables')]);
    return { n_ha: nOut, g_ha: gOut, dm: nc, dg: nc, perPlot };
  }
  const dm = mean(dPlot) / n;
  const dg = Math.sqrt(mean(d2Plot) / n);
  return {
    n_ha: nOut,
    g_ha: gOut,
    dm: computed(measure(dm, 'cm', `DM_WEIGHTED[${formula}]`, ctx)),
    dg: computed(measure(dg, 'cm', `DG_QUADRATIC[${formula}]`, ctx)),
    perPlot,
  };
}

export function computeComposition(trees: readonly WeightedTree[], ctx: AggregationContext, formula: string): Outcome<readonly SpeciesShare[]> {
  const species = [...new Set(trees.map((t) => t.speciesCode))].sort(compareStrings);
  const total = computeCoreIndicators(trees, ctx, formula);
  const nTot = total.n_ha.status === 'computed' ? total.n_ha.value.value : 0;
  const gTot = total.g_ha.status === 'computed' ? total.g_ha.value.value : 0;
  const rows = species.map((code): SpeciesShare => {
    const sub = trees.filter((t) => t.speciesCode === code);
    const byPlot = groupByPlot(sub, ctx.plotIds);
    const nS = mean(perPlotTotals(byPlot, () => 1));
    const gS = mean(perPlotTotals(byPlot, (t) => t.basalAreaM2));
    return {
      speciesCode: code,
      nHa: measure(nS, 'stems_ha', `N_HA_SPECIES[${formula}]`, ctx),
      gHa: measure(gS, 'm2_ha', `G_HA_SPECIES[${formula}]`, ctx),
      shareN: nTot > 0 ? measure(nS / nTot, 'ratio', 'SHARE_N', ctx) : null,
      shareG: gTot > 0 ? measure(gS / gTot, 'ratio', 'SHARE_G', ctx) : null,
    };
  });
  return computed(rows);
}

export function computeDbhClasses(trees: readonly WeightedTree[], scheme: DbhClassScheme | null, ctx: AggregationContext, formula: string): Outcome<DbhClassTable> {
  if (scheme === null) return notComputable('NO_DBH_CLASS_SCHEME', ['protocol.dbhClasses']);
  const classify = (d: number): string | null => scheme.classes.find((c) => d >= c.minCm && (c.maxCm === null || d < c.maxCm))?.code ?? null;
  const agg = (sub: readonly WeightedTree[]) => {
    const byPlot = groupByPlot(sub, ctx.plotIds);
    return {
      nHa: measure(mean(perPlotTotals(byPlot, () => 1)), 'stems_ha', `N_HA_CLASS[${formula}]`, ctx),
      gHa: measure(mean(perPlotTotals(byPlot, (t) => t.basalAreaM2)), 'm2_ha', `G_HA_CLASS[${formula}]`, ctx),
    };
  };
  const rows: DbhClassRow[] = scheme.classes.map((c) => ({ classCode: c.code, minCm: c.minCm, maxCm: c.maxCm, ...agg(trees.filter((t) => classify(t.dbhCm) === c.code)) }));
  const unclassifiedTrees = trees.filter((t) => classify(t.dbhCm) === null);
  const issues = unclassifiedTrees.length > 0
    ? [issue('TREES_OUTSIDE_DBH_CLASSES', 'warning', `${unclassifiedTrees.length} arbre(s) hors des classes du protocole`, 'dbhClasses', { treeIds: unclassifiedTrees.map((t) => t.treeId) })]
    : [];
  return computed({ schemeCode: scheme.code, rows, unclassified: agg(unclassifiedTrees) }, issues);
}
