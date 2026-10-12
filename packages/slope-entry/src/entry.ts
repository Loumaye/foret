/**
 * 5D-C2e — saisie et correction contrôlées des observations BRUTES de pente.
 * Modèle réutilisé tel quel : core.site_topography_observation (0022). Ce module pur ne lit ni n'écrit la base :
 *  - il reçoit la saisie (textes de la ligne de commande) et le contexte lu par le chemin applicatif (foret_app, RLS) ;
 *  - il rend soit un refus d'accès (message unique, sans détail), soit des erreurs de saisie, soit la ligne à insérer.
 * Règles : aucune valeur, unité, méthode, source, confiance ou auteur inventés ; aucune conversion ; une pente absente
 * n'est jamais 0 (elle est déclarée « non relevée ») ; une correction est une NOUVELLE version qui cite celle qu'elle
 * remplace, avec un motif ; l'auteur de la saisie est posé par la base (recorded_by), jamais par ce module.
 */

export const SLOPE_UNITS = ['slope_pct', 'deg', 'gon'] as const;
export const SLOPE_METHODS = ['CLINOMETER', 'DEM', 'MAP', 'VISUAL_ESTIMATE', 'DECLARED', 'OTHER'] as const;
export const SOURCE_KINDS = ['FIELD_OBSERVATION', 'FIELD_MEASUREMENT', 'LAB_RESULT', 'DOCUMENT_TRANSCRIPTION', 'OTHER'] as const;
export const CONFIDENCES = ['HIGH', 'MEDIUM', 'LOW'] as const;
const FIELD_SOURCES: readonly string[] = ['FIELD_OBSERVATION', 'FIELD_MEASUREMENT'];

/** Messages uniques de refus : identiques quelle que soit la raison (inexistant, autre organisation, non habilité). */
export const REFUSAL_MESSAGES = {
  PROPERTY_NOT_ACCESSIBLE: 'Propriété absente ou non autorisée pour cet utilisateur dans cette organisation',
  WRITE_NOT_AUTHORIZED: 'Écriture non autorisée sur cette propriété (droit de lecture seulement)',
  OBSERVATION_NOT_ACCESSIBLE: 'Observation absente ou non autorisée pour cet utilisateur sur cette propriété',
} as const;
export type RefusalCode = keyof typeof REFUSAL_MESSAGES;

export interface EntryIssue { readonly code: string; readonly field: string; readonly message: string }

/** Saisie telle que reçue (textes bruts ; undefined = non fourni). */
export interface SlopeEntryInput {
  readonly propertyId: string;
  readonly managementUnitVersionId?: string | undefined;
  readonly fieldVisitRevisionId?: string | undefined;
  readonly sourceKind?: string | undefined;
  readonly sourceLocator?: string | undefined;
  readonly sourceAttachmentId?: string | undefined;
  readonly soilObservationId?: string | undefined;
  readonly observedOn?: string | undefined;
  readonly dateAsWritten?: string | undefined;
  readonly authorAsWritten?: string | undefined;
  readonly recordNumberAsWritten?: string | undefined;
  readonly locationAsWritten?: string | undefined;
  readonly slopeValue?: string | undefined;
  readonly slopeUnit?: string | undefined;
  readonly slopeMethod?: string | undefined;
  readonly slopeNotObserved?: boolean | undefined;
  readonly confidence?: string | undefined;
  readonly remarks?: string | undefined;
}

export interface SlopeCorrectionInput {
  readonly propertyId: string;
  readonly observationId: string;
  readonly reason?: string | undefined;
  readonly slopeValue?: string | undefined;
  readonly slopeUnit?: string | undefined;
  readonly slopeMethod?: string | undefined;
  readonly slopeNotObserved?: boolean | undefined;
  readonly confidence?: string | undefined;
}

export type JsonValue = null | boolean | number | string | readonly JsonValue[] | { readonly [k: string]: JsonValue };

/** Contexte lu par foret_app (RLS) : seuls des éléments visibles par l'utilisateur y figurent. */
export interface EntryContext {
  readonly organizationId: string;
  readonly propertyVisible: boolean;
  readonly propertyWritable: boolean;
  readonly muVersion: { readonly id: string; readonly code: string; readonly active: boolean; readonly closed: boolean } | null;
  readonly revision: { readonly id: string; readonly visitId: string; readonly revisionNo: number; readonly active: boolean } | null;
  readonly attachmentVisible: boolean;
  readonly soilObservation: { readonly id: string; readonly active: boolean } | null;
  /** Correction : ligne complète de l'observation visée (valeurs numériques en texte), ou null si invisible. */
  readonly target: { readonly row: { readonly [column: string]: JsonValue }; readonly active: boolean; readonly currentId: string | null } | null;
}

