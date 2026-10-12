/**
 * Empreintes TypeScript des versions du lot pilote 5C (contenu rule-content-v1 / v2 de @foret/rule-corpus).
 * Entrée : t1-hash-input.json (rules_5c.py prepare). Sortie (stdout) : une ligne JSON par version
 * { code, version_id, spec, hash } ; comparée par check_5c.py à l'empreinte calculée par la base.
 */
import { readFileSync } from 'node:fs';
import { ruleVersionHash, type RuleVersionInput } from '../../../packages/rule-corpus/src/index.ts';

const items = JSON.parse(readFileSync(process.argv[2]!, 'utf8')) as { code: string; version_id: string; input: RuleVersionInput }[];
for (const it of items) {
  const h = ruleVersionHash(it.input);
  console.log(JSON.stringify({ code: it.code, version_id: it.version_id, spec: (JSON.parse(h.canonical) as { spec: string }).spec, hash: h.hash }));
}
