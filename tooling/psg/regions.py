#!/usr/bin/env python3
"""Ce que l'application sait d'une région, et ce qu'elle ne sait pas (lot G185).

Les règles de sylviculture contrôlées par l'application sont celles du SRGS de Bourgogne-Franche-Comté, validées par le
propriétaire. Elles ne valent que dans les huit départements de cette région : ailleurs, aucune règle, aucun itinéraire,
aucune coupe ni aucun travail n'en est tiré, et le brouillon comme les écrans le disent. Le classement au risque d'incendie
vient de l'arrêté interministériel du 6 février 2024 (article 3), valable partout.

Lot G186 : une autre région s'ajoute par un fichier, sans toucher au code. Un fichier `regles_srgs_<région>.json` de ce
dossier qui porte une clé « region » (nom, départements) est le « lot de règles » de ces départements : ses règles, ses
itinéraires, ses traitements, son relevé de stations. Le choix se fait par le département de la forêt. Tant que le
propriétaire n'a pas relu ces règles (« review »), elles sont appliquées mais annoncées partout comme relevées par
l'application et non relues ; la Bourgogne-Franche-Comté garde son fichier validé, sans changement."""
from __future__ import annotations

import copy
import glob
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
UNREVIEWED = "lu_par_assistant"        # statut d'une règle relevée par l'assistant, pas encore relue par le propriétaire

BFC_LOT = "fr-bfc-srgs-2023"
# code : (nom de la région, titre du schéma à consulter, départements)
REGIONS = {
    "ara": ("Auvergne-Rhône-Alpes", "SRGS d'Auvergne-Rhône-Alpes (2023)", "01 03 07 15 26 38 42 43 63 69 73 74"),
    "bfc": ("Bourgogne-Franche-Comté", "SRGS de Bourgogne-Franche-Comté (2023)", "21 25 39 58 70 71 89 90"),
    "bre": ("Bretagne", "SRGS de Bretagne (2023)", "22 29 35 56"),
    "cvl": ("Centre-Val de Loire", "SRGS du Centre-Val de Loire (2023)", "18 28 36 37 41 45"),
    "cor": ("Corse", "SRGS de Corse (2006)", "2A 2B"),
    "ges": ("Grand Est", "SRGS du Grand Est (2024)", "08 10 51 52 54 55 57 67 68 88"),
    "hdf": ("Hauts-de-France", "SRGS des Hauts-de-France (2023)", "02 59 60 62 80"),
    "idf": ("Île-de-France", "SRGS d'Île-de-France (2023)", "75 77 78 91 92 93 94 95"),
    "nor": ("Normandie", "SRGS de Normandie (2023)", "14 27 50 61 76"),
    "naq": ("Nouvelle-Aquitaine", "", "16 17 19 23 24 33 40 47 64 79 86 87"),
    "occ": ("Occitanie", "SRGS d'Occitanie (2024)", "09 11 12 30 31 32 34 46 48 65 66 81 82"),
    "pdl": ("Pays de la Loire", "SRGS des Pays de la Loire (2023)", "44 49 53 72 85"),
    "pac": ("Provence-Alpes-Côte d'Azur", "SRGS de Provence-Alpes-Côte d'Azur (2023)", "04 05 06 13 83 84"),
}
# En Nouvelle-Aquitaine, le schéma régional unique n'est pas encore approuvé : « Les SRGS des anciennes régions (Aquitaine,
# Limousin, Poitou-Charentes) restent applicables pendant la durée d'élaboration du nouveau document » (CNPF
# Nouvelle-Aquitaine, page « Le schéma régional de gestion sylvicole », lue le 01/01/2027).
NAQ_OLD = (("SRGS d'Aquitaine (2005)", "24 33 40 47 64"), ("SRGS du Limousin", "19 23 87"),
           ("SRGS de Poitou-Charentes", "16 17 79 86"))
NAQ_NOTE = ("le schéma de Nouvelle-Aquitaine n'étant pas encore approuvé, ceux des anciennes régions restent applicables "
            "(CNPF Nouvelle-Aquitaine)")
# Arrêté du 6 février 2024 (modifié le 20 mai 2025 et le 13 avril 2026), article 3 : départements dont les bois et forêts
# sont réputés particulièrement exposés au risque d'incendie (article L.133-1 du code forestier).
FIRE_DEPS = set("04 05 06 07 09 11 12 13 2A 2B 24 26 30 33 34 40 46 47 48 64 65 66 81 83 84".split())
FIRE_SOURCE = ("arrêté du 6 février 2024 classant les bois et forêts exposés au risque d'incendie (modifié les 20 mai 2025 "
               "et 13 avril 2026), articles 3 et 4")
# Arrêtés préfectoraux de débroussaillement relevés par l'application : à vérifier avant dépôt.
OLD_ORDERS = {"40": "arrêté préfectoral des Landes n° AP2025-1076 du 22 août 2025, modifié par l'arrêté n° AP2026-140"}


