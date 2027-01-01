#!/usr/bin/env python3
"""Hauteurs du couvert par unité de gestion (lot PSG-G10), d'après le modèle numérique de hauteur LiDAR HD de l'IGN.

Deux temps, séparés pour que le calcul soit rejouable sans réseau :
  1. `fetch` : emprise des unités (+ 30 m), grille calée sur celle des dalles IGN (pixels de 0,5 m, bords en x,25 / x,75) ;
     MNH demandé au WMS-R de la Géoplateforme (couche IGNF_LIDAR-HD_MNH_ELEVATION.ELEVATIONGRIDCOVERAGE.LAMB93, format
     image/x-bil;bits=32 : flottants 32 bits petit-boutistes, ligne 0 au nord) ; métadonnées des dalles (dates de vol,
     procédé de classement) lues au WFS IGNF_LIDAR-HD_METADONNEE:metadata ; réponses brutes conservées.
  2. `summarize` : chaque pixel est rattaché à l'unité dont le polygone contient son centre (premier polygone du fichier
     en cas de recouvrement, recouvrements comptés) ; statistiques par unité.

Statistiques (descriptives, aucun seuil de gestion) :
  - moyenne, centiles 10, 50 (médiane), 75 et 95 des hauteurs des pixels, interpolation linéaire entre rangs ;
  - « hauteur dominante approchée » : moyenne, sur les carrés de 10 m × 10 m (20 × 20 pixels, calés sur la grille) dont
    au moins 75 % des pixels sont dans l'unité, de la hauteur maximale du carré (un arbre par are, soit 100 par hectare,
    comme la hauteur dominante usuelle) ; non calculée si aucun carré n'est retenu ;
  - parts de la surface de l'unité sous 10 m, de 10 à 15 m et au-dessus de 15 m (classes de hauteur totale du formulaire
    de PSG, reprises telles quelles).

Entrée des unités : GeoJSON en Lambert-93 (EPSG:2154), propriété `unite` (« 1-T3 »), polygones ou multipolygones.

  python tooling/psg/hauteurs_lidar.py fetch --unites peuplements_L93.geojson --dir mnh-ign
  python tooling/psg/hauteurs_lidar.py summarize --unites peuplements_L93.geojson --dir mnh-ign --out hauteurs.json \
      [--reserve "texte"]…
"""
from __future__ import annotations

import argparse
import array
import hashlib
import http.client
import json
import math
import os
import sys
import time
import urllib.parse
import urllib.request

WMS = "https://data.geopf.fr/wms-r/wms"
WFS = "https://data.geopf.fr/wfs/ows"
LAYER = "IGNF_LIDAR-HD_MNH_ELEVATION.ELEVATIONGRIDCOVERAGE.LAMB93"
META = "IGNF_LIDAR-HD_METADONNEE:metadata"
RES = 0.5          # m, maille du MNH LiDAR HD
CELL = 20          # pixels par côté du carré de 10 m
CELL_SHARE = 0.75  # part minimale de pixels de l'unité dans un carré retenu
MARGIN = 30.0      # m autour de l'emprise des unités
MAX_PX = 2000      # côté maximal demandé en une fois : au-delà le service refuse (grande forêt), on demande par carreaux
CLASSES = (("lt10", "moins de 10 m"), ("10_15", "10 à 15 m"), ("gt15", "plus de 15 m"))


# ------------------------------------------------------------------ entrées
def load_units(path: str) -> list[tuple[str, list]]:
    """[(unité, [polygones [[anneau], …]])] dans l'ordre du fichier ; refuse un autre système que Lambert-93."""
    gj = json.load(open(path, encoding="utf-8"))
    crs = ((gj.get("crs") or {}).get("properties") or {}).get("name", "")
    if crs and "2154" not in crs:
        raise SystemExit(f"{path} : système {crs} (Lambert-93, EPSG:2154, attendu)")
    out = []
    for f in gj["features"]:
        u = (f.get("properties") or {}).get("unite")
        g = f.get("geometry") or {}
        if not u or g.get("type") not in ("Polygon", "MultiPolygon"):
            raise SystemExit(f"{path} : objet sans propriété « unite » ou sans polygone")
        polys = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
        out.append((u, polys))
    if len({u for u, _ in out}) != len(out):
        raise SystemExit(f"{path} : unité en double")
    return out


