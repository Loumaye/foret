import { describe, it, check } from '@foret/testing';
import { BREACH_EFFECTS, evaluateRule, evaluateWithExceptions, InterpretError, ruleVersionHash, type InterpretableRule, type ParamDef } from '@foret/rule-corpus';
import { SYN_RULE } from './fixtures.ts';

// Vecteurs FIXES (même valeurs attendues par la base, packages/db/test/step5c_effect_exception.test.sql QE04–QE06).
const V1: string = 'cde07f97e97bda989bc77ecc9cc57614fbd2eb3f95fad8b143979710d1088120';
const V2_AVIS: string = '8b6a7929b41cca0f01588ffd061bb6bb038d18d854c9b5d49537c194088c3a6d';
const V2_EXTERNE: string = '1dc2d02d55e872770f4b53d47f23c341b68246a8e273aa205312809823ebf457';
const V2_EXCLUSION: string = 'b99d7b5d5eba6809783d818e0d32088e249b70591e32afec5ac81dced5329ef7';

describe('5C M1 — empreinte versionnée (rule-content-v1 / v2)', () => {
  it('PE01 ancien contenu : empreinte historique inchangée', () => {
    check({ id: 'PE01', title: 'Sans effet (absent ou null) : spec rule-content-v1 et empreinte 5A strictement inchangée', input: SYN_RULE.code,
      expected: [V1, V1, 'rule-content-v1'], obtained: [ruleVersionHash(SYN_RULE).hash, ruleVersionHash({ ...SYN_RULE, breachEffect: null }).hash,
        JSON.parse(ruleVersionHash(SYN_RULE).canonical).spec] });
  });
  it('PE02 nouveau contenu avec effet : déterministe, spec v2', () => {
    const a = ruleVersionHash({ ...SYN_RULE, breachEffect: 'avis_defavorable_instructeur' });
    check({ id: 'PE02', title: 'Effet renseigné : spec rule-content-v2, champ breach_effect, empreinte figée et identique à deux calculs', input: 'avis_defavorable_instructeur',
      expected: [V2_AVIS, V2_AVIS, 'rule-content-v2', 'avis_defavorable_instructeur'],
      obtained: [a.hash, ruleVersionHash({ ...SYN_RULE, breachEffect: 'avis_defavorable_instructeur' }).hash, JSON.parse(a.canonical).spec, JSON.parse(a.canonical).breach_effect] });
  });
  it('PE03 changement d\'effet → empreinte modifiée', () => {
    check({ id: 'PE03', title: 'avis_defavorable_instructeur → avis_externe_requis : empreinte différente (vecteur figé)', input: 'effet modifié',
      expected: [V2_EXTERNE, true, true], obtained: [ruleVersionHash({ ...SYN_RULE, breachEffect: 'avis_externe_requis' }).hash, V2_EXTERNE !== V2_AVIS, V2_AVIS !== V1] });
  });
  it('PE06 nouvel effet exclusion_document_gestion : vecteur v2 propre', () => {
    const h = ruleVersionHash({ ...SYN_RULE, breachEffect: 'exclusion_document_gestion' });
    check({ id: 'PE06', title: 'exclusion_document_gestion : spec v2, empreinte figée, distincte des autres effets et de v1', input: 'exclusion_document_gestion',
      expected: [V2_EXCLUSION, 'rule-content-v2', true], obtained: [h.hash, JSON.parse(h.canonical).spec, ![V1, V2_AVIS, V2_EXTERNE].includes(h.hash)] });
  });
  it('PE04 effet inventé refusé', () => {
    let msg = 'aucune erreur';
    try { ruleVersionHash({ ...SYN_RULE, breachEffect: 'refus_definitif' as never }); } catch (e) { msg = (e as Error).message; }
    check({ id: 'PE04', title: 'Code d\'effet hors vocabulaire contrôlé : refus', input: 'refus_definitif', expected: true, obtained: msg.includes('inconnu') });
  });
  it('PE05 vocabulaire contrôlé', () => {
    check({ id: 'PE05', title: 'Vocabulaire contrôlé : 9 effets génériques (dont exclusion_document_gestion), sans valeur régionale', input: 'BREACH_EFFECTS',
      expected: ['argumentaire_requis', 'attention_conseil', 'autorisation_requise', 'avis_defavorable_instructeur', 'avis_externe_requis', 'exclusion_document_gestion', 'non_conformite', 'refus_agrement_possible', 'renvoi'],
      obtained: [...BREACH_EFFECTS].sort() });
  });
});

