/**
 * 5D-D2c.2 — catalogue des méthodes de cubage (types).
 *
 * Une méthode est une version figée d'un référentiel : identité, source, droits, statut scientifique, essences et
 * territoires couverts, grandeurs d'entrée et unités, domaine de validité, définition EXACTE du volume estimé et, si et
 * seulement s'il est réellement disponible et utilisable, son contenu (formule ou table). Aucune méthode réelle n'est
 * livrée par le code ; aucune valeur par défaut.
 */
import type { CutDefinition, MeasurementProvenance } from '@foret/caliper-inventory';
import type { Expr } from '@foret/expression';

export const CUBAGE_ENGINE = { name: '@foret/cubage', version: '5d-d2c.lot-d.1' } as const;
/**
 * Spécification des entrées canoniques. `cubage-input/d2c-lot-c.1` (lot C) ajoute aux entrées de `cubage-input/1` les
 * qualifications scientifiques citées, le profil d'écorce de campagne et les catégories d'essences ; les exécutions
 * `cubage-input/1` déjà enregistrées restent valides et lisibles (migration 0037 : les deux spécifications sont admises).
 */
export const CUBAGE_INPUT_SPEC = 'cubage-input/d2c-lot-c.1';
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

/**
 * ÉTAT TECHNIQUE d'une version (cycle de vie commun des référentiels, 0010) : DRAFT = en préparation (modifiable) ;
 * ACTIVE = disponible (figée) ; ARCHIVED = remplacée ou désactivée (figée, conservée). Il ne dit RIEN de la validité
 * scientifique ni des droits (R-06).
 */
export type Lifecycle = 'DRAFT' | 'ACTIVE' | 'ARCHIVED';

// ---------------------------------------------------------------- lot C — R-06 : statut de validation scientifique
/**
 * Statut de VALIDATION SCIENTIFIQUE (R-06), troisième dimension distincte de l'état technique (`Lifecycle`) et des droits
 * (`rights`). Jamais attribué par le code : il résulte d'un acte de qualification humain, tracé et vérifiable.
 * - BROUILLON : enregistrée, documentée, contrôlable ; aucun calcul (ni simulation ni référence) ;
 * - EXPERIMENTAL : simulations internes traçables seulement ; jamais un volume de référence, un total officiel, un volume
 *   officiel à l'hectare ni un export PSG officiel ;
 * - VALIDE : utilisable comme référence si TOUTES les autres conditions sont réunies (état ACTIVE, droits d'usage,
 *   définition du volume, écorce compatible, domaine, contrôles, choix explicite du gestionnaire).
 * Une méthode sans qualification est BROUILLON.
 */
export const SCIENTIFIC_LEVELS = ['BROUILLON', 'EXPERIMENTAL', 'VALIDE'] as const;
export type ScientificLevel = (typeof SCIENTIFIC_LEVELS)[number];

/** Une des cinq exigences D2C-D6, avec la preuve écrite qui la justifie (jamais présumée). */
export interface ValidationRequirement { readonly satisfied: boolean; readonly evidence: string }

export interface MethodQualification {
  readonly id: string;
  readonly methodVersionId: string;
  readonly level: ScientificLevel;
  /** Les cinq exigences D2C-D6. */
  readonly requirements: {
    readonly sourceVerified: ValidationRequirement;
    readonly volumeDefinition: ValidationRequirement;
    readonly validityDomain: ValidationRequirement;
    readonly numericalChecks: ValidationRequirement;
    readonly provenanceRights: ValidationRequirement;
  };
  /** Responsable de la saisie de la méthode (auteur de la version) ; `null` si inconnu (saisie par le propriétaire de la base). */
  readonly enteredBy: string | null;
  /** Responsable de la vérification (contrôles numériques, transcription) ; obligatoire pour VALIDE. */
  readonly verifiedBy: string | null;
  readonly qualifiedBy: string;
  readonly qualifiedAt: string;
  /** Saisie et vérification par la même personne (permis, toujours visible ; n'accorde aucune validation). */
  readonly selfVerified: boolean;
  readonly note: string;
  /** Qualification remplacée (historique conservé) ; `null` pour la première. */
  readonly supersedesId: string | null;
}

// ---------------------------------------------------------------- lot C — R-09 : arrondis scientifiques
export type RoundingMode = 'HALF_UP' | 'HALF_EVEN' | 'DOWN' | 'UP';
/**
 * Règle d'arrondi prescrite par la source : grandeur (`target` : nom d'entrée, ou « RESULT »), étape (`INPUT` : valeur
 * d'entrée dans l'unité de la méthode, avant évaluation ; `RESULT` : valeur de la formule ou de la table, dans l'unité de
 * la définition du volume), unité, pas décimal écrit (un centième, une unité, un demi…), mode et localisation dans la source.
 * Un arrondi d'une opération intermédiaire de formule n'est pas représentable : la méthode ne peut alors pas être VALIDE.
 */
