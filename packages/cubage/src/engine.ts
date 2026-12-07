/**
 * 5D-D2c.3 — calcul de cubage sur un inventaire au compas et comparaison de méthodes.
 *
 * - Le volume d'un arbre n'est calculé que par la méthode explicitement choisie pour lui (choix motivé, signé, daté) ;
 *   aucun choix implicite, aucune préséance entre choix : deux choix applicables = SELECTION_AMBIGUOUS.
 * - Un volume saisi manuellement est identifié comme tel ; il n'est jamais combiné à une méthode pour le même arbre.
 * - Un agrégat n'est calculé que si tous ses arbres ont un volume et une même définition de volume ; sinon NON_EVALUABLE.
 * - L'extrapolation à l'hectare réutilise le contexte et l'estimateur de @foret/caliper-inventory (donc de 4C).
 * - Les mesures et l'inventaire ne sont jamais modifiés : changer de méthode = nouveau calcul sur la même empreinte
 *   d'inventaire.
 */
import { canonicalJson, sha256Hex } from '@foret/canonical';
import {
  estimatePerHa, groupEquals, speciesKey, toCanonicalValue,
  type CaliperResult, type EstimateUncertainty, type GroupKey, type NormalizedTree,
} from '@foret/caliper-inventory';
import { convertValue } from '@foret/units';
import { definitionKey, evaluateContent, methodContentHash, methodUsabilityReasons, validateVolumeDefinition } from './catalogue.ts';
import { assessScientificLevel, checkBark, type LevelAssessment } from './qualification.ts';
import {
  CUBAGE_ENGINE, CUBAGE_INPUT_SPEC, SCIENTIFIC_LEVELS,
  type CampaignBarkProfile, type ManualVolume, type MethodAssignment, type MethodInput, type MethodQualification, type ScientificLevel, type SpeciesCategory,
  type VolumeDefinition, type VolumeMethodVersion,
} from './types.ts';
import type { CutDefinition } from '@foret/caliper-inventory';

const cmp = (a: string, b: string): number => (a < b ? -1 : a > b ? 1 : 0);

export interface CubageRequest {
  readonly label: string;
  readonly inventory: CaliperResult;
  readonly methods: readonly VolumeMethodVersion[];
  readonly assignments: readonly MethodAssignment[];
  readonly manualVolumes: readonly ManualVolume[];
  /** Territoire du peuplement (code du référentiel des territoires) ; `null` = inconnu. */
  readonly territoryCode: string | null;
  /** Accepter un diamètre représentatif de classe (convention explicite de l'inventaire) comme entrée : décision humaine. */
  readonly acceptClassRepresentativeDiameter: boolean;
  /**
   * Lot C (R-06) : qualifications scientifiques connues des méthodes fournies (historique compris). Une méthode sans
   * qualification en vigueur est BROUILLON : aucun calcul.
   */
  readonly qualifications: readonly MethodQualification[];
  /**
   * Lot C (D2C-D7) : profil d'écorce CHOISI pour la campagne (instantané du choix enregistré) ; `null` = aucun choix connu
   * (inventaire historique) : volumes calculables en simulation seulement, jamais de référence.
   */
  readonly barkProfile: CampaignBarkProfile | null;
  /** Catégorie feuillu / résineux des essences (référentiel `ref.species.species_group`), nécessaire au profil d'écorce. */
  readonly speciesCategories: Readonly<Record<string, SpeciesCategory>>;
}

export type TreeVolume =
  | {
      readonly treeId: string;
      readonly status: 'COMPUTED';
      readonly volumeM3: number;
      readonly origin: 'METHOD' | 'MANUAL';
      readonly methodRef: string | null;
      readonly assignmentId: string | null;
      readonly definition: VolumeDefinition;
      readonly definitionKey: string;
      readonly approximation: boolean;
      readonly synthetic: boolean;
      /** Lot C : niveau scientifique de la méthode (`null` pour un volume saisi). */
      readonly scientificLevel: ScientificLevel | null;
      /** Lot C (R-09) : arrondis scientifiques appliqués (traçabilité) ; `roundingNotApplied` : prescrit mais non documenté. */
      readonly roundingApplied: readonly string[];
      readonly roundingNotApplied: boolean;
      /**
       * Lot D (Q-T3) : provenance de chaque entrée mesurée autre que le diamètre (FIELD_MEASURED, ESTIMATED, CALCULATED,
       * IMPORTED ou UNDECLARED) ; vide pour un volume saisi ou une méthode au seul diamètre.
       */
      readonly inputProvenance: Readonly<Record<string, string>>;
    }
  | { readonly treeId: string; readonly status: 'NON_EVALUABLE'; readonly reason: string; readonly missing: readonly string[]; readonly methodRef: string | null }
  | { readonly treeId: string; readonly status: 'OUT_OF_POPULATION' };

export type CubageGroup = GroupKey | { readonly kind: 'product'; readonly code: string };

export type CubageValue =
  | {
      readonly status: 'COMPUTED';
      readonly value: number;
      readonly unit: 'm3' | 'm3_ha';
      readonly method: string;
      readonly definitionKey: string | null;
      readonly definition: VolumeDefinition | null;
      readonly methodRefs: readonly string[];
      readonly manualTrees: number;
      readonly approximation: boolean;
      readonly synthetic: boolean;
      /** Lot C (R-06) : au moins un volume d'arbre issu d'une méthode EXPÉRIMENTALE (simulation, jamais officiel). */
      readonly experimental: boolean;
      readonly uncertainty: EstimateUncertainty;
      readonly provenance: Readonly<Record<string, unknown>>;
    }
  | { readonly status: 'NON_EVALUABLE'; readonly reason: string; readonly missing: readonly string[]; readonly details?: Readonly<Record<string, readonly string[]>> };

