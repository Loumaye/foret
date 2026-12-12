#!/usr/bin/env python3
"""Plan d'inventaire statistique (lot PSG-G36) : nombre de placettes par strate et grille régulière sur la carte.

Méthode acceptée par François le 12/12/2026 à 12 h 17 (heure de Paris), sur la proposition écrite dans le fil :
- formule classique de l'échantillonnage : n = (t × CV / E)², par strate ;
- CV (variabilité attendue, en %) et E (précision visée, demi-largeur de l'intervalle de confiance, en % de la moyenne)
  sont **donnés par l'utilisateur** pour chaque strate ; l'appli n'en propose aucun ;
- t : quantile de Student à 95 % de confiance (bilatéral), à n − 1 degrés de liberté (calcul itératif) ;
- correction de population finie n = n0 / (1 + n0 / N), N = surface de la strate / surface d'une placette (rayon de la
  fiche de terrain, 17,84 m) — correction d'échantillonnage standard, signalée telle quelle ;
- placettes posées sur une grille carrée régulière d'écart √(surface / n), décalée au hasard (graine notée), centres à
  l'intérieur des unités de la strate ; si la grille en donne moins que n, l'écart est réduit pas à pas (noté).
Strates : types de peuplement des unités ; sans type, toute la forêt forme une seule strate.
Après les premières placettes, le CV réel se calcule à partir des relevés (étape suivante, hors de ce module).
"""
from __future__ import annotations

import csv
import datetime as dt
import json
import math
import os
import random
import unicodedata

CONFIDENCE = 0.95
METHOD = ("n = (t × CV / E)² par strate, t de Student à 95 % (n − 1 degrés de liberté), correction de population finie "
          "N = surface / surface d'une placette ; grille carrée régulière décalée au hasard")
APPROVAL = "méthode acceptée par François le 12/12/2026 (12 h 17, heure de Paris) ; CV et précision donnés par l'utilisateur"


METHOD_FOREST = ("n = (t × CV / E)² pour toute la forêt (précision visée sur la moyenne de la forêt), t de Student à 95 %, "
                 "correction de population finie ; une seule grille régulière décalée au hasard sur toutes les unités, donc "
                 "placettes réparties entre strates à proportion de leur surface")
APPROVAL_FOREST = ("correction du 12/12/2026 après la remarque de François (« beaucoup trop de points ») : même formule, précision "
                   "visée sur toute la forêt et non dans chaque strate ; mode « par strate » gardé au choix")


class PlanError(ValueError):
    pass


# ---------------------------------------------------------------- loi de Student (sans bibliothèque extérieure)
def _betacf(a: float, b: float, x: float) -> float:
    """Fraction continue de la fonction bêta incomplète (méthode de Lentz)."""
    tiny, qab, qap, qam = 1e-300, a + b, a + 1, a - 1
    c, d = 1.0, 1 - qab * x / qap
    d = 1 / (d if abs(d) > tiny else tiny)
    h = d
    for m in range(1, 300):
        m2 = 2 * m
        aa = m * (b - m) * x / ((qam + m2) * (a + m2))
        d = 1 + aa * d
        d = 1 / (d if abs(d) > tiny else tiny)
        c = 1 + aa / c if abs(1 + aa / c) > tiny else tiny
        h *= d * c
        aa = -(a + m) * (qab + m) * x / ((a + m2) * (qap + m2))
        d = 1 + aa * d
        d = 1 / (d if abs(d) > tiny else tiny)
        c = 1 + aa / c if abs(1 + aa / c) > tiny else tiny
        de = d * c
        h *= de
        if abs(de - 1) < 1e-14:
            break
    return h


def _ibeta(a: float, b: float, x: float) -> float:
    """Fonction bêta incomplète régularisée I_x(a, b)."""
    if x <= 0:
        return 0.0
    if x >= 1:
        return 1.0
    lb = math.lgamma(a + b) - math.lgamma(a) - math.lgamma(b) + a * math.log(x) + b * math.log(1 - x)
    if x < (a + 1) / (a + b + 2):
        return math.exp(lb) * _betacf(a, b, x) / a
    return 1 - math.exp(lb) * _betacf(b, a, 1 - x) / b


def t_cdf(t: float, df: float) -> float:
    x = df / (df + t * t)
    p = 0.5 * _ibeta(df / 2, 0.5, x)
    return 1 - p if t > 0 else p


