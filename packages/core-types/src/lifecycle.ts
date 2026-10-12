/** Statuts de cycle de vie partagés par les référentiels versionnés (protocoles, tarifs, typologies…). */
export const REFERENCE_STATUSES = ['DRAFT', 'ACTIVE', 'ARCHIVED'] as const;
export type ReferenceStatus = (typeof REFERENCE_STATUSES)[number];

/** Référence de source : vers un fragment de document (page + extrait) ou une source interne validée. */
export interface SourceRef {
  readonly kind: 'source_fragment' | 'organization_protocol' | 'fixture_synthetic';
  readonly ref: string;
  readonly label?: string;
}