export interface CubageRow { readonly metric: 'volume' | 'volume_ha'; readonly group: CubageGroup; readonly value: CubageValue }

export interface CubageIssue { readonly code: string; readonly severity: 'blocking' | 'warning' | 'info'; readonly message: string; readonly path?: string }

export interface MethodUsed {
  readonly ref: string;
  readonly id: string;
  readonly contentHash: string;
  readonly family: string;
  readonly scientificStatus: string;
  readonly rightsStatus: string;
  readonly definition: VolumeDefinition;
  /** Lot C : les trois dimensions sont restituées séparément. */
  readonly lifecycle: string;
  readonly scientificLevel: ScientificLevel;
  readonly qualificationId: string | null;
  readonly selfVerified: boolean;
  readonly roundingStatus: string;
}

/**
 * Lot C (R-06) : un résultat ne peut devenir VOLUME DE RÉFÉRENCE (PSG, totaux officiels, volumes officiels à l'hectare,
 * exports officiels) que si `eligible` ; sinon il reste une simulation, avec ses motifs.
 */
export interface ReferenceEligibility { readonly eligible: boolean; readonly reasons: readonly string[] }

export type CubageResult =
  | {
      readonly status: 'COMPUTED';
      readonly engine: typeof CUBAGE_ENGINE;
      readonly label: string;
      readonly inputsHash: string;
      readonly inventoryInputsHash: string;
      readonly trees: readonly TreeVolume[];
      readonly rows: readonly CubageRow[];
      readonly methodsUsed: readonly MethodUsed[];
      readonly synthetic: boolean;
      /** Lot C : au moins une méthode EXPÉRIMENTALE utilisée : simulation seulement. */
      readonly experimental: boolean;
      readonly referenceEligibility: ReferenceEligibility;
      readonly issues: readonly CubageIssue[];
    }
  | { readonly status: 'INVALID'; readonly engine: typeof CUBAGE_ENGINE; readonly issues: readonly CubageIssue[] };

const methodRef = (m: VolumeMethodVersion) => `${m.methodCode}@${m.version}`;

function blocking(code: string, message: string, path?: string): CubageIssue {
  return path === undefined ? { code, severity: 'blocking', message } : { code, severity: 'blocking', message, path };
}

export function validateCubageRequest(r: CubageRequest): CubageIssue[] {
  const out: CubageIssue[] = [];
  if (r.inventory.status !== 'COMPUTED') return [blocking('INVENTORY_NOT_COMPUTED', 'Inventaire invalide : aucun cubage possible', 'inventory')];
  if (r.label.trim().length === 0) out.push(blocking('SIMULATION_LABEL_MISSING', 'Libellé de simulation manquant', 'label'));
  const treeIds = new Set(r.inventory.trees.map((t) => t.id));
  const methodIds = new Set<string>();
  r.methods.forEach((m, i) => {
    if (methodIds.has(m.id)) out.push(blocking('METHOD_ID_DUPLICATE', `Méthode dupliquée : ${m.id}`, `methods[${i}]`));
    methodIds.add(m.id);
  });
  const ids = new Set<string>();
  r.assignments.forEach((a, i) => {
    const p = `assignments[${i}]`;
    if (a.id.length === 0 || ids.has(a.id)) out.push(blocking('ASSIGNMENT_ID_INVALID', `Identifiant de choix manquant ou dupliqué : ${a.id}`, p));
    ids.add(a.id);
    if (!methodIds.has(a.methodVersionId)) out.push(blocking('ASSIGNMENT_METHOD_UNKNOWN', `Méthode choisie absente du catalogue fourni : ${a.methodVersionId}`, `${p}.methodVersionId`));
    if (a.reason.trim().length === 0) out.push(blocking('ASSIGNMENT_REASON_MISSING', 'Choix sans motif', `${p}.reason`));
    if (a.decidedBy.trim().length === 0 || a.decidedAt.trim().length === 0) out.push(blocking('ASSIGNMENT_AUTHOR_MISSING', 'Choix sans auteur ou sans date', p));
    if (a.scope.kind === 'SPECIES' && a.scope.codes.length === 0) out.push(blocking('ASSIGNMENT_SCOPE_EMPTY', 'Choix par essence sans essence', `${p}.scope`));
    if (a.scope.kind === 'TREE_GROUP') {
      if (a.scope.treeIds.length === 0 || a.scope.code.trim().length === 0) out.push(blocking('ASSIGNMENT_SCOPE_EMPTY', 'Groupe d’arbres vide ou sans code', `${p}.scope`));
      const unknown = a.scope.treeIds.filter((t) => !treeIds.has(t));
      if (unknown.length > 0) out.push(blocking('ASSIGNMENT_TREE_UNKNOWN', `Arbres inconnus : ${unknown.join(', ')}`, `${p}.scope`));
    }
    for (const [k, v] of Object.entries(a.parameters)) if (!Number.isFinite(v)) out.push(blocking('ASSIGNMENT_PARAMETER_INVALID', `Paramètre invalide : ${k}`, `${p}.parameters.${k}`));
  });
  const manualTrees = new Set<string>();
  r.manualVolumes.forEach((m, i) => {
    const p = `manualVolumes[${i}]`;
    if (!treeIds.has(m.treeId)) out.push(blocking('MANUAL_VOLUME_TREE_UNKNOWN', `Arbre inconnu : ${m.treeId}`, p));
    if (manualTrees.has(m.treeId)) out.push(blocking('MANUAL_VOLUME_DUPLICATE', `Deux volumes saisis pour ${m.treeId}`, p));
    manualTrees.add(m.treeId);
    if (!(Number.isFinite(m.value) && m.value >= 0)) out.push(blocking('MANUAL_VOLUME_INVALID', 'Volume saisi invalide', `${p}.value`));
    if (m.note.trim().length === 0 || m.enteredBy.trim().length === 0 || m.enteredAt.trim().length === 0) out.push(blocking('MANUAL_VOLUME_PROVENANCE_MISSING', 'Volume saisi sans note, auteur ou date', p));
    for (const iss of validateVolumeDefinition(m.definition, `${p}.definition`)) out.push(blocking(iss.code, iss.message, iss.path));
  });
  // Lot C : qualifications, profil d'écorce, catégories d'essences.
  const qIds = new Set<string>();
  r.qualifications.forEach((q, i) => {
    const p = `qualifications[${i}]`;
    if (q.id.length === 0 || qIds.has(q.id)) out.push(blocking('QUALIFICATION_ID_INVALID', `Identifiant de qualification manquant ou dupliqué : ${q.id}`, p));
    qIds.add(q.id);
    if (!(SCIENTIFIC_LEVELS as readonly string[]).includes(q.level)) out.push(blocking('QUALIFICATION_LEVEL_INVALID', `Statut scientifique inconnu : ${String(q.level)}`, `${p}.level`));
    if (q.qualifiedBy.trim().length === 0 || q.qualifiedAt.trim().length === 0) out.push(blocking('QUALIFICATION_AUTHOR_MISSING', 'Qualification sans auteur ou sans date', p));
  });
  const BARKS = ['OVER_BARK', 'UNDER_BARK'];
  const bp = r.barkProfile;
  if (bp !== null) {
    if (bp.choiceRef.trim().length === 0 || bp.profileCode.trim().length === 0) out.push(blocking('BARK_PROFILE_REF_MISSING', 'Profil d’écorce sans référence de choix ou de profil', 'barkProfile'));
    if (!BARKS.includes(bp.broadleaf) || !BARKS.includes(bp.conifer) || Object.values(bp.speciesExceptions).some((b) => !BARKS.includes(b))) {
      out.push(blocking('BARK_PROFILE_INVALID', 'Convention d’écorce inconnue dans le profil (sur écorce ou sous écorce seulement)', 'barkProfile'));
    }
  }
  for (const [k, c] of Object.entries(r.speciesCategories)) if (c !== 'broadleaf' && c !== 'conifer') out.push(blocking('SPECIES_CATEGORY_INVALID', `Catégorie inconnue pour ${k}`, `speciesCategories.${k}`));
  return out;
}

