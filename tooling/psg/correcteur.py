"""Correcteur d'orthographe et de grammaire hors ligne (lot G50, demande de François du 12/12/2026) : Grammalecte.

Grammalecte (logiciel libre, GPL v3, https://www.grammalecte.net) est installé hors du dépôt, sur le PC :
`Desktop/Foret2/outils/grammalecte/v2.3.0` par défaut, ou le dossier donné par la variable PSG_GRAMMALECTE. Il n'est
jamais copié dans le dépôt ; absent, l'appli le dit et le reste fonctionne. Tout se passe sur le PC, sans réseau.

Lot G84 (demande de François du 14/12/2026 : « que l'application le fasse d'elle-même ») : `auto_fix` corrige seule les
réponses imprimées dans le PSG en mode « automatique » (pas en mode « manuel » ni « corrigé ») ; chaque correction est
listée dans le fichier de notes joint au PSG. Écran de saisie : corrections toujours proposées, comme ci-dessous.

Corrections proposées à l'écran :
- grammaire (accords, conjugaison, infinitif…) : la première suggestion de Grammalecte, cochée par défaut à l'écran ;
- orthographe (mot inconnu) : suggestions montrées, rien de coché (noms de lieux, codes d'unités : « 1-T1 » n'est pas
  une faute) ;
- typographie (espaces, apostrophes, unités) : ignorée ici, la rédaction automatique (redaction.py) s'en charge.
"""
from __future__ import annotations

import os
import re
import sys
import threading

HERE = os.path.dirname(os.path.abspath(__file__))
DEFAULT = os.path.normpath(os.path.join(HERE, "..", "..", "..", "..", "outils", "grammalecte", "v2.3.0"))
SKIP_TYPES = {"typo", "unit", "apos", "nbsp", "esp", "maj"}
_lock = threading.Lock()
_checker = None
_error = ""


def folder() -> str:
    return os.environ.get("PSG_GRAMMALECTE") or DEFAULT


def _load():
    global _checker, _error
    with _lock:
        if _checker is None and not _error:
            path = folder()
            if not os.path.isdir(os.path.join(path, "grammalecte")):
                _error = f"Grammalecte n'est pas installé sur ce PC (dossier attendu : {path})"
            else:
                try:
                    if path not in sys.path:
                        sys.path.insert(0, path)
                    import grammalecte  # noqa: PLC0415
                    _checker = grammalecte.GrammarChecker("fr")
                except Exception as e:  # noqa: BLE001 — tout échec de chargement est montré tel quel à l'utilisateur
                    _error = f"Grammalecte n'a pas pu démarrer : {e}"
    return _checker


def status() -> dict:
    return {"available": _load() is not None, "error": _error, "folder": folder()}


def check(text: str) -> dict:
    """{"available", "error", "items": [{start, end, word, suggestions, message, kind, checked}]}, dans l'ordre du texte."""
    c = _load()
    if c is None:
        return {"available": False, "error": _error, "items": []}
    items = []
    off = 0
    for para in (text or "").split("\n"):
        if para.strip():
            gram, spell = c.getParagraphErrors(para, bSpellSugg=True)
            for e in gram:
                if e.get("sType") in SKIP_TYPES or not e.get("aSuggestions"):
                    continue
                items.append({"start": off + e["nStart"], "end": off + e["nEnd"], "word": para[e["nStart"]:e["nEnd"]],
                              "suggestions": list(e["aSuggestions"])[:5], "message": e.get("sMessage", ""),
                              "kind": "grammaire", "checked": True})
            for e in spell:
                w = para[e["nStart"]:e["nEnd"]]
                if any(ch.isdigit() for ch in w) or w.isupper():
                    continue
                items.append({"start": off + e["nStart"], "end": off + e["nEnd"], "word": w,
                              "suggestions": list(e.get("aSuggestions") or [])[:5], "message": "mot inconnu du dictionnaire",
                              "kind": "orthographe", "checked": False})
        off += len(para) + 1
    items.sort(key=lambda x: x["start"])
    keep, last = [], -1                     # deux erreurs sur le même passage : la première seulement
    for it in items:
        if it["start"] >= last:
            keep.append(it)
            last = it["end"]
    for a_, b_ in zip(keep, keep[1:]):     # deux mots qui s'accordent l'un avec l'autre : une seule correction cochée
        quoted = lambda w, m: re.search("[«“]\\s*" + re.escape(w) + "\\s*[»”]", m)  # noqa: E731
        if a_["checked"] and b_["checked"] and quoted(b_["word"], a_["message"]) and quoted(a_["word"], b_["message"]):
            a_["checked"] = False
    return {"available": True, "error": "", "items": keep}


def apply(text: str, fixes: list[dict]) -> str:
    """Remplace chaque passage [start, end) par le texte choisi, après avoir vérifié qu'il n'a pas changé entre-temps."""
    out = text
    for fx in sorted(fixes, key=lambda x: x["start"], reverse=True):
        s, e, w, r = int(fx["start"]), int(fx["end"]), str(fx["word"]), str(fx["replace"])
        if not (0 <= s <= e <= len(out)) or out[s:e] != w:
            raise ValueError(f"le texte a changé depuis la vérification (« {w} ») : relancez le correcteur")
        out = out[:s] + r + out[e:]
    return out


def _dist(a: str, b: str) -> int:
    """Distance d'édition (Levenshtein)."""
    prev = list(range(len(b) + 1))
    for i, ca in enumerate(a, 1):
        cur = [i]
        for j, cb in enumerate(b, 1):
            cur.append(min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + (ca != cb)))
        prev = cur
    return prev[-1]


def auto_fix(text: str) -> tuple[str, list[tuple[str, str, str]]]:
    """Lot G84 : texte corrigé et liste (avant, après, nature). Grammaire : la première suggestion de chaque erreur cochée
    par défaut. Orthographe : la première suggestion seulement pour un mot en minuscules d'au moins 4 lettres, si elle
    garde la première lettre et ne diffère que de 2 caractères au plus (noms propres, sigles, codes jamais touchés).
    Grammalecte absent : texte inchangé."""
    res = check(text)
    if not res["available"]:
        return text, []
    fixes, done = [], []
    for it in res["items"]:
        w = it["word"]
        sugs = [x for x in it["suggestions"] if x and x != w]
        if not sugs:
            continue
        # orthographe : la suggestion la plus proche du mot écrit (« programés » → « programmés », pas « programmes »)
        sug = min(sugs, key=lambda x: (_dist(w.lower(), x.lower()), sugs.index(x))) if it["kind"] == "orthographe" else sugs[0]
        participe = re.search(r"(é|ée|és|ées)$", w) and sug.endswith("er")       # « troué » → « trouer » : faux positif courant
        if (it["kind"] == "grammaire" and it["checked"] and not participe and not any(ch.isdigit() for ch in w)
                and _dist(w.lower(), sug.lower()) <= 2
                and not (sug.lower().startswith(w.lower()) and len(sug) - len(w) > 1)):  # « faunes » → « faunesse » : refusé
            pass
        elif (it["kind"] == "orthographe" and len(w) >= 4 and w[:1].islower() and sug[:1].lower() == w[:1]
              and _dist(w.lower(), sug.lower()) <= 2 and "-" not in w):
            pass
        else:
            continue
        fixes.append({"start": it["start"], "end": it["end"], "word": w, "replace": sug})
        done.append((w, sug, it["kind"]))
    return (apply(text, fixes) if fixes else text), done
