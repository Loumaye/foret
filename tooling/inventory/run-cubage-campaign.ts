/**
 * Orchestrateur 5D-D2c lot F (partie F2, D2c.4) — impur, LECTURE SEULE : calcul EXPLICITE des volumes d'une campagne.
 *   1. lecture par le chemin applicatif (foret_app, contexte de l'utilisateur, RLS) : tooling/inventory/export-cubage-campaign.sql ;
 *   2. correspondance contrôlée vers les moteurs (@foret/cubage buildCampaignInputs) : aucune valeur supposée, constats listés ;
 *   3. calcul par les moteurs purs : inventaire au compas, cubage, restitution (total partiel), volumes par UG, arbres tardifs ;
 *   4. écriture d'un rapport (JSON et texte, volumes à trois décimales) dans --out, et des fichiers pour Excel en français
 *      (lot G2 : --out/excel/, séparateur « ; », virgule décimale). Rien n'est écrit en base.
 * L'estimateur d'un inventaire par placettes est un CHOIX explicite de l'utilisateur (--estimator <identifiant>), jamais déduit.
 * Lot G2b (D2C-D10) : stères dans les fichiers pour Excel SEULEMENT avec un coefficient choisi par le gestionnaire
 * (--stere-coefficient <fichier CSV d'Excel en français>, en-tête valeur;sens;source;contexte;justification;choisi_par;choisi_le,
 * sens STERE_PER_M3 ou M3_PER_STERE, une seule ligne) ; jamais de coefficient par défaut ; fichier fautif : refus avant tout calcul.
 *
 * Lot F3 (décision du 2026-12-08) : les groupes d'affectation 0011 confirmés d'une placette sont restitués comme SUGGESTIONS et
 * comparés au rattachement 0040, qui seul sert aux volumes ; une divergence est signalée, jamais corrigée ; rien n'est écrit en base.
 *
 * Usage : node tooling/inventory/run-cubage-campaign.ts --db <base> --org <uuid> --subject <sujet> [--issuer <iss>]
 *           --campaign <code> [--estimator <uuid>] [--stere-coefficient <fichier>] --out <dossier>
 */
import { spawnSync } from 'node:child_process';
import { mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { computeCaliperInventory, lateAddedTrees } from '@foret/caliper-inventory';
import {
  buildCampaignInputs, campaignExcelFiles, compareUnitSuggestions, computeCubage, formatVolume, SUGGESTION_VERDICT_LABEL, unitVolumes, volumeSummaries,
  type CampaignExport, type StackedConversionCoefficient,
} from '@foret/cubage';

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

/** Lot G2b : coefficient de conversion en stères lu tel quel ; aucun champ complété, aucune valeur par défaut. */
function readStackedCoefficient(file: string): StackedConversionCoefficient {
  const refuse = (why: string): never => { console.error(`Coefficient en stères refusé : ${why}`); process.exit(2); };
  const lines = readFileSync(file, 'utf8').replace(/^﻿/, '').split(/\r?\n/).filter((l) => l.trim().length > 0);
  if ((lines[0] ?? '').toLowerCase().replace(/\s/g, '') !== 'valeur;sens;source;contexte;justification;choisi_par;choisi_le') refuse(`en-tête inattendu (${lines[0] ?? ''})`);
  if (lines.length !== 2) refuse('une seule ligne de coefficient attendue');
  const c = lines[1]!.split(';').map((x) => x.trim());
  if (c.length !== 7) refuse('7 colonnes attendues');
  const v = c[0]!.replace(',', '.');
  if (!/^\d+(\.\d+)?$/.test(v) || !(Number(v) > 0)) refuse(`valeur invalide (${c[0]})`);
  if (c[1] !== 'STERE_PER_M3' && c[1] !== 'M3_PER_STERE') refuse(`sens inconnu (${c[1]}) : STERE_PER_M3 ou M3_PER_STERE`);
  const empty = ['source', 'contexte', 'justification', 'choisi_par', 'choisi_le'].filter((_, i) => c[i + 2] === '');
  if (empty.length > 0) refuse(`champs vides : ${empty.join(', ')}`);
  return { value: Number(v), direction: c[1] as StackedConversionCoefficient['direction'], source: c[2]!, context: c[3]!, justification: c[4]!, chosenBy: c[5]!, chosenAt: c[6]! };
}
const stackedFile = args.get('stere-coefficient');
const stackedCoefficient = stackedFile === undefined || stackedFile === '' ? undefined : readStackedCoefficient(stackedFile);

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
const unitSuggestions = compareUnitSuggestions((exported.unit_suggestions ?? []).map((u) => ({
  plotId: u.plot_id, groupId: u.group_id, level: u.level, status: u.status, purpose: u.purpose, targetUnitId: u.target_unit_id, targetUnitCode: u.target_unit_code,
  targetVersionId: u.target_version_id, targetVersionLabel: u.target_version_label, decidedAt: u.decided_at, decisionNote: u.decision_note,
  linkVersionId: u.link_version_id, linkUnitId: u.link_unit_id, linkVersionLabel: u.link_version_label,
})));

const report = {
  spec: 'cubage-campaign-report/1', campaign, export: exported.spec, correspondenceIssues: inputs.issues,
  inventory: inventory.status === 'COMPUTED' ? { status: inventory.status, inputsHash: inventory.inputsHash, perHa: inventory.perHa, issues: inventory.issues } : inventory,
  cubage: cubage.status === 'COMPUTED'
    ? { status: cubage.status, inputsHash: cubage.inputsHash, trees: cubage.trees, rows: cubage.rows, methodsUsed: cubage.methodsUsed, referenceEligibility: cubage.referenceEligibility, issues: cubage.issues }
    : cubage,
  summaries, units, lateTrees: late, unitSuggestions,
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
if (unitSuggestions.rows.length > 0) {
  txt.push(`Suggestions d'UG (groupes 0011 confirmés ; seul le rattachement 0040 sert aux volumes) : ${unitSuggestions.counts.concordant} concordante(s), ${unitSuggestions.counts.divergent} divergente(s), ${unitSuggestions.counts.noLink} sans rattachement 0040`);
  for (const s of unitSuggestions.rows) txt.push(`  Placette ${s.plotId} : suggestion ${s.target} — ${SUGGESTION_VERDICT_LABEL[s.verdict]}${s.link === null ? '' : ` (rattachement 0040 : ${s.link})`}${s.detail === null ? '' : ` ; ${s.detail}`}`);
}
txt.push(`Arbres ajoutés tardivement : ${late.late.length === 0 ? 'aucun' : late.late.map((x) => x.treeId).join(', ')} ; indéterminés : ${late.undetermined.length}`);
writeFileSync(join(out, 'cubage-campaign-report.txt'), `${txt.join('\n')}\n`);
console.log(txt.join('\n'));
// Lot G2 : fichiers pour Excel en français (mise en forme pure des résultats ci-dessus ; aucun calcul supplémentaire).
const excelDir = join(out, 'excel');
mkdirSync(excelDir, { recursive: true });
for (const x of campaignExcelFiles({ campaign, inventory, cubage, summaries, units, methods: inputs.methods, correspondenceIssues: inputs.issues, ...(stackedCoefficient === undefined ? {} : { stackedCoefficient }), unitSuggestions })) writeFileSync(join(excelDir, x.name), x.content);
