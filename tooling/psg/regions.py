#!/usr/bin/env python3
"""Ce que l'application sait d'une région, et ce qu'elle ne sait pas (lot G185).

Les règles de sylviculture contrôlées par l'application sont celles du SRGS de Bourgogne-Franche-Comté, validées par le
propriétaire. Elles ne valent que dans les huit départements de cette région : ailleurs, aucune règle, aucun itinéraire,
aucune coupe ni aucun travail n'en est tiré, et le brouillon comme les écrans le disent. Le classement au risque d'incendie
vient de l'arrêté interministériel du 6 février 2024 (article 3), valable partout."""
from __future__ import annotations

import re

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


def effective_rules(doc: dict | None, codes) -> dict | None:
    """Les règles à employer pour cette forêt : le fichier donné en Bourgogne-Franche-Comté ; ailleurs, aucune."""
    if doc is None or covered(codes) or doc.get("corpus_lot") != BFC_LOT:
        return doc
    return {"schema": doc.get("schema"), "source_document": " et ".join(schemas(codes)), "corpus_lot": None,
            "covered": False, "missing": missing_text(codes), "applicable": applicable_text(codes), "rules": [],
            "matrix": {}, "renvois": {}}


def effective_itineraries(itins: dict | None, codes) -> dict | None:
    """Hors région couverte, un numéro de fiche (« 1.1 ») renvoie aux fiches de Bourgogne : il est écarté. Un traitement
    écrit en clair reste."""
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
