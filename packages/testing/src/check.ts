import assert from 'node:assert/strict';
import { appendFileSync } from 'node:fs';

/**
 * Contrôle enregistré : chaque vérification consigne l'entrée, la valeur
 * attendue, la valeur obtenue et le verdict dans un journal JSONL
 * (variable FORET_TEST_REPORT), puis fait échouer le test si besoin.
 * Le rapport est donc produit par l'exécution réelle, pas rédigé à la main.
 */

export type Comparator = { kind: 'exact' } | { kind: 'close'; relTol?: number; absTol?: number };

export interface CheckCase {
  readonly id: string;
  readonly title: string;
  readonly input: unknown;
  readonly expected: unknown;
  readonly obtained: unknown;
  readonly compare?: Comparator;
}

function closeEnough(a: unknown, b: unknown, rel: number, abs: number): boolean {
  if (typeof a === 'number' && typeof b === 'number') {
    if (Number.isNaN(a) || Number.isNaN(b)) return false;
    return Math.abs(a - b) <= Math.max(abs, rel * Math.max(Math.abs(a), Math.abs(b)));
  }
  if (Array.isArray(a) && Array.isArray(b)) return a.length === b.length && a.every((x, i) => closeEnough(x, b[i], rel, abs));
  if (a !== null && b !== null && typeof a === 'object' && typeof b === 'object') {
    const ka = Object.keys(a).sort();
    const kb = Object.keys(b).sort();
    return ka.length === kb.length && ka.every((k, i) => k === kb[i] && closeEnough((a as Record<string, unknown>)[k], (b as Record<string, unknown>)[k], rel, abs));
  }
  return Object.is(a, b);
}

function isDeepEqual(a: unknown, b: unknown): boolean {
  try {
    assert.deepStrictEqual(a, b);
    return true;
  } catch {
    return false;
  }
}

function serialize(v: unknown): unknown {
  return JSON.parse(JSON.stringify(v, (_k, x: unknown) => (typeof x === 'number' && !Number.isFinite(x) ? String(x) : x instanceof Set ? [...x] : x)) ?? 'null');
}

export function check(c: CheckCase): void {
  const cmp: Comparator = c.compare ?? { kind: 'exact' };
  const pass = cmp.kind === 'exact' ? isDeepEqual(c.obtained, c.expected) : closeEnough(c.obtained, c.expected, cmp.relTol ?? 1e-12, cmp.absTol ?? 0);
  const file = process.env['FORET_TEST_REPORT'];
  if (file !== undefined && file.length > 0) {
    const record = {
      id: c.id,
      title: c.title,
      input: serialize(c.input),
      expected: serialize(c.expected),
      obtained: serialize(c.obtained),
      comparator: cmp,
      verdict: pass ? 'PASS' : 'FAIL',
    };
    appendFileSync(file, `${JSON.stringify(record)}\n`);
  }
  if (!pass) {
    assert.fail(`[${c.id}] ${c.title}\n  attendu : ${JSON.stringify(serialize(c.expected))}\n  obtenu  : ${JSON.stringify(serialize(c.obtained))}`);
  }
}
