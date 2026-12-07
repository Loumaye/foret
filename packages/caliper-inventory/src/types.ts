/**
 * 5D-D2c.1 — types de l'inventaire au compas forestier.
 *
 * Trois objets restent distincts : l'observation brute (CaliperTree, telle que relevée), le calcul (NormalizedTree,
 * résultats agrégés) et toute interprétation ou décision humaine (hors de ce paquet). Aucune valeur par défaut :
 * hauteur de référence, seuil de précomptage, schéma de classes, surfaces et estimateur viennent de l'appelant
 * (protocole, profil de mesure D2b.1, placettes) ; leur absence produit NON_EVALUABLE avec motif.
 */
import type { DbhClassScheme, EstimatorStructure } from '@foret/inventory-protocol';

export const CALIPER_ENGINE = { name: '@foret/caliper-inventory', version: '5d-d2c.lot-d.1' } as const;
export const CALIPER_INPUT_SPEC = 'caliper-inventory-input/1';

/**
 * Diamètre tel qu'observé.
 * - MEASURED : diamètre lu au compas, en cm ;
 * - CONVERTED_FROM_CIRCUMFERENCE : résultat d'un calcul D2b.1 (d = c / π) ; la référence du calcul est obligatoire ;
 * - CLASS_READING : seule une classe a été lue (jamais une mesure) ;
 * - NONE : aucun diamètre relevé.
 */
export type DiameterObservation =
  | { readonly kind: 'MEASURED'; readonly valueCm: number }
  | { readonly kind: 'CONVERTED_FROM_CIRCUMFERENCE'; readonly valueCm: number; readonly circumferenceCm: number; readonly conversionRef: string }
  | { readonly kind: 'CLASS_READING'; readonly classCode: string }
  | { readonly kind: 'NONE' };

/**
 * Hauteur de mesure du diamètre : NOMINAL = à la hauteur nominale du protocole ; ACTUAL = hauteur réelle relevée.
 * Lot C (D2C-D2) : `exceptionReason` = motif du déplacement du point de mesure tel que relevé (détail D2b.1 :
 * `non_standard_reason`) ; il ne rend le diamètre utilisable que si une règle d'exception du protocole le prévoit.
 */
export type MeasurementHeight =
  | { readonly status: 'NOMINAL' }
  | { readonly status: 'ACTUAL'; readonly valueM: number; readonly exceptionReason?: HeightExceptionReason }
  | { readonly status: 'UNKNOWN' };

export type HeightExceptionReason = 'FORK' | 'DEFECT_AT_HEIGHT' | 'OTHER';
/** Usages d'un diamètre relevé hors hauteur nominale qu'une règle de protocole peut couvrir. */
export type DiameterUse = 'POPULATION' | 'CLASS' | 'BASAL_AREA' | 'VOLUME';

/**
 * Lot C (D2C-D2) : règle d'exception d'un protocole DOCUMENTÉ (référence obligatoire) : pour un motif donné et une hauteur
 * réelle comprise entre deux bornes (incluses), le diamètre relevé est accepté TEL QUEL pour les usages listés. Aucune
 * correction de hauteur n'est appliquée ; tout usage non listé reste bloqué. Sans règle : comportement strict.
 */
export interface HeightExceptionRule {
  readonly ref: string;
  readonly reason: HeightExceptionReason;
  readonly minHeightM: number;
  readonly maxHeightM: number;
  readonly appliesTo: readonly DiameterUse[];
}

/**
 * Lot C (D2C-D13) : arbre signalé comme limite et DÉCISION du forestier selon le protocole retenu. Aucune décision n'est
 * inventée : un arbre limite sans décision a une appartenance non résolue ; un arbre EXCLU n'entre pas dans la population.
 */
export interface BorderlineDecision {
  readonly status: 'PROTOCOL_LIMIT_TREE' | 'RELASCOPE_TANGENT' | 'FIXED_RADIUS_BOUNDARY';
  readonly decision: 'RETAINED' | 'EXCLUDED' | null;
  /** Règle d'arbre limite du protocole appliquée (référence) ; obligatoire avec une décision. */
  readonly ruleRef: string | null;
  readonly justification: string | null;
}

// ---------------------------------------------------------------- lot D — Q-T3 : mesures supplémentaires et provenance
/**
 * Provenance d'une mesure (Q-T3) : mesurée sur le terrain, estimée, calculée ou importée. Jamais déduite par le code ;
 * une valeur sans provenance déclarée reste « UNDECLARED » (cas des relevés antérieurs au lot D).
 */
export const MEASUREMENT_PROVENANCES = ['FIELD_MEASURED', 'ESTIMATED', 'CALCULATED', 'IMPORTED'] as const;
export type MeasurementProvenance = (typeof MEASUREMENT_PROVENANCES)[number];

/**
 * Traçabilité d'une mesure : provenance, méthode (obligatoire pour ESTIMATED et CALCULATED : comment la valeur a été
 * obtenue) et référence de la source (obligatoire pour IMPORTED : fichier, document ou lot d'import).
 */
