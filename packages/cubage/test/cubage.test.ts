/**
 * 5D-D2c.2 / D2c.3 — tests du catalogue, du calcul et de la comparaison de cubage.
 * TOUTES les méthodes ci-dessous sont SYNTHÉTIQUES (statut SYNTHETIC_TEST_ONLY ou variantes de test) : formules choisies
 * pour un calcul à la main (v = d²/1000…), sans aucune valeur sylvicole. Aucun tarif réel n'est représenté.
 */
import { readFileSync, readdirSync } from 'node:fs';
import { join } from 'node:path';
import { describe, it, check, TEST_SPECIES } from '@foret/testing';
import { computeCaliperInventory, type CaliperInventoryInput, type CaliperResult, type CaliperTree, type GroupKey } from '@foret/caliper-inventory';
import type { DbhClassScheme, EstimatorStructure } from '@foret/inventory-protocol';
import {
  compareCubage, computeCubage, findCubageRow, methodContentHash, methodUsabilityReasons, runMethodTests, validateMethodStructure,
  type CubageGroup, type CubageRequest, type CubageResult, type ManualVolume, type MethodAssignment, type MethodQualification, type TableAxis, type VolumeDefinition, type VolumeMethodVersion,
} from '@foret/cubage';

const OAK = 'quercus_petraea';
const BEECH = 'fagus_sylvatica';
const SCHEME: DbhClassScheme = { code: 'SYNTH', classes: [{ code: 'C10', minCm: 7.5, maxCm: 17.5 }, { code: 'C20', minCm: 17.5, maxCm: 27.5 }, { code: 'C30', minCm: 27.5, maxCm: null }] };
const DEF_A: VolumeDefinition = { kind: 'BOIS_FORT_TIGE', sourceLabel: 'Volume synthétique A (test)', bark: 'OVER_BARK', topCut: { kind: 'DIAMETER', valueCm: 7 }, unit: 'm3' };
const DEF_B: VolumeDefinition = { kind: 'TOTAL_AERIAL', sourceLabel: 'Volume synthétique B (test)', bark: 'OVER_BARK', topCut: { kind: 'NONE_DECLARED' }, unit: 'm3' };

const d2 = { fn: 'mul' as const, args: [{ var: 'd' }, { var: 'd' }] };
const SYN: Omit<VolumeMethodVersion, 'id' | 'methodCode' | 'name' | 'family' | 'inputs' | 'validityDomain' | 'content' | 'tests' | 'volumeDefinition'> = {
  version: 1, authorOrBody: 'Jeu de test (synthétique)', sourceDocument: 'FIXTURE-SYNTHETIC', sourceEdition: null, sourceDate: null, lifecycle: 'ACTIVE',
  rights: { status: 'OWN_DATA', diffusion: 'INTERNAL_ONLY', note: 'Données de test' }, scientific: { status: 'SYNTHETIC_TEST_ONLY', note: 'Aucune valeur sylvicole' },
  speciesScope: [OAK, BEECH], territorialScope: { kind: 'NOT_RESTRICTED_BY_SOURCE', justification: 'Test' }, siteConditionLimits: null,
  scientificRounding: { status: 'NOT_ASSESSED' },
};
const V1: VolumeMethodVersion = {
  ...SYN, id: 'm-v1', methodCode: 'SYNTH_ONE_ENTRY', name: 'Synthétique v = d²/1000', family: 'ONE_ENTRY_TARIFF',
  inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }], validityDomain: { d: { min: 10, max: 80 } },
  content: { kind: 'FORMULA', expression: { fn: 'div', args: [d2, { literal: 1000 }] } }, volumeDefinition: DEF_A,
  tests: [{ inputs: { d: 20 }, expected: 0.4, tolerance: 1e-12, source: 'calcul à la main' }],
};
const V2: VolumeMethodVersion = {
  ...SYN, id: 'm-v2', methodCode: 'SYNTH_TWO_ENTRY', name: 'Synthétique v = d²h/30000', family: 'TWO_ENTRY_TARIFF',
  inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }, { name: 'h', quantity: 'TOTAL_HEIGHT', unit: 'm' }], validityDomain: { d: { min: 10, max: 80 }, h: { min: 5, max: 40 } },
  content: { kind: 'FORMULA', expression: { fn: 'div', args: [{ fn: 'mul', args: [d2, { var: 'h' }] }, { literal: 30000 }] } }, volumeDefinition: DEF_A,
  tests: [{ inputs: { d: 20, h: 15 }, expected: 0.2, tolerance: 1e-12, source: 'calcul à la main' }],
};
const TABLE: VolumeMethodVersion = {
  ...SYN, id: 'm-tab', methodCode: 'SYNTH_TABLE', name: 'Table synthétique', family: 'VOLUME_TABLE',
  inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }], validityDomain: { d: { min: 10, max: 40 } },
  content: { kind: 'TABLE', axes: [{ input: 'd', classes: [{ code: 'A', lower: 10, lowerInclusive: true, upper: 25, upperInclusive: false }, { code: 'B', lower: 25, lowerInclusive: true, upper: 40, upperInclusive: true }] }], cells: { A: 0.3, B: 0.9 } },
  volumeDefinition: DEF_B, tests: [{ inputs: { d: 30 }, expected: 0.9, tolerance: 0, source: 'table de test' }],
};
const PARAM: VolumeMethodVersion = {
  ...SYN, id: 'm-par', methodCode: 'SYNTH_PARAM', name: 'Synthétique à numéro de tarif, v(dm³) = n·d²/10', family: 'ONE_ENTRY_TARIFF',
  inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }, { name: 'n', quantity: 'SELECTION_PARAMETER', unit: null, parameterCode: 'tariff_number' }],
  validityDomain: { d: { min: 10, max: 80 }, n: { min: 1, max: 5 } },
  content: { kind: 'FORMULA', expression: { fn: 'div', args: [{ fn: 'mul', args: [{ var: 'n' }, d2] }, { literal: 10 }] } }, volumeDefinition: { ...DEF_A, unit: 'dm3' },
  tests: [{ inputs: { d: 20, n: 2 }, expected: 80, tolerance: 1e-9, source: 'calcul à la main' }],
};