def deps_of(codes) -> list[str]:
    """« 71 », « 40, 33 » ou « 040 » → numéros de département à deux caractères."""
    out = []
    for c in re.split(r"[,; ]+", str(codes or "").upper()):
        if c:
            out.append(c[1:] if len(c) == 3 and c.startswith("0") else c.zfill(2))
    return out


def region_of(dep: str) -> str | None:
    return next((k for k, (_, _, d) in REGIONS.items() if dep in d.split()), None)


def covered(codes) -> bool:
    """Faux dès qu'un département de la forêt est d'une autre région (ou d'outre-mer) : l'application n'a alors pas ses règles.
    Sans département connu : vrai (rien ne permet de dire que la forêt est ailleurs)."""
    return not any(region_of(d) not in (None, "bfc") or d.startswith("97") for d in deps_of(codes))


def schema_of(dep: str) -> str:
    if region_of(dep) == "naq":
        return next(t for t, d in NAQ_OLD if dep in d.split())
    r = region_of(dep)
    return REGIONS[r][1] if r else f"SRGS de la région du département {dep}"


def schemas(codes) -> list[str]:
    return list(dict.fromkeys(schema_of(d) for d in deps_of(codes)))


def names(codes) -> list[str]:
    return list(dict.fromkeys(REGIONS[r][0] for r in (region_of(d) for d in deps_of(codes)) if r))


def applicable_text(codes) -> str:
    """Phrase du PSG hors région couverte : le schéma à respecter, sans rien affirmer de son contenu."""
    s = schemas(codes)
    txt = ("Le schéma régional de gestion sylvicole (SRGS) applicable à la forêt est le " if len(s) == 1 else
           "Les schémas régionaux de gestion sylvicole (SRGS) applicables à la forêt sont les ") + " et le ".join(s)
    return txt + (f" ; {NAQ_NOTE}." if any(region_of(d) == "naq" for d in deps_of(codes)) else ".")


def missing_text(codes) -> str:
    """Ce que l'application dit au rédacteur et à l'écran."""
    where = " et ".join(names(codes)) or "cette région"
    return (f"Forêt hors de Bourgogne-Franche-Comté ({where}) : l'application n'a pas les règles du "
            f"{' ni celles du '.join(schemas(codes))}. Elle ne propose et ne contrôle aucun itinéraire, coupe ou travail ; "
            "les règles de Bourgogne-Franche-Comté ne sont pas appliquées.")


_PACKS: list[dict] | None = None
_APPLIED: dict[str, dict] = {}


def packs() -> list[dict]:
    """Lots de règles régionaux du dossier : fichiers regles_srgs_*.json qui portent une clé « region » et ses départements."""
    global _PACKS
    if _PACKS is None:
        _PACKS = []
        for f in sorted(glob.glob(os.path.join(HERE, "regles_srgs_*.json"))):
            try:
                d = json.load(open(f, encoding="utf-8"))
            except (OSError, ValueError):
                continue
            if isinstance(d.get("region"), dict) and d["region"].get("departments"):
                _PACKS.append(dict(d, pack_file=os.path.basename(f)))
    return _PACKS


def pack_for(codes) -> dict | None:
    """Le lot de règles dont les départements contiennent tous ceux de la forêt ; None sinon (ou sans département connu)."""
    deps = deps_of(codes)
    return next((p for p in packs() if deps and all(d in p["region"]["departments"] for d in deps)), None)


def applied(pack: dict) -> dict:
    """Le lot tel que le moteur l'emploie : règles relevées rendues applicables, et document marqué « non relu ». Les
    traitements et natures de coupe de ses itinéraires sont ajoutés aux tables du moteur (noms distincts des fiches de
    Bourgogne-Franche-Comté, qui ne changent pas)."""
    key = pack.get("corpus_lot") or pack.get("pack_file") or ""
    if key not in _APPLIED:
        d = copy.deepcopy(pack)
        n = 0
        for r in d.get("rules", []):
            if r.get("status") == UNREVIEWED:
                r["status"], r["read_by_assistant"] = "validated", True
                n += 1
        rv = d.get("review") or {}
        d["reviewed"] = not n and rv.get("status") == "validated"
        d["review_note"] = "" if d["reviewed"] else rv.get("note", "")
        d["applied"] = True
        import propositions as pr
        pr.TRAITEMENT.update(d.get("traitements") or {})
        pr.NATURE.update(d.get("natures") or {})
        _APPLIED[key] = d
    return _APPLIED[key]


def words(doc: dict | None) -> dict[str, str]:
    """Mots qui disent d'où viennent les règles : validées par le propriétaire (Bourgogne-Franche-Comté), ou relevées par
    l'application et non relues (lot d'une autre région)."""
    if doc and doc.get("applied") and not doc.get("reviewed"):
        name = (doc.get("region") or {}).get("name", "")
        return {"validees": "relevées par l'application, non relues par le propriétaire",
                "vous": "relevées par l'application, que vous n'avez pas relues",
                "srgs": doc.get("source_document", "SRGS"), "region": name}
    return {"validees": "validées par le propriétaire", "vous": "validées par vous",
            "srgs": "SRGS Bourgogne-Franche-Comté 2023", "region": "Bourgogne-Franche-Comté"}


