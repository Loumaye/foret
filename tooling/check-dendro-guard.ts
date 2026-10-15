/**
 * 5D-D2c, lot B (décision Q-T5) : lance la garde contre la sélection automatique de tarif de l'ancien moteur
 * (`computeVolume` / `computeInventoryUnit` de @foret/dendro, `selectTariff` de @foret/volume-tariff).
 *
 * Analyse tous les fichiers .ts .tsx .mts .cts .js .jsx .mjs .cjs du dépôt (hors node_modules, .git, data et copies
 * temporaires de mutation `.mut`) et tous les package.json. Code de sortie : 0 sans violation, 1 sinon (message explicite
 * par violation). Politique et exceptions : tooling/guard/dendro-guard-policy.ts ; documentation :
 * docs/step-5/5D_D2C_LOT_B_GARDE_DENDRO.md.
 *
 * Usage : node tooling/check-dendro-guard.ts [racine]   (racine par défaut : le dépôt)
 */
import { readdirSync, readFileSync } from 'node:fs';
import { join, relative, sep } from 'node:path';
import { checkSources, formatReport, type PackageManifest } from './guard/dendro-guard.ts';
import { DENDRO_GUARD_POLICY } from './guard/dendro-guard-policy.ts';

const root = process.argv[2] ?? join(import.meta.dirname, '..');
const SKIP_DIRS = new Set(['node_modules', '.git', 'data', '.mut', '__pycache__']);
const EXT = /\.(ts|tsx|mts|cts|js|jsx|mjs|cjs)$/;

const files = new Map<string, string>();
const manifests: PackageManifest[] = [];

const walk = (dir: string): void => {
  for (const e of readdirSync(dir, { withFileTypes: true })) {
    const full = join(dir, e.name);
    const rel = relative(root, full).split(sep).join('/');
    if (e.isDirectory()) {
      if (SKIP_DIRS.has(e.name) || (rel === 'data')) continue;
      walk(full);
    } else if (e.isFile()) {
      if (EXT.test(e.name)) files.set(rel, readFileSync(full, 'utf8'));
      else if (e.name === 'package.json') {
        const pj = JSON.parse(readFileSync(full, 'utf8')) as { name?: string; dependencies?: Record<string, string>; devDependencies?: Record<string, string>; peerDependencies?: Record<string, string>; optionalDependencies?: Record<string, string> };
        const deps = [pj.dependencies, pj.devDependencies, pj.peerDependencies, pj.optionalDependencies].flatMap((d) => Object.keys(d ?? {}));
        manifests.push({ file: rel, name: pj.name ?? rel, dependencies: deps });
      }
    }
  }
};
walk(root);

const report = checkSources(DENDRO_GUARD_POLICY, files, manifests);
console.log(formatReport(report));
process.exit(report.violations.length === 0 ? 0 : 1);
