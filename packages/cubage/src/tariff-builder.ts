/**
 * 5D-D2c lot H2 — aide à construire un barème personnel à partir des arbres mesurés par le gestionnaire. Module pur.
 *
 * Méthode retenue par François le 2026-12-08 (réponse « 2 ok ») : pour chaque classe, la MOYENNE ARITHMÉTIQUE des volumes
 * qu'il a mesurés sur les arbres de la classe ; l'effectif de chaque classe est affiché ; aucun effectif minimum n'est imposé
 * (aucun seuil inventé) ; le résultat est un fichier au format de l'import du lot H, importé ensuite en BROUILLON par
 * `import-manager-tariff.ts`, jamais activé ici.
 * - Les classes sont DÉCLARÉES par le gestionnaire (bornes et convention d'inclusion) : aucune largeur de classe par défaut.
 * - Une classe sans arbre n'a pas de valeur : elle est signalée et le barème n'est pas produit (aucune interpolation,
 *   aucun lissage, aucune extrapolation) ; le gestionnaire peut retirer la classe ou mesurer d'autres arbres.
 * - Un arbre hors de toutes les classes, ou dont une mesure est absente ou invalide, est signalé et écarté du calcul,
 *   jamais corrigé.
 * - Volumes moyens écrits à trois décimales (D2C-D9), arrondi au plus proche, demi vers le haut (convention d'affichage du
 *   moteur) ; les valeurs exactes restent dans le rapport.
 */
import { csvFile, csvMeasure, csvText, csvVolume } from './excel-export.ts';
import type { BoundsConvention } from './manager-tariff.ts';

export interface MeasuredTree {
  readonly ref: string;
  /** Diamètre à 1,30 m (cm). */
  readonly dCm: number | null;
  /** Hauteur (m) : exigée seulement pour un barème à deux entrées. */
  readonly hM?: number | null;
  /** Volume mesuré par le gestionnaire (m³), selon SA définition, déclarée avec le barème à l'import. */
  readonly volumeM3: number | null;
}
export interface ClassBound { readonly min: number; readonly max: number }
export interface TariffBuildRequest {
  readonly trees: readonly MeasuredTree[];
  readonly dClasses: readonly ClassBound[];
  /** Absent : barème à une entrée ; présent : barème à deux entrées (diamètre × hauteur). */
  readonly hClasses?: readonly ClassBound[];
  readonly bounds: BoundsConvention;
}
export interface ClassCell {
  readonly d: ClassBound;
  readonly h: ClassBound | null;
  readonly count: number;
  readonly treeRefs: readonly string[];
  /** Moyenne exacte (non arrondie) ; `null` si la classe est vide. */
  readonly mean: number | null;
  readonly min: number | null;
  readonly max: number | null;
}
export type TariffBuildResult =
  | { readonly ok: true; readonly cells: readonly ClassCell[]; readonly excluded: readonly { readonly ref: string; readonly reason: string }[]; readonly csv: string; readonly reportCsv: string }
  | { readonly ok: false; readonly issues: readonly string[]; readonly cells: readonly ClassCell[]; readonly excluded: readonly { readonly ref: string; readonly reason: string }[]; readonly reportCsv: string };

const inClass = (v: number, c: ClassBound, b: BoundsConvention) => (b === 'LOWER_INCLUDED_UPPER_EXCLUDED' ? v >= c.min && v < c.max : v > c.min && v <= c.max);
const label = (c: ClassBound) => `${c.min}-${c.max}`;
const valid = (x: number | null | undefined): x is number => typeof x === 'number' && Number.isFinite(x) && x > 0;

export function checkClasses(cls: readonly ClassBound[], prefix: string, issues: string[]): void {
  if (cls.length === 0) issues.push(`${prefix}_CLASSES_EMPTY`);
  const s = [...cls].sort((a, b) => a.min - b.min);
  s.forEach((c, i) => {
    if (!(Number.isFinite(c.min) && Number.isFinite(c.max) && c.min >= 0 && c.max > c.min)) issues.push(`CLASS_BOUNDS_INVALID:${prefix}${label(c)}`);
    const n = s[i + 1];
    if (n !== undefined && n.min < c.max) issues.push(`CLASSES_OVERLAP:${prefix}${label(c)}/${label(n)}`);
    if (n !== undefined && n.min > c.max) issues.push(`CLASSES_GAP:${prefix}${c.max}-${n.min}`);
  });
}