export interface ProvenanceRecord {
  readonly provenance: MeasurementProvenance;
  readonly method: string | null;
  readonly sourceRef: string | null;
}

/**
 * Définition de la découpe d'une hauteur de découpe ou marchande, telle que relevée : diamètre fin bout (cm) ou critère
 * écrit (« hauteur marchande » au sens du relevé). Aucune équivalence n'est supposée entre deux définitions différentes.
 */
export type CutDefinition =
  | { readonly kind: 'TOP_DIAMETER'; readonly valueCm: number }
  | { readonly kind: 'DESCRIBED'; readonly description: string };

/** Hauteur de découpe ou hauteur marchande (m), avec sa définition de découpe et sa provenance. */
export interface CutHeightObservation extends ProvenanceRecord { readonly valueM: number; readonly cut: CutDefinition }
/** Circonférence (cm) réellement mesurée, à la hauteur réelle de mesure (m) : aucune hauteur n'est supposée. */
export interface CircumferenceObservation extends ProvenanceRecord { readonly valueCm: number; readonly heightM: number }
/** Décroissance métrique (DMM), en cm de diamètre par m de longueur. */
export interface DmmObservation extends ProvenanceRecord { readonly valueCmPerM: number }

/**
 * Lot D (Q-T3) : données dendrométriques facultatives d'un arbre. Elles ne sont jamais exigées pour un inventaire au compas
 * ordinaire ; seule une méthode de cubage qui en a besoin les rend obligatoires (@foret/cubage).
 * - `totalHeight` : provenance de la hauteur totale `CaliperTree.totalHeightM` (la valeur reste dans `totalHeightM`) ;
 * - `cutHeight`, `circumference`, `dmm` : valeurs et provenance.
 */
export interface SupplementaryMeasurements {
  readonly totalHeight?: ProvenanceRecord;
  readonly cutHeight?: CutHeightObservation;
  readonly circumference?: CircumferenceObservation;
  readonly dmm?: DmmObservation;
}

export interface CaliperTree {
  readonly id: string;
  /** Placette d'appartenance ; `null` pour un inventaire en plein. */
  readonly plotId: string | null;
  /** Code d'essence du référentiel ; `null` = essence non relevée. */
  readonly speciesCode: string | null;
  readonly diameter: DiameterObservation;
  readonly measurementHeight: MeasurementHeight;
  /** Hauteur totale mesurée (m) ; `null` = non mesurée (jamais estimée ici). */
  readonly totalHeightM: number | null;
  /** Lot C : arbre limite et décision (absent = arbre non signalé comme limite, retenu tel que relevé). */
  readonly borderline?: BorderlineDecision;
  /** Lot D (Q-T3) : mesures supplémentaires et provenance (absent = aucune ; l'empreinte des relevés antérieurs est inchangée). */
  readonly supplementary?: SupplementaryMeasurements;
}

/** Seuil de précomptage déclaré par le protocole ou le profil de mesure (D2b.1). */
export type PrecountThreshold =
  | { readonly status: 'DECLARED'; readonly valueCm: number; readonly operator: 'GTE' | 'GT'; readonly sourceRef: string }
  | { readonly status: 'UNDECLARED' };

/** Base de la surface d'une placette : seule une surface horizontale permet l'extrapolation (pente : D2b.3). */
export type AreaBasis = 'HORIZONTAL' | 'ALONG_SLOPE_UNCORRECTED' | 'UNKNOWN';

export interface FixedAreaPlot {
  readonly id: string;
  /** Surface de la placette (ha) ; `null` = inconnue. */
  readonly areaHa: number | null;
  readonly areaBasis: AreaBasis;
}

export type SamplingDesign =
  | { readonly kind: 'full_census'; readonly inventoriedAreaHa: number | null; readonly areaBasis: AreaBasis }
  | { readonly kind: 'fixed_area_plot'; readonly plots: readonly FixedAreaPlot[]; readonly estimator: { readonly ref: string; readonly structure: EstimatorStructure } | null }
  | { readonly kind: 'other'; readonly description: string };

/**
 * Convention explicite de diamètre représentatif par classe (au sens de 4C : `ref.dbh_class_convention`) : seule voie
 * pour obtenir une surface terrière à partir d'une lecture de classe. Toujours tracée et signalée comme approximation.
 */
export interface RepresentativeDiameterConvention {
  readonly ref: string;
  readonly status: 'ACTIVE' | 'DRAFT' | 'ARCHIVED';
  readonly schemeCode: string;
  readonly representativeCm: Readonly<Record<string, number>>;
}

export interface CaliperInventoryInput {
  /** Identification du relevé (campagne, peuplement / unité) : provenance, incluse dans l'empreinte. */
  readonly inventoryRef: { readonly campaign: string; readonly stand: string | null; readonly protocol: string };
  readonly speciesCatalog: readonly string[];
  readonly design: SamplingDesign;
  readonly threshold: PrecountThreshold;
  /** Hauteur nominale de mesure du diamètre déclarée (m) ; `null` = non déclarée. */
  readonly nominalMeasurementHeightM: number | null;
  readonly classScheme: DbhClassScheme | null;
  readonly representativeConvention: RepresentativeDiameterConvention | null;
  readonly trees: readonly CaliperTree[];
  /** Lot C : règles d'exception de hauteur de mesure du protocole (absent ou vide = aucune exception admise). */
  readonly heightExceptionRules?: readonly HeightExceptionRule[];
}

