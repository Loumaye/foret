/**
 * 5D-D2c lot C (décision R-07) — nouvelles campagnes de terrain et inventaires historiques (règles pures, miroir des
 * gardes de la migration 0037).
 *
 * - Une NOUVELLE campagne est une nouvelle acquisition de mesures sur le terrain (`FIELD_ACQUISITION`), déclarée comme
 *   telle ; la date de création de l'enregistrement n'est jamais le critère. Un inventaire réalisé autrefois et importé
 *   aujourd'hui reste HISTORIQUE (`HISTORICAL_IMPORT`). Une campagne sans déclaration (`UNDECLARED`, données antérieures
 *   au lot C) est traitée comme une archive : aucune obligation rétroactive.
 * - Avant toute mesure d'une campagne de terrain : protocole applicable et complet (profil de mesure documenté ACTIVE,
 *   hauteur nominale déclarée, seuil numérique avec unité et opérateur d'inclusion) et profil d'écorce choisi.
 * - Un changement de protocole est une nouvelle version de protocole de campagne, justifiée ; les mesures déjà faites
 *   restent rattachées à leur version ; des mesures sous des seuils différents ne sont jamais agrégées ensemble.
 */

export type AcquisitionKind = 'FIELD_ACQUISITION' | 'HISTORICAL_IMPORT' | 'UNDECLARED';

/** Instantané des éléments du profil de mesure qui conditionnent la population inventoriée. */
export interface FieldProtocolSnapshot {
  readonly profileRef: string;
  readonly protocolVersionRef: string;
  readonly profileStatus: 'DRAFT' | 'ACTIVE' | 'ARCHIVED';
  readonly profileOrigin: 'DOCUMENTED' | 'HISTORICAL_RECONSTRUCTION';
  readonly measuredQuantity: 'DIAMETER' | 'CIRCUMFERENCE' | 'UNKNOWN';
  readonly nominalHeight: { readonly status: 'DECLARED'; readonly value: number; readonly unit: string } | { readonly status: 'UNKNOWN' };
  readonly thresholds: readonly {
    readonly quantity: 'DIAMETER' | 'CIRCUMFERENCE' | 'CLASS_LABEL';
    readonly value: number | null;
    readonly unit: string | null;
    readonly operator: 'GTE' | 'GT' | 'UNKNOWN';
  }[];
}

export interface CampaignProtocolVersion {
  readonly sequence: number;
  readonly protocol: FieldProtocolSnapshot;
  /** obligatoire à partir de la deuxième version (changement de protocole ou de seuil) */
  readonly justification: string | null;
}

export interface CampaignContext {
  readonly acquisition: AcquisitionKind;
  readonly protocolVersions: readonly CampaignProtocolVersion[];
  readonly barkProfileChosen: boolean;
}

/** Lacunes d'un protocole pour une acquisition de terrain (liste vide = protocole complet). */
export function fieldProtocolGaps(p: FieldProtocolSnapshot): string[] {
  const out: string[] = [];
  if (p.profileStatus !== 'ACTIVE') out.push('PROFILE_NOT_ACTIVE');
  if (p.profileOrigin !== 'DOCUMENTED') out.push('PROFILE_NOT_DOCUMENTED');
  if (p.measuredQuantity === 'UNKNOWN') out.push('MEASURED_QUANTITY_UNKNOWN');
  if (p.nominalHeight.status !== 'DECLARED') out.push('NOMINAL_HEIGHT_UNDECLARED');
  const numeric = p.thresholds.filter((t) => (t.quantity === 'DIAMETER' || t.quantity === 'CIRCUMFERENCE') && t.value !== null && t.value > 0 && t.unit !== null);
  if (numeric.length === 0) out.push('NUMERIC_THRESHOLD_MISSING');
  if (p.thresholds.some((t) => t.operator === 'UNKNOWN')) out.push('THRESHOLD_OPERATOR_UNKNOWN');
  return out;
}

export type FieldReadiness =
  | { readonly status: 'NOT_FIELD_ACQUISITION'; readonly acquisition: AcquisitionKind }
  | { readonly status: 'READY'; readonly protocolSequence: number; readonly protocolRef: string }
  | { readonly status: 'BLOCKED'; readonly missing: readonly string[] };

/** Une nouvelle mesure de terrain peut-elle être acceptée (protocole en vigueur = dernière version) ? */
export function fieldAcquisitionReadiness(c: CampaignContext): FieldReadiness {
  if (c.acquisition !== 'FIELD_ACQUISITION') return { status: 'NOT_FIELD_ACQUISITION', acquisition: c.acquisition };
  const missing: string[] = [];
  const versions = [...c.protocolVersions].sort((a, b) => a.sequence - b.sequence);
  versions.forEach((v, i) => {
    if (v.sequence !== i + 1) missing.push('PROTOCOL_SEQUENCE_BROKEN');
    if (i > 0 && (v.justification ?? '').trim().length === 0) missing.push(`PROTOCOL_CHANGE_UNJUSTIFIED:${v.sequence}`);
  });
  const current = versions[versions.length - 1];
  if (current === undefined) missing.push('PROTOCOL_MISSING');
  else missing.push(...fieldProtocolGaps(current.protocol));
  if (!c.barkProfileChosen) missing.push('BARK_PROFILE_NOT_CHOSEN');
  if (missing.length > 0 || current === undefined) return { status: 'BLOCKED', missing: [...new Set(missing)] };
  return { status: 'READY', protocolSequence: current.sequence, protocolRef: current.protocol.profileRef };
}

/**
 * Des arbres relevés sous des versions de protocole (seuils) différentes ne forment pas une population unique : les
 * indicateurs qui dépendent de la population sont alors non évaluables, jamais mélangés arbitrairement.
 */
export function protocolHomogeneity(trees: readonly { readonly treeId: string; readonly protocolRef: string | null }[]): { readonly homogeneous: boolean; readonly protocols: readonly string[]; readonly unknown: readonly string[] } {
  const protocols = [...new Set(trees.flatMap((t) => (t.protocolRef === null ? [] : [t.protocolRef])))].sort();
  const unknown = trees.filter((t) => t.protocolRef === null).map((t) => t.treeId).sort();
  return { homogeneous: protocols.length <= 1 && unknown.length === 0, protocols, unknown };
}
