/**
 * 5D-D2c lot G1 — tests LG-* : restitution par le moteur (D2C-D8 total partiel et R-04 ; D2C-D9 trois décimales ; D2C-D10
 * et R-10 stère ; R-01 comparaisons « B + C »). Méthode FICTIVE (v = d²/1000, « FIXTURE-FICTIVE »), coefficient de conversion
 * FICTIF : valeurs de test sans aucune valeur sylvicole ; aucun tarif ni coefficient réel.
 */
import { describe, it, check, TEST_SPECIES } from '@foret/testing';
import { computeCaliperInventory, type CaliperInventoryInput, type CaliperTree } from '@foret/caliper-inventory';
import type { DbhClassScheme } from '@foret/inventory-protocol';
import {
  compareCubage, computeCubage, convertToStacked, formatVolume, volumeSummaries, volumeSummary, PARTIAL_LABEL, STACKED_VOLUME_UNITS,
  type CampaignBarkProfile, type CubageRequest, type MethodQualification, type StackedConversionCoefficient, type VolumeMethodVersion,
} from '@foret/cubage';

const OAK = 'quercus_petraea';
const BEECH = 'fagus_sylvatica';
const SCHEME: DbhClassScheme = { code: 'SYNTH', classes: [{ code: 'C20', minCm: 17.5, maxCm: 22.5 }, { code: 'C30', minCm: 27.5, maxCm: 32.5 }] };
const FICTIVE: VolumeMethodVersion = {
  id: 'm-g1', methodCode: 'FICTIF_G1', version: 1, name: 'Méthode fictive v = d²/1000 (test)', family: 'ONE_ENTRY_TARIFF',
  authorOrBody: 'Jeu de test', sourceDocument: 'FIXTURE-FICTIVE (test, aucune source réelle)', sourceEdition: null, sourceDate: null, lifecycle: 'ACTIVE',
  rights: { status: 'OWN_DATA', diffusion: 'INTERNAL_ONLY', note: 'Données de test' }, scientific: { status: 'SOURCE_VERIFIED', note: 'Fictif' },
  speciesScope: [OAK], territorialScope: { kind: 'NOT_RESTRICTED_BY_SOURCE', justification: 'Test' }, siteConditionLimits: null,
  inputs: [{ name: 'd', quantity: 'DBH', unit: 'cm' }], validityDomain: { d: { min: 10, max: 80 } },
  volumeDefinition: { kind: 'BOIS_FORT_TIGE', sourceLabel: 'Volume fictif (test)', bark: 'OVER_BARK', topCut: { kind: 'DIAMETER', valueCm: 7 }, unit: 'm3' },
  content: { kind: 'FORMULA', expression: { fn: 'div', args: [{ fn: 'mul', args: [{ var: 'd' }, { var: 'd' }] }, { literal: 1000 }] } },
  tests: [{ inputs: { d: 20 }, expected: 0.4, tolerance: 1e-12, source: 'calcul à la main' }, { inputs: { d: 30 }, expected: 0.9, tolerance: 1e-12, source: 'calcul à la main' },
    { inputs: { d: 40 }, expected: 1.6, tolerance: 1e-12, source: 'calcul à la main' }],
  scientificRounding: { status: 'NONE_PRESCRIBED', sourceLocator: 'fixture' },
};
const QV = (id: string): MethodQualification => ({
  id: `q-${id}`, methodVersionId: id, level: 'VALIDE',
  requirements: Object.fromEntries(['sourceVerified', 'volumeDefinition', 'validityDomain', 'numericalChecks', 'provenanceRights'].map((k) => [k, { satisfied: true, evidence: `preuve ${k}` }])) as MethodQualification['requirements'],
  enteredBy: 's', verifiedBy: 'v', qualifiedBy: 'q', qualifiedAt: '2026-12-07', selfVerified: false, note: 'test', supersedesId: null,
});
const IGN: CampaignBarkProfile = { choiceRef: 'c', profileCode: 'BARK_IGN', profileVersion: 1, kind: 'IGN', broadleaf: 'OVER_BARK', conifer: 'OVER_BARK', speciesExceptions: {} };
const tr = (id: string, sp: string, d: number): CaliperTree => ({ id, plotId: null, speciesCode: sp, diameter: { kind: 'MEASURED', valueCm: d }, measurementHeight: { status: 'NOMINAL' }, totalHeightM: null });
const INV_IN: CaliperInventoryInput = {
  inventoryRef: { campaign: 'CAMP-G1', stand: 'UG', protocol: 'P@1' }, speciesCatalog: [...TEST_SPECIES],
  design: { kind: 'full_census', inventoriedAreaHa: 0.5, areaBasis: 'HORIZONTAL' },
  threshold: { status: 'DECLARED', valueCm: 10, operator: 'GTE', sourceRef: 'P@1' }, nominalMeasurementHeightM: 1.3, classScheme: SCHEME, representativeConvention: null,
  trees: [tr('t1', OAK, 20), tr('t2', OAK, 30), tr('t3', BEECH, 20)],
};
const run = (trees: readonly CaliperTree[], o: Partial<CubageRequest> = {}) => {
  const inventory = computeCaliperInventory({ ...INV_IN, trees });
  const result = computeCubage({
    label: 'G1', inventory, methods: [FICTIVE], manualVolumes: [], territoryCode: null, acceptClassRepresentativeDiameter: false,
    assignments: [{ id: 'a1', scope: { kind: 'ALL_TREES' }, methodVersionId: FICTIVE.id, parameters: {}, reason: 'Choix de test', decidedBy: 'g', decidedAt: '2026-12-07' }],
    qualifications: [QV(FICTIVE.id)], barkProfile: IGN, speciesCategories: { [OAK]: 'broadleaf', [BEECH]: 'broadleaf' }, ...o,
  });
  return { inventory, result };
};
/** Les volumes affichés séparent nombre et unité (et les milliers) par une espace insécable (display.ts). */
const nb = (s: string) => s.replace(/ /g, '\u00a0');
const COEF: StackedConversionCoefficient = {
  value: 1.5, direction: 'STERE_PER_M3', source: 'Coefficient FICTIF de test (aucune source réelle)', context: 'Test : bûches de 1 m, rangement fictif',
  justification: 'Valeur de test choisie pour le calcul à la main', chosenBy: 'gestionnaire-test', chosenAt: '2026-12-07',
};

