/**
 * Orchestrateur 5D-D2c lot F (partie F2, D2c.4) — impur, LECTURE SEULE : calcul EXPLICITE des volumes d'une campagne.
 *   1. lecture par le chemin applicatif (foret_app, contexte de l'utilisateur, RLS) : tooling/inventory/export-cubage-campaign.sql ;
 *   2. correspondance contrôlée vers les moteurs (@foret/cubage buildCampaignInputs) : aucune valeur supposée, constats listés ;
 *   3. calcul par les moteurs purs : inventaire au compas, cubage, restitution (total partiel), volumes par UG, arbres tardifs ;
 *   4. écriture d'un rapport (JSON et texte, volumes à trois décimales) dans --out, et des fichiers pour Excel en français
 *      (lot G2 : --out/excel/, séparateur « ; », virgule décimale). Rien n'est écrit en base.
 * L'estimateur d'un inventaire par placettes est un CHOIX explicite de l'utilisateur (--estimator <identifiant>), jamais déduit.
 *
 * Usage : node tooling/inventory/run-cubage-campaign.ts --db <base> --org <uuid> --subject <sujet> [--issuer <iss>]
 *           --campaign <code> [--estimator <uuid>] --out <dossier>
 */
import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { computeCaliperInventory, lateAddedTrees } from '@foret/caliper-inventory';
import { buildCampaignInputs, campaignExcelFiles, computeCubage, formatVolume, unitVolumes, volumeSummaries, type CampaignExport } from '@foret/cubage';

const args = new Map<string, string>();
for (let i = 2; i < process.argv.length; i++) args.set(process.argv[i]!.replace(/^--/, ''), process.argv[++i] ?? '');
const need = (k: string): string => {
  const v = args.get(k);
  if (v === undefined || v === '') throw new Error(`Argument --${k} manquant`);
  return v;
};
const db = need('db'), org = need('org'), subject = need('subject'), campaign = need('campaign'), out = need('out');
const issuer = args.get('issuer') ?? 'urn:foret:local-dev';
const estimator = args.get('estimator') ?? '';
const root = join(import.meta.dirname, '..', '..');

const r = spawnSync('psql', ['-X', '-q', '-v', 'ON_ERROR_STOP=1', '-d', db, '-v', `issuer=${issuer}`, '-v', `subject=${subject}`, '-v', `org=${org}`,
  '-v', `campaign_code=${campaign}`, '-v', `estimator_id=${estimator}`, '-f', join(root, 'tooling', 'inventory', 'export-cubage-campaign.sql')], { encoding: 'utf8', maxBuffer: 1 << 28 });
if (r.status !== 0) {
  console.error(`Export en échec : ${r.stderr}`);
  process.exit(2);
}
const line = r.stdout.split('\n').map((l) => l.trim()).filter((l) => l.startsWith('{')).pop();
if (line === undefined) {
  console.error('Export vide : campagne introuvable ou invisible');
  process.exit(2);
}
const exported = JSON.parse(line) as CampaignExport;
if (exported.campaign === null) {
  console.error(`Campagne introuvable ou invisible : ${campaign}`);
  process.exit(2);
}
const inputs = buildCampaignInputs(exported);
const inventory = computeCaliperInventory(inputs.caliper);
const cubage = computeCubage({
  label: `Campagne ${campaign}`, inventory, methods: inputs.methods, assignments: inputs.assignments, manualVolumes: inputs.manualVolumes, territoryCode: null,
  acceptClassRepresentativeDiameter: false, qualifications: inputs.qualifications, barkProfile: inputs.barkProfile, speciesCategories: inputs.speciesCategories,
});
const summaries = volumeSummaries(inventory, cubage);
const units = unitVolumes(inventory, cubage, inputs.unitAssignments, inputs.unitAreas, inputs.treePlot);
const late = lateAddedTrees(inputs.recordedTrees, inputs.protocolVersions);

const report = {
  spec: 'cubage-campaign-report/1', campaign, export: exported.spec, correspondenceIssues: inputs.issues,
  inventory: inventory.status === 'COMPUTED' ? { status: inventory.status, inputsHash: inventory.inputsHash, perHa: inventory.perHa, issues: inventory.issues } : inventory,
  cubage: cubage.status === 'COMPUTED'
    ? { status: cubage.status, inputsHash: cubage.inputsHash, trees: cubage.trees, rows: cubage.rows, methodsUsed: cubage.methodsUsed, referenceEligibility: cubage.referenceEligibility, issues: cubage.issues }
    : cubage,
  summaries, units, lateTrees: late,
};
mkdirSync(out, { recursive: true });
writeFileSync(join(out, 'cubage-campaign-report.json'), `${JSON.stringify(report, null, 2)}\n`);
const txt: string[] = [`Campagne ${campaign} — rapport de cubage (lecture seule)`, ''];
txt.push(`Correspondances non établies : ${inputs.issues.length === 0 ? 'aucune' : inputs.issues.join(', ')}`);
txt.push(`Inventaire : ${inventory.status}${inventory.status === 'COMPUTED' && inventory.perHa.status !== 'AVAILABLE' ? ` (à l'hectare : ${inventory.perHa.reason})` : ''}`);
txt.push(`Cubage : ${cubage.status}`);
for (const s of summaries) {
  const g = s.group.kind === 'total' ? 'Total' : s.group.kind === 'species' ? `Essence ${s.group.key}` : s.group.kind === 'class' ? `Classe ${s.group.code}` : 'Groupe';
  txt.push(`  ${g} : ${s.label} — ${s.volume.status === 'COMPUTED' ? s.volume.display : `non évaluable (${s.volume.reason})`} ; ${s.cubed}/${s.inventoried} arbres cubés`);
}
if (units.status === 'COMPUTED') {
  for (const u of units.units) {
    const ha = u.volumePerHa.status === 'COMPUTED' ? u.volumePerHa.display : `non évaluable (${u.volumePerHa.reason})`;
    const tot = u.volumeTotal.status === 'COMPUTED' ? formatVolume(u.volumeTotal.value, 'm3') : `non évaluable (${u.volumeTotal.reason})`;
    txt.push(`  UG ${u.unitRef} : ${u.label} — à l'hectare ${ha} ; total ${tot} ; placettes ${u.plots.length}${u.notes.length > 0 ? ` ; ${u.notes.join(', ')}` : ''}`);
  }
  if (units.unassignedPlots.length > 0) txt.push(`  Placettes sans UG : ${units.unassignedPlots.join(', ')}`);
} else txt.push(`Volumes par UG : refusés (${units.reasons.join(', ')})`);
txt.push(`Arbres ajoutés tardivement : ${late.late.length === 0 ? 'aucun' : late.late.map((x) => x.treeId).join(', ')} ; indéterminés : ${late.undetermined.length}`);
writeFileSync(join(out, 'cubage-campaign-report.txt'), `${txt.join('\n')}\n`);
console.log(txt.join('\n'));
// Lot G2 : fichiers pour Excel en français (mise en forme pure des résultats ci-dessus ; aucun calcul supplémentaire).
const excelDir = join(out, 'excel');
mkdirSync(excelDir, { recursive: true });
for (const x of campaignExcelFiles({ campaign, inventory, cubage, summaries, units, methods: inputs.methods, correspondenceIssues: inputs.issues })) writeFileSync(join(excelDir, x.name), x.content);