function assignmentMatches(a: MethodAssignment, t: NormalizedTree): boolean {
  switch (a.scope.kind) {
    case 'ALL_TREES': return true;
    case 'SPECIES': return t.species.kind === 'SPECIES' && a.scope.codes.includes(t.species.code);
    case 'TREE_GROUP': return a.scope.treeIds.includes(t.id);
  }
}

/** Volume d'un arbre selon le choix explicite qui le couvre. */
export function treeVolume(r: CubageRequest, t: NormalizedTree, methods: ReadonlyMap<string, VolumeMethodVersion>, levels?: ReadonlyMap<string, LevelAssessment>): TreeVolume {
  const ne = (reason: string, missing: readonly string[] = [], ref: string | null = null): TreeVolume => ({ treeId: t.id, status: 'NON_EVALUABLE', reason, missing, methodRef: ref });
  if (t.population === 'BELOW_THRESHOLD') return { treeId: t.id, status: 'OUT_OF_POPULATION' };
  if (t.population === 'EXCLUDED_BY_PROTOCOL') return { treeId: t.id, status: 'OUT_OF_POPULATION' };
  if (t.population === 'UNRESOLVED') return ne('POPULATION_MEMBERSHIP_UNRESOLVED', [t.populationReason ?? 'population']);
  const manual = r.manualVolumes.find((m) => m.treeId === t.id);
  const matched = r.assignments.filter((a) => assignmentMatches(a, t));
  if (manual !== undefined && matched.length > 0) return ne('MANUAL_AND_METHOD_CONFLICT', [manual.treeId, ...matched.map((a) => a.id)]);
  if (manual !== undefined) {
    const v = convertValue(manual.value, manual.definition.unit, 'm3');
    if (!v.ok) return ne('VOLUME_UNIT_INVALID', [manual.definition.unit]);
    return { treeId: t.id, status: 'COMPUTED', volumeM3: v.value, origin: 'MANUAL', methodRef: null, assignmentId: null, definition: manual.definition, definitionKey: definitionKey(manual.definition), approximation: false, synthetic: false, scientificLevel: null, roundingApplied: [], roundingNotApplied: false, inputProvenance: {} };
  }
  if (matched.length === 0) return ne('NO_METHOD_SELECTED');
  if (matched.length > 1) return ne('SELECTION_AMBIGUOUS', matched.map((a) => a.id).sort(cmp));
  const a = matched[0]!;
  const m = methods.get(a.methodVersionId);
  if (m === undefined) return ne('ASSIGNMENT_METHOD_UNKNOWN', [a.methodVersionId]);
  const ref = methodRef(m);
  const unusable = methodUsabilityReasons(m);
  if (unusable.length > 0) return ne(unusable[0]!, unusable, ref);
  // Lot C (R-06) : une méthode BROUILLON n'est utilisée dans aucun calcul (ni simulation ni référence).
  const lvl = levels?.get(m.id) ?? assessScientificLevel(m, r.qualifications);
  if (lvl.level === 'BROUILLON') return ne('METHOD_SCIENTIFIC_LEVEL_BROUILLON', lvl.reasons, ref);
  if (t.species.kind === 'SPECIES_MISSING') return ne('SPECIES_MISSING', ['speciesCode'], ref);
  if (t.species.kind === 'SPECIES_UNKNOWN') return ne('SPECIES_UNKNOWN', [t.species.raw], ref);
  if (!m.speciesScope.includes(t.species.code)) return ne('SPECIES_NOT_COVERED_BY_METHOD', [t.species.code], ref);
  // Lot C (D2C-D7) : la convention d'écorce que le tarif CALCULE doit être celle du profil de campagne ; aucune conversion.
  const bark = checkBark(r.barkProfile, r.speciesCategories, t.species.code, m);
  if (!bark.ok) return ne(bark.reason, bark.missing, ref);
  if (m.territorialScope.kind === 'TERRITORIES') {
    if (r.territoryCode === null) return ne('TERRITORY_UNKNOWN', ['territoryCode'], ref);
    if (!m.territorialScope.codes.includes(r.territoryCode)) return ne('TERRITORY_NOT_COVERED', [r.territoryCode], ref);
  }
  const bindings = new Map<string, number>();
  const provenance: Record<string, string> = {};
  let approximation = false;
  for (const i of m.inputs) {
    if (i.quantity === 'SELECTION_PARAMETER') {
      const v = a.parameters[i.parameterCode ?? ''];
      if (v === undefined) return ne('SELECTION_PARAMETER_MISSING', [i.parameterCode ?? i.name], ref);
      bindings.set(i.name, v);
      continue;
    }
    let raw: number;
    let from: string;
    if (i.quantity === 'DBH') {
      if (t.dbh.status !== 'AVAILABLE') return ne(t.dbh.reason, ['dbh'], ref);
      // Lot C (D2C-D2) : diamètre mesuré hors hauteur nominale, accepté par une règle de protocole qui n'en couvre pas le cubage.
      if (t.measurementException !== null && !t.measurementException.appliesTo.includes('VOLUME')) return ne('HEIGHT_EXCEPTION_NOT_APPLICABLE', ['dbh', t.measurementException.ruleRef], ref);
      if (t.dbh.origin === 'CLASS_REPRESENTATIVE') {
        if (!r.acceptClassRepresentativeDiameter) return ne('CLASS_REPRESENTATIVE_NOT_ACCEPTED', ['dbh'], ref);
        approximation = true;
      }
      raw = t.dbh.valueCm;
      from = 'cm';
    } else if (i.quantity === 'TOTAL_HEIGHT') {
      if (t.totalHeightM === null) return ne('HEIGHT_REQUIRED_NOT_MEASURED', ['totalHeightM'], ref);
      raw = t.totalHeightM;
      from = 'm';
      provenance[i.name] = t.supplementary?.totalHeight?.provenance ?? 'UNDECLARED';
    } else {
      // Lot D (Q-T3) : donnée facultative à l'inventaire, obligatoire ici parce que la méthode choisie la déclare.
      const b = supplementaryInput(i, t);
      if (!b.ok) return ne(b.reason, b.missing, ref);
      raw = b.value;
      from = b.unit;
      provenance[i.name] = b.provenance;
    }
    // Lot D : provenance restreinte par la source (une provenance non déclarée n'est jamais admise par une restriction).
    if (i.acceptedProvenance !== undefined && !(i.acceptedProvenance as readonly string[]).includes(provenance[i.name] ?? 'UNDECLARED')) {
      return ne('INPUT_PROVENANCE_NOT_ACCEPTED', [i.name, provenance[i.name] ?? 'UNDECLARED'], ref);
    }
    const c = i.quantity === 'DMM' ? convertRate(raw, i.unit ?? '', i.perUnit ?? '') : convertValue(raw, from, i.unit ?? '');
    if (!c.ok) return ne('INPUT_UNIT_INVALID', [i.name], ref);
    bindings.set(i.name, c.value);
  }
  const e = evaluateContent(m, bindings);
  if (!e.ok) return ne(e.reason, e.missing, ref);
  return {
    treeId: t.id, status: 'COMPUTED', volumeM3: e.value, origin: 'METHOD', methodRef: ref, assignmentId: a.id, definition: m.volumeDefinition,
    definitionKey: definitionKey(m.volumeDefinition), approximation, synthetic: m.scientific.status === 'SYNTHETIC_TEST_ONLY',
    scientificLevel: lvl.level, roundingApplied: e.roundingApplied, roundingNotApplied: e.roundingNotApplied, inputProvenance: provenance,
  };
}

