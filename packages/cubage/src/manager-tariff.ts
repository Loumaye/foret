/**
 * 5D-D2c lot H — barèmes personnels du gestionnaire (Q-T4, Q-T6 ; plan § 7). Module pur.
 *
 * Le gestionnaire saisit LUI-MÊME un barème sous forme de table : à une entrée (classes de diamètre) ou à deux entrées
 * (classes de diamètre × classes de hauteur), comme il utilise ses tarifs en pratique (réponse de François du 2026-12-07 :
 * « diamètre seul » et « diamètre + hauteur »). Le module :
 * - lit un fichier CSV tel qu'Excel en français l'enregistre (séparateur « ; », virgule décimale) ;
 * - contrôle la table (bornes, classes sans chevauchement ni trou, grille complète, volumes positifs) ;
 * - construit une version de méthode BROUILLON (DRAFT, famille LOCAL_TARIFF ou VOLUME_TABLE) avec sa provenance : origine du
 *   barème (mesures du gestionnaire, ouvrage protégé acquis, source publique), droits et diffusion, source écrite.
 * Aucune valeur n'est complétée, interpolée ni corrigée : une cellule absente rend le barème invalide ; aucune inclusion de borne
 * n'est supposée (le gestionnaire la déclare). Un barème issu d'un ouvrage protégé reste à usage interne, jamais diffusable ;
 * l'assistant ne transcrit jamais un barème protégé. La vérification par le gestionnaire est visible et ne vaut jamais
 * validation scientifique (Q-T4).
 */
import type { CutDefinition } from '@foret/caliper-inventory';
import type { MethodInput, MethodTest, TableClass, VolumeDefinition, VolumeMethodVersion } from './types.ts';

/** Origine du barème : ses propres mesures, un ouvrage protégé acquis (usage interne seulement), une source publique. */
export type ManagerTariffOrigin = 'OWN_MEASUREMENTS' | 'THIRD_PARTY_PROTECTED' | 'PUBLIC_SOURCE';
/** Convention d'inclusion des bornes de classe, DÉCLARÉE par le gestionnaire (aucune par défaut). */
export type BoundsConvention = 'LOWER_INCLUDED_UPPER_EXCLUDED' | 'LOWER_EXCLUDED_UPPER_INCLUDED';

export interface TariffRow { readonly line: number; readonly dMin: number; readonly dMax: number; readonly hMin: number | null; readonly hMax: number | null; readonly volume: number }
export type ParsedTariff = { readonly ok: true; readonly entries: 1 | 2; readonly rows: readonly TariffRow[] } | { readonly ok: false; readonly issues: readonly string[] };

/** Nombre au format français (« 1 254,32 ») ou international ; rien d'autre (aucune unité, aucun texte). */
function frNumber(s: string): number | null {
  const t = s.trim().replace(/[   ]/g, '').replace(',', '.');
  return /^-?\d+(\.\d+)?$/.test(t) ? Number(t) : null;
}

/**
 * CSV d'Excel en français : séparateur « ; », virgule décimale, première ligne d'en-têtes.
 * - une entrée : colonnes `d_min;d_max;volume` (diamètre en cm, volume dans l'unité déclarée) ;
 * - deux entrées : colonnes `d_min;d_max;h_min;h_max;volume` (hauteur en m).
 */
export function parseTariffCsv(text: string): ParsedTariff {
  const lines = text.replace(/^﻿/, '').split(/\r?\n/).map((l) => l.trim()).filter((l) => l.length > 0);
  if (lines.length < 2) return { ok: false, issues: ['CSV_EMPTY'] };
  const head = lines[0]!.split(';').map((h) => h.trim().toLowerCase());
  const one = ['d_min', 'd_max', 'volume'];
  const two = ['d_min', 'd_max', 'h_min', 'h_max', 'volume'];
  const entries = head.join(';') === one.join(';') ? 1 : head.join(';') === two.join(';') ? 2 : null;
  if (entries === null) return { ok: false, issues: [`CSV_HEADER_INVALID:${lines[0]}`] };
  const issues: string[] = [];
  const rows: TariffRow[] = [];
  lines.slice(1).forEach((l, i) => {
    const cells = l.split(';');
    if (cells.length !== head.length) { issues.push(`CSV_COLUMN_COUNT:${i + 2}`); return; }
    const v = cells.map(frNumber);
    if (v.some((x) => x === null)) { issues.push(`CSV_NUMBER_INVALID:${i + 2}`); return; }
    rows.push(entries === 1
      ? { line: i + 2, dMin: v[0]!, dMax: v[1]!, hMin: null, hMax: null, volume: v[2]! }
      : { line: i + 2, dMin: v[0]!, dMax: v[1]!, hMin: v[2]!, hMax: v[3]!, volume: v[4]! });
  });
  return issues.length > 0 ? { ok: false, issues } : { ok: true, entries, rows };
}

