/**
 * Rapport de reconstruction foncière, généré à partir de l'export JSON lu en base
 * (tooling/reconstruction/export-reconstruction.sql), donc à partir de ce qui est réellement chargé.
 */
import { readFileSync, writeFileSync } from 'node:fs';
import { join } from 'node:path';

const dir = process.argv[2] ?? join(import.meta.dirname, '../../data/combes/out');
type Row = Record<string, unknown>;
const d = JSON.parse(readFileSync(join(dir, 'export.json'), 'utf8')) as {
  property: Row;
  owner: Row[];
  owner_private_rows: number;
  source: Row;
  cadastral: Row[];
  forest_parcels: Row[];
  units: Row[];
  declared_gap: Row;
  provenance_stats: Row[];
  provenance_examples: Row[];
  findings: { kind: string; code: string; message: string; pages: number[]; status: string; resolution_note: string | null }[];
  checks: { geometry_statuses: string[]; entities_without_provenance: number; insee_filled: number; insee_filled_with_user_statement: number; prefix_filled: number; user_statements: string[] | null; audit_events: number };
};
const fr = (v: unknown): string => (v === null || v === undefined ? '—' : typeof v === 'number' ? String(v).replace('.', ',') : String(v).replace(/^(\d+)\.(\d+)$/, '$1,$2'));
const cell = (v: unknown): string => fr(v).replace(/\|/g, '\\|');
const table = (head: string[], rows: unknown[][]): string => `| ${head.join(' | ')} |\n| ${head.map(() => '---').join(' | ')} |\n${rows.map((r) => `| ${r.map(cell).join(' | ')} |`).join('\n')}\n`;
const byKind = (k: string) => d.findings.filter((f) => f.kind === k);
const STATUS: Record<string, string> = { open: 'ouvert', resolved: 'résolu', accepted: 'accepté' };
const list = (k: string) => byKind(k).map((f) => `- **${f.code}** (p. ${f.pages.join(', ')}) — ${f.message}${f.status === 'open' ? '' : ` — **${STATUS[f.status] ?? f.status}** : ${f.resolution_note ?? ''}`}`).join('\n') || '- Aucun.';
const p = d.property;

const md = `# Reconstruction foncière non spatiale — ${String(p['name'])}

Source : PSG 2026-2045 anonymisé (\`${String(d.source['storage_key']).replace('import/', '')}\`, SHA-256 \`${String(d.source['sha256'])}\`, ${fr(d.source['size_bytes'])} octets, pièce « ${String(d.source['sensitivity'])} »).
Chargé dans la base de développement par le chemin applicatif (rôle \`foret_app\`, contexte établi depuis une identité, RLS et audit actifs). Rapport généré depuis la base.

${d.checks.user_statements ? `**Valeurs absentes du document, déclarées par l'utilisateur** (provenance \`user_statement\`, non vérifiées par le système) :\n\n${d.checks.user_statements.map((x) => `- ${x}`).join('\n')}\n\nConstats clos par décision : ${d.findings.filter((f) => f.status !== 'open').map((f) => `${f.code} (${STATUS[f.status] ?? f.status})`).join(', ') || 'aucun'}. Les autres constats restent ouverts.\n\n` : ''}**Statut : partie non spatiale reconstruite. Aucune géométrie. L'étape 3 reste NON VALIDÉE** (tests spatiaux non exécutés).

## Synthèse

${table(['Élément', 'Résultat'], [
  ['Propriété', `${String(p['name'])}, département ${String(p['department_code'])}, PSG du ${String(p['psg_start'])} au ${String(p['psg_end'])}`],
  ['Surface PSG déclarée', `${fr(p['area_psg_declared_ha'])} ha (boisée : ${fr(p['area_wooded_declared_ha'])} ha)`],
  ['Propriétaire', `${String(d.owner[0]?.['display_name'])} — ${String(d.owner[0]?.['right']) === 'full' ? 'pleine propriété' : String(d.owner[0]?.['right'])} ; données personnelles chargées : ${d.owner_private_rows}`],
  ['Parcelles cadastrales', `${d.cadastral.length} ; INSEE renseigné : ${d.checks.insee_filled} (déclaration utilisateur, absent du PSG) ; préfixe : ${d.checks.prefix_filled} (laissé vide sur décision utilisateur)`],
  ['Parcelles forestières', d.forest_parcels.length],
  ['Liens parcelle forestière ↔ cadastre', d.forest_parcels.reduce((s, f) => s + String(f['cadastral'] ?? '').split(',').filter((x) => x.trim().length > 0).length, 0)],
  ['Unités de gestion (parcelle × type de peuplement)', d.units.length],
  ['Liens UG ↔ cadastre', `${d.units.filter((u) => u['cadastral'] !== null).reduce((s, u) => s + String(u['cadastral']).split(',').length, 0)} (seulement ceux qui découlent sans hypothèse des tableaux)`],
  ['Géométries', `aucune — statut « ${d.checks.geometry_statuses.join(', ')} » sur toutes les entités`],
  ['Provenance', `${d.provenance_stats.reduce((s, r) => s + Number(r['n']), 0)} enregistrements (page, localisation, extrait) ; entités sans provenance : ${d.checks.entities_without_provenance}`],
  ['Constats', `${d.findings.length} (dont ${byKind('ambiguity').length} ambiguïtés, ${byKind('missing').length} manques, ${byKind('refused_hypothesis').length} hypothèses refusées)`],
])}
## 1. Données extraites

### Propriété

