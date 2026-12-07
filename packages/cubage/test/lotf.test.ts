/**
 * 5D-D2c lot F — tests LF-* : volumes par unité de gestion (R-05 option A ; règle « volumes par UG » du 2026-12-07 ; D2C-D8 ;
 * R-04). Méthode FICTIVE (v = d²/1000) et données synthétiques : aucun tarif, aucune surface réelle.
 */
import { describe, it, check, TEST_SPECIES } from '@foret/testing';
import { computeCaliperInventory, type CaliperInventoryInput, type CaliperTree } from '@foret/caliper-inventory';
import type { EstimatorStructure } from '@foret/inventory-protocol';
import {
  computeCubage, unitVolumes, PARTIAL_LABEL,
  type CampaignBarkProfile, type MethodQualification, type PlotUnitAssignment, type UnitArea, type UnitVolume, type VolumeMethodVersion,
} from '@foret/cubage';

const OAK = 'quercus_petraea';
const BEECH = 'fagus_sylvatica';
const RATIO: EstimatorStructure = {
  kind: 'area_weighted', weighting: 'plot_area', emptyPlots: 'include_as_zero', nEstimator: 'ratio_estimator', gEstimator: 'ratio_estimator',
  distributionEstimator: 'ratio_estimator', standardError: 'srs_between_plots', finitePopulationCorrection: { applied: false }, stratification: { kind: 'none' },
};
const FICTIVE: VolumeMethodVersion = {
  id: 'm-f', methodCode: 'FICTIF_F', version: 1, name: 'Méthode fictive v = d²/1000 (test)', family: 'ONE_ENTRY_TARIFF',
  authorOrBody: 'Jeu de test', sourceDocument: 'FIXTURE-FICTIVE', sourceEdition: null, sourceDate: null, lifecycle: 'ACTIVE',
  rights: { status: 'OWN_DATA', diffusion: 'INTERNAL_ONLY', note: 'test' }, scientific: { status: 'SOURCE_VERIFIED', note: 'Fictif' },
  speciesScope: [OAK], territorialScope: { kind: 'NOT_RESTRICTED_BY_SOURCE', justification: 'Test' }, siteConditionLimits: null,
  inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }], validityDomain: { d: { min: 10, max: 80 } },
  volumeDefinition: { kind: 'BOIS_FORT_TIGE', sourceLabel: 'Volume fictif (test)', bark: 'OVER_BARK', topCut: { kind: 'DIAMETER', valueCm: 7 }, unit: 'm3' },
  content: { kind: 'FORMULA', expression: { fn: 'div', args: [{ fn: 'mul', args: [{ var: 'd' }, { var: 'd' }] }, { literal: 1000 }] } },
  tests: [{ inputs: { d: 20 }, expected: 0.4, tolerance: 1e-12, source: 'calcul à la main' }, { inputs: { d: 30 }, expected: 0.9, tolerance: 1e-12, source: 'calcul à la main' },
    { inputs: { d: 40 }, expected: 1.6, tolerance: 1e-12, source: 'calcul à la main' }],
  scientificRounding: { status: 'NONE_PRESCRIBED', sourceLocator: 'fixture' },
};
const QV: MethodQualification = {
  id: 'q-f', methodVersionId: FICTIVE.id, level: 'VALIDE', enteredBy: 's', verifiedBy: 'v', qualifiedBy: 'q', qualifiedAt: '2026-12-07', selfVerified: false, note: 'test', supersedesId: null,
  requirements: Object.fromEntries(['sourceVerified', 'volumeDefinition', 'validityDomain', 'numericalChecks', 'provenanceRights'].map((k) => [k, { satisfied: true, evidence: 'x' }])) as MethodQualification['requirements'],
};
const IGN: CampaignBarkProfile = { choiceRef: 'c', profileCode: 'BARK_IGN', profileVersion: 1, kind: 'IGN', broadleaf: 'OVER_BARK', conifer: 'OVER_BARK', speciesExceptions: {} };
const tr = (id: string, plotId: string | null, d: number, sp = OAK): CaliperTree => ({ id, plotId, speciesCode: sp, diameter: { kind: 'MEASURED', valueCm: d }, measurementHeight: { status: 'NOMINAL' }, totalHeightM: null });
const PLOTS = ['P1', 'P2', 'P3'].map((id) => ({ id, areaHa: 0.05, areaBasis: 'HORIZONTAL' as const }));
const SAMPLED: CaliperTree[] = [tr('a1', 'P1', 20), tr('a2', 'P1', 30), tr('a3', 'P2', 20), tr('b1', 'P3', 30)];
const base = (design: CaliperInventoryInput['design'], trees: readonly CaliperTree[]): CaliperInventoryInput => ({
  inventoryRef: { campaign: 'CAMP-F', stand: null, protocol: 'P@1' }, speciesCatalog: [...TEST_SPECIES], design,
  threshold: { status: 'DECLARED', valueCm: 10, operator: 'GTE', sourceRef: 'P@1' }, nominalMeasurementHeightM: 1.3, classScheme: null, representativeConvention: null, trees,
});
const run = (input: CaliperInventoryInput) => {
  const inventory = computeCaliperInventory(input);
  const result = computeCubage({
    label: 'F', inventory, methods: [FICTIVE], manualVolumes: [], territoryCode: null, acceptClassRepresentativeDiameter: false, qualifications: [QV], barkProfile: IGN,
    speciesCategories: { [OAK]: 'broadleaf', [BEECH]: 'broadleaf' },
    assignments: [{ id: 'a', scope: { kind: 'ALL_TREES' }, methodVersionId: FICTIVE.id, parameters: {}, reason: 'test', decidedBy: 'g', decidedAt: '2026-12-07' }],
  });
  return { inventory, result };
};
const sampled = (trees: readonly CaliperTree[] = SAMPLED) => run(base({ kind: 'fixed_area_plot', plots: PLOTS, estimator: { ref: 'EST-RATIO@1', structure: RATIO } }, trees));
const asg = (plotId: string, unitRef: string, decisionRef = `dec-${plotId}`): PlotUnitAssignment => ({ plotId, unitRef, decisionRef });
const ASG = [asg('P1', 'UG-A'), asg('P2', 'UG-A'), asg('P3', 'UG-B')];
const AREAS: UnitArea[] = [{ unitRef: 'UG-A', validatedAreaHa: 10 }, { unitRef: 'UG-B', validatedAreaHa: null }];
const r9 = (x: number) => Math.round(x * 1e9) / 1e9;
const val = (v: UnitVolume['sampledVolume']) => (v.status === 'COMPUTED' ? r9(v.value) : `NE:${v.reason}`);
const unit = (u: ReturnType<typeof unitVolumes>, ref: string) => (u.status === 'COMPUTED' ? u.units.find((x) => x.unitRef === ref) : undefined);

