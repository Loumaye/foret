/**
 * 5D-D2c.2 — catalogue des méthodes de cubage (types).
 *
 * Une méthode est une version figée d'un référentiel : identité, source, droits, statut scientifique, essences et
 * territoires couverts, grandeurs d'entrée et unités, domaine de validité, définition EXACTE du volume estimé et, si et
 * seulement s'il est réellement disponible et utilisable, son contenu (formule ou table). Aucune méthode réelle n'est
 * livrée par le code ; aucune valeur par défaut.
 */
import type { Expr } from '@foret/expression';

export const CUBAGE_ENGINE = { name: '@foret/cubage', version: '5d-d2c.1' } as const;
export const CUBAGE_INPUT_SPEC = 'cubage-input/1';
export const METHOD_CONTENT_SPEC = 'volume-method-content/1';

export const METHOD_FAMILIES = [
  'ONE_ENTRY_TARIFF', 'TWO_ENTRY_TARIFF', 'MULTI_ENTRY_TARIFF', 'VOLUME_TABLE', 'VOLUME_EQUATION', 'LOG_SCALING', 'LOCAL_TARIFF', 'MANUAL_VOLUME',
] as const;
export type MethodFamily = (typeof METHOD_FAMILIES)[number];

export const RIGHTS_STATUSES = ['UNKNOWN', 'NOT_GRANTED', 'INTERNAL_USE_GRANTED', 'REDISTRIBUTION_GRANTED', 'OPEN_LICENCE', 'OWN_DATA'] as const;
export type RightsStatus = (typeof RIGHTS_STATUSES)[number];
/** Droits permettant l'usage d'une méthode dans un calcul. UNKNOWN et NOT_GRANTED l'interdisent. */
export const RIGHTS_ALLOWING_USE: readonly RightsStatus[] = ['INTERNAL_USE_GRANTED', 'REDISTRIBUTION_GRANTED', 'OPEN_LICENCE', 'OWN_DATA'];
export const DIFFUSION_STATUSES = ['NOT_DIFFUSIBLE', 'INTERNAL_ONLY', 'PUBLIC'] as const;
export type DiffusionStatus = (typeof DIFFUSION_STATUSES)[number];

/**
 * Statut scientifique (jamais attribué par le code) :
 * - NOT_ASSESSED, TRANSCRIBED_UNVERIFIED : interdisent le calcul ;
 * - SOURCE_VERIFIED, HUMAN_VALIDATED : permettent le calcul ;
 * - PROVIDED_BY_MANAGER : tarif local fourni par le gestionnaire (famille LOCAL_TARIFF seulement), résultat signalé ;
 * - SYNTHETIC_TEST_ONLY : méthode de test, résultat marqué synthétique, jamais présenté comme un tarif applicable.
 */
export const SCIENTIFIC_STATUSES = ['NOT_ASSESSED', 'TRANSCRIBED_UNVERIFIED', 'SOURCE_VERIFIED', 'HUMAN_VALIDATED', 'PROVIDED_BY_MANAGER', 'SYNTHETIC_TEST_ONLY'] as const;
export type ScientificStatus = (typeof SCIENTIFIC_STATUSES)[number];

export type Lifecycle = 'DRAFT' | 'ACTIVE' | 'ARCHIVED';

/** Nature du volume telle que définie par la source (aucune équivalence supposée entre natures). */
export const VOLUME_KINDS = ['BOIS_FORT_TIGE', 'BOIS_FORT_TOTAL', 'TOTAL_AERIAL', 'MERCHANTABLE_STEM', 'LOG', 'OTHER'] as const;
export type VolumeKind = (typeof VOLUME_KINDS)[number];
export type BarkConvention = 'OVER_BARK' | 'UNDER_BARK' | 'UNSPECIFIED';
export type TopCut = { readonly kind: 'DIAMETER'; readonly valueCm: number } | { readonly kind: 'NONE_DECLARED' } | { readonly kind: 'OTHER'; readonly description: string };

export interface VolumeDefinition {
  readonly kind: VolumeKind;
  /** Libellé exact de la source (ex. intitulé du volume dans le document). */
  readonly sourceLabel: string;
  readonly bark: BarkConvention;
  readonly topCut: TopCut;
  /** Unité de sortie de la méthode (volume : m3 ou dm3 ; le stère n'est jamais converti). */
  readonly unit: string;
}

