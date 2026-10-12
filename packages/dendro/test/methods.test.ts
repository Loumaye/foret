import { describe, it, check, P_CONCENTRIC, P_CUSTOM, P_FIXED_500, P_FIXED_R10, P_FULL, P_RELASCOPE, P_RELASCOPE_DISTANCE, P_TYPO, SYNTHETIC_SOURCE } from '@foret/testing';
import { computeInventoryUnit } from '@foret/dendro';
import { TEST_SPECIES } from '@foret/testing';
import { BEECH, OAK, blockingCodes, describeTrees, metric, plot, runFull, runPlots, tree } from './helpers.ts';

const close = { kind: 'close' as const, relTol: 1e-12 };
const efs = (r: ReturnType<typeof runPlots>) => (r.status === 'computed' ? r.weightedTrees.map((t) => t.expansionFactor) : blockingCodes(r));

describe('Inventaire en plein', () => {
  const trees = [tree(OAK, 20), tree(OAK, 40), tree(BEECH, 30)];
  const r = runFull(P_FULL, 0.5, trees);
  const input = { surfaceHa: 0.5, arbres: describeTrees(trees) };
  it('D01a facteur d’expansion', () => check({ id: 'D01a', title: 'Plein : EF = 1 / 0,5 ha = 2 tiges/ha par arbre', input, expected: [2, 2, 2], obtained: efs(r) }));
  it('D01b N/ha', () => check({ id: 'D01b', title: 'Plein : N = 3 / 0,5 = 6 tiges/ha', input, expected: 6, obtained: metric(r, 'n_ha'), compare: close }));
  it('D01c G/ha', () => check({ id: 'D01c', title: 'Plein : G = π/4 × (0,2² + 0,4² + 0,3²) / 0,5 = 0,29π/2 m²/ha', input, expected: (0.29 * Math.PI) / 2, obtained: metric(r, 'g_ha'), compare: close }));
  it('D01d diamètre moyen', () => check({ id: 'D01d', title: 'Plein : Dm = (20+40+30)/3 = 30 cm', input, expected: 30, obtained: metric(r, 'dm'), compare: close }));
  it('D01e Dg', () => check({ id: 'D01e', title: 'Plein : Dg = √((400+1600+900)/3) cm', input, expected: Math.sqrt(2900 / 3), obtained: metric(r, 'dg'), compare: close }));
  it('D01f pas d’erreur d’échantillonnage', () =>
    check({ id: 'D01f', title: 'Plein : aucune erreur d’échantillonnage attribuée', input, expected: 'absente', obtained: r.status === 'computed' && r.metrics.n_ha.status === 'computed' && r.metrics.n_ha.value.uncertainty === undefined ? 'absente' : 'présente' }));
});

describe('Placette surfacique', () => {
  it('D02 EF placette 500 m²', () => {
    const p = [plot('A', [tree(OAK, 25), tree(BEECH, 35)])];
    check({ id: 'D02', title: 'Placette 500 m² : EF = 10 000 / 500 = 20 tiges/ha', input: { protocole: 'P_FIXED_500', arbres: describeTrees(p[0]?.trees ?? []) }, expected: [20, 20], obtained: efs(runPlots(P_FIXED_500, p)) });
  });
  const pA = plot('A', [tree(OAK, 20), tree(BEECH, 30)]);
  const pB = plot('B', [tree(OAK, 40)]);
  const r = runPlots(P_FIXED_500, [pA, pB]);
  const input = { protocole: 'P_FIXED_500', placetteA: describeTrees(pA.trees), placetteB: describeTrees(pB.trees) };
  it('D03a N/ha moyenne des placettes', () => check({ id: 'D03a', title: '2 placettes : N = (40 + 20) / 2 = 30 tiges/ha', input, expected: 30, obtained: metric(r, 'n_ha'), compare: close }));
  it('D03b G/ha', () => check({ id: 'D03b', title: '2 placettes : G = (20·π/4·0,13 + 20·π/4·0,16) / 2 = 0,725π m²/ha', input, expected: 0.725 * Math.PI, obtained: metric(r, 'g_ha'), compare: close }));
  it('D03c Dm', () => check({ id: 'D03c', title: '2 placettes : Dm = ((20·50 + 20·40)/2) / 30 = 30 cm', input, expected: 30, obtained: metric(r, 'dm'), compare: close }));
  it('D03d Dg', () => check({ id: 'D03d', title: '2 placettes : Dg = √(((20·1300 + 20·1600)/2) / 30) cm', input, expected: Math.sqrt(29000 / 30), obtained: metric(r, 'dg'), compare: close }));
  it('D03e erreur-type de N', () =>
    check({ id: 'D03e', title: 'Erreur-type de N entre placettes : s = 14,142, n = 2 → 10 tiges/ha', input, expected: 10, obtained: r.status === 'computed' && r.metrics.n_ha.status === 'computed' ? r.metrics.n_ha.value.uncertainty?.value : null, compare: close }));
  it('D04 placette définie par son rayon', () => {
    const p = [plot('A', [tree(OAK, 30)])];
    check({ id: 'D04', title: 'Rayon 10 m : EF = 10 000 / (π·10²)', input: { protocole: 'P_FIXED_R10', arbres: describeTrees(p[0]?.trees ?? []) }, expected: [10000 / (100 * Math.PI)], obtained: efs(runPlots(P_FIXED_R10, p)), compare: close });
  });
  it('D05 correction de pente', () => {
    const proto = { ...P_FIXED_500, slopeCorrection: 'projected_area_cosine' as const };
    const p = [plot('A', [tree(OAK, 30)], { slopePct: 100 })];
    check({ id: 'D05', title: 'Pente 100 % : surface horizontale = 500 × cos 45° → EF = 20√2', input: { surfaceM2: 500, pentePct: 100 }, expected: [20 * Math.SQRT2], obtained: efs(runPlots(proto, p)), compare: close });
  });
  it('D06 placette vide incluse dans la moyenne', () => {
    const r2 = runPlots(P_FIXED_500, [plot('A', [tree(OAK, 30)]), plot('B', [])]);
    check({ id: 'D06', title: 'Placette vide comptée à zéro : N = (20 + 0) / 2 = 10', input: { placetteA: '1 arbre', placetteB: 'vide' }, expected: 10, obtained: metric(r2, 'n_ha'), compare: close });
  });
});

