/**
 * 5D-D2c lot D — tests LD-* (cubage) : mesures supplémentaires Q-T3 (hauteur de découpe ou
 * marchande, circonférence réellement mesurée, décroissance métrique) et provenance des mesures (mesurée, estimée, calculée,
 * importée).
 *
 * Toutes les méthodes sont FICTIVES (préfixe FICTIF, document « FIXTURE-FICTIVE ») : formules écrites à la main
 * (v = d²·hc/100 000, v = c²/100 000, v = d·dmm/1000) sans aucune valeur sylvicole ; elles n'existent qu'en mémoire, le temps
 * du test. Aucun tarif réel, aucun seuil, aucune conversion d'écorce.
 */
import { describe, it, check, TEST_SPECIES } from '@foret/testing';
import {
  computeCaliperInventory,
  type CaliperInventoryInput, type CaliperTree, type SupplementaryMeasurements,
} from '@foret/caliper-inventory';
import {
  computeCubage, validateMethodStructure,
  type CampaignBarkProfile, type CubageRequest, type CubageResult, type MethodInput, type MethodQualification, type VolumeMethodVersion,
} from '@foret/cubage';

const OAK = 'quercus_petraea';
const CAT = { [OAK]: 'broadleaf' } as const;
const v = (name: string) => ({ var: name });
const mul = (...args: unknown[]) => ({ fn: 'mul' as const, args }) as never;
const div = (a: unknown, b: number) => ({ fn: 'div' as const, args: [a, { literal: b }] }) as never;

const BASE: Omit<VolumeMethodVersion, 'id' | 'methodCode' | 'name' | 'family' | 'inputs' | 'validityDomain' | 'content' | 'tests'> = {
  version: 1, authorOrBody: 'Jeu de test', sourceDocument: 'FIXTURE-FICTIVE (test, aucune source réelle)', sourceEdition: null, sourceDate: null, lifecycle: 'ACTIVE',
  rights: { status: 'OWN_DATA', diffusion: 'INTERNAL_ONLY', note: 'Données de test' }, scientific: { status: 'SOURCE_VERIFIED', note: 'Fictif : « vérifié » pour le test seulement' },
  speciesScope: [OAK], territorialScope: { kind: 'NOT_RESTRICTED_BY_SOURCE', justification: 'Test' }, siteConditionLimits: null,
  volumeDefinition: { kind: 'BOIS_FORT_TIGE', sourceLabel: 'Volume fictif (test)', bark: 'OVER_BARK', topCut: { kind: 'DIAMETER', valueCm: 7 }, unit: 'm3' },
  scientificRounding: { status: 'NONE_PRESCRIBED', sourceLocator: 'fixture, § aucun arrondi' },
};
const HC: MethodInput = { name: 'hc', quantity: 'CUT_HEIGHT', unit: 'm', cut: { kind: 'TOP_DIAMETER', valueCm: 7 } };
/** Fictif : v = d² · hc / 100 000 (hauteur de découpe à 7 cm fin bout). */
const CUT = (hc: MethodInput = HC): VolumeMethodVersion => ({
  ...BASE, id: 'm-cut', methodCode: 'FICTIF_DECOUPE', name: 'Méthode fictive à hauteur de découpe (test)', family: 'TWO_ENTRY_TARIFF',
  inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }, hc], validityDomain: { d: { min: 10, max: 80 }, hc: { min: 1, max: 40 } },
  content: { kind: 'FORMULA', expression: div(mul(v('d'), v('d'), v(hc.name)), 100000) },
  tests: [{ inputs: { d: 20, hc: 10 }, expected: 0.04, tolerance: 1e-12, source: 'calcul à la main' }, { inputs: { d: 30, hc: 10 }, expected: 0.09, tolerance: 1e-12, source: 'calcul à la main' },
    { inputs: { d: 40, hc: 5 }, expected: 0.08, tolerance: 1e-12, source: 'calcul à la main' }],
});
/** Fictif : v = c² / 100 000, circonférence exigée à 1,30 m par la « source » fictive. */
const CIRC: VolumeMethodVersion = {
  ...BASE, id: 'm-circ', methodCode: 'FICTIF_CIRCONFERENCE', name: 'Méthode fictive à la circonférence (test)', family: 'ONE_ENTRY_TARIFF',
  inputs: [{ name: 'c', quantity: 'CIRCUMFERENCE', unit: 'cm', referenceHeightM: 1.3 }], validityDomain: { c: { min: 30, max: 300 } },
  content: { kind: 'FORMULA', expression: div(mul(v('c'), v('c')), 100000) },
  tests: [{ inputs: { c: 100 }, expected: 0.1, tolerance: 1e-12, source: 'calcul à la main' }, { inputs: { c: 150 }, expected: 0.225, tolerance: 1e-12, source: 'calcul à la main' },
    { inputs: { c: 200 }, expected: 0.4, tolerance: 1e-12, source: 'calcul à la main' }],
};
/**
 * Fictif : v = d · dmm / k, la DMM étant exprimée dans les unités de la méthode : cm/m (k = 1000), mm/m (k = 10 000) ou
 * cm/cm (k = 10). Les trois variantes donnent le même volume pour la même DMM relevée (1 cm/m = 10 mm/m = 0,01 cm/cm).
 */
