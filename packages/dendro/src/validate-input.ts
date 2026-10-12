import { issue, isFiniteNumber, type Issue } from '@foret/core-types';
import type { InventoryProtocolVersion } from '@foret/inventory-protocol';
import type { InventoryUnitInput, PlotRecord, TreeRecord } from './types.ts';

const PLOT_METHODS = new Set(['fixed_area_plot', 'concentric_plot', 'relascope', 'custom']);

function validateTree(t: TreeRecord, path: string, input: InventoryUnitInput, seen: Set<string>): Issue[] {
  const p = input.protocol;
  const out: Issue[] = [];
  if (t.id.length === 0) out.push(issue('TREE_ID_MISSING', 'blocking', 'Identifiant d’arbre manquant', path));
  else if (seen.has(t.id)) out.push(issue('TREE_ID_DUPLICATE', 'blocking', `Identifiant d’arbre dupliqué : ${t.id}`, path));
  seen.add(t.id);

  if (t.speciesCode === null || t.speciesCode.length === 0) {
    out.push(issue('SPECIES_MISSING', 'blocking', 'Essence non renseignée', `${path}.speciesCode`));
  } else if (!input.speciesCatalog.has(t.speciesCode)) {
    out.push(issue('SPECIES_UNKNOWN', 'blocking', `Essence inconnue du référentiel : ${t.speciesCode}`, `${path}.speciesCode`));
  } else if (p.speciesRecorded.mode === 'list' && !p.speciesRecorded.codes.includes(t.speciesCode)) {
    out.push(issue('SPECIES_NOT_IN_PROTOCOL', 'blocking', `Essence non relevée par ce protocole : ${t.speciesCode}`, `${path}.speciesCode`));
  }

  if (t.dbhCm === null) {
    out.push(issue('DBH_MISSING', 'blocking', 'Diamètre manquant', `${path}.dbhCm`));
  } else if (!isFiniteNumber(t.dbhCm) || t.dbhCm <= 0) {
    out.push(issue('DBH_INVALID', 'blocking', `Diamètre invalide : ${String(t.dbhCm)}`, `${path}.dbhCm`));
  } else if (p.minDbhCm !== null && t.dbhCm < p.minDbhCm) {
    out.push(issue('DBH_BELOW_CENSUS_THRESHOLD', 'blocking', `Diamètre ${t.dbhCm} cm sous le seuil de recensement du protocole (${p.minDbhCm} cm)`, `${path}.dbhCm`));
  }

  if (t.heightM !== undefined && t.heightM !== null && (!isFiniteNumber(t.heightM) || t.heightM <= 0)) {
    out.push(issue('HEIGHT_INVALID', 'blocking', `Hauteur invalide : ${String(t.heightM)}`, `${path}.heightM`));
  }
  if (t.borderline === true && p.borderlineTreeRule.mode === 'distance_check') {
    if (t.distanceM === undefined || t.distanceM === null) {
      out.push(issue('BORDERLINE_DISTANCE_MISSING', 'blocking', 'Arbre limite sans distance mesurée (protocole à contrôle de distance)', `${path}.distanceM`));
    } else if (!isFiniteNumber(t.distanceM) || t.distanceM < 0) {
      out.push(issue('BORDERLINE_DISTANCE_INVALID', 'blocking', 'Distance invalide', `${path}.distanceM`));
    }
  }
  if (t.qualityCode !== undefined && t.qualityCode !== null && !p.qualityCriteria.some((c) => c.code === t.qualityCode)) {
    out.push(issue('QUALITY_CODE_UNKNOWN', 'blocking', `Code qualité absent du protocole : ${t.qualityCode}`, `${path}.qualityCode`));
  }
  if (t.healthCode !== undefined && t.healthCode !== null && !p.healthCriteria.some((c) => c.code === t.healthCode)) {
    out.push(issue('HEALTH_CODE_UNKNOWN', 'blocking', `Code sanitaire absent du protocole : ${t.healthCode}`, `${path}.healthCode`));
  }
  if (p.plotDesign.kind === 'concentric_plot' && isFiniteNumber(t.dbhCm) && t.dbhCm > 0) {
    const dbh = t.dbhCm;
    const ring = p.plotDesign.rings.find((r) => dbh >= r.dbhMinCm && (r.dbhMaxCm === null || dbh < r.dbhMaxCm));
    if (ring === undefined) out.push(issue('DBH_OUTSIDE_RINGS', 'blocking', `Diamètre ${dbh} cm hors des classes des anneaux du protocole`, `${path}.dbhCm`));
  }
  return out;
}

