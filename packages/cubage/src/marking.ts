/**
 * 5D-D2c lot M1 — fiche de martelage (décision de François du 2026-12-08, § 4 quinquies du registre). Module PUR.
 *
 * - Chaque arbre martelé porte : essence, diamètre à 1,30 m, hauteur si elle est mesurée, et une note de qualité.
 * - L'ÉCHELLE DE QUALITÉ est DÉCLARÉE par chaque gestionnaire (codes, libellés, ordre) : François utilise A, B, BC, C, D, E,
 *   un autre gestionnaire peut en utiliser une autre. L'application ne l'INTERPRÈTE JAMAIS : aucun effet sur le volume, aucun
 *   prix, aucune équivalence entre échelles, aucun tri autre que l'ordre déclaré.
 * - Une note absente de l'échelle déclarée n'est jamais corrigée ni rapprochée : l'arbre est signalé et écarté. Une note vide
 *   est admise et restituée « non notée ».
 * - Les classes de diamètre sont DÉCLARÉES (bornes et convention) : aucune largeur par défaut.
 * - Le volume d'un arbre est celui de la MÉTHODE CHOISIE (moteur de cubage), fourni par l'appelant ; ce n'est jamais un
 *   « volume commercial » (vente ou suivi : non tranché ; R-08 ouverte). Un volume inconnu n'est jamais 0 : total complet
 *   seulement si tous les arbres de la case sont cubés, sinon total PARTIEL avec le nombre d'arbres non cubés.
 */
import { csvFile, csvMeasure, csvText, csvVolume } from './excel-export.ts';
import type { BoundsConvention } from './manager-tariff.ts';
import { checkClasses, type ClassBound } from './tariff-builder.ts';

export const MARKING_SPEC = 'cubage-marking/1';
export const NOT_GRADED = 'non notée';

export interface QualityGrade { readonly code: string; readonly label: string }
/** Échelle déclarée par le gestionnaire, dans SON ordre. */
export interface QualityScale { readonly name: string; readonly grades: readonly QualityGrade[] }

/** Volume d'un arbre tel que le moteur de cubage l'a produit (ou absent si aucun calcul n'a été demandé). */
export type MarkedTreeVolume =
  | { readonly status: 'COMPUTED'; readonly volumeM3: number }
  | { readonly status: 'NON_EVALUABLE'; readonly reason: string };

export interface MarkedTree {
  readonly ref: string;
  readonly species: string | null;
  readonly dCm: number | null;
  readonly hM?: number | null;
  /** Code de l'échelle déclarée ; `null` ou vide : arbre non noté. */
  readonly quality: string | null;
  readonly volume?: MarkedTreeVolume;
  /**
   * Lot M2 : motif fourni par l'appelant quand la note ne peut pas être lue selon l'échelle en vigueur (par exemple note donnée
   * selon une échelle depuis remplacée : jamais convertie) ; l'arbre est alors écarté avec ce motif.
   */
  readonly qualityIssue?: string | null;
}

export interface MarkingRequest {
  readonly trees: readonly MarkedTree[];
  readonly scale: QualityScale;
  readonly dClasses: readonly ClassBound[];
  readonly bounds: BoundsConvention;
  /** Méthode de cubage et définition exacte du volume, recopiées telles quelles dans le lisez-moi ; `null` : aucun cubage. */
  readonly volumeMethodText: string | null;
}

export type CellVolume =
  | { readonly status: 'COMPLETE'; readonly value: number }
  | { readonly status: 'PARTIAL'; readonly value: number; readonly notComputed: number }
  | { readonly status: 'NON_EVALUABLE'; readonly reason: string };

export interface MarkingCell {
  readonly species: string | null; // null : toutes essences
  readonly d: ClassBound | null; // null : toutes classes
  readonly quality: string | null; // code ; NOT_GRADED ; null : toutes qualités
  readonly count: number;
  readonly volume: CellVolume;
}

export interface RetainedTree { readonly tree: MarkedTree; readonly d: ClassBound; readonly quality: string }

export type MarkingResult =
  | {
      readonly ok: true; readonly cells: readonly MarkingCell[]; readonly retained: readonly RetainedTree[];
      readonly excluded: readonly { readonly ref: string; readonly reason: string; readonly tree: MarkedTree }[];
      readonly files: Readonly<Record<string, string>>;
    }
  | { readonly ok: false; readonly issues: readonly string[] };

const valid = (x: number | null | undefined): x is number => typeof x === 'number' && Number.isFinite(x) && x > 0;
const inClass = (v: number, c: ClassBound, b: BoundsConvention) => (b === 'LOWER_INCLUDED_UPPER_EXCLUDED' ? v >= c.min && v < c.max : v > c.min && v <= c.max);
const cmp = (a: string, b: string): number => (a < b ? -1 : a > b ? 1 : 0);

