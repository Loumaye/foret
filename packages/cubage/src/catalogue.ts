/**
 * 5D-D2c.2 — contrôle, utilisabilité et évaluation d'une version de méthode de cubage.
 * Un contrôle structurel ne rend jamais une méthode utilisable : l'activation est un acte humain (base, 0036) ; le moteur
 * vérifie à nouveau, au calcul, cycle de vie, contenu, droits, statut scientifique, source et tests fournis.
 */
import { canonicalJson, sha256Hex } from '@foret/canonical';
import { MEASUREMENT_PROVENANCES, toCanonicalValue } from '@foret/caliper-inventory';
import { evaluateExpression, validateExpression } from '@foret/expression';
import { convertValue, isUnitOfKind } from '@foret/units';
import { roundingLabel, roundNumber, validateScientificRounding } from './rounding.ts';
import {
  INPUT_QUANTITIES, METHOD_CONTENT_SPEC, RIGHTS_ALLOWING_USE,
  type MethodInput, type MethodTest, type TableAxis, type TableClass, type VolumeDefinition, type VolumeMethodVersion,
} from './types.ts';

export interface CatalogueIssue { readonly code: string; readonly message: string; readonly path: string }
const ci = (code: string, message: string, path: string): CatalogueIssue => ({ code, message, path });

const FAMILIES_WITH_CONTENT = new Set(['ONE_ENTRY_TARIFF', 'TWO_ENTRY_TARIFF', 'MULTI_ENTRY_TARIFF', 'VOLUME_TABLE', 'VOLUME_EQUATION', 'LOCAL_TARIFF']);

export function validateVolumeDefinition(d: VolumeDefinition, path: string): CatalogueIssue[] {
  const out: CatalogueIssue[] = [];
  if (d.sourceLabel.trim().length === 0) out.push(ci('VOLUME_DEFINITION_LABEL_MISSING', 'Libellé du volume (tel que la source le définit) manquant', `${path}.sourceLabel`));
  if (!isUnitOfKind(d.unit, 'volume')) out.push(ci('VOLUME_UNIT_INVALID', `Unité de volume invalide : ${d.unit}`, `${path}.unit`));
  if (d.topCut.kind === 'DIAMETER' && !(d.topCut.valueCm > 0)) out.push(ci('TOP_CUT_INVALID', 'Découpe invalide', `${path}.topCut`));
  if (d.topCut.kind === 'OTHER' && d.topCut.description.trim().length === 0) out.push(ci('TOP_CUT_INVALID', 'Découpe sans description', `${path}.topCut`));
  return out;
}

const PROVENANCE_RESTRICTABLE = new Set(['TOTAL_HEIGHT', 'CUT_HEIGHT', 'CIRCUMFERENCE', 'DMM']);

/**
 * Lot D (Q-T3) : CUT_HEIGHT exige la définition de découpe de la source ; CIRCUMFERENCE, la hauteur de mesure exigée par la
 * source ; DMM, l'unité du dénominateur. Ces précisions sont refusées sur les autres grandeurs. Les provenances admises ne
 * s'appliquent qu'aux grandeurs mesurées tracées (hauteurs, circonférence, DMM).
 */
