/**
 * 5D-D2c lot C — tests LCP-* : classes de 5 cm centrées et seuil (D2C-D3, R-03), exceptions de hauteur de mesure
 * (D2C-D2), arbres limites (D2C-D13), nouvelles campagnes de terrain et archives (R-07). Données SYNTHÉTIQUES.
 */
import { describe, it, check, TEST_SPECIES } from '@foret/testing';
import {
  computeCaliperInventory, fieldAcquisitionReadiness, findRow, protocolHomogeneity,
  type CaliperInventoryInput, type CaliperResult, type CaliperTree, type CampaignContext, type FieldProtocolSnapshot, type HeightExceptionRule,
} from '@foret/caliper-inventory';
import type { DbhClassScheme } from '@foret/inventory-protocol';

const OAK = 'quercus_petraea';
/** Convention du gestionnaire : classes de 5 cm centrées, borne inférieure incluse, supérieure exclue (D2C-D3). */
const CENTERED: DbhClassScheme = {
  code: 'C5_CENTREES', classes: [10, 15, 20, 25, 30, 35, 40, 45].map((c) => ({ code: String(c), minCm: c - 2.5, maxCm: c + 2.5 })),
};
const tr = (id: string, d: number | string, extra: Partial<CaliperTree> = {}): CaliperTree => ({
  id, plotId: null, speciesCode: OAK, diameter: typeof d === 'number' ? { kind: 'MEASURED', valueCm: d } : { kind: 'CLASS_READING', classCode: d },
  measurementHeight: { status: 'NOMINAL' }, totalHeightM: null, ...extra,
});
const BASE: CaliperInventoryInput = {
  inventoryRef: { campaign: 'CAMP-LCP', stand: null, protocol: 'P@1' }, speciesCatalog: [...TEST_SPECIES],
  design: { kind: 'full_census', inventoriedAreaHa: 1, areaBasis: 'HORIZONTAL' },
  threshold: { status: 'DECLARED', valueCm: 7.5, operator: 'GTE', sourceRef: 'P@1' }, nominalMeasurementHeightM: 1.3, classScheme: CENTERED, representativeConvention: null,
  trees: [],
};
const run = (o: Partial<CaliperInventoryInput>): CaliperResult => computeCaliperInventory({ ...BASE, ...o });
const tree = (r: CaliperResult, id: string) => (r.status === 'COMPUTED' ? r.trees.find((t) => t.id === id) : undefined);
const nVal = (r: CaliperResult, metric: 'n' | 'n_ha' | 'g' = 'n') => {
  if (r.status !== 'COMPUTED') return `INVALID:${r.issues.map((i) => i.code).join(',')}`;
  const row = findRow(r.rows, metric, { kind: 'total' });
  return row === undefined ? 'ABSENT' : row.value.status === 'COMPUTED' ? row.value.value : `NE:${row.value.reason}`;
};

