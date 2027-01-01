"""Correcteur d'orthographe et de grammaire hors ligne (lot G50, demande de Loumaye du 12/12/2026) : Grammalecte.

Grammalecte (logiciel libre, GPL v3, https://www.grammalecte.net) est installé hors du dépôt, sur le PC :
`Desktop/Foret2/outils/grammalecte/v2.3.0` par défaut, ou le dossier donné par la variable PSG_GRAMMALECTE. Il n'est
jamais copié dans le dépôt ; absent, l'appli le dit et le reste fonctionne. Tout se passe sur le PC, sans réseau.

Lot G84 (demande de Loumaye du 14/12/2026 : « que l'application le fasse d'elle-même ») : `auto_fix` corrige seule les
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


# Lot G98 (Loumaye, 14/12/2026 : « qu'est-ce qu'on pourrait encore améliorer ») : fautes courantes que Grammalecte ne
# signale pas (locutions figées) ; chaque remplacement est listé dans les notes comme les autres corrections.
LOCUTIONS = [
    (re.compile(r"\b([Dd])e part (?=(?:la|le|les|l'|l’|son|sa|ses|leur|leurs|cette|ce|ces)\b)"), r"\1e par "),
    (re.compile(r"\b([Qq])uand (?:à|a|t'a|t’a)(?= (?:elle|lui|eux|elles|moi|nous|vous)\b)"), r"\1uant à"),
    (re.compile(r"\b([Qq])uand à\b"), r"\1uant à"),
    (re.compile(r"\b([Tt])oute fois\b"), r"\1outefois"),
    (re.compile(r"\b([Aa])insi qu'a\b"), r"\1insi qu'à"),
    (re.compile(r"\b([Jj])usqu'a\b"), r"\1usqu'à"),
    (re.compile(r"\b([Tt])ous ce (?=qui|que|qu')"), r"\1out ce "),
    (re.compile(r"\ben foret\b"), "en forêt"),
    (re.compile(r"\b([Bb])ois d'œuvres\b"), r"\1ois d'œuvre"),
    (re.compile(r"\bde chauffages\b"), "de chauffage"),
    (re.compile(r"\b(résistante?s?|adaptée?s?|sensibles?|favorables?|grâce|face) a (?=la |l'|l’|des |un |une |ce |cette )"),
     r"\1 à "),
]
# mots du métier que le dictionnaire ne connaît pas ou prend pour un participe : jamais touchés
# lot G183 : termes forestiers que Grammalecte ne connaît pas et déformait (« chalarose » → « chlorose »)
FORET = {"chalarose", "balivable", "balivables", "stationnel", "stationnels", "stationnelle", "stationnelles", "jardinatoire",
         "jardinatoires", "géotope", "géotopes", "dépérissant", "dépérissants", "dépérissante", "dépérissantes", "sessiliflore",
         "sessiliflores", "précomptable", "précomptables", "surbille", "surbilles", "houppier", "houppiers", "cloisonnement",
         "cloisonnements", "dépressage", "dépressages", "détourage", "détourages", "irrégularisation", "affouage", "affouages",
         "sylvigénétique", "sylvicole", "sylvicoles", "ripisylve", "ripisylves", "hêtraie", "chênaie", "charmaie", "frênaie",
         "aulnaie", "sapinière", "pessière", "douglasaie", "taillis", "futaie", "futaies", "scolyte", "scolytes", "abroutissement"}
KEEP = {"torminal", "torminaux", "relevé", "relevés", "fourré", "fourrés", "gaulis", "perchis", "cépée", "cépées", "balivage",
        "détourage", "dépressage", "cloisonnement", "cloisonnements", "houppier", "houppiers", "sylvicole", "sylvicoles",
        "douglas", "chablis", "recépage", "trouée", "trouées", "semis", "futaie", "taillis"}


def _plain(c: str) -> str:
    import unicodedata  # noqa: PLC0415
    return unicodedata.normalize("NFD", c)[:1].lower()


def _skeleton(w: str) -> str:
    """Lot G183 : le mot sans accents, en minuscules, lettres doublées réduites (« programés » = « programmés »)."""
    import unicodedata  # noqa: PLC0415
    t = "".join(ch for ch in unicodedata.normalize("NFD", w.lower()) if not unicodedata.combining(ch))
    return re.sub(r"(.)\1+", r"\1", t)


def _quoted(text: str, pos: int) -> bool:
    """Lot G183 : la position est entre guillemets « … » (nom d'une feuille, d'un site, d'un document : jamais corrigé)."""
    before = text[:pos]
    if before.count("«") > before.count("»"):
        return True
    line = before.split("\n")[-1]         # nom latin entre crochets : « [Populus tremula L.] » n'est jamais accentué
    return line.count("[") > line.count("]")


def _prev_word(text: str, pos: int) -> str:
    m = re.search(r"([^\W\d_][\w’'-]*)\s+$", text[:pos].split("\n")[-1])
    return m.group(1) if m else ""


def _pick(it: dict, text: str = "") -> tuple[str, str] | None:
    """(mot, correction) si la correction est sûre, sinon None. `text` : le texte vérifié, pour savoir si un mot à
    majuscule ouvre la phrase ou l'élément de liste (« Erable plane ; … » → « Érable plane »).
    Lot G183 (relecture du PSG des Combes : « chalarose » → « chlorose », « balivables » → « baisables »,
    « stationnelles » → « stationnales », « jardinatoires » → « jar dinatoires ») : un mot inconnu n'est corrigé que si la
    correction ne change que des accents ou des lettres doublées ; rien entre guillemets « … » ; un accord de grammaire
    n'est corrigé que si le mot qui précède le demande aussi (« valeur économique » n'est plus mis au pluriel)."""
    w = it["word"]
    if w.lower() in KEEP or w.lower() in FORET:
        return None
    if text and _quoted(text, it["start"]):
        return None
    sugs = [x for x in it["suggestions"] if x and x != w]
    if not sugs:
        return None
    if it["kind"] == "orthographe":
        # la suggestion la plus proche du mot écrit (« programés » → « programmés », pas « programmes ») ; première lettre
        # gardée, accent près (« erable » → « érable »)
        sug = min(sugs, key=lambda x: (_dist(w.lower(), x.lower()), sugs.index(x)))
        ok = (len(w) >= 4 and w[:1].islower() and _plain(sug) == _plain(w) and sug[:1].islower()
              and _dist(w.lower(), sug.lower()) <= 2 and "-" not in w
              and re.fullmatch(r"[^\W\d_]+", sug) is not None and _skeleton(sug) == _skeleton(w))   # lot G183
        opens = re.search(r"(^|[;:.!?\n]\s*)$", text[:it["start"]]) is not None
        accent = (len(w) >= 4 and w[:1].isupper() and w[1:].islower() and opens and sug[:1].isupper()
                  and _plain(sug) == _plain(w) and _dist(w, sug) == 1 and sug[1:] == w[1:])   # « Erable » → « Érable »
        if accent:                         # nom commun seulement : un prénom (« Emile ») n'est jamais touché
            low = check(w.lower())["items"]
            accent = bool(low) and sug.lower() in low[0]["suggestions"]
        return (w, sug) if ok or accent else None
    if not it["checked"] or any(ch.isdigit() for ch in w):
        return None
    if re.fullmatch(r"[^\W\d_]+", w) is None:   # lot G183 : « propriétaire(s) » n'est pas réécrit « propriétaire·s »
        return None
    sugs = [x for x in sugs if re.fullmatch(r"[^\W\d_]+", x)]
    prev = _prev_word(text, it["start"]) if text else ""
    if text and not prev:
        return None                        # lot G183 : « … (p. 18) : reprend la coupe » n'est pas mis à « reprends »
    avant = re.search(r"([^\W\d_]+[’']?)\s*[^\W\d_][\w’'-]*\s+$", text[:it["start"]].split("\n")[-1]) if text else None
    if avant and avant.group(1).lower().rstrip("’'") in ("à", "de", "d", "du", "des", "en", "sans", "avec", "par", "pour", "sur"):
        return None                        # lot G183 : « feuillus à cavités conservés » : accord avec le nom d'avant, pas touché
    if prev and not any(x["kind"] == "grammaire" and x["word"] == w for x in check(f"{prev} {w}")["items"]):
        return None                        # lot G183 : avec le mot qui précède, l'accord écrit est déjà juste
    for sug in sugs:                       # grammaire : la première suggestion acceptable (« faunes » → « faune »)
        participe = re.search(r"(é|ée|és|ées)$", w) and sug.endswith("er")   # « par troué » → « trouer » : faux positif
        if participe and not re.search(r"“(afin de|pour|sans|falloir|pouvoir|devoir|vouloir|aller)”", it.get("message", "")):
            continue
        if _dist(w.lower(), sug.lower()) <= 2 and not (sug.lower().startswith(w.lower()) and len(sug) - len(w) > 1):
            return w, sug                  # « faunes » → « faunesse » : refusé
    return None


def auto_fix(text: str) -> tuple[str, list[tuple[str, str, str]]]:
    """Lot G84 : texte corrigé et liste (avant, après, nature). Grammaire : la première suggestion acceptable de chaque
    erreur cochée par défaut. Orthographe : la suggestion la plus proche pour un mot en minuscules d'au moins 4 lettres,
    si elle garde la première lettre (accent près) et ne diffère que de 2 caractères au plus (noms propres, sigles, codes
    jamais touchés). Lot G98 : locutions figées d'abord ; puis un second passage limité au mot qui suit immédiatement un
    mot corrigé et s'accorde avec lui (« aucun enjeux sociaux » → « aucun enjeu social »). Grammalecte absent : locutions
    seulement."""
    done: list[tuple[str, str, str]] = []
    for pat, rep in LOCUTIONS:                 # sans Grammalecte aussi
        for m in list(pat.finditer(text)):
            done.append((m.group(0), m.expand(rep), "locution"))
        text = pat.sub(rep, text)
    res = check(text)
    if not res["available"]:
        return text, done
    fixes = []
    for it in res["items"]:
        got = _pick(it, text)
        if got:
            fixes.append({"start": it["start"], "end": it["end"], "word": got[0], "replace": got[1]})
            done.append((got[0], got[1], it["kind"]))
    if not fixes:
        return text, done
    out = apply(text, fixes)
    ends, shift = [], 0                     # fin de chaque mot corrigé dans le texte corrigé
    for fx in sorted(fixes, key=lambda x: x["start"]):
        shift += len(fx["replace"]) - len(fx["word"])
        ends.append((fx["end"] + shift, fx["replace"]))
    for it in check(out)["items"]:
        near = [r for e, r in ends if 0 <= it["start"] - e <= 1 and r in it.get("message", "")]
        got = _pick(it, out) if it["kind"] == "grammaire" and near else None
        if got:
            out = apply(out, [{"start": it["start"], "end": it["end"], "word": got[0], "replace": got[1]}])
            done.append((got[0], got[1], "grammaire"))
            break                          # un seul par texte : les positions suivantes ont bougé
    return out, done
