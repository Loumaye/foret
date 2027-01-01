"""État du module flore pour l'écran « Flore : où en est-on » : fonctions pures, aucune lecture ni écriture de fichier.

Le module flore n'est PAS terminé. Ce fichier ne fait que COMPTER ce que l'application détient déjà : les lignes de flore
notées par le rédacteur, la présence de chaque nom écrit dans les lectures déjà chargées (recherche exacte de
flore_ref.find, appelée telle quelle), les coches de relecture du rédacteur (fichier « …relecture.json », jamais écrit
ici) et, par unité, le chemin déjà suivi dans la clé du guide (flore_ref.station_key_walk, appelée telle quelle).

Aucune règle n'est écrite ici : une ligne est rattachée à une unité par la règle du contrôle de la fiche
(build_psg_docx._resolve_unit, celle de validate_flora), une date est lue par build_psg_docx._iso_date, deux écritures
sont rapprochées par flore_ref.fold. Rien n'est déduit, corrigé ni proposé : aucun nom d'espèce, aucun synonyme, aucune
écologie n'est écrit ici. Un nom « non trouvé tel qu'écrit » reste tel qu'écrit. Aucune coche n'est posée.

    python -m unittest test_flore_etat
"""
from __future__ import annotations

import build_psg_docx as g
import flore_ref as fref

NOTICE = "Module flore pas terminé : noms tels que notés, sans interprétation."
# Les trois cases que le contrôle de la fiche (build_psg_docx.validate_flora) demande : unité, date, espèce. La strate
# n'est demandée par aucune règle : son absence est comptée à part, comme une information, jamais comme un manque.
REQUIRED = (("unit", "unité"), ("date", "date"), ("species", "nom d'espèce"))
# La règle affichée est celle de flore_ref.fold, mot pour mot ce qu'elle fait (test_flore_etat le vérifie cas par cas).
FOLD_RULE = ("Regroupement mécanique : deux écritures sont regroupées quand elles ne diffèrent que par les majuscules, par les "
             "accents et les autres signes portés par une lettre (tréma, cédille), par les espaces en trop, ou parce que « œ » "
             "est écrit « oe » ou « æ » écrit « ae » (le « Æ » majuscule n'est pas rapproché de « ae »). Un trait d'union ou une apostrophe est lu comme une espace. "
             "L'application ne dit pas quelle écriture est la bonne et ne corrige rien.")
# Raisons déjà écrites par l'écran « Stations » (renderStn), reprises mot pour mot.
WHY_NO_PLANT = "Aucune plante notée pour cette unité : la clé ne peut pas être suivie."
WHY_NO_KEY = "La clé du guide n'a pas pu être suivie avec les plantes notées pour cette unité."
WHY_SHARED_ONLY = "Aucune ligne n'est écrite pour cette seule unité : la clé n'est pas suivie ici."
# Ce que disent les documents du projet (dossier docs/ du dépôt), mots exacts, avec l'endroit décrit en clair. Aucune de
# ces phrases n'est de l'application. `who` : « appli » (ce que l'application n'a pas encore), « personne » (ce qui attend
# une personne). `file` sert au test qui relit le document ; il n'est jamais affiché.
DOC_ROUTE = "la feuille de route du projet, du 8 décembre 2026"
DOC_RECAP = "le récapitulatif du projet, du 7 décembre 2026"
DOC_ETAT = "l'état du module flore, du 1er janvier 2027"
ETAT_FILE = "step-5/5D_B0G_ETAT_FLORE_2027-01-01.md"
DOCS = [
    {"who": "appli", "file": ETAT_FILE, "quote": "les deux lectures de l'écologie des arbres, arbustes, fougères et mousses sont de l'assistant : aucune n'est vérifiée par une personne",
     "where": DOC_ETAT + ", partie « Ce qui manque »"},
    {"who": "appli", "file": ETAT_FILE,
     "quote": "119 pages de droite du livre ne sont pas photographiées, dont sans doute le bouleau pubescent, le troène et le blechne en épi",
     "where": DOC_ETAT + ", partie « Ce qui manque »"},
    {"who": "appli", "file": ETAT_FILE,
     "quote": "aucune règle ne déduit une station, un niveau d'acidité ou d'humidité des plantes notées",
     "where": DOC_ETAT + ", partie « Ce qui manque »"},
    {"who": "personne", "file": "FEUILLE_DE_ROUTE_2026-12-08.md", "quote": "validation botanique humaine",
     "where": DOC_ROUTE + ", tableau des phases restantes, ligne « Flore », colonne « Dépend de »"},
    {"who": "personne", "file": "01_RECAP_COMPLET_APPLI_PSG.md", "quote": "aucune validation botanique",
     "where": DOC_RECAP + ", partie « Limites et blocages connus », point « Flore »"},
]
DOCS_NOTE = ("Ces documents sont cités tels quels. L'état du module flore est daté du 1er janvier 2027 ; la feuille de route "
             "et le récapitulatif datent de décembre 2026 et peuvent être en retard sur l'application.")