const DMM = (unit: 'cm' | 'mm' = 'cm', perUnit: 'm' | 'cm' = 'm'): VolumeMethodVersion => {
  const f = unit === 'mm' ? 10 : perUnit === 'cm' ? 0.01 : 1;   // valeur dans les unités de la méthode pour 1 cm/m
  const k = 1000 * f;
  const t = (d: number, cmPerM: number, expected: number) => ({ inputs: { d, dmm: Number((cmPerM * f).toFixed(6)) }, expected, tolerance: 1e-12, source: 'calcul à la main' });
  return {
    ...BASE, id: `m-dmm-${unit}-${perUnit}`, methodCode: `FICTIF_DMM_${unit.toUpperCase()}_${perUnit.toUpperCase()}`, name: 'Méthode fictive à la décroissance métrique (test)', family: 'TWO_ENTRY_TARIFF',
    inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }, { name: 'dmm', quantity: 'DMM', unit, perUnit }],
    validityDomain: { d: { min: 10, max: 80 }, dmm: { min: 0, max: 5 * f } },
    content: { kind: 'FORMULA', expression: div(mul(v('d'), v('dmm')), k) },
    tests: [t(20, 1, 0.02), t(30, 2, 0.06), t(40, 1.5, 0.06)],
  };
};
/** Fictif : v = d² · h / 100 000, hauteur totale à provenance restreinte par la « source ». */
const HTOT = (accepted?: MethodInput['acceptedProvenance']): VolumeMethodVersion => ({
  ...BASE, id: 'm-htot', methodCode: 'FICTIF_HAUTEUR_TOTALE', name: 'Méthode fictive à hauteur totale (test)', family: 'TWO_ENTRY_TARIFF',
  inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }, accepted === undefined ? { name: 'h', quantity: 'TOTAL_HEIGHT', unit: 'm' } : { name: 'h', quantity: 'TOTAL_HEIGHT', unit: 'm', acceptedProvenance: accepted }],
  validityDomain: { d: { min: 10, max: 80 }, h: { min: 1, max: 50 } },
  content: { kind: 'FORMULA', expression: div(mul(v('d'), v('d'), v('h')), 100000) },
  tests: [{ inputs: { d: 20, h: 10 }, expected: 0.04, tolerance: 1e-12, source: 'calcul à la main' }, { inputs: { d: 30, h: 10 }, expected: 0.09, tolerance: 1e-12, source: 'calcul à la main' },
    { inputs: { d: 40, h: 5 }, expected: 0.08, tolerance: 1e-12, source: 'calcul à la main' }],
});

const REQS: MethodQualification['requirements'] = Object.fromEntries(
  ['sourceVerified', 'volumeDefinition', 'validityDomain', 'numericalChecks', 'provenanceRights'].map((k) => [k, { satisfied: true, evidence: `preuve de test ${k}` }]),
) as MethodQualification['requirements'];
const QV = (methodVersionId: string): MethodQualification => ({
  id: `q-${methodVersionId}`, methodVersionId, level: 'VALIDE', requirements: REQS, enteredBy: 'saisie-test', verifiedBy: 'verif-test',
  qualifiedBy: 'qualif-test', qualifiedAt: '2026-12-07', selfVerified: false, note: 'Qualification de test', supersedesId: null,
});
const IGN: CampaignBarkProfile = { choiceRef: 'choix-1', profileCode: 'BARK_IGN', profileVersion: 1, kind: 'IGN', broadleaf: 'OVER_BARK', conifer: 'OVER_BARK', speciesExceptions: {} };

