/**
 * Noyau d'interprétation des résultats d'une règle (contrat M1 / M4, étape 5C). PUR : aucune lecture de base,
 * aucune donnée de PSG, aucun seuil, aucune recommandation. Ce n'est pas le moteur 5E : il sert à fixer, par des
 * tests, la sémantique que tout moteur futur devra respecter.
 *
 *  - Logique à trois valeurs (TRUE / FALSE / UNKNOWN). Une variable inconnue reste UNKNOWN : jamais FALSE.
 *    `is_known` est le seul opérateur qui regarde la connaissance elle-même.
 *  - Convention « SI A ALORS B » : une condition de forme { or: [ { not: A }, B ] } est lue comme applicabilité A et
 *    exigence B. A inconnu → NOT_EVALUABLE (aucune conclusion par raccourci) ; A faux → NOT_APPLICABLE.
 *  - Un résultat NOT_SATISFIED restitue l'EFFET SOURCÉ (breach_effect). Sans effet établi : EFFECT_NOT_ESTABLISHED.
 *    Aucune valeur par défaut « non_conformite » ; le mot « non conforme » n'est jamais produit par ce module.
 *  - Exceptions (exception_of) : règle non satisfaite + exception vraie → effet de l'exception ; exception fausse →
 *    règle normale ; exception inconnue → NOT_EVALUABLE (la règle n'est jamais levée par supposition).
 *  - Paramètre utilisé comme opérande : une seule borne (min ou max) ; sa valeur est convertie dans l'unité de la
 *    variable par @foret/units. `between` est inclusif aux deux bornes.
 *  - Effet `attention_conseil` (lot T2c) : la source annonce seulement une attention de l'instance (« le Conseil sera
 *    particulièrement attentif », « fera l'objet d'une analyse approfondie »…). La sémantique de déclencheur de revue
 *    est DÉRIVÉE DE CET EFFET, qui est persisté (rule_version.breach_effect, vocabulaire 0019) et inclus dans
 *    l'empreinte canonique (rule-content-v2) : aucun drapeau hors contenu persistant. La condition décrit la SITUATION
 *    déclenchante, lue entièrement (sans convention SI/ALORS) : vraie → REVIEW_REQUIRED + attention_conseil ; fausse →
 *    NOT_APPLICABLE ; inconnue → NOT_EVALUABLE. Jamais SATISFIED ni NOT_SATISFIED : la présence d'une situation n'est
 *    ni une conformité ni une non-conformité. Les autres effets gardent strictement le comportement d'avant T2c.
 */
import { convertValue } from '@foret/units';
import { isBreachEffect, type BreachEffect } from './content.ts';

export type Truth = 'TRUE' | 'FALSE' | 'UNKNOWN';
export interface ParamDef {
  readonly valueType: 'quantity' | 'category'; readonly unit: string | null;
  readonly min: number | null; readonly max: number | null; readonly categories: readonly string[] | null;
}
export type InputBinding =
  | { readonly known: true; readonly value: number; readonly unit: string }
  | { readonly known: true; readonly category: string }
  | { readonly known: false; readonly reason: string };
export type Inputs = Readonly<Record<string, InputBinding>>;
export interface InterpretableRule {
  readonly code: string; readonly condition: unknown; readonly parameters: Readonly<Record<string, ParamDef>>;
  readonly breachEffect: BreachEffect | null;
}
export type RuleOutcome =
  | { readonly status: 'NOT_APPLICABLE'; readonly code: string }
  | { readonly status: 'NOT_EVALUABLE'; readonly code: string; readonly unknown: readonly string[] }
  | { readonly status: 'SATISFIED'; readonly code: string }
  | { readonly status: 'NOT_SATISFIED'; readonly code: string; readonly effect: BreachEffect | 'EFFECT_NOT_ESTABLISHED' }
  | { readonly status: 'REVIEW_REQUIRED'; readonly code: string; readonly effect: 'attention_conseil' };
export type FinalOutcome = RuleOutcome
  | { readonly status: 'EXCEPTION_APPLIES'; readonly code: string; readonly exception: string;
      readonly effect: BreachEffect | 'EFFECT_NOT_ESTABLISHED'; readonly baseEffect: BreachEffect | 'EFFECT_NOT_ESTABLISHED' }
  | { readonly status: 'NOT_EVALUABLE'; readonly code: string; readonly unknown: readonly string[]; readonly reason: 'EXCEPTION_UNKNOWN'; readonly exceptions: readonly string[] };

