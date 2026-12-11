#!/usr/bin/env python3
"""Pré-diagnostic des stations à distance (lot PSG-G13) : faits par unité de gestion, contrôle des propositions de
l'assistant, document Word « lecture IA, à vérifier ».

Deux côtés. L'application calcule les faits de chaque unité à partir de fichiers déjà produits (altitude, pente et
exposition sur la grille IGN de relief.py, formations de la BD Charm-50 comme geologie.py, hauteur dominante LiDAR,
observations des feuilles Sol et Flore) et vérifie le fichier de propositions. L'assistant écrit ce fichier : pour chaque
unité, les unités du guide possibles, celles qu'il écarte, des indices sourcés et les observations qui trancheraient.

Une unité du guide n'est écartée que par un critère de la liste fermée CRITERIA (critères chiffrés écrits dans la clé du
guide, page citée) ; la valeur est relue ici dans les faits, jamais recopiée du fichier de propositions ; une valeur à
moins de l'incertitude de lecture du seuil, une observation arrêtée avant la profondeur du critère ou un relevé dont
l'unité est incertaine (« 1-T3 ou 2-T3 ») n'écartent rien. L'application ne détermine pas la station.
Bibliothèque standard uniquement.

  python tooling/psg/prediag.py --manifest MANIFEST.json --unites UNITES_L93.geojson --relief-grid GRILLE.json
         --relief RELIEF.json --geologie-layer COUCHE_S_FGEOL --hauteurs HAUTEURS.json --answers FICHE.xlsx
         --guide GUIDE.json --propositions PROPOSITIONS.json --out PREDIAG.docx --out-json PREDIAG.json
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_psg_docx as g  # noqa: E402
import geologie  # noqa: E402
import psg_form as f  # noqa: E402
import relief  # noqa: E402

SCHEMA = "prediag-stations-v1"
GUIDE_UNITS = set(range(1, 14))
GEOL_STEP_M = 10.0
# Critères qui peuvent écarter une unité du guide : libellé (nos mots), page imprimée de la clé, unités écartées, valeur
# comparée, seuil écrit dans la clé, incertitude de lecture (relevés papier transcrits : limites lues à ± 5 cm).
CRITERIA = {
    "altitude_sous_500m": {
        "label": "altitude de la propriété partout inférieure à 500 m : la clé réserve les hêtraies montagnardes aux "
                 "altitudes supérieures à 700 m, au plus bas 500 m en versant pentu exposé au nord",
        "page": 20, "excludes": {5, 6}, "value": "alt_max_propriete", "op": "<", "threshold": 500.0, "margin": 0.0},
    "sol_plus_de_30cm": {
        "label": "sol de plus de 30 cm d'épaisseur au point sondé (la clé oppose ce cas au sol superficiel sur escarpement)",
        "page": 21, "excludes": {12}, "value": "depth", "op": ">", "threshold": 30.0, "margin": 5.0},
    "pas_de_taches_avant_50cm": {
        "label": "sondage poursuivi au-delà de 50 cm sans taches d'hydromorphie avant 50 cm",
        "page": 21, "excludes": {9, 13}, "value": "first_spot_or_depth", "op": ">", "threshold": 50.0, "margin": 5.0},
    "taches_avant_50cm": {
        "label": "taches d'hydromorphie apparues à moins de 50 cm",
        "page": 21, "excludes": {7, 8, 10, 11, 12}, "value": "first_spot", "op": "<", "threshold": 50.0, "margin": 5.0},
}


def _sha(path: str) -> str:
    return hashlib.sha256(open(path, "rb").read()).hexdigest()


def _num(x) -> float | None:
    try:
        return float(str(x).replace(",", ".").strip())
    except ValueError:
        return None


def load_units_l93(path: str) -> dict[str, list]:
    """{code: [polygones [[anneau], …]]} en Lambert-93 depuis le GeoJSON des unités (propriété « unite »)."""
    out: dict[str, list] = {}
    for ft in json.load(open(path, encoding="utf-8"))["features"]:
        geo = ft["geometry"]
        polys = geo["coordinates"] if geo["type"] == "MultiPolygon" else [geo["coordinates"]]
        out.setdefault(ft["properties"]["unite"], []).extend(polys)
    return out


def unit_facts(man: dict, units_l93: dict[str, list], grid: dict | None, relief_all: dict | None, layer: str | None,
               heights: dict | None, soil: list[dict], flora: list[dict]) -> dict:
    """Faits par unité de gestion, recalculés à chaque fois (aucune interprétation)."""
    codes = [u["code"] for u in man["units_list"]]
    missing = [c for c in codes if c not in units_l93]
    if missing:
        raise SystemExit(f"contours absents pour : {', '.join(missing)}")
    lam = geologie.Lambert(geologie.read_prj(layer + ".prj")) if layer else None
    wgs = None
    if lam:
        wgs = {c: [[[lam.inverse(x, y) for x, y in ring] for ring in p] for p in units_l93[c]] for c in codes}
    rel = relief.summarize(wgs, grid)["parcels"] if (grid and wgs) else {}
    geo = geologie.summarize(wgs, layer, GEOL_STEP_M) if wgs else None
    descr = {fo["notation"]: fo["descr"] for fo in (geo or {}).get("formations", [])}
    hmap = {r["unite"]: r for r in (heights or {}).get("unites", []) if r.get("status") == "COMPUTED"}
    soil_ok, soil_bad = g.validate_soil(soil, man["units_list"], g.SOIL_NUMERIC)
    flora_ok, flora_bad = g.validate_flora(flora, man["units_list"])
    out: dict = {"property": {"alt_max_propriete": (relief_all or {}).get("alt_max"),
                              "alt_min_propriete": (relief_all or {}).get("alt_min")},
                 "rows_rejected": [f"Sol {r} : {w}" for r, w in soil_bad] + [f"Flore {r} : {w}" for r, w in flora_bad],
                 "units": {}}
    for u in man["units_list"]:
        c = u["code"]
        gc = (geo or {}).get("parcels", {}).get(c, {})
        n = sum(gc.values())
        mine = lambda rows: [r for r in rows if r["unit"] == c or c in r.get("units_possible", [])]  # noqa: E731
        out["units"][c] = {
            "stand": u.get("stand", ""), "area": u.get("area", ""),
            "relief": rel.get(c, {"n_points": 0}),
            "geologie": [{"notation": k, "descr": descr.get(k, ""), "share": v / n} for k, v in
                         sorted(gc.items(), key=lambda kv: -kv[1])] if n else [],
            "hdom_lidar": (hmap.get(c) or {}).get("hdom_lidar"),
            "soil": [{k: r.get(k, "") for k in ("unit", "date", "sounding", "topo", "depth", "rust_cm", "grey_cm",
                                                "tex_top", "tex_deep", "stones", "litter")} | {"certain": not r.get("units_possible")}
                     for r in mine(soil_ok)],
            "flora": sorted({r["species"] for r in mine(flora_ok)}),
        }
    return out


def _value(crit: dict, facts: dict, unit: str, sounding: str | None) -> tuple[float | None, str]:
    """Valeur comparée au seuil, lue dans les faits ; (None, motif) si elle ne peut pas servir."""
    if crit["value"] == "alt_max_propriete":
        v = facts["property"].get("alt_max_propriete")
        return (v, "") if v is not None else (None, "altitude maximale de la propriété inconnue")
    rows = [r for r in facts["units"][unit]["soil"] if r["sounding"] == (sounding or "")]
    if len(rows) != 1:
        return None, f"sondage « {sounding} » introuvable (ou en double) pour l'unité {unit}"
    r = rows[0]
    if not r["certain"]:
        return None, f"sondage « {sounding} » rattaché à « {r['unit']} » : unité incertaine, il n'écarte rien"
    depth = _num(r["depth"])
    spots = [x for x in (_num(r["rust_cm"]), _num(r["grey_cm"])) if x is not None]
    if crit["value"] == "depth":
        return (depth, "") if depth is not None else (None, "profondeur atteinte non notée")
    if crit["value"] == "first_spot":
        return (min(spots), "") if spots else (None, "aucune tache notée")
    # first_spot_or_depth : profondeur des premières taches, ou profondeur atteinte sans taches
    if spots:
        return min(spots), ""
    return (depth, "") if depth is not None else (None, "profondeur atteinte non notée")


def check_proposals(props: dict, facts: dict, guide: dict) -> list[str]:
    """Erreurs du fichier de propositions (liste vide : conforme)."""
    err = []
    if props.get("schema") != SCHEMA:
        err.append(f"schéma « {props.get('schema')} » (attendu {SCHEMA})")
    if props.get("verified_by_user") is not False or "lecture IA" not in props.get("read_mode", ""):
        err.append("le fichier doit être marqué « lecture IA » et verified_by_user = false")
    if props.get("guide") != guide.get("guide"):
        err.append(f"guide « {props.get('guide')} » différent du relevé fourni ({guide.get('guide')})")
    gunits = {int(u["unit"]) for u in guide.get("units", [])}
    if gunits != GUIDE_UNITS:
        err.append(f"le relevé du guide ne compte pas les unités 1 à 13 ({sorted(gunits)})")
    pu = props.get("units", {})
    for c in facts["units"]:
        if c not in pu:
            err.append(f"{c} : unité de gestion absente des propositions")
    for c, p in pu.items():
        if c not in facts["units"]:
            err.append(f"{c} : unité de gestion inconnue")
            continue
        poss = p.get("possible", [])
        excl = [n for e in p.get("excluded", []) for n in e.get("units", [])]
        if set(poss) & set(excl) or len(set(excl)) != len(excl) or set(poss) | set(excl) != GUIDE_UNITS:
            err.append(f"{c} : chaque unité du guide (1 à 13) doit être soit possible, soit écartée une seule fois")
        if not set(p.get("probable", [])) <= set(poss):
            err.append(f"{c} : une unité « la plus probable » n'est pas dans les possibles")
        for e in p.get("excluded", []):
            crit = CRITERIA.get(e.get("criterion", ""))
            if crit is None:
                err.append(f"{c} : critère « {e.get('criterion')} » hors de la liste fermée")
                continue
            if not set(e.get("units", [])) <= crit["excludes"]:
                err.append(f"{c} : le critère « {e['criterion']} » ne peut écarter que {sorted(crit['excludes'])}")
            v, why = _value(crit, facts, c, e.get("sounding"))
            if v is None:
                err.append(f"{c} : critère « {e['criterion']} » inutilisable ({why})")
                continue
            ok = v < crit["threshold"] - crit["margin"] if crit["op"] == "<" else v > crit["threshold"] + crit["margin"]
            if not ok:
                err.append(f"{c} : critère « {e['criterion']} » non démontré (valeur {g.fr(v, 0)}, seuil "
                           f"{g.fr(crit['threshold'], 0)}, incertitude {g.fr(crit['margin'], 0)})")
        for h in p.get("hints", []):
            if not (h.get("text") and h.get("source")):
                err.append(f"{c} : indice sans texte ou sans source")
        if not p.get("observe") or not p.get("priority"):
            err.append(f"{c} : observations à faire ou priorité (phrase courte) absentes")
    return err


def _units(nums) -> str:
    """« l'unité 12 » ou « les unités 5 et 6 »."""
    n = [str(x) for x in sorted(nums)]
    return f"l'unité {n[0]}" if len(n) == 1 else "les unités " + ", ".join(n[:-1]) + " et " + n[-1]


