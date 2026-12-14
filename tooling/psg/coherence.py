#!/usr/bin/env python3
"""Contrôles de cohérence du PSG (lot G23) : chaque contrôle compare deux choses déjà écrites et montre l'écart ; aucun
seuil, aucune règle sylvicole ni aucune correspondance botanique n'est ajoutée, et rien n'est corrigé.

1. Essences nommées dans les travaux d'une unité (nature et observations) comparées au tableau du guide de stations pour
   la station attribuée à l'unité : « à éviter » (alerte), absente du tableau, ou nom de genre que le guide distingue
   (à relire). Les catégories du guide (« résineux », « feuillus précieux »…) ne sont rattachées à aucune essence.
2. Objectif de l'unité (feuille « Stations ») comparé au programme : objectif « valeur patrimoniale » avec une coupe ou une
   plantation prévue ; objectif « production ligneuse » avec l'itinéraire 7.0 (moindre intervention).
3. Densités (« N tiges/ha ») écrites dans la description d'un type de peuplement comparées à celles de l'inventaire pour la
   strate choisie : par essence quand une seule essence est nommée juste avant et figure sous ce nom dans l'inventaire,
   sinon toutes essences ; non comparées quand plusieurs essences sont nommées ou que le chiffre porte sur des classes de
   diamètre ; les deux chiffres sont montrés dès qu'ils diffèrent à l'unité près.

Les noms d'essences reconnus dans le texte viennent du tableau du guide, des libellés de l'inventaire et de la liste de
référence des ligneux (lecture IA de la Flore forestière française, non vérifiée). Bibliothèque standard uniquement.
"""
from __future__ import annotations

import re
import unicodedata

PLANTING = ("plantation", "planter", "enrichissement", "regarni", "semis artificiel", "boisement")
DENSITY_RE = re.compile(r"(\d[\d\s  ]*)\s*tiges?\s*/\s*ha", re.I)
SUPERSCRIPTS = "⁰¹²³⁴⁵⁶⁷⁸⁹"


def fold(txt: str) -> str:
    """Sans casse ni accents ; tirets et apostrophes comme des espaces."""
    t = unicodedata.normalize("NFD", (txt or "").replace("œ", "oe"))
    t = "".join(c for c in t if not unicodedata.combining(c)).lower()
    t = re.sub(r"[-'’‘`/]", " ", t)
    return re.sub(r"\s+", " ", t).strip()


def _sing(word: str) -> str:
    return word[:-1] if len(word) > 3 and word[-1] in "sx" else word


def norm(txt: str) -> str:
    """Forme de comparaison d'un nom d'essence : pliée, mots au singulier."""
    return " ".join(_sing(w) for w in re.findall(r"[a-z0-9]+", fold(txt)))


def clean_guide_name(entry: str) -> str:
    """« érable sycomore² » → « érable sycomore » ; « hêtre (gras) » → « hêtre » ; « chêne pédondulé [sic] » → tel quel sans [sic] ;
    « érable sycomore hors sol engorgé » → « érable sycomore » (la précision reste dans le texte du guide)."""
    t = entry.translate({ord(c): None for c in SUPERSCRIPTS})
    t = re.sub(r"\([^)]*\)|\[[^\]]*\]", "", t)
    t = re.split(r"\s+(?:hors|en exposition|et notamment|sur sol)\b", t)[0]
    return re.sub(r"\s+", " ", t).strip()


CATEGORY_HEADS = {norm(w) for w in ("résineux", "feuillus", "autres", "essences")}   # catégories, pas des essences


def _is_category(name: str) -> bool:
    return norm(name).split(" ")[0] in CATEGORY_HEADS


