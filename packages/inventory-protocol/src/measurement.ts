/**
 * Étape 5D-D2b.1 — types du protocole de mesure étendu (ADDITIFS, PC-19).
 * Ils décrivent l'instantané d'entrée posé par la base (`inv.measurement_calc_input`, migration 0035) et les résultats
 * du moteur pur `@foret/measurement-engine`. Aucun type existant (InventoryProtocolVersion, SlopeCorrectionMode,
 * BorderlineTreeMode, CalcProtocol…) n'est modifié. Toutes les valeurs numériques sont portées en TEXTE décimal, telles
 * que la base les renvoie : aucune perte, aucune valeur par défaut, aucune catégorie universelle.
 */

export type MeasuredQuantity = 'DIAMETER' | 'CIRCUMFERENCE' | 'UNKNOWN';
export type ThresholdQuantity = 'DIAMETER' | 'CIRCUMFERENCE' | 'CLASS_LABEL';
export type ThresholdOperator = 'GTE' | 'GT' | 'UNKNOWN';
export type RoundingRule = 'NONE' | 'NEAREST' | 'TRUNCATE' | 'CLASS' | 'UNKNOWN';
/** PC-23 : UNSPECIFIED (le protocole ne le dit pas) est distinct de l'UNKNOWN historique. */
export type RoundingTieRule = 'UP' | 'DOWN' | 'UNSPECIFIED';
export type BoundInclusivity = 'INCLUSIVE' | 'EXCLUSIVE' | 'UNKNOWN';
export type HeightStatus = 'NOMINAL' | 'ACTUAL' | 'UNKNOWN';
export type ProfileOrigin = 'DOCUMENTED' | 'HISTORICAL_RECONSTRUCTION';
export type CategoryBasis = 'MEASURED_QUANTITY_ONLY' | 'CONVERTED_VALUE_ALLOWED';
export type ThresholdPopulation = 'ALL_STEMS' | 'LIVE_STEMS' | 'DEAD_STANDING_STEMS' | 'SPECIES_LIST' | 'PLOT_COMPARTMENT' | 'OTHER';

export type MeasurementCalculationKind = 'DIAMETER_FROM_CIRCUMFERENCE' | 'READING_MEAN' | 'THRESHOLD_STATUS' | 'SIZE_CATEGORY';
export type MeasurementValueStatus = 'COMPUTED' | 'NON_EVALUABLE';

/** Motifs NON_EVALUABLE de D2b.1 (§ 11.3, + PC-22 et PC-23). NOT_COMPUTABLE reste le contrat de 4C. */
export const MEASUREMENT_REASON_CODES = [
  'MEASUREMENT_PROFILE_MISSING', 'MEASURED_QUANTITY_UNKNOWN', 'UNIT_UNKNOWN', 'CONVERSION_SOURCE_NOT_CIRCUMFERENCE',
  'THRESHOLD_UNDECLARED', 'THRESHOLD_INFERENCE_NOT_VALIDATED', 'THRESHOLD_OPERATOR_UNKNOWN', 'THRESHOLD_QUANTITY_MISMATCH',
  'THRESHOLD_CLASS_NOT_RESOLVABLE', 'THRESHOLD_POPULATION_UNRESOLVED', 'ROUNDING_RULE_UNKNOWN', 'ROUNDING_TIE_RULE_UNSPECIFIED',
  'CATEGORY_REFERENTIAL_MISSING', 'CLASS_BOUNDARY_RULE_UNKNOWN', 'CATEGORY_QUANTITY_MISMATCH', 'CATEGORY_BOUNDARY_OVERLAP',
  'CATEGORY_NOT_COVERED', 'MEASUREMENT_HEIGHT_UNKNOWN', 'MEASUREMENT_HEIGHT_MISMATCH', 'REFERENCE_HEIGHT_UNKNOWN',
  'CONVERSION_METHOD_NOT_ACTIVE', 'READINGS_INCOMPLETE', 'CLASS_READING_NOT_A_MEASURE',
] as const;
export type MeasurementReasonCode = (typeof MEASUREMENT_REASON_CODES)[number];

