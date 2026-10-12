import type { ReferenceStatus, SourceRef } from '@foret/core-types';
import type { Expr } from '@foret/expression';

/**
 * Architecture des tarifs de cubage. AUCUN tarif réel n'est livré :
 * un tarif n'est utilisable qu'une fois sourcé, testé et passé ACTIVE.
 */

export interface VolumeTariff {
  readonly id: string;
  readonly code: string;
  readonly name: string;
}

export type TariffInputSource = 'tree.dbh_cm' | 'tree.height_m';

export interface TariffRequiredInput {
  /** Nom de variable dans la formule. */
  readonly name: string;
  readonly source: TariffInputSource;
  readonly unit: string;
}

export interface ValidityBound {
  readonly min: number | null;
  readonly max: number | null;
}

export type GeographicScope = { readonly kind: 'national' } | { readonly kind: 'regions'; readonly codes: readonly string[] };

export interface TariffTest {
  readonly inputs: Readonly<Record<string, number>>;
  /** Volume attendu, dans l'unité de sortie du tarif, tel que donné par la source. */
  readonly expected: number;
  readonly tolerance: number;
}

export interface VolumeTariffVersion {
  readonly id: string;
  readonly tariffId: string;
  readonly version: number;
  readonly status: ReferenceStatus;
  readonly requiredInputs: readonly TariffRequiredInput[];
  readonly formula: Expr;
  readonly output: { readonly unit: string; readonly volumeKind: string };
  /** Domaine de validité par variable d'entrée ; toute variable doit y figurer. */
  readonly validityDomain: Readonly<Record<string, ValidityBound>>;
  readonly speciesScope: readonly string[];
  readonly geographicScope: GeographicScope;
  readonly sourceRef: SourceRef | null;
  readonly tests: readonly TariffTest[];
}