export interface RoundingRule {
  readonly stage: 'INPUT' | 'RESULT';
  readonly target: string;
  readonly unit: string | null;
  readonly increment: string;
  readonly mode: RoundingMode;
  readonly sourceLocator: string;
}
/**
 * Déclaration d'arrondi scientifique d'une version de méthode (figée avec elle) :
 * - NOT_ASSESSED : non examinée (empêche VALIDE) ; aucun arrondi appliqué ;
 * - NONE_PRESCRIBED : la source ne prescrit aucun arrondi (vérifié, localisation obligatoire) ;
 * - PRESCRIBED : règles documentées, appliquées à l'étape déclarée ;
 * - PRESCRIBED_UNDOCUMENTED : la source impose un arrondi dont le fonctionnement exact n'est pas connu : méthode
 *   insuffisamment documentée pour VALIDE ; une simulation EXPÉRIMENTALE est signalée « arrondi non appliqué ».
 */
export type ScientificRounding =
  | { readonly status: 'NOT_ASSESSED' }
  | { readonly status: 'NONE_PRESCRIBED'; readonly sourceLocator: string }
  | { readonly status: 'PRESCRIBED'; readonly rules: readonly RoundingRule[]; readonly sourceLocator: string }
  | { readonly status: 'PRESCRIBED_UNDOCUMENTED'; readonly note: string };

// ---------------------------------------------------------------- lot C — D2C-D7 : profil d'écorce de campagne
export type SpeciesCategory = 'broadleaf' | 'conifer';
export type RequiredBark = 'OVER_BARK' | 'UNDER_BARK';
/**
 * Instantané du profil d'écorce CHOISI pour la campagne (choix unique, explicite, enregistré en base) : jamais appliqué
 * par défaut. USUAL = profil habituel du gestionnaire (feuillus sur écorce, résineux sous écorce) ; IGN = feuillus et
 * résineux sur écorce (convention d'écorce seulement : la nature du volume et la découpe restent celles du tarif) ;
 * CUSTOM = profil personnalisé. Aucune conversion d'écorce n'existe : un tarif incompatible est refusé.
 */
export interface CampaignBarkProfile {
  readonly choiceRef: string;
  readonly profileCode: string;
  readonly profileVersion: number;
  readonly kind: 'USUAL' | 'IGN' | 'CUSTOM';
  readonly broadleaf: RequiredBark;
  readonly conifer: RequiredBark;
  readonly speciesExceptions: Readonly<Record<string, RequiredBark>>;
}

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

/**
 * Grandeurs d'entrée. Lot D (Q-T3) : CUT_HEIGHT (hauteur de découpe ou marchande, définition de découpe exigée), CIRCUMFERENCE
 * (circonférence mesurée à la hauteur de référence déclarée par la méthode) et DMM (décroissance métrique). Ces données
 * restent facultatives à l'inventaire ; elles ne deviennent obligatoires que pour l'arbre cubé par une méthode qui les déclare.
 */
export const INPUT_QUANTITIES = ['DBH', 'TOTAL_HEIGHT', 'SELECTION_PARAMETER', 'CUT_HEIGHT', 'CIRCUMFERENCE', 'DMM'] as const;
export type InputQuantity = (typeof INPUT_QUANTITIES)[number];
export interface MethodInput {
  /** Nom de variable dans la formule ou axe de la table. */
  readonly name: string;
  readonly quantity: InputQuantity;
  /**
   * Unité attendue (longueur pour DBH, TOTAL_HEIGHT, CUT_HEIGHT, CIRCUMFERENCE ; longueur du diamètre pour DMM) ; `null`
   * pour un paramètre sans dimension (numéro de tarif…).
   */
  readonly unit: string | null;
  /** Code du paramètre fourni par le choix de l'utilisateur (SELECTION_PARAMETER). */
  readonly parameterCode?: string;
  /** Lot D : DMM seulement — unité de longueur du dénominateur (ex. cm par m : `unit` = cm, `perUnit` = m). */
  readonly perUnit?: string;
  /** Lot D : CUT_HEIGHT seulement — définition de la découpe telle que la source l'écrit ; la mesure doit avoir la même. */
  readonly cut?: CutDefinition;
  /** Lot D : CIRCUMFERENCE seulement — hauteur de mesure (m) exigée par la source ; aucune autre hauteur n'est acceptée. */
  readonly referenceHeightM?: number;
  /**
   * Lot D : provenances admises par la source pour cette entrée (TOTAL_HEIGHT, CUT_HEIGHT, CIRCUMFERENCE, DMM). Absent = la
   * source ne restreint pas la provenance (la provenance reste tracée dans le résultat). Déclarée = toute autre provenance,
   * y compris une provenance non déclarée, rend l'arbre NON_EVALUABLE.
   */
  readonly acceptedProvenance?: readonly MeasurementProvenance[];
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
  /** Arrondis scientifiques prescrits par la source (R-09), figés avec la version ; aucun par défaut. */
  readonly scientificRounding: ScientificRounding;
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
