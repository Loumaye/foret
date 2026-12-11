#!/usr/bin/env python3
"""Cartes du PSG (lot PSG-G5) : plan de localisation et plan parcellaire cadastral, en PNG.

Fonds : tuiles WMTS de la Géoplateforme IGN (Plan IGN v2 pour la localisation, orthophotographies pour le parcellaire),
système Web Mercator « PM ». Les tuiles téléchargées sont conservées dans un dossier cache, pour que la carte soit
reproductible hors ligne. Contours : géométries cadastrales IGN (API Carto), contour de la forêt = réunion visuelle des
parcelles (pas de fusion géométrique). Composition en SVG (bibliothèque standard), rendu en PNG par PyMuPDF.

Échelle graphique calculée en Web Mercator (mètres au sol = 156 543,034 × cos(latitude) / 2^zoom par pixel, valeur exacte
de la grille PM au centre de la carte) ; aucune autre conversion.

Carte des peuplements (lot PSG-G11, facultative) : unités de gestion et parcelles forestières lues dans des GeoJSON en
Lambert-93 (EPSG:2154), ramenées en longitude et latitude par l'inverse exact de la projection (geologie.Lambert), unités
colorées par type (couleurs de contraste maximal de Kelly, 1965), parcelles numérotées, légende sous la carte.

  python tooling/psg/cartes.py --parcels DIR --cache DIR --out-dir DIR [--title "Domaine des Combes"]
      [--unites peuplements_L93.geojson --parcelles-forestieres parcelles_L93.geojson --reconstruction export.json
       --contours-source "texte de la source des contours"]
"""
from __future__ import annotations

import argparse
import base64
import glob
import hashlib
import json
import math
import os
import re
import sys
import time
import urllib.request
from xml.sax.saxutils import escape

import geologie
import relief

WMTS = ("https://data.geopf.fr/wmts?SERVICE=WMTS&REQUEST=GetTile&VERSION=1.0.0&LAYER={layer}&STYLE=normal"
        "&TILEMATRIXSET=PM&TILEMATRIX={z}&TILEROW={y}&TILECOL={x}&FORMAT={fmt}")
LAYERS = {"plan": ("GEOGRAPHICALGRIDSYSTEMS.PLANIGNV2", "image/png", "Plan IGN v2"),
          "ortho": ("ORTHOIMAGERY.ORTHOPHOTOS", "image/jpeg", "BD ORTHO® (orthophotographies)")}
TILE = 256
M_PER_PX_Z0 = 156543.03392804097   # 2π × 6 378 137 / 256 : définition de la grille Web Mercator PM
L93 = {"a": 6378137.0, "inv_f": 298.257222101, "x0": 700000.0, "y0": 6600000.0, "lon0": 3.0, "lat1": 44.0, "lat2": 49.0,
       "lat0": 46.5}   # RGF93 / Lambert-93 (EPSG:2154), ellipsoïde GRS 1980
# Kelly (1965), 22 couleurs de contraste maximal, sans le blanc ni le noir, dans l'ordre de la liste, sauf le jaune orangé
# (#F6A600) reporté après le vert-jaune (#8DB600) : sur l'orthophotographie il se confond avec l'orange
PALETTE = ("#F3C300", "#875692", "#F38400", "#A1CAF1", "#BE0032", "#C2B280", "#848482", "#008856", "#E68FAC", "#0067A5",
           "#F99379", "#604E97", "#8DB600", "#B3446C", "#DCD300", "#882D17", "#F6A600", "#654522", "#E25822", "#2B3D26")
MIN_LABEL_PX2 = 1500   # partie d'une parcelle forestière étiquetée de son numéro si sa surface dépasse ce nombre de pixels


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
    tiles = _tiles(parts, kind, z, ox, oy, width, height, cache)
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
    L, m_px = _furniture(parts, cy, z, width, height, title)
    parts.append("</svg>")
    return "\n".join(parts), {"kind": kind, "layer": LAYERS[kind][0], "zoom": z, "tiles": tiles, "scale_bar_m": L,
                              "m_per_px": m_px, "width": width, "height": height}


