import { describe, it, check, syntheticTariff } from '@foret/testing';
import { evaluateTreeVolume, runTariffTests, selectTariff, tariffActivationIssues, validateTariffStructure } from '@foret/volume-tariff';

const codes = (xs: { code: string }[]) => xs.map((x) => x.code);

describe('volume-tariff — architecture sans tarif réel', () => {
  it('T01 tarif synthétique valide', () => check({ id: 'T01', title: 'Tarif synthétique : aucune anomalie d’activation', input: 'SYNTHETIC_TEST_ONLY', expected: [], obtained: codes(tariffActivationIssues(syntheticTariff())) }));
  it('T02 domaine de validité absent', () =>
    check({ id: 'T02', title: 'Variable sans domaine de validité', input: { validityDomain: {} }, expected: ['TARIFF_DOMAIN_MISSING'], obtained: codes(validateTariffStructure(syntheticTariff({ validityDomain: {} }))) }));
  it('T03 unité de sortie non volumique', () =>
    check({ id: 'T03', title: 'Sortie en m² refusée', input: { output: 'm2' }, expected: ['TARIFF_OUTPUT_UNIT'], obtained: codes(validateTariffStructure(syntheticTariff({ output: { unit: 'm2', volumeKind: 'synthetic' } }))) }));
  it('T04 formule avec variable non déclarée', () =>
    check({ id: 'T04', title: 'Formule utilisant h non déclaré', input: { formula: 'h' }, expected: ['EXPR_UNBOUND_VARIABLE'], obtained: codes(validateTariffStructure(syntheticTariff({ formula: { var: 'h' } }))) }));
  it('T05 test fourni en échec', () => {
    const t = syntheticTariff({ tests: [{ inputs: { d: 20 }, expected: 0.5, tolerance: 1e-9 }] });
    check({ id: 'T05', title: 'Test attendu 0,5, obtenu 0,4 : activation refusée', input: t.tests, expected: { pass: false, obtained: 0.4, activation: ['TARIFF_TEST_FAILED'] }, obtained: { pass: runTariffTests(t)[0]?.pass, obtained: runTariffTests(t)[0]?.obtained, activation: codes(tariffActivationIssues(t)) } });
  });
  it('T06 sans source ni test', () =>
    check({ id: 'T06', title: 'Activation refusée sans source ni test', input: { sourceRef: null, tests: [] }, expected: ['TARIFF_SOURCE_MISSING', 'TARIFF_TESTS_MISSING'], obtained: codes(tariffActivationIssues(syntheticTariff({ sourceRef: null, tests: [] }))) }));
  it('T07 sélection sans tarif', () =>
    check({ id: 'T07', title: 'Liste vide : NO_ACTIVE_TARIFF', input: { tariffs: [] }, expected: 'NO_ACTIVE_TARIFF', obtained: selectTariff([], { speciesCode: 'quercus_petraea', regionCode: null }).status }));
  it('T08 hauteur manquante', () => {
    const t = syntheticTariff({ requiredInputs: [{ name: 'd', source: 'tree.dbh_cm', unit: 'cm' }, { name: 'h', source: 'tree.height_m', unit: 'm' }], validityDomain: { d: { min: 10, max: 80 }, h: { min: 5, max: 50 } } });
    check({ id: 'T08', title: 'Tarif à deux entrées, hauteur absente : MISSING_INPUT', input: { dbhCm: 30, heightM: null }, expected: { status: 'MISSING_INPUT', inputs: ['h'] }, obtained: evaluateTreeVolume(t, { dbhCm: 30, heightM: null }) });
  });
  it('T09 conversion d’unité d’entrée', () => {
    const t = syntheticTariff({ requiredInputs: [{ name: 'd', source: 'tree.dbh_cm', unit: 'm' }], validityDomain: { d: { min: 0.1, max: 0.8 } }, formula: { var: 'd' }, tests: [{ inputs: { d: 0.3 }, expected: 0.3, tolerance: 1e-12 }] });
    check({ id: 'T09', title: 'Diamètre 30 cm fourni à une formule en m : 0,3', input: { dbhCm: 30, unitéFormule: 'm' }, expected: { status: 'OK', volumeM3: 0.3 }, obtained: evaluateTreeVolume(t, { dbhCm: 30 }), compare: { kind: 'close', relTol: 1e-12 } });
  });
});
