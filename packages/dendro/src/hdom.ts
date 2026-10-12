import { compareStrings, computed, issue, notComputable, stableSum, type Issue, type Measure, type Outcome } from '@foret/core-types';
import type { HdomDefinition } from '@foret/inventory-protocol';
import type { WeightedTree } from './types.ts';

/**
 * Hauteur dominante : le moteur n'impose aucune définition. Sans définition
 * sourcée dans le protocole, Hdom est non calculable.
 */
export function computeHdom(
  trees: readonly WeightedTree[],
  definition: HdomDefinition | null,
  plotIds: readonly string[],
  observedAt?: string,
): Outcome<Measure> {
  if (definition === null) {
    return notComputable('HDOM_DEFINITION_MISSING', ['protocol.hdomDefinition'], [
      issue('HDOM_DEFINITION_MISSING', 'missing', 'Aucune définition de hauteur dominante dans le protocole : Hdom non calculable'),
    ]);
  }
  const method = `HDOM:${definition.code}@${definition.version}`;
  const make = (value: number, issues: Issue[]): Outcome<Measure> => {
    const m: { value: number; unit: string; provenance: 'calculated'; method: string; sourceRef: string; observedAt?: string } = {
      value,
      unit: 'm',
      provenance: 'calculated',
      method,
      sourceRef: definition.sourceRef.ref,
    };
    if (observedAt !== undefined) m.observedAt = observedAt;
    return computed(m, issues);
  };
  if (trees.length === 0) return notComputable('NO_TREES', []);

  const rule = definition.rule;
  if (rule.kind === 'designated_trees') {
    const designated = trees.filter((t) => t.designatedDominant).sort((a, b) => compareStrings(a.treeId, b.treeId));
    if (designated.length === 0) return notComputable('NO_DESIGNATED_TREES', ['trees.designatedDominant']);
    const missing = designated.filter((t) => t.heightM === null).map((t) => t.treeId);
    if (missing.length > 0) return notComputable('HEIGHTS_MISSING', missing.map((id) => `trees.${id}.heightM`));
    return make(stableSum(designated.map((t) => t.heightM ?? 0)) / designated.length, []);
  }

  // largest_n_per_ha
  const select = (pool: readonly { t: WeightedTree; w: number }[]): { selected: { t: WeightedTree; w: number }[]; reached: boolean } => {
    const sorted = [...pool].sort((a, b) => b.t.dbhCm - a.t.dbhCm || compareStrings(a.t.treeId, b.t.treeId));
    const selected: { t: WeightedTree; w: number }[] = [];
    let cumulated = 0;
    for (const item of sorted) {
      const remaining = rule.nPerHa - cumulated;
      if (remaining <= 0) break;
      const w = rule.partialTree === 'weighted' ? Math.min(item.w, remaining) : item.w;
      selected.push({ t: item.t, w });
      cumulated += item.w;
    }
    return { selected, reached: cumulated >= rule.nPerHa };
  };
  const heightOf = (selected: readonly { t: WeightedTree; w: number }[]): { value: number } | { missing: string[] } => {
    const missing = selected.filter((s) => s.t.heightM === null).map((s) => s.t.treeId);
    if (missing.length > 0) return { missing };
    const sw = stableSum(selected.map((s) => s.w));
    return { value: stableSum(selected.map((s) => s.w * (s.t.heightM ?? 0))) / sw };
  };

  const issues: Issue[] = [];
  if (rule.aggregation === 'pooled') {
    const p = plotIds.length;
    const { selected, reached } = select(trees.map((t) => ({ t, w: t.expansionFactor / p })));
    if (!reached) {
      if (rule.insufficientTrees === 'not_computable') return notComputable('HDOM_INSUFFICIENT_TREES', []);
      issues.push(issue('HDOM_INSUFFICIENT_TREES', 'info', 'Moins de tiges que la définition : arbres disponibles utilisés'));
    }
    const h = heightOf(selected);
    if ('missing' in h) return notComputable('HEIGHTS_MISSING', h.missing.map((id) => `trees.${id}.heightM`));
    return make(h.value, issues);
  }

  const plotValues: number[] = [];
  const missingAll: string[] = [];
  const insufficient: string[] = [];
  let emptyPlots = 0;
  for (const plotId of [...plotIds].sort(compareStrings)) {
    const inPlot = trees.filter((t) => t.plotId === plotId);
    if (inPlot.length === 0) {
      emptyPlots += 1;
      continue;
    }
    const { selected, reached } = select(inPlot.map((t) => ({ t, w: t.expansionFactor })));
    if (!reached) insufficient.push(plotId);
    const h = heightOf(selected);
    if ('missing' in h) missingAll.push(...h.missing);
    else plotValues.push(h.value);
  }
  if (missingAll.length > 0) return notComputable('HEIGHTS_MISSING', missingAll.map((id) => `trees.${id}.heightM`));
  if (insufficient.length > 0) {
    if (rule.insufficientTrees === 'not_computable') return notComputable('HDOM_INSUFFICIENT_TREES', insufficient.map((id) => `plots.${id}`));
    issues.push(issue('HDOM_INSUFFICIENT_TREES', 'info', `${insufficient.length} placette(s) sous le nombre de tiges de la définition`, 'plots', { plotIds: insufficient }));
  }
  if (emptyPlots > 0) issues.push(issue('HDOM_EMPTY_PLOTS_EXCLUDED', 'info', `${emptyPlots} placette(s) sans arbre exclue(s) de la moyenne`));
  return make(stableSum(plotValues) / plotValues.length, issues);
}
