/**
 * 5D-D2c lot F (D2c.4) — volumes par unité de gestion (UG), à partir des rattachements placette → UG décidés par le
 * gestionnaire (R-05, option A du 2026-12-07) et de la règle de François du 2026-12-07 (« volumes par UG ») :
 *
 * - inventaire PAR PLACETTES : volume À L'HECTARE de l'UG = estimateur déclaré par le protocole (celui de 4C, sans copie),
 *   appliqué aux SEULES placettes rattachées à l'UG ; le nombre de placettes est restitué (erreur-type non calculable sous deux
 *   placettes) ; volume TOTAL de l'UG = volume à l'hectare × surface de l'UG SEULEMENT si cette surface a été validée par
 *   François, sinon non évaluable ;
 * - inventaire EN PLEIN : volume total de l'UG = somme des volumes des arbres des placettes rattachées (aucune extrapolation) ;
 *   aucune valeur à l'hectare de l'UG (la surface inventoriée dans l'UG n'est pas connue du moteur) ;
 * - total partiel (D2C-D8, R-04) : si un arbre de l'UG n'est pas cubé, seul le volume des arbres cubés est restitué, libellé
 *   « partiel », sans valeur à l'hectare ni total extrapolé ;
 * - aucun double comptage : une placette appartient à une seule UG (sinon refus), un arbre à une seule placette ; les placettes
 *   sans rattachement sont listées, jamais réparties.
 * Module pur : il ne recalcule aucun volume d'arbre et ne modifie pas le résultat de `computeCubage`.
 */
import { estimatePerHa, type CaliperResult, type EstimateUncertainty, type NormalizedTree } from '@foret/caliper-inventory';
import { formatVolume } from './display.ts';
import type { CubageResult, TreeVolume } from './engine.ts';
import { PARTIAL_LABEL, type VolumeSummaryValue } from './restitution.ts';

const cmp = (a: string, b: string): number => (a < b ? -1 : a > b ? 1 : 0);

/** Rattachement EN VIGUEUR d'une placette (identifiant de placette du moteur) à une UG (référence de version d'UG). */
export interface PlotUnitAssignment { readonly plotId: string; readonly unitRef: string; readonly decisionRef: string }
/** UG : référence et surface VALIDÉE par François (`null` = non validée : aucun volume total extrapolé). */
export interface UnitArea { readonly unitRef: string; readonly validatedAreaHa: number | null }

export interface UnitVolume {
  readonly unitRef: string;
  readonly plots: readonly string[];
  readonly status: 'COMPLETE' | 'PARTIAL' | 'NONE';
  readonly label: string;
  readonly inventoried: number;
  readonly cubed: number;
  readonly notCubed: number;
  readonly reasons: readonly { readonly reason: string; readonly treeIds: readonly string[] }[];
  /** Somme des volumes des arbres cubés de l'UG (m³), totale si COMPLETE, partielle sinon. */
  readonly sampledVolume: VolumeSummaryValue;
  readonly volumePerHa: VolumeSummaryValue & { readonly uncertainty?: EstimateUncertainty };
  readonly volumeTotal: VolumeSummaryValue;
  readonly notes: readonly string[];
}

export type UnitVolumes =
  | { readonly status: 'COMPUTED'; readonly units: readonly UnitVolume[]; readonly unassignedPlots: readonly string[]; readonly issues: readonly string[] }
  | { readonly status: 'INVALID'; readonly reasons: readonly string[] };

const ne = (reason: string, missing: readonly string[] = []): VolumeSummaryValue => ({ status: 'NON_EVALUABLE', reason, missing });

/**
 * Volumes par UG. `treePlot` donne la placette d'origine de chaque arbre quand l'inventaire est en plein (le moteur du
 * compas n'y porte pas de placette) ; pour un inventaire par placettes, la placette de l'arbre fait foi.
 */
