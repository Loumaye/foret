/**
 * Outils 5D-D2c lot M3 (impurs) : feuille de notation d'une campagne et import des notes remplies dans Excel.
 *
 *   --action sheet  : LECTURE SEULE. Écrit la feuille (`identifiant;placette;arbre;essence;diametre_cm;note;remarque`) des arbres
 *                     des révisions actives de la campagne ; note préremplie seulement si elle a été donnée selon l'échelle EN
 *                     VIGUEUR. Sans échelle déclarée : refus.
 *   --action import : contrôle TOUT OU RIEN par le module pur (planGradeImport) contre l'échelle EN VIGUEUR, puis écriture des
 *                     seules notes nouvelles ou modifiées dans UNE transaction par le chemin applicatif (foret_app, RLS) ; une
 *                     note modifiée REMPLACE la note en vigueur (l'ancienne est conservée) ; une case vide ne change rien.
 *                     `--dry-run` : contrôle seulement, rien n'est écrit.
 *
 * Usage : node tooling/inventory/grading-sheet.ts --action sheet|import --db <base> --org <uuid> --subject <sujet> [--issuer <iss>]
 *           --campaign <code> (--out <notation.csv> | --csv <notation.csv> [--dry-run])
 */
import { spawnSync } from 'node:child_process';
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { gradingSheetCsv, planGradeImport, type GradedTree, type QualityGrade } from '@foret/cubage';

const args = new Map<string, string>();
for (let i = 2; i < process.argv.length; i++) {
  const a = process.argv[i]!;
  if (a === '--dry-run') args.set('dry-run', 'true'); else args.set(a.replace(/^--/, ''), process.argv[++i] ?? '');
}
const stop = (o: unknown): never => { console.log(JSON.stringify(o)); process.exit(2); };
const need = (k: string): string => args.get(k) || stop({ status: 'REFUSED', reason: `ARGUMENT_MISSING:${k}` });
const action = need('action');
if (action !== 'sheet' && action !== 'import') stop({ status: 'REFUSED', reason: `ACTION_UNKNOWN:${action}` });
const db = need('db'), org = need('org'), subject = need('subject'), campaign = need('campaign');
const issuer = args.get('issuer') ?? 'urn:foret:local-dev';
const root = join(import.meta.dirname, '..', '..');
const ctx = ['-X', '-q', '-d', db, '-v', `issuer=${issuer}`, '-v', `subject=${subject}`, '-v', `org=${org}`, '-v', `campaign_code=${campaign}`];

interface Exported {
  readonly campaigns: number;
  readonly scale: { readonly id: string; readonly name: string; readonly grades: readonly QualityGrade[] } | null;
  readonly trees: readonly { id: string; sheet: string | null; ref: string | null; species: string | null; dbh_cm: number | null;
    current: { grade_id: string; scale_id: string; code: string; note: string | null } | null }[];
}
const r0 = spawnSync('psql', [...ctx, '-f', join(root, 'tooling', 'inventory', 'export-grading-sheet.sql')], { encoding: 'utf8', maxBuffer: 1 << 28 });
if (r0.status !== 0) stop({ status: 'REFUSED', reason: 'EXPORT_FAILED', detail: r0.stderr.trim() });
const line = r0.stdout.split('\n').map((l) => l.trim()).filter((l) => l.startsWith('{')).pop();
const x = JSON.parse(line ?? '{"campaigns":0,"scale":null,"trees":[]}') as Exported;
if (x.campaigns !== 1) stop({ status: 'REFUSED', reason: x.campaigns === 0 ? 'CAMPAIGN_NOT_FOUND_OR_INVISIBLE' : 'CAMPAIGN_CODE_AMBIGUOUS', campaign });
if (x.scale === null) stop({ status: 'REFUSED', reason: 'QUALITY_SCALE_NOT_DECLARED', campaign });
const scale = x.scale!;
const trees: GradedTree[] = x.trees.map((t) => ({
  id: t.id, sheet: t.sheet, ref: t.ref, species: t.species, dCm: t.dbh_cm === null ? null : Number(t.dbh_cm),
  current: t.current === null ? null : { gradeId: t.current.grade_id, scaleId: t.current.scale_id, code: t.current.code, note: t.current.note },
}));

if (action === 'sheet') {
  const out = need('out');
  writeFileSync(out, gradingSheetCsv(trees, scale.id));
  console.log(JSON.stringify({ status: 'WRITTEN', campaign, scale: scale.name, codes: scale.grades.map((g) => g.code), trees: trees.length, out }));
  process.exit(0);
}
const plan = planGradeImport(readFileSync(need('csv'), 'utf8'), scale, trees);
if (!plan.ok) stop({ status: 'REFUSED', issues: plan.issues });
const p = plan.ok ? plan : null!;
const summary = { campaign, scale: scale.name, written: p.writes.length, replaced: p.replaced, unchanged: p.unchanged, empty: p.empty };
if (args.get('dry-run') === 'true' || p.writes.length === 0) { console.log(JSON.stringify({ status: p.writes.length === 0 ? 'NOTHING_TO_WRITE' : 'CHECKED_NOT_WRITTEN', ...summary })); process.exit(0); }
const sql = `\\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \\g /dev/null
INSERT INTO inv.tree_quality_grade (organization_id, property_id, campaign_id, tree_measurement_id, scale_id, grade_code, note, supersedes_id)
SELECT c.organization_id, c.property_id, c.id, w.tree_id, :'scale_id'::uuid, w.code, w.note, w.supersedes_id
  FROM jsonb_to_recordset(:'writes'::jsonb) AS w(tree_id uuid, code text, note text, supersedes_id uuid)
 CROSS JOIN inv.inventory_campaign c WHERE c.code = :'campaign_code';
COMMIT;
`;
const writes = p.writes.map((w) => ({ tree_id: w.treeId, code: w.code, note: w.note, supersedes_id: w.supersedesId }));
const r = spawnSync('psql', [...ctx, '-v', `scale_id=${scale.id}`, '-v', `writes=${JSON.stringify(writes)}`], { input: sql, encoding: 'utf8' });
if (r.status !== 0) stop({ status: 'REFUSED', reason: 'DATABASE_REFUSED', detail: r.stderr.trim().split('\n').pop() });
console.log(JSON.stringify({ status: 'WRITTEN', ...summary }));