/**
 * Lot D (Q-T3) : valeur d'une entrée supplémentaire pour un arbre. Absente → NON_EVALUABLE ; découpe ou hauteur de mesure
 * différente de celle de la source → NON_EVALUABLE (aucune équivalence ni conversion supposée).
 */
function supplementaryInput(i: MethodInput, t: NormalizedTree):
  | { readonly ok: true; readonly value: number; readonly unit: string; readonly provenance: string }
  | { readonly ok: false; readonly reason: string; readonly missing: readonly string[] } {
  const s = t.supplementary;
  switch (i.quantity) {
    case 'CUT_HEIGHT': {
      const c = s?.cutHeight;
      if (c === undefined) return { ok: false, reason: 'CUT_HEIGHT_REQUIRED_NOT_MEASURED', missing: ['supplementary.cutHeight'] };
      if (i.cut === undefined || !sameCut(i.cut, c.cut)) return { ok: false, reason: 'CUT_DEFINITION_MISMATCH', missing: [i.name] };
      return { ok: true, value: c.valueM, unit: 'm', provenance: c.provenance };
    }
    case 'CIRCUMFERENCE': {
      const c = s?.circumference;
      if (c === undefined) return { ok: false, reason: 'CIRCUMFERENCE_REQUIRED_NOT_MEASURED', missing: ['supplementary.circumference'] };
      if (i.referenceHeightM === undefined || c.heightM !== i.referenceHeightM) return { ok: false, reason: 'CIRCUMFERENCE_HEIGHT_MISMATCH', missing: [i.name] };
      return { ok: true, value: c.valueCm, unit: 'cm', provenance: c.provenance };
    }
    case 'DMM': {
      const d = s?.dmm;
      if (d === undefined) return { ok: false, reason: 'DMM_REQUIRED_NOT_MEASURED', missing: ['supplementary.dmm'] };
      return { ok: true, value: d.valueCmPerM, unit: 'cm/m', provenance: d.provenance };
    }
    default:
      return { ok: false, reason: 'METHOD_INPUT_QUANTITY_UNKNOWN', missing: [i.name] };
  }
}