export function unitVolumes(
  inventory: CaliperResult, result: CubageResult, assignments: readonly PlotUnitAssignment[], areas: readonly UnitArea[],
  treePlot: Readonly<Record<string, string>> = {},
): UnitVolumes {
  if (inventory.status !== 'COMPUTED' || result.status !== 'COMPUTED') return { status: 'INVALID', reasons: ['CUBAGE_NOT_COMPUTED'] };
  if (inventory.inputsHash !== result.inventoryInputsHash) return { status: 'INVALID', reasons: ['INVENTORY_MISMATCH'] };
  const reasons: string[] = [];
  const plotUnit = new Map<string, string>();
  for (const a of assignments) {
    if (plotUnit.has(a.plotId)) reasons.push(`PLOT_ASSIGNED_TWICE:${a.plotId}`);
    if (a.decisionRef.trim().length === 0) reasons.push(`ASSIGNMENT_WITHOUT_DECISION:${a.plotId}`);
    plotUnit.set(a.plotId, a.unitRef);
  }
  for (const a of areas) if (a.validatedAreaHa !== null && !(Number.isFinite(a.validatedAreaHa) && a.validatedAreaHa > 0)) reasons.push(`UNIT_AREA_INVALID:${a.unitRef}`);
  const plotOf = (t: NormalizedTree): string | null => t.plotId ?? treePlot[t.id] ?? null;
  const plotsSeen = new Set<string>();
  for (const t of inventory.trees) {
    const p = plotOf(t);
    if (p === null) reasons.push(`TREE_WITHOUT_PLOT:${t.id}`);
    else plotsSeen.add(p);
  }
  if (reasons.length > 0) return { status: 'INVALID', reasons: [...new Set(reasons)].sort(cmp) };

  const ctx = inventory.perHa;
  const designPlots = ctx.status === 'AVAILABLE' && ctx.kind === 'plots' ? ctx.plots.map((p) => p.id) : [];
  const allPlots = new Set<string>([...plotsSeen, ...designPlots]);
  const unassignedPlots = [...allPlots].filter((p) => !plotUnit.has(p)).sort(cmp);
  const issues: string[] = [];
  if (unassignedPlots.length > 0) issues.push('PLOTS_WITHOUT_UNIT');
  const vols = new Map<string, TreeVolume>(result.trees.map((v) => [v.treeId, v]));
  const areaOf = new Map(areas.map((a) => [a.unitRef, a.validatedAreaHa]));
  const isCensus = ctx.status === 'AVAILABLE' ? ctx.kind === 'full_census' : inventory.design === 'full_census';

  const units = [...new Set(assignments.map((a) => a.unitRef))].sort(cmp).map((unitRef): UnitVolume => {
    const plots = assignments.filter((a) => a.unitRef === unitRef).map((a) => a.plotId).sort(cmp);
    const plotSet = new Set(plots);
    const pop = inventory.trees.filter((t) => t.population !== 'BELOW_THRESHOLD' && t.population !== 'EXCLUDED_BY_PROTOCOL' && plotSet.has(plotOf(t) ?? ''));
    const ok: (TreeVolume & { status: 'COMPUTED' })[] = [];
    const bad: Record<string, string[]> = {};
    for (const t of pop) {
      const v = vols.get(t.id);
      if (v !== undefined && v.status === 'COMPUTED') ok.push(v);
      else (bad[v === undefined ? 'TREE_VOLUME_MISSING' : v.status === 'NON_EVALUABLE' ? v.reason : 'POPULATION_MEMBERSHIP_UNRESOLVED'] ??= []).push(t.id);
    }
    const rs = Object.entries(bad).map(([reason, ids]) => ({ reason, treeIds: [...ids].sort(cmp) })).sort((a, b) => cmp(a.reason, b.reason));
    const notCubed = pop.length - ok.length;
    const notes: string[] = [];
    const keys = [...new Set(ok.map((v) => v.definitionKey))];
    const base = { unitRef, plots, inventoried: pop.length, cubed: ok.length, notCubed, reasons: rs };
    const missing = Object.values(bad).flat().sort(cmp);
    if (keys.length > 1) {
      return { ...base, status: notCubed === 0 ? 'COMPLETE' : 'PARTIAL', label: notCubed === 0 ? 'COMPLET' : PARTIAL_LABEL, sampledVolume: ne('VOLUME_DEFINITIONS_HETEROGENEOUS', keys.sort(cmp)), volumePerHa: ne('VOLUME_DEFINITIONS_HETEROGENEOUS'), volumeTotal: ne('VOLUME_DEFINITIONS_HETEROGENEOUS'), notes };
    }
    // Somme des volumes internes des arbres cubés (aucun arrondi avant la somme), et par placette pour l'estimateur.
    let sum = 0;
    const byPlot = new Map<string | null, number>();
    for (const v of [...ok].sort((a, b) => cmp(a.treeId, b.treeId))) {
      sum += v.volumeM3;
      const t = inventory.trees.find((x) => x.id === v.treeId)!;
      const p = t.plotId;
      byPlot.set(p, (byPlot.get(p) ?? 0) + v.volumeM3);
    }
    const definition = ok[0]?.definition ?? null;
    const sampled: VolumeSummaryValue = ok.length === 0 ? ne('NO_TREE_CUBED') : { status: 'COMPUTED', value: sum, unit: 'm3', display: formatVolume(sum, 'm3'), definition };
    if (notCubed > 0 || ok.length === 0) {
      return {
        ...base, status: ok.length === 0 ? 'NONE' : 'PARTIAL', label: ok.length === 0 ? 'AUCUN ARBRE CUBÉ' : PARTIAL_LABEL, sampledVolume: sampled,
        volumePerHa: ne('PARTIAL_TOTAL_NO_PER_HA', missing), volumeTotal: ne('PARTIAL_TOTAL_NO_EXTRAPOLATION', missing), notes,
      };
    }
    if (isCensus) {
      return {
        ...base, status: 'COMPLETE', label: 'COMPLET', sampledVolume: sampled,
        volumePerHa: ne('UNIT_INVENTORIED_AREA_UNKNOWN', ['inventoried_area_within_unit']), volumeTotal: sampled, notes: ['FULL_CENSUS_SUM_NO_EXTRAPOLATION'],
      };
    }
    if (ctx.status !== 'AVAILABLE' || ctx.kind !== 'plots') {
      const why = ctx.status === 'AVAILABLE' ? 'PER_HA_NOT_AVAILABLE' : ctx.reason;
      return { ...base, status: 'COMPLETE', label: 'COMPLET', sampledVolume: sampled, volumePerHa: ne(why), volumeTotal: ne(why), notes };
    }
    // Estimateur déclaré par le protocole, restreint aux seules placettes de l'UG (placettes sans tige comptées pour zéro, comme en 4C).
    const sub = { ...ctx, plots: ctx.plots.filter((p) => plotSet.has(p.id)) };
    if (sub.plots.length === 0) return { ...base, status: 'COMPLETE', label: 'COMPLET', sampledVolume: sampled, volumePerHa: ne('NO_PLOT_IN_UNIT'), volumeTotal: ne('NO_PLOT_IN_UNIT'), notes };
    notes.push(`PLOT_COUNT:${sub.plots.length}`);
    if (sub.plots.length < 2) notes.push('STANDARD_ERROR_NOT_COMPUTABLE_FEWER_THAN_TWO_PLOTS');
    const e = estimatePerHa(sub, byPlot);
    const perHa = { status: 'COMPUTED' as const, value: e.value, unit: 'm3_ha' as const, display: formatVolume(e.value, 'm3_ha'), definition, uncertainty: e.uncertainty };
    const area = areaOf.get(unitRef) ?? null;
    const total: VolumeSummaryValue = area === null
      ? ne('UNIT_AREA_NOT_VALIDATED', ['validatedAreaHa'])
      : { status: 'COMPUTED', value: e.value * area, unit: 'm3', display: formatVolume(e.value * area, 'm3'), definition };
    return { ...base, status: 'COMPLETE', label: 'COMPLET', sampledVolume: sampled, volumePerHa: perHa, volumeTotal: total, notes };
  });
  return { status: 'COMPUTED', units, unassignedPlots, issues };
}
