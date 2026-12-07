/**
 * 5D-D2c.1 — moteur pur de l'inventaire au compas forestier.
 *
 * Règles (aucune valeur par défaut, aucun repli silencieux) :
 * - un diamètre n'est utilisable (surface terrière, classe, seuil, cubage) que s'il est mesuré à la hauteur de référence
 *   déclarée : hauteur nominale non déclarée, hauteur réelle différente ou inconnue → indisponible avec motif ;
 * - une lecture de classe n'est jamais une mesure : elle donne une classe et peut trancher un seuil seulement si la
 *   classe est entièrement d'un côté du seuil ; un diamètre représentatif exige une convention ACTIVE explicite et le
 *   résultat est marqué « approximation » ;
 * - les totaux dans le périmètre inventorié sont des sommes sur les arbres de la population ; l'extrapolation à
 *   l'hectare exige un seuil déclaré, une population entièrement résolue, des surfaces horizontales connues et, pour les
 *   placettes, un estimateur explicite — elle réutilise l'estimateur de 4C (`estimate`, Cochran 1977), sans le recopier ;
 * - la surface terrière individuelle est celle de @foret/dendro (π d² / 4).
 */
import { canonicalJson, normalizeDecimal, sha256Hex } from '@foret/canonical';
import { basalAreaM2 } from '@foret/dendro';
import { estimate } from '@foret/inventory-engine';
import { TALLY_ENGINE_ESTIMATORS, validateEstimatorStructure, type DbhClassScheme } from '@foret/inventory-protocol';
import {
  CALIPER_ENGINE, CALIPER_INPUT_SPEC, MEASUREMENT_PROVENANCES, type ProvenanceRecord,
  type CaliperInventoryInput, type CaliperIssue, type CaliperMetric, type CaliperResult, type CaliperRow, type CaliperTree, type CaliperValue,
  type DiameterUse, type EstimateUncertainty, type GroupKey, type NormalizedTree, type PerHaContext, type SpeciesGroup,
} from './types.ts';

const cmp = (a: string, b: string): number => (a < b ? -1 : a > b ? 1 : 0);
const isPos = (x: unknown): x is number => typeof x === 'number' && Number.isFinite(x) && x > 0;

// ---------------------------------------------------------------- empreinte
/** Remplace chaque nombre par sa chaîne décimale normalisée : aucune représentation flottante dans l'empreinte. */
/** Écriture décimale exacte de la représentation la plus courte d'un nombre (la notation exponentielle est développée). */
export function plainDecimal(n: number): string {
  if (!Number.isFinite(n)) throw new Error(`Nombre non fini : ${String(n)}`);
  const s = String(n);
  const m = /^(-?)(\d+)(?:\.(\d+))?e([+-]\d+)$/i.exec(s);
  if (m === null) return normalizeDecimal(s);
  const digits = `${m[2]}${m[3] ?? ''}`;
  const point = m[2]!.length + Number(m[4]);
  const body = point <= 0 ? `0.${'0'.repeat(-point)}${digits}` : point >= digits.length ? `${digits}${'0'.repeat(point - digits.length)}` : `${digits.slice(0, point)}.${digits.slice(point)}`;
  return normalizeDecimal(`${m[1]}${body}`);
}

export function toCanonicalValue(v: unknown): unknown {
  if (typeof v === 'number') return plainDecimal(v);
  if (Array.isArray(v)) return v.map(toCanonicalValue);
  if (v !== null && typeof v === 'object') return Object.fromEntries(Object.entries(v as Record<string, unknown>).filter(([, x]) => x !== undefined).map(([k, x]) => [k, toCanonicalValue(x)]));
  return v;
}

/** Empreinte des entrées : même contenu métier → même empreinte, quel que soit l'ordre de saisie des arbres ou placettes. */
export function caliperInputsHash(input: CaliperInventoryInput): string {
  const design = input.design.kind === 'fixed_area_plot'
    ? { ...input.design, plots: [...input.design.plots].sort((a, b) => cmp(a.id, b.id)) }
    : input.design;
  const body = {
    spec: CALIPER_INPUT_SPEC,
    engine: CALIPER_ENGINE,
    input: { ...input, design, speciesCatalog: [...input.speciesCatalog].sort(cmp), trees: [...input.trees].sort((a, b) => cmp(a.id, b.id)) },
  };
  return sha256Hex(canonicalJson(toCanonicalValue(body)));
}

// ---------------------------------------------------------------- contrôle des entrées
function blocking(code: string, message: string, path?: string): CaliperIssue {
  return path === undefined ? { code, severity: 'blocking', message } : { code, severity: 'blocking', message, path };
}

