import { issue, type Issue } from '@foret/core-types';
import type { EstimatorDefinition, EstimatorKind, SamplingMethod } from './types.ts';

/** Estimateurs implémentés par le moteur arbre par arbre (@foret/dendro). Les autres y sont refusés au calcul. */
export const IMPLEMENTED_ESTIMATORS: readonly EstimatorKind[] = ['census', 'mean_per_plot', 'typology_assignment'];

/**
 * Estimateurs implémentés par le moteur sur comptages agrégés (@foret/inventory-engine, étape 4C) :
 * - `mean_per_plot` : moyenne arithmétique des valeurs par placette (pondération égale) ;
 * - `area_weighted` : moyenne des densités pondérée par la surface des placettes,
 *   Σ a_i (y_i / a_i) / Σ a_i = Σ y_i / Σ a_i, c'est-à-dire l'estimateur par le rapport.
 * Chaque moteur déclare sa propre liste : un estimateur n'est jamais « implémenté » globalement.
 */
export const TALLY_ENGINE_ESTIMATORS: readonly EstimatorKind[] = ['mean_per_plot', 'area_weighted'];

/** Partie structurelle d'un estimateur (sans code, version ni source), seule pertinente pour le calcul. */
export type EstimatorStructure = Omit<EstimatorDefinition, 'code' | 'version' | 'sourceRef'>;

const COMPATIBLE: Readonly<Record<SamplingMethod, readonly EstimatorKind[]>> = {
  full_census: ['census'],
  fixed_area_plot: ['mean_per_plot', 'area_weighted', 'stratified', 'custom'],
  concentric_plot: ['mean_per_plot', 'area_weighted', 'stratified', 'custom'],
  relascope: ['mean_per_plot', 'area_weighted', 'stratified', 'custom'],
  custom: ['mean_per_plot', 'area_weighted', 'stratified', 'custom'],
  typological: ['typology_assignment'],
};

/**
 * Validation d'un estimateur dans le contexte d'une méthode d'échantillonnage.
 * Un estimateur absent, incompatible ou non implémenté rend le protocole inutilisable.
 */
export function validateEstimator(e: EstimatorDefinition | undefined, method: SamplingMethod, path = 'estimator', implemented: readonly EstimatorKind[] = IMPLEMENTED_ESTIMATORS): Issue[] {
  if (e === undefined || e === null) return [issue('ESTIMATOR_MISSING', 'blocking', 'Aucun estimateur défini : aucun estimateur n’est appliqué implicitement', path)];
  const out = validateEstimatorStructure(e, method, implemented, path);
  if (out.some((i) => i.code === 'ESTIMATOR_METHOD_MISMATCH' || i.code === 'ESTIMATOR_NOT_IMPLEMENTED')) return out;
  if (e.code.length === 0) out.unshift(issue('ESTIMATOR_CODE_MISSING', 'blocking', 'Code d’estimateur manquant', `${path}.code`));
  if (e.sourceRef.ref.length === 0) out.splice(e.code.length === 0 ? 1 : 0, 0, issue('ESTIMATOR_SOURCE_MISSING', 'blocking', 'Estimateur sans source de protocole', `${path}.sourceRef`));
  return out;
}

/**
 * Validation structurelle d'un estimateur dans le contexte d'une méthode d'échantillonnage et de la liste
 * des estimateurs implémentés par le moteur appelant. Un estimateur incompatible, non implémenté ou dont
 * les options contredisent son type rend le calcul impossible.
 */
export function validateEstimatorStructure(e: EstimatorStructure, method: SamplingMethod, implemented: readonly EstimatorKind[], path = 'estimator'): Issue[] {
  const out: Issue[] = [];
  const compatible = COMPATIBLE[method] as readonly EstimatorKind[] | undefined;
  if (compatible === undefined || !compatible.includes(e.kind)) {
    out.push(issue('ESTIMATOR_METHOD_MISMATCH', 'blocking', `Estimateur ${String(e.kind)} incompatible avec la méthode ${String(method)}`, `${path}.kind`));
    return out;
  }
  if (!implemented.includes(e.kind)) {
    out.push(issue('ESTIMATOR_NOT_IMPLEMENTED', 'blocking', `Estimateur ${e.kind} déclaré mais non implémenté par ce moteur : calcul refusé`, `${path}.kind`));
    return out;
  }
  if (e.finitePopulationCorrection?.applied !== false) {
    out.push(issue('ESTIMATOR_OPTION_NOT_IMPLEMENTED', 'blocking', 'Correction de population finie déclarée mais non implémentée', `${path}.finitePopulationCorrection`));
  }
  if (e.stratification?.kind !== 'none') {
    out.push(issue('ESTIMATOR_OPTION_NOT_IMPLEMENTED', 'blocking', 'Stratification déclarée mais non implémentée', `${path}.stratification`));
  }
  const expect = (field: keyof EstimatorStructure, allowed: readonly string[]) => {
    const v = String(e[field]);
    if (!allowed.includes(v)) out.push(issue('ESTIMATOR_OPTION_INCONSISTENT', 'blocking', `${String(field)} = ${v} incompatible avec l’estimateur ${e.kind} (attendu : ${allowed.join(' | ')})`, `${path}.${String(field)}`));
  };
  switch (e.kind) {
    case 'census':
      expect('weighting', ['none']);
      expect('emptyPlots', ['not_applicable']);
      expect('nEstimator', ['census_total']);
      expect('gEstimator', ['census_total']);
      expect('distributionEstimator', ['census_total']);
      expect('standardError', ['none']);
      break;
    case 'mean_per_plot':
      // Moyenne des placettes : pondération égale seulement. Une pondération par la surface n'est pas une
      // « moyenne par placette » : elle relève de `area_weighted` (non-régression X08, PE02).
      expect('weighting', ['equal_plots']);
      expect('emptyPlots', ['include_as_zero', 'exclude']);
      expect('nEstimator', ['mean_of_plot_values']);
      expect('gEstimator', ['mean_of_plot_values']);
      expect('distributionEstimator', ['mean_of_plot_values']);
      expect('standardError', ['none', 'srs_between_plots']);
      break;
    case 'area_weighted':
      // Moyenne pondérée par la surface = estimateur par le rapport Σy/Σa.
      expect('weighting', ['plot_area']);
      expect('emptyPlots', ['include_as_zero']);
      expect('nEstimator', ['ratio_estimator']);
      expect('gEstimator', ['ratio_estimator']);
      expect('distributionEstimator', ['ratio_estimator']);
      expect('standardError', ['none', 'srs_between_plots']);
      break;
    case 'typology_assignment':
      expect('weighting', ['none']);
      expect('emptyPlots', ['not_applicable']);
      expect('nEstimator', ['from_typology']);
      expect('gEstimator', ['from_typology']);
      expect('distributionEstimator', ['from_typology']);
      expect('standardError', ['none']);
      break;
    default:
      break;
  }
  return out;
}

export function estimatorTag(e: EstimatorDefinition): string {
  return `${e.kind}:${e.code}@${e.version}`;
}
