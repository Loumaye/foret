#!/usr/bin/env python3
"""Rubrique 2.1 « La région forestière » rédigée par l'application (lot G49, demande de Loumaye du 12/12/2026).

Le texte est assemblé à partir de trois sources, chacune citée dans le brouillon :
1. la grande région écologique (GRECO) de chaque commune, lue dans l'annexe 11 du SRGS de Bourgogne-Franche-Comté 2023
   (`srgs_bfc_2023_communes_greco.json`, produit par `srgs_communes.py`, lecture mécanique) ;
2. la localisation de la forêt dans les sylvoécorégions (SER) de l'IGN et, si elle est connue, sa région forestière
   nationale (IFN) : fichier de la forêt (`--localisation`), relevé par l'assistant sur la couche officielle
   LANDCOVER.SYLVOECOREGIONS de la Géoplateforme (lecture visuelle, « lecture IA, non vérifiée ») ou saisi par l'utilisateur ;
3. la présentation du massif dans le SRGS 2023 (partie I, § 1.2), résumée par l'assistant avec la page
   (`SER_SRGS` ci-dessous, « lecture IA, à relire »).

Ce qui manque est dit (« À COMPLÉTER », motif) ; rien n'est déduit d'une source qui ne le dit pas.

  python tooling/psg/region_forestiere.py --reconstruction RECON.json --localisation LOC.json --out REGION.json
"""
from __future__ import annotations

import argparse
import datetime
import json
import os
import re
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import regions as rg  # noqa: E402
import srgs_communes as sc  # noqa: E402

TABLE = os.path.join(HERE, "srgs_bfc_2023_communes_greco.json")
SRGS = "Schéma régional de gestion sylvicole de Bourgogne-Franche-Comté (CNPF, 2023)"
DEPTS = {"21": "Côte-d'Or", "25": "Doubs", "39": "Jura", "58": "Nièvre", "70": "Haute-Saône", "71": "Saône-et-Loire",
         "89": "Yonne", "90": "Territoire de Belfort"}
GRECO_LETTER = {"Domaine semi-atlantique": "B", "Domaine semi-continental": "C", "Vosges": "D", "Jura": "E",
                "Massif central": "G"}

