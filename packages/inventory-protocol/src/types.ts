import type { ReferenceStatus, SourceRef } from '@foret/core-types';
import type { Expr } from '@foret/expression';

/**
 * Protocole d'inventaire versionné. Une version est figée dès son premier
 * usage : un inventaire ancien se recalcule à l'identique.
 *
 * Aucune valeur par défaut n'est fournie par le code : surfaces, rayons,
 * facteurs relascopiques, classes de diamètre, seuil de recensement et
 * définition de Hdom viennent tous de la version de protocole.
 */

export const SAMPLING_METHODS = ['full_census', 'fixed_area_plot', 'concentric_plot', 'relascope', 'typological', 'custom'] as const;
export type SamplingMethod = (typeof SAMPLING_METHODS)[number];

/** Formules de facteur d'expansion connues du moteur, versionnées. */
export const EXPANSION_FORMULAS = ['EF_FULL_CENSUS', 'EF_FIXED_AREA', 'EF_CONCENTRIC', 'EF_RELASCOPE', 'EF_EXPRESSION', 'EF_NONE_TYPOLOGICAL'] as const;
export type ExpansionFormulaId = (typeof EXPANSION_FORMULAS)[number];

export interface ExpansionFormulaRef {
  readonly id: ExpansionFormulaId;
  readonly version: number;
}

export interface ConcentricRing {
  readonly radiusM: number;
  /** Borne inférieure incluse. */
  readonly dbhMinCm: number;
  /** Borne supérieure exclue ; `null` = classe ouverte. */
  readonly dbhMaxCm: number | null;
}

export type PlotDesign =
  | { readonly kind: 'full_census' }
  | { readonly kind: 'fixed_area_plot'; readonly areaM2?: number; readonly radiusM?: number }
  | { readonly kind: 'concentric_plot'; readonly rings: readonly ConcentricRing[] }
  | { readonly kind: 'relascope'; readonly bafM2Ha: number }
  | { readonly kind: 'typological'; readonly typologyVersionId: string }
  | { readonly kind: 'custom'; readonly description: string };

export interface PlacementRules {
  readonly pattern: 'systematic_grid' | 'random' | 'stratified' | 'subjective' | 'other';
  readonly description: string;
  readonly gridSpacingM?: number;
}

export type SlopeCorrectionMode =
  /** Aucune correction : la surface déclarée est utilisée telle quelle. */
  | 'none'
  /** Les distances sont mesurées à l'horizontale sur le terrain : la surface déclarée est horizontale. */
  | 'horizontal_distances_measured'
  /** Distances mesurées le long de la pente : surface horizontale = surface déclarée × cos(atan(pente/100)). */
  | 'projected_area_cosine';

export type BorderlineTreeMode = 'not_applicable' | 'include' | 'exclude' | 'count_half' | 'distance_check';

export interface BorderlineTreeRule {
  readonly mode: BorderlineTreeMode;
  readonly description?: string;
}

export interface DbhClass {
  readonly code: string;
  /** Borne inférieure incluse, en cm. */
  readonly minCm: number;
  /** Borne supérieure exclue, en cm ; `null` = classe ouverte. */
  readonly maxCm: number | null;
}

export interface DbhClassScheme {
  readonly code: string;
  readonly classes: readonly DbhClass[];
  readonly sourceRef?: SourceRef;
}

export interface HeightMeasurement {
  readonly mode: 'none' | 'all_trees' | 'sample' | 'designated_trees';
  readonly instrument?: string;
  readonly description?: string;
}

/**
 * Définitions de hauteur dominante. Elles varient selon les référentiels :
 * le moteur n'en choisit aucune. Chaque définition est versionnée et sourcée.
 */
export type HdomRule =
  | {
      readonly kind: 'largest_n_per_ha';
      /** Nombre de tiges par hectare retenues (valeur issue de la source de la définition). */
      readonly nPerHa: number;
      readonly rankBy: 'dbh';
      /** `per_plot_mean` : Hdom calculée par placette puis moyenne des placettes ayant des arbres ; `pooled` : sélection sur l'ensemble pondéré. */
      readonly aggregation: 'per_plot_mean' | 'pooled';
      /** `weighted` : le dernier arbre n'est compté que pour la fraction nécessaire ; `whole_only` : il est compté entièrement. */
      readonly partialTree: 'weighted' | 'whole_only';
      /** Si une placette n'atteint pas nPerHa : utiliser les arbres disponibles ou déclarer non calculable. */
      readonly insufficientTrees: 'use_available' | 'not_computable';
    }
  | {
      readonly kind: 'designated_trees';
      /** Moyenne arithmétique des hauteurs des arbres désignés comme dominants sur le terrain. */
      readonly aggregation: 'mean_of_designated';
    };

