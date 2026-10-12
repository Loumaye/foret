import { describe, it, check } from '@foret/testing';
import { bind, notEvaluable, numericNodes, parameterInUnit, ruleVersionHash, validateCondition } from '@foret/rule-corpus';
import { CTX, SYN_RULE } from './fixtures.ts';

const codes = (c: unknown) => validateCondition(c, CTX).map((i) => i.code);
const V = (v: string) => ({ var: v });
const P = (p: string) => ({ param: p });

describe('5A — grammaire des conditions (aucune valeur)', () => {
  it('PC01 condition valide', () => {
    const c = { and: [{ is_known: V('syn_density') }, { cmp: '>', left: V('syn_density'), right: P('p_density') }] };
    check({ id: 'PC01', title: 'and(is_known, cmp var > param) de même grandeur : aucune erreur', input: c, expected: [], obtained: codes(c) });
  });
  it('PC02 nœud numérique refusé partout', () => {
    const cases = [{ cmp: '>', left: V('syn_density'), right: { literal: 300 } }, { and: [{ is_known: V('syn_flag') }, { cmp: '>', left: V('syn_density'), right: 5 }] }, { not: { is_known: V('syn_flag'), extra: [1] } }];
    check({ id: 'PC02', title: 'Tout nœud JSON numérique refusé, à toute profondeur (literal, valeur nue, tableau)', input: cases, expected: [['NUMERIC_LITERAL'], ['NUMERIC_LITERAL'], ['NUMERIC_LITERAL']], obtained: cases.map(codes) });
    check({ id: 'PC02b', title: 'Chemins des nœuds numériques', input: cases[1], expected: ['$.and[1].right'], obtained: numericNodes(cases[1]) });
  });
  it('PC03 variable et paramètre inconnus', () => {
    check({ id: 'PC03', title: 'Variable ou paramètre non déclaré : refus', input: 'x / y', expected: [['UNKNOWN_VARIABLE'], ['UNKNOWN_PARAMETER']],
      obtained: [codes({ cmp: '>', left: V('x'), right: P('p_density') }), codes({ cmp: '>', left: V('syn_density'), right: P('y') })] });
  });
  it('PC04 grandeurs incompatibles', () => {
    check({ id: 'PC04', title: 'Densité de tiges comparée à une surface terrière : UNIT_MISMATCH', input: 'syn_density > p_basal', expected: ['UNIT_MISMATCH'], obtained: codes({ cmp: '>', left: V('syn_density'), right: P('p_basal') }) });
  });
  it('PC05 même grandeur, autre unité : permis, conversion par @foret/units', () => {
    const c = { cmp: '<=', left: V('syn_density'), right: P('p_density_m2') };
    check({ id: 'PC05', title: 'tiges/m² vs tiges/ha : même grandeur, accepté ; conversion 0,1 tiges/m² = 1 000 tiges/ha par @foret/units', input: c,
      expected: [[], { ok: true, value: 1000 }], obtained: [codes(c), parameterInUnit(0.1, 'stems_m2', 'stems_ha')], compare: { kind: 'close', relTol: 1e-12 } });
    check({ id: 'PC05b', title: 'Conversion entre grandeurs différentes refusée', input: 'stems_ha → m2_ha', expected: { ok: false, code: 'INCOMPATIBLE_DIMENSIONS' }, obtained: parameterInUnit(1, 'stems_ha', 'm2_ha') });
  });
  it('PC06 paramètre de grandeur sans unité', () => {
    check({ id: 'PC06', title: 'Paramètre de grandeur sans unité : refus', input: 'p_no_unit', expected: true, obtained: codes({ cmp: '>', left: V('syn_density'), right: P('p_no_unit') }).includes('PARAMETER_UNIT') });
  });
  it('PC07 opérateurs, arités, clés', () => {
    const cases = [{ and: [{ is_known: V('syn_flag') }] }, { xor: [] }, { cmp: '>>', left: V('syn_density'), right: P('p_density') }, { cmp: '>', left: V('syn_density') }, { is_known: P('p_density') }, { in: V('syn_kind'), set: P('p_kinds') }];
    check({ id: 'PC07', title: 'and à un terme, opérateur inconnu, comparateur inconnu, clé manquante, is_known sur paramètre ; in catégoriel valide', input: cases,
      expected: [['BAD_ARITY'], ['UNKNOWN_OPERATOR'], ['UNKNOWN_COMPARATOR'], ['MALFORMED_NODE'], ['MALFORMED_NODE'], []], obtained: cases.map(codes) });
  });
  it('PC08 types', () => {
    const cases = [{ cmp: '>', left: V('syn_kind'), right: P('p_kinds') }, { in: V('syn_density'), set: P('p_kinds') }, { cmp: '=', left: V('syn_flag'), right: P('p_density') }];
    check({ id: 'PC08', title: 'Ordre sur une catégorie, in sur une grandeur, booléen vs grandeur : refus', input: cases, expected: [true, true, true], obtained: cases.map((c) => codes(c).includes('TYPE_MISMATCH')) });
  });
  it('PC09 arithmétique : unité vérifiable ou refus', () => {
    const ok = { cmp: '>', left: { fn: 'add', args: [V('syn_density'), P('p_density')] }, right: P('p_density') };
    const ko = { cmp: '>', left: { fn: 'mul', args: [V('syn_density'), P('p_density')] }, right: P('p_density') };
    check({ id: 'PC09', title: 'add de même grandeur : accepté ; mul (grandeur non déductible) : UNIT_UNVERIFIABLE', input: [ok, ko], expected: [[], ['UNIT_UNVERIFIABLE']], obtained: [codes(ok), codes(ko)] });
  });
  it('PC10 conditions imbriquées', () => {
    const c = { or: [{ not: { is_known: V('syn_density') } }, { and: [{ between: V('syn_density'), low: P('p_density'), high: P('p_density_m2') }, { in: V('syn_kind'), set: P('p_kinds') }] }] };
    check({ id: 'PC10', title: 'or / not / and / between / in imbriqués : aucune erreur', input: c, expected: [], obtained: codes(c) });
  });
});

