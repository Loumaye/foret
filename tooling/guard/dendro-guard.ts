/**
 * 5D-D2c, lot B (décision Q-T5) : garde contre la sélection automatique de tarif de l'ancien moteur.
 *
 * `@foret/dendro` expose `computeVolume` (et `computeInventoryUnit`, qui l'appelle) ; `computeVolume` appelle
 * `selectTariff` de `@foret/volume-tariff`, qui CHOISIT SEUL un tarif ACTIVE. Tout nouveau parcours de cubage doit passer
 * par `@foret/cubage` (choix explicite). Cette garde analyse statiquement tout le code TypeScript / JavaScript du dépôt et
 * signale toute utilisation de ces symboles ou de ces modules qui n'est pas une exception historique nominative
 * (`dendro-guard-policy.ts`).
 *
 * Analyse : un analyseur lexical (commentaires, chaînes, gabarits avec expressions `${…}`, expressions régulières) puis une
 * lecture des jetons (`import`, `export … from`, `import(…)`, `require(…)`, `import x = require(…)`) — pas une recherche de
 * texte : un nom cité dans un commentaire, une chaîne ou une expression régulière n'est pas un usage ; un alias, un import
 * d'espace de noms, une réexportation, un chemin relatif vers les sources des paquets surveillés ou un import dynamique
 * non littéral sont des usages. Trois couches indépendantes : (1) accès aux modules, (2) balayage des identifiants
 * interdits dans tout fichier non autorisé, (3) dépendances déclarées dans les package.json.
 *
 * Module sans effet de bord : aucune lecture de fichier ici (le lanceur `tooling/check-dendro-guard.ts` les fournit).
 */

// ------------------------------------------------------------------ types publics

export type MonitoredModule = 'dendro' | 'volume-tariff';

export type ExceptionAccess =
  /** import nommé (valeur) des symboles listés depuis le module */
  | 'NAMED_IMPORT'
  /** réexportation nommée (`export { x } from …`) des symboles listés */
  | 'NAMED_REEXPORT'
  /** `export * from …` d'un fichier du module (API publique historique du paquet) */
  | 'STAR_REEXPORT'
  /** fichier qui DÉFINIT ou utilise en interne les symboles listés (moteur historique lui-même) */
  | 'DEFINITION';

export type ExceptionConstraint =
  /** chaque usage est un appel dont le premier argument est un objet littéral sans clé `volume` ni décomposition `...` */
  'CALL_WITHOUT_VOLUME_ARGUMENT';

export interface GuardException {
  readonly file: string;
  readonly module: MonitoredModule;
  readonly access: ExceptionAccess;
  readonly symbols: readonly string[];
  readonly constraint?: ExceptionConstraint;
  readonly category: 'MOTEUR_HISTORIQUE' | 'TEST_HISTORIQUE';
  readonly justification: string;
}

export interface DependencyException {
  readonly dependent: string;
  readonly dependency: string;
  readonly justification: string;
}

export interface GuardPolicy {
  /** préfixes de spécificateurs de paquets surveillés → module */
  readonly packageSpecifiers: Readonly<Record<string, MonitoredModule>>;
  /** répertoires (relatifs à la racine, sans « / » final) des sources des paquets surveillés → module */
  readonly packageDirectories: Readonly<Record<string, MonitoredModule>>;
  /** symboles interdits (valeurs) par module */
  readonly forbiddenSymbols: Readonly<Record<MonitoredModule, readonly string[]>>;
  readonly exceptions: readonly GuardException[];
  readonly dependencyExceptions: readonly DependencyException[];
}

export type ViolationCode =
  | 'FORBIDDEN_IMPORT'
  | 'FORBIDDEN_REEXPORT'
  | 'OPAQUE_MODULE_ACCESS'
  | 'UNVERIFIABLE_DYNAMIC_ACCESS'
  | 'FORBIDDEN_IDENTIFIER'
  | 'CONSTRAINT_VIOLATED'
  | 'STALE_EXCEPTION'
  | 'FORBIDDEN_DEPENDENCY'
  | 'STALE_DEPENDENCY_EXCEPTION'
  | 'LEXER_ERROR';

