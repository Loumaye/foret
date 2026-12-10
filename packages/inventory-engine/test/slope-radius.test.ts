import { describe, it, check } from '@foret/testing';
import { ovalAlongSlopeRadiusM, radiusForAreaM, slopeCorrectedRadiusM, slopeRadiusTable } from '@foret/inventory-engine';

const close = { kind: 'close', relTol: 1e-12 } as const;

describe('Rayon de placette à tendre selon la pente (R / √cos θ)', () => {
  it('SR01 valeurs recalculées à la main', () => {
    // 17,84 / √cos(atan p), calculé indépendamment (Python : 17.84 / math.sqrt(math.cos(math.atan(p))))
    check({ id: 'SR01', title: '17,84 m à plat → 17,8844 m à 10 %, 18,0158 m à 20 %, 18,8635 m à 50 %, 21,2155 m à 100 %', input: [0, 10, 20, 50, 100],
      expected: [17.84, 17.884433718967486, 18.015784772833605, 18.863503339779662, 21.21545493164854],
      obtained: [0, 10, 20, 50, 100].map((p) => slopeCorrectedRadiusM(17.84, p)), compare: close });
  });
  it('SR02 surface à plat conservée', () => {
    const got = [5, 15, 35, 80].map((p) => { const r = slopeCorrectedRadiusM(17.84, p); return Math.PI * r * r * Math.cos(Math.atan(p / 100)); });
    check({ id: 'SR02', title: 'π R′² cos θ = π × 17,84² (999,8609 m²) quelle que soit la pente', input: [5, 15, 35, 80], expected: [1, 1, 1, 1].map(() => Math.PI * 17.84 ** 2), obtained: got, compare: close });
  });
  it('SR03 rayon d’une surface', () => {
    check({ id: 'SR03', title: '10 ares à plat : √(1 000 / π) = 17,8412 m (17,84 m arrondi)', input: 0.1, expected: 17.841241161527712, obtained: radiusForAreaM(0.1), compare: close });
  });
  it('SR04 refus', () => {
    const refused = (f: () => unknown) => { try { f(); return false; } catch { return true; } };
    check({ id: 'SR04', title: 'Rayon nul ou négatif, pente négative, NaN, surface nulle, pas nul : refusés (aucune valeur par défaut)', input: 'cas invalides',
      expected: [true, true, true, true, true, true], obtained: [refused(() => slopeCorrectedRadiusM(0, 10)), refused(() => slopeCorrectedRadiusM(17.84, -5)), refused(() => slopeCorrectedRadiusM(17.84, Number.NaN)),
        refused(() => radiusForAreaM(0)), refused(() => slopeRadiusTable(17.84, 0, 50, 0)), refused(() => slopeRadiusTable(17.84, 50, 0, 5))] });
  });
  it('SR05 table', () => {
    const t = slopeRadiusTable(17.84, 0, 100, 5);
    check({ id: 'SR05', title: 'Table 0 → 100 % par pas de 5 : 21 lignes, croissante, bornes 17,84 et 21,2155', input: { from: 0, to: 100, step: 5 },
      expected: [21, true, 17.84, 21.21545493164854], obtained: [t.length, t.every((x, i) => i === 0 || x.radiusM > t[i - 1]!.radiusM), t[0]!.radiusM, t[20]!.radiusM], compare: close });
  });
  it('SR06 placette ovale : longueur dans le sens de la pente', () => {
    // Python : 17.84 * math.sqrt(1 + p * p)
    check({ id: 'SR06', title: 'Ovale à 10 ares au sol : 17,84 m en travers ; dans la pente 17,9290 m à 10 %, 18,1933 m à 20 %, 19,9457 m à 50 %, 25,2296 m à 100 %', input: [0, 10, 20, 50, 100],
      expected: [17.84, 17.928978108079665, 18.193301624499057, 19.945726359298124, 25.229569952736018], obtained: [0, 10, 20, 50, 100].map((p) => ovalAlongSlopeRadiusM(17.84, p)), compare: close });
    const got = [5, 15, 35, 80].map((p) => Math.PI * 17.84 * ovalAlongSlopeRadiusM(17.84, p) * Math.cos(Math.atan(p / 100)));
    check({ id: 'SR07', title: 'π R L cos θ = π × 17,84² quelle que soit la pente ; table « ovale » : 18 m à 30 % → 18,7926 m ; refus d’une pente négative', input: [5, 15, 35, 80],
      expected: [...[1, 1, 1, 1].map(() => Math.PI * 17.84 ** 2), 18.792551716038993, true],
      obtained: [...got, slopeRadiusTable(18, 30, 30, 5, 'oval')[0]!.radiusM, (() => { try { ovalAlongSlopeRadiusM(18, -1); return false; } catch { return true; } })()], compare: close });
  });
});