/** Colonnes que la saisie peut fournir. lineage_id, recorded_at, recorded_by et superseded_at sont posés par la base. */
export const INSERTABLE_COLUMNS = [
  'organization_id', 'property_id', 'management_unit_version_id', 'field_visit_id', 'field_visit_revision_id', 'soil_observation_id',
  'source_kind', 'source_attachment_id', 'source_locator', 'record_number_as_written', 'location_as_written', 'map_as_written',
  'observed_on', 'date_as_written', 'author_as_written', 'coordinate_x_as_written', 'coordinate_y_as_written', 'coordinate_crs_status',
  'coordinate_crs_as_written', 'coordinate_crs_epsg', 'coordinate_crs_evidence', 'altitude_value', 'altitude_unit', 'altitude_method',
  'altitude_source_as_written', 'slope_value', 'slope_unit', 'slope_method', 'aspect_as_written', 'aspect_azimuth_value', 'aspect_azimuth_unit',
  'aspect_method', 'aspect_normalization_rule', 'slope_position_as_written', 'topographic_position_as_written', 'topographic_position_normalized',
  'topographic_position_vocabulary', 'longitudinal_profile_as_written', 'contour_position_as_written', 'confinement_as_written',
  'lateral_flow_as_written', 'lateral_flow_normalized', 'lateral_flow_vocabulary', 'light_at_ground_class_as_written',
  'light_at_ground_normalized_class', 'light_at_ground_vocabulary', 'light_at_ground_method', 'geology_as_written', 'geology_source_kind',
  'geology_source_reference', 'geology_confidence', 'remarks_raw', 'confidence', 'supersedes_id', 'supersede_reason',
] as const;
export type InsertableColumn = (typeof INSERTABLE_COLUMNS)[number];
export type InsertRow = Partial<Record<InsertableColumn, JsonValue>>;

export type EntryPlan =
  | { readonly status: 'REFUSED'; readonly code: RefusalCode; readonly message: string }
  | { readonly status: 'INVALID'; readonly errors: readonly EntryIssue[]; readonly warnings: readonly EntryIssue[] }
  | { readonly status: 'READY'; readonly operation: 'CREATE' | 'CORRECT'; readonly row: InsertRow; readonly warnings: readonly EntryIssue[];
      readonly supersedes: string | null };

const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const isBlank = (s: string | undefined): s is undefined => s === undefined || s.trim() === '';
const issue = (code: string, field: string, message: string): EntryIssue => ({ code, field, message });
const refuse = (code: RefusalCode): EntryPlan => ({ status: 'REFUSED', code, message: REFUSAL_MESSAGES[code] });

/** Date civile AAAA-MM-JJ réelle (sans horloge : aucune comparaison à « aujourd'hui »). */
export function isCalendarDate(s: string): boolean {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(s);
  if (m === null) return false;
  const y = Number(m[1]), mo = Number(m[2]), d = Number(m[3]);
  const days = [31, (y % 4 === 0 && y % 100 !== 0) || y % 400 === 0 ? 29 : 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31];
  return mo >= 1 && mo <= 12 && d >= 1 && d <= (days[mo - 1] ?? 0);
}

export interface SlopeTriple { readonly value: string | null; readonly unit: string | null; readonly method: string | null }

/**
 * Contrôle de la pente brute. Valeur décimale positive ou nulle, au plus une décimale significative (numeric(6,1)) :
 * aucune valeur n'est arrondie ; « 12,5 » est lu comme « 12.5 » (séparateur seulement). Unité et méthode sont
 * exigées avec une valeur et ne sont jamais devinées. « Non relevée » doit être déclaré explicitement.
 * Hors domaine de calcul (angle ≥ 90°) : enregistré tel quel, simple avertissement (C2c rendra NON_EVALUABLE).
 */
