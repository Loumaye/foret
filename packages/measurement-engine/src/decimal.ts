/**
 * Décimaux exacts (mantisse BigInt × 10^exposant) pour comparer des valeurs relevées, des seuils et des bornes sans
 * erreur d'arrondi binaire : 0,075 m et 7,5 cm sont ÉGAUX ici (alors que 75 × 0,1 ≠ 7,5 en double précision).
 * Seule la conversion d = c/π produit un nombre non décimal (double IEEE-754, π mathématique) : elle n'utilise pas ce module.
 */
export interface Dec {
  readonly m: bigint;
  readonly e: number;
}

const DEC_RE = /^(-)?(\d+)(?:\.(\d+))?(?:[eE]([+-]?\d+))?$/;

function normalize(m: bigint, e: number): Dec {
  if (m === 0n) return { m: 0n, e: 0 };
  while (m % 10n === 0n) {
    m /= 10n;
    e += 1;
  }
  return { m, e };
}

/** Lit un décimal écrit par PostgreSQL (numeric::text ou float8::text). Lève une erreur sur tout autre texte. */
export function dec(s: string): Dec {
  const r = DEC_RE.exec(s.trim());
  if (r === null) throw new Error(`Décimal illisible : « ${s} »`);
  const frac = r[3] ?? '';
  const m = BigInt(`${r[1] ?? ''}${r[2]}${frac}`);
  return normalize(m, Number(r[4] ?? '0') - frac.length);
}

function align(a: Dec, b: Dec): [bigint, bigint, number] {
  const e = Math.min(a.e, b.e);
  return [a.m * 10n ** BigInt(a.e - e), b.m * 10n ** BigInt(b.e - e), e];
}

export function add(a: Dec, b: Dec): Dec {
  const [x, y, e] = align(a, b);
  return normalize(x + y, e);
}
export function sub(a: Dec, b: Dec): Dec {
  const [x, y, e] = align(a, b);
  return normalize(x - y, e);
}
export function mul(a: Dec, b: Dec): Dec {
  return normalize(a.m * b.m, a.e + b.e);
}
/** Moitié exacte (× 5 / 10). */
export function half(a: Dec): Dec {
  return normalize(a.m * 5n, a.e - 1);
}
export function cmp(a: Dec, b: Dec): number {
  const [x, y] = align(a, b);
  return x < y ? -1 : x > y ? 1 : 0;
}
export function abs(a: Dec): Dec {
  return a.m < 0n ? { m: -a.m, e: a.e } : a;
}

/** Division exacte ; null si le quotient n'a pas d'écriture décimale finie (aucun arrondi n'est jamais fait). */
export function divExact(a: Dec, b: Dec): Dec | null {
  if (b.m === 0n) return null;
  let num = a.m;
  let den = b.m;
  if (den < 0n) {
    num = -num;
    den = -den;
  }
  let e = a.e - b.e;
  const g = gcd(num < 0n ? -num : num, den);
  num /= g;
  den /= g;
  // Le dénominateur réduit ne doit contenir que les facteurs 2 et 5.
  let twos = 0;
  let fives = 0;
  while (den % 2n === 0n) {
    den /= 2n;
    twos += 1;
  }
  while (den % 5n === 0n) {
    den /= 5n;
    fives += 1;
  }
  if (den !== 1n) return null;
  const k = Math.max(twos, fives);
  num = num * 2n ** BigInt(k - twos) * 5n ** BigInt(k - fives);
  e -= k;
  return normalize(num, e);
}

function gcd(a: bigint, b: bigint): bigint {
  while (b !== 0n) [a, b] = [b, a % b];
  return a === 0n ? 1n : a;
}

/** Écriture décimale canonique, sans exposant ni zéro final (« 7.5 », « 120 », « 0.075 »). */
export function decToString(a: Dec): string {
  const neg = a.m < 0n;
  const digits = (neg ? -a.m : a.m).toString();
  let s: string;
  if (a.e >= 0) s = digits + '0'.repeat(a.e);
  else {
    const k = -a.e;
    const padded = digits.padStart(k + 1, '0');
    s = `${padded.slice(0, padded.length - k)}.${padded.slice(padded.length - k)}`;
  }
  return neg ? `-${s}` : s;
}

export function decToNumber(a: Dec): number {
  return Number(decToString(a));
}
