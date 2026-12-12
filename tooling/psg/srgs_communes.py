#!/usr/bin/env python3
"""Liste des communes par grande région écologique (GRECO) du SRGS de Bourgogne-Franche-Comté 2023, annexe 11 (lot G49).

Relit le PDF de l'annexe (corpus, lecture seule) avec `pdftotext -layout` et écrit un JSON
{département: {COMMUNE: [GRECO, …]}}. Lecture mécanique de la mise en page : trois colonnes par page, titre de GRECO
au-dessus de chaque colonne ; un nom sans numéro de département prend celui de la ligne précédente de la colonne.
Une commune introuvable reste introuvable : l'application le dit au lieu de deviner.

  python tooling/psg/srgs_communes.py --annexe data/corpus/fr-bfc-srgs-2023/annexe-11-communes-par-greco.pdf --out FICHIER.json
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import subprocess
import sys

GRECOS = ["Domaine semi-atlantique", "Domaine semi-continental", "Massif central", "Vosges", "Jura"]
ENTRY = re.compile(r"(?:(\d{2})\s+)?([A-Z][A-Z0-9'’ ()\-]*[A-Z)])$")


def page_text(pdf: str, page: int) -> str:
    p = subprocess.run(["pdftotext", "-enc", "UTF-8", "-layout", "-f", str(page), "-l", str(page), pdf, "-"],
                       capture_output=True)
    return p.stdout.decode("utf-8", "replace") if p.returncode == 0 else ""


def parse_page(txt: str) -> list[tuple[str, str, str]]:
    """(GRECO, département, COMMUNE) d'une page."""
    lines = txt.split("\n")
    head = next((i for i, ln in enumerate(lines) if "Dpt" in ln), None)
    if head is None:
        return []
    starts = [m.start() for m in re.finditer(r"Dpt", lines[head])]
    if not starts:
        return []
    titles = []                                     # (centre, GRECO) des titres au-dessus des colonnes
    for ln in lines[:head]:
        for g in GRECOS:
            for m in re.finditer(re.escape(g), ln):
                titles.append(((m.start() + m.end()) / 2, g))
    bounds = starts[1:] + [10 ** 6]
    cols = []
    for a, b in zip(starts, bounds):
        width = (b if b < 10 ** 6 else a + 45) - a
        centre = a + width / 2
        g = min(titles, key=lambda t: abs(t[0] - centre))[1] if titles else ""
        cols.append((a, b, g))
    out, last = [], {}
    for ln in lines[head + 1:]:
        for n, (a, b, g) in enumerate(cols):
            seg = ln[max(0, a - 2):b - 2 if b < 10 ** 6 else None].strip()
            if not seg:
                continue
            m = ENTRY.match(seg)
            if not m:
                if re.fullmatch(r"\d{2}", seg):
                    last[n] = seg
                continue
            dep = m.group(1) or last.get(n)
            if m.group(1):
                last[n] = m.group(1)
            if dep and g:
                out.append((g, dep, re.sub(r"\s+", " ", m.group(2))))
    return out


def build(pdf: str, max_pages: int = 60) -> dict:
    communes: dict[str, dict[str, list[str]]] = {}
    pages = 0
    for page in range(1, max_pages + 1):
        txt = page_text(pdf, page)
        if not txt.strip():
            break
        pages = page
        for g, dep, name in parse_page(txt):
            lst = communes.setdefault(dep, {}).setdefault(name, [])
            if g not in lst:
                lst.append(g)
    return {"source": "SRGS Bourgogne-Franche-Comté 2023 (CNPF), annexe 11 « Liste des communes par Grandes régions écologiques »",
            "file": pdf.replace("\\", "/").split("/")[-1], "sha256": hashlib.sha256(open(pdf, "rb").read()).hexdigest(),
            "pages": pages, "method": "lecture mécanique de la mise en page (pdftotext -layout), lot G49",
            "communes": {d: dict(sorted(v.items())) for d, v in sorted(communes.items())}}


def norm(name: str) -> str:
    """Nom de commune à la manière de l'annexe : majuscules sans accents, « Saint » abrégé en « ST »."""
    import unicodedata
    s = unicodedata.normalize("NFD", name).encode("ascii", "ignore").decode().upper()
    s = re.sub(r"\bSAINTE\b", "STE", re.sub(r"\bSAINT\b", "ST", s))
    return re.sub(r"\s+", " ", s.replace("’", "'")).strip()


def lookup(table: dict, dep: str, commune: str) -> list[str]:
    d = table.get("communes", {}).get(dep, {})
    n = norm(commune)
    return d.get(n) or d.get(n.replace("STE-", "SAINTE-")) or d.get(n.replace("ST-", "SAINT-")) or []


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--annexe", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args(argv)
    t = build(a.annexe)
    n = sum(len(v) for v in t["communes"].values())
    json.dump(t, open(a.out, "w", encoding="utf-8"), ensure_ascii=False, indent=0)
    print(f"{t['pages']} pages, {n} communes, départements {', '.join(t['communes'])}")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
