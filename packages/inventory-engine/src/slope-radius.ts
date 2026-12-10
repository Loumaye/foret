/**
 * Rayon de placette circulaire à tendre le long du sol selon la pente (demande de l'utilisateur, 2026-12-10).
 * Identité géométrique : un cercle de rayon R' tendu sur une pente plane d'angle θ = atan(pente/100) se projette à plat
 * en une ellipse d'aire π R'² cos θ. Pour couvrir à plat la surface visée π R², il faut R' = R / √cos θ = R (1 + p²)^¼,
 * p = pente/100 (formule de référence, cf. docs/step-5/4C_D3_DECISIONS_COMBES.md). Aucun seuil de pente n'est imposé.
 */

/** Rayon (m) à tendre le long du sol pour couvrir à plat un cercle de rayon `radiusM` sur une pente de `slopePct` %. */
export function slopeCorrectedRadiusM(radiusM: number, slopePct: number): number {
  if (!(Number.isFinite(radiusM) && radiusM > 0)) throw new Error(`Rayon invalide : ${radiusM}`);
  if (!(Number.isFinite(slopePct) && slopePct >= 0)) throw new Error(`Pente invalide : ${slopePct}`);
  const p = slopePct / 100;
  return radiusM * Math.pow(1 + p * p, 0.25);
}

/** Rayon (m) d'une placette circulaire de surface `areaHa` à plat : √(surface / π). */
export function radiusForAreaM(areaHa: number): number {
  if (!(Number.isFinite(areaHa) && areaHa > 0)) throw new Error(`Surface invalide : ${areaHa}`);
  return Math.sqrt((areaHa * 10000) / Math.PI);
}

/** Longueur (m) à tendre le long du sol dans le sens de la pente seulement (placette ovale, rayon `radiusM` inchangé en
 *  travers de la pente), pour couvrir à plat la surface visée π R² : L = R / cos θ = R √(1 + p²). Identité géométrique :
 *  l'ovale se projette à plat en une ellipse de demi-axes R et L cos θ, d'aire π R L cos θ = π R². */
export function ovalAlongSlopeRadiusM(radiusM: number, slopePct: number): number {
  if (!(Number.isFinite(radiusM) && radiusM > 0)) throw new Error(`Rayon invalide : ${radiusM}`);
  if (!(Number.isFinite(slopePct) && slopePct >= 0)) throw new Error(`Pente invalide : ${slopePct}`);
  const p = slopePct / 100;
  return radiusM * Math.sqrt(1 + p * p);
}

/** Table pente → rayon à tendre (pentes en %, de `fromPct` à `toPct` par pas de `stepPct`) ; `mode` : 'circle'
 *  (cercle rallongé dans toutes les directions, R / √cos θ) ou 'oval' (allongement dans le sens de la pente seulement). */
export function slopeRadiusTable(radiusM: number, fromPct: number, toPct: number, stepPct: number, mode: 'circle' | 'oval' = 'circle'): { slopePct: number; radiusM: number }[] {
  if (!(stepPct > 0) || !(toPct >= fromPct)) throw new Error('Plage de pentes invalide');
  const out: { slopePct: number; radiusM: number }[] = [];
  for (let i = 0; fromPct + i * stepPct <= toPct + 1e-9; i++) {
    const s = Math.round((fromPct + i * stepPct) * 1e6) / 1e6;
    out.push({ slopePct: s, radiusM: mode === 'oval' ? ovalAlongSlopeRadiusM(radiusM, s) : slopeCorrectedRadiusM(radiusM, s) });
  }
  return out;
}
