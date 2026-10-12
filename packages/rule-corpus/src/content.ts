/**
 * Contenu canonique d'une version de règle et son empreinte.
 *   rule-content-v1 : version sans effet de dépassement (breach_effect absent ou null) — inchangé depuis 5A ;
 *   rule-content-v2 : v1 + `breach_effect` (migration 0019), utilisé SEULEMENT si l'effet est renseigné.
 * Une version sans effet garde exactement son contenu et son empreinte v1. Même construction que la
 * fonction SQL corpus.rule_version_content : clés naturelles uniquement (aucun UUID, portée, auteur, date
 * d'enregistrement, note, ni `effective_to`). L'empreinte est celle du contenu TRANSCRIT : une évaluation doit
 * conserver en plus l'intervalle effectif utilisé.
 */
import { canonicalJson, decimalOrNull, sha256Hex } from '@foret/canonical';

export interface DocumentKey { readonly issuer: string; readonly code: string; readonly edition: string }
export interface CitationKey {
  readonly document: DocumentKey;
  readonly filePages: readonly [number, number] | null;
  readonly printedPages: readonly [string, string] | null;
  readonly article: string | null; readonly section: string | null; readonly locator: string | null;
  readonly excerpt: string | null;
}
export interface RuleParameterInput {
  readonly name: string; readonly valueType: string; readonly unit: string | null;
  readonly min: string | number | null; readonly max: string | number | null;
  readonly minInclusive: boolean | null; readonly maxInclusive: boolean | null;
  readonly categories: readonly string[] | null; readonly asWritten: string; readonly citation: CitationKey;
}
export interface RuleVersionInput {
  readonly family: string; readonly code: string; readonly version: number;
  readonly normativeForce: string; readonly ruleKind: string; readonly statement: string;
  readonly effectiveFrom: string;
  readonly species: { readonly mode: string; readonly codes: readonly string[]; readonly groups: readonly string[] };
  readonly stages: { readonly mode: string; readonly terms: readonly string[] };
  readonly stations: { readonly mode: string; readonly terms: readonly string[] };
  /** Clauses territoriales : ET entre clauses, OU dans une clause ; territoires en « type:code ». */
  readonly territoryClauses: readonly (readonly string[])[];
  readonly condition: unknown;
  readonly parameters: readonly RuleParameterInput[];
  readonly citations: readonly { readonly role: string; readonly citation: CitationKey }[];
  /** Effet sourcé d'un dépassement (M1) ; absent ou null = non établi (jamais lu comme non-conformité). */
  readonly breachEffect?: BreachEffect | null;
}

/**
 * Vocabulaire contrôlé initial des effets (identique à la contrainte rule_version_breach_effect de la migration 0019).
 * Extensible seulement par migration ; aucun effet propre à une région.
 */
export const BREACH_EFFECTS = ['avis_defavorable_instructeur', 'refus_agrement_possible', 'attention_conseil', 'argumentaire_requis',
  'avis_externe_requis', 'autorisation_requise', 'non_conformite', 'exclusion_document_gestion', 'renvoi'] as const;
export type BreachEffect = (typeof BREACH_EFFECTS)[number];
export function isBreachEffect(x: unknown): x is BreachEffect {
  return typeof x === 'string' && (BREACH_EFFECTS as readonly string[]).includes(x);
}

const cmp = (a: string, b: string) => (a < b ? -1 : a > b ? 1 : 0);
const sorted = (xs: readonly string[]) => [...xs].sort(cmp);
export function citationJson(c: CitationKey) {
  return {
    document: { code: c.document.code, edition: c.document.edition, issuer: c.document.issuer },
    file_pages: c.filePages === null ? null : [c.filePages[0], c.filePages[1]],
    printed_pages: c.printedPages === null ? null : [c.printedPages[0], c.printedPages[1]],
    article: c.article, section: c.section, locator: c.locator, excerpt: c.excerpt,
  };
}

export function ruleVersionContent(r: RuleVersionInput): Record<string, unknown> {
  const clauses = r.territoryClauses.map((c) => sorted([...new Set(c)]));
  clauses.sort((a, b) => cmp(canonicalJson(a), canonicalJson(b)));
  const params = r.parameters.map((p) => ({
    name: p.name, value_type: p.valueType, unit: p.unit, min: decimalOrNull(p.min), max: decimalOrNull(p.max),
    min_inclusive: p.minInclusive, max_inclusive: p.maxInclusive, categories: p.categories === null ? null : sorted(p.categories),
    as_written: p.asWritten, citation: citationJson(p.citation),
  })).sort((a, b) => cmp(a.name, b.name));
  const cits = r.citations.map((c) => ({ role: c.role, citation: citationJson(c.citation) })).sort((a, b) => cmp(canonicalJson(a), canonicalJson(b)));
  const effect = r.breachEffect ?? null;
  if (effect !== null && !isBreachEffect(effect)) throw new Error(`Effet de dépassement inconnu : ${String(effect)}`);
  const v1 = {
    spec: 'rule-content-v1', family: r.family, code: r.code, version: r.version,
    normative_force: r.normativeForce, rule_kind: r.ruleKind, statement: r.statement, effective_from: r.effectiveFrom,
    species: { mode: r.species.mode, codes: sorted(r.species.codes), groups: sorted(r.species.groups) },
    stages: { mode: r.stages.mode, terms: sorted(r.stages.terms) },
    stations: { mode: r.stations.mode, terms: sorted(r.stations.terms) },
    territories: clauses, condition: r.condition, parameters: params, citations: cits,
  };
  return effect === null ? v1 : { ...v1, spec: 'rule-content-v2', breach_effect: effect };
}

export function ruleVersionHash(r: RuleVersionInput): { canonical: string; hash: string } {
  const canonical = canonicalJson(ruleVersionContent(r));
  return { canonical, hash: sha256Hex(canonical) };
}
