/**
 * Relations géométriques d'échantillonnage. Ce ne sont pas des règles
 * sylvicoles : ce sont des identités géométriques.
 */

/** Surface terrière individuelle (m²) d'un arbre de diamètre `dbhCm` (cm) : π d² / 4, d en m. */
export function basalAreaM2(dbhCm: number): number {
  const dM = dbhCm / 100;
  return (Math.PI * dM * dM) / 4;
}

export function circleAreaM2(radiusM: number): number {
  return Math.PI * radiusM * radiusM;
}

/**
 * Surface horizontale d'une placette circulaire délimitée avec des distances
 * mesurées le long d'une pente plane : la projection d'un cercle est une
 * ellipse d'aire π r² cos θ, θ = atan(pente/100).
 */
export function projectedAreaM2(slopeAreaM2: number, slopePct: number): number {
  return slopeAreaM2 * Math.cos(Math.atan(slopePct / 100));
}

/**
 * Distance limite (m) d'inclusion d'un arbre au relascope : R = d / (2 √BAF),
 * d en cm, BAF en m²/ha. Découle de BAF = 10 000 sin²(α/2) et R = d / (2 sin(α/2)).
 */
export function relascopeLimitingDistanceM(dbhCm: number, bafM2Ha: number): number {
  return dbhCm / (2 * Math.sqrt(bafM2Ha));
}