describe('5D-D2c lot G1 — D2C-D8 et R-04 : total partiel', () => {
  it('LG-01 total partiel libellé, effectifs, motifs, aucune valeur à l’hectare', () => {
    const { inventory, result } = run(INV_IN.trees);
    const s = volumeSummary(inventory, result, { kind: 'total' });
    const official = result.status === 'COMPUTED' ? result.rows.find((r) => r.metric === 'volume' && r.group.kind === 'total')?.value.status : null;
    check({ id: 'LG-01', title: 'Hêtre non couvert par la méthode : total PARTIEL des 2 chênes = 0,4 + 0,9 = 1,3 m³ (affiché 1,300 m³), 3 inventoriés, 2 cubés, 1 non cubé avec motif ; aucune valeur à l’hectare ; ligne officielle inchangée (non évaluable)', input: 't1, t2 chênes ; t3 hêtre',
      expected: { status: 'PARTIAL', label: PARTIAL_LABEL, inv: 3, cubed: 2, notCubed: 1, reasons: [{ reason: 'SPECIES_NOT_COVERED_BY_METHOD', treeIds: ['t3'] }], value: 1.3, display: nb('1,300 m³'), perHa: 'PARTIAL_TOTAL_NO_PER_HA',
        limits: ['PARTIAL_TOTAL_NOT_STAND_VOLUME', 'NO_PER_HA_WHEN_PARTIAL', 'UNKNOWN_IS_NOT_ZERO'], official: 'NON_EVALUABLE' },
      obtained: { status: s.status, label: s.label, inv: s.inventoried, cubed: s.cubed, notCubed: s.notCubed, reasons: s.reasons,
        value: s.volume.status === 'COMPUTED' ? Number(s.volume.value.toFixed(12)) : null, display: s.volume.status === 'COMPUTED' ? s.volume.display : null,
        perHa: s.volumePerHa.status === 'NON_EVALUABLE' ? s.volumePerHa.reason : 'VALEUR', limits: s.limits, official } });
  });
  it('LG-02 complet : valeurs identiques aux lignes du calcul, valeur à l’hectare conservée', () => {
    const { inventory, result } = run([tr('t1', OAK, 20), tr('t2', OAK, 30)]);
    const s = volumeSummary(inventory, result, { kind: 'total' });
    check({ id: 'LG-02', title: 'Tous les arbres cubés : COMPLET, 1,3 m³ et 1,3 / 0,5 = 2,6 m³/ha (affichés 1,300 m³ et 2,600 m³/ha), aucune limite', input: 'chênes seuls',
      expected: { status: 'COMPLETE', v: nb('1,300 m³'), ha: nb('2,600 m³/ha'), limits: [], notCubed: 0 },
      obtained: { status: s.status, v: s.volume.status === 'COMPUTED' ? s.volume.display : null, ha: s.volumePerHa.status === 'COMPUTED' ? s.volumePerHa.display : null, limits: s.limits, notCubed: s.notCubed } });
  });
  it('LG-03 groupes : essence entièrement non cubée, classe partielle', () => {
    const { inventory, result } = run(INV_IN.trees);
    const all = volumeSummaries(inventory, result);
    const beech = all.find((x) => x.group.kind === 'species' && x.group.key === BEECH);
    const c20 = all.find((x) => x.group.kind === 'class' && x.group.code === 'C20');
    const oak = all.find((x) => x.group.kind === 'species' && x.group.key === OAK);
    check({ id: 'LG-03', title: 'Hêtre : AUCUN arbre cubé (inconnu, jamais zéro) ; classe 20 : partielle (chêne 0,4 m³, hêtre non cubé) ; chêne : complet', input: 'groupes',
      expected: { beech: 'NONE', beechVol: 'NO_TREE_CUBED', c20: 'PARTIAL', c20v: nb('0,400 m³'), oak: 'COMPLETE', groups: 5 },
      obtained: { beech: beech?.status, beechVol: beech?.volume.status === 'NON_EVALUABLE' ? beech.volume.reason : 'VALEUR', c20: c20?.status, c20v: c20?.volume.status === 'COMPUTED' ? c20.volume.display : null,
        oak: oak?.status, groups: all.length } });
  });
  it('LG-04 définitions hétérogènes parmi les arbres cubés : aucun total partiel', () => {
    const other = { ...FICTIVE, id: 'm-g1b', methodCode: 'FICTIF_G1B', speciesScope: [BEECH], volumeDefinition: { ...FICTIVE.volumeDefinition, kind: 'TOTAL_AERIAL' as const, sourceLabel: 'Autre volume fictif' } };
    const trees = [...INV_IN.trees, { ...tr('t4', 'abies_alba', 25) }];
    const { inventory, result } = run(trees, {
      methods: [FICTIVE, other], qualifications: [QV(FICTIVE.id), QV(other.id)], speciesCategories: { [OAK]: 'broadleaf', [BEECH]: 'broadleaf', abies_alba: 'conifer' },
      assignments: [
        { id: 'a1', scope: { kind: 'SPECIES', codes: [OAK] }, methodVersionId: FICTIVE.id, parameters: {}, reason: 'test', decidedBy: 'g', decidedAt: '2026-12-07' },
        { id: 'a2', scope: { kind: 'SPECIES', codes: [BEECH] }, methodVersionId: other.id, parameters: {}, reason: 'test', decidedBy: 'g', decidedAt: '2026-12-07' },
      ],
    });
    const s = volumeSummary(inventory, result, { kind: 'total' });
    check({ id: 'LG-04', title: 'Chênes (bois fort tige) et hêtre (volume total aérien) cubés, sapin non cubé : partiel sans somme (définitions différentes)', input: 'deux définitions',
      expected: { status: 'PARTIAL', volume: 'VOLUME_DEFINITIONS_HETEROGENEOUS', cubed: 3, notCubed: 1 },
      obtained: { status: s.status, volume: s.volume.status === 'NON_EVALUABLE' ? s.volume.reason : 'VALEUR', cubed: s.cubed, notCubed: s.notCubed } });
  });
  it('LG-05 autre inventaire : refusé', () => {
    const a = run(INV_IN.trees);
    const b = run([tr('t1', OAK, 21)]);
    check({ id: 'LG-05', title: 'Cubage d’un autre inventaire : aucune restitution', input: '—', expected: 'INVENTORY_MISMATCH', obtained: volumeSummary(a.inventory, b.result, { kind: 'total' }).label });
  });
});