export function checkQualityScale(s: QualityScale): string[] {
  const issues: string[] = [];
  if (s.name.trim() === '') issues.push('QUALITY_SCALE_NAME_MISSING');
  if (s.grades.length === 0) issues.push('QUALITY_SCALE_EMPTY');
  const seen = new Set<string>();
  for (const g of s.grades) {
    if (g.code.trim() === '' || g.code !== g.code.trim()) issues.push(`QUALITY_CODE_INVALID:${g.code}`);
    if (g.code === NOT_GRADED) issues.push(`QUALITY_CODE_RESERVED:${g.code}`);
    if (seen.has(g.code)) issues.push(`QUALITY_CODE_DUPLICATE:${g.code}`);
    seen.add(g.code);
  }
  return issues;
}

function sumVolumes(trees: readonly MarkedTree[]): CellVolume {
  if (trees.length === 0) return { status: 'NON_EVALUABLE', reason: 'NO_TREE' };
  const ok = trees.filter((t) => t.volume?.status === 'COMPUTED');
  if (ok.length === 0) return { status: 'NON_EVALUABLE', reason: trees.every((t) => t.volume === undefined) ? 'VOLUME_NOT_COMPUTED' : 'NO_TREE_COMPUTED' };
  const value = ok.reduce((s, t) => s + (t.volume as { volumeM3: number }).volumeM3, 0);
  return ok.length === trees.length ? { status: 'COMPLETE', value } : { status: 'PARTIAL', value, notComputed: trees.length - ok.length };
}

const label = (c: ClassBound) => `${String(c.min).replace('.', ',')}-${String(c.max).replace('.', ',')}`;
const volCells = (v: CellVolume): string[] =>
  v.status === 'COMPLETE' ? [csvVolume(v.value), 'CALCULÉ', '']
    : v.status === 'PARTIAL' ? [csvVolume(v.value), 'PARTIEL', csvText(`${v.notComputed} arbre(s) non cubé(s) : total des seuls arbres cubés`)]
      : ['', 'NON ÉVALUABLE', csvText(v.reason)];

