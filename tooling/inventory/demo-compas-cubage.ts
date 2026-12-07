/**
 * 5D-D2c — démonstration de bout en bout, en mémoire : inventaire au compas → cubage par plusieurs méthodes → comparaison →
 * restitution. TOUT est SYNTHÉTIQUE : arbres, seuil, classes et méthodes (v = d²/1000, v = d²h/30000, table A/B) sont des
 * valeurs de test calculables à la main ; aucune n'est un tarif de cubage ni une référence forestière. Aucune base, aucun
 * réseau, aucune écriture hors de la sortie standard.
 *
 * Usage : node tooling/inventory/demo-compas-cubage.ts
 */
import { computeCaliperInventory, findRow, type CaliperInventoryInput, type CaliperResult, type CaliperTree, type GroupKey } from '@foret/caliper-inventory';
import {
  compareCubage, computeCubage, findCubageRow, formatVolume, REQUIREMENT_KEYS,
  type CubageRequest, type CubageResult, type MethodAssignment, type MethodQualification, type VolumeDefinition, type VolumeMethodVersion,
} from '@foret/cubage';

const OAK = 'quercus_petraea';
const BEECH = 'fagus_sylvatica';
/**
 * Affichage seulement : 3 chiffres significatifs, virgule décimale (les valeurs complètes restent dans les résultats du
 * moteur). La précision de restitution d'un volume est une décision ouverte (D2C-D9) : aucune précision artificielle.
 */
const fmt = (v: number): string => String(Number(v.toPrecision(3))).replace('.', ',');
const line = (s = '') => process.stdout.write(`${s}\n`);

const tree = (id: string, sp: string | null, d: CaliperTree['diameter'], h: number | null): CaliperTree => ({ id, plotId: null, speciesCode: sp, diameter: d, measurementHeight: { status: 'NOMINAL' }, totalHeightM: h });
const INVENTORY: CaliperInventoryInput = {
  inventoryRef: { campaign: 'DEMO-SYNTHETIQUE', stand: 'UG-DEMO', protocol: 'PROTOCOLE-SYNTHETIQUE@1' },
  speciesCatalog: [OAK, BEECH],
  design: { kind: 'full_census', inventoriedAreaHa: 0.5, areaBasis: 'HORIZONTAL' },
  threshold: { status: 'DECLARED', valueCm: 7.5, operator: 'GTE', sourceRef: 'PROTOCOLE-SYNTHETIQUE@1' },
  nominalMeasurementHeightM: 1.3,
  classScheme: { code: 'CLASSES-SYNTH', classes: [{ code: '10', minCm: 7.5, maxCm: 12.5 }, { code: '15', minCm: 12.5, maxCm: 17.5 }, { code: '20', minCm: 17.5, maxCm: 22.5 }, { code: '25', minCm: 22.5, maxCm: 27.5 }, { code: '30+', minCm: 27.5, maxCm: null }] },
  representativeConvention: null,
  trees: [
    tree('A01', OAK, { kind: 'MEASURED', valueCm: 20 }, 15),
    tree('A02', OAK, { kind: 'MEASURED', valueCm: 30 }, 20),
    tree('A03', OAK, { kind: 'MEASURED', valueCm: 24 }, 18),
    tree('A04', BEECH, { kind: 'MEASURED', valueCm: 10 }, null),
    tree('A05', BEECH, { kind: 'MEASURED', valueCm: 16 }, 14),
    tree('A06', OAK, { kind: 'MEASURED', valueCm: 6 }, null),
  ],
};