export interface Violation {
  readonly code: ViolationCode;
  readonly file: string;
  readonly line: number;
  readonly message: string;
}

export interface GuardReport {
  readonly filesScanned: number;
  readonly packagesScanned: number;
  readonly exceptionsUsed: number;
  readonly violations: readonly Violation[];
}

// ------------------------------------------------------------------ analyse lexicale

type TokKind = 'ident' | 'string' | 'punct' | 'number' | 'template' | 'regex';
export interface Token {
  readonly kind: TokKind;
  readonly value: string;
  readonly line: number;
}

const KEYWORDS_BEFORE_REGEX = new Set(['return', 'typeof', 'case', 'do', 'else', 'in', 'instanceof', 'new', 'delete', 'void', 'throw', 'yield', 'await', 'of']);
const PUNCT3 = ['>>>=', '...', '===', '!==', '**=', '<<=', '>>=', '>>>', '&&=', '||=', '??='];
const PUNCT2 = ['=>', '==', '!=', '<=', '>=', '&&', '||', '??', '?.', '++', '--', '+=', '-=', '*=', '/=', '%=', '&=', '|=', '^=', '**', '<<', '>>'];

const isIdStart = (c: string): boolean => /[A-Za-z_$À-￿]/.test(c);
const isIdPart = (c: string): boolean => /[A-Za-z0-9_$À-￿]/.test(c);

export class LexError extends Error {
  readonly line: number;
  constructor(message: string, line: number) {
    super(message);
    this.line = line;
  }
}

/**
 * Découpe le source en jetons significatifs. Les commentaires disparaissent ; une chaîne devient un seul jeton (valeur
 * décodée pour les échappements simples) ; un gabarit produit un jeton `template` pour ses parties fixes et les jetons de
 * ses expressions `${…}` ; une expression régulière devient un seul jeton `regex` (son contenu n'est jamais lu comme code).
 */