${table(['Champ', 'Valeur', 'Source'], [
  ['Nom', p['name'], 'p.1, page de garde'],
  ['Département', p['department_code'], 'p.1'],
  ['Surface PSG', `${fr(p['area_psg_declared_ha'])} ha`, 'p.1 « Surface totale »'],
  ['Surface boisée', `${fr(p['area_wooded_declared_ha'])} ha`, 'p.3 « 25 ha 81 a 79 ca »'],
  ['Période', `${String(p['psg_start'])} → ${String(p['psg_end'])}`, 'p.10 § II.1'],
  ['Surface cadastrale totale', 'non indiquée', '—'],
])}
### Parcelles cadastrales (p.3)

${table(['Commune', 'INSEE', 'Section', 'N°', 'Lieu-dit', 'Cadastrale (m²)', 'Boisée (ha)', 'Nature', 'Parcelle(s) forestière(s)', 'Géométrie'],
  d.cadastral.map((c) => [c['commune_name'], c['insee_code'] ?? 'non renseigné', c['section'], c['number'], c['lieu_dit'], c['area_cadastral_m2'], c['area_wooded_declared_ha'], c['cadastral_nature'], c['forest_parcels'] ?? 'aucune', c['geometry_status']]))}
### Parcelles forestières (p.5) et unités de gestion (p.8)

${table(['Parcelle', 'Surface déclarée (ha)', 'Parcelles cadastrales', 'UG', 'Σ UG (ha)', 'Géométrie'],
  d.forest_parcels.map((f) => [f['code'], f['area_declared_ha'], f['cadastral'], f['mu_count'], f['sum_mu_ha'], f['geometry_status']]))}
${table(['UG', 'Parcelle', 'Type', 'Libellé du type (PSG)', 'Surface (ha)', 'Cadastre lié', 'Géométrie'],
  d.units.map((u) => [u['code'], u['fp'], u['stand_type_code'], u['stand_type_label'], u['area_declared_ha'], u['cadastral'] ?? 'non déterminé (SIG)', u['geometry_status']]))}
Les UG correspondent aux cases non vides du tableau « parcelles × types de peuplement » (p.8) ; leur code est \`<parcelle>-T<type>\`. Les surfaces y sont données à 0,01 ha.

## 2. Données ambiguës

${list('ambiguity')}

## 3. Données manquantes

${list('missing')}

## 4. Différences de surfaces

- **Σ UG déclarées vs surface PSG** : ${fr(d.declared_gap['sum_mu_declared_ha'])} ha − ${fr(d.declared_gap['area_psg_declared_ha'])} ha = ${fr(d.declared_gap['mu_minus_psg_ha'])} ha (surfaces du tableau p.8 arrondies à 0,01 ha).
${list('area_difference')}

## 5. Hypothèses refusées

${list('refused_hypothesis')}

## 6. Informations qui nécessitent un fichier SIG

${list('requires_gis')}

Format attendu : GeoJSON, Shapefile ou GeoPackage avec le système de coordonnées déclaré, une entité par parcelle forestière et, si possible, par peuplement, avec les codes du PSG (1 à 9, 10A, 10B, 10C ; types 1 à 13). L'import passera par \`@foret/geo-import\` puis \`core.import_geojson_polygon\` (PostGIS requis).

## 7. Extrait mais hors périmètre de l'étape 3

${list('out_of_scope')}

## 8. Contrôles effectués sur la base

${table(['Contrôle', 'Résultat'], [
  ['Données personnelles du propriétaire (owner_private)', `${d.owner_private_rows} ligne`],
  ['Statuts de géométrie', d.checks.geometry_statuses.join(', ')],
  ['Parcelles avec INSEE renseigné / dont avec provenance « déclaration utilisateur » de même valeur', `${d.checks.insee_filled} / ${d.checks.insee_filled_with_user_statement}`],
  ['Parcelles avec préfixe renseigné', d.checks.prefix_filled],
  ['Entités chargées sans provenance', d.checks.entities_without_provenance],
  ['Événements d’audit au nom du compte d’import', d.checks.audit_events],
  ['Second chargement du même PSG', 'refusé (propriété de même nom existante)'],
])}
## 9. Traçabilité

Chaque champ chargé a sa ligne dans \`core.data_provenance\` : document source, page, localisation, extrait exact, méthode.

${table(['Entité', 'Méthode', 'Enregistrements', 'Pages'], d.provenance_stats.map((r) => [r['entity_type'], r['method'], r['n'], (r['pages'] as number[]).join(', ')]))}
Méthodes : \`pdf_text_extraction\` = texte extrait du PDF et recoupé visuellement ; \`visual_reading\` = valeur lue sur le tableau p.8 et recoupée avec le texte extrait (les 12 lignes concordent) ; \`user_statement\` = valeur absente du document, fournie et déclarée vérifiée par l'utilisateur (déclaration conservée mot pour mot, auteur et date) ; \`deduction\` = lien UG ↔ cadastre qui découle des tableaux sans hypothèse (parcelle forestière à une seule UG ou à une seule parcelle cadastrale).

Exemples :

${table(['Entité', 'Champ', 'Valeur', 'Page', 'Localisation', 'Extrait'], d.provenance_examples.filter((_, i) => i % 12 === 0).slice(0, 12).map((r) => [r['entity_type'], r['field_name'], r['value_text'], r['page'], r['locator'], r['excerpt']]))}
`;
writeFileSync(join(dir, 'RECONSTRUCTION_COMBES.md'), md);
console.log(`Rapport écrit : ${join(dir, 'RECONSTRUCTION_COMBES.md')} (${md.split('\n').length} lignes)`);
