import { describe, it, check, P_CONCENTRIC, P_CUSTOM, P_FIXED_500, P_FIXED_R10, P_FULL, P_RELASCOPE, P_RELASCOPE_DISTANCE, P_TYPO, SYNTHETIC_SOURCE, syntheticProtocol } from '@foret/testing';
import { protocolUsability, validateProtocolVersion, type InventoryProtocolVersion } from '@foret/inventory-protocol';

const blocking = (v: InventoryProtocolVersion) => validateProtocolVersion(v).filter((i) => i.severity === 'blocking').map((i) => i.code);
const all = (v: InventoryProtocolVersion) => validateProtocolVersion(v).map((i) => `${i.severity}:${i.code}`);

describe('inventory-protocol — versions valides', () => {
  it('P01 les 8 protocoles synthétiques sont valides', () => {
    const fixtures = { P_FULL, P_FIXED_500, P_FIXED_R10, P_CONCENTRIC, P_RELASCOPE, P_RELASCOPE_DISTANCE, P_TYPO, P_CUSTOM };
    check({ id: 'P01', title: 'Aucune erreur bloquante sur les protocoles de test', input: Object.keys(fixtures), expected: Object.fromEntries(Object.keys(fixtures).map((k) => [k, []])), obtained: Object.fromEntries(Object.entries(fixtures).map(([k, v]) => [k, blocking(v)])) });
  });
  it('P02 version DRAFT non utilisable', () => {
    const r = protocolUsability({ ...P_FIXED_500, status: 'DRAFT' });
    check({ id: 'P02', title: 'Protocole DRAFT refusé pour le calcul', input: { status: 'DRAFT' }, expected: ['PROTOCOL_NOT_ACTIVE'], obtained: r.usable ? [] : r.issues.map((i) => i.code) });
  });
});

describe('inventory-protocol — incohérences détectées', () => {
  const cases: [string, string, InventoryProtocolVersion, string][] = [
    ['P03', 'Méthode et formule incompatibles', { ...P_FIXED_500, expansionFormula: { id: 'EF_RELASCOPE', version: 1 } }, 'EXPANSION_FORMULA_MISMATCH'],
    ['P04', 'Version de formule inconnue', { ...P_FIXED_500, expansionFormula: { id: 'EF_FIXED_AREA', version: 99 } }, 'EXPANSION_FORMULA_UNKNOWN_VERSION'],
    ['P05', 'Surface et rayon incohérents', syntheticProtocol('fixed_area_plot', { kind: 'fixed_area_plot', areaM2: 500, radiusM: 10 }), 'PLOT_AREA_RADIUS_INCONSISTENT'],
    ['P06', 'Placette sans surface ni rayon', syntheticProtocol('fixed_area_plot', { kind: 'fixed_area_plot' }), 'PLOT_SIZE_MISSING'],
    ['P07', 'Trou entre classes d’anneaux', syntheticProtocol('concentric_plot', { kind: 'concentric_plot', rings: [{ radiusM: 5, dbhMinCm: 7.5, dbhMaxCm: 25 }, { radiusM: 10, dbhMinCm: 30, dbhMaxCm: null }] }), 'RING_CLASS_GAP'],
    ['P08', 'Chevauchement de classes d’anneaux', syntheticProtocol('concentric_plot', { kind: 'concentric_plot', rings: [{ radiusM: 5, dbhMinCm: 7.5, dbhMaxCm: 35 }, { radiusM: 10, dbhMinCm: 30, dbhMaxCm: null }] }), 'RING_CLASS_OVERLAP'],
    ['P09', 'Rayon non croissant', syntheticProtocol('concentric_plot', { kind: 'concentric_plot', rings: [{ radiusM: 10, dbhMinCm: 7.5, dbhMaxCm: 30 }, { radiusM: 5, dbhMinCm: 30, dbhMaxCm: null }] }), 'RING_RADIUS_NOT_INCREASING'],
    ['P10', 'BAF nul', syntheticProtocol('relascope', { kind: 'relascope', bafM2Ha: 0 }), 'BAF_INVALID'],
    ['P11', 'Protocole personnalisé sans formule', syntheticProtocol('custom', { kind: 'custom', description: 'x' }), 'CUSTOM_EXPANSION_MISSING'],
    ['P12', 'Formule personnalisée avec variable non déclarée', { ...P_CUSTOM, customExpansion: { expression: { var: 'surface' }, variables: [] } }, 'EXPR_UNBOUND_VARIABLE'],
    ['P13', 'Définition de Hdom sans mesure de hauteur', { ...P_FIXED_500, hdomDefinition: { code: 'H', version: 1, sourceRef: SYNTHETIC_SOURCE, rule: { kind: 'designated_trees', aggregation: 'mean_of_designated' } } }, 'HDOM_WITHOUT_HEIGHTS'],
    ['P14', 'Définition de Hdom sans source', { ...P_FIXED_500, heightMeasurement: { mode: 'all_trees' }, hdomDefinition: { code: 'H', version: 1, sourceRef: { kind: 'source_fragment', ref: '' }, rule: { kind: 'designated_trees', aggregation: 'mean_of_designated' } } }, 'HDOM_SOURCE_MISSING'],
    ['P15', 'Classes de diamètre chevauchantes', { ...P_FULL, dbhClasses: { code: 'C', classes: [{ code: 'a', minCm: 0, maxCm: 25 }, { code: 'b', minCm: 20, maxCm: null }] } }, 'DBH_CLASS_OVERLAP'],
    ['P16', 'Méthode par placette sans règle des arbres limites', { ...P_FIXED_500, borderlineTreeRule: { mode: 'not_applicable' } }, 'BORDERLINE_RULE_MISSING'],
    ['P17', 'Correction de pente sur inventaire en plein', { ...P_FULL, slopeCorrection: 'projected_area_cosine' }, 'SLOPE_CORRECTION_NOT_APPLICABLE'],
    ['P18', 'Liste d’essences vide', { ...P_FULL, speciesRecorded: { mode: 'list', codes: [] } }, 'SPECIES_LIST_EMPTY'],
  ];
  for (const [id, title, v, code] of cases) {
    it(`${id} ${title}`, () => check({ id, title, input: { method: v.samplingMethod, plotDesign: v.plotDesign }, expected: true, obtained: blocking(v).includes(code) ? true : blocking(v) }));
  }
  it('P19 trou entre classes de diamètre = avertissement', () => {
    const v = { ...P_FULL, dbhClasses: { code: 'C', classes: [{ code: 'a', minCm: 0, maxCm: 20 }, { code: 'b', minCm: 25, maxCm: null }] } };
    check({ id: 'P19', title: 'Trou de classes signalé en avertissement, non bloquant', input: v.dbhClasses, expected: ['warning:DBH_CLASS_GAP'], obtained: all(v) });
  });
});