export class InterpretError extends Error {}
const obj = (x: unknown): x is Record<string, unknown> => typeof x === 'object' && x !== null && !Array.isArray(x);
const keysOf = (x: Record<string, unknown>) => Object.keys(x).sort().join(',');

function scalar(name: string, p: ParamDef | undefined): number {
  if (p === undefined) throw new InterpretError(`Paramètre inconnu : ${name}`);
  if (p.valueType !== 'quantity') throw new InterpretError(`Paramètre ${name} non numérique`);
  if ((p.min === null) === (p.max === null)) throw new InterpretError(`Paramètre ${name} : une seule borne attendue pour un opérande`);
  return (p.min ?? p.max)!;
}

interface Ctx { readonly inputs: Inputs; readonly params: Readonly<Record<string, ParamDef>>; readonly unknown: Set<string> }

/** Valeur numérique d'un opérande dans l'unité `unit` (celle de la variable comparée). */
function quantity(op: unknown, unit: string | null, ctx: Ctx): number | 'UNKNOWN' {
  if (!obj(op)) throw new InterpretError('Opérande attendu');
  if (keysOf(op) === 'var') {
    const b = ctx.inputs[String(op['var'])];
    if (b === undefined || !b.known) { ctx.unknown.add(String(op['var'])); return 'UNKNOWN'; }
    if (!('value' in b)) throw new InterpretError(`Variable ${String(op['var'])} non numérique`);
    if (unit === null || unit === b.unit) return b.value;
    const c = convertValue(b.value, b.unit, unit);
    if (!c.ok) throw new InterpretError(`Conversion ${b.unit} → ${unit} impossible`);
    return c.value;
  }
  if (keysOf(op) === 'param') {
    const name = String(op['param']);
    const p = ctx.params[name];
    const v = scalar(name, p);
    if (unit === null || p!.unit === unit) return v;
    const c = convertValue(v, p!.unit ?? '', unit);
    if (!c.ok) throw new InterpretError(`Conversion ${p!.unit} → ${unit} impossible`);
    return c.value;
  }
  throw new InterpretError('Opérande non pris en charge par le noyau (fonctions arithmétiques : moteur futur)');
}

function unitOf(op: unknown, ctx: Ctx): string | null {
  if (obj(op) && keysOf(op) === 'var') { const b = ctx.inputs[String(op['var'])]; return b && b.known && 'unit' in b ? b.unit : null; }
  if (obj(op) && keysOf(op) === 'param') return ctx.params[String(op['param'])]?.unit ?? null;
  return null;
}

function truth(c: unknown, ctx: Ctx): Truth {
  if (!obj(c)) throw new InterpretError('Condition : objet attendu');
  const k = keysOf(c);
  if (k === 'and' || k === 'or') {
    const xs = (c[k] as unknown[]).map((x) => truth(x, ctx));
    if (k === 'and') return xs.includes('FALSE') ? 'FALSE' : xs.includes('UNKNOWN') ? 'UNKNOWN' : 'TRUE';
    return xs.includes('TRUE') ? 'TRUE' : xs.includes('UNKNOWN') ? 'UNKNOWN' : 'FALSE';
  }
  if (k === 'not') { const t = truth(c['not'], ctx); return t === 'UNKNOWN' ? 'UNKNOWN' : t === 'TRUE' ? 'FALSE' : 'TRUE'; }
  if (k === 'is_known') {
    const v = (c['is_known'] as Record<string, unknown>)['var'];
    const b = ctx.inputs[String(v)];
    return b !== undefined && b.known ? 'TRUE' : 'FALSE';
  }
  if (k === 'in,set') {
    const v = String((c['in'] as Record<string, unknown>)['var']);
    const b = ctx.inputs[v];
    const pn = String((c['set'] as Record<string, unknown>)['param']);
    const p = ctx.params[pn];
    if (p === undefined || p.valueType !== 'category' || p.categories === null) throw new InterpretError(`Paramètre catégoriel ${pn} attendu`);
    if (b === undefined || !b.known) { ctx.unknown.add(v); return 'UNKNOWN'; }
    if (!('category' in b)) throw new InterpretError(`Variable ${v} non catégorielle`);
    return p.categories.includes(b.category) ? 'TRUE' : 'FALSE';
  }
  if (k === 'cmp,left,right') {
    const unit = unitOf(c['left'], ctx) ?? unitOf(c['right'], ctx);
    const l = quantity(c['left'], unit, ctx), r = quantity(c['right'], unit, ctx);
    if (l === 'UNKNOWN' || r === 'UNKNOWN') return 'UNKNOWN';
    const res = { '<': l < r, '<=': l <= r, '=': l === r, '>=': l >= r, '>': l > r, '<>': l !== r }[String(c['cmp'])];
    if (res === undefined) throw new InterpretError('Comparateur inconnu');
    return res ? 'TRUE' : 'FALSE';
  }
  if (k === 'between,high,low') {
    const unit = unitOf(c['between'], ctx);
    const x = quantity(c['between'], unit, ctx), lo = quantity(c['low'], unit, ctx), hi = quantity(c['high'], unit, ctx);
    if (x === 'UNKNOWN' || lo === 'UNKNOWN' || hi === 'UNKNOWN') return 'UNKNOWN';
    return lo <= x && x <= hi ? 'TRUE' : 'FALSE';
  }
  throw new InterpretError(`Opérateur non pris en charge : ${k}`);
}

