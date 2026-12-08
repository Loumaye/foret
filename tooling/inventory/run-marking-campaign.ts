/**
 * Outil 5D-D2c lot M2 — impur, LECTURE SEULE : fiche de martelage d'une campagne enregistrée en base, AVEC LES VOLUMES de la
 * méthode de cubage choisie (décision de François du 2026-12-08, § 4 quinquies du registre).
 *   1. lecture par le chemin applicatif (foret_app, contexte de l'utilisateur, RLS) : tooling/inventory/export-cubage-campaign.sql
 *      (arbres, méthodes, choix, écorce : la même lecture que l'orchestrateur du lot F2) et export-marking-grades.sql (échelle de
 *      qualité EN VIGUEUR de la campagne, notes EN VIGUEUR des arbres) ;
 *   2. cubage par les moteurs purs, exactement comme l'orchestrateur (méthode choisie par le gestionnaire ; garde des lots C et E :
 *      une méthode BROUILLON n'est jamais utilisée ; une méthode EXPÉRIMENTALE est signalée « simulation ») ;
 *   3. fiche de martelage par le module pur `buildMarkingSheet` (lot M1) : chaque arbre de la campagne avec sa note ; une note
 *      donnée selon une échelle depuis remplacée n'est jamais convertie : l'arbre est écarté avec le motif
 *      QUALITY_GRADED_UNDER_SUPERSEDED_SCALE ; un arbre sans note est « non notée ».
 * Rien n'est écrit en base. Sans échelle déclarée pour la campagne : refus (code 2), aucun fichier.
 *
 * Usage : node tooling/inventory/run-marking-campaign.ts --db <base> --org <uuid> --subject <sujet> [--issuer <iss>]
 *           --campaign <code> --d-classes 17.5-32.5,32.5-47.5 --bounds LOWER_INCLUDED_UPPER_EXCLUDED|LOWER_EXCLUDED_UPPER_INCLUDED
 *           --out <dossier>
 */
import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { computeCaliperInventory } from '@foret/caliper-inventory';
import { buildCampaignInputs, buildMarkingSheet, computeCubage, definitionText, type CampaignExport, type ClassBound, type MarkedTree, type MarkedTreeVolume, type QualityGrade } from '@foret/cubage';

const args = new Map<string, string>();
for (let i = 2; i < process.argv.length; i++) args.set(process.argv[i]!.replace(/^--/, ''), process.argv[++i] ?? '');
const stop = (o: unknown): never => { console.log(JSON.stringify(o)); process.exit(2); };
const need = (k: string): string => args.get(k) || stop({ status: 'REFUSED', reason: `ARGUMENT_MISSING:${k}` });
const db = need('db'), org = need('org'), subject = need('subject'), campaign = need('campaign'), out = need('out');
const issuer = args.get('issuer') ?? 'urn:foret:local-dev';
const dClasses: ClassBound[] = need('d-classes').split(',').map((p) => {
  const m = /^(\d+(?:\.\d+)?)-(\d+(?:\.\d+)?)$/.exec(p.trim());
  return m === null ? stop({ status: 'REFUSED', reason: `CLASS_ARGUMENT_INVALID:${p}` }) : { min: Number(m[1]), max: Number(m[2]) };
});
const bounds = need('bounds');
const root = join(import.meta.dirname, '..', '..');

const exportJson = <T>(file: string, extra: string[]): T => {
  const r = spawnSync('psql', ['-X', '-q', '-v', 'ON_ERROR_STOP=1', '-d', db, '-v', `issuer=${issuer}`, '-v', `subject=${subject}`, '-v', `org=${org}`,
    '-v', `campaign_code=${campaign}`, ...extra, '-f', join(root, 'tooling', 'inventory', file)], { encoding: 'utf8', maxBuffer: 1 << 28 });
  if (r.status !== 0) stop({ status: 'REFUSED', reason: 'EXPORT_FAILED', file, detail: r.stderr.trim() });
  const line = r.stdout.split('\n').map((l) => l.trim()).filter((l) => l.startsWith('{')).pop();
  return line === undefined ? stop({ status: 'REFUSED', reason: 'EXPORT_EMPTY', file }) : JSON.parse(line) as T;
};

