/**
 * 5D-D2c lot C (décisions D2C-D9 et R-09) — affichage des volumes, séparé de la logique mathématique.
 *
 * Règle : tout volume affiché porte EXACTEMENT trois chiffres après la virgule, zéros finaux conservés
 * (1,847 m³ ; 1 254,320 m³ ; 185,475 m³/ha). La valeur calculée n'est jamais modifiée : on formate la valeur interne,
 * et les totaux sont formés AVANT ce formatage (aucune somme de valeurs déjà arrondies pour l'écran).
 *
 * Convention d'affichage (non scientifique) : arrondi au plus proche, moitié à l'opposé de zéro (HALF_UP), sur la
 * représentation décimale exacte de la valeur ; séparateur décimal « , » ; groupes de milliers séparés par une espace
 * insécable (U+00A0) pour qu'un nombre ne soit jamais coupé en fin de ligne.
 *
 * Lot G1 : le stère (R-10) est affiché avec « st » (`restitution.ts`). Hors périmètre : la précision d'affichage des diamètres,
 * hauteurs et surfaces terrières (non décidée, D2C-D9).
 */
import { decToString, roundToIncrement } from './rounding.ts';

export const VOLUME_DISPLAY_DECIMALS = 3;
export const THOUSANDS_SEPARATOR = ' ';
// Lot G1 (R-10, 2026-12-07) : le stère (volume empilé, référentiel propre) s'affiche lui aussi à trois décimales, avec son
// symbole « st », jamais confondu avec le m³ de bois plein.
const UNIT_LABEL = { m3: 'm³', m3_ha: 'm³/ha', stere: 'st' } as const;
/** Pas d'affichage dérivé du nombre de décimales (10⁻³). */
const DISPLAY_INCREMENT = `0.${'0'.repeat(VOLUME_DISPLAY_DECIMALS - 1)}1`;
export type DisplayVolumeUnit = keyof typeof UNIT_LABEL;

/** Partie numérique : « 1 254,320 ». Refuse une valeur non finie (un résultat inconnu n'est jamais affiché comme un nombre). */
export function formatVolumeNumber(value: number): string {
  if (!Number.isFinite(value)) throw new RangeError('Volume non fini : aucun affichage numérique (résultat non évaluable)');
  const s = decToString(roundToIncrement(value, DISPLAY_INCREMENT, 'HALF_UP'), ',');
  const neg = s.startsWith('-');
  const body = neg ? s.slice(1) : s;
  const [int, frac] = body.split(',') as [string, string];
  const grouped = int.replace(/\B(?=(\d{3})+(?!\d))/g, THOUSANDS_SEPARATOR);
  const out = `${grouped},${frac}`;
  return neg && /[1-9]/.test(out) ? `-${out}` : out;
}

/** Volume avec son unité : « 456,789 m³ », « 185,475 m³/ha », « 12,000 st ». Seules ces unités sont acceptées. */
export function formatVolume(value: number, unit: DisplayVolumeUnit): string {
  if (!(unit in UNIT_LABEL)) throw new RangeError(`Unité d’affichage non prise en charge : ${String(unit)}`);
  return `${formatVolumeNumber(value)}${THOUSANDS_SEPARATOR}${UNIT_LABEL[unit]}`;
}
