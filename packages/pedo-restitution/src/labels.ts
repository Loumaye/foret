/**
 * 5D-C2d — libellés métier (français) des codes techniques. Un code inconnu n'est jamais masqué ni remplacé : il est
 * restitué tel quel avec la mention « libellé non défini ». Aucun libellé n'interprète une donnée.
 */
import type { Labelled } from './types.ts';

const QUANTITY: Record<string, string> = {
  SLOPE_DEGREE: 'Pente convertie en degrés',
  SLOPE_PERCENT: 'Pente convertie en pourcentage',
};

const VALUE_STATUS: Record<string, string> = {
  COMPUTED: 'Calculé',
  NON_EVALUABLE: 'Non évaluable',
  PARTIAL_RESULT: 'Résultat partiel',
};

/** Motifs NON_EVALUABLE du moteur 5D-C2c (packages/pedo-engine/src/slope.ts). */
const REASON: Record<string, string> = {
  SLOPE_NOT_OBSERVED: 'Pente non relevée',
  SLOPE_UNIT_MISSING: 'Unité de pente absente',
  SLOPE_UNIT_NOT_SUPPORTED: 'Unité de pente non prise en charge par la méthode',
  SLOPE_VALUE_INVALID: 'Valeur de pente invalide (négative ou illisible)',
  SLOPE_ANGLE_OUT_OF_DOMAIN: 'Angle de 90° ou plus : conversion mathématiquement impossible',
};

const UNIT: Record<string, string> = { deg: 'degrés (°)', slope_pct: 'pourcentage de pente (%)', gon: 'grades (gon)', m: 'mètres', cm: 'centimètres', pct: '%' };
const UNIT_SYMBOL: Record<string, string> = { deg: '°', slope_pct: '%', gon: 'gon', m: 'm', cm: 'cm', pct: '%' };

const SLOPE_METHOD: Record<string, string> = {
  CLINOMETER: 'clinomètre', DEM: 'modèle numérique de terrain', MAP: 'lecture sur carte', VISUAL_ESTIMATE: 'estimation visuelle',
  DECLARED: 'valeur déclarée', OTHER: 'autre méthode',
};

const SOURCE_KIND: Record<string, string> = {
  FIELD_OBSERVATION: 'observation de terrain', FIELD_MEASUREMENT: 'mesure de terrain', LAB_RESULT: 'résultat de laboratoire',
  DOCUMENT_TRANSCRIPTION: 'transcription d\'un document', OTHER: 'autre source',
};

const CONFIDENCE: Record<string, string> = { HIGH: 'élevée', MEDIUM: 'moyenne', LOW: 'faible', UNKNOWN: 'inconnue' };

const OBSERVATION_TYPE: Record<string, string> = {
  SOIL_PIT: 'fosse pédologique', AUGER: 'sondage à la tarière', ROAD_CUT: 'talus de route', NATURAL_EXPOSURE: 'affleurement naturel',
  SURFACE_OBSERVATION: 'observation de surface', OTHER: 'autre', UNKNOWN: 'type non précisé',
};

const DEPTH_STATUS: Record<string, string> = { VALUE: 'mesurée', NOT_MEASURED: 'non mesurée', UNKNOWN: 'inconnue' };
const STOPPING_REASON: Record<string, string> = {
  ROCK: 'roche', STONE: 'pierre', COMPACTION: 'compacité', ROOT: 'racine', WATER: 'eau', TOOL_LIMIT: 'limite de l\'outil', UNKNOWN: 'inconnue', OTHER: 'autre',
};
const PRESENCE: Record<string, string> = { PRESENT: 'présente', ABSENT: 'absente', NOT_OBSERVED: 'non observée', UNKNOWN: 'inconnue' };
const ROOTS: Record<string, string> = { PRESENT: 'présentes', ABSENT: 'absentes', NOT_OBSERVED: 'non observées', UNKNOWN: 'présence non renseignée' };
const CARBONATE: Record<string, string> = { POSITIVE: 'test positif', NEGATIVE: 'test négatif', NOT_TESTED: 'non testé', UNKNOWN: 'non renseigné' };
const TEXTURE_METHOD: Record<string, string> = { FIELD_TACTILE: 'au toucher sur le terrain', LABORATORY: 'laboratoire', DOCUMENTARY: 'documentaire', UNKNOWN: 'méthode inconnue', OTHER: 'autre' };
const BOUNDARY: Record<string, string> = { OBSERVED: 'limite inférieure observée', NOT_REACHED: 'limite inférieure non atteinte', UNKNOWN: 'limite inférieure inconnue' };