export function validateSupplementaryInput(i: MethodInput, p: string): CatalogueIssue[] {
  const out: CatalogueIssue[] = [];
  if (i.quantity === 'CUT_HEIGHT') {
    const c = i.cut;
    if (c === undefined) out.push(ci('METHOD_INPUT_CUT_MISSING', `Définition de découpe absente pour ${i.name}`, `${p}.cut`));
    else if ((c.kind === 'TOP_DIAMETER' && !(c.valueCm > 0)) || (c.kind === 'DESCRIBED' && c.description.trim().length === 0) || (c.kind !== 'TOP_DIAMETER' && c.kind !== 'DESCRIBED')) {
      out.push(ci('METHOD_INPUT_CUT_INVALID', `Définition de découpe invalide pour ${i.name}`, `${p}.cut`));
    }
  } else if (i.cut !== undefined) out.push(ci('METHOD_INPUT_CUT_UNEXPECTED', `Définition de découpe réservée à CUT_HEIGHT : ${i.name}`, `${p}.cut`));
  if (i.quantity === 'CIRCUMFERENCE') {
    if (i.referenceHeightM === undefined || !(Number.isFinite(i.referenceHeightM) && i.referenceHeightM > 0)) out.push(ci('METHOD_INPUT_REFERENCE_HEIGHT_MISSING', `Hauteur de mesure exigée absente ou invalide pour ${i.name}`, `${p}.referenceHeightM`));
  } else if (i.referenceHeightM !== undefined) out.push(ci('METHOD_INPUT_REFERENCE_HEIGHT_UNEXPECTED', `Hauteur de mesure réservée à CIRCUMFERENCE : ${i.name}`, `${p}.referenceHeightM`));
  if (i.quantity === 'DMM') {
    if (i.perUnit === undefined || !isUnitOfKind(i.perUnit, 'length')) out.push(ci('METHOD_INPUT_PER_UNIT', `Unité de longueur du dénominateur attendue pour ${i.name}`, `${p}.perUnit`));
  } else if (i.perUnit !== undefined) out.push(ci('METHOD_INPUT_PER_UNIT_UNEXPECTED', `Unité de dénominateur réservée à DMM : ${i.name}`, `${p}.perUnit`));
  if (i.acceptedProvenance !== undefined) {
    if (!PROVENANCE_RESTRICTABLE.has(i.quantity)) out.push(ci('METHOD_INPUT_PROVENANCE_UNEXPECTED', `Provenances admises sans objet pour ${i.name}`, `${p}.acceptedProvenance`));
    else if (i.acceptedProvenance.length === 0 || i.acceptedProvenance.some((x) => !(MEASUREMENT_PROVENANCES as readonly string[]).includes(x))) {
      out.push(ci('METHOD_INPUT_PROVENANCE_INVALID', `Provenances admises vides ou inconnues pour ${i.name}`, `${p}.acceptedProvenance`));
    }
  }
  return out;
}

function classContains(c: TableClass, v: number): boolean {
  const lowOk = c.lower === null || (c.lowerInclusive ? v >= c.lower : v > c.lower);
  const upOk = c.upper === null || (c.upperInclusive ? v <= c.upper : v < c.upper);
  return lowOk && upOk;
}

