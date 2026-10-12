/**
 * Lance les tests unitaires des paquets avec node:test (Phase A).
 * Écrit : docs/phase-a/results/unit-checks.jsonl (un enregistrement par contrôle)
 *         docs/phase-a/results/unit-tests.tap  (sortie brute du lanceur)
 * Phase B : remplacé par `vitest run` (la couche test-api change d'une ligne).
 */
import { spawnSync } from 'node:child_process';
import { mkdirSync, readdirSync, rmSync, statSync, writeFileSync } from 'node:fs';
import { join, relative } from 'node:path';

const root = join(import.meta.dirname, '..');
const outDir = join(root, 'docs/phase-a/results');
mkdirSync(outDir, { recursive: true });
const jsonl = join(outDir, 'unit-checks.jsonl');
rmSync(jsonl, { force: true });

const files: string[] = [];
for (const pkg of readdirSync(join(root, 'packages'))) {
  const testDir = join(root, 'packages', pkg, 'test');
  try {
    if (!statSync(testDir).isDirectory()) continue;
  } catch {
    continue;
  }
  for (const f of readdirSync(testDir)) if (f.endsWith('.test.ts')) files.push(join(testDir, f));
}
files.sort();

const res = spawnSync(process.execPath, ['--test', '--test-reporter=tap', ...files], {
  cwd: root,
  env: { ...process.env, FORET_TEST_REPORT: jsonl },
  encoding: 'utf8',
});
const tap = `${res.stdout ?? ''}${res.stderr ?? ''}`;
writeFileSync(join(outDir, 'unit-tests.tap'), tap);
const summary = tap.split('\n').filter((l) => /^# (tests|suites|pass|fail|cancelled|skipped|todo|duration_ms)/.test(l));
console.log(`Fichiers de test : ${files.length}`);
for (const f of files) console.log(`  - ${relative(root, f)}`);
console.log(summary.join('\n'));
process.exit(res.status ?? 1);