def _s(v) -> str:
    return "" if v is None else str(v).strip()


def pl(n: int, one: str, many: str) -> str:
    return f"{n} {many if n > 1 else one}"


def _indexed(rows) -> list[tuple[int, dict, str]]:
    """(rang dans la liste reçue, ligne nettoyée, unité telle qu'écrite avant nettoyage) pour chaque ligne non vide."""
    out = []
    for i, r in enumerate(rows or []):
        if isinstance(r, dict):
            c = {str(k): _s(v) for k, v in r.items()}
            if any(c.values()):
                out.append((i, c, "" if r.get("unit") is None else str(r.get("unit"))))
    return out


def clean_rows(rows) -> list[dict]:
    """Lignes non vides, champs en texte sans espaces autour ; ce qui n'est pas une ligne est écarté (jamais complété)."""
    return [c for _, c, _ in _indexed(rows)]


def read_dates(values) -> tuple[list[str], list[dict]]:
    """Dates telles qu'écrites → (jours lus par build_psg_docx._iso_date, sans doublon ; écritures que cette lecture
    n'accepte pas, telles qu'écrites, avec leur nombre de lignes). Aucune autre règle de lecture n'est écrite ici."""
    days, other = set(), {}
    for d in values:
        if not d:
            continue
        iso = g._iso_date(d)
        if iso:
            days.add(iso)
        else:
            other[d] = other.get(d, 0) + 1
    return sorted(days), [{"text": k, "lines": other[k]} for k in sorted(other)]


def noted(rows) -> dict:
    """Ce que le rédacteur a noté : comptes simples des lignes, des noms tels qu'écrits, des unités et des dates."""
    rows = clean_rows(rows)
    names: dict[str, dict] = {}
    for r in rows:
        n = r.get("species", "")
        if n:
            e = names.setdefault(n, {"name": n, "lines": 0, "units": set(), "with_latin": 0})
            e["lines"] += 1
            e["with_latin"] += bool(r.get("ref"))
            if r.get("unit"):
                e["units"].add(r["unit"])
    by_key: dict[str, list[str]] = {}
    for n in names:
        by_key.setdefault(fref.fold(n), []).append(n)
    unreadable = sorted(by_key.pop("", []))     # rien à comparer après flore_ref.fold : jamais regroupés entre eux
    order = lambda n: (fref.fold(n), n)   # noqa: E731
    missing = {k: sum(1 for r in rows if not r.get(k)) for k, _ in REQUIRED}
    days, other = read_dates(r.get("date", "") for r in rows)
    return {"lines": len(rows),
            "names": [dict(e, units=sorted(e["units"])) for e in sorted(names.values(), key=lambda e: order(e["name"]))],
            "units": sorted({r["unit"] for r in rows if r.get("unit")}),
            "dates": days, "dates_other": other, "dates_other_lines": sum(x["lines"] for x in other),
            "missing": missing,
            "incomplete": sum(1 for r in rows if any(not r.get(k) for k, _ in REQUIRED)),
            "no_layer": sum(1 for r in rows if not r.get("layer")),
            "unreadable_names": [{"name": n, "lines": names[n]["lines"]} for n in unreadable],
            "spellings": [{"forms": [{"name": n, "lines": names[n]["lines"]} for n in sorted(v)]}
                          for _, v in sorted(by_key.items()) if len(v) > 1]}


def ref_from_screen(screen_ref) -> list[dict]:
    """Liste de référence telle que l'écran la détient déjà (flore_ref.screen_data, clé « ref ») remise sous la forme
    attendue par flore_ref.find ; rien n'est relu sur le disque."""
    out = []
    for e in screen_ref or []:
        if isinstance(e, (list, tuple)) and len(e) >= 2:
            out.append({"latin": str(e[0] or ""), "fr": [str(x) for x in (e[1] or [])]})
    return out


