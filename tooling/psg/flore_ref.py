"""Liste de référence de la flore pour l'écran « Relevé de terrain » (lot G18) : bibliothèque standard seulement.

La liste rassemble les NOMS relevés par l'assistant sur les photos de la Flore forestière française (tome 1) : nom latin tel
qu'écrit, synonymes imprimés, noms français, famille, numéro de page. Ce sont des lectures IA non vérifiées, tirées d'un
ouvrage protégé : les fichiers restent dans data/ (hors Git) et ne servent qu'à proposer des noms à la saisie. Rien n'est
déduit de ces noms (ni station, ni indicateur) : le module flore n'est pas terminé.

Sources lues (chemins relatifs à la racine du dépôt, modifiables par la clé « flore » de la configuration de saisie) :
    herbacees  : data/flore/herbacees-premiere-passe/fff-t1_herbacees_premiere_passe.jsonl (569 fiches herbacées)
    noms_herb  : data/flore/herbacees-noms-francais/fff-t1_herbacees_noms_francais.tsv (noms français de ces fiches)
    ligneux    : data/flore/noms-ligneux-premiere-passe/fff-t1_noms_16_fichiers.tsv (arbres, arbustes, fougères, mousses…)
    groupes    : data/stations-lecture-ia/autunois-uchon-groupes-indicateurs.json (liste à cocher : groupes indicateurs
                 du guide de l'Autunois, espèces fréquentes en gras)

    python tooling/psg/flore_ref.py            # comptes et noms de la liste à cocher non retrouvés
"""
from __future__ import annotations

import json
import os
import re
import sys
import unicodedata

ROOT = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
DEFAULTS = {
    "herbacees": "data/flore/herbacees-premiere-passe/fff-t1_herbacees_premiere_passe.jsonl",
    "noms_herb": "data/flore/herbacees-noms-francais/fff-t1_herbacees_noms_francais.tsv",
    "ligneux": "data/flore/noms-ligneux-premiere-passe/fff-t1_noms_16_fichiers.tsv",
    "groupes": "data/stations-lecture-ia/autunois-uchon-groupes-indicateurs.json",
}
SOURCE_NOTE = ("Noms relevés par l'assistant sur les photos de la Flore forestière française, tome 1 (lecture IA, non vérifiée ; "
               "usage personnel, liste non diffusée hors du poste).")


def fold(txt: str) -> str:
    """Forme de comparaison : sans casse ni accents, traits d'union et apostrophes comme des espaces, « œ » = « oe »."""
    t = unicodedata.normalize("NFD", (txt or "").replace("œ", "oe").replace("Œ", "oe").replace("æ", "ae"))
    t = "".join(c for c in t if not unicodedata.combining(c)).lower()
    t = re.sub(r"[-'’‘`]", " ", t)
    return re.sub(r"\s+", " ", t).strip()


def split_names(txt: str) -> list[str]:
    """Noms séparés par des virgules, sauf à l'intérieur des crochets (« Marjolaine sauvage [bâtarde, vivace] »)."""
    out, cur, depth = [], "", 0
    for c in txt or "":
        depth += c == "["
        depth -= c == "]"
        if c == "," and depth <= 0:
            out.append(cur)
            cur = ""
        else:
            cur += c
    out.append(cur)
    return [x.strip() for x in out if x.strip()]


def _plain(name: str) -> str:
    """Nom sans la partie entre crochets (« Pâturin des bois [des forêts] » → « Pâturin des bois »)."""
    return re.sub(r"\s*\[[^\]]*\]", "", name).strip()


def _read_tsv(path: str) -> list[dict[str, str]]:
    with open(path, encoding="utf-8") as fh:
        lines = fh.read().splitlines()
    head = lines[0].split("\t")
    return [dict(zip(head, ln.split("\t") + [""] * (len(head) - len(ln.split("\t"))))) for ln in lines[1:] if ln.strip()]


def _path(cfg: dict | None, key: str) -> str:
    p = (cfg or {}).get(key) or DEFAULTS[key]
    return p if os.path.isabs(p) else os.path.join(ROOT, p)