interface GradesExport {
  readonly campaign: string | null;
  readonly scale: { readonly id: string; readonly name: string; readonly grades: readonly QualityGrade[] } | null;
  readonly grades: readonly { readonly tree_id: string; readonly scale_id: string; readonly grade_code: string }[];
}
const exported = exportJson<CampaignExport>('export-cubage-campaign.sql', ['-v', 'estimator_id=']);
if (exported.campaign === null) stop({ status: 'REFUSED', reason: 'CAMPAIGN_NOT_FOUND_OR_INVISIBLE', campaign });
const marks = exportJson<GradesExport>('export-marking-grades.sql', []);
if (marks.scale === null) stop({ status: 'REFUSED', reason: 'QUALITY_SCALE_NOT_DECLARED', campaign });
const scale = marks.scale!;

const inputs = buildCampaignInputs(exported);
const inventory = computeCaliperInventory(inputs.caliper);
const cubage = computeCubage({
  label: `Martelage ${campaign}`, inventory, methods: inputs.methods, assignments: inputs.assignments, manualVolumes: inputs.manualVolumes, territoryCode: null,
  acceptClassRepresentativeDiameter: false, qualifications: inputs.qualifications, barkProfile: inputs.barkProfile, speciesCategories: inputs.speciesCategories,
});
const volumes = new Map<string, MarkedTreeVolume>();
if (cubage.status === 'COMPUTED') {
  for (const v of cubage.trees) {
    volumes.set(v.treeId, v.status === 'COMPUTED' ? { status: 'COMPUTED', volumeM3: v.volumeM3 } : { status: 'NON_EVALUABLE', reason: v.status === 'NON_EVALUABLE' ? v.reason : v.status });
  }
}
const notCubed = cubage.status === 'COMPUTED' ? null : `CUBAGE_NOT_COMPUTED:${cubage.issues.filter((i) => i.severity === 'blocking').map((i) => i.code).join(',') || 'motif non précisé'}`;
const grade = new Map(marks.grades.map((g) => [g.tree_id, g]));
const trees: MarkedTree[] = inputs.caliper.trees.map((t) => {
  const g = grade.get(t.id);
  return {
    ref: t.id, species: t.speciesCode, dCm: t.diameter.kind === 'MEASURED' ? t.diameter.valueCm : null, hM: t.totalHeightM,
    quality: g === undefined ? null : g.grade_code,
    qualityIssue: g !== undefined && g.scale_id !== scale.id ? 'QUALITY_GRADED_UNDER_SUPERSEDED_SCALE' : null,
    volume: notCubed !== null ? { status: 'NON_EVALUABLE', reason: notCubed } : volumes.get(t.id) ?? { status: 'NON_EVALUABLE', reason: 'TREE_NOT_IN_CUBAGE_RESULT' },
  };
});
const methodText = cubage.status !== 'COMPUTED'
  ? null
  : `${cubage.methodsUsed.map((m) => `${m.ref} — ${definitionText(m.definition)} (niveau ${m.scientificLevel})`).join(' ; ') || 'aucune méthode utilisée'}. ${
    cubage.referenceEligibility.eligible ? 'Admissible comme volume de référence.' : `SIMULATION, pas un volume de référence (${cubage.referenceEligibility.reasons.join(', ')}).`}`;
const r = buildMarkingSheet({ trees, scale: { name: scale.name, grades: scale.grades }, dClasses, bounds: bounds as never, volumeMethodText: methodText });
if (!r.ok) stop({ status: 'REFUSED', issues: r.issues });
else {
  mkdirSync(out, { recursive: true });
  for (const [name, content] of Object.entries(r.files)) writeFileSync(join(out, name), content);
  const report = { spec: 'marking-campaign-report/1', campaign, scale: { id: scale.id, name: scale.name }, cubage: cubage.status, correspondenceIssues: inputs.issues,
    trees: trees.length, retained: r.retained.length, excluded: r.excluded.map((e) => ({ ref: e.ref, reason: e.reason })), cells: r.cells, files: Object.keys(r.files) };
  writeFileSync(join(out, 'marking-campaign-report.json'), `${JSON.stringify(report, null, 2)}\n`);
  console.log(JSON.stringify({ status: 'BUILT', cubage: cubage.status, trees: trees.length, retained: r.retained.length, excluded: r.excluded.length, files: Object.keys(r.files) }));
}