const DEF_A: VolumeDefinition = { kind: 'BOIS_FORT_TIGE', sourceLabel: 'Volume synthétique A (démonstration)', bark: 'OVER_BARK', topCut: { kind: 'DIAMETER', valueCm: 7 }, unit: 'm3' };
const DEF_B: VolumeDefinition = { kind: 'TOTAL_AERIAL', sourceLabel: 'Volume synthétique B (démonstration)', bark: 'OVER_BARK', topCut: { kind: 'NONE_DECLARED' }, unit: 'm3' };
const d2 = { fn: 'mul' as const, args: [{ var: 'd' }, { var: 'd' }] };
const BASE = {
  version: 1, authorOrBody: 'Démonstration (synthétique)', sourceDocument: 'FIXTURE-SYNTHETIC', sourceEdition: null, sourceDate: null, lifecycle: 'ACTIVE' as const,
  rights: { status: 'OWN_DATA' as const, diffusion: 'INTERNAL_ONLY' as const, note: 'Démonstration' }, scientific: { status: 'SYNTHETIC_TEST_ONLY' as const, note: 'Aucune valeur sylvicole' },
  speciesScope: [OAK, BEECH], territorialScope: { kind: 'NOT_RESTRICTED_BY_SOURCE' as const, justification: 'Démonstration' }, siteConditionLimits: null,
  scientificRounding: { status: 'NOT_ASSESSED' as const },
};
const M1: VolumeMethodVersion = {
  ...BASE, id: 'demo-m1', methodCode: 'SYNTH_1E', name: 'Synthétique à une entrée (v = d²/1000)', family: 'ONE_ENTRY_TARIFF', inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }],
  validityDomain: { d: { min: 7.5, max: 80 } }, content: { kind: 'FORMULA', expression: { fn: 'div', args: [d2, { literal: 1000 }] } }, volumeDefinition: DEF_A,
  tests: [{ inputs: { d: 20 }, expected: 0.4, tolerance: 1e-12, source: 'calcul à la main' }],
};
const M2: VolumeMethodVersion = {
  ...BASE, id: 'demo-m2', methodCode: 'SYNTH_2E', name: 'Synthétique à deux entrées (v = d²h/30000)', family: 'TWO_ENTRY_TARIFF',
  inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }, { name: 'h', quantity: 'TOTAL_HEIGHT', unit: 'm' }], validityDomain: { d: { min: 7.5, max: 80 }, h: { min: 5, max: 40 } },
  content: { kind: 'FORMULA', expression: { fn: 'div', args: [{ fn: 'mul', args: [d2, { var: 'h' }] }, { literal: 30000 }] } }, volumeDefinition: DEF_A,
  tests: [{ inputs: { d: 20, h: 15 }, expected: 0.2, tolerance: 1e-12, source: 'calcul à la main' }],
};
const M3: VolumeMethodVersion = {
  ...BASE, id: 'demo-m3', methodCode: 'SYNTH_TABLE', name: 'Table synthétique (deux classes)', family: 'VOLUME_TABLE', inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }],
  validityDomain: { d: { min: 7.5, max: 40 } },
  content: { kind: 'TABLE', axes: [{ input: 'd', classes: [{ code: 'A', lower: 7.5, lowerInclusive: true, upper: 22.5, upperInclusive: false }, { code: 'B', lower: 22.5, lowerInclusive: true, upper: 40, upperInclusive: true }] }], cells: { A: 0.3, B: 0.9 } },
  volumeDefinition: DEF_B, tests: [{ inputs: { d: 30 }, expected: 0.9, tolerance: 0, source: 'table de démonstration' }],
};
const choice = (id: string, methodVersionId: string, scope: MethodAssignment['scope'], reason: string): MethodAssignment => ({ id, scope, methodVersionId, parameters: {}, reason, decidedBy: 'utilisateur-démo', decidedAt: '2026-10-12' });

function title(s: string) { line(); line(s); line('-'.repeat(s.length)); }
function valueOf(r: CaliperResult, metric: Parameters<typeof findRow>[1], g: GroupKey): string {
  if (r.status !== 'COMPUTED') return 'INVALIDE';
  const row = findRow(r.rows, metric, g);
  if (row === undefined) return '—';
  return row.value.status === 'COMPUTED' ? `${fmt(row.value.value)} ${row.value.unit}${row.value.approximation ? ' (approximation)' : ''}` : `NON_EVALUABLE (${row.value.reason})`;
}
function vol(r: CubageResult, metric: 'volume' | 'volume_ha', g: GroupKey): string {
  if (r.status !== 'COMPUTED') return 'INVALIDE';
  const row = findCubageRow(r.rows, metric, g);
  if (row === undefined) return '—';
  return row.value.status === 'COMPUTED' ? `${formatVolume(row.value.value, row.value.unit)}${row.value.experimental ? ' [EXPÉRIMENTAL]' : ''}` : `NON_EVALUABLE (${row.value.reason})`;
}

line('DÉMONSTRATION 5D-D2c — DONNÉES ET MÉTHODES SYNTHÉTIQUES (aucun tarif réel, aucune valeur sylvicole)');
line('Volumes affichés à 3 décimales (D2C-D9) ; autres grandeurs à 3 chiffres significatifs (précision non décidée) ; valeurs complètes conservées par le moteur.');
const inv = computeCaliperInventory(INVENTORY);
if (inv.status !== 'COMPUTED') { line(`Inventaire invalide : ${inv.issues.map((i) => i.code).join(', ')}`); process.exit(1); }
title('1. Inventaire au compas (plein, 0,5 ha, seuil ≥ 7,5 cm, hauteur nominale déclarée)');
line(`Empreinte des entrées : ${inv.inputsHash}`);
for (const [label, g] of [['Total', { kind: 'total' }], ['Chêne sessile', { kind: 'species', key: OAK }], ['Hêtre', { kind: 'species', key: BEECH }]] as const) {
  line(`${label.padEnd(14)} relevés ${valueOf(inv, 'recorded_count', g).padEnd(10)} N ${valueOf(inv, 'n', g).padEnd(10)} G ${valueOf(inv, 'g', g).padEnd(26)} N/ha ${valueOf(inv, 'n_ha', g).padEnd(16)} G/ha ${valueOf(inv, 'g_ha', g)}`);
}
line(`Classes : ${(INVENTORY.classScheme?.classes ?? []).map((c) => `${c.code} → ${valueOf(inv, 'n', { kind: 'class', code: c.code })}`).join(' ; ')}`);
for (const i of inv.issues) line(`Avertissement ${i.code} : ${i.message}`);

