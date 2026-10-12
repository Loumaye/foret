/**
 * 5D-C2d — types de la restitution métier pédologique (lecture seule).
 * Entrée : l'export produit par tooling/pedo/export-restitution.sql (rôle foret_app, RLS), tel quel.
 * Sortie : une vue typée pour un gestionnaire forestier, qui conserve les statuts techniques exacts de la base.
 * Les nombres restent des textes décimaux tels que PostgreSQL les rend : aucun arrondi, aucun zéro par défaut.
 */

export type Json = null | boolean | number | string | readonly Json[] | { readonly [k: string]: Json };

/** Relevé topographique (core.site_topography_observation, 0022), toutes versions. */
export interface TopographyRecord {
  readonly id: string;
  readonly lineageId: string;
  readonly supersedesId: string | null;
  readonly supersedeReason: string | null;
  readonly supersededAt: string | null;
  readonly recordedAt: string;
  readonly recordedByName: string | null;
  readonly sourceKind: string;
  readonly sourceLocator: string | null;
  readonly hasSourceAttachment: boolean;
  readonly recordNumberAsWritten: string | null;
  readonly locationAsWritten: string | null;
  readonly observedOn: string | null;
  readonly dateAsWritten: string | null;
  readonly authorAsWritten: string | null;
  readonly managementUnitCode: string | null;
  readonly managementUnitVersionNo: number | null;
  readonly fieldVisitId: string | null;
  readonly visitRevisionNo: number | null;
  readonly visitObservedOn: string | null;
  readonly visitObserverAsWritten: string | null;
  readonly soilObservationId: string | null;
  readonly slopeValue: string | null;
  readonly slopeUnit: string | null;
  readonly slopeMethod: string | null;
  readonly altitudeValue: string | null;
  readonly altitudeUnit: string | null;
  readonly altitudeMethod: string | null;
  readonly aspectAsWritten: string | null;
  readonly aspectAzimuthValue: string | null;
  readonly aspectAzimuthUnit: string | null;
  readonly slopePositionAsWritten: string | null;
  readonly topographicPositionAsWritten: string | null;
  readonly geologyAsWritten: string | null;
  readonly remarksRaw: string | null;
  readonly confidence: string;
}

/** Observation de sol (core.soil_observation, 0022), toutes versions. */
export interface SoilObservationRecord {
  readonly id: string;
  readonly lineageId: string;
  readonly supersedesId: string | null;
  readonly supersedeReason: string | null;
  readonly supersededAt: string | null;
  readonly recordedAt: string;
  readonly recordedByName: string | null;
  readonly sourceKind: string;
  readonly sourceLocator: string | null;
  readonly hasSourceAttachment: boolean;
  readonly labelAsWritten: string | null;
  readonly observationType: string;
  readonly observationTypeAsWritten: string | null;
  readonly observedOn: string | null;
  readonly dateAsWritten: string | null;
  readonly operatorAsWritten: string | null;
  readonly managementUnitCode: string | null;
  readonly managementUnitVersionNo: number | null;
  readonly fieldVisitId: string | null;
  readonly visitRevisionNo: number | null;
  readonly visitObservedOn: string | null;
  readonly visitObserverAsWritten: string | null;
  readonly observedDepthStatus: string;
  readonly observedDepthValue: string | null;
  readonly observedDepthUnit: string | null;
  readonly stoppingReason: string | null;
  readonly stoppingReasonAsWritten: string | null;
  readonly waterTableStatus: string;
  readonly waterTableDepthValue: string | null;
  readonly waterTableDepthUnit: string | null;
  readonly litterAsWritten: string | null;
  readonly humusAsWritten: string | null;
  readonly classificationAsWritten: string | null;
  readonly classificationSourceAsWritten: string | null;
  readonly remarksRaw: string | null;
  readonly confidence: string;
}