function sameCut(a: CutDefinition, b: CutDefinition): boolean {
  if (a.kind === 'TOP_DIAMETER' && b.kind === 'TOP_DIAMETER') return a.valueCm === b.valueCm;
  if (a.kind === 'DESCRIBED' && b.kind === 'DESCRIBED') return a.description.trim() === b.description.trim();
  return false;
}

/** DMM (cm de diamètre par m) exprimée dans les unités de la méthode : changement d'unités exact, numérateur et dénominateur. */
function convertRate(cmPerM: number, unit: string, perUnit: string): { ok: true; value: number } | { ok: false } {
  const num = convertValue(cmPerM, 'cm', unit);
  const den = convertValue(1, 'm', perUnit);
  if (!num.ok || !den.ok || !(den.value > 0)) return { ok: false };
  return { ok: true, value: num.value / den.value };
}

/** Empreinte des entrées mathématiquement pertinentes (auteurs, dates et notes hors empreinte, comme en 4C). */
export function cubageInputsHash(r: CubageRequest, methods: readonly VolumeMethodVersion[]): string {
  const inv = r.inventory.status === 'COMPUTED' ? r.inventory.inputsHash : 'INVALID';
  const body = {
    spec: CUBAGE_INPUT_SPEC,
    engine: CUBAGE_ENGINE,
    inventoryInputsHash: inv,
    methods: [...methods].map((m) => ({ id: m.id, lifecycle: m.lifecycle, contentHash: methodContentHash(m) })).sort((a, b) => cmp(a.id, b.id)),
    assignments: [...r.assignments].sort((a, b) => cmp(a.id, b.id)).map((a) => ({ id: a.id, scope: a.scope, methodVersionId: a.methodVersionId, parameters: a.parameters })),
    manualVolumes: [...r.manualVolumes].sort((a, b) => cmp(a.treeId, b.treeId)).map((m) => ({ treeId: m.treeId, value: m.value, definition: m.definition })),
    territoryCode: r.territoryCode,
    acceptClassRepresentativeDiameter: r.acceptClassRepresentativeDiameter,
    // Lot C (cubage-input/d2c-lot-c.1) : tout ce qui change le résultat entre dans l'empreinte (auteurs et dates hors empreinte).
    qualifications: [...r.qualifications].sort((a, b) => cmp(a.id, b.id)).map((q) => ({
      id: q.id, methodVersionId: q.methodVersionId, level: q.level, supersedesId: q.supersedesId, verified: q.verifiedBy !== null && q.verifiedBy.trim().length > 0,
      requirements: Object.fromEntries(Object.entries(q.requirements).map(([k, v]) => [k, v.satisfied && v.evidence.trim().length > 0])),
    })),
    barkProfile: r.barkProfile,
    speciesCategories: Object.fromEntries(Object.entries(r.speciesCategories).sort((a, b) => cmp(a[0], b[0]))),
  };
  return sha256Hex(canonicalJson(toCanonicalValue(body)));
}

function inGroup(t: NormalizedTree, g: GroupKey): boolean {
  switch (g.kind) {
    case 'total': return true;
    case 'species': return speciesKey(t.species) === g.key;
    case 'class': return t.dbhClass.status === 'AVAILABLE' && t.dbhClass.code === g.code;
    case 'species_class': return speciesKey(t.species) === g.key && t.dbhClass.status === 'AVAILABLE' && t.dbhClass.code === g.code;
  }
}

type Agg =
  | { ok: true; total: number; byPlot: Map<string | null, number>; key: string | null; definition: VolumeDefinition | null; refs: string[]; manual: number; approx: boolean; synthetic: boolean; experimental: boolean; trees: number }
  | { ok: false; reason: string; missing: string[]; details?: Record<string, string[]> };

