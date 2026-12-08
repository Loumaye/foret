/**
 * 5D-D2c lot M3 — martelage pratique (décisions de François du 2026-12-08). Module PUR.
 *
 * 1. MODÈLES D'ÉCHELLE facultatifs : point de départ que le gestionnaire recopie dans SON fichier d'échelle et modifie librement
 *    (ajouter BC, E…, renommer, réordonner). Seuls les CODES de classe (A à D) et la RÉFÉRENCE de la norme sont donnés ; les
 *    critères de chaque classe sont dans la norme (texte payant) et ne sont jamais recopiés. Ces normes classent des bois ronds
 *    ABATTUS : sur pied, la note reste l'estimation du gestionnaire. Un modèle n'est jamais appliqué sans déclaration explicite.
 * 2. ÉCHELLE DÉCLARÉE depuis un fichier CSV d'Excel (`code;libelle`, dans l'ordre du gestionnaire) : mêmes refus que la base
 *    (migration 0043) ; rien n'est complété ni corrigé.
 * 3. FEUILLE DE NOTATION (CSV pour Excel) : un arbre par ligne avec son identifiant, sa note en vigueur et sa remarque ; le
 *    gestionnaire la remplit dans Excel puis la réimporte.
 * 4. PLAN D'IMPORT des notes : tout ou rien. Une seule erreur (arbre inconnu ou en double, code absent de l'échelle EN VIGUEUR à la
 *    casse près, remarque sans note, en-tête ou nombre de colonnes faux) : fichier refusé, rien n'est écrit. Une case de note vide
 *    ne change rien (aucune note n'est jamais effacée) ; une note identique à la note en vigueur n'est pas réécrite ; une note
 *    différente REMPLACE la note en vigueur (nouvelle décision, l'ancienne est conservée).
 */
import { csvFile, csvMeasure, csvText } from './excel-export.ts';
import { checkQualityScale, NOT_GRADED, type QualityGrade, type QualityScale } from './marking.ts';

export const GRADING_SPEC = 'cubage-grading/1';

export interface QualityScaleTemplate {
  readonly id: string;
  readonly name: string;
  readonly reference: string;
  readonly scope: string;
  readonly grades: readonly QualityGrade[];
  readonly caveat: string;
}

const CAVEAT = 'Modèle facultatif : seuls les codes de classe et la référence de la norme sont donnés ; les critères de chaque classe sont '
  + 'dans la norme (non reproduits). La norme classe des bois ronds ABATTUS : sur pied, la note reste l’estimation du gestionnaire. '
  + 'Le modèle se modifie librement (ajout de BC, E…) avant d’être déclaré.';

export const QUALITY_SCALE_TEMPLATES: readonly QualityScaleTemplate[] = [
  {
    id: 'NF_EN_1316_1', name: 'Feuillus (chêne, hêtre) — classes A à D selon NF EN 1316-1', reference: 'NF EN 1316-1 (bois ronds feuillus, chêne et hêtre)',
    scope: 'chêne et hêtre', caveat: CAVEAT,
    grades: ['A', 'B', 'C', 'D'].map((c) => ({ code: c, label: `Classe ${c} (NF EN 1316-1)` })),
  },
  {
    id: 'NF_EN_1927', name: 'Résineux — classes A à D selon NF EN 1927-1, -2, -3', reference: 'NF EN 1927-1, -2, -3 (bois ronds résineux)',
    scope: 'épicéas et sapins ; pins ; mélèzes et Douglas', caveat: CAVEAT,
    grades: ['A', 'B', 'C', 'D'].map((c) => ({ code: c, label: `Classe ${c} (NF EN 1927)` })),
  },
];

export function findScaleTemplate(id: string): QualityScaleTemplate | null {
  return QUALITY_SCALE_TEMPLATES.find((t) => t.id === id) ?? null;
}

/** Fichier d'échelle (Excel en français) à partir d'un modèle : `code;libelle`, à modifier puis à déclarer. */
export function templateScaleCsv(t: QualityScaleTemplate): string {
  return csvFile(['code', 'libelle'], t.grades.map((g) => [csvText(g.code), csvText(g.label)]));
}

