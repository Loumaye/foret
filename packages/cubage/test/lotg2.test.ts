/**
 * 5D-D2c lot G2 — tests LG2-* : fichiers de restitution pour Excel en français (décision du 2026-12-07 ; D2C-D9 ; D2C-D8 ;
 * R-04). Méthode FICTIVE (v = d²/1000) et données synthétiques : aucun tarif, aucune surface réelle.
 */
import { describe, it, check, TEST_SPECIES } from '@foret/testing';
import { computeCaliperInventory, type CaliperInventoryInput, type CaliperTree } from '@foret/caliper-inventory';
import type { EstimatorStructure } from '@foret/inventory-protocol';
import {
  campaignExcelFiles, computeCubage, csvMeasure, csvText, csvVolume, unitVolumes, volumeSummaries,
  type CampaignBarkProfile, type MethodQualification, type PlotUnitAssignment, type UnitArea, type VolumeMethodVersion,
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
const files = (trees: readonly CaliperTree[]) => {
  const { inventory, result } = run(base(design, trees));
  const fs = campaignExcelFiles({
    campaign: 'CAMP-G2', inventory, cubage: result, summaries: volumeSummaries(inventory, result), units: unitVolumes(inventory, result, ASG, AREAS, {}),
    methods: [FICTIVE], correspondenceIssues: [],
  });
  return Object.fromEntries(fs.map((f) => [f.name, f.content]));
};
/** Lecture naïve comme Excel en français : BOM retiré, lignes CRLF, cellules « ; » (fichiers de test sans guillemets). */
const rows = (s: string) => s.replace(/^﻿/, '').split('\r\n').filter((l) => l.length > 0).map((l) => l.split(';'));
const COMPLETE: CaliperTree[] = [tr('a1', 'P1', 20), tr('a2', 'P1', 30), tr('a3', 'P2', 20), tr('b1', 'P3', 30)];
const PARTIAL: CaliperTree[] = [...COMPLETE, tr('b2', 'P3', 90)];

describe('5D-D2c lot G2 — fichiers pour Excel en français', () => {
  it('LG2-01 cellules : virgule décimale, trois décimales, texte protégé', () => {
    check({ id: 'LG2-01', title: 'Volume « 1254,320 » sans séparateur de milliers ; mesure telle quelle « 1,3 » ; texte avec « ; » entre guillemets ; début de formule neutralisé', input: 'valeurs',
      expected: { v: ['1254,320', '0,400', '0,000'], m: ['1,3', '20', ''], t: ['"a;b"', '"dit ""x"""', "'=SOMME(A1)", "'-3", 'Chêne'] },
      obtained: { v: [csvVolume(1254.32), csvVolume(0.4), csvVolume(0)], m: [csvMeasure(1.3), csvMeasure(20), csvMeasure(null)], t: [csvText('a;b'), csvText('dit "x"'), csvText('=SOMME(A1)'), csvText('-3'), csvText('Chêne')] } });
  });
  it('LG2-02 campagne complète : fichiers, encodage, synthèse', () => {
    const f = files(COMPLETE);
    const syn = rows(f['synthese.csv']!);
    check({ id: 'LG2-02', title: 'Cinq fichiers dans un ordre fixe, UTF-8 avec BOM, CRLF ; total COMPLET 2,600 m³ ; à l’hectare 2,6 / 0,15 = 17,333 m³/ha', input: 'a1 20, a2 30, a3 20, b1 30 cm ; 3 placettes de 0,05 ha',
      expected: { names: 'lisez-moi.txt,synthese.csv,ug.csv,arbres.csv,methodes.csv', bom: true, crlf: true, head: 'Groupe', total: 'Total|COMPLET|2,600|CALCULÉ||17,333|CALCULÉ||4|4|0' },
      obtained: { names: Object.keys(f).join(','), bom: Object.values(f).every((c) => c.startsWith('﻿')), crlf: Object.values(f).every((c) => c.includes('\r\n') && !/[^\r]\n/.test(c)),
        head: syn[0]![0], total: syn[1]!.slice(0, 11).join('|') } });
  });
  it('LG2-03 total partiel : jamais de zéro pour un volume inconnu', () => {
    const f = files(PARTIAL);
    const syn = rows(f['synthese.csv']!);
    const b2 = rows(f['arbres.csv']!).find((r) => r[0] === 'b2');
    check({ id: 'LG2-03', title: 'Arbre de 90 cm hors domaine : cellule de volume vide, NON ÉVALUABLE et motif ; total PARTIEL des arbres cubés (2,600), aucune valeur à l’hectare (R-04)', input: 'b2 = 90 cm (domaine 10 à 80 cm)',
      expected: { b2: 'b2|P3|quercus_petraea|90||NON ÉVALUABLE|OUT_OF_VALIDITY_DOMAIN', total: 'PARTIEL — arbres cubés seulement|2,600|CALCULÉ||NON ÉVALUABLE', counts: '5|4|1' },
      obtained: { b2: b2?.slice(0, 5).concat(b2.slice(5, 8)).join('|').replace('|||', '||'), total: syn[1]!.slice(1, 7).filter((_, i) => i !== 3).join('|'), counts: syn[1]!.slice(8, 11).join('|') } });
  });
  it('LG2-04 unités de gestion : total seulement sur surface validée', () => {
    const u = rows(files(COMPLETE)['ug.csv']!);
    const a = u.find((r) => r[0] === 'UG-A')!, b = u.find((r) => r[0] === 'UG-B')!;
    check({ id: 'LG2-04', title: 'UG-A : à l’hectare et total (10 ha validés) ; UG-B : à l’hectare calculé, total NON ÉVALUABLE (surface non validée)', input: 'UG-A = P1 + P2 (10 ha) ; UG-B = P3 (non validée)',
      expected: { a: 'CALCULÉ|CALCULÉ', aTot: true, b: 'CALCULÉ|NON ÉVALUABLE|UNIT_AREA_NOT_VALIDATED', bTotEmpty: '' },
      obtained: { a: `${a[4]}|${a[7]}`, aTot: /^\d+,\d{3}$/.test(a[6]!), b: `${b[4]}|${b[7]}|${b[8]}`, bTotEmpty: b[6] } });
  });
  it('LG2-05 méthodes et lisez-moi : version, définition, limites', () => {
    const f = files(COMPLETE);
    const m = rows(f['methodes.csv']!)[1]!;
    const readme = f['lisez-moi.txt']!;
    check({ id: 'LG2-05', title: 'Méthode : code, version, définition exacte du volume, droits, diffusion, empreinte ; lisez-moi : jamais un zéro, R-08 ouverte, statut de référence ou simulation', input: 'campagne complète',
      expected: { m: 'FICTIF_F|1|Volume fictif (test) (BOIS_FORT_TIGE, sur écorce, découpe 7 cm, unité m3)|OWN_DATA|INTERNAL_ONLY', hash: true, zero: true, r08: true, status: true },
      obtained: { m: [m[1], m[2], m[5], m[9], m[10]].join('|'), hash: /^[0-9a-f]{64}$/.test(m[12]!), zero: readme.includes('jamais un zéro'), r08: readme.includes('R-08'), status: /Statut : (admissible|SIMULATION)/.test(readme) } });
  });
  it('LG2-06 relecture comme Excel : chaque cellule de volume est un nombre français ou vide', () => {
    const f = files(PARTIAL);
    const cells = [...rows(f['synthese.csv']!).slice(1).flatMap((r) => [r[2], r[5]]), ...rows(f['ug.csv']!).slice(1).flatMap((r) => [r[3], r[6]]), ...rows(f['arbres.csv']!).slice(1).map((r) => r[5])];
    check({ id: 'LG2-06', title: 'Aucune valeur « 0 » inventée, aucun point décimal, aucune unité dans une cellule de volume', input: 'campagne partielle',
      expected: { bad: [], some: true }, obtained: { bad: cells.filter((c) => !(c === '' || /^\d+,\d{3}$/.test(c ?? 'x'))), some: cells.filter((c) => c !== '').length > 5 } });
  });
});