# Sylvoécorégions de l'IGN (nom officiel) et massif du SRGS 2023 qui les présente, résumé par l'assistant (lecture IA, à
# relire) ; la page est celle du SRGS (version web). Une SER absente d'ici : présentation « À COMPLÉTER ».
SER_SRGS = {
    "G23": {"name": "Morvan et Autunois", "greco": "Massif central", "massif": "Le Morvan et ses annexes", "section": "1.2.4.1",
            "page": 30,
            "summary": ("Le SRGS rattache à ce massif le Morvan, le massif de Saint-Saulge, le plateau de l'Autunois et les "
                        "hauteurs comprises entre Givry et Saint-Léger-sur-Dheune. Ce sont des reliefs cristallins (gneiss, "
                        "granites, microgranites) qui dominent des plaines ou des plateaux non cristallins, entre 450 et 900 m "
                        "d'altitude. Ils portent des arènes sableuses et des sols acides, parfois lessivés ou podzolisés. "
                        "Le massif est surtout à l'étage collinéen : les chênaies-hêtraies (charmaies) acidiphiles dominent sous "
                        "700 m, la hêtraie montagnarde au-dessus ou en versant nord, avec de nombreuses plantations de douglas "
                        "et d'épicéa installées après la seconde guerre mondiale. Le climat du Massif central est décrit comme "
                        "semi-montagnard : 800 à 1 500 mm de pluie par an, 8 à 11 °C de moyenne annuelle et des gelées tardives "
                        "fréquentes.")},
    "C51": {"name": "Saône, Bresse et Dombes", "greco": "Domaine semi-continental", "massif": "Le fossé bressan",
            "section": "1.2.2.2 c", "page": 25,
            "summary": ("En Saône-et-Loire, le SRGS décrit ce massif en deux ensembles. À l'ouest, de part et d'autre de la "
                        "Saône, du Doubs et de la Grosne, c'est une plaine presque plate, faite des terrasses alluviales "
                        "successives de la Saône, sur alluvions à base de marnes et d'argiles ; les sols hydromorphes y sont "
                        "fréquents. Les vallées sont peu boisées, mais les terrasses portent une suite presque continue de "
                        "massifs (Gergy, Givry, La Ferté…), surtout feuillus et souvent à base de chêne pédonculé de haute "
                        "qualité. À l'est, la Bresse est une plaine d'étangs et de petits cours d'eau. Le SRGS note des "
                        "peuplements parfois dégradés (bouleaux, trembles), le frêne atteint par la chalarose, l'importance "
                        "de la populiculture le long de la Saône et des sols riches et profonds favorables au chêne, au frêne, "
                        "au merisier et au sycomore (pages 25 et 26).")},
    "C20": {"name": "Plateaux calcaires du Nord-Est", "greco": "Domaine semi-continental",
            "massif": "Les plateaux calcaires de la Saône-et-Loire", "section": "1.2.2.1 f", "page": 24,
            "summary": ("En Saône-et-Loire, le SRGS décrit la Côte chalonnaise et la Côte mâconnaise : deux chaînons calcaires "
                        "parallèles orientés nord-sud, séparés par la vallée de la Grosne. Les calcaires durs y donnent des sols "
                        "squelettiques, filtrants et secs, ou des rendosols. La chênaie thermophile (chêne sessile mêlé de chêne "
                        "pubescent) est le peuplement le plus répandu ; sa qualité médiocre a conduit à d'importants boisements "
                        "en cèdre de l'Atlas et en pin noir d'Autriche.")},
    "B92": {"name": "Bourbonnais et Charolais", "greco": "Domaine semi-atlantique", "massif": "Le Charolais", "section": "1.2.1.5",
            "page": 20,
            "summary": ("Le SRGS décrit le Charolais (sud-ouest de la Saône-et-Loire : Brionnais, bassin minier, vallée de "
                        "l'Arroux, bas Morvan, val de Loire) comme une vaste pénéplaine de 300 à 400 m d'altitude, sur un "
                        "assemblage de granites, gneiss, schistes et grès en partie recouverts de sédiments calcaires ou de "
                        "dépôts limono-argileux, qui donnent des sols profonds, surtout limoneux ou argileux. C'est un pays "
                        "d'élevage peu boisé (16 %), où les chênaies acidiphiles à chênes sessile et pédonculé, souvent "
                        "dégradées, occupent l'essentiel de la forêt ; des reboisements résineux ont été faits au nord-est.")},
}
READ_IA = "lecture IA, non vérifiée"

# Lot G185 : hors Bourgogne-Franche-Comté. Grandes régions écologiques de l'IGN, d'après la lettre du code de la SER.
GRECO_IGN = {"A": "Grand Ouest cristallin et océanique", "B": "Centre Nord semi-océanique", "C": "Grand Est semi-continental",
             "D": "Vosges", "E": "Jura", "F": "Sud-Ouest océanique", "G": "Massif central", "H": "Alpes", "I": "Pyrénées",
             "J": "Méditerranée", "K": "Corse"}
# Présentations résumées d'après le schéma de la région même (texte, source) ; une SER absente : « à compléter ».
SER_AUTRES = {
    "F21": ("Le schéma régional de gestion sylvicole d'Aquitaine décrit les Landes de Gascogne comme un vaste triangle couvert "
            "aux trois quarts de forêts : une plaine sableuse très plate, au climat océanique doux, aux sols sableux "
            "podzolisés pauvres et très acides (pH de 3,5 à 5,5), où la profondeur de la nappe phréatique distingue les "
            "stations. Le pin maritime y est l'essence principale (92 % des surfaces boisées de production), traité presque "
            "exclusivement en futaie régulière. Le massif est soumis à un risque d'incendie élevé, d'où une défense des "
            "forêts contre l'incendie (DFCI) organisée en associations syndicales de propriétaires.",
            "Schéma régional de gestion sylvicole d'Aquitaine (CRPF, 2005), § I.2.2 et II.2, pages 9, 10, 16 et 17 du PDF : "
            "présentation résumée par l'assistant (lecture IA, à relire)"),
}


