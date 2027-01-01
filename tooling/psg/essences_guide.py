"""Essences retenues par le gestionnaire face aux listes du guide de stations (lot G182).

Quand une unité stationnelle est attribuée, la rubrique 5.5 imprime les listes du guide ; les essences que le gestionnaire
veut favoriser ou introduire (feuille « Souhaits ») n'y apparaissaient plus. Ce module les retrouve dans les listes du guide
pour l'unité stationnelle et l'objectif attribués, sans rien décider :
- recherche par le nom, sans accents ni pluriels (« Chênes Sessiles » = « chêne sessile ») ; si le nom complet n'est pas
  trouvé, on essaie ses premiers mots (au moins deux, ou le seul mot du nom) : la correspondance est alors dite partielle
  et l'entrée du guide est citée telle quelle, pour que le rédacteur juge ;
- une essence absente des listes est « non citée » : le PSG devra argumenter ce choix (rien n'est interdit par là) ;
- quand l'entrée du guide pose une condition de profondeur des taches ou traces d'oxydation, les profondeurs d'apparition
  de l'ocre-rouille notées aux sondages de l'unité sont rappelées à côté, sans conclusion.
"""
from __future__ import annotations

import re
import unicodedata

STOP = {"de", "d", "du", "des", "la", "le", "les", "l", "a", "et", "en"}
LISTS = (("conseillees", "conseillée"), ("possibles", "possible"), ("a_eviter", "à éviter"))
OXY = re.compile(r"(?:traces|taches) d'oxydation à (plus|moins) de (\d+) cm", re.I)


def tokens(t: str) -> list[str]:
    t = unicodedata.normalize("NFKD", (t or "").lower())
    t = "".join(c for c in t if not unicodedata.combining(c))
    out = []
    for w in re.findall(r"[a-z]+", t):
        if w in STOP:
            continue
        out.append(w[:-1] if len(w) > 3 and w[-1] in "sx" else w)
    return out


def split_names(t: str) -> list[str]:
    return [x.strip().rstrip(".") for x in re.split(r"[;,\n]", t or "") if x.strip().rstrip(".")]


def _find(seq: list[str], hay: list[str]) -> bool:
    """La suite de mots est dans l'entrée, et pas juste après « idem » (« douglas, idem chêne rouge » ne cite pas le chêne
    rouge pour lui-même)."""
    return any(hay[i:i + len(seq)] == seq and (i == 0 or hay[i - 1] != "idem") for i in range(len(hay) - len(seq) + 1))


def _longer(seq: list[str], entry: str) -> bool:
    """Le nom du guide qui contient ce mot en dit plus (« tilleul » → « tilleul à petites feuilles »)."""
    return any(_find(seq, pt) and len(pt) > len(seq)
               for pt in (tokens(x) for x in re.split(r",", entry.split("(")[0])))


def locate(name: str, lists: dict) -> list[dict]:
    """Entrées du guide qui citent l'essence : [{liste, entree, partielle}] ; [] si aucune."""
    tk = tokens(name)
    if not tk:
        return []
    for n in range(len(tk), (2 if len(tk) >= 2 else 1) - 1, -1):
        hits = [{"liste": lab, "entree": e, "partielle": n < len(tk) or (len(tk) == 1 and _longer(tk, e))}
                for key, lab in LISTS for e in lists.get(key) or [] if _find(tk[:n], tokens(e))]
        if hits:
            return hits
    return []


def _low(t: str) -> str:
    """Minuscules, sauf le mot qui suit « d' » (lieu : « chêne rouge d'Amérique »)."""
    return re.sub(r"(?<![dD]['’])\b\w+", lambda m: m.group(0).lower(), t)


def check(code: str, wish: dict, station: dict, objective: str, soundings: list[dict]) -> tuple[list[str], list[str]]:
    """(phrase pour le PSG, notes pour le rédacteur) pour une unité de gestion."""
    fav, intro = split_names(wish.get("favour")), split_names(wish.get("introduce"))
    if not (fav or intro):
        return [], []
    parts = [x for x in (f"à favoriser : {', '.join(_low(x) for x in fav)}" if fav else "",
                         f"à introduire : {', '.join(_low(x) for x in intro)}" if intro else "") if x]
    psg = [f"{code} : " + " ; ".join(parts) + "."]
    if objective == "valeur patrimoniale" or not station.get("production"):
        return psg, []
    lists = station["production"]
    rust = sorted({int(r["rust_cm"]) for r in soundings if str(r.get("rust_cm", "")).isdigit()})
    notes = []
    for name in fav + intro:
        hits = locate(name, lists)
        if not hits:
            notes.append(f"{code} : « {name} » n'est pas citée par le guide pour l'unité stationnelle {station['unit']} "
                         "(production ligneuse) : choix à argumenter dans le PSG.")
            continue
        for h in hits:
            s = (f"{code} : « {name} » : {h['liste']} d'après le guide ({station['unit']}), qui écrit « {h['entree']} »"
                 + (" (nom retrouvé en partie : à relire)" if h["partielle"] else ""))
            if h["liste"] == "à éviter":
                s += " : choix à argumenter dans le PSG"
            if OXY.search(h["entree"]):
                s += (f" ; sondages de l'unité : ocre-rouille dès {' et '.join(map(str, rust))} cm" if rust else
                      " ; aucune profondeur d'ocre-rouille notée aux sondages de l'unité")
            notes.append(s + ".")
    return psg, notes