def lookup(names: list[str], ref: list[dict], groups: list[dict] | None) -> list[dict]:
    """Pour chaque nom tel qu'écrit : présent ou non dans la liste de référence (flore_ref.find, recherche exacte qui ne
    rend une fiche que si elle est seule à convenir) et dans la liste à cocher du guide de stations (même nom, à la
    règle de flore_ref.fold près, comme le fait la page). « indisponible » quand la liste n'est pas chargée : un nom
    n'est jamais dit « non trouvé » faute de liste. « illisible » quand flore_ref.fold ne laisse rien à comparer : la
    recherche n'est pas faite. Le nom trouvé n'est pas renvoyé : rien n'est proposé."""
    guide = [x for x in (groups or []) if x.get("n") is not None]
    keys = {fref.fold(sp.get("name", "")) for x in guide for sp in x.get("species") or []} - {""}
    out = []
    for n in names:
        if not fref.fold(n):
            out.append({"name": n, "ref": "illisible", "guide": "illisible"})
            continue
        out.append({"name": n,
                    "ref": "indisponible" if not ref else "trouve" if fref.find(n, ref) is not None else "non_trouve",
                    "guide": "indisponible" if not guide else "trouve" if fref.fold(n) in keys else "non_trouve"})
    return out


def not_found(look: list[dict]) -> list[dict]:
    """Noms qu'aucune liste chargée ne retrouve, une liste au moins ayant été consultée : exactement les lignes du
    tableau qui portent « non trouvé tel qu'écrit » sans porter « trouvé »."""
    return [x for x in look if "trouve" not in (x["ref"], x["guide"]) and "non_trouve" in (x["ref"], x["guide"])]


def review_state(rlx: dict | None) -> dict:
    """Relecture du rédacteur telle que ses coches l'enregistrent (résultat de saisie.relecture_get) : éléments cochés
    « conforme au livre », notés « à corriger », pas encore relus ; par page imprimée. Rien n'est coché ici."""
    if not rlx or not rlx.get("available"):
        return {"available": False, "reason": (rlx or {}).get("reason") or "relecture indisponible", "total": 0, "ok": 0,
                "fix": 0, "todo": 0, "pages": []}
    rv = rlx.get("reviews") or {}
    st = lambda x: (rv.get(x["id"]) or {}).get("status") or ""   # noqa: E731
    pages: dict[int, dict] = {}
    for x in rlx.get("items") or []:
        p = pages.setdefault(x.get("page") or 0, {"page": x.get("page") or 0, "printed": x.get("printed"), "total": 0, "ok": 0,
                                                  "fix": 0, "todo": 0})
        p["total"] += 1
        p[{"ok": "ok", "corriger": "fix"}.get(st(x), "todo")] += 1
    ps = [pages[k] for k in sorted(pages)]
    return {"available": True, "reason": "", "total": sum(p["total"] for p in ps), "ok": sum(p["ok"] for p in ps),
            "fix": sum(p["fix"] for p in ps), "todo": sum(p["todo"] for p in ps), "pages": ps,
            "pages_done": sum(1 for p in ps if not p["todo"]), "book_changed": rlx.get("sha_ok") is False,
            "book_present": bool(rlx.get("pdf_ok"))}


def walk_state(w: dict | None, key_loaded: bool, walk_error: str = "") -> dict:
    """Clé des types de stations : où en sont les réponses du rédacteur pour une unité (flore_ref.station_key_walk).
    `walk_error` : raison, en clair, pour laquelle un fichier présent n'a pas pu être lu ; elle est dite telle quelle,
    jamais remplacée par « aucune clé chargée » ni par « pas encore répondu »."""
    if walk_error:
        return {"state": "illisible", "answers": 0, "text": "Clé des types de stations : " + walk_error + ". Rien n'est affiché à la place."}
    if not key_loaded:
        return {"state": "absente", "answers": 0, "text": "Clé des types de stations : aucune n'est chargée pour cette forêt."}
    if not w or not w.get("steps"):
        return {"state": "sans_reponse", "answers": 0, "text": "Clé des types de stations : vous n'avez pas encore répondu."}
    n = len(w["steps"])
    rep = pl(n, "réponse donnée", "réponses données")
    if w.get("type"):
        return {"state": "type", "answers": n, "text": f"Clé des types de stations : {rep}, vos réponses mènent au type {w['type']}"
                + (f" ({w['page']})" if w.get("page") else "") + ". Lecture IA du guide, non vérifiée."}
    if w.get("none"):
        return {"state": "sans_sortie", "answers": n, "text": f"Clé des types de stations : {rep}, la clé s'arrête sans donner de type."}
    if w.get("open"):
        return {"state": "en_attente", "answers": n, "text": f"Clé des types de stations : {rep}, une question attend votre réponse."}
    return {"state": "arret", "answers": n, "text": f"Clé des types de stations : {rep}, la suite de la clé n'est pas lisible."}