def outside(recon: dict, loc: dict | None, dep: str) -> dict:
    """Rubrique 2.1 hors Bourgogne-Franche-Comté : rien n'est lu dans les documents de Bourgogne."""
    communes = communes_of(recon)
    paras, sources, todo = [], [], []
    loc = loc or {}
    ser = (loc.get("ser") or "").strip().upper()
    greco = GRECO_IGN.get(ser[:1], "")
    if communes:
        paras.append(("La forêt est située sur la commune de " + communes[0] if len(communes) == 1 else
                      "La forêt est située sur les communes de " + ", ".join(communes[:-1]) + " et " + communes[-1])
                     + ", département " + rg_dep_name(dep) + ".")
    if ser:
        name = loc.get("ser_name") or ""
        txt = f"La forêt se trouve dans la sylvoécorégion {ser}{' « ' + name + ' »' if name else ''} de l'IGN"
        if greco:
            txt += f", dans la grande région écologique « {greco} »"
        if loc.get("ser_note"):
            txt += f" ({loc['ser_note']})"
        paras.append(txt + ".")
        sources.append(f"{loc.get('ser_source') or 'IGN, sylvoécorégions'} ; localisation : {loc.get('ser_method') or 'non précisée'} "
                       f"({loc.get('read_mode') or READ_IA}, {loc.get('date') or 'date ?'})")
    else:
        todo.append("sylvoécorégion (SER) de la forêt : à localiser sur la carte officielle des sylvoécorégions de l'IGN")
    rf = (loc.get("region_ifn") or "").strip()
    if rf:
        paras.append(f"Sa région forestière nationale (IFN) est « {rf} »"
                     + (f" ({loc['region_ifn_source']})" if loc.get("region_ifn_source") else "") + ".")
    else:
        todo.append("région forestière nationale (IFN) : à lire sur la carte des régions forestières de la région (DRAAF ou IGN)")
    info = SER_AUTRES.get(ser)
    if info:
        paras.append(info[0])
        sources.append(info[1])
    elif ser:
        todo.append(f"présentation de la sylvoécorégion {ser}, d'après le schéma régional de gestion sylvicole ou l'IGN")
    return {"schema": "psg-region-forestiere@1", "generated": datetime.date.today().isoformat(), "communes": communes,
            "department": dep, "greco": [greco] if greco else [], "ser": ser, "region_ifn": rf, "paragraphs": paras,
            "sources": sources, "todo": todo, "read_mode": READ_IA if (info or ser) else "lecture mécanique"}


def rg_dep_name(codes: str) -> str:
    from build_psg_docx import dep_name
    return ", ".join(dep_name(c) for c in rg.deps_of(codes))


SER_WFS = "https://geodata.inrae.fr/geoserver/ows"     # couche « ser_l93 » des sylvoécorégions de l'IGN, diffusée par INRAE


