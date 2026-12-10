#!/usr/bin/env python3
"""Cartes du PSG (lot PSG-G5) : plan de localisation et plan parcellaire cadastral, en PNG.

Fonds : tuiles WMTS de la Géoplateforme IGN (Plan IGN v2 pour la localisation, orthophotographies pour le parcellaire),
système Web Mercator « PM ». Les tuiles téléchargées sont conservées dans un dossier cache, pour que la carte soit
reproductible hors ligne. Contours : géométries cadastrales IGN (API Carto), contour de la forêt = réunion visuelle des
parcelles (pas de fusion géométrique). Composition en SVG (bibliothèque standard), rendu en PNG par PyMuPDF.

Échelle graphique calculée en Web Mercator (mètres au sol = 156 543,034 × cos(latitude) / 2^zoom par pixel, valeur exacte
de la grille PM au centre de la carte) ; aucune autre conversion.

  python tooling/psg/cartes.py --parcels DIR --cache DIR --out-dir DIR [--title "Domaine des Combes"]
"""
from __future__ import annotations

import argparse
import base64
import glob
import json
import math
import os
import sys
import time
import urllib.request

import relief

WMTS = ("https://data.geopf.fr/wmts?SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0&LAYER={layer}&STYLE=normal"
        "&TILEMATRIXSET=PM&TILEMATRIX={z}&TILEROW={y}&TILECOL={x}&FORMAT={fmt}")
LAYERS = {"plan": ("GEOGRAPHICALGRIDSYSTEMS.PLANIGNV2", "image/png", "Plan IGN v2"),
          "ortho": ("ORTHOIMAGERY.ORTHOPHOTOS", "image/jpeg", "BD ORTHO® (orthophotographies)")}
TILE = 256
M_PER_PX_Z0 = 156543.03392804097   # 2π × 6 378 137 / 256 : définition de la grille Web Mercator PM


def lonlat_to_px(lon: float, lat: float, z: int) -> tuple[float, float]:
    n = TILE * 2 ** z
    x = (lon + 180) / 360 * n
    s = math.sin(math.radians(lat))
    y = (0.5 - math.log((1 + s) / (1 - s)) / (4 * math.pi)) * n
    return x, y


def get_tile(kind: str, z: int, x: int, y: int, cache: str) -> bytes:
    layer, fmt, _ = LAYERS[kind]
    path = os.path.join(cache, kind, str(z), f"{x}_{y}.{'png' if fmt.endswith('png') else 'jpg'}")
    if os.path.exists(path):
        return open(path, "rb").read()
    os.makedirs(os.path.dirname(path), exist_ok=True)
    url = WMTS.format(layer=layer, z=z, x=x, y=y, fmt=fmt)
    for attempt in range(4):
        try:
            with urllib.request.urlopen(url, timeout=60) as r:
                data = r.read()
            break
        except Exception as e:  # noqa: BLE001 — réseau : 4 essais espacés
            if attempt == 3:
                raise SystemExit(f"tuile {kind} {z}/{x}/{y} : {e}")
            time.sleep(2 * (attempt + 1))
    open(path, "wb").write(data)
    return data


def nice_length(max_m: float) -> float:
    """Plus grande longueur « ronde » (1, 2 ou 5 × 10^k m) ne dépassant pas max_m."""
    k = 10 ** math.floor(math.log10(max_m))
    return max(v * k for v in (1, 2, 5) if v * k <= max_m)


