"""Travaux probablement écrits deux fois dans le programme (lot G88, accord de François du 14/12/2026 : « ok pour ta
proposition de fusionner les travaux qui se ressemblent »).

L'application PROPOSE, le gestionnaire coche et enregistre : rien n'est retiré sans lui. Une ligne est proposée au
retrait quand, la même année et sur la même unité, une autre ligne dit déjà la même chose de façon plus précise :
- ses mots (sans les petits mots ni les pluriels) sont tous dans une autre ligne (« Dégagement » ⊂ « Dégagement de
  régénération ») ;
- ou c'est une ligne « A plus B » / « A et B » dont chaque partie est déjà une autre ligne (« Enrichissement plus
  dégagement ») ;
- à mots égaux, la ligne gardée est celle d'une série (« année 1 sur 3 », venue des souhaits) ou la plus précise.
« naturel », « naturelle » sont ignorés (« Dégagements régénération naturel » ≈ « Dégagement de régénération ») ;
aucune autre équivalence n'est supposée.
"""
from __future__ import annotations

import re
import unicodedata

SMALL = {"de", "du", "des", "la", "le", "les", "d", "l", "a", "au", "aux", "en", "naturel", "naturelle", "naturels",
         "naturelles", "nat"}


def _fold(t: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", t.lower()) if unicodedata.category(c) != "Mn")


def words(t: str) -> frozenset:
    out = set()
    for w in re.findall(r"[a-z]+", _fold(t)):
        if w in SMALL:
            continue
        out.add(w[:-1] if len(w) > 4 and w.endswith("s") else w)
    return frozenset(out)


def _parts(t: str) -> list[frozenset]:
    ps = [words(x) for x in re.split(r"\s+(?:plus|et|\+)\s+|\s*\+\s*", t, flags=re.I) if x.strip()]
    return ps if len(ps) > 1 else []


def _series(r: dict) -> bool:
    return bool(re.search(r"année \d+ sur \d+", r.get("obs") or ""))


def propose(works: list[dict]) -> list[dict]:
    """[{index, unit, year, work, covered_by: [noms], reason}] : lignes à retirer si le gestionnaire est d'accord."""
    groups: dict = {}
    multi = set()
    for i, r in enumerate(works):
        us = [u for u in re.split(r"\s*[,;+]\s*|\s+et\s+", (r.get("unit") or "").strip()) if u]
        if len(us) > 1:
            multi.add(i)                       # lot G95 : une ligne à plusieurs unités peut couvrir, jamais être retirée
        if (r.get("work") or "").strip() and us and str(r.get("year") or "").strip():
            for u in us:
                groups.setdefault((u, str(r["year"]).strip()), []).append(i)
    out = []
    for (unit, year), idx in groups.items():
        gone: set = set()
        for i in idx:
            if i in multi or any(i == x["index"] for x in out):
                continue
            wi, ri = words(works[i]["work"]), works[i]
            others = [j for j in idx if j != i and j not in gone]
            cover = []
            for j in others:
                wj = words(works[j]["work"])
                if wi < wj or (wi == wj and ((_series(works[j]) and not _series(ri)) or (not _series(ri) and j < i
                                                                                          and not _series(works[j])))):
                    cover.append(j)
            reason = "déjà dit plus précisément"
            if not cover and _parts(ri["work"]):
                need = _parts(ri["work"])
                hit = [next((j for j in others if p <= words(works[j]["work"]) and not _parts(works[j]["work"])), None) for p in need]
                if all(h is not None for h in hit):
                    cover, reason = list(dict.fromkeys(hit)), "chaque partie est déjà une ligne"
            if cover:
                gone.add(i)
                out.append({"index": i, "unit": unit, "year": year, "work": ri["work"].strip(),
                            "covered_by": list(dict.fromkeys(works[j]["work"].strip() for j in cover)), "reason": reason})
    return sorted(out, key=lambda x: (x["unit"], x["year"], x["index"]))