export function validateCaliperInput(input: CaliperInventoryInput): CaliperIssue[] {
  const out: CaliperIssue[] = [];
  const d = input.design;
  if (d.kind === 'other') return [blocking('SAMPLING_DESIGN_NOT_IMPLEMENTED', `Plan d'échantillonnage non implémenté : ${d.description}`, 'design')];
  const plotIds = new Set<string>();
  if (d.kind === 'fixed_area_plot') {
    d.plots.forEach((p, i) => {
      if (p.id.length === 0) out.push(blocking('PLOT_ID_MISSING', 'Identifiant de placette manquant', `design.plots[${i}]`));
      else if (plotIds.has(p.id)) out.push(blocking('PLOT_ID_DUPLICATE', `Placette dupliquée : ${p.id}`, `design.plots[${i}]`));
      plotIds.add(p.id);
      if (p.areaHa !== null && !isPos(p.areaHa)) out.push(blocking('PLOT_AREA_INVALID', `Surface de placette invalide : ${String(p.areaHa)}`, `design.plots[${i}].areaHa`));
    });
  } else if (d.inventoriedAreaHa !== null && !isPos(d.inventoriedAreaHa)) {
    out.push(blocking('INVENTORIED_AREA_INVALID', `Surface inventoriée invalide : ${String(d.inventoriedAreaHa)}`, 'design.inventoriedAreaHa'));
  }
  if (input.nominalMeasurementHeightM !== null && !isPos(input.nominalMeasurementHeightM)) out.push(blocking('NOMINAL_HEIGHT_INVALID', 'Hauteur nominale de mesure invalide', 'nominalMeasurementHeightM'));
  if (input.threshold.status === 'DECLARED') {
    if (!isPos(input.threshold.valueCm)) out.push(blocking('THRESHOLD_INVALID', 'Seuil de précomptage invalide', 'threshold.valueCm'));
    if (input.threshold.sourceRef.trim().length === 0) out.push(blocking('THRESHOLD_SOURCE_MISSING', 'Seuil déclaré sans référence (protocole ou profil)', 'threshold.sourceRef'));
  }
  const scheme = input.classScheme;
  if (scheme !== null) {
    const codes = new Set<string>();
    scheme.classes.forEach((c, i) => {
      if (codes.has(c.code)) out.push(blocking('CLASS_CODE_DUPLICATE', `Classe dupliquée : ${c.code}`, `classScheme.classes[${i}]`));
      codes.add(c.code);
      if (!(Number.isFinite(c.minCm) && c.minCm >= 0) || (c.maxCm !== null && !(c.maxCm > c.minCm))) out.push(blocking('CLASS_BOUNDS_INVALID', `Bornes invalides : ${c.code}`, `classScheme.classes[${i}]`));
    });
  }
  const conv = input.representativeConvention;
  if (conv !== null) {
    if (scheme === null || conv.schemeCode !== scheme.code) out.push(blocking('CONVENTION_SCHEME_MISMATCH', 'Convention de diamètre représentatif d’un autre schéma de classes', 'representativeConvention.schemeCode'));
    for (const [k, v] of Object.entries(conv.representativeCm)) if (!isPos(v)) out.push(blocking('CONVENTION_VALUE_INVALID', `Diamètre représentatif invalide : ${k}`, `representativeConvention.representativeCm.${k}`));
  }
  const ids = new Set<string>();
  input.trees.forEach((t, i) => {
    const p = `trees[${i}]`;
    if (t.id.length === 0) out.push(blocking('TREE_ID_MISSING', 'Identifiant d’arbre manquant', p));
    else if (ids.has(t.id)) out.push(blocking('TREE_ID_DUPLICATE', `Arbre dupliqué : ${t.id}`, p));
    ids.add(t.id);
    if (d.kind === 'full_census' && t.plotId !== null) out.push(blocking('TREE_PLOT_UNEXPECTED', 'Placette indiquée dans un inventaire en plein', `${p}.plotId`));
    if (d.kind === 'fixed_area_plot' && (t.plotId === null || !plotIds.has(t.plotId))) out.push(blocking('TREE_PLOT_UNKNOWN', `Placette inconnue : ${String(t.plotId)}`, `${p}.plotId`));
    const dm = t.diameter;
    if ((dm.kind === 'MEASURED' || dm.kind === 'CONVERTED_FROM_CIRCUMFERENCE') && !isPos(dm.valueCm)) out.push(blocking('DIAMETER_INVALID', `Diamètre invalide : ${String(dm.valueCm)}`, `${p}.diameter`));
    if (dm.kind === 'CONVERTED_FROM_CIRCUMFERENCE') {
      if (!isPos(dm.circumferenceCm)) out.push(blocking('CIRCUMFERENCE_INVALID', 'Circonférence invalide', `${p}.diameter.circumferenceCm`));
      if (dm.conversionRef.trim().length === 0) out.push(blocking('CONVERSION_REF_MISSING', 'Diamètre converti sans référence au calcul de conversion (D2b.1)', `${p}.diameter.conversionRef`));
    }
    if (dm.kind === 'CLASS_READING' && (scheme === null || !scheme.classes.some((c) => c.code === dm.classCode))) {
      out.push(blocking('CLASS_CODE_UNKNOWN', `Classe lue absente du schéma de classes : ${dm.classCode}`, `${p}.diameter.classCode`));
    }
    if (t.measurementHeight.status === 'ACTUAL' && !isPos(t.measurementHeight.valueM)) out.push(blocking('MEASUREMENT_HEIGHT_INVALID', 'Hauteur de mesure invalide', `${p}.measurementHeight`));
    if (t.totalHeightM !== null && !isPos(t.totalHeightM)) out.push(blocking('TOTAL_HEIGHT_INVALID', 'Hauteur totale invalide', `${p}.totalHeightM`));
    // Lot C (D2C-D13) : une décision d'arbre limite cite la règle du protocole et sa justification.
    const b = t.borderline;
    if (b !== undefined && b.decision !== null && ((b.ruleRef ?? '').trim().length === 0 || (b.justification ?? '').trim().length === 0)) {
      out.push(blocking('BORDERLINE_DECISION_UNJUSTIFIED', 'Décision d’arbre limite sans règle du protocole ou sans justification', `${p}.borderline`));
    }
    // Lot D (Q-T3) : mesures supplémentaires facultatives ; si elles sont fournies, elles sont complètes et tracées.
    if (t.supplementary !== undefined) out.push(...validateSupplementary(t, input.nominalMeasurementHeightM, `${p}.supplementary`));
  });
  // Lot C (D2C-D2) : règles d'exception de hauteur de mesure.
  const USES: readonly DiameterUse[] = ['POPULATION', 'CLASS', 'BASAL_AREA', 'VOLUME'];
  const ruleRefs = new Set<string>();
  (input.heightExceptionRules ?? []).forEach((r, i) => {
    const p = `heightExceptionRules[${i}]`;
    if (r.ref.trim().length === 0 || ruleRefs.has(r.ref)) out.push(blocking('HEIGHT_EXCEPTION_RULE_REF_INVALID', `Référence de règle manquante ou dupliquée : ${r.ref}`, p));
    ruleRefs.add(r.ref);
    if (!(isPos(r.minHeightM) && isPos(r.maxHeightM) && r.minHeightM <= r.maxHeightM)) out.push(blocking('HEIGHT_EXCEPTION_RULE_BOUNDS_INVALID', `Bornes de hauteur invalides : ${r.ref}`, p));
    if (r.appliesTo.length === 0 || r.appliesTo.some((u) => !USES.includes(u))) out.push(blocking('HEIGHT_EXCEPTION_RULE_USES_INVALID', `Usages couverts invalides : ${r.ref}`, `${p}.appliesTo`));
  });
  return out;
}

