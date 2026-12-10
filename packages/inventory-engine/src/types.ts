/**
 * Types de l'étape 4C.
 * - RawCampaignExport : ce que l'orchestrateur lit en base (identifiants, auteurs, dates compris).
 * - CalcInput : contenu métier canonique — seul objet lu par le moteur, seul objet haché.
 *   Aucun UUID, auteur ni date : ils vont dans le ProvenanceSnapshot.
 * - ResultRow : une ligne de résultat (placette ou strate), avec méthode, provenance, couverture, incertitude.
 */

export type CoveragePolicy = 'strict' | 'usable_plots_only';

// ---------------------------------------------------------------- export brut (orchestrateur → constructeur)
export interface RawDecision {
  readonly id: string; readonly aspect: string; readonly value: string; readonly note: string; readonly decidedBy: string; readonly decidedAt: string;
  /** `human_decision` ou `inferred_from_source` (preuve dans `evidence`) ; hors empreinte (seule la valeur est hachée). */
  readonly basis?: string; readonly evidence?: unknown;
}
export interface RawProtocolVersion {
  readonly id: string; readonly code: string; readonly version: number; readonly contentHash: string;
  readonly measurementMode: string; readonly samplingMethod: string; readonly slopeCorrection: string; readonly areaFractionSemantics: string;
  readonly heightMeasurement: string; readonly dbhClassSchemeId: string | null; readonly decisions: readonly RawDecision[];
}
export interface RawScheme { readonly id: string; readonly code: string; readonly version: number; readonly contentHash: string; readonly classes: readonly { readonly id: string; readonly label: string; readonly sortOrder: number }[] }
export interface RawConvention {
  readonly id: string; readonly code: string; readonly version: number; readonly contentHash: string; readonly schemeId: string;
  readonly representativeRule: string; readonly validatedBy: string; readonly validatedAt: string;
  readonly values: readonly { readonly classId: string; readonly minCm: string; readonly maxCm: string | null; readonly representativeDbhCm: string }[];
}
export interface RawEstimator { readonly id: string; readonly code: string; readonly version: number; readonly contentHash: string; readonly definition: Readonly<Record<string, unknown>> }
export interface RawTally { readonly id: string; readonly labelId: string; readonly label: string; readonly classId: string; readonly classLabel: string; readonly count: number }
export interface RawPlot {
  readonly plotId: string; readonly revisionId: string; readonly revisionNo: number; readonly ref: string;
  readonly stratumId: string; readonly stratum: string; readonly protocolVersionId: string;
  readonly areaEnteredHa: string | null; readonly radiusM: string | null; readonly slopePct: string | null; readonly areaFraction: string | null;
  readonly columns: readonly { readonly id: string; readonly labelId: string; readonly label: string }[];
  readonly tallies: readonly RawTally[];
  readonly treeMeasurements: number;
}
export interface RawPlotDecision { readonly id: string; readonly plotId: string; readonly decision: 'exclude' | 'include'; readonly reason: string; readonly decidedBy: string; readonly decidedAt: string }
export interface RawInterpretation { readonly id: string; readonly labelId: string; readonly label: string; readonly aspect: 'species' | 'stem_state'; readonly value: string; readonly decidedBy: string; readonly decidedAt: string }
export interface RawCampaignExport {
  readonly campaign: { readonly id: string; readonly code: string; readonly propertyId: string; readonly organizationId: string };
  readonly strata: readonly { readonly id: string; readonly label: string }[];
  readonly protocols: readonly RawProtocolVersion[];
  readonly schemes: readonly RawScheme[];
  readonly conventions: readonly RawConvention[];
  readonly estimators: readonly RawEstimator[];
  readonly plots: readonly RawPlot[];
  readonly plotDecisions: readonly RawPlotDecision[];
  /** Interprétations confirmées et non remplacées seulement. */
  readonly confirmedInterpretations: readonly RawInterpretation[];
}

export interface CalculationRequest {
  readonly coveragePolicy: CoveragePolicy;
  /** Estimateurs demandés (code@version), présents dans l'export. Aucun estimateur implicite. */
  readonly estimators: readonly { readonly code: string; readonly version: number }[];
  /** Convention(s) de classes validée(s) : une seule, ou une par grille de classes (jamais deux pour la même grille). */
  readonly dbhClassConvention: { readonly code: string; readonly version: number } | readonly { readonly code: string; readonly version: number }[] | null;
}

