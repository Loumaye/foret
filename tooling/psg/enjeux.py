#!/usr/bin/env python3
"""Enjeux réglementaires et environnementaux de la forêt (lot PSG-G7), d'après des services publics interrogés parcelle par
parcelle ou commune par commune.

Sources (interrogées par `fetch`, réponses brutes conservées dans un cache pour un calcul rejouable hors ligne) :
- IGN API Carto, module « nature » (données INPN / MNHN, DREAL) : Natura 2000 habitats et oiseaux, ZNIEFF de type 1 et 2,
  parcs nationaux et régionaux, réserves naturelles nationales et régionales ;
- IGN API Carto, module « GPU » (Géoportail de l'urbanisme) : servitudes d'utilité publique (assiettes surfaciques, linéaires,
  ponctuelles), document d'urbanisme, zonage, prescriptions surfaciques (espaces boisés classés) ;
- Géorisques (BRGM / ministère de la Transition écologique) : rapport de risques par commune, plans de prévention des risques
  naturels (PPRN) par commune.

L'absence d'un zonage dans une source n'établit pas son absence en droit : la rubrique l'écrit, et les zonages sans source
interrogeable (forêt de protection, réglementation des boisements, arrêté de biotope) restent à vérifier par le rédacteur.

  python tooling/psg/enjeux.py fetch --parcels DIR --cache DIR
  python tooling/psg/enjeux.py summarize --parcels DIR --cache DIR --out enjeux.json
"""
from __future__ import annotations

import argparse
import hashlib
import json
import os
import sys
import time
import urllib.parse
import urllib.request

import relief

APICARTO = "https://apicarto.ign.fr/api"
NATURE = {"natura-habitat": "Natura 2000 (directive Habitats, ZSC/SIC)", "natura-oiseaux": "Natura 2000 (directive Oiseaux, ZPS)",
          "znieff1": "ZNIEFF de type 1", "znieff2": "ZNIEFF de type 2", "pn": "Parc national", "pnr": "Parc naturel régional",
          "rnn": "Réserve naturelle nationale", "rnc": "Réserve naturelle régionale"}
GPU = {"assiette-sup-s": "servitude (surface)", "assiette-sup-l": "servitude (ligne)", "assiette-sup-p": "servitude (point)",
       "document": "document d'urbanisme", "zone-urba": "zonage d'urbanisme", "prescription-surf": "prescription surfacique"}
GEORISQUES = "https://georisques.gouv.fr/api/v1"


def _get(url) -> bytes:
    for attempt in range(4):
        try:
            with urllib.request.urlopen(url, timeout=60) as r:
                return r.read()
        except Exception as e:  # noqa: BLE001 — réseau : 4 essais espacés
            if attempt == 3:
                raise SystemExit(f"{getattr(url, 'full_url', url)[:90]}… : {e}")
            time.sleep(2 * (attempt + 1))
    raise AssertionError


def _get_json(url, service: str) -> bytes:
    """Réponse gardée seulement si c'est du JSON (lot G169) : un service en panne renvoie une page d'erreur, qui était
    rangée telle quelle puis faisait échouer la suite avec un message incompréhensible."""
    data = _get(url)
    try:
        json.loads(data.decode("utf-8"))
    except ValueError:
        raise SystemExit(f"{service} ne répond pas correctement pour l'instant (service en panne ou en maintenance) : "
                         "relancez cette étape plus tard")
    return data


URL_MAX = 6000      # au-delà, le serveur refuse l'adresse (« 414 Request-URI Too Large ») : le contour part dans le corps


def _apicarto(url: str, polys: list):
    """Requête API Carto sur un contour : dans l'adresse tant qu'elle reste courte, sinon en POST (corps JSON, géométrie
    en objet : envoyée en formulaire, elle serait ignorée et le service renverrait des zonages de toute la France)."""
    geometry = {"type": "MultiPolygon", "coordinates": polys}
    full = url + "?" + urllib.parse.urlencode({"geom": json.dumps(geometry, separators=(",", ":"))})
    if len(full) <= URL_MAX:
        return full
    return urllib.request.Request(url, data=json.dumps({"geom": geometry}, separators=(",", ":")).encode(),
                                  headers={"Content-Type": "application/json"})


def _cache_name(kind: str, key: str) -> str:
    return f"{kind}__{key}.json"


def fetch(parcels: dict[str, list], cache: str) -> dict:
    os.makedirs(cache, exist_ok=True)
    log = {"fetched": time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime()), "requests": 0}
    for code, polys in parcels.items():
        for mod, eps in (("nature", NATURE), ("gpu", GPU)):
            for ep in eps:
                data = _get_json(_apicarto(f"{APICARTO}/{mod}/{ep}", polys), "Le service API Carto de l'IGN")       # lu avant d'ouvrir le fichier : pas de fichier vide laissé
                open(os.path.join(cache, _cache_name(f"{mod}-{ep}", code)), "wb").write(data)
                log["requests"] += 1
    try:
        for insee in sorted({c.split("-")[0] for c in parcels}):
            for name, url in (("georisques-rapport", f"{GEORISQUES}/resultats_rapport_risque?code_insee={insee}"),
                              ("georisques-pprn", f"{GEORISQUES}/gaspar/pprn?codeInsee={insee}")):
                data = _get_json(url, "Le service Géorisques")
                open(os.path.join(cache, _cache_name(name, insee)), "wb").write(data)
                log["requests"] += 1
    except SystemExit as e:      # lot G185 : Géorisques en panne ne fait plus perdre Natura 2000, ZNIEFF et urbanisme
        log["georisques"] = str(e)
    json.dump(log, open(os.path.join(cache, "fetch.json"), "w", encoding="utf-8"), indent=1)
    return log