const tr = (id: string, sp: string | null, d: number, h: number | null, extra: Partial<CaliperTree> = {}): CaliperTree => ({
  id, plotId: null, speciesCode: sp, diameter: { kind: 'MEASURED', valueCm: d }, measurementHeight: { status: 'NOMINAL' }, totalHeightM: h, ...extra,
});
const INV_IN: CaliperInventoryInput = {
  inventoryRef: { campaign: 'CAMP', stand: 'UG', protocol: 'P@1' }, speciesCatalog: [...TEST_SPECIES],
  design: { kind: 'full_census', inventoriedAreaHa: 0.5, areaBasis: 'HORIZONTAL' },
  threshold: { status: 'DECLARED', valueCm: 7.5, operator: 'GTE', sourceRef: 'P@1' }, nominalMeasurementHeightM: 1.3, classScheme: SCHEME, representativeConvention: null,
  trees: [tr('t1', OAK, 20, 15), tr('t2', OAK, 30, 20), tr('t3', BEECH, 10, null)],
};
const inv = (o: Partial<CaliperInventoryInput> = {}): CaliperResult => computeCaliperInventory({ ...INV_IN, ...o });
const INV = inv();
const asg = (id: string, methodVersionId: string, scope: MethodAssignment['scope'] = { kind: 'ALL_TREES' }, parameters: Record<string, number> = {}): MethodAssignment => ({
  id, scope, methodVersionId, parameters, reason: 'Choix de test motivé', decidedBy: 'utilisateur-test', decidedAt: '2026-10-12',
});
// Lot C : les méthodes synthétiques de ces tests sont qualifiées EXPÉRIMENTALES (simulation) ; aucun profil d'écorce.
const EXP_Q = (methodVersionId: string): MethodQualification => ({
  id: `q-${methodVersionId}`, methodVersionId, level: 'EXPERIMENTAL',
  requirements: Object.fromEntries(['sourceVerified', 'volumeDefinition', 'validityDomain', 'numericalChecks', 'provenanceRights'].map((k) => [k, { satisfied: false, evidence: '' }])) as MethodQualification['requirements'],
  enteredBy: null, verifiedBy: null, qualifiedBy: 'utilisateur-test', qualifiedAt: '2026-10-15', selfVerified: false, note: 'Qualification de test (synthétique)', supersedesId: null,
});
const req = (o: Partial<CubageRequest> = {}): CubageRequest => ({
  label: 'Simulation A', inventory: INV, methods: [V1, V2, TABLE, PARAM], assignments: [asg('a1', 'm-v1')], manualVolumes: [], territoryCode: null, acceptClassRepresentativeDiameter: false,
  qualifications: (o.methods ?? [V1, V2, TABLE, PARAM]).map((m) => EXP_Q(m.id)), barkProfile: null, speciesCategories: {}, ...o,
});
function val(r: CubageResult, metric: 'volume' | 'volume_ha' = 'volume', group: CubageGroup = { kind: 'total' }): number | string {
  if (r.status !== 'COMPUTED') return `INVALID:${r.issues.map((i) => i.code).join(',')}`;
  const row = findCubageRow(r.rows, metric, group);
  if (row === undefined) return 'ABSENT';
  return row.value.status === 'COMPUTED' ? row.value.value : `NE:${row.value.reason}`;
}
function tv(r: CubageResult, id: string): number | string {
  if (r.status !== 'COMPUTED') return 'INVALID';
  const t = r.trees.find((x) => x.treeId === id);
  return t === undefined ? 'ABSENT' : t.status === 'COMPUTED' ? t.volumeM3 : t.status === 'NON_EVALUABLE' ? `NE:${t.reason}` : t.status;
}
const sp = (key: string): GroupKey => ({ kind: 'species', key });
const close = { kind: 'close' as const, relTol: 1e-12 };

