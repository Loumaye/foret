/**
 * 5D-D2c lot C — qualification scientifique (R-06, D2C-D6), compatibilité d'écorce (D2C-D7) et sélectionnabilité des
 * méthodes (D2C-D5, D2C-D12).
 *
 * Trois dimensions indépendantes, vérifiées séparément :
 *  - état technique (`lifecycle`, garde commune 0010) ;
 *  - droits d'usage et de diffusion (`rights`) ;
 *  - statut de validation scientifique (`MethodQualification`, acte humain tracé).
 * Aucune ne se déduit d'une autre : activer une version ne la qualifie pas ; la qualifier ne donne aucun droit ; un droit
 * d'usage ne la rend pas fiable.
 */
import { methodUsabilityReasons } from './catalogue.ts';
import { validateScientificRounding } from './rounding.ts';
import type {
  CampaignBarkProfile, MethodQualification, RequiredBark, ScientificLevel, SpeciesCategory, VolumeMethodVersion,
} from './types.ts';

const cmp = (a: string, b: string): number => (a < b ? -1 : a > b ? 1 : 0);

export const REQUIREMENT_KEYS = ['sourceVerified', 'volumeDefinition', 'validityDomain', 'numericalChecks', 'provenanceRights'] as const;
/** Nombre minimal de valeurs de contrôle indépendantes pour VALIDE (Q-T4 : trois lorsque la méthode s'y prête). */
export const MIN_INDEPENDENT_CHECKS_FOR_VALIDATION = 3;
export const NO_COMPATIBLE_VALIDATED_TARIFF_MESSAGE = 'Aucun tarif validé compatible avec la convention d’écorce choisie n’est disponible.';

/**
 * Lacunes qui interdisent le statut VALIDE, calculées sur la version de méthode elle-même (indépendamment de ce que
 * déclare la qualification) : la qualification ne peut jamais couvrir une information absente.
 */
export function validationGaps(m: VolumeMethodVersion, q: MethodQualification | null): string[] {
  const out: string[] = [];
  const s = m.scientific.status;
  if (s === 'NOT_ASSESSED' || s === 'TRANSCRIBED_UNVERIFIED') out.push('SCIENTIFIC_STATUS_INSUFFICIENT');
  if (s === 'SYNTHETIC_TEST_ONLY') out.push('SYNTHETIC_METHOD_NEVER_VALIDATED');
  if (m.family === 'MANUAL_VOLUME' || m.family === 'LOG_SCALING') out.push('FAMILY_NOT_QUALIFIABLE');
  if (m.content.kind === 'NOT_LOADED') out.push('METHOD_CONTENT_NOT_LOADED');
  if (m.sourceDocument.trim().length === 0) out.push('SOURCE_MISSING');
  const d = m.volumeDefinition;
  if (d.bark === 'UNSPECIFIED') out.push('VOLUME_BARK_UNSPECIFIED');
  if (d.topCut.kind === 'NONE_DECLARED') out.push('VOLUME_TOP_CUT_UNDECLARED');
  if (d.sourceLabel.trim().length === 0) out.push('VOLUME_DEFINITION_LABEL_MISSING');
  for (const i of m.inputs) {
    if (i.quantity === 'SELECTION_PARAMETER') continue;
    const dom = m.validityDomain[i.name];
    if (dom === undefined || dom.min === null || dom.max === null) out.push(`VALIDITY_DOMAIN_OPEN:${i.name}`);
  }
  if (m.tests.length < MIN_INDEPENDENT_CHECKS_FOR_VALIDATION) out.push('INDEPENDENT_CHECKS_INSUFFICIENT');
  const r = m.scientificRounding;
  if (r.status === 'NOT_ASSESSED') out.push('ROUNDING_NOT_ASSESSED');
  if (r.status === 'PRESCRIBED_UNDOCUMENTED') out.push('ROUNDING_PRESCRIBED_UNDOCUMENTED');
  if (validateScientificRounding(m, r).length > 0) out.push('ROUNDING_DECLARATION_INVALID');
  if (q === null) {
    out.push('QUALIFICATION_ABSENT');
    return out;
  }
  for (const k of REQUIREMENT_KEYS) {
    const req = q.requirements[k];
    if (!req.satisfied || req.evidence.trim().length === 0) out.push(`REQUIREMENT_NOT_SATISFIED:${k}`);
  }
  if (q.verifiedBy === null || q.verifiedBy.trim().length === 0) out.push('VERIFIER_MISSING');
  return out;
}

export interface LevelAssessment {
  readonly level: ScientificLevel;
  /** Qualification en vigueur retenue (`null` = aucune) */
  readonly qualificationId: string | null;
  readonly selfVerified: boolean;
  /** Motifs (absence, ambiguïté, incohérence) ; vide si le niveau déclaré est retenu tel quel. */
  readonly reasons: readonly string[];
}

/**
 * Niveau scientifique EFFECTIF d'une version : la qualification en vigueur (non remplacée) de cette version. Sans
 * qualification : BROUILLON. Deux qualifications en vigueur : BROUILLON (ambiguïté). Qualification VALIDE contredite par
 * les lacunes de la version, ou EXPÉRIMENTALE sur une méthode synthétique publiée… : BROUILLON (incohérence), jamais un
 * niveau supérieur à celui que les preuves établissent.
 */
