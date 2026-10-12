import { createHash } from 'node:crypto';
import { describe, it, check } from '@foret/testing';
import {
  buildSlopePlan, calculationContext, calculationFingerprint, checkSlopeMethod, convertSlope, ENGINE, pgJsonbSha256, pgJsonbText, SLOPE_METHOD,
  type MethodRow, type SlopeExport, type TopographyRow,
} from '@foret/pedo-engine';

const out = (v: string | null, u: string | null) => convertSlope(v, u).map((o) => (o.status === 'COMPUTED' ? `${o.value} ${o.unit}` : o.reason));

// Ligne réelle de 0023 (spécification recopiée telle que la base la renvoie).
const SLOPE: MethodRow = {
  id: '11111111-1111-4111-8111-111111111111', methodCode: 'slope_unit_conversion', methodVersion: '1', kind: 'CALCULATION', contentStatus: 'SPECIFICATION_LOADED',
  lifecycleStatus: 'APPROVED_FOR_PROJECT', produces: ['SLOPE_DEGREE', 'SLOPE_PERCENT'],
  specification: { units: { in: ['slope_pct', 'deg', 'gon'], out: ['deg', 'slope_pct'] }, formula: 'pct = 100 * tan(radians(deg)); deg = degrees(atan(pct / 100)); deg = gon * 0.9' },
};
const ORG = '00000000-0000-0000-0000-0000000000a1';
const PROP = '30000000-0000-0000-0000-0000000000a1';
const obs = (id: string, v: string | null, u: string | null, extra: Partial<TopographyRow> = {}): TopographyRow => ({
  id, lineageId: id, organizationId: ORG, propertyId: PROP, slopeValue: v, slopeUnit: u, slopeMethod: v === null ? null : 'CLINOMETER', observedOn: '2026-05-12', ...extra,
});
const exp = (o: TopographyRow[], extra: Partial<SlopeExport> = {}): SlopeExport => ({ organizationId: ORG, propertyId: PROP, method: SLOPE, adopted: true, observations: o, existing: [], ...extra });