describe('5D-D2c.2 — catalogue des méthodes', () => {
  it('CUB-01 méthodes synthétiques cohérentes', () => {
    check({
      id: 'CUB-01', title: 'Structures valides ; tests de la source rejoués ; utilisables (ACTIVE, droits, statut, contenu, tests)', input: ['V1', 'V2', 'TABLE', 'PARAM'],
      expected: { structure: [[], [], [], []], tests: [true, true, true, true], usable: [[], [], [], []] },
      obtained: { structure: [V1, V2, TABLE, PARAM].map((m) => validateMethodStructure(m).map((i) => i.code)), tests: [V1, V2, TABLE, PARAM].map((m) => runMethodTests(m).every((t) => t.pass)), usable: [V1, V2, TABLE, PARAM].map((m) => methodUsabilityReasons(m)) },
    });
  });
  it('CUB-02 conditions d’utilisation', () => {
    const r = (m: Partial<VolumeMethodVersion>) => methodUsabilityReasons({ ...V1, ...m });
    check({
      id: 'CUB-02', title: 'DRAFT, droits inconnus ou refusés, statut non évalué ou transcrit non vérifié, contenu non chargé, sans test, test en échec, sans source : inutilisable', input: 'variantes de V1',
      expected: {
        draft: ['METHOD_NOT_ACTIVE'], rightsUnknown: ['RIGHTS_INSUFFICIENT'], rightsRefused: ['RIGHTS_INSUFFICIENT'], notAssessed: ['SCIENTIFIC_STATUS_INSUFFICIENT'], transcribed: ['SCIENTIFIC_STATUS_INSUFFICIENT'],
        notLoaded: ['METHOD_CONTENT_NOT_LOADED'], noTest: ['METHOD_TESTS_MISSING'], failing: ['METHOD_TEST_FAILED'], noSource: ['SOURCE_MISSING'], validated: [],
      },
      obtained: {
        draft: r({ lifecycle: 'DRAFT' }), rightsUnknown: r({ rights: { status: 'UNKNOWN', diffusion: 'NOT_DIFFUSIBLE', note: '' } }), rightsRefused: r({ rights: { status: 'NOT_GRANTED', diffusion: 'NOT_DIFFUSIBLE', note: '' } }),
        notAssessed: r({ scientific: { status: 'NOT_ASSESSED', note: '' } }), transcribed: r({ scientific: { status: 'TRANSCRIBED_UNVERIFIED', note: '' } }),
        notLoaded: r({ content: { kind: 'NOT_LOADED', reason: 'Table sous droits non transcrite' } }), noTest: r({ tests: [] }),
        failing: r({ tests: [{ inputs: { d: 20 }, expected: 0.5, tolerance: 1e-9, source: 'test' }] }), noSource: r({ sourceDocument: ' ' }), validated: r({ scientific: { status: 'HUMAN_VALIDATED', note: 'relu' } }),
      },
    });
  });
  it('CUB-03 familles particulières', () => {
    const r = (m: Partial<VolumeMethodVersion>) => methodUsabilityReasons({ ...V1, ...m });
    check({
      id: 'CUB-03', title: 'Tarif local du gestionnaire : seulement famille LOCAL_TARIFF et données propres ; cubage de grumes : données absentes ; volume saisi : pas une méthode', input: 'familles',
      expected: { localOk: [], managerNotLocal: ['SCIENTIFIC_STATUS_INSUFFICIENT'], localNotOwn: ['RIGHTS_INSUFFICIENT'], logs: ['LOG_DATA_NOT_AVAILABLE'], manual: ['MANUAL_VOLUME_NOT_A_METHOD'] },
      obtained: {
        localOk: r({ family: 'LOCAL_TARIFF', scientific: { status: 'PROVIDED_BY_MANAGER', note: 'tarif du gestionnaire' } }),
        managerNotLocal: r({ scientific: { status: 'PROVIDED_BY_MANAGER', note: '' } }),
        localNotOwn: r({ family: 'LOCAL_TARIFF', scientific: { status: 'PROVIDED_BY_MANAGER', note: '' }, rights: { status: 'INTERNAL_USE_GRANTED', diffusion: 'INTERNAL_ONLY', note: '' } }),
        logs: r({ family: 'LOG_SCALING' }), manual: r({ family: 'MANUAL_VOLUME' }),
      },
    });
  });
  it('CUB-04 contrôles structurels', () => {
    const s = (m: Partial<VolumeMethodVersion>) => validateMethodStructure({ ...V1, ...m }).map((i) => i.code);
    check({
      id: 'CUB-04', title: 'Domaine absent, unité d’entrée non longueur, variable non déclarée, une entrée attendue, axe inconnu, sans auteur, portée sans justification, unité de sortie non volumique', input: 'variantes',
      expected: [['VALIDITY_DOMAIN_MISSING'], ['METHOD_INPUT_UNIT'], ['EXPR_UNBOUND_VARIABLE'], ['FAMILY_INPUTS_MISMATCH'], ['TABLE_AXIS_UNKNOWN_INPUT'], ['METHOD_AUTHOR_MISSING'], ['TERRITORY_JUSTIFICATION_MISSING'], ['VOLUME_UNIT_INVALID']],
      obtained: [
        s({ validityDomain: {} }), s({ inputs: [{ name: 'd', quantity: 'DBH', unit: 'm2' }] }), s({ content: { kind: 'FORMULA', expression: { var: 'h' } } }),
        s({ inputs: V2.inputs, validityDomain: V2.validityDomain }), validateMethodStructure({ ...TABLE, content: { kind: 'TABLE', axes: [{ input: 'x', classes: [] }], cells: {} } }).map((i) => i.code),
        s({ authorOrBody: '' }), s({ territorialScope: { kind: 'NOT_RESTRICTED_BY_SOURCE', justification: ' ' } }), s({ volumeDefinition: { ...DEF_A, unit: 'm2' } }),
      ],
    });
  });
  it('CUB-05 empreinte de contenu', () => {
    check({
      id: 'CUB-05', title: 'Empreinte de contenu : indépendante du cycle de vie, sensible à la formule et aux droits', input: 'V1',
      expected: { lifecycle: true, formula: false, rights: false },
      obtained: { lifecycle: methodContentHash(V1) === methodContentHash({ ...V1, lifecycle: 'ARCHIVED' }), formula: methodContentHash(V1) === methodContentHash({ ...V1, content: { kind: 'FORMULA', expression: { fn: 'div', args: [d2, { literal: 999 }] } } }), rights: methodContentHash(V1) === methodContentHash({ ...V1, rights: { ...V1.rights, status: 'UNKNOWN' } }) },
    });
  });
});

