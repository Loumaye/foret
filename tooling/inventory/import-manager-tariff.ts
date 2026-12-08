/**
 * Outil 5D-D2c lot H (impur) : saisie EXPLICITE d'un barème personnel du gestionnaire depuis un fichier CSV (Excel en français :
 * « ; » et virgule décimale), enregistré en BROUILLON (DRAFT) dans le catalogue de son organisation, avec sa déclaration d'origine.
 *   1. lecture et contrôle du fichier par le module pur @foret/cubage (parseTariffCsv, buildManagerTariff) : refus motivé, rien
 *      n'est complété ni interpolé ;
 *   2. écriture dans UNE transaction, par le chemin applicatif (foret_app, contexte de l'utilisateur, RLS) : version de méthode
 *      DRAFT puis origine (ref.volume_method_origin) ; aucune activation, aucune qualification (actes humains distincts) ;
 *   3. `--dry-run` : contrôle seulement, rien n'est écrit.
 * L'assistant ne saisit jamais un barème protégé : cet outil est utilisé par le gestionnaire avec SES valeurs.
 *
 * Usage : node tooling/inventory/import-manager-tariff.ts --db <base> --org <uuid> --subject <sujet> [--issuer <iss>] --csv <fichier>
 *   --code <code> --version <n> --name <nom> --origin OWN_MEASUREMENTS|THIRD_PARTY_PROTECTED|PUBLIC_SOURCE --source <référence>
 *   --author <auteur> --species <code[,code]> --bounds LOWER_INCLUDED_UPPER_EXCLUDED|LOWER_EXCLUDED_UPPER_INCLUDED
 *   --volume-kind <nature> --volume-label <libellé> --bark OVER_BARK|UNDER_BARK|UNSPECIFIED (--top-cut-cm <n> | --top-cut-none)
 *   [--height total | --height cut:<critère écrit>] [--checks <fichier CSV d;h;volume;source>] [--dry-run]
 */
import { randomUUID } from 'node:crypto';
import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { buildManagerTariff, methodContentHash, parseTariffCsv, toVolumeMethodRow, type ManagerTariffMeta } from '@foret/cubage';
import type { MethodTest } from '@foret/cubage';

const args = new Map<string, string>();
for (let i = 2; i < process.argv.length; i++) {
  const a = process.argv[i]!;
  if (a === '--dry-run' || a === '--top-cut-none') args.set(a.replace(/^--/, ''), 'true');
  else args.set(a.replace(/^--/, ''), process.argv[++i] ?? '');
}
const need = (k: string): string => {
  const v = args.get(k);
  if (v === undefined || v === '') { console.log(JSON.stringify({ status: 'REFUSED', reason: `ARGUMENT_MISSING:${k}` })); process.exit(2); }
  return v;
};
const refuse = (issues: readonly string[]) => { console.log(JSON.stringify({ status: 'REFUSED', issues })); process.exit(2); };
const db = need('db'), org = need('org'), subject = need('subject');
const issuer = args.get('issuer') ?? 'urn:foret:local-dev';
const fr = (s: string) => Number(s.trim().replace(',', '.'));
const checks: MethodTest[] = [];
if (args.get('checks')) {
  const lines = readFileSync(args.get('checks')!, 'utf8').replace(/^﻿/, '').split(/\r?\n/).map((l) => l.trim()).filter((l) => l.length > 0).slice(1);
  for (const l of lines) {
    const [d, h, v, src] = l.split(';');
    const inputs: Record<string, number> = { d: fr(d ?? '') };
    if ((h ?? '').trim() !== '') inputs['h'] = fr(h!);
    checks.push({ inputs, expected: fr(v ?? ''), tolerance: 0, source: (src ?? '').trim() });
  }
}
const heightArg = args.get('height');
const height: ManagerTariffMeta['height'] = heightArg === undefined ? undefined : heightArg === 'total' ? { quantity: 'TOTAL_HEIGHT' }
  : heightArg.startsWith('cut:') ? { quantity: 'CUT_HEIGHT', cut: { kind: 'DESCRIBED', description: heightArg.slice(4) } } : undefined;
if (heightArg !== undefined && height === undefined) refuse([`HEIGHT_ARGUMENT_INVALID:${heightArg}`]);
const topCut = args.get('top-cut-none') === 'true' ? { kind: 'NONE_DECLARED' as const } : { kind: 'DIAMETER' as const, valueCm: fr(need('top-cut-cm')) };
const meta: ManagerTariffMeta = {
  id: randomUUID(), code: need('code'), version: Number(need('version')), name: need('name'), origin: need('origin') as ManagerTariffMeta['origin'],
  sourceDocument: need('source'), author: need('author'), speciesScope: need('species').split(',').map((s) => s.trim()).filter((s) => s.length > 0),
  bounds: need('bounds') as ManagerTariffMeta['bounds'], ...(height === undefined ? {} : { height }),
  volumeDefinition: { kind: need('volume-kind') as never, sourceLabel: need('volume-label'), bark: need('bark') as never, topCut, unit: 'm3' }, checks,
};
const built = buildManagerTariff(parseTariffCsv(readFileSync(need('csv'), 'utf8')), meta);
if (!built.ok) refuse(built.issues);
const method = built.ok ? built.method : null!;
const summary = { methodVersionId: method.id, code: method.methodCode, version: method.version, family: method.family, lifecycle: method.lifecycle, rights: method.rights.status,
  diffusion: method.rights.diffusion, scientific: method.scientific.status, contentHash: methodContentHash(method), checks: method.tests.length };
if (args.get('dry-run') === 'true') { console.log(JSON.stringify({ status: 'CHECKED_NOT_WRITTEN', ...summary })); process.exit(0); }

const row = toVolumeMethodRow(method, org);
const sql = `\\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \\g /dev/null
INSERT INTO ref.volume_method_version (${Object.keys(row).join(', ')}) SELECT ${Object.keys(row).join(', ')} FROM jsonb_populate_record(NULL::ref.volume_method_version, :'row'::jsonb);
INSERT INTO ref.volume_method_origin (method_version_id, organization_id, tariff_origin, tariff_source_reference) VALUES (:'mid', :'org', :'origin', :'source');
COMMIT;
`;
const r = spawnSync('psql', ['-X', '-q', '-d', db, '-v', `issuer=${issuer}`, '-v', `subject=${subject}`, '-v', `org=${org}`, '-v', `row=${JSON.stringify(row)}`,
  '-v', `mid=${method.id}`, '-v', `origin=${meta.origin}`, '-v', `source=${meta.sourceDocument}`], { input: sql, encoding: 'utf8' });
if (r.status !== 0) { console.log(JSON.stringify({ status: 'REFUSED', reason: 'DATABASE_REFUSED', detail: r.stderr.trim().split('\n').pop() })); process.exit(2); }
console.log(JSON.stringify({ status: 'WRITTEN_DRAFT', ...summary }));
