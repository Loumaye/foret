import type { Measure, Outcome } from '@foret/core-types';
import { computeInventoryUnit, type InventoryUnitInput, type InventoryUnitResult, type PlotRecord, type TreeRecord } from '@foret/dendro';
import type { InventoryProtocolVersion } from '@foret/inventory-protocol';
import { TEST_SPECIES } from '@foret/testing';

export const OAK = 'quercus_petraea';
export const BEECH = 'fagus_sylvatica';
export const DOUGLAS = 'pseudotsuga_menziesii';

let seq = 0;
export function tree(speciesCode: string | null, dbhCm: number | null, extra: Partial<TreeRecord> = {}): TreeRecord {
  seq += 1;
  return { id: `t${String(seq).padStart(4, '0')}`, speciesCode, dbhCm, ...extra };
}

export function plot(id: string, trees: TreeRecord[], extra: Partial<PlotRecord> = {}): PlotRecord {
  return { id, trees, ...extra };
}

export function runPlots(protocol: InventoryProtocolVersion, plots: PlotRecord[], extra: Partial<InventoryUnitInput> = {}): InventoryUnitResult {
  return computeInventoryUnit({ inventoryUnitId: 'UG-TEST', protocol, speciesCatalog: TEST_SPECIES, plots, observedAt: '2026-10-03', ...extra });
}

export function runFull(protocol: InventoryProtocolVersion, areaHa: number, trees: TreeRecord[], extra: Partial<InventoryUnitInput> = {}): InventoryUnitResult {
  return computeInventoryUnit({ inventoryUnitId: 'UG-TEST', protocol, speciesCatalog: TEST_SPECIES, fullCensus: { inventoriedAreaHa: areaHa, trees }, observedAt: '2026-10-03', ...extra });
}

/** Valeur d'une issue de calcul, ou son statut et sa raison. */
export function v(o: Outcome<Measure>): number | string {
  if (o.status === 'computed') return o.value.value;
  if (o.status === 'not_computable') return `NOT_COMPUTABLE:${o.reason}`;
  return 'INVALID';
}

export function metric(r: InventoryUnitResult, k: 'n_ha' | 'g_ha' | 'dm' | 'dg' | 'hdom' | 'v_ha'): number | string {
  return r.status === 'computed' ? v(r.metrics[k]) : `INVALID:${r.issues.filter((i) => i.severity === 'blocking').map((i) => i.code).join(',')}`;
}

export function blockingCodes(r: InventoryUnitResult): string[] {
  return r.issues.filter((i) => i.severity === 'blocking').map((i) => i.code);
}

/** Description compacte des entrées pour le rapport. */
export function describeTrees(trees: readonly TreeRecord[]): string[] {
  return trees.map((t) => `${t.id}:${t.speciesCode ?? '∅'}:${t.dbhCm ?? '∅'}cm${t.heightM ? `:${t.heightM}m` : ''}${t.borderline ? ':limite' : ''}${t.distanceM !== undefined && t.distanceM !== null ? `:dist=${t.distanceM}` : ''}`);
}