/** Horizon (core.soil_horizon, 0022), toutes versions. */
export interface HorizonRecord {
  readonly id: string;
  readonly lineageId: string;
  readonly soilObservationId: string;
  readonly parentLineageId: string;
  readonly supersedesId: string | null;
  readonly supersedeReason: string | null;
  readonly supersededAt: string | null;
  readonly horizonOrder: number;
  readonly upperDepthValue: string | null;
  readonly lowerDepthValue: string | null;
  readonly depthUnit: string | null;
  readonly lowerBoundaryStatus: string;
  readonly horizonCodeAsWritten: string | null;
  readonly colorAsWritten: string | null;
  readonly munsellCode: string | null;
  readonly textureAsWritten: string | null;
  readonly textureMethod: string;
  readonly structureAsWritten: string | null;
  readonly coarseFragmentsAsWritten: string | null;
  readonly coarseFragmentsValue: string | null;
  readonly coarseFragmentsUnit: string | null;
  readonly coarseFragmentsBasis: string | null;
  readonly rootPresence: string;
  readonly carbonateStatus: string;
  readonly moistureAsWritten: string | null;
  readonly notesRaw: string | null;
  readonly confidence: string;
}

/** Valeur calculée (core.pedo_calculated_value, 0023 + 0026) avec son exécution et sa méthode, toutes versions. */
export interface CalculatedValueRecord {
  readonly id: string;
  readonly lineageId: string;
  readonly quantity: string;
  readonly sourceEntity: string;
  readonly sourceRecordId: string;
  readonly sourceLineageId: string;
  readonly sourceIsCurrent: boolean;
  readonly valueStatus: string;
  readonly valueNumeric: string | null;
  readonly unitCode: string | null;
  readonly reasonCode: string | null;
  readonly missingCriteria: readonly string[];
  readonly inputsSnapshot: Json;
  readonly inputsHash: string | null;
  readonly intermediates: Json;
  readonly assumptions: readonly string[];
  readonly calculationContext: Json;
  readonly calculationFingerprint: string | null;
  readonly supersedesId: string | null;
  readonly supersedeReason: string | null;
  readonly supersededAt: string | null;
  readonly recordedAt: string;
  readonly run: { readonly id: string; readonly runAt: string; readonly engineName: string; readonly engineVersion: string; readonly parameters: Json };
  readonly method: {
    readonly code: string; readonly version: string; readonly title: string; readonly kind: string;
    readonly contentStatus: string; readonly lifecycleStatus: string; readonly replacedBy: string | null;
  };
}

export interface RestitutionExport {
  readonly spec: string;
  readonly propertyVisible: boolean;
  readonly property: { readonly id: string; readonly name: string } | null;
  readonly topography: readonly TopographyRecord[];
  readonly soilObservations: readonly SoilObservationRecord[];
  readonly horizons: readonly HorizonRecord[];
  readonly values: readonly CalculatedValueRecord[];
}

// ---------------------------------------------------------------- Vue de restitution

/** ACTIVE : version en vigueur ; HISTORICAL : version close par une correction (conservée, jamais effacée). */
export type RecordState = 'ACTIVE' | 'HISTORICAL';

/**
 * État du calcul pour un point de relevé, sans rien recalculer :
 *  - UP_TO_DATE : des résultats actifs existent et proviennent de la version en vigueur du relevé ;
 *  - SOURCE_CORRECTED_NOT_RECALCULATED : le relevé a été corrigé depuis ; les résultats actifs portent sur une version close ;
 *  - NOT_CALCULATED : aucun résultat actif (le calcul n'a pas été lancé) ; rien n'est affiché à la place ;
 *  - NO_ACTIVE_VERSION : aucune version en vigueur visible (situation anormale, restituée telle quelle).
 */
export type CalculationState = 'UP_TO_DATE' | 'SOURCE_CORRECTED_NOT_RECALCULATED' | 'NOT_CALCULATED' | 'NO_ACTIVE_VERSION';

export interface Labelled {
  readonly code: string | null;
  readonly label: string;
}

export interface Provenance {
  readonly sourceKind: Labelled;
  readonly sourceLocator: string | null;
  readonly hasSourceAttachment: boolean;
  readonly recordedAt: string;
  readonly recordedByName: string | null;
  readonly observedOn: string | null;
  readonly dateAsWritten: string | null;
  readonly authorAsWritten: string | null;
  readonly managementUnit: string | null;
  readonly visit: { readonly id: string; readonly revisionNo: number | null; readonly observedOn: string | null; readonly observerAsWritten: string | null } | null;
  readonly confidence: Labelled;
}