export function checkSlope(value: string | undefined, unit: string | undefined, method: string | undefined, notObserved: boolean | undefined):
  { readonly errors: EntryIssue[]; readonly warnings: EntryIssue[]; readonly slope: SlopeTriple | null } {
  const errors: EntryIssue[] = [], warnings: EntryIssue[] = [];
  if (notObserved === true) {
    if (!isBlank(value) || !isBlank(unit) || !isBlank(method)) {
      errors.push(issue('NOT_OBSERVED_CONFLICT', 'slope', 'Pente déclarée non relevée mais valeur, unité ou méthode fournie'));
      return { errors, warnings, slope: null };
    }
    return { errors, warnings, slope: { value: null, unit: null, method: null } };
  }
  if (isBlank(value)) {
    errors.push(issue('MISSING_REQUIRED', 'slope_value', 'Valeur de pente absente : la fournir, ou déclarer explicitement la pente non relevée'));
    if (!isBlank(unit) || !isBlank(method)) errors.push(issue('SLOPE_PARTIAL', 'slope', 'Unité ou méthode fournie sans valeur de pente'));
    return { errors, warnings, slope: null };
  }
  const v = value.trim().replace(',', '.');
  let normalized: string | null = null;
  if (/^-/.test(v) && /^-\d+(\.\d+)?$/.test(v)) errors.push(issue('VALUE_NEGATIVE', 'slope_value', 'Valeur de pente négative refusée'));
  else if (!/^\d+(\.\d+)?$/.test(v)) errors.push(issue('VALUE_NOT_A_NUMBER', 'slope_value', 'Valeur de pente illisible (nombre décimal attendu)'));
  else {
    const [intPart = '', decPart = ''] = v.split('.');
    const int = intPart.replace(/^0+(?=\d)/, '');
    const dec = decPart.replace(/0+$/, '');
    if (dec.length > 1) errors.push(issue('VALUE_PRECISION_EXCEEDED', 'slope_value', 'Plus d\'une décimale : la valeur ne serait pas conservée telle quelle (aucun arrondi)'));
    else if (int.length > 5) errors.push(issue('VALUE_TOO_LARGE', 'slope_value', 'Valeur de pente hors de la capacité du champ (5 chiffres avant la virgule)'));
    else normalized = dec === '' ? int : `${int}.${dec}`;
  }
  if (isBlank(unit)) errors.push(issue('MISSING_REQUIRED', 'slope_unit', 'Unité de pente absente (slope_pct, deg ou gon)'));
  else if (!(SLOPE_UNITS as readonly string[]).includes(unit)) errors.push(issue('UNIT_NOT_SUPPORTED', 'slope_unit', 'Unité non prise en charge par le modèle (slope_pct, deg ou gon)'));
  if (isBlank(method)) errors.push(issue('MISSING_REQUIRED', 'slope_method', 'Méthode de mesure de la pente absente'));
  else if (!(SLOPE_METHODS as readonly string[]).includes(method)) errors.push(issue('METHOD_NOT_SUPPORTED', 'slope_method', `Méthode non prise en charge (${SLOPE_METHODS.join(', ')})`));
  if (errors.length > 0 || normalized === null || unit === undefined || method === undefined) return { errors, warnings, slope: null };
  const n = Number(normalized);
  if ((unit === 'deg' && n >= 90) || (unit === 'gon' && n >= 100)) {
    warnings.push(issue('OUT_OF_CALCULATION_DOMAIN', 'slope_value', 'Angle de 90° ou plus : enregistré tel quel ; la conversion de pente le déclarera non évaluable'));
  }
  return { errors, warnings, slope: { value: normalized, unit, method } };
}

function checkEnum(errors: EntryIssue[], field: string, v: string | undefined, allowed: readonly string[], label: string): string | null {
  if (isBlank(v)) { errors.push(issue('MISSING_REQUIRED', field, `${label} absente`)); return null; }
  if (!allowed.includes(v)) { errors.push(issue('VALUE_NOT_SUPPORTED', field, `${label} non prise en charge (${allowed.join(', ')})`)); return null; }
  return v;
}

const optText = (s: string | undefined): string | null => (isBlank(s) ? null : s.trim());