export function tokenize(src: string): Token[] {
  const out: Token[] = [];
  let i = 0;
  let line = 1;
  const n = src.length;
  // pile des contextes : 'code' (accolade ordinaire) ou 'tpl' (accolade ouvrant une expression de gabarit)
  const braces: ('code' | 'tpl')[] = [];

  const prevSignificant = (): Token | undefined => out[out.length - 1];
  const regexAllowed = (): boolean => {
    const p = prevSignificant();
    if (p === undefined) return true;
    if (p.kind === 'number' || p.kind === 'string' || p.kind === 'regex') return false;
    if (p.kind === 'template') return false;
    if (p.kind === 'ident') return KEYWORDS_BEFORE_REGEX.has(p.value);
    return !(p.value === ')' || p.value === ']' || p.value === '}' || p.value === '++' || p.value === '--');
  };

  const readTemplateChunk = (): void => {
    // i pointe juste après « ` » ou après la « } » fermant une expression ; lit jusqu'à « ` » ou « ${ »
    const startLine = line;
    let text = '';
    while (i < n) {
      const c = src[i]!;
      if (c === '\\') {
        text += src.slice(i, i + 2);
        if (src[i + 1] === '\n') line += 1;
        i += 2;
        continue;
      }
      if (c === '`') {
        i += 1;
        out.push({ kind: 'template', value: text, line: startLine });
        return;
      }
      if (c === '$' && src[i + 1] === '{') {
        i += 2;
        out.push({ kind: 'template', value: text, line: startLine });
        braces.push('tpl');
        return;
      }
      if (c === '\n') line += 1;
      text += c;
      i += 1;
    }
    throw new LexError('gabarit non terminé', startLine);
  };

  while (i < n) {
    const c = src[i]!;
    if (c === '\n') {
      line += 1;
      i += 1;
      continue;
    }
    if (c === ' ' || c === '\t' || c === '\r' || c === '\f' || c === '\v' || c === '﻿' || c === ' ') {
      i += 1;
      continue;
    }
    if (c === '/' && src[i + 1] === '/') {
      while (i < n && src[i] !== '\n') i += 1;
      continue;
    }
    if (c === '/' && src[i + 1] === '*') {
      const start = line;
      const end = src.indexOf('*/', i + 2);
      if (end < 0) throw new LexError('commentaire non terminé', start);
      for (let k = i; k < end; k += 1) if (src[k] === '\n') line += 1;
      i = end + 2;
      continue;
    }
    if (c === '#' && i === 0 && src[1] === '!') {
      while (i < n && src[i] !== '\n') i += 1;
      continue;
    }
    if (c === '"' || c === "'") {
      const start = line;
      let j = i + 1;
      let val = '';
      while (j < n && src[j] !== c) {
        if (src[j] === '\\') {
          const e = src[j + 1] ?? '';
          val += e === 'n' ? '\n' : e === 't' ? '\t' : e;
          if (e === '\n') line += 1;
          j += 2;
          continue;
        }
        if (src[j] === '\n') throw new LexError('chaîne non terminée', start);
        val += src[j];
        j += 1;
      }
      if (j >= n) throw new LexError('chaîne non terminée', start);
      out.push({ kind: 'string', value: val, line: start });
      i = j + 1;
      continue;
    }
    if (c === '`') {
      i += 1;
      readTemplateChunk();
      continue;
    }
    if (c === '}' && braces.length > 0 && braces[braces.length - 1] === 'tpl') {
      braces.pop();
      i += 1;
      readTemplateChunk();
      continue;
    }
    if (c === '/' && regexAllowed()) {
      const start = line;
      let j = i + 1;
      let inClass = false;
      while (j < n) {
        const d = src[j]!;
        if (d === '\n') throw new LexError('expression régulière non terminée', start);
        if (d === '\\') {
          j += 2;
          continue;
        }
        if (d === '[') inClass = true;
        else if (d === ']') inClass = false;
        else if (d === '/' && !inClass) break;
        j += 1;
      }
      if (j >= n) throw new LexError('expression régulière non terminée', start);
      j += 1;
      while (j < n && /[a-z]/i.test(src[j]!)) j += 1;
      out.push({ kind: 'regex', value: src.slice(i, j), line: start });
      i = j;
      continue;
    }
    if (isIdStart(c)) {
      let j = i + 1;
      while (j < n && isIdPart(src[j]!)) j += 1;
      out.push({ kind: 'ident', value: src.slice(i, j), line });
      i = j;
      continue;
    }
    if (/[0-9]/.test(c) || (c === '.' && /[0-9]/.test(src[i + 1] ?? ''))) {
      let j = i + 1;
      while (j < n && /[0-9A-Za-z_.]/.test(src[j]!)) j += 1;
      out.push({ kind: 'number', value: src.slice(i, j), line });
      i = j;
      continue;
    }
    if (c === '{') {
      braces.push('code');
      out.push({ kind: 'punct', value: '{', line });
      i += 1;
      continue;
    }
    if (c === '}') {
      braces.pop();
      out.push({ kind: 'punct', value: '}', line });
      i += 1;
      continue;
    }
    const p3 = PUNCT3.find((p) => src.startsWith(p, i));
    if (p3 !== undefined) {
      out.push({ kind: 'punct', value: p3, line });
      i += p3.length;
      continue;
    }
    const p2 = PUNCT2.find((p) => src.startsWith(p, i));
    if (p2 !== undefined) {
      out.push({ kind: 'punct', value: p2, line });
      i += 2;
      continue;
    }
    out.push({ kind: 'punct', value: c, line });
    i += 1;
  }
  return out;
}

// ------------------------------------------------------------------ extraction des accès aux modules

export type AccessKind =
  | 'NAMED_IMPORT'
  | 'DEFAULT_IMPORT'
  | 'NAMESPACE_IMPORT'
  | 'SIDE_EFFECT_IMPORT'
  | 'NAMED_REEXPORT'
  | 'STAR_REEXPORT'
  | 'DYNAMIC_IMPORT'
  | 'REQUIRE';