describe('5D-D2c lot C — D2C-D3 classes et seuil', () => {
  it('LCP-01 classes de 5 cm centrées : bornes exactes', () => {
    const ds = [7.5, 12.4999, 12.5, 17.4999, 17.5, 22.4999, 22.5, 47.4999];
    const r = run({ trees: ds.map((d, i) => tr(`t${i}`, d)) });
    check({ id: 'LCP-01', title: '[7,5 ; 12,5[ = 10 ; 12,5 → 15 ; 17,5 → 20 (la classe 20 n’est pas 15–20 cm) ; 22,5 → 25 ; 47,4999 → 45', input: ds,
      expected: ['10', '10', '15', '15', '20', '20', '25', '45'],
      obtained: ds.map((_, i) => { const t = tree(r, `t${i}`); return t?.dbhClass.status === 'AVAILABLE' ? t.dbhClass.code : t?.dbhClass.reason; }) });
  });
  it('LCP-02 seuil sur une borne (≥ 17,5) : pas de chevauchement', () => {
    const r = run({ threshold: { status: 'DECLARED', valueCm: 17.5, operator: 'GTE', sourceRef: 'P@1' }, trees: [tr('c20', '20'), tr('c15', '15')] });
    check({ id: 'LCP-02', title: 'Lecture de classe 20 = population ; classe 15 = sous le seuil ; extrapolation possible', input: '≥ 17,5',
      expected: ['IN', 'BELOW_THRESHOLD', 1], obtained: [tree(r, 'c20')?.population, tree(r, 'c15')?.population, nVal(r, 'n_ha')] });
  });
  it('LCP-03 seuil traversant une classe (20 cm dans la classe 20) : non évaluable', () => {
    const r = run({ threshold: { status: 'DECLARED', valueCm: 20, operator: 'GTE', sourceRef: 'P@1' }, trees: [tr('c20', '20'), tr('m21', 21)] });
    check({ id: 'LCP-03', title: 'Chevauchement détecté (CLASS_STRADDLES_THRESHOLD) ; indicateurs à l’hectare bloqués ; un diamètre mesuré reste tranché', input: 'seuil 20',
      expected: ['UNRESOLVED', 'CLASS_STRADDLES_THRESHOLD', 'IN', 'NE:POPULATION_MEMBERSHIP_UNRESOLVED'],
      obtained: [tree(r, 'c20')?.population, tree(r, 'c20')?.populationReason, tree(r, 'm21')?.population, nVal(r, 'n_ha')] });
  });
  it('LCP-04 R-03 (ouverte) : seuil strictement supérieur à 17,5 sur la borne de la classe 20 : bloqué, aucune interprétation', () => {
    const r = run({ threshold: { status: 'DECLARED', valueCm: 17.5, operator: 'GT', sourceRef: 'P@1' }, trees: [tr('c20', '20')] });
    check({ id: 'LCP-04', title: '> 17,5 : un arbre de 17,5 cm serait exclu mais appartient à la classe 20 → population non résolue', input: '> 17,5',
      expected: ['UNRESOLVED', 'NE:POPULATION_MEMBERSHIP_UNRESOLVED'], obtained: [tree(r, 'c20')?.population, nVal(r, 'n_ha')] });
  });
});

