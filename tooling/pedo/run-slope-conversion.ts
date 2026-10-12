/**
 * Orchestrateur 5D-C2c (impur) : conversion mathématique de pente des relevés topographiques d'une propriété.
 *   1. lecture par le chemin applicatif (foret_app, contexte de l'utilisateur, RLS) : méthode slope_unit_conversion@1,
 *      adoption par l'organisation, relevés topographiques ACTIFS, valeurs actives déjà calculées ;
 *   2. plan par le moteur pur @foret/pedo-engine (contrôle de la méthode, calcul, NON_EVALUABLE motivés, empreintes) ;
 *   3. écriture append-only dans UNE transaction (foret_app) : core.pedo_calculation_run (paramètres explicites : aucun)
 *      puis core.pedo_calculated_value ; la base pose inputs_hash, lignée, contexte et empreinte du calcul (0023, 0026) ;
 *   4. garde avant validation : chaque empreinte posée par la base doit être identique à celle du moteur, sinon annulation.
 * Refus (méthode absente, non exécutable, remplacée, non adoptée, propriété inaccessible) : aucune écriture, code 2.
 *
 * Usage : node tooling/pedo/run-slope-conversion.ts --db <base> --org <uuid> --subject <sujet> [--issuer <iss>]
 *           --property <uuid> --out <dossier> [--dry-run]
 */
import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import { buildSlopePlan, ENGINE, SLOPE_METHOD, type SlopeExport } from '@foret/pedo-engine';

const args = new Map<string, string>();
for (let i = 2; i < process.argv.length; i++) {
  const a = process.argv[i]!;
  if (a === '--dry-run') args.set('dry-run', 'true');
  else args.set(a.replace(/^--/, ''), process.argv[++i] ?? '');
}
const need = (k: string): string => {
  const v = args.get(k);
  if (v === undefined || v === '') throw new Error(`Argument --${k} manquant`);
  return v;
};
const db = need('db'), org = need('org'), subject = need('subject'), property = need('property'), out = need('out');
const issuer = args.get('issuer') ?? 'urn:foret:local-dev';
const root = join(import.meta.dirname, '..', '..');

function psql(file: string, vars: Record<string, string>): string {
  const v = Object.entries(vars).flatMap(([k, x]) => ['-v', `${k}=${x}`]);
  const r = spawnSync('psql', ['-X', '-q', '-v', 'ON_ERROR_STOP=1', '-d', db, ...v, '-f', file], { encoding: 'utf8', maxBuffer: 1 << 28 });
  if (r.status !== 0) throw new Error(`psql ${file} : ${r.stderr}`);
  return r.stdout;
}

mkdirSync(out, { recursive: true });
const rawText = psql(join(root, 'tooling/pedo/export-slope.sql'), { issuer, subject, org, property, method_code: SLOPE_METHOD.code, method_version: SLOPE_METHOD.version })
  .split('\n').filter((l) => l.startsWith('{')).pop();
if (rawText === undefined) throw new Error('Export vide');
const raw = JSON.parse(rawText) as SlopeExport & { propertyVisible: boolean };
writeFileSync(join(out, 'export.json'), JSON.stringify(raw, null, 1));

const plan = buildSlopePlan(raw);
const refusals = raw.propertyVisible ? [...plan.refusals] : [`PROPERTY_NOT_ACCESSIBLE : propriété ${property} absente ou hors de l'organisation ${org}`, ...plan.refusals];
const summary = {
  engine: ENGINE, method: `${SLOPE_METHOD.code}@${SLOPE_METHOD.version}`, property, observations: raw.observations.length,
  toWrite: plan.values.length, computed: plan.values.filter((v) => v.valueStatus === 'COMPUTED').length,
  nonEvaluable: plan.values.filter((v) => v.valueStatus === 'NON_EVALUABLE').length, corrections: plan.values.filter((v) => v.supersedesId !== null).length,
  unchanged: plan.unchanged, refusals,
};
writeFileSync(join(out, 'plan.json'), JSON.stringify({ summary, values: plan.values }, null, 1));
if (refusals.length > 0) {
  console.log(JSON.stringify({ ...summary, status: 'REFUSED' }));
  process.exit(2);
}
if (args.get('dry-run') === 'true' || plan.values.length === 0) {
  console.log(JSON.stringify({ ...summary, status: plan.values.length === 0 ? 'UP_TO_DATE' : 'DRY_RUN' }));
  process.exit(0);
}

