/**
 * 5D-D2c lot F3 — tests LF3-* : groupes d'affectation 0011 confirmés présentés comme SUGGESTIONS à côté du rattachement 0040
 * (décision de François du 2026-12-08, § 4 quinquies). Identifiants FICTIFS ; méthode FICTIVE (v = d²/1000) reprise du lot G2b.
 */
import { describe, it, check, TEST_SPECIES } from '@foret/testing';
import { computeCaliperInventory, type CaliperInventoryInput, type CaliperTree } from '@foret/caliper-inventory';
import type { EstimatorStructure } from '@foret/inventory-protocol';
import {
  campaignExcelFiles, compareUnitSuggestions, computeCubage, unitVolumes, volumeSummaries,
  type CampaignBarkProfile, type MethodQualification, type PlotUnitAssignment, type UnitArea, type UnitSuggestionInput, type UnitSuggestionReport, type VolumeMethodVersion,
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
const PLOTS = ['P1', 'P2', 'P3'].map((id) => ({ id, areaHa: 0.05, areaBasis: 'HORIZONTAL' as const }));
const design = { kind: 'fixed_area_plot' as const, plots: PLOTS, estimator: { ref: 'EST-RATIO@1', structure: RATIO } };
const asg = (plotId: string, unitRef: string): PlotUnitAssignment => ({ plotId, unitRef, decisionRef: `dec-${plotId}` });
const ASG = [asg('P1', 'UG-A'), asg('P2', 'UG-A'), asg('P3', 'UG-B')];
const AREAS: UnitArea[] = [{ unitRef: 'UG-A', validatedAreaHa: 10 }, { unitRef: 'UG-B', validatedAreaHa: null }];

const files = (unitSuggestions?: UnitSuggestionReport) => {
  const { inventory, result } = run(base(design, [tr('a1', 'P1', 20), tr('a2', 'P2', 30), tr('b1', 'P3', 30)]));
  const fs = campaignExcelFiles({
    campaign: 'CAMP-F3', inventory, cubage: result, summaries: volumeSummaries(inventory, result), units: unitVolumes(inventory, result, ASG, AREAS, {}),
    methods: [FICTIVE], correspondenceIssues: [], ...(unitSuggestions === undefined ? {} : { unitSuggestions }),
  });
  return Object.fromEntries(fs.map((f) => [f.name, f.content]));
};
const rows = (s: string) => s.replace(/^\uFEFF/, '').split('\r\n').filter((l) => l.length > 0).map((l) => l.split(';'));

/** Suggestion FICTIVE : UG-A (unité u-A, version v-A1, puis v-A2), UG-B (u-B, v-B1). */
const sg = (o: Partial<UnitSuggestionInput> & { plotId: string; groupId: string }): UnitSuggestionInput => ({
  level: 'management_unit', status: 'confirmed', purpose: 'observed_location', targetUnitId: 'u-A', targetUnitCode: 'UG-A', targetVersionId: null, targetVersionLabel: null,
  decidedAt: '2026-10-01', decisionNote: 'lu sur la fiche', linkVersionId: 'v-A1', linkUnitId: 'u-A', linkVersionLabel: 'UG-A v1', ...o,
});
const verdicts = (r: UnitSuggestionReport) => r.rows.map((x) => `${x.plotId}:${x.verdict}:${x.detail ?? '-'}`).join(',');

describe('5D-D2c lot F3 — suggestions d’UG issues des groupes 0011', () => {
  it('LF3-01 niveau UG : concordante, divergente, sans rattachement', () => {
    const r = compareUnitSuggestions([
      sg({ plotId: 'P1', groupId: 'g1' }),
      sg({ plotId: 'P2', groupId: 'g2', targetUnitId: 'u-B', targetUnitCode: 'UG-B' }),
      sg({ plotId: 'P3', groupId: 'g3', linkVersionId: null, linkUnitId: null, linkVersionLabel: null }),
    ]);
    check({ id: 'LF3-01', title: 'Même UG : CONCORDANTE ; autre UG : DIVERGENTE (OTHER_UNIT) ; placette sans lien 0040 : SANS RATTACHEMENT (jamais un lien créé)', input: 'trois groupes confirmés',
      expected: { v: 'P1:CONCORDANT:-,P2:DIVERGENT:OTHER_UNIT,P3:NO_0040_LINK:-', c: { concordant: 1, divergent: 1, noLink: 1 }, link3: null, target2: 'UG-B' },
      obtained: { v: verdicts(r), c: r.counts, link3: r.rows[2]!.link, target2: r.rows[1]!.target } });
  });
  it('LF3-02 niveau version d’UG', () => {
    const v = (o: Partial<UnitSuggestionInput> & { plotId: string; groupId: string }) => sg({ level: 'management_unit_version', targetVersionId: 'v-A1', targetVersionLabel: 'UG-A v1', ...o });
    const r = compareUnitSuggestions([
      v({ plotId: 'P1', groupId: 'g1' }),
      v({ plotId: 'P2', groupId: 'g2', linkVersionId: 'v-A2', linkVersionLabel: 'UG-A v2' }),
      v({ plotId: 'P3', groupId: 'g3', linkVersionId: 'v-B1', linkUnitId: 'u-B', linkVersionLabel: 'UG-B v1' }),
    ]);
    check({ id: 'LF3-02', title: 'Même version : CONCORDANTE ; même UG autre version : DIVERGENTE (SAME_UNIT_OTHER_VERSION) ; autre UG : DIVERGENTE (OTHER_VERSION)', input: 'trois groupes au niveau version',
      expected: 'P1:CONCORDANT:-,P2:DIVERGENT:SAME_UNIT_OTHER_VERSION,P3:DIVERGENT:OTHER_VERSION', obtained: verdicts(r) });
  });
  it('LF3-03 hypothèses non confirmées jamais présentées', () => {
    const r = compareUnitSuggestions([
      sg({ plotId: 'P1', groupId: 'g-cand', status: 'candidate', targetUnitId: 'u-B' }),
      sg({ plotId: 'P1', groupId: 'g-amb', status: 'ambiguous', targetUnitId: 'u-A' }),
      sg({ plotId: 'P1', groupId: 'g-amb', status: 'ambiguous', targetUnitId: 'u-B' }),
      sg({ plotId: 'P2', groupId: 'g-unk', status: 'unknown', targetUnitId: null, targetUnitCode: null }),
    ]);
    check({ id: 'LF3-03', title: 'Candidate, ambiguë (une ligne par groupe), inconnue : écartées avec motif, aucune suggestion', input: 'quatre lignes non confirmées',
      expected: { rows: 0, ignored: 'g-amb:NOT_CONFIRMED:ambiguous,g-cand:NOT_CONFIRMED:candidate,g-unk:NOT_CONFIRMED:unknown' },
      obtained: { rows: r.rows.length, ignored: r.ignored.map((x) => `${x.groupId}:${x.reason}`).join(',') } });
  });
  it('LF3-04 autre niveau ou cible incohérente', () => {
    const r = compareUnitSuggestions([
      sg({ plotId: 'P1', groupId: 'g-fp', level: 'forest_parcel', targetUnitId: null }),
      sg({ plotId: 'P1', groupId: 'g-x', level: 'management_unit_version', targetVersionId: null }),
      sg({ plotId: 'P1', groupId: 'g-y', targetVersionId: 'v-A1' }),
    ]);
    check({ id: 'LF3-04', title: 'Parcelle forestière : hors champ ; cible absente ou d’un autre niveau : écartée, jamais rapprochée', input: 'trois lignes',
      expected: 'g-fp:LEVEL_NOT_UNIT:forest_parcel,g-x:TARGET_INCONSISTENT_WITH_LEVEL,g-y:TARGET_INCONSISTENT_WITH_LEVEL',
      obtained: r.ignored.map((x) => `${x.groupId}:${x.reason}`).join(',') });
  });
  it('LF3-05 ordre stable', () => {
    const a = [sg({ plotId: 'P2', groupId: 'g2' }), sg({ plotId: 'P1', groupId: 'g9' }), sg({ plotId: 'P1', groupId: 'g1' })];
    check({ id: 'LF3-05', title: 'Lignes triées par placette puis groupe, indépendamment de l’ordre d’entrée', input: 'ordre inversé',
      expected: { order: 'P1/g1,P1/g9,P2/g2', same: true },
      obtained: { order: compareUnitSuggestions(a).rows.map((x) => `${x.plotId}/${x.groupId}`).join(','), same: JSON.stringify(compareUnitSuggestions(a)) === JSON.stringify(compareUnitSuggestions([...a].reverse())) } });
  });
  it('LF3-06 fichiers Excel sans suggestion : inchangés', () => {
    const none = files(), empty = files(compareUnitSuggestions([sg({ plotId: 'P1', groupId: 'g', status: 'candidate' })]));
    check({ id: 'LF3-06', title: 'Aucune suggestion (champ absent ou seulement des hypothèses écartées) : fichiers du lot G2 identiques, aucun suggestions-ug.csv', input: 'sans / vide',
      expected: { names: 'lisez-moi.txt,synthese.csv,ug.csv,arbres.csv,methodes.csv', same: true },
      obtained: { names: Object.keys(empty).join(','), same: JSON.stringify(none) === JSON.stringify(empty) } });
  });
  it('LF3-07 fichiers Excel avec suggestions : fichier et lisez-moi', () => {
    const r = compareUnitSuggestions([sg({ plotId: 'P1', groupId: 'g1' }), sg({ plotId: 'P2', groupId: 'g2', targetUnitId: 'u-B', targetUnitCode: 'UG-B', decisionNote: '=SOMME(A1)' })]);
    const f = files(r);
    const s = rows(f['suggestions-ug.csv']!);
    const without = files();
    check({ id: 'LF3-07', title: 'suggestions-ug.csv (CONCORDANTE, DIVERGENTE, formule neutralisée) ; lisez-moi : suggestion, 0040 fait référence ; volumes inchangés', input: 'deux suggestions',
      expected: { n: 6, head: 'Placette|Groupe 0011|Niveau|Objet|UG suggérée|Rattachement 0040 en vigueur|Constat|Détail|Décidé le|Note de décision',
        r1: 'P1|g1|UG|observed_location|UG-A|UG-A v1|CONCORDANTE||2026-10-01|lu sur la fiche', r2: 'P2|g2|UG|observed_location|UG-B|UG-A v1|DIVERGENTE|OTHER_UNIT|2026-10-01|\'=SOMME(A1)',
        readme: [true, true, true], vol: true },
      obtained: { n: Object.keys(f).length, head: s[0]!.join('|'), r1: s[1]!.join('|'), r2: s[2]!.join('|'),
        readme: [f['lisez-moi.txt']!.includes('SUGGESTION'), f['lisez-moi.txt']!.includes('Seul le rattachement 0040'), f['lisez-moi.txt']!.includes('1 concordante(s), 1 divergente(s), 0 sans rattachement 0040')],
        vol: ['synthese.csv', 'ug.csv', 'arbres.csv', 'methodes.csv'].every((n) => f[n] === without[n]) } });
  });
});
