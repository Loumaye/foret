/**
 * Orchestrateur 5D-D2b.1 (impur) : exécution EXPLICITE des calculs de mesure d'une propriété (aucun déclencheur ne calcule).
 *   1. lecture par le chemin applicatif (foret_app, contexte de l'utilisateur, RLS) : versions de méthode, détails de mesure
 *      et instantanés d'entrée posés par la base (inv.measurement_calc_input), empreintes déjà calculées ;
 *   2. calcul par le moteur pur @foret/measurement-engine (COMPUTED ou NON_EVALUABLE motivé ; π mathématique ; aucun défaut) ;
 *   3. écriture append-only dans UNE transaction (foret_app) : une exécution par méthode, puis les valeurs ; la base recalcule
 *      l'instantané, pose inputs_hash, contexte et empreinte, vérifie d = c/π et la moyenne ; un test de seuil « sous le
 *      seuil » produit un constat MEASURED_BELOW_DECLARED_THRESHOLD (l'arbre est conservé, jamais supprimé) ;
 *   4. garde avant validation : chaque empreinte posée par la base doit être celle du moteur, sinon annulation complète.
 * Calculs : --kinds auto (défaut : conversion des circonférences, moyenne des deux lectures, seuil et catégorie de chaque
 * détail) ou une liste explicite (DIAMETER_FROM_CIRCUMFERENCE,READING_MEAN,THRESHOLD_STATUS,SIZE_CATEGORY) appliquée à tous.
 * Refus (propriété inaccessible, méthode absente) : aucune écriture, code 2. Rien à recalculer : UP_TO_DATE.
 *
 * Usage : node tooling/inventory/run-measurement-calculation.ts --db <base> --org <uuid> --subject <sujet> [--issuer <iss>]
 *           --property <uuid> [--detail <uuid>] [--kinds auto|K1,K2] --out <dossier> [--dry-run]
 */