describe('5D-D2c lot C — D2C-D2 hauteur réelle de mesure', () => {
  const at = (h: number, reason?: 'FORK' | 'DEFECT_AT_HEIGHT' | 'OTHER'): Partial<CaliperTree> => ({ measurementHeight: reason === undefined ? { status: 'ACTUAL', valueM: h } : { status: 'ACTUAL', valueM: h, exceptionReason: reason } });
  const FORK_ALL: HeightExceptionRule = { ref: 'P@1#fourche', reason: 'FORK', minHeightM: 0.8, maxHeightM: 1.29, appliesTo: ['POPULATION', 'CLASS', 'BASAL_AREA', 'VOLUME'] };
  it('LCP-05 sans règle : diamètre inutilisable, motif affiché, jamais converti à 1,30 m', () => {
    const r = run({ trees: [tr('a', 20, at(1.1, 'FORK')), tr('b', 20, at(1.1)), tr('u', 20, { measurementHeight: { status: 'UNKNOWN' } })] });
    check({ id: 'LCP-05', title: 'Motif relevé sans règle du protocole, ou sans motif : MEASUREMENT_HEIGHT_MISMATCH ; hauteur inconnue : MEASUREMENT_HEIGHT_UNKNOWN (jamais 1,30 m présumé)', input: '1,10 m',
      expected: ['MEASUREMENT_HEIGHT_MISMATCH', 'MEASUREMENT_HEIGHT_MISMATCH', 'MEASUREMENT_HEIGHT_UNKNOWN'],
      obtained: ['a', 'b', 'u'].map((id) => { const t = tree(r, id); return t?.dbh.status === 'NOT_AVAILABLE' ? t.dbh.reason : 'AVAILABLE'; }) });
  });
  it('LCP-06 règle documentée couvrant tous les usages : diamètre accepté tel quel, tracé', () => {
    const r = run({ heightExceptionRules: [FORK_ALL], trees: [tr('a', 20, at(1.1, 'FORK'))] });
    const t = tree(r, 'a');
    check({ id: 'LCP-06', title: 'Diamètre 20 cm conservé (aucune correction), exception citée, population et classe résolues ; avertissement de traçabilité', input: FORK_ALL,
      expected: { d: 20, rule: 'P@1#fourche', pop: 'IN', cls: '20', warn: true },
      obtained: { d: t?.dbh.status === 'AVAILABLE' ? t.dbh.valueCm : null, rule: t?.measurementException?.ruleRef, pop: t?.population, cls: t?.dbhClass.status === 'AVAILABLE' ? t.dbhClass.code : null,
        warn: r.status === 'COMPUTED' && r.issues.some((i) => i.code === 'TREES_MEASURED_UNDER_HEIGHT_EXCEPTION') } });
  });
  it('LCP-07 règle limitée à certains usages : les autres restent bloqués', () => {
    const r = run({ heightExceptionRules: [{ ...FORK_ALL, appliesTo: ['BASAL_AREA'] }], trees: [tr('a', 20, at(1.1, 'FORK'))] });
    const t = tree(r, 'a');
    check({ id: 'LCP-07', title: 'G accepté ; classe et appartenance : HEIGHT_EXCEPTION_NOT_APPLICABLE', input: 'BASAL_AREA seulement',
      expected: ['AVAILABLE', 'HEIGHT_EXCEPTION_NOT_APPLICABLE', 'UNRESOLVED', 'HEIGHT_EXCEPTION_NOT_APPLICABLE'],
      obtained: [t?.basalAreaM2.status, t?.dbhClass.status === 'NOT_AVAILABLE' ? t.dbhClass.reason : 'AVAILABLE', t?.population, t?.populationReason] });
  });
  it('LCP-08 hors bornes, autre motif ou deux règles : comportement strict', () => {
    const out = run({ heightExceptionRules: [FORK_ALL], trees: [tr('a', 20, at(0.5, 'FORK')), tr('b', 20, at(1.1, 'DEFECT_AT_HEIGHT'))] });
    const two = run({ heightExceptionRules: [FORK_ALL, { ...FORK_ALL, ref: 'P@1#bis' }], trees: [tr('c', 20, at(1.1, 'FORK'))] });
    const reason = (r: CaliperResult, id: string) => { const t = tree(r, id); return t?.dbh.status === 'NOT_AVAILABLE' ? t.dbh.reason : 'AVAILABLE'; };
    check({ id: 'LCP-08', title: 'Hauteur hors bornes, motif non couvert, règles ambiguës : MEASUREMENT_HEIGHT_MISMATCH', input: '—',
      expected: ['MEASUREMENT_HEIGHT_MISMATCH', 'MEASUREMENT_HEIGHT_MISMATCH', 'MEASUREMENT_HEIGHT_MISMATCH'], obtained: [reason(out, 'a'), reason(out, 'b'), reason(two, 'c')] });
  });
  it('LCP-09 règle mal déclarée : refusée', () => {
    const r = run({ heightExceptionRules: [{ ...FORK_ALL, minHeightM: 1.29, maxHeightM: 0.8 }, { ...FORK_ALL, ref: 'x', appliesTo: [] }] });
    check({ id: 'LCP-09', title: 'Bornes inversées, usages vides : entrée invalide', input: '—',
      expected: ['HEIGHT_EXCEPTION_RULE_BOUNDS_INVALID', 'HEIGHT_EXCEPTION_RULE_USES_INVALID'], obtained: r.status === 'INVALID' ? r.issues.map((i) => i.code).sort() : r.status });
  });
});

