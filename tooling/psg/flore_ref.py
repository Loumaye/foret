"""Liste de référence de la flore pour l'écran « Relevé de terrain » (lot G18) : bibliothèque standard seulement.

La liste rassemble les NOMS relevés par l'assistant sur les photos de la Flore forestière française (tome 1) : nom latin tel
qu'écrit, synonymes imprimés, noms français, famille, numéro de page. Ce sont des lectures IA non vérifiées, tirées d'un
ouvrage protégé : les fichiers restent dans data/ (hors Git) et ne servent qu'à proposer des noms à la saisie. Rien n'est
déduit de ces noms (ni station, ni indicateur) : le module flore n'est pas terminé.

Quand ils sont présents, l'écogramme (grille humidité × acidité) et les extraits courts de la rubrique « Données
autécologiques » (lumière, humus, humidité, caractère indicateur) lus sur la même fiche sont joints à l'espèce, pour être
montrés tels quels à l'écran (aide de lecture, jamais un diagnostic). Fichiers facultatifs : sans eux, la liste reste.

Sources lues (chemins relatifs à la racine du dépôt, modifiables par la clé « flore » de la configuration de saisie) :
    herbacees  : data/flore/herbacees-premiere-passe/fff-t1_herbacees_premiere_passe.jsonl (569 fiches herbacées)
    noms_herb  : data/flore/herbacees-noms-francais/fff-t1_herbacees_noms_francais.tsv (noms français de ces fiches)
    ligneux    : data/flore/noms-ligneux-premiere-passe/fff-t1_noms_16_fichiers.tsv (arbres, arbustes, fougères, mousses…)
    groupes    : data/stations-lecture-ia/autunois-uchon-groupes-indicateurs.json (liste à cocher : groupes indicateurs
                 du guide de l'Autunois, espèces fréquentes en gras)
    eco_herb_grilles, eco_herb_textes : data/flore/herbacees-seconde-passe-v2/seconde-passe-{grilles,textes}.jsonl
    eco_ligneux: data/flore/ligneux-ecologie-retenue/ligneux-ecologie.jsonl (291 fiches hors herbacées, jeu retenu des
                 deux lectures IA, origine de chaque valeur dans le fichier) ; s'il est absent, repli sur la première
                 lecture seule, data/flore/ligneux-ecologie-premiere-passe/ligneux-ecologie.jsonl
    eco_axes   : data/flore/reference/fff-t1/fig3_method_source.json (libellés des rangées et colonnes de la Fig. 3)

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
    "eco_herb_grilles": "data/flore/herbacees-seconde-passe-v2/seconde-passe-grilles.jsonl",
    "eco_herb_textes": "data/flore/herbacees-seconde-passe-v2/seconde-passe-textes.jsonl",
    "eco_ligneux": "data/flore/ligneux-ecologie-retenue/ligneux-ecologie.jsonl",
    "eco_ligneux_repli": "data/flore/ligneux-ecologie-premiere-passe/ligneux-ecologie.jsonl",
    "eco_axes": "data/flore/reference/fff-t1/fig3_method_source.json",
}
SOURCE_NOTE = ("Noms relevés par l'assistant sur les photos de la Flore forestière française, tome 1 (lecture IA, non vérifiée ; "
               "usage personnel, liste non diffusée hors du poste).")


ECO_NOTE = ("Écogrammes et rubriques « Données autécologiques » lus par l'assistant sur les photos de la Flore forestière "
            "française, tome 1 (lecture IA, non vérifiée ; extraits courts ; usage personnel). Foncé : rectangle principal de "
            "la fiche ; gris clair : seconde teinte, dont l'ouvrage ne donne pas le sens (optimum / toléré d'après vos "
            "indications, à confirmer) ; hachuré : case douteuse.")
ROW_CODES = ["XX", "X", "m_haut", "m_bas", "f", "h", "hh", "H"]
GRID_OK = re.compile(r"^[WDLU]{6}$")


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


def _jsonl(path: str) -> list[dict]:
    with open(path, encoding="utf-8") as fh:
        return [json.loads(line) for line in fh if line.strip()]


def _grid(g) -> str:
    """Grille 8 × 6 en une chaîne de 48 lettres (W D L U) ; "" si absente ou mal formée (jamais complétée)."""
    return "".join(g) if isinstance(g, list) and len(g) == 8 and all(GRID_OK.match(str(r)) for r in g) else ""


def attach_ecology(ref: list[dict], cfg: dict | None = None) -> int:
    """Joint à chaque entrée `eco` = {g, light, hum, moist, ind, src} (ou None) : herbacées par numéro de page,
    autres fiches par nom latin. Renvoie le nombre d'entrées dotées. Fichier absent : rien n'est joint."""
    eco_h: dict[str, dict] = {}
    gp, tp = _path(cfg, "eco_herb_grilles"), _path(cfg, "eco_herb_textes")
    if os.path.exists(gp) and os.path.exists(tp):
        grids = {str(r["folio"]).lstrip("0"): r for r in _jsonl(gp)}
        for t in _jsonl(tp):
            f = str(t["folio"]).lstrip("0")
            eco_h[f] = {"g": _grid((grids.get(f) or {}).get("grid")), "light": t.get("light", ""), "hum": t.get("hum", ""),
                        "moist": t.get("moist", ""), "ind": t.get("ind", ""), "src": "herbacées, seconde passe IA"}
    eco_l: dict[str, dict] = {}
    lp = _path(cfg, "eco_ligneux")
    if not os.path.exists(lp) and not (cfg or {}).get("eco_ligneux"):      # jeu retenu absent : première lecture seule
        lp = _path(cfg, "eco_ligneux_repli")
    if os.path.exists(lp):
        for r in _jsonl(lp):
            k = fold(_plain(r.get("latin") or ""))
            if k and k not in eco_l:
                eco_l[k] = {"g": _grid(r.get("grid")), "light": r.get("light", ""), "hum": r.get("hum", ""),
                            "moist": r.get("moist", ""), "ind": r.get("ind", ""),
                            "src": (r.get("src") or "ligneux et autres, première passe IA")
                            + (" ; nom " + r["nom_statut"] if r.get("nom_statut") else "")}
    n = 0
    for e in ref:
        x = eco_h.get(e["folio"]) if e["part"] == "herbacées" else eco_l.get(fold(e["latin"]))
        if x and not any(x[k] for k in ("g", "light", "hum", "moist", "ind")):
            x = None
        e["eco"] = x
        n += x is not None
    return n


def eco_axes(cfg: dict | None = None) -> dict | None:
    """Libellés des 8 rangées (humidité) et 6 colonnes (acidité) tels qu'écrits dans la Fig. 3 ; None si absente."""
    p = _path(cfg, "eco_axes")
    if not os.path.exists(p):
        return None
    with open(p, encoding="utf-8") as fh:
        fig = (json.load(fh) or {}).get("fig3") or {}
    rows = []
    for r in fig.get("rows") or []:
        for code in r.get("physical_rows") or [r["code"]]:
            rows.append({"code": code, "milieu": r.get("milieu_label_source", "").strip('"'),
                         "especes": r.get("species_label_source", "")})
    cols = [{"code": c["code"], "milieu": c.get("milieu_label_source", "")} for c in fig.get("columns") or []]
    if [r["code"] for r in rows] != ROW_CODES or len(cols) != 6:
        return None
    return {"rows": rows, "cols": cols, "folio": fig.get("printed_folio", "")}