def locate(parcels_dir: str) -> dict:
    """Lot G56 : SER de chaque parcelle, demandée au service WFS public de la couche des sylvoécorégions (ser_l93) au
    centre de la parcelle (moyenne des sommets, Lambert-93). Lecture mécanique ; aucune géométrie gardée."""
    import urllib.parse
    import urllib.request
    import geologie
    import relief
    lam = geologie.Lambert({"a": 6378137.0, "inv_f": 298.257222101, "x0": 700000.0, "y0": 6600000.0, "lon0": 3.0,
                            "lat1": 44.0, "lat2": 49.0, "lat0": 46.5})
    found: dict[str, dict] = {}
    for ref, polys in relief.load_parcels(parcels_dir).items():
        pts = [lam.forward(x, y) for x, y in polys[0][0]]
        cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
        q = urllib.parse.urlencode({"service": "WFS", "version": "2.0.0", "request": "GetFeature", "typeNames": "inrae:ser_l93",
                                    "srsName": "EPSG:2154", "bbox": f"{cx - 1:.1f},{cy - 1:.1f},{cx + 1:.1f},{cy + 1:.1f},EPSG:2154",
                                    "outputFormat": "application/json", "propertyName": "codeser,NomSER"})
        with urllib.request.urlopen(f"{SER_WFS}?{q}", timeout=90) as r:
            feats = json.loads(r.read().decode("utf-8")).get("features", [])
        for f in feats:
            p = f["properties"]
            found.setdefault(p["codeser"], {"name": p["NomSER"], "parcels": []})["parcels"].append(ref)
    if not found:
        return {}
    main = max(found, key=lambda k: len(found[k]["parcels"]))
    note = ("" if len(found) == 1 else "parcelles réparties : " + " ; ".join(
        f"{k} ({', '.join(v['parcels'])})" for k, v in sorted(found.items())))
    return {"ser": main, "ser_name": found[main]["name"], "ser_note": note,
            "ser_method": "interrogation du service WFS public de la couche des sylvoécorégions ser_l93 (IGN, diffusée par "
                          "INRAE GeoData) au centre de chaque parcelle",
            "ser_source": "IGN, sylvoécorégions (couche ser_l93, service WFS d'INRAE GeoData)",
            "read_mode": "lecture mécanique", "date": datetime.date.today().isoformat(), "region_ifn": "",
            "parcels": {k: v["parcels"] for k, v in found.items()}}


# Lot G186 : régions forestières de l'IFN. Couche « rfifn250_l93 » de l'Inventaire forestier national (2002), téléchargée
# une fois sur le site de l'inventaire forestier de l'IGN et gardée hors Git (usage interne, rediffusion interdite par sa
# notice ; la source doit être citée).
IFN_URL = "https://inventaire-forestier.ign.fr/IMG/zip/rf250_l93_shp.zip"
IFN_DIR = os.path.join(os.path.dirname(os.path.dirname(HERE)), "data", "reference", "ign-regions-forestieres", "rf250")
IFN_SOURCE = "Inventaire forestier national - 2002, carte des régions forestières départementales au 1/250 000"


def ifn_layer(folder: str | None = None, fetch: bool = True) -> str | None:
    """Chemin de la couche des régions forestières ; téléchargée si elle manque (None si le téléchargement échoue)."""
    folder = folder or IFN_DIR
    shp = os.path.join(folder, "rfifn250_l93.shp")
    if os.path.exists(shp) and os.path.exists(shp[:-4] + ".dbf"):
        return shp
    if not fetch:
        return None
    import io
    import urllib.request
    import zipfile
    try:
        req = urllib.request.Request(IFN_URL, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=120) as r:
            raw = r.read()
        os.makedirs(folder, exist_ok=True)
        with zipfile.ZipFile(io.BytesIO(raw)) as z:
            for n in z.namelist():
                if os.path.basename(n) and ".." not in n and not os.path.isabs(n):
                    open(os.path.join(folder, os.path.basename(n)), "wb").write(z.read(n))
    except (OSError, ValueError, zipfile.BadZipFile):
        return None
    return shp if os.path.exists(shp) else None


def ifn_name(label: str) -> str:
    """« PLATEAU LANDAIS » → « Plateau landais » ; « BAS-ADOUR ET CHALOSSE » → « Bas-Adour et Chalosse ». La couche est en
    capitales : majuscule au premier mot, après un trait d'union et après « de », « du », « des », « d' », « et », « en »."""
    small = {"et", "de", "du", "des", "la", "le", "les", "en", "sur", "sous", "aux", "au", "d", "l"}
    parts = re.split(r"(\s+|-|')", label.strip().lower())
    out, prev = [], ""
    for i, w in enumerate(parts):
        if w.isalpha():
            up = not prev or (w not in small and (parts[i - 1] == "-" or prev in ("de", "du", "des", "d", "et", "en")))
            out.append(w.capitalize() if up else w)
            prev = w
        else:
            out.append(w)
    return "".join(out)