function validatePlot(plot: PlotRecord, i: number, input: InventoryUnitInput, seenPlots: Set<string>, seenTrees: Set<string>): Issue[] {
  const p: InventoryProtocolVersion = input.protocol;
  const path = `plots[${i}]`;
  const out: Issue[] = [];
  if (plot.id.length === 0) out.push(issue('PLOT_ID_MISSING', 'blocking', 'Identifiant de placette manquant', path));
  else if (seenPlots.has(plot.id)) out.push(issue('PLOT_ID_DUPLICATE', 'blocking', `Placette dupliquée : ${plot.id}`, path));
  seenPlots.add(plot.id);
  if (p.slopeCorrection === 'projected_area_cosine') {
    if (plot.slopePct === undefined || plot.slopePct === null) out.push(issue('SLOPE_MISSING', 'blocking', 'Pente requise par la correction de surface du protocole', `${path}.slopePct`));
    else if (!isFiniteNumber(plot.slopePct) || plot.slopePct < 0) out.push(issue('SLOPE_INVALID', 'blocking', 'Pente invalide', `${path}.slopePct`));
  }
  if (p.samplingMethod === 'custom' && p.customExpansion !== undefined) {
    for (const v of p.customExpansion.variables) {
      if (v.source.scope === 'plot_param') {
        const val = plot.params?.[v.source.key];
        if (val === undefined || !isFiniteNumber(val)) out.push(issue('PLOT_PARAM_MISSING', 'blocking', `Paramètre de placette requis : ${v.source.key}`, `${path}.params.${v.source.key}`));
      }
      if (v.source.scope === 'plot' && (plot.slopePct === undefined || plot.slopePct === null || !isFiniteNumber(plot.slopePct))) {
        out.push(issue('SLOPE_MISSING', 'blocking', 'Pente requise par la formule du protocole', `${path}.slopePct`));
      }
      if (v.source.scope === 'tree' && v.source.field === 'heightM') {
        plot.trees.forEach((t, j) => {
          if (t.heightM === undefined || t.heightM === null) out.push(issue('HEIGHT_MISSING', 'blocking', 'Hauteur requise par la formule du protocole', `${path}.trees[${j}].heightM`));
        });
      }
    }
  }
  plot.trees.forEach((t, j) => out.push(...validateTree(t, `${path}.trees[${j}]`, input, seenTrees)));
  return out;
}

/** Contrôle complet des entrées. Toute anomalie bloquante empêche le calcul : pas de résultat partiel silencieux. */
export function validateInventoryInput(input: InventoryUnitInput): Issue[] {
  const method = input.protocol.samplingMethod;
  const out: Issue[] = [];
  if (method === 'full_census') {
    if (input.fullCensus === undefined) return [issue('FULL_CENSUS_DATA_MISSING', 'blocking', 'Inventaire en plein sans données', 'fullCensus')];
    if (input.plots !== undefined) out.push(issue('UNEXPECTED_PLOTS', 'blocking', 'Placettes fournies pour un inventaire en plein', 'plots'));
    const a = input.fullCensus.inventoriedAreaHa;
    if (!isFiniteNumber(a) || a <= 0) out.push(issue('INVENTORIED_AREA_INVALID', 'blocking', 'Surface inventoriée manquante ou invalide', 'fullCensus.inventoriedAreaHa'));
    const seen = new Set<string>();
    input.fullCensus.trees.forEach((t, j) => out.push(...validateTree(t, `fullCensus.trees[${j}]`, input, seen)));
    return out;
  }
  if (PLOT_METHODS.has(method)) {
    if (input.plots === undefined || input.plots.length === 0) return [issue('NO_PLOTS', 'blocking', 'Aucune placette fournie', 'plots')];
    if (input.fullCensus !== undefined) out.push(issue('UNEXPECTED_FULL_CENSUS', 'blocking', 'Données d’inventaire en plein fournies pour une méthode par placette', 'fullCensus'));
    const seenPlots = new Set<string>();
    const seenTrees = new Set<string>();
    input.plots.forEach((pl, i) => out.push(...validatePlot(pl, i, input, seenPlots, seenTrees)));
    return out;
  }
  // typological
  if (input.typology === undefined) return [issue('TYPOLOGY_ASSIGNMENT_MISSING', 'blocking', 'Aucun type attribué', 'typology')];
  if (input.plots !== undefined || input.fullCensus !== undefined) out.push(issue('UNEXPECTED_TREE_DATA', 'blocking', 'Inventaire typologique : pas de données d’arbres attendues', 'plots'));
  if (input.protocol.plotDesign.kind === 'typological' && input.typology.typologyVersionId !== input.protocol.plotDesign.typologyVersionId) {
    out.push(issue('TYPOLOGY_VERSION_MISMATCH', 'blocking', 'Le type attribué ne relève pas de la typologie du protocole', 'typology.typologyVersionId'));
  }
  if (input.typology.typologyStatus !== 'ACTIVE') out.push(issue('TYPOLOGY_NOT_ACTIVE', 'blocking', `Typologie au statut ${input.typology.typologyStatus}`, 'typology.typologyStatus'));
  if (input.typology.sourceRef.ref.length === 0) out.push(issue('TYPOLOGY_SOURCE_MISSING', 'blocking', 'Typologie sans source', 'typology.sourceRef'));
  return out;
}
