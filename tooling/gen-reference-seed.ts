/**
 * Génère packages/db/migrations/0004b_reference_seed.sql depuis les catalogues TypeScript
 * (source unique : @foret/units) et packages/db/reference/species.json.
 * Le test DB D-REF vérifie ensuite que la base et le catalogue TS sont identiques.
 * Les unités portant `seededBy` sont insérées par une migration ultérieure (0004b reste gelé) et exclues ici.
 */
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { METRICS, UNITS } from '@foret/units';

const root = join(import.meta.dirname, '..');
const q = (s: string) => `'${s.replace(/'/g, "''")}'`;
const species = JSON.parse(readFileSync(join(root, 'packages/db/reference/species.json'), 'utf8')) as {
  source_note: string;
  species: { code: string; latin_name: string; french_name: string; species_group: string }[];
};

const lines: string[] = [
  '-- 0004b — Seed des référentiels plateforme. FICHIER GÉNÉRÉ par tooling/gen-reference-seed.ts : ne pas éditer.',
  '-- Unités et métriques : @foret/units (source unique). Essences : packages/db/reference/species.json.',
  '-- Aucune valeur sylvicole : uniquement des définitions (unités, variables, noms d’essences).',
  '',
  'SET ROLE foret_owner;',
  '',
  'INSERT INTO ref.unit (code, kind, factor_to_canonical, is_canonical, label, symbol) VALUES',
  UNITS.filter((u) => u.seededBy === undefined).map((u) => `  (${q(u.code)}, ${q(u.kind)}, ${u.factorToCanonical.toPrecision(17)}, ${u.canonical}, ${q(u.label)}, ${q(u.symbol)})`).join(',\n') + ';',
  '',
  'INSERT INTO ref.metric (code, kind, canonical_unit, label) VALUES',
  METRICS.map((m) => `  (${q(m.code)}, ${q(m.kind)}, ${q(m.canonicalUnit)}, ${q(m.label)})`).join(',\n') + ';',
  '',
  'INSERT INTO ref.species (code, latin_name, french_name, species_group, source_note) VALUES',
  species.species.map((s) => `  (${q(s.code)}, ${q(s.latin_name)}, ${q(s.french_name)}, ${q(s.species_group)}, ${q(species.source_note)})`).join(',\n') + ';',
  '',
  'RESET ROLE;',
  '',
];
writeFileSync(join(root, 'packages/db/migrations/0004b_reference_seed.sql'), lines.join('\n'));
console.log(`Seed écrit : ${UNITS.filter((u) => u.seededBy === undefined).length} unités (hors unités ajoutées par migration ultérieure), ${METRICS.length} métriques, ${species.species.length} essences.`);
