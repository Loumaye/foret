import type { QuantityKind } from './catalog.ts';

/**
 * Catalogue des métriques dendrométriques : nature de grandeur et unité
 * canonique. Aucune valeur, aucun seuil : uniquement des définitions de
 * variables. Source unique du seed SQL `ref.metric`.
 */
export interface MetricDef {
  readonly code: string;
  readonly kind: QuantityKind;
  readonly canonicalUnit: string;
  readonly label: string;
}

export const METRICS: readonly MetricDef[] = Object.freeze([
  { code: 'n_ha', kind: 'stem_density', canonicalUnit: 'stems_ha', label: 'Nombre de tiges à l’hectare' },
  { code: 'g_ha', kind: 'basal_area_density', canonicalUnit: 'm2_ha', label: 'Surface terrière à l’hectare' },
  { code: 'v_ha', kind: 'volume_density', canonicalUnit: 'm3_ha', label: 'Volume à l’hectare' },
  { code: 'dm', kind: 'length', canonicalUnit: 'cm', label: 'Diamètre moyen arithmétique à 1,30 m' },
  { code: 'dg', kind: 'length', canonicalUnit: 'cm', label: 'Diamètre quadratique moyen à 1,30 m' },
  { code: 'hdom', kind: 'length', canonicalUnit: 'm', label: 'Hauteur dominante (selon définition du protocole)' },
  { code: 'hm', kind: 'length', canonicalUnit: 'm', label: 'Hauteur moyenne des arbres mesurés' },
  { code: 'share_n', kind: 'ratio', canonicalUnit: 'ratio', label: 'Part en nombre de tiges' },
  { code: 'share_g', kind: 'ratio', canonicalUnit: 'ratio', label: 'Part en surface terrière' },
  { code: 'area', kind: 'area', canonicalUnit: 'ha', label: 'Surface' },
] satisfies MetricDef[]);

export function getMetric(code: string): MetricDef | undefined {
  return METRICS.find((m) => m.code === code);
}