export interface ModuleAccess {
  readonly kind: AccessKind;
  /** spécificateur littéral ; `null` = non littéral (import dynamique ou require calculé) */
  readonly specifier: string | null;
  readonly line: number;
  /** liaisons nommées : nom importé → nom local ; `typeOnly` = sans valeur à l'exécution */
  readonly names: readonly { readonly imported: string; readonly local: string; readonly typeOnly: boolean }[];
  readonly typeOnly: boolean;
}

/** Lit la liste `{ a, b as c, type d }` à partir de l'accolade ouvrante ; renvoie les liaisons et l'indice après « } ». */
function readNamedList(t: readonly Token[], open: number, clauseTypeOnly: boolean): { names: { imported: string; local: string; typeOnly: boolean }[]; next: number } {
  const names: { imported: string; local: string; typeOnly: boolean }[] = [];
  let k = open + 1;
  while (k < t.length && t[k]!.value !== '}') {
    let typeOnly = clauseTypeOnly;
    if (t[k]!.kind === 'ident' && t[k]!.value === 'type' && t[k + 1] !== undefined && (t[k + 1]!.kind === 'ident' || t[k + 1]!.kind === 'string') && t[k + 1]!.value !== 'as') {
      typeOnly = true;
      k += 1;
    }
    const imported = t[k]!.value;
    let local = imported;
    k += 1;
    if (t[k]?.kind === 'ident' && t[k]!.value === 'as') {
      local = t[k + 1]?.value ?? imported;
      k += 2;
    }
    names.push({ imported, local, typeOnly });
    if (t[k]?.value === ',') k += 1;
  }
  return { names, next: k + 1 };
}

