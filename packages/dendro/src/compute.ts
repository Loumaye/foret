import { computed, hasBlocking, issue, notComputable, type Issue, type Measure, type Outcome } from '@foret/core-types';
import { estimatorTag, protocolUsability } from '@foret/inventory-protocol';
import { convertValue, getMetric } from '@foret/units';
import { expandFullCensus, expandPlot, formulaTag } from './expansion.ts';
import { computeHdom } from './hdom.ts';
import { computeComposition, computeCoreIndicators, computeDbhClasses, type AggregationContext } from './indicators.ts';
import type { InventoryMetrics, InventoryUnitInput, InventoryUnitResult, TypologyMetricCode, WeightedTree } from './types.ts';
import { validateInventoryInput } from './validate-input.ts';
import { computeVolume } from './volume.ts';

export const DENDRO_ENGINE_VERSION = 'dendro@0.1.0';

const FULL_CENSUS_PLOT_ID = '__full_census__';

/**
 * Point d'entrée : calcule les indicateurs d'une unité inventoriée selon la
 * version de protocole réellement utilisée. Fonction pure et déterministe.
 */
export function computeInventoryUnit(input: InventoryUnitInput): InventoryUnitResult {
  const p = input.protocol;
  const base = { inventoryUnitId: input.inventoryUnitId, protocolVersionId: p.id, engine: DENDRO_ENGINE_VERSION };

  const usability = protocolUsability(p);
  if (!usability.usable) return { status: 'invalid', ...base, issues: usability.issues };

  const inputIssues = validateInventoryInput(input);
  if (hasBlocking(inputIssues)) return { status: 'invalid', ...base, issues: inputIssues };

  if (p.samplingMethod === 'typological') return computeTypological(input, inputIssues);

  const formula = formulaTag(p);
  let trees: WeightedTree[];
  let plotIds: string[];
  let recorded: number;
  const issues: Issue[] = [...inputIssues];
  if (p.samplingMethod === 'full_census' && input.fullCensus !== undefined) {
    trees = expandFullCensus(input.fullCensus.trees, input.fullCensus.inventoriedAreaHa, FULL_CENSUS_PLOT_ID);
    plotIds = [FULL_CENSUS_PLOT_ID];
    recorded = input.fullCensus.trees.length;
  } else {
    // Tri par identifiant : la sortie ne dépend pas de l'ordre de saisie.
    const plots = [...(input.plots ?? [])].sort((a, b) => (a.id < b.id ? -1 : a.id > b.id ? 1 : 0));
    trees = [];
    for (const pl of plots) {
      const r = expandPlot(p, pl);
      trees.push(...r.trees);
      issues.push(...r.issues);
    }
    plotIds = plots.map((pl) => pl.id);
    recorded = plots.reduce((s, pl) => s + pl.trees.length, 0);
  }
  if (hasBlocking(issues)) return { status: 'invalid', ...base, issues };

  // Estimateur explicite du protocole (validé par protocolUsability) : aucun comportement implicite.
  const est = p.estimator;
  let estimationPlotIds = plotIds;
  if (est.emptyPlots === 'exclude') {
    const withTrees = new Set(trees.map((t) => t.plotId));
    const excluded = plotIds.filter((id) => !withTrees.has(id));
    estimationPlotIds = plotIds.filter((id) => withTrees.has(id));
    if (excluded.length > 0) {
      issues.push(issue('EMPTY_PLOTS_EXCLUDED_BY_ESTIMATOR', 'info', `${excluded.length} placette(s) vide(s) exclue(s) selon l’estimateur ${estimatorTag(est)}`, 'plots', { plotIds: excluded }));
    }
  }
  const ctx: AggregationContext = {
    plotIds: estimationPlotIds,
    method: p.samplingMethod,
    sampling: est.standardError === 'srs_between_plots',
    ...(input.observedAt !== undefined ? { observedAt: input.observedAt } : {}),
  };
  const core = computeCoreIndicators(trees, ctx, formula);
  const metrics: InventoryMetrics = {
    n_ha: core.n_ha,
    g_ha: core.g_ha,
    dm: core.dm,
    dg: core.dg,
    hdom: computeHdom(trees, p.hdomDefinition, plotIds, input.observedAt),
    v_ha: computeVolume(trees, estimationPlotIds, input.volume, input.observedAt),
  };
  return {
    status: 'computed',
    ...base,
    samplingMethod: p.samplingMethod,
    expansionFormula: formula,
    estimator: estimatorTag(est),
    plotCount: p.samplingMethod === 'full_census' ? 0 : plotIds.length,
    recordedTreeCount: recorded,
    countedTreeCount: trees.length,
    metrics,
    composition: computeComposition(trees, ctx, formula),
    dbhClasses: computeDbhClasses(trees, p.dbhClasses, ctx, formula),
    perPlot: core.perPlot,
    weightedTrees: trees,
    issues,
  };
}

const TYPOLOGY_METRICS: readonly TypologyMetricCode[] = ['n_ha', 'g_ha', 'dm', 'dg', 'hdom', 'v_ha'];

/** Inventaire typologique : aucune mesure d'arbre, valeurs décrites par le type, provenance « estimée ». */
function computeTypological(input: InventoryUnitInput, inputIssues: Issue[]): InventoryUnitResult {
  const t = input.typology;
  const p = input.protocol;
  const base = { inventoryUnitId: input.inventoryUnitId, protocolVersionId: p.id, engine: DENDRO_ENGINE_VERSION };
  if (t === undefined) return { status: 'invalid', ...base, issues: [issue('TYPOLOGY_ASSIGNMENT_MISSING', 'blocking', 'Aucun type attribué')] };
  const issues: Issue[] = [...inputIssues];
  const out = {} as Record<TypologyMetricCode, Outcome<Measure>>;
  for (const code of TYPOLOGY_METRICS) {
    const raw = t.metrics[code];
    const def = getMetric(code);
    if (raw === undefined || def === undefined) {
      out[code] = notComputable('NOT_DESCRIBED_BY_TYPE', [`typology.${t.typeCode}.${code}`]);
      continue;
    }
    const conv = convertValue(raw.value, raw.unit, def.canonicalUnit);
    if (!conv.ok) {
      issues.push(issue('TYPOLOGY_METRIC_UNIT', 'blocking', conv.message, `typology.metrics.${code}`));
      continue;
    }
    const m: { value: number; unit: string; provenance: 'estimated'; method: string; sourceRef: string; observedAt?: string } = {
      value: conv.value,
      unit: def.canonicalUnit,
      provenance: 'estimated',
      method: `TYPOLOGY:${t.typologyVersionId}/${t.typeCode}`,
      sourceRef: t.sourceRef.ref,
    };
    if (input.observedAt !== undefined) m.observedAt = input.observedAt;
    out[code] = computed(m);
  }
  if (hasBlocking(issues)) return { status: 'invalid', ...base, issues };
  return {
    status: 'computed',
    ...base,
    samplingMethod: 'typological',
    expansionFormula: formulaTag(p),
    estimator: estimatorTag(p.estimator),
    plotCount: 0,
    recordedTreeCount: 0,
    countedTreeCount: 0,
    metrics: out,
    composition: notComputable('TYPOLOGICAL_NO_TREE_DATA', []),
    dbhClasses: notComputable('TYPOLOGICAL_NO_TREE_DATA', []),
    perPlot: [],
    weightedTrees: [],
    issues,
  };
}