describe('Placette concentrique', () => {
  const pA = plot('A', [tree(OAK, 20), tree(BEECH, 40)]);
  const r = runPlots(P_CONCENTRIC, [pA]);
  const input = { anneaux: '[7,5 ; 30[ cm sur 5 m, [30 ; ∞[ cm sur 10 m', arbres: describeTrees(pA.trees) };
  it('D07a EF par anneau', () => check({ id: 'D07a', title: 'EF = 10 000/(π·5²) pour 20 cm, 10 000/(π·10²) pour 40 cm', input, expected: [10000 / (25 * Math.PI), 10000 / (100 * Math.PI)], obtained: efs(r), compare: close }));
  it('D07b N/ha', () => check({ id: 'D07b', title: 'N = somme des EF', input, expected: 10000 / (25 * Math.PI) + 10000 / (100 * Math.PI), obtained: metric(r, 'n_ha'), compare: close }));
  it('D08 diamètre hors anneaux', () => {
    const p = [plot('A', [tree(OAK, 5)])];
    check({ id: 'D08', title: 'Arbre de 5 cm sous la classe du plus petit anneau : refus', input: { arbres: describeTrees(p[0]?.trees ?? []) }, expected: ['DBH_OUTSIDE_RINGS'], obtained: blockingCodes(runPlots(P_CONCENTRIC, p)) });
  });
  it('D09 borne de classe', () => {
    const p = [plot('A', [tree(OAK, 30)])];
    check({ id: 'D09', title: '30 cm exactement : borne inférieure incluse, grand anneau', input: { arbres: describeTrees(p[0]?.trees ?? []) }, expected: [10000 / (100 * Math.PI)], obtained: efs(runPlots(P_CONCENTRIC, p)), compare: close });
  });
});

describe('Relascope', () => {
  const pA = plot('A', [tree(OAK, 20), tree(BEECH, 35), tree(OAK, 50)]);
  const r = runPlots(P_RELASCOPE, [pA]);
  const input = { bafM2Ha: 1, arbres: describeTrees(pA.trees) };
  const g = (d: number) => (Math.PI * (d / 100) ** 2) / 4;
  it('D10a G/ha = BAF × nombre d’arbres comptés', () => check({ id: 'D10a', title: 'BAF 1 : G = 3 × 1 = 3 m²/ha quels que soient les diamètres', input, expected: 3, obtained: metric(r, 'g_ha'), compare: close }));
  it('D10b N/ha = Σ BAF/g', () => check({ id: 'D10b', title: 'N = Σ 1/g_i', input, expected: 1 / g(20) + 1 / g(35) + 1 / g(50), obtained: metric(r, 'n_ha'), compare: close }));
  it('D11 arbre limite compté demi', () => {
    const proto = { ...P_RELASCOPE, borderlineTreeRule: { mode: 'count_half' as const } };
    const p = [plot('A', [tree(OAK, 20), tree(OAK, 30), tree(BEECH, 40, { borderline: true })])];
    check({ id: 'D11', title: 'Règle « compté demi » : G = 1 + 1 + 0,5 = 2,5 m²/ha', input: { arbres: describeTrees(p[0]?.trees ?? []) }, expected: 2.5, obtained: metric(runPlots(proto, p), 'g_ha'), compare: close });
  });
  it('D12 contrôle de distance', () => {
    const p = [plot('A', [tree(OAK, 30, { borderline: true, distanceM: 7.5 }), tree(OAK, 30, { borderline: true, distanceM: 7.6 })])];
    check({ id: 'D12', title: 'BAF 4, d = 30 cm : distance limite 30/(2·√4) = 7,5 m ; 7,5 m retenu, 7,6 m exclu → G = 4', input: { bafM2Ha: 4, arbres: describeTrees(p[0]?.trees ?? []) }, expected: 4, obtained: metric(runPlots(P_RELASCOPE_DISTANCE, p), 'g_ha'), compare: close });
  });
  it('D13 arbre limite exclu', () => {
    const proto = { ...P_RELASCOPE, borderlineTreeRule: { mode: 'exclude' as const } };
    const p = [plot('A', [tree(OAK, 20), tree(BEECH, 40, { borderline: true })])];
    check({ id: 'D13', title: 'Règle « exclu » : G = 1 m²/ha', input: { arbres: describeTrees(p[0]?.trees ?? []) }, expected: 1, obtained: metric(runPlots(proto, p), 'g_ha'), compare: close });
  });
});