function aggregate(trees: readonly NormalizedTree[], vols: ReadonlyMap<string, TreeVolume>): Agg {
  const bad: Record<string, string[]> = {};
  const ok: (TreeVolume & { status: 'COMPUTED' })[] = [];
  const plotOf = new Map(trees.map((t) => [t.id, t.plotId]));
  for (const t of trees) {
    const v = vols.get(t.id);
    if (v === undefined || v.status === 'OUT_OF_POPULATION') continue;
    if (v.status === 'NON_EVALUABLE') (bad[v.reason] ??= []).push(t.id);
    else ok.push(v);
  }
  const missing = Object.values(bad).flat().sort(cmp);
  if (missing.length > 0) return { ok: false, reason: 'TREE_VOLUMES_NON_EVALUABLE', missing, details: bad };
  const keys = [...new Set(ok.map((v) => v.definitionKey))];
  if (keys.length > 1) return { ok: false, reason: 'VOLUME_DEFINITIONS_HETEROGENEOUS', missing: keys.sort(cmp) };
  const byPlot = new Map<string | null, number>();
  let total = 0;
  for (const v of [...ok].sort((a, b) => cmp(a.treeId, b.treeId))) {
    total += v.volumeM3;
    const p = plotOf.get(v.treeId) ?? null;
    byPlot.set(p, (byPlot.get(p) ?? 0) + v.volumeM3);
  }
  return {
    ok: true, total, byPlot, key: keys[0] ?? null, definition: ok[0]?.definition ?? null,
    refs: [...new Set(ok.map((v) => v.methodRef ?? 'MANUAL'))].sort(cmp), manual: ok.filter((v) => v.origin === 'MANUAL').length,
    approx: ok.some((v) => v.approximation), synthetic: ok.some((v) => v.synthetic), experimental: ok.some((v) => v.scientificLevel === 'EXPERIMENTAL'), trees: ok.length,
  };
}