export function assessScientificLevel(m: VolumeMethodVersion, qualifications: readonly MethodQualification[]): LevelAssessment {
  const mine = qualifications.filter((q) => q.methodVersionId === m.id);
  const superseded = new Set(mine.flatMap((q) => (q.supersedesId === null ? [] : [q.supersedesId])));
  const current = mine.filter((q) => !superseded.has(q.id));
  if (current.length === 0) return { level: 'BROUILLON', qualificationId: null, selfVerified: false, reasons: ['QUALIFICATION_ABSENT'] };
  if (current.length > 1) return { level: 'BROUILLON', qualificationId: null, selfVerified: false, reasons: ['QUALIFICATION_AMBIGUOUS', ...current.map((q) => q.id).sort(cmp)] };
  const q = current[0]!;
  if (q.level === 'VALIDE') {
    const gaps = validationGaps(m, q);
    if (gaps.length > 0) return { level: 'BROUILLON', qualificationId: q.id, selfVerified: q.selfVerified, reasons: ['QUALIFICATION_INCONSISTENT', ...gaps] };
  }
  if (q.level === 'EXPERIMENTAL' && m.content.kind === 'NOT_LOADED') {
    return { level: 'BROUILLON', qualificationId: q.id, selfVerified: q.selfVerified, reasons: ['QUALIFICATION_INCONSISTENT', 'METHOD_CONTENT_NOT_LOADED'] };
  }
  return { level: q.level, qualificationId: q.id, selfVerified: q.selfVerified, reasons: [] };
}

// ---------------------------------------------------------------- écorce (D2C-D7)

export type BarkCheck =
  | { readonly ok: true; readonly required: RequiredBark | null }
  | { readonly ok: false; readonly reason: string; readonly missing: readonly string[] };

/**
 * Convention d'écorce exigée par le profil de campagne pour une essence (exception par essence d'abord, sinon catégorie
 * feuillu / résineux du référentiel), comparée à celle que le tarif CALCULE réellement. Sans profil choisi : aucune
 * exigence vérifiable (le résultat ne pourra pas servir de référence). Aucune conversion n'est jamais appliquée.
 */
export function checkBark(profile: CampaignBarkProfile | null, categories: Readonly<Record<string, SpeciesCategory>>, speciesCode: string, m: VolumeMethodVersion): BarkCheck {
  if (profile === null) return { ok: true, required: null };
  const exception = profile.speciesExceptions[speciesCode];
  let required: RequiredBark;
  if (exception !== undefined) required = exception;
  else {
    const cat = categories[speciesCode];
    if (cat === undefined) return { ok: false, reason: 'SPECIES_CATEGORY_UNKNOWN', missing: [speciesCode] };
    required = cat === 'broadleaf' ? profile.broadleaf : profile.conifer;
  }
  const provided = m.volumeDefinition.bark;
  if (provided === 'UNSPECIFIED') return { ok: false, reason: 'METHOD_BARK_UNSPECIFIED', missing: [`required:${required}`, 'method:UNSPECIFIED'] };
  if (provided !== required) return { ok: false, reason: 'BARK_CONVENTION_INCOMPATIBLE', missing: [`required:${required}`, `method:${provided}`] };
  return { ok: true, required };
}

// ---------------------------------------------------------------- sélectionnabilité (aucun choix automatique)

export interface MethodSelectability {
  readonly methodVersionId: string;
  readonly methodRef: string;
  readonly level: ScientificLevel;
  /** utilisable pour une simulation (EXPÉRIMENTALE ou VALIDÉE) pour cette essence */
  readonly forSimulation: boolean;
  /** utilisable comme tarif de référence pour cette essence */
  readonly forReference: boolean;
  readonly reasons: readonly string[];
}

/**
 * Pour une essence et un profil d'écorce : chaque méthode du catalogue est-elle utilisable en simulation, comme référence,
 * et sinon pourquoi. N'ORDONNE ni ne CHOISIT rien : le gestionnaire choisit explicitement (D2C-D5) ; aucun numéro de tarif
 * n'est proposé (D2C-D12).
 */
export function methodSelectability(
  methods: readonly VolumeMethodVersion[], qualifications: readonly MethodQualification[], profile: CampaignBarkProfile | null,
  categories: Readonly<Record<string, SpeciesCategory>>, speciesCode: string,
): MethodSelectability[] {
  return [...methods].sort((a, b) => cmp(a.id, b.id)).map((m) => {
    const reasons: string[] = [...methodUsabilityReasons(m)];
    if (!m.speciesScope.includes(speciesCode)) reasons.push('SPECIES_NOT_COVERED_BY_METHOD');
    const lvl = assessScientificLevel(m, qualifications);
    if (lvl.level === 'BROUILLON') reasons.push('METHOD_SCIENTIFIC_LEVEL_BROUILLON');
    const bark = checkBark(profile, categories, speciesCode, m);
    if (!bark.ok) reasons.push(bark.reason);
    const usable = reasons.length === 0;
    const refReasons = [...reasons];
    if (lvl.level === 'EXPERIMENTAL') refReasons.push('METHOD_NOT_VALIDATED_FOR_REFERENCE');
    if (m.scientific.status === 'SYNTHETIC_TEST_ONLY') refReasons.push('SYNTHETIC_METHOD_NOT_FOR_REFERENCE');
    if (profile === null) refReasons.push('BARK_PROFILE_NOT_CHOSEN');
    return {
      methodVersionId: m.id, methodRef: `${m.methodCode}@${m.version}`, level: lvl.level, forSimulation: usable, forReference: refReasons.length === 0,
      reasons: [...new Set(refReasons)],
    };
  });
}

/** Message explicite quand aucune méthode VALIDÉE ne respecte la convention d'écorce choisie (R-02 : aucune n'est fabriquée). */
export function referenceAvailability(rows: readonly MethodSelectability[]): { readonly available: boolean; readonly message: string | null } {
  const ok = rows.some((r) => r.forReference);
  return { available: ok, message: ok ? null : NO_COMPATIBLE_VALIDATED_TARIFF_MESSAGE };
}