def vocabulary(guide: dict | None, inventory_labels: list[str], woody_names: list[str]) -> dict[str, str]:
    """{forme normalisée : nom affiché} des essences reconnaissables dans un texte, et leur nom de genre (premier mot)."""
    voc: dict[str, str] = {}
    names = [clean_guide_name(e) for u in (guide or {}).get("units", []) for lst in _lists(u).values() for e in lst]
    for n in names + list(inventory_labels) + list(woody_names):
        if not n or _is_category(n):
            continue
        k = norm(n)
        if len(k) < 4:
            continue
        voc.setdefault(k, n)
        head = k.split(" ")[0]
        if len(head) >= 4 and head not in CATEGORY_HEADS:
            voc.setdefault(head, n.split(" ")[0])
    return voc


def find_species(text: str, voc: dict[str, str]) -> list[str]:
    """Formes normalisées trouvées dans le texte, la plus longue d'abord, sans chevauchement."""
    words = norm(text).split(" ")
    found, i = [], 0
    longest = max((len(k.split(" ")) for k in voc), default=1)
    while i < len(words):
        for n in range(min(longest, len(words) - i), 0, -1):
            k = " ".join(words[i:i + n])
            if k in voc:
                if k not in found:
                    found.append(k)
                i += n
                break
        else:
            i += 1
    return found


def _lists(u: dict) -> dict[str, list[str]]:
    prod, pat = u.get("production") or {}, u.get("patrimoniale") or {}
    return {"conseillées": prod.get("conseillees", []), "possibles": prod.get("possibles", []),
            "à éviter": prod.get("a_eviter", []), "patrimoniale : conseillées": pat.get("conseillees", [])}


def classify(sp: str, gunit: dict, objective: str) -> tuple[str, list[str]]:
    """Statut d'une essence (forme normalisée) dans le tableau de l'unité stationnelle : (statut, entrées du guide)."""
    lists = _lists(gunit)
    keys = ["patrimoniale : conseillées"] if objective == "valeur patrimoniale" else ["conseillées", "possibles", "à éviter"]
    exact, genus, wider = [], [], []
    for lab in keys:
        for e in lists[lab]:
            c = clean_guide_name(e)
            if _is_category(c):
                continue
            k = norm(c)
            if k == sp:
                exact.append((lab, e))
            elif k.split(" ")[0] == sp:
                genus.append((lab, e))          # « chêne » dans le texte, « chêne sessile » dans le guide
            elif sp.split(" ")[0] == k:
                wider.append((lab, e))          # « tilleul à petites feuilles » dans le texte, « tilleuls » dans le guide
    for hits, kind in ((exact, "exact"), (wider, "exact"), (genus, "genre")):
        if hits:
            labs = sorted({lab for lab, _ in hits})
            return (labs[0] if kind == "exact" and len(labs) == 1 else "genre" if kind == "genre" else "plusieurs",
                    [f"{e} ({lab})" for lab, e in hits])
    return "absente", []


def _unit_rows(rows: list[dict], code: str, parcel: str) -> list[dict]:
    return [r for r in rows if r.get("unit", "").strip() in (code, parcel) and any(v for k, v in r.items() if k != "row")]


def check_species(units: list[dict], stations: dict, guide: dict | None, works: list[dict], voc: dict[str, str]) -> list[dict]:
    if not guide:
        return []
    gunits = {str(x["unit"]): x for x in guide.get("units", [])}
    out = []
    for u in units:
        st = stations.get(u["code"]) or {}
        gu = gunits.get(st.get("station", ""))
        if not gu:
            continue
        obj = st.get("objective") or "production ligneuse"
        cats = sorted({e for lst in _lists(gu).values() for e in lst if _is_category(clean_guide_name(e))})
        for r in _unit_rows(works, u["code"], u.get("fp") or ""):
            for sp in find_species(f"{r.get('work', '')} ; {r.get('obs', '')}", voc):
                status, entries = classify(sp, gu, obj)
                name = voc[sp]
                where = f"{r.get('row', 'Travaux')} ({r.get('year', '')}, {r.get('work', '')})"
                head = f"{u['code']} : « {name} » dans {where}, station {gu['unit']} ({obj})"
                if status == "à éviter":
                    out.append({"kind": "essence", "level": "alerte", "where": u["code"],
                                "text": f"{head} : essence « à éviter » dans le tableau du guide ({', '.join(entries)})."})
                elif status == "absente" and obj == "valeur patrimoniale" and not gu.get("patrimoniale"):
                    out.append({"kind": "essence", "level": "a_relire", "where": u["code"],
                                "text": f"{head} : ce guide ne donne pas de liste pour l'objectif « valeur patrimoniale » ; "
                                        "rien n'est comparé."})
                elif status == "absente":
                    out.append({"kind": "essence", "level": "a_relire", "where": u["code"],
                                "text": f"{head} : absente du tableau du guide pour cette station"
                                        + (f" (le tableau cite aussi les catégories : {', '.join(cats)}, que l'application ne "
                                           "rattache à aucune essence)" if cats else "") + "."})
                elif status in ("genre", "plusieurs"):
                    out.append({"kind": "essence", "level": "a_relire", "where": u["code"],
                                "text": f"{head} : le guide distingue {', '.join(entries)} ; préciser l'essence."})
    return out