describe('Protocole personnalisé', () => {
  it('D14 formule déclarée par le protocole', () => {
    const p = [plot('A', [tree(OAK, 20), tree(BEECH, 30)], { params: { plot_area_m2: 400 } })];
    check({ id: 'D14', title: 'EF = 10 000 / 400 = 25 ; N = 50 tiges/ha', input: { formule: '10000 / plot_area_m2', plot_area_m2: 400, arbres: 2 }, expected: { efs: [25, 25], n: 50 }, obtained: { efs: efs(runPlots(P_CUSTOM, p)), n: metric(runPlots(P_CUSTOM, p), 'n_ha') }, compare: close });
  });
  it('D15 paramètre de placette manquant', () => {
    const p = [plot('A', [tree(OAK, 20)])];
    check({ id: 'D15', title: 'Paramètre plot_area_m2 absent : refus', input: { params: {} }, expected: ['PLOT_PARAM_MISSING'], obtained: blockingCodes(runPlots(P_CUSTOM, p)) });
  });
  it('D16 protocole personnalisé non validé', () => {
    const p = [plot('A', [tree(OAK, 20)], { params: { plot_area_m2: 400 } })];
    check({ id: 'D16', title: 'Protocole DRAFT : refus de calcul', input: { status: 'DRAFT' }, expected: ['PROTOCOL_NOT_ACTIVE'], obtained: blockingCodes(runPlots({ ...P_CUSTOM, status: 'DRAFT' }, p)) });
  });
});

describe('Inventaire typologique', () => {
  const typology = {
    typologyVersionId: 'typo-synth-v1',
    typologyStatus: 'ACTIVE' as const,
    typeCode: 'T1',
    sourceRef: SYNTHETIC_SOURCE,
    metrics: { n_ha: { value: 600, unit: 'stems_ha' }, g_ha: { value: 25, unit: 'm2_ha' }, dg: { value: 0.3, unit: 'm' } },
  };
  const r = computeInventoryUnit({ inventoryUnitId: 'UG-T', protocol: P_TYPO, speciesCatalog: TEST_SPECIES, typology });
  it('D17 valeurs du type, provenance estimée', () =>
    check({
      id: 'D17',
      title: 'Type synthétique T1 : N et G repris du type, provenance « estimated »',
      input: typology,
      expected: { n: 600, g: 25, provenance: 'estimated' },
      obtained: { n: metric(r, 'n_ha'), g: metric(r, 'g_ha'), provenance: r.status === 'computed' && r.metrics.n_ha.status === 'computed' ? r.metrics.n_ha.value.provenance : null },
    }));
  it('D18 conversion d’unité du type', () => check({ id: 'D18', title: 'Dg du type 0,3 m converti en 30 cm', input: typology.metrics.dg, expected: 30, obtained: metric(r, 'dg'), compare: close }));
  it('D19 métrique non décrite', () => check({ id: 'D19', title: 'Dm non décrit par le type : non calculable', input: typology.metrics, expected: 'NOT_COMPUTABLE:NOT_DESCRIBED_BY_TYPE', obtained: metric(r, 'dm') }));
  it('D20 typologie non active', () => {
    const r2 = computeInventoryUnit({ inventoryUnitId: 'UG-T', protocol: P_TYPO, speciesCatalog: TEST_SPECIES, typology: { ...typology, typologyStatus: 'DRAFT' } });
    check({ id: 'D20', title: 'Typologie DRAFT : refus', input: { typologyStatus: 'DRAFT' }, expected: ['TYPOLOGY_NOT_ACTIVE'], obtained: blockingCodes(r2) });
  });
});