/** Moyenne par classe des volumes mesurés ; fichier d'import du lot H si chaque classe a au moins un arbre. */
export function buildTariffFromMeasurements(req: TariffBuildRequest): TariffBuildResult {
  const issues: string[] = [];
  if (req.bounds !== 'LOWER_INCLUDED_UPPER_EXCLUDED' && req.bounds !== 'LOWER_EXCLUDED_UPPER_INCLUDED') issues.push('BOUNDS_CONVENTION_UNDECLARED');
  checkClasses(req.dClasses, 'D', issues);
  const two = req.hClasses !== undefined;
  if (two) checkClasses(req.hClasses!, 'H', issues);
  const dCls = [...req.dClasses].sort((a, b) => a.min - b.min);
  const hCls = two ? [...req.hClasses!].sort((a, b) => a.min - b.min) : [null];
  const buckets = new Map<string, { refs: string[]; vols: number[] }>();
  const key = (d: ClassBound, h: ClassBound | null) => `${label(d)}|${h === null ? '' : label(h)}`;
  for (const d of dCls) for (const h of hCls) buckets.set(key(d, h), { refs: [], vols: [] });
  const excluded: { ref: string; reason: string }[] = [];
  const seen = new Set<string>();
  for (const t of req.trees) {
    if (seen.has(t.ref)) { excluded.push({ ref: t.ref, reason: 'TREE_DUPLICATE' }); continue; }
    seen.add(t.ref);
    if (!valid(t.dCm)) { excluded.push({ ref: t.ref, reason: 'DIAMETER_MISSING_OR_INVALID' }); continue; }
    if (!valid(t.volumeM3)) { excluded.push({ ref: t.ref, reason: 'VOLUME_MISSING_OR_INVALID' }); continue; }
    if (two && !valid(t.hM)) { excluded.push({ ref: t.ref, reason: 'HEIGHT_MISSING_OR_INVALID' }); continue; }
    const d = dCls.find((c) => inClass(t.dCm!, c, req.bounds));
    const h = two ? hCls.find((c) => c !== null && inClass(t.hM!, c, req.bounds)) : null;
    if (d === undefined || h === undefined) { excluded.push({ ref: t.ref, reason: 'OUTSIDE_DECLARED_CLASSES' }); continue; }
    const b = buckets.get(key(d, h ?? null))!;
    b.refs.push(t.ref);
    b.vols.push(t.volumeM3!);
  }
  const cells: ClassCell[] = [];
  for (const d of dCls) for (const h of hCls) {
    const b = buckets.get(key(d, h))!;
    const n = b.vols.length;
    cells.push({ d, h, count: n, treeRefs: [...b.refs].sort(), mean: n === 0 ? null : b.vols.reduce((s, v) => s + v, 0) / n, min: n === 0 ? null : Math.min(...b.vols), max: n === 0 ? null : Math.max(...b.vols) });
  }
  for (const c of cells) if (c.count === 0) issues.push(`CLASS_WITHOUT_TREE:D${label(c.d)}${c.h === null ? '' : `|H${label(c.h)}`}`);
  const reportCsv = csvFile(
    ['Diamètre min (cm)', 'Diamètre max (cm)', ...(two ? ['Hauteur min (m)', 'Hauteur max (m)'] : []), 'Arbres', 'Volume moyen (m³)', 'Volume min (m³)', 'Volume max (m³)', 'Arbres de la classe'],
    [...cells.map((c) => [csvMeasure(c.d.min), csvMeasure(c.d.max), ...(c.h === null ? [] : [csvMeasure(c.h.min), csvMeasure(c.h.max)]), String(c.count),
      c.mean === null ? '' : csvVolume(c.mean), c.min === null ? '' : csvVolume(c.min), c.max === null ? '' : csvVolume(c.max), csvText(c.treeRefs.join(', '))]),
    ...excluded.map((e) => [csvText(`Écarté : ${e.ref}`), csvText(e.reason)])],
  );
  if (issues.length > 0) return { ok: false, issues: [...new Set(issues)], cells, excluded, reportCsv };
  const csv = [two ? 'd_min;d_max;h_min;h_max;volume' : 'd_min;d_max;volume',
    ...cells.map((c) => [csvMeasure(c.d.min), csvMeasure(c.d.max), ...(c.h === null ? [] : [csvMeasure(c.h.min), csvMeasure(c.h.max)]), csvVolume(c.mean!)].join(';'))].join('\r\n') + '\r\n';
  return { ok: true, cells, excluded, csv, reportCsv };
}
