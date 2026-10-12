/**
 * Empreintes posées par la base (0035, inv.check_measurement_calculated_value), recalculées côté moteur pour la garde de
 * l'outil d'exécution : inputs_hash = sha256(inputs_snapshot::text) ; calculation_fingerprint = sha256({spec, inputs_hash,
 * context}::text). Le texte jsonb de PostgreSQL est reproduit par pgJsonbText (5D-C2c, réutilisé tel quel).
 */
import { pgJsonbSha256 } from '@foret/pedo-engine';
import type { MeasurementCalcInput, MeasurementCalculationKind, MeasurementMethodInput } from '@foret/inventory-protocol';

export const INPUT_SPEC = 'measurement-calc-input/1';
export const CONTEXT_SPEC = 'measurement-calc-context/1';
export const FINGERPRINT_SPEC = 'measurement-calc-fingerprint/1';

export function inputsSnapshot(kind: MeasurementCalculationKind, input: MeasurementCalcInput): Record<string, unknown> {
  return { spec: INPUT_SPEC, calculation_kind: kind, input };
}

export function inputsHash(snapshot: unknown): string {
  return pgJsonbSha256(snapshot);
}

export function calculationContext(method: MeasurementMethodInput, engine: { readonly name: string; readonly version: string },
                                   parameters: Readonly<Record<string, string>>): Record<string, unknown> {
  return {
    spec: CONTEXT_SPEC, method_version_id: method.id, method_code: method.method_code, method_version: method.method_version, method_kind: method.kind,
    method_content_status: method.content_status, method_lifecycle_status: method.lifecycle_status, engine_name: engine.name,
    engine_version: engine.version, parameters,
  };
}

export function calculationFingerprint(inputsHashHex: string, context: Record<string, unknown>): string {
  return pgJsonbSha256({ spec: FINGERPRINT_SPEC, inputs_hash: inputsHashHex, context });
}