describe('5D-D2c lot C — D2C-D13 arbres limites', () => {
  const bl = (decision: 'RETAINED' | 'EXCLUDED' | null, ruleRef: string | null = 'P@1#limite', justification: string | null = 'mesure du centre (test)') => ({ borderline: { status: 'FIXED_RADIUS_BOUNDARY' as const, decision, ruleRef, justification } });
  it('LCP-10 décision du forestier conservée ; aucune décision inventée', () => {
    const r = run({ trees: [tr('k', 20, bl('RETAINED')), tr('x', 20, bl('EXCLUDED')), tr('n', 20, bl(null, null, null)), tr('o', 20)] });
    check({ id: 'LCP-10', title: 'RETENU : compté ; EXCLU : hors population ; sans décision : non résolu (extrapolation bloquée)', input: '—',
      expected: ['IN', 'EXCLUDED_BY_PROTOCOL', 'UNRESOLVED', 'BORDERLINE_DECISION_MISSING', 'NE:POPULATION_MEMBERSHIP_UNRESOLVED'],
      obtained: [tree(r, 'k')?.population, tree(r, 'x')?.population, tree(r, 'n')?.population, tree(r, 'n')?.populationReason, nVal(r, 'n_ha')] });
  });
  it('LCP-11 décision sans règle ou sans justification : refusée ; exclu jamais compté', () => {
    const bad = run({ trees: [tr('k', 20, bl('RETAINED', null))] });
    const r = run({ trees: [tr('k', 20, bl('RETAINED')), tr('x', 20, bl('EXCLUDED')), tr('o', 20)] });
    check({ id: 'LCP-11', title: 'BORDERLINE_DECISION_UNJUSTIFIED ; N = 2 (k, o), l’exclu signalé', input: '—',
      expected: { bad: ['BORDERLINE_DECISION_UNJUSTIFIED'], n: 2, warn: true },
      obtained: { bad: bad.status === 'INVALID' ? bad.issues.map((i) => i.code) : bad.status, n: nVal(r), warn: r.status === 'COMPUTED' && r.issues.some((i) => i.code === 'TREES_EXCLUDED_BY_PROTOCOL') } });
  });
});