describe('5D-D2c.3 — calcul', () => {
  it('CUB-10 calcul complet', () => {
    const r = computeCubage(req());
    check({
      id: 'CUB-10', title: 'V1 sur tous les arbres : 0,4 + 0,9 + 0,1 = 1,4 m³ ; 2,8 m³/ha (plein 0,5 ha) ; chêne 1,3 ; hêtre 0,1 ; classes C10 0,1, C20 0,4, C30 0,9', input: INV_IN.trees,
      expected: { t1: 0.4, total: 1.4, ha: 2.8, oak: 1.3, beech: 0.1, c10: 0.1, c20: 0.4, c30: 0.9, synthetic: true, used: ['SYNTH_ONE_ENTRY@1'] },
      obtained: {
        t1: tv(r, 't1'), total: val(r), ha: val(r, 'volume_ha'), oak: val(r, 'volume', sp(OAK)), beech: val(r, 'volume', sp(BEECH)), c10: val(r, 'volume', { kind: 'class', code: 'C10' }), c20: val(r, 'volume', { kind: 'class', code: 'C20' }), c30: val(r, 'volume', { kind: 'class', code: 'C30' }),
        synthetic: r.status === 'COMPUTED' && r.synthetic, used: r.status === 'COMPUTED' ? r.methodsUsed.map((m) => m.ref) : [],
      },
      compare: close,
    });
  });
  it('CUB-11 aucun choix', () => {
    const r = computeCubage(req({ assignments: [], methods: [V1] }));
    check({ id: 'CUB-11', title: 'Une seule méthode au catalogue mais aucun choix : jamais de sélection implicite', input: { methods: ['V1'], assignments: [] }, expected: { t1: 'NE:NO_METHOD_SELECTED', total: 'NE:TREE_VOLUMES_NON_EVALUABLE' }, obtained: { t1: tv(r, 't1'), total: val(r) } });
  });
  it('CUB-12 choix ambigus', () => {
    const r = computeCubage(req({ assignments: [asg('a1', 'm-v1'), asg('a2', 'm-v1', { kind: 'SPECIES', codes: [OAK] })] }));
    check({ id: 'CUB-12', title: 'Choix « tous les arbres » et « chêne » simultanés : aucune préséance implicite', input: ['ALL_TREES', 'SPECIES chêne'], expected: { t1: 'NE:SELECTION_AMBIGUOUS', t3: 0.1 }, obtained: { t1: tv(r, 't1'), t3: tv(r, 't3') }, compare: close });
  });
  it('CUB-13 tarif incompatible avec l’essence', () => {
    const oakOnly: VolumeMethodVersion = { ...V1, id: 'm-oak', speciesScope: [OAK] };
    const r = computeCubage(req({ methods: [oakOnly], assignments: [asg('a1', 'm-oak')] }));
    check({ id: 'CUB-13', title: 'Méthode réservée au chêne appliquée au hêtre : NON_EVALUABLE ; chêne calculé ; total non évaluable', input: { speciesScope: [OAK] }, expected: { t3: 'NE:SPECIES_NOT_COVERED_BY_METHOD', oak: 1.3, total: 'NE:TREE_VOLUMES_NON_EVALUABLE' }, obtained: { t3: tv(r, 't3'), oak: val(r, 'volume', sp(OAK)), total: val(r) }, compare: close });
  });
  it('CUB-14 diamètre hors domaine', () => {
    const r = computeCubage(req({ inventory: inv({ trees: [tr('big', OAK, 90, 30)] }) }));
    check({ id: 'CUB-14', title: 'Diamètre 90 cm, domaine [10 ; 80] : aucune extrapolation', input: { d: 90 }, expected: 'NE:OUT_OF_VALIDITY_DOMAIN', obtained: tv(r, 'big') });
  });
  it('CUB-15 hauteur requise non mesurée, hauteur hors domaine', () => {
    const r = computeCubage(req({ assignments: [asg('a1', 'm-v2')] }));
    const tall = computeCubage(req({ inventory: inv({ trees: [tr('x', OAK, 20, 45)] }), assignments: [asg('a1', 'm-v2')] }));
    check({ id: 'CUB-15', title: 'Tarif à deux entrées : hêtre sans hauteur → NON_EVALUABLE (jamais estimée) ; hauteur 45 m hors domaine', input: 'V2', expected: { t1: 0.2, t3: 'NE:HEIGHT_REQUIRED_NOT_MEASURED', tall: 'NE:OUT_OF_VALIDITY_DOMAIN' }, obtained: { t1: tv(r, 't1'), t3: tv(r, 't3'), tall: tv(tall, 'x') }, compare: close });
  });
  it('CUB-16 source scientifique ou droits insuffisants au calcul', () => {
    const rights: VolumeMethodVersion = { ...V1, id: 'm-r', rights: { status: 'UNKNOWN', diffusion: 'NOT_DIFFUSIBLE', note: '' } };
    const sci: VolumeMethodVersion = { ...V1, id: 'm-s', scientific: { status: 'NOT_ASSESSED', note: '' } };
    const draft: VolumeMethodVersion = { ...V1, id: 'm-d', lifecycle: 'DRAFT' };
    const one = (m: VolumeMethodVersion) => tv(computeCubage(req({ methods: [m], assignments: [asg('a', m.id)] })), 't1');
    check({ id: 'CUB-16', title: 'Même choisie, une méthode aux droits inconnus, non évaluée ou DRAFT ne calcule rien', input: 'variantes', expected: ['NE:RIGHTS_INSUFFICIENT', 'NE:SCIENTIFIC_STATUS_INSUFFICIENT', 'NE:METHOD_NOT_ACTIVE'], obtained: [one(rights), one(sci), one(draft)] });
  });
  it('CUB-17 portée territoriale', () => {
    const terr: VolumeMethodVersion = { ...V1, id: 'm-t', territorialScope: { kind: 'TERRITORIES', codes: ['R1'], justification: 'Test' } };
    const one = (territoryCode: string | null) => tv(computeCubage(req({ methods: [terr], assignments: [asg('a', 'm-t')], territoryCode })), 't1');
    check({ id: 'CUB-17', title: 'Territoire inconnu ou non couvert : NON_EVALUABLE ; couvert : calculé', input: ['∅', 'R2', 'R1'], expected: ['NE:TERRITORY_UNKNOWN', 'NE:TERRITORY_NOT_COVERED', 0.4], obtained: [one(null), one('R2'), one('R1')], compare: close });
  });
  it('CUB-18 paramètre de choix (numéro de tarif)', () => {
    const miss = computeCubage(req({ assignments: [asg('a', 'm-par')] }));
    const ok = computeCubage(req({ assignments: [asg('a', 'm-par', { kind: 'ALL_TREES' }, { tariff_number: 2 })] }));
    check({ id: 'CUB-18', title: 'Numéro de tarif non fourni : NON_EVALUABLE ; n = 2 : 2·400/10 = 80 dm³ = 0,08 m³', input: { tariff_number: 2 }, expected: { miss: 'NE:SELECTION_PARAMETER_MISSING', ok: 0.08 }, obtained: { miss: tv(miss, 't1'), ok: tv(ok, 't1') }, compare: close });
  });
  it('CUB-19 table de cubage', () => {
    const r = computeCubage(req({ assignments: [asg('a', 'm-tab')] }));
    const hole: VolumeMethodVersion = { ...TABLE, id: 'm-hole', content: { kind: 'TABLE', axes: (TABLE.content as { axes: readonly TableAxis[] }).axes, cells: { B: 0.9 } }, tests: [{ inputs: { d: 30 }, expected: 0.9, tolerance: 0, source: 't' }] };
    const h = computeCubage(req({ methods: [hole], assignments: [asg('a', 'm-hole')] }));
    check({ id: 'CUB-19', title: 'Table : 20 → A 0,3 ; 30 → B 0,9 ; 10 → A 0,3 ; cellule absente : NON_EVALUABLE (aucune interpolation)', input: 'TABLE', expected: { t1: 0.3, t2: 0.9, t3: 0.3, hole: 'NE:TABLE_CELL_MISSING' }, obtained: { t1: tv(r, 't1'), t2: tv(r, 't2'), t3: tv(r, 't3'), hole: tv(h, 't1') }, compare: close });
  });
  it('CUB-20 diamètre réel ou classe', () => {
    const scheme = SCHEME;
    const clsTree: CaliperTree = { id: 'c', plotId: null, speciesCode: OAK, diameter: { kind: 'CLASS_READING', classCode: 'C20' }, measurementHeight: { status: 'NOMINAL' }, totalHeightM: null };
    const noConv = computeCubage(req({ inventory: inv({ trees: [clsTree] }) }));
    const conv = inv({ trees: [clsTree], classScheme: scheme, representativeConvention: { ref: 'CONV@1', status: 'ACTIVE', schemeCode: 'SYNTH', representativeCm: { C10: 12.5, C20: 22.5, C30: 32.5 } } });
    const refused = computeCubage(req({ inventory: conv }));
    const accepted = computeCubage(req({ inventory: conv, acceptClassRepresentativeDiameter: true }));
    const row = accepted.status === 'COMPUTED' ? accepted.trees[0] : undefined;
    check({
      id: 'CUB-20', title: 'Classe lue : jamais cubée comme une mesure ; diamètre représentatif seulement si convention ACTIVE ET acceptation explicite, résultat marqué approximation', input: clsTree,
      expected: { noConv: 'NE:CLASS_READING_NOT_A_MEASURE', refused: 'NE:CLASS_REPRESENTATIVE_NOT_ACCEPTED', accepted: (22.5 * 22.5) / 1000, approx: true },
      obtained: { noConv: tv(noConv, 'c'), refused: tv(refused, 'c'), accepted: tv(accepted, 'c'), approx: row?.status === 'COMPUTED' ? row.approximation : null },
      compare: close,
    });
  });
  it('CUB-21 volumes saisis manuellement', () => {
    const mv = (o: Partial<ManualVolume> = {}): ManualVolume => ({ treeId: 't3', value: 120, definition: { ...DEF_A, unit: 'dm3' }, enteredBy: 'gestionnaire-test', enteredAt: '2026-10-12', note: 'Cubé au sol (test)', ...o });
    const oakOnly = asg('a1', 'm-v1', { kind: 'SPECIES', codes: [OAK] });
    const ok = computeCubage(req({ assignments: [oakOnly], manualVolumes: [mv()] }));
    const conflict = computeCubage(req({ manualVolumes: [mv()] }));
    const otherDef = computeCubage(req({ assignments: [oakOnly], manualVolumes: [mv({ definition: DEF_B })] }));
    const t3 = ok.status === 'COMPUTED' ? ok.trees.find((t) => t.treeId === 't3') : undefined;
    check({
      id: 'CUB-21', title: 'Volume saisi (120 dm³) identifié MANUAL ; jamais combiné à un choix de méthode pour le même arbre ; définition différente : total non évaluable', input: mv(),
      expected: { t3: 0.12, origin: 'MANUAL', total: 1.42, conflict: 'NE:MANUAL_AND_METHOD_CONFLICT', otherDef: 'NE:VOLUME_DEFINITIONS_HETEROGENEOUS', warn: true },
      obtained: { t3: tv(ok, 't3'), origin: t3?.status === 'COMPUTED' ? t3.origin : null, total: val(ok), conflict: tv(conflict, 't3'), otherDef: val(otherDef), warn: ok.status === 'COMPUTED' && ok.issues.some((i) => i.code === 'MANUAL_VOLUMES_USED') },
      compare: close,
    });
  });
  it('CUB-22 définitions hétérogènes', () => {
    const r = computeCubage(req({ assignments: [asg('a1', 'm-v1', { kind: 'SPECIES', codes: [OAK] }), asg('a2', 'm-tab', { kind: 'SPECIES', codes: [BEECH] })] }));
    check({ id: 'CUB-22', title: 'Chêne en volume A, hêtre en volume B : par essence calculé, total NON_EVALUABLE (jamais additionnés)', input: 'deux définitions', expected: { oak: 1.3, beech: 0.3, total: 'NE:VOLUME_DEFINITIONS_HETEROGENEOUS' }, obtained: { oak: val(r, 'volume', sp(OAK)), beech: val(r, 'volume', sp(BEECH)), total: val(r) }, compare: close });
  });
  it('CUB-23 volume à l’hectare et seuil', () => {
    const noTh = computeCubage(req({ inventory: inv({ threshold: { status: 'UNDECLARED' } }) }));
    const below = computeCubage(req({ inventory: inv({ trees: [...INV_IN.trees, tr('small', OAK, 7, null)] }) }));
    check({
      id: 'CUB-23', title: 'Sans seuil : total calculé, volume/ha NON_EVALUABLE ; arbre sous le seuil hors population, non cubé', input: 'variantes',
      expected: { total: 1.4, ha: 'NE:THRESHOLD_UNDECLARED', small: 'OUT_OF_POPULATION', belowTotal: 1.4 },
      obtained: { total: val(noTh), ha: val(noTh, 'volume_ha'), small: tv(below, 'small'), belowTotal: val(below) },
      compare: close,
    });
  });
  it('CUB-24 placettes : estimateur de l’inventaire réutilisé', () => {
    const RATIO: EstimatorStructure = { kind: 'area_weighted', weighting: 'plot_area', emptyPlots: 'include_as_zero', nEstimator: 'ratio_estimator', gEstimator: 'ratio_estimator', distributionEstimator: 'ratio_estimator', standardError: 'srs_between_plots', finitePopulationCorrection: { applied: false }, stratification: { kind: 'none' } };
    const p = inv({
      design: { kind: 'fixed_area_plot', estimator: { ref: 'RATIO@1', structure: RATIO }, plots: [{ id: 'P1', areaHa: 0.1, areaBasis: 'HORIZONTAL' }, { id: 'P2', areaHa: 0.1, areaBasis: 'HORIZONTAL' }, { id: 'P3', areaHa: 0.05, areaBasis: 'HORIZONTAL' }] },
      trees: [tr('t1', OAK, 20, 15, { plotId: 'P1' }), tr('t2', OAK, 30, 20, { plotId: 'P1' }), tr('t3', BEECH, 10, null, { plotId: 'P2' })],
    });
    const r = computeCubage(req({ inventory: p }));
    check({ id: 'CUB-24', title: 'Rapport Σv/Σa = 1,4/0,25 = 5,6 m³/ha ; placette vide comptée à zéro', input: 'placettes', expected: 5.6, obtained: val(r, 'volume_ha'), compare: close });
  });
  it('CUB-25 volume par produit', () => {
    check({ id: 'CUB-25', title: 'Aucune règle de classement ni de découpe : volume par produit NON_EVALUABLE', input: '—', expected: 'NE:PRODUCT_RULES_NOT_DEFINED', obtained: val(computeCubage(req()), 'volume', { kind: 'product', code: 'ANY' }) });
  });
  it('CUB-26 requêtes invalides', () => {
    const v = (o: Partial<CubageRequest>) => val(computeCubage(req(o)));
    check({
      id: 'CUB-26', title: 'Choix sans motif, méthode hors catalogue, arbre inconnu dans un groupe, volume saisi sans note, inventaire invalide : refus', input: 'variantes',
      expected: ['INVALID:ASSIGNMENT_REASON_MISSING', 'INVALID:ASSIGNMENT_METHOD_UNKNOWN', 'INVALID:ASSIGNMENT_TREE_UNKNOWN', 'INVALID:MANUAL_VOLUME_PROVENANCE_MISSING', 'INVALID:INVENTORY_NOT_COMPUTED'],
      obtained: [
        v({ assignments: [{ ...asg('a', 'm-v1'), reason: ' ' }] }), v({ assignments: [asg('a', 'm-xx')] }), v({ assignments: [asg('a', 'm-v1', { kind: 'TREE_GROUP', code: 'G', treeIds: ['zz'] })] }),
        v({ manualVolumes: [{ treeId: 't1', value: 1, definition: DEF_A, enteredBy: 'u', enteredAt: '2026-10-12', note: '' }] }), v({ inventory: inv({ trees: [tr('x', OAK, -1, null)] }) }),
      ],
    });
  });
});

