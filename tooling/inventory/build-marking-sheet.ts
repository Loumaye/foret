/**
 * Outil 5D-D2c lot M1 (impur : fichiers seulement, aucune base) : fiche de martelage par le module pur @foret/cubage
 * `buildMarkingSheet`, avec l'échelle de qualité DÉCLARÉE par le gestionnaire (décision de François du 2026-12-08).
 *
 * Entrées (fichiers CSV d'Excel en français, « ; », virgule décimale) :
 * - arbres martelés, en-tête `arbre;essence;d;h;qualite` (diamètre en cm ; hauteur en m, vide si non mesurée ; qualité : un
 *   code de l'échelle, ou vide) ;
 * - échelle de qualité, en-tête `code;libelle`, une ligne par note, DANS L'ORDRE du gestionnaire.
 * Sorties dans --out : `lisez-moi.txt`, `martelage.csv` (essence × classe × qualité), `martelage-arbres.csv`.
 *
 * Volumes : cet outil ne cube pas (aucune méthode qualifiée n'est disponible sans la base) ; les volumes sont restitués
 * NON ÉVALUABLES, jamais 0. Le cubage des arbres martelés par la méthode choisie est l'étape suivante (lot M2).
 *
 * Usage : node tooling/inventory/build-marking-sheet.ts --csv <arbres.csv> --echelle <echelle.csv> --echelle-nom <nom>
 *   --d-classes 17.5-32.5,32.5-47.5 --bounds LOWER_INCLUDED_UPPER_EXCLUDED|LOWER_EXCLUDED_UPPER_INCLUDED --out <dossier>
 */
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { buildMarkingSheet, type ClassBound, type MarkedTree } from '@foret/cubage';

const args = new Map<string, string>();
for (let i = 2; i < process.argv.length; i++) args.set(process.argv[i]!.replace(/^--/, ''), process.argv[++i] ?? '');
const stop = (o: unknown): never => { console.log(JSON.stringify(o)); process.exit(2); };
const need = (k: string): string => args.get(k) || stop({ status: 'REFUSED', reason: `ARGUMENT_MISSING:${k}` });
const fr = (s: string | undefined): number | null => {
  const t = (s ?? '').trim().replace(/[   ]/g, '').replace(',', '.');
  return /^-?\d+(\.\d+)?$/.test(t) ? Number(t) : null;
};
const classes = (s: string): ClassBound[] => s.split(',').map((p) => {
  const m = /^(\d+(?:\.\d+)?)-(\d+(?:\.\d+)?)$/.exec(p.trim());
  return m === null ? stop({ status: 'REFUSED', reason: `CLASS_ARGUMENT_INVALID:${p}` }) : { min: Number(m[1]), max: Number(m[2]) };
});
const read = (k: string, header: string, cols: number): string[][] => {
  const lines = readFileSync(need(k), 'utf8').replace(/^﻿/, '').split(/\r?\n/).filter((l) => l.trim().length > 0);
  if ((lines[0] ?? '').toLowerCase().replace(/\s/g, '').replace(/é/g, 'e') !== header) stop({ status: 'REFUSED', reason: `CSV_HEADER_INVALID:${k}:${lines[0] ?? ''}` });
  return lines.slice(1).map((l, i) => {
    const c = l.split(';');
    if (c.length !== cols) stop({ status: 'REFUSED', reason: `CSV_COLUMN_COUNT:${k}:${i + 2}` });
    return c;
  });
};

const grades = read('echelle', 'code;libelle', 2).map((c) => ({ code: c[0]!.trim(), label: c[1]!.trim() }));
const trees: MarkedTree[] = read('csv', 'arbre;essence;d;h;qualite', 5).map((c, i) => ({
  ref: c[0]!.trim() || `ligne ${i + 2}`, species: c[1]!.trim() || null, dCm: fr(c[2]),
  hM: c[3]!.trim() === '' ? null : (fr(c[3]) ?? Number.NaN), quality: c[4]!.trim() || null,
}));
const r = buildMarkingSheet({ trees, scale: { name: need('echelle-nom'), grades }, dClasses: classes(need('d-classes')), bounds: need('bounds') as never, volumeMethodText: null });
if (!r.ok) {
  console.log(JSON.stringify({ status: 'REFUSED', issues: r.issues }));
  process.exit(2);
} else {
  const out = need('out');
  mkdirSync(out, { recursive: true });
  for (const [name, content] of Object.entries(r.files)) writeFileSync(join(out, name), content);
  console.log(JSON.stringify({ status: 'BUILT', trees: trees.length, retained: r.retained.length, excluded: r.excluded.length, files: Object.keys(r.files) }));
}