describe('5D-C2c — conversion mathématique de pente (slope_unit_conversion@1)', () => {
  it('C2CU-01 conversions connues', () => {
    check({ id: 'C2CU-01a', title: '100 % = 45° ; 45° = 100 % ; 50 gon = 45° = 100 %', input: [['100', 'slope_pct'], ['45', 'deg'], ['50', 'gon']],
      expected: [['45 deg', '100 slope_pct'], ['45 deg', '100 slope_pct'], ['45 deg', '100 slope_pct']], obtained: [out('100', 'slope_pct'), out('45', 'deg'), out('50', 'gon')] });
    check({ id: 'C2CU-01b', title: 'Valeurs de référence PostgreSQL (degrees(atan(0,125)) = 7,125016… ; 100·tan(30°) = 57,73502… ; 33,3 gon → 29,97° → 57,66523…), arrondi à 4 décimales',
      input: [['12.5', 'slope_pct'], ['30', 'deg'], ['33.3', 'gon']],
      expected: [['7.125 deg', '12.5 slope_pct'], ['30 deg', '57.735 slope_pct'], ['29.97 deg', '57.6652 slope_pct']], obtained: [out('12.5', 'slope_pct'), out('30', 'deg'), out('33.3', 'gon')] });
    check({ id: 'C2CU-01c', title: 'Bornes : 0 dans les trois unités ; 89,9° fini (57 295,7213 %) ; 0,1 % = 0,0573°', input: ['0', '89.9', '0.1'],
      expected: [['0 deg', '0 slope_pct'], ['0 deg', '0 slope_pct'], ['0 deg', '0 slope_pct'], ['89.9 deg', '57295.7213 slope_pct'], ['0.0573 deg', '0.1 slope_pct']],
      obtained: [out('0', 'deg'), out('0', 'slope_pct'), out('0', 'gon'), out('89.9', 'deg'), out('0.1', 'slope_pct')] });
  });
  it('C2CU-02 conversion tracée', () => {
    const [d, p] = convertSlope('50', 'gon');
    check({ id: 'C2CU-02', title: 'Nature de conversion conservée (GON_TO_DEG, GON_TO_DEG_TO_PCT) ; identité si l\'unité est déjà la bonne',
      input: ['50 gon', '45 deg', '100 slope_pct'],
      expected: ['GON_TO_DEG', 'GON_TO_DEG_TO_PCT', 'IDENTITY', 'DEG_TO_PCT', 'PCT_TO_DEG', 'IDENTITY'],
      obtained: [d, p, ...convertSlope('45', 'deg'), ...convertSlope('100', 'slope_pct')].map((o) => (o.status === 'COMPUTED' ? o.conversion : o.reason)) });
  });
  it('C2CU-03 données absentes ou invalides : NON_EVALUABLE avec motif, jamais une valeur inventée', () => {
    check({ id: 'C2CU-03a', title: 'Pente absente, unité absente', input: [[null, 'deg'], ['12', null], [' ', 'deg']],
      expected: [['SLOPE_NOT_OBSERVED', 'SLOPE_NOT_OBSERVED'], ['SLOPE_UNIT_MISSING', 'SLOPE_UNIT_MISSING'], ['SLOPE_NOT_OBSERVED', 'SLOPE_NOT_OBSERVED']],
      obtained: [out(null, 'deg'), out('12', null), out(' ', 'deg')] });
    check({ id: 'C2CU-03b', title: 'Unité inconnue de la méthode refusée sans conversion silencieuse (rad existe dans ref.unit mais n\'est pas une unité d\'entrée de la méthode ; « pct » n\'est pas slope_pct)',
      input: [['0.5', 'rad'], ['12', 'pct'], ['12', '%']],
      expected: [['SLOPE_UNIT_NOT_SUPPORTED', 'SLOPE_UNIT_NOT_SUPPORTED'], ['SLOPE_UNIT_NOT_SUPPORTED', 'SLOPE_UNIT_NOT_SUPPORTED'], ['SLOPE_UNIT_NOT_SUPPORTED', 'SLOPE_UNIT_NOT_SUPPORTED']],
      obtained: [out('0.5', 'rad'), out('12', 'pct'), out('12', '%')] });
    check({ id: 'C2CU-03c', title: 'Valeur négative, illisible ou exponentielle : SLOPE_VALUE_INVALID', input: ['-1', 'abc', '1e2'],
      expected: Array(3).fill(['SLOPE_VALUE_INVALID', 'SLOPE_VALUE_INVALID']), obtained: [out('-1', 'deg'), out('abc', 'deg'), out('1e2', 'deg')] });
    check({ id: 'C2CU-03d', title: 'Domaine mathématique : angle ≥ 90° (90°, 100 gon, 95°) : tangente non définie → NON_EVALUABLE, pas de valeur infinie',
      input: [['90', 'deg'], ['100', 'gon'], ['95', 'deg']], expected: Array(3).fill(['SLOPE_ANGLE_OUT_OF_DOMAIN', 'SLOPE_ANGLE_OUT_OF_DOMAIN']),
      obtained: [out('90', 'deg'), out('100', 'gon'), out('95', 'deg')] });
    const ne = convertSlope(null, 'deg')[0];
    check({ id: 'C2CU-03e', title: 'Critère manquant déclaré (slope_value)', input: null, expected: ['slope_value'], obtained: ne.status === 'NON_EVALUABLE' ? ne.missing : null });
  });
  it('C2CU-04 déterminisme', () => {
    const a = JSON.stringify([out('12.5', 'slope_pct'), out('33.3', 'gon')]);
    const runs = Array.from({ length: 50 }, () => JSON.stringify([out('12.5', 'slope_pct'), out('33.3', 'gon')]));
    check({ id: 'C2CU-04', title: '50 exécutions identiques ; écritures décimales équivalentes (« 012.50 », « 12.5 ») donnent le même résultat', input: '12.5 slope_pct',
      expected: [true, true], obtained: [runs.every((r) => r === a), JSON.stringify(out('012.50', 'slope_pct')) === JSON.stringify(out('12.5', 'slope_pct'))] });
  });
});