def _load(cache: str, kind: str, key: str):
    return json.load(open(os.path.join(cache, _cache_name(kind, key)), encoding="utf-8"))


def summarize(parcels: dict[str, list], cache: str) -> dict:
    zones: dict[tuple[str, str], dict] = {}
    gpu_docs, gpu_zones, sup, presc = {}, {}, {}, {}
    for code in parcels:
        for ep, label in NATURE.items():
            for ft in _load(cache, f"nature-{ep}", code).get("features", []):
                p = ft["properties"]
                key = (ep, p.get("id_mnhn") or p.get("sitecode") or p.get("nom") or p.get("sitename"))
                z = zones.setdefault(key, {"kind": ep, "label": label, "name": p.get("nom") or p.get("sitename") or "?",
                                           "id": key[1], "url": p.get("url"), "parcels": []})
                z["parcels"].append(code)
        for ft in _load(cache, "gpu-document", code).get("features", []):
            p = ft["properties"]
            gpu_docs[p.get("partition")] = {"type": p.get("du_type"), "partition": p.get("partition")}
        for ft in _load(cache, "gpu-zone-urba", code).get("features", []):
            p = ft["properties"]
            gpu_zones.setdefault(f"{p.get('libelle')} ({p.get('typezone')})", set()).add(code)
        for ep in ("assiette-sup-s", "assiette-sup-l", "assiette-sup-p"):
            for ft in _load(cache, f"gpu-{ep}", code).get("features", []):
                p = ft["properties"]
                sup.setdefault(f"{p.get('suptype', '?').upper()} — {p.get('nomsuplitt') or p.get('nomass') or '?'}", set()).add(code)
        for ft in _load(cache, "gpu-prescription-surf", code).get("features", []):
            p = ft["properties"]
            presc.setdefault(f"{p.get('libelle') or '?'} (type {p.get('typepsc')})", set()).add(code)
    communes = {}
    meta = json.load(open(os.path.join(cache, "fetch.json"), encoding="utf-8"))
    down = bool(meta.get("georisques"))
    for insee in [] if down else sorted({c.split("-")[0] for c in parcels}):
        rap = _load(cache, "georisques-rapport", insee)
        ppr = _load(cache, "georisques-pprn", insee)
        communes[insee] = {
            "name": rap.get("commune", {}).get("libelle"), "url": rap.get("url"),
            "naturels": sorted(v["libelle"] for v in rap.get("risquesNaturels", {}).values() if v.get("present")),
            "technologiques": sorted(v["libelle"] for v in rap.get("risquesTechnologiques", {}).values() if v.get("present")),
            "feu_foret": bool(rap.get("risquesNaturels", {}).get("feuForet", {}).get("present")),
            "pprn": [c.get("libPpr") for c in ppr.get("content", [])], "pprn_total": ppr.get("totalElements"),
        }
    fetched = meta.get("fetched")
    return {**({"georisques_indisponible": True} if down else {}), "fetched": fetched, "n_parcels": len(parcels),
            "zones": sorted(({**z, "parcels": sorted(set(z["parcels"]))} for z in zones.values()), key=lambda z: (z["kind"], z["name"])),
            "urbanisme": {"documents": sorted(gpu_docs.values(), key=lambda x: x["partition"] or ""),
                          "zonage": {k: sorted(v) for k, v in sorted(gpu_zones.items())},
                          "servitudes": {k: sorted(v) for k, v in sorted(sup.items())},
                          "prescriptions": {k: sorted(v) for k, v in sorted(presc.items())}},
            "communes": communes,
            "cache_sha256": hashlib.sha256("".join(sorted(
                hashlib.sha256(open(os.path.join(cache, f), "rb").read()).hexdigest() for f in os.listdir(cache))).encode()).hexdigest()}


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("action", choices=["fetch", "summarize"])
    ap.add_argument("--parcels", required=True)
    ap.add_argument("--cache", required=True)
    ap.add_argument("--out")
    a = ap.parse_args(argv)
    parcels = relief.load_parcels(a.parcels)
    if a.action == "fetch":
        print(f"{fetch(parcels, a.cache)['requests']} requêtes")
        return 0
    res = summarize(parcels, a.cache)
    for z in res["zones"]:
        print(f"{z['label']} : {z['name']} ({z['id']}) — {len(z['parcels'])} parcelle(s)")
    print("urbanisme :", res["urbanisme"])
    for c in res["communes"].values():
        print(c["name"], c["naturels"], c["technologiques"], "PPRN", c["pprn"])
    json.dump(res, open(a.out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