def traitements(doc: dict | None) -> dict:
    """Traitement visé par chaque itinéraire proposé à l'écran : ceux du lot, ou ceux de Bourgogne-Franche-Comté seuls."""
    import propositions as pr
    if doc and doc.get("applied"):
        return dict(doc.get("traitements") or {})
    other = {k for p in packs() for k in (p.get("traitements") or {})}
    return {k: v for k, v in pr.TRAITEMENT.items() if k not in other}


def fiche(it: str) -> str:
    """Un itinéraire tel qu'on le cite après « fiche » : le numéro en Bourgogne-Franche-Comté, le nom entre guillemets ailleurs."""
    it = str(it or "")
    return it if re.fullmatch(r"[\d./]+", it) else f"« {it} »"


def known(it: str) -> bool:
    """Vrai pour un numéro de fiche ou pour un itinéraire d'un lot de règles ; faux pour un traitement écrit librement."""
    import propositions as pr
    it = str(it or "").strip()
    return bool(re.fullmatch(r"[\d./]+", it)) or it in pr.TRAITEMENT


def essences_ifn(doc: dict | None, region_ifn: str) -> dict | None:
    """Essences que le schéma de la région cite pour la région forestière IFN de la forêt : {majoritaires, autres, source}."""
    tab = (doc or {}).get("essences_region_ifn") or {}
    name = re.sub(r"\s+", " ", str(region_ifn or "")).strip().lower()
    hit = next((v for k, v in (tab.get("regions") or {}).items() if name and name.startswith(k)), None)
    return dict(hit, source=f"{tab.get('source', '')}, p. {tab.get('page', '?')}") if hit else None


def build_defaults(build: dict) -> dict:
    """Ajoute le relevé de stations du lot de la région quand la forêt est dans sa sylvoécorégion et qu'aucun guide n'est
    donné dans la configuration. Rien d'autre n'est changé."""
    if not build or build.get("--station-guide") or not build.get("--reconstruction"):
        return build
    try:
        dep = json.load(open(build["--reconstruction"], encoding="utf-8"))["property"].get("department_code", "")
        ser = json.load(open(build["--region"], encoding="utf-8")).get("ser", "") if build.get("--region") else ""
    except (OSError, ValueError, KeyError):
        return build
    sg = (pack_for(dep) or {}).get("station_guide") or {}
    if not sg.get("file") or ser not in (sg.get("ser") or []) or not os.path.exists(os.path.join(HERE, sg["file"])):
        return build
    return dict(build, **{"--station-guide": os.path.relpath(os.path.join(HERE, sg["file"]), ROOT).replace("\\", "/")})


def effective_rules(doc: dict | None, codes) -> dict | None:
    """Les règles à employer pour cette forêt : le fichier donné en Bourgogne-Franche-Comté ; dans une région qui a son lot
    de règles, ce lot ; ailleurs, aucune."""
    if doc is None:
        return doc
    if doc.get("region") and not doc.get("applied"):              # un lot donné directement : seulement dans ses départements
        deps = deps_of(codes)
        if not deps or all(d in doc["region"]["departments"] for d in deps):
            return applied(doc)
    elif covered(codes) or doc.get("corpus_lot") != BFC_LOT:
        return doc
    pack = pack_for(codes)
    if pack:
        return applied(pack)
    return {"schema": doc.get("schema"), "source_document": " et ".join(schemas(codes)), "corpus_lot": None,
            "covered": False, "missing": missing_text(codes), "applicable": applicable_text(codes), "rules": [],
            "matrix": {}, "renvois": {}}


def effective_itineraries(itins: dict | None, codes) -> dict | None:
    """Hors Bourgogne-Franche-Comté, un numéro de fiche (« 1.1 ») renvoie aux fiches de Bourgogne : il est écarté. Un
    traitement écrit en clair reste (dans une région qui a son lot de règles, c'est le nom d'un de ses itinéraires)."""
    if not itins or covered(codes):
        return itins
    return {u: dict(v, itineraire="") if re.fullmatch(r"\s*\d(\.\d)+\s*", str(v.get("itineraire") or "")) else v
            for u, v in itins.items()}


def fire(codes) -> dict | None:
    """Classement au risque d'incendie et débroussaillement, pour les départements de la liste ; None ailleurs."""
    hit = [d for d in deps_of(codes) if d in FIRE_DEPS]
    if not hit:
        return None
    txt = ("Les bois et forêts du département " if len(hit) == 1 else "Les bois et forêts des départements ") \
        + ", ".join(hit) + (" sont réputés particulièrement exposés au risque d'incendie (article L.133-1 du code "
                            "forestier), hors massifs de moins de 0,5 ha et massifs à moindre risque listés par arrêté. "
                            "Les obligations légales de débroussaillement s'y appliquent aux abords des constructions, "
                            "installations et voies concernées (article L.134-6 du code forestier).")
    return {"text": txt, "source": FIRE_SOURCE, "orders": [OLD_ORDERS[d] for d in hit if d in OLD_ORDERS]}
