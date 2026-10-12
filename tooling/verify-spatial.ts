/**
 * Vérifie que les 21 tests spatiaux (S01–S08, G01–G13) ont réellement été exécutés et sont PASS.
 * Vérifie aussi la non-régression search_path / PostGIS (SR01–SR18) et l'absence de tout FAIL en base.
 * Lit docs/phase-a/results/db-checks.jsonl produit par pnpm test:db.
 * Code de sortie 0 seulement si 21/21, SR 18/18, SG 7/7, UV-S 26/26 (5D-D1b), C1-S 15/15 (5D-C1) et 0 FAIL au total.
 */
import { existsSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const file = join(import.meta.dirname, '..', 'docs/phase-a/results/db-checks.jsonl');
const expected = [...Array.from({ length: 8 }, (_, i) => `S0${i + 1}`), ...Array.from({ length: 13 }, (_, i) => `G${String(i + 1).padStart(2, '0')}`)];
const records = existsSync(file)
  ? readFileSync(file, 'utf8').split('\n').filter((l) => l.trim().length > 0).map((l) => JSON.parse(l) as { id: string; title: string; verdict: string; expected: string; obtained: string })
  : [];
const show = (ids: string[], label: string): number => {
  let ok = 0;
  for (const id of ids) {
    const r = records.find((x) => x.id === id);
    const status = r === undefined ? 'NON EXÉCUTÉ' : r.verdict;
    if (status === 'PASS') ok += 1;
    console.log(`${id.padEnd(5)} ${status.padEnd(12)} ${r?.title ?? ''}${r !== undefined && r.verdict !== 'PASS' ? ` — attendu ${r.expected}, obtenu ${r.obtained}` : ''}`);
  }
  console.log(`\n${label} : ${ok}/${ids.length} PASS\n`);
  return ok;
};
const regression = Array.from({ length: 18 }, (_, i) => `SR${String(i + 1).padStart(2, '0')}`);
const okSpatial = show(expected, 'Tests spatiaux');
const okRegression = show(regression, 'Non-régression search_path PostGIS');
const step4 = Array.from({ length: 7 }, (_, i) => `SG0${i + 1}`);
const okStep4 = show(step4, 'Tests spatiaux étape 4 (positions de placettes)');
const step5dD1 = ['UV-S01a', 'UV-S01b', 'UV-S01c', 'UV-S02a', 'UV-S02b', 'UV-S02c', 'UV-S03', 'UV-S04a', 'UV-S04b', 'UV-S04c', 'UV-S04d', 'UV-S04e',
  'UV-S04f', 'UV-S04g', 'UV-S04h', 'UV-S04i', 'UV-S05a', 'UV-S05b', 'UV-S05c', 'UV-S05d', 'UV-S05e', 'UV-S05f', 'UV-S06a', 'UV-S06b', 'UV-S07', 'UV-S08'];
const okStep5dD1 = show(step5dD1, 'Tests spatiaux 5D-D1b (versions d\'UG, révisions de visite)');
const step5dC1 = Array.from({ length: 15 }, (_, i) => `C1-S${String(i + 1).padStart(2, '0')}`);
const okStep5dC1 = show(step5dC1, 'Tests spatiaux 5D-C1 (position des observations de sol)');
const failed = records.filter((r) => r.verdict !== 'PASS');
console.log(`Contrôles base enregistrés : ${records.length} — FAIL ${failed.length}${failed.length > 0 ? ` (${failed.map((r) => r.id).join(', ')})` : ''}`);
process.exit(okSpatial === expected.length && okRegression === regression.length && okStep4 === step4.length && okStep5dD1 === step5dD1.length && okStep5dC1 === step5dC1.length && failed.length === 0 && records.length > 0 ? 0 : 1);
