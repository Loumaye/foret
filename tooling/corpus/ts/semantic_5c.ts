/**
 * Cas sémantiques SYNTHÉTIQUES du lot pilote 5C, interprétés par le noyau @foret/rule-corpus (interpret.ts).
 * Entrées : un ou plusieurs manifestes (lots T1, T2a… ; schéma corpus-rules-v1) et un ou plusieurs fichiers de cas
 * (schéma corpus-rules-cases-v1), reconnus par leur schéma, dans n'importe quel ordre. Les règles de tous les manifestes
 * sont réunies (une règle d'un lot peut être l'exception d'une règle d'un lot antérieur). Sortie : une ligne JSON par cas
 * { check, status, detail } puis un résumé. « forbidden » : valeurs qui ne doivent pas apparaître ; « unknown » :
 * variables qui doivent figurer parmi les inconnues restituées (preuve qu'aucune valeur n'a été déduite d'une autre).
 * Seules les relations exception_of sont exécutables ; les relations documentaires (refines) sont ignorées ici.
 * Lot T2c : la règle transmise au noyau ne contient que le contenu persistant (code, condition, paramètres, effet) ; la
 * sémantique de déclencheur de revue découle de l'effet attention_conseil. « alsoExpect » vérifie qu'une même entrée
 * produit le résultat attendu sur d'autres règles (ex. patrimoine seul → R0121 ET R0131).
 * Une règle attention_conseil ne produit jamais SATISFIED ni NOT_SATISFIED (contrôle transversal, aussi sur alsoExpect). Contrôle transversal : aucun résultat ne contient « non conforme »,
 * et aucun effet non_conformite n'est produit sans être celui transcrit.
 */
import { readFileSync } from 'node:fs';
import { evaluateWithExceptions, type InterpretableRule, type Inputs, type ParamDef } from '../../../packages/rule-corpus/src/index.ts';

interface MRule { id: string; condition: unknown; breach_effect: InterpretableRule['breachEffect']; exception_of?: string[];
  parameters: { name: string; value_type: 'quantity' | 'category'; unit: string | null; min: number | null; max: number | null; category_values: string[] | null }[] }
type Case = { id: string; rule: string; inputs: Inputs; expected: string[]; forbidden?: string[]; unknown?: string[];
  alsoExpect?: { rule: string; expected: string[] }[] };
const docs = process.argv.slice(2).map((f) => JSON.parse(readFileSync(f, 'utf8')) as { schema: string; rules?: MRule[]; cases?: Case[] });
const manifest = { rules: docs.filter((d) => d.schema === 'corpus-rules-v1').flatMap((d) => d.rules ?? []) };
const cases = { cases: docs.filter((d) => d.schema === 'corpus-rules-cases-v1').flatMap((d) => d.cases ?? []) };
if (manifest.rules.length === 0 || cases.cases.length === 0) { console.error('usage : semantic_5c.ts <manifeste>… <cas>…'); process.exit(2); }
if (new Set(cases.cases.map((c) => c.id)).size !== cases.cases.length) { console.error('identifiants de cas en double'); process.exit(2); }
const toRule = (r: MRule): InterpretableRule => ({
  code: r.id, condition: r.condition, breachEffect: r.breach_effect,
  parameters: Object.fromEntries(r.parameters.map((p) => [p.name, { valueType: p.value_type, unit: p.unit, min: p.min, max: p.max, categories: p.category_values } satisfies ParamDef])),
});
const reviewOk = (r: MRule, o: Record<string, unknown>) => r.breach_effect !== 'attention_conseil' || !['SATISFIED', 'NOT_SATISFIED'].includes(String(o['status']));
const byId = new Map(manifest.rules.map((r) => [r.id, r]));
let pass = 0, fail = 0;
for (const c of cases.cases) {
  const base = byId.get(c.rule)!;
  const exceptions = manifest.rules.filter((r) => (r.exception_of ?? []).includes(c.rule)).map(toRule);
  let o: Record<string, unknown>;
  try { o = evaluateWithExceptions(toRule(base), exceptions, c.inputs) as unknown as Record<string, unknown>; } catch (e) { o = { status: 'ERROR', message: (e as Error).message }; }
  const got = [o['status'], o['effect'], o['exception'], o['reason']].filter((x) => x !== undefined) as string[];
  const also = (c.alsoExpect ?? []).map((x) => {
    const r = byId.get(x.rule)!;
    const ex = manifest.rules.filter((e) => (e.exception_of ?? []).includes(x.rule)).map(toRule);
    const oo = evaluateWithExceptions(toRule(r), ex, c.inputs) as unknown as Record<string, unknown>;
    const g = [oo['status'], oo['effect']].filter((y) => y !== undefined) as string[];
    return { rule: x.rule.split('.').pop(), ok: x.expected.every((y) => g.includes(y)) && g[0] === x.expected[0] && reviewOk(r, oo), got: oo };
  });
  const ok = c.expected.every((x) => got.includes(x)) && got[0] === c.expected[0] && !/non.?conforme/i.test(JSON.stringify(o)) && reviewOk(base, o) && also.every((x) => x.ok)
    && !(c.forbidden ?? []).some((x) => got.includes(x))
    && (c.unknown ?? []).every((v) => ((o['unknown'] as string[] | undefined) ?? []).includes(v))
    && !(o['effect'] === 'non_conformite' && base.breach_effect !== 'non_conformite');
  ok ? pass++ : fail++;
  console.log(JSON.stringify({ check: c.id, status: ok ? 'PASS' : 'FAIL', detail: `${c.rule.split('.').pop()} : attendu ${c.expected.join('/')} ; obtenu ${JSON.stringify(o)}`
    + (also.length ? ` ; aussi ${JSON.stringify(also)}` : '') }));
}
console.log(JSON.stringify({ summary: { PASS: pass, FAIL: fail } }));
process.exit(fail === 0 ? 0 : 1);