export interface TopographyVersionView {
  readonly versionNo: number;
  readonly id: string;
  readonly state: RecordState;
  readonly supersedesId: string | null;
  readonly correctionReason: string | null;
  readonly supersededAt: string | null;
  readonly provenance: Provenance;
  readonly recordNumberAsWritten: string | null;
  readonly locationAsWritten: string | null;
  /** Pente brute telle qu'enregistrée : valeur en texte, unité et méthode de mesure d'origine. */
  readonly slope: { readonly valueAsRecorded: string | null; readonly unit: Labelled; readonly measurementMethod: Labelled; readonly display: string };
  readonly otherRaw: readonly { readonly label: string; readonly value: string }[];
  readonly soilObservationId: string | null;
}

export interface ResultView {
  readonly id: string;
  readonly state: RecordState;
  readonly quantity: Labelled;
  /** Statut technique exact de la base (COMPUTED, NON_EVALUABLE, PARTIAL_RESULT) et libellé métier. */
  readonly status: Labelled;
  /** Valeur en texte telle qu'enregistrée (numeric(14,4)) ; null si non évaluable : jamais remplacée par zéro. */
  readonly valueAsRecorded: string | null;
  readonly unit: Labelled;
  readonly display: string;
  readonly precision: string | null;
  readonly reason: Labelled | null;
  readonly missingCriteria: readonly string[];
  readonly method: {
    readonly code: string; readonly version: string; readonly title: string;
    readonly contentStatus: string; readonly lifecycleStatus: string; readonly replacedBy: string | null; readonly label: string;
  };
  readonly engine: { readonly name: string; readonly version: string };
  readonly run: { readonly id: string; readonly runAt: string; readonly parameters: Json };
  readonly source: {
    readonly entity: string; readonly recordId: string; readonly lineageId: string; readonly versionNo: number | null; readonly isCurrent: boolean;
    readonly valueAsRecorded: string | null; readonly unitAsRecorded: string | null; readonly measurementMethod: string | null;
  };
  readonly conversion: string | null;
  readonly calculationContext: Json;
  readonly inputsHash: string | null;
  readonly calculationFingerprint: string | null;
  readonly supersedesId: string | null;
  readonly correctionReason: string | null;
  readonly supersededAt: string | null;
  readonly recordedAt: string;
}

export interface TopographyPointView {
  readonly lineageId: string;
  readonly currentId: string | null;
  readonly versions: readonly TopographyVersionView[];
  readonly calculationState: Labelled & { readonly code: CalculationState };
  readonly activeResults: readonly ResultView[];
  readonly historicalResults: readonly ResultView[];
}

export interface HorizonView {
  readonly id: string;
  readonly state: RecordState;
  readonly order: number;
  readonly depth: string;
  readonly raw: readonly { readonly label: string; readonly value: string }[];
  readonly correctionReason: string | null;
}

export interface SoilObservationVersionView {
  readonly versionNo: number;
  readonly id: string;
  readonly state: RecordState;
  readonly correctionReason: string | null;
  readonly supersededAt: string | null;
  readonly provenance: Provenance;
  readonly observationType: Labelled;
  readonly labelAsWritten: string | null;
  readonly raw: readonly { readonly label: string; readonly value: string }[];
  readonly horizons: readonly HorizonView[];
}

export interface SoilObservationPointView {
  readonly lineageId: string;
  readonly currentId: string | null;
  readonly versions: readonly SoilObservationVersionView[];
}

export interface PedoRestitution {
  readonly spec: 'pedo-restitution/1';
  readonly readOnly: true;
  readonly property: { readonly id: string; readonly name: string };
  readonly notices: readonly string[];
  readonly topographyPoints: readonly TopographyPointView[];
  readonly soilObservationPoints: readonly SoilObservationPointView[];
  readonly counts: {
    readonly topographyPoints: number; readonly topographyVersions: number; readonly soilObservationPoints: number;
    readonly activeResults: number; readonly historicalResults: number; readonly nonEvaluableActive: number;
  };
}

export type RestitutionOutcome =
  | { readonly status: 'OK'; readonly restitution: PedoRestitution }
  | { readonly status: 'PROPERTY_NOT_ACCESSIBLE'; readonly message: string };