export interface ManagerTariffMeta {
  readonly id: string;
  readonly code: string;
  readonly version: number;
  readonly name: string;
  readonly origin: ManagerTariffOrigin;
  /** Source écrite : ouvrage (titre, édition, numéro de tarif, page), carnet de mesures, publication… */
  readonly sourceDocument: string;
  readonly author: string;
  readonly speciesScope: readonly string[];
  readonly bounds: BoundsConvention;
  /**
   * Barème à deux entrées : la hauteur lue par le gestionnaire, DÉCLARÉE (hauteur totale, ou hauteur de découpe / longueur de grume
   * avec sa définition de découpe) ; aucune par défaut.
   */
  readonly height?: { readonly quantity: 'TOTAL_HEIGHT' } | { readonly quantity: 'CUT_HEIGHT'; readonly cut: CutDefinition };
  readonly volumeDefinition: VolumeDefinition;
  /** Valeurs de contrôle relues par une personne (idéalement autre que la saisie) : au moins trois pour un futur VALIDÉ. */
  readonly checks: readonly MethodTest[];
}

export type ManagerTariffBuild = { readonly ok: true; readonly method: VolumeMethodVersion } | { readonly ok: false; readonly issues: readonly string[] };

const key = (a: number, b: number) => `${a}|${b}`;

function classesOf(pairs: readonly (readonly [number, number])[], bounds: BoundsConvention, prefix: string, issues: string[]): TableClass[] {
  const uniq = [...new Map(pairs.map((p) => [key(p[0], p[1]), p])).values()].sort((a, b) => a[0] - b[0]);
  uniq.forEach(([lo, hi], i) => {
    if (!(Number.isFinite(lo) && Number.isFinite(hi) && lo >= 0 && hi > lo)) issues.push(`CLASS_BOUNDS_INVALID:${prefix}${lo}-${hi}`);
    const next = uniq[i + 1];
    if (next !== undefined && next[0] < hi) issues.push(`CLASSES_OVERLAP:${prefix}${lo}-${hi}/${next[0]}-${next[1]}`);
    if (next !== undefined && next[0] > hi) issues.push(`CLASSES_GAP:${prefix}${hi}-${next[0]}`);
  });
  return uniq.map(([lo, hi]) => ({
    code: `${prefix}${lo}-${hi}`, lower: lo, upper: hi,
    lowerInclusive: bounds === 'LOWER_INCLUDED_UPPER_EXCLUDED', upperInclusive: bounds === 'LOWER_EXCLUDED_UPPER_INCLUDED',
  }));
}

/** Construit la version BROUILLON du barème (aucune valeur ajoutée ; refus motivé si la table est incomplète ou incohérente). */
export function buildManagerTariff(parsed: ParsedTariff, meta: ManagerTariffMeta): ManagerTariffBuild {
  if (!parsed.ok) return { ok: false, issues: parsed.issues };
  const issues: string[] = [];
  if (meta.sourceDocument.trim().length === 0) issues.push('SOURCE_MISSING');
  if (meta.author.trim().length === 0) issues.push('AUTHOR_MISSING');
  if (meta.speciesScope.length === 0) issues.push('SPECIES_SCOPE_EMPTY');
  if (meta.bounds !== 'LOWER_INCLUDED_UPPER_EXCLUDED' && meta.bounds !== 'LOWER_EXCLUDED_UPPER_INCLUDED') issues.push('BOUNDS_CONVENTION_UNDECLARED');
  for (const r of parsed.rows) if (!(r.volume >= 0)) issues.push(`VOLUME_INVALID:${r.line}`);
  if (parsed.entries === 2 && meta.height === undefined) issues.push('HEIGHT_QUANTITY_UNDECLARED');
  const dCls = classesOf(parsed.rows.map((r) => [r.dMin, r.dMax] as const), meta.bounds, 'D', issues);
  const hCls = parsed.entries === 2 ? classesOf(parsed.rows.map((r) => [r.hMin!, r.hMax!] as const), meta.bounds, 'H', issues) : [];
  const cells: Record<string, number> = {};
  for (const r of parsed.rows) {
    const k = parsed.entries === 1 ? `D${r.dMin}-${r.dMax}` : `D${r.dMin}-${r.dMax}|H${r.hMin}-${r.hMax}`;
    if (k in cells) issues.push(`CELL_DUPLICATE:${r.line}`);
    cells[k] = r.volume;
  }
  if (parsed.entries === 2) {
    for (const d of dCls) for (const h of hCls) if (!(`${d.code}|${h.code}` in cells)) issues.push(`CELL_MISSING:${d.code}|${h.code}`);
  }
  if (issues.length > 0) return { ok: false, issues: [...new Set(issues)] };
  const own = meta.origin === 'OWN_MEASUREMENTS';
  const protectedSource = meta.origin === 'THIRD_PARTY_PROTECTED';
  const dom = (cls: readonly TableClass[]) => ({ min: cls[0]!.lower, max: cls[cls.length - 1]!.upper });
  const method: VolumeMethodVersion = {
    id: meta.id, methodCode: meta.code, version: meta.version, name: meta.name, family: own ? 'LOCAL_TARIFF' : 'VOLUME_TABLE',
    authorOrBody: meta.author, sourceDocument: meta.sourceDocument, sourceEdition: null, sourceDate: null, lifecycle: 'DRAFT',
    rights: own
      ? { status: 'OWN_DATA', diffusion: 'NOT_DIFFUSIBLE', note: 'Barème établi par le gestionnaire à partir de ses propres mesures' }
      : protectedSource
        ? { status: 'INTERNAL_USE_GRANTED', diffusion: 'NOT_DIFFUSIBLE', note: 'Ouvrage protégé acquis par le gestionnaire : usage interne seulement, jamais diffusé (Q-T6)' }
        : { status: 'UNKNOWN', diffusion: 'NOT_DIFFUSIBLE', note: 'Source publique : droits à établir avant tout usage' },
    scientific: own
      ? { status: 'PROVIDED_BY_MANAGER', note: 'Barème du gestionnaire : non validé scientifiquement par la plateforme' }
      : { status: 'TRANSCRIBED_UNVERIFIED', note: 'Saisi par le gestionnaire depuis sa source ; transcription à relire' },
    speciesScope: [...meta.speciesScope], territorialScope: { kind: 'NOT_RESTRICTED_BY_SOURCE', justification: 'Barème du gestionnaire : portée territoriale non déclarée par la source' },
    siteConditionLimits: null,
    inputs: parsed.entries === 1 ? [{ name: 'd', quantity: 'DBH', unit: 'cm' }] : [{ name: 'd', quantity: 'DBH', unit: 'cm' }, heightInput(meta.height!)],
    validityDomain: parsed.entries === 1 ? { d: dom(dCls) } : { d: dom(dCls), h: dom(hCls) },
    volumeDefinition: meta.volumeDefinition,
    content: { kind: 'TABLE', axes: parsed.entries === 1 ? [{ input: 'd', classes: dCls }] : [{ input: 'd', classes: dCls }, { input: 'h', classes: hCls }], cells },
    tests: [...meta.checks], scientificRounding: { status: 'NOT_ASSESSED' },
  };
  return { ok: true, method };
}

