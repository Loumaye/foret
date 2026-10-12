/**
 * Résultats explicites : le domaine ne lève pas d'exception pour une donnée
 * invalide ou absente, il le dit.
 */

export type IssueSeverity = 'blocking' | 'warning' | 'info' | 'atypical' | 'missing';

export interface Issue {
  readonly code: string;
  readonly severity: IssueSeverity;
  readonly message: string;
  /** Chemin de l'élément concerné, ex. `plots[2].trees[5].dbhCm`. */
  readonly path?: string;
  readonly details?: Readonly<Record<string, unknown>>;
}

export interface Computed<T> {
  readonly status: 'computed';
  readonly value: T;
  readonly issues: readonly Issue[];
}

export interface NotComputable {
  readonly status: 'not_computable';
  readonly reason: string;
  readonly missing: readonly string[];
  readonly issues: readonly Issue[];
}

export interface Invalid {
  readonly status: 'invalid';
  readonly issues: readonly Issue[];
}

export type Outcome<T> = Computed<T> | NotComputable | Invalid;

export function computed<T>(value: T, issues: readonly Issue[] = []): Computed<T> {
  return { status: 'computed', value, issues };
}

export function notComputable(reason: string, missing: readonly string[] = [], issues: readonly Issue[] = []): NotComputable {
  return { status: 'not_computable', reason, missing, issues };
}

export function invalid(issues: readonly Issue[]): Invalid {
  return { status: 'invalid', issues };
}

export function issue(code: string, severity: IssueSeverity, message: string, path?: string, details?: Record<string, unknown>): Issue {
  const base: { code: string; severity: IssueSeverity; message: string; path?: string; details?: Record<string, unknown> } = { code, severity, message };
  if (path !== undefined) base.path = path;
  if (details !== undefined) base.details = details;
  return base;
}

export function hasBlocking(issues: readonly Issue[]): boolean {
  return issues.some((i) => i.severity === 'blocking');
}
