/**
 * Valeur mesurée, calculée ou estimée : jamais de nombre nu dans le domaine.
 * Aucune dépendance à l'horloge : `observedAt` est toujours fourni par l'appelant.
 */

export const PROVENANCES = ['measured', 'calculated', 'estimated', 'default', 'assumed'] as const;
export type Provenance = (typeof PROVENANCES)[number];

export type UncertaintyKind = 'standard_error' | 'standard_deviation' | 'absolute';

export interface Uncertainty {
  readonly kind: UncertaintyKind;
  readonly value: number;
  /** Nombre d'observations ayant servi à l'estimation (ex. nombre de placettes). */
  readonly n?: number;
}

export interface Measure {
  readonly value: number;
  readonly unit: string;
  readonly provenance: Provenance;
  /** Identifiant de méthode ou de formule versionnée (ex. `EF_FIXED_AREA@1`). */
  readonly method?: string;
  readonly uncertainty?: Uncertainty;
  /** Date ISO (AAAA-MM-JJ) fournie par l'appelant. */
  readonly observedAt?: string;
  /** Référence de source (fragment, protocole, typologie…). */
  readonly sourceRef?: string;
}

export function isProvenance(value: unknown): value is Provenance {
  return typeof value === 'string' && (PROVENANCES as readonly string[]).includes(value);
}

export function isFiniteNumber(value: unknown): value is number {
  return typeof value === 'number' && Number.isFinite(value);
}

/**
 * Code interne immuable d'une essence (ref.species.stable_code). Les règles, protocoles,
 * tarifs et inventaires ne référencent jamais un nom affiché, qui peut évoluer.
 */
export type SpeciesStableCode = string;
