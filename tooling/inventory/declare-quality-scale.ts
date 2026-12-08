/**
 * Outil 5D-D2c lot M3 (impur) : DÉCLARATION EXPLICITE, par le gestionnaire, de l'échelle de qualité d'une campagne depuis son
 * fichier CSV d'Excel (`code;libelle`, dans son ordre), éventuellement préparé à partir d'un modèle (quality-scale-template.ts).
 *   1. contrôle du fichier par le module pur (parseQualityScaleCsv) : mêmes refus que la base ; rien n'est complété ni corrigé ;
 *   2. une échelle est déjà en vigueur : refus, sauf `--replace` (nouvelle déclaration qui la remplace ; les notes déjà données
 *      restent rattachées à l'ancienne échelle, jamais converties) ; `--replace` sans échelle en vigueur : refus ;
 *   3. écriture dans UNE transaction par le chemin applicatif (foret_app, contexte de l'utilisateur, RLS) ; `--dry-run` : contrôle
 *      seulement, rien n'est écrit.
 *
 * Usage : node tooling/inventory/declare-quality-scale.ts --db <base> --org <uuid> --subject <sujet> [--issuer <iss>]
 *           --campaign <code> --csv <echelle.csv> --name <nom> --reason <motif> [--template <id du modèle>] [--replace] [--dry-run]
 */
import { spawnSync } from 'node:child_process';
import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { findScaleTemplate, parseQualityScaleCsv } from '@foret/cubage';

const args = new Map<string, string>();
for (let i = 2; i < process.argv.length; i++) {
  const a = process.argv[i]!;
  if (a === '--dry-run' || a === '--replace') args.set(a.replace(/^--/, ''), 'true'); else args.set(a.replace(/^--/, ''), process.argv[++i] ?? '');
}
const stop = (o: unknown): never => { console.log(JSON.stringify(o)); process.exit(2); };
const need = (k: string): string => args.get(k) || stop({ status: 'REFUSED', reason: `ARGUMENT_MISSING:${k}` });
const db = need('db'), org = need('org'), subject = need('subject'), campaign = need('campaign'), name = need('name');
const issuer = args.get('issuer') ?? 'urn:foret:local-dev';
const replace = args.get('replace') === 'true';
let reason = need('reason').trim();
const templateId = args.get('template');
if (templateId !== undefined) {
  const t = findScaleTemplate(templateId) ?? stop({ status: 'REFUSED', reason: `TEMPLATE_UNKNOWN:${templateId}` });
  reason = `${reason} (préparée à partir du modèle « ${t.name} », référence ${t.reference} ; codes et libellés tels que déclarés par le gestionnaire)`;
}
const parsed = parseQualityScaleCsv(readFileSync(need('csv'), 'utf8'), name);
if (!parsed.ok) stop({ status: 'REFUSED', issues: parsed.issues });
const scale = parsed.ok ? parsed.scale : null!;

const root = join(import.meta.dirname, '..', '..');
const ctx = ['-X', '-q', '-d', db, '-v', `issuer=${issuer}`, '-v', `subject=${subject}`, '-v', `org=${org}`, '-v', `campaign_code=${campaign}`];
const r0 = spawnSync('psql', [...ctx, '-f', join(root, 'tooling', 'inventory', 'export-grading-sheet.sql')], { encoding: 'utf8', maxBuffer: 1 << 28 });
if (r0.status !== 0) stop({ status: 'REFUSED', reason: 'EXPORT_FAILED', detail: r0.stderr.trim() });
const line = r0.stdout.split('\n').map((l) => l.trim()).filter((l) => l.startsWith('{')).pop();
const cur = JSON.parse(line ?? '{}') as { campaigns?: number; scale?: { id: string; name: string } | null };
if (cur.campaigns !== 1) stop({ status: 'REFUSED', reason: cur.campaigns === 0 || cur.campaigns === undefined ? 'CAMPAIGN_NOT_FOUND_OR_INVISIBLE' : 'CAMPAIGN_CODE_AMBIGUOUS', campaign });
if (cur.scale !== null && cur.scale !== undefined && !replace) stop({ status: 'REFUSED', reason: 'SCALE_ALREADY_DECLARED', current: cur.scale.name, hint: '--replace pour la remplacer (les notes déjà données ne sont jamais converties)' });
if ((cur.scale === null || cur.scale === undefined) && replace) stop({ status: 'REFUSED', reason: 'REPLACE_WITHOUT_CURRENT_SCALE', campaign });
const summary = { campaign, name: scale.name, grades: scale.grades.map((g) => g.code), replaces: cur.scale?.name ?? null };
if (args.get('dry-run') === 'true') { console.log(JSON.stringify({ status: 'CHECKED_NOT_WRITTEN', ...summary })); process.exit(0); }

const sql = `\\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \\g /dev/null
INSERT INTO inv.campaign_quality_scale (organization_id, property_id, campaign_id, scale_name, grades, reason, supersedes_id)
SELECT c.organization_id, c.property_id, c.id, :'name', :'grades'::jsonb, :'reason', NULLIF(:'supersedes', '')::uuid
  FROM inv.inventory_campaign c WHERE c.code = :'campaign_code';
COMMIT;
`;
const r = spawnSync('psql', [...ctx, '-v', `name=${scale.name}`, '-v', `grades=${JSON.stringify(scale.grades)}`, '-v', `reason=${reason}`, '-v', `supersedes=${replace ? cur.scale!.id : ''}`],
  { input: sql, encoding: 'utf8' });
if (r.status !== 0) stop({ status: 'REFUSED', reason: 'DATABASE_REFUSED', detail: r.stderr.trim().split('\n').pop() });
console.log(JSON.stringify({ status: 'DECLARED', ...summary }));