/** Contrôle structurel : cohérence interne, sans jugement sur la validité scientifique. */
export function validateMethodStructure(m: VolumeMethodVersion): CatalogueIssue[] {
  const out: CatalogueIssue[] = [];
  if (m.methodCode.trim().length === 0) out.push(ci('METHOD_CODE_MISSING', 'Identifiant stable manquant', 'methodCode'));
  if (!(Number.isSafeInteger(m.version) && m.version > 0)) out.push(ci('METHOD_VERSION_INVALID', 'Version invalide', 'version'));
  if (m.name.trim().length === 0) out.push(ci('METHOD_NAME_MISSING', 'Nom manquant', 'name'));
  if (m.authorOrBody.trim().length === 0) out.push(ci('METHOD_AUTHOR_MISSING', 'Auteur ou organisme manquant', 'authorOrBody'));
  if (m.family === 'MANUAL_VOLUME') {
    out.push(...validateVolumeDefinition(m.volumeDefinition, 'volumeDefinition'));
    return out;
  }
  if (m.speciesScope.length === 0) out.push(ci('SPECIES_SCOPE_EMPTY', 'Aucune essence couverte', 'speciesScope'));
  if (m.territorialScope.justification.trim().length === 0) out.push(ci('TERRITORY_JUSTIFICATION_MISSING', 'Portée territoriale sans justification', 'territorialScope'));
  if (m.territorialScope.kind === 'TERRITORIES' && m.territorialScope.codes.length === 0) out.push(ci('TERRITORY_SCOPE_EMPTY', 'Portée territoriale vide', 'territorialScope.codes'));
  out.push(...validateVolumeDefinition(m.volumeDefinition, 'volumeDefinition'));
  if (m.inputs.length === 0) out.push(ci('METHOD_NO_INPUT', 'Aucune grandeur d’entrée', 'inputs'));
  const names = new Set<string>();
  m.inputs.forEach((i, k) => {
    const p = `inputs[${k}]`;
    if (names.has(i.name)) out.push(ci('METHOD_INPUT_DUPLICATE', `Entrée dupliquée : ${i.name}`, p));
    names.add(i.name);
    if (!(INPUT_QUANTITIES as readonly string[]).includes(i.quantity)) {
      out.push(ci('METHOD_INPUT_QUANTITY_UNKNOWN', `Grandeur d’entrée inconnue : ${String(i.quantity)}`, p));
    } else if (i.quantity === 'SELECTION_PARAMETER') {
      if (i.parameterCode === undefined || i.parameterCode.trim().length === 0) out.push(ci('METHOD_PARAMETER_CODE_MISSING', `Paramètre sans code : ${i.name}`, p));
    } else if (i.unit === null || !isUnitOfKind(i.unit, 'length')) {
      out.push(ci('METHOD_INPUT_UNIT', `Unité de longueur attendue pour ${i.name}`, p));
    }
    // Lot D (Q-T3) : précisions propres aux nouvelles grandeurs ; aucune n'a de valeur par défaut.
    out.push(...validateSupplementaryInput(i, p));
    const dom = m.validityDomain[i.name];
    if (dom === undefined) out.push(ci('VALIDITY_DOMAIN_MISSING', `Domaine de validité absent pour ${i.name}`, `validityDomain.${i.name}`));
    else if (dom.min !== null && dom.max !== null && dom.max < dom.min) out.push(ci('VALIDITY_DOMAIN_INVALID', `Domaine incohérent pour ${i.name}`, `validityDomain.${i.name}`));
  });
  if (m.family === 'ONE_ENTRY_TARIFF' && m.inputs.filter((i) => i.quantity !== 'SELECTION_PARAMETER').length !== 1) out.push(ci('FAMILY_INPUTS_MISMATCH', 'Tarif à une entrée : exactement une grandeur mesurée', 'inputs'));
  if (m.family === 'TWO_ENTRY_TARIFF' && m.inputs.filter((i) => i.quantity !== 'SELECTION_PARAMETER').length !== 2) out.push(ci('FAMILY_INPUTS_MISMATCH', 'Tarif à deux entrées : exactement deux grandeurs mesurées', 'inputs'));
  const c = m.content;
  if (c.kind === 'FORMULA') {
    for (const e of validateExpression(c.expression, names, 'content.expression')) out.push(ci(`EXPR_${e.code}`, e.message, e.path));
  } else if (c.kind === 'TABLE') {
    if (c.axes.length === 0) out.push(ci('TABLE_NO_AXIS', 'Table sans axe', 'content.axes'));
    c.axes.forEach((a: TableAxis, k) => {
      if (!names.has(a.input)) out.push(ci('TABLE_AXIS_UNKNOWN_INPUT', `Axe sur une entrée non déclarée : ${a.input}`, `content.axes[${k}]`));
      const codes = new Set<string>();
      for (const cl of a.classes) {
        if (codes.has(cl.code)) out.push(ci('TABLE_CLASS_DUPLICATE', `Classe dupliquée : ${cl.code}`, `content.axes[${k}]`));
        codes.add(cl.code);
        if (cl.lower !== null && cl.upper !== null && cl.upper < cl.lower) out.push(ci('TABLE_CLASS_INVALID', `Bornes incohérentes : ${cl.code}`, `content.axes[${k}]`));
      }
    });
    for (const [k, v] of Object.entries(c.cells)) if (!(Number.isFinite(v) && v >= 0)) out.push(ci('TABLE_CELL_INVALID', `Cellule invalide : ${k}`, `content.cells.${k}`));
  } else if (c.reason.trim().length === 0) {
    out.push(ci('CONTENT_NOT_LOADED_REASON_MISSING', 'Contenu non chargé : motif obligatoire (droits, source indisponible…)', 'content.reason'));
  }
  if (m.family === 'VOLUME_TABLE' && c.kind === 'FORMULA') out.push(ci('FAMILY_CONTENT_MISMATCH', 'Table de cubage : contenu tabulaire attendu', 'content'));
  if (m.family === 'VOLUME_EQUATION' && c.kind === 'TABLE') out.push(ci('FAMILY_CONTENT_MISMATCH', 'Équation de volume : formule attendue', 'content'));
  m.tests.forEach((t, k) => { if (t.source.trim().length === 0) out.push(ci('METHOD_TEST_SOURCE_MISSING', 'Test sans origine (valeur de la source)', `tests[${k}]`)); });
  // Lot C (R-09) : déclaration d'arrondi scientifique cohérente avec les entrées et l'unité du volume.
  for (const r of validateScientificRounding(m, m.scientificRounding)) out.push(ci(r.code, r.message, r.path));
  return out;
}

