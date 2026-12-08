/**
 * 5D-D2c lot G2b — tests LG2B-* : stères dans les fichiers pour Excel (D2C-D10, R-10, décision du 2026-12-08). Coefficient
 * FICTIF choisi pour le test (aucun coefficient réel ni par défaut) ; méthode FICTIVE (v = d²/1000) reprise du lot G2.
 */
import { describe, it, check, TEST_SPECIES } from '@foret/testing';
import { computeCaliperInventory, type CaliperInventoryInput, type CaliperTree } from '@foret/caliper-inventory';
import type { EstimatorStructure } from '@foret/inventory-protocol';
import {
  campaignExcelFiles, computeCubage, unitVolumes, volumeSummaries,
  type CampaignBarkProfile, type StackedConversionCoefficient, type MethodQualification, type PlotUnitAssignment, type UnitArea, type VolumeMethodVersion,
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
const files = (trees: readonly CaliperTree[], stackedCoefficient?: StackedConversionCoefficient) => {
  const { inventory, result } = run(base(design, trees));
  const fs = campaignExcelFiles({
    campaign: 'CAMP-G2B', inventory, cubage: result, summaries: volumeSummaries(inventory, result), units: unitVolumes(inventory, result, ASG, AREAS, {}),
    methods: [FICTIVE], correspondenceIssues: [], ...(stackedCoefficient === undefined ? {} : { stackedCoefficient }),
  });
  return Object.fromEntries(fs.map((f) => [f.name, f.content]));
};
/** Lecture naïve comme Excel en français : BOM retiré, lignes CRLF, cellules « ; » (fichiers de test sans guillemets). */
const rows = (s: string) => s.replace(/^﻿/, '').split('\r\n').filter((l) => l.length > 0).map((l) => l.split(';'));
const COMPLETE: CaliperTree[] = [tr('a1', 'P1', 20), tr('a2', 'P1', 30), tr('a3', 'P2', 20), tr('b1', 'P3', 30)];
const PARTIAL: CaliperTree[] = [...COMPLETE, tr('b2', 'P3', 90)];
const COEF: StackedConversionCoefficient = {
  value: 1.5, direction: 'STERE_PER_M3', source: 'Coefficient FICTIF (test)', context: 'bûches de 1 m (test)', justification: 'valeur de test', chosenBy: 'gestionnaire-test', chosenAt: '2026-12-08',
};
const col = (r: readonly string[] | undefined, h: readonly string[], name: string) => (r === undefined ? 'ABSENTE' : r[h.indexOf(name)] ?? 'ABSENTE');

describe('5D-D2c lot G2b — stères dans les fichiers pour Excel', () => {
  it('LG2B-01 sans coefficient : fichiers du lot G2 inchangés', () => {
    const f = files(COMPLETE);
    check({ id: 'LG2B-01', title: 'Aucun coefficient choisi : aucune colonne ni cellule en stères, aucun fichier de conversion (facultatif, jamais par défaut)', input: 'campagne complète',
      expected: { names: 'lisez-moi.txt,synthese.csv,ug.csv,arbres.csv,methodes.csv', st: false, width: true },
      obtained: { names: Object.keys(f).join(','), st: Object.values(f).some((c) => c.includes('(st)')),
        width: ['synthese.csv', 'ug.csv'].every((n) => { const r = rows(f[n]!); return r.every((x) => x.length === r[0]!.length); }) } });
  });
  it('LG2B-02 avec coefficient : 2,600 m³ × 1,5 = 3,900 st', () => {
    const f = files(COMPLETE, COEF);
    const s = rows(f['synthese.csv']!);
    const u = rows(f['ug.csv']!);
    const a = u.find((r) => r[0] === 'UG-A'), b = u.find((r) => r[0] === 'UG-B');
    check({ id: 'LG2B-02', title: 'Synthèse : 3,900 st CALCULÉ ; m³ inchangés (2,600) ; UG-A : total converti ; UG-B : total non évaluable, stères non évaluables', input: 'coefficient FICTIF 1,5 st/m³',
      expected: { st: '3,900|CALCULÉ|', m3: '2,600', ugA: true, ugB: 'NON ÉVALUABLE|SOLID_VOLUME_NOT_AVAILABLE : UNIT_AREA_NOT_VALIDATED' },
      obtained: { st: [col(s[1], s[0]!, 'Volume empilé (st)'), col(s[1], s[0]!, 'Statut en stères'), col(s[1], s[0]!, 'Motif en stères')].join('|'), m3: s[1]![2],
        ugA: a !== undefined && /^\d+,\d{3}$/.test(col(a, u[0]!, 'Volume total empilé (st)')) && col(a, u[0]!, 'Statut en stères') === 'CALCULÉ',
        ugB: `${col(b, u[0]!, 'Statut en stères')}|${col(b, u[0]!, 'Motif en stères')}` } });
  });
  it('LG2B-03 sens inverse : m³ par stère', () => {
    const s = rows(files(COMPLETE, { ...COEF, value: 0.65, direction: 'M3_PER_STERE' })['synthese.csv']!);
    check({ id: 'LG2B-03', title: '2,600 m³ ÷ 0,65 m³/st = 4,000 st (le sens déclaré est respecté)', input: 'coefficient FICTIF 0,65 m³/st',
      expected: '4,000', obtained: col(s[1], s[0]!, 'Volume empilé (st)') });
  });
  it('LG2B-04 total partiel : conversion partielle, jamais complétée', () => {
    const s = rows(files(PARTIAL, COEF)['synthese.csv']!);
    check({ id: 'LG2B-04', title: 'Total PARTIEL (2,600 m³ des arbres cubés) → 3,900 st « PARTIEL »', input: 'b2 hors domaine',
      expected: '3,900|PARTIEL', obtained: `${col(s[1], s[0]!, 'Volume empilé (st)')}|${col(s[1], s[0]!, 'Statut en stères')}` });
  });
  it('LG2B-05 coefficient incomplet : non évaluable avec ce qui manque', () => {
    const s = rows(files(COMPLETE, { ...COEF, source: ' ', justification: '' })['synthese.csv']!);
    check({ id: 'LG2B-05', title: 'Source et justification absentes : aucune conversion, motif et champs manquants', input: 'coefficient sans source ni justification',
      expected: '|NON ÉVALUABLE|CONVERSION_COEFFICIENT_INCOMPLETE : source : justification',
      obtained: [col(s[1], s[0]!, 'Volume empilé (st)'), col(s[1], s[0]!, 'Statut en stères'), col(s[1], s[0]!, 'Motif en stères')].join('|') });
  });
  it('LG2B-06 coefficient restitué en entier', () => {
    const f = files(COMPLETE, COEF);
    const c = rows(f['conversion-steres.csv']!);
    check({ id: 'LG2B-06', title: 'conversion-steres.csv : valeur, sens, source, contexte, justification, auteur, date ; lisez-moi : stère ≠ m³', input: 'coefficient FICTIF',
      expected: { row: '1,5|stères par m³ de bois plein|Coefficient FICTIF (test)|bûches de 1 m (test)|valeur de test|gestionnaire-test|2026-12-08', last: 'conversion-steres.csv', readme: true },
      obtained: { row: c[1]?.join('|'), last: Object.keys(f).at(-1), readme: f['lisez-moi.txt']!.includes('Le stère n’est pas un m³') } });
  });
});