def grid_for(units: list[tuple[str, list]], margin: float = MARGIN) -> dict:
    xs = [p[0] for _, polys in units for poly in polys for ring in poly for p in ring]
    ys = [p[1] for _, polys in units for poly in polys for ring in poly for p in ring]
    x0 = math.floor((min(xs) - margin - 0.25) / RES) * RES + 0.25
    y0 = math.floor((min(ys) - margin - 0.25) / RES) * RES + 0.25
    x1 = math.ceil((max(xs) + margin - 0.25) / RES) * RES + 0.25
    y1 = math.ceil((max(ys) + margin - 0.25) / RES) * RES + 0.25
    return {"bbox": [x0, y0, x1, y1], "w": round((x1 - x0) / RES), "h": round((y1 - y0) / RES), "res": RES,
            "format": "float32 petit-boutiste, ligne 0 au nord", "crs": "EPSG:2154"}


def read_bil(path: str, grid: dict) -> array.array:
    a = array.array("f")
    with open(path, "rb") as fh:
        a.frombytes(fh.read())
    if len(a) != grid["w"] * grid["h"]:
        raise SystemExit(f"{path} : {len(a)} valeurs pour une grille {grid['w']} × {grid['h']}")
    if sys.byteorder != "little":
        a.byteswap()
    return a


# ------------------------------------------------------------------ fetch
def windows(g: dict, max_px: int = MAX_PX) -> list[tuple[int, int, int, int]]:
    """Carreaux (colonne, ligne, largeur, hauteur) d'au plus max_px de côté, qui pavent la grille sans recouvrement."""
    return [(c, r, min(max_px, g["w"] - c), min(max_px, g["h"] - r))
            for r in range(0, g["h"], max_px) for c in range(0, g["w"], max_px)]


def _tile(url: str, size: int, tries: int = 4) -> tuple[bytes, str]:
    """Un carreau, redemandé si la connexion coupe en route ; une réponse d'une autre taille est refusée."""
    for attempt in range(tries):
        try:
            with urllib.request.urlopen(url, timeout=300) as resp:
                data = resp.read()
                ctype = resp.headers.get("Content-Type", "")
        except (OSError, http.client.HTTPException) as e:
            if attempt == tries - 1:
                raise SystemExit(f"le service de l'IGN a coupé le téléchargement : relancez cette étape plus tard ({e})")
            time.sleep(3 * (attempt + 1))
            continue
        if len(data) != size:
            raise SystemExit(f"réponse inattendue ({ctype}, {len(data)} octets) : {data[:300]!r}")
        return data, ctype
    raise AssertionError


def download(q: dict, g: dict) -> bytes:
    """MNH de toute la grille, en un ou plusieurs carreaux recollés ligne à ligne."""
    x0, y1 = g["bbox"][0], g["bbox"][3]
    out = bytearray(4 * g["w"] * g["h"])
    for c, r, w, h in windows(g):
        one = dict(q, WIDTH=w, HEIGHT=h,
                   BBOX=f"{x0 + c * RES},{y1 - (r + h) * RES},{x0 + (c + w) * RES},{y1 - r * RES}")
        part, ctype = _tile(WMS + "?" + urllib.parse.urlencode(one, safe=",;/:"), 4 * w * h)
        for i in range(h):
            at = 4 * ((r + i) * g["w"] + c)
            out[at:at + 4 * w] = part[4 * w * i:4 * w * (i + 1)]
    return bytes(out)


