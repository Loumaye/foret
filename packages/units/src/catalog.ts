/**
 * Catalogue des unités. Chaque unité appartient à une « nature de grandeur »
 * (kind) ; seules les unités d'une même nature sont convertibles entre elles.
 *
 * On raisonne par nature plutôt que par exposants SI : la surface terrière à
 * l'hectare (m²/ha) est sans dimension au sens SI mais ne doit jamais être
 * convertible en pourcentage.
 *
 * Ce catalogue est la source unique : le seed SQL `ref.unit` en est généré.
 */

export const QUANTITY_KINDS = [
  'length',
  'area',
  'volume',
  'stem_density',
  'basal_area_density',
  'volume_density',
  'ratio',
  'angle',
  'slope',
  'time',
  'count',
  'mass_density',
] as const;
export type QuantityKind = (typeof QUANTITY_KINDS)[number];

export interface UnitDef {
  readonly code: string;
  readonly kind: QuantityKind;
  /** Multiplier pour exprimer la valeur dans l'unité canonique de la nature. */
  readonly factorToCanonical: number;
  readonly canonical: boolean;
  readonly label: string;
  readonly symbol: string;
  /**
   * Migration qui insère l'unité dans ref.unit quand ce n'est pas le seed généré 0004b (gelé).
   * Absent : unité du seed 0004b. Le générateur du seed exclut les unités portant ce champ.
   */
  readonly seededBy?: string;
}

const RAD_TO_DEG = 180 / Math.PI;

export const UNITS: readonly UnitDef[] = Object.freeze([
  { code: 'mm', kind: 'length', factorToCanonical: 0.001, canonical: false, label: 'millimètre', symbol: 'mm' },
  { code: 'cm', kind: 'length', factorToCanonical: 0.01, canonical: false, label: 'centimètre', symbol: 'cm' },
  { code: 'm', kind: 'length', factorToCanonical: 1, canonical: true, label: 'mètre', symbol: 'm' },
  { code: 'km', kind: 'length', factorToCanonical: 1000, canonical: false, label: 'kilomètre', symbol: 'km' },

  { code: 'm2', kind: 'area', factorToCanonical: 1, canonical: true, label: 'mètre carré', symbol: 'm²' },
  { code: 'are', kind: 'area', factorToCanonical: 100, canonical: false, label: 'are', symbol: 'a' },
  { code: 'ha', kind: 'area', factorToCanonical: 10000, canonical: false, label: 'hectare', symbol: 'ha' },

  { code: 'dm3', kind: 'volume', factorToCanonical: 0.001, canonical: false, label: 'décimètre cube', symbol: 'dm³' },
  { code: 'm3', kind: 'volume', factorToCanonical: 1, canonical: true, label: 'mètre cube', symbol: 'm³' },

  { code: 'stems_ha', kind: 'stem_density', factorToCanonical: 1, canonical: true, label: 'tiges par hectare', symbol: 'tiges/ha' },
  { code: 'stems_m2', kind: 'stem_density', factorToCanonical: 10000, canonical: false, label: 'tiges par mètre carré', symbol: 'tiges/m²' },

  { code: 'm2_ha', kind: 'basal_area_density', factorToCanonical: 1, canonical: true, label: 'mètres carrés par hectare', symbol: 'm²/ha' },

  { code: 'm3_ha', kind: 'volume_density', factorToCanonical: 1, canonical: true, label: 'mètres cubes par hectare', symbol: 'm³/ha' },

  { code: 'ratio', kind: 'ratio', factorToCanonical: 1, canonical: true, label: 'rapport', symbol: '' },
  { code: 'pct', kind: 'ratio', factorToCanonical: 0.01, canonical: false, label: 'pour cent', symbol: '%' },

  { code: 'deg', kind: 'angle', factorToCanonical: 1, canonical: true, label: 'degré', symbol: '°' },
  { code: 'rad', kind: 'angle', factorToCanonical: RAD_TO_DEG, canonical: false, label: 'radian', symbol: 'rad' },
  { code: 'gon', kind: 'angle', factorToCanonical: 0.9, canonical: false, label: 'grade', symbol: 'gon' },

  { code: 'slope_pct', kind: 'slope', factorToCanonical: 1, canonical: true, label: 'pente en pour cent', symbol: '%' },

  { code: 'year', kind: 'time', factorToCanonical: 1, canonical: true, label: 'année', symbol: 'an' },

  { code: 'count', kind: 'count', factorToCanonical: 1, canonical: true, label: 'nombre', symbol: '' },
  // Masse volumique (densité apparente des sols). Ajoutée par la migration 0024 (5D-C2b2a), hors seed 0004b.
  { code: 'g_cm3', kind: 'mass_density', factorToCanonical: 1, canonical: true, label: 'gramme par centimètre cube', symbol: 'g/cm³', seededBy: '0024_safe_pedo_references' },
] satisfies UnitDef[]);

const BY_CODE: ReadonlyMap<string, UnitDef> = new Map(UNITS.map((u) => [u.code, u]));

export function getUnit(code: string): UnitDef | undefined {
  return BY_CODE.get(code);
}

export function unitsOfKind(kind: QuantityKind): readonly UnitDef[] {
  return UNITS.filter((u) => u.kind === kind);
}

export function canonicalUnit(kind: QuantityKind): UnitDef {
  const u = UNITS.find((x) => x.kind === kind && x.canonical);
  if (u === undefined) throw new Error(`Catalogue incohérent : pas d'unité canonique pour ${kind}`);
  return u;
}