def t_quantile(p: float, df: float) -> float:
    """Quantile de Student (p > 0,5), par dichotomie sur la fonction de répartition."""
    lo, hi = 0.0, 1000.0
    for _ in range(200):
        mid = (lo + hi) / 2
        if t_cdf(mid, df) < p:
            lo = mid
        else:
            hi = mid
    return (lo + hi) / 2


def precision_of(cv: float, k: int, big_n: float) -> float | None:
    """Précision (± % à 95 %) obtenue avec k placettes : même formule retournée, E = t(k − 1) × CV / √k × √(1 − k / N)."""
    if k < 2:
        return None
    return round(t_quantile(1 - (1 - CONFIDENCE) / 2, k - 1) * cv / math.sqrt(k) * math.sqrt(max(0.0, 1 - k / big_n)), 1)


def n_plots(cv: float, e: float, big_n: float) -> dict:
    """Nombre de placettes d'une strate : CV et E en %, N placettes possibles. Itère t(n − 1) jusqu'à stabilité."""
    n = 2
    for _ in range(100):
        t = t_quantile(1 - (1 - CONFIDENCE) / 2, max(n - 1, 1))
        n0 = (t * cv / e) ** 2
        n_new = max(2, math.ceil(n0 / (1 + n0 / big_n)))
        if n_new == n:
            break
        n = n_new
    return {"n": n, "t": round(t, 4), "n0": round(n0, 2), "N": round(big_n, 1)}


# ---------------------------------------------------------------- géométrie
def _ring_area(r: list) -> float:
    return abs(sum(r[i][0] * r[i + 1][1] - r[i + 1][0] * r[i][1] for i in range(len(r) - 1))) / 2


def polys_area(polys: list) -> float:
    return sum(_ring_area(p[0]) - sum(_ring_area(h) for h in p[1:]) for p in polys)


def _in_ring(x: float, y: float, r: list) -> bool:
    c, j = False, len(r) - 1
    for i in range(len(r)):
        (xi, yi), (xj, yj) = r[i], r[j]
        if (yi > y) != (yj > y) and x < (xj - xi) * (y - yi) / (yj - yi) + xi:
            c = not c
        j = i
    return c


def inside(x: float, y: float, polys: list) -> bool:
    return any(_in_ring(x, y, p[0]) and not any(_in_ring(x, y, h) for h in p[1:]) for p in polys)


