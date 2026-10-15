/**
 * 5D-D2c, lot B : tests de la garde contre la sélection automatique de tarif (DG-01 à DG-26).
 * Lancement : node --test tooling/guard/dendro-guard.test.ts (aussi par tooling/guard/selftest-dendro-guard-mutations.sh).
 * Les sources « fictives » ci-dessous sont des fichiers en mémoire (aucun fichier du dépôt n'est modifié) ; DG-01 et DG-25
 * analysent le vrai dépôt et une copie temporaire minimale hors dépôt.
 */
import { describe, it } from 'node:test';
import assert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, mkdirSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { checkSources, tokenize, type GuardException, type GuardPolicy, type PackageManifest, type ViolationCode } from './dendro-guard.ts';
import { DENDRO_GUARD_POLICY } from './dendro-guard-policy.ts';
import * as cubage from '@foret/cubage';

// Racine analysée par DG-01 : le dépôt (ou FORET_GUARD_ROOT, fixé par l'auto-contrôle de mutations qui exécute ces tests
// depuis une copie temporaire) ; lanceur : celui situé à côté de ce fichier (copie mutée comprise).
const repoRoot = process.env['FORET_GUARD_ROOT'] ?? join(import.meta.dirname, '..', '..');
const cli = join(import.meta.dirname, '..', 'check-dendro-guard.ts');

const policy = (exceptions: GuardException[] = [], dependencyExceptions: GuardPolicy['dependencyExceptions'] = []): GuardPolicy => ({
  packageSpecifiers: DENDRO_GUARD_POLICY.packageSpecifiers,
  packageDirectories: DENDRO_GUARD_POLICY.packageDirectories,
  forbiddenSymbols: DENDRO_GUARD_POLICY.forbiddenSymbols,
  exceptions,
  dependencyExceptions,
});
const run = (src: string, opts: { file?: string; exceptions?: GuardException[]; manifests?: PackageManifest[]; deps?: GuardPolicy['dependencyExceptions'] } = {}) =>
  checkSources(policy(opts.exceptions ?? [], opts.deps ?? []), new Map([[opts.file ?? 'packages/nouveau/src/parcours.ts', src]]), opts.manifests ?? []);
const codes = (r: ReturnType<typeof run>): ViolationCode[] => r.violations.map((v) => v.code).sort();

const CALIPER_TEST = 'packages/caliper-inventory/test/caliper.test.ts';
const histException: GuardException = {
  file: CALIPER_TEST, module: 'dendro', access: 'NAMED_IMPORT', symbols: ['computeInventoryUnit'], constraint: 'CALL_WITHOUT_VOLUME_ARGUMENT', category: 'TEST_HISTORIQUE', justification: 'CAL-42 test',
};

