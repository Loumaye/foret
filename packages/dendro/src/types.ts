import type { Issue, Measure, Outcome, ReferenceStatus, SourceRef } from '@foret/core-types';
import type { InventoryProtocolVersion } from '@foret/inventory-protocol';
import type { VolumeTariffVersion } from '@foret/volume-tariff';

export interface TreeRecord {
  readonly id: string;
  readonly speciesCode: string | null;
  /** Diamètre à 1,30 m, en cm. */
  readonly dbhCm: number | null;
  /** Hauteur totale, en m (optionnelle). */
  readonly heightM?: number | null;
  /** Arbre limite (relascope ou bord de placette). */
  readonly borderline?: boolean;
  /** Distance horizontale au centre de placette, en m (contrôle des arbres limites). */
  readonly distanceM?: number | null;
  /** Arbre désigné dominant sur le terrain (définitions de Hdom par désignation). */
  readonly designatedDominant?: boolean;
  readonly qualityCode?: string | null;
  readonly healthCode?: string | null;
}

export interface PlotRecord {
  readonly id: string;
  /** Pente en %, exigée si le protocole applique la correction de surface. */
  readonly slopePct?: number | null;
  /** Paramètres numériques de placette utilisés par un protocole personnalisé. */
  readonly params?: Readonly<Record<string, number>>;
  readonly trees: readonly TreeRecord[];
}

export type TypologyMetricCode = 'n_ha' | 'g_ha' | 'dm' | 'dg' | 'hdom' | 'v_ha';

export interface TypologyTypeInput {
  readonly typologyVersionId: string;
  readonly typologyStatus: ReferenceStatus;
  readonly typeCode: string;
  readonly sourceRef: SourceRef;
  /** Valeurs décrites par la typologie pour ce type (fourchettes non gérées en Phase A : valeur centrale). */
  readonly metrics: Readonly<Partial<Record<TypologyMetricCode, { readonly value: number; readonly unit: string }>>>;
}

export interface InventoryUnitInput {
  readonly inventoryUnitId: string;
  readonly protocol: InventoryProtocolVersion;
  /** Date d'observation fournie par l'appelant (aucun accès horloge). */
  readonly observedAt?: string;
  /** Codes d'essences connus du référentiel. */
  readonly speciesCatalog: ReadonlySet<string>;
  readonly fullCensus?: { readonly inventoriedAreaHa: number; readonly trees: readonly TreeRecord[] };
  readonly plots?: readonly PlotRecord[];
  readonly typology?: TypologyTypeInput;
  readonly volume?: { readonly tariffs: readonly VolumeTariffVersion[]; readonly regionCode: string | null };
}

/** Arbre retenu dans le calcul, avec son poids à l'hectare. */
export interface WeightedTree {
  readonly plotId: string;
  readonly treeId: string;
  readonly speciesCode: string;
  readonly dbhCm: number;
  readonly heightM: number | null;
  readonly designatedDominant: boolean;
  /** Facteur de comptage (1, 0,5 pour un arbre limite compté demi…). */
  readonly countFactor: number;
  /** Facteur d'expansion en tiges/ha (comptage inclus). */
  readonly expansionFactor: number;
  /** Surface terrière individuelle, m². */
  readonly basalAreaM2: number;
}

export interface SpeciesShare {
  readonly speciesCode: string;
  readonly nHa: Measure;
  readonly gHa: Measure;
  readonly shareN: Measure | null;
  readonly shareG: Measure | null;
}

export interface DbhClassRow {
  readonly classCode: string;
  readonly minCm: number;
  readonly maxCm: number | null;
  readonly nHa: Measure;
  readonly gHa: Measure;
}

export interface DbhClassTable {
  readonly schemeCode: string;
  readonly rows: readonly DbhClassRow[];
  readonly unclassified: { readonly nHa: Measure; readonly gHa: Measure };
}

export interface PlotSummary {
  readonly plotId: string;
  readonly nHa: number;
  readonly gHa: number;
  readonly countedTrees: number;
}

export interface InventoryMetrics {
  readonly n_ha: Outcome<Measure>;
  readonly g_ha: Outcome<Measure>;
  readonly dm: Outcome<Measure>;
  readonly dg: Outcome<Measure>;
  readonly hdom: Outcome<Measure>;
  readonly v_ha: Outcome<Measure>;
}

export interface InventoryUnitComputed {
  readonly status: 'computed';
  readonly inventoryUnitId: string;
  readonly protocolVersionId: string;
  readonly samplingMethod: string;
  readonly expansionFormula: string;
  /** Estimateur appliqué, tel que déclaré par le protocole (kind:code@version). */
  readonly estimator: string;
  readonly plotCount: number;
  readonly recordedTreeCount: number;
  readonly countedTreeCount: number;
  readonly metrics: InventoryMetrics;
  readonly composition: Outcome<readonly SpeciesShare[]>;
  readonly dbhClasses: Outcome<DbhClassTable>;
  readonly perPlot: readonly PlotSummary[];
  readonly weightedTrees: readonly WeightedTree[];
  readonly issues: readonly Issue[];
  readonly engine: string;
}

export interface InventoryUnitInvalid {
  readonly status: 'invalid';
  readonly inventoryUnitId: string;
  readonly protocolVersionId: string;
  readonly issues: readonly Issue[];
  readonly engine: string;
}

export type InventoryUnitResult = InventoryUnitComputed | InventoryUnitInvalid;