def compose(parcels: dict[str, list], kind: str, z: int, width: int, height: int, cache: str, title: str,
            labels: bool, margin_px: int = 0) -> tuple[str, dict]:
    pts = [pt for ps in parcels.values() for p in ps for r in p for pt in r]
    xs, ys = zip(*(lonlat_to_px(lon, lat, z) for lon, lat in pts))
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    ox, oy = cx - width / 2, cy - height / 2
    if max(xs) - min(xs) + 2 * margin_px > width or max(ys) - min(ys) + 2 * margin_px > height:
        raise SystemExit(f"zoom {z} trop fort pour {width}×{height} px")
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
             f'width="{width}" height="{height}" viewBox="0 0 {width} {height}">']
    tiles = []
    for ty in range(int(oy // TILE), int((oy + height) // TILE) + 1):
        for tx in range(int(ox // TILE), int((ox + width) // TILE) + 1):
            data = get_tile(kind, z, tx, ty, cache)
            mime = "image/png" if data[:4] == b"\x89PNG" else "image/jpeg"
            tiles.append(f"{z}/{tx}/{ty}")
            parts.append(f'<image x="{tx * TILE - ox:.1f}" y="{ty * TILE - oy:.1f}" width="{TILE}" height="{TILE}" '
                         f'xlink:href="data:{mime};base64,{base64.b64encode(data).decode()}"/>')
    stroke = "#ff2a00" if kind == "plan" else "#ffee00"
    for code, polys in parcels.items():
        for p in polys:
            d = " ".join("M " + " L ".join(f"{x - ox:.1f},{y - oy:.1f}" for x, y in (lonlat_to_px(lo, la, z) for lo, la in r)) + " Z"
                         for r in p)
            parts.append(f'<path d="{d}" fill="{stroke}" fill-opacity="{0.25 if kind == "plan" else 0.08}" '
                         f'stroke="{stroke}" stroke-width="{2.5 if kind == "plan" else 2}" fill-rule="evenodd"/>')
    if labels:
        for code, polys in parcels.items():
            ring = max((p[0] for p in polys), key=len)
            px = [lonlat_to_px(lo, la, z) for lo, la in ring]
            lx = sum(x for x, _ in px) / len(px) - ox
            ly = sum(y for _, y in px) / len(px) - oy
            lab = code.split("-")[1].lstrip("0") + " " + code.split("-")[2].lstrip("0")
            common = f'x="{lx:.1f}" y="{ly + 5:.1f}" font-family="Arial" font-size="14" font-weight="bold" text-anchor="middle"'
            parts.append(f'<text {common} fill="#000000" stroke="#000000" stroke-width="3.5">{lab}</text>'
                         f'<text {common} fill="#ffffff">{lab}</text>')   # halo noir puis texte blanc
    # échelle graphique et nord
    lat_c = math.degrees(math.atan(math.sinh(math.pi * (1 - 2 * cy / (TILE * 2 ** z)))))
    m_px = M_PER_PX_Z0 * math.cos(math.radians(lat_c)) / 2 ** z
    L = nice_length(width * 0.25 * m_px)
    lp = L / m_px
    x0, y0 = 20, height - 30
    parts.append(f'<rect x="{x0 - 8}" y="{y0 - 26}" width="{lp + 70}" height="40" fill="#ffffff" fill-opacity="0.85"/>')
    parts.append(f'<rect x="{x0}" y="{y0}" width="{lp / 2:.1f}" height="6" fill="#000"/>'
                 f'<rect x="{x0 + lp / 2:.1f}" y="{y0}" width="{lp / 2:.1f}" height="6" fill="#fff" stroke="#000"/>')
    lab_l = f"{L / 1000:g} km" if L >= 1000 else f"{L:g} m"
    parts.append(f'<text x="{x0}" y="{y0 - 6}" font-family="Arial" font-size="13">0</text>'
                 f'<text x="{x0 + lp:.1f}" y="{y0 - 6}" font-family="Arial" font-size="13" text-anchor="middle">{lab_l}</text>')
    parts.append(f'<g transform="translate({width - 35},{45})"><rect x="-18" y="-35" width="36" height="52" fill="#fff" fill-opacity="0.85"/>'
                 f'<path d="M 0,-28 L 9,0 L 0,-6 L -9,0 Z" fill="#000"/><text x="0" y="14" font-family="Arial" font-size="14" '
                 f'font-weight="bold" text-anchor="middle">N</text></g>')
    parts.append(f'<rect x="0" y="0" width="{width}" height="26" fill="#ffffff" fill-opacity="0.85"/>'
                 f'<text x="10" y="18" font-family="Arial" font-size="15" font-weight="bold">{title}</text>')
    parts.append("</svg>")
    return "\n".join(parts), {"kind": kind, "layer": LAYERS[kind][0], "zoom": z, "tiles": tiles, "scale_bar_m": L,
                              "m_per_px": m_px, "width": width, "height": height}


def render_png(svg: str, out: str, scale: float = 2.0) -> None:
    import pymupdf  # rendu seulement
    doc = pymupdf.open("svg", svg.encode("utf-8"))
    pdf = pymupdf.open("pdf", doc.convert_to_pdf())
    pdf[0].get_pixmap(matrix=pymupdf.Matrix(scale, scale)).save(out)


def best_zoom(parcels: dict[str, list], width: int, height: int, fill: float) -> int:
    """Plus grand zoom pour lequel l'emprise tient dans la fraction `fill` du cadre."""
    pts = [pt for ps in parcels.values() for p in ps for r in p for pt in r]
    for z in range(19, 5, -1):
        xs, ys = zip(*(lonlat_to_px(lo, la, z) for lo, la in pts))
        if max(xs) - min(xs) <= fill * width and max(ys) - min(ys) <= fill * height:
            return z
    return 6


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--parcels", required=True)
    ap.add_argument("--cache", required=True)
    ap.add_argument("--out-dir", required=True)
    ap.add_argument("--title", default="")
    a = ap.parse_args(argv)
    parcels = relief.load_parcels(a.parcels)
    os.makedirs(a.out_dir, exist_ok=True)
    sizes = {"localisation": (900, 640), "parcellaire": (900, 1000)}
    z_par = best_zoom(parcels, *sizes["parcellaire"], 0.85)
    z_loc = best_zoom(parcels, *sizes["localisation"], 0.85) - 3   # emprise sur environ 1/8 de la largeur : repérage
    specs = [("localisation", "plan", z_loc, False, f"Plan de localisation — {a.title}"),
             ("parcellaire", "ortho", z_par, True, f"Plan parcellaire cadastral — {a.title}")]
    meta = {"generated": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "maps": {}}
    for name, kind, z, lab, title in specs:
        svg, info = compose(parcels, kind, z, *sizes[name], a.cache, title, lab)
        out = os.path.join(a.out_dir, f"carte_{name}.png")
        render_png(svg, out)
        info["source"] = LAYERS[kind][2]
        info["file"] = os.path.basename(out)
        meta["maps"][name] = info
        print(f"{out} : {LAYERS[kind][2]}, zoom {z}, {len(info['tiles'])} tuiles, échelle {info['scale_bar_m']:g} m")
    json.dump(meta, open(os.path.join(a.out_dir, "cartes.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
