#!/usr/bin/env python3
"""Synthèse des placettes relevées au téléphone, par unité de gestion (lot G51, rubrique 4.3 rédigée par l'application).

Calculs explicites, sur les comptages tels que saisis (classes de diamètre de 5 cm, centre de classe en cm) :
- surface de la placette = π × rayon² × fraction conservée ; rayon : celui saisi sur la placette, sinon celui de la placette
  prévue (plan d'inventaire, réduit en bordure), sinon celui du plan ; fraction : « surface conservée », sinon 1 ;
- tiges/ha = nombre de tiges / surface (ha) ; G/ha = Σ n × π × (d / 200)² / surface (ha), d en cm ;
- moyenne des placettes de l'unité et erreur type (écart type / √n, n ≥ 2) ;
- composition : part de la surface terrière de toutes les placettes de l'unité, par essence ;
- diamètre moyen quadratique (lot G182) : dg = √(4 G / (π N)) sur les tiges de 10 cm et plus de toutes les placettes de
  l'unité (diamètre de l'arbre de surface terrière moyenne, définition usuelle ; aucun seuil, aucune interprétation) ;
- catégories de grosseur du SRGS de Bourgogne-Franche-Comté 2023, figure 14, page 43, « cas général » : perches 10 et
  15 cm, petits bois 20 et 25 cm, bois moyens 30 à 45 cm, gros bois 50 cm et plus, dont très gros bois 70 cm et plus ;
  les classes sous 10 cm sont comptées à part.

Bois sec sur pied (lot G145) : « counts » ne compte que les tiges vertes ; les tiges sèches viennent à part dans
« dead » (même forme, facultatif). Tous les chiffres ci-dessus restent ceux des tiges vertes. Pour le bois sec, à
part : nombre de tiges, tiges/ha et G/ha avec la même surface de placette et la même formule ; aucun volume (aucun tarif
validé pour le bois sec), aucun seuil, aucune interprétation.

Volume (lot G105) : seulement avec les tarifs que le gestionnaire a saisis et choisis (tarifs.py), BROUILLON ; sinon
aucun volume. Aucune hauteur dominante, aucun seuil d'interprétation.

  python tooling/psg/placettes_synthese.py --foret DOSSIER_PSG --out SYNTHESE.json
"""
from __future__ import annotations

import re
import argparse
import json
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
CATS = [("P", "perches (10 et 15 cm)", 10, 15), ("PB", "petits bois (20 et 25 cm)", 20, 25),
        ("BM", "bois moyens (30 à 45 cm)", 30, 45), ("GB", "gros bois (50 à 65 cm)", 50, 65),
        ("TGB", "très gros bois (70 cm et plus)", 70, 10 ** 6)]
SRGS_CATS = "SRGS Bourgogne-Franche-Comté 2023 (CNPF), figure 14, page 43, cas général"
DEAD_NO_VOLUME = "aucun tarif validé pour le bois sec"      # lot G145 : motif du volume NON_EVALUABLE du bois sec


def dead_rows(p: dict) -> list[tuple[str, float, float]]:
    """Tiges sèches sur pied d'une placette (lot G145) : [(essence, classe en cm, nombre)]. « dead » absent, mal formé ou
    une entrée illisible : ignoré, la placette n'est jamais écartée pour cela."""
    dead = p.get("dead")
    out = []
    for sp, cls in (dead.items() if isinstance(dead, dict) else []):
        for c, n in (cls.items() if isinstance(cls, dict) else []):
            d, k = (None if isinstance(v, bool) else num(v) for v in (c, n))
            if d is not None and d > 0 and k is not None and k > 0:
                out.append((str(sp), d, k))
    return out


def num(x) -> float | None:
    try:
        v = float(str(x).replace(",", ".").strip())
        return v if math.isfinite(v) else None
    except ValueError:
        return None


