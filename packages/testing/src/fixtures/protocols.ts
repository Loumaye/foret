import type { SourceRef } from '@foret/core-types';
import type { EstimatorDefinition, InventoryProtocolVersion, PlotDesign, SamplingMethod } from '@foret/inventory-protocol';
import { FORMULA_FOR_METHOD } from '@foret/inventory-protocol';

/**
 * PROTOCOLES SYNTHÉTIQUES DE TEST.
 * Toutes les valeurs (surfaces, rayons, BAF, classes, définitions de Hdom)
 * sont choisies pour faciliter le calcul à la main. Elles n'ont aucune valeur
 * sylvicole ni réglementaire et ne doivent jamais être chargées en base.
 */
export const SYNTHETIC_SOURCE: SourceRef = { kind: 'fixture_synthetic', ref: 'FIXTURE-SYNTHETIC', label: 'Donnée de test synthétique' };

const BORDERLINE_FOR: Record<SamplingMethod, InventoryProtocolVersion['borderlineTreeRule']['mode']> = {
  full_census: 'not_applicable',
  typological: 'not_applicable',
  fixed_area_plot: 'include',
  concentric_plot: 'include',
  relascope: 'include',
  custom: 'include',
};

/** Estimateurs SYNTHÉTIQUES déclarés explicitement (aucun n'est appliqué par défaut par le moteur). */
export const EST_CENSUS: EstimatorDefinition = {
  code: 'EST_SYNTH_CENSUS', version: 1, kind: 'census', weighting: 'none', emptyPlots: 'not_applicable',
  nEstimator: 'census_total', gEstimator: 'census_total', distributionEstimator: 'census_total', standardError: 'none',
  finitePopulationCorrection: { applied: false }, stratification: { kind: 'none' }, sourceRef: SYNTHETIC_SOURCE,
};
export const EST_MEAN_PER_PLOT: EstimatorDefinition = {
  code: 'EST_SYNTH_MPP', version: 1, kind: 'mean_per_plot', weighting: 'equal_plots', emptyPlots: 'include_as_zero',
  nEstimator: 'mean_of_plot_values', gEstimator: 'mean_of_plot_values', distributionEstimator: 'mean_of_plot_values', standardError: 'srs_between_plots',
  finitePopulationCorrection: { applied: false }, stratification: { kind: 'none' }, sourceRef: SYNTHETIC_SOURCE,
};
export const EST_TYPOLOGY: EstimatorDefinition = {
  code: 'EST_SYNTH_TYPO', version: 1, kind: 'typology_assignment', weighting: 'none', emptyPlots: 'not_applicable',
  nEstimator: 'from_typology', gEstimator: 'from_typology', distributionEstimator: 'from_typology', standardError: 'none',
  finitePopulationCorrection: { applied: false }, stratification: { kind: 'none' }, sourceRef: SYNTHETIC_SOURCE,
};
const ESTIMATOR_FOR: Record<SamplingMethod, EstimatorDefinition> = {
  full_census: EST_CENSUS,
  typological: EST_TYPOLOGY,
  fixed_area_plot: EST_MEAN_PER_PLOT,
  concentric_plot: EST_MEAN_PER_PLOT,
  relascope: EST_MEAN_PER_PLOT,
  custom: EST_MEAN_PER_PLOT,
};

export function syntheticProtocol(method: SamplingMethod, plotDesign: PlotDesign, overrides: Partial<InventoryProtocolVersion> = {}): InventoryProtocolVersion {
  return {
    id: `proto-${method}-v1`,
    protocolId: `proto-${method}`,
    version: 1,
    status: 'ACTIVE',
    samplingMethod: method,
    plotDesign,
    placementRules: { pattern: 'systematic_grid', description: 'Synthétique' },
    slopeCorrection: 'none',
    borderlineTreeRule: { mode: BORDERLINE_FOR[method] },
    minDbhCm: null,
    dbhClasses: null,
    heightMeasurement: { mode: 'none' },
    hdomDefinition: null,
    speciesRecorded: { mode: 'all' },
    qualityCriteria: [],
    healthCriteria: [],
    expansionFormula: { id: FORMULA_FOR_METHOD[method], version: 1 },
    estimator: ESTIMATOR_FOR[method],
    sourceRef: SYNTHETIC_SOURCE,
    ...overrides,
  };
}

export const P_FULL = syntheticProtocol('full_census', { kind: 'full_census' });
/** Placette de 500 m² : facteur d'expansion 20 tiges/ha. */
export const P_FIXED_500 = syntheticProtocol('fixed_area_plot', { kind: 'fixed_area_plot', areaM2: 500 });
/** Placette définie par un rayon de 10 m. */
export const P_FIXED_R10 = syntheticProtocol('fixed_area_plot', { kind: 'fixed_area_plot', radiusM: 10 });
/** Deux anneaux : [0 ; 30[ cm sur 5 m, [30 ; ∞[ cm sur 10 m. */
export const P_CONCENTRIC = syntheticProtocol('concentric_plot', {
  kind: 'concentric_plot',
  rings: [
    { radiusM: 5, dbhMinCm: 7.5, dbhMaxCm: 30 },
    { radiusM: 10, dbhMinCm: 30, dbhMaxCm: null },
  ],
});
/** Relascope BAF 1 m²/ha. */
export const P_RELASCOPE = syntheticProtocol('relascope', { kind: 'relascope', bafM2Ha: 1 });
export const P_RELASCOPE_DISTANCE = syntheticProtocol('relascope', { kind: 'relascope', bafM2Ha: 4 }, { borderlineTreeRule: { mode: 'distance_check' } });
export const P_TYPO = syntheticProtocol('typological', { kind: 'typological', typologyVersionId: 'typo-synth-v1' });
/** Protocole personnalisé : EF = 10 000 / surface déclarée par placette (m²). */
export const P_CUSTOM = syntheticProtocol(
  'custom',
  { kind: 'custom', description: 'EF = 10000 / plot_area_m2 (synthétique)' },
  {
    customExpansion: {
      expression: { fn: 'div', args: [{ literal: 10000 }, { var: 'plot_area_m2' }] },
      variables: [{ name: 'plot_area_m2', source: { scope: 'plot_param', key: 'plot_area_m2' }, unit: 'm2' }],
    },
  },
);
