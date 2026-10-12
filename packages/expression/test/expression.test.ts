import { describe, it, check } from '@foret/testing';
import { evaluateExpression, validateExpression, type Expr } from '@foret/expression';

const ev = (e: Expr, b: Record<string, number>) => {
  const r = evaluateExpression(e, new Map(Object.entries(b)));
  return r.ok ? r.value : r.code;
};
const codes = (e: unknown, vars?: string[]) => validateExpression(e, vars === undefined ? undefined : new Set(vars)).map((i) => i.code);

describe('expression — évaluation', () => {
  const sq: Expr = { fn: 'div', args: [{ fn: 'mul', args: [{ var: 'd' }, { var: 'd' }] }, { literal: 1000 }] };
  it('E01', () => check({ id: 'E01', title: 'd²/1000 avec d = 20', input: { expr: sq, d: 20 }, expected: 0.4, obtained: ev(sq, { d: 20 }), compare: { kind: 'close' } }));
  it('E02', () => check({ id: 'E02', title: 'Division par zéro refusée', input: '1/0', expected: 'DIVISION_BY_ZERO', obtained: ev({ fn: 'div', args: [{ literal: 1 }, { literal: 0 }] }, {}) }));
  it('E03', () => check({ id: 'E03', title: 'Racine d’un négatif refusée', input: 'sqrt(-1)', expected: 'DOMAIN_ERROR', obtained: ev({ fn: 'sqrt', args: [{ literal: -1 }] }, {}) }));
  it('E04', () => check({ id: 'E04', title: 'Variable non fournie', input: 'x sans liaison', expected: 'UNBOUND_VARIABLE', obtained: ev({ var: 'x' }, {}) }));
  it('E10', () => check({ id: 'E10', title: 'ln(e) = 1', input: 'ln(exp(1))', expected: 1, obtained: ev({ fn: 'ln', args: [{ fn: 'exp', args: [{ literal: 1 }] }] }, {}), compare: { kind: 'close' } }));
});

describe('expression — validation structurelle', () => {
  it('E05', () => check({ id: 'E05', title: 'Fonction inconnue', input: { fn: 'eval', args: [] }, expected: ['UNKNOWN_FUNCTION'], obtained: codes({ fn: 'eval', args: [] }) }));
  it('E06', () => check({ id: 'E06', title: 'Arité incorrecte', input: { fn: 'sqrt', args: [1, 2] }, expected: ['BAD_ARITY'], obtained: codes({ fn: 'sqrt', args: [{ literal: 1 }, { literal: 2 }] }) }));
  it('E07', () => check({ id: 'E07', title: 'Variable non déclarée', input: { var: 'h', declared: ['d'] }, expected: ['UNBOUND_VARIABLE'], obtained: codes({ var: 'h' }, ['d']) }));
  it('E08', () => check({ id: 'E08', title: 'Chaîne de caractères refusée (pas d’interprétation de texte)', input: 'd*d', expected: ['MALFORMED'], obtained: codes('d*d') }));
  it('E09', () => check({ id: 'E09', title: 'Littéral non fini refusé', input: { literal: 'Infinity' }, expected: ['MALFORMED'], obtained: codes({ literal: Number.POSITIVE_INFINITY }) }));
});