/**
 * Lot D (Q-T3) : contrôle d'une provenance déclarée. ESTIMATED et CALCULATED exigent la méthode employée ; IMPORTED exige
 * la référence de la source. Aucune provenance n'est déduite.
 */
function validateProvenance(r: ProvenanceRecord, path: string): CaliperIssue[] {
  const out: CaliperIssue[] = [];
  if (!(MEASUREMENT_PROVENANCES as readonly string[]).includes(r.provenance)) {
    out.push(blocking('PROVENANCE_INVALID', `Provenance inconnue : ${String(r.provenance)}`, `${path}.provenance`));
    return out;
  }
  if ((r.provenance === 'ESTIMATED' || r.provenance === 'CALCULATED') && (r.method ?? '').trim().length === 0) {
    out.push(blocking('PROVENANCE_METHOD_MISSING', `Valeur ${r.provenance === 'ESTIMATED' ? 'estimée' : 'calculée'} sans la méthode employée`, `${path}.method`));
  }
  if (r.provenance === 'IMPORTED' && (r.sourceRef ?? '').trim().length === 0) out.push(blocking('PROVENANCE_SOURCE_MISSING', 'Valeur importée sans référence de la source', `${path}.sourceRef`));
  return out;
}

/**
 * Lot D (Q-T3) : mesures supplémentaires. Contrôles de cohérence seulement (valeurs positives et finies, découpe définie,
 * hauteur de découpe au plus égale à la hauteur totale mesurée, circonférence cohérente avec celle du diamètre converti à la
 * même hauteur) ; aucune valeur, aucun seuil ni aucune conversion n'est introduit.
 */
function validateSupplementary(t: CaliperTree, nominal: number | null, p: string): CaliperIssue[] {
  const out: CaliperIssue[] = [];
  const s = t.supplementary!;
  if (s.totalHeight !== undefined) {
    if (t.totalHeightM === null) out.push(blocking('PROVENANCE_WITHOUT_VALUE', 'Provenance de hauteur totale déclarée sans hauteur totale', `${p}.totalHeight`));
    out.push(...validateProvenance(s.totalHeight, `${p}.totalHeight`));
  }
  const c = s.cutHeight;
  if (c !== undefined) {
    if (!isPos(c.valueM)) out.push(blocking('CUT_HEIGHT_INVALID', 'Hauteur de découpe invalide', `${p}.cutHeight.valueM`));
    else if (t.totalHeightM !== null && isPos(t.totalHeightM) && c.valueM > t.totalHeightM) out.push(blocking('CUT_HEIGHT_ABOVE_TOTAL_HEIGHT', 'Hauteur de découpe supérieure à la hauteur totale relevée', `${p}.cutHeight.valueM`));
    if (c.cut.kind === 'TOP_DIAMETER' && !isPos(c.cut.valueCm)) out.push(blocking('CUT_DEFINITION_INVALID', 'Diamètre de découpe invalide', `${p}.cutHeight.cut`));
    if (c.cut.kind === 'DESCRIBED' && c.cut.description.trim().length === 0) out.push(blocking('CUT_DEFINITION_INVALID', 'Critère de découpe sans description', `${p}.cutHeight.cut`));
    if (c.cut.kind !== 'TOP_DIAMETER' && c.cut.kind !== 'DESCRIBED') out.push(blocking('CUT_DEFINITION_INVALID', 'Définition de découpe inconnue', `${p}.cutHeight.cut`));
    out.push(...validateProvenance(c, `${p}.cutHeight`));
  }
  const ci = s.circumference;
  if (ci !== undefined) {
    if (!isPos(ci.valueCm)) out.push(blocking('CIRCUMFERENCE_INVALID', 'Circonférence invalide', `${p}.circumference.valueCm`));
    if (!isPos(ci.heightM)) out.push(blocking('CIRCUMFERENCE_HEIGHT_INVALID', 'Hauteur de mesure de la circonférence invalide', `${p}.circumference.heightM`));
    // Même arbre, même hauteur : la circonférence du diamètre converti et la circonférence supplémentaire doivent être identiques.
    const dm = t.diameter;
    const h = t.measurementHeight;
    const dmHeight = h.status === 'NOMINAL' ? nominal : h.status === 'ACTUAL' ? h.valueM : null;
    if (dm.kind === 'CONVERTED_FROM_CIRCUMFERENCE' && dmHeight !== null && dmHeight === ci.heightM && dm.circumferenceCm !== ci.valueCm) {
      out.push(blocking('CIRCUMFERENCE_INCONSISTENT', 'Deux circonférences différentes pour le même arbre à la même hauteur', `${p}.circumference`));
    }
    out.push(...validateProvenance(ci, `${p}.circumference`));
  }
  const d = s.dmm;
  if (d !== undefined) {
    if (!(typeof d.valueCmPerM === 'number' && Number.isFinite(d.valueCmPerM) && d.valueCmPerM >= 0)) out.push(blocking('DMM_INVALID', 'Décroissance métrique invalide', `${p}.dmm.valueCmPerM`));
    out.push(...validateProvenance(d, `${p}.dmm`));
  }
  return out;
}

