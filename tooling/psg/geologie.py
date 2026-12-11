#!/usr/bin/env python3
"""Géologie de la forêt (lot PSG-G4b) : formations de la carte géologique harmonisée au 1/50 000 du BRGM (BD Charm-50)
recoupées par les parcelles cadastrales.

Bibliothèque standard seulement : lecture directe du shapefile (polygones, type 5) et de sa table dBASE.
Projection des parcelles (WGS 84 / RGF93 géographiques, API Carto IGN) en Lambert-93 par les formules de la projection
conique conforme de Lambert, avec les paramètres lus dans le fichier .prj de la couche (ellipsoïde GRS 1980, parallèles
44° et 49°, origine 3° E / 46,5° N, 700 000 / 6 600 000 m). RGF93 et WGS 84 sont confondus à l'échelle du 1/50 000.

Méthode de recoupement (convention de calcul) : points d'une grille régulière (pas en mètres) situés dans les parcelles ;
chaque point prend la formation du polygone BRGM qui le contient ; part de chaque formation = part des points.

  python tooling/psg/geologie.py --parcels DIR --layer .../GEO050K_HARM_071_S_FGEOL_2154 --step 10 --out geologie.json
"""
from __future__ import annotations

import argparse
import json
import math
import os
import struct
import sys

import relief  # chargement des parcelles et test point-dans-polygone


# ---------------------------------------------------------------- projection
def read_prj(path: str) -> dict:
    txt = open(path, encoding="ascii").read()

    def par(name: str) -> float:
        i = txt.index(f'PARAMETER["{name}",') + len(f'PARAMETER["{name}",')
        return float(txt[i:txt.index("]", i)])

    i = txt.index("SPHEROID[")
    a, inv_f = (float(v) for v in txt[i:txt.index("]", i)].split(",")[1:3])
    if "Lambert_Conformal_Conic" not in txt:
        raise SystemExit("projection de la couche non prise en charge (Lambert conique conforme attendue)")
    return {"a": a, "inv_f": inv_f, "x0": par("False_Easting"), "y0": par("False_Northing"), "lon0": par("Central_Meridian"),
            "lat1": par("Standard_Parallel_1"), "lat2": par("Standard_Parallel_2"), "lat0": par("Latitude_Of_Origin")}


class Lambert:
    """Conique conforme de Lambert sécante (formulation usuelle, ellipsoïde)."""

    def __init__(self, p: dict) -> None:
        f = 1 / p["inv_f"]
        self.e = math.sqrt(2 * f - f * f)
        self.a, self.x0, self.y0 = p["a"], p["x0"], p["y0"]
        self.lon0 = math.radians(p["lon0"])
        p1, p2, p0 = (math.radians(p[k]) for k in ("lat1", "lat2", "lat0"))
        m1, m2 = self._m(p1), self._m(p2)
        t0, t1, t2 = self._t(p0), self._t(p1), self._t(p2)
        self.n = (math.log(m1) - math.log(m2)) / (math.log(t1) - math.log(t2))
        self.F = m1 / (self.n * t1 ** self.n)
        self.r0 = self.a * self.F * t0 ** self.n

    def _m(self, phi: float) -> float:
        return math.cos(phi) / math.sqrt(1 - (self.e * math.sin(phi)) ** 2)

    def _t(self, phi: float) -> float:
        es = self.e * math.sin(phi)
        return math.tan(math.pi / 4 - phi / 2) / ((1 - es) / (1 + es)) ** (self.e / 2)

    def forward(self, lon: float, lat: float) -> tuple[float, float]:
        r = self.a * self.F * self._t(math.radians(lat)) ** self.n
        th = self.n * (math.radians(lon) - self.lon0)
        return self.x0 + r * math.sin(th), self.y0 + self.r0 - r * math.cos(th)

    def inverse(self, x: float, y: float) -> tuple[float, float]:
        """Inverse de `forward` (même formulation ; latitude par itération sur la latitude isométrique)."""
        dx, dy = x - self.x0, self.r0 - (y - self.y0)
        r = math.copysign(math.hypot(dx, dy), self.n)
        th = math.atan2(dx, dy) if self.n > 0 else math.atan2(-dx, -dy)
        t = (r / (self.a * self.F)) ** (1 / self.n)
        phi = math.pi / 2 - 2 * math.atan(t)
        for _ in range(20):
            es = self.e * math.sin(phi)
            nxt = math.pi / 2 - 2 * math.atan(t * ((1 - es) / (1 + es)) ** (self.e / 2))
            if abs(nxt - phi) < 1e-12:
                phi = nxt
                break
            phi = nxt
        return math.degrees(th / self.n + self.lon0), math.degrees(phi)