export function methodContentHash(m: VolumeMethodVersion): string {
  const { id: _id, lifecycle: _l, ...content } = m;
  return sha256Hex(canonicalJson(toCanonicalValue({ spec: METHOD_CONTENT_SPEC, content })));
}

export type EvalResult =
  /** `roundingApplied` : règles d'arrondi scientifique appliquées (traçabilité) ; `roundingNotApplied` : arrondi prescrit mais non documenté, donc non appliqué. */
  | { readonly ok: true; readonly value: number; readonly roundingApplied: readonly string[]; readonly roundingNotApplied: boolean }
  | { readonly ok: false; readonly reason: string; readonly missing: readonly string[] };

/** Évalue le contenu (formule ou table) sur des entrées déjà converties dans les unités de la méthode ; résultat en m³. */
export function evaluateContent(m: VolumeMethodVersion, input: ReadonlyMap<string, number>): EvalResult {
  // Lot C (R-09) : arrondis d'ENTRÉE prescrits par la source, appliqués aux valeurs déjà exprimées dans l'unité de la
  // méthode, AVANT le contrôle du domaine (la méthode voit la valeur arrondie) ; aucun autre arrondi.
  const sr = m.scientificRounding;
  const applied: string[] = [];
  const bindings = new Map(input);
  if (sr.status === 'PRESCRIBED') {
    for (const rule of sr.rules) {
      if (rule.stage !== 'INPUT') continue;
      const raw = bindings.get(rule.target);
      if (raw === undefined) continue;
      bindings.set(rule.target, roundNumber(raw, rule));
      applied.push(roundingLabel(rule));
    }
  }
  for (const i of m.inputs) {
    const v = bindings.get(i.name);
    if (v === undefined) return { ok: false, reason: 'INPUT_MISSING', missing: [i.name] };
    const dom = m.validityDomain[i.name];
    if (dom === undefined) return { ok: false, reason: 'VALIDITY_DOMAIN_MISSING', missing: [i.name] };
    if ((dom.min !== null && v < dom.min) || (dom.max !== null && v > dom.max)) return { ok: false, reason: 'OUT_OF_VALIDITY_DOMAIN', missing: [i.name] };
  }
  let raw: number;
  const c = m.content;
  if (c.kind === 'NOT_LOADED') return { ok: false, reason: 'METHOD_CONTENT_NOT_LOADED', missing: ['content'] };
  if (c.kind === 'FORMULA') {
    const r = evaluateExpression(c.expression, bindings);
    if (!r.ok) return { ok: false, reason: 'FORMULA_ERROR', missing: [r.code] };
    raw = r.value;
  } else {
    const codes: string[] = [];
    for (const a of c.axes) {
      const v = bindings.get(a.input) as number;
      const inside = a.classes.filter((cl) => classContains(cl, v));
      if (inside.length === 0) return { ok: false, reason: 'OUT_OF_TABLE_CLASSES', missing: [a.input] };
      if (inside.length > 1) return { ok: false, reason: 'TABLE_CLASS_OVERLAP', missing: [a.input] };
      codes.push(inside[0]!.code);
    }
    const key = codes.join('|');
    const cell = c.cells[key];
    if (cell === undefined) return { ok: false, reason: 'TABLE_CELL_MISSING', missing: [key] };
    raw = cell;
  }
  if (!Number.isFinite(raw) || raw < 0) return { ok: false, reason: 'METHOD_RESULT_INVALID', missing: [String(raw)] };
  // Lot C (R-09) : arrondi du RÉSULTAT prescrit par la source, dans l'unité de la définition, avant conversion en m³.
  if (sr.status === 'PRESCRIBED') {
    const rr = sr.rules.find((r) => r.stage === 'RESULT');
    if (rr !== undefined) {
      raw = roundNumber(raw, rr);
      applied.push(roundingLabel(rr));
    }
  }
  const m3 = convertValue(raw, m.volumeDefinition.unit, 'm3');
  if (!m3.ok) return { ok: false, reason: 'VOLUME_UNIT_INVALID', missing: [m.volumeDefinition.unit] };
  return { ok: true, value: m3.value, roundingApplied: applied, roundingNotApplied: sr.status === 'PRESCRIBED_UNDOCUMENTED' };
}

