/**
 * 5D-D2c lot C (R-06) — contrat des VOLUMES OFFICIELS (référence du PSG, totaux officiels de peuplement, volumes officiels
 * à l'hectare, exports PSG officiels, décisions qui s'appuient sur les volumes de référence).
 *
 * Aucun export PSG n'existe encore : ce module fixe le seul chemin par lequel un futur export ou une future décision
 * obtiendra des volumes officiels. Il ne livre des lignes que si le résultat est ADMISSIBLE comme référence (méthodes
 * VALIDÉES, profil d'écorce choisi, aucune méthode expérimentale ni synthétique, aucun volume saisi non qualifié) ET s'il
 * a été DÉSIGNÉ comme référence par le gestionnaire (désignation enregistrée en base : `inv.volume_reference_designation`,
 * migration 0037). Une simulation ne devient jamais officielle par défaut.
 */
import type { CubageResult, CubageRow } from './engine.ts';

export interface ReferenceDesignation {
  readonly id: string;
  /** Empreinte des entrées de l'exécution désignée : doit être celle du résultat présenté. */
  readonly runInputsHash: string;
  readonly designatedBy: string;
  readonly designatedAt: string;
}

export type OfficialVolumes =
  | { readonly status: 'OFFICIAL'; readonly designationId: string; readonly inputsHash: string; readonly rows: readonly CubageRow[] }
  | { readonly status: 'NOT_OFFICIAL'; readonly reasons: readonly string[] };

export function officialVolumes(result: CubageResult, designation: ReferenceDesignation | null): OfficialVolumes {
  if (result.status !== 'COMPUTED') return { status: 'NOT_OFFICIAL', reasons: ['CUBAGE_NOT_COMPUTED'] };
  const reasons: string[] = [...result.referenceEligibility.reasons];
  if (designation === null) reasons.push('NOT_DESIGNATED_AS_REFERENCE');
  else if (designation.runInputsHash !== result.inputsHash) reasons.push('DESIGNATION_FOR_ANOTHER_RUN');
  if (!result.referenceEligibility.eligible && reasons.length === 0) reasons.push('NOT_ELIGIBLE');
  // Défense en profondeur : aucune ligne marquée expérimentale ou synthétique ne sort comme officielle.
  if (result.rows.some((r) => r.value.status === 'COMPUTED' && (r.value.experimental || r.value.synthetic))) reasons.push('EXPERIMENTAL_OR_SYNTHETIC_ROWS');
  if (reasons.length > 0 || designation === null) return { status: 'NOT_OFFICIAL', reasons: [...new Set(reasons)] };
  return { status: 'OFFICIAL', designationId: designation.id, inputsHash: result.inputsHash, rows: result.rows };
}
