import { compareStrings, computed, notComputable, stableSum, type Measure, type Outcome } from '@foret/core-types';
import { evaluateTreeVolume, selectTariff, type VolumeTariffVersion } from '@foret/volume-tariff';
import type { TreeRecord, WeightedTree } from './types.ts';

/**
 * Volume à l'hectare par tarif sourcé et ACTIVE uniquement. Sans tarif adapté
 * pour une essence présente : NO_ACTIVE_TARIFF, jamais de repli.
 */
export function computeVolume(
  trees: readonly WeightedTree[],
  plotIds: readonly string[],
  volume: { readonly tariffs: readonly VolumeTariffVersion[]; readonly regionCode: string | null } | undefined,
  observedAt?: string,
): Outcome<Measure> {
  const make = (value: number, method: string): Outcome<Measure> => {
    const m: { value: number; unit: string; provenance: 'calculated'; method: string; observedAt?: string } = { value, unit: 'm3_ha', provenance: 'calculated', method };
    if (observedAt !== undefined) m.observedAt = observedAt;
    return computed(m);
  };
  if (trees.length === 0) return make(0, 'V_HA[NO_TREES]');
  const species = [...new Set(trees.map((t) => t.speciesCode))].sort(compareStrings);
  if (volume === undefined || volume.tariffs.length === 0) return notComputable('NO_ACTIVE_TARIFF', species.map((s) => `tariff.${s}`));

  const bySpecies = new Map<string, VolumeTariffVersion>();
  const noTariff: string[] = [];
  const ambiguous: string[] = [];
  for (const s of species) {
    const sel = selectTariff(volume.tariffs, { speciesCode: s, regionCode: volume.regionCode });
    if (sel.status === 'SELECTED') bySpecies.set(s, sel.version);
    else if (sel.status === 'AMBIGUOUS_TARIFF') ambiguous.push(s);
    else noTariff.push(s);
  }
  if (noTariff.length > 0) return notComputable('NO_ACTIVE_TARIFF', noTariff.map((s) => `tariff.${s}`));
  if (ambiguous.length > 0) return notComputable('AMBIGUOUS_TARIFF', ambiguous.map((s) => `tariff.${s}`));

  const perPlot = new Map<string, number[]>();
  for (const id of plotIds) perPlot.set(id, []);
  const outOfDomain: string[] = [];
  const missingInputs: string[] = [];
  for (const t of [...trees].sort((a, b) => compareStrings(a.treeId, b.treeId))) {
    const version = bySpecies.get(t.speciesCode);
    if (version === undefined) continue;
    const tree: Pick<TreeRecord, 'dbhCm' | 'heightM'> = { dbhCm: t.dbhCm, heightM: t.heightM };
    const r = evaluateTreeVolume(version, tree);
    if (r.status === 'OK') perPlot.get(t.plotId)?.push(t.expansionFactor * r.volumeM3);
    else if (r.status === 'OUT_OF_VALIDITY_DOMAIN') outOfDomain.push(t.treeId);
    else missingInputs.push(t.treeId);
  }
  if (outOfDomain.length > 0) return notComputable('TREE_OUT_OF_TARIFF_DOMAIN', outOfDomain.map((id) => `trees.${id}`));
  if (missingInputs.length > 0) return notComputable('TARIFF_INPUT_MISSING', missingInputs.map((id) => `trees.${id}`));
  const totals = [...perPlot.keys()].sort(compareStrings).map((k) => stableSum(perPlot.get(k) ?? []));
  const v = stableSum(totals) / totals.length;
  const ids = [...new Set([...bySpecies.values()].map((x) => `${x.id}@${x.version}`))].sort(compareStrings).join(',');
  return make(v, `V_HA[${ids}]`);
}