/** Décompose « SI A ALORS B » (forme { or: [ { not: A }, B ] }) ; sinon exigence seule, toujours applicable. */
export function splitIfThen(c: unknown): { when: unknown | null; require: unknown } {
  if (obj(c) && keysOf(c) === 'or' && Array.isArray(c['or']) && c['or'].length === 2 && obj(c['or'][0]) && keysOf(c['or'][0] as Record<string, unknown>) === 'not') {
    return { when: (c['or'][0] as Record<string, unknown>)['not'], require: c['or'][1] };
  }
  return { when: null, require: c };
}

function effectOf(r: InterpretableRule): BreachEffect | 'EFFECT_NOT_ESTABLISHED' {
  if (r.breachEffect === null) return 'EFFECT_NOT_ESTABLISHED';
  if (!isBreachEffect(r.breachEffect)) throw new InterpretError(`Effet inconnu : ${String(r.breachEffect)}`);
  return r.breachEffect;
}

export function evaluateRule(r: InterpretableRule, inputs: Inputs): RuleOutcome {
  const ctx: Ctx = { inputs, params: r.parameters, unknown: new Set() };
  if (r.breachEffect === 'attention_conseil') {
    // Déclencheur de revue : déterminé par l'effet persistant et hashé, jamais par un drapeau hors base.
    const t = truth(r.condition, ctx);
    if (t === 'UNKNOWN') return { status: 'NOT_EVALUABLE', code: r.code, unknown: [...ctx.unknown].sort() };
    return t === 'TRUE' ? { status: 'REVIEW_REQUIRED', code: r.code, effect: 'attention_conseil' } : { status: 'NOT_APPLICABLE', code: r.code };
  }
  const { when, require } = splitIfThen(r.condition);
  if (when !== null) {
    const a = truth(when, ctx);
    if (a === 'UNKNOWN') return { status: 'NOT_EVALUABLE', code: r.code, unknown: [...ctx.unknown].sort() };
    if (a === 'FALSE') return { status: 'NOT_APPLICABLE', code: r.code };
  }
  const b = truth(require, ctx);
  if (b === 'UNKNOWN') return { status: 'NOT_EVALUABLE', code: r.code, unknown: [...ctx.unknown].sort() };
  return b === 'TRUE' ? { status: 'SATISFIED', code: r.code } : { status: 'NOT_SATISFIED', code: r.code, effect: effectOf(r) };
}

/** La condition d'une exception décrit le cas où elle s'applique (lue entièrement, sans convention SI/ALORS). */
export function exceptionTruth(e: InterpretableRule, inputs: Inputs): { truth: Truth; unknown: string[] } {
  const ctx: Ctx = { inputs, params: e.parameters, unknown: new Set() };
  const t = truth(e.condition, ctx);
  return { truth: t, unknown: [...ctx.unknown].sort() };
}

export function evaluateWithExceptions(base: InterpretableRule, exceptions: readonly InterpretableRule[], inputs: Inputs): FinalOutcome {
  const o = evaluateRule(base, inputs);
  if (o.status !== 'NOT_SATISFIED') return o;
  const ev = exceptions.map((e) => ({ e, ...exceptionTruth(e, inputs) }));
  const hit = ev.find((x) => x.truth === 'TRUE');
  if (hit) return { status: 'EXCEPTION_APPLIES', code: base.code, exception: hit.e.code, effect: effectOf(hit.e), baseEffect: o.effect };
  const unk = ev.filter((x) => x.truth === 'UNKNOWN');
  if (unk.length > 0) {
    return { status: 'NOT_EVALUABLE', code: base.code, reason: 'EXCEPTION_UNKNOWN', exceptions: unk.map((x) => x.e.code),
             unknown: [...new Set(unk.flatMap((x) => x.unknown))].sort() };
  }
  return o;
}
