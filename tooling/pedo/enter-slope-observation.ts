/**
 * 5D-C2e — saisie et correction contrôlées d'une observation BRUTE de pente (core.site_topography_observation, 0022).
 *   1. lecture du contexte par le chemin applicatif (slope-entry-context.sql : foret_app, RLS, ROLLBACK) ;
 *   2. contrôle et préparation par le module pur @foret/slope-entry (aucune valeur inventée, aucune conversion) ;
 *   3. écriture (sauf --dry-run) : UNE insertion en foret_app, dans une transaction ; la base pose la lignée, l'auteur
 *      (recorded_by), la date d'enregistrement et, pour une correction, la clôture de la version remplacée.
 * Le moteur de calcul n'est JAMAIS déclenché : après une saisie ou une correction, le calcul se relance explicitement
 * (tooling/pedo/run-slope-conversion.ts).
 *
 * Usage :
 *   node tooling/pedo/enter-slope-observation.ts create --db <base> --org <uuid> --subject <sujet> [--issuer <iss>]
 *     --property <uuid> --mu-version <uuid> --source-kind <nature> [--visit-revision <uuid>] [--source-locator <texte>]
 *     [--source-attachment <uuid>] [--soil-observation <uuid>] [--observed-on AAAA-MM-JJ] [--date-as-written <texte>]
 *     [--author-as-written <texte>] [--record-number <texte>] [--location <texte>]
 *     (--slope-value <nombre> --slope-unit slope_pct|deg|gon --slope-method <méthode> | --slope-not-observed)
 *     --confidence HIGH|MEDIUM|LOW [--remarks <texte>] [--dry-run]
 *   node tooling/pedo/enter-slope-observation.ts correct --db … --org … --subject … --property <uuid>
 *     --observation <uuid> --reason <texte> [(--slope-value … --slope-unit … --slope-method … | --slope-not-observed)]
 *     [--confidence …] [--dry-run]
 * Sortie : un objet JSON. Codes : 0 écrit ou simulé ; 2 refus d'accès (message unique) ; 3 saisie invalide ;
 * 1 refus par la base (code SQLSTATE seulement, sans message) ou erreur.
 */
import { spawnSync } from 'node:child_process';
import { join } from 'node:path';
import { INSERTABLE_COLUMNS, planCorrection, planCreate, type EntryContext, type EntryPlan } from '@foret/slope-entry';

const [mode, ...rest] = process.argv.slice(2);
const FLAGS = new Set(['dry-run', 'slope-not-observed']);
const args = new Map<string, string>();
for (let i = 0; i < rest.length; i++) {
  const k = rest[i]!.replace(/^--/, '');
  if (FLAGS.has(k)) args.set(k, 'true');
  else args.set(k, rest[++i] ?? '');
}
const out = (o: Record<string, unknown>, code: number): never => {
  console.log(JSON.stringify(o));
  process.exit(code);
};
if (mode !== 'create' && mode !== 'correct') out({ status: 'USAGE', message: 'Premier argument : create ou correct' }, 1);
const need = (k: string): string => {
  const v = args.get(k);
  if (v === undefined || v === '') out({ status: 'USAGE', message: `Argument --${k} manquant` }, 1);
  return v!;
};
const opt = (k: string): string | undefined => args.get(k);
const db = need('db'), org = need('org'), subject = need('subject'), property = need('property');
const issuer = args.get('issuer') ?? 'urn:foret:local-dev';
const dryRun = args.get('dry-run') === 'true';
const root = join(import.meta.dirname, '..', '..');
const UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
const uuidOrEmpty = (v: string | undefined): string => (v !== undefined && UUID.test(v.trim()) ? v.trim() : '');
if (!UUID.test(org) || !UUID.test(property)) out({ status: 'REFUSED', code: 'PROPERTY_NOT_ACCESSIBLE', message: 'Propriété absente ou non autorisée pour cet utilisateur dans cette organisation' }, 2);

function psql(file: string, vars: Record<string, string>): { ok: true; stdout: string } | { ok: false; sqlstate: string } {
  const v = Object.entries(vars).flatMap(([k, x]) => ['-v', `${k}=${x}`]);
  const r = spawnSync('psql', ['-X', '-q', '-v', 'ON_ERROR_STOP=1', '-v', 'VERBOSITY=verbose', '-d', db, ...v, '-f', file], { encoding: 'utf8', maxBuffer: 1 << 26 });
  if (r.status === 0) return { ok: true, stdout: r.stdout };
  // Aucun texte d'erreur de la base n'est relayé (il peut citer des identifiants) : le code SQLSTATE seulement.
  return { ok: false, sqlstate: /ERROR:\s+([0-9A-Z]{5})/.exec(r.stderr)?.[1] ?? 'UNKNOWN' };
}