// Règles SYNTHÉTIQUES (aucune valeur réelle) pour la sémantique d'interprétation.
const Q = (unit: string, max: number | null, min: number | null = null): ParamDef => ({ valueType: 'quantity', unit, min, max, categories: null });
const C = (cats: string[]): ParamDef => ({ valueType: 'category', unit: null, min: null, max: null, categories: cats });
const ifThen = (a: unknown, b: unknown) => ({ or: [{ not: a }, b] });
const base = (effect: InterpretableRule['breachEffect']): InterpretableRule => ({
  code: 'SYN_BASE', breachEffect: effect, parameters: { p_seuil: Q('slope_pct', null, 30), p_max: Q('ha', 2) },
  condition: ifThen({ cmp: '>', left: { var: 'syn_pente' }, right: { param: 'p_seuil' } }, { cmp: '<=', left: { var: 'syn_surface' }, right: { param: 'p_max' } }),
});
const exc: InterpretableRule = { code: 'SYN_EXC', breachEffect: 'argumentaire_requis', parameters: { p_cas: C(['cas fictif']) },
  condition: { in: { var: 'syn_cas' }, set: { param: 'p_cas' } } };
const known = (value: number, unit: string) => ({ known: true as const, value, unit });
const cat = (category: string) => ({ known: true as const, category });
const unk = { known: false as const, reason: 'NON_RENSEIGNE' };

describe('5C M1 — restitution de l\'effet sourcé', () => {
  it('PE10 NOT_SATISFIED + avis défavorable : effet restitué, jamais « non conforme »', () => {
    const o = evaluateRule(base('avis_defavorable_instructeur'), { syn_pente: known(35, 'slope_pct'), syn_surface: known(3, 'ha') });
    check({ id: 'PE10', title: 'Dépassement : NOT_SATISFIED avec effet avis_defavorable_instructeur ; aucune mention de non-conformité', input: o,
      expected: [{ status: 'NOT_SATISFIED', code: 'SYN_BASE', effect: 'avis_defavorable_instructeur' }, false],
      obtained: [o, /non.?conform/i.test(JSON.stringify(o))] });
  });
  it('PE11 avis externe et autorisation restitués', () => {
    const i = { syn_pente: known(35, 'slope_pct'), syn_surface: known(3, 'ha') };
    check({ id: 'PE11', title: 'avis_externe_requis et autorisation_requise restitués tels quels', input: i,
      expected: ['avis_externe_requis', 'autorisation_requise'],
      obtained: [evaluateRule(base('avis_externe_requis'), i), evaluateRule(base('autorisation_requise'), i)].map((o) => (o.status === 'NOT_SATISFIED' ? o.effect : o.status)) });
  });
  it('PE15 exclusion du document restituée telle quelle', () => {
    const o = evaluateRule(base('exclusion_document_gestion'), { syn_pente: known(35, 'slope_pct'), syn_surface: known(3, 'ha') });
    check({ id: 'PE15', title: 'Effet exclusion_document_gestion restitué (ni non_conformite ni « non conforme »)', input: o,
      expected: ['exclusion_document_gestion', false], obtained: [o.status === 'NOT_SATISFIED' ? o.effect : o.status, /non.?conform/i.test(JSON.stringify(o))] });
  });
  it('PE12 effet absent : jamais non_conformite par défaut', () => {
    const o = evaluateRule(base(null), { syn_pente: known(35, 'slope_pct'), syn_surface: known(3, 'ha') });
    check({ id: 'PE12', title: 'Sans effet établi : EFFECT_NOT_ESTABLISHED, aucune valeur implicite non_conformite', input: o,
      expected: 'EFFECT_NOT_ESTABLISHED', obtained: o.status === 'NOT_SATISFIED' ? o.effect : o.status });
  });
  it('PE13 inconnu ≠ faux', () => {
    const r = base('avis_defavorable_instructeur');
    const o = [evaluateRule(r, { syn_surface: known(3, 'ha') }), evaluateRule(r, { syn_pente: unk, syn_surface: known(1, 'ha') }),
      evaluateRule(r, { syn_pente: known(35, 'slope_pct'), syn_surface: unk }), evaluateRule(r, { syn_pente: known(20, 'slope_pct') })];
    check({ id: 'PE13', title: 'Pente inconnue ou absente → NOT_EVALUABLE (même si la surface respecterait le seuil) ; surface inconnue → NOT_EVALUABLE ; pente hors classe → NOT_APPLICABLE', input: 'cas',
      expected: ['NOT_EVALUABLE', 'NOT_EVALUABLE', 'NOT_EVALUABLE', 'NOT_APPLICABLE'], obtained: o.map((x) => x.status) });
  });
  it('PE14 bornes telles qu\'écrites', () => {
    const r = base('avis_defavorable_instructeur');
    const at = (p: number, s: number) => evaluateRule(r, { syn_pente: known(p, 'slope_pct'), syn_surface: known(s, 'ha') }).status;
    check({ id: 'PE14', title: '« > seuil » strict (seuil exactement : non applicable) ; « ≤ max » inclusif ; conversion d\'unité (are → ha)', input: 'bornes',
      expected: ['NOT_APPLICABLE', 'SATISFIED', 'NOT_SATISFIED', 'SATISFIED'],
      obtained: [at(30, 9), at(31, 2), at(31, 2.01), evaluateRule(r, { syn_pente: known(31, 'slope_pct'), syn_surface: known(200, 'are') }).status] });
  });
});