// ---------------------------------------------------------------- entrée canonique (hachée)
export interface CalcProtocol {
  readonly measurementMode: string; readonly samplingMethod: string; readonly slopeCorrection: string; readonly areaFractionSemantics: string;
  readonly heightMeasurement: string; readonly dbhClassScheme: string | null;
  /** Décisions humaines par aspect (valeur seulement ; note, auteur, date en provenance). */
  readonly decisions: Readonly<Record<string, string>>;
}
export interface CalcConventionClass { readonly minCm: string; readonly maxCm: string | null; readonly representativeDbhCm: string }
export interface CalcConvention { readonly scheme: string; readonly representativeRule: string; readonly classes: Readonly<Record<string, CalcConventionClass>> }
export interface CalcPlot {
  readonly ref: string; readonly stratum: string; readonly protocol: string;
  readonly areaEnteredHa: string | null; readonly radiusM: string | null; readonly slopePct: string | null; readonly areaFraction: string | null;
  /** Libellés d'essence réellement imprimés sur la fiche (triés). */
  readonly printedLabels: readonly string[];
  /** [libellé, classe, effectif] triés ; jamais dépliés en arbres. */
  readonly tallies: readonly (readonly [string, string, number])[];
  readonly treeMeasurements: number;
}
export interface CalcInput {
  readonly spec: 'inputs-v1';
  readonly engine: { readonly name: string; readonly version: string };
  readonly request: {
    readonly coveragePolicy: CoveragePolicy;
    readonly estimators: readonly string[];
    /** Une convention : sa clé (forme historique) ; plusieurs : clés triées, une par grille. */
    readonly dbhClassConvention: string | readonly string[] | null;
    readonly hdomDefinition: null;
    readonly tariffs: readonly string[];
  };
  readonly protocols: Readonly<Record<string, CalcProtocol>>;
  /** Schéma → libellés de classes dans l'ordre du schéma. */
  readonly schemes: Readonly<Record<string, readonly string[]>>;
  readonly estimators: Readonly<Record<string, Readonly<Record<string, unknown>>>>;
  readonly conventions: Readonly<Record<string, CalcConvention>>;
  readonly plots: readonly CalcPlot[];
  readonly excludedPlots: readonly string[];
  readonly speciesInterpretations: readonly (readonly [string, string, string])[];
}

export interface ProvenanceSnapshot {
  readonly spec: 'provenance-v1';
  readonly campaign: RawCampaignExport['campaign'];
  readonly plots: Readonly<Record<string, { plotId: string; revisionId: string; revisionNo: number; stratumId: string; protocolVersionId: string; tallyIds: string[]; columnIds: string[] }>>;
  readonly strata: Readonly<Record<string, string>>;
  readonly protocols: Readonly<Record<string, { id: string; contentHash: string; decisions: RawDecision[] }>>;
  readonly schemes: Readonly<Record<string, { id: string; contentHash: string; classIds: Record<string, string> }>>;
  readonly estimators: Readonly<Record<string, { id: string; contentHash: string }>>;
  readonly conventions: Readonly<Record<string, { id: string; contentHash: string; validatedBy: string; validatedAt: string }>>;
  readonly plotDecisions: readonly RawPlotDecision[];
  readonly interpretations: readonly RawInterpretation[];
  readonly speciesLabels: Readonly<Record<string, string>>;
}

// ---------------------------------------------------------------- résultats
export type Quantity =
  | { readonly kind: 'total' }
  | { readonly kind: 'label'; readonly label: string }
  | { readonly kind: 'class'; readonly scheme: string; readonly classLabel: string }
  | { readonly kind: 'label_class'; readonly label: string; readonly scheme: string; readonly classLabel: string }
  | { readonly kind: 'species'; readonly speciesCode: string | null };

export interface UnusedPlot { readonly plot: string; readonly reason: string; readonly reasons: readonly string[] }
export interface Coverage {
  readonly policy: CoveragePolicy;
  readonly status: 'complete' | 'partial' | 'insufficient';
  readonly expected: number; readonly used: number; readonly unusable: number; readonly excluded: number;
  readonly details: readonly UnusedPlot[];
}
export interface Uncertainty {
  readonly status: 'computed' | 'not_computed' | 'not_applicable';
  readonly standardError?: number;
  readonly method?: string;
  readonly parameters?: Readonly<Record<string, unknown>>;
  readonly reason?: string;
}
export interface ResultRow {
  readonly scope: { readonly kind: 'plot'; readonly plot: string } | { readonly kind: 'stratum'; readonly stratum: string };
  readonly metric: 'area' | 'n_ha' | 'share_n' | 'g_ha' | 'dg' | 'dm' | 'share_g' | 'hdom' | 'v_ha';
  readonly quantity: Quantity;
  /** Estimateur (code@version) pour un agrégat ; null pour une placette. */
  readonly estimator: string | null;
  readonly status: 'COMPUTED' | 'NOT_COMPUTABLE';
  readonly value: number | null;
  readonly unit: string | null;
  readonly reason: string | null;
  readonly method: string;
  /** Entrées utilisées (placettes, libellés, classes, décisions), en références métier. */
  readonly provenance: Readonly<Record<string, unknown>>;
  readonly uncertainty: Uncertainty;
  readonly coverage: Coverage | null;
  readonly nPlots: number | null;
}