export type SpeciesGroup =
  | { readonly kind: 'SPECIES'; readonly code: string }
  | { readonly kind: 'SPECIES_MISSING' }
  | { readonly kind: 'SPECIES_UNKNOWN'; readonly raw: string };

export type DiameterOrigin = 'MEASURED' | 'CONVERTED_FROM_CIRCUMFERENCE' | 'CLASS_REPRESENTATIVE';

export type Availability<T> = ({ readonly status: 'AVAILABLE' } & T) | { readonly status: 'NOT_AVAILABLE'; readonly reason: string };

/** Arbre après contrôle : toutes les déductions sont explicites, l'observation brute n'est pas modifiée. */
export interface NormalizedTree {
  readonly id: string;
  readonly plotId: string | null;
  readonly species: SpeciesGroup;
  /** Appartenance à la population inventoriée (seuil de précomptage). */
  readonly population: 'IN' | 'BELOW_THRESHOLD' | 'UNRESOLVED' | 'EXCLUDED_BY_PROTOCOL';
  readonly populationReason: string | null;
  /** Diamètre à la hauteur de référence, utilisable pour G, les classes et le cubage. */
  readonly dbh: Availability<{ readonly valueCm: number; readonly origin: DiameterOrigin; readonly approximation: boolean; readonly ref: string | null }>;
  readonly dbhClass: Availability<{ readonly code: string; readonly basis: 'CLASSIFIED_FROM_DIAMETER' | 'READ_AS_CLASS' }>;
  readonly basalAreaM2: Availability<{ readonly value: number; readonly approximation: boolean }>;
  readonly totalHeightM: number | null;
  /** Lot C : diamètre relevé hors hauteur nominale, accepté par une règle d'exception (usages couverts) ; `null` sinon. */
  readonly measurementException: { readonly ruleRef: string; readonly reason: HeightExceptionReason; readonly actualHeightM: number; readonly appliesTo: readonly DiameterUse[] } | null;
  /** Lot D (Q-T3) : mesures supplémentaires transmises telles que relevées (présentes seulement si relevées). */
  readonly supplementary?: SupplementaryMeasurements;
}

export type GroupKey =
  | { readonly kind: 'total' }
  | { readonly kind: 'species'; readonly key: string }
  | { readonly kind: 'class'; readonly code: string }
  | { readonly kind: 'species_class'; readonly key: string; readonly code: string };

export type CaliperMetric =
  | 'recorded_count'
  | 'n'
  | 'g'
  | 'sample_dm'
  | 'sample_dg'
  | 'sample_dbh_min'
  | 'sample_dbh_max'
  | 'n_ha'
  | 'g_ha'
  | 'dg_ha';

export interface EstimateUncertainty {
  readonly status: 'computed' | 'not_computed' | 'not_applicable';
  readonly standardError?: number;
  readonly method?: string;
  readonly reason?: string;
}

export type CaliperValue =
  | {
      readonly status: 'COMPUTED';
      readonly value: number;
      readonly unit: string;
      readonly method: string;
      readonly approximation: boolean;
      readonly uncertainty: EstimateUncertainty;
      readonly provenance: Readonly<Record<string, unknown>>;
    }
  | { readonly status: 'NON_EVALUABLE'; readonly reason: string; readonly missing: readonly string[] };

export interface CaliperRow {
  readonly metric: CaliperMetric;
  readonly group: GroupKey;
  readonly value: CaliperValue;
}

/** Contexte d'extrapolation à l'hectare, réutilisé tel quel par le cubage (aucune règle dupliquée). */
export type PerHaContext =
  | { readonly status: 'AVAILABLE'; readonly kind: 'full_census'; readonly areaHa: number; readonly method: string }
  | {
      readonly status: 'AVAILABLE';
      readonly kind: 'plots';
      readonly estimatorKind: 'ratio' | 'mean';
      readonly estimatorRef: string;
      readonly withSe: boolean;
      readonly plots: readonly { readonly id: string; readonly areaHa: number }[];
      readonly method: string;
    }
  | { readonly status: 'NOT_AVAILABLE'; readonly reason: string; readonly missing: readonly string[] };

export interface CaliperIssue {
  readonly code: string;
  readonly severity: 'blocking' | 'warning' | 'info';
  readonly message: string;
  readonly path?: string;
}

export type CaliperResult =
  | {
      readonly status: 'COMPUTED';
      readonly engine: typeof CALIPER_ENGINE;
      readonly inputsHash: string;
      readonly design: SamplingDesign['kind'];
      readonly trees: readonly NormalizedTree[];
      readonly rows: readonly CaliperRow[];
      readonly perHa: PerHaContext;
      readonly issues: readonly CaliperIssue[];
    }
  | { readonly status: 'INVALID'; readonly engine: typeof CALIPER_ENGINE; readonly issues: readonly CaliperIssue[] };