describe('5D-C2c — empreintes identiques à PostgreSQL', () => {
  it('C2CU-05 texte jsonb', () => {
    const s = { spec: 'x', b: null, aa: 'é"\\\n\t\u0001/€', zz: { k: [1, 'a', true, {}], a: [] }, é: 'deux octets', ab: 'x' };
    check({ id: 'C2CU-05a', title: 'jsonb::text reproduit (ordre longueur puis octets, séparateurs, échappements) — sortie relevée sur PostgreSQL 16',
      input: s, expected: '{"b": null, "aa": "é\\"\\\\\\n\\t\\u0001/€", "ab": "x", "zz": {"a": [], "k": [1, "a", true, {}]}, "é": "deux octets", "spec": "x"}', obtained: pgJsonbText(s) });
    let refused = false;
    try { pgJsonbText({ x: 12.5 }); } catch { refused = true; }
    check({ id: 'C2CU-05b', title: 'Nombre décimal refusé dans une empreinte (porté en chaîne)', input: { x: 12.5 }, expected: true, obtained: refused });
    check({ id: 'C2CU-05c', title: 'SHA-256 du texte jsonb = node:crypto', input: s, expected: createHash('sha256').update(pgJsonbText(s), 'utf8').digest('hex'), obtained: pgJsonbSha256(s) });
  });
  it('C2CU-06 empreinte du calcul (0026)', () => {
    const ctx = calculationContext(SLOPE, {});
    check({ id: 'C2CU-06', title: 'Contexte 0026 (méthode, version, statut, moteur, paramètres vides) ; empreinte = sha256(jsonb {spec, inputs_hash, context})',
      input: ctx, expected: [ENGINE.name, 'c2c.1', '{}', pgJsonbSha256({ spec: 'pedo-calc-fingerprint/1', inputs_hash: 'h', context: ctx })],
      obtained: [ctx['engine_name'], ctx['engine_version'], JSON.stringify(ctx['parameters']), calculationFingerprint('h', ctx)] });
  });
});

describe('5D-C2c — contrôle de la méthode avant exécution', () => {
  it('C2CU-07 méthode réelle acceptée ; toute divergence refusée', () => {
    const bad = (patch: Partial<MethodRow>, adopted = true) => checkSlopeMethod({ ...SLOPE, ...patch }, adopted).map((r) => r.split(' ')[0]);
    check({ id: 'C2CU-07a', title: 'slope_unit_conversion@1 adoptée, exécutable : aucun refus', input: SLOPE, expected: [], obtained: checkSlopeMethod(SLOPE, true) });
    check({ id: 'C2CU-07b', title: 'Refus : non adoptée, METADATA_ONLY, remplacée, abandonnée, absente', input: null,
      expected: [['METHOD_NOT_ADOPTED'], ['METHOD_NOT_EXECUTABLE'], ['METHOD_REPLACED'], ['METHOD_DEPRECATED'], ['METHOD_NOT_FOUND']],
      obtained: [bad({}, false), bad({ contentStatus: 'METADATA_ONLY' }), bad({ lifecycleStatus: 'REPLACED' }), bad({ lifecycleStatus: 'DEPRECATED' }), checkSlopeMethod(null, true).map((r) => r.split(' ')[0])] });
    check({ id: 'C2CU-07c', title: 'Refus : formule, unités ou paramètres différents de ce que le moteur implémente ; autre version',
      input: null, expected: [['METHOD_FORMULA_MISMATCH'], ['METHOD_UNITS_MISMATCH'], ['METHOD_PARAMETERS_UNSUPPORTED'], ['METHOD_MISMATCH']],
      obtained: [bad({ specification: { ...SLOPE.specification, formula: 'pct = deg' } }), bad({ specification: { ...SLOPE.specification, units: { in: ['deg', 'rad'], out: ['deg', 'slope_pct'] } } }),
                 bad({ specification: { ...SLOPE.specification, parameters: { x: { required: true, allowed: ['A'] } } } }), bad({ methodVersion: '2' })] });
    const bruand: MethodRow = { ...SLOPE, methodCode: 'ru_bruand_2004_texture_horizon', contentStatus: 'METADATA_ONLY', produces: ['RU_HORIZON', 'RU_PROFILE'], specification: { unit: 'mm' } };
    const d19: MethodRow = { ...SLOPE, methodCode: 'texture_class_aisne_jamagne_15', contentStatus: 'METADATA_ONLY', produces: ['TEXTURE_CLASS_FROM_GRANULOMETRY'], specification: { sum_tolerance: null } };
    const codes = (m: MethodRow) => checkSlopeMethod(m, true).map((r) => r.split(' ')[0]);
    check({ id: 'C2CU-07d', title: 'Bruand 2004 et D-19 ne peuvent pas être exécutés par ce moteur', input: ['ru_bruand_2004_texture_horizon', 'texture_class_aisne_jamagne_15'],
      expected: [true, true], obtained: [codes(bruand).includes('METHOD_MISMATCH') && codes(bruand).includes('METHOD_NOT_EXECUTABLE'), codes(d19).includes('METHOD_MISMATCH') && codes(d19).includes('METHOD_NOT_EXECUTABLE')] });
    check({ id: 'C2CU-07e', title: 'Le moteur implémente exactement la formule et les unités déclarées par 0023', input: SLOPE_METHOD,
      expected: [SLOPE.specification['formula'], ['slope_pct', 'deg', 'gon'], ['deg', 'slope_pct']], obtained: [SLOPE_METHOD.formula, [...SLOPE_METHOD.unitsIn], [...SLOPE_METHOD.unitsOut]] });
  });
});