def plot_radius(p: dict, plan: dict | None) -> float | None:
    r = num(p.get("radius"))
    if r and r > 0:
        return r
    pts = [q for s in (plan or {}).get("strata", []) for q in s.get("points", [])] + list((plan or {}).get("points", []))
    q = next((q for q in pts if q.get("id") and q.get("id") == p.get("plan")), None)
    if q and num(q.get("radius_m")):
        return num(q["radius_m"])
    return num((plan or {}).get("radius_m"))


def synthesis(plots: list[dict], plan: dict | None, units: list[str], pick=None) -> dict:
    """`pick` : (unité, essence) → tarif du gestionnaire (tarifs.chooser) ; None : pas de volume."""
    import tarifs as tf
    by: dict[str, list] = {}
    rejected = []
    for p in plots:
        u = p.get("unit") or ""
        r = plot_radius(p, plan)
        frac = num(p.get("fraction")) or 1.0
        counts = p.get("counts") or {}
        if u not in units:
            rejected.append({"plot": p.get("n"), "reason": f"unité « {u} » inconnue"})
            continue
        if not r:
            rejected.append({"plot": p.get("n"), "reason": "rayon inconnu"})
            continue
        if not (0 < frac <= 1):
            rejected.append({"plot": p.get("n"), "reason": f"fraction conservée « {p.get('fraction')} » illisible"})
            continue
        area_ha = math.pi * r * r * frac / 10000
        n_ha, g_ha, sp_g, cat_g, small = 0.0, 0.0, {}, {c[0]: 0.0 for c in CATS}, 0
        n10, g10 = 0.0, 0.0                        # lot G182 : tiges de 10 cm et plus, pour le diamètre moyen quadratique
        for sp, cls in counts.items():
            for c, n in cls.items():
                d, k = num(c), num(n)
                if d is None or k is None:
                    continue
                g = k * math.pi * (d / 200) ** 2 / area_ha
                n_ha += k / area_ha
                g_ha += g
                sp_g[sp] = sp_g.get(sp, 0) + g
                cat = next((c0 for c0, _, lo, hi in CATS if lo <= d <= hi), None)
                if cat:
                    cat_g[cat] += g
                    n10 += k
                    g10 += k * math.pi * (d / 200) ** 2
                else:
                    small += k
        dr = dead_rows(p)                          # lot G145 : bois sec à part, jamais dans les chiffres des verts
        by.setdefault(u, []).append({"n": p.get("n"), "plan": p.get("plan"), "date": p.get("date"), "area_ha": area_ha,
                                     "n_ha": n_ha, "g_ha": g_ha, "sp_g": sp_g, "cat_g": cat_g, "small_stems": small,
                                     "n10": n10, "g10": g10,
                                     "vol": tf.plot_volume(u, counts, area_ha, pick) if pick else None, "dead": dr,
                                     "dead_n_ha": sum(k for _, _, k in dr) / area_ha,
                                     "dead_g_ha": sum(k * math.pi * (d / 200) ** 2 for _, d, k in dr) / area_ha})
    out = {}
    for u, ps in by.items():
        k = len(ps)

        def stat(key):
            v = [x[key] for x in ps]
            m = sum(v) / k
            se = (math.sqrt(sum((x - m) ** 2 for x in v) / (k - 1)) / math.sqrt(k)) if k >= 2 else None
            return {"mean": m, "se": se}
        tot_g = sum(x["g_ha"] for x in ps) or 0
        # lot G170 : composition triée par part décroissante puis par nom (les ex aequo changeaient d'ordre à chaque production)
        comp = {sp: sum(x["sp_g"].get(sp, 0) for x in ps) / tot_g for sp in {s for x in ps for s in x["sp_g"]}} if tot_g else {}
        cats = {c: sum(x["cat_g"][c] for x in ps) / tot_g for c, *_ in CATS} if tot_g else {}
        out[u] = {"plots": k, "plot_ids": [x["n"] for x in ps], "dates": sorted({x["date"] for x in ps if x["date"]}),
                  "n_ha": stat("n_ha"), "g_ha": stat("g_ha"),
                  "composition_g": dict(sorted(comp.items(), key=lambda kv: (-kv[1], kv[0]))), "categories_g": cats,
                  "small_stems": sum(x["small_stems"] for x in ps)}
        n10 = sum(x["n10"] for x in ps)
        if n10:                                    # lot G182 : dg = √(4 G / (π N)), tiges de 10 cm et plus de toutes les placettes
            out[u]["dg_cm"] = 200 * math.sqrt(sum(x["g10"] for x in ps) / (math.pi * n10))
        if pick:                                   # lot G105 : volume avec les tarifs du gestionnaire
            out[u]["v_ha"] = tf.unit_volume([x["vol"] for x in ps])
        if any(x["dead"] for x in ps):             # lot G145 : seulement quand du bois sec a été relevé dans l'unité
            whole = lambda v: int(v) if v == int(v) else v      # noqa: E731
            sp_n: dict = {}
            for x in ps:
                for sp, _, n in x["dead"]:
                    sp_n[sp] = sp_n.get(sp, 0) + n
            out[u]["dead"] = {"stems": whole(sum(sp_n.values())), "n_ha": stat("dead_n_ha"), "g_ha": stat("dead_g_ha"),
                              "by_species": {sp: whole(n) for sp, n in sorted(sp_n.items(), key=lambda kv: (-kv[1], kv[0]))}}
    return {"schema": "psg-synthese-placettes@1", "categories_source": SRGS_CATS,
            "categories": [{"code": c, "label": lab} for c, lab, _, _ in CATS], "units": out,
            "units_without_plots": [u for u in units if u not in out], "rejected": rejected}