export interface MeasurementDetailInput {
  readonly id: string;
  readonly measured_quantity: MeasuredQuantity;
  readonly raw_value: string | null;
  readonly raw_unit: string | null;
  readonly reading_mode: string;
  readonly height_status: HeightStatus;
}
export interface MeasurementTreeInput {
  readonly id: string;
  readonly dbh_cm: string | null;
  readonly dbh_measure_height_m: string | null;
}
export interface MeasurementProfileInput {
  readonly id: string;
  readonly status: string;
  readonly content_hash: string | null;
  readonly origin: ProfileOrigin;
  readonly measured_quantity: MeasuredQuantity;
  readonly nominal_height_status: 'DECLARED' | 'UNKNOWN';
  readonly nominal_height_value: string | null;
  readonly nominal_height_unit: string | null;
  readonly rounding_rule: RoundingRule;
  readonly rounding_resolution_value: string | null;
  readonly rounding_resolution_unit: string | null;
  readonly rounding_tie_rule: RoundingTieRule | null;
  readonly category_selection: 'SELECTED' | 'NONE_DECLARED';
  readonly category_basis: CategoryBasis | null;
}
export interface MeasurementReadingInput {
  readonly index: number;
  readonly value: string;
  readonly unit: string;
}
export interface ThresholdCandidateInput {
  readonly id: string;
  readonly status?: 'INFERRED_PENDING_VALIDATION' | 'VALIDATED' | 'REJECTED';
  readonly quantity: ThresholdQuantity;
  readonly value: string | null;
  readonly unit: string | null;
  readonly class_label: string | null;
  readonly operator: ThresholdOperator;
  readonly population_scope: ThresholdPopulation;
  readonly species_codes: readonly string[] | null;
  readonly compartment_code: string | null;
}
export interface PopulationFactsInput {
  readonly species_code: string | null;
  readonly stem_state: 'live' | 'dead_standing' | null;
  readonly compartment_code: string | null;
}
export interface CategoryDefinitionInput {
  readonly code: string;
  readonly order: number;
  readonly lower: string | null;
  readonly lower_inclusivity: BoundInclusivity | null;
  readonly upper: string | null;
  readonly upper_inclusivity: BoundInclusivity | null;
}
export interface CategoryReferentialInput {
  readonly id: string;
  readonly status: string;
  readonly content_status: 'METADATA_ONLY' | 'DEFINITIONS_LOADED';
  readonly content_hash: string | null;
  readonly reference_quantity: 'DIAMETER' | 'CIRCUMFERENCE';
  readonly reference_unit: string;
  readonly reference_height_status: 'DECLARED' | 'UNKNOWN';
  readonly reference_height_value: string | null;
  readonly reference_height_unit: string | null;
  readonly definitions: readonly CategoryDefinitionInput[];
}

/** Instantané d'entrée, tel que posé par `inv.measurement_calc_input(detail, kind)`. */
export interface MeasurementCalcInput {
  readonly detail: MeasurementDetailInput;
  readonly tree: MeasurementTreeInput;
  readonly profile: MeasurementProfileInput | null;
  /** Facteurs des unités de longueur vers le mètre (ref.unit), en texte. */
  readonly units: Readonly<Record<string, string>>;
  readonly readings?: readonly MeasurementReadingInput[];
  readonly thresholds?: readonly ThresholdCandidateInput[];
  readonly inferences?: readonly ThresholdCandidateInput[];
  readonly population_facts?: PopulationFactsInput;
  readonly referential?: CategoryReferentialInput | null;
  readonly conversion_method?: { readonly code: string; readonly version: string } | null;
}

/** Version de méthode citée par l'exécution (ref.measurement_method_version). */
export interface MeasurementMethodInput {
  readonly id: string;
  readonly method_code: string;
  readonly method_version: string;
  readonly kind: 'CONVERSION' | 'READING_AGGREGATION' | 'THRESHOLD_TEST' | 'CATEGORY_ASSIGNMENT';
  readonly content_status: 'METADATA_ONLY' | 'SPECIFICATION_LOADED';
  readonly lifecycle_status: 'ACTIVE' | 'REPLACED' | 'DEPRECATED';
  readonly assumptions: readonly string[];
}

export type MeasurementResult =
  | {
      readonly status: 'COMPUTED';
      readonly valueNumeric: string | null;
      readonly unitCode: string | null;
      readonly valueCode: string | null;
      readonly intermediates: Readonly<Record<string, string | null>>;
      readonly assumptions: readonly string[];
    }
  | {
      readonly status: 'NON_EVALUABLE';
      readonly reasonCode: MeasurementReasonCode;
      readonly missingCriteria: readonly string[];
      readonly intermediates: Readonly<Record<string, string | null>>;
      readonly assumptions: readonly string[];
    };