/** Lecture d'un CSV « ; » (BOM, CRLF, champs entre guillemets d'Excel) ; lignes entièrement vides ignorées ; numéro de ligne conservé. */
export function parseSemicolonCsv(text: string): { readonly line: number; readonly cells: readonly string[] }[] {
  const s = text.replace(/^﻿/, '');
  const rows: { line: number; cells: string[] }[] = [];
  let cells: string[] = [];
  let cur = '';
  let quoted = false;
  let line = 1;
  let start = 1;
  for (let i = 0; i < s.length; i++) {
    const ch = s[i]!;
    if (quoted) {
      if (ch === '"' && s[i + 1] === '"') { cur += '"'; i++; } else if (ch === '"') quoted = false; else { if (ch === '\n') line++; cur += ch; }
      continue;
    }
    if (ch === '"' && cur === '') quoted = true;
    else if (ch === ';') { cells.push(cur); cur = ''; }
    else if (ch === '\r' && s[i + 1] === '\n') continue;
    else if (ch === '\n' || ch === '\r') {
      cells.push(cur);
      if (cells.some((c) => c.trim() !== '')) rows.push({ line: start, cells });
      cells = []; cur = ''; line++; start = line;
    } else cur += ch;
  }
  cells.push(cur);
  if (cells.some((c) => c.trim() !== '')) rows.push({ line: start, cells });
  return rows;
}

/** Inverse exact de la protection des débuts de formule de `csvText` (apostrophe devant = + - @) ; rien d'autre n'est retouché. */
export function unprotectCell(s: string): string {
  return /^'[=+\-@\t\r]/.test(s) ? s.slice(1) : s;
}

const norm = (h: string) => h.trim().toLowerCase().normalize('NFD').replace(/[̀-ͯ]/g, '').replace(/\s+/g, ' ');

export type ParsedScale = { readonly ok: true; readonly scale: QualityScale } | { readonly ok: false; readonly issues: readonly string[] };

/** Échelle déclarée depuis le fichier du gestionnaire : mêmes refus que la base (0043), dans l'ordre du fichier. */
export function parseQualityScaleCsv(text: string, name: string): ParsedScale {
  const rows = parseSemicolonCsv(text);
  const issues: string[] = [];
  const head = rows[0];
  if (head === undefined || head.cells.map(norm).join(';') !== 'code;libelle') return { ok: false, issues: [`CSV_HEADER_INVALID:${head?.cells.join(';') ?? ''}`] };
  const grades: QualityGrade[] = [];
  for (const r of rows.slice(1)) {
    if (r.cells.length !== 2) { issues.push(`CSV_COLUMN_COUNT:${r.line}`); continue; }
    const code = unprotectCell(r.cells[0]!);
    const lab = unprotectCell(r.cells[1]!);
    if (lab.trim() === '') issues.push(`QUALITY_LABEL_MISSING:${r.line}`);
    if (code.trim().toLowerCase() === NOT_GRADED) issues.push(`QUALITY_CODE_RESERVED:${r.line}`);
    grades.push({ code, label: lab.trim() });
  }
  issues.push(...checkQualityScale({ name, grades }));
  return issues.length > 0 ? { ok: false, issues: [...new Set(issues)] } : { ok: true, scale: { name: name.trim(), grades } };
}

export interface GradedTree {
  readonly id: string;
  readonly sheet: string | null; // numéro de fiche de la placette tel qu'écrit
  readonly ref: string | null; // numéro de l'arbre tel qu'écrit
  readonly species: string | null;
  readonly dCm: number | null;
  /** Note en vigueur de l'arbre (toute échelle) ; `null` : jamais noté. */
  readonly current: { readonly gradeId: string; readonly scaleId: string; readonly code: string; readonly note: string | null } | null;
}

export const GRADING_SHEET_HEADER = ['identifiant', 'placette', 'arbre', 'essence', 'diametre_cm', 'note', 'remarque'] as const;

