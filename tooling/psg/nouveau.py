#!/usr/bin/env python3
"""Nouveau PSG (lot PSG-G32) : création d'une forêt dans l'appli à partir de ses parcelles cadastrales.

Ce que fait ce module, appelé par l'écran « Nouveau PSG » de saisie.py :
- cherche une commune (geo.api.gouv.fr, nom tapé seulement) et une parcelle (IGN, API Carto cadastre, par référence ou
  par un point cliqué sur la carte) ;
- crée le dossier de la forêt sous data/ : parcelles (GeoJSON de l'IGN tel quel), reconstruction minimale, unité de
  départ, déclarations de l'utilisateur (nouveau.json) ;
- prépare, étape par étape, ce que les outils existants savent faire seuls : relief, cartes, géologie, climat, enjeux,
  hauteurs LiDAR, puis le brouillon et la fiche de saisie vides ; une étape impossible est notée « à compléter » avec
  son motif, jamais remplie au hasard.

Rien n'est décidé à la place de l'utilisateur : surfaces boisées, période et méthode d'inventaire sont ses déclarations ;
la forêt démarre avec une seule unité de gestion (toute la forêt), sans type de peuplement, à découper par lui.
"""
from __future__ import annotations

import datetime as dt
import json
import os
import re
import subprocess
import sys
import unicodedata
import urllib.parse
import uuid

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import regions as rg  # noqa: E402
APICARTO = "https://apicarto.ign.fr/api/cadastre/parcelle"
GEOAPI = "https://geo.api.gouv.fr/communes"
L93 = {"a": 6378137.0, "inv_f": 298.257222101, "x0": 700000.0, "y0": 6600000.0, "lon0": 3.0, "lat1": 44.0, "lat2": 49.0,
       "lat0": 46.5}
METHODS = {"placettes": "Placettes au téléphone", "plein": "Comptage en plein", "vue": "Description à vue"}
STEPS = [("relief", "Relief : altitudes, pentes, expositions"), ("cartes", "Plans de localisation et parcellaire"),
         ("geologie", "Géologie"), ("climat", "Climat"), ("enjeux", "Enjeux réglementaires"),
         ("lidar", "Hauteurs LiDAR HD"), ("acces", "Accès et cours d'eau (annexe 3)"), ("region", "Région forestière (rubrique 2.1)"), ("fiche", "Brouillon et fiche de saisie vides")]


class NouveauError(Exception):
    """Refus expliqué à l'utilisateur."""


def _fetch(url: str) -> tuple[bytes, str]:
    import urllib.request
    req = urllib.request.Request(url, headers={"User-Agent": "appli-psg/1.0"})
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read(), r.headers.get("Content-Type", "")


def _json(url: str, fetch=None):
    data, _ = (fetch or _fetch)(url)
    return json.loads(data.decode("utf-8"))


def slug(txt: str) -> str:
    t = unicodedata.normalize("NFKD", txt).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", "-", t).strip("-") or "foret"


def lambert():
    import geologie
    return geologie.Lambert(L93)


# ---------------------------------------------------------------- recherche
def find_commune(q: str, fetch=None) -> list[dict]:
    """Communes dont le nom ou le code INSEE correspond (au plus 8), avec leur centre en Lambert-93."""
    q = (q or "").strip()
    if len(q) < 2:
        return []
    key = "code" if re.fullmatch(r"\d[\dAB]\d{3}", q.upper()) else "nom"
    url = GEOAPI + "?" + urllib.parse.urlencode({key: q.upper() if key == "code" else q, "fields": "code,nom,codeDepartement,centre",
                                                 "boost": "population", "limit": 8})
    out, lam = [], lambert()
    for c in _json(url, fetch):
        lon, lat = (c.get("centre") or {}).get("coordinates") or (None, None)
        x, y = lam.forward(lon, lat) if lon is not None else (None, None)
        out.append({"insee": c["code"], "nom": c["nom"], "dep": c.get("codeDepartement", ""),
                    "x": round(x) if x else None, "y": round(y) if y else None})
    return out


def norm_ref(section: str, numero: str) -> tuple[str, str]:
    s, n = (section or "").strip().upper(), (numero or "").strip()
    if not re.fullmatch(r"[0-9A-Z]{1,2}", s):
        raise NouveauError("section cadastrale : une ou deux lettres (ou chiffres), par exemple B ou AB")
    if not re.fullmatch(r"\d{1,4}", n):
        raise NouveauError("numéro de parcelle : de 1 à 4 chiffres")
    return s.rjust(2, "0"), n.rjust(4, "0")


def _parcel(fc: dict) -> dict:
    feats = (fc or {}).get("features") or []
    if not feats:
        raise NouveauError("aucune parcelle trouvée au cadastre de l'IGN")
    if len(feats) > 1:
        raise NouveauError(f"{len(feats)} parcelles trouvées : précisez la référence")
    p, g = feats[0].get("properties") or {}, feats[0].get("geometry") or {}
    if g.get("type") not in ("Polygon", "MultiPolygon") or not p.get("code_insee"):
        raise NouveauError("réponse du cadastre de l'IGN illisible")
    lam = lambert()
    polys = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
    l93 = [[[[round(v, 2) for v in lam.forward(lon, lat)] for lon, lat in ring] for ring in poly] for poly in polys]
    sec = p.get("section", "")
    return {"id": f"{p['code_insee']}-{sec}-{p.get('numero', '')}", "insee": p["code_insee"], "commune": p.get("nom_com", ""),
            "dep": p.get("code_dep", ""), "prefix": p.get("com_abs", "000"), "section": sec, "numero": p.get("numero", ""),
            "label": f"{sec.lstrip('0') or sec} {p.get('numero', '').lstrip('0') or p.get('numero', '')}", "contenance_m2": p.get("contenance"), "l93": l93,
            "raw": {"type": "FeatureCollection", "features": [feats[0]]}}