describe('5D-D2c lot F — volumes par UG (inventaire par placettes)', () => {
  it('LF-01 estimateur du protocole sur les seules placettes de l’UG ; total seulement si la surface est validée', () => {
    const { inventory, result } = sampled();
    const u = unitVolumes(inventory, result, ASG, AREAS);
    const a = unit(u, 'UG-A');
    const b = unit(u, 'UG-B');
    check({ id: 'LF-01', title: 'UG-A (P1, P2) : 1,7 m³ échantillonnés, ratio 1,7 / 0,1 ha = 17 m³/ha, × 10 ha validés = 170 m³ ; UG-B (P3) : 18 m³/ha, total NON évaluable (surface non validée), erreur-type non calculable sous deux placettes', input: 'P1 0,4+0,9 ; P2 0,4 ; P3 0,9',
      expected: { aSampled: 1.7, aHa: 17, aTotal: 170, aNotes: ['PLOT_COUNT:2'], bHa: 18, bTotal: 'NE:UNIT_AREA_NOT_VALIDATED', bNotes: ['PLOT_COUNT:1', 'STANDARD_ERROR_NOT_COMPUTABLE_FEWER_THAN_TWO_PLOTS'], aDisplay: '17,000 m³/ha' },
      obtained: { aSampled: a ? val(a.sampledVolume) : null, aHa: a ? val(a.volumePerHa) : null, aTotal: a ? val(a.volumeTotal) : null, aNotes: a?.notes, bHa: b ? val(b.volumePerHa) : null,
        bTotal: b ? val(b.volumeTotal) : null, bNotes: b?.notes, aDisplay: a?.volumePerHa.status === 'COMPUTED' ? a.volumePerHa.display : null } });
  });
  it('LF-02 total partiel dans une UG : ni valeur à l’hectare ni total extrapolé', () => {
    const { inventory, result } = sampled([...SAMPLED, tr('a4', 'P1', 25, BEECH)]);
    const a = unit(unitVolumes(inventory, result, ASG, AREAS), 'UG-A');
    check({ id: 'LF-02', title: 'Hêtre non couvert dans P1 : UG-A PARTIELLE (1,7 m³ des arbres cubés), à l’hectare et total non évaluables, motif par arbre', input: 'a4 hêtre',
      expected: { status: 'PARTIAL', label: PARTIAL_LABEL, sampled: 1.7, ha: 'NE:PARTIAL_TOTAL_NO_PER_HA', total: 'NE:PARTIAL_TOTAL_NO_EXTRAPOLATION', reasons: [{ reason: 'SPECIES_NOT_COVERED_BY_METHOD', treeIds: ['a4'] }] },
      obtained: { status: a?.status, label: a?.label, sampled: a ? val(a.sampledVolume) : null, ha: a ? val(a.volumePerHa) : null, total: a ? val(a.volumeTotal) : null, reasons: a?.reasons } });
  });
  it('LF-03 aucun double comptage ; placettes sans UG listées, jamais réparties', () => {
    const { inventory, result } = sampled();
    const u = unitVolumes(inventory, result, [asg('P1', 'UG-A'), asg('P2', 'UG-A')], AREAS);
    const twice = unitVolumes(inventory, result, [...ASG, asg('P3', 'UG-A', 'dec-x')], AREAS);
    const noDecision = unitVolumes(inventory, result, [asg('P1', 'UG-A', ' ')], AREAS);
    check({ id: 'LF-03', title: 'P3 sans rattachement : listée (PLOTS_WITHOUT_UNIT), aucune UG ne la compte ; placette rattachée deux fois ou sans décision : refus', input: 'rattachements',
      expected: { unassigned: ['P3'], issues: ['PLOTS_WITHOUT_UNIT'], units: ['UG-A'], twice: ['PLOT_ASSIGNED_TWICE:P3'], noDecision: ['ASSIGNMENT_WITHOUT_DECISION:P1'] },
      obtained: { unassigned: u.status === 'COMPUTED' ? u.unassignedPlots : null, issues: u.status === 'COMPUTED' ? u.issues : null, units: u.status === 'COMPUTED' ? u.units.map((x) => x.unitRef) : null,
        twice: twice.status === 'INVALID' ? twice.reasons : null, noDecision: noDecision.status === 'INVALID' ? noDecision.reasons : null } });
  });
  it('LF-04 surface validée invalide et autre inventaire : refus', () => {
    const { inventory, result } = sampled();
    const other = sampled([tr('z', 'P1', 21)]);
    const bad = unitVolumes(inventory, result, ASG, [{ unitRef: 'UG-A', validatedAreaHa: 0 }]);
    const mismatch = unitVolumes(inventory, other.result, ASG, AREAS);
    check({ id: 'LF-04', title: 'Surface validée nulle : refus ; cubage d’un autre inventaire : refus', input: '—',
      expected: { bad: ['UNIT_AREA_INVALID:UG-A'], mismatch: ['INVENTORY_MISMATCH'] },
      obtained: { bad: bad.status === 'INVALID' ? bad.reasons : null, mismatch: mismatch.status === 'INVALID' ? mismatch.reasons : null } });
  });
});