// Lot C : méthodes synthétiques qualifiées EXPÉRIMENTALES (simulation interne seulement) ; aucun profil d'écorce choisi.
const EXP = (methodVersionId: string): MethodQualification => ({
  id: `demo-q-${methodVersionId}`, methodVersionId, level: 'EXPERIMENTAL',
  requirements: Object.fromEntries(REQUIREMENT_KEYS.map((k) => [k, { satisfied: false, evidence: '' }])) as MethodQualification['requirements'],
  enteredBy: null, verifiedBy: null, qualifiedBy: 'utilisateur-démo', qualifiedAt: '2026-10-15', selfVerified: false, note: 'Démonstration (synthétique)', supersedesId: null,
});
const req = (label: string, assignments: MethodAssignment[]): CubageRequest => ({
  label, inventory: inv, methods: [M1, M2, M3], assignments, manualVolumes: [], territoryCode: null, acceptClassRepresentativeDiameter: false,
  qualifications: [M1, M2, M3].map((m) => EXP(m.id)), barkProfile: null, speciesCategories: {},
});
const A = computeCubage(req('Simulation A : une entrée pour tous', [choice('c1', 'demo-m1', { kind: 'ALL_TREES' }, 'Démonstration')]));
const B = computeCubage(req('Simulation B : deux entrées pour le chêne, une entrée pour le hêtre', [choice('c2', 'demo-m2', { kind: 'SPECIES', codes: [OAK] }, 'Hauteurs mesurées sur le chêne'), choice('c3', 'demo-m1', { kind: 'SPECIES', codes: [BEECH] }, 'Hauteur manquante sur un hêtre')]));
const C = computeCubage(req('Simulation C : table, autre définition du volume', [choice('c4', 'demo-m3', { kind: 'ALL_TREES' }, 'Démonstration')]));
const D = computeCubage(req('Simulation D : deux entrées pour tous', [choice('c5', 'demo-m2', { kind: 'ALL_TREES' }, 'Démonstration')]));

for (const [n, r] of [['2', A], ['3', B], ['4', C], ['5', D]] as const) {
  if (r.status !== 'COMPUTED') { line(`Cubage invalide : ${r.issues.map((i) => i.code).join(', ')}`); continue; }
  title(`${n}. ${r.label}`);
  line(`Méthodes : ${r.methodsUsed.map((m) => `${m.ref} [${m.scientificStatus}, droits ${m.rightsStatus}]`).join(' ; ')} — empreinte ${r.inputsHash}`);
  line(`Volume de référence possible : ${r.referenceEligibility.eligible ? 'oui' : `non (${r.referenceEligibility.reasons.join(', ')})`}`);
  for (const t of r.trees) line(`  ${t.treeId} : ${t.status === 'COMPUTED' ? `${formatVolume(t.volumeM3, 'm3')} (${t.origin}, ${t.methodRef ?? 'saisie'})` : t.status === 'NON_EVALUABLE' ? `NON_EVALUABLE (${t.reason})` : 'hors population (sous le seuil)'}`);
  line(`Total : ${vol(r, 'volume', { kind: 'total' })} ; à l'hectare : ${vol(r, 'volume_ha', { kind: 'total' })}`);
  line(`Chêne : ${vol(r, 'volume', { kind: 'species', key: OAK })} ; hêtre : ${vol(r, 'volume', { kind: 'species', key: BEECH })}`);
}

title('6. Comparaisons (même inventaire)');
for (const [label, x, y] of [['A → B', A, B], ['A → C', A, C], ['A → D', A, D]] as const) {
  const c = compareCubage(x, y);
  if (c.status !== 'COMPUTED') { line(`${label} : NON COMPARABLE (${c.reason})`); continue; }
  for (const row of c.rows.filter((r) => r.metric === 'volume' && (r.group.kind === 'total' || r.group.kind === 'species'))) {
    const g = row.group.kind === 'total' ? 'total' : row.group.kind === 'species' ? row.group.key : '';
    line(row.status === 'COMPARABLE'
      ? `${label} ${g.padEnd(16)} ${fmt(row.reference)} → ${fmt(row.candidate)} m3 ; écart ${fmt(row.absoluteDifference)} m3${row.relativeDifference === null ? '' : ` (${fmt(row.relativeDifference * 100)} %)`} ; avertissements : ${row.warnings.join(', ') || 'aucun'}`
      : `${label} ${g.padEnd(16)} NON COMPARABLE (${row.reason})`);
  }
}
line();
line('Fin de la démonstration : résultats SYNTHÉTIQUES, sans valeur sylvicole ; aucune donnée enregistrée.');
