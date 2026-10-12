import type { ConditionContext, RuleVersionInput } from '@foret/rule-corpus';

/** Contexte synthétique : aucune variable ni aucun paramètre réel. */
export const CTX: ConditionContext = {
  variables: {
    syn_density: { valueType: 'quantity', canonicalUnit: 'stems_ha' },
    syn_basal: { valueType: 'quantity', canonicalUnit: 'm2_ha' },
    syn_kind: { valueType: 'category' },
    syn_flag: { valueType: 'boolean' },
  },
  parameters: {
    p_density: { valueType: 'quantity', unit: 'stems_ha' },
    p_density_m2: { valueType: 'quantity', unit: 'stems_m2' },
    p_basal: { valueType: 'quantity', unit: 'm2_ha' },
    p_kinds: { valueType: 'category' },
    p_no_unit: { valueType: 'quantity', unit: null },
  },
};

const DOC = { issuer: 'Émetteur fictif (test)', code: 'SYN_DOC', edition: 'éd. fictive 1' };
const CIT = { document: DOC, filePages: [3, 3] as const, printedPages: ['ii', 'ii'] as const, article: null, section: 'S1', locator: 'tableau 1', excerpt: 'Extrait fictif « test »' };

/**
 * Version de règle synthétique, décrite à l'identique dans packages/db/test/step5a_corpus.test.sql (test QH05) :
 * l'empreinte calculée en TypeScript doit être égale à celle calculée par la base.
 */
export const SYN_RULE: RuleVersionInput = {
  family: 'regulatory', code: 'SYN_RULE_1', version: 1, normativeForce: 'obligation', ruleKind: 'threshold',
  statement: 'Énoncé fictif de test', effectiveFrom: '2020-01-01',
  species: { mode: 'listed', codes: ['quercus_robur', 'quercus_petraea'], groups: [] },
  stages: { mode: 'all', terms: [] },
  stations: { mode: 'not_restricted', terms: [] },
  territoryClauses: [['sylvoecoregion:SYN_SER'], ['region:91']],
  condition: { cmp: '>', left: { var: 'syn_density' }, right: { param: 'p_density' } },
  parameters: [{ name: 'p_density', valueType: 'quantity', unit: 'stems_ha', min: null, max: '1234.50', minInclusive: null, maxInclusive: true, categories: null, asWritten: 'valeur fictive', citation: CIT }],
  citations: [{ role: 'statement', citation: CIT }],
};