describe('5D-D2c lot F — volumes par UG (inventaire en plein)', () => {
  it('LF-05 somme des arbres de l’UG, sans extrapolation ni valeur à l’hectare', () => {
    const trees = [tr('c1', null, 20), tr('c2', null, 30), tr('c3', null, 20)];
    const { inventory, result } = run(base({ kind: 'full_census', inventoriedAreaHa: 2, areaBasis: 'HORIZONTAL' }, trees));
    const plotOf = { c1: 'Q1', c2: 'Q1', c3: 'Q2' };
    const u = unitVolumes(inventory, result, [asg('Q1', 'UG-A'), asg('Q2', 'UG-B')], [{ unitRef: 'UG-A', validatedAreaHa: 1 }], plotOf);
    const a = unit(u, 'UG-A');
    const missing = unitVolumes(inventory, result, [asg('Q1', 'UG-A')], [], { c1: 'Q1' });
    check({ id: 'LF-05', title: 'Plein : UG-A = 0,4 + 0,9 = 1,3 m³ (somme), à l’hectare non évaluable (surface inventoriée dans l’UG inconnue) ; arbre sans placette d’origine : refus', input: 'plein',
      expected: { total: 1.3, ha: 'NE:UNIT_INVENTORIED_AREA_UNKNOWN', notes: ['FULL_CENSUS_SUM_NO_EXTRAPOLATION'], missing: ['TREE_WITHOUT_PLOT:c2', 'TREE_WITHOUT_PLOT:c3'] },
      obtained: { total: a ? val(a.volumeTotal) : null, ha: a ? val(a.volumePerHa) : null, notes: a?.notes, missing: missing.status === 'INVALID' ? missing.reasons : null } });
  });
});
