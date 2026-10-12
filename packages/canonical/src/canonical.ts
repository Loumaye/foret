/**
 * Sérialisation canonique « inputs-v1 » des entrées de calcul.
 * - objets : clés triées par points de code UTF-16 (ordre de String.prototype < ), sans espace ;
 * - tableaux : ordre conservé (le constructeur d'entrée trie lui-même ce qui n'est pas ordonné) ;
 * - nombres : entiers sûrs seulement ; toute valeur décimale est passée en chaîne normalisée
 *   (normalizeDecimal) pour qu'aucune représentation flottante n'entre dans l'empreinte ;
 * - chaînes : échappement JSON standard (JSON.stringify), déterministe ;
 * - null, true, false ; undefined, NaN, ±Infinity, fonctions : refusés.
 */

export type CanonicalValue = null | boolean | number | string | readonly CanonicalValue[] | { readonly [k: string]: CanonicalValue };

export function canonicalJson(v: unknown, path = '$'): string {
  if (v === null) return 'null';
  if (typeof v === 'boolean') return v ? 'true' : 'false';
  if (typeof v === 'number') {
    if (!Number.isSafeInteger(v)) throw new Error(`${path} : nombre non entier ou hors plage (${String(v)}) ; utiliser une chaîne décimale normalisée`);
    return Object.is(v, -0) ? '0' : String(v);
  }
  if (typeof v === 'string') return JSON.stringify(v);
  if (Array.isArray(v)) return `[${v.map((x, i) => canonicalJson(x, `${path}[${i}]`)).join(',')}]`;
  if (typeof v === 'object') {
    const o = v as Record<string, unknown>;
    const keys = Object.keys(o).sort();
    return `{${keys
      .map((k) => {
        if (o[k] === undefined) throw new Error(`${path}.${k} : valeur indéfinie`);
        return `${JSON.stringify(k)}:${canonicalJson(o[k], `${path}.${k}`)}`;
      })
      .join(',')}}`;
  }
  throw new Error(`${path} : type non sérialisable (${typeof v})`);
}

/** « 0.1000 » → « 0.1 », « 017.840 » → « 17.84 », « -0.0 » → « 0 », « 5 » → « 5 ». Notation exponentielle refusée. */
export function normalizeDecimal(s: string | number): string {
  const t = typeof s === 'number' ? numberToPlain(s) : s.trim();
  const m = /^([+-]?)(\d+)(?:\.(\d+))?$/.exec(t);
  if (m === null) throw new Error(`Décimal invalide : « ${String(s)} »`);
  const int = (m[2] ?? '0').replace(/^0+(?=\d)/, '');
  const frac = (m[3] ?? '').replace(/0+$/, '');
  const body = frac.length > 0 ? `${int}.${frac}` : int;
  return body === '0' || /^0(\.0*)?$/.test(body) ? '0' : `${m[1] === '-' ? '-' : ''}${body}`;
}

function numberToPlain(n: number): string {
  if (!Number.isFinite(n)) throw new Error(`Décimal invalide : ${String(n)}`);
  const s = String(n);
  if (!/e/i.test(s)) return s;
  throw new Error(`Décimal en notation exponentielle refusé : ${s} (fournir une chaîne)`);
}

/** Décimal normalisé ou null. */
export function decimalOrNull(s: string | number | null | undefined): string | null {
  return s === null || s === undefined || (typeof s === 'string' && s.trim() === '') ? null : normalizeDecimal(s);
}
