import { compareStrings, issue, type Issue } from '@foret/core-types';
import { evaluateExpression } from '@foret/expression';
import type { InventoryProtocolVersion } from '@foret/inventory-protocol';
import { convertValue } from '@foret/units';
import { basalAreaM2, circleAreaM2, projectedAreaM2, relascopeLimitingDistanceM } from './geometry.ts';
import type { PlotRecord, TreeRecord, WeightedTree } from './types.ts';

/** Identifiant versionné de la formule effectivement appliquée. */
export function formulaTag(p: InventoryProtocolVersion): string {
  return `${p.expansionFormula.id}@${p.expansionFormula.version}`;
}

/** Facteur de comptage d'un arbre selon la règle des arbres limites du protocole. */
export function countFactor(p: InventoryProtocolVersion, t: TreeRecord & { dbhCm: number }, inclusionRadiusM: number | null): number {
  if (t.borderline !== true) return 1;
  switch (p.borderlineTreeRule.mode) {
    case 'include':
      return 1;
    case 'exclude':
      return 0;
    case 'count_half':
      return 0.5;
    case 'distance_check': {
      const limit = p.plotDesign.kind === 'relascope' ? relascopeLimitingDistanceM(t.dbhCm, p.plotDesign.bafM2Ha) : inclusionRadiusM;
      // Inclusion si distance ≤ distance limite (borne incluse).
      return limit !== null && t.distanceM !== undefined && t.distanceM !== null && t.distanceM <= limit ? 1 : 0;
    }
    case 'not_applicable':
      return 1;
  }
}

function horizontalArea(p: InventoryProtocolVersion, declaredM2: number, plot: PlotRecord): number {
  if (p.slopeCorrection === 'projected_area_cosine') return projectedAreaM2(declaredM2, plot.slopePct ?? 0);
  return declaredM2;
}

const byId = <T extends { id: string }>(a: T, b: T): number => compareStrings(a.id, b.id);

/**
 * Calcule le facteur d'expansion (tiges/ha) de chaque arbre d'une placette selon
 * la méthode réelle du protocole. Les entrées doivent avoir été validées.
 */
export function expandPlot(p: InventoryProtocolVersion, plot: PlotRecord): { trees: WeightedTree[]; issues: Issue[] } {
  const out: WeightedTree[] = [];
  const issues: Issue[] = [];
  const trees = [...plot.trees].sort(byId);
  for (const raw of trees) {
    if (raw.dbhCm === null || raw.speciesCode === null) continue; // déjà rejeté par la validation
    const t = { ...raw, dbhCm: raw.dbhCm };
    const g = basalAreaM2(t.dbhCm);
    let ef: number;
    let inclusionRadius: number | null = null;
    const d = p.plotDesign;
    switch (d.kind) {
      case 'fixed_area_plot': {
        const declared = d.areaM2 ?? circleAreaM2(d.radiusM ?? 0);
        inclusionRadius = d.radiusM ?? Math.sqrt(declared / Math.PI);
        ef = 10000 / horizontalArea(p, declared, plot);
        break;
      }
      case 'concentric_plot': {
        const ring = d.rings.find((r) => t.dbhCm >= r.dbhMinCm && (r.dbhMaxCm === null || t.dbhCm < r.dbhMaxCm));
        if (ring === undefined) continue; // rejeté par la validation
        inclusionRadius = ring.radiusM;
        ef = 10000 / horizontalArea(p, circleAreaM2(ring.radiusM), plot);
        break;
      }
      case 'relascope':
        ef = d.bafM2Ha / g;
        break;
      case 'custom': {
        const ce = p.customExpansion;
        if (ce === undefined) continue;
        const bindings = new Map<string, number>();
        for (const v of ce.variables) {
          const s = v.source;
          let value: number | undefined;
          let fromUnit = v.unit;
          if (s.scope === 'tree') {
            if (s.field === 'dbhCm') {
              value = t.dbhCm;
              fromUnit = 'cm';
            } else {
              value = t.heightM ?? undefined;
              fromUnit = 'm';
            }
          } else if (s.scope === 'plot') {
            value = plot.slopePct ?? undefined;
            fromUnit = 'slope_pct';
          } else if (s.scope === 'plot_param') {
            value = plot.params?.[s.key];
          } else {
            value = s.value;
          }
          if (value === undefined) continue;
          const conv = convertValue(value, fromUnit, v.unit);
          if (!conv.ok) {
            issues.push(issue('CUSTOM_VARIABLE_CONVERSION', 'blocking', conv.message, `plots.${plot.id}.${t.id}`));
            continue;
          }
          bindings.set(v.name, conv.value);
        }
        const r = evaluateExpression(ce.expression, bindings);
        if (!r.ok || !(r.value > 0)) {
          issues.push(
            issue('CUSTOM_EF_INVALID', 'blocking', r.ok ? `Facteur d’expansion non positif : ${r.value}` : r.message, `plots.${plot.id}.${t.id}`),
          );
          continue;
        }
        ef = r.value;
        break;
      }
      case 'full_census':
      case 'typological':
        continue;
    }
    const c = countFactor(p, t, inclusionRadius);
    if (c === 0) continue;
    out.push({
      plotId: plot.id,
      treeId: t.id,
      speciesCode: raw.speciesCode,
      dbhCm: t.dbhCm,
      heightM: t.heightM ?? null,
      designatedDominant: t.designatedDominant === true,
      countFactor: c,
      expansionFactor: c * ef,
      basalAreaM2: g,
    });
  }
  return { trees: out, issues };
}

/** Inventaire en plein : chaque arbre représente 1 / surface inventoriée (ha). */
export function expandFullCensus(trees: readonly TreeRecord[], inventoriedAreaHa: number, plotId: string): WeightedTree[] {
  const out: WeightedTree[] = [];
  for (const raw of [...trees].sort(byId)) {
    if (raw.dbhCm === null || raw.speciesCode === null) continue;
    out.push({
      plotId,
      treeId: raw.id,
      speciesCode: raw.speciesCode,
      dbhCm: raw.dbhCm,
      heightM: raw.heightM ?? null,
      designatedDominant: raw.designatedDominant === true,
      countFactor: 1,
      expansionFactor: 1 / inventoriedAreaHa,
      basalAreaM2: basalAreaM2(raw.dbhCm),
    });
  }
  return out;
}