def find(name: str, ref: list[dict]) -> dict | None:
    """Entrée dont un nom français (ou le nom latin) est exactement `name` aux accents, casse et traits d'union près ;
    None si aucune ou si plusieurs entrées conviennent (jamais de choix arbitraire)."""
    k = fold(name)
    hits = [e for e in ref if k in {fold(_plain(n)) for n in e["fr"]} | {fold(n) for n in e["fr"]}]
    if not hits:
        hits = [e for e in ref if k == fold(re.sub(r"\s+[A-Z(].*$", "", e["latin"]))]
    return hits[0] if len(hits) == 1 else None


def binomial(latin: str) -> str:
    """Genre et épithète d'un nom latin imprimé (« Carex pendula Huds. » → « Carex pendula ») ; un hybride « x » garde
    ses trois mots ; rien d'autre n'est corrigé."""
    w = latin.replace("[", " ").split()
    if len(w) >= 3 and w[1] in ("x", "×"):
        return " ".join(w[:3])
    return " ".join(w[:2]) if len(w) >= 2 and w[1][:1].islower() else ""


def ticklist(groups: dict | None, ref: list[dict]) -> list[dict]:
    """Groupes de la liste à cocher : {n, label, species: [{name, frequent, latin}]} ; latin vide quand le nom n'est pas
    retrouvé sans ambiguïté dans la liste de référence (l'espèce se coche quand même, sous le nom écrit dans le guide)."""
    out = []
    for gr in (groups or {}).get("groups", []):
        sp = []
        lat = gr.get("latin_as_printed") or []           # G74 : noms latins imprimés à côté de « other » (Bailly 1995)
        for flag, names in ((True, gr.get("frequent") or []), (False, gr.get("other") or [])):
            for i, n in enumerate(names):
                e = find(n, ref)
                if e is None and not flag and i < len(lat):
                    e = find(binomial(lat[i]), ref)
                sp.append({"name": n, "frequent": flag, "latin": e["latin"] if e else ""})
        out.append({"n": gr.get("n"), "label": gr.get("label", ""), "species": sp})
    return out