export interface HdomDefinition {
  readonly code: string;
  readonly version: number;
  readonly rule: HdomRule;
  readonly sourceRef: SourceRef;
}

export interface Criterion {
  readonly code: string;
  readonly label: string;
  readonly description?: string;
}

export type CustomVariableSource =
  | { readonly scope: 'tree'; readonly field: 'dbhCm' | 'heightM' }
  | { readonly scope: 'plot'; readonly field: 'slopePct' }
  | { readonly scope: 'plot_param'; readonly key: string }
  | { readonly scope: 'protocol_constant'; readonly value: number };

export interface CustomVariable {
  readonly name: string;
  readonly source: CustomVariableSource;
  readonly unit: string;
}

export interface CustomExpansion {
  /** Expression qui donne le facteur d'expansion de l'arbre, en tiges/ha. */
  readonly expression: Expr;
  readonly variables: readonly CustomVariable[];
}

/**
 * Estimateur d'inventaire : toujours explicite et versionné. Le moteur
 * n'applique aucun estimateur par défaut.
 *
 * Chaque moteur déclare les types qu'il implémente :
 * - moteur arbre par arbre (@foret/dendro) : `census`, `mean_per_plot`, `typology_assignment` ;
 * - moteur sur comptages (@foret/inventory-engine) : `mean_per_plot`, `area_weighted`
 *   (moyenne pondérée par la surface = rapport Σy/Σa).
 * Les autres (`stratified`, `custom`, et ceux qu'un moteur n'implémente pas) sont refusés au calcul.
 */
export const ESTIMATOR_KINDS = ['census', 'mean_per_plot', 'area_weighted', 'stratified', 'custom', 'typology_assignment'] as const;
export type EstimatorKind = (typeof ESTIMATOR_KINDS)[number];

export type EstimatorWeighting = 'none' | 'equal_plots' | 'plot_area' | 'stratum_area' | 'custom';
export type EmptyPlotTreatment = 'not_applicable' | 'include_as_zero' | 'exclude';
export type QuantityEstimator = 'census_total' | 'mean_of_plot_values' | 'ratio_estimator' | 'from_typology' | 'custom';
export type StandardErrorMethod = 'none' | 'srs_between_plots' | 'stratified' | 'custom';

export interface EstimatorDefinition {
  readonly code: string;
  readonly version: number;
  readonly kind: EstimatorKind;
  readonly weighting: EstimatorWeighting;
  /** Placette vide = placette sans aucun arbre compté après application de la règle des arbres limites. */
  readonly emptyPlots: EmptyPlotTreatment;
  readonly nEstimator: QuantityEstimator;
  readonly gEstimator: QuantityEstimator;
  /** Estimateur des distributions : composition, classes de diamètre, Dm, Dg. */
  readonly distributionEstimator: QuantityEstimator;
  readonly standardError: StandardErrorMethod;
  readonly finitePopulationCorrection: { readonly applied: false } | { readonly applied: true; readonly populationDefinition: string };
  readonly stratification: { readonly kind: 'none' } | { readonly kind: 'strata'; readonly strataDefinitionRef: string };
  readonly sourceRef: SourceRef;
}

export interface InventoryProtocol {
  readonly id: string;
  readonly code: string;
  readonly name: string;
  /** `null` = protocole plateforme. */
  readonly ownerOrganizationId: string | null;
}

export interface InventoryProtocolVersion {
  readonly id: string;
  readonly protocolId: string;
  readonly version: number;
  readonly status: ReferenceStatus;
  readonly samplingMethod: SamplingMethod;
  readonly plotDesign: PlotDesign;
  readonly placementRules: PlacementRules;
  readonly slopeCorrection: SlopeCorrectionMode;
  readonly borderlineTreeRule: BorderlineTreeRule;
  /** Seuil de recensement (cm) fixé par le protocole ; `null` = pas de seuil déclaré. */
  readonly minDbhCm: number | null;
  readonly dbhClasses: DbhClassScheme | null;
  readonly heightMeasurement: HeightMeasurement;
  /** `null` = Hdom non calculable. */
  readonly hdomDefinition: HdomDefinition | null;
  readonly speciesRecorded: { readonly mode: 'all' } | { readonly mode: 'list'; readonly codes: readonly string[] };
  readonly qualityCriteria: readonly Criterion[];
  readonly healthCriteria: readonly Criterion[];
  readonly expansionFormula: ExpansionFormulaRef;
  readonly customExpansion?: CustomExpansion;
  /** Estimateur explicite ; aucun repli implicite. */
  readonly estimator: EstimatorDefinition;
  readonly sourceRef: SourceRef | null;
}