describe('5D-D2c lot G1 — D2C-D10 et R-10 : stère', () => {
  it('LG-06 conversion seulement avec un coefficient choisi, sourcé, conservé', () => {
    const { inventory, result } = run([tr('t1', OAK, 20), tr('t2', OAK, 30)]);
    const v = volumeSummary(inventory, result, { kind: 'total' }).volume;
    const st = convertToStacked(v, false, COEF);
    const inv = convertToStacked(v, false, { ...COEF, value: 0.65, direction: 'M3_PER_STERE' });
    check({ id: 'LG-06', title: '1,3 m³ × 1,5 st/m³ (fictif) = 1,950 st ; sens inverse 1,3 / 0,65 = 2,000 st ; volume d’origine et coefficient conservés', input: 'coefficient fictif',
      expected: { v: 1.95, d: nb('1,950 st'), from: 1.3, coef: COEF, inv: nb('2,000 st'), unit: STACKED_VOLUME_UNITS[0].code },
      obtained: { v: st.status === 'CONVERTED' ? Number(st.value.toFixed(12)) : null, d: st.status === 'CONVERTED' ? st.display : null, from: st.status === 'CONVERTED' ? Number(st.fromSolidM3.toFixed(12)) : null,
        coef: st.status === 'CONVERTED' ? st.coefficient : null, inv: inv.status === 'CONVERTED' ? inv.display : null, unit: st.status === 'CONVERTED' ? st.unit : null } });
  });
  it('LG-07 aucune conversion automatique ni incomplète', () => {
    const { inventory, result } = run([tr('t1', OAK, 20)]);
    const v = volumeSummary(inventory, result, { kind: 'total' }).volume;
    const r = (c: StackedConversionCoefficient | null) => { const x = convertToStacked(v, false, c); return x.status === 'NON_EVALUABLE' ? `${x.reason}:${x.missing.join(',')}` : 'CONVERTI'; };
    check({ id: 'LG-07', title: 'Sans coefficient ; coefficient nul ; sans source ; sans justification ; sens inconnu : non évaluable avec motif', input: 'coefficients',
      expected: { none: 'CONVERSION_COEFFICIENT_NOT_CHOSEN:coefficient', zero: 'CONVERSION_COEFFICIENT_INCOMPLETE:value', noSource: 'CONVERSION_COEFFICIENT_INCOMPLETE:source',
        noJustif: 'CONVERSION_COEFFICIENT_INCOMPLETE:justification', dir: 'CONVERSION_COEFFICIENT_INCOMPLETE:direction' },
      obtained: { none: r(null), zero: r({ ...COEF, value: 0 }), noSource: r({ ...COEF, source: ' ' }), noJustif: r({ ...COEF, justification: '' }), dir: r({ ...COEF, direction: 'AUTO' as never }) } });
  });
  it('LG-08 total partiel converti : reste partiel ; volume inconnu : reste inconnu ; valeur à l’hectare jamais convertie', () => {
    const { inventory, result } = run(INV_IN.trees);
    const s = volumeSummary(inventory, result, { kind: 'total' });
    const p = convertToStacked(s.volume, s.status === 'PARTIAL', COEF);
    const beech = volumeSummaries(inventory, result).find((x) => x.group.kind === 'species' && x.group.key === BEECH)!;
    const ha = run([tr('t1', OAK, 20)]);
    const perHa = volumeSummary(ha.inventory, ha.result, { kind: 'total' }).volumePerHa;
    const r = (x: ReturnType<typeof convertToStacked>) => (x.status === 'NON_EVALUABLE' ? x.reason : 'CONVERTI');
    check({ id: 'LG-08', title: 'Partiel 1,3 m³ → 1,950 st marqué partiel ; hêtre inconnu → non évaluable ; m³/ha → refusé', input: '—',
      expected: { partial: true, d: nb('1,950 st'), unknown: 'SOLID_VOLUME_NOT_AVAILABLE', perHa: 'SOLID_VOLUME_UNIT_NOT_M3' },
      obtained: { partial: p.status === 'CONVERTED' ? p.partial : null, d: p.status === 'CONVERTED' ? p.display : null, unknown: r(convertToStacked(beech.volume, true, COEF)), perHa: r(convertToStacked(perHa, false, COEF)) } });
  });
  it('LG-09 affichage : trois décimales exactement, unité distincte', () => {
    check({ id: 'LG-09', title: 'Stère affiché à 3 décimales avec « st », jamais confondu avec m³', input: [1254.32, 0.5],
      expected: [nb('1 254,320 st'), nb('0,500 st'), nb('0,500 m³')], obtained: [formatVolume(1254.32, 'stere'), formatVolume(0.5, 'stere'), formatVolume(0.5, 'm3')] });
  });
});