def fetch(units_path: str, folder: str) -> None:
    units = load_units(units_path)
    g = grid_for(units)
    os.makedirs(folder, exist_ok=True)
    x0, y0, x1, y1 = g["bbox"]
    q = {"SERVICE": "WMS", "VERSION": "1.3.0", "REQUEST": "GetMap", "LAYERS": LAYER, "STYLES": "", "CRS": "EPSG:2154",
         "BBOX": f"{x0},{y0},{x1},{y1}", "WIDTH": g["w"], "HEIGHT": g["h"], "FORMAT": "image/x-bil;bits=32"}
    url = WMS + "?" + urllib.parse.urlencode(q, safe=",;/:")
    data = download(q, g)
    open(os.path.join(folder, "mnh.bil"), "wb").write(data)
    q2 = {"SERVICE": "WFS", "VERSION": "2.0.0", "REQUEST": "GetFeature", "TYPENAMES": META, "OUTPUTFORMAT": "application/json",
          "SRSNAME": "EPSG:2154", "BBOX": f"{x0},{y0},{x1},{y1},urn:ogc:def:crs:EPSG::2154", "COUNT": "200"}
    with urllib.request.urlopen(WFS + "?" + urllib.parse.urlencode(q2), timeout=120) as r:
        meta = json.loads(r.read())
    tiles = sorted(({"dalle": p.get("coordonnees_nw"), "mission": p.get("code_mission"),
                     "debut_acquisition": p.get("date_debut_acquisition"), "fin_acquisition": p.get("date_fin_acquisition"),
                     "edition": p.get("date_edition"), "classement": p.get("procede_classement"),
                     "points": p.get("nombre_points")} for p in (f["properties"] for f in meta.get("features", []))),
                   key=lambda t: t["dalle"] or "")
    g.update({"url": url, "sha256_mnh": hashlib.sha256(data).hexdigest(), "dalles": tiles})
    json.dump(g, open(os.path.join(folder, "mnh_emprise.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(f"MNH {g['w']} × {g['h']} pixels, {len(tiles)} dalles")


# ------------------------------------------------------------------ summarize
def percentile(v: list[float], p: float) -> float:
    """Centile par interpolation linéaire entre rangs (v trié)."""
    k = (len(v) - 1) * p / 100
    i = math.floor(k)
    return v[i] if i + 1 >= len(v) else v[i] + (v[i + 1] - v[i]) * (k - i)


def assign(units: list[tuple[str, list]], grid: dict) -> tuple[array.array, int]:
    """Indice d'unité (1…n, 0 = aucune) de chaque pixel dont le centre est dans un polygone ; recouvrements comptés."""
    w, h = grid["w"], grid["h"]
    x0, y1 = grid["bbox"][0], grid["bbox"][3]
    lab = array.array("H", bytes(2 * w * h))
    overlaps = 0
    for k, (_, polys) in enumerate(units, start=1):
        edges = [(xa, ya, xb, yb) for poly in polys for ring in poly
                 for (xa, ya), (xb, yb) in zip(ring, ring[1:] + ring[:1]) if ya != yb]
        ymin = min(min(e[1], e[3]) for e in edges); ymax = max(max(e[1], e[3]) for e in edges)
        r0 = max(0, int((y1 - ymax) / RES) - 1); r1 = min(h, int((y1 - ymin) / RES) + 2)
        for r in range(r0, r1):
            y = y1 - (r + 0.5) * RES
            xs = sorted(xa + (y - ya) * (xb - xa) / (yb - ya) for xa, ya, xb, yb in edges if (ya > y) != (yb > y))
            for xa, xb in zip(xs[0::2], xs[1::2]):
                ca = max(0, math.ceil((xa - x0) / RES - 0.5)); cb = min(w - 1, math.floor((xb - x0) / RES - 0.5))
                base = r * w
                for c in range(ca, cb + 1):
                    if lab[base + c]:
                        overlaps += 1
                    else:
                        lab[base + c] = k
    return lab, overlaps


def summarize(units: list[tuple[str, list]], grid: dict, hgt: array.array) -> tuple[list[dict], dict]:
    w, h = grid["w"], grid["h"]
    lab, overlaps = assign(units, grid)
    n = len(units)
    vals: list[list[float]] = [[] for _ in range(n + 1)]
    cells: dict[int, dict[int, int]] = {}
    wc = w // CELL
    for i in range(w * h):
        k = lab[i]
        if k:
            vals[k].append(hgt[i])
            r, c = divmod(i, w)
            if r // CELL < h // CELL and c // CELL < wc:
                cid = (r // CELL) * wc + c // CELL
                cells.setdefault(k, {})[cid] = cells.get(k, {}).get(cid, 0) + 1
    edge = [i for i in range(w * h) if lab[i] and (i // w in (0, h - 1) or i % w in (0, w - 1))]
    rows = []
    for k, (u, _) in enumerate(units, start=1):
        v = sorted(vals[k])
        if not v:
            rows.append({"unite": u, "status": "NON_EVALUABLE", "motif": "aucun pixel du MNH dans le polygone"})
            continue
        keep = [cid for cid, cnt in cells.get(k, {}).items() if cnt >= CELL_SHARE * CELL * CELL]
        maxima = []
        for cid in keep:
            cr, cc = divmod(cid, wc)
            maxima.append(max(max(hgt[(cr * CELL + j) * w + cc * CELL:(cr * CELL + j) * w + cc * CELL + CELL]) for j in range(CELL)))
        nv = len(v)
        row = {"unite": u, "status": "COMPUTED", "pixels": nv, "surface_ha": round(nv * RES * RES / 1e4, 4),
               "moyenne": round(sum(v) / nv, 2), "p10": round(percentile(v, 10), 2), "mediane": round(percentile(v, 50), 2),
               "p75": round(percentile(v, 75), 2), "p95": round(percentile(v, 95), 2), "max": round(v[-1], 2),
               "carres_10m": len(maxima),
               "hdom_lidar": round(sum(maxima) / len(maxima), 2) if maxima else None,
               "hdom_motif": None if maxima else "aucun carré de 10 m rempli à 75 % par l'unité",
               "parts_pct": {"lt10": round(100 * sum(1 for x in v if x < 10) / nv, 1),
                             "10_15": round(100 * sum(1 for x in v if 10 <= x <= 15) / nv, 1),
                             "gt15": round(100 * sum(1 for x in v if x > 15) / nv, 1)}}
        rows.append(row)
    return rows, {"pixels_en_recouvrement": overlaps, "pixels_au_bord_de_la_grille": len(edge)}


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    sub = ap.add_subparsers(dest="cmd", required=True)
    f = sub.add_parser("fetch")
    f.add_argument("--unites", required=True)
    f.add_argument("--dir", required=True)
    s = sub.add_parser("summarize")
    s.add_argument("--unites", required=True)
    s.add_argument("--dir", required=True, help="dossier produit par fetch (mnh.bil, mnh_emprise.json)")
    s.add_argument("--out", required=True)
    s.add_argument("--reserve", action="append", default=[], help="réserve rédigée par une personne, reprise telle quelle")
    a = ap.parse_args(argv)
    if a.cmd == "fetch":
        fetch(a.unites, a.dir)
        return 0
    units = load_units(a.unites)
    grid = json.load(open(os.path.join(a.dir, "mnh_emprise.json"), encoding="utf-8"))
    bil = os.path.join(a.dir, "mnh.bil")
    sha = hashlib.sha256(open(bil, "rb").read()).hexdigest()
    if grid.get("sha256_mnh") and grid["sha256_mnh"] != sha:
        raise SystemExit("mnh.bil ne correspond pas à l'empreinte enregistrée par fetch")
    rows, ctrl = summarize(units, grid, read_bil(bil, grid))
    if ctrl["pixels_au_bord_de_la_grille"]:
        raise SystemExit("des unités touchent le bord de la grille : relancer fetch avec ces unités")
    out = {"source": {"produit": "IGN, LiDAR HD, modèle numérique de hauteur (MNH) 0,5 m", "couche": LAYER,
                      "service": WMS, "emprise_l93": grid["bbox"], "sha256_mnh": sha, "dalles": grid.get("dalles", []),
                      "unites": os.path.basename(a.unites),
                      "sha256_unites": hashlib.sha256(open(a.unites, "rb").read()).hexdigest()},
           "methode": {"rattachement": "centre du pixel dans le polygone de l'unité",
                       "centiles": "interpolation linéaire entre rangs",
                       "hdom_lidar": f"moyenne des maxima des carrés de 10 m (au moins {int(CELL_SHARE * 100)} % de pixels de l'unité)",
                       "classes_formulaire": [lab for _, lab in CLASSES]},
           "controles": ctrl, "reserves": a.reserve, "unites": rows}
    json.dump(out, open(a.out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(f"{len(rows)} unités, {ctrl['pixels_en_recouvrement']} pixels en recouvrement")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