export function extractAccesses(t: readonly Token[]): ModuleAccess[] {
  const out: ModuleAccess[] = [];
  for (let i = 0; i < t.length; i += 1) {
    const tok = t[i]!;
    const prev = t[i - 1];
    const memberAccess = prev !== undefined && (prev.value === '.' || prev.value === '?.');
    if (tok.kind === 'ident' && tok.value === 'import' && !memberAccess) {
      const nx = t[i + 1];
      if (nx === undefined) continue;
      if (nx.value === '.') continue; // import.meta
      if (nx.value === '(') {
        const arg = t[i + 2];
        const after = t[i + 3];
        // littéral : chaîne, ou gabarit sans expression (un seul jeton suivi de « ) » ou « , »)
        const literal = arg !== undefined && (arg.kind === 'string' || arg.kind === 'template') && after !== undefined && (after.value === ')' || after.value === ',');
        out.push({ kind: 'DYNAMIC_IMPORT', specifier: literal ? arg.value : null, line: tok.line, names: [], typeOnly: false });
        continue;
      }
      if (nx.kind === 'punct' && nx.value !== '{' && nx.value !== '*') continue; // clé d'objet « import: », etc.
      if (nx.kind === 'string') {
        out.push({ kind: 'SIDE_EFFECT_IMPORT', specifier: nx.value, line: tok.line, names: [], typeOnly: false });
        continue;
      }
      let k = i + 1;
      let clauseTypeOnly = false;
      if (t[k]?.kind === 'ident' && t[k]!.value === 'type' && t[k + 1] !== undefined && t[k + 1]!.value !== ',' && !(t[k + 1]!.kind === 'ident' && t[k + 1]!.value === 'from')) {
        clauseTypeOnly = true;
        k += 1;
      }
      // import x = require('…')
      if (t[k]?.kind === 'ident' && t[k + 1]?.value === '=' && t[k + 2]?.value === 'require' && t[k + 3]?.value === '(') {
        const arg = t[k + 4];
        out.push({ kind: 'REQUIRE', specifier: arg?.kind === 'string' && t[k + 5]?.value === ')' ? arg.value : null, line: tok.line, names: [], typeOnly: clauseTypeOnly });
        continue;
      }
      const names: { imported: string; local: string; typeOnly: boolean }[] = [];
      let hasDefault = false;
      let hasNamespace = false;
      let aborted = false;
      while (k < t.length && !(t[k]!.kind === 'ident' && t[k]!.value === 'from')) {
        const cur = t[k]!;
        if (cur.value === ';' || cur.value === '(' || cur.value === '=') {
          aborted = true;
          break;
        }
        if (cur.value === '{') {
          const r = readNamedList(t, k, clauseTypeOnly);
          names.push(...r.names);
          k = r.next;
          continue;
        }
        if (cur.value === '*') {
          hasNamespace = true;
          k += 3; // * as ns
          continue;
        }
        if (cur.kind === 'ident') hasDefault = true;
        k += 1;
      }
      const spec = t[k + 1];
      if (aborted || spec === undefined || spec.kind !== 'string') continue;
      if (names.length > 0) out.push({ kind: 'NAMED_IMPORT', specifier: spec.value, line: tok.line, names, typeOnly: clauseTypeOnly });
      if (hasDefault) out.push({ kind: 'DEFAULT_IMPORT', specifier: spec.value, line: tok.line, names: [], typeOnly: clauseTypeOnly });
      if (hasNamespace) out.push({ kind: 'NAMESPACE_IMPORT', specifier: spec.value, line: tok.line, names: [], typeOnly: clauseTypeOnly });
      if (names.length === 0 && !hasDefault && !hasNamespace) out.push({ kind: 'NAMED_IMPORT', specifier: spec.value, line: tok.line, names: [], typeOnly: clauseTypeOnly });
      i = k + 1;
      continue;
    }
    if (tok.kind === 'ident' && tok.value === 'export' && !memberAccess) {
      let k = i + 1;
      let clauseTypeOnly = false;
      if (t[k]?.kind === 'ident' && t[k]!.value === 'type' && (t[k + 1]?.value === '{' || t[k + 1]?.value === '*')) {
        clauseTypeOnly = true;
        k += 1;
      }
      if (t[k]?.value === '*') {
        let m = k + 1;
        if (t[m]?.kind === 'ident' && t[m]!.value === 'as') m += 2;
        if (t[m]?.kind === 'ident' && t[m]!.value === 'from' && t[m + 1]?.kind === 'string') {
          out.push({ kind: 'STAR_REEXPORT', specifier: t[m + 1]!.value, line: tok.line, names: [], typeOnly: clauseTypeOnly });
          i = m + 1;
        }
        continue;
      }
      if (t[k]?.value === '{') {
        const r = readNamedList(t, k, clauseTypeOnly);
        if (t[r.next]?.kind === 'ident' && t[r.next]!.value === 'from' && t[r.next + 1]?.kind === 'string') {
          out.push({ kind: 'NAMED_REEXPORT', specifier: t[r.next + 1]!.value, line: tok.line, names: r.names, typeOnly: clauseTypeOnly });
          i = r.next + 1;
        }
        continue;
      }
      continue;
    }
    if (tok.kind === 'ident' && tok.value === 'require' && t[i + 1]?.value === '(') {
      const arg = t[i + 2];
      const literal = arg?.kind === 'string' && t[i + 3]?.value === ')';
      out.push({ kind: 'REQUIRE', specifier: literal ? arg.value : null, line: tok.line, names: [], typeOnly: false });
      continue;
    }
  }
  return out;
}

// ------------------------------------------------------------------ résolution

function normalizePath(p: string): string {
  const parts: string[] = [];
  for (const seg of p.replace(/\\/g, '/').split('/')) {
    if (seg === '' || seg === '.') continue;
    if (seg === '..') parts.pop();
    else parts.push(seg);
  }
  return parts.join('/');
}