const FIELD = { provenance: 'FIELD_MEASURED' as const, method: null, sourceRef: null };
const tr = (id: string, d: number, extra: Partial<CaliperTree> = {}): CaliperTree => ({
  id, plotId: null, speciesCode: OAK, diameter: { kind: 'MEASURED', valueCm: d }, measurementHeight: { status: 'NOMINAL' }, totalHeightM: null, ...extra,
});
const sup = (s: SupplementaryMeasurements): Partial<CaliperTree> => ({ supplementary: s });
const INV_IN: CaliperInventoryInput = {
  inventoryRef: { campaign: 'CAMP-LD', stand: 'UG', protocol: 'P@1' }, speciesCatalog: [...TEST_SPECIES],
  design: { kind: 'full_census', inventoriedAreaHa: 0.5, areaBasis: 'HORIZONTAL' },
  threshold: { status: 'DECLARED', valueCm: 10, operator: 'GTE', sourceRef: 'P@1' }, nominalMeasurementHeightM: 1.3, classScheme: null, representativeConvention: null,
  trees: [tr('t1', 20, sup({ cutHeight: { valueM: 10, cut: { kind: 'TOP_DIAMETER', valueCm: 7 }, ...FIELD } }))],
};
const inv = (trees: readonly CaliperTree[], o: Partial<CaliperInventoryInput> = {}) => computeCaliperInventory({ ...INV_IN, ...o, trees });
const req = (m: VolumeMethodVersion, trees: readonly CaliperTree[], o: Partial<CubageRequest> = {}): CubageRequest => ({
  label: 'Lot D', inventory: inv(trees), methods: [m], manualVolumes: [], territoryCode: null, acceptClassRepresentativeDiameter: false,
  assignments: [{ id: 'a1', scope: { kind: 'ALL_TREES' }, methodVersionId: m.id, parameters: {}, reason: 'Choix explicite de test', decidedBy: 'gestionnaire-test', decidedAt: '2026-12-07' }],
  qualifications: [QV(m.id)], barkProfile: IGN, speciesCategories: CAT, ...o,
});
const tv = (r: CubageResult, id: string): number | string => {
  if (r.status !== 'COMPUTED') return `INVALID:${r.issues.map((i) => i.code).join(',')}`;
  const t = r.trees.find((x) => x.treeId === id);
  return t === undefined ? 'ABSENT' : t.status === 'COMPUTED' ? Number(t.volumeM3.toFixed(12)) : t.status === 'NON_EVALUABLE' ? `NE:${t.reason}` : t.status;
};
const prov = (r: CubageResult, id: string) => {
  const t = r.status === 'COMPUTED' ? r.trees.find((x) => x.treeId === id) : undefined;
  return t?.status === 'COMPUTED' ? t.inputProvenance : null;
};
const issue = (r: CubageResult, code: string) => r.status === 'COMPUTED' && r.issues.some((i) => i.code === code);

describe('5D-D2c lot D — Q-T3 hauteur de découpe ou marchande', () => {
  it('LD-01 hauteur de découpe mesurée : calculée, provenance tracée', () => {
    const r = computeCubage(req(CUT(), INV_IN.trees));
    check({ id: 'LD-01', title: 'Méthode à hauteur de découpe (7 cm fin bout) : v = 20² × 10 / 100 000 = 0,04 m³ ; provenance FIELD_MEASURED ; aucun signalement de provenance', input: 'hc = 10 m, terrain',
      expected: { t1: 0.04, prov: { hc: 'FIELD_MEASURED' }, warn: false, structure: [] },
      obtained: { t1: tv(r, 't1'), prov: prov(r, 't1'), warn: issue(r, 'INPUTS_NOT_FIELD_MEASURED'), structure: validateMethodStructure(CUT()).map((i) => i.code) } });
  });
  it('LD-02 donnée absente : facultative à l’inventaire, obligatoire pour la seule méthode qui l’exige', () => {
    const trees = [tr('t1', 20)];
    const i = inv(trees);
    const r = computeCubage(req(CUT(), trees));
    const htot = computeCubage(req(HTOT(), [tr('t1', 20, { totalHeightM: 10 })]));
    check({ id: 'LD-02', title: 'Sans hauteur de découpe : inventaire calculé normalement ; arbre non cubable par la méthode qui l’exige (motif), aucun zéro ; une autre méthode n’en a pas besoin', input: 'aucune donnée Q-T3',
      expected: { inventory: 'COMPUTED', t1: 'NE:CUT_HEIGHT_REQUIRED_NOT_MEASURED', other: 0.04 },
      obtained: { inventory: i.status, t1: tv(r, 't1'), other: tv(htot, 't1') } });
  });
  it('LD-03 définition de découpe différente : jamais d’équivalence supposée', () => {
    const t5 = [tr('t1', 20, sup({ cutHeight: { valueM: 10, cut: { kind: 'TOP_DIAMETER', valueCm: 5 }, ...FIELD } }))];
    const desc = [tr('t1', 20, sup({ cutHeight: { valueM: 10, cut: { kind: 'DESCRIBED', description: 'Hauteur marchande (usage local)' }, ...FIELD } }))];
    const descMethod = CUT({ ...HC, cut: { kind: 'DESCRIBED', description: 'Hauteur marchande (usage local)' } });
    check({ id: 'LD-03', title: 'Découpe 5 cm relevée pour une méthode à 7 cm ; critère écrit pour une méthode au diamètre : refusés ; même critère écrit : accepté', input: 'découpes',
      expected: { d5: 'NE:CUT_DEFINITION_MISMATCH', described: 'NE:CUT_DEFINITION_MISMATCH', sameText: 0.04 },
      obtained: { d5: tv(computeCubage(req(CUT(), t5)), 't1'), described: tv(computeCubage(req(CUT(), desc)), 't1'), sameText: tv(computeCubage(req(descMethod, desc)), 't1') } });
  });
});