def check_objectives(units: list[dict], stations: dict, itins: dict, cuts: list[dict], works: list[dict]) -> list[dict]:
    out = []
    for u in units:
        st = stations.get(u["code"]) or {}
        obj = st.get("objective", "")
        fp = u.get("fp") or ""
        if obj == "valeur patrimoniale":
            c = _unit_rows(cuts, u["code"], fp)
            p = [r for r in _unit_rows(works, u["code"], fp) if any(k in fold(r.get("work", "")) for k in map(fold, PLANTING))]
            for r in c + p:
                what = r.get("cut") or r.get("work") or ""
                out.append({"kind": "objectif", "level": "a_relire", "where": u["code"],
                            "text": f"{u['code']} : objectif « valeur patrimoniale » (feuille Stations) et « {what} » en "
                                    f"{r.get('year', '?')} ({r.get('row', '')}) : à confirmer, ou changer l'objectif."})
        it = (itins.get(u["code"]) or {}).get("itineraire", "")
        if obj == "production ligneuse" and it == "7.0":
            out.append({"kind": "objectif", "level": "a_relire", "where": u["code"],
                        "text": f"{u['code']} : objectif « production ligneuse » (feuille Stations) et itinéraire 7.0, moindre "
                                "intervention (feuille Itinéraires) : à confirmer, ou changer l'un des deux."})
    return out


def check_programme(cuts: list[dict], works: list[dict]) -> list[dict]:
    """Lot G84 : deux écritures du programme qui se contredisent ou se doublent ; l'application ne corrige rien.
    - « coupe rase » avec un taux de prélèvement écrit inférieur à 100 % ;
    - la même année, sur la même unité, plusieurs travaux dont le libellé commence par le même mot (« Dégagement… »)."""
    out = []
    for r in cuts:
        nat, rate = fold(r.get("cut", "")), str(r.get("rate", "")).replace(",", ".")
        m = re.search(r"(\d+(?:\.\d+)?)", rate)
        if "coupe rase" in nat and m and float(m.group(1)) < 100 and "%" in rate + "%":
            out.append({"kind": "programme", "level": "a_relire", "where": r.get("unit", ""), "year": str(r.get("year", "")),
                        "table": "cuts",            # lot G96 : « Voir » ouvre la ligne dans l'écran Programme
                        "text": f"{r.get('unit', '?')} {r.get('year', '?')} : « {r.get('cut')} » avec un prélèvement de "
                                f"{r.get('rate')} : une coupe rase enlève tout le peuplement ; changer la nature (coupe de "
                                "régénération, coupe partielle…) ou le taux."})
    groups: dict = {}
    for r in works:
        w = (r.get("work") or "").strip()
        if not w or not r.get("year"):
            continue
        first = fold(w).split()[0].rstrip("s")
        groups.setdefault((r.get("unit", ""), str(r["year"]), first), []).append(w)
    for (unit, year, _), ws in sorted(groups.items()):
        names = list(dict.fromkeys(ws))
        if len(names) > 1:
            out.append({"kind": "programme", "level": "a_relire", "where": unit, "year": year, "table": "works",
                        "text": f"{unit} {year} : {len(names)} travaux voisins la même année (" + ", ".join(f"« {x} »" for x in names)
                                + ") : garder un seul libellé s'il s'agit du même travail."})
    return out


