#!/usr/bin/env python3
"""Relief de la forêt (lot PSG-G4) : altitudes, pentes et expositions sur l'emprise des parcelles cadastrales.

Deux temps, séparés pour que le calcul soit rejouable sans réseau :
  1. `fetch` : grille régulière de points sur l'emprise, altitudes demandées au service d'altimétrie de la Géoplateforme
     IGN (RGE ALTI®, ressource ign_rge_alti_wld), réponses brutes conservées (`grid.json`) ;
  2. `summarize` : pente et exposition par différences finies centrées sur la grille, statistiques des points situés
     dans les parcelles (géométries IGN API Carto cadastre).

Conventions (pas des seuils de gestion) : exposition = direction vers laquelle descend la pente, en 8 secteurs de 45°
centrés sur N, NE, E, SE, S, SO, O, NO ; pente en % = 100 × |gradient|. Une maille dont un voisin manque n'a ni pente
ni exposition.

  python tooling/psg/relief.py fetch --parcels DIR --step 25 --out grid.json
  python tooling/psg/relief.py summarize --parcels DIR --grid grid.json --out relief.json
"""
from __future__ import annotations

import argparse
import glob
import json
import math
import os
import sys
import time
import urllib.request

API = "https://data.geopf.fr/altimetrie/1.0/calcul/alti/rest/elevation.json"
RESOURCE = "ign_rge_alti_wld"
SECTORS = ["N", "NE", "E", "SE", "S", "SO", "O", "NO"]
NODATA = -99999.0   # valeur « pas de donnée » renvoyée par le service


def load_parcels(folder: str) -> dict[str, list]:
    """{'71426-0H-0004': [polygones [[anneau], …]]} depuis les fichiers parc_<insee>_<section>_<numero>.json."""
    out = {}
    for f in sorted(glob.glob(os.path.join(folder, "parc_*.json"))):
        _, insee, sec, num = os.path.basename(f)[:-5].split("_")
        feats = json.load(open(f, encoding="utf-8"))["features"]
        if len(feats) != 1:
            raise SystemExit(f"{f} : {len(feats)} géométries (1 attendue)")
        g = feats[0]["geometry"]
        out[f"{insee}-{sec}-{num}"] = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
    if not out:
        raise SystemExit(f"aucune parcelle dans {folder}")
    return out


def _in_ring(x: float, y: float, ring: list) -> bool:
    inside = False
    j = len(ring) - 1
    for i in range(len(ring)):
        xi, yi = ring[i]
        xj, yj = ring[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            inside = not inside
        j = i
    return inside


def in_polygons(x: float, y: float, polys: list) -> bool:
    return any(_in_ring(x, y, p[0]) and not any(_in_ring(x, y, h) for h in p[1:]) for p in polys)


def make_grid(parcels: dict[str, list], step_m: float) -> dict:
    xs = [pt[0] for ps in parcels.values() for p in ps for r in p for pt in r]
    ys = [pt[1] for ps in parcels.values() for p in ps for r in p for pt in r]
    lat0 = (min(ys) + max(ys)) / 2
    mx = 111320 * math.cos(math.radians(lat0))   # mètres par degré de longitude
    my = 110540                                  # mètres par degré de latitude
    dlon, dlat = step_m / mx, step_m / my
    x0, y0 = min(xs) - dlon, min(ys) - dlat     # une maille de marge pour les dérivées en bordure
    nx = int((max(xs) - x0) / dlon) + 2
    ny = int((max(ys) - y0) / dlat) + 2
    return {"x0": x0, "y0": y0, "dlon": dlon, "dlat": dlat, "nx": nx, "ny": ny, "step_m": step_m, "mx": mx, "my": my}


def fetch(parcels: dict[str, list], step_m: float, batch: int = 150) -> dict:
    g = make_grid(parcels, step_m)
    pts = [(g["x0"] + i * g["dlon"], g["y0"] + j * g["dlat"]) for j in range(g["ny"]) for i in range(g["nx"])]
    z: list[float] = []
    for k in range(0, len(pts), batch):
        chunk = pts[k:k + batch]
        url = (f"{API}?lon={'|'.join(f'{p[0]:.7f}' for p in chunk)}&lat={'|'.join(f'{p[1]:.7f}' for p in chunk)}"
               f"&resource={RESOURCE}&zonly=true")
        for attempt in range(4):
            try:
                with urllib.request.urlopen(url, timeout=60) as r:
                    vals = json.load(r)["elevations"]
                break
            except Exception as e:  # noqa: BLE001 — réseau : 4 essais espacés
                if attempt == 3:
                    raise SystemExit(f"service d'altimétrie : {e}")
                time.sleep(2 * (attempt + 1))
        if len(vals) != len(chunk):
            raise SystemExit("service d'altimétrie : nombre de valeurs inattendu")
        z.extend(float(v) for v in vals)
    g.update({"z": z, "source": {"service": API, "resource": RESOURCE, "fetched": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())}})
    return g


