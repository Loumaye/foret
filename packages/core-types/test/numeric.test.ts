import { describe, it, check } from '@foret/testing';
import { stableSum } from '@foret/core-types';

describe('core-types — somme déterministe', () => {
  it('C01 somme compensée', () => {
    const input = [1e16, 1, -1e16];
    check({ id: 'C01', title: 'Somme compensée exacte là où la somme naïve perd 1', input, expected: { stable: 1, naive: 0 }, obtained: { stable: stableSum(input), naive: input.reduce((a, b) => a + b, 0) } });
  });
  it('C02 indépendance à l’ordre', () => {
    const base = [0.1, 0.2, 0.3, 1e-9, 12345.678, 3.14159, 2.71828, 1e8];
    const perms = [base, [...base].reverse(), [base[3], base[7], base[0], base[5], base[1], base[6], base[2], base[4]] as number[]];
    const sums = perms.map(stableSum);
    check({ id: 'C02', title: 'Même somme au bit près pour 3 ordres', input: perms, expected: [sums[0], sums[0], sums[0]], obtained: sums });
  });
});