/**
 * Lot C (D2C-D2) : règle d'exception applicable à un arbre mesuré à une hauteur réelle différente de la hauteur nominale :
 * motif relevé identique, hauteur réelle comprise dans les bornes ; deux règles applicables = aucune (ambiguïté).
 */
function heightException(t: CaliperTree, input: CaliperInventoryInput): NormalizedTree['measurementException'] {
  const h = t.measurementHeight;
  if (h.status !== 'ACTUAL' || h.exceptionReason === undefined || input.nominalMeasurementHeightM === null || h.valueM === input.nominalMeasurementHeightM) return null;
  const reason = h.exceptionReason;
  const rules = (input.heightExceptionRules ?? []).filter((r) => r.reason === reason && h.valueM >= r.minHeightM && h.valueM <= r.maxHeightM);
  if (rules.length !== 1) return null;
  const r = rules[0]!;
  return { ruleRef: r.ref, reason, actualHeightM: h.valueM, appliesTo: [...r.appliesTo].sort() };
}

// ---------------------------------------------------------------- arbre par arbre
export function speciesKey(s: SpeciesGroup): string {
  return s.kind === 'SPECIES' ? s.code : s.kind === 'SPECIES_MISSING' ? '__SPECIES_MISSING__' : `__SPECIES_UNKNOWN__:${s.raw}`;
}

function classify(scheme: DbhClassScheme, d: number): string | null {
  return scheme.classes.find((c) => d >= c.minCm && (c.maxCm === null || d < c.maxCm))?.code ?? null;
}

function referenceHeight(t: CaliperTree, nominal: number | null): string | null {
  if (nominal === null) return 'REFERENCE_HEIGHT_UNDECLARED';
  const h = t.measurementHeight;
  if (h.status === 'NOMINAL') return null;
  if (h.status === 'UNKNOWN') return 'MEASUREMENT_HEIGHT_UNKNOWN';
  return h.valueM === nominal ? null : 'MEASUREMENT_HEIGHT_MISMATCH';
}