def _num(m: dict | None) -> float | None:
    return m["value"] if m and m.get("status") == "COMPUTED" and m.get("value") is not None else None


def check_densities(stands: dict, inventory: dict | None, fields: dict[str, str], labels: dict[str, str],
                    voc: dict[str, str]) -> list[dict]:
    """Chiffre comparé seulement quand la proposition qui le précède nomme au plus une essence et ne parle pas de classes de
    diamètre (« à partir de 20 cm ») : plusieurs essences ou des classes partielles ne se comparent pas à un total."""
    strata = (inventory or {}).get("strata") or {}
    out = []
    for code, r in stands.items():
        st = strata.get(r.get("stratum", ""))
        if not st:
            continue
        by_norm = {norm(lab): lab for lab in st.get("species", {})}
        for f in fields:
            txt = r.get(f) or ""
            for m in DENSITY_RE.finditer(txt):
                written = int(re.sub(r"\D", "", m.group(1)))
                before = re.split(r"[;.]", txt[:m.start()])[-1]
                if re.search(r"\d\s*cm\b", before + txt[m.end():m.end() + 30]):
                    continue                                         # effectif limité à des classes de diamètre
                named = [k for k in find_species(before, voc) if k not in {x.split(" ")[0] for x in find_species(before, voc) if x != k}]
                if len(named) > 1:
                    continue                                         # plusieurs essences : pas de chiffre à comparer
                lab = None
                if named:
                    k = named[0]
                    lab = by_norm.get(k) or next((v for n, v in by_norm.items() if " " not in n and n == k.split(" ")[0]), None)
                note = ""
                if lab:
                    inv, what = _num((st["species"][lab] or {}).get("n_ha")), lab
                else:
                    inv, what = _num(st.get("n_ha")), "toutes essences"
                    if named:
                        note = f" (« {voc[named[0]]} » ne figure pas sous ce nom dans l'inventaire : comparé au total)"
                if inv is None or round(inv) == written:
                    continue
                out.append({"kind": "densite", "level": "a_relire", "where": code,
                            "text": f"{code} {labels.get(code, '')} : « {m.group(0).strip()} » écrit dans la case « {fields[f]} » ; "
                                    f"inventaire, strate « {r['stratum']} », {what} : {round(inv)} tiges/ha{note}. Garder l'un "
                                    "des deux ou dire d'où vient le chiffre écrit."})
    return out


def run(units: list[dict], stations: dict, guide: dict | None, itins: dict, cuts: list[dict], works: list[dict],
        stands: dict, inventory: dict | None, woody_names: list[str], stand_fields: dict[str, str],
        stand_labels: dict[str, str]) -> dict:
    labels = sorted({lab for st in ((inventory or {}).get("strata") or {}).values() for lab in st.get("species", {})})
    voc = vocabulary(guide, labels, woody_names)
    items = (check_species(units, stations, guide, works, voc) + check_objectives(units, stations, itins, cuts, works)
             + check_densities(stands, inventory, stand_fields, stand_labels, voc) + check_programme(cuts, works))
    return {"items": items, "alerts": sum(1 for x in items if x["level"] == "alerte"),
            "to_review": sum(1 for x in items if x["level"] == "a_relire"),
            "note": "Chaque ligne compare deux choses déjà écrites ; l'application ne corrige rien et ne juge pas l'écart. "
                    "Essences reconnues : tableau du guide, inventaire et liste des ligneux (lecture IA, non vérifiée) ; seules "
                    "les essences écrites dans les travaux (nature ou observations) sont contrôlées."}