def build_doc(man: dict, facts: dict, props: dict, guide: dict, sources: dict[str, str]) -> g.Doc:
    d = g.Doc()
    d.p("Pré-diagnostic des stations à distance", style="Title")
    d.p(f"{man['property']} — PSG {man['period']}", align="center", size=32, bold=True, color="2E4A1F")
    d.p("LECTURE IA, NON VÉRIFIÉE — document de travail pour préparer la visite et le choix des stations ; il ne détermine "
        "aucune station.", align="center", bold=True, color="9C5700")
    d.heading(2, "Comment lire ce document")
    for t in (f"Guide de référence : {guide.get('guide')} ({guide.get('file')}), retenu pour cette forêt par analogie, hors de "
              "son aire de validité écrite (décision DC3-01 du rédacteur). Aucun texte ni tableau du guide n'est recopié : "
              "les critères sont nommés en quelques mots avec leur page.",
              "Faits : calculés par l'application à partir des fichiers cités en fin de document, sans interprétation.",
              "Unités du guide écartées : seulement par un critère chiffré écrit dans la clé, avec une valeur lue dans les faits "
              "(jamais une donnée incertaine). Toutes les autres restent possibles.",
              "« Les plus probables » et les indices : lecture de l'assistant (côté agent), sourcée, à vérifier ; ils n'écartent rien.",
              "Le choix de la station de chaque unité reste au rédacteur, avec la clé du guide, dans la feuille « Stations » de la "
              "fiche de saisie. Le module flore est très loin d'être terminé."):
        d.bullet(t)
    d.heading(2, "Critères d'exclusion utilisés")
    used = sorted({e["criterion"] for p in props["units"].values() for e in p.get("excluded", [])})
    for k in used:
        c = CRITERIA[k]
        d.bullet(f"{c['label']} (clé, p. {c['page']}) : écarte {_units(c['excludes'])} ; "
                 f"seuil {g.fr(c['threshold'], 0)}" + (f", incertitude de lecture ± {g.fr(c['margin'], 0)} cm" if c["margin"] else ""))
    d.heading(2, "Synthèse")
    rows = []
    for u in man["units_list"]:
        p = props["units"][u["code"]]
        rows.append([u["code"], u.get("stand", ""), ", ".join(map(str, p.get("probable", []))) or "—",
                     ", ".join(map(str, p["possible"])), p["priority"]])
    d.table(["Unité", "Type", "Plus probables (lecture IA)", "Possibles", "À observer en priorité"], rows,
            [900, 2000, 1300, 2000, 3400])
    names = {int(x["unit"]): x["title"] for x in guide.get("units", [])}
    for u in man["units_list"]:
        c = u["code"]
        p, fa = props["units"][c], facts["units"][c]
        d.heading(1, f"Unité {c} — {u.get('stand') or 'type non renseigné'}", page_break=True)
        r = fa["relief"]
        lines = [f"surface déclarée : {u.get('area') or '?'} ha"]
        if r.get("n_points"):
            asp = ", ".join(f"{k} {v}" for k, v in r["aspect_counts"].items() if v)
            lines.append(f"altitude {g.fr(r['alt_min'], 0)} à {g.fr(r['alt_max'], 0)} m ; pente moyenne {g.fr(r['slope_mean_pct'], 0)} %"
                         f" (maximum {g.fr(r['slope_max_pct'], 0)} %) ; exposition (points) : {asp or '—'} ; {r['n_points']} point(s) de la grille de 25 m")
        else:
            lines.append("relief : aucun point de la grille de 25 m dans l'unité")
        if fa["geologie"]:
            lines.append("roche-mère (carte géologique du BRGM au 1/50 000) : " + " ; ".join(
                f"{' '.join(x['descr'].split())} {g.fr(100 * x['share'], 0)} %" for x in fa["geologie"]))
        if fa["hdom_lidar"] is not None:
            lines.append(f"hauteur dominante approchée (LiDAR) : {g.fr(fa['hdom_lidar'], 1)} m (contexte, n'écarte rien)")
        for s in fa["soil"]:
            spots = " ; ".join(x for x in ((f"ocre-rouille dès {s['rust_cm']}" if s["rust_cm"] else ""),
                                            (f"gris-bleu ou noirâtre dès {s['grey_cm']}" if s["grey_cm"] else "")) if x)
            lines.append(f"sondage {s['sounding']} ({g.date_fr(s['date'])}" + ("" if s["certain"] else f", unité incertaine « {s['unit']} »")
                         + f") : profondeur atteinte {s['depth'] or '?'} cm ; texture {s['tex_top'] or '?'} / {s['tex_deep'] or '?'} ; "
                         + (spots or "aucune tache notée"))
        if fa["flora"]:
            lines.append("espèces notées : " + ", ".join(fa["flora"]))
        d.p("Faits", bold=True)
        for t in lines:
            d.bullet(t)
        d.p("Unités du guide", bold=True)
        if p.get("probable"):
            d.bullet("les plus probables (lecture IA) : " + ", ".join(f"{n} {names.get(n, '')}" for n in p["probable"]))
        d.bullet("possibles : " + ", ".join(map(str, p["possible"])))
        for e in p.get("excluded", []):
            cr = CRITERIA[e["criterion"]]
            v, _ = _value(cr, facts, c, e.get("sounding"))
            d.bullet(f"{_units(e['units'])[0].upper()}{_units(e['units'])[1:]} écartée{'s' if len(e['units']) > 1 else ''} (clé, p. "
                     f"{cr['page']} ; valeur {g.fr(v, 0)}" + (f", sondage {e['sounding']}" if e.get("sounding") else "")
                     + f") : {cr['label']}")
        if p.get("hints"):
            d.p("Indices (lecture IA, n'écartent rien)", bold=True)
            for h in p["hints"]:
                d.bullet(f"{h['text']} — {h['source']}")
        d.p("À observer pour trancher", bold=True)
        for t in p["observe"]:
            d.bullet(t)
    d.heading(1, "Sources", page_break=True)
    for k, v in sources.items():
        d.bullet(f"{k} : {v}")
    d.source(f"propositions écrites le {props.get('written_at', '?')} par l'assistant ({props.get('read_mode')}) ; "
             "le rédacteur ne les a pas encore vérifiées")
    return d


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    for k in ("manifest", "unites", "relief-grid", "relief", "geologie-layer", "hauteurs", "answers", "guide", "propositions",
              "out", "out-json"):
        ap.add_argument("--" + k, required=k not in ("hauteurs", "answers"))
    a = ap.parse_args(argv)
    man = json.load(open(a.manifest, encoding="utf-8"))
    guide = json.load(open(a.guide, encoding="utf-8"))
    props = json.load(open(a.propositions, encoding="utf-8"))
    heights = json.load(open(a.hauteurs, encoding="utf-8")) if a.hauteurs else None
    soil = f.read_soil(a.answers) if a.answers else []
    flora = f.read_flora(a.answers) if a.answers else []
    facts = unit_facts(man, load_units_l93(a.unites), json.load(open(a.relief_grid, encoding="utf-8")),
                       json.load(open(a.relief, encoding="utf-8"))["all"], a.geologie_layer, heights, soil, flora)
    errs = check_proposals(props, facts, guide)
    if errs:
        raise SystemExit("propositions refusées :\n- " + "\n- ".join(errs))
    files = {"manifeste": a.manifest, "contours des unités": a.unites, "grille de relief": a.relief_grid,
             "relief de la propriété": a.relief, "géologie (couche)": a.geologie_layer + ".shp", "relevé du guide": a.guide,
             "propositions": a.propositions}
    if a.hauteurs:
        files["hauteurs LiDAR"] = a.hauteurs
    if a.answers:
        files["fiche de saisie (Sol, Flore)"] = a.answers
    sources = {k: f"{os.path.basename(v)}, sha256 {_sha(v)[:12]}" for k, v in files.items()}
    g.write_docx(build_doc(man, facts, props, guide, sources), a.out)
    out = {"schema": SCHEMA, "facts": facts, "propositions": props, "sources": sources}
    with open(a.out_json, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(out, fh, ensure_ascii=False, indent=1, sort_keys=True)
        fh.write("\n")
    n_ex = sum(len(e["units"]) for p in props["units"].values() for e in p.get("excluded", []))
    print(json.dumps({"units": len(props["units"]), "excluded_pairs": n_ex, "rows_rejected": len(facts["rows_rejected"])},
                     ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