import { spawnSync } from 'node:child_process';
import { mkdirSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';
import type { MeasurementCalcInput, MeasurementCalculationKind, MeasurementMethodInput } from '@foret/measurement-engine';
import {
  calculationContext, calculationFingerprint, evaluateMeasurement, inputsHash, inputsSnapshot, MEASUREMENT_ENGINE, MEASUREMENT_METHODS,
} from '@foret/measurement-engine';

const KINDS: readonly MeasurementCalculationKind[] = ['DIAMETER_FROM_CIRCUMFERENCE', 'READING_MEAN', 'THRESHOLD_STATUS', 'SIZE_CATEGORY'];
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
const detail = args.get('detail') ?? '';
const kindsArg = args.get('kinds') ?? 'auto';
const explicitKinds = kindsArg === 'auto' ? null : kindsArg.split(',').map((k) => k.trim());
if (explicitKinds !== null && explicitKinds.some((k) => !KINDS.includes(k as MeasurementCalculationKind))) throw new Error(`--kinds invalide : ${kindsArg}`);
const root = join(import.meta.dirname, '..', '..');
const PARAMETERS: Record<string, string> = {};

function psql(file: string, vars: Record<string, string>): string {
  const v = Object.entries(vars).flatMap(([k, x]) => ['-v', `${k}=${x}`]);
  const r = spawnSync('psql', ['-X', '-q', '-v', 'ON_ERROR_STOP=1', '-d', db, ...v, '-f', file], { encoding: 'utf8', maxBuffer: 1 << 28 });
  if (r.status !== 0) throw new Error(`psql ${file} : ${r.stderr}`);
  return r.stdout;
}

interface ExportedDetail {
  readonly detailId: string;
  readonly measuredQuantity: string;
  readonly readingMode: string;
  readonly inputs: Record<MeasurementCalculationKind, MeasurementCalcInput | null>;
  readonly existing: Record<string, string> | null;
}
interface Exported {
  readonly propertyVisible: boolean;
  readonly methods: Record<string, MeasurementMethodInput> | null;
  readonly details: readonly ExportedDetail[];
}

mkdirSync(out, { recursive: true });
const rawText = psql(join(root, 'tooling/inventory/export-measurement.sql'), { issuer, subject, org, property, detail })
  .split('\n').filter((l) => l.startsWith('{')).pop();
if (rawText === undefined) throw new Error('Export vide');
const raw = JSON.parse(rawText) as Exported;
writeFileSync(join(out, 'export.json'), JSON.stringify(raw, null, 1));

const refusals: string[] = [];
if (!raw.propertyVisible) refusals.push(`PROPERTY_NOT_ACCESSIBLE : propriété ${property} absente ou hors de l'organisation ${org}`);
const methodOf = (k: MeasurementCalculationKind): MeasurementMethodInput | undefined => raw.methods?.[`${MEASUREMENT_METHODS[k].code}@${MEASUREMENT_METHODS[k].version}`];
for (const k of KINDS) if (methodOf(k) === undefined) refusals.push(`METHOD_MISSING : ${MEASUREMENT_METHODS[k].code}@${MEASUREMENT_METHODS[k].version}`);

const autoKinds = (d: ExportedDetail): MeasurementCalculationKind[] => [
  ...(d.measuredQuantity === 'CIRCUMFERENCE' ? ['DIAMETER_FROM_CIRCUMFERENCE' as const] : []),
  ...(d.readingMode === 'TWO_PERPENDICULAR' ? ['READING_MEAN' as const] : []),
  'THRESHOLD_STATUS', 'SIZE_CATEGORY',
];

interface PlannedValue {
  readonly detailId: string;
  readonly kind: MeasurementCalculationKind;
  readonly result: ReturnType<typeof evaluateMeasurement>;
  readonly snapshot: Record<string, unknown>;
  readonly expectedInputsHash: string;
  readonly expectedFingerprint: string;
}
const planned: PlannedValue[] = [];
let unchanged = 0;
if (refusals.length === 0) {
  for (const d of raw.details) {
    for (const kind of (explicitKinds as MeasurementCalculationKind[] | null) ?? autoKinds(d)) {
      const input = d.inputs[kind];
      if (input === null) continue;
      const method = methodOf(kind)!;
      const snapshot = inputsSnapshot(kind, input);
      const h = inputsHash(snapshot);
      const fp = calculationFingerprint(h, calculationContext(method, MEASUREMENT_ENGINE, PARAMETERS));
      if (d.existing?.[kind] === fp) {
        unchanged += 1;
        continue;
      }
      planned.push({ detailId: d.detailId, kind, result: evaluateMeasurement(kind, input, method), snapshot, expectedInputsHash: h, expectedFingerprint: fp });
    }
  }
}
const summary = {
  engine: `${MEASUREMENT_ENGINE.name}@${MEASUREMENT_ENGINE.version}`, property, details: raw.details.length, kinds: kindsArg, toWrite: planned.length,
  computed: planned.filter((p) => p.result.status === 'COMPUTED').length, nonEvaluable: planned.filter((p) => p.result.status === 'NON_EVALUABLE').length,
  belowThreshold: planned.filter((p) => p.result.status === 'COMPUTED' && p.result.valueCode === 'BELOW_THRESHOLD').length, unchanged, refusals,
};
writeFileSync(join(out, 'plan.json'), JSON.stringify({ summary, values: planned.map((p) => ({ detailId: p.detailId, kind: p.kind, result: p.result })) }, null, 1));
if (refusals.length > 0) {
  console.log(JSON.stringify({ ...summary, status: 'REFUSED' }));
  process.exit(2);
}
if (args.get('dry-run') === 'true' || planned.length === 0) {
  console.log(JSON.stringify({ ...summary, status: planned.length === 0 ? 'UP_TO_DATE' : 'DRY_RUN' }));
  process.exit(0);
}

const payload = join(out, 'payload.jsonl');
writeFileSync(payload, planned.map((p) => JSON.stringify({
  detail_id: p.detailId, kind: p.kind, method_version_id: methodOf(p.kind)!.id, value_status: p.result.status,
  value_numeric: p.result.status === 'COMPUTED' ? p.result.valueNumeric : null, unit_code: p.result.status === 'COMPUTED' ? p.result.unitCode : null,
  value_code: p.result.status === 'COMPUTED' ? p.result.valueCode : null, reason_code: p.result.status === 'NON_EVALUABLE' ? p.result.reasonCode : null,
  missing_criteria: p.result.status === 'NON_EVALUABLE' ? p.result.missingCriteria : [], intermediates: p.result.intermediates, assumptions: p.result.assumptions,
  inputs_snapshot: p.snapshot, expected_inputs_hash: p.expectedInputsHash, expected_fingerprint: p.expectedFingerprint,
})).join('\n') + '\n');
const sql = join(out, 'insert.sql');
writeFileSync(sql, `\\set ON_ERROR_STOP 1
BEGIN;
SET LOCAL ROLE foret_app;
SELECT 1 FROM app.set_context_for_subject(:'issuer', :'subject', :'org') \\g /dev/null
CREATE TEMP TABLE p (n bigserial, j jsonb) ON COMMIT DROP;
\\copy p (j) FROM '${payload}' WITH (FORMAT csv, QUOTE E'\\x01', DELIMITER E'\\x02')
CREATE TEMP TABLE runs (method_version_id uuid, run_id uuid) ON COMMIT DROP;
WITH r AS (
  INSERT INTO inv.measurement_calculation_run (organization_id, property_id, method_version_id, engine_name, engine_version, parameters)
  SELECT :'org', :'property', m, :'engine_name', :'engine_version', '{}'::jsonb FROM (SELECT DISTINCT (j ->> 'method_version_id')::uuid AS m FROM p) x
  RETURNING method_version_id, id)
INSERT INTO runs SELECT * FROM r;
CREATE TEMP TABLE ins (id uuid, detail_id uuid, calculation_kind text, value_status text, value_code text, inputs_hash text, calculation_fingerprint text,
                       expected_inputs_hash text, expected_fingerprint text) ON COMMIT DROP;
WITH x AS (
  INSERT INTO inv.measurement_calculated_value (organization_id, property_id, calculation_run_id, detail_id, calculation_kind, value_status, value_numeric,
                                                unit_code, value_code, reason_code, missing_criteria, intermediates, assumptions, inputs_snapshot)
  SELECT :'org', :'property', runs.run_id, (j ->> 'detail_id')::uuid, j ->> 'kind', j ->> 'value_status', (j ->> 'value_numeric')::numeric, j ->> 'unit_code',
         j ->> 'value_code', j ->> 'reason_code', ARRAY(SELECT jsonb_array_elements_text(j -> 'missing_criteria')), j -> 'intermediates',
         ARRAY(SELECT jsonb_array_elements_text(j -> 'assumptions')), j -> 'inputs_snapshot'
    FROM p JOIN runs ON runs.method_version_id = (j ->> 'method_version_id')::uuid ORDER BY n
  RETURNING id, detail_id, calculation_kind, value_status, value_code, inputs_hash, calculation_fingerprint)
INSERT INTO ins
SELECT x.*, p.j ->> 'expected_inputs_hash', p.j ->> 'expected_fingerprint'
  FROM x JOIN p ON (p.j ->> 'detail_id')::uuid = x.detail_id AND p.j ->> 'kind' = x.calculation_kind;
-- Constat d'observation : arbre mesuré sous le seuil déclaré (conservé ; aucune donnée corrigée).
INSERT INTO inv.tree_measurement_finding (organization_id, property_id, detail_id, tree_measurement_id, calculated_value_id, finding_code, severity, message, evidence, status)
SELECT :'org', :'property', i.detail_id, d.tree_measurement_id, i.id, 'MEASURED_BELOW_DECLARED_THRESHOLD', 'info',
       'Arbre mesuré sous le seuil déclaré par le profil : conservé, jamais supprimé', p.j -> 'intermediates', 'open'
  FROM ins i JOIN inv.tree_measurement_detail d ON d.id = i.detail_id JOIN p ON (p.j ->> 'detail_id')::uuid = i.detail_id AND p.j ->> 'kind' = i.calculation_kind
 WHERE i.calculation_kind = 'THRESHOLD_STATUS' AND i.value_status = 'COMPUTED' AND i.value_code = 'BELOW_THRESHOLD';
-- Garde : toutes les valeurs écrites ; empreintes posées par la base = empreintes du moteur ; sinon erreur (division par zéro)
-- et annulation de toute la transaction.
SELECT 1 / (CASE WHEN (SELECT count(*) FROM ins) = (SELECT count(*) FROM p)
                  AND NOT EXISTS (SELECT 1 FROM ins WHERE inputs_hash IS DISTINCT FROM expected_inputs_hash OR calculation_fingerprint IS DISTINCT FROM expected_fingerprint)
             THEN 1 ELSE 0 END) \\g /dev/null
\\pset tuples_only on
\\pset format unaligned
SELECT json_build_object('runs', (SELECT json_agg(run_id ORDER BY run_id) FROM runs), 'inserted', (SELECT count(*) FROM ins),
                         'findings', (SELECT count(*) FROM inv.tree_measurement_finding f JOIN ins i ON i.id = f.calculated_value_id));
COMMIT;
`);
const res = psql(sql, { issuer, subject, org, property, engine_name: MEASUREMENT_ENGINE.name, engine_version: MEASUREMENT_ENGINE.version })
  .trim().split('\n').filter((l) => l.startsWith('{')).pop()!;
const inserted = JSON.parse(res) as { runs: string[]; inserted: number; findings: number };
if (inserted.inserted !== planned.length) throw new Error(`Insertion incohérente : ${res}`);
const result = { ...summary, runs: inserted.runs, findings: inserted.findings, status: 'WRITTEN' };
writeFileSync(join(out, 'run.json'), JSON.stringify(result, null, 1));
console.log(JSON.stringify(result));