export type InputQuantity = 'DBH' | 'TOTAL_HEIGHT' | 'SELECTION_PARAMETER';
export interface MethodInput {
  /** Nom de variable dans la formule ou axe de la table. */
  readonly name: string;
  readonly quantity: InputQuantity;
  /** Unité attendue (longueur pour DBH et TOTAL_HEIGHT) ; `null` pour un paramètre sans dimension (numéro de tarif…). */
  readonly unit: string | null;
  /** Code du paramètre fourni par le choix de l'utilisateur (SELECTION_PARAMETER). */
  readonly parameterCode?: string;
}

/** Bornes du domaine de validité, incluses, telles que déclarées par la source ; `null` = non bornée par la source. */
export interface ValidityBound { readonly min: number | null; readonly max: number | null }

export interface TableClass {
  readonly code: string;
  readonly lower: number | null;
  readonly lowerInclusive: boolean;
  readonly upper: number | null;
  readonly upperInclusive: boolean;
}
export interface TableAxis { readonly input: string; readonly classes: readonly TableClass[] }

export type MethodContent =
  | { readonly kind: 'NOT_LOADED'; readonly reason: string }
  | { readonly kind: 'FORMULA'; readonly expression: Expr }
  /** Table : une valeur par cellule (codes de classe des axes joints par « | »), dans l'unité de la définition. Aucune interpolation. */
  | { readonly kind: 'TABLE'; readonly axes: readonly TableAxis[]; readonly cells: Readonly<Record<string, number>> };

export type TerritorialScope =
  | { readonly kind: 'NOT_RESTRICTED_BY_SOURCE'; readonly justification: string }
  | { readonly kind: 'TERRITORIES'; readonly codes: readonly string[]; readonly justification: string };

export interface MethodTest { readonly inputs: Readonly<Record<string, number>>; readonly expected: number; readonly tolerance: number; readonly source: string }

export interface VolumeMethodVersion {
  readonly id: string;
  /** Identifiant stable de la méthode (indépendant de la version). */
  readonly methodCode: string;
  readonly version: number;
  readonly name: string;
  readonly family: MethodFamily;
  readonly authorOrBody: string;
  readonly sourceDocument: string;
  readonly sourceEdition: string | null;
  /** Date de la source telle qu'écrite (aucune date inventée). */
  readonly sourceDate: string | null;
  readonly lifecycle: Lifecycle;
  readonly rights: { readonly status: RightsStatus; readonly diffusion: DiffusionStatus; readonly note: string };
  readonly scientific: { readonly status: ScientificStatus; readonly note: string };
  readonly speciesScope: readonly string[];
  readonly territorialScope: TerritorialScope;
  /** Limites de station (conditions de milieu) justifiées par la source, en texte ; `null` = aucune déclarée. */
  readonly siteConditionLimits: string | null;
  readonly inputs: readonly MethodInput[];
  readonly validityDomain: Readonly<Record<string, ValidityBound>>;
  readonly volumeDefinition: VolumeDefinition;
  readonly content: MethodContent;
  readonly tests: readonly MethodTest[];
}

// ---------------------------------------------------------------- choix de l'utilisateur
export type AssignmentScope =
  | { readonly kind: 'ALL_TREES' }
  | { readonly kind: 'SPECIES'; readonly codes: readonly string[] }
  | { readonly kind: 'TREE_GROUP'; readonly code: string; readonly treeIds: readonly string[] };

/** Choix explicite d'une méthode, motivé, daté et signé ; jamais déduit par le code. */
export interface MethodAssignment {
  readonly id: string;
  readonly scope: AssignmentScope;
  readonly methodVersionId: string;
  readonly parameters: Readonly<Record<string, number>>;
  readonly reason: string;
  readonly decidedBy: string;
  readonly decidedAt: string;
}

/** Volume saisi manuellement, identifié comme tel (jamais confondu avec un calcul). */
export interface ManualVolume {
  readonly treeId: string;
  readonly value: number;
  readonly definition: VolumeDefinition;
  readonly enteredBy: string;
  readonly enteredAt: string;
  readonly note: string;
}
