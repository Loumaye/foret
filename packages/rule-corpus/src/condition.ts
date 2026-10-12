/**
 * Grammaire des conditions de règle (étape 5A). Une condition ne contient AUCUNE valeur : seulement des
 * variables déclarées ({ var }) et des paramètres cités ({ param }), combinés par des opérateurs.
 * Tout nœud JSON numérique est refusé, à n'importe quelle profondeur.
 */
import { EXPR_FUNCTIONS } from '@foret/expression';
import { kindOf } from '@foret/units';

export const LOGICAL_OPERATORS = ['and', 'or', 'not'] as const;
export const PREDICATES = ['cmp', 'between', 'in', 'is_known'] as const;
export const COMPARATORS = ['<', '<=', '=', '>=', '>', '<>'] as const;

export type ValueType = 'quantity' | 'boolean' | 'category' | 'date';
export interface VariableDecl { readonly valueType: ValueType; readonly canonicalUnit?: string | null }
export interface ParameterDecl { readonly valueType: ValueType; readonly unit?: string | null }
export interface ConditionContext {
  readonly variables: Readonly<Record<string, VariableDecl>>;
  readonly parameters: Readonly<Record<string, ParameterDecl>>;
}
export interface ConditionIssue { readonly code: string; readonly path: string; readonly message: string }

/** Chemins de tous les nœuds numériques (refusés). */
export function numericNodes(v: unknown, path = '$'): string[] {
  if (typeof v === 'number') return [path];
  if (Array.isArray(v)) return v.flatMap((x, i) => numericNodes(x, `${path}[${i}]`));
  if (v !== null && typeof v === 'object') return Object.entries(v as Record<string, unknown>).flatMap(([k, x]) => numericNodes(x, `${path}.${k}`));
  return [];
}

const isObj = (v: unknown): v is Record<string, unknown> => v !== null && typeof v === 'object' && !Array.isArray(v);

type Typed = { type: ValueType | 'unknown'; kind: string | null };