def summarize(parcels: dict[str, list], g: dict) -> dict:
    nx, ny, z = g["nx"], g["ny"], g["z"]

    def at(i: int, j: int) -> float | None:
        if 0 <= i < nx and 0 <= j < ny:
            v = z[j * nx + i]
            return None if v <= NODATA + 1 else v
        return None

    step = g["step_m"]
    per: dict[str, dict] = {}
    allpts = []
    for code, polys in parcels.items():
        pts = []
        for j in range(ny):
            for i in range(nx):
                x, y = g["x0"] + i * g["dlon"], g["y0"] + j * g["dlat"]
                if not in_polygons(x, y, polys):
                    continue
                h = at(i, j)
                if h is None:
                    continue
                e, w, n, s = at(i + 1, j), at(i - 1, j), at(i, j + 1), at(i, j - 1)
                slope = aspect = None
                if None not in (e, w, n, s):
                    dzdx = (e - w) / (2 * step)
                    dzdy = (n - s) / (2 * step)
                    grad = math.hypot(dzdx, dzdy)
                    slope = 100 * grad
                    if grad > 0:
                        # direction de descente : opposée au gradient ; azimut depuis le nord, sens horaire
                        aspect = (math.degrees(math.atan2(-dzdx, -dzdy)) + 360) % 360
                pts.append((h, slope, aspect))
        per[code] = _stats(pts)
        allpts.extend(pts)
    return {"step_m": step, "parcels": per, "all": _stats(allpts), "source": g.get("source", {})}


def _stats(pts: list[tuple]) -> dict:
    if not pts:
        return {"n_points": 0}
    hs = [p[0] for p in pts]
    sl = [p[1] for p in pts if p[1] is not None]
    asp = [p[2] for p in pts if p[2] is not None]
    sect = {s: 0 for s in SECTORS}
    for a in asp:
        sect[SECTORS[int(((a + 22.5) % 360) // 45)]] += 1
    return {"n_points": len(pts), "alt_min": min(hs), "alt_max": max(hs), "alt_mean": sum(hs) / len(hs),
            "slope_mean_pct": (sum(sl) / len(sl)) if sl else None, "slope_max_pct": max(sl) if sl else None,
            "n_aspect": len(asp), "aspect_counts": sect}


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("action", choices=["fetch", "summarize"])
    ap.add_argument("--parcels", required=True)
    ap.add_argument("--grid")
    ap.add_argument("--step", type=float, default=25.0)
    ap.add_argument("--out", required=True)
    a = ap.parse_args(argv)
    parcels = load_parcels(a.parcels)
    if a.action == "fetch":
        res = fetch(parcels, a.step)
        print(f"{len(res['z'])} points, maille {a.step} m")
    else:
        res = summarize(parcels, json.load(open(a.grid, encoding="utf-8")))
        al = res["all"]
        print(f"{al['n_points']} points dans les parcelles ; altitude {al['alt_min']:.0f}–{al['alt_max']:.0f} m, moyenne {al['alt_mean']:.0f} m")
    json.dump(res, open(a.out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