/**
 * Feuille de notation : un arbre par ligne, dans l'ordre placette puis arbre ; la note n'est préremplie que si elle a été donnée
 * selon l'échelle EN VIGUEUR (une note d'une échelle remplacée n'est jamais recopiée : case vide, à renoter).
 */
export function gradingSheetCsv(trees: readonly GradedTree[], currentScaleId: string): string {
  const key = (t: GradedTree) => `${t.sheet ?? ''}\u0000${(t.ref ?? '').padStart(12, '0')}\u0000${t.id}`;
  const rows = [...trees].sort((a, b) => (key(a) < key(b) ? -1 : key(a) > key(b) ? 1 : 0)).map((t) => {
    const cur = t.current !== null && t.current.scaleId === currentScaleId ? t.current : null;
    return [csvText(t.id), csvText(t.sheet ?? ''), csvText(t.ref ?? ''), csvText(t.species ?? ''), csvMeasure(t.dCm), csvText(cur?.code ?? ''), csvText(cur?.note ?? '')];
  });
  return csvFile(GRADING_SHEET_HEADER, rows);
}

export interface GradeWrite { readonly treeId: string; readonly code: string; readonly note: string | null; readonly supersedesId: string | null }

export type GradeImportPlan =
  | { readonly ok: true; readonly writes: readonly GradeWrite[]; readonly unchanged: number; readonly empty: number; readonly replaced: number }
  | { readonly ok: false; readonly issues: readonly string[] };

/** Plan d'import (tout ou rien) d'une feuille de notation remplie dans Excel, contre l'échelle EN VIGUEUR. */
export function planGradeImport(text: string, scale: { readonly id: string; readonly grades: readonly QualityGrade[] }, trees: readonly GradedTree[]): GradeImportPlan {
  const rows = parseSemicolonCsv(text);
  const head = rows[0];
  if (head === undefined || head.cells.map(norm).join(';') !== GRADING_SHEET_HEADER.join(';')) return { ok: false, issues: [`CSV_HEADER_INVALID:${head?.cells.join(';') ?? ''}`] };
  const byId = new Map(trees.map((t) => [t.id, t]));
  const codes = new Set(scale.grades.map((g) => g.code));
  const issues: string[] = [];
  const seen = new Set<string>();
  const writes: GradeWrite[] = [];
  let unchanged = 0;
  let empty = 0;
  for (const r of rows.slice(1)) {
    if (r.cells.length !== GRADING_SHEET_HEADER.length) { issues.push(`CSV_COLUMN_COUNT:${r.line}`); continue; }
    const id = r.cells[0]!.trim();
    const code = unprotectCell(r.cells[5]!).trim();
    const noteText = unprotectCell(r.cells[6]!).trim();
    const t = byId.get(id);
    if (t === undefined) { issues.push(`TREE_UNKNOWN:${r.line}`); continue; }
    if (seen.has(id)) { issues.push(`TREE_DUPLICATE:${r.line}`); continue; }
    seen.add(id);
    if (code === '') {
      if (noteText !== '') issues.push(`REMARK_WITHOUT_GRADE:${r.line}`); else empty++;
      continue;
    }
    if (!codes.has(code)) {
      const near = [...codes].find((c) => c.toLowerCase() === code.toLowerCase());
      issues.push(near === undefined ? `GRADE_NOT_IN_SCALE:${r.line}:${code}` : `GRADE_CASE_MISMATCH:${r.line}:${code}`);
      continue;
    }
    const note = noteText === '' ? null : noteText;
    const cur = t.current;
    if (cur !== null && cur.scaleId === scale.id && cur.code === code && (cur.note ?? null) === note) { unchanged++; continue; }
    writes.push({ treeId: id, code, note, supersedesId: cur?.gradeId ?? null });
  }
  if (issues.length > 0) return { ok: false, issues };
  return { ok: true, writes, unchanged, empty, replaced: writes.filter((w) => w.supersedesId !== null).length };
}
