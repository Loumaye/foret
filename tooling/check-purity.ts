/**
 * Vérifie les frontières du cœur pur (Phase A ; en Phase B : ESLint + dependency-cruiser).
 * Un paquet marqué `"foret": { "pure": true }` ne doit contenir dans src/ :
 *  - aucun import `node:*`, réseau, base, IA ou UI ;
 *  - aucun accès horloge ou aléa (Date.now, new Date(), Math.random, performance.now) ;
 *  - aucune dépendance hors paquets @foret purs.
 */
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const root = join(import.meta.dirname, '..');
const FORBIDDEN: [RegExp, string][] = [
  [/from\s+['"]node:/, 'import node:*'],
  [/require\(/, 'require()'],
  [/\bDate\.now\s*\(/, 'Date.now()'],
  [/new\s+Date\s*\(/, 'new Date()'],
  [/\bMath\.random\s*\(/, 'Math.random()'],
  [/\bperformance\.now\s*\(/, 'performance.now()'],
  [/\bfetch\s*\(/, 'fetch()'],
  [/from\s+['"](pg|kysely|fastify|next|react|openai|@anthropic-ai\/[^'"]*)['"]/, 'dépendance interdite'],
  [/\bprocess\./, 'process.*'],
  [/\beval\s*\(|new\s+Function\s*\(/, 'eval / Function'],
];

const pkgs = readdirSync(join(root, 'packages')).filter((p) => {
  try {
    readFileSync(join(root, 'packages', p, 'package.json'));
    return true;
  } catch {
    return false;
  }
});
const meta = new Map<string, { pure: boolean; deps: string[] }>();
for (const p of pkgs) {
  const pj = JSON.parse(readFileSync(join(root, 'packages', p, 'package.json'), 'utf8')) as { name: string; foret?: { pure?: boolean }; dependencies?: Record<string, string> };
  meta.set(pj.name, { pure: pj.foret?.pure === true, deps: Object.keys(pj.dependencies ?? {}) });
}

const violations: string[] = [];
let scanned = 0;
for (const p of pkgs) {
  const pj = JSON.parse(readFileSync(join(root, 'packages', p, 'package.json'), 'utf8')) as { name: string };
  const m = meta.get(pj.name);
  if (m === undefined || !m.pure) continue;
  for (const d of m.deps) if (!meta.get(d)?.pure) violations.push(`${pj.name} dépend de ${d} (non pur ou externe)`);
  const walk = (dir: string): void => {
    for (const e of readdirSync(dir, { withFileTypes: true })) {
      const f = join(dir, e.name);
      if (e.isDirectory()) walk(f);
      else if (f.endsWith('.ts')) {
        scanned += 1;
        readFileSync(f, 'utf8')
          .split('\n')
          .forEach((line, i) => {
            if (/^\s*(\/\/|\*|\/\*)/.test(line)) return;
            for (const [re, label] of FORBIDDEN) if (re.test(line)) violations.push(`${f.replace(root + '/', '')}:${i + 1} ${label}`);
          });
      }
    }
  };
  walk(join(root, 'packages', p, 'src'));
}
console.log(`Fichiers du cœur pur analysés : ${scanned}`);
if (violations.length > 0) {
  console.log('VIOLATIONS :');
  for (const v of violations) console.log(`  - ${v}`);
  process.exit(1);
}
console.log('Aucune violation des frontières du cœur pur.');