const payload = join(out, 'payload.csv');
writeFileSync(payload, plan.values.map((v) => JSON.stringify({
  quantity: v.quantity, source_record_id: v.sourceRecordId, value_status: v.valueStatus, value_numeric: v.valueNumeric, unit_code: v.unitCode,
  reason_code: v.reasonCode, missing_criteria: v.missingCriteria, inputs_snapshot: v.inputsSnapshot, intermediates: v.intermediates, assumptions: v.assumptions,
  supersedes_id: v.supersedesId, supersede_reason: v.supersedeReason, expected_inputs_hash: v.expectedInputsHash, expected_fingerprint: v.expectedFingerprint,
})).join('\n') + '\n');
const sql = join(out, 'insert.sql');
writeFileSync(sql, `\\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \\g /dev/null
CREATE TEMP TABLE p (n bigserial, j jsonb) ON COMMIT DROP;
\\copy p (j) FROM '${payload}' WITH (FORMAT csv, QUOTE E'\\x01', DELIMITER E'\\x02')
INSERT INTO core.pedo_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version, parameters)
  VALUES (:'org', :'property', (SELECT id FROM ref.pedo_method_version WHERE method_code = :'method_code' AND method_version = :'method_version'),
          :'engine_name', :'engine_version', '{}'::jsonb)
RETURNING id AS run_id \\gset
CREATE TEMP TABLE ins (id uuid, quantity text, source_record_id uuid, inputs_hash text, calculation_fingerprint text, calculation_run_id uuid,
                       expected_inputs_hash text, expected_fingerprint text) ON COMMIT DROP;
WITH x AS (
  INSERT INTO core.pedo_calculated_value (organization_id, property_id, calculation_run_id, quantity, source_entity, source_record_id, source_lineage_id,
                                          value_status, value_numeric, unit_code, reason_code, missing_criteria, inputs_snapshot, intermediates, assumptions,
                                          supersedes_id, supersede_reason)
  SELECT :'org', :'property', :'run_id', j ->> 'quantity', 'site_topography_observation', (j ->> 'source_record_id')::uuid, gen_random_uuid(),
         j ->> 'value_status', (j ->> 'value_numeric')::numeric, j ->> 'unit_code', j ->> 'reason_code',
         ARRAY(SELECT jsonb_array_elements_text(j -> 'missing_criteria')), j -> 'inputs_snapshot', j -> 'intermediates',
         ARRAY(SELECT jsonb_array_elements_text(j -> 'assumptions')), (j ->> 'supersedes_id')::uuid, j ->> 'supersede_reason'
    FROM p ORDER BY n
  RETURNING id, quantity, source_record_id, inputs_hash, calculation_fingerprint, calculation_run_id)
INSERT INTO ins
SELECT x.*, p.j ->> 'expected_inputs_hash' AS expected_inputs_hash, p.j ->> 'expected_fingerprint' AS expected_fingerprint
  FROM x JOIN p ON p.j ->> 'quantity' = x.quantity AND (p.j ->> 'source_record_id')::uuid = x.source_record_id;
-- Garde : toutes les valeurs écrites, rattachées à cette exécution, empreintes posées par la base = empreintes du moteur ;
-- sinon erreur (division par zéro) et annulation de toute la transaction.
SELECT 1 / (CASE WHEN (SELECT count(*) FROM ins) = (SELECT count(*) FROM p)
                  AND NOT EXISTS (SELECT 1 FROM ins WHERE inputs_hash IS DISTINCT FROM expected_inputs_hash
                                     OR calculation_fingerprint IS DISTINCT FROM expected_fingerprint OR calculation_run_id <> :'run_id'::uuid)
             THEN 1 ELSE 0 END) \\g /dev/null
\\pset tuples_only on
\\pset format unaligned
SELECT json_build_object('runId', :'run_id', 'inserted', (SELECT count(*) FROM ins));
COMMIT;
`);
const res = psql(sql, { issuer, subject, org, property, method_code: SLOPE_METHOD.code, method_version: SLOPE_METHOD.version, engine_name: ENGINE.name, engine_version: ENGINE.version })
  .trim().split('\n').filter((l) => l.startsWith('{')).pop()!;
const inserted = JSON.parse(res) as { runId: string; inserted: number };
if (inserted.inserted !== plan.values.length) throw new Error(`Insertion incohérente : ${res}`);
writeFileSync(join(out, 'run.json'), JSON.stringify({ ...summary, runId: inserted.runId, status: 'WRITTEN' }, null, 1));
console.log(JSON.stringify({ ...summary, runId: inserted.runId, status: 'WRITTEN' }));