describe('5D-D2c lot B — garde dendro', () => {
  it('DG-01 le dépôt réel respecte la garde (exceptions historiques exactes)', () => {
    const r = spawnSync(process.execPath, [cli, repoRoot], { encoding: 'utf8' });
    assert.equal(r.status, 0, r.stdout + r.stderr);
    assert.match(r.stdout, /Aucune violation/);
  });

  it('DG-02 nouvel import nommé de computeVolume : refusé avec message explicite', () => {
    const r = run("import { computeVolume } from '@foret/dendro';\nexport const v = computeVolume([], [], undefined);\n");
    assert.ok(codes(r).includes('FORBIDDEN_IMPORT'));
    const v = r.violations.find((x) => x.code === 'FORBIDDEN_IMPORT')!;
    assert.equal(v.line, 1);
    assert.match(v.message, /computeVolume/);
    assert.match(v.message, /@foret\/cubage/);
  });

  it('DG-03 import de selectTariff depuis @foret/volume-tariff : refusé', () => {
    assert.ok(codes(run("import { selectTariff } from '@foret/volume-tariff';\nselectTariff([], { speciesCode: 'x', regionCode: null });\n")).includes('FORBIDDEN_IMPORT'));
  });

  it('DG-04 alias (computeInventoryUnit as calcul) : refusé', () => {
    const r = run("import { computeInventoryUnit as calcul } from '@foret/dendro';\ncalcul({});\n");
    assert.ok(codes(r).includes('FORBIDDEN_IMPORT'));
    assert.match(r.violations.find((x) => x.code === 'FORBIDDEN_IMPORT')!.message, /alias « calcul »/);
  });

  it("DG-05 import d'espace de noms et accès par propriété : refusés (deux couches)", () => {
    const c = codes(run("import * as d from '@foret/dendro';\nd.computeVolume([], [], undefined);\n"));
    assert.ok(c.includes('OPAQUE_MODULE_ACCESS'));
    assert.ok(c.includes('FORBIDDEN_IDENTIFIER'));
  });

  it('DG-06 import par défaut et import dynamique littéral du module surveillé : refusés', () => {
    assert.ok(codes(run("import d from '@foret/dendro';\n")).includes('OPAQUE_MODULE_ACCESS'));
    assert.ok(codes(run("const m = await import('@foret/volume-tariff');\n")).includes('OPAQUE_MODULE_ACCESS'));
    assert.ok(codes(run('const m = await import(`@foret/dendro`);\n')).includes('OPAQUE_MODULE_ACCESS'));
  });

  it('DG-07 import dynamique ou require à spécificateur calculé : refusés (non vérifiables)', () => {
    assert.ok(codes(run("const n = '@foret/' + 'dendro';\nconst m = await import(n);\n")).includes('UNVERIFIABLE_DYNAMIC_ACCESS'));
    assert.ok(codes(run('const m = await import(`@foret/${"dendro"}`);\n')).includes('UNVERIFIABLE_DYNAMIC_ACCESS'));
    assert.ok(codes(run("const r = createRequire(import.meta.url);\nconst m = r(x);\nconst k = require(name);\n")).includes('UNVERIFIABLE_DYNAMIC_ACCESS'));
  });

  it("DG-08 require littéral et import x = require : refusés", () => {
    assert.ok(codes(run("const d = require('@foret/dendro');\n")).includes('OPAQUE_MODULE_ACCESS'));
    assert.ok(codes(run("import d = require('@foret/volume-tariff');\n")).includes('OPAQUE_MODULE_ACCESS'));
  });

  it('DG-09 réexportations (nommée, globale, espace de noms) : refusées', () => {
    assert.ok(codes(run("export { computeVolume } from '@foret/dendro';\n")).includes('FORBIDDEN_REEXPORT'));
    assert.ok(codes(run("export * from '@foret/volume-tariff';\n")).includes('OPAQUE_MODULE_ACCESS'));
    assert.ok(codes(run("export * as legacy from '@foret/dendro';\n")).includes('OPAQUE_MODULE_ACCESS'));
  });

  it('DG-10 chemin relatif ou absolu vers les sources de dendro / volume-tariff : refusé', () => {
    assert.ok(codes(run("import { computeVolume } from '../../dendro/src/volume.ts';\n", { file: 'packages/nouveau/src/a.ts' })).includes('FORBIDDEN_IMPORT'));
    assert.ok(codes(run("import { selectTariff } from '../packages/volume-tariff/src/tariff.ts';\n", { file: 'tooling/nouvel-outil.ts' })).includes('FORBIDDEN_IMPORT'));
    assert.ok(codes(run("import * as t from '/src/packages/volume-tariff/src/index.ts';\n", { file: 'tooling/x.ts' })).includes('OPAQUE_MODULE_ACCESS'));
  });

  it('DG-11 identifiant interdit sans import (objet transmis, accès indirect) : refusé', () => {
    const r = run('export function f(engine: any) { return engine.selectTariff([], {}); }\n');
    assert.deepEqual(codes(r), ['FORBIDDEN_IDENTIFIER']);
  });

  it('DG-12 noms cités dans des commentaires, chaînes, gabarits fixes et expressions régulières : non signalés', () => {
    const src = [
      '// computeVolume est interdit',
      '/* selectTariff, computeInventoryUnit */',
      "const s = 'selectTariff';",
      'const t = `computeVolume`;',
      'const re = /selectTariff/;',
      "const found = [/Schaeffer/i, /selectTariff/].filter((x) => x.test('a'));",
      'const ratio = a / b / c;',
    ].join('\n');
    assert.deepEqual(run(src).violations, []);
  });

  it('DG-13 expression dans un gabarit : analysée comme du code', () => {
    assert.ok(codes(run('const t = `${selectTariff([], {})}`;\n')).includes('FORBIDDEN_IDENTIFIER'));
  });

  it("DG-14 imports de type seulement (VolumeTariffVersion…) : autorisés", () => {
    assert.deepEqual(run("import type { VolumeTariffVersion } from '@foret/volume-tariff';\nimport { type InventoryUnitInput, basalAreaM2 } from '@foret/dendro';\nexport type X = VolumeTariffVersion | InventoryUnitInput;\nbasalAreaM2(10);\n").violations, []);
  });

  it('DG-15 symboles non interdits de dendro (basalAreaM2) : autorisés', () => {
    assert.deepEqual(run("import { basalAreaM2 } from '@foret/dendro';\nexport const g = basalAreaM2(30);\n").violations, []);
  });

  it('DG-16 exception historique CAL-42 : appel sans volume accepté', () => {
    const src = "import { computeInventoryUnit } from '@foret/dendro';\nconst d = computeInventoryUnit({\n  inventoryUnitId: 'X', protocol: P, speciesCatalog: S,\n  plots: [{ id: 'A', trees: [] }],\n});\n";
    assert.deepEqual(run(src, { file: CALIPER_TEST, exceptions: [histException] }).violations, []);
  });

  it("DG-17 exception historique CAL-42 : argument volume, décomposition ou usage indirect refusés", () => {
    const withVolume = "import { computeInventoryUnit } from '@foret/dendro';\ncomputeInventoryUnit({ inventoryUnitId: 'X', volume: { tariffs: [], regionCode: null } });\n";
    const shorthand = "import { computeInventoryUnit } from '@foret/dendro';\nconst volume = v;\ncomputeInventoryUnit({ inventoryUnitId: 'X', volume });\n";
    const spread = "import { computeInventoryUnit } from '@foret/dendro';\ncomputeInventoryUnit({ inventoryUnitId: 'X', ...extra });\n";
    const indirect = "import { computeInventoryUnit } from '@foret/dendro';\nconst f = computeInventoryUnit;\nf(input);\n";
    const computed = "import { computeInventoryUnit } from '@foret/dendro';\ncomputeInventoryUnit({ inventoryUnitId: 'X', [k]: v });\n";
    const quoted = "import { computeInventoryUnit } from '@foret/dendro';\ncomputeInventoryUnit({ 'volume': v });\n";
    const variable = "import { computeInventoryUnit } from '@foret/dendro';\ncomputeInventoryUnit(input);\n";
    for (const src of [withVolume, shorthand, spread, indirect, computed, quoted, variable]) {
      assert.ok(codes(run(src, { file: CALIPER_TEST, exceptions: [histException] })).includes('CONSTRAINT_VIOLATED'), src);
    }
  });

  it("DG-18 l'exception d'un fichier ne couvre ni un autre fichier ni un autre symbole", () => {
    const other = run("import { computeInventoryUnit } from '@foret/dendro';\ncomputeInventoryUnit({ a: 1 });\n", { file: 'packages/caliper-inventory/test/autre.test.ts', exceptions: [histException] });
    assert.ok(codes(other).includes('FORBIDDEN_IMPORT'));
    const sym = run("import { computeInventoryUnit, computeVolume } from '@foret/dendro';\ncomputeInventoryUnit({ a: 1 });\n", { file: CALIPER_TEST, exceptions: [histException] });
    assert.ok(codes(sym).includes('FORBIDDEN_IMPORT'));
  });

  it('DG-19 exception périmée (usage disparu) : refusée', () => {
    assert.deepEqual(codes(run('export const x = 1;\n', { file: CALIPER_TEST, exceptions: [histException] })), ['STALE_EXCEPTION']);
  });

  it('DG-20 nouvelle dépendance déclarée vers @foret/dendro ou @foret/volume-tariff : refusée ; exception de dépendance périmée refusée', () => {
    const r = run('export {};\n', { manifests: [{ file: 'packages/nouveau/package.json', name: '@foret/nouveau', dependencies: ['@foret/cubage', '@foret/volume-tariff'] }] });
    assert.deepEqual(codes(r), ['FORBIDDEN_DEPENDENCY']);
    const stale = run('export {};\n', { deps: [{ dependent: '@foret/x', dependency: '@foret/dendro', justification: 'test' }] });
    assert.deepEqual(codes(stale), ['STALE_DEPENDENCY_EXCEPTION']);
  });

  it("DG-21 fichier illisible par l'analyseur : refusé (la garde n'ignore pas un fichier)", () => {
    assert.deepEqual(codes(run("const s = 'non terminée;\n")), ['LEXER_ERROR']);
  });

  it('DG-22 clé d’objet « import » et import.meta : pas de faux accès', () => {
    assert.deepEqual(run("const o = { import: 1, from: 'x' };\nconst u = import.meta.url;\nexport default o;\n").violations, []);
  });

  it('DG-23 analyseur : gabarits imbriqués, échappements, lignes', () => {
    const t = tokenize('const a = `x${ `y${z}` }w`;\nconst b = "a\\"b";\nselectTariff');
    const last = t[t.length - 1]!;
    assert.equal(last.value, 'selectTariff');
    assert.equal(last.line, 3);
    assert.ok(t.some((k) => k.kind === 'ident' && k.value === 'z'));
  });

  it('DG-24 politique réelle : exceptions nominatives (aucun motif de chemin), justifiées, tests limités aux fichiers listés', () => {
    for (const e of DENDRO_GUARD_POLICY.exceptions) {
      assert.ok(!/[*?]/.test(e.file), e.file);
      assert.ok(e.justification.trim().length > 20, e.file);
    }
    const tests = DENDRO_GUARD_POLICY.exceptions.filter((e) => e.category === 'TEST_HISTORIQUE').map((e) => e.file).sort();
    assert.deepEqual(tests, [
      'packages/caliper-inventory/test/caliper.test.ts',
      'packages/dendro/test/helpers.ts',
      'packages/dendro/test/methods.test.ts',
      'packages/dendro/test/validation.test.ts',
      'packages/volume-tariff/test/tariff.test.ts',
    ]);
    const cal = DENDRO_GUARD_POLICY.exceptions.find((e) => e.file === CALIPER_TEST)!;
    assert.equal(cal.constraint, 'CALL_WITHOUT_VOLUME_ARGUMENT');
    assert.deepEqual(cal.symbols, ['computeInventoryUnit']);
  });

  it('DG-25 lanceur : un nouveau parcours appelant computeVolume fait échouer la commande (code 1, message explicite)', () => {
    const dir = mkdtempSync(join(tmpdir(), 'dendro-guard-'));
    try {
      mkdirSync(join(dir, 'packages/nouveau/src'), { recursive: true });
      writeFileSync(join(dir, 'packages/nouveau/package.json'), JSON.stringify({ name: '@foret/nouveau', dependencies: { '@foret/cubage': 'workspace:*' } }));
      writeFileSync(join(dir, 'packages/nouveau/src/parcours.ts'), "import { computeVolume } from '@foret/dendro';\nexport const v = computeVolume([], [], undefined);\n");
      const r = spawnSync(process.execPath, [cli, dir], { encoding: 'utf8' });
      assert.equal(r.status, 1);
      assert.match(r.stdout, /\[FORBIDDEN_IMPORT\] packages\/nouveau\/src\/parcours\.ts:1/);
    } finally {
      rmSync(dir, { recursive: true, force: true });
    }
  });

  it('DG-26 le nouveau module @foret/cubage reste disponible et autorisé', () => {
    assert.equal(cubage.CUBAGE_ENGINE.name, '@foret/cubage');
    assert.equal(typeof cubage.compareCubage, 'function');
    assert.deepEqual(run("import { compareCubage, CUBAGE_ENGINE } from '@foret/cubage';\nexport const n = CUBAGE_ENGINE.name;\n").violations, []);
  });
});