/** Synthèse de martelage : effectifs et volumes par essence × classe × qualité, dans l'ordre de l'échelle déclarée. */
export function buildMarkingSheet(req: MarkingRequest): MarkingResult {
  const issues = checkQualityScale(req.scale);
  if (req.bounds !== 'LOWER_INCLUDED_UPPER_EXCLUDED' && req.bounds !== 'LOWER_EXCLUDED_UPPER_INCLUDED') issues.push('BOUNDS_CONVENTION_UNDECLARED');
  checkClasses(req.dClasses, 'D', issues);
  if (issues.length > 0) return { ok: false, issues: [...new Set(issues)] };
  const codes = req.scale.grades.map((g) => g.code);
  const dCls = [...req.dClasses].sort((a, b) => a.min - b.min);
  const retained: RetainedTree[] = [];
  const excluded: { ref: string; reason: string; tree: MarkedTree }[] = [];
  const ex = (t: MarkedTree, reason: string) => excluded.push({ ref: t.ref, reason, tree: t });
  const seen = new Set<string>();
  for (const t of req.trees) {
    if (seen.has(t.ref)) { ex(t, 'TREE_DUPLICATE'); continue; }
    seen.add(t.ref);
    if (t.species === null || t.species.trim() === '') { ex(t, 'SPECIES_MISSING'); continue; }
    if (!valid(t.dCm)) { ex(t, 'DIAMETER_MISSING_OR_INVALID'); continue; }
    if (t.hM !== undefined && t.hM !== null && !valid(t.hM)) { ex(t, 'HEIGHT_INVALID'); continue; }
    if (t.qualityIssue !== undefined && t.qualityIssue !== null && t.qualityIssue !== '') { ex(t, t.qualityIssue); continue; }
    const q = t.quality === null || t.quality.trim() === '' ? NOT_GRADED : t.quality.trim();
    if (q !== NOT_GRADED && !codes.includes(q)) { ex(t, `QUALITY_NOT_IN_DECLARED_SCALE:${q}`); continue; }
    const d = dCls.find((c) => inClass(t.dCm!, c, req.bounds));
    if (d === undefined) { ex(t, 'OUTSIDE_DECLARED_CLASSES'); continue; }
    retained.push({ tree: t, d, quality: q });
  }
  const qOrder = [...codes, NOT_GRADED];
  const species = [...new Set(retained.map((r) => r.tree.species!))].sort(cmp);
  const cells: MarkingCell[] = [];
  const pick = (f: (r: RetainedTree) => boolean) => retained.filter(f).map((r) => r.tree);
  for (const s of species) {
    for (const d of dCls) for (const q of qOrder) {
      const ts = pick((r) => r.tree.species === s && r.d === d && r.quality === q);
      if (ts.length > 0) cells.push({ species: s, d, quality: q, count: ts.length, volume: sumVolumes(ts) });
    }
    for (const q of qOrder) {
      const ts = pick((r) => r.tree.species === s && r.quality === q);
      if (ts.length > 0) cells.push({ species: s, d: null, quality: q, count: ts.length, volume: sumVolumes(ts) });
    }
    const ts = pick((r) => r.tree.species === s);
    cells.push({ species: s, d: null, quality: null, count: ts.length, volume: sumVolumes(ts) });
  }
  for (const q of qOrder) {
    const ts = pick((r) => r.quality === q);
    if (ts.length > 0) cells.push({ species: null, d: null, quality: q, count: ts.length, volume: sumVolumes(ts) });
  }
  const all = retained.map((r) => r.tree);
  const total = sumVolumes(all);
  cells.push({ species: null, d: null, quality: null, count: all.length, volume: total });

  const gradeLabel = (q: string | null) => (q === null ? 'toutes' : q === NOT_GRADED ? NOT_GRADED : req.scale.grades.find((g) => g.code === q)!.label);
  const synth = csvFile(
    ['Essence', 'Classe de diamètre (cm)', 'Qualité', 'Libellé de la qualité', 'Arbres', 'Volume (m³) selon la méthode choisie', 'Statut', 'Motif'],
    cells.map((c) => [csvText(c.species ?? 'Toutes essences'), c.d === null ? 'toutes' : csvText(label(c.d)), csvText(c.quality ?? 'toutes'), csvText(gradeLabel(c.quality)), String(c.count), ...volCells(c.volume)]),
  );
  const trees = csvFile(
    ['Arbre', 'Essence', 'Diamètre (cm)', 'Hauteur (m)', 'Qualité', 'Classe de diamètre (cm)', 'Volume (m³) selon la méthode choisie', 'Statut', 'Motif'],
    [
      ...retained.map((r) => {
        const v = r.tree.volume;
        return [csvText(r.tree.ref), csvText(r.tree.species!), csvMeasure(r.tree.dCm), csvMeasure(r.tree.hM ?? null), csvText(r.quality), csvText(label(r.d)),
          ...(v === undefined ? ['', 'NON ÉVALUABLE', 'VOLUME_NOT_COMPUTED'] : v.status === 'COMPUTED' ? [csvVolume(v.volumeM3), 'CALCULÉ', ''] : ['', 'NON ÉVALUABLE', csvText(v.reason)])];
      }),
      ...excluded.map((e) => [csvText(e.ref), csvText(e.tree.species ?? ''), csvMeasure(e.tree.dCm), csvMeasure(e.tree.hM ?? null), csvText(e.tree.quality ?? ''), '', '', 'ÉCARTÉ', csvText(e.reason)]),
    ],
  );
  const readme = [
    'Fiche de martelage — synthèse',
    `Format : ${MARKING_SPEC}`,
    '',
    `Échelle de qualité déclarée par le gestionnaire : ${req.scale.name}`,
    ...req.scale.grades.map((g, i) => `  ${i + 1}. ${g.code} : ${g.label}`),
    `  Arbres sans note : « ${NOT_GRADED} ».`,
    'La qualité est restituée telle que notée : l’application ne l’interprète pas (aucun effet sur le volume, aucun prix).',
    '',
    `Classes de diamètre déclarées (cm) : ${dCls.map(label).join(' ; ')} (${req.bounds === 'LOWER_INCLUDED_UPPER_EXCLUDED' ? 'borne basse incluse, borne haute exclue' : 'borne basse exclue, borne haute incluse'})`,
    `Arbres martelés : ${req.trees.length} ; retenus : ${retained.length} ; écartés : ${excluded.length} (motifs dans martelage-arbres.csv)`,
    '',
    `Volume : ${req.volumeMethodText ?? 'aucune méthode de cubage appliquée : volumes NON ÉVALUABLES'}`,
    'Le volume est celui de la méthode choisie ; ce n’est pas un volume de vente. Un volume inconnu n’est jamais compté comme 0 :',
    'un total « PARTIEL » ne contient que les arbres cubés.',
    '',
  ].join('\r\n');
  return { ok: true, cells, retained, excluded, files: { 'lisez-moi.txt': '﻿' + readme, 'martelage.csv': synth, 'martelage-arbres.csv': trees } };
}