def units_state(codes: list[str], rows, trophic_loaded: bool, walks: dict | None, key_loaded: bool, walk_error: str = "") -> dict:
    """Par unité de gestion : lignes notées et possibilité de suivre la clé du guide sur ces lignes.

    Une ligne est rattachée à une unité par la règle du contrôle de la fiche, appelée telle quelle
    (build_psg_docx._resolve_unit : espaces autour ignorés, majuscules ou minuscules, « A ou B » accepté). Une ligne
    écrite pour plusieurs unités est comptée à part (`shared`) : l'application ne choisit pas. Une ligne dont l'unité
    écrite n'est pas reconnue par cette règle est comptée dans `other`. `rows` de chaque unité : rangs, dans la liste
    reçue, des lignes écrites pour cette seule unité ; la page suit la clé sur ces lignes-là et sur aucune autre.
    `exact` : celles de ces lignes où l'unité est écrite exactement comme son code (ce que retient l'écran « Stations »)."""
    idx = _indexed(rows)
    known = g._unit_lookup([{"code": c} for c in codes])
    mine: dict[str, list] = {c: [] for c in codes}
    shared: dict[str, int] = {c: 0 for c in codes}
    other, multi = [], []
    for i, r, raw in idx:
        if not r.get("unit"):
            continue
        res = g._resolve_unit(r["unit"], known)
        if res is None:
            other.append(r)
        elif len(res[1]) == 1:
            mine[res[1][0]].append((i, r, raw))
        else:
            multi.append(r)
            for c in res[1]:
                shared[c] += 1
    out = []
    for c in codes:
        m = mine[c]
        can = bool(m) and trophic_loaded
        days, odd = read_dates(r.get("date", "") for _, r, _ in m)
        out.append({"unit": c, "lines": len(m), "rows": [i for i, _, _ in m], "exact": sum(1 for _, _, raw in m if raw == c),
                    "shared": shared[c], "dates": days, "dates_other": odd,
                    "key": can, "why": "" if can else WHY_NO_KEY if m else WHY_SHARED_ONLY if shared[c] else WHY_NO_PLANT,
                    "why_detail": "" if can or not m else "Aucune clé des niveaux trophiques n'est chargée pour cette forêt.",
                    "walk": walk_state((walks or {}).get(c), key_loaded, walk_error)})
    return {"units": out, "other_lines": len(other), "other_units": sorted({r["unit"] for r in other}),
            "shared_lines": len(multi), "shared_units": sorted({r["unit"] for r in multi}), "walk_error": walk_error}


