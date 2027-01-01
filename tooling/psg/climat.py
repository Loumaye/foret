#!/usr/bin/env python3
"""Climat de la forêt (lot PSG-G4c) : stations Météo-France les plus proches et leurs statistiques 1991-2020.

Source : fiches climatologiques de Météo-France (format « .data », jeu « Fiches climatologiques » de data.gouv.fr).
Le module ne fait que lire : température moyenne et hauteur de précipitations (moyennes annuelles et mensuelles), nombre
moyen de jours de gelée (Tn <= 0 °C) et de jours chauds (Tx >= 30 °C), tels que la fiche les donne. Aucune correction
d'altitude ni interpolation : l'écart d'altitude et la distance sont affichés, le choix de la station de référence
revient au rédacteur du PSG.

  python tooling/psg/climat.py --parcels DIR --fiches DIR --n 3 --out climat.json
"""
from __future__ import annotations

import argparse
import glob
import hashlib
import json
import math
import os
import re
import sys
import urllib.request

import relief

# Lot G185 : liste officielle des fiches (jeu « Fiches climatologiques » de Météo-France sur data.gouv.fr)
CATALOGUE = "https://www.data.gouv.fr/api/1/datasets/fiches-climatologiques/"
FICHE_URL = re.compile(r"https://[^\s\"]+/FICHECLIM_(\d{8})\.data")
MONTHS = ["Janv.", "Févr.", "Mars", "Avril", "Mai", "Juin", "Juil.", "Août", "Sept.", "Oct.", "Nov.", "Déc."]
HEAD = re.compile(r"^(?P<name>.+?)\s+\((?P<dep>\d\w)\)\s+Indicatif : (?P<id>\d+), alt : (?P<alt>-?\d+)m, "
                  r"lat : (?P<la_d>\d+)°(?P<la_m>\d+)'(?P<la_s>\d+)\"(?P<la_h>[NS]), "
                  r"lon : (?P<lo_d>\d+)°(?P<lo_m>\d+)'(?P<lo_s>\d+)\"(?P<lo_h>[EWO])")


def _num(v: str) -> float | None:
    v = v.strip()
    if v in ("", "."):
        return 0.0 if v == "." else None   # « . » = phénomène absent (0 jour) dans les fiches ; vide = pas de donnée
    try:
        return float(v)
    except ValueError:
        return None


def parse_fiche(path: str) -> dict:
    lines = [ln.rstrip("\n").rstrip(";") for ln in open(path, encoding="utf-8", errors="strict")]
    period = next((re.search(r"Statistiques\s+(\d{4}-\d{4})", ln).group(1) for ln in lines if "Statistiques" in ln), None)
    m = next((HEAD.match(ln) for ln in lines if "Indicatif :" in ln), None)
    if not m:
        raise ValueError(f"{path} : en-tête de station illisible")
    g = m.groupdict()
    lat = (int(g["la_d"]) + int(g["la_m"]) / 60 + int(g["la_s"]) / 3600) * (1 if g["la_h"] == "N" else -1)
    lon = (int(g["lo_d"]) + int(g["lo_m"]) / 60 + int(g["lo_s"]) / 3600) * (1 if g["lo_h"] == "E" else -1)
    exceptions = next((ln.strip() for ln in lines if ln.startswith("Ces statistiques sont établies")), None)
    edited = next((ln.split("Edité le :")[1].split("dans")[0].strip() for ln in lines if "Edité le" in ln), None)

    def block(title: str) -> list[float | None] | None:
        for i, ln in enumerate(lines):
            if ln.strip() == title:
                for nxt in lines[i + 1:i + 4]:
                    cells = nxt.split(";")
                    if len(cells) == 14 and cells[0].strip() == "":
                        return [_num(c) for c in cells[1:]]
        return None

    def days(label: str) -> float | None:
        for ln in lines:
            cells = ln.split(";")
            if len(cells) == 14 and re.sub(r"\s+", " ", cells[0]).strip() == label:
                return _num(cells[13])
        return None

    t = block("Température moyenne (Moyenne en °C)")
    p = block("Précipitations : Hauteur moyenne mensuelle (mm)")
    return {"id": g["id"], "name": g["name"].strip(), "alt": int(g["alt"]), "lat": lat, "lon": lon, "period": period,
            "edited": edited, "exceptions": exceptions, "file": os.path.basename(path),
            "t_mean": t[12] if t else None, "t_months": t[:12] if t else None,
            "p_year": p[12] if p else None, "p_months": p[:12] if p else None,
            "frost_days": days("Tn <= 0°C"), "hot_days": days("Tx >= 30°C")}