export function normalizeTree(t: CaliperTree, input: CaliperInventoryInput, catalog: ReadonlySet<string>): NormalizedTree {
  const species: SpeciesGroup = t.speciesCode === null || t.speciesCode.length === 0
    ? { kind: 'SPECIES_MISSING' }
    : catalog.has(t.speciesCode) ? { kind: 'SPECIES', code: t.speciesCode } : { kind: 'SPECIES_UNKNOWN', raw: t.speciesCode };
  const dm = t.diameter;
  const heightReason = referenceHeight(t, input.nominalMeasurementHeightM);
  // Lot C (D2C-D2) : motif de hauteur PAR USAGE ; sans règle d'exception applicable, il reste celui de la hauteur.
  const exc = heightException(t, input);
  const useReason = (uses: readonly DiameterUse[]): string | null => (exc === null ? heightReason : uses.some((u) => exc.appliesTo.includes(u)) ? null : 'HEIGHT_EXCEPTION_NOT_APPLICABLE');
  const dbhHeightReason = useReason(['BASAL_AREA', 'VOLUME']);
  const classHeightReason = useReason(['CLASS']);
  const popHeightReason = useReason(['POPULATION']);
  const scheme = input.classScheme;

  let dbh: NormalizedTree['dbh'];
  if (dm.kind === 'NONE') dbh = { status: 'NOT_AVAILABLE', reason: 'DIAMETER_NOT_RECORDED' };
  else if (dbhHeightReason !== null) dbh = { status: 'NOT_AVAILABLE', reason: dbhHeightReason };
  else if (dm.kind === 'MEASURED') dbh = { status: 'AVAILABLE', valueCm: dm.valueCm, origin: 'MEASURED', approximation: false, ref: null };
  else if (dm.kind === 'CONVERTED_FROM_CIRCUMFERENCE') dbh = { status: 'AVAILABLE', valueCm: dm.valueCm, origin: 'CONVERTED_FROM_CIRCUMFERENCE', approximation: false, ref: dm.conversionRef };
  else {
    const conv = input.representativeConvention;
    if (conv === null) dbh = { status: 'NOT_AVAILABLE', reason: 'CLASS_READING_NOT_A_MEASURE' };
    else if (conv.status !== 'ACTIVE') dbh = { status: 'NOT_AVAILABLE', reason: 'REPRESENTATIVE_CONVENTION_NOT_ACTIVE' };
    else {
      const r = conv.representativeCm[dm.classCode];
      dbh = r === undefined
        ? { status: 'NOT_AVAILABLE', reason: 'REPRESENTATIVE_DIAMETER_MISSING_FOR_CLASS' }
        : { status: 'AVAILABLE', valueCm: r, origin: 'CLASS_REPRESENTATIVE', approximation: true, ref: conv.ref };
    }
  }

  let dbhClass: NormalizedTree['dbhClass'];
  if (dm.kind === 'NONE') dbhClass = { status: 'NOT_AVAILABLE', reason: 'DIAMETER_NOT_RECORDED' };
  else if (classHeightReason !== null) dbhClass = { status: 'NOT_AVAILABLE', reason: classHeightReason };
  else if (dm.kind === 'CLASS_READING') dbhClass = { status: 'AVAILABLE', code: dm.classCode, basis: 'READ_AS_CLASS' };
  else if (scheme === null) dbhClass = { status: 'NOT_AVAILABLE', reason: 'NO_DBH_CLASS_SCHEME' };
  else {
    const c = classify(scheme, dm.valueCm);
    dbhClass = c === null ? { status: 'NOT_AVAILABLE', reason: 'OUTSIDE_CLASS_SCHEME' } : { status: 'AVAILABLE', code: c, basis: 'CLASSIFIED_FROM_DIAMETER' };
  }

  const basal: NormalizedTree['basalAreaM2'] = exc !== null && !exc.appliesTo.includes('BASAL_AREA') && dbh.status === 'AVAILABLE'
    ? { status: 'NOT_AVAILABLE', reason: 'HEIGHT_EXCEPTION_NOT_APPLICABLE' }
    : dbh.status === 'AVAILABLE'
    ? { status: 'AVAILABLE', value: basalAreaM2(dbh.valueCm), approximation: dbh.approximation }
    : { status: 'NOT_AVAILABLE', reason: dbh.reason };

  // Seuil de précomptage : une valeur représentative n'est jamais utilisée pour trancher.
  let population: NormalizedTree['population'];
  let populationReason: string | null = null;
  const th = input.threshold;
  if (th.status === 'UNDECLARED') {
    population = 'IN';
    populationReason = 'THRESHOLD_UNDECLARED';
  } else if (dm.kind === 'NONE' || popHeightReason !== null) {
    population = 'UNRESOLVED';
    populationReason = dm.kind === 'NONE' ? 'DIAMETER_NOT_RECORDED' : popHeightReason;
  } else if (dm.kind === 'CLASS_READING') {
    const cls = scheme?.classes.find((c) => c.code === dm.classCode);
    if (cls === undefined) {
      population = 'UNRESOLVED';
      populationReason = 'CLASS_CODE_UNKNOWN';
    } else {
      const allAbove = th.operator === 'GTE' ? cls.minCm >= th.valueCm : cls.minCm > th.valueCm;
      const allBelow = cls.maxCm !== null && cls.maxCm <= th.valueCm;
      population = allAbove ? 'IN' : allBelow ? 'BELOW_THRESHOLD' : 'UNRESOLVED';
      if (population === 'UNRESOLVED') populationReason = 'CLASS_STRADDLES_THRESHOLD';
    }
  } else {
    const meets = th.operator === 'GTE' ? dm.valueCm >= th.valueCm : dm.valueCm > th.valueCm;
    population = meets ? 'IN' : 'BELOW_THRESHOLD';
  }

  // Lot C (D2C-D13) : arbre limite. Sans décision : appartenance non résolue ; EXCLU : hors population ; RETENU : inchangé.
  const b = t.borderline;
  if (b !== undefined && b.decision === null) {
    population = 'UNRESOLVED';
    populationReason = 'BORDERLINE_DECISION_MISSING';
  } else if (b !== undefined && b.decision === 'EXCLUDED') {
    population = 'EXCLUDED_BY_PROTOCOL';
    populationReason = `BORDERLINE_EXCLUDED:${b.ruleRef ?? ''}`;
  }
  const base: NormalizedTree = { id: t.id, plotId: t.plotId, species, population, populationReason, dbh, dbhClass, basalAreaM2: basal, totalHeightM: t.totalHeightM, measurementException: exc };
  // Lot D (Q-T3) : transmises telles que relevées, seulement si elles existent (aucun champ ajouté aux arbres antérieurs).
  return t.supplementary === undefined ? base : { ...base, supplementary: t.supplementary };
}

