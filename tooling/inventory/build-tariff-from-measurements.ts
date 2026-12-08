/**
 * Outil 5D-D2c lot H2 (impur : fichiers seulement, aucune base) : construit un barème à partir des arbres mesurés par le
 * gestionnaire (moyenne des volumes mesurés par classe, décision de François du 2026-12-08), par le module pur
 * @foret/cubage `buildTariffFromMeasurements`.
 * Entrée : fichier CSV d'Excel en français, en-tête `arbre;d;h;volume` (diamètre en cm, hauteur en m, facultative pour un
 * barème à une entrée, volume mesuré en m³).
 * Sorties dans --out : `rapport-classes.csv` (effectif, moyenne, minimum, maximum par classe ; arbres écartés et motifs) et, si
 * chaque classe a au moins un arbre, `bareme.csv` au format de l'import du lot H (import-manager-tariff.ts, en BROUILLON).
 *
 * Usage : node tooling/inventory/build-tariff-from-measurements.ts --csv <mesures.csv> --out <dossier>
 *   --d-classes 17.5-22.5,22.5-27.5 [--h-classes 5-10,10-15] --bounds LOWER_INCLUDED_UPPER_EXCLUDED|LOWER_EXCLUDED_UPPER_INCLUDED
 */
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { buildTariffFromMeasurements, type ClassBound, type MeasuredTree } from '@foret/cubage';

const args = new Map<string, string>();
for (let i = 2; i < process.argv.length; i++) args.set(process.argv[i]!.replace(/^--/, ''), process.argv[++i] ?? '');
const stop = (o: unknown): never => { console.log(JSON.stringify(o)); process.exit(2); };
const need = (k: string): string => args.get(k) || stop({ status: 'REFUSED', reason: `ARGUMENT_MISSING:${k}` });
const fr = (s: string | undefined): number | null => {
  const t = (s ?? '').trim().replace(/[   ]/g, '').replace(',', '.');
  return /^-?\d+(\.\d+)?$/.test(t) ? Number(t) : null;
};
const classes = (s: string, k: string): ClassBound[] => s.split(',').map((p) => {
  const m = /^(\d+(?:\.\d+)?)-(\d+(?:\.\d+)?)$/.exec(p.trim());
  return m === null ? stop({ status: 'REFUSED', reason: `CLASS_ARGUMENT_INVALID:${k}:${p}` }) : { min: Number(m[1]), max: Number(m[2]) };
});

const lines = readFileSync(need('csv'), 'utf8').replace(/^﻿/, '').split(/\r?\n/).map((l) => l.trim()).filter((l) => l.length > 0);
if ((lines[0] ?? '').toLowerCase().replace(/\s/g, '') !== 'arbre;d;h;volume') stop({ status: 'REFUSED', reason: `CSV_HEADER_INVALID:${lines[0] ?? ''}` });
const trees: MeasuredTree[] = lines.slice(1).map((l, i) => {
  const c = l.split(';');
  if (c.length !== 4) stop({ status: 'REFUSED', reason: `CSV_COLUMN_COUNT:${i + 2}` });
  return { ref: (c[0] ?? '').trim() || `ligne ${i + 2}`, dCm: fr(c[1]), hM: (c[2] ?? '').trim() === '' ? null : fr(c[2]), volumeM3: fr(c[3]) };
});
const hArg = args.get('h-classes');
const r = buildTariffFromMeasurements({
  trees, dClasses: classes(need('d-classes'), 'd'), ...(hArg ? { hClasses: classes(hArg, 'h') } : {}), bounds: need('bounds') as never,
});
const out = need('out');
mkdirSync(out, { recursive: true });
writeFileSync(join(out, 'rapport-classes.csv'), r.reportCsv);
if (r.ok) writeFileSync(join(out, 'bareme.csv'), r.csv);
console.log(JSON.stringify({ status: r.ok ? 'BUILT' : 'REFUSED', ...(r.ok ? {} : { issues: r.issues }), classes: r.cells.length, trees: r.cells.reduce((s, c) => s + c.count, 0), excluded: r.excluded.length }));
process.exit(r.ok ? 0 : 2);