def locate_ifn(parcels_dir: str, shp: str | None) -> dict:
    """Région forestière IFN de chaque parcelle (point au centre, comme pour la SER) : {region_ifn, region_ifn_source, …} ou {}."""
    if not shp:
        return {}
    import geologie
    import relief
    lam = geologie.Lambert({"a": 6378137.0, "inv_f": 298.257222101, "x0": 700000.0, "y0": 6600000.0, "lon0": 3.0,
                            "lat1": 44.0, "lat2": 49.0, "lat0": 46.5})
    rows = geologie.read_dbf(shp[:-4] + ".dbf", ["DEP", "REGD", "REGIOND", "REGN", "REGIONN"])
    found: dict[tuple, list[str]] = {}
    for ref, polys in relief.load_parcels(parcels_dir).items():
        pts = [lam.forward(x, y) for x, y in polys[0][0]]
        cx, cy = sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)
        for idx, rings in geologie.read_shp_polygons(shp, (cx, cy, cx, cy)):
            if geologie.in_rings_evenodd(cx, cy, rings):
                r = rows[idx]
                found.setdefault((r["REGIONN"], r["REGN"], r["REGIOND"], r["DEP"]), []).append(ref)
                break
    if not found:
        return {}
    main = max(found, key=lambda k: len(found[k]))
    others = sorted({ifn_name(k[0]) for k in found if k[0] != main[0]})
    return {"region_ifn": ifn_name(main[0]),
            "region_ifn_source": f"code {main[1]}" + (f" ; une partie des parcelles en {', '.join(others)}" if others else "")
                                 + f" ; {IFN_SOURCE}, lue par l'application au centre de chaque parcelle",
            "region_ifn_code": main[1], "region_ifn_departementale": main[2]}


def communes_of(recon: dict) -> list[str]:
    return sorted({c["commune_name"] for c in recon.get("cadastral", []) if c.get("commune_name")})


