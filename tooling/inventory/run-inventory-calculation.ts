/**
 * Orchestrateur 4C (impur) : export brut de la campagne par le chemin applicatif, construction de l'entrée
 * canonique, calcul par le moteur pur, puis insertion append-only de l'exécution et de ses résultats
 * (une transaction, rôle foret_app, RLS et contraintes actives). La base recalcule elle-même l'empreinte
 * (CHECK inputs_hash = sha256(inputs_canonical)) : une divergence avec le SHA-256 du moteur ferait échouer l'insertion.
 *
 * Usage : node tooling/inventory/run-inventory-calculation.ts --db foret_dev --org <uuid> --subject 'local|pilot-manager'
 *           --campaign COMBES_INV_2024 --policy strict|usable_plots_only --out <dossier> [--conventions CODE@V,CODE@V] [--dry-run]
 *   --conventions : conventions de classes de diamètre ACTIVE (une par grille, lot 4C-D5) ; sans cet argument, aucune
 *   convention n'est demandée (G/ha, Dg, Dm : DBH_CLASS_CONVENTION_NOT_VALIDATED).
 */
import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { buildCalculationInput, computeInventory, ENGINE, type CalculationRequest, type CoveragePolicy, type RawCampaignExport, type ResultRow } from '@foret/inventory-engine';

const args = new Map<string, string>();
for (let i = 2; i < process.argv.length; i++) {
  const a = process.argv[i]!;
  if (a === '--dry-run') args.set('dry-run', 'true');
  else args.set(a.replace(/^--/, ''), process.argv[++i] ?? '');
}
const need = (k: string) => {
  const v = args.get(k);
  if (v === undefined || v === '') throw new Error(`Argument --${k} manquant`);
  return v;
};
const db = need('db'), org = need('org'), subject = need('subject'), campaign = need('campaign'), out = need('out');
const issuer = args.get('issuer') ?? 'urn:foret:local-dev';
const policy = need('policy') as CoveragePolicy;
if (policy !== 'strict' && policy !== 'usable_plots_only') throw new Error(`Politique inconnue : ${policy}`);
const root = join(import.meta.dirname, '..', '..');

function psql(file: string, vars: Record<string, string>): string {
  const v = Object.entries(vars).flatMap(([k, x]) => ['-v', `${k}=${x}`]);
  const r = spawnSync('psql', ['-X', '-q', '-v', 'ON_ERROR_STOP=1', '-d', db, ...v, '-f', file], { encoding: 'utf8', maxBuffer: 1 << 30 });
  if (r.status !== 0) throw new Error(`psql ${file} : ${r.stderr}`);
  return r.stdout;
}

const conventions = (args.get('conventions') ?? '').split(',').filter((x) => x !== '').map((x) => {
  const m = /^([A-Za-z0-9_]+)@([1-9][0-9]*)$/.exec(x);
  if (m === null) throw new Error(`Convention mal écrite (attendu CODE@version) : ${x}`);
  return { code: m[1]!, version: Number(m[2]) };
});
const raw = JSON.parse(psql(join(root, 'tooling/inventory/export-calc-raw.sql'), { issuer, subject, org, campaign_code: campaign }).trim()) as RawCampaignExport;
const request: CalculationRequest = {
  coveragePolicy: policy,
  estimators: [{ code: 'RATIO_SUM_N_SUM_AREA', version: 1 }, { code: 'MEAN_OF_PLOT_DENSITIES', version: 1 }],
  dbhClassConvention: conventions.length === 0 ? null : conventions,
};
const built = buildCalculationInput(raw, request);
const rows = computeInventory(built.input);

mkdirSync(out, { recursive: true });
writeFileSync(join(out, 'inputs_canonical.json'), built.canonical);
writeFileSync(join(out, 'provenance_snapshot.json'), JSON.stringify(built.provenance, null, 1));
writeFileSync(join(out, 'results.jsonl'), rows.map((r) => JSON.stringify(r)).join('\n') + '\n');

const P = built.provenance;
const toDb = (r: ResultRow) => {
  const q = r.quantity;
  const label = q.kind === 'label' || q.kind === 'label_class' ? q.label : null;
  const cls = q.kind === 'class' || q.kind === 'label_class' ? P.schemes[q.scheme]!.classIds[q.classLabel]! : null;
  const unc = r.uncertainty;
  return {
    plot_revision_id: r.scope.kind === 'plot' ? P.plots[r.scope.plot]!.revisionId : null,
    stratum_id: r.scope.kind === 'stratum' ? P.strata[r.scope.stratum]! : null,
    metric_code: r.metric,
    estimator_id: r.estimator === null ? null : P.estimators[r.estimator]!.id,
    species_label_id: label === null ? null : P.speciesLabels[label]!,
    species_code: q.kind === 'species' ? q.speciesCode : null,
    dbh_class_id: cls,
    status: r.status, value: r.value, unit: r.unit, reason_code: r.reason, method_code: r.method,
    input_provenance: { ...r.provenance, quantity: q, ...(unc.status !== 'computed' && unc.reason !== undefined ? { uncertaintyNote: unc.reason } : {}) },
    uncertainty_status: unc.status,
    standard_error: unc.status === 'computed' ? unc.standardError : null,
    uncertainty_method: unc.status === 'computed' ? unc.method : null,
    uncertainty_parameters: unc.status === 'computed' ? unc.parameters : null,
    n_plots: r.nPlots,
    coverage_policy: r.coverage?.policy ?? null, coverage_status: r.coverage?.status ?? null,
    plots_expected: r.coverage?.expected ?? null, plots_used: r.coverage?.used ?? null, plots_unusable: r.coverage?.unusable ?? null, plots_excluded: r.coverage?.excluded ?? null,
    coverage_details: r.coverage?.details ?? null,
  };
};

