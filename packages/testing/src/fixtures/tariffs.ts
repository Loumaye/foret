import type { VolumeTariffVersion } from '@foret/volume-tariff';
import { SYNTHETIC_SOURCE } from './protocols.ts';

/**
 * TARIF SYNTHÉTIQUE DE TEST — n'est pas un tarif de cubage.
 * v (m³) = d² / 1000, d en cm : choisi pour un calcul à la main trivial.
 */
export function syntheticTariff(overrides: Partial<VolumeTariffVersion> = {}): VolumeTariffVersion {
  return {
    id: 'tariff-SYNTHETIC_TEST_ONLY',
    tariffId: 'SYNTHETIC_TEST_ONLY',
    version: 1,
    status: 'ACTIVE',
    requiredInputs: [{ name: 'd', source: 'tree.dbh_cm', unit: 'cm' }],
    formula: { fn: 'div', args: [{ fn: 'mul', args: [{ var: 'd' }, { var: 'd' }] }, { literal: 1000 }] },
    output: { unit: 'm3', volumeKind: 'synthetic' },
    validityDomain: { d: { min: 10, max: 80 } },
    speciesScope: ['quercus_petraea'],
    geographicScope: { kind: 'national' },
    sourceRef: SYNTHETIC_SOURCE,
    tests: [{ inputs: { d: 20 }, expected: 0.4, tolerance: 1e-12 }],
    ...overrides,
  };
}
