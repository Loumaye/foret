/**
 * Outil 5D-D2c lot M3 (fichiers seulement, aucune base) : écrit le fichier d'échelle d'un MODÈLE facultatif (codes de classe et
 * référence de la norme, jamais ses critères), à ouvrir dans Excel, compléter (BC, E…) puis déclarer avec declare-quality-scale.ts.
 *
 * Usage : node tooling/inventory/quality-scale-template.ts --list
 *         node tooling/inventory/quality-scale-template.ts --template NF_EN_1316_1|NF_EN_1927 --out <echelle.csv>
 */
import { writeFileSync } from 'node:fs';
import { findScaleTemplate, QUALITY_SCALE_TEMPLATES, templateScaleCsv } from '@foret/cubage';

const args = new Map<string, string>();
for (let i = 2; i < process.argv.length; i++) {
  const a = process.argv[i]!;
  if (a === '--list') args.set('list', 'true'); else args.set(a.replace(/^--/, ''), process.argv[++i] ?? '');
}
if (args.get('list') === 'true') {
  for (const t of QUALITY_SCALE_TEMPLATES) console.log(JSON.stringify({ id: t.id, name: t.name, reference: t.reference, scope: t.scope, codes: t.grades.map((g) => g.code), caveat: t.caveat }));
  process.exit(0);
}
const id = args.get('template') ?? '';
const out = args.get('out') ?? '';
const t = findScaleTemplate(id);
if (t === null) { console.log(JSON.stringify({ status: 'REFUSED', reason: `TEMPLATE_UNKNOWN:${id}`, known: QUALITY_SCALE_TEMPLATES.map((x) => x.id) })); process.exit(2); }
if (out === '') { console.log(JSON.stringify({ status: 'REFUSED', reason: 'ARGUMENT_MISSING:out' })); process.exit(2); }
writeFileSync(out, templateScaleCsv(t));
console.log(JSON.stringify({ status: 'WRITTEN', template: t.id, name: t.name, reference: t.reference, out, caveat: t.caveat }));