def write(recon: dict, loc: dict | None, table: dict | None = None) -> dict:
    """Paragraphes de la rubrique 2.1, sources et points à compléter."""
    table = table if table is not None else json.load(open(TABLE, encoding="utf-8"))
    dep = recon["property"].get("department_code", "")
    if not rg.covered(dep):
        return outside(recon, loc, dep)
    communes = communes_of(recon)
    paras, sources, todo = [], [], []
    found = {c: sc.lookup(table, dep, c) for c in communes}
    grecos = sorted({g for v in found.values() for g in v})
    where = (f"La forêt est située sur la commune de {communes[0]}" if len(communes) == 1 else
             "La forêt est située sur les communes de " + ", ".join(communes[:-1]) + " et " + communes[-1]) if communes else ""
    where += f" ({DEPTS.get(dep, 'département ' + dep)})" if where and dep else ""
    if where and grecos and all(found.values()):
        paras.append(where + ". D'après la liste des communes par grande région écologique du SRGS, "
                     + ("cette commune relève" if len(communes) == 1 else "ces communes relèvent")
                     + " de la grande région écologique (GRECO) " + " et ".join(f"« {g} »" for g in grecos) + ".")
        sources.append(f"{SRGS}, annexe 11 « Liste des communes par Grandes régions écologiques » ({table.get('file', '')}, "
                       f"sha256 {table.get('sha256', '')[:12]}), lecture mécanique par l'application")
    else:
        if where:
            paras.append(where + ".")
        miss = [c for c, v in found.items() if not v]
        todo.append(("grande région écologique : communes " if len(miss) > 1 else "grande région écologique : commune ")
                    + ", ".join(miss) + (" introuvables" if len(miss) > 1 else " introuvable") + " dans l'annexe 11 du SRGS"
                    if miss else "grande région écologique : communes de la forêt inconnues")
    loc = loc or {}
    ser = (loc.get("ser") or "").strip().upper()
    info = SER_SRGS.get(ser)
    if ser:
        name = loc.get("ser_name") or (info or {}).get("name", "")
        txt = f"La forêt se trouve dans la sylvoécorégion {ser}{' « ' + name + ' »' if name else ''} de l'IGN"
        if loc.get("ser_note"):
            txt += f" ({loc['ser_note']})"
        paras.append(txt + ".")
        sources.append(f"{loc.get('ser_source') or 'IGN, couche des sylvoécorégions LANDCOVER.SYLVOECOREGIONS (Géoplateforme)'} ; localisation : "
                       f"{loc.get('ser_method') or 'non précisée'} ({loc.get('read_mode') or READ_IA}, {loc.get('date') or 'date ?'})")
        g = (info or {}).get("greco")
        if g and grecos and g not in grecos and GRECO_LETTER.get(g) != ser[:1]:
            todo.append(f"la SER {ser} appartient à la GRECO « {g} », différente de celle de l'annexe 11 : à vérifier")
        elif grecos and ser[:1] not in {GRECO_LETTER.get(x) for x in grecos}:
            paras.append(f"La lettre de la SER ({ser[:1]}) ne correspond pas à la grande région écologique donnée par l'annexe 11 "
                         f"du SRGS pour la commune : la forêt est en limite, ou l'une des deux lectures est à reprendre.")
            todo.append("cohérence entre la SER et la grande région écologique de la commune à vérifier")
    else:
        todo.append("sylvoécorégion (SER) de la forêt : à localiser sur la carte officielle des sylvoécorégions de l'IGN")
    rf = (loc.get("region_ifn") or "").strip()
    if rf:
        paras.append(f"Sa région forestière nationale (IFN) est « {rf} »"
                     + (f" ({loc['region_ifn_source']})" if loc.get("region_ifn_source") else "") + ".")
    else:
        # lot G170 : ce qu'il faut faire, pas ce que l'application n'a pas pu faire (aucune liste des communes par région
        # forestière dans les documents fournis, couche non diffusée en service public)
        todo.append("région forestière nationale (IFN) : à lire sur la carte des régions forestières de la DRAAF "
                    "Bourgogne-Franche-Comté (2017)")
    if info:
        paras.append(f"Le SRGS présente ce secteur sous le nom « {info['massif']} » (§ {info['section']}, page {info['page']}). "
                     + info["summary"])
        sources.append(f"{SRGS}, partie I, § {info['section']}, page {info['page']} : présentation résumée par l'assistant "
                       f"({READ_IA}, à relire)")
    elif ser:
        todo.append(f"présentation de la sylvoécorégion {ser}, d'après le SRGS ou l'IGN")
    return {"schema": "psg-region-forestiere@1", "generated": datetime.date.today().isoformat(), "communes": communes,
            "department": dep, "greco": grecos, "ser": ser, "region_ifn": rf, "paragraphs": paras, "sources": sources,
            "todo": todo, "read_mode": READ_IA if (info or ser) else "lecture mécanique"}


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--reconstruction", required=True)
    ap.add_argument("--localisation", help="localisation de la forêt (JSON : ser, ser_method, region_ifn…)")
    ap.add_argument("--localiser", metavar="PARCELLES", help="lot G56 : demander la SER au service public (dossier des "
                    "parcelles) et écrire --localisation s'il n'existe pas")
    ap.add_argument("--out", required=True)
    a = ap.parse_args(argv)
    recon = json.load(open(a.reconstruction, encoding="utf-8"))
    if a.localiser and a.localisation and not os.path.exists(a.localisation):
        found = locate(a.localiser)
        if found:
            json.dump(found, open(a.localisation, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    loc = json.load(open(a.localisation, encoding="utf-8")) if a.localisation and os.path.exists(a.localisation) else None
    if a.localiser and loc is not None and not (loc.get("region_ifn") or "").strip():      # lot G186 : région IFN par la couche
        got = locate_ifn(a.localiser, ifn_layer())
        if got:
            loc.update(got)
            json.dump(loc, open(a.localisation, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    r = write(recon, loc)
    json.dump(r, open(a.out, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    print(f"{len(r['paragraphs'])} paragraphes, {len(r['sources'])} sources, à compléter : {len(r['todo'])}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