const LIFECYCLE: Record<string, string> = {
  CANDIDATE: 'candidate', REVIEWED: 'revue', APPROVED_FOR_PROJECT: 'approuvée pour le projet', DEPRECATED: 'dépréciée', REPLACED: 'remplacée depuis', UNKNOWN: 'statut inconnu',
};

const CALCULATION_STATE: Record<string, string> = {
  UP_TO_DATE: 'Résultats à jour (issus de la version en vigueur du relevé)',
  SOURCE_CORRECTED_NOT_RECALCULATED: 'Relevé corrigé depuis le calcul : résultats actifs issus d\'une version close, recalcul non lancé',
  NOT_CALCULATED: 'Aucun résultat : calcul non lancé pour ce relevé',
  NO_ACTIVE_VERSION: 'Aucune version en vigueur visible pour ce relevé',
};

function pick(dict: Record<string, string>, code: string | null, absent: string): Labelled {
  if (code === null) return { code: null, label: absent };
  const l = dict[code];
  return { code, label: l ?? `${code} (libellé non défini)` };
}

export const labelQuantity = (c: string): Labelled => pick(QUANTITY, c, '');
export const labelValueStatus = (c: string): Labelled => pick(VALUE_STATUS, c, '');
export const labelReason = (c: string | null): Labelled | null => (c === null ? null : pick(REASON, c, ''));
export const labelUnit = (c: string | null): Labelled => pick(UNIT, c, 'unité non renseignée');
export const unitSymbol = (c: string | null): string => (c === null ? '' : UNIT_SYMBOL[c] ?? c);
export const labelSlopeMethod = (c: string | null): Labelled => pick(SLOPE_METHOD, c, 'méthode non renseignée');
export const labelSourceKind = (c: string): Labelled => pick(SOURCE_KIND, c, '');
export const labelConfidence = (c: string): Labelled => pick(CONFIDENCE, c, '');
export const labelObservationType = (c: string): Labelled => pick(OBSERVATION_TYPE, c, '');
export const labelDepthStatus = (c: string): Labelled => pick(DEPTH_STATUS, c, '');
export const labelStoppingReason = (c: string | null): Labelled => pick(STOPPING_REASON, c, 'non renseignée');
export const labelPresence = (c: string): Labelled => pick(PRESENCE, c, '');
export const labelRoots = (c: string): Labelled => pick(ROOTS, c, '');
export const labelCarbonate = (c: string): Labelled => pick(CARBONATE, c, '');
export const labelTextureMethod = (c: string): Labelled => pick(TEXTURE_METHOD, c, '');
export const labelBoundary = (c: string): Labelled => pick(BOUNDARY, c, '');
export const labelLifecycle = (c: string): Labelled => pick(LIFECYCLE, c, '');
export const labelCalculationState = (c: string): Labelled => pick(CALCULATION_STATE, c, '');

/** Nombre décimal en texte → affichage français (virgule), SANS arrondi ni complément : les chiffres restent ceux de la base. */
export function frenchDecimal(v: string): string {
  return v.replace('.', ',');
}

/** Valeur et unité ; une valeur absente n'est jamais affichée comme un nombre. */
export function displayQuantity(value: string | null, unit: string | null, absent: string): string {
  if (value === null) return absent;
  const s = unitSymbol(unit);
  return s === '' ? frenchDecimal(value) : s === '°' ? `${frenchDecimal(value)}°` : `${frenchDecimal(value)} ${s}`;
}