describe('5A — empreinte d’une version de règle', () => {
  const base = ruleVersionHash(SYN_RULE).hash;
  it('PC11 empreinte figée, égale au calcul SQL', () => {
    check({ id: 'PC11', title: 'Empreinte de la version synthétique figée (même valeur attendue par QH05 en base)', input: SYN_RULE.code,
      expected: 'cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120', obtained: base });
  });
  it('PC12 invariance', () => {
    const v = [
      ruleVersionHash({ ...SYN_RULE, territoryClauses: [['region:91'], ['sylvoecoregion:SYN_SER']] }).hash,
      ruleVersionHash({ ...SYN_RULE, species: { ...SYN_RULE.species, codes: ['quercus_petraea', 'quercus_robur'] } }).hash,
      ruleVersionHash({ ...SYN_RULE, parameters: SYN_RULE.parameters.map((p) => ({ ...p, max: '1234.5000' })) }).hash,
    ];
    check({ id: 'PC12', title: 'Ordre des clauses, des essences, écriture décimale : même empreinte (aucun UUID, portée ni auteur dans le contenu)', input: 'variantes', expected: [base, base, base], obtained: v });
  });
  it('PC13 sensibilité', () => {
    const v = {
      seuil: ruleVersionHash({ ...SYN_RULE, parameters: SYN_RULE.parameters.map((p) => ({ ...p, max: '1234.6' })) }).hash,
      effective_from: ruleVersionHash({ ...SYN_RULE, effectiveFrom: '2021-01-01' }).hash,
      clause: ruleVersionHash({ ...SYN_RULE, territoryClauses: [['region:91', 'sylvoecoregion:SYN_SER']] }).hash,
      page: ruleVersionHash({ ...SYN_RULE, citations: [{ role: 'statement', citation: { ...SYN_RULE.citations[0]!.citation, filePages: [4, 4] } }] }).hash,
      force: ruleVersionHash({ ...SYN_RULE, normativeForce: 'prohibition' }).hash,
    };
    check({ id: 'PC13', title: 'Seuil, effective_from, sémantique ET/OU des clauses, page citée, force normative : empreinte modifiée', input: Object.keys(v),
      expected: 5, obtained: new Set(Object.values(v).filter((h) => h !== base)).size });
  });
  it('PC14 NOT_COMPUTABLE → NOT_EVALUABLE', () => {
    const b = bind({ status: 'NOT_COMPUTABLE', reason: 'DBH_CLASS_CONVENTION_NOT_VALIDATED' });
    check({ id: 'PC14', title: 'Variable NOT_COMPUTABLE : NOT_EVALUABLE avec le motif d’origine ; variable absente : MISSING', input: 'g_ha',
      expected: [{ status: 'NOT_EVALUABLE', reason: 'DBH_CLASS_CONVENTION_NOT_VALIDATED', origin: 'NOT_COMPUTABLE', variable: 'syn_basal' }, { known: false, origin: 'MISSING', reason: 'VARIABLE_NOT_PROVIDED' }],
      obtained: [b.known ? null : notEvaluable('syn_basal', b), bind(undefined)] });
  });
});
