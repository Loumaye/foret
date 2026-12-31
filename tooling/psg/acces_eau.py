#!/usr/bin/env python3
"""Accès, cours d'eau et plans d'eau autour de la forêt, d'après la BD TOPO de l'IGN (lot PSG-G55, annexe 3).

fetch : tronçons de route, tronçons hydrographiques et plans d'eau de la BD TOPO (service WFS public de la Géoplateforme,
couches BDTOPO_V3) dans l'emprise des parcelles agrandie de 150 m, en Lambert-93 ; réponses gardées dans un cache.
summarize : distance de chaque objet au contour des parcelles (réunion des parcelles de l'annexe 1, géométries IGN API
Carto ramenées en Lambert-93 par la projection exacte de geologie.Lambert), longueur dans la forêt (échantillonnage tous
les 2 m). Attributs repris tels que publiés (nature, nom, persistance, accès). Bibliothèque standard uniquement.

  python tooling/psg/acces_eau.py fetch --parcels DIR --cache DIR
  python tooling/psg/acces_eau.py summarize --parcels DIR --cache DIR --out acces_eau.json
"""
from __future__ import annotations

import argparse
import json
import math
import os
import re
import sys
import time
import urllib.parse
import urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import geologie  # noqa: E402
import relief  # noqa: E402

L93 = {"a": 6378137.0, "inv_f": 298.257222101, "x0": 700000.0, "y0": 6600000.0, "lon0": 3.0, "lat1": 44.0, "lat2": 49.0,
       "lat0": 46.5}
WFS = "https://data.geopf.fr/wfs/ows"
LAYERS = {"routes": "BDTOPO_V3:troncon_de_route", "cours_eau": "BDTOPO_V3:troncon_hydrographique",
          "plans_eau": "BDTOPO_V3:plan_d_eau"}
BUFFER_M = 150.0
NEAR_M = 50.0        # objets décrits : à moins de 50 m du contour (choix d'affichage de l'application, écrit dans la source)


def _djma(iso) -> str:
    """Lot G165 : date ISO écrite jour/mois/année ; absente : « ? »."""
    m = re.match(r"(\d{4})-(\d\d)-(\d\d)", str(iso or ""))
    return f"{m[3]}/{m[2]}/{m[1]}" if m else str(iso or "?")


def forest_l93(parcels_dir: str) -> list[list[tuple[float, float]]]:
    lam = geologie.Lambert(L93)
    rings = []
    for polys in relief.load_parcels(parcels_dir).values():
        for poly in polys:
            rings.append([lam.forward(x, y) for x, y in poly[0]])
    return rings


def bbox(rings, buf: float) -> tuple[float, float, float, float]:
    xs = [x for r in rings for x, _ in r]
    ys = [y for r in rings for _, y in r]
    return min(xs) - buf, min(ys) - buf, max(xs) + buf, max(ys) + buf


def fetch(parcels_dir: str, cache: str) -> dict:
    os.makedirs(cache, exist_ok=True)
    b = bbox(forest_l93(parcels_dir), BUFFER_M)
    out = {}
    for key, layer in LAYERS.items():
        q = urllib.parse.urlencode({"SERVICE": "WFS", "VERSION": "2.0.0", "REQUEST": "GetFeature", "TYPENAMES": layer,
                                    "SRSNAME": "EPSG:2154", "BBOX": ",".join(f"{v:.1f}" for v in b) + ",EPSG:2154",
                                    "OUTPUTFORMAT": "application/json", "COUNT": "1000"})
        last = None
        for attempt in range(4):
            try:
                with urllib.request.urlopen(f"{WFS}?{q}", timeout=90) as r:
                    data = json.loads(r.read().decode("utf-8"))
                break
            except (OSError, ValueError) as e:
                last = e
                time.sleep(2 * (attempt + 1))
        else:
            raise SystemExit(f"{layer} : service IGN injoignable ({last})")
        json.dump({"layer": layer, "bbox_l93": b, "fetched": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()),
                   "features": data.get("features", [])}, open(os.path.join(cache, f"{key}.json"), "w", encoding="utf-8"),
                  ensure_ascii=False)
        out[key] = len(data.get("features", []))
    return out


def _seg_dist(px, py, ax, ay, bx, by) -> float:
    dx, dy = bx - ax, by - ay
    L = dx * dx + dy * dy
    t = 0.0 if L == 0 else max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / L))
    return math.hypot(px - ax - t * dx, py - ay - t * dy)


def _inside(x, y, rings) -> bool:
    return any(relief._in_ring(x, y, r) for r in rings)


def _lines(geom: dict) -> list[list[tuple[float, float]]]:
    t, c = geom["type"], geom["coordinates"]
    if t == "LineString":
        return [[(p[0], p[1]) for p in c]]
    if t == "MultiLineString":
        return [[(p[0], p[1]) for p in l] for l in c]
    if t == "Polygon":
        return [[(p[0], p[1]) for p in c[0]]]
    if t == "MultiPolygon":
        return [[(p[0], p[1]) for p in poly[0]] for poly in c]
    return []