export function validateCondition(cond: unknown, ctx: ConditionContext): ConditionIssue[] {
  const issues: ConditionIssue[] = [];
  const err = (code: string, path: string, message: string) => issues.push({ code, path, message });
  for (const p of numericNodes(cond)) err('NUMERIC_LITERAL', p, 'Valeur numérique dans une condition : toute valeur passe par un paramètre cité');
  if (issues.length > 0) return issues;

  const operand = (v: unknown, path: string): Typed => {
    if (!isObj(v)) { err('MALFORMED_OPERAND', path, 'Opérande attendu : { var }, { param } ou { fn, args }'); return { type: 'unknown', kind: null }; }
    const keys = Object.keys(v).sort().join(',');
    if (keys === 'var') {
      const d = typeof v['var'] === 'string' ? ctx.variables[v['var']] : undefined;
      if (d === undefined) { err('UNKNOWN_VARIABLE', path, `Variable inconnue : ${String(v['var'])}`); return { type: 'unknown', kind: null }; }
      return { type: d.valueType, kind: d.canonicalUnit ? (kindOf(d.canonicalUnit) ?? null) : null };
    }
    if (keys === 'param') {
      const d = typeof v['param'] === 'string' ? ctx.parameters[v['param']] : undefined;
      if (d === undefined) { err('UNKNOWN_PARAMETER', path, `Paramètre inconnu : ${String(v['param'])}`); return { type: 'unknown', kind: null }; }
      if (d.valueType === 'quantity' && (d.unit === undefined || d.unit === null || kindOf(d.unit) === undefined)) err('PARAMETER_UNIT', path, `Paramètre ${String(v['param'])} sans unité connue`);
      return { type: d.valueType, kind: d.unit ? (kindOf(d.unit) ?? null) : null };
    }
    if (keys === 'args,fn') {
      const fn = v['fn'];
      if (typeof fn !== 'string' || !(EXPR_FUNCTIONS as readonly string[]).includes(fn)) { err('UNKNOWN_FUNCTION', path, `Fonction inconnue : ${String(fn)}`); return { type: 'unknown', kind: null }; }
      if (!Array.isArray(v['args'])) { err('MALFORMED_OPERAND', path, 'args doit être un tableau'); return { type: 'unknown', kind: null }; }
      const args = (v['args'] as unknown[]).map((a, i) => operand(a, `${path}.args[${i}]`));
      if (args.some((a) => a.type !== 'quantity')) err('TYPE_MISMATCH', path, 'Une fonction arithmétique n’accepte que des grandeurs');
      // Unité déductible seulement pour add, sub, min, max, abs à opérandes de même grandeur.
      const kinds = [...new Set(args.map((a) => a.kind))];
      const sameKind = ['add', 'sub', 'min', 'max', 'abs'].includes(fn) && kinds.length === 1 && kinds[0] !== null;
      return { type: 'quantity', kind: sameKind ? kinds[0]! : null };
    }
    err('MALFORMED_OPERAND', path, `Opérande non reconnu (clés : ${keys})`);
    return { type: 'unknown', kind: null };
  };

  const comparable = (a: Typed, b: Typed, path: string) => {
    if (a.type === 'unknown' || b.type === 'unknown') return;
    if (a.type !== b.type) { err('TYPE_MISMATCH', path, `Types incompatibles : ${a.type} / ${b.type}`); return; }
    if (a.type === 'quantity') {
      if (a.kind === null || b.kind === null) err('UNIT_UNVERIFIABLE', path, 'Grandeur non vérifiable : comparaison refusée');
      else if (a.kind !== b.kind) err('UNIT_MISMATCH', path, `Grandeurs incompatibles : ${a.kind} / ${b.kind}`);
    }
  };

  const node = (v: unknown, path: string): void => {
    if (!isObj(v)) { err('MALFORMED_NODE', path, 'Nœud attendu : objet'); return; }
    const keys = Object.keys(v);
    const head = keys.find((k) => (LOGICAL_OPERATORS as readonly string[]).includes(k) || (PREDICATES as readonly string[]).includes(k));
    if (head === undefined) { err('UNKNOWN_OPERATOR', path, `Opérateur inconnu (clés : ${keys.join(',')})`); return; }
    const allowed: Record<string, string[]> = { and: ['and'], or: ['or'], not: ['not'], cmp: ['cmp', 'left', 'right'], between: ['between', 'low', 'high'], in: ['in', 'set'], is_known: ['is_known'] };
    const extra = keys.filter((k) => !allowed[head]!.includes(k));
    const missing = allowed[head]!.filter((k) => !keys.includes(k));
    if (extra.length > 0 || missing.length > 0) { err('MALFORMED_NODE', path, `Clés attendues pour ${head} : ${allowed[head]!.join(', ')}`); return; }
    switch (head) {
      case 'and':
      case 'or': {
        const xs = v[head];
        if (!Array.isArray(xs) || xs.length < 2) { err('BAD_ARITY', path, `${head} exige au moins deux conditions`); return; }
        xs.forEach((x, i) => node(x, `${path}.${head}[${i}]`));
        return;
      }
      case 'not': node(v['not'], `${path}.not`); return;
      case 'cmp': {
        if (!(COMPARATORS as readonly string[]).includes(String(v['cmp']))) err('UNKNOWN_COMPARATOR', path, `Comparateur inconnu : ${String(v['cmp'])}`);
        const l = operand(v['left'], `${path}.left`), r = operand(v['right'], `${path}.right`);
        if (l.type === 'boolean' || l.type === 'category') { if (!['=', '<>'].includes(String(v['cmp']))) err('TYPE_MISMATCH', path, 'Ordre non défini sur ce type'); }
        comparable(l, r, path);
        return;
      }
      case 'between': {
        const x = operand(v['between'], `${path}.between`), lo = operand(v['low'], `${path}.low`), hi = operand(v['high'], `${path}.high`);
        comparable(x, lo, path); comparable(x, hi, path);
        if (x.type !== 'unknown' && x.type !== 'quantity' && x.type !== 'date') err('TYPE_MISMATCH', path, 'between exige une grandeur ou une date');
        return;
      }
      case 'in': {
        const x = operand(v['in'], `${path}.in`);
        if (!isObj(v['set']) || Object.keys(v['set'] as object).join() !== 'param') { err('MALFORMED_NODE', `${path}.set`, 'set doit être { param }'); return; }
        const s = operand(v['set'], `${path}.set`);
        if (x.type !== 'unknown' && x.type !== 'category') err('TYPE_MISMATCH', path, 'in exige une variable catégorielle');
        if (s.type !== 'unknown' && s.type !== 'category') err('TYPE_MISMATCH', path, 'in exige un paramètre catégoriel');
        return;
      }
      case 'is_known': {
        if (!isObj(v['is_known']) || Object.keys(v['is_known'] as object).join() !== 'var') { err('MALFORMED_NODE', `${path}.is_known`, 'is_known porte sur une variable'); return; }
        operand(v['is_known'], `${path}.is_known`);
        return;
      }
    }
  };
  node(cond, '$');
  return issues;
}
