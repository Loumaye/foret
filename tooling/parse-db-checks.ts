/**
 * Convertit les NOTICE « CHECK {json} » émises par psql en JSONL, ajoute le contrôle
 * de cohérence entre le seed SQL et le catalogue TypeScript, et échoue s'il y a un FAIL.
 */
import { existsSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { METRICS, UNITS } from '@foret/units';

const out = join(import.meta.dirname, '..', 'docs/phase-a/results');
const notices = readFileSync(join(out, 'db-tests.notices'), 'utf8');
const stdout = existsSync(join(out, 'db-tests.stdout')) ? readFileSync(join(out, 'db-tests.stdout'), 'utf8') : '';
const errorLines = notices.split('\n').filter((l) => /^psql:\S+ ERROR:/.test(l));
const records: Record<string, unknown>[] = [];
for (const line of notices.split('\n')) {
  const m = /NOTICE:\s+CHECK (\{.*\})\s*$/.exec(line);
  if (m?.[1] !== undefined) records.push(JSON.parse(m[1]) as Record<string, unknown>);
}

const ORG: Record<string, string> = { '00000000-0000-0000-0000-0000000000a1': 'ORG_A', '00000000-0000-0000-0000-0000000000b1': 'ORG_B' };
for (const r of records) {
  const org = r['context_org'];
  r['context_org'] = typeof org === 'string' ? (ORG[org] ?? org) : 'aucun';
}

// Seed : la base doit refléter exactement le catalogue TypeScript (absent si l'exécution s'est arrêtée avant).
if (existsSync(join(out, 'db-reference.json'))) {
const db = JSON.parse(readFileSync(join(out, 'db-reference.json'), 'utf8')) as {
  units: { code: string; kind: string; factor: number; canonical: boolean }[];
  metrics: { code: string; kind: string; unit: string }[];
};
const tsUnits = [...UNITS].map((u) => ({ code: u.code, kind: u.kind, factor: u.factorToCanonical, canonical: u.canonical })).sort((a, b) => (a.code < b.code ? -1 : 1));
const tsMetrics = [...METRICS].map((m) => ({ code: m.code, kind: m.kind, unit: m.canonicalUnit })).sort((a, b) => (a.code < b.code ? -1 : 1));
const same = JSON.stringify({ u: db.units, m: db.metrics }) === JSON.stringify({ u: tsUnits, m: tsMetrics });
records.push({
  id: 'R63',
  title: 'Seed ref.unit / ref.metric identique au catalogue TypeScript @foret/units',
  input: 'SELECT … FROM ref.unit, ref.metric (comparé à UNITS, METRICS)',
  role: 'postgres',
  context_org: 'aucun',
  expected: `${tsUnits.length} unités, ${tsMetrics.length} métriques identiques`,
  obtained: same ? `${tsUnits.length} unités, ${tsMetrics.length} métriques identiques` : 'DIVERGENCE',
  verdict: same ? 'PASS' : 'FAIL',
});

} else {
  console.log('R63 non exécuté : exécution interrompue avant l\u2019export du seed');
}

writeFileSync(join(out, 'db-checks.jsonl'), records.map((r) => JSON.stringify(r)).join('\n') + '\n');
const fail = records.filter((r) => r['verdict'] !== 'PASS');
console.log(`Contrôles base : ${records.length} — PASS ${records.length - fail.length} — FAIL ${fail.length}`);
for (const f of fail) console.log(`  FAIL ${String(f['id'])} ${String(f['title'])} : attendu ${String(f['expected'])}, obtenu ${String(f['obtained'])}`);
if (errorLines.length > 0) {
  console.log('Erreurs psql hors contrôles :');
  for (const e of errorLines) console.log(`  ${e}`);
}

process.exit(fail.length > 0 || errorLines.length > 0 ? 1 : 0);