def screen_data(cfg: dict | None = None, ref: list[dict] | None = None) -> dict:
    """Données de l'écran : liste de référence (allégée), liste à cocher et sources. `ref` : liste déjà chargée."""
    ref = load_reference(cfg) if ref is None else ref
    if ref and "eco" not in ref[0]:
        attach_ecology(ref, cfg)
    gp = _path(cfg, "groupes")
    groups = None
    if os.path.exists(gp):
        with open(gp, encoding="utf-8") as fh:
            groups = json.load(fh)
    return {"available": bool(ref), "note": SOURCE_NOTE if ref else "",
            "ref": [[e["latin"], e["fr"], e["syn"], e["family"], e["folio"], e["part"], e["key"],
                     [e["eco"][k] for k in ("g", "light", "hum", "moist", "ind", "src")] if e.get("eco") else None]
                    for e in ref],
            "eco_note": ECO_NOTE if any(e.get("eco") for e in ref) else "", "eco_axes": eco_axes(cfg),
            "groups": ticklist(groups, ref),
            "groups_source": (groups or {}).get("source", ""), "groups_read_mode": (groups or {}).get("read_mode", ""),
            "groups_verified": bool((groups or {}).get("verified_by_user")),
            "trophic_key": key_for_screen((groups or {}).get("trophic_key"), ref),
            "station_key": station_key_for_screen(gp, ref)}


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
    attach_ecology(ref)
    for p in parts:
        sub = [e for e in ref if e["part"] == p]
        print(f"écologie ({p}) : {sum(1 for e in sub if e['eco'])} fiches sur {len(sub)}, "
              f"dont {sum(1 for e in sub if e['eco'] and e['eco']['g'])} avec écogramme et "
              f"{sum(1 for e in sub if e['eco'] and e['eco']['ind'])} avec caractère indicateur")
    data = screen_data()
    miss = [s["name"] for g in data["groups"] for s in g["species"] if not s["latin"]]
    tot = sum(len(g["species"]) for g in data["groups"])
    print(f"liste à cocher : {tot} noms, {tot - len(miss)} retrouvés ; non retrouvés : {', '.join(miss) or 'aucun'}")
    return 0


def group_profile(groups: dict | None, records: list[dict]) -> dict[str, list[tuple[str, list[str]]]]:
    """Lot G75 : par unité, groupes d'espèces indicatrices du guide dont au moins une espèce a été notée, avec les espèces
    concernées, dans l'ordre du guide ; plus la clé « hors groupe » : espèces notées qui n'appartiennent à aucun groupe.
    Rapprochement exact seulement (nom noté ou nom latin choisi, contre nom français ou genre + épithète du guide).
    Aide de lecture : rien n'en est déduit (ni station, ni niveau trophique)."""
    gl = []
    for gr in (groups or {}).get("groups", []):
        names = list(gr.get("frequent") or []) + list(gr.get("other") or [])
        lat = list(gr.get("latin_as_printed") or [])
        keys = {fold(n) for n in names} | {fold(binomial(x)) for x in lat if binomial(x)}
        gl.append((gr.get("label", ""), keys - {""}))
    out: dict[str, list[tuple[str, list[str]]]] = {}
    for unit in sorted({r["unit"] for r in records}):
        recs = [r for r in records if r["unit"] == unit]
        hits, used = [], set()
        for label, keys in gl:
            sp = sorted({r["species"] for r in recs if {fold(r["species"]), fold(binomial(r.get("ref") or ""))} & keys})
            if sp:
                hits.append((label, sp))
                used.update(sp)
        rest = sorted({r["species"] for r in recs} - used)
        if rest:
            hits.append(("hors groupe", rest))
        out[unit] = hits
    return out