describe('5C M4 — exceptions (exception_of)', () => {
  const viol = { syn_pente: known(40, 'slope_pct'), syn_surface: known(5, 'ha') };
  it('PE20 exception fausse → règle normale', () => {
    const o = evaluateWithExceptions(base('avis_defavorable_instructeur'), [exc], { ...viol, syn_cas: cat('autre cas') });
    check({ id: 'PE20', title: 'Exception fausse : la règle s\'applique normalement (NOT_SATISFIED, effet de la règle)', input: o,
      expected: { status: 'NOT_SATISFIED', code: 'SYN_BASE', effect: 'avis_defavorable_instructeur' }, obtained: o });
  });
  it('PE21 exception vraie → effet de l\'exception', () => {
    const o = evaluateWithExceptions(base('avis_defavorable_instructeur'), [exc], { ...viol, syn_cas: cat('cas fictif') });
    check({ id: 'PE21', title: 'Exception vraie : EXCEPTION_APPLIES avec l\'effet de l\'exception (argumentaire_requis) et l\'effet de base conservé', input: o,
      expected: { status: 'EXCEPTION_APPLIES', code: 'SYN_BASE', exception: 'SYN_EXC', effect: 'argumentaire_requis', baseEffect: 'avis_defavorable_instructeur' }, obtained: o });
  });
  it('PE22 exception inconnue → NOT_EVALUABLE, jamais levée', () => {
    const o = [evaluateWithExceptions(base('avis_defavorable_instructeur'), [exc], viol), evaluateWithExceptions(base('avis_defavorable_instructeur'), [exc], { ...viol, syn_cas: unk })];
    check({ id: 'PE22', title: 'Exception absente ou inconnue : NOT_EVALUABLE (EXCEPTION_UNKNOWN), ni SATISFIED ni levée de la règle', input: 'cas',
      expected: [['NOT_EVALUABLE', 'EXCEPTION_UNKNOWN'], ['NOT_EVALUABLE', 'EXCEPTION_UNKNOWN']],
      obtained: o.map((x) => [x.status, 'reason' in x ? x.reason : null]) });
  });
  it('PE23 règle satisfaite : exception sans objet', () => {
    const o = evaluateWithExceptions(base('avis_defavorable_instructeur'), [exc], { syn_pente: known(40, 'slope_pct'), syn_surface: known(1, 'ha') });
    check({ id: 'PE23', title: 'Règle satisfaite : résultat SATISFIED, l\'exception (même inconnue) ne change rien', input: o, expected: 'SATISFIED', obtained: o.status });
  });
  it('PE24 exception sans effet établi', () => {
    const o = evaluateWithExceptions(base('avis_defavorable_instructeur'), [{ ...exc, breachEffect: null }], { ...viol, syn_cas: cat('cas fictif') });
    check({ id: 'PE24', title: 'Exception vraie sans effet établi : EFFECT_NOT_ESTABLISHED (aucun effet inventé)', input: o,
      expected: 'EFFECT_NOT_ESTABLISHED', obtained: o.status === 'EXCEPTION_APPLIES' ? o.effect : o.status });
  });
  it('PE25 paramètre-plage comme opérande refusé', () => {
    let msg = 'aucune erreur';
    try { evaluateRule({ ...base(null), parameters: { p_seuil: Q('slope_pct', 30, 10), p_max: Q('ha', 2) } }, viol); } catch (e) { msg = e instanceof InterpretError ? e.message : 'autre'; }
    check({ id: 'PE25', title: 'Paramètre à deux bornes utilisé comme valeur unique : refus explicite (aucun choix implicite de borne)', input: 'p_seuil [10,30]', expected: true, obtained: msg.includes('une seule borne') });
  });
});