def _seg_dist(px: float, py: float, a: list, b: list) -> float:
    dx, dy = b[0] - a[0], b[1] - a[1]
    t = 0.0 if dx == dy == 0 else max(0.0, min(1.0, ((px - a[0]) * dx + (py - a[1]) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - a[0] - t * dx, py - a[1] - t * dy)


def in_unit_share(x: float, y: float, r: float, polys: list, steps: int = 24) -> float:
    """Lot G41 — part du cercle de la placette (vu sur la carte, à plat) qui tombe dans son unité : 1 si le bord de
    l'unité est à plus d'un rayon du centre, sinon comptage sur une grille de (2·steps)² points du carré englobant.
    Information pour la lisière, à comparer à la « Perte de surface » notée sur le terrain ; rien n'est corrigé."""
    if all(_seg_dist(x, y, ring[i], ring[i + 1]) >= r for poly in polys for ring in poly for i in range(len(ring) - 1)):
        return 1.0 if inside(x, y, polys) else 0.0
    tot = ins = 0
    for i in range(2 * steps):
        for j in range(2 * steps):
            px, py = x - r + (i + 0.5) * r / steps, y - r + (j + 0.5) * r / steps
            if (px - x) ** 2 + (py - y) ** 2 <= r * r:
                tot += 1
                ins += inside(px, py, polys)
    return round(ins / tot, 2) if tot else 0.0


def _edges(points: list[dict], units: list[dict], radius_m: float, all_units: list[dict] | None = None) -> None:
    """Part du cercle dans l'unité de la placette et dans la forêt (toutes les unités)."""
    by = {u["code"]: u["polys"] for u in all_units or units}
    every = [p for u in all_units or units for p in u["polys"]]
    for pt in points:
        r = pt.setdefault("radius_m", radius_m)
        pt["area_m2"] = round(math.pi * r * r, 1)
        pt["in_unit"] = in_unit_share(pt["x"], pt["y"], r, by[pt["unit"]])
        pt["in_forest"] = 1.0 if pt["in_unit"] == 1.0 else in_unit_share(pt["x"], pt["y"], r, every)


def _edge_dist(x: float, y: float, polys: list) -> float:
    return min(_seg_dist(x, y, ring[i], ring[i + 1]) for poly in polys for ring in poly for i in range(len(ring) - 1))


def grid(units: list[dict], n: int, seed: int, margin: float = 0.0, min_spacing: float = 0.0, cap: float | None = None) -> dict:
    """Grille carrée sur les unités d'une strate ({code, polys}) : au moins n centres si possible. Avec `margin` (lot G42,
    demande de François : « toutes les placettes dans la parcelle »), un centre n'est gardé que si le bord de son unité
    est à au moins `margin` mètres (le rayon de la placette) : le cercle tient alors entièrement dans l'unité.
    L'écart n'est jamais réduit sous `min_spacing` (deux rayons : deux placettes ne se chevauchent pas).
    Avec `cap` (lot G43, rayon réduit en bordure) : `margin` est le rayon minimum choisi par l'utilisateur et chaque
    placette reçoit le rayon min(cap, distance au bord), arrondi au centimètre inférieur."""
    polys = [p for u in units for p in u["polys"]]
    area = polys_area(polys)
    xs = [x for p in polys for x, _ in p[0]]
    ys = [y for p in polys for _, y in p[0]]
    rnd = random.Random(seed)
    # un seul décalage au hasard ; avec la marge du bord (G42), 8 décalages tirés une fois pour toutes (graine) et le
    # calage retenu : celui qui atteint n au plus près, sinon celui qui donne le plus de centres ; la grille reste
    # régulière, seul son calage change
    offs = [(rnd.random(), rnd.random()) for _ in range(8 if margin else 1)]
    d = max(math.sqrt(area / n), min_spacing)
    steps = 0

    def lay(fx: float, fy: float) -> list:
        out = []
        x = min(xs) + fx * d
        while x <= max(xs):
            y = min(ys) + fy * d
            while y <= max(ys):
                for u in units:
                    if inside(x, y, u["polys"]):
                        dist = _edge_dist(x, y, u["polys"]) if margin else math.inf
                        if dist >= margin:
                            q = {"x": round(x, 2), "y": round(y, 2), "unit": u["code"]}
                            if cap:
                                q["radius_m"] = min(cap, math.floor(dist * 100) / 100)
                            out.append(q)
                        break
                y += d
            x += d
        return out
    while True:
        tries = [lay(fx, fy) for fx, fy in offs]
        ok = [t for t in tries if len(t) >= n]
        pts = min(ok, key=len) if ok else max(tries, key=len)      # le plus proche de n, sinon le plus fourni
        if len(pts) >= n or steps >= 60 or d * 0.97 < min_spacing:
            break
        d *= 0.97
        steps += 1
    return {"spacing_m": round(d, 2), "spacing_reduced_steps": steps, "points": pts}


# ---------------------------------------------------------------- plan
def strata_of(units: list[dict]) -> list[dict]:
    """Strates : unités regroupées par type de peuplement ; sans type, une seule strate « toute la forêt »."""
    if not any(u.get("type") for u in units):
        return [{"id": "foret", "label": "Toute la forêt (aucun type de peuplement)", "units": units}]
    out: dict[str, dict] = {}
    for u in units:
        k = u.get("type") or "sans-type"
        out.setdefault(k, {"id": k, "label": (k + " · " + u["label"]) if u.get("type") else "Unités sans type", "units": []})
        out[k]["units"].append(u)
    return sorted(out.values(), key=lambda s: (s["id"] == "sans-type", int(s["id"][1:]) if s["id"][1:].isdigit() else 999, s["id"]))


def _cv_e(p: dict, what: str) -> tuple[float, float]:
    try:
        cv, e = float(p.get("cv")), float(p.get("e"))
    except (TypeError, ValueError):
        raise PlanError(f"{what} : CV et précision à donner (en %)")
    if not (1 <= cv <= 300) or not (1 <= e <= 100):
        raise PlanError(f"{what} : CV entre 1 et 300 %, précision entre 1 et 100 %")
    return cv, e


def _shape(radius_m: float, inner: bool, min_r: float | None) -> tuple[float, float | None]:
    """(marge au bord, plafond du rayon) : rayon réduit si min_r, cercle entier si inner, sinon cercles qui débordent."""
    if min_r is not None:
        try:
            min_r = float(min_r)
        except (TypeError, ValueError):
            raise PlanError("rayon minimum illisible")
        if not 0 < min_r <= radius_m:
            raise PlanError(f"rayon minimum entre 0 et {radius_m} m")
        return min_r, radius_m
    return (radius_m if inner else 0.0), None


def compute_forest(units: list[dict], p: dict, radius_m: float, seed: int, inner: bool = False, min_r: float | None = None) -> dict:
    """Lot G38 — précision visée sur la moyenne de TOUTE la forêt (mode par défaut) : n = (t × CV / E)² une seule fois
    pour la forêt, puis une seule grille régulière sur toutes les unités ; chaque strate reçoit donc des placettes à
    proportion de sa surface (répartition proportionnelle, Cochran 1977, § 5.5). Une strate trop petite pour la maille
    peut n'en recevoir aucune : c'est signalé, rien n'est ajouté d'office."""
    cv, e = _cv_e(p, "Forêt")
    plot_m2 = math.pi * radius_m ** 2
    area = sum(polys_area(u["polys"]) for u in units)
    if area < plot_m2:
        raise PlanError("forêt plus petite qu'une placette")
    r = n_plots(cv, e, area / plot_m2)
    margin, cap = _shape(radius_m, inner, min_r)
    g = grid(units, r["n"], seed, margin, 2 * radius_m, cap)
    _edges(g["points"], units, radius_m)
    for i, pt in enumerate(g["points"], 1):
        pt["id"] = f"P{i}"
    out = []
    for st in strata_of(units):
        codes = {u["code"] for u in st["units"]}
        pts = [pt for pt in g["points"] if pt["unit"] in codes]
        for pt in pts:
            pt["stratum"] = st["id"]
        a_h = sum(polys_area(u["polys"]) for u in st["units"])
        out.append({"id": st["id"], "label": st["label"], "units": sorted(codes), "area_ha": round(a_h / 10000, 4),
                    "obs_link": str((p.get("obs_links") or {}).get(st["id"]) or "")[:120], "n": len(pts),
                    "spacing_m": g["spacing_m"], "rate": round(sum(q["area_m2"] for q in pts) / a_h, 4) if a_h else 0, "points": pts})
    return {"method": METHOD_FOREST, "approval": APPROVAL_FOREST, "mode": "foret", "inner": inner or cap is not None,
            "min_radius_m": margin if cap else None, "confidence": CONFIDENCE, "radius_m": radius_m,
            "seed": seed, "forest": {"cv": cv, "e": e, **r, "e_reached": precision_of(cv, len(g["points"]), area / plot_m2),
                                     "area_ha": round(area / 10000, 4), "spacing_m": g["spacing_m"],
                                     "spacing_reduced_steps": g["spacing_reduced_steps"],
                                     "rate": round(sum(q["area_m2"] for q in g["points"]) / area, 4),
                                     "reduced": sum(1 for q in g["points"] if q["radius_m"] < radius_m)},
            "strata": out, "total": len(g["points"])}


def compute(units: list[dict], params: dict, radius_m: float, seed: int | None = None, inner: bool = False,
            min_r: float | None = None) -> dict:
    """Plan complet. Mode « forêt » si params = {"foret": {"cv", "e"}} (lot G38, par défaut à l'écran) ; sinon mode « par
    strate » du lot G36 : params = {strate: {"cv": %, "e": %}}, chaque strate avec ses deux valeurs."""
    if not units:
        raise PlanError("aucune unité de gestion avec un contour")
    plot_m2 = math.pi * radius_m ** 2
    seed = random.SystemRandom().randrange(1, 10 ** 6) if seed is None else int(seed)
    if isinstance((params or {}).get("foret"), dict):
        return compute_forest(units, params["foret"], radius_m, seed, inner, min_r)
    margin, cap = _shape(radius_m, inner, min_r)
    out, k = [], 0
    for s in strata_of(units):
        p = (params or {}).get(s["id"]) or {}
        cv, e = _cv_e(p, s["label"])
        area = sum(polys_area(u["polys"]) for u in s["units"])
        if area < plot_m2:
            raise PlanError(f"{s['label']} : surface plus petite qu'une placette")
        r = n_plots(cv, e, area / plot_m2)
        g = grid(s["units"], r["n"], seed + k, margin, 2 * radius_m, cap)
        _edges(g["points"], s["units"], radius_m, units)
        k += 1
        out.append({"id": s["id"], "label": s["label"], "units": [u["code"] for u in s["units"]], "area_ha": round(area / 10000, 4),
                    "cv": cv, "e": e, "obs_link": str(p.get("obs_link") or "")[:120], **r,
                    "rate": round(sum(q["area_m2"] for q in g["points"]) / area, 4), **g})
    n = 0
    for s in out:
        for pt in s["points"]:
            n += 1
            pt["id"] = f"P{n}"
            pt["stratum"] = s["id"]
    return {"method": METHOD, "approval": APPROVAL, "mode": "strate", "inner": inner or cap is not None,
            "min_radius_m": margin if cap else None, "confidence": CONFIDENCE, "radius_m": radius_m, "seed": seed,
            "strata": out, "total": n}


# ---------- CV mesuré (lot PSG-G37) : la variabilité réelle, une fois des placettes passées par le calcul d'inventaire ----------
OBS_METRICS = (("g_ha", "surface terrière (m²/ha)"), ("n_ha", "tiges à l'hectare"))


def _norm(t: str) -> str:
    """Libellé comparable : minuscules, sans accents, tirets et apostrophes comme des espaces."""
    t = unicodedata.normalize("NFKD", str(t or "").lower())
    t = "".join(c for c in t if not unicodedata.combining(c))
    return " ".join(t.replace("-", " ").replace("'", " ").replace("’", " ").split())


def observed(inv_dir: str | None) -> dict:
    """Valeurs par placette du calcul d'inventaire (run strict, `db4c_results.csv`), regroupées par strate : nombre de
    placettes, moyenne, écart-type et CV = écart-type / moyenne (en %). Aucune valeur n'est recalculée à partir des
    comptages : on lit les valeurs par placette du moteur d'inventaire. Moins de 2 placettes : CV non évaluable."""
    res = os.path.join(inv_dir or "", "db4c_results.csv")
    runs = os.path.join(inv_dir or "", "db4c_runs.csv")
    if not inv_dir or not os.path.exists(res) or not os.path.exists(runs):
        return {"status": "NON_EVALUABLE", "reason": "aucun calcul d'inventaire pour cette forêt (placettes pas encore reportées "
                                                     "dans le classeur d'inventaire puis calculées)", "strata": {}}
    strict = [r for r in csv.DictReader(open(runs, encoding="utf-8")) if r.get("coverage_policy") == "strict"]
    if len(strict) != 1:
        return {"status": "NON_EVALUABLE", "reason": f"{len(strict)} calcul(s) strict(s) d'inventaire (1 attendu)", "strata": {}}
    vals: dict[str, dict[str, dict[str, float]]] = {}
    for r in csv.DictReader(open(res, encoding="utf-8")):
        if (r["run_id"] != strict[0]["run_id"] or r["scope"] != "plot" or r["species_label"] or r["class_label"]
                or r["metric_code"] not in dict(OBS_METRICS) or r["status"] != "COMPUTED" or r["value"] in ("", None)):
            continue
        vals.setdefault(r["stratum"], {}).setdefault(r["metric_code"], {})[r["plot_locator"]] = float(r["value"])
    def stats(ms: dict) -> dict:
        o = {}
        for k, lab in OBS_METRICS:
            v = list((ms.get(k) or {}).values())
            m = sum(v) / len(v) if v else 0.0
            if len(v) < 2 or m <= 0:
                o[k] = {"status": "NON_EVALUABLE", "n": len(v), "label": lab,
                        "reason": "moins de 2 placettes" if len(v) < 2 else "moyenne nulle"}
                continue
            sd = math.sqrt(sum((x - m) ** 2 for x in v) / (len(v) - 1))
            o[k] = {"status": "COMPUTED", "n": len(v), "label": lab, "mean": round(m, 4), "sd": round(sd, 4),
                    "cv": round(100 * sd / m, 1)}
        return o
    out = {name: stats(ms) for name, ms in vals.items()}
    pooled: dict[str, dict[str, float]] = {}                      # toutes les placettes de la forêt, strates confondues (G38)
    for name, ms in vals.items():
        for k, d in ms.items():
            pooled.setdefault(k, {}).update({(name, loc): x for loc, x in d.items()})
    return {"status": "COMPUTED", "source": os.path.basename(res) + ", calcul strict " + strict[0]["run_id"][:8], "strata": out,
            "all": stats(pooled)}


def match_observed(strata: list[dict], obs: dict, links: dict | None = None) -> dict:
    """Strate du plan ↔ strate du calcul d'inventaire : d'abord la « Strate d'inventaire » notée pour le type dans la
    feuille Peuplements de la fiche (`links`), sinon le même libellé (casse, accents et tirets ignorés), sinon rien :
    l'utilisateur choisit à l'écran. Aucun rapprochement approximatif."""
    by = {_norm(k): k for k in (obs.get("strata") or {})}
    out = {}
    for st in strata:
        if (links or {}).get(st["id"]) in (obs.get("strata") or {}):
            out[st["id"]] = links[st["id"]]
            continue
        labels = {_norm(u.get("label")) for u in st["units"] if u.get("label")}
        hit = [by[x] for x in labels if x in by]
        if st["id"] == "foret" and len(by) == 1:
            hit = list(by.values())
        out[st["id"]] = hit[0] if len(hit) == 1 else None
    return out


# ---------- Repères des documents fournis et des autres forêts (lot PSG-G39) ----------
# Énoncés relevés dans les documents remis ou téléchargés à la demande de François (sources/corpus/inventory) : ils
# restent UNREVIEWED / activation NONE ; affichés à côté du calcul, cités tels quels, jamais appliqués d'office.
REF_KEYS = {
    "fr-web-eforown-inventaire-echantillonnage": ["ECH-01", "ECH-02", "ECH-02b", "ECH-03", "ECH-03b", "ECH-03c", "ECH-04", "ECH-11"],
    "fr-web-foret-nature-144-inventaires-amenagement-2017": ["IFA-01", "IFA-02", "IFA-03", "IFA-04", "IFA-05"],
    "fr-web-efg-inventaire-couvert-continu": ["EFG-10", "EFG-11"],
    "fr-web-psdrf-notice-2012": ["PSDRF-02"],
    "fr-cnpf-brochure-sylviculture-feuillus-irreguliers-2017": ["SFI-13"],
}
REF_TITLES = {
    "fr-web-eforown-inventaire-echantillonnage": "eforOwn, « Techniques d'inventaire forestier par échantillonnage systématique » (2019)",
    "fr-web-foret-nature-144-inventaires-amenagement-2017": "Forêt.Nature n° 144, « Inventaires forestiers d'aménagement » (2017, Wallonie)",
    "fr-web-efg-inventaire-couvert-continu": "Inventaire en forêt à couvert continu (protocole EFG)",
    "fr-web-psdrf-notice-2012": "PSDRF, notice du protocole de suivi des réserves forestières (2012)",
    "fr-cnpf-brochure-sylviculture-feuillus-irreguliers-2017": "CNPF, brochure « Sylviculture des feuillus irréguliers » (2017)",
}
REF_DIR = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "sources", "corpus", "inventory")


def references(ref_dir: str = REF_DIR) -> list[dict]:
    """Repères chiffrés sur l'échantillonnage, tels que relevés (extrait, page, statut, ambiguïtés ouvertes)."""
    out = []
    for lot, keys in REF_KEYS.items():
        path = os.path.join(ref_dir, lot + ".statements.json")
        if not os.path.exists(path):
            continue
        d = json.load(open(path, encoding="utf-8"))
        amb = {k: a.get("title", "") for k, a in (d.get("ambiguities") or {}).items() if a.get("status") == "OPEN"}
        by = {e.get("key"): e for e in d.get("entries") or []}
        ents = []
        for k in keys:
            e = by.get(k)
            if e:
                opened = [amb[a] for a, x in (d.get("ambiguities") or {}).items() if a in amb and k in (x.get("entries") or [])]
                ents.append({"key": k, "page": e.get("file_page"), "excerpt": e.get("excerpt", ""), "open": opened})
        if ents:
            out.append({"lot": lot, "title": REF_TITLES.get(lot, lot), "scope": (d.get("scope_note") or "").split(" ; ")[0][:400], "review": d.get("review_status"),
                        "activation": d.get("activation"), "entries": ents})
    return out


def other_forests(entries: list[dict], current: str) -> list[dict]:
    """CV mesurés dans les autres forêts du PC (liste des PSG) qui ont un calcul d'inventaire : repères de variabilité
    pour une forêt pas encore inventoriée. Rien n'est repris d'office."""
    out = []
    for x in entries:
        cfg = x.get("config") or ""
        if not cfg or os.path.normcase(os.path.abspath(cfg)) == os.path.normcase(os.path.abspath(current or "")) or not os.path.exists(cfg):
            continue
        inv = ((json.load(open(cfg, encoding="utf-8")).get("build") or {}).get("--inventory"))
        o = observed(inv) if inv else {"status": "NON_EVALUABLE"}
        if o["status"] == "COMPUTED":
            out.append({"property": x.get("property") or cfg, "source": o["source"], "all": o["all"], "strata": o["strata"]})
    return out


# ---------- Placettes prévues faites (lot PSG-G40) ----------
def done_plots(releves_dir: str, plan: dict | None) -> dict:
    """Placettes prévues déjà relevées, d'après les relevés du téléphone importés (`releves-terrain/<id>/releve.json`) :
    une placette du relevé compte pour la placette prévue qu'elle désigne (champ « plan », posé par le téléphone ou
    choisi dans la fiche), sinon pour celle dont le cercle (rayon de la fiche) contient sa position GPS."""
    out: dict[str, dict] = {}
    pts = [q for s in (plan or {}).get("strata") or [] for q in s.get("points") or []]
    if not pts or not os.path.isdir(releves_dir or ""):
        return out
    ids, radius = {q["id"] for q in pts}, float((plan or {}).get("radius_m") or 0)
    for rid in sorted(os.listdir(releves_dir)):
        f = os.path.join(releves_dir, rid, "releve.json")
        if not os.path.isfile(f):
            continue
        try:
            rel = json.load(open(f, encoding="utf-8"))
        except (OSError, ValueError):
            continue
        for p in rel.get("placettes") or []:
            if not isinstance(p, dict):
                continue
            pid, how = p.get("plan") if p.get("plan") in ids else None, "désignée"
            g = p.get("gps") if isinstance(p.get("gps"), dict) else {}
            if not pid and isinstance(g.get("x"), (int, float)) and isinstance(g.get("y"), (int, float)) and radius:
                near = min(pts, key=lambda q: math.hypot(q["x"] - g["x"], q["y"] - g["y"]))
                if math.hypot(near["x"] - g["x"], near["y"] - g["y"]) <= radius:
                    pid, how = near["id"], "position GPS"
            if pid and pid not in out:
                out[pid] = {"releve": rid, "n": str(p.get("n") or ""), "date": str(p.get("date") or ""), "how": how}
    return out


def save(folder: str, plan: dict) -> str:
    """Écrit inventaire/plan_placettes.json (version précédente gardée en .1.json, .2.json…) et un GeoJSON des points."""
    d = os.path.join(folder, "inventaire")
    os.makedirs(d, exist_ok=True)
    path = os.path.join(d, "plan_placettes.json")
    if os.path.exists(path):
        n = 1
        while os.path.exists(os.path.join(d, f"plan_placettes.{n}.json")):
            n += 1
        os.replace(path, os.path.join(d, f"plan_placettes.{n}.json"))
    plan = dict(plan, saved=dt.datetime.now().isoformat(timespec="seconds"))
    json.dump(plan, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    feats = [{"type": "Feature", "properties": {"placette": p["id"], "unite": p["unit"], "strate": p["stratum"]},
              "geometry": {"type": "Point", "coordinates": [p["x"], p["y"]]}} for s in plan["strata"] for p in s["points"]]
    json.dump({"type": "FeatureCollection", "name": "placettes_L93",
               "crs": {"type": "name", "properties": {"name": "urn:ogc:def:crs:EPSG::2154"}}, "features": feats},
              open(os.path.join(d, "placettes_L93.geojson"), "w", encoding="utf-8"), ensure_ascii=False)
    return path


def load(folder: str) -> dict | None:
    path = os.path.join(folder, "inventaire", "plan_placettes.json")
    return json.load(open(path, encoding="utf-8")) if os.path.exists(path) else None
