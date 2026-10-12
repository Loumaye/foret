/**
 * Arithmétique déterministe : somme compensée (Neumaier). Combinée à un tri
 * stable des entrées, elle garantit un résultat identique au bit près quel que
 * soit l'ordre de saisie.
 */
export function stableSum(values: readonly number[]): number {
  let sum = 0;
  let compensation = 0;
  for (const v of values) {
    const t = sum + v;
    if (Math.abs(sum) >= Math.abs(v)) {
      compensation += sum - t + v;
    } else {
      compensation += v - t + sum;
    }
    sum = t;
  }
  return sum + compensation;
}

export function compareStrings(a: string, b: string): number {
  return a < b ? -1 : a > b ? 1 : 0;
}