def _tiles(parts: list[str], kind: str, z: int, ox: float, oy: float, width: int, height: int, cache: str) -> list[str]:
    """Tuiles du fond couvrant le cadre (origine ox, oy en pixels de la grille PM au zoom z)."""
    tiles = []
    for ty in range(int(oy // TILE), int((oy + height) // TILE) + 1):
        for tx in range(int(ox // TILE), int((ox + width) // TILE) + 1):
            data = get_tile(kind, z, tx, ty, cache)
            mime = "image/png" if data[:4] == b"\x89PNG" else "image/jpeg"
            tiles.append(f"{z}/{tx}/{ty}")
            parts.append(f'<image x="{tx * TILE - ox:.1f}" y="{ty * TILE - oy:.1f}" width="{TILE}" height="{TILE}" '
                         f'xlink:href="data:{mime};base64,{base64.b64encode(data).decode()}"/>')
    return tiles


def _furniture(parts: list[str], cy: float, z: int, width: int, height: int, title: str) -> tuple[float, float]:
    """Échelle graphique, nord et titre ; renvoie (longueur de l'échelle en m, mètres par pixel)."""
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
    return L, m_px


def load_l93(path: str, key: str) -> tuple[dict[str, list], dict[str, dict]]:
    """GeoJSON en Lambert-93 -> ({valeur de `key` : polygones en longitude, latitude}, {valeur : propriétés})."""
    g = json.load(open(path, encoding="utf-8"))
    crs = ((g.get("crs") or {}).get("properties") or {}).get("name") or ""
    if not crs.replace("::", ":").endswith("EPSG:2154"):
        raise SystemExit(f"{path} : système « {crs or 'non déclaré'} » (Lambert-93, EPSG:2154, attendu)")
    lam = geologie.Lambert(L93)
    shapes: dict[str, list] = {}
    props: dict[str, dict] = {}
    for f in g.get("features") or []:
        pr = f.get("properties") or {}
        k = str(pr.get(key) or "")
        geom = f.get("geometry") or {}
        if not k or geom.get("type") not in ("Polygon", "MultiPolygon"):
            raise SystemExit(f"{path} : objet sans « {key} » ou non polygonal")
        if k in shapes:
            raise SystemExit(f"{path} : « {k} » en double")
        polys = geom["coordinates"] if geom["type"] == "MultiPolygon" else [geom["coordinates"]]
        shapes[k] = [[[lam.inverse(pt[0], pt[1]) for pt in ring] for ring in p] for p in polys]
        props[k] = pr
    if not shapes:
        raise SystemExit(f"{path} : aucun polygone")
    return shapes, props


def type_key(code: str) -> list:
    """Tri naturel des codes (T2 avant T10)."""
    return [(0, int(t), "") if t.isdigit() else (1, 0, t) for t in re.findall(r"\d+|\D+", code)]


def label_point(rings: list[list[tuple[float, float]]]) -> tuple[float, float]:
    """Point intérieur pour une étiquette : milieu du plus long segment intérieur sur neuf lignes horizontales."""
    ys = [y for r in rings for _, y in r]
    y0, y1 = min(ys), max(ys)
    best = None
    for i in range(1, 10):
        y = y0 + (y1 - y0) * i / 10
        xs = sorted(xa + (y - ya) * (xb - xa) / (yb - ya) for r in rings for (xa, ya), (xb, yb) in zip(r, r[1:] + r[:1])
                    if (ya > y) != (yb > y))
        for a, b in zip(xs[0::2], xs[1::2]):
            if best is None or b - a > best[0]:
                best = (b - a, (a + b) / 2, y)
    if best is None:
        pts = [pt for r in rings for pt in r]
        return sum(x for x, _ in pts) / len(pts), sum(y for _, y in pts) / len(pts)
    return best[1], best[2]


def _area(ring: list[tuple[float, float]]) -> float:
    return abs(sum(xa * yb - xb * ya for (xa, ya), (xb, yb) in zip(ring, ring[1:] + ring[:1]))) / 2


def compose_stands(forest: dict[str, list], units: dict[str, list], unit_type: dict[str, str], z: int, width: int,
                   height: int, cache: str, title: str, type_labels: dict[str, str] | None = None,
                   parcel_notes: dict[str, str] | None = None) -> tuple[str, dict]:
    """Carte des peuplements : orthophotographie, unités colorées par type, parcelles forestières numérotées, légende."""
    pts = [pt for ps in forest.values() for p in ps for r in p for pt in r]
    xs, ys = zip(*(lonlat_to_px(lon, lat, z) for lon, lat in pts))
    cx, cy = (min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2
    ox, oy = cx - width / 2, cy - height / 2
    if max(xs) - min(xs) > width or max(ys) - min(ys) > height:
        raise SystemExit(f"zoom {z} trop fort pour {width}×{height} px")
    types = sorted(set(unit_type[u] for u in units), key=type_key)
    if len(types) > len(PALETTE):
        raise SystemExit(f"{len(types)} types de peuplement : {len(PALETTE)} couleurs au plus")
    color = dict(zip(types, PALETTE))
    labels = type_labels or {}
    rows = (len(types) + 1) // 2
    band = 30 + 24 * rows
    total = height + band
    parts = [f'<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" '
             f'width="{width}" height="{total}" viewBox="0 0 {width} {total}">']
    tiles = _tiles(parts, "ortho", z, ox, oy, width, height, cache)
    px = lambda r: [(x - ox, y - oy) for x, y in (lonlat_to_px(lo, la, z) for lo, la in r)]  # noqa: E731
    path = lambda p: " ".join("M " + " L ".join(f"{x:.1f},{y:.1f}" for x, y in px(r)) + " Z" for r in p)  # noqa: E731
    for u in sorted(units, key=type_key):
        c = color[unit_type[u]]
        for p in units[u]:
            parts.append(f'<path d="{path(p)}" fill="{c}" fill-opacity="0.6" stroke="{c}" stroke-width="1.5" '
                         f'fill-rule="evenodd"/>')
    for code in sorted(forest, key=type_key):
        for p in forest[code]:
            parts.append(f'<path d="{path(p)}" fill="none" stroke="#ffffff" stroke-width="2.5" fill-rule="evenodd"/>')
    marks = []
    for code in sorted(forest, key=type_key):
        polys = sorted(forest[code], key=lambda p: -_area(px(p[0])))
        note = (parcel_notes or {}).get(code)
        marks.append((polys[0], [(escape(code), 15, "bold")] + ([(escape(note), 11, "normal")] if note else [])))
        marks += [(p, [(escape(code), 13, "bold")]) for p in polys[1:] if _area(px(p[0])) >= MIN_LABEL_PX2]
    for poly, lines in marks:
        lx, ly = label_point([px(r) for r in poly])
        for i, (txt, size, weight) in enumerate(lines):
            yy = ly + 5 + (i - (len(lines) - 1) / 2) * 15
            common = (f'x="{lx:.1f}" y="{yy:.1f}" font-family="Arial" font-size="{size}" font-weight="{weight}" '
                      f'text-anchor="middle"')
            parts.append(f'<text {common} fill="#000000" stroke="#000000" stroke-width="3.5">{txt}</text>'
                         f'<text {common} fill="#ffffff">{txt}</text>')   # halo noir puis texte blanc
    L, m_px = _furniture(parts, cy, z, width, height, title)
    parts.append(f'<rect x="0" y="{height}" width="{width}" height="{band}" fill="#ffffff"/>'
                 f'<text x="12" y="{height + 19}" font-family="Arial" font-size="13" font-weight="bold">Types de peuplement'
                 f'{" (surface du PSG)" if labels else ""}</text>')
    for i, t in enumerate(types):
        x, y = 12 + (i // rows) * (width // 2), height + 30 + (i % rows) * 24
        parts.append(f'<rect x="{x}" y="{y}" width="20" height="14" fill="{color[t]}" fill-opacity="0.85" stroke="{color[t]}"/>'
                     f'<text x="{x + 28}" y="{y + 12}" font-family="Arial" font-size="12">{escape(t)}'
                     f'{" — " + escape(labels[t]) if labels.get(t) else ""}</text>')
    parts.append("</svg>")
    return "\n".join(parts), {"kind": "ortho", "layer": LAYERS["ortho"][0], "zoom": z, "tiles": tiles, "scale_bar_m": L,
                              "m_per_px": m_px, "width": width, "height": height, "legend_px": band, "colors": color,
                              "units": len(units), "parcels": len(forest)}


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
    ap.add_argument("--unites", help="unités de gestion, GeoJSON en Lambert-93 (propriétés « unite » et « type »)")
    ap.add_argument("--parcelles-forestieres", help="parcelles forestières, GeoJSON en Lambert-93 (propriété « parcelle »)")
    ap.add_argument("--reconstruction", help="export.json de la reconstruction : libellés des types et surfaces du PSG")
    ap.add_argument("--contours-source", default="", help="source des contours d'unités, écrite sous la carte")
    a = ap.parse_args(argv)
    if bool(a.unites) != bool(a.parcelles_forestieres):
        raise SystemExit("--unites et --parcelles-forestieres vont ensemble")
    parcels = relief.load_parcels(a.parcels)
    os.makedirs(a.out_dir, exist_ok=True)
    sizes = {"localisation": (900, 640), "parcellaire": (900, 1000), "peuplements": (900, 900)}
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
    if a.unites:
        meta["maps"]["peuplements"] = stands_map(a, sizes)
    json.dump(meta, open(os.path.join(a.out_dir, "cartes.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return 0


def stands_map(a: argparse.Namespace, sizes: dict) -> dict:
    """Carte des peuplements (option --unites) : contrôles de cohérence avec la reconstruction, rendu, métadonnées."""
    units, uprops = load_l93(a.unites, "unite")
    forest, _ = load_l93(a.parcelles_forestieres, "parcelle")
    unit_type = {u: str(uprops[u].get("type") or "") for u in units}
    if not all(unit_type.values()):
        raise SystemExit(f"{a.unites} : unité sans « type »")
    labels, notes, gaps = {}, {}, {}
    if a.reconstruction:
        recon = json.load(open(a.reconstruction, encoding="utf-8"))
        area: dict[str, float] = {}
        for u in recon["units"]:
            t = u["stand_type_code"]
            area[t] = area.get(t, 0.0) + u["area_declared_ha"]
            labels[t] = f"{u['stand_type_label']}, {area[t]:.2f} ha".replace(".", ",")
            if u["code"] in units and unit_type[u["code"]] != t:
                raise SystemExit(f"{u['code']} : type {unit_type[u['code']]} sur la carte, {t} dans la reconstruction")
        notes = {p["code"]: f"{p['area_declared_ha']:.2f} ha".replace(".", ",") for p in recon["forest_parcels"]
                 if p["code"] in forest}
        codes = {u["code"] for u in recon["units"]}
        gaps = {"unites_sans_contour": sorted(codes - set(units), key=type_key),
                "contours_sans_unite": sorted(set(units) - codes, key=type_key),
                "parcelles_sans_contour": sorted({p["code"] for p in recon["forest_parcels"]} - set(forest), key=type_key)}
    w, h = sizes["peuplements"]
    z = best_zoom(forest, w, h, 0.85)
    svg, info = compose_stands(forest, units, unit_type, z, w, h, a.cache, f"Carte des peuplements — {a.title}", labels, notes)
    out = os.path.join(a.out_dir, "carte_peuplements.png")
    render_png(svg, out)
    info.update({"source": LAYERS["ortho"][2], "file": os.path.basename(out), "contours": a.contours_source or None,
                 "sha256_unites": hashlib.sha256(open(a.unites, "rb").read()).hexdigest(),
                 "sha256_parcelles": hashlib.sha256(open(a.parcelles_forestieres, "rb").read()).hexdigest(), **gaps})
    print(f"{out} : {LAYERS['ortho'][2]}, zoom {z}, {len(info['tiles'])} tuiles, {len(units)} unités, {len(forest)} parcelles"
          + "".join(f" ; {k} : {', '.join(v)}" for k, v in gaps.items() if v))
    return info


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