describe('5D-D2c lot G1 — R-01 : comparaisons « B + C »', () => {
  const unspecified = { ...FICTIVE, volumeDefinition: { ...FICTIVE.volumeDefinition, bark: 'UNSPECIFIED' as const } };
  it('LG-10 écorce non précisée : aucun écart chiffré, même à définition identique', () => {
    const trees = [tr('t1', OAK, 20), tr('t2', OAK, 30)];
    const inventory = computeCaliperInventory({ ...INV_IN, trees });
    const mk = (m: VolumeMethodVersion, label: string) => computeCubage({
      label, inventory, methods: [m], manualVolumes: [], territoryCode: null, acceptClassRepresentativeDiameter: false,
      assignments: [{ id: `a-${label}`, scope: { kind: 'ALL_TREES' }, methodVersionId: m.id, parameters: {}, reason: 'test', decidedBy: 'g', decidedAt: '2026-12-07' }],
      qualifications: [{ ...QV(m.id), level: 'EXPERIMENTAL' }], barkProfile: null, speciesCategories: { [OAK]: 'broadleaf' },
    });
    const a = mk(unspecified, 'A');
    const b = mk({ ...unspecified, id: 'm-g1-x', methodCode: 'FICTIF_G1X', content: { kind: 'FORMULA', expression: { fn: 'div', args: [{ fn: 'mul', args: [{ var: 'd' }, { var: 'd' }] }, { literal: 2000 }] } },
      tests: unspecified.tests.map((t) => ({ ...t, expected: t.expected / 2 })) }, 'B');
    const c = compareCubage(a, b);
    const total = c.status === 'COMPUTED' ? c.rows.find((x) => x.metric === 'volume' && x.group.kind === 'total') : undefined;
    check({ id: 'LG-10', title: 'Deux volumes « écorce non précisée » de même définition : NON comparables (BARK_CONVENTION_UNSPECIFIED), valeurs et définitions côte à côte, aucun écart', input: 'UNSPECIFIED × 2',
      expected: { status: 'NOT_COMPARABLE', reason: 'BARK_CONVENTION_UNSPECIFIED', defs: ['UNSPECIFIED', 'UNSPECIFIED'], diff: false },
      obtained: { status: total?.status, reason: total?.status === 'NOT_COMPARABLE' ? total.reason : null,
        defs: total?.status === 'NOT_COMPARABLE' ? [total.definitions.reference?.bark, total.definitions.candidate?.bark] : null, diff: total !== undefined && 'absoluteDifference' in total } });
  });
  it('LG-11 définitions différentes : affichées côte à côte', () => {
    const trees = [tr('t1', OAK, 20)];
    const inventory = computeCaliperInventory({ ...INV_IN, trees });
    const other = { ...FICTIVE, id: 'm-g1c', methodCode: 'FICTIF_G1C', volumeDefinition: { ...FICTIVE.volumeDefinition, kind: 'TOTAL_AERIAL' as const, sourceLabel: 'Autre (test)' } };
    const mk = (m: VolumeMethodVersion, label: string) => computeCubage({
      label, inventory, methods: [m], manualVolumes: [], territoryCode: null, acceptClassRepresentativeDiameter: false,
      assignments: [{ id: `a-${label}`, scope: { kind: 'ALL_TREES' }, methodVersionId: m.id, parameters: {}, reason: 'test', decidedBy: 'g', decidedAt: '2026-12-07' }],
      qualifications: [QV(m.id)], barkProfile: IGN, speciesCategories: { [OAK]: 'broadleaf' },
    });
    const c = compareCubage(mk(FICTIVE, 'A'), mk(other, 'B'));
    const total = c.status === 'COMPUTED' ? c.rows.find((x) => x.metric === 'volume' && x.group.kind === 'total') : undefined;
    check({ id: 'LG-11', title: 'Bois fort tige contre volume total aérien : motif VOLUME_DEFINITIONS_DIFFER, les deux définitions restituées', input: 'définitions',
      expected: { reason: 'VOLUME_DEFINITIONS_DIFFER', kinds: ['BOIS_FORT_TIGE', 'TOTAL_AERIAL'] },
      obtained: { reason: total?.status === 'NOT_COMPARABLE' ? total.reason : null, kinds: total?.status === 'NOT_COMPARABLE' ? [total.definitions.reference?.kind, total.definitions.candidate?.kind] : null } });
  });
});
