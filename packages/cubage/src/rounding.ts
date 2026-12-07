/**
 * 5D-D2c lot C (décision R-09) — arrondis scientifiques d'une version de méthode et arrondi d'affichage des volumes.
 *
 * Deux mécanismes distincts :
 *  - l'ARRONDI SCIENTIFIQUE n'existe que s'il est prescrit par la source de la méthode, déclaré dans sa version
 *    (`scientificRounding`), et il est appliqué à l'étape déclarée (entrée ou résultat) ; sans règle documentée, aucun
 *    arrondi intermédiaire n'est appliqué (comportement par défaut) ;
 *  - l'ARRONDI D'AFFICHAGE (`display.ts`) ne touche jamais les valeurs calculées : 3 décimales pour tout volume affiché.
 *
 * Arithmétique décimale exacte sur la représentation décimale la plus courte de chaque nombre (celle que JavaScript
 * affiche) : 1,0005 arrondi au millième par excès de moitié donne 1,001 (et non 1,000 comme `toFixed`).
 */
import type { RoundingMode, RoundingRule, ScientificRounding, VolumeMethodVersion } from './types.ts';

export const ROUNDING_MODES: readonly RoundingMode[] = ['HALF_UP', 'HALF_EVEN', 'DOWN', 'UP'];
const DECIMAL = /^(?:0|[1-9][0-9]*)(?:\.[0-9]+)?$/;

interface Dec { readonly digits: bigint; readonly scale: number }

/** Valeur décimale exacte (signe compris) de la représentation la plus courte d'un nombre fini. */
function toDec(v: number): Dec {
  if (!Number.isFinite(v)) throw new RangeError(`nombre non fini : ${String(v)}`);
  const s = String(v);
  const m = /^(-?)(\d+)(?:\.(\d+))?(?:e([+-]?\d+))?$/.exec(s);
  if (m === null) throw new RangeError(`représentation décimale inattendue : ${s}`);
  const sign = m[1] === '-' ? -1n : 1n;
  const frac = m[3] ?? '';
  let digits = BigInt((m[2] ?? '0') + frac);
  let scale = frac.length - Number(m[4] ?? '0');
  if (scale < 0) {
    digits *= 10n ** BigInt(-scale);
    scale = 0;
  }
  return { digits: sign * digits, scale };
}

function parseIncrement(inc: string): Dec {
  if (!DECIMAL.test(inc)) throw new RangeError(`pas d'arrondi invalide : ${inc}`);
  const [i, f = ''] = inc.split('.');
  const d = BigInt((i ?? '0') + f);
  if (d <= 0n) throw new RangeError(`pas d'arrondi nul : ${inc}`);
  return { digits: d, scale: f.length };
}

function roundQuotient(num: bigint, den: bigint, mode: RoundingMode): bigint {
  // num / den avec den > 0 ; arrondi selon le mode (DOWN / UP : vers zéro / à l'opposé de zéro).
  const neg = num < 0n;
  const a = neg ? -num : num;
  const q = a / den;
  const r = a % den;
  let out = q;
  if (r !== 0n) {
    if (mode === 'UP') out = q + 1n;
    else if (mode === 'HALF_UP') out = 2n * r >= den ? q + 1n : q;
    else if (mode === 'HALF_EVEN') out = 2n * r > den || (2n * r === den && q % 2n === 1n) ? q + 1n : q;
  }
  return neg ? -out : out;
}

/** Arrondit `v` au multiple de `increment` (décimal écrit, ex. un millième, une unité, un demi) selon `mode` : résultat décimal exact. */
export function roundToIncrement(v: number, increment: string, mode: RoundingMode): { readonly digits: bigint; readonly scale: number } {
  const x = toDec(v);
  const inc = parseIncrement(increment);
  // x = X / 10^sx ; inc = I / 10^si ; q = x / inc = X·10^si / (I·10^sx)
  const num = x.digits * 10n ** BigInt(inc.scale);
  const den = inc.digits * 10n ** BigInt(x.scale);
  const q = roundQuotient(num, den, mode);
  return { digits: q * inc.digits, scale: inc.scale };
}

export function decToNumber(d: { readonly digits: bigint; readonly scale: number }): number {
  return Number(decToString(d, '.'));
}

/** Écriture décimale avec exactement `scale` chiffres après le séparateur (zéros finaux conservés). */
export function decToString(d: { readonly digits: bigint; readonly scale: number }, sep: string): string {
  const neg = d.digits < 0n;
  const s = (neg ? -d.digits : d.digits).toString().padStart(d.scale + 1, '0');
  const int = s.slice(0, s.length - d.scale);
  const frac = s.slice(s.length - d.scale);
  return `${neg ? '-' : ''}${int}${d.scale > 0 ? sep + frac : ''}`;
}