# ---------------------------------------------------------------- shapefile
def read_dbf(path: str, fields: list[str]) -> list[dict]:
    with open(path, "rb") as f:
        head = f.read(32)
        n, hlen, rlen = struct.unpack("<IHH", head[4:12])
        desc, off = [], 1
        while True:
            d = f.read(32)
            if d[0] == 0x0D:
                break
            name = d[:11].split(b"\0")[0].decode("ascii")
            desc.append((name, off, d[16]))
            off += d[16]
        f.seek(hlen)
        want = [x for x in desc if x[0] in fields]
        out = []
        for _ in range(n):
            rec = f.read(rlen)
            out.append({name: rec[o:o + ln].decode("cp1252").strip() for name, o, ln in want})
    return out


def read_shp_polygons(path: str, bbox: tuple[float, float, float, float]):
    """Rend [(index, [anneaux])] des polygones dont l'emprise recoupe bbox (xmin, ymin, xmax, ymax)."""
    out = []
    with open(path, "rb") as f:
        data = f.read()
    pos, idx = 100, 0
    while pos < len(data):
        _, clen = struct.unpack(">ii", data[pos:pos + 8])
        rec = data[pos + 8:pos + 8 + 2 * clen]
        pos += 8 + 2 * clen
        st = struct.unpack("<i", rec[:4])[0]
        if st == 5:
            xmin, ymin, xmax, ymax = struct.unpack("<4d", rec[4:36])
            if not (xmax < bbox[0] or xmin > bbox[2] or ymax < bbox[1] or ymin > bbox[3]):
                npart, npt = struct.unpack("<ii", rec[36:44])
                parts = list(struct.unpack(f"<{npart}i", rec[44:44 + 4 * npart])) + [npt]
                base = 44 + 4 * npart
                pts = struct.unpack(f"<{2 * npt}d", rec[base:base + 16 * npt])
                rings = [[(pts[2 * k], pts[2 * k + 1]) for k in range(parts[i], parts[i + 1])] for i in range(npart)]
                out.append((idx, rings))
        elif st != 0:
            raise SystemExit(f"type de géométrie {st} inattendu dans {path}")
        idx += 1
    return out


def in_rings_evenodd(x: float, y: float, rings: list) -> bool:
    """Règle pair-impair sur tous les anneaux (convention shapefile : trous = anneaux intérieurs)."""
    return sum(relief._in_ring(x, y, r) for r in rings) % 2 == 1


# ---------------------------------------------------------------- calcul
def summarize(parcels_wgs: dict[str, list], layer: str, step: float) -> dict:
    lam = Lambert(read_prj(layer + ".prj"))
    parcels = {c: [[[lam.forward(x, y) for x, y in r] for r in p] for p in ps] for c, ps in parcels_wgs.items()}
    xs = [pt[0] for ps in parcels.values() for p in ps for r in p for pt in r]
    ys = [pt[1] for ps in parcels.values() for p in ps for r in p for pt in r]
    bbox = (min(xs), min(ys), max(xs), max(ys))
    polys = read_shp_polygons(layer + ".shp", bbox)
    attrs = read_dbf(layer + ".dbf", ["NOTATION", "DESCR", "CARTE"])
    counts: dict[int, int] = {}
    per: dict[str, dict[int, int]] = {}
    nopoly = 0
    x = bbox[0] + step / 2
    while x < bbox[2]:
        y = bbox[1] + step / 2
        while y < bbox[3]:
            for code, ps in parcels.items():
                if relief.in_polygons(x, y, ps):
                    hit = next((i for i, rings in polys if in_rings_evenodd(x, y, rings)), None)
                    if hit is None:
                        nopoly += 1
                    else:
                        counts[hit] = counts.get(hit, 0) + 1
                        per.setdefault(code, {}).setdefault(hit, 0)
                        per[code][hit] += 1
                    break
            y += step
        x += step
    total = sum(counts.values()) + nopoly
    forms: dict[str, dict] = {}
    for i, n in counts.items():
        a = attrs[i]
        k = a["NOTATION"]
        fo = forms.setdefault(k, {"notation": k, "descr": a["DESCR"], "cartes": set(), "n": 0})
        fo["n"] += n
        fo["cartes"].add(a["CARTE"])
    lst = sorted(forms.values(), key=lambda f: -f["n"])
    for f in lst:
        f["share"] = f["n"] / total
        f["cartes"] = sorted(f["cartes"])
    return {"step_m": step, "n_points": total, "n_points_sans_formation": nopoly, "formations": lst,
            "parcels": {c: {attrs[i]["NOTATION"]: n for i, n in d.items()} for c, d in sorted(per.items())},
            "source": {"layer": os.path.basename(layer), "projection": read_prj(layer + ".prj")}}


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--parcels", required=True)
    ap.add_argument("--layer", required=True, help="chemin de la couche S_FGEOL sans extension")
    ap.add_argument("--step", type=float, default=10.0)
    ap.add_argument("--out", required=True)
    a = ap.parse_args(argv)
    res = summarize(relief.load_parcels(a.parcels), a.layer, a.step)
    for f in res["formations"]:
        print(f"{100 * f['share']:5.1f} %  {f['notation']:<12} {f['descr'][:110]}")
    json.dump(res, open(a.out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