const summary = {
  campaign, policy, engine: ENGINE, inputsHash: built.hash, canonicalBytes: Buffer.byteLength(built.canonical, 'utf8'),
  results: rows.length, computed: rows.filter((r) => r.status === 'COMPUTED').length, notComputable: rows.filter((r) => r.status === 'NOT_COMPUTABLE').length,
};

if (args.get('dry-run') === 'true') {
  writeFileSync(join(out, 'dry-run.json'), JSON.stringify(summary, null, 1));
  console.log(JSON.stringify({ ...summary, dryRun: true }));
  process.exit(0);
}

const payload = join(out, 'payload.csv');
const run = { type: 'run', organization_id: raw.campaign.organizationId, property_id: raw.campaign.propertyId, campaign_id: raw.campaign.id, engine_version: `${ENGINE.name}@${ENGINE.version}`,
  inputs_canonical: built.canonical, inputs_hash: built.hash, provenance_snapshot: built.provenance, requested: request, coverage_policy: policy,
  dbh_class_convention_ids: Object.values(built.provenance.conventions).map((c) => c.id).sort() };
writeFileSync(payload, [JSON.stringify(run), ...rows.map((r) => JSON.stringify({ type: 'result', ...toDb(r) }))].join('\n') + '\n');
const sql = join(out, 'insert.sql');
writeFileSync(sql, `\\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \\g /dev/null
CREATE TEMP TABLE p (j jsonb) ON COMMIT DROP;
\\copy p FROM '${payload}' WITH (FORMAT csv, QUOTE E'\\x01', DELIMITER E'\\x02')
INSERT INTO inv.computation_run (organization_id, property_id, campaign_id, engine_version, hash_spec_version, inputs_canonical, inputs_hash, provenance_snapshot, requested, coverage_policy, dbh_class_convention_ids)
SELECT (j->>'organization_id')::uuid, (j->>'property_id')::uuid, (j->>'campaign_id')::uuid, j->>'engine_version', 'inputs-v1', j->>'inputs_canonical', j->>'inputs_hash', j->'provenance_snapshot', j->'requested', j->>'coverage_policy',
       ARRAY(SELECT jsonb_array_elements_text(j->'dbh_class_convention_ids'))::uuid[]
  FROM p WHERE j->>'type' = 'run'
RETURNING id AS run_id \\gset
INSERT INTO inv.computation_result (organization_id, property_id, campaign_id, run_id, plot_revision_id, stratum_id, metric_code, estimator_id, species_label_id, species_code, dbh_class_id,
       status, value, unit, reason_code, method_code, input_provenance, uncertainty_status, standard_error, uncertainty_method, uncertainty_parameters, n_plots,
       coverage_policy, coverage_status, plots_expected, plots_used, plots_unusable, plots_excluded, coverage_details)
SELECT r.organization_id, r.property_id, r.campaign_id, :'run_id', x.plot_revision_id, x.stratum_id, x.metric_code, x.estimator_id, x.species_label_id, x.species_code, x.dbh_class_id,
       x.status, x.value, x.unit, x.reason_code, x.method_code, x.input_provenance, x.uncertainty_status, x.standard_error, x.uncertainty_method, x.uncertainty_parameters, x.n_plots,
       x.coverage_policy, x.coverage_status, x.plots_expected, x.plots_used, x.plots_unusable, x.plots_excluded, x.coverage_details
  FROM p, inv.computation_run r,
       jsonb_to_record(p.j) AS x(plot_revision_id uuid, stratum_id uuid, metric_code text, estimator_id uuid, species_label_id uuid, species_code text, dbh_class_id uuid,
         status text, value numeric, unit text, reason_code text, method_code text, input_provenance jsonb, uncertainty_status text, standard_error numeric, uncertainty_method text,
         uncertainty_parameters jsonb, n_plots integer, coverage_policy text, coverage_status text, plots_expected integer, plots_used integer, plots_unusable integer, plots_excluded integer, coverage_details jsonb)
 WHERE p.j->>'type' = 'result' AND r.id = :'run_id';
-- Garde : le nombre de lignes insérées doit être exactement celui produit par le moteur, sinon erreur (division par zéro) et annulation.
SELECT 1 / (CASE WHEN count(*) = ${rows.length} THEN 1 ELSE 0 END) FROM inv.computation_result WHERE run_id = :'run_id' \\g /dev/null
\\pset tuples_only on
\\pset format unaligned
SELECT json_build_object('runId', :'run_id', 'inserted', (SELECT count(*) FROM inv.computation_result WHERE run_id = :'run_id'), 'dbHash', (SELECT inputs_hash FROM inv.computation_run WHERE id = :'run_id'));
COMMIT;
`);
const res = psql(sql, { issuer, subject, org }).trim().split('\n').filter((l) => l.startsWith('{')).pop()!;
const inserted = JSON.parse(res) as { runId: string; inserted: number; dbHash: string };
if (inserted.inserted !== rows.length || inserted.dbHash.trim() !== built.hash) throw new Error(`Insertion incohérente : ${res}`);
writeFileSync(join(out, 'run.json'), JSON.stringify({ ...summary, runId: inserted.runId }, null, 1));
console.log(JSON.stringify({ ...summary, runId: inserted.runId }));