def parcel_by_ref(insee: str, section: str, numero: str, fetch=None) -> dict:
    if not re.fullmatch(r"\d[\dAB]\d{3}", (insee or "").upper()):
        raise NouveauError("choisissez d'abord la commune")
    s, n = norm_ref(section, numero)
    url = APICARTO + "?" + urllib.parse.urlencode({"code_insee": insee.upper(), "section": s, "numero": n})
    return _parcel(_json(url, fetch))


def parcel_at(x: float, y: float, fetch=None) -> dict:
    if not (0 <= x <= 1_400_000 and 6_000_000 <= y <= 7_200_000):
        raise NouveauError("point hors de la France métropolitaine")
    lon, lat = lambert().inverse(x, y)
    geom = json.dumps({"type": "Point", "coordinates": [round(lon, 7), round(lat, 7)]})
    return _parcel(_json(APICARTO + "?" + urllib.parse.urlencode({"geom": geom}), fetch))


# ---------------------------------------------------------------- création
def check_spec(spec: dict) -> dict:
    """Déclarations de l'utilisateur, vérifiées une à une ; refus avec motif."""
    name = str(spec.get("name") or "").strip()
    if not name or len(name) > 80:
        raise NouveauError("nom de la forêt : de 1 à 80 caractères")
    try:
        start, end = int(spec.get("start")), int(spec.get("end"))
    except (TypeError, ValueError):
        raise NouveauError("période : première et dernière année en chiffres")
    if not (2000 <= start <= end <= 2100):
        raise NouveauError("période : première année puis dernière année, entre 2000 et 2100")
    method = spec.get("method")
    if method not in METHODS:
        raise NouveauError("méthode d'inventaire : à choisir")
    parcels = spec.get("parcels") or []
    if not parcels:
        raise NouveauError("ajoutez au moins une parcelle")
    ids, n_trace = set(), 0
    for p in parcels:
        kind = p.get("kind") or "cadastre"
        if kind not in ("cadastre", "decoupe", "trace"):
            raise NouveauError("parcelle : origine inconnue")
        p["kind"] = kind
        if kind == "trace":                              # tracée à la main : pas de référence cadastrale
            n_trace += 1
            lab = str(p.get("label") or "").strip()
            if not lab or len(lab) > 40 or not re.fullmatch(r"\d[\dAB]\d{3}", str(p.get("insee") or "")):
                raise NouveauError("parcelle tracée : nom (40 caractères au plus) et commune attendus")
            p.update({"label": lab, "section": "TR", "numero": f"{n_trace:04d}", "id": f"trace-{n_trace}", "raw": None,
                      "dep": str(p.get("dep") or "")})
        else:
            for k in ("id", "insee", "section", "numero", "raw"):
                if not p.get(k):
                    raise NouveauError("parcelle incomplète : recherchez-la de nouveau")
        if kind != "cadastre":                           # contour dessiné : vérifié et mesuré ici, jamais repris tel quel
            p["l93"] = clean_polys(p.get("l93"), p.get("label") or "tracée")
            p["drawn_m2"] = round(polys_area(p["l93"]), 2)
            if kind == "decoupe":
                full = polys_area(_parcel(p["raw"])["l93"])
                if p["drawn_m2"] > full * 1.01 + 1:
                    raise NouveauError(f"parcelle {p['label']} : la partie gardée dépasse la parcelle du cadastre")
            else:
                p["contenance_m2"] = p["drawn_m2"]
        if p["id"] in ids:
            raise NouveauError(f"parcelle {p.get('label')} en double")
        ids.add(p["id"])
        c = p.get("contenance_m2")
        w = p.get("wooded_ha")
        if not isinstance(c, (int, float)) or c <= 0:
            raise NouveauError(f"parcelle {p.get('label')} : contenance du cadastre absente")
        top = (p["drawn_m2"] if kind == "decoupe" else c) / 10000
        if not isinstance(w, (int, float)) or w < 0 or w > top + 1e-4:
            what = "la surface de la partie gardée" if kind == "decoupe" else "la contenance"
            raise NouveauError(f"parcelle {p.get('label')} : surface boisée entre 0 et {what} ({top:.4f} ha)")
    if sum(p["wooded_ha"] for p in parcels) <= 0:
        raise NouveauError("surface boisée totale nulle")
    return {"name": name, "start": start, "end": end, "method": method, "training": bool(spec.get("training")),
            "parcels": parcels}