function heightInput(h: NonNullable<ManagerTariffMeta['height']>): MethodInput {
  return h.quantity === 'CUT_HEIGHT' ? { name: 'h', quantity: 'CUT_HEIGHT', unit: 'm', cut: h.cut } : { name: 'h', quantity: 'TOTAL_HEIGHT', unit: 'm' };
}

/**
 * Ligne de `ref.volume_method_version` (colonnes de 0036, entrées en snake_case comme dans la base) pour une version de méthode
 * d'ORGANISATION : inverse exact de `mapMethod` (campaign-input.ts) pour les tables et formules. Aucune colonne ajoutée.
 */
export function toVolumeMethodRow(m: VolumeMethodVersion, organizationId: string): Record<string, unknown> {
  const c = m.content;
  const d = m.volumeDefinition;
  return {
    id: m.id, organization_id: organizationId, scope: 'organization', code: m.methodCode, version: m.version, name: m.name, family: m.family,
    author_or_body: m.authorOrBody, source_document: m.sourceDocument, source_edition: m.sourceEdition, source_date_as_written: m.sourceDate,
    rights_status: m.rights.status, diffusion_status: m.rights.diffusion, rights_note: m.rights.note, scientific_status: m.scientific.status, scientific_note: m.scientific.note,
    species_scope: m.speciesScope, territorial_scope_kind: m.territorialScope.kind, territory_codes: m.territorialScope.kind === 'TERRITORIES' ? m.territorialScope.codes : null,
    territorial_justification: m.territorialScope.justification, site_condition_limits: m.siteConditionLimits,
    inputs: m.inputs.map((i) => {
      const o: Record<string, unknown> = { name: i.name, quantity: i.quantity, unit: i.unit };
      if (i.parameterCode !== undefined) o['parameter_code'] = i.parameterCode;
      if (i.perUnit !== undefined) o['per_unit'] = i.perUnit;
      if (i.referenceHeightM !== undefined) o['reference_height_m'] = i.referenceHeightM;
      if (i.cut !== undefined) o['cut'] = i.cut.kind === 'TOP_DIAMETER' ? { kind: 'TOP_DIAMETER', value_cm: i.cut.valueCm } : { kind: 'DESCRIBED', description: i.cut.description };
      if (i.acceptedProvenance !== undefined) o['accepted_provenance'] = i.acceptedProvenance;
      return o;
    }),
    validity_domain: m.validityDomain, volume_kind: d.kind, volume_source_label: d.sourceLabel, bark_convention: d.bark,
    top_cut_kind: d.topCut.kind, top_cut_value_cm: d.topCut.kind === 'DIAMETER' ? d.topCut.valueCm : null, top_cut_description: d.topCut.kind === 'OTHER' ? d.topCut.description : null,
    output_unit: d.unit, content_kind: c.kind,
    formula: c.kind === 'FORMULA' ? c.expression : null, table_content: c.kind === 'TABLE' ? { axes: c.axes, cells: c.cells } : null,
    content_not_loaded_reason: c.kind === 'NOT_LOADED' ? c.reason : null, tests: m.tests,
  };
}
