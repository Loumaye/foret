/**
 * Table pente → rayon de placette à tendre le long du sol (R / √cos θ), pour le terrain (demande de l'utilisateur, 2026-12-10).
 * Écrit un CSV pour Excel français (séparateur « ; », virgule décimale) ; aucune base, aucun écran.
 *
 * Usage : node tooling/inventory/slope-radius-table.ts [--radius 17.84 | --area-ha 0.1] [--from 0] [--to 100] [--step 5] [--out table.csv]
 *   Sans --out : la table est affichée. Rayon par défaut : celui des fiches Combes (17,84 m).
 */
import { writeFileSync } from 'node:fs';
import { radiusForAreaM, slopeRadiusTable } from '@foret/inventory-engine';

const args = new Map<string, string>();
for (let i = 2; i < process.argv.length; i++) args.set(process.argv[i]!.replace(/^--/, ''), process.argv[++i] ?? '');
const num = (k: string, d: number): number => {
  if (!args.has(k)) return d;
  const v = Number(String(args.get(k)).replace(',', '.'));
  if (!Number.isFinite(v)) { console.error(`Valeur invalide pour --${k} : ${args.get(k)}`); process.exit(2); }
  return v;
};
if (args.has('radius') && args.has('area-ha')) { console.error('Donner --radius ou --area-ha, pas les deux'); process.exit(2); }
const radius = args.has('area-ha') ? radiusForAreaM(num('area-ha', 0)) : num('radius', 17.84);
const fr = (x: number, d: number) => x.toFixed(d).replace('.', ',');
const rows = slopeRadiusTable(radius, num('from', 0), num('to', 100), num('step', 5));
const csv = ['pente_pct;rayon_a_tendre_m;allongement_cm', ...rows.map((r) => `${fr(r.slopePct, 0)};${fr(r.radiusM, 2)};${fr((r.radiusM - radius) * 100, 0)}`)].join('\n') + '\n';
if (args.has('out')) { writeFileSync(args.get('out')!, '﻿' + csv); console.log(`Table écrite : ${args.get('out')} (${rows.length} pentes, rayon à plat ${fr(radius, 2)} m)`); }
else process.stdout.write(csv);
