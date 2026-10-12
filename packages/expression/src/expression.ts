/**
 * Expressions arithmétiques sûres, en JSON (pas d'eval, pas de chaîne de
 * caractères interprétée). Même forme que le bloc `arith` du DSL de règles :
 * utilisée par les tarifs de cubage et les formules de facteur d'expansion
 * des protocoles personnalisés.
 */

export const EXPR_FUNCTIONS = ['add', 'sub', 'mul', 'div', 'pow', 'sqrt', 'ln', 'exp', 'min', 'max', 'abs', 'pi'] as const;
export type ExprFunction = (typeof EXPR_FUNCTIONS)[number];

export type Expr =
  | { readonly literal: number }
  | { readonly var: string }
  | { readonly fn: ExprFunction; readonly args: readonly Expr[] };

export type ExprErrorCode =
  | 'MALFORMED'
  | 'UNKNOWN_FUNCTION'
  | 'BAD_ARITY'
  | 'UNBOUND_VARIABLE'
  | 'DIVISION_BY_ZERO'
  | 'DOMAIN_ERROR'
  | 'NON_FINITE_RESULT'
  | 'TOO_DEEP';

export type ExprResult = { readonly ok: true; readonly value: number } | { readonly ok: false; readonly code: ExprErrorCode; readonly message: string };

const MAX_DEPTH = 32;

const ARITY: Readonly<Record<ExprFunction, readonly [number, number]>> = {
  add: [2, 8],
  sub: [2, 2],
  mul: [2, 8],
  div: [2, 2],
  pow: [2, 2],
  sqrt: [1, 1],
  ln: [1, 1],
  exp: [1, 1],
  min: [2, 8],
  max: [2, 8],
  abs: [1, 1],
  pi: [0, 0],
};

const VAR_NAME = /^[a-z][a-z0-9_]{0,63}$/;

export interface ExprIssue {
  readonly code: ExprErrorCode;
  readonly message: string;
  readonly path: string;
}

/** Validation structurelle, sans évaluer. `allowedVariables` restreint les variables utilisables. */
export function validateExpression(expr: unknown, allowedVariables?: ReadonlySet<string>, path = 'expr', depth = 0): ExprIssue[] {
  if (depth > MAX_DEPTH) return [{ code: 'TOO_DEEP', message: `Profondeur maximale ${MAX_DEPTH} dépassée`, path }];
  if (typeof expr !== 'object' || expr === null || Array.isArray(expr)) {
    return [{ code: 'MALFORMED', message: 'Nœud d’expression attendu (objet)', path }];
  }
  const keys = Object.keys(expr);
  const node = expr as Record<string, unknown>;
  if (keys.length === 1 && keys[0] === 'literal') {
    return typeof node['literal'] === 'number' && Number.isFinite(node['literal'])
      ? []
      : [{ code: 'MALFORMED', message: 'Littéral numérique fini attendu', path }];
  }
  if (keys.length === 1 && keys[0] === 'var') {
    const name = node['var'];
    if (typeof name !== 'string' || !VAR_NAME.test(name)) return [{ code: 'MALFORMED', message: 'Nom de variable invalide', path }];
    if (allowedVariables !== undefined && !allowedVariables.has(name)) {
      return [{ code: 'UNBOUND_VARIABLE', message: `Variable non déclarée : ${name}`, path }];
    }
    return [];
  }
  if (keys.length === 2 && keys.includes('fn') && keys.includes('args')) {
    const fn = node['fn'];
    const args = node['args'];
    if (typeof fn !== 'string' || !(EXPR_FUNCTIONS as readonly string[]).includes(fn)) {
      return [{ code: 'UNKNOWN_FUNCTION', message: `Fonction inconnue : ${String(fn)}`, path }];
    }
    if (!Array.isArray(args)) return [{ code: 'MALFORMED', message: '`args` doit être un tableau', path }];
    const [min, max] = ARITY[fn as ExprFunction];
    if (args.length < min || args.length > max) {
      return [{ code: 'BAD_ARITY', message: `${fn} attend entre ${min} et ${max} arguments, reçu ${args.length}`, path }];
    }
    return args.flatMap((a, i) => validateExpression(a, allowedVariables, `${path}.args[${i}]`, depth + 1));
  }
  return [{ code: 'MALFORMED', message: 'Forme de nœud inconnue', path }];
}

export function collectVariables(expr: Expr, into: Set<string> = new Set()): Set<string> {
  if ('var' in expr) into.add(expr.var);
  else if ('fn' in expr) for (const a of expr.args) collectVariables(a, into);
  return into;
}

/** Évaluation pure. L'expression doit avoir été validée. */
export function evaluateExpression(expr: Expr, bindings: ReadonlyMap<string, number>, depth = 0): ExprResult {
  if (depth > MAX_DEPTH) return { ok: false, code: 'TOO_DEEP', message: 'Profondeur maximale dépassée' };
  if ('literal' in expr) return { ok: true, value: expr.literal };
  if ('var' in expr) {
    const v = bindings.get(expr.var);
    if (v === undefined) return { ok: false, code: 'UNBOUND_VARIABLE', message: `Variable non fournie : ${expr.var}` };
    if (!Number.isFinite(v)) return { ok: false, code: 'NON_FINITE_RESULT', message: `Variable non finie : ${expr.var}` };
    return { ok: true, value: v };
  }
  const values: number[] = [];
  for (const a of expr.args) {
    const r = evaluateExpression(a, bindings, depth + 1);
    if (!r.ok) return r;
    values.push(r.value);
  }
  const at = (i: number): number => {
    const v = values[i];
    if (v === undefined) throw new Error('Arité non validée');
    return v;
  };
  let out: number;
  switch (expr.fn) {
    case 'add':
      out = values.reduce((s, v) => s + v, 0);
      break;
    case 'sub':
      out = at(0) - at(1);
      break;
    case 'mul':
      out = values.reduce((s, v) => s * v, 1);
      break;
    case 'div':
      if (at(1) === 0) return { ok: false, code: 'DIVISION_BY_ZERO', message: 'Division par zéro' };
      out = at(0) / at(1);
      break;
    case 'pow':
      out = Math.pow(at(0), at(1));
      break;
    case 'sqrt':
      if (at(0) < 0) return { ok: false, code: 'DOMAIN_ERROR', message: 'Racine d’un nombre négatif' };
      out = Math.sqrt(at(0));
      break;
    case 'ln':
      if (at(0) <= 0) return { ok: false, code: 'DOMAIN_ERROR', message: 'Logarithme d’un nombre non positif' };
      out = Math.log(at(0));
      break;
    case 'exp':
      out = Math.exp(at(0));
      break;
    case 'min':
      out = Math.min(...values);
      break;
    case 'max':
      out = Math.max(...values);
      break;
    case 'abs':
      out = Math.abs(at(0));
      break;
    case 'pi':
      out = Math.PI;
      break;
  }
  if (!Number.isFinite(out)) return { ok: false, code: 'NON_FINITE_RESULT', message: `Résultat non fini pour ${expr.fn}` };
  return { ok: true, value: out };
}