def fr(x: float, nd: int = 0) -> str:
    return f"{x:,.{nd}f}".replace(",", " ").replace(".", ",")


def text_43(s: dict, labels: dict[str, str], table: bool = False) -> tuple[str, str] | None:
    """Proposition pour 4.3-2 : une phrase par unité relevée, chiffres de la synthèse. Lot G90 : avec table=True (tiges et
    surface terrière déjà dans le tableau qui précède), la phrase ne garde que la composition et les grosseurs."""
    if not s or not s.get("units"):
        return None
    lab = {c["code"]: c["label"] for c in s["categories"]}
    paras = []
    for u, x in sorted(s["units"].items(), key=lambda kv: [int(t) if t.isdigit() else t for t in re.split(r"(\d+)", kv[0])]):   # lot G86 : 1, 2, 3
        se = x["g_ha"]["se"]
        comp = [f"{sp} {fr(100 * v)} %" for sp, v in x["composition_g"].items() if v >= 0.05]
        cats = sorted(((c, v) for c, v in x["categories_g"].items() if v > 0), key=lambda kv: -kv[1])
        t = (f"{u}{' (' + labels[u] + ')' if labels.get(u) else ''} : " if table else
             f"{u}{' (' + labels[u] + ')' if labels.get(u) else ''} : {x['plots']} placette{'s' if x['plots'] > 1 else ''} "
             f"relevée{'s' if x['plots'] > 1 else ''}, {fr(x['n_ha']['mean'])} tiges/ha et {fr(x['g_ha']['mean'], 1)} m²/ha de "
             f"surface terrière" + (f" (erreur type {fr(se, 1)} m²/ha)" if se is not None else " (une seule placette : pas "
                                                                                        "d'erreur type)") + ". ")
        if comp:
            t += "Composition en surface terrière : " + ", ".join(comp) + ". "
        if cats:
            t += ("Répartition de la surface terrière par catégorie de grosseur : "
                  + ", ".join(f"{lab[c]} {fr(100 * v)} %" for c, v in cats) + ".")
        if x.get("dead"):                          # lot G145 : un fait, sans jugement ; rien quand il n'y en a pas
            dn, nm = x["dead"]["stems"], x["dead"]["n_ha"]["mean"]
            t = (t.rstrip() + f" Bois sec sur pied relevé : {fr(dn)} tige{'s' if dn > 1 else ''} sèche{'s' if dn > 1 else ''} "
                 f"comptée{'s' if dn > 1 else ''} sur {x['plots']} placette{'s' if x['plots'] > 1 else ''}, soit "
                 f"{fr(nm, 0 if nm >= 10 else 1)} tiges/ha et {fr(x['dead']['g_ha']['mean'], 2)} m²/ha de surface terrière, "
                 "hors des chiffres ci-dessus.")
        paras.append(t.strip())
    if any(x.get("dead") for x in s["units"].values()):        # lot G145 : pas de contradiction avec le bois sec compté
        paras.append("L'âge, la qualité, la vigueur et l'état sanitaire des arbres verts n'ont pas été relevés sur les "
                     "placettes : ils ne sont pas décrits ici. Seuls les arbres secs sur pied ont été comptés, à part.")
    else:
        paras.append("L'âge, la qualité, la vigueur et l'état sanitaire n'ont pas été relevés sur les placettes : ils ne sont pas "
                     "décrits ici.")
    if s.get("units_without_plots"):
        paras.append("Unités sans placette relevée : " + ", ".join(s["units_without_plots"]) + ".")
    return ("\n\n".join(paras), "placettes relevées au téléphone, calcul de l'application (surface de la placette, tiges et "
            f"surface terrière à l'hectare, moyenne et erreur type) ; catégories de grosseur : {s['categories_source']}")


