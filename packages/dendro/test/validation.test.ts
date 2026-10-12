import { describe, it, check, P_FIXED_500, P_FULL, P_RELASCOPE_DISTANCE } from '@foret/testing';
import { computeInventoryUnit } from '@foret/dendro';
import { TEST_SPECIES } from '@foret/testing';
import { OAK, blockingCodes, plot, runFull, runPlots, tree } from './helpers.ts';

describe('Données invalides', () => {
  const cases: [string, string, unknown, () => ReturnType<typeof runFull>, string][] = [
    ['D29', 'Diamètre négatif', { dbhCm: -5 }, () => runFull(P_FULL, 1, [tree(OAK, -5)]), 'DBH_INVALID'],
    ['D30', 'Diamètre NaN', { dbhCm: 'NaN' }, () => runFull(P_FULL, 1, [tree(OAK, Number.NaN)]), 'DBH_INVALID'],
    ['D31', 'Essence inconnue du référentiel', { speciesCode: 'arbre_imaginaire' }, () => runFull(P_FULL, 1, [tree('arbre_imaginaire', 30)]), 'SPECIES_UNKNOWN'],
    ['D32', 'Identifiant d’arbre dupliqué', { ids: ['x', 'x'] }, () => runFull(P_FULL, 1, [{ id: 'x', speciesCode: OAK, dbhCm: 20 }, { id: 'x', speciesCode: OAK, dbhCm: 25 }]), 'TREE_ID_DUPLICATE'],
    ['D33', 'Hauteur nulle', { heightM: 0 }, () => runFull(P_FULL, 1, [tree(OAK, 30, { heightM: 0 })]), 'HEIGHT_INVALID'],
    ['D34', 'Surface inventoriée nulle', { inventoriedAreaHa: 0 }, () => runFull(P_FULL, 0, [tree(OAK, 30)]), 'INVENTORIED_AREA_INVALID'],
    ['D35', 'Sous le seuil de recensement du protocole', { minDbhCm: 7.5, dbhCm: 5 }, () => runFull({ ...P_FULL, minDbhCm: 7.5 }, 1, [tree(OAK, 5)]), 'DBH_BELOW_CENSUS_THRESHOLD'],
    ['D36', 'Aucune placette', { plots: [] }, () => runPlots(P_FIXED_500, []), 'NO_PLOTS'],
    ['D37', 'Code qualité hors protocole', { qualityCode: 'Z' }, () => runFull(P_FULL, 1, [tree(OAK, 30, { qualityCode: 'Z' })]), 'QUALITY_CODE_UNKNOWN'],
    ['D38', 'Essence non relevée par le protocole', { speciesRecorded: ['fagus_sylvatica'], speciesCode: OAK }, () => runFull({ ...P_FULL, speciesRecorded: { mode: 'list', codes: ['fagus_sylvatica'] } }, 1, [tree(OAK, 30)]), 'SPECIES_NOT_IN_PROTOCOL'],
    ['D39', 'Placette dupliquée', { plots: ['A', 'A'] }, () => runPlots(P_FIXED_500, [plot('A', [tree(OAK, 20)]), plot('A', [tree(OAK, 25)])]), 'PLOT_ID_DUPLICATE'],
  ];
  for (const [id, title, input, run, code] of cases) {
    it(`${id} ${title}`, () => check({ id, title: `${title} : refus ${code}`, input, expected: { status: 'invalid', contains: true }, obtained: { status: run().status, contains: blockingCodes(run()).includes(code) } }));
  }
});

describe('Données manquantes', () => {
  const cases: [string, string, unknown, () => ReturnType<typeof runFull>, string][] = [
    ['D40', 'Diamètre absent', { dbhCm: null }, () => runFull(P_FULL, 1, [tree(OAK, null)]), 'DBH_MISSING'],
    ['D41', 'Essence absente', { speciesCode: null }, () => runFull(P_FULL, 1, [tree(null, 30)]), 'SPECIES_MISSING'],
    ['D42', 'Pente absente alors que le protocole corrige la surface', { slopeCorrection: 'projected_area_cosine', slopePct: null }, () => runPlots({ ...P_FIXED_500, slopeCorrection: 'projected_area_cosine' }, [plot('A', [tree(OAK, 30)])]), 'SLOPE_MISSING'],
    ['D43', 'Distance absente pour un arbre limite (contrôle de distance)', { borderline: true, distanceM: null }, () => runPlots(P_RELASCOPE_DISTANCE, [plot('A', [tree(OAK, 30, { borderline: true })])]), 'BORDERLINE_DISTANCE_MISSING'],
    ['D44', 'Inventaire en plein sans données', { fullCensus: null }, () => computeInventoryUnit({ inventoryUnitId: 'U', protocol: P_FULL, speciesCatalog: TEST_SPECIES }), 'FULL_CENSUS_DATA_MISSING'],
  ];
  for (const [id, title, input, run, code] of cases) {
    it(`${id} ${title}`, () => check({ id, title: `${title} : ${code}`, input, expected: { status: 'invalid', contains: true }, obtained: { status: run().status, contains: blockingCodes(run()).includes(code) } }));
  }
});
