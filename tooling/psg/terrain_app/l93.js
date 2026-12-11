/* Conversion des coordonnées du GPS (latitude, longitude en degrés) en Lambert-93 (EPSG:2154), mètres.
 * Formules de l'IGN : latitude isométrique (ALG0001), constantes d'une projection conique conforme sécante (ALG0054),
 * projection directe (ALG0003) ; paramètres officiels du Lambert-93 : ellipsoïde GRS 80, parallèles 44° et 49° N,
 * origine 46°30' N, 3° E, X0 = 700 000 m, Y0 = 6 600 000 m.
 * Les coordonnées du GPS (WGS 84) sont prises comme RGF93 : l'écart entre les deux est inférieur au mètre en France,
 * bien en dessous de la précision d'un GPS de téléphone. Aucune autre correction. */
(function () {
  "use strict";
  const A = 6378137, F = 1 / 298.257222101, E = Math.sqrt(2 * F - F * F);
  const RAD = Math.PI / 180;
  const isoLat = (p) => Math.log(Math.tan(Math.PI / 4 + p / 2) * Math.pow((1 - E * Math.sin(p)) / (1 + E * Math.sin(p)), E / 2));   // ALG0001
  const gN = (p) => A / Math.sqrt(1 - E * E * Math.sin(p) * Math.sin(p));
  const P1 = 44 * RAD, P2 = 49 * RAD, P0 = 46.5 * RAD, LC = 3 * RAD, X0 = 700000, Y0 = 6600000;
  // ALG0054 : constantes
  const N = Math.log((gN(P2) * Math.cos(P2)) / (gN(P1) * Math.cos(P1))) / (isoLat(P1) - isoLat(P2));
  const C = (gN(P1) * Math.cos(P1) / N) * Math.exp(N * isoLat(P1));
  const XS = X0, YS = Y0 + C * Math.exp(-N * isoLat(P0));
  function toL93(lat, lon) {   // ALG0003
    const L = isoLat(lat * RAD), r = C * Math.exp(-N * L), g = N * (lon * RAD - LC);
    return [XS + r * Math.sin(g), YS - r * Math.cos(g)];
  }
  globalThis.L93 = { toL93, constants: { n: N, c: C, xs: XS, ys: YS } };
})();