export function computeCubage(r: CubageRequest): CubageResult {
  const issues = validateCubageRequest(r);
  if (issues.length > 0 || r.inventory.status !== 'COMPUTED') return { status: 'INVALID', engine: CUBAGE_ENGINE, issues };
  const inv = r.inventory;
  const methods = new Map(r.methods.map((m) => [m.id, m]));
  const trees = [...inv.trees].sort((a, b) => cmp(a.id, b.id));
  const levels = new Map(r.methods.map((m) => [m.id, assessScientificLevel(m, r.qualifications)]));
  const tv = trees.map((t) => treeVolume(r, t, methods, levels));
  const vols = new Map(tv.map((v) => [v.treeId, v]));
  const out: CubageIssue[] = [];
  const pop = trees.filter((t) => t.population !== 'BELOW_THRESHOLD' && t.population !== 'EXCLUDED_BY_PROTOCOL');
  const unresolved = trees.filter((t) => t.population === 'UNRESOLVED').map((t) => t.id);

  const used = new Set(tv.flatMap((v) => (v.status === 'COMPUTED' && v.origin === 'METHOD' && v.assignmentId !== null ? [r.assignments.find((a) => a.id === v.assignmentId)!.methodVersionId] : [])));
  const methodsUsed: MethodUsed[] = [...used].sort(cmp).map((id) => {
    const m = methods.get(id)!;
    const lv = levels.get(m.id)!;
    return {
      ref: methodRef(m), id: m.id, contentHash: methodContentHash(m), family: m.family, scientificStatus: m.scientific.status, rightsStatus: m.rights.status, definition: m.volumeDefinition,
      lifecycle: m.lifecycle, scientificLevel: lv.level, qualificationId: lv.qualificationId, selfVerified: lv.selfVerified, roundingStatus: m.scientificRounding.status,
    };
  });
  const experimental = methodsUsed.some((m) => m.scientificLevel === 'EXPERIMENTAL');
  if (experimental) out.push({ code: 'EXPERIMENTAL_METHOD_USED', severity: 'warning', message: 'Méthode EXPÉRIMENTALE : simulation interne seulement, jamais un volume de référence ni un résultat officiel' });
  if (methodsUsed.some((m) => m.selfVerified)) out.push({ code: 'SELF_VERIFIED_QUALIFICATION', severity: 'info', message: 'Qualification saisie et vérifiée par la même personne (tracé ; n’accorde aucune validation par lui-même)' });
  if (r.barkProfile === null) out.push({ code: 'BARK_PROFILE_NOT_CHOSEN', severity: 'warning', message: 'Aucun profil d’écorce choisi pour la campagne : convention d’écorce non vérifiée, aucun volume de référence possible' });
  if (tv.some((v) => v.status === 'COMPUTED' && v.roundingNotApplied)) out.push({ code: 'ROUNDING_NOT_APPLIED', severity: 'warning', message: 'Arrondi prescrit par la source mais non documenté : non appliqué (simulation EXPÉRIMENTALE seulement)' });
  const synthetic = methodsUsed.some((m) => m.scientificStatus === 'SYNTHETIC_TEST_ONLY');
  if (synthetic) out.push({ code: 'SYNTHETIC_METHOD_USED', severity: 'warning', message: 'Méthode SYNTHÉTIQUE de test : résultat sans valeur sylvicole, jamais présenté comme un tarif applicable' });
  if (methodsUsed.some((m) => m.scientificStatus === 'PROVIDED_BY_MANAGER')) out.push({ code: 'MANAGER_TARIFF_USED', severity: 'warning', message: 'Tarif local fourni par le gestionnaire : non validé scientifiquement par la plateforme' });
  const manualN = tv.filter((v) => v.status === 'COMPUTED' && v.origin === 'MANUAL').length;
  if (manualN > 0) out.push({ code: 'MANUAL_VOLUMES_USED', severity: 'warning', message: `${manualN} volume(s) saisi(s) manuellement, identifiés comme tels` });
  // Lot D (Q-T3) : entrées non mesurées sur le terrain, ou de provenance non déclarée, signalées (jamais masquées).
  const notField = tv.filter((v) => v.status === 'COMPUTED' && Object.values(v.inputProvenance).some((p) => p !== 'FIELD_MEASURED')).map((v) => v.treeId);
  if (notField.length > 0) out.push({ code: 'INPUTS_NOT_FIELD_MEASURED', severity: 'warning', message: `${notField.length} arbre(s) cubé(s) avec une entrée estimée, calculée, importée ou de provenance non déclarée : ${notField.join(', ')}` });
  const neTrees = tv.filter((v) => v.status === 'NON_EVALUABLE');
  if (neTrees.length > 0) out.push({ code: 'TREES_NON_EVALUABLE', severity: 'warning', message: `${neTrees.length} arbre(s) sans volume : ${neTrees.map((v) => `${v.treeId}=${v.status === 'NON_EVALUABLE' ? v.reason : ''}`).join(', ')}` });

  const speciesKeys = [...new Set(pop.map((t) => speciesKey(t.species)))].sort(cmp);
  const classCodes = [...new Set(pop.flatMap((t) => (t.dbhClass.status === 'AVAILABLE' ? [t.dbhClass.code] : [])))].sort(cmp);
  const groups: GroupKey[] = [{ kind: 'total' }, ...speciesKeys.map((key): GroupKey => ({ kind: 'species', key })), ...classCodes.map((code): GroupKey => ({ kind: 'class', code }))];
  const rows: CubageRow[] = [];
  const NA: EstimateUncertainty = { status: 'not_applicable', reason: 'PERIMETER_TOTAL' };
  const ctx = inv.perHa;
  for (const g of groups) {
    if (unresolved.length > 0) {
      rows.push({ metric: 'volume', group: g, value: { status: 'NON_EVALUABLE', reason: 'POPULATION_MEMBERSHIP_UNRESOLVED', missing: unresolved } });
      rows.push({ metric: 'volume_ha', group: g, value: { status: 'NON_EVALUABLE', reason: 'POPULATION_MEMBERSHIP_UNRESOLVED', missing: unresolved } });
      continue;
    }
    const sub = pop.filter((t) => inGroup(t, g));
    const agg = aggregate(sub, vols);
    if (!agg.ok) {
      const v: CubageValue = agg.details === undefined ? { status: 'NON_EVALUABLE', reason: agg.reason, missing: agg.missing } : { status: 'NON_EVALUABLE', reason: agg.reason, missing: agg.missing, details: agg.details };
      rows.push({ metric: 'volume', group: g, value: v }, { metric: 'volume_ha', group: g, value: v });
      continue;
    }
    const common = { definitionKey: agg.key, definition: agg.definition, methodRefs: agg.refs, manualTrees: agg.manual, approximation: agg.approx, synthetic: agg.synthetic, experimental: agg.experimental };
    rows.push({ metric: 'volume', group: g, value: { status: 'COMPUTED', value: agg.total, unit: 'm3', method: 'tree_volume_sum', ...common, uncertainty: NA, provenance: { trees: agg.trees } } });
    if (ctx.status !== 'AVAILABLE') {
      rows.push({ metric: 'volume_ha', group: g, value: { status: 'NON_EVALUABLE', reason: ctx.reason, missing: ctx.missing } });
    } else {
      const e = estimatePerHa(ctx, agg.byPlot);
      rows.push({ metric: 'volume_ha', group: g, value: { status: 'COMPUTED', value: e.value, unit: 'm3_ha', method: e.method, ...common, uncertainty: e.uncertainty, provenance: e.provenance } });
    }
  }
  // Volume par produit : jamais déduit sans règles de classement et de découpe sourcées.
  rows.push({ metric: 'volume', group: { kind: 'product', code: 'ANY' }, value: { status: 'NON_EVALUABLE', reason: 'PRODUCT_RULES_NOT_DEFINED', missing: ['product_classification', 'bucking_rules'] } });
  const noClass = pop.filter((t) => t.dbhClass.status !== 'AVAILABLE').map((t) => t.id);
  if (noClass.length > 0) out.push({ code: 'TREES_WITHOUT_CLASS', severity: 'info', message: `Arbres sans classe, absents des lignes par classe : ${noClass.join(', ')}` });

  // Lot C (R-06) : admissibilité comme volume de référence (sinon : simulation).
  const refReasons: string[] = [];
  if (r.barkProfile === null) refReasons.push('BARK_PROFILE_NOT_CHOSEN');
  if (methodsUsed.length === 0) refReasons.push('NO_METHOD_VOLUME');
  if (methodsUsed.some((m) => m.scientificLevel !== 'VALIDE')) refReasons.push('METHOD_NOT_VALIDATED_FOR_REFERENCE');
  if (experimental) refReasons.push('EXPERIMENTAL_METHOD_USED');
  if (synthetic) refReasons.push('SYNTHETIC_METHOD_USED');
  if (manualN > 0) refReasons.push('MANUAL_VOLUMES_NOT_QUALIFIED');
  if (tv.some((v) => v.status === 'COMPUTED' && v.roundingNotApplied)) refReasons.push('ROUNDING_NOT_APPLIED');
  return {
    status: 'COMPUTED', engine: CUBAGE_ENGINE, label: r.label, inputsHash: cubageInputsHash(r, r.methods), inventoryInputsHash: inv.inputsHash,
    trees: tv, rows, methodsUsed, synthetic, experimental, referenceEligibility: { eligible: refReasons.length === 0, reasons: [...new Set(refReasons)] }, issues: out,
  };
}