def _sample(line, step: float = 2.0):
    for (ax, ay), (bx, by) in zip(line, line[1:]):
        n = max(1, int(math.hypot(bx - ax, by - ay) // step))
        for i in range(n):
            yield ax + (bx - ax) * i / n, ay + (by - ay) * i / n, math.hypot(bx - ax, by - ay) / n
    if line:
        yield line[-1][0], line[-1][1], 0.0


def measure(geom: dict, rings) -> tuple[float, float]:
    """(distance au contour de la forêt en m, 0 si l'objet y entre ; longueur dans la forêt en m)."""
    dmin, inside = float("inf"), 0.0
    edges = [(r[i], r[i + 1]) for r in rings for i in range(len(r) - 1)]
    for line in _lines(geom):
        for x, y, w in _sample(line):
            if _inside(x, y, rings):
                dmin = 0.0
                inside += w
            elif dmin:
                dmin = min(dmin, min(_seg_dist(x, y, a[0], a[1], b[0], b[1]) for a, b in edges))
    return dmin, inside


def summarize(parcels_dir: str, cache: str) -> dict:
    rings = forest_l93(parcels_dir)
    out = {"schema": "psg-acces-eau@1", "near_m": NEAR_M, "source": "IGN, BD TOPO (service WFS de la Géoplateforme)",
           "fetched": None}
    for key in LAYERS:
        raw = json.load(open(os.path.join(cache, f"{key}.json"), encoding="utf-8"))
        out["fetched"] = raw.get("fetched")
        items = []
        for f in raw["features"]:
            p = f.get("properties") or {}
            if p.get("fictif") or (p.get("etat_de_l_objet") and p["etat_de_l_objet"] != "En service"):
                continue
            d, inside = measure(f["geometry"], rings)
            if d > NEAR_M:
                continue
            name = (p.get("nom_collaboratif_gauche") or p.get("cpx_toponyme_route_nommee") or p.get("cpx_toponyme_cours_d_eau")
                    or p.get("toponyme") or p.get("nom_1_gauche") or "")
            items.append({"nature": p.get("nature") or "", "nom": name, "distance_m": round(d, 1),
                          "longueur_dans_foret_m": round(inside), "persistance": p.get("persistance") or "",
                          "acces_vl": p.get("acces_vehicule_leger") or "", "largeur_m": p.get("largeur_de_chaussee"),
                          "id": p.get("cleabs")})
        out[key] = sorted(items, key=lambda x: (x["distance_m"], x["nature"]))
    return out


def text_a3(s: dict | None) -> dict[str, tuple[str, str]]:
    """A3-1 : accès, cours et plans d'eau, d'après la synthèse ; rien sans synthèse."""
    if not s:
        return {}

    def fr(x):
        return f"{x:,.0f}".replace(",", " ")

    def group(items, label_of):
        g: dict = {}
        for x in items:
            k = label_of(x)
            g.setdefault(k, {"d": x["distance_m"], "in": 0})
            g[k]["d"] = min(g[k]["d"], x["distance_m"])
            g[k]["in"] += x["longueur_dans_foret_m"]
        return g
    parts = []
    roads = group(s.get("routes") or [], lambda x: x["nature"] + (f" ({x['nom'].title()})" if x["nom"] else ""))
    if roads:
        parts.append("Accès : " + " ; ".join(
            f"{k.lower()[0] + k[1:]} " + ("traversant la forêt sur environ " + fr(v["in"]) + " m" if v["in"] else
                                         "en limite de la forêt" if v["d"] < 5 else f"à {fr(v['d'])} m de la limite")
            for k, v in sorted(roads.items(), key=lambda kv: kv[1]["d"])) + ".")
    else:
        parts.append(f"Accès : aucune route ni aucun chemin de la BD TOPO à moins de {fr(s['near_m'])} m de la forêt.")
    water = group(s.get("cours_eau") or [], lambda x: "cours d'eau " + (x["persistance"].lower() or "de persistance inconnue")
                  + (f" ({x['nom']})" if x["nom"] else ""))
    if water:
        parts.append("Cours d'eau : " + " ; ".join(
            k + (" traversant la forêt sur environ " + fr(v["in"]) + " m" if v["in"] else
                 " en limite de la forêt" if v["d"] < 5 else f" à {fr(v['d'])} m de la limite")
            for k, v in sorted(water.items(), key=lambda kv: kv[1]["d"])) + ".")
    else:
        parts.append(f"Cours d'eau : aucun à moins de {fr(s['near_m'])} m de la forêt dans la BD TOPO.")
    lakes = s.get("plans_eau") or []
    parts.append("Plans d'eau : " + (", ".join(f"{x['nature'].lower() or 'plan d eau'}" + (f" ({x['nom']})" if x["nom"] else "")
                                               + (" dans la forêt" if x["distance_m"] == 0 else f" à {fr(x['distance_m'])} m")
                                               for x in lakes) if lakes else "aucun") + ".")
    parts.append("Équipements (barrières, places de dépôt, ponts) : non recensés dans ces données.")
    return {"A3-1": ("\n".join(parts), f"{s['source']}, données lues le {_djma(s.get('fetched'))} ; objets à moins de "
                     f"{fr(s['near_m'])} m du contour des parcelles, distances calculées par l'application")}


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("cmd", choices=["fetch", "summarize"])
    ap.add_argument("--parcels", required=True)
    ap.add_argument("--cache", required=True)
    ap.add_argument("--out")
    a = ap.parse_args(argv)
    if a.cmd == "fetch":
        print(fetch(a.parcels, a.cache))
    else:
        if not a.out:
            raise SystemExit("--out obligatoire")
        s = summarize(a.parcels, a.cache)
        json.dump(s, open(a.out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
        print({k: len(s[k]) for k in LAYERS})
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