def station_key_walk(groups_path: str, answers_path: str) -> dict[str, dict]:
    """Lot G135 : chemin suivi dans la clé des types de stations par les réponses du rédacteur (cle_stations.json), par
    unité : {unité: {"steps": [(série, question, réponse)], "type": code ou "", "page", "open": question en attente}}.
    Rien n'est déduit : sans réponse, la clé s'arrête."""
    kp = groups_path.replace("-groupes-indicateurs.json", "-cle-stations.json")
    if kp == groups_path or not os.path.exists(kp) or not os.path.exists(answers_path):
        return {}
    with open(kp, encoding="utf-8") as fh:
        key = json.load(fh)
    with open(groups_path, encoding="utf-8") as fh:
        res = (json.load(fh).get("trophic_key") or {}).get("results") or {}
    with open(answers_path, encoding="utf-8") as fh:
        ans = json.load(fh).get("answers") or {}
    by, types, out = {x["id"]: x for x in key.get("steps", [])}, key.get("types") or {}, {}
    for unit, a in ans.items():
        cur, steps = key.get("entry"), []
        for _ in range(40):
            st = by.get(cur)
            if not st or cur not in a:
                break
            v = a[cur]
            if st.get("trophic"):
                steps.append((st.get("series", ""), "niveau trophique", res.get(v, v)))
                cur = next((t for lv, t in st["trophic"] if lv == v), "")
            else:
                steps.append((st.get("series", ""), re.split(r"[:.;?]", st.get("text", ""))[0].strip(), v))
                cur = st.get("yes") if v == "oui" else st.get("no")
        t = types.get(cur) or {}
        out[unit] = {"steps": steps, "type": t.get("code", ""), "page": t.get("page", ""), "open": cur if cur in by else "",
                     "none": cur == "NONE", "source": key.get("source", ""), "read_mode": key.get("read_mode", "")}
    return out


def station_key_for_screen(groups_path: str, ref: list[dict]) -> dict | None:
    """Clé des types de stations du guide (lot G134), fichier voisin de celui des groupes (« …-cle-stations.json »), telle
    que relevée ; nom latin des espèces citées quand il est retrouvé sans ambiguïté. Aucune réponse n'est donnée par
    l'application : le rédacteur répond à chaque question."""
    p = groups_path.replace("-groupes-indicateurs.json", "-cle-stations.json")
    if p == groups_path or not os.path.exists(p):
        return None
    with open(p, encoding="utf-8") as fh:
        key = json.load(fh)
    sp = lambda n: {"name": n, "latin": (find(n, ref) or {}).get("latin", "")}   # noqa: E731
    lists = {k: dict(v, species=[sp(n) for n in v.get("species", [])]) for k, v in (key.get("lists") or {}).items()}
    steps = [dict(x, species=[sp(n) for n in x.get("species", [])]) for x in key.get("steps", [])]
    return dict(key, lists=lists, steps=steps)


def key_for_screen(key: dict | None, ref: list[dict]) -> dict | None:
    """Lot G76 : clé des niveaux trophiques du guide (telle que relevée), avec le nom latin de chaque espèce des groupes de
    la clé quand il est retrouvé sans ambiguïté (pour reconnaître l'espèce notée sous un autre nom)."""
    if not key:
        return None
    gr = {k: {"label": v.get("label", ""), "species": [{"name": n, "latin": (find(n, ref) or {}).get("latin", "")}
                                                        for n in v.get("species", [])]}
          for k, v in key.get("groups", {}).items()}
    return dict(key, groups=gr)


def key_counts(key: dict | None, records: list[dict], ref: list[dict] | None = None) -> list[dict]:
    """Lot G76 : pour chaque question de la clé, espèces notées des groupes cités et condition de flore telle qu'écrite
    dans le guide (« au moins n », « pas d'espèce de… »). L'humus et le recouvrement ne sont pas évalués : la réponse à la
    question reste celle du rédacteur."""
    if not key:
        return []
    ks = key_for_screen(key, ref or [])["groups"]
    noted = {fold(r["species"]) for r in records} | {fold(binomial(r.get("ref") or "")) for r in records} - {""}

    def hits(g: str) -> list[str]:
        return [x["name"] for x in ks.get(g, {}).get("species", [])
                if fold(x["name"]) in noted or (x["latin"] and fold(binomial(x["latin"])) in noted)]
    out = []
    for st in key.get("steps", []):
        fl = st.get("flora") or {}
        sp = [n for g in fl.get("groups", []) for n in hits(g)]
        bad = [n for g in fl.get("none_of", []) for n in hits(g)]
        out.append({"id": st["id"], "text": st["text"], "species": sp, "excluded": bad,
                    "flora_met": len(sp) >= fl.get("min", 1) and not bad})
    return out


if __name__ == "__main__":
    sys.exit(main())