def todo(n: dict, look: list[dict], rv: dict, us: dict) -> list[dict]:
    """« Ce qui reste à faire, et par qui » : liste tirée des comptes ci-dessus et des documents cités. `who` : relire
    (attend la relecture du rédacteur), completer (il peut le faire lui-même), appli (pas encore dans l'application,
    d'après les documents), personne (attend une personne, d'après les documents). `go` : lieu de l'application où cela
    se fait, "" quand ce lieu n'existe pas ; « flora:unit », « flora:date », « flora:species » ouvrent le tableau sur les
    seules lignes où cette case est vide."""
    out = []
    add = lambda who, text, go="", count=None: out.append({"who": who, "text": text, "go": go, "n": count})   # noqa: E731
    if rv["available"]:
        if not rv["total"]:
            add("relire", "Aucun élément n'est relevé dans le guide chargé : il n'y a rien à cocher, et rien n'a été relu.")
        if rv["todo"]:
            add("relire", pl(rv["todo"], "lecture du guide pas encore relue par vous", "lectures du guide pas encore relues par vous")
                + f", sur {rv['total']}. Tant qu'un élément n'est pas coché, il reste une lecture IA, non vérifiée.", "rlx", rv["todo"])
        if rv["fix"]:
            add("relire", pl(rv["fix"], "lecture du guide que vous avez notée « à corriger »", "lectures du guide que vous avez notées « à corriger »")
                + ". L'application garde votre note ; elle ne corrige pas le relevé elle-même.", "rlx", rv["fix"])
        if rv.get("book_changed"):
            add("relire", "Le fichier du livre n'est plus celui qui a été lu : les coches déjà posées sont à revoir.", "rlx")
    else:
        add("relire", "Relecture des lectures du guide : impossible ici pour l'instant (" + rv["reason"] + ").")
    found = [x for x in look if "trouve" in (x["ref"], x["guide"])]
    if found:
        add("relire", pl(len(found), "nom noté retrouvé dans des lectures IA, non vérifiées", "noms notés retrouvés dans des lectures IA, non vérifiées")
            + ". Ce rapprochement est exact à l'écriture près ; il ne vaut pas détermination de la plante.", "")
    m = n["missing"]
    for k, lab in REQUIRED:
        if m[k]:
            add("completer", pl(m[k], "ligne", "lignes") + f" sans {lab}.", "flora:" + k, m[k])
    if n["dates_other"]:
        k = len(n["dates_other"])
        add("completer", pl(k, "date écrite autrement, non comptée", "dates écrites autrement, non comptées") + " dans les jours de relevé ("
            + ", ".join("« " + x["text"] + " »" for x in n["dates_other"]) + "), sur " + pl(n["dates_other_lines"], "ligne", "lignes")
            + ". Le contrôle de la fiche attend une date écrite AAAA-MM-JJ.", "flora", k)
    if n["unreadable_names"]:
        k = len(n["unreadable_names"])
        add("completer", pl(k, "nom illisible", "noms illisibles") + " (" + ", ".join("« " + x["name"] + " »" for x in n["unreadable_names"])
            + ") : sans lettre ni chiffre à comparer, " + ("ils ne sont ni regroupés ni recherchés." if k > 1 else "il n'est ni regroupé ni recherché."),
            "flora", k)
    if n["spellings"]:
        add("completer", pl(len(n["spellings"]), "nom écrit de plusieurs façons", "noms écrits de plusieurs façons")
            + " (la règle du regroupement est rappelée dans « Ce que vous avez noté »). À vous de voir si c'est la même plante : l'application ne corrige rien.",
            "flora", len(n["spellings"]))
    miss = not_found(look)
    if miss:
        have = lambda k: any(x[k] in ("trouve", "non_trouve") for x in look)   # noqa: E731
        add("completer", pl(len(miss), "nom non trouvé tel qu'écrit", "noms non trouvés tels qu'écrits")
            + " dans les lectures chargées (liste de référence de la flore : " + ("consultée" if have("ref") else "non chargée")
            + " ; liste à cocher du guide de stations : " + ("consultée" if have("guide") else "non chargée")
            + "). Ce n'est pas une erreur : l'application ne propose rien, le nom reste tel que vous l'avez noté.",
            "flora", len(miss))
    if us["other_lines"]:
        add("completer", pl(us["other_lines"], "ligne dont l'unité écrite n'est pas", "lignes dont l'unité écrite n'est pas")
            + " une unité de la forêt (" + ", ".join(us["other_units"]) + ") : "
            + ("elles ne sont comptées" if us["other_lines"] > 1 else "elle n'est comptée") + " pour aucune unité.",
            "flora", us["other_lines"])
    none = [u["unit"] for u in us["units"] if not u["lines"] and not u["shared"]]
    if none:
        add("completer", pl(len(none), "unité sans aucune plante notée", "unités sans aucune plante notée") + " : " + ", ".join(none) + ".",
            "rel", len(none))
    wait = [u["unit"] for u in us["units"] if u["walk"]["state"] in ("sans_reponse", "en_attente")]
    if wait:
        add("completer", pl(len(wait), "unité où la clé des types de stations attend vos réponses", "unités où la clé des types de stations attend vos réponses")
            + " : " + ", ".join(wait) + ".", "stn", len(wait))
    for d in DOCS:
        add(d["who"], "« " + d["quote"] + " » (" + d["where"] + ").")
    return out


def state(rows, codes: list[str], screen: dict | None, rlx: dict | None, walks: dict | None, key_loaded: bool,
          walk_error: str = "") -> dict:
    """Tout l'écran en un appel. `screen` : données de flore déjà détenues par la session (flore_ref.screen_data)."""
    screen = screen or {}
    n = noted(rows)
    ref = ref_from_screen(screen.get("ref"))
    look = lookup([e["name"] for e in n["names"]], ref, screen.get("groups"))
    rv = review_state(rlx)
    us = units_state(codes, rows, bool((screen.get("trophic_key") or {}).get("steps")), walks, key_loaded, walk_error)
    return {"finished": False, "notice": NOTICE, "fold_rule": FOLD_RULE, "noted": n, "lookup": look,
            "not_found": len(not_found(look)),
            "ref_loaded": bool(ref), "guide_loaded": any(x.get("n") is not None for x in screen.get("groups") or []),
            "ref_note": screen.get("note") or "", "guide_source": screen.get("groups_source") or "",
            "review": rv, "units": us, "todo": todo(n, look, rv, us), "docs_note": DOCS_NOTE}
