/**
 * Contrôle statique de l'ordre des migrations.
 * Sur une base neuve avec PostGIS, une migration spatiale NNNNs s'exécute juste après NNNN (ordre des fichiers) ;
 * sans PostGIS, elle est différée après toutes les autres. Elle ne doit donc utiliser aucune colonne ni table
 * créée par une migration non spatiale de numéro supérieur. Ce contrôle repère ces références en avant.
 * Limite : analyse textuelle (ADD COLUMN, CREATE TABLE), pas une exécution.
 */
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';

const dir = join(import.meta.dirname, '../packages/db/migrations');
const files = readdirSync(dir).filter((f) => f.endsWith('.sql')).sort();
const num = (f: string): number => Number(f.slice(0, 4));
const strip = (s: string): string => s.replace(/--[^\n]*/g, '');

const introduced: { name: string; file: string; n: number }[] = [];
for (const f of files.filter((x) => !/^\d{4}s_/.test(x))) {
  const sql = strip(readFileSync(join(dir, f), 'utf8'));
  for (const m of sql.matchAll(/ADD COLUMN (?:IF NOT EXISTS )?([a-z_][a-z0-9_]*)/gi)) introduced.push({ name: m[1]!.toLowerCase(), file: f, n: num(f) });
  for (const m of sql.matchAll(/CREATE TABLE (?:IF NOT EXISTS )?[a-z_]+\.([a-z_][a-z0-9_]*)/gi)) introduced.push({ name: m[1]!.toLowerCase(), file: f, n: num(f) });
  // Colonnes définies dans un CREATE TABLE (première ligne de définition de chaque colonne).
  for (const block of sql.matchAll(/CREATE TABLE[^(]*\(([\s\S]*?)\n\);/gi)) {
    for (const m of (block[1] ?? '').matchAll(/^\s+([a-z_][a-z0-9_]*)\s+(?:uuid|text|integer|bigint|numeric|boolean|date|timestamptz|jsonb|char|varchar|citext|double|smallint|geo\.|core\.|text\[\]|uuid\[\])/gim)) {
      introduced.push({ name: m[1]!.toLowerCase(), file: f, n: num(f) });
    }
  }
}
// Noms aussi créés par une migration antérieure ou égale : pas de référence en avant possible.
const earliest = new Map<string, number>();
for (const i of introduced) earliest.set(i.name, Math.min(earliest.get(i.name) ?? Infinity, i.n));

// Mots-clés SQL qui sont aussi des noms de colonnes (SET ROLE, VALUE d'un domaine, LEVEL…) : ignorés.
const SQL_KEYWORDS = new Set(['role', 'value', 'level']);
for (const k of SQL_KEYWORDS) earliest.delete(k);

let problems = 0;
for (const f of files.filter((x) => /^\d{4}s_/.test(x))) {
  const sql = strip(readFileSync(join(dir, f), 'utf8')).toLowerCase();
  for (const [name, n] of earliest) {
    if (n <= num(f)) continue;
    if (new RegExp(`\\b${name}\\b`).test(sql)) {
      const by = introduced.find((i) => i.name === name && i.n === n)!.file;
      console.log(`FAIL ${f} utilise « ${name} », créé plus tard par ${by}`);
      problems++;
    }
  }
}
console.log(problems === 0 ? `Ordre des migrations : OK (${files.length} fichiers)` : `Ordre des migrations : ${problems} référence(s) en avant`);
process.exit(problems === 0 ? 0 : 1);