describe('5D-D2c lot D — Q-T3 provenance des mesures', () => {
  it('LD-04 provenance restreinte par la source', () => {
    const m = CUT({ ...HC, acceptedProvenance: ['FIELD_MEASURED'] });
    const est = [tr('t1', 20, sup({ cutHeight: { valueM: 10, cut: { kind: 'TOP_DIAMETER', valueCm: 7 }, provenance: 'ESTIMATED', method: 'Estimation visuelle (test)', sourceRef: null } }))];
    check({ id: 'LD-04', title: 'La source n’admet que des hauteurs mesurées : hauteur estimée refusée avec motif ; hauteur mesurée acceptée', input: 'acceptedProvenance = FIELD_MEASURED',
      expected: { estimated: 'NE:INPUT_PROVENANCE_NOT_ACCEPTED', field: 0.04 },
      obtained: { estimated: tv(computeCubage(req(m, est)), 't1'), field: tv(computeCubage(req(m, INV_IN.trees)), 't1') } });
  });
  it('LD-05 provenance non restreinte : calculée, tracée et signalée', () => {
    const est = [tr('t1', 20, sup({ cutHeight: { valueM: 10, cut: { kind: 'TOP_DIAMETER', valueCm: 7 }, provenance: 'ESTIMATED', method: 'Estimation visuelle (test)', sourceRef: null } }))];
    const r = computeCubage(req(CUT(), est));
    check({ id: 'LD-05', title: 'Hauteur estimée, la source ne restreint pas : volume calculé, provenance ESTIMATED conservée, signalement INPUTS_NOT_FIELD_MEASURED', input: 'ESTIMATED',
      expected: { t1: 0.04, prov: { hc: 'ESTIMATED' }, warn: true }, obtained: { t1: tv(r, 't1'), prov: prov(r, 't1'), warn: issue(r, 'INPUTS_NOT_FIELD_MEASURED') } });
  });
  it('LD-06 hauteur totale : provenance non déclarée jamais admise par une restriction', () => {
    const undeclared = [tr('t1', 20, { totalHeightM: 10 })];
    const declared = [tr('t1', 20, { totalHeightM: 10, ...sup({ totalHeight: FIELD }) })];
    const free = computeCubage(req(HTOT(), undeclared));
    check({ id: 'LD-06', title: 'Hauteur totale sans provenance (relevé antérieur) : refusée si la source restreint la provenance, calculée et marquée UNDECLARED sinon ; déclarée mesurée : acceptée', input: 'TOTAL_HEIGHT',
      expected: { restrictedUndeclared: 'NE:INPUT_PROVENANCE_NOT_ACCEPTED', restrictedField: 0.04, free: 0.04, freeProv: { h: 'UNDECLARED' }, warn: true },
      obtained: { restrictedUndeclared: tv(computeCubage(req(HTOT(['FIELD_MEASURED']), undeclared)), 't1'), restrictedField: tv(computeCubage(req(HTOT(['FIELD_MEASURED']), declared)), 't1'),
        free: tv(free, 't1'), freeProv: prov(free, 't1'), warn: issue(free, 'INPUTS_NOT_FIELD_MEASURED') } });
  });
  it('LD-07 la provenance ne change pas, seule, l’admissibilité comme référence (la source décide)', () => {
    const est = [tr('t1', 20, sup({ cutHeight: { valueM: 10, cut: { kind: 'TOP_DIAMETER', valueCm: 7 }, provenance: 'CALCULATED', method: 'Calcul D2b (test)', sourceRef: null } }))];
    const r = computeCubage(req(CUT(), est));
    check({ id: 'LD-07', title: 'Hauteur calculée, méthode VALIDE sans restriction : admissibilité inchangée (question signalée, non tranchée par le code), signalement visible', input: 'CALCULATED',
      expected: { eligible: true, warn: true }, obtained: { eligible: r.status === 'COMPUTED' ? r.referenceEligibility.eligible : null, warn: issue(r, 'INPUTS_NOT_FIELD_MEASURED') } });
  });
});