export function findCubageRow(rows: readonly CubageRow[], metric: CubageRow['metric'], group: CubageGroup): CubageRow | undefined {
  return rows.find((r) => r.metric === metric && (r.group.kind === 'product' || group.kind === 'product' ? JSON.stringify(r.group) === JSON.stringify(group) : groupEquals(r.group, group)));
}

// ---------------------------------------------------------------- comparaison
export type ComparisonRow =
  | {
      readonly metric: CubageRow['metric'];
      readonly group: CubageGroup;
      readonly status: 'COMPARABLE';
      readonly reference: number;
      readonly candidate: number;
      readonly unit: string;
      readonly absoluteDifference: number;
      /** (candidat − référence) / référence ; `null` si la référence est nulle. */
      readonly relativeDifference: number | null;
      readonly definitionKey: string | null;
      readonly warnings: readonly string[];
    }
  | {
      readonly metric: CubageRow['metric'];
      readonly group: CubageGroup;
      readonly status: 'NOT_COMPARABLE';
      readonly reason: string;
      readonly reference: CubageValue | null;
      readonly candidate: CubageValue | null;
      /** Lot G1 (R-01) : définitions du volume restituées côte à côte (`null` si la valeur n'est pas calculée). */
      readonly definitions: { readonly reference: VolumeDefinition | null; readonly candidate: VolumeDefinition | null };
    };

export type CubageComparison =
  | { readonly status: 'COMPUTED'; readonly reference: { label: string; inputsHash: string }; readonly candidate: { label: string; inputsHash: string }; readonly rows: readonly ComparisonRow[]; readonly warnings: readonly string[] }
  | { readonly status: 'NOT_COMPARABLE'; readonly reason: string };

/**
 * Compare deux calculs de cubage d'un MÊME inventaire. Deux volumes ne sont comparés que s'ils ont la même définition
 * (nature, écorce, découpe) ; sinon ils sont restitués côte à côte avec le motif VOLUME_DEFINITIONS_DIFFER, sans écart.
 * Lot G1 (R-01, règles « B + C ») : une écorce non précisée interdit tout écart chiffré (BARK_CONVENTION_UNSPECIFIED) ; les
 * définitions sont toujours restituées côte à côte.
 */
export function compareCubage(reference: CubageResult, candidate: CubageResult): CubageComparison {
  if (reference.status !== 'COMPUTED' || candidate.status !== 'COMPUTED') return { status: 'NOT_COMPARABLE', reason: 'CUBAGE_NOT_COMPUTED' };
  if (reference.inventoryInputsHash !== candidate.inventoryInputsHash) return { status: 'NOT_COMPARABLE', reason: 'DIFFERENT_INVENTORY_INPUTS' };
  const rows: ComparisonRow[] = [];
  const warnings: string[] = [];
  const defs = (a: CubageValue | null, b: CubageValue | null) => ({ reference: a?.status === 'COMPUTED' ? a.definition : null, candidate: b?.status === 'COMPUTED' ? b.definition : null });
  if (reference.synthetic || candidate.synthetic) warnings.push('SYNTHETIC_METHOD_USED');
  for (const ra of reference.rows) {
    const rb = findCubageRow(candidate.rows, ra.metric, ra.group);
    const a = ra.value;
    const b = rb?.value ?? null;
    const base = { metric: ra.metric, group: ra.group };
    if (b === null) { rows.push({ ...base, status: 'NOT_COMPARABLE', reason: 'ROW_MISSING_IN_CANDIDATE', reference: a, candidate: null, definitions: defs(a, null) }); continue; }
    if (a.status !== 'COMPUTED' || b.status !== 'COMPUTED') { rows.push({ ...base, status: 'NOT_COMPARABLE', reason: 'VALUE_NON_EVALUABLE', reference: a, candidate: b, definitions: defs(a, b) }); continue; }
    if (a.definitionKey !== b.definitionKey && a.definitionKey !== null && b.definitionKey !== null) {
      rows.push({ ...base, status: 'NOT_COMPARABLE', reason: 'VOLUME_DEFINITIONS_DIFFER', reference: a, candidate: b, definitions: defs(a, b) });
      continue;
    }
    const def = a.definition ?? b.definition;
    // Lot G1 (R-01, 2026-12-07) : aucun écart chiffré quand l'écorce n'est pas précisée ; valeurs et définitions côte à côte.
    if (def !== null && def.bark === 'UNSPECIFIED') { rows.push({ ...base, status: 'NOT_COMPARABLE', reason: 'BARK_CONVENTION_UNSPECIFIED', reference: a, candidate: b, definitions: defs(a, b) }); continue; }
    const w: string[] = [];
    if (a.approximation || b.approximation) w.push('CLASS_REPRESENTATIVE_APPROXIMATION');
    if (a.manualTrees > 0 || b.manualTrees > 0) w.push('MANUAL_VOLUMES_INCLUDED');
    if (a.synthetic || b.synthetic) w.push('SYNTHETIC_METHOD_USED');
    if (a.experimental || b.experimental) w.push('EXPERIMENTAL_METHOD_USED');
    if (ra.metric === 'volume_ha') w.push('UNCERTAINTIES_NOT_COMBINED');
    rows.push({
      ...base, status: 'COMPARABLE', reference: a.value, candidate: b.value, unit: a.unit, absoluteDifference: b.value - a.value,
      relativeDifference: a.value === 0 ? null : (b.value - a.value) / a.value, definitionKey: a.definitionKey ?? b.definitionKey, warnings: w,
    });
  }
  return { status: 'COMPUTED', reference: { label: reference.label, inputsHash: reference.inputsHash }, candidate: { label: candidate.label, inputsHash: candidate.inputsHash }, rows, warnings };
}
