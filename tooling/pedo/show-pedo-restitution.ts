/**
 * Consultation 5D-C2d (LECTURE SEULE) : restitution métier des observations de sol et des résultats pédologiques
 * d'une propriété.
 *   1. lecture par le chemin applicatif (export-restitution.sql : foret_app, contexte de l'utilisateur, RLS,
 *      habilitation par propriété), transaction terminée par ROLLBACK ;
 *   2. mise en forme par le module pur @foret/pedo-restitution (aucun calcul, aucune interprétation).
 * Aucune écriture en base, aucun lancement de calcul, aucune adoption de méthode.
 *
 * Usage : node tooling/pedo/show-pedo-restitution.ts --db <base> --org <uuid> --subject <sujet> [--issuer <iss>]
 *           --property <uuid> [--format text|json] [--out <dossier>]
 * Codes : 0 restitution produite ; 2 propriété absente ou non autorisée (message unique) ; 1 erreur.
 */
import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { buildRestitution, renderRestitutionText, type RestitutionExport } from '@foret/pedo-restitution';

const args = new Map<string, string>();
for (let i = 2; i < process.argv.length; i++) args.set(process.argv[i]!.replace(/^--/, ''), process.argv[++i] ?? '');
const need = (k: string): string => {
  const v = args.get(k);
  if (v === undefined || v === '') throw new Error(`Argument --${k} manquant`);
  return v;
};
const db = need('db'), org = need('org'), subject = need('subject'), property = need('property');
const issuer = args.get('issuer') ?? 'urn:foret:local-dev';
const format = args.get('format') ?? 'text';
if (format !== 'text' && format !== 'json') throw new Error('--format attend text ou json');
const out = args.get('out');
const root = join(import.meta.dirname, '..', '..');

const r = spawnSync('psql', ['-X', '-q', '-v', 'ON_ERROR_STOP=1', '-d', db, '-v', `issuer=${issuer}`, '-v', `subject=${subject}`, '-v', `org=${org}`,
  '-v', `property=${property}`, '-f', join(root, 'tooling/pedo/export-restitution.sql')], { encoding: 'utf8', maxBuffer: 1 << 28 });
if (r.status !== 0) {
  console.error(`Lecture refusée ou en erreur : ${r.stderr.trim()}`);
  process.exit(1);
}
const line = r.stdout.split('\n').filter((l) => l.startsWith('{')).pop();
if (line === undefined) throw new Error('Export vide');
const outcome = buildRestitution(JSON.parse(line) as RestitutionExport);
if (outcome.status !== 'OK') {
  console.log(JSON.stringify({ status: outcome.status, message: outcome.message }));
  process.exit(2);
}
const json = JSON.stringify(outcome.restitution, null, 1);
const text = renderRestitutionText(outcome.restitution);
if (out !== undefined && out !== '') {
  mkdirSync(out, { recursive: true });
  writeFileSync(join(out, 'restitution.json'), json + '\n');
  writeFileSync(join(out, 'restitution.txt'), text + '\n');
}
console.log(format === 'json' ? json : text);