def text_43_link(plan: dict | None, s: dict, units: list[dict]) -> tuple[str, str] | None:
    """Proposition pour 4.3-1 : strates du plan d'inventaire ↔ unités et types de peuplement."""
    strata = (plan or {}).get("strata") or []
    if not strata:
        return None
    code_of = {u["code"]: (u.get("stand_type_code") or "") for u in units}
    if all(len(st.get("units", [])) == 1 and code_of.get(st["units"][0]) == st.get("id") for st in strata):
        return ("Chaque strate d'inventaire correspond à un type de peuplement ("     # lot G90 : dit en une phrase courte
                + ", ".join(st["id"] for st in strata) + ").", "plan d'inventaire de l'application")
    lab = {u["code"]: (u.get("stand_type_code") or "") for u in units}
    parts = [f"strate {st['id']} → unité{'s' if len(st.get('units', [])) > 1 else ''} {', '.join(st.get('units', []))}"
             + (f" (type {', '.join(sorted({lab.get(x) for x in st.get('units', []) if lab.get(x)}))})"
                if any(lab.get(x) for x in st.get("units", [])) else "")
             for st in strata]
    return ("Les strates du plan d'inventaire suivent les types de peuplement : " + " ; ".join(parts) + ".",
            "plan d'inventaire de l'application")


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--foret", required=True, help="dossier du PSG (releves-terrain/, inventaire/plan_placettes.json)")
    ap.add_argument("--reconstruction", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args(argv)
    sys.path.insert(0, HERE)
    import reception

    class _S:  # noqa: N801 — juste le chemin de la fiche attendu par reception.received
        form = os.path.join(a.foret, "fiche.xlsx")
    plots = reception.plots(_S())["plots"]
    pp = os.path.join(a.foret, "inventaire", "plan_placettes.json")
    plan = json.load(open(pp, encoding="utf-8")) if os.path.exists(pp) else None
    recon = json.load(open(a.reconstruction, encoding="utf-8"))
    s = synthesis(plots, plan, [u["code"] for u in recon["units"]])
    s["plan"] = plan and {"strata": [{"id": x["id"], "units": x.get("units", [])} for x in plan.get("strata", [])]}
    json.dump(s, open(a.out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(f"{sum(x['plots'] for x in s['units'].values())} placettes, {len(s['units'])} unités, {len(s['rejected'])} écartées")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