// ---------------------------------------------------------------- extrapolation à l'hectare
export function perHaContext(input: CaliperInventoryInput, trees: readonly NormalizedTree[]): PerHaContext {
  const no = (reason: string, missing: readonly string[] = []): PerHaContext => ({ status: 'NOT_AVAILABLE', reason, missing });
  if (input.threshold.status !== 'DECLARED') return no('THRESHOLD_UNDECLARED', ['threshold']);
  const unresolved = trees.filter((t) => t.population === 'UNRESOLVED').map((t) => t.id);
  if (unresolved.length > 0) return no('POPULATION_MEMBERSHIP_UNRESOLVED', unresolved);
  const d = input.design;
  if (d.kind === 'full_census') {
    if (d.inventoriedAreaHa === null) return no('INVENTORIED_AREA_MISSING', ['design.inventoriedAreaHa']);
    if (d.areaBasis !== 'HORIZONTAL') return no('AREA_NOT_HORIZONTAL', ['design.areaBasis']);
    return { status: 'AVAILABLE', kind: 'full_census', areaHa: d.inventoriedAreaHa, method: 'per_ha_full_census_total_over_area' };
  }
  if (d.kind !== 'fixed_area_plot') return no('SAMPLING_DESIGN_NOT_IMPLEMENTED', ['design']);
  if (d.estimator === null) return no('ESTIMATOR_MISSING', ['design.estimator']);
  const iss = validateEstimatorStructure(d.estimator.structure, 'fixed_area_plot', TALLY_ENGINE_ESTIMATORS);
  if (iss.length > 0) return no(iss[0]!.code, iss.map((i) => i.path ?? i.code));
  // Comme le moteur 4C : les placettes sans tige comptent pour zéro, aucune exclusion implémentée.
  if (d.estimator.structure.emptyPlots !== 'include_as_zero') return no('ESTIMATOR_OPTION_NOT_IMPLEMENTED', ['design.estimator.emptyPlots']);
  if (d.plots.length === 0) return no('NO_PLOTS', ['design.plots']);
  const noArea = d.plots.filter((p) => p.areaHa === null).map((p) => p.id).sort(cmp);
  if (noArea.length > 0) return no('PLOT_AREA_MISSING', noArea);
  const notHorizontal = d.plots.filter((p) => p.areaBasis !== 'HORIZONTAL').map((p) => p.id).sort(cmp);
  if (notHorizontal.length > 0) return no('AREA_NOT_HORIZONTAL', notHorizontal);
  const kind = d.estimator.structure.kind === 'area_weighted' ? 'ratio' : 'mean';
  return {
    status: 'AVAILABLE', kind: 'plots', estimatorKind: kind, estimatorRef: d.estimator.ref, withSe: d.estimator.structure.standardError === 'srs_between_plots',
    plots: [...d.plots].sort((a, b) => cmp(a.id, b.id)).map((p) => ({ id: p.id, areaHa: p.areaHa as number })),
    method: kind === 'ratio' ? 'per_ha_ratio_sum_y_over_sum_area' : 'per_ha_mean_of_plot_densities',
  };
}

/**
 * Valeur à l'hectare d'une grandeur additive donnée par placette (effectif, surface terrière ; réutilisée telle quelle
 * par le module de cubage) : une seule implémentation de l'extrapolation.
 */
export function estimatePerHa(ctx: PerHaContext & { status: 'AVAILABLE' }, yByPlot: ReadonlyMap<string | null, number>): { value: number; uncertainty: EstimateUncertainty; method: string; provenance: Record<string, unknown> } {
  if (ctx.kind === 'full_census') {
    const y = yByPlot.get(null) ?? 0;
    return { value: y / ctx.areaHa, uncertainty: { status: 'not_applicable', reason: 'FULL_CENSUS' }, method: ctx.method, provenance: { total: y, areaHa: ctx.areaHa } };
  }
  const obs = ctx.plots.map((p) => ({ ref: p.id, y: yByPlot.get(p.id) ?? 0, a: p.areaHa }));
  const r = estimate(ctx.estimatorKind, obs, ctx.withSe);
  const u = r.uncertainty;
  const uncertainty: EstimateUncertainty = u.status === 'computed'
    ? { status: 'computed', standardError: u.standardError as number, method: u.method as string }
    : { status: u.status, reason: u.reason ?? 'NOT_COMPUTED' };
  return { value: r.value, uncertainty, method: ctx.method, provenance: { estimator: ctx.estimatorRef, ...r.sums } };
}

// ---------------------------------------------------------------- agrégats
const NA_UNC: EstimateUncertainty = { status: 'not_applicable', reason: 'PERIMETER_TOTAL' };

function computedValue(value: number, unit: string, method: string, approximation: boolean, provenance: Record<string, unknown>, uncertainty: EstimateUncertainty = NA_UNC): CaliperValue {
  return { status: 'COMPUTED', value, unit, method, approximation, uncertainty, provenance };
}
function ne(reason: string, missing: readonly string[] = []): CaliperValue {
  return { status: 'NON_EVALUABLE', reason, missing };
}

function inGroup(t: NormalizedTree, g: GroupKey): boolean {
  switch (g.kind) {
    case 'total': return true;
    case 'species': return speciesKey(t.species) === g.key;
    case 'class': return t.dbhClass.status === 'AVAILABLE' && t.dbhClass.code === g.code;
    case 'species_class': return speciesKey(t.species) === g.key && t.dbhClass.status === 'AVAILABLE' && t.dbhClass.code === g.code;
  }
}