/** Nouvelle observation brute de pente. */
export function planCreate(input: SlopeEntryInput, ctx: EntryContext): EntryPlan {
  if (!ctx.propertyVisible) return refuse('PROPERTY_NOT_ACCESSIBLE');
  if (!ctx.propertyWritable) return refuse('WRITE_NOT_AUTHORIZED');
  const errors: EntryIssue[] = [];
  const s = checkSlope(input.slopeValue, input.slopeUnit, input.slopeMethod, input.slopeNotObserved);
  errors.push(...s.errors);
  const warnings: EntryIssue[] = [...s.warnings];
  const sourceKind = checkEnum(errors, 'source_kind', input.sourceKind, SOURCE_KINDS, 'Nature de la source');
  const confidence = checkEnum(errors, 'confidence', input.confidence, CONFIDENCES, 'Confiance');

  for (const [field, v] of [['management_unit_version_id', input.managementUnitVersionId], ['field_visit_revision_id', input.fieldVisitRevisionId],
    ['source_attachment_id', input.sourceAttachmentId], ['soil_observation_id', input.soilObservationId]] as const) {
    if (!isBlank(v) && !UUID.test(v.trim())) errors.push(issue('INVALID_UUID', field, 'Identifiant mal formé'));
  }
  if (isBlank(input.managementUnitVersionId)) errors.push(issue('MISSING_REQUIRED', 'management_unit_version_id', 'Version d\'unité de gestion absente'));
  else if (ctx.muVersion === null) errors.push(issue('MU_VERSION_NOT_ACCESSIBLE', 'management_unit_version_id', 'Version d\'unité de gestion absente ou hors de cette propriété'));
  else if (!ctx.muVersion.active) errors.push(issue('MU_VERSION_NOT_ACTIVE', 'management_unit_version_id', 'Version d\'unité de gestion corrigée depuis : citer l\'enregistrement en vigueur'));
  else if (ctx.muVersion.closed) warnings.push(issue('MU_VERSION_CLOSED', 'management_unit_version_id', 'Version d\'unité de gestion close (période terminée) : rattachement accepté tel que saisi'));

  const isField = sourceKind !== null && FIELD_SOURCES.includes(sourceKind);
  if (isField) {
    if (isBlank(input.fieldVisitRevisionId)) errors.push(issue('SOURCE_REQUIRES_VISIT', 'field_visit_revision_id', 'Une observation ou mesure de terrain cite la révision de visite'));
    else if (ctx.revision === null) errors.push(issue('REVISION_NOT_ACCESSIBLE', 'field_visit_revision_id', 'Révision de visite absente ou hors de cette propriété'));
    else if (!ctx.revision.active) errors.push(issue('REVISION_NOT_ACTIVE', 'field_visit_revision_id', 'Révision de visite remplacée : citer la révision en vigueur'));
  } else if (sourceKind !== null) {
    if (!isBlank(input.fieldVisitRevisionId) && sourceKind === 'DOCUMENT_TRANSCRIPTION') {
      errors.push(issue('SOURCE_FORBIDS_VISIT', 'field_visit_revision_id', 'Une transcription de document ne cite pas de visite'));
    } else if (!isBlank(input.fieldVisitRevisionId) && (ctx.revision === null || !ctx.revision.active)) {
      errors.push(issue(ctx.revision === null ? 'REVISION_NOT_ACCESSIBLE' : 'REVISION_NOT_ACTIVE', 'field_visit_revision_id', 'Révision de visite absente, hors de cette propriété ou remplacée'));
    }
    if (isBlank(input.sourceLocator) && isBlank(input.sourceAttachmentId)) {
      errors.push(issue('SOURCE_REQUIRES_LOCATOR', 'source_locator', 'Source hors terrain : référence (source_locator) ou pièce jointe exigée'));
    }
  }
  if (!isBlank(input.sourceAttachmentId) && !ctx.attachmentVisible) errors.push(issue('ATTACHMENT_NOT_ACCESSIBLE', 'source_attachment_id', 'Pièce jointe absente ou non autorisée'));
  if (!isBlank(input.soilObservationId)) {
    if (ctx.soilObservation === null) errors.push(issue('SOIL_OBSERVATION_NOT_ACCESSIBLE', 'soil_observation_id', 'Observation de sol absente ou hors de cette propriété'));
    else if (!ctx.soilObservation.active) errors.push(issue('SOIL_OBSERVATION_NOT_ACTIVE', 'soil_observation_id', 'Observation de sol corrigée depuis : citer l\'enregistrement en vigueur'));
  }
  if (!isBlank(input.observedOn) && !isCalendarDate(input.observedOn.trim())) errors.push(issue('DATE_INVALID', 'observed_on', 'Date invalide (AAAA-MM-JJ)'));
  const revisionUsable = isField && ctx.revision !== null;
  if (isBlank(input.observedOn) && isBlank(input.dateAsWritten) && !revisionUsable) {
    errors.push(issue('NOT_DATED', 'observed_on', 'Observation non datée : date, date telle qu\'écrite ou révision de visite exigée'));
  }

  if (errors.length > 0 || s.slope === null) return { status: 'INVALID', errors, warnings };
  const row: InsertRow = {
    organization_id: ctx.organizationId,
    property_id: input.propertyId,
    management_unit_version_id: ctx.muVersion!.id,
    field_visit_id: !isBlank(input.fieldVisitRevisionId) && ctx.revision !== null ? ctx.revision.visitId : null,
    field_visit_revision_id: !isBlank(input.fieldVisitRevisionId) && ctx.revision !== null ? ctx.revision.id : null,
    soil_observation_id: ctx.soilObservation?.id ?? null,
    source_kind: sourceKind,
    source_locator: optText(input.sourceLocator),
    source_attachment_id: isBlank(input.sourceAttachmentId) ? null : input.sourceAttachmentId.trim(),
    record_number_as_written: optText(input.recordNumberAsWritten),
    location_as_written: optText(input.locationAsWritten),
    observed_on: optText(input.observedOn),
    date_as_written: optText(input.dateAsWritten),
    author_as_written: optText(input.authorAsWritten),
    slope_value: s.slope.value,
    slope_unit: s.slope.unit,
    slope_method: s.slope.method,
    confidence,
    remarks_raw: optText(input.remarks),
  };
  return { status: 'READY', operation: 'CREATE', row, warnings, supersedes: null };
}