describe('5D-D2c lot D — Q-T3 circonférence mesurée et décroissance métrique', () => {
  it('LD-08 circonférence : hauteur de mesure exigée par la source, aucune conversion', () => {
    const at = (h: number) => [tr('t1', 20, sup({ circumference: { valueCm: 100, heightM: h, ...FIELD } }))];
    check({ id: 'LD-08', title: 'C = 100 cm à 1,30 m : v = 0,1 m³ ; à 1,50 m : refusée (aucune correction de hauteur) ; absente : motif', input: 'CIRCUMFERENCE',
      expected: { ok: 0.1, otherHeight: 'NE:CIRCUMFERENCE_HEIGHT_MISMATCH', absent: 'NE:CIRCUMFERENCE_REQUIRED_NOT_MEASURED' },
      obtained: { ok: tv(computeCubage(req(CIRC, at(1.3))), 't1'), otherHeight: tv(computeCubage(req(CIRC, at(1.5))), 't1'), absent: tv(computeCubage(req(CIRC, [tr('t1', 20)])), 't1') } });
  });
  it('LD-09 DMM : unités exactes du numérateur et du dénominateur', () => {
    const t = [tr('t1', 20, sup({ dmm: { valueCmPerM: 1, ...FIELD } }))];
    check({ id: 'LD-09', title: 'DMM = 1 cm/m : méthodes en cm/m, mm/m (10 mm/m) et cm/cm (0,01 cm/cm) donnent toutes 0,02 m³ ; absente : motif', input: 'DMM',
      expected: { cm: 0.02, mm: 0.02, perCm: 0.02, absent: 'NE:DMM_REQUIRED_NOT_MEASURED' },
      obtained: { cm: tv(computeCubage(req(DMM('cm'), t)), 't1'), mm: tv(computeCubage(req(DMM('mm'), t)), 't1'), perCm: tv(computeCubage(req(DMM('cm', 'cm'), t)), 't1'),
        absent: tv(computeCubage(req(DMM('cm'), [tr('t1', 20)])), 't1') } });
  });
  it('LD-10 fiche de méthode : précisions obligatoires et réservées', () => {
    const one = (i: MethodInput) => validateMethodStructure({ ...CUT(), inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }, i], validityDomain: { d: { min: 10, max: 80 }, [i.name]: { min: 0, max: 10 } } }).map((x) => x.code).filter((c) => c.startsWith('METHOD_INPUT'));
    check({ id: 'LD-10', title: 'Découpe absente, hauteur de mesure absente, dénominateur absent, précision sur la mauvaise grandeur, provenance inconnue ou sans objet, grandeur inconnue : refusés', input: 'fiches',
      expected: {
        noCut: ['METHOD_INPUT_CUT_MISSING'], noHeight: ['METHOD_INPUT_REFERENCE_HEIGHT_MISSING'], noPer: ['METHOD_INPUT_PER_UNIT'], cutOnDbh: ['METHOD_INPUT_CUT_UNEXPECTED'],
        provOnDbh: ['METHOD_INPUT_PROVENANCE_UNEXPECTED'], badProv: ['METHOD_INPUT_PROVENANCE_INVALID'], unknown: ['METHOD_INPUT_QUANTITY_UNKNOWN'],
      },
      obtained: {
        noCut: one({ name: 'hc', quantity: 'CUT_HEIGHT', unit: 'm' }), noHeight: one({ name: 'c', quantity: 'CIRCUMFERENCE', unit: 'cm' }), noPer: one({ name: 'x', quantity: 'DMM', unit: 'cm' }),
        cutOnDbh: one({ name: 'd2', quantity: 'DBH', unit: 'cm', cut: { kind: 'TOP_DIAMETER', valueCm: 7 } }),
        provOnDbh: one({ name: 'd2', quantity: 'DBH', unit: 'cm', acceptedProvenance: ['FIELD_MEASURED'] }),
        badProv: one({ ...HC, acceptedProvenance: ['DEVINE' as never] }), unknown: one({ name: 'age', quantity: 'AGE' as never, unit: 'm' }),
      } });
  });
});