export interface MethodTestResult { readonly index: number; readonly expected: number; readonly obtained: number | null; readonly pass: boolean; readonly reason?: string }

/** Rejoue les tests fournis avec la méthode (valeurs issues de la source), dans l'unité de la définition. */
export function runMethodTests(m: VolumeMethodVersion): MethodTestResult[] {
  return m.tests.map((t: MethodTest, index) => {
    const r = evaluateContent(m, new Map(Object.entries(t.inputs)));
    if (!r.ok) return { index, expected: t.expected, obtained: null, pass: false, reason: r.reason };
    const back = convertValue(r.value, 'm3', m.volumeDefinition.unit);
    const obtained = back.ok ? back.value : r.value;
    return { index, expected: t.expected, obtained, pass: Math.abs(obtained - t.expected) <= t.tolerance };
  });
}

/**
 * Conditions d'utilisation dans un calcul (motifs dans l'ordre de contrôle). Liste vide = utilisable.
 * `forActivation` : mêmes contrôles sans le cycle de vie (préalables à une activation humaine).
 */
export function methodUsabilityReasons(m: VolumeMethodVersion, forActivation = false): string[] {
  const out: string[] = [];
  if (!forActivation && m.lifecycle !== 'ACTIVE') out.push('METHOD_NOT_ACTIVE');
  if (validateMethodStructure(m).length > 0) out.push('METHOD_STRUCTURE_INVALID');
  if (m.family === 'MANUAL_VOLUME') { out.push('MANUAL_VOLUME_NOT_A_METHOD'); return out; }
  if (m.family === 'LOG_SCALING') out.push('LOG_DATA_NOT_AVAILABLE');
  if (m.sourceDocument.trim().length === 0) out.push('SOURCE_MISSING');
  if (!RIGHTS_ALLOWING_USE.includes(m.rights.status)) out.push('RIGHTS_INSUFFICIENT');
  const sci = m.scientific.status;
  if (sci === 'NOT_ASSESSED' || sci === 'TRANSCRIBED_UNVERIFIED') out.push('SCIENTIFIC_STATUS_INSUFFICIENT');
  if (sci === 'PROVIDED_BY_MANAGER' && m.family !== 'LOCAL_TARIFF') out.push('SCIENTIFIC_STATUS_INSUFFICIENT');
  if (m.family === 'LOCAL_TARIFF' && m.rights.status !== 'OWN_DATA' && sci === 'PROVIDED_BY_MANAGER') out.push('RIGHTS_INSUFFICIENT');
  if (m.family === 'LOG_SCALING') { /* motif déjà posé : aucune donnée de grume dans un inventaire sur pied */ }
  else if (!FAMILIES_WITH_CONTENT.has(m.family) || m.content.kind === 'NOT_LOADED') out.push('METHOD_CONTENT_NOT_LOADED');
  else if (m.tests.length === 0) out.push('METHOD_TESTS_MISSING');
  else if (runMethodTests(m).some((t) => !t.pass)) out.push('METHOD_TEST_FAILED');
  return [...new Set(out)];
}

/**
 * Clé de comparabilité d'une définition de volume : nature, écorce, découpe (l'unité est convertie en m³ ; le libellé de
 * source n'entre que pour la nature OTHER, où il est la seule définition disponible).
 */
export function definitionKey(d: VolumeDefinition): string {
  const top = d.topCut.kind === 'DIAMETER' ? `DIAMETER:${String(d.topCut.valueCm)}` : d.topCut.kind === 'OTHER' ? `OTHER:${d.topCut.description}` : 'NONE_DECLARED';
  return d.kind === 'OTHER' ? `OTHER:${d.sourceLabel}|${d.bark}|${top}` : `${d.kind}|${d.bark}|${top}`;
}