/** Module surveillé atteint par un spécificateur depuis `file` (chemins relatifs à la racine), ou `null`. */
export function resolveMonitored(policy: GuardPolicy, file: string, specifier: string): MonitoredModule | null {
  const spec = specifier.replace(/\\/g, '/');
  for (const [pfx, mod] of Object.entries(policy.packageSpecifiers)) {
    if (spec === pfx || spec.startsWith(`${pfx}/`)) return mod;
  }
  let target: string | null = null;
  if (spec.startsWith('./') || spec.startsWith('../') || spec === '.' || spec === '..') {
    const dir = file.includes('/') ? file.slice(0, file.lastIndexOf('/')) : '';
    target = normalizePath(`${dir}/${spec}`);
  } else if (spec.startsWith('file:')) {
    target = normalizePath(spec.replace(/^file:\/*/, ''));
  } else if (spec.startsWith('/') || /^[A-Za-z]:\//.test(spec)) {
    target = normalizePath(spec);
  }
  if (target === null) return null;
  for (const [dir, mod] of Object.entries(policy.packageDirectories)) {
    const d = normalizePath(dir);
    if (target === d || target.startsWith(`${d}/`) || target.includes(`/${d}/`) || target.endsWith(`/${d}`)) return mod;
  }
  return null;
}

// ------------------------------------------------------------------ contrainte d'appel

/** Vérifie que chaque occurrence de `local` est un appel `local({ … })` sans clé `volume` ni `...` au premier niveau. */
function checkCallWithoutVolume(t: readonly Token[], local: string, importLine: number): string[] {
  const problems: string[] = [];
  for (let i = 0; i < t.length; i += 1) {
    const tok = t[i]!;
    if (tok.kind !== 'ident' || tok.value !== local) continue;
    if (tok.line === importLine) continue; // la liaison d'import elle-même
    const prev = t[i - 1];
    if (prev !== undefined && (prev.value === '.' || prev.value === '?.')) continue; // propriété homonyme d'un autre objet
    if (t[i + 1]?.value !== '(' || t[i + 2]?.value !== '{') {
      problems.push(`ligne ${tok.line} : « ${local} » utilisé autrement qu'en appel avec un objet littéral (usage non vérifiable)`);
      continue;
    }
    let depth = 0;
    for (let k = i + 2; k < t.length; k += 1) {
      const v = t[k]!.value;
      if (v === '{' || v === '(' || v === '[') {
        const before = t[k - 1]?.value;
        if (v === '[' && depth === 1 && (before === '{' || before === ',')) {
          problems.push(`ligne ${t[k]!.line} : clé calculée dans l'argument de « ${local} » (non vérifiable)`);
        }
        depth += 1;
      }
      else if (v === '}' || v === ')' || v === ']') {
        depth -= 1;
        if (depth === 0) break;
      } else if (depth === 1) {
        if (v === '...') problems.push(`ligne ${t[k]!.line} : décomposition « ... » dans l'argument de « ${local} » (clé volume non vérifiable)`);
        const next = t[k + 1]?.value;
        const prevTok = t[k - 1]?.value;
        if (t[k]!.kind === 'ident' && v === 'volume' && (prevTok === '{' || prevTok === ',') && (next === ':' || next === ',' || next === '}' || next === '(')) {
          problems.push(`ligne ${t[k]!.line} : argument « volume » transmis à « ${local} » (déclenche la sélection automatique de tarif)`);
        }
        if (t[k]!.kind === 'string' && t[k]!.value === 'volume' && next === ':') {
          problems.push(`ligne ${t[k]!.line} : argument « volume » transmis à « ${local} »`);
        }
      }
    }
  }
  return problems;
}

// ------------------------------------------------------------------ dépendances

export interface PackageManifest {
  readonly file: string;
  readonly name: string;
  readonly dependencies: readonly string[];
}

// ------------------------------------------------------------------ vérification

const ACCESS_LABEL: Record<AccessKind, string> = {
  NAMED_IMPORT: 'import nommé',
  DEFAULT_IMPORT: 'import par défaut',
  NAMESPACE_IMPORT: "import d'espace de noms (* as …)",
  SIDE_EFFECT_IMPORT: 'import sans liaison',
  NAMED_REEXPORT: 'réexportation nommée',
  STAR_REEXPORT: 'réexportation globale (export *)',
  DYNAMIC_IMPORT: 'import dynamique',
  REQUIRE: 'require',
};

const MODULE_LABEL: Record<MonitoredModule, string> = { dendro: '@foret/dendro', 'volume-tariff': '@foret/volume-tariff' };

const hint = 'Les nouveaux parcours de cubage doivent utiliser @foret/cubage (choix explicite de la méthode et du tarif) — décision Q-T5, docs/step-5/5D_D2C_LOT_B_GARDE_DENDRO.md.';

export function checkSources(policy: GuardPolicy, files: ReadonlyMap<string, string>, manifests: readonly PackageManifest[]): GuardReport {
  const violations: Violation[] = [];
  const used = new Set<GuardException>();
  const allForbidden = new Map<string, MonitoredModule>();
  for (const [mod, syms] of Object.entries(policy.forbiddenSymbols) as [MonitoredModule, readonly string[]][]) for (const s of syms) allForbidden.set(s, mod);

  const exceptionsOf = (file: string): GuardException[] => policy.exceptions.filter((e) => e.file === file);

  for (const [file, src] of [...files.entries()].sort((a, b) => (a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0))) {
    let tokens: Token[];
    try {
      tokens = tokenize(src);
    } catch (e) {
      const line = e instanceof LexError ? e.line : 0;
      violations.push({ code: 'LEXER_ERROR', file, line, message: `analyse impossible (${e instanceof Error ? e.message : String(e)}) : la garde refuse un fichier qu'elle ne sait pas lire` });
      continue;
    }
    const exc = exceptionsOf(file);
    const allowedIdents = new Set<string>();
    for (const e of exc) for (const s of e.symbols) allowedIdents.add(s);

    // (1) accès aux modules
    for (const a of extractAccesses(tokens)) {
      if (a.specifier === null) {
        violations.push({ code: 'UNVERIFIABLE_DYNAMIC_ACCESS', file, line: a.line, message: `${ACCESS_LABEL[a.kind]} avec un spécificateur calculé : la cible ne peut pas être vérifiée ; utiliser un spécificateur littéral. ${hint}` });
        continue;
      }
      const mod = resolveMonitored(policy, file, a.specifier);
      if (mod === null) continue;
      if (a.typeOnly) continue; // aucune valeur à l'exécution
      const forbidden = policy.forbiddenSymbols[mod];
      if (a.kind === 'NAMED_IMPORT' || a.kind === 'NAMED_REEXPORT') {
        for (const nm of a.names) {
          if (nm.typeOnly || !forbidden.includes(nm.imported)) continue;
          const access: ExceptionAccess = a.kind === 'NAMED_IMPORT' ? 'NAMED_IMPORT' : 'NAMED_REEXPORT';
          const e = exc.find((x) => x.module === mod && x.access === access && x.symbols.includes(nm.imported));
          if (e === undefined) {
            violations.push({
              code: a.kind === 'NAMED_IMPORT' ? 'FORBIDDEN_IMPORT' : 'FORBIDDEN_REEXPORT',
              file,
              line: a.line,
              message: `${ACCESS_LABEL[a.kind]} de « ${nm.imported} »${nm.local !== nm.imported ? ` (alias « ${nm.local} »)` : ''} depuis ${MODULE_LABEL[mod]} (« ${a.specifier} ») : sélection automatique de tarif interdite hors exception historique. ${hint}`,
            });
            continue;
          }
          used.add(e);
          if (e.constraint === 'CALL_WITHOUT_VOLUME_ARGUMENT') {
            for (const p of checkCallWithoutVolume(tokens, nm.local, a.line)) {
              violations.push({ code: 'CONSTRAINT_VIOLATED', file, line: a.line, message: `exception historique « ${e.justification.slice(0, 60)}… » limitée aux appels sans volume : ${p}. ${hint}` });
            }
          }
        }
        continue;
      }
      if (a.kind === 'STAR_REEXPORT') {
        const e = exc.find((x) => x.module === mod && x.access === 'STAR_REEXPORT');
        if (e !== undefined) {
          used.add(e);
          continue;
        }
      }
      if (a.kind === 'SIDE_EFFECT_IMPORT') continue; // aucune liaison : aucun symbole accessible
      violations.push({
        code: 'OPAQUE_MODULE_ACCESS',
        file,
        line: a.line,
        message: `${ACCESS_LABEL[a.kind]} de ${MODULE_LABEL[mod]} (« ${a.specifier} ») : accès non nominatif, la garde ne peut pas exclure ${forbidden.join(', ')} ; importer seulement des symboles nommés autorisés. ${hint}`,
      });
    }

    // (2) balayage des identifiants interdits (alias de propriété, accès par espace de noms, etc.)
    const reported = new Set<string>();
    for (const tok of tokens) {
      if (tok.kind !== 'ident') continue;
      if (tok.value === 'createRequire') {
        violations.push({ code: 'UNVERIFIABLE_DYNAMIC_ACCESS', file, line: tok.line, message: `createRequire fabrique un require dont les cibles ne peuvent pas être vérifiées par la garde ; utiliser des imports statiques. ${hint}` });
        continue;
      }
      const mod = allForbidden.get(tok.value);
      if (mod === undefined || allowedIdents.has(tok.value)) continue;
      const key = `${tok.value}:${tok.line}`;
      if (reported.has(key)) continue;
      reported.add(key);
      violations.push({ code: 'FORBIDDEN_IDENTIFIER', file, line: tok.line, message: `identifiant « ${tok.value} » (${MODULE_LABEL[mod]}) dans un fichier sans exception historique pour ce symbole. ${hint}` });
    }

    // exceptions de définition : le symbole doit réellement figurer dans le fichier
    for (const e of exc) {
      if (e.access !== 'DEFINITION') continue;
      const present = e.symbols.every((s) => tokens.some((tk) => tk.kind === 'ident' && tk.value === s));
      if (present) used.add(e);
    }
  }

  // exceptions périmées (fichier absent, accès disparu) : refusées pour garder la liste exacte
  for (const e of policy.exceptions) {
    if (used.has(e)) continue;
    violations.push({ code: 'STALE_EXCEPTION', file: e.file, line: 0, message: `exception historique sans usage correspondant (${e.access} ${e.symbols.join(', ')} de ${MODULE_LABEL[e.module]}) : la retirer de dendro-guard-policy.ts ou rétablir l'usage documenté` });
  }

  // (3) dépendances déclarées
  const monitoredPackages = Object.keys(policy.packageSpecifiers);
  const usedDeps = new Set<DependencyException>();
  for (const m of manifests) {
    for (const d of m.dependencies) {
      if (!monitoredPackages.includes(d)) continue;
      const e = policy.dependencyExceptions.find((x) => x.dependent === m.name && x.dependency === d);
      if (e === undefined) {
        violations.push({ code: 'FORBIDDEN_DEPENDENCY', file: m.file, line: 0, message: `${m.name} déclare une dépendance vers ${d} sans exception historique. ${hint}` });
      } else usedDeps.add(e);
    }
  }
  for (const e of policy.dependencyExceptions) {
    if (!usedDeps.has(e)) violations.push({ code: 'STALE_DEPENDENCY_EXCEPTION', file: 'tooling/guard/dendro-guard-policy.ts', line: 0, message: `exception de dépendance sans usage : ${e.dependent} → ${e.dependency}` });
  }

  return { filesScanned: files.size, packagesScanned: manifests.length, exceptionsUsed: used.size, violations };
}

export function formatReport(r: GuardReport): string {
  const lines = [`Garde dendro (5D-D2c lot B) : ${r.filesScanned} fichiers, ${r.packagesScanned} package.json, ${r.exceptionsUsed} exceptions historiques utilisées`];
  if (r.violations.length === 0) lines.push('Aucune violation : aucun nouvel accès à la sélection automatique de tarif.');
  else {
    lines.push(`VIOLATIONS (${r.violations.length}) :`);
    for (const v of r.violations) lines.push(`  - [${v.code}] ${v.file}${v.line > 0 ? `:${v.line}` : ''} — ${v.message}`);
  }
  return lines.join('\n');
}