export function roundNumber(v: number, rule: Pick<RoundingRule, 'increment' | 'mode'>): number {
  return decToNumber(roundToIncrement(v, rule.increment, rule.mode));
}

export interface RoundingIssue { readonly code: string; readonly message: string; readonly path: string }

/** Contrôle structurel de la déclaration d'arrondi d'une version de méthode (aucun jugement scientifique). */
export function validateScientificRounding(m: Pick<VolumeMethodVersion, 'inputs' | 'volumeDefinition'>, r: ScientificRounding): RoundingIssue[] {
  const out: RoundingIssue[] = [];
  const p = 'scientificRounding';
  if (r.status === 'NONE_PRESCRIBED' && r.sourceLocator.trim().length === 0) out.push({ code: 'ROUNDING_SOURCE_MISSING', message: 'Absence d’arrondi : localisation dans la source obligatoire', path: `${p}.sourceLocator` });
  if (r.status === 'PRESCRIBED_UNDOCUMENTED' && r.note.trim().length === 0) out.push({ code: 'ROUNDING_NOTE_MISSING', message: 'Arrondi prescrit mais non documenté : note obligatoire', path: `${p}.note` });
  if (r.status !== 'PRESCRIBED') return out;
  if (r.sourceLocator.trim().length === 0) out.push({ code: 'ROUNDING_SOURCE_MISSING', message: 'Règles d’arrondi sans localisation dans la source', path: `${p}.sourceLocator` });
  if (r.rules.length === 0) out.push({ code: 'ROUNDING_RULES_EMPTY', message: 'Arrondi prescrit sans règle', path: `${p}.rules` });
  const seen = new Set<string>();
  r.rules.forEach((rule, k) => {
    const rp = `${p}.rules[${k}]`;
    const key = `${rule.stage}:${rule.target}`;
    if (seen.has(key)) out.push({ code: 'ROUNDING_RULE_DUPLICATE', message: `Deux règles pour ${key}`, path: rp });
    seen.add(key);
    if (!ROUNDING_MODES.includes(rule.mode)) out.push({ code: 'ROUNDING_MODE_INVALID', message: `Mode d’arrondi inconnu : ${String(rule.mode)}`, path: `${rp}.mode` });
    if (!DECIMAL.test(rule.increment) || !/[1-9]/.test(rule.increment)) out.push({ code: 'ROUNDING_INCREMENT_INVALID', message: `Pas d’arrondi invalide : ${rule.increment}`, path: `${rp}.increment` });
    if (rule.sourceLocator.trim().length === 0) out.push({ code: 'ROUNDING_SOURCE_MISSING', message: 'Règle sans localisation dans la source', path: `${rp}.sourceLocator` });
    if (rule.stage === 'INPUT') {
      const inp = m.inputs.find((i) => i.name === rule.target);
      if (inp === undefined) out.push({ code: 'ROUNDING_TARGET_UNKNOWN', message: `Entrée inconnue : ${rule.target}`, path: `${rp}.target` });
      else if (inp.unit !== rule.unit) out.push({ code: 'ROUNDING_UNIT_MISMATCH', message: `Unité ${String(rule.unit)} différente de celle de l’entrée (${String(inp.unit)})`, path: `${rp}.unit` });
    } else if (rule.stage === 'RESULT') {
      if (rule.target !== 'RESULT') out.push({ code: 'ROUNDING_TARGET_UNKNOWN', message: 'Arrondi du résultat : cible « RESULT » attendue', path: `${rp}.target` });
      if (rule.unit !== m.volumeDefinition.unit) out.push({ code: 'ROUNDING_UNIT_MISMATCH', message: `Unité ${String(rule.unit)} différente de l’unité du volume (${m.volumeDefinition.unit})`, path: `${rp}.unit` });
    } else {
      out.push({ code: 'ROUNDING_STAGE_NOT_SUPPORTED', message: `Étape d’arrondi non prise en charge : ${String(rule.stage)} (une méthode qui l’exige ne peut pas être qualifiée VALIDÉ)`, path: `${rp}.stage` });
    }
  });
  return out;
}

/** Libellé de traçabilité d'une règle appliquée (repris dans les résultats). */
export const roundingLabel = (r: RoundingRule): string => `${r.stage}:${r.target}:${r.increment}${r.unit === null ? '' : ` ${r.unit}`}:${r.mode}`;