function sumBasal(trees: readonly NormalizedTree[]): { ok: true; value: number; approximation: boolean } | { ok: false; missing: string[] } {
  const missing = trees.filter((t) => t.basalAreaM2.status !== 'AVAILABLE').map((t) => t.id);
  if (missing.length > 0) return { ok: false, missing };
  let s = 0;
  let approx = false;
  for (const t of trees) if (t.basalAreaM2.status === 'AVAILABLE') { s += t.basalAreaM2.value; approx ||= t.basalAreaM2.approximation; }
  return { ok: true, value: s, approximation: approx };
}

function byPlot(ctx: PerHaContext & { status: 'AVAILABLE' }, trees: readonly NormalizedTree[], f: (t: NormalizedTree) => number): Map<string | null, number> {
  const m = new Map<string | null, number>();
  if (ctx.kind === 'plots') for (const p of ctx.plots) m.set(p.id, 0);
  for (const t of [...trees].sort((a, b) => cmp(a.id, b.id))) m.set(t.plotId, (m.get(t.plotId) ?? 0) + f(t));
  return m;
}

export function computeCaliperInventory(input: CaliperInventoryInput): CaliperResult {
  const blockingIssues = validateCaliperInput(input);
  if (blockingIssues.length > 0) return { status: 'INVALID', engine: CALIPER_ENGINE, issues: blockingIssues };

  const catalog = new Set(input.speciesCatalog);
  const trees = [...input.trees].sort((a, b) => cmp(a.id, b.id)).map((t) => normalizeTree(t, input, catalog));
  const issues: CaliperIssue[] = [];
  const warn = (code: string, message: string, ids: readonly string[]) => { if (ids.length > 0) issues.push({ code, severity: 'warning', message: `${message} (${ids.length}) : ${ids.join(', ')}` }); };
  if (input.threshold.status === 'UNDECLARED') issues.push({ code: 'THRESHOLD_UNDECLARED', severity: 'warning', message: 'Seuil de précomptage non déclaré : population = arbres relevés ; aucune extrapolation à l’hectare' });
  warn('TREES_BELOW_THRESHOLD', 'Arbres relevés sous le seuil de précomptage, conservés mais hors population', trees.filter((t) => t.population === 'BELOW_THRESHOLD').map((t) => t.id));
  warn('TREES_EXCLUDED_BY_PROTOCOL', 'Arbres limites exclus par décision selon le protocole, conservés mais hors population', trees.filter((t) => t.population === 'EXCLUDED_BY_PROTOCOL').map((t) => t.id));
  warn('TREES_MEASURED_UNDER_HEIGHT_EXCEPTION', 'Diamètres relevés hors hauteur nominale, acceptés par une règle du protocole (sans correction)', trees.filter((t) => t.measurementException !== null).map((t) => t.id));
  warn('POPULATION_MEMBERSHIP_UNRESOLVED', 'Appartenance à la population non tranchable', trees.filter((t) => t.population === 'UNRESOLVED').map((t) => t.id));
  warn('SPECIES_MISSING', 'Essence non relevée', trees.filter((t) => t.species.kind === 'SPECIES_MISSING').map((t) => t.id));
  warn('SPECIES_UNKNOWN', 'Essence absente du référentiel', trees.filter((t) => t.species.kind === 'SPECIES_UNKNOWN').map((t) => t.id));
  warn('CLASS_REPRESENTATIVE_DIAMETER_USED', 'Diamètre représentatif de classe appliqué (approximation tracée)', trees.filter((t) => t.dbh.status === 'AVAILABLE' && t.dbh.origin === 'CLASS_REPRESENTATIVE').map((t) => t.id));
  warn('DIAMETER_NOT_USABLE', 'Diamètre inutilisable à la hauteur de référence', trees.filter((t) => t.dbh.status === 'NOT_AVAILABLE').map((t) => t.id));

  const rows: CaliperRow[] = [];
  const push = (metric: CaliperMetric, group: GroupKey, value: CaliperValue) => rows.push({ metric, group, value });

  // Effectifs relevés : toujours disponibles, avant tout seuil.
  const recordedGroups: GroupKey[] = [{ kind: 'total' }, ...[...new Set(trees.map((t) => speciesKey(t.species)))].sort(cmp).map((key): GroupKey => ({ kind: 'species', key }))];
  for (const g of recordedGroups) push('recorded_count', g, computedValue(trees.filter((t) => inGroup(t, g)).length, 'count', 'recorded_trees_count', false, {}));

  const unresolved = trees.filter((t) => t.population === 'UNRESOLVED').map((t) => t.id);
  const pop = trees.filter((t) => t.population === 'IN');
  const speciesKeys = [...new Set(pop.map((t) => speciesKey(t.species)))].sort(cmp);
  const classCodes = input.classScheme?.classes.map((c) => c.code) ?? [];
  const groups: GroupKey[] = [
    { kind: 'total' },
    ...speciesKeys.map((key): GroupKey => ({ kind: 'species', key })),
    ...classCodes.map((code): GroupKey => ({ kind: 'class', code })),
    ...speciesKeys.flatMap((key) => classCodes.filter((code) => pop.some((t) => inGroup(t, { kind: 'species_class', key, code }))).map((code): GroupKey => ({ kind: 'species_class', key, code }))),
  ];
  const popProv = { threshold: input.threshold.status === 'DECLARED' ? `${input.threshold.operator} ${input.threshold.valueCm} cm (${input.threshold.sourceRef})` : 'UNDECLARED' };

  for (const g of groups) {
    const sub = pop.filter((t) => inGroup(t, g));
    if (unresolved.length > 0) {
      for (const m of ['n', 'g'] as const) push(m, g, ne('POPULATION_MEMBERSHIP_UNRESOLVED', unresolved));
      continue;
    }
    push('n', g, computedValue(sub.length, 'count', 'population_trees_count', false, popProv));
    const s = sumBasal(sub);
    push('g', g, s.ok ? computedValue(s.value, 'm2', s.approximation ? 'tree_basal_area_sum_with_class_representative' : 'tree_basal_area_sum', s.approximation, { trees: sub.length }) : ne('BASAL_AREA_NOT_AVAILABLE', s.missing));
    if (g.kind === 'total' || g.kind === 'species') {
      if (sub.length === 0) {
        for (const m of ['sample_dm', 'sample_dg', 'sample_dbh_min', 'sample_dbh_max'] as const) push(m, g, ne('NO_TREES'));
      } else {
        const notReal = sub.filter((t) => t.dbh.status !== 'AVAILABLE' || t.dbh.approximation).map((t) => t.id);
        if (notReal.length > 0) {
          for (const m of ['sample_dm', 'sample_dg', 'sample_dbh_min', 'sample_dbh_max'] as const) push(m, g, ne('REAL_DIAMETER_NOT_AVAILABLE', notReal));
        } else {
          const ds = sub.map((t) => (t.dbh.status === 'AVAILABLE' ? t.dbh.valueCm : 0));
          const n = ds.length;
          const prov = { trees: n, weighting: 'none (arbres relevés, non pondérés par la surface des placettes)' };
          push('sample_dm', g, computedValue(ds.reduce((a, b) => a + b, 0) / n, 'cm', 'sample_arithmetic_mean_dbh', false, prov));
          push('sample_dg', g, computedValue(Math.sqrt(ds.reduce((a, b) => a + b * b, 0) / n), 'cm', 'sample_quadratic_mean_dbh', false, prov));
          push('sample_dbh_min', g, computedValue(Math.min(...ds), 'cm', 'sample_min_dbh', false, prov));
          push('sample_dbh_max', g, computedValue(Math.max(...ds), 'cm', 'sample_max_dbh', false, prov));
        }
      }
    }
  }
  // Arbres de la population sans classe : jamais répartis entre classes.
  if (unresolved.length === 0 && classCodes.length > 0) {
    const noClass = pop.filter((t) => t.dbhClass.status !== 'AVAILABLE').map((t) => t.id);
    if (noClass.length > 0) issues.push({ code: 'TREES_WITHOUT_CLASS', severity: 'warning', message: `Arbres de la population sans classe, absents des lignes par classe (${noClass.length}) : ${noClass.join(', ')}` });
  }

  const ctx = perHaContext(input, trees);
  for (const g of groups.filter((x) => x.kind !== 'species_class' || ctx.status === 'AVAILABLE')) {
    if (ctx.status !== 'AVAILABLE') {
      for (const m of ['n_ha', 'g_ha'] as const) push(m, g, ne(ctx.reason, ctx.missing));
      continue;
    }
    const sub = pop.filter((t) => inGroup(t, g));
    const n = estimatePerHa(ctx, byPlot(ctx, sub, () => 1));
    push('n_ha', g, computedValue(n.value, 'stems_ha', n.method, false, n.provenance, n.uncertainty));
    const s = sumBasal(sub);
    if (!s.ok) {
      push('g_ha', g, ne('BASAL_AREA_NOT_AVAILABLE', s.missing));
      if (g.kind === 'total' || g.kind === 'species') push('dg_ha', g, ne('BASAL_AREA_NOT_AVAILABLE', s.missing));
      continue;
    }
    const gha = estimatePerHa(ctx, byPlot(ctx, sub, (t) => (t.basalAreaM2.status === 'AVAILABLE' ? t.basalAreaM2.value : 0)));
    push('g_ha', g, computedValue(gha.value, 'm2_ha', gha.method, s.approximation, gha.provenance, gha.uncertainty));
    if (g.kind === 'total' || g.kind === 'species') {
      push('dg_ha', g, n.value > 0
        ? computedValue(Math.sqrt((40000 * gha.value) / (Math.PI * n.value)), 'cm', 'dg_from_g_ha_and_n_ha', s.approximation, { gHa: gha.value, nHa: n.value }, { status: 'not_computed', reason: 'NOT_IMPLEMENTED_FOR_RATIO_OF_ESTIMATES' })
        : ne('NO_STEMS'));
    }
  }

  return { status: 'COMPUTED', engine: CALIPER_ENGINE, inputsHash: caliperInputsHash(input), design: input.design.kind, trees, rows, perHa: ctx, issues };
}

/** Recherche d'une ligne de résultat (restitution, tests). */
export function groupEquals(a: GroupKey, b: GroupKey): boolean {
  if (a.kind !== b.kind) return false;
  const x = a as { key?: string; code?: string };
  const y = b as { key?: string; code?: string };
  return x.key === y.key && x.code === y.code;
}

export function findRow(rows: readonly CaliperRow[], metric: CaliperMetric, group: GroupKey): CaliperRow | undefined {
  return rows.find((r) => r.metric === metric && groupEquals(r.group, group));
}