describe('5D-D2c.3 — comparaison, traçabilité, reproductibilité', () => {
  const A = computeCubage(req());
  const B = computeCubage(req({ label: 'Simulation B', assignments: [asg('b1', 'm-v2', { kind: 'SPECIES', codes: [OAK] }), asg('b2', 'm-v1', { kind: 'SPECIES', codes: [BEECH] })] }));
  const C = computeCubage(req({ label: 'Simulation C', assignments: [asg('c1', 'm-tab')] }));
  it('CUB-30 deux tarifs comparables', () => {
    const cmp = compareCubage(A, B);
    const total = cmp.status === 'COMPUTED' ? cmp.rows.find((x) => x.metric === 'volume' && x.group.kind === 'total') : undefined;
    const oak = cmp.status === 'COMPUTED' ? cmp.rows.find((x) => x.metric === 'volume' && x.group.kind === 'species' && x.group.key === OAK) : undefined;
    check({
      id: 'CUB-30', title: 'A (V1) contre B (V2 chêne, V1 hêtre), même définition : total 1,4 → 0,9 (écart −0,5 ; −0,5/1,4) ; chêne 1,3 → 0,8', input: ['A', 'B'],
      expected: { status: 'COMPARABLE', ref: 1.4, cand: 0.9, abs: -0.5, rel: -0.5 / 1.4, oakAbs: -0.5 },
      obtained: { status: total?.status, ref: total?.status === 'COMPARABLE' ? total.reference : null, cand: total?.status === 'COMPARABLE' ? total.candidate : null, abs: total?.status === 'COMPARABLE' ? total.absoluteDifference : null, rel: total?.status === 'COMPARABLE' ? total.relativeDifference : null, oakAbs: oak?.status === 'COMPARABLE' ? oak.absoluteDifference : null },
      compare: { kind: 'close', relTol: 1e-9 },
    });
  });
  it('CUB-31 deux tarifs non comparables', () => {
    const cmp = compareCubage(A, C);
    const total = cmp.status === 'COMPUTED' ? cmp.rows.find((x) => x.metric === 'volume' && x.group.kind === 'total') : undefined;
    check({
      id: 'CUB-31', title: 'Bois fort tige contre volume total aérien : restitués côte à côte, aucun écart calculé', input: ['A', 'C'],
      expected: { status: 'NOT_COMPARABLE', reason: 'VOLUME_DEFINITIONS_DIFFER', a: 1.4, c: 1.5 },
      obtained: { status: total?.status, reason: total?.status === 'NOT_COMPARABLE' ? total.reason : null, a: total?.status === 'NOT_COMPARABLE' && total.reference?.status === 'COMPUTED' ? total.reference.value : null, c: total?.status === 'NOT_COMPARABLE' && total.candidate?.status === 'COMPUTED' ? total.candidate.value : null },
      compare: close,
    });
  });
  it('CUB-32 inventaires différents', () => {
    const other = computeCubage(req({ inventory: inv({ trees: [tr('t1', OAK, 21, 15)] }) }));
    check({ id: 'CUB-32', title: 'Deux inventaires différents : comparaison refusée', input: '—', expected: { status: 'NOT_COMPARABLE', reason: 'DIFFERENT_INVENTORY_INPUTS' }, obtained: compareCubage(A, other) });
  });
  it('CUB-33 changement de tarif : mesures conservées', () => {
    const snapshot = JSON.stringify(INV);
    computeCubage(req({ assignments: [asg('x', 'm-tab')] }));
    const same = A.status === 'COMPUTED' && C.status === 'COMPUTED' && A.inventoryInputsHash === C.inventoryInputsHash;
    const diff = A.status === 'COMPUTED' && C.status === 'COMPUTED' && A.inputsHash !== C.inputsHash;
    check({ id: 'CUB-33', title: 'Changer de méthode ne modifie ni l’inventaire ni ses mesures ; même empreinte d’inventaire, empreinte de cubage différente', input: '—', expected: { unchanged: true, sameInventory: true, differentCubage: true }, obtained: { unchanged: JSON.stringify(INV) === snapshot, sameInventory: same, differentCubage: diff } });
  });
  it('CUB-34 reproductibilité', () => {
    const again = computeCubage(req());
    const otherAuthor = computeCubage(req({ assignments: [{ ...asg('a1', 'm-v1'), decidedBy: 'autre', decidedAt: '2027-01-01', reason: 'autre motif' }] }));
    const param = computeCubage(req({ assignments: [asg('a1', 'm-v1', { kind: 'ALL_TREES' }, { x: 1 })] }));
    const h = (r: CubageResult) => (r.status === 'COMPUTED' ? r.inputsHash : r.status);
    check({
      id: 'CUB-34', title: 'Mêmes paramètres → même empreinte et mêmes résultats ; auteur, date, motif hors empreinte ; paramètre modifié → empreinte différente', input: '—',
      expected: { same: true, rows: true, author: true, param: false }, obtained: { same: h(A) === h(again), rows: JSON.stringify(A) === JSON.stringify(again), author: h(A) === h(otherAuthor), param: h(A) === h(param) },
    });
  });
  it('CUB-35 traçabilité du résultat', () => {
    const row = A.status === 'COMPUTED' ? findCubageRow(A.rows, 'volume', { kind: 'total' }) : undefined;
    check({
      id: 'CUB-35', title: 'Le résultat conserve méthode, version, empreinte de contenu, statuts et définition du volume', input: '—',
      expected: { refs: ['SYNTH_ONE_ENTRY@1'], hash: methodContentHash(V1), sci: 'SYNTHETIC_TEST_ONLY', def: 'BOIS_FORT_TIGE|OVER_BARK|DIAMETER:7' },
      obtained: { refs: row?.value.status === 'COMPUTED' ? row.value.methodRefs : null, hash: A.status === 'COMPUTED' ? A.methodsUsed[0]?.contentHash : null, sci: A.status === 'COMPUTED' ? A.methodsUsed[0]?.scientificStatus : null, def: row?.value.status === 'COMPUTED' ? row.value.definitionKey : null },
    });
  });
  it('CUB-36 aucun tarif ni coefficient codé', () => {
    const dir = join(import.meta.dirname, '..', 'src');
    const src = readdirSync(dir).map((f) => readFileSync(join(dir, f), 'utf8')).join('\n');
    const found = [/Schaeffer/i, /Algan/i, /Chaud[ée]/i, /\b\d+\.\d+\b/, /literal\s*:/, /selectTariff/].filter((re) => re.test(src)).map(String);
    check({ id: 'CUB-36', title: 'Sources : aucune méthode réelle, aucun coefficient décimal, aucune formule littérale, aucune sélection automatique', input: 'src/*.ts', expected: [], obtained: found });
  });
});