describe('5D-C2c — plan d\'exécution', () => {
  const A = 'aaaaaaaa-0000-4000-8000-000000000001';
  const B = 'aaaaaaaa-0000-4000-8000-000000000002';
  it('C2CU-08 deux valeurs par relevé, provenance et empreintes', () => {
    const p = buildSlopePlan(exp([obs(A, '12.5', 'slope_pct'), obs(B, null, null)]));
    const v = p.values.map((x) => `${x.sourceRecordId.slice(-1)}:${x.quantity}:${x.valueStatus}:${x.valueNumeric ?? x.reasonCode}`);
    check({ id: 'C2CU-08a', title: 'Relevé mesuré : SLOPE_DEGREE et SLOPE_PERCENT calculés ; relevé sans pente : deux NON_EVALUABLE motivés ; paramètres d\'exécution vides',
      input: ['12.5 %', 'absente'], expected: [['1:SLOPE_DEGREE:COMPUTED:7.125', '1:SLOPE_PERCENT:COMPUTED:12.5', '2:SLOPE_DEGREE:NON_EVALUABLE:SLOPE_NOT_OBSERVED', '2:SLOPE_PERCENT:NON_EVALUABLE:SLOPE_NOT_OBSERVED'], '{}', []],
      obtained: [v, JSON.stringify(p.runParameters), p.refusals] });
    const x = p.values[0]!;
    check({ id: 'C2CU-08b', title: 'Entrées figées (valeur telle qu\'enregistrée, unité, méthode de mesure, relevé et lignée) ; empreinte attendue = sha256(jsonb::text)',
      input: x.inputsSnapshot, expected: ['12.5', 'slope_pct', 'CLINOMETER', A, pgJsonbSha256(x.inputsSnapshot), calculationFingerprint(x.expectedInputsHash, calculationContext(SLOPE, {}))],
      obtained: [x.inputsSnapshot['slope_value'], x.inputsSnapshot['slope_unit'], x.inputsSnapshot['slope_method'], x.inputsSnapshot['source_record_id'], x.expectedInputsHash, x.expectedFingerprint] });
  });
  it('C2CU-09 idempotence et recalcul', () => {
    const first = buildSlopePlan(exp([obs(A, '12.5', 'slope_pct')]));
    const existing = first.values.map((v, i) => ({ id: `e${i}`, quantity: v.quantity, sourceRecordId: v.sourceRecordId, sourceLineageId: v.sourceLineageId, calculationFingerprint: v.expectedFingerprint }));
    const again = buildSlopePlan(exp([obs(A, '12.5', 'slope_pct')], { existing }));
    const corrected = buildSlopePlan(exp([obs('bbbbbbbb-0000-4000-8000-000000000009', '14', 'slope_pct', { lineageId: A })], { existing }));
    check({ id: 'C2CU-09', title: 'Deuxième passage identique : rien à écrire ; relevé corrigé (même lignée) : nouvelles valeurs qui remplacent les anciennes avec motif',
      input: null, expected: [0, 2, ['e0', 'e1'], true], obtained: [again.values.length, again.unchanged, corrected.values.map((v) => v.supersedesId), corrected.values.every((v) => (v.supersedeReason ?? '').includes('relevé source corrigé'))] });
  });
  it('C2CU-10 refus sans écriture', () => {
    check({ id: 'C2CU-10', title: 'Méthode non adoptée, ou relevé d\'une autre organisation : plan refusé, aucune valeur',
      input: null, expected: [[0, 'METHOD_NOT_ADOPTED'], [0, 'SOURCE_OUT_OF_SCOPE']],
      obtained: [buildSlopePlan(exp([obs(A, '1', 'deg')], { adopted: false })), buildSlopePlan(exp([obs(A, '1', 'deg', { organizationId: '00000000-0000-0000-0000-0000000000b1' })]))]
        .map((p) => [p.values.length, (p.refusals[0] ?? '').split(' ')[0]]) });
  });
});
