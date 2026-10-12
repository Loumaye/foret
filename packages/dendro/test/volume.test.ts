import { describe, it, check, P_FULL, syntheticTariff } from '@foret/testing';
import { BEECH, OAK, describeTrees, metric, runFull, tree } from './helpers.ts';

describe('Volume — aucun tarif réel', () => {
  const trees = [tree(OAK, 20), tree(OAK, 40)];
  const input = { surfaceHa: 0.5, arbres: describeTrees(trees) };
  it('D53 aucun tarif fourni', () =>
    check({ id: 'D53', title: 'Aucun tarif : NO_ACTIVE_TARIFF', input, expected: 'NOT_COMPUTABLE:NO_ACTIVE_TARIFF', obtained: metric(runFull(P_FULL, 0.5, trees), 'v_ha') }));
  it('D54 tarif synthétique appliqué', () =>
    check({
      id: 'D54',
      title: 'Tarif SYNTHÉTIQUE v = d²/1000 : V = 2·(0,4 + 1,6) = 4 m³/ha',
      input: { ...input, tarif: 'SYNTHETIC_TEST_ONLY' },
      expected: 4,
      obtained: metric(runFull(P_FULL, 0.5, trees, { volume: { tariffs: [syntheticTariff()], regionCode: null } }), 'v_ha'),
      compare: { kind: 'close', relTol: 1e-12 },
    }));
  it('D55 essence sans tarif', () => {
    const mixed = [tree(OAK, 20), tree(BEECH, 30)];
    const r = runFull(P_FULL, 1, mixed, { volume: { tariffs: [syntheticTariff()], regionCode: null } });
    check({ id: 'D55', title: 'Hêtre non couvert : NO_ACTIVE_TARIFF (pas de repli sur le tarif du chêne)', input: describeTrees(mixed), expected: { reason: 'NO_ACTIVE_TARIFF', missing: ['tariff.fagus_sylvatica'] }, obtained: r.status === 'computed' && r.metrics.v_ha.status === 'not_computable' ? { reason: r.metrics.v_ha.reason, missing: r.metrics.v_ha.missing } : r.status });
  });
  it('D56 hors domaine de validité', () => {
    const big = [tree(OAK, 90)];
    check({ id: 'D56', title: 'Arbre de 90 cm hors domaine [10;80] du tarif : refus d’extrapoler', input: describeTrees(big), expected: 'NOT_COMPUTABLE:TREE_OUT_OF_TARIFF_DOMAIN', obtained: metric(runFull(P_FULL, 1, big, { volume: { tariffs: [syntheticTariff()], regionCode: null } }), 'v_ha') });
  });
  it('D57 tarif DRAFT', () =>
    check({ id: 'D57', title: 'Tarif non ACTIVE ignoré', input: { status: 'DRAFT' }, expected: 'NOT_COMPUTABLE:NO_ACTIVE_TARIFF', obtained: metric(runFull(P_FULL, 0.5, trees, { volume: { tariffs: [syntheticTariff({ status: 'DRAFT' })], regionCode: null } }), 'v_ha') }));
  it('D58 tarif non sourcé', () =>
    check({ id: 'D58', title: 'Tarif ACTIVE sans source : inutilisable', input: { sourceRef: null }, expected: 'NOT_COMPUTABLE:NO_ACTIVE_TARIFF', obtained: metric(runFull(P_FULL, 0.5, trees, { volume: { tariffs: [syntheticTariff({ sourceRef: null })], regionCode: null } }), 'v_ha') }));
  it('D59 tarif régional hors zone', () =>
    check({
      id: 'D59',
      title: 'Tarif limité à la région R1, dossier en R2 : NO_ACTIVE_TARIFF',
      input: { tarif: 'regions=[R1]', dossier: 'R2' },
      expected: 'NOT_COMPUTABLE:NO_ACTIVE_TARIFF',
      obtained: metric(runFull(P_FULL, 0.5, trees, { volume: { tariffs: [syntheticTariff({ geographicScope: { kind: 'regions', codes: ['R1'] } })], regionCode: 'R2' } }), 'v_ha'),
    }));
  it('D60 deux tarifs candidats', () =>
    check({
      id: 'D60',
      title: 'Deux tarifs applicables : AMBIGUOUS_TARIFF, aucun choix implicite',
      input: { tarifs: 2 },
      expected: 'NOT_COMPUTABLE:AMBIGUOUS_TARIFF',
      obtained: metric(runFull(P_FULL, 0.5, trees, { volume: { tariffs: [syntheticTariff(), syntheticTariff({ id: 'tariff-B' })], regionCode: null } }), 'v_ha'),
    }));
});