describe('5D-D2c lot C — R-07 nouvelles campagnes et archives', () => {
  const PROTO = (o: Partial<FieldProtocolSnapshot> = {}): FieldProtocolSnapshot => ({
    profileRef: 'PROFIL@1', protocolVersionRef: 'P@1', profileStatus: 'ACTIVE', profileOrigin: 'DOCUMENTED', measuredQuantity: 'DIAMETER',
    nominalHeight: { status: 'DECLARED', value: 1.3, unit: 'm' }, thresholds: [{ quantity: 'DIAMETER', value: 17.5, unit: 'cm', operator: 'GTE' }], ...o,
  });
  const ctx = (o: Partial<CampaignContext> = {}): CampaignContext => ({ acquisition: 'FIELD_ACQUISITION', protocolVersions: [{ sequence: 1, protocol: PROTO(), justification: null }], barkProfileChosen: true, ...o });
  const st = (c: CampaignContext) => { const r = fieldAcquisitionReadiness(c); return r.status === 'BLOCKED' ? `BLOCKED:${r.missing.join(',')}` : r.status; };
  it('LCP-12 archives : importées et conservées sans obligation rétroactive', () => {
    check({ id: 'LCP-12', title: 'Inventaire historique importé (même aujourd’hui) et campagne non déclarée : pas une acquisition de terrain ; aucun seuil inventé', input: '—',
      expected: ['NOT_FIELD_ACQUISITION', 'NOT_FIELD_ACQUISITION'], obtained: [st(ctx({ acquisition: 'HISTORICAL_IMPORT', protocolVersions: [], barkProfileChosen: false })), st(ctx({ acquisition: 'UNDECLARED', protocolVersions: [] }))] });
  });
  it('LCP-13 nouvelle campagne : seuil, protocole et écorce obligatoires avant la première mesure', () => {
    check({ id: 'LCP-13', title: 'Complet : READY ; sans protocole, sans écorce, seuil absent, opérateur inconnu, seuil en libellé de classe, profil reconstitué ou DRAFT, hauteur nominale inconnue : BLOCKED', input: '—',
      expected: ['READY', 'BLOCKED:PROTOCOL_MISSING', 'BLOCKED:BARK_PROFILE_NOT_CHOSEN', 'BLOCKED:NUMERIC_THRESHOLD_MISSING', 'BLOCKED:THRESHOLD_OPERATOR_UNKNOWN',
        'BLOCKED:NUMERIC_THRESHOLD_MISSING', 'BLOCKED:PROFILE_NOT_DOCUMENTED', 'BLOCKED:PROFILE_NOT_ACTIVE', 'BLOCKED:NOMINAL_HEIGHT_UNDECLARED'],
      obtained: [
        st(ctx()), st(ctx({ protocolVersions: [] })), st(ctx({ barkProfileChosen: false })), st(ctx({ protocolVersions: [{ sequence: 1, protocol: PROTO({ thresholds: [] }), justification: null }] })),
        st(ctx({ protocolVersions: [{ sequence: 1, protocol: PROTO({ thresholds: [{ quantity: 'DIAMETER', value: 17.5, unit: 'cm', operator: 'UNKNOWN' }] }), justification: null }] })),
        st(ctx({ protocolVersions: [{ sequence: 1, protocol: PROTO({ thresholds: [{ quantity: 'CLASS_LABEL', value: null, unit: null, operator: 'GTE' }] }), justification: null }] })),
        st(ctx({ protocolVersions: [{ sequence: 1, protocol: PROTO({ profileOrigin: 'HISTORICAL_RECONSTRUCTION' }), justification: null }] })),
        st(ctx({ protocolVersions: [{ sequence: 1, protocol: PROTO({ profileStatus: 'DRAFT' }), justification: null }] })),
        st(ctx({ protocolVersions: [{ sequence: 1, protocol: PROTO({ nominalHeight: { status: 'UNKNOWN' } }), justification: null }] })),
      ] });
  });
  it('LCP-14 reprise et changement de protocole : version justifiée, mesures non mélangées', () => {
    const v2 = { sequence: 2, protocol: PROTO({ profileRef: 'PROFIL@2', thresholds: [{ quantity: 'DIAMETER' as const, value: 20, unit: 'cm', operator: 'GTE' as const }] }), justification: 'Seuil relevé à 20 cm (test)' };
    const r = fieldAcquisitionReadiness(ctx({ protocolVersions: [{ sequence: 1, protocol: PROTO(), justification: null }, v2] }));
    const h = protocolHomogeneity([{ treeId: 'a', protocolRef: 'PROFIL@1' }, { treeId: 'b', protocolRef: 'PROFIL@2' }]);
    check({ id: 'LCP-14', title: 'Version 2 justifiée : mesures rattachées à PROFIL@2 ; sans justification : BLOCKED ; arbres sous deux seuils : population non homogène', input: v2,
      expected: { ready: 'PROFIL@2', unjust: 'BLOCKED:PROTOCOL_CHANGE_UNJUSTIFIED:2', homogeneous: false, protocols: ['PROFIL@1', 'PROFIL@2'], same: true },
      obtained: { ready: r.status === 'READY' ? r.protocolRef : r.status, unjust: st(ctx({ protocolVersions: [{ sequence: 1, protocol: PROTO(), justification: null }, { ...v2, justification: ' ' }] })),
        homogeneous: h.homogeneous, protocols: h.protocols, same: protocolHomogeneity([{ treeId: 'a', protocolRef: 'PROFIL@1' }, { treeId: 'c', protocolRef: 'PROFIL@1' }]).homogeneous } });
  });
  it('LCP-15 empreinte : les nouvelles entrées (règles, arbres limites) entrent dans l’empreinte ; absentes, rien ne change', () => {
    const a = run({ trees: [tr('a', 20)] });
    const b = run({ trees: [tr('a', 20)], heightExceptionRules: [] });
    const c = run({ trees: [tr('a', 20)], heightExceptionRules: [{ ref: 'r', reason: 'FORK', minHeightM: 1, maxHeightM: 1.2, appliesTo: ['CLASS'] }] });
    const h = (r: CaliperResult) => (r.status === 'COMPUTED' ? r.inputsHash : r.status);
    check({ id: 'LCP-15', title: 'Mêmes données : même empreinte ; règle ajoutée : empreinte différente', input: '—', expected: [true, true], obtained: [h(a) !== h(c), h(b) !== h(c)] });
  });
});
