/**
 * Ports d'accès aux données — CONTRATS UNIQUEMENT (Phase A).
 *
 * Aucune implémentation n'est fournie ici : le driver PostgreSQL (`pg`) et Kysely
 * seront branchés en Phase B derrière ces interfaces. La logique métier ne
 * dépend jamais d'un driver : elle reçoit des données, rend des résultats.
 */

/**
 * Identité VÉRIFIÉE : produite uniquement par IdentityVerifier à partir d'un token OIDC
 * dont la signature, l'émetteur, l'audience et l'expiration ont été contrôlés côté serveur.
 * Aucun champ ne provient du corps, des paramètres ou des en-têtes libres de la requête.
 */
export interface VerifiedIdentity {
  readonly issuer: string;
  readonly subject: string;
  /** Marqueur nominal : empêche de fabriquer une identité vérifiée à partir d'un objet quelconque. */
  readonly __verified: unique symbol;
}

/** Vérification du token (Phase B : bibliothèque OIDC/JOSE, clés JWKS de l'émetteur configuré). */
export interface IdentityVerifier {
  verify(bearerToken: string): Promise<VerifiedIdentity>;
}

/**
 * Demande de contexte : l'organisation est choisie par le client, l'utilisateur jamais.
 * Le user_id est résolu en base par app.set_context_for_subject(issuer, subject, organisation).
 */
export interface TenantRequest {
  readonly identity: VerifiedIdentity;
  readonly organizationId: string;
}

export type MemberRole = 'platform_admin' | 'manager' | 'collaborator' | 'owner' | 'read_only';

/** Exécuteur SQL minimal, implémenté en Phase B par un adaptateur pg ou Kysely. */
export interface SqlExecutor {
  query<Row extends Record<string, unknown>>(sql: string, params: readonly unknown[]): Promise<readonly Row[]>;
}

/**
 * Contrat transactionnel multi-organisation. Toute implémentation DOIT :
 *  1. ouvrir une transaction ;
 *  2. appeler `SELECT * FROM app.set_context_for_subject($issuer, $subject, $organization)` avec
 *     l'issuer et le subject de `request.identity` (refus 42501 → HTTP 403) ;
 *  3. exécuter `work` avec le rôle `foret_app` (soumis à la RLS) ; `userId` est celui renvoyé par la base ;
 *  4. valider ou annuler ; le contexte expire avec la transaction.
 * Le rôle `foret_app` n'a pas le droit d'appeler `app.set_context(user_id, …)` (migration 0005b).
 */
export interface TenantTransactionRunner {
  withTenant<T>(request: TenantRequest, work: (tx: SqlExecutor, resolved: { userId: string; role: MemberRole }) => Promise<T>): Promise<T>;
}

/** Journal d'accès aux données sensibles (gov.log_access). */
export interface AccessLogPort {
  logAccess(tx: SqlExecutor, entry: { action: 'read' | 'download' | 'export' | 'api_call' | 'print'; entityType: string; entityId: string | null; channel: 'ui' | 'api' | 'export' | 'job' }): Promise<void>;
}