def _read_url(url: str) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": "appli-psg/1.0"})
    with urllib.request.urlopen(req, timeout=180) as r:
        return r.read()


def department_urls(catalogue: dict, dep: str) -> list[str]:
    """Adresses des fiches d'un département : les deux premiers chiffres de l'indicatif Météo-France (« 20 » en Corse)."""
    head = "20" if dep.upper() in ("2A", "2B") else dep.zfill(2)
    urls = set()
    for r in catalogue.get("resources", []):
        m = FICHE_URL.fullmatch(r.get("url") or "")
        if m and m.group(1).startswith(head):
            urls.add(m.group(0))
    return sorted(urls)


def fetch(dep: str, folder: str, read=None) -> int:
    """Lot G185 : télécharge dans folder/raw les fiches climatologiques du département (hors Git), avec leurs adresses et
    leurs empreintes. Le dossier n'est créé qu'une fois tout reçu : un téléchargement interrompu ne laisse rien."""
    read = read or _read_url
    urls = department_urls(json.loads(read(CATALOGUE).decode("utf-8")), dep)
    if not urls:
        raise SystemExit(f"aucune fiche climatologique de Météo-France trouvée pour le département {dep}")
    got = [(u, read(u)) for u in urls]
    os.makedirs(os.path.join(folder, "raw"), exist_ok=True)
    sums = []
    for u, data in got:
        name = u.rsplit("/", 1)[1]
        open(os.path.join(folder, "raw", name), "wb").write(data)
        sums.append(f"{hashlib.sha256(data).hexdigest()} *raw/{name}\n")
    open(os.path.join(folder, "urls.txt"), "w", encoding="utf-8", newline="\n").write("".join(u + "\n" for u, _ in got))
    open(os.path.join(folder, "SHA256SUMS.txt"), "w", encoding="utf-8", newline="\n").write("".join(sums))
    return len(got)


def distance_km(lon1: float, lat1: float, lon2: float, lat2: float) -> float:
    r = 6371.0
    p1, p2 = math.radians(lat1), math.radians(lat2)
    dp, dl = p2 - p1, math.radians(lon2 - lon1)
    h = math.sin(dp / 2) ** 2 + math.cos(p1) * math.cos(p2) * math.sin(dl / 2) ** 2
    return 2 * r * math.asin(math.sqrt(h))


def summarize(parcels: dict[str, list], fiches_dir: str, n: int, forest_alt: float | None = None) -> dict:
    pts = [pt for ps in parcels.values() for p in ps for pt in p[0]]
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    st, unread = [], []
    for f in sorted(glob.glob(os.path.join(fiches_dir, "FICHECLIM_*.data"))):
        try:
            st.append(parse_fiche(f))
        except (ValueError, UnicodeDecodeError):      # une fiche illisible ne doit pas priver la forêt des autres
            unread.append(os.path.basename(f))
    if unread:
        print("fiches illisibles, écartées : " + ", ".join(unread))
    st = [s for s in st if s["t_mean"] is not None and s["p_year"] is not None]   # fiches précipitations-températures
    for s in st:
        s["distance_km"] = distance_km(cx, cy, s["lon"], s["lat"])
        s["alt_gap_m"] = (s["alt"] - forest_alt) if forest_alt is not None else None
    st.sort(key=lambda s: s["distance_km"])
    return {"centre": [cx, cy], "forest_alt_mean": forest_alt, "n_fiches_pt": len(st), "stations": st[:n]}


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--parcels", required=True)
    ap.add_argument("--fiches", required=True)
    ap.add_argument("--relief", help="relief.json, pour afficher l'écart d'altitude")
    ap.add_argument("--n", type=int, default=3)
    ap.add_argument("--out", required=True)
    a = ap.parse_args(argv)
    alt = json.load(open(a.relief, encoding="utf-8"))["all"]["alt_mean"] if a.relief else None
    res = summarize(relief.load_parcels(a.parcels), a.fiches, a.n, alt)
    for s in res["stations"]:
        print(f"{s['name']:<30} {s['distance_km']:5.1f} km  alt {s['alt']} m  T {s['t_mean']} °C  P {s['p_year']} mm  "
              f"gel {s['frost_days']} j  Tx>=30 {s['hot_days']} j  ({s['period']})")
    json.dump(res, open(a.out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
