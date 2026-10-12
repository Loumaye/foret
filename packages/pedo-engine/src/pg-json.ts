/**
 * Texte d'un jsonb tel que PostgreSQL le produit (`jsonb::text`), pour recalculer côté moteur les empreintes que la
 * base pose elle-même (0023 : inputs_hash = sha256(inputs_snapshot::text) ; 0026 : calculation_fingerprint).
 * Règles reproduites : clés d'objet triées par longueur d'octets UTF-8 puis par octets ; séparateurs « , » et « : »
 * suivis d'une espace ; chaînes échappées comme escape_json (\" \\ \b \f \n \r \t, \u00xx pour les autres caractères
 * de contrôle). Seuls les valeurs textuelles, null, booléens, entiers sûrs, objets et tableaux sont admis : un nombre
 * décimal est refusé (il doit être porté en chaîne, comme dans la forme canonique inputs-v1).
 */
import { sha256Hex, utf8Bytes } from '@foret/canonical';

export type PgJsonValue = null | boolean | number | string | readonly PgJsonValue[] | { readonly [k: string]: PgJsonValue };

function compareKeys(a: string, b: string): number {
  const x = utf8Bytes(a);
  const y = utf8Bytes(b);
  if (x.length !== y.length) return x.length - y.length;
  for (let i = 0; i < x.length; i++) if (x[i] !== y[i]) return x[i]! - y[i]!;
  return 0;
}

export function pgJsonbText(v: unknown, path = '$'): string {
  if (v === null) return 'null';
  if (typeof v === 'boolean') return v ? 'true' : 'false';
  if (typeof v === 'number') {
    if (!Number.isSafeInteger(v)) throw new Error(`${path} : nombre non entier refusé (porter la valeur en chaîne)`);
    return Object.is(v, -0) ? '0' : String(v);
  }
  if (typeof v === 'string') return JSON.stringify(v);
  if (Array.isArray(v)) return `[${v.map((x, i) => pgJsonbText(x, `${path}[${i}]`)).join(', ')}]`;
  if (typeof v === 'object') {
    const o = v as Record<string, unknown>;
    const keys = Object.keys(o).sort(compareKeys);
    return `{${keys
      .map((k) => {
        if (o[k] === undefined) throw new Error(`${path}.${k} : valeur indéfinie`);
        return `${JSON.stringify(k)}: ${pgJsonbText(o[k], `${path}.${k}`)}`;
      })
      .join(', ')}}`;
  }
  throw new Error(`${path} : type non sérialisable (${typeof v})`);
}

/** encode(sha256(convert_to(v::text, 'UTF8')), 'hex') pour un jsonb v. */
export function pgJsonbSha256(v: unknown): string {
  return sha256Hex(pgJsonbText(v));
}