def create(spec: dict, root: str | None = None, today: dt.date | None = None) -> dict:
    """Crée le dossier de la forêt ; ne remplace jamais un dossier existant. Renvoie {"folder", "steps"}."""
    s = check_spec(spec)
    today = today or dt.date.today()
    base = os.path.join(root or os.path.join(ROOT, "data"), slug(s["name"]))
    folder = os.path.join(base, f"psg-{today.isoformat()}")
    if os.path.exists(folder):
        raise NouveauError(f"le dossier {os.path.relpath(folder, ROOT)} existe déjà : choisissez un autre nom")
    os.makedirs(os.path.join(folder, "parcelles"))
    deps = sorted({p["raw"]["features"][0]["properties"].get("code_dep", "") if p["raw"] else p["dep"] for p in s["parcels"]})
    cad, wooded, total = [], 0.0, 0.0
    lam = lambert()
    for p in s["parcels"]:
        sec = p["section"]
        name = f"parc_{p['insee']}_{sec}_{p['numero']}.json"
        fc = p["raw"]
        if p["kind"] != "cadastre":
            # contour dessiné par l'utilisateur, écrit comme une parcelle de l'IGN pour les outils de préparation ;
            # la parcelle d'origine (découpe) est gardée telle quelle dans parcelles-ign/
            if p["kind"] == "decoupe":
                os.makedirs(os.path.join(folder, "parcelles-ign"), exist_ok=True)
                json.dump(p["raw"], open(os.path.join(folder, "parcelles-ign", name), "w", encoding="utf-8"), ensure_ascii=False)
                props = dict(p["raw"]["features"][0].get("properties") or {})
            else:
                props = {"code_insee": p["insee"], "code_dep": p["dep"], "nom_com": p.get("commune") or "", "section": "",
                         "numero": p["label"], "contenance": None}
            props["origine"] = "decoupe_utilisateur" if p["kind"] == "decoupe" else "trace_utilisateur"
            props["surface_dessin_m2"] = p["drawn_m2"]
            geo = [[[[round(v, 9) for v in lam.inverse(x, y)] for x, y in ring] for ring in poly] for poly in p["l93"]]
            fc = {"type": "FeatureCollection", "features": [{"type": "Feature", "properties": props,
                                                             "geometry": {"type": "MultiPolygon", "coordinates": geo}}]}
        json.dump(fc, open(os.path.join(folder, "parcelles", name), "w", encoding="utf-8"), ensure_ascii=False)
        wooded += p["wooded_ha"]
        total += p["contenance_m2"] / 10000 if p["kind"] != "trace" else 0
        status = {"cadastre": "ign_api_carto", "decoupe": "decoupe_utilisateur", "trace": "trace_utilisateur"}[p["kind"]]
        cad.append({"commune_name": p.get("commune") or p["insee"], "insee_code": p["insee"],
                    "prefix": None if p.get("prefix") in (None, "", "000") else p["prefix"],
                    "section": "" if p["kind"] == "trace" else sec.lstrip("0") or sec,
                    "number": p["label"] if p["kind"] == "trace" else p["numero"].lstrip("0") or p["numero"], "lieu_dit": None,
                    "area_cadastral_m2": None if p["kind"] == "trace" else p["contenance_m2"],
                    "area_drawn_m2": p.get("drawn_m2"), "area_wooded_declared_ha": round(p["wooded_ha"], 4),
                    "cadastral_nature": None, "geometry_status": status, "forest_parcels": "1", "provenance_rows": 0})
    refs = ", ".join(f"{c['section']} {c['number']}".strip() for c in cad)
    src = (f"déclarations de l'utilisateur à la création du PSG dans l'appli le {today.strftime('%d/%m/%Y')} (nouveau.json) ; "
           "contenances : cadastre, IGN API Carto")
    recon = {
        "property": {"id": str(uuid.uuid4()), "name": s["name"], "department_code": ", ".join(deps),
                     "psg_start": f"{s['start']}-01-01", "psg_end": f"{s['end']}-12-31",
                     "area_psg_declared_ha": round(wooded, 4), "area_wooded_declared_ha": round(wooded, 4),
                     "area_cadastral_declared_ha": round(total, 4), "declared_area_source": src},
        "owner": [], "owner_private_rows": 0, "source": {"storage_key": "nouveau.json"}, "cadastral": cad,
        "forest_parcels": [{"code": "1", "area_declared_ha": round(wooded, 4), "geometry_status": "cadastre", "cadastral": refs,
                            "sum_mu_ha": round(wooded, 4), "mu_count": 1}],
        "units": [{"fp": "1", "code": "1", "area_declared_ha": round(wooded, 4), "stand_type_code": None, "type_num": None,
                   "stand_type_label": None, "geometry_status": "cadastre", "cadastral": refs}],
        "findings": [{"kind": "start", "code": "PARCELS_DRAWN_BY_USER",
                      "message": "Contours dessinés par le rédacteur sur la photo aérienne, à la place du contour du cadastre : " + ", ".join(c["number"] if c["geometry_status"] == "trace_utilisateur"
                                                           else f"{c['section']} {c['number']}" for c in cad
                                                           if c["geometry_status"] != "ign_api_carto")
                      + " ; contours d'origine de l'IGN gardés dans parcelles-ign/."}
                     for _ in [0] if any(c["geometry_status"] != "ign_api_carto" for c in cad)] + [{"kind": "start", "code": "NEW_FOREST_SINGLE_UNIT",
                      "message": "Forêt créée avec une seule unité de gestion (toute la forêt), sans type de peuplement : "
                                 "découpage et description à faire par le rédacteur."}],
        "checks": {}}
    json.dump(recon, open(os.path.join(folder, "reconstruction.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    feats = [{"type": "Feature", "properties": {"unite": "1", "parcelle": "1", "cadastre": refs},
              "geometry": {"type": "MultiPolygon", "coordinates": [poly for p in s["parcels"] for poly in p["l93"]]}}]
    json.dump({"type": "FeatureCollection", "name": "unites_L93",
               "crs": {"type": "name", "properties": {"name": "urn:ogc:def:crs:EPSG::2154"}}, "features": feats},
              open(os.path.join(folder, "unites_L93.geojson"), "w", encoding="utf-8"), ensure_ascii=False)
    decl = {"created": dt.datetime.now().isoformat(timespec="seconds"), "name": s["name"], "training": s["training"],
            "owner": "laissé anonyme", "period": [s["start"], s["end"]], "inventory_method": s["method"],
            "inventory_method_label": METHODS[s["method"]],
            "parcels": [{"ref": p["label"], "insee": p["insee"], "commune": p.get("commune"), "origine": p["kind"],
                         "contenance_m2": None if p["kind"] == "trace" else p["contenance_m2"], "surface_dessin_m2": p.get("drawn_m2"),
                         "wooded_ha_declared": p["wooded_ha"]} for p in s["parcels"]],
            "single_unit": "une unité de gestion « 1 » couvre toute la forêt au départ",
            "steps": {k: {"status": "a_faire"} for k, _ in STEPS}}
    json.dump(decl, open(os.path.join(folder, "nouveau.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return {"folder": folder, "steps": [{"id": k, "label": t} for k, t in STEPS], "departments": deps}


# ---------------------------------------------------------------- préparation
def _run(args: list[str]) -> None:
    r = subprocess.run([sys.executable, "-X", "utf8"] + args, cwd=ROOT, capture_output=True, text=True, encoding="utf-8",
                       errors="replace", timeout=900)
    if r.returncode != 0:
        msg = (r.stderr or r.stdout or "").strip().splitlines()
        raise NouveauError((msg[-1] if msg else "échec") [:300])


def _ref(name: str, dep: str) -> str | None:
    """Données de référence départementales déjà sur le PC (data/reference), si elles existent."""
    paths = {"geologie": os.path.join(ROOT, "data", "reference", f"brgm-bdcharm50-0{dep}", "x", f"GEO050K_HARM_0{dep}_S_FGEOL_2154"),
             "climat": os.path.join(ROOT, "data", "reference", f"meteofrance-fiches-{dep}", "raw")}
    p = paths[name]
    return p if os.path.exists(p if name == "climat" else p + ".shp") else None


def refresh_maps(folder: str) -> bool:
    """Plans de localisation et parcellaire ; avec la carte des peuplements (annexe 3) dès que les unités sont dessinées
    (lot G53). Les parcelles forestières sont la réunion des contours de leurs unités (parcelles_L93.geojson, écrit ici)."""
    folder = os.path.abspath(folder)
    decl = json.load(open(os.path.join(folder, "nouveau.json"), encoding="utf-8"))
    mil = os.path.join(folder, "milieu")
    args = [os.path.join(HERE, "cartes.py"), "--parcels", os.path.join(folder, "parcelles"), "--cache",
            os.path.join(mil, "tuiles-ign"), "--out-dir", os.path.join(mil, "cartes"), "--title", decl["name"]]
    uni, rp = os.path.join(folder, "unites_L93.geojson"), os.path.join(folder, "reconstruction.json")
    stands = False
    if os.path.exists(uni) and os.path.exists(rp):
        rec = json.load(open(rp, encoding="utf-8"))
        if all(u.get("geometry_status") == "dessin_utilisateur" for u in rec.get("units", [])) and rec.get("units"):
            g = json.load(open(uni, encoding="utf-8"))
            by: dict[str, list] = {}
            for f in g["features"]:
                by.setdefault(str(f["properties"]["parcelle"]), []).extend(f["geometry"]["coordinates"])
            fp = os.path.join(folder, "parcelles_L93.geojson")
            json.dump({"type": "FeatureCollection", "name": "parcelles_L93", "crs": g.get("crs"),
                       "features": [{"type": "Feature", "properties": {"parcelle": k},
                                     "geometry": {"type": "MultiPolygon", "coordinates": v}} for k, v in by.items()]},
                      open(fp, "w", encoding="utf-8"), ensure_ascii=False)
            args += ["--unites", uni, "--parcelles-forestieres", fp, "--reconstruction", rp, "--contours-source",
                     "unités et parcelles forestières dessinées par le rédacteur dans l'application sur la photo aérienne"]
            stands = True
    _run(args)
    return stands


def run_step(folder: str, step: str) -> dict:
    """Une étape de préparation. Renvoie {"status": "fait" | "a_completer", "detail"} et l'écrit dans nouveau.json."""
    folder = os.path.abspath(folder)
    decl_path = os.path.join(folder, "nouveau.json")
    decl = json.load(open(decl_path, encoding="utf-8"))
    if step not in dict(STEPS):
        raise NouveauError("étape inconnue")
    T = os.path.join(HERE, "{}.py")
    par = os.path.join(folder, "parcelles")
    mil = os.path.join(folder, "milieu")
    os.makedirs(mil, exist_ok=True)
    deps = sorted({json.load(open(os.path.join(par, f), encoding="utf-8"))["features"][0]["properties"].get("code_dep", "")
                   for f in os.listdir(par)})
    res = {"status": "fait", "detail": ""}
    try:
        if step == "relief":
            grid = os.path.join(mil, "relief-grid.json")
            _run([T.format("relief"), "fetch", "--parcels", par, "--step", "25", "--out", grid])
            _run([T.format("relief"), "summarize", "--parcels", par, "--grid", grid, "--out", os.path.join(mil, "relief.json")])
            res["detail"] = "IGN, RGE ALTI"
        elif step == "cartes":
            res["detail"] = "IGN, plan IGN et cadastre" + (" ; carte des peuplements" if refresh_maps(folder) else "")
        elif step in ("geologie", "climat"):
            if step == "climat" and len(deps) == 1 and rg.region_of(deps[0]) and not _ref(step, deps[0]):   # lot G185 : fiches cherchées seules
                import climat
                try:
                    climat.fetch(deps[0], os.path.join(ROOT, "data", "reference", f"meteofrance-fiches-{deps[0]}"))
                except (SystemExit, OSError, ValueError) as e:
                    raise NouveauError(f"fiches de Météo-France non téléchargées ({e}) : relancez cette étape plus tard")
            if len(deps) != 1 or not _ref(step, deps[0]):
                what = ("carte géologique du BRGM (BD Charm-50) du département" if step == "geologie"
                        else "fiches climatologiques de Météo-France du département")
                res = {"status": "a_completer", "detail": f"{what} {', '.join(deps)} absente(s) de data/reference sur ce PC"
                       + (" (à télécharger sur infoterre.brgm.fr, « BD Charm-50 », puis à décompresser dans "
                          f"data/reference/brgm-bdcharm50-0{deps[0]}/x)" if step == "geologie" and len(deps) == 1 else "")}
            elif step == "geologie":
                _run([T.format("geologie"), "--parcels", par, "--layer", _ref("geologie", deps[0]), "--step", "10", "--out",
                      os.path.join(mil, "geologie.json")])
                res["detail"] = "BRGM, BD Charm-50"
            else:
                _run([T.format("climat"), "--parcels", par, "--fiches", _ref("climat", deps[0]), "--n", "3", "--out",
                      os.path.join(mil, "climat.json")])
                res["detail"] = "Météo-France, normales 1991-2020"
        elif step == "enjeux":
            cache = os.path.join(mil, "enjeux-cache")
            _run([T.format("enjeux"), "fetch", "--parcels", par, "--cache", cache])
            _run([T.format("enjeux"), "summarize", "--parcels", par, "--cache", cache, "--out", os.path.join(mil, "enjeux.json")])
            res["detail"] = "services publics (IGN API Carto, Géorisques…)"
        elif step == "lidar":
            lid = os.path.join(folder, "lidar")
            uni = os.path.join(folder, "unites_L93.geojson")
            _run([T.format("hauteurs_lidar"), "fetch", "--unites", uni, "--dir", os.path.join(lid, "mnh-ign")])
            _run([T.format("hauteurs_lidar"), "summarize", "--unites", uni, "--dir", os.path.join(lid, "mnh-ign"), "--out",
                  os.path.join(lid, "hauteurs_lidar.json")])
            res["detail"] = "IGN, LiDAR HD"
        elif step == "acces":              # lot G55 : BD TOPO de l'IGN, annexe 3
            cache = os.path.join(mil, "acces-cache")
            _run([T.format("acces_eau"), "fetch", "--parcels", par, "--cache", cache])
            _run([T.format("acces_eau"), "summarize", "--parcels", par, "--cache", cache, "--out", os.path.join(mil, "acces_eau.json")])
            res["detail"] = "IGN, BD TOPO (routes, cours et plans d'eau)"
        elif step == "region":             # lot G49 : rubrique 2.1 rédigée d'après le SRGS et la localisation de la SER
            loc = os.path.join(mil, "localisation_ser.json")
            out = os.path.join(mil, "region_forestiere.json")
            _run([T.format("region_forestiere"), "--reconstruction", os.path.join(folder, "reconstruction.json"),
                  "--localisation", loc, "--localiser", par, "--out", out])      # lot G56 : SER demandée au service public
            todo = json.load(open(out, encoding="utf-8")).get("todo") or []
            src = "SRGS 2023 (annexe 11 et § 1.2)" if rg.covered(",".join(deps)) else "sylvoécorégion de l'IGN"
            res = {"status": "a_completer" if todo else "fait",
                   "detail": src + (" ; à compléter : " + " ; ".join(todo) if todo else "")}
        elif step == "fiche":
            res = make_form(folder, decl, deps)
    except NouveauError as e:
        res = {"status": "a_completer", "detail": "non fait : " + str(e)}
    except subprocess.TimeoutExpired:
        res = {"status": "a_completer", "detail": "non fait : trop long (plus de 15 minutes)"}
    decl = json.load(open(decl_path, encoding="utf-8"))
    decl["steps"][step] = res
    json.dump(decl, open(decl_path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return res


def build_args(folder: str) -> dict:
    """Arguments du brouillon pour saisie.json : seulement les fichiers réellement produits."""
    rel = lambda *p: os.path.relpath(os.path.join(folder, *p), ROOT).replace("\\", "/")
    b = {"--reconstruction": rel("reconstruction.json"),
         "--regles-srgs": os.path.relpath(os.path.join(HERE, "regles_srgs_bfc_2023.json"), ROOT).replace("\\", "/")}
    for k, p in (("--relief", ("milieu", "relief.json")), ("--geologie", ("milieu", "geologie.json")),
                 ("--climat", ("milieu", "climat.json")), ("--enjeux", ("milieu", "enjeux.json")),
                 ("--cartes", ("milieu", "cartes", "cartes.json")), ("--hauteurs", ("lidar", "hauteurs_lidar.json")),
                 ("--region", ("milieu", "region_forestiere.json")), ("--acces", ("milieu", "acces_eau.json"))):
        if os.path.exists(os.path.join(folder, *p)):
            b[k] = rel(*p[:-1]) if k == "--cartes" else rel(*p)
    return rg.build_defaults(b)                   # lot G186 : relevé de stations du lot de règles de la région, s'il y en a un


def make_form(folder: str, decl: dict, deps: list[str]) -> dict:
    """Brouillon v1 (manifeste) puis fiche de saisie v1, puis saisie.json : la forêt peut s'ouvrir dans l'appli."""
    name = slug(decl["name"]).replace("-", "_")
    b = build_args(folder)
    docx = os.path.join(folder, f"PSG_{name}_brouillon_v1.docx")
    man = docx[:-5] + "_manifest.json"
    args = [os.path.join(HERE, "build_psg_docx.py"), "--out", docx, "--manifest", man]
    for k, v in b.items():
        args += [k, os.path.join(ROOT, v)]
    _run(args)
    form = os.path.join(folder, f"Fiche_saisie_PSG_{name}_v1.xlsx")
    _run([os.path.join(HERE, "psg_form.py"), "--manifest", man, "--out", form])
    rel = lambda p: os.path.relpath(p, ROOT).replace("\\", "/")
    cfg = {"form": rel(form), "manifest": rel(man), "build": b, "manifest_form": rel(form),
           "carte": rel(os.path.join(folder, "unites_L93.geojson")), "nouveau": rel(os.path.join(folder, "nouveau.json"))}
    json.dump(cfg, open(os.path.join(folder, "saisie.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    register(rel(os.path.join(folder, "saisie.json")), decl["name"], decl.get("training", False),
             os.path.join(os.path.dirname(os.path.dirname(folder)), "psg-liste.json"))
    pack = rg.pack_for(",".join(deps))            # lot G186 : région qui a son lot de règles, non relu par le propriétaire
    note = ("" if rg.covered(",".join(deps)) else
            f" ; règles du {pack['source_document'][:1].lower() + pack['source_document'][1:]} relevées par l'application, non relues par le propriétaire" if pack else
            " ; " + rg.missing_text(",".join(deps)))
    return {"status": "fait", "detail": "brouillon et fiche v1, sans réponse" + note}


# ---------------------------------------------------------------- liste des PSG du PC
def list_path() -> str:
    return os.path.join(ROOT, "data", "psg-liste.json")


def load_list(path: str | None = None) -> list[dict]:
    p = path or list_path()
    return json.load(open(p, encoding="utf-8")) if os.path.exists(p) else []


def register(config: str, name: str, training: bool = False, path: str | None = None) -> list[dict]:
    """Ajoute une forêt à la liste des PSG du PC (data/psg-liste.json, hors git) ; sans doublon."""
    config, path = config.replace("\\", "/"), path or list_path()
    lst = [x for x in load_list(path) if x.get("config") != config]
    lst.append({"config": config, "property": name, "training": bool(training), "added": dt.date.today().isoformat()})
    os.makedirs(os.path.dirname(path), exist_ok=True)
    json.dump(lst, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return lst


# ---------------------------------------------------------------- découpage en unités (lot PSG-G33)
def ring_area(ring: list) -> float:
    return abs(sum(ring[i][0] * ring[i + 1][1] - ring[i + 1][0] * ring[i][1] for i in range(len(ring) - 1))) / 2


def polys_area(polys: list) -> float:
    """Surface (m²) d'une liste de polygones Lambert-93 [[anneau extérieur, trous…], …]."""
    return sum(ring_area(p[0]) - sum(ring_area(h) for h in p[1:]) for p in polys)


def forest_polys(folder: str) -> list:
    """Contours de la forêt : parcelles cadastrales du dossier, en Lambert-93."""
    par = os.path.join(folder, "parcelles")
    out = []
    for f in sorted(os.listdir(par)):
        if f.startswith("parc_"):
            fc = json.load(open(os.path.join(par, f), encoding="utf-8"))
            fc["features"][0].setdefault("properties", {})
            fc["features"][0]["properties"].setdefault("code_insee", f.split("_")[1])   # parcelle tracée : commune du nom
            out += _parcel(fc)["l93"]
    return out


def parcel_polys(folder: str) -> list[dict]:
    """Parcelles de la forêt une à une (nom et contour Lambert-93), pour « une unité par parcelle » (lot G35)."""
    par = os.path.join(folder, "parcelles")
    out = []
    for i, f in enumerate(sorted(x for x in os.listdir(par) if x.startswith("parc_"))):
        fc = json.load(open(os.path.join(par, f), encoding="utf-8"))
        fc["features"][0].setdefault("properties", {}).setdefault("code_insee", f.split("_")[1])
        p = _parcel(fc)
        lab = p["label"] if p["section"] else (fc["features"][0]["properties"].get("numero") or f"Tracé {i + 1}")
        out.append({"label": lab, "polys": p["l93"]})
    return out


# ---------------------------------------------------------------- parcelles cadastrales → parcelles forestières (lot G104)
SHARE_MIN = 0.01    # tolérance de tracé : une parcelle forestière qui couvre moins de 1 % d'une parcelle cadastrale est un
                    # débord du dessin, pas une partie de cette parcelle (réglage technique, pas une règle forestière)


def _inside(x: float, y: float, polys: list) -> bool:
    """Point dans une liste de polygones Lambert-93 (anneau extérieur, trous…), règle pair-impair."""
    for poly in polys:
        n = 0
        for ring in poly:
            for (x1, y1), (x2, y2) in zip(ring, ring[1:]):
                if (y1 > y) != (y2 > y) and x < x1 + (y - y1) * (x2 - x1) / (y2 - y1):
                    n += 1
        if n % 2:
            return True
    return False


def _bbox(polys: list) -> tuple[float, float, float, float]:
    pts = [pt for poly in polys for ring in poly for pt in ring]
    return min(x for x, _ in pts), min(y for _, y in pts), max(x for x, _ in pts), max(y for _, y in pts)


def forest_parcels_of(cad_polys: list, units: list[dict], samples: int = 4000) -> list[str]:
    """Parcelles forestières posées sur une parcelle cadastrale : part de la parcelle couverte par les unités de chaque
    parcelle forestière, estimée sur une grille régulière de points (environ `samples` points dans la parcelle)."""
    x0, y0, x1, y1 = _bbox(cad_polys)
    step = max(0.5, (polys_area(cad_polys) / samples) ** 0.5)
    boxes = [(u["fp"], u["polys"], _bbox(u["polys"])) for u in units]
    inside, hits = 0, {}
    y = y0 + step / 2
    while y < y1:
        x = x0 + step / 2
        while x < x1:
            if _inside(x, y, cad_polys):
                inside += 1
                for fp, polys, (a, b, c, d) in boxes:
                    if a <= x <= c and b <= y <= d and _inside(x, y, polys):
                        hits[fp] = hits.get(fp, 0) + 1
                        break
            x += step
        y += step
    keep = [fp for fp, n in hits.items() if inside and n / inside >= SHARE_MIN]
    return sorted(keep, key=lambda c: (0, int(c)) if c.isdigit() else (1, c))


def link_cadastre(folder: str, rec: dict, units: list[dict]) -> int:
    """Colonne « Parcelle(s) forestière(s) » de l'annexe 1 recalculée d'après les contours : rien à saisir à la main.
    Renvoie le nombre de parcelles cadastrales reliées."""
    par = os.path.join(folder, "parcelles")
    polys = {}
    for f in sorted(x for x in os.listdir(par) if x.startswith("parc_")):
        fc = json.load(open(os.path.join(par, f), encoding="utf-8"))
        props = fc["features"][0].setdefault("properties", {})
        props.setdefault("code_insee", f.split("_")[1])
        p = _parcel(fc)
        polys[(p["insee"], (p["section"] or "").lstrip("0"), (p["numero"] or "").lstrip("0"))] = p["l93"]
    n = 0
    for c in rec.get("cadastral", []):
        key = (c.get("insee_code") or "", (c.get("section") or "").lstrip("0"), str(c.get("number") or "").lstrip("0"))
        if key in polys:
            fps = forest_parcels_of(polys[key], units)
            c["forest_parcels"] = ", ".join(fps)
            n += bool(fps)
    return n


def relink_cadastre(folder: str) -> int:
    """Pour une forêt déjà découpée : relie l'annexe 1 aux parcelles forestières d'après unites_L93.geojson."""
    folder = os.path.abspath(folder)
    gj = json.load(open(os.path.join(folder, "unites_L93.geojson"), encoding="utf-8"))
    units = [{"fp": str(ft["properties"]["parcelle"]), "polys": ft["geometry"]["coordinates"]} for ft in gj["features"]]
    rp = os.path.join(folder, "reconstruction.json")
    rec = json.load(open(rp, encoding="utf-8"))
    n = link_cadastre(folder, rec, units)
    _backup(rp)
    json.dump(rec, open(rp, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return n


def _backup(path: str) -> None:
    """Garde la version précédente (fichier.1.json, fichier.2.json…) : rien n'est écrasé sans trace."""
    if not os.path.exists(path):
        return
    stem, ext = os.path.splitext(path)
    n = 1
    while os.path.exists(f"{stem}.{n}{ext}"):
        n += 1
    os.replace(path, f"{stem}.{n}{ext}")


def clean_polys(polys, what: str) -> list:
    """Contour envoyé par la page : polygones Lambert-93 fermés, en France métropolitaine, de surface non nulle."""
    try:
        polys = [[[[float(x), float(y)] for x, y in ring] for ring in poly] for poly in polys]
    except (TypeError, ValueError):
        raise NouveauError(f"{what} : contour illisible")
    if not polys or len(polys) > 50 or any(not p for p in polys) or any(len(r) < 4 or r[0] != r[-1] or len(r) > 5000 for p in polys for r in p):
        raise NouveauError(f"{what} : contour incomplet")
    if any(not (0 <= x <= 1_400_000 and 6_000_000 <= y <= 7_200_000) for p in polys for r in p for x, y in r):
        raise NouveauError(f"{what} : contour hors de France métropolitaine")
    if polys_area(polys) < 1:
        raise NouveauError(f"{what} : surface nulle")
    return polys


def check_units(units, forest_m2: float) -> list[dict]:
    """Unités envoyées par l'écran « Unités » : vérifiées, codées « parcelle-type » (lettre ajoutée si besoin)."""
    if not isinstance(units, list) or not units or len(units) > 200:
        raise NouveauError("de 1 à 200 unités attendues")
    labels: dict[str, str] = {}
    out, seen = [], {}
    total = 0.0
    for i, u in enumerate(units, 1):
        if not isinstance(u, dict):
            raise NouveauError(f"unité {i} illisible")
        t, lab, fp = str(u.get("type") or "").strip(), str(u.get("label") or "").strip(), str(u.get("fp") or "").strip()
        if not re.fullmatch(r"T\d{1,3}", t) or not lab or len(lab) > 120:
            raise NouveauError(f"unité {i} : type de peuplement à choisir")
        if labels.setdefault(t, lab) != lab:
            raise NouveauError(f"type {t} : deux libellés différents")
        if not re.fullmatch(r"[0-9A-Za-z]{1,6}", fp):
            raise NouveauError(f"unité {i} : parcelle forestière (chiffres ou lettres, 6 au plus)")
        polys = clean_polys(u.get("polys"), f"unité {i}")
        a = polys_area(polys)
        total += a
        base = f"{fp}-{t}"
        n = seen.get(base, 0)
        seen[base] = n + 1
        out.append({"code": base if n == 0 else base + "abcdefghijklmnopqrstuvwxyz"[n], "fp": fp, "type": t, "label": lab,
                    "polys": polys, "m2": a})
    if any(seen[b] > 26 for b in seen):
        raise NouveauError("trop d'unités de même type dans une parcelle")
    # le découpage ne fait que partager la forêt : la somme des unités reste celle des parcelles
    if abs(total - forest_m2) > max(1.0, 0.001 * forest_m2):
        raise NouveauError(f"les unités couvrent {total / 10000:.4f} ha pour une forêt de {forest_m2 / 10000:.4f} ha : "
                           "découpage incohérent, rien n'est enregistré")
    return out


def save_units(folder: str, units) -> dict:
    """Écrit le découpage d'une forêt créée dans l'appli : reconstruction, contours des unités, hauteurs LiDAR (si les dalles
    sont déjà là) et nouveau manifeste du brouillon. Versions précédentes gardées (.1.json…). Renvoie le manifeste."""
    folder = os.path.abspath(folder)
    if not os.path.exists(os.path.join(folder, "nouveau.json")):
        raise NouveauError("découpage possible seulement pour une forêt créée dans l'appli")
    us = check_units(units, polys_area(forest_polys(folder)))
    rp = os.path.join(folder, "reconstruction.json")
    rec = json.load(open(rp, encoding="utf-8"))
    rec["units"] = [{"fp": u["fp"], "code": u["code"], "area_declared_ha": round(u["m2"] / 10000, 4), "stand_type_code": u["type"],
                     "type_num": int(u["type"][1:]), "stand_type_label": u["label"], "geometry_status": "dessin_utilisateur",
                     "cadastral": None} for u in us]
    fps = sorted({u["fp"] for u in us}, key=lambda c: (0, int(c)) if c.isdigit() else (1, c))
    rec["forest_parcels"] = [{"code": c, "area_declared_ha": round(sum(u["m2"] for u in us if u["fp"] == c) / 10000, 4),
                              "geometry_status": "dessin_utilisateur", "cadastral": None,
                              "sum_mu_ha": round(sum(u["m2"] for u in us if u["fp"] == c) / 10000, 4),
                              "mu_count": sum(1 for u in us if u["fp"] == c)} for c in fps]
    rec["findings"] = [x for x in rec.get("findings", []) if x.get("code") != "NEW_FOREST_SINGLE_UNIT"] + [
        {"kind": "start", "code": "UNITS_DRAWN_IN_APP", "message": "Unités de gestion et types de peuplement tracés par le rédacteur "
         "sur la photo aérienne (écran Unités) ; surfaces des unités : surfaces cartographiques des contours."}]
    link_cadastre(folder, rec, us)        # lot G104 : annexe 1, parcelle(s) forestière(s) de chaque parcelle cadastrale
    _backup(rp)
    json.dump(rec, open(rp, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    gp = os.path.join(folder, "unites_L93.geojson")
    _backup(gp)
    json.dump({"type": "FeatureCollection", "name": "unites_L93", "crs": {"type": "name", "properties": {"name": "urn:ogc:def:crs:EPSG::2154"}},
               "features": [{"type": "Feature", "properties": {"unite": u["code"], "parcelle": u["fp"], "type": u["type"],
                                                               "surface_carte_ha": round(u["m2"] / 10000, 4)},
                             "geometry": {"type": "MultiPolygon", "coordinates": u["polys"]}} for u in us]},
              open(gp, "w", encoding="utf-8"), ensure_ascii=False)
    heights = ""
    mnh = os.path.join(folder, "lidar", "mnh-ign")
    if os.path.isdir(mnh):
        hp = os.path.join(folder, "lidar", "hauteurs_lidar.json")
        _backup(hp)
        try:
            _run([os.path.join(HERE, "hauteurs_lidar.py"), "summarize", "--unites", gp, "--dir", mnh, "--out", hp])
            heights = "hauteurs LiDAR recalculées par unité"
        except NouveauError as e:
            heights = "hauteurs LiDAR non recalculées : " + str(e)
    maps = ""
    if os.path.exists(os.path.join(folder, "milieu", "cartes", "cartes.json")):   # plans déjà faits (étape « cartes »)
        try:
            refresh_maps(folder)                # lot G53 : carte des peuplements de l'annexe 3, fonds IGN en cache
            maps = "carte des peuplements refaite"
        except NouveauError as e:
            maps = "carte des peuplements non refaite : " + str(e)
    decl = json.load(open(os.path.join(folder, "nouveau.json"), encoding="utf-8"))
    name = slug(decl["name"]).replace("-", "_")
    n = 2
    while os.path.exists(os.path.join(folder, f"PSG_{name}_brouillon_unites_v{n}_manifest.json")):
        n += 1
    docx = os.path.join(folder, f"PSG_{name}_brouillon_unites_v{n}.docx")
    man = docx[:-5] + "_manifest.json"
    args = [os.path.join(HERE, "build_psg_docx.py"), "--out", docx, "--manifest", man]
    for k, v in build_args(folder).items():
        args += [k, os.path.join(ROOT, v)]
    _run(args)
    return {"manifest": man, "units": [{"code": u["code"], "ha": round(u["m2"] / 10000, 4)} for u in us], "heights": heights,
            "maps": maps}