def load_reference(cfg: dict | None = None) -> list[dict]:
    """Entrées {latin, syn, fr, family, folio, part, key} ; [] si un fichier manque (l'écran garde alors la saisie libre).
    `key` : forme repliée de tous les noms, pour la recherche par mots."""
    paths = {k: _path(cfg, k) for k in ("herbacees", "noms_herb", "ligneux")}
    if not all(os.path.exists(p) for p in paths.values()):
        return []
    fr_herb = {r["folio"]: r for r in _read_tsv(paths["noms_herb"])}
    out: list[dict] = []
    with open(paths["herbacees"], encoding="utf-8") as fh:
        records = [json.loads(line) for line in fh if line.strip()]
    for rec in records:
        folio = str(rec["source"]["printed_folio"]).lstrip("0")
        t = rec["taxon"]
        extra = fr_herb.get(folio) or {}
        syn = [s["name_as_written"] for s in rec.get("synonyms") or []]
        syn += [s.strip() for s in (extra.get("synonymes") or "").split(" = ") if s.strip() and s.strip() not in syn]
        out.append({"latin": _plain(t["name_as_written"]), "syn": syn, "fr": split_names(extra.get("noms_francais", "")),
                    "family": t.get("family_as_written") or "", "folio": folio, "part": "herbacées"})
    seen = {fold(e["latin"]) for e in out}
    for r in _read_tsv(paths["ligneux"]):
        names = [x.strip() for x in (r.get("nom_latin_tel_qu_ecrit") or "").split(" = ") if x.strip()]
        if not names or fold(names[0]) in seen:   # page sans fiche, ou espèce photographiée deux fois
            continue
        seen.add(fold(names[0]))
        out.append({"latin": _plain(names[0]), "syn": names[1:], "fr": split_names(r.get("noms_francais", "")),
                    "family": r.get("famille") or "", "folio": r.get("folio") or "", "part": "ligneux et autres"})
    for e in out:
        e["key"] = fold(" ".join([e["latin"], *e["syn"], *e["fr"]]))
    out.sort(key=lambda e: fold(e["fr"][0] if e["fr"] else e["latin"]))
    return out


def find(name: str, ref: list[dict]) -> dict | None:
    """Entrée dont un nom français (ou le nom latin) est exactement `name` aux accents, casse et traits d'union près ;
    None si aucune ou si plusieurs entrées conviennent (jamais de choix arbitraire)."""
    k = fold(name)
    hits = [e for e in ref if k in {fold(_plain(n)) for n in e["fr"]} | {fold(n) for n in e["fr"]}]
    if not hits:
        hits = [e for e in ref if k == fold(re.sub(r"\s+[A-Z(].*$", "", e["latin"]))]
    return hits[0] if len(hits) == 1 else None


def ticklist(groups: dict | None, ref: list[dict]) -> list[dict]:
    """Groupes de la liste à cocher : {n, label, species: [{name, frequent, latin}]} ; latin vide quand le nom n'est pas
    retrouvé sans ambiguïté dans la liste de référence (l'espèce se coche quand même, sous le nom écrit dans le guide)."""
    out = []
    for gr in (groups or {}).get("groups", []):
        sp = []
        for flag, names in ((True, gr.get("frequent") or []), (False, gr.get("other") or [])):
            for n in names:
                e = find(n, ref)
                sp.append({"name": n, "frequent": flag, "latin": e["latin"] if e else ""})
        out.append({"n": gr.get("n"), "label": gr.get("label", ""), "species": sp})
    return out


def screen_data(cfg: dict | None = None, ref: list[dict] | None = None) -> dict:
    """Données de l'écran : liste de référence (allégée), liste à cocher et sources. `ref` : liste déjà chargée."""
    ref = load_reference(cfg) if ref is None else ref
    gp = _path(cfg, "groupes")
    groups = None
    if os.path.exists(gp):
        with open(gp, encoding="utf-8") as fh:
            groups = json.load(fh)
    return {"available": bool(ref), "note": SOURCE_NOTE if ref else "",
            "ref": [[e["latin"], e["fr"], e["syn"], e["family"], e["folio"], e["part"], e["key"]] for e in ref],
            "groups": ticklist(groups, ref),
            "groups_source": (groups or {}).get("source", ""), "groups_read_mode": (groups or {}).get("read_mode", ""),
            "groups_verified": bool((groups or {}).get("verified_by_user"))}


def main() -> int:
    ref = load_reference()
    if not ref:
        print("liste de référence indisponible (fichiers de data/flore absents)")
        return 1
    parts: dict[str, int] = {}
    for e in ref:
        parts[e["part"]] = parts.get(e["part"], 0) + 1
    print(f"{len(ref)} espèces : " + ", ".join(f"{n} {p}" for p, n in parts.items()))
    print(f"sans nom français : {sum(1 for e in ref if not e['fr'])}")
    data = screen_data()
    miss = [s["name"] for g in data["groups"] for s in g["species"] if not s["latin"]]
    tot = sum(len(g["species"]) for g in data["groups"])
    print(f"liste à cocher : {tot} noms, {tot - len(miss)} retrouvés ; non retrouvés : {', '.join(miss) or 'aucun'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
