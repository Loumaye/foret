import { describe, it, check } from '@foret/testing';
import { BREACH_EFFECTS, evaluateRule, evaluateWithExceptions, type BreachEffect, type InterpretableRule, type ParamDef } from '@foret/rule-corpus';

// Lot T2c : premier usage exécutable de l'effet attention_conseil. La sémantique de déclencheur de revue est dérivée
// de l'effet persistant et hashé (rule-content-v2), sans aucun drapeau hors base. Règles SYNTHÉTIQUES.
const C = (cats: string[]): ParamDef => ({ valueType: 'category', unit: null, min: null, max: null, categories: cats });
const cat = (category: string) => ({ known: true as const, category });
const unk = { known: false as const, reason: 'NON_RENSEIGNE' };
// Uniquement le contenu persistant : code, condition, paramètres, effet.
const trigger: InterpretableRule = {
  code: 'SYN_REVIEW', breachEffect: 'attention_conseil',
  parameters: { p_a: C(['situation A']), p_b: C(['situation B']) },
  condition: { or: [{ in: { var: 'syn_a' }, set: { param: 'p_a' } }, { in: { var: 'syn_b' }, set: { param: 'p_b' } }] },
};
const st = (o: { status: string }) => o.status;

describe('5C T2c — attention_conseil : déclencheur de revue humaine', () => {
  it('PR01 situation présente → REVIEW_REQUIRED + attention_conseil', () => {
    const o = evaluateRule(trigger, { syn_a: cat('situation A'), syn_b: cat('autre') });
    check({ id: 'PR01', title: 'Effet attention_conseil, condition vraie : REVIEW_REQUIRED avec l’effet, jamais SATISFIED / NOT_SATISFIED', input: 'A vraie',
      expected: { status: 'REVIEW_REQUIRED', code: 'SYN_REVIEW', effect: 'attention_conseil' }, obtained: o });
  });
  it('PR02 table de vérité du OU à trois valeurs', () => {
    const v = (x: string | null) => (x === null ? unk : cat(x));
    const grid: [string | null, string | null][] = [['situation A', 'situation B'], ['situation A', 'autre'], ['situation A', null], ['autre', 'situation B'],
      ['autre', 'autre'], ['autre', null], [null, 'situation B'], [null, 'autre'], [null, null]];
    check({ id: 'PR02', title: 'TRUE/FALSE/UNKNOWN × 2 branches : une vraie → revue ; deux fausses → NOT_APPLICABLE ; inconnue sans vraie → NOT_EVALUABLE', input: grid,
      expected: ['REVIEW_REQUIRED', 'REVIEW_REQUIRED', 'REVIEW_REQUIRED', 'REVIEW_REQUIRED', 'NOT_APPLICABLE', 'NOT_EVALUABLE', 'REVIEW_REQUIRED', 'NOT_EVALUABLE', 'NOT_EVALUABLE'],
      obtained: grid.map(([a, b]) => st(evaluateRule(trigger, { syn_a: v(a), syn_b: v(b) }))) });
  });
  it('PR03 inconnue : NOT_EVALUABLE avec les variables inconnues restituées, jamais FALSE', () => {
    const o = evaluateRule(trigger, { syn_b: cat('autre') });
    check({ id: 'PR03', title: 'Variable absente : NOT_EVALUABLE, inconnue restituée', input: 'syn_a absente', expected: { status: 'NOT_EVALUABLE', code: 'SYN_REVIEW', unknown: ['syn_a'] }, obtained: o });
  });
  it('PR04 l’effet attention_conseil SEUL impose la sémantique de revue', () => {
    // Condition de forme SI/ALORS : pour une règle ordinaire, A faux → NOT_APPLICABLE et A vrai, B faux → NOT_SATISFIED.
    // Avec attention_conseil, la condition est lue entièrement : aucun SATISFIED / NOT_SATISFIED n'est possible.
    const r: InterpretableRule = { code: 'SYN_IFTHEN', breachEffect: 'attention_conseil', parameters: { p_a: C(['situation A']), p_b: C(['situation B']) },
      condition: { or: [{ not: { in: { var: 'syn_a' }, set: { param: 'p_a' } } }, { in: { var: 'syn_b' }, set: { param: 'p_b' } }] } };
    const v = (x: string | null) => (x === null ? unk : cat(x));
    const grid: [string | null, string | null][] = [['situation A', 'situation B'], ['situation A', 'autre'], ['autre', 'autre'], [null, null]];
    check({ id: 'PR04', title: 'Contenu persistant seul (code, condition, paramètres, effet) : REVIEW_REQUIRED / NOT_APPLICABLE / NOT_EVALUABLE, jamais SATISFIED ni NOT_SATISFIED',
      input: { keys: Object.keys(r).sort(), grid },
      expected: { keys: ['breachEffect', 'code', 'condition', 'parameters'], statuses: ['REVIEW_REQUIRED', 'NOT_APPLICABLE', 'REVIEW_REQUIRED', 'NOT_EVALUABLE'] },
      obtained: { keys: Object.keys(r).sort(), statuses: grid.map(([a, b]) => st(evaluateRule(r, { syn_a: v(a), syn_b: v(b) }))) } });
  });
  it('PR05 les autres effets gardent exactement leur comportement antérieur', () => {
    const effects: (BreachEffect | null)[] = [...BREACH_EFFECTS.filter((e) => e !== 'attention_conseil'), null];
    const plain = (e: BreachEffect | null): InterpretableRule => ({ code: 'SYN_PLAIN', breachEffect: e, parameters: { p_a: C(['situation A']), p_b: C(['situation B']) },
      condition: { or: [{ not: { in: { var: 'syn_a' }, set: { param: 'p_a' } } }, { in: { var: 'syn_b' }, set: { param: 'p_b' } }] } });
    const run = (e: BreachEffect | null) => [
      evaluateRule(plain(e), { syn_a: cat('situation A'), syn_b: cat('situation B') }),
      evaluateRule(plain(e), { syn_a: cat('situation A'), syn_b: cat('autre') }),
      evaluateRule(plain(e), { syn_a: cat('autre'), syn_b: cat('autre') }),
      evaluateRule(plain(e), { syn_a: cat('situation A') }),
    ];
    const exp = (e: BreachEffect | null) => [
      { status: 'SATISFIED', code: 'SYN_PLAIN' },
      { status: 'NOT_SATISFIED', code: 'SYN_PLAIN', effect: e ?? 'EFFECT_NOT_ESTABLISHED' },
      { status: 'NOT_APPLICABLE', code: 'SYN_PLAIN' },
      { status: 'NOT_EVALUABLE', code: 'SYN_PLAIN', unknown: ['syn_b'] },
    ];
    check({ id: 'PR05', title: `Effets autres qu'attention_conseil (${effects.length}, dont aucun effet) : SI/ALORS, SATISFIED / NOT_SATISFIED + effet / NOT_APPLICABLE / NOT_EVALUABLE, comme avant T2c`,
      input: effects, expected: effects.map(exp), obtained: effects.map(run) });
  });
  it('PR06 les exceptions ne s’appliquent pas à un signal de revue', () => {
    const exc: InterpretableRule = { code: 'SYN_EXC', breachEffect: 'argumentaire_requis', parameters: { p_c: C(['cas']) }, condition: { in: { var: 'syn_c' }, set: { param: 'p_c' } } };
    const o = evaluateWithExceptions(trigger, [exc], { syn_a: cat('situation A'), syn_c: cat('cas') });
    check({ id: 'PR06', title: 'REVIEW_REQUIRED n’est jamais levé ni transformé par une exception', input: 'exception vraie', expected: 'REVIEW_REQUIRED', obtained: o.status });
  });
  it('PR07 aucun « non conforme » produit', () => {
    const outs = [evaluateRule(trigger, { syn_a: cat('situation A') }), evaluateRule(trigger, { syn_a: cat('autre'), syn_b: cat('autre') }), evaluateRule(trigger, {})];
    check({ id: 'PR07', title: 'Ni SATISFIED, ni NOT_SATISFIED, ni « non conforme » pour une règle attention_conseil', input: 'trois cas',
      expected: [false, false], obtained: [outs.some((o) => o.status === 'SATISFIED' || o.status === 'NOT_SATISFIED'), /non.?conform/i.test(JSON.stringify(outs))] });
  });
});