const asText = (v: JsonValue | undefined): string | null => (v === null || v === undefined ? null : String(v));
/** Décimal en texte sans zéros non significatifs (« 14.0 » = « 14 ») : comparaison seulement, rien n'est enregistré ainsi. */
const normDec = (v: string | null): string | null => (v === null ? null : v.includes('.') ? v.replace(/0+$/, '').replace(/\.$/, '') : v);

/**
 * Correction : nouvelle version de la même observation. Toutes les colonnes saisissables de la version visée sont
 * reprises à l'identique ; seules la pente (valeur, unité, méthode) et la confiance peuvent changer ; le motif est exigé.
 */
export function planCorrection(input: SlopeCorrectionInput, ctx: EntryContext): EntryPlan {
  if (!ctx.propertyVisible) return refuse('PROPERTY_NOT_ACCESSIBLE');
  if (!UUID.test(input.observationId.trim()) || ctx.target === null) return refuse('OBSERVATION_NOT_ACCESSIBLE');
  if (asText(ctx.target.row['property_id']) !== input.propertyId) return refuse('OBSERVATION_NOT_ACCESSIBLE');
  if (!ctx.propertyWritable) return refuse('WRITE_NOT_AUTHORIZED');
  const errors: EntryIssue[] = [], warnings: EntryIssue[] = [];
  if (!ctx.target.active) {
    errors.push(issue('OBSERVATION_ALREADY_CORRECTED', 'observation_id',
      `Version déjà corrigée : corriger la version en vigueur${ctx.target.currentId === null ? '' : ` (${ctx.target.currentId})`}`));
  }
  if (isBlank(input.reason)) errors.push(issue('REASON_REQUIRED', 'reason', 'Motif de correction exigé'));
  const old: SlopeTriple = { value: normDec(asText(ctx.target.row['slope_value'])), unit: asText(ctx.target.row['slope_unit']), method: asText(ctx.target.row['slope_method']) };
  const slopeGiven = input.slopeNotObserved === true || !isBlank(input.slopeValue) || !isBlank(input.slopeUnit) || !isBlank(input.slopeMethod);
  let slope: SlopeTriple = old;
  if (slopeGiven) {
    // Une correction de pente redonne explicitement les trois éléments (aucun n'est repris en silence de l'ancienne version).
    const s = checkSlope(input.slopeValue, input.slopeUnit, input.slopeMethod, input.slopeNotObserved);
    errors.push(...s.errors);
    warnings.push(...s.warnings);
    if (s.slope !== null) slope = s.slope;
  }
  let confidence = asText(ctx.target.row['confidence']);
  if (!isBlank(input.confidence)) confidence = checkEnum(errors, 'confidence', input.confidence, CONFIDENCES, 'Confiance') ?? confidence;
  if (errors.length === 0 && slope.value === old.value && slope.unit === old.unit && slope.method === old.method
      && confidence === asText(ctx.target.row['confidence'])) {
    errors.push(issue('NO_CHANGE', 'slope', 'Correction sans changement de la pente ni de la confiance'));
  }
  if (errors.length > 0) return { status: 'INVALID', errors, warnings };
  const row: InsertRow = {};
  for (const c of INSERTABLE_COLUMNS) {
    const v = ctx.target.row[c];
    if (v !== undefined) row[c] = v;
  }
  if (slopeGiven) {
    row.slope_value = slope.value;
    row.slope_unit = slope.unit;
    row.slope_method = slope.method;
  }
  row.confidence = confidence;
  row.supersedes_id = asText(ctx.target.row['id']);
  row.supersede_reason = input.reason!.trim();
  return { status: 'READY', operation: 'CORRECT', row, warnings, supersedes: asText(ctx.target.row['id']) };
}