const ctxRes = psql(join(root, 'tooling/pedo/slope-entry-context.sql'), {
  issuer, subject, org, property,
  mu: uuidOrEmpty(opt('mu-version')), revision: uuidOrEmpty(opt('visit-revision')), attachment: uuidOrEmpty(opt('source-attachment')),
  soil: uuidOrEmpty(opt('soil-observation')), target: mode === 'correct' ? uuidOrEmpty(opt('observation')) : '',
});
if (!ctxRes.ok) out({ status: 'DATABASE_REFUSED', sqlstate: ctxRes.sqlstate, message: 'Lecture refusée par la base (identité ou organisation)' }, 1);
const line = (ctxRes as { stdout: string }).stdout.split('\n').filter((l) => l.startsWith('{')).pop();
if (line === undefined) out({ status: 'ERROR', message: 'Contexte vide' }, 1);
const ctx = JSON.parse(line!) as EntryContext;

const plan: EntryPlan = mode === 'create'
  ? planCreate({
    propertyId: property, managementUnitVersionId: opt('mu-version'), fieldVisitRevisionId: opt('visit-revision'), sourceKind: opt('source-kind'),
    sourceLocator: opt('source-locator'), sourceAttachmentId: opt('source-attachment'), soilObservationId: opt('soil-observation'),
    observedOn: opt('observed-on'), dateAsWritten: opt('date-as-written'), authorAsWritten: opt('author-as-written'),
    recordNumberAsWritten: opt('record-number'), locationAsWritten: opt('location'), slopeValue: opt('slope-value'), slopeUnit: opt('slope-unit'),
    slopeMethod: opt('slope-method'), slopeNotObserved: args.get('slope-not-observed') === 'true', confidence: opt('confidence'), remarks: opt('remarks'),
  }, ctx)
  : planCorrection({
    propertyId: property, observationId: opt('observation') ?? '', reason: opt('reason'), slopeValue: opt('slope-value'), slopeUnit: opt('slope-unit'),
    slopeMethod: opt('slope-method'), slopeNotObserved: args.get('slope-not-observed') === 'true', confidence: opt('confidence'),
  }, ctx);

const NEXT = 'Calcul non relancé : lancer explicitement tooling/pedo/run-slope-conversion.ts pour (re)calculer la pente convertie.';
if (plan.status === 'REFUSED') out({ status: 'REFUSED', code: plan.code, message: plan.message }, 2);
if (plan.status === 'INVALID') out({ status: 'INVALID', operation: mode === 'create' ? 'CREATE' : 'CORRECT', errors: plan.errors, warnings: plan.warnings }, 3);
const ready = plan as Extract<EntryPlan, { status: 'READY' }>;
if (dryRun) out({ status: 'DRY_RUN', operation: ready.operation, row: ready.row, supersedes: ready.supersedes, warnings: ready.warnings, next: NEXT }, 0);

// Écriture : colonnes issues d'une liste fermée (jamais de la saisie), valeurs passées en un seul objet JSON.
const cols = INSERTABLE_COLUMNS.filter((c) => Object.prototype.hasOwnProperty.call(ready.row, c));
const sqlFile = join(root, 'tooling/pedo/slope-entry-insert.sql');
const res = psql(sqlFile, { issuer, subject, org, payload: JSON.stringify(ready.row), cols: cols.join(', ') });
if (!res.ok) out({ status: 'DATABASE_REFUSED', operation: ready.operation, sqlstate: res.sqlstate, message: 'Écriture refusée par la base ; aucune donnée enregistrée' }, 1);
const written = JSON.parse((res as { stdout: string }).stdout.split('\n').filter((l) => l.startsWith('{')).pop() ?? 'null') as Record<string, unknown> | null;
if (written === null) out({ status: 'ERROR', message: 'Écriture sans retour' }, 1);
out({ status: 'WRITTEN', operation: ready.operation, ...written, warnings: ready.warnings, next: NEXT }, 0);
