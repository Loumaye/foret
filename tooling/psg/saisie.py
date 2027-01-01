"""Écrans de saisie du PSG (lots G9a et G16) : serveur local, bibliothèque standard seulement.

Le serveur écoute uniquement sur 127.0.0.1. Il lit la fiche de saisie (psg_form.py), affiche les itinéraires, les coupes et
les travaux, relance à chaque modification les contrôles du brouillon (build_psg_docx.srgs_checks, mêmes règles validées)
et enregistre une NOUVELLE version de la fiche : jamais d'écrasement. Les réponses des rubriques et les stations sont
recopiées telles quelles (leur saisie à l'écran est un lot ultérieur), comme la feuille « Vérification guide ». Les
observations de terrain (feuilles « Flore » et « Sol », lot G12) se saisissent à l'écran ; leurs lignes illisibles (unité
inconnue, date, nombre) sont signalées avec les mêmes contrôles que le brouillon.

Usage (racine du dépôt) :
    python tooling/psg/saisie.py --config data/combes/psg-2026-12-10/saisie.json
Configuration (JSON, chemins relatifs à la racine du dépôt) :
    {"form": "…/Fiche_saisie_….xlsx", "manifest": "…/manifest.json",
     "build": {"--reconstruction": "…", "--inventory": "…", "--regles-srgs": "…", …}}
« build » reprend les options de build_psg_docx.py ; --reconstruction et --regles-srgs sont obligatoires (contrôles).

Lot G16 (poste de travail) : tableau de bord (état des rubriques lu dans le manifeste du brouillon le plus récent, ce qui
manque et qui doit agir, validations écrites dans les fichiers), rubriques (réponses et stations saisies à l'écran) et
documents (brouillon, tableaux du CNPF, fiche de terrain : produits pour la fiche enregistrée, jamais écrasés). Clés de
configuration facultatives :
    "manifest_form": fiche dont le brouillon du manifeste « manifest » a été produit (sinon : fiche source inconnue) ;
    "documents": {"tableaux": {"--modele": …, "--repartition": …}, "terrain": {"--especes": …, "--prediag": …},
                  "anciens": [documents déjà produits hors du dossier de la fiche, montrés dans l'historique]}.
L'écran n'écrit aucune validation : il montre celles que les fichiers portent.

Lot G18 (relevé de terrain) : écran « Relevé de terrain » par unité, qui écrit les lignes de la feuille « Flore » : liste à
cocher (groupes indicateurs du guide de l'Autunois, végétation concurrente de l'ancien PSG) et recherche dans la liste de
référence (flore_ref.py, noms lus par l'assistant dans data/, non vérifiés). Clé facultative "flore" : chemins de
flore_ref.DEFAULTS à remplacer. Sans ces fichiers, l'écran garde la saisie libre. Le module flore n'est pas terminé.

Lot G20 (propositions de peuplements) : clé facultative "peuplements_propositions" (par défaut
propositions-peuplements.json à côté de la configuration) : propositions de description des types écrites par
l'assistant d'après l'ancien PSG, montrées sous chaque case de l'écran Peuplements et reprises seulement au clic.

Lot G22 (vérification du relevé du guide) : la rubrique 5.5 montre, pour chaque unité stationnelle attribuée, le relevé du
guide (lecture IA) ; le rédacteur le compare à son guide et marque « oui » (conforme) ou « non » avec la correction, écrit
dans la feuille « Vérification guide ». Seules les unités attribuées sont à vérifier (même règle que le brouillon).
"""
from __future__ import annotations

import datetime
import argparse
import html
import json
import os
import re
import secrets
import threading
import subprocess
import sys
import tempfile
import time
from http.server import BaseHTTPRequestHandler, HTTPServer, ThreadingHTTPServer

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import coherence as coh  # noqa: E402
import flore_ref as fref  # noqa: E402
import propositions as pr  # noqa: E402
import psg_form as f  # noqa: E402
import terrain as tr  # noqa: E402
import nomenclature as nm  # noqa: E402
import regions as rg  # noqa: E402
import nouveau as nv  # noqa: E402
import plan_inventaire as pi  # noqa: E402
import reception  # noqa: E402
import redaction as rd  # noqa: E402
import correcteur  # noqa: E402
import auto_texte as at  # noqa: E402
import cbps  # noqa: E402
import corbeille as cb  # noqa: E402
from build_psg_docx import (LEAVES, RUBRICS, SOIL_NUMERIC, STAND_FIELDS, describe_stands, fr, guide_verification,  # noqa: E402
                            load_inventory, srgs_checks, validate_flora, validate_programme, validate_soil, validate_stations)

IT_FIELDS = [x for _, _, x in f.IT_COLS if x not in ("unit", "stand", "area")]
CUT_FIELDS = [x for _, _, x in f.CUT_COLS]
WORK_FIELDS = [x for _, _, x in f.WORK_COLS]
FL_FIELDS = [x for _, _, x in f.FL_COLS]
SO_FIELDS = [x for _, _, x in f.SO_COLS]
PE_FIELDS = [x for _, _, x in f.PE_COLS]
SH_FIELDS = [x for _, _, x in f.SH_COLS if x != "unit"]
SP_FIELDS = [x for _, _, x in f.SP_COLS]
PE_EDIT = [x for x in PE_FIELDS if x not in ("code", "label")]
VERSION_RE = re.compile(r"^(.*_v)(\d+)\.xlsx$", re.I)
ROW_RE = re.compile(r"^(Coupes|Travaux) (\d+)$")
MAX_BODY = 5_000_000
MAX_RELEVE = 80_000_000      # relevé du téléphone (lot G29) : photos comprises
RELEVE_FORMAT = "psg-terrain-releve/1"
RELEVE_ID = re.compile(r"^\d{4}-\d{2}-\d{2}-[a-z0-9]{4,20}$")
PHOTO_DATA = re.compile(r"^data:image/(jpeg|png);base64,([A-Za-z0-9+/=]+)$")
PAGE = os.path.join(HERE, "saisie.html")
HOME_IMG = {"/img/accueil-gestion.jpg": "accueil-gestion.jpg", "/img/accueil-psg.jpg": "accueil-psg.jpg"}
ST_FIELDS = ["station", "objective", "obs"]
OBJECTIVES = ["production ligneuse", "valeur patrimoniale"]
GV_OK = ("", "oui", "non")          # colonne « Vérifié » de la feuille « Vérification guide » (lot G22)
# Questions dont la réponse est une donnée personnelle : saisie par le propriétaire seulement, jamais par l'assistant.
PERSONAL = {"SIG-1", "1.1-1"}
CHAPTERS = [(i, t) for i, lvl, t in RUBRICS if lvl == 1 and i != "SIG"]
DOC_KINDS = {"brouillon": "Brouillon du PSG", "tableaux": "Tableaux du CNPF", "terrain": "Fiche de terrain",
             "notes": "Notes et sources du PSG (à ne pas déposer)"}         # lot G84
MAKE_TIMEOUT = 900


def update_toc(path: str) -> str:
    """Lot G86 : numéros de page du sommaire posés par Word (maj_sommaire.ps1), seulement sous Windows avec Word installé ;
    en cas d'échec le brouillon reste tel quel (sommaire sans numéros, F9 dans Word). Renvoie « ok » ou le motif."""
    if os.name != "nt" or os.environ.get("PSG_SANS_WORD"):
        return "Word non disponible sur ce système"
    try:
        p = subprocess.run(["powershell", "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", os.path.join(HERE, "maj_sommaire.ps1"),
                            "-Path", os.path.abspath(path)], capture_output=True, text=True, timeout=180)
        return "ok" if p.returncode == 0 else "Word : " + (p.stderr or p.stdout).strip()[-300:]
    except Exception as e:  # noqa: BLE001 — Word absent ou bloqué : le brouillon reste utilisable
        return f"Word : {e}"



def _fr(d) -> str:
    """« 2026-12-10 » (ou plus long) écrit 10/12/2026 ; tout autre texte est rendu tel quel."""
    m = re.match(r"(\d{4})-(\d\d)-(\d\d)", str(d or ""))
    return f"{m[3]}/{m[2]}/{m[1]}" if m else str(d or "")


def _pl(n: int, one: str, many: str = "") -> str:
    return f"{n} {(many or one + 's') if n > 1 else one}"


class InputError(Exception):
    """Erreur à montrer telle quelle à l'utilisateur."""


def latest_version(path: str) -> str:
    """Dernière version existante d'une fiche « …_vN.xlsx » (même préfixe, même dossier ; « fiche.xlsx » compte comme la
    version 1 de « fiche_vN.xlsx ») ; le chemin donné s'il n'y en a pas de plus récente."""
    d, name = os.path.split(path)
    m = VERSION_RE.match(name)
    prefix, best_n = (m.group(1), int(m.group(2))) if m else (name[:-5] + "_v", 1)
    best = path
    for n in os.listdir(d or "."):
        mm = VERSION_RE.match(n)
        if mm and mm.group(1).lower() == prefix.lower() and int(mm.group(2)) > best_n:
            best_n, best = int(mm.group(2)), os.path.join(d, n)
    return best


def next_version(path: str) -> str:
    """Premier nom « …_vN.xlsx » libre après la fiche donnée (« fiche.xlsx » donne « fiche_v2.xlsx » ou la suivante libre)."""
    d, name = os.path.split(path)
    m = VERSION_RE.match(name)
    stem, n = (m.group(1), int(m.group(2)) + 1) if m else (name[:-5] + "_v", 2)
    while os.path.exists(os.path.join(d, f"{stem}{n}.xlsx")):
        n += 1
    return os.path.join(d, f"{stem}{n}.xlsx")


def _clean(rec: dict, fields: list[str]) -> dict[str, str]:
    out = {}
    for x in fields:
        v = rec.get(x, "")
        if not isinstance(v, (str, int, float)) or isinstance(v, bool):
            raise InputError(f"valeur illisible pour « {x} »")
        out[x] = str(v).strip()
    return out


def _chapter_of() -> dict[str, str]:
    """Rubrique terminale → chapitre du formulaire (la page de signature compte avec le chapitre I)."""
    out, cur = {}, "I"
    for i, lvl, _ in RUBRICS:
        if lvl == 1 and i != "SIG":
            cur = i
        else:
            out[i] = cur
    out["SIG"] = "I"
    return out


CHAPTER_OF = _chapter_of()


def _ha(txt: str) -> float | None:
    """Surface écrite à la française (« 2,50 », « 2.5 ») ; None si illisible."""
    try:
        return float(str(txt).replace(" ", "").replace("\u00a0", "").replace(",", "."))
    except ValueError:
        return None


def _version_n(name: str) -> int:
    """Numéro de version d'un nom de fiche « …_vN.xlsx » (« fiche.xlsx » : 1)."""
    m = VERSION_RE.match(os.path.basename(name or ""))
    return int(m.group(2)) if m else 1


def _doc_kind(name: str) -> str | None:
    """Nature d'un document d'après son nom ; None pour un autre fichier."""
    low = name.lower()
    if ".en-cours-" in low or low.startswith("~$"):
        return None
    if low.endswith(".docx") and "_brouillon_notes" in low:   # lot G84 : fichier joint au brouillon (et ses copies)
        return "notes"
    if low.endswith(".docx") and "brouillon" in low:
        return "brouillon"
    if low.endswith((".xlsx", ".pdf")) and "tableaux_cnpf" in low:
        return "tableaux"
    if low.endswith(".docx") and "terrain" in low:
        return "terrain"
    return None


def _load_json(path: str | None) -> dict | None:
    if not path or not os.path.exists(path):
        return None
    return json.load(open(path, encoding="utf-8"))


def _fold(txt: str) -> str:
    """Comparaison de noms de strates sans casse ni accents (« chétif » = « chetif »)."""
    import unicodedata
    return "".join(c for c in unicodedata.normalize("NFD", txt) if not unicodedata.combining(c)).lower().strip()


def strata_hints(text: str, strata: list[str]) -> dict[str, str]:
    """{code du type : strate} lus dans la réponse 4.3-1 (« Nom de strate = T3 ; … ») quand le nom écrit est celui d'une
    strate de l'inventaire ; une simple aide à la saisie, montrée comme telle, jamais reprise sans clic."""
    by = {_fold(n): n for n in strata}
    out: dict[str, str] = {}
    for m in re.finditer(r"([^;:.]+?)\s*=\s*(T\d+)\b", text or ""):
        name = by.get(_fold(m.group(1)))
        if name and m.group(2) not in out:
            out[m.group(2)] = name
    return out


def map_shapes(path: str | None, codes: list[str], width: float = 1000.0) -> dict | None:
    """Écran Carte (lot G25) : contours des unités lus dans un GeoJSON en coordonnées projetées (mètres, Lambert-93 pour
    les Combes), propriété « unite ». Mis à l'échelle d'un cadre de `width` de large, nord en haut, sans autre
    transformation. Aucun contour inventé : unité absente du fichier -> listée dans « missing » ; unité du fichier inconnue
    du PSG -> « unknown », non dessinée. Fichier en degrés (longitude, latitude) : refusé avec motif."""
    if not path:
        return None
    g = json.load(open(path, encoding="utf-8"))
    polys: dict[str, list] = {}
    unknown = []
    for ft in g.get("features") or []:
        p, geom = ft.get("properties") or {}, ft.get("geometry") or {}
        code = str(p.get("unite") or p.get("unit") or "").strip()
        if geom.get("type") == "Polygon":
            parts = [geom["coordinates"]]
        elif geom.get("type") == "MultiPolygon":
            parts = geom["coordinates"]
        else:
            continue
        if code not in codes:
            unknown.append(code or "(sans nom)")
            continue
        polys.setdefault(code, []).extend(parts)
    pts = [(x, y) for parts in polys.values() for poly in parts for ring in poly for x, y, *_ in ring]
    base = {"source": os.path.basename(path), "unknown": sorted(set(unknown)),
            "missing": [c for c in codes if c not in polys]}
    if not pts:
        return dict(base, error="aucun contour d'unité du PSG dans le fichier", units={})
    if all(abs(x) <= 180 and abs(y) <= 90 for x, y in pts):
        return dict(base, error="coordonnées en degrés : il faut un fichier en coordonnées projetées (mètres, "
                                "Lambert-93)", units={})
    x0, x1 = min(x for x, _ in pts), max(x for x, _ in pts)
    y0, y1 = min(y for _, y in pts), max(y for _, y in pts)
    k = width / max(x1 - x0, 1e-9)
    out = {}
    for code, parts in polys.items():
        d, best = [], (0.0, 0.0, 0.0)
        for poly in parts:
            for ring in poly:
                d.append("M" + "L".join(f"{(x - x0) * k:.1f},{(y1 - y) * k:.1f}" for x, y, *_ in ring) + "Z")
            ring = [((x - x0) * k, (y1 - y) * k) for x, y, *_ in poly[0]]
            a = cx = cy = 0.0
            for (xa, ya), (xb, yb) in zip(ring, ring[1:] + ring[:1]):
                c = xa * yb - xb * ya
                a, cx, cy = a + c, cx + (xa + xb) * c, cy + (ya + yb) * c
            if abs(a) > abs(best[0]):                      # étiquette au centre de la plus grande partie
                best = (a, cx / (3 * a), cy / (3 * a))
        out[code] = {"d": "".join(d), "x": round(best[1], 1), "y": round(best[2], 1)}
    return dict(base, w=round(width, 1), h=round((y1 - y0) * k, 1), units=out, origin=[x0, y1], k=k,
                fonds=[[key, v[3], v[4]] for key, v in FONDS.items()] if 1e5 < x0 < 1.3e6 and 6e6 < y1 < 7.2e6 else [])


# Fonds de carte (lot G26) : images WMS de la Géoplateforme IGN demandées directement en Lambert-93 (EPSG:2154), donc
# calées sur les contours sans aucune conversion. Grille de tuiles propre à l'appli : niveau z = 2^z mètres par pixel,
# tuiles de 256 px alignées sur l'origine du Lambert-93 ; chaque tuile téléchargée est gardée sur le PC (dossier cache).
FOND_WMS = "https://data.geopf.fr/wms-r/wms"
FOND_TILE = 256
FONDS = {   # clé : (couche WMS, style, format, libellé, source affichée)
    "ortho": ("ORTHOIMAGERY.ORTHOPHOTOS", "", "image/jpeg", "Photo aérienne", "IGN, photographies aériennes"),
    "irc": ("ORTHOIMAGERY.ORTHOPHOTOS.IRC", "", "image/jpeg", "Infrarouge", "IGN, BD ORTHO® IRC (infrarouge fausses couleurs)"),
    "plan": ("GEOGRAPHICALGRIDSYSTEMS.PLANIGNV2", "", "image/jpeg", "Plan IGN", "IGN, Plan IGN"),
    "relief": ("IGNF_LIDAR-HD_MNT_ELEVATION.ELEVATIONGRIDCOVERAGE.SHADOW", "normal", "image/png", "Relief LiDAR",
               "IGN, LiDAR HD, estompage du modèle numérique de terrain"),
    "mnh": ("IGNF_LIDAR-HD_MNH_ELEVATION.ELEVATIONGRIDCOVERAGE.LAMB93", "hypso_mnh", "image/png", "Hauteur des arbres",
            "IGN, LiDAR HD, modèle numérique de hauteur en teinte hypsométrique (aucune échelle de couleurs fournie par l'IGN)"),
    "cadastre": ("CADASTRALPARCELS.PARCELLAIRE_EXPRESS", "", "image/png", "Cadastre", "IGN, Parcellaire Express (PCI)"),
    "etatmajor": ("GEOGRAPHICALGRIDSYSTEMS.ETATMAJOR40", "", "image/jpeg", "État-major 1820-1866", "IGN, carte de l'état-major (1820-1866)"),
}


def fond_bbox(z: int, tx: int, ty: int) -> tuple[float, float, float, float]:
    """Emprise Lambert-93 (xmin, ymin, xmax, ymax) de la tuile (tx, ty) du niveau z ; ty compté vers le nord."""
    side = FOND_TILE * 2.0 ** z
    return tx * side, ty * side, (tx + 1) * side, (ty + 1) * side


def fond_tile(kind: str, z: int, tx: int, ty: int, cache: str, fetch=None) -> tuple[bytes, str]:
    """Image d'une tuile de fond, depuis le cache ou la Géoplateforme (une seule fois). Refus des valeurs hors bornes."""
    if kind not in FONDS:
        raise ValueError(f"fond inconnu : {kind}")
    if not (-3 <= z <= 7):
        raise ValueError("niveau de zoom hors bornes")
    layer, style, fmt, _, _ = FONDS[kind]
    x0, y0, x1, y1 = fond_bbox(z, tx, ty)
    if not (0 <= x0 <= 1_400_000 and 6_000_000 <= y0 <= 7_200_000):   # emprise de la France métropolitaine en Lambert-93
        raise ValueError("tuile hors de la France métropolitaine")
    ext = "png" if fmt.endswith("png") else "jpg"
    path = os.path.join(cache, kind, str(z), f"{tx}_{ty}.{ext}")
    if os.path.exists(path):
        return open(path, "rb").read(), fmt
    import urllib.parse
    q = urllib.parse.urlencode({"SERVICE": "WMS", "REQUEST": "GetMap", "VERSION": "1.3.0", "LAYERS": layer, "STYLES": style,
                                "CRS": "EPSG:2154", "BBOX": f"{x0},{y0},{x1},{y1}", "WIDTH": FOND_TILE, "HEIGHT": FOND_TILE,
                                "FORMAT": fmt, "TRANSPARENT": "TRUE" if ext == "png" else "FALSE"})
    url = FOND_WMS + "?" + q
    try:
        data, ctype = (fetch or _fetch)(url)
    except OSError:                                   # la Géoplateforme laisse parfois une demande sans réponse : un second essai
        data, ctype = (fetch or _fetch)(url)
    if not ctype.startswith("image/"):
        raise OSError("la Géoplateforme n'a pas renvoyé d'image : " + data[:200].decode("utf-8", "replace"))
    os.makedirs(os.path.dirname(path), exist_ok=True)
    tmp = f"{path}.{threading.get_ident()}.part"      # écriture complète puis renommage : deux demandes à la fois sans dégât
    with open(tmp, "wb") as fh:
        fh.write(data)
    os.replace(tmp, path)
    return data, ctype


def _fetch(url: str) -> tuple[bytes, str]:
    import urllib.request
    req = urllib.request.Request(url, headers={"User-Agent": "appli-psg/1.0"})
    with urllib.request.urlopen(req, timeout=8) as r:
        return r.read(), r.headers.get("Content-Type", "")


def _tuple_item(t: tuple, source: str) -> dict:
    where = str(t[0])
    m = ROW_RE.match(where)
    item = {"source": source, "text": t[1]}
    item.update({"row": where} if m else {"unit": where})
    if len(t) > 2:
        item.update({"rule": t[2], "page": t[3]})
    return item


_FILLER = {"de", "des", "du", "d", "la", "le", "les", "l", "et", "plus", "naturel", "naturelle", "nat", "en", "sur", "a"}


def _work_words(nature: str) -> frozenset:
    import unicodedata
    t = "".join(ch for ch in unicodedata.normalize("NFD", nature.lower()) if unicodedata.category(ch) != "Mn")
    return frozenset(w.rstrip("sx") for w in re.findall(r"[a-z]+", t) if w not in _FILLER and len(w) > 1)


def work_doubles(rows: list[dict]) -> list[tuple[str, str]]:
    """Lot G67 : travaux probablement saisis deux fois (même unité, même année, et les mots de l'un sont tous dans l'autre,
    par exemple « Dégagement » et « Dégagement de plantation »). Un signalement par ligne la plus générale ; rien n'est supprimé."""
    ws = [r for r in rows if r.get("work")]
    hits: dict[str, list[str]] = {}
    by: dict[str, dict] = {}
    for i, a in enumerate(ws):
        for b in ws[i + 1:]:
            if a["unit"] != b["unit"] or a["year"] != b["year"]:
                continue
            wa, wb = _work_words(a["work"]), _work_words(b["work"])
            if not (wa and wb and (wa <= wb or wb <= wa)):
                continue
            gen, other = (a, b) if (len(wa) < len(wb)) else (b, a)
            by[gen["row"]] = gen
            hits.setdefault(gen["row"], []).append(f"« {other['work'].strip()} » ({other['row']})")
    return [(r, f"{by[r]['unit']} {by[r]['year']} : « {by[r]['work'].strip()} » fait peut-être double emploi avec "
                f"{' et '.join(v)}, même unité, même année") for r, v in hits.items()]



def word_lock(path: str) -> bool:
    """Lot G112 : Word pose « ~$ » + le nom privé de ses deux premières lettres (noms longs) ou « ~$ » + le nom : le
    document est ouvert. Simple présence de fichier, rien n'est lu."""
    d, n = os.path.split(os.path.abspath(path))
    return any(os.path.exists(os.path.join(d, "~$" + x)) for x in (n[2:], n[1:], n))

class Session:
    """Données d'une forêt : configuration, fiche courante, contrôles."""

    def __init__(self, form: str, manifest: str, build: dict[str, str], documents: dict | None = None,
                 manifest_form: str | None = None, flore: dict | None = None, pe_props: str | None = None,
                 carte: str | None = None):
        for k in ("--reconstruction", "--regles-srgs"):
            if not build.get(k):
                raise SystemExit(f"configuration : « build » doit donner {k}")
        self.build_args = build
        self.manifest_path, self.manifest_form = manifest, manifest_form
        self.docs_cfg = documents or {}
        self.guide = _load_json(build.get("--station-guide"))
        if self.guide is not None:          # même empreinte que le brouillon (build_psg_docx.main) : vérification comparable
            import hashlib
            self.guide["releve_sha256"] = hashlib.sha256(open(build["--station-guide"], "rb").read()).hexdigest()
        self.doc_index: list[str] = []
        self.recon = json.load(open(build["--reconstruction"], encoding="utf-8"))
        self.rules = rg.effective_rules(pr.load_rules(build["--regles-srgs"]),      # lot G185 : hors BFC, aucune règle
                                        self.recon["property"].get("department_code", ""))
        self.man = json.load(open(manifest, encoding="utf-8"))
        prop = self.recon["property"]
        self.start, self.end = int(prop["psg_start"][:4]), int(prop["psg_end"][:4])
        self.units = self.recon["units"]
        self.codes = [u["code"] for u in self.units]
        self.type_codes = sorted({u["stand_type_code"] for u in self.units if u.get("stand_type_code")},
                                 key=lambda c: (int(c[1:]) if re.fullmatch(r"T\d+", c) else 999, c))
        self.inv = load_inventory(build["--inventory"]) if build.get("--inventory") else None
        self.heights = _load_json(build.get("--hauteurs"))
        self.produced: set[str] = set()
        if build.get("--groupes-indicateurs") and not (flore or {}).get("groupes"):   # G75 : groupes du guide de la forêt
            flore = dict(flore or {}, groupes=build["--groupes-indicateurs"])
        self.flore = self.flore_screen(flore)
        self.pe_props = self.stand_proposals(pe_props)
        self.carte = map_shapes(carte, self.codes)
        self.carte_path = carte
        self.fonds_cache = os.path.join(os.path.dirname(os.path.abspath(form)), "fonds-carte")
        self.load(latest_version(form))

    def stand_proposals(self, path: str | None) -> dict:
        """Propositions de description des types (lot G20), écrites par l'assistant à partir d'un document sourcé (ancien
        PSG) : montrées à côté des cases, reprises seulement au clic du rédacteur. Fichier absent : {}. Fichier mal formé
        (type ou case inconnus, texte vide) : refus, rien n'est montré à moitié."""
        d = _load_json(path) if path else None
        if not d:
            return {}
        cases = [x for x in PE_EDIT if x not in ("stratum", "sources")]
        types = {}
        for code, fields in (d.get("types") or {}).items():
            if code not in self.type_codes:
                raise SystemExit(f"propositions de peuplements : type « {code} » inconnu")
            for k, v in fields.items():
                if k not in cases or not isinstance(v, dict) or not str(v.get("t") or "").strip():
                    raise SystemExit(f"propositions de peuplements : case « {k} » du type {code} inconnue ou vide")
            types[code] = {k: {"t": str(v["t"]).strip(), "p": str(v.get("p") or "")} for k, v in fields.items()}
        return {"types": types, "source": d.get("source", ""), "read_mode": d.get("read_mode", ""),
                "verified": bool(d.get("verified_by_user")), "note": d.get("note", "")}

    def load(self, form: str) -> None:
        self.form = form
        self.answers = f.read_answers(form)
        self.redaction = f.read_redaction(form)
        self.stations = f.read_stations(form) or {}
        it = f.read_itineraries(form) or {}
        known = {c.upper(): c for c in self.codes}
        self.itins = {c: {x: "" for x in IT_FIELDS} for c in self.codes}
        for k, rec in it.items():
            c = known.get(k.strip().upper())
            if c is None:
                raise SystemExit(f"fiche {os.path.basename(form)} : unité « {k} » de la feuille Itinéraires inconnue")
            self.itins[c] = _clean(rec, IT_FIELDS)
        prog = f.read_programme(form) or []
        self.cuts = [_clean(r, CUT_FIELDS) for r in prog if r.get("cut") or r.get("cut_ha")]
        self.works = [_clean(r, WORK_FIELDS) for r in prog if r.get("work") or r.get("work_ha")]
        self.flora = [_clean(r, FL_FIELDS) for r in (f.read_flora(form) or [])]
        self.soil = [_clean(r, SO_FIELDS) for r in (f.read_soil(form) or [])]
        self.gcheck = f.read_guide_check(form)
        known_u = {c.upper(): c for c in self.codes}
        self.wishes = {}
        for k, rec in f.read_wishes(form).items():          # lot G59
            c = known_u.get(k.strip().upper())
            if c is None:
                raise SystemExit(f"fiche {os.path.basename(form)} : unité « {k} » de la feuille Souhaits inconnue")
            self.wishes[c] = _clean(rec, SH_FIELDS)
        self.wish_lines = []
        for rec in f.read_wish_lines(form):                  # lot G60
            c = known_u.get(rec["unit"].strip().upper())
            if c is None:
                raise SystemExit(f"fiche {os.path.basename(form)} : unité « {rec['unit']} » de la feuille Souhaits programme inconnue")
            self.wish_lines.append(dict(_clean(rec, SP_FIELDS), unit=c))
        self.stands = {}
        for code, rec in (f.read_stands(form) or {}).items():
            if code not in self.type_codes:
                raise SystemExit(f"fiche {os.path.basename(form)} : type « {code} » de la feuille Peuplements inconnu")
            self.stands[code] = _clean(rec, PE_FIELDS)

    def flore_screen(self, cfg: dict | None) -> dict:
        """Données de l'écran « Relevé de terrain » : liste de référence et liste à cocher (flore_ref), plus la végétation
        concurrente citée par l'ancien PSG (liste de --especes dont la source le dit) et, par unité, les questions de flore
        du pré-diagnostic (--prediag), montrées telles quelles."""
        ref = fref.load_reference(cfg)
        data = fref.screen_data(cfg, ref)
        terrain = self.docs_cfg.get("terrain") or {}
        extra = []
        for x in (_load_json(terrain.get("--especes")) or {}).get("lists", []):
            if "végétation concurrente" in (x.get("source") or "").lower() and x.get("names"):
                extra.append({"n": None, "label": "végétation concurrente citée par l'ancien PSG", "source": x["source"],
                              "species": [{"name": n, "frequent": False, "latin": (fref.find(n, ref) or {}).get("latin", "")}
                                          for n in x["names"]]})
        data["groups"] += extra
        pd = (_load_json(terrain.get("--prediag")) or {}).get("propositions", {}).get("units", {})
        data["hints"] = {u: [t for t in (v.get("observe") or []) if "flore" in t.lower()] for u, v in pd.items()}
        data["hints"] = {u: t for u, t in data["hints"].items() if t}
        # aide au choix de la station (G19) : unités du guide possibles / probables et observations, telles qu'écrites
        data["prediag"] = {u: {"possible": [str(x) for x in v.get("possible") or []],
                               "probable": [str(x) for x in v.get("probable") or []],
                               "priority": v.get("priority") or "", "observe": list(v.get("observe") or [])}
                           for u, v in pd.items() if v.get("possible") or v.get("observe")}
        pj = terrain.get("--prediag")
        data["prediag_file"] = os.path.basename(pj) if pj and os.path.exists(os.path.join(os.path.dirname(pj), "propositions.json")) else ""
        return data

    # --- lecture -------------------------------------------------------------------------------------------------------
    def state(self) -> dict:
        m = self.rules.get("matrix") or {}
        parcels = [{"code": p["code"], "area": p["area_declared_ha"]} for p in self.recon.get("forest_parcels", [])]
        return {
            "property": self.recon["property"]["name"], "period": [self.start, self.end], "form": os.path.basename(self.form),
            "folder": os.path.dirname(os.path.abspath(self.form)), "can_build": True,
            "units": [{"code": u["code"], "fp": u.get("fp") or "", "stand": u.get("stand_type_label") or "",
                       "area": u["area_declared_ha"], "area_fr": fr(u["area_declared_ha"], 2)} for u in self.units],
            "parcels": parcels,
            "drawn": [{"label": c.get("number") or "", "section": c.get("declared_section") or "", "numero": c.get("declared_number") or "",
                       "lieu_dit": c.get("lieu_dit") or ""} for c in self.recon.get("cadastral", []) if not c.get("section")],   # lot G112
            "itineraries": self.itins, "wishes": self.wishes, "wish_lines": self.wish_lines, "cuts": self.cuts, "works": self.works, "flora": self.flora, "soil": self.soil,
            "lists": {"cut": f.CUT_TYPES, "work": f.WORK_TYPES, "classe": f.IT_CLASSES, "itineraire": [] if self.rules.get("covered") is False else self.rules.get("itineraires") or f.IT_ITINERARIES,
                      "groupe": self.rules.get("groupes") or f.IT_GROUPS, "traitement": rg.traitements(self.rules), "layer": f.FL_LAYERS, "abundance": f.FL_ABUNDANCE,
                      "objective": f.SH_OBJECTIVES, "sp_kind": f.SP_KINDS, "when": f.SH_WHEN, "topo": f.SO_TOPO, "aspect": f.SO_ASPECT, "stop": f.SO_STOP, "stones": f.SO_STONES, "hcl": f.SO_HCL},
            "cols": {"flora": [[h, x] for h, _, x in f.FL_COLS], "soil": [[h, x] for h, _, x in f.SO_COLS]},
            "guide_check": bool(self.gcheck), "gcheck": self.gcheck_block(),
            "region_missing": self.rules.get("missing", ""),
            # lot G186 : règles d'une autre région, relevées par l'application et non relues par le propriétaire
            "rules_words": rg.words(self.rules)["vous"] if self.rules.get("applied") else "",
            "matrix_note": ("Ce schéma ne donne pas de matrice des itinéraires : aucun avis ici. Règles relevées par l'application, "
                            "non relues par vous.") if self.rules.get("applied") and not (self.rules.get("matrix") or {}).get("itineraries") else "",
            "matrix": m.get("itineraries", {}) if m.get("status") == "validated" else {},
            "checks": self.check(self.itins, self.cuts, self.works, self.flora, self.soil, self.stations),
            "answers": self.answers, "redaction": self.redaction, "stations": self.station_block(), "rubriques": self.rubriques(),
            "dashboard": self.dashboard(), "documents": self.documents(), "peuplements": self.peuplements(),
            "flore": self.flore, "carte": self.carte, "equipements": read_equipments(self.equip_path()), "eq_types": EQ_TYPES,
            "nouveau": bool(getattr(self, "created_in_app", False)),
            "inv": {"species": [x for x in tr.INV_SPECIES if x.strip(". ")], "classes": tr.INV_CLASSES, "radius": tr.PLOT_RADIUS_M},
        }

    def parse(self, body: dict) -> tuple[dict, list, list, list | None, list | None]:
        if not isinstance(body, dict):
            raise InputError("requête illisible")
        it_in, cuts_in, works_in = body.get("itineraries", {}), body.get("cuts", []), body.get("works", [])
        if not isinstance(it_in, dict) or not isinstance(cuts_in, list) or not isinstance(works_in, list):
            raise InputError("requête illisible")
        unknown = sorted(set(it_in) - set(self.codes))
        if unknown:
            raise InputError(f"unité inconnue dans les itinéraires : {', '.join(unknown)}")
        itins = {c: _clean(it_in.get(c) or {}, IT_FIELDS) for c in self.codes}
        cuts = [_clean(r, CUT_FIELDS) for r in cuts_in if isinstance(r, dict)]
        works = [_clean(r, WORK_FIELDS) for r in works_in if isinstance(r, dict)]
        if len(cuts) != len(cuts_in) or len(works) != len(works_in):
            raise InputError("ligne de programme illisible")
        obs = []
        for key, fields in (("flora", FL_FIELDS), ("soil", SO_FIELDS)):
            raw = body.get(key)
            if raw is None:
                obs.append(None)               # non transmis : la fiche garde ses lignes
                continue
            if not isinstance(raw, list) or not all(isinstance(r, dict) for r in raw):
                raise InputError("observations de terrain illisibles")
            obs.append([_clean(r, fields) for r in raw])
        return itins, cuts, works, obs[0], obs[1]

    def check_base(self, body: dict) -> None:
        """Lot G99 (14/12/2026 : une page ouverte sur la v44 a enregistré les v48 à v52 par-dessus les v45 à v47) : une page
        qui envoie la version de la fiche qu'elle a chargée (`base`) ne peut enregistrer que si c'est toujours la fiche
        en cours ; sinon rien n'est écrit."""
        base = body.get("base") if isinstance(body, dict) else None
        cur = os.path.basename(self.form)
        if isinstance(base, str) and base and base != cur:
            raise InputError(f"cette page affiche la fiche {base}, mais la fiche a été enregistrée depuis en {cur} (depuis une "
                             "autre page ou un autre onglet) : pour ne rien écraser, l'enregistrement est refusé. Rechargez la "
                             "page (F5), puis refaites vos dernières modifications.")

    def parse_extra(self, body: dict) -> dict:
        """Réponses des rubriques et stations envoyées par l'écran (lot G16) ; absentes : la fiche garde les siennes."""
        out: dict = {}
        raw = body.get("answers") if isinstance(body, dict) else None
        if raw is not None:
            if not isinstance(raw, dict):
                raise InputError("réponses illisibles")
            unknown = sorted(set(raw) - set(self.man["questions"]))
            if unknown:
                raise InputError(f"question inconnue : {', '.join(unknown)}")
            ans = {}
            for k, v in raw.items():
                if not isinstance(v, str):
                    raise InputError(f"réponse illisible pour {k}")
                if v.strip():
                    ans[k] = v.strip().replace("\r\n", "\n")
            out["answers"] = ans
        raw = body.get("redaction") if isinstance(body, dict) else None
        if raw is not None:                    # lot G49 : mode de chaque réponse dans le PSG, texte corrigé
            if not isinstance(raw, dict):
                raise InputError("modes de rédaction illisibles")
            unknown = sorted(set(raw) - set(self.man["questions"]))
            if unknown:
                raise InputError(f"question inconnue : {', '.join(unknown)}")
            red = {}
            for k, v in raw.items():
                if not isinstance(v, dict) or v.get("mode", "automatique") not in rd.MODES or not isinstance(v.get("text", ""), str):
                    raise InputError(f"mode de rédaction illisible pour {k}")
                mode, txt = v.get("mode") or "automatique", (v.get("text") or "").strip().replace("\r\n", "\n")
                if mode == "corrigé" and not txt:
                    raise InputError(f"texte corrigé vide pour {k} : revenez au mode automatique ou écrivez le texte")
                if mode != "automatique":
                    red[k] = {"mode": mode, "text": txt if mode == "corrigé" else ""}
            out["redaction"] = red
        raw = body.get("stations") if isinstance(body, dict) else None
        if raw is not None:
            if not isinstance(raw, dict):
                raise InputError("stations illisibles")
            known = {u["code"] for u in self.man["units_list"]}
            unknown = sorted(set(raw) - known)
            if unknown:
                raise InputError(f"unité inconnue dans les stations : {', '.join(unknown)}")
            st = {}
            for c, rec in raw.items():
                if not isinstance(rec, dict):
                    raise InputError(f"station illisible pour {c}")
                v = _clean(rec, ST_FIELDS)
                if any(v.values()):
                    st[c] = v
            out["stations"] = st
        raw = body.get("wishes") if isinstance(body, dict) else None
        if raw is not None:                                  # lot G59
            if not isinstance(raw, dict):
                raise InputError("souhaits illisibles")
            unknown = sorted(set(raw) - set(self.codes))
            if unknown:
                raise InputError(f"unité inconnue dans les souhaits : {', '.join(unknown)}")
            wi = {}
            for c in self.codes:
                if not isinstance(raw.get(c, {}), dict):
                    raise InputError(f"souhaits illisibles pour {c}")
                v = _clean(raw.get(c) or {}, SH_FIELDS)
                if any(v.values()):
                    wi[c] = v
            out["wishes"] = wi
        raw = body.get("wish_lines") if isinstance(body, dict) else None
        if raw is not None:                                  # lot G60
            if not isinstance(raw, list) or not all(isinstance(r, dict) for r in raw):
                raise InputError("lignes de souhaits illisibles")
            wl = [_clean(r, SP_FIELDS) for r in raw]
            wl = [r for r in wl if r["nature"]]      # ligne commencée sans nature : ignorée, pas une erreur (lot G61)
            bad = sorted({r["unit"] for r in wl if r["unit"] not in self.codes})
            if bad:
                raise InputError(f"unité inconnue dans les coupes et travaux souhaités : {', '.join(bad)}")
            nk = [i for i, r in enumerate(wl, 1) if r["kind"] not in f.SP_KINDS]
            if nk:
                raise InputError(f"coupes et travaux souhaités : choisir « coupe » ou « travaux » et une nature (ligne {nk[0]})")
            out["wish_lines"] = wl
        raw = body.get("stands") if isinstance(body, dict) else None
        if raw is not None:
            if not isinstance(raw, dict):
                raise InputError("peuplements illisibles")
            unknown = sorted(set(raw) - set(self.type_codes))
            if unknown:
                raise InputError(f"type de peuplement inconnu : {', '.join(unknown)}")
            strata = set((self.inv or {}).get("strata", {}))
            labels = {u["stand_type_code"]: u.get("stand_type_label") or "" for u in self.units}
            pe = {}
            for c in self.type_codes:            # ordre des types de la forêt
                if c not in raw:
                    continue
                if not isinstance(raw[c], dict):
                    raise InputError(f"description illisible pour {c}")
                v = _clean(raw[c], PE_EDIT)
                if v["stratum"] and v["stratum"] not in strata:
                    raise InputError(f"{c} : strate « {v['stratum']} » absente de l'inventaire")
                if any(v.values()):
                    pe[c] = {"code": c, "label": labels.get(c, ""), **v}
            out["stands"] = pe
        raw = body.get("gcheck") if isinstance(body, dict) else None
        if raw is not None:
            if not isinstance(raw, dict) or not self.gcheck:
                raise InputError("vérification du guide illisible")
            known = {r["unit"] for r in self.gcheck["table"]}
            unknown = sorted(set(raw) - known)
            if unknown:
                raise InputError(f"unité stationnelle inconnue dans la vérification : {', '.join(unknown)}")
            gv = {}
            for u, rec in raw.items():
                if not isinstance(rec, dict) or not all(isinstance(rec.get(k, ""), str) for k in ("ok", "fix")):
                    raise InputError(f"vérification illisible pour l'unité stationnelle {u}")
                ok, fix = rec.get("ok", "").strip().lower(), rec.get("fix", "").strip()
                if ok not in GV_OK:
                    raise InputError(f"unité stationnelle {u} : « {rec.get('ok')} » (oui, non ou vide)")
                gv[u] = {"ok": ok, "fix": fix}
            out["gcheck"] = gv
        return out

    # --- contrôles -----------------------------------------------------------------------------------------------------
    def check(self, itins: dict, cuts: list, works: list, flora: list | None = None, soil: list | None = None,
              stations: dict | None = None, wishes: dict | None = None, wish_lines: list | None = None) -> dict:
        """Mêmes calculs que le brouillon. Les lignes sont numérotées comme à l'écran (« Coupes 3 », « Travaux 12 ») ;
        une ligne entièrement vide est ignorée, comme dans la fiche."""
        rows = [dict(r, row=f"Coupes {i}") for i, r in enumerate(cuts, 1) if any(r.values())]
        rows += [dict(r, row=f"Travaux {i}") for i, r in enumerate(works, 1) if any(r.values())]
        ok, bad = validate_programme(rows, self.recon, self.start, self.end)
        plan = {c: v for c, v in itins.items() if any(v.get(x) for x in IT_FIELDS)}
        wsh = self.wishes if wishes is None else wishes
        k = srgs_checks(self.rules, plan, self.units, ok, self.start, self.end,
                        rotations={u: (w or {}).get("rotation", "") for u, w in (wsh or {}).items()})
        res, wk = k["res"], k["wk"]
        alerts = ([_tuple_item(t, "itinéraires") for t in res["alerts"]] + [_tuple_item(t, "coupes saisies") for t in k["checks"]]
                  + [_tuple_item(t, "rotations") for t in k["cov"]] + [_tuple_item(t, "travaux") for t in wk["alerts"]]
                  + [_tuple_item(t, "doublon possible") for t in work_doubles(ok)])
        cut_rows = [r for r in ok if r["cut"]]
        chosen = f.decided_units(self.wishes if wishes is None else wishes, self.wish_lines if wish_lines is None else wish_lines)
        props = []
        for p in res["proposals"]:
            lo, hi = p["window"]
            parcel = k["parcel_of"].get(p["unit"])
            hit = [r["row"] for r in cut_rows if r["unit"] in (p["unit"], parcel) and min(lo, p["year"]) <= r["year"] <= max(hi, p["year"])]
            props.append({x: p[x] for x in ("unit", "year", "window", "late", "overdue", "nature", "rate_max_pct", "rate_strict",
                                             "rule", "page", "itineraire", "last_max")} | {"covered_by": hit,
                                                                                            "wished": chosen.get(p["unit"]) or chosen.get(parcel) or ""})
        fl = [dict(r, row=f"Flore {i}") for i, r in enumerate(self.flora if flora is None else flora, 1) if any(r.values())]
        so = [dict(r, row=f"Sol {i}") for i, r in enumerate(self.soil if soil is None else soil, 1) if any(r.values())]
        bad += validate_flora(fl, self.units)[1] + validate_soil(so, self.units, SOIL_NUMERIC)[1]
        return {
            "rules_validated": res["n_rules_validated"], "rules": len(self.rules.get("rules", [])),
            "invalid": [{"row": r, "text": why} for r, why in bad],
            "alerts": alerts,
            "non_evaluable": [{"unit": u, "text": t} for u, t in res["non_evaluable"] + wk["non_evaluable"]],
            "choices": [{"unit": u, "text": t} for u, t in res["choices"]],
            "notes": [_tuple_item(t, "itinéraires") for t in res["notes"]],
            "proposals": props,
            "coverage": [{"unit": u, "itineraire": v[0], "years": v[1], "constat": v[2]} for u, v in k["cov_sum"].items()],
            "visits": wk["visits"],
            "counts": {"cuts": sum(1 for r in ok if r["cut"]), "works": sum(1 for r in ok if r["work"])},
            "stations_invalid": [{"unit": u, "text": t} for u, t in
                                 validate_stations(self.stations if stations is None else stations, self.units, self.guide)[1]],
        }

    # --- enregistrement ------------------------------------------------------------------------------------------------
    def save(self, itins: dict, cuts: list, works: list, flora: list | None = None, soil: list | None = None,
             answers: dict | None = None, stations: dict | None = None, stands: dict | None = None,
             gcheck: dict | None = None, redaction: dict | None = None, wishes: dict | None = None,
             wish_lines: list | None = None) -> dict:
        questions = self.man["questions"]
        wishes = self.wishes if wishes is None else wishes
        wish_lines = self.wish_lines if wish_lines is None else wish_lines
        stands = self.stands if stands is None else stands
        answers = self.answers if answers is None else answers
        stations = self.stations if stations is None else stations
        lost = sorted(k for k, v in answers.items() if v and k not in questions)
        if lost:
            raise InputError(f"la fiche contient des réponses que le manifeste ne connaît pas ({', '.join(lost)}) : enregistrement refusé")
        titles = {i: t for i, _, t in RUBRICS}
        titles["COUV"] = "Page de couverture"
        redaction = self.redaction if redaction is None else redaction
        rows = [(k, titles.get(q["rubric"], q["rubric"]), q["question"], answers.get(k, ""),
                 (redaction.get(k) or {}).get("mode", ""), (redaction.get(k) or {}).get("text", "")) for k, q in questions.items()]
        mu = {u["code"]: u for u in self.man["units_list"]}
        st_rows = [{"unit": c, "stand": mu.get(c, {}).get("stand", ""), "area": mu.get(c, {}).get("area", ""),
                    **{x: stations.get(c, {}).get(x, "") for x in ST_FIELDS}} for c in mu]
        it_rows = [{"unit": c, "stand": mu.get(c, {}).get("stand", ""), "area": mu.get(c, {}).get("area", ""),
                    **itins.get(c, {x: "" for x in IT_FIELDS})} for c in mu]
        missing = sorted(c for c, v in itins.items() if c not in mu and any(v.values()))
        if missing:
            raise InputError(f"unités absentes du manifeste : {', '.join(missing)}")
        keep_c = [r for r in cuts if any(r.values())]
        keep_w = [r for r in works if any(r.values())]
        empty = [f"Coupes {i}" for i, r in enumerate(cuts, 1) if any(r.values()) and not (r["cut"] or r["cut_ha"])]
        empty += [f"Travaux {i}" for i, r in enumerate(works, 1) if any(r.values()) and not (r["work"] or r["work_ha"])]
        if empty:   # la fiche ne garderait pas ces lignes : on le dit au lieu de les perdre
            raise InputError(f"nature ou surface à remplir (ou ligne à supprimer) avant d'enregistrer : {', '.join(empty)}")
        keep_f = [r for r in (self.flora if flora is None else flora) if any(r.values())]
        keep_s = [r for r in (self.soil if soil is None else soil) if any(r.values())]
        gc_table = None
        if self.gcheck:
            gc_table = [dict(r, **(gcheck or {}).get(r["unit"], {})) for r in self.gcheck["table"]]
        gc = {"intro": self.gcheck["intro"], "rows": gc_table} if self.gcheck else None
        out = next_version(self.form)
        fd, tmp = tempfile.mkstemp(suffix=".xlsx", dir=os.path.dirname(os.path.abspath(out)))
        os.close(fd)
        try:
            f.write_form(tmp, rows, f"PSG — {self.man['property']} ({self.man['period']}) — fiche de saisie",
                         programme=keep_c + keep_w, stations=st_rows,
                         station_numbers=self.man.get("station_guide", {}).get("units"), itineraries=it_rows,
                         itin_choices=self.rules.get("itineraires") if self.rules.get("applied") else None,
                         group_choices=self.rules.get("groupes") if self.rules.get("applied") else None,
                         flora=keep_f, soil=keep_s, unit_codes=list(mu), guide_check=gc, stands=list(stands.values()),
                         wishes=[{"unit": c, **wishes[c]} for c in mu if c in wishes], wish_lines=wish_lines)
            self._verify(tmp, itins, keep_c, keep_w, keep_f, keep_s, answers, stations, gc_table)
            want_rd = {k: {"mode": v["mode"], "text": v.get("text", "")} for k, v in redaction.items() if k in questions}
            if f.read_redaction(tmp) != want_rd:
                raise InputError("relecture : modes de rédaction différents après écriture")
            got = {c: {x: r.get(x, "") for x in PE_FIELDS} for c, r in (f.read_stands(tmp) or {}).items()}
            if got != {c: {x: r.get(x, "") for x in PE_FIELDS} for c, r in stands.items()}:
                raise InputError("relecture : description des peuplements différente après écriture")
            got_w = {c: {x: r.get(x, "") for x in SH_FIELDS} for c, r in f.read_wishes(tmp).items()}
            if got_w != {c: {x: v.get(x, "") for x in SH_FIELDS} for c, v in wishes.items() if any(v.values())}:
                raise InputError("relecture : souhaits du gestionnaire différents après écriture")
            if [_clean(r, SP_FIELDS) for r in f.read_wish_lines(tmp)] != [r for r in wish_lines if r.get("unit") and r.get("nature")]:
                raise InputError("relecture : coupes et travaux souhaités différents après écriture")
            if os.path.exists(out):
                raise InputError(f"{os.path.basename(out)} existe déjà : enregistrement refusé")
            os.rename(tmp, out)
        finally:
            if os.path.exists(tmp):
                os.remove(tmp)            # fichier temporaire de cet enregistrement seulement
        prev = self.form
        self.load(out)
        return {"form": os.path.basename(out), "previous": os.path.basename(prev), "cuts": len(keep_c), "works": len(keep_w),
                "flora": len(keep_f), "soil": len(keep_s), "answers": sum(1 for v in answers.values() if v),
                "stations": sum(1 for v in stations.values() if v.get("station")), "stands": len(stands), "wishes": len(wishes),
                "gcheck": sum(1 for r in (gc_table or []) if r.get("ok") == "oui")}

    def _verify(self, path: str, itins: dict, cuts: list, works: list, flora: list | None = None, soil: list | None = None,
                answers: dict | None = None, stations: dict | None = None, gc_table: list | None = None) -> None:
        answers = self.answers if answers is None else answers
        stations = self.stations if stations is None else stations

        def filled(d: dict) -> dict:
            return {k: v for k, v in d.items() if v}

        def no_row(d: dict) -> dict:
            return {c: {x: y for x, y in v.items() if x != "row"} for c, v in d.items()}
        want_st = {c: v for c, v in no_row(stations).items() if any(v.get(x) for x in ST_FIELDS)}
        if filled(f.read_answers(path)) != filled(answers) or no_row(f.read_stations(path) or {}) != want_st:
            raise InputError("relecture : réponses ou stations différentes après écriture")
        it = f.read_itineraries(path) or {}
        want = {c: v for c, v in itins.items() if any(v.values())}
        if {c: {x: it[c].get(x, "") for x in IT_FIELDS} for c in it} != want:
            raise InputError("relecture : itinéraires différents après écriture")
        prog = f.read_programme(path) or []
        got_c = [{x: r.get(x, "") for x in CUT_FIELDS} for r in prog if r["row"].startswith("Coupes ")]
        got_w = [{x: r.get(x, "") for x in WORK_FIELDS} for r in prog if r["row"].startswith("Travaux ")]
        if got_c != cuts or got_w != works:
            raise InputError("relecture : coupes ou travaux différents après écriture")
        got_f = [{x: r.get(x, "") for x in FL_FIELDS} for r in (f.read_flora(path) or [])]
        got_s = [{x: r.get(x, "") for x in SO_FIELDS} for r in (f.read_soil(path) or [])]
        if got_f != (flora or []) or got_s != (soil or []):
            raise InputError("relecture : observations de terrain différentes après écriture")
        gc = f.read_guide_check(path)
        want_gc = (self.gcheck or {}).get("table") if gc_table is None else gc_table
        if (gc or {}).get("table") != want_gc or (gc or {}).get("sha256") != (self.gcheck or {}).get("sha256"):
            raise InputError("relecture : feuille « Vérification guide » différente après écriture")

    # --- brouillon -----------------------------------------------------------------------------------------------------
    def draft_paths(self) -> tuple[str, str]:
        stem = self.form[:-5]
        return stem + "_brouillon.docx", stem + "_manifest.json"

    def equip_path(self) -> str:
        return os.path.join(os.path.dirname(os.path.abspath(self.form)), "equipements.json")

    def build(self) -> dict:
        out, man = self.draft_paths()
        if os.path.exists(out):
            self.produced.add(os.path.abspath(out))
            return {"already": True, "docx": os.path.basename(out), "folder": os.path.dirname(os.path.abspath(out))}
        ba = dict(self.build_args)
        synth = self.placettes_file()
        if synth and "--inventory" not in ba:
            ba["--placettes"] = synth
        if read_equipments(self.equip_path()):              # lot G112 : équipements dessinés sur la carte (annexe 3)
            ba["--equipements"] = self.equip_path()
            if getattr(self, "carte_path", None):        # lot G115 : plan des équipements sur les contours des unités
                ba["--equip-unites"] = self.carte_path
        args = [x for k, v in ba.items() for x in (k, v)]
        env = dict(os.environ, PYTHONIOENCODING="utf-8")
        p = subprocess.run([sys.executable, "-W", "ignore", os.path.join(HERE, "build_psg_docx.py"), *args, "--answers", self.form,
                            "--out", out, "--manifest", man, "--correction-auto"], capture_output=True, text=True, encoding="utf-8", env=env, timeout=900)
        if p.returncode != 0:
            raise InputError("échec de la production du brouillon :\n" + (p.stderr or p.stdout)[-3000:])
        q = subprocess.run([sys.executable, "-W", "ignore", os.path.join(HERE, "test_build_psg_docx.py"), out, man],
                           capture_output=True, text=True, encoding="utf-8", env=env, timeout=600)
        self.produced.add(os.path.abspath(out))
        toc = update_toc(out) if q.returncode == 0 else "contrôle du brouillon en échec"
        mf = json.load(open(man, encoding="utf-8"))
        return {"already": False, "toc": toc, "docx": os.path.basename(out), "folder": os.path.dirname(os.path.abspath(out)),
                "check": (q.stdout or q.stderr).strip()[-2000:], "check_ok": q.returncode == 0,
                "counts": mf.get("counts"), "propositions": mf.get("propositions")}

    def open_draft(self) -> dict:
        out = os.path.abspath(self.draft_paths()[0])
        if out not in self.produced or not os.path.exists(out):
            raise InputError("aucun brouillon produit pour cette version")
        if not hasattr(os, "startfile"):
            raise InputError(f"ouverture automatique impossible sur ce système ; fichier : {out}")
        os.startfile(out)  # noqa: S606 — fichier produit par ce serveur
        return {"opened": os.path.basename(out)}

    # --- poste de travail (lot G16) ------------------------------------------------------------------------------------
    def draft_manifest(self) -> dict:
        """Manifeste du brouillon le plus récent produit pour cette fiche ou une version antérieure (brouillons de l'écran,
        puis celui de la configuration). « current » : produit à partir de la fiche ouverte."""
        n_cur = _version_n(self.form)
        cands = []
        d = os.path.dirname(os.path.abspath(self.form))
        stem = VERSION_RE.match(os.path.basename(self.form))
        prefix = stem.group(1) if stem else os.path.basename(self.form)[:-5] + "_v"
        for name in os.listdir(d):
            if not name.endswith("_manifest.json"):
                continue
            fname = name[: -len("_manifest.json")] + ".xlsx"
            m = VERSION_RE.match(fname)
            same = (m and m.group(1).lower() == prefix.lower()) or fname.lower() == prefix[:-2].lower() + ".xlsx"
            if same and os.path.exists(os.path.join(d, fname)) and _version_n(fname) <= n_cur:
                cands.append((_version_n(fname), os.path.join(d, name), fname))
        if self.manifest_form and _version_n(self.manifest_form) <= n_cur:
            cands.append((_version_n(self.manifest_form) - 0.5, self.manifest_path, os.path.basename(self.manifest_form)))
        if not cands:
            return {"path": self.manifest_path, "name": os.path.basename(self.manifest_path), "form": "", "current": False}
        n, path, fname = max(cands)
        return {"path": path, "name": os.path.basename(path), "form": fname, "current": fname.lower() == os.path.basename(self.form).lower()}

    def placettes_synthesis(self) -> dict | None:
        """Synthèse des placettes du téléphone gardées sur le PC (lot G51), recalculée à chaque appel ; None sans placette."""
        import placettes_synthese as psy
        plots = reception.plots(self)["plots"]
        if not plots:
            return None
        pp = os.path.join(os.path.dirname(os.path.abspath(self.form)), "inventaire", "plan_placettes.json")
        plan = _load_json(pp)
        import tarifs as tf
        folder = os.path.dirname(os.path.abspath(self.form))
        choice, tl = tf.load_choice(folder), tf.load()
        syn = psy.synthesis(plots, plan, [u["code"] for u in self.units], tf.chooser(choice, tl) if choice and tl else None)
        syn["plan"] = plan and {"strata": [{"id": x["id"], "units": x.get("units", [])} for x in plan.get("strata", [])]}
        return syn

    def placettes_file(self) -> str | None:
        """Écrit la synthèse à côté du plan d'inventaire (fichier dérivé, réécrit à chaque brouillon) et renvoie son chemin."""
        syn = self.placettes_synthesis()
        if not syn:
            return None
        d = os.path.join(os.path.dirname(os.path.abspath(self.form)), "inventaire")
        os.makedirs(d, exist_ok=True)
        path = os.path.join(d, "synthese_placettes.json")
        json.dump(syn, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
        return path

    def proposals(self) -> dict[str, dict[str, str]]:
        """Propositions de texte de l'application (lot G51), calculées comme dans le brouillon : {clé: {text, source}}."""
        import build_psg_docx as g
        b = self.build_args
        relief, climat, geol = (_load_json(b.get(k)) for k in ("--relief", "--climat", "--geologie"))
        soil_ok, _ = g.validate_soil(self.soil or [], self.units, g.SOIL_NUMERIC)
        flora_ok, _ = g.validate_flora(self.flora or [], self.units)
        out: dict = {}
        sg = _load_json(b.get("--station-guide")) or None
        if sg and not sg.get("citation"):
            sg["citation"] = sg.get("guide")
        import placettes_synthese as psy
        syn = None if b.get("--inventory") else self.placettes_synthesis()
        p43 = {}
        if syn and syn.get("units"):
            t1 = psy.text_43_link(syn.get("plan"), syn, self.units)
            t2 = psy.text_43(syn, {u["code"]: u.get("stand_type_label") or "" for u in self.units})
            p43 = {k: v for k, v in (("4.3-1", t1), ("4.3-2", t2)) if v}
        rules = rg.effective_rules(_load_json(b.get("--regles-srgs")), self.recon["property"].get("department_code", ""))
        pp = {}
        if rules and rules.get("covered") is not False and self.itins:
            pp = at.programme(self.itins, self.units, rules,
                              g.srgs_checks(rules, self.itins, self.units, [], self.start, self.end), syn)
        reg = _load_json(b.get("--region")) or {}
        g21 = at.guide(sg) or ({} if sg else at.guide_absent(reg.get("ser", ""), [
            "« Le choix des essences en plaine de Saône » (SFFC, 1998, scan)"] if reg.get("ser") == "C51" else None))
        for part in (g21, at.climate(climat, relief), at.soils(geol, soil_ok, relief), at.flora(flora_ok, len(self.units)),
                     at.dates(), p43, pp, at.area_gap(self.recon, self.recon["property"]["area_psg_declared_ha"]),
                     at.canton(self.recon, os.path.join(HERE, "..", "..", *at.COG_DIR)),
                     __import__("acces_eau").text_a3(_load_json(b.get("--acces")))):
            out.update({k: {"text": t, "source": src} for k, (t, src) in part.items()})
        return out

    def rubriques(self) -> list[dict]:
        """Questions de chaque rubrique (manifeste de la configuration) avec la réponse de la fiche ouverte."""
        by: dict[str, list] = {}
        try:
            props = self.proposals()
        except Exception:  # noqa: BLE001 — une proposition illisible ne doit pas bloquer l'écran
            props = {}
        for k, q in self.man["questions"].items():
            by.setdefault(q["rubric"], []).append({"key": k, "question": q["question"], "answer": self.answers.get(k, ""),
                                                   "personal": k in PERSONAL, "auto": k != "COUV-1" and k != "COUV-2",
                                                   "proposal": props.get(k)})
        titles = {i: t for i, _, t in RUBRICS}
        out = []
        if "COUV" in by:
            out.append({"id": "COUV", "title": "Page de couverture", "chapter": "", "questions": by["COUV"]})
        region = _load_json(self.build_args.get("--region")) or {}
        for rid, _, title in LEAVES:
            out.append({"id": rid, "title": titles[rid], "chapter": CHAPTER_OF.get(rid, ""), "questions": by.get(rid, [])})
            if rid == "2.1" and region.get("paragraphs"):        # lot G49 : texte rédigé par l'application
                out[-1]["app"] = {k: region.get(k) or [] for k in ("paragraphs", "sources", "todo")}
        return out

    def station_block(self) -> dict:
        g = self.guide or {}
        gp = (getattr(self, "build_args", None) or {}).get("--groupes-indicateurs")
        return {"values": {c: {x: v.get(x, "") for x in ST_FIELDS} for c, v in self.stations.items()},
                "guide": [{"v": str(x["unit"]), "t": f"{x['unit']} · {x.get('title', '')}"} for x in g.get("units", [])],
                "guide_name": g.get("citation") or g.get("guide", ""), "guide_id": g.get("guide", ""), "guide_verified": bool(g.get("verified_by_user")),
                "guide_read_mode": g.get("read_mode", ""), "objectives": OBJECTIVES,
                # lot G168 : la relecture du guide existe dès que le relevé des groupes est là (même règle que _rlx_sources)
                "review": bool(gp and os.path.exists(gp)),
                "units": [{"code": u["code"], "stand": u.get("stand", ""), "area": u.get("area", "")} for u in self.man["units_list"]]}

    def gcheck_block(self) -> dict | None:
        """Écran de vérification du relevé du guide (lot G22) : lignes de la feuille « Vérification guide », telles
        qu'écrites ; `same` : la feuille porte sur le relevé chargé (sinon les coches ne comptent pas)."""
        if not self.gcheck:
            return None
        same = bool(self.gcheck.get("sha256")) and self.gcheck["sha256"] == (self.guide or {}).get("releve_sha256")
        return {"rows": self.gcheck["table"], "same": same, "guide_name": (self.guide or {}).get("citation") or (self.guide or {}).get("guide", "")}

    def guide_status(self) -> tuple[bool, list[str], list[str]]:
        """(vérifié, écarts, unités stationnelles attribuées) : même règle que le brouillon (5.5)."""
        used = sorted({r["station"] for r in validate_stations(self.stations, self.units, self.guide)[0].values()},
                      key=lambda x: (0, int(x)) if x.isdigit() else (1, x))
        ok, issues = guide_verification(self.guide, self.gcheck, set(used))
        return ok, issues, used

    def validations(self, man: dict) -> list[dict]:
        """Validations écrites dans les fichiers (l'écran n'en crée aucune)."""
        out = []
        rules = self.rules.get("rules", [])
        ok = [r for r in rules if r.get("status") == "validated"]
        dates = sorted({r.get("validated_at", "")[:10] for r in ok if r.get("validated_at")})
        out.append({"label": "Règles du SRGS", "done": bool(rules) and len(ok) == len(rules) and self.rules.get("reviewed") is not False,
                    "detail": "région sans règles dans l'application" if self.rules.get("covered") is False else
                    f"{len(rules)} règles relevées par l'application dans le {(lambda s: s[:1].lower() + s[1:])(self.rules.get('source_document', 'schéma'))}, non relues par vous"
                    if self.rules.get("applied") and not self.rules.get("reviewed") else
                    f"{len(ok)} validées sur {len(rules)}" + (f", le {_fr(dates[-1])}" if dates else "")})
        nom = _load_json(self.build_args.get("--nomenclature"))
        if nom is not None:
            v = nom.get("validation") or {}
            out.append({"label": "Types de peuplement (rubrique 4.4)", "done": bool(v.get("by") and v.get("at")),
                        "detail": f"{v.get('by')}, le {_fr(v.get('at'))}" if v else "proposition, non validée"})
        rep = _load_json((self.docs_cfg.get("tableaux") or {}).get("--repartition"))
        if rep is not None:
            v = rep.get("validation") or {}
            out.append({"label": "Répartition des tableaux du CNPF", "done": bool(v.get("by") and v.get("at")),
                        "detail": f"{v.get('by')}, le {_fr(v.get('at'))}" if v else "proposition de l'assistant, non validée"})
        if self.guide is not None:
            ok, issues, used = self.guide_status()
            out.append({"label": "Relevé du guide des stations", "done": ok,
                        "detail": (f"vérifié pour les unités stationnelles attribuées ({', '.join(used)})" if ok else
                                   "aucune unité stationnelle attribuée" if not used else
                                   f"lecture IA à vérifier par vous pour {_pl(len(issues) or len(used), 'unité stationnelle attribuée', 'unités stationnelles attribuées')}"
                                   + (" (rubrique 5.5)" if self.gcheck else " (écran Stations, « Relire mes lectures du guide avec le livre »)"))})
        return out

    def dashboard(self) -> dict:
        dm = self.draft_manifest()
        man = _load_json(dm["path"]) or {}
        status = man.get("rubrics") or {}
        titles = {i: t for i, _, t in RUBRICS}
        qs = self.man["questions"]
        flora_missing = (man.get("flora") or {}).get("units_missing") or []
        codes = [u["code"] for u in self.man["units_list"]]
        no_station = [c for c in codes if not (self.stations.get(c) or {}).get("station")]
        rubrics = []
        for rid, _, _ in LEAVES:
            st = status.get(rid, "inconnu")
            missing = [{"key": k, "question": q["question"], "personal": k in PERSONAL}
                       for k, q in qs.items() if q["rubric"] == rid and not self.answers.get(k)]
            todo, who = [], ""
            if st != "rempli":
                if missing:
                    who = "vous"
                    todo.append(("donnée personnelle : " if any(m["personal"] for m in missing) else "à écrire : ")
                                + " ; ".join(m["question"] for m in missing))
                if rid == "2.4" and flora_missing:
                    who = who or "terrain"
                    todo.append(f"relevés de flore manquants pour {_pl(len(flora_missing), 'unité')}")
                if rid == "5.5" and no_station:
                    who = who or "terrain"
                    todo.append(f"station à choisir pour {_pl(len(no_station), 'unité')} sur {len(codes)}")
                if not who:
                    who = "brouillon" if not dm["current"] else "voir"
                    todo.append("à revoir dans le brouillon" if dm["current"] else "réponses saisies : produire le brouillon de cette fiche"
                                if any(q["rubric"] == rid for q in qs.values()) else "produire le brouillon de cette fiche pour la remplir")
            rubrics.append({"id": rid, "title": titles[rid], "chapter": CHAPTER_OF.get(rid, ""), "status": st, "who": who,
                            "todo": todo, "missing": missing})
        chapters = []
        for cid, title in CHAPTERS:
            rs = [r for r in rubrics if r["chapter"] == cid]
            chapters.append({"id": cid, "title": title, "done": sum(1 for r in rs if r["status"] == "rempli"), "total": len(rs),
                             "todo": [r["id"] + " (" + r["who"] + ")" for r in rs if r["status"] != "rempli"]})
        prog_c = [r for r in self.cuts if any(r.values())]
        by_year: dict[str, int] = {}
        for r in prog_c:
            if re.fullmatch(r"\d{4}", r["year"]):
                by_year[r["year"]] = by_year.get(r["year"], 0) + 1
        cut_ha = sum(x for x in (_ha(r["cut_ha"]) for r in prog_c) if x is not None)
        nom = _load_json(self.build_args.get("--nomenclature"))
        stands, area = [], {u["code"]: u["area_declared_ha"] for u in self.units}
        if nom:
            acc: dict[str, list] = {}
            for code, rec in (nom.get("units") or {}).items():
                row = rec.get("row")
                lab = nm.ROW.get(row, (row or "non classé", ""))[0]
                a = acc.setdefault(lab, [0.0, 0])
                a[0] += area.get(code, 0.0)
                a[1] += 1
            stands = [{"label": k, "ha": round(v[0], 2), "ha_fr": fr(v[0], 2), "units": v[1]}
                      for k, v in sorted(acc.items(), key=lambda kv: -kv[1][0])]
        total = sum(area.values())
        return {
            "draft": {k: dm[k] for k in ("name", "form", "current")},
            "counts": {k: sum(1 for r in rubrics if r["status"] == k) for k in ("rempli", "partiel", "a_completer")},
            "total": len(rubrics), "rubrics": rubrics, "chapters": chapters,
            "surface_fr": fr(total, 2), "parcels": len(self.recon.get("forest_parcels", [])), "units": len(self.units),
            "programme": {"cuts": len(prog_c), "works": sum(1 for r in self.works if any(r.values())), "cut_ha_fr": fr(cut_ha, 2),
                          "by_year": dict(sorted(by_year.items()))},
            "stands": stands, "stands_validated": bool(nom and (nom.get("validation") or {}).get("at")),
            "validations": self.validations(man),
            "coherence": self.coherence(),
        }

    def coherence(self) -> dict:
        """Contrôles de cohérence (lot G23) sur la fiche ouverte : travaux contre guide, objectif contre programme,
        densités écrites contre inventaire (coherence.py)."""
        st_ok = validate_stations(self.stations, self.units, self.guide)[0]
        woody = [next((n for n in e[1] if not n.startswith("[")), "") for e in (self.flore or {}).get("ref", [])
                 if e[5] != "herbacées"]
        labels = {c: u.get("stand_type_label") or "" for u in self.units for c in [u.get("stand_type_code")] if c}
        res = coh.run(self.units, st_ok, self.guide, self.itins, self.cuts, self.works, self.stands, self.inv, woody,
                      {k: lab for lab, _, k in f.PE_COLS if k in PE_EDIT and k not in ("stratum", "sources")}, labels)
        return res

    def peuplements(self) -> dict:
        """Écran Peuplements (lot G17) : types de la forêt, mesures de la strate choisie (lecture seule), hauteurs LiDAR et
        classement 4.4 des unités, description saisie dans la feuille « Peuplements »."""
        strata = {}
        for name, st in ((self.inv or {}).get("strata") or {}).items():
            m = {}
            for k, nd in (("n_ha", 0), ("g_ha", 1), ("dg", 0), ("dm", 0)):
                r = st.get(k) or {}
                ok = r.get("status") == "COMPUTED" and r.get("value") is not None
                m[k] = fr(r["value"], nd) if ok else ""
                m[k + "_why"] = "" if ok else (r.get("reason") or "donnée absente")
            m["plots"] = str((st.get("n_ha") or {}).get("n_plots") or "")
            strata[name] = m
        hts = {h["unite"]: h for h in (self.heights or {}).get("unites", [])}
        dalles = ((self.heights or {}).get("source") or {}).get("dalles") or []
        flights = sorted({(d.get("debut_acquisition") or "")[:10] for d in dalles} - {""})
        nom = _load_json(self.build_args.get("--nomenclature"))
        nunits = (nom or {}).get("units") or {}
        plots = (self.placettes_synthesis() or {}).get("units") or {}   # lot G163 : placettes relevées sur le terrain, par unité
        types = []
        for code in self.type_codes:
            us = [u for u in self.units if u.get("stand_type_code") == code]
            rows = []
            for u in us:
                h = hts.get(u["code"]) or {}
                row = (nunits.get(u["code"]) or {}).get("row")
                rows.append({"code": u["code"], "plots": (plots.get(u["code"]) or {}).get("plots") or 0, "area_fr": fr(u["area_declared_ha"], 2),
                             "hdom": fr(h["hdom_lidar"], 1) + " m" if h.get("hdom_lidar") is not None else "",
                             "hdom_why": "" if h.get("hdom_lidar") is not None else (h.get("hdom_motif") or ("non mesurée" if h else "")),
                             "classe44": nm.ROW.get(row, (row or "", ""))[0] if row else "",
                             **{x: self.itins.get(u["code"], {}).get(x, "") for x in ("classe", "itineraire", "derniere_coupe", "tiges_avenir")}})
            area = sum(u["area_declared_ha"] for u in us)
            types.append({"code": code, "label": us[0].get("stand_type_label") or "", "area_fr": fr(area, 2), "units": rows})
        hints = strata_hints(self.answers.get("4.3-1", ""), list(strata))
        preview = {r[0].split(" ")[0]: r[2] for r in describe_stands(
            self.stands, {(t["code"], t["label"]): 0 for t in types})}
        return {"types": types, "strata": strata, "hints": hints, "data": self.stands, "preview": preview, "props": self.pe_props,
                "fields": [[k, lab] for k, lab in STAND_FIELDS],
                "lidar_flights": flights, "nomenclature_validated": bool(nom and (nom.get("validation") or {}).get("at")),
                "text_43": {"1": self.answers.get("4.3-1", ""), "2": self.answers.get("4.3-2", "")}}

    def doc_paths(self) -> dict[str, str]:
        stem = self.form[:-5]
        return {"brouillon": stem + "_brouillon.docx", "tableaux": stem + "_tableaux_CNPF.xlsx", "terrain": stem + "_fiche_terrain.docx"}

    def terrain_manifest(self) -> str:
        """Manifeste d'un brouillon produit à partir de la fiche ouverte (celui de l'écran, sinon celui de la
        configuration quand « manifest_form » est cette fiche) ; vide s'il n'y en a pas."""
        own = self.draft_paths()[1]
        if os.path.exists(own):
            return own
        dm = self.draft_manifest()
        return dm["path"] if dm["current"] and os.path.exists(dm["path"]) else ""

    def can_make(self, kind: str) -> str:
        """Vide si le document peut être produit pour la fiche ouverte ; sinon la raison."""
        if kind == "brouillon":
            return ""          # sans --inventory (forêt créée dans l'appli, lot G32) : brouillon sans résultats d'inventaire
        if kind == "tableaux":
            t = self.docs_cfg.get("tableaux") or {}
            if not (t.get("--modele") and self.build_args.get("--nomenclature")):
                return "configuration : « documents.tableaux » doit donner --modele (et « build » --nomenclature)"
            return ""
        if kind == "terrain":
            if "terrain" not in self.docs_cfg:
                return "configuration : « documents.terrain » absent"
            if not self.terrain_manifest():
                return "produisez d'abord le brouillon de cette fiche (la fiche de terrain en reprend le manifeste)"
            return ""
        return "document inconnu"

    def documents(self) -> dict:
        cur = []
        for kind, path in self.doc_paths().items():
            cur.append({"kind": kind, "label": DOC_KINDS[kind], "name": os.path.basename(path), "exists": os.path.exists(path),
                        "why_not": self.can_make(kind), "open_in_word": word_lock(path)})
        dirs = {os.path.dirname(os.path.abspath(self.form))}
        extra = [os.path.abspath(p) for p in self.docs_cfg.get("anciens", []) if os.path.exists(p)]
        dirs |= {os.path.dirname(p) for p in extra}
        files = set(extra)
        for d in dirs:
            for n in os.listdir(d):
                if _doc_kind(n):
                    files.add(os.path.join(d, n))
        files = sorted(files, key=lambda p: (-os.path.getmtime(p), os.path.basename(p)))
        self.doc_index = files
        hist = []
        for i, p in enumerate(files):
            n = os.path.basename(p)
            src = next((k for k, v in self.doc_paths().items() if os.path.abspath(v) == p
                        or (k == "brouillon" and os.path.abspath(v)[:-5] + "_notes.docx" == p)), None)
            m = re.match(r"^(.*_v\d+|.*)_(brouillon|brouillon_notes|tableaux_CNPF|fiche_terrain)\.(docx|xlsx)$", n)
            hist.append({"id": i, "name": n, "kind": _doc_kind(n), "label": DOC_KINDS[_doc_kind(n)],
                         "folder": os.path.basename(os.path.dirname(p)),
                         "date": time.strftime("%d/%m/%Y %H:%M", time.localtime(os.path.getmtime(p))),
                         "form": (m.group(1) + ".xlsx") if m and os.path.exists(os.path.join(os.path.dirname(p), m.group(1) + ".xlsx")) else "",
                         "current": bool(src)})
        return {"current": cur, "history": hist, "form": os.path.basename(self.form)}

    def redo_draft(self) -> dict:
        """Lot G92 (14/12 : l'appli s'améliore mais un brouillon déjà produit pour la fiche n'était jamais refait) : le
        brouillon, ses notes et son manifeste sont mis de côté sous le suffixe « _avant-AAAAMMJJ-HHMM » (rien n'est
        effacé), puis le brouillon est produit de nouveau. Fichier ouvert dans Word : rien n'est déplacé, message clair."""
        out, man = self.draft_paths()
        files = [f for f in (out, out[:-5] + "_notes.docx", man) if os.path.exists(f)]
        if not files:
            return self.build()
        stamp = "_avant-" + datetime.datetime.now().strftime("%Y%m%d-%H%M")
        moved = []
        try:
            for f in files:
                stem, ext = os.path.splitext(f)
                os.rename(f, stem + stamp + ext)
                moved.append((f, stem + stamp + ext))
        except OSError:
            for a, b in reversed(moved):                 # tout ou rien : le dossier reste cohérent
                os.rename(b, a)
            raise InputError(f"le brouillon {os.path.basename(out)} est ouvert, sans doute dans Word : fermez-le puis "
                             "cliquez de nouveau sur « Refaire »")
        self.produced.discard(os.path.abspath(out))
        r = self.build()
        r["set_aside"] = [os.path.basename(b) for _, b in moved]
        return r

    def make(self, kind: str) -> dict:
        """Produit un document pour la fiche enregistrée ; jamais d'écrasement (un document existant est seulement signalé)."""
        if kind == "brouillon":
            return self.build()
        why = self.can_make(kind)
        if why:
            raise InputError(why)
        out = self.doc_paths()[kind]
        if os.path.exists(out):
            return {"already": True, "name": os.path.basename(out), "folder": os.path.dirname(os.path.abspath(out))}
        ext = os.path.splitext(out)[1]
        tmp = f"{out[:-len(ext)]}.en-cours-{secrets.token_hex(4)}{ext}"
        b, extra = self.build_args, []
        if kind == "tableaux":
            t = self.docs_cfg["tableaux"]
            summary = out[:-5] + ".json"
            args = ["tableaux_cnpf.py", "--modele", t["--modele"], "--reconstruction", b["--reconstruction"], "--answers", self.form,
                    "--nomenclature", b["--nomenclature"]]
            args += ["--hauteurs", b["--hauteurs"]] if b.get("--hauteurs") else []
            args += ["--repartition", t["--repartition"]] if t.get("--repartition") else []
            tmp_sum = tmp[:-5] + ".json"
            args += ["--summary", tmp_sum]
            extra = [(tmp_sum, summary)]
        else:
            t = self.docs_cfg.get("terrain") or {}
            args = ["terrain.py", "--manifest", self.terrain_manifest(), "--answers", self.form]
            for k in ("--hauteurs", "--cartes", "--inventory"):
                args += [k, b[k]] if b.get(k) else []
            for k in ("--especes", "--prediag"):
                args += [k, t[k]] if t.get(k) else []
        env = dict(os.environ, PYTHONIOENCODING="utf-8")
        try:
            p = subprocess.run([sys.executable, "-W", "ignore", os.path.join(HERE, args[0]), *args[1:], "--out", tmp],
                               capture_output=True, text=True, encoding="utf-8", env=env, timeout=MAKE_TIMEOUT)
            if p.returncode != 0 or not os.path.exists(tmp):
                raise InputError(f"échec de la production ({DOC_KINDS[kind].lower()}) :\n" + (p.stderr or p.stdout)[-3000:])
            for a, z in [(tmp, out)] + extra:
                if os.path.exists(z):
                    raise InputError(f"{os.path.basename(z)} existe déjà : rien n'est écrasé")
            for a, z in [(tmp, out)] + extra:
                if os.path.exists(a):
                    os.rename(a, z)
        finally:
            for a, _ in [(tmp, out)] + extra:
                if os.path.exists(a):
                    os.remove(a)          # fichiers temporaires de cette production seulement
        return {"already": False, "name": os.path.basename(out), "folder": os.path.dirname(os.path.abspath(out)),
                "log": (p.stdout or "").strip()[-1500:]}

    def import_releve(self, rel) -> dict:
        """Relevé du téléphone (lot G29) : gardé tel quel dans `releves-terrain/<id>/` à côté de la fiche (photos en
        fichiers .jpg, placettes en CSV pour le report dans le classeur d'inventaire). Jamais d'écrasement : un relevé déjà
        importé est signalé et rien n'est réécrit. Les lignes de flore et de sol sont ajoutées par la page, après relecture."""
        import base64
        import csv
        if not isinstance(rel, dict) or rel.get("format") != RELEVE_FORMAT:
            raise InputError("ce fichier n'est pas un relevé de l'appli terrain")
        rid = str(rel.get("id", ""))
        if not RELEVE_ID.match(rid):
            raise InputError("identifiant de relevé illisible")
        # lot G143 : « journal » (carnet de la forêt) et « marks » (martelages) sont facultatifs (appli plus ancienne : absents)
        lists = {k: rel.get(k) or [] for k in ("placettes", "flora", "soil", "photos", "journal", "marks")}
        if not all(isinstance(v, list) and all(isinstance(x, dict) for x in v) for v in lists.values()):
            raise InputError("relevé mal formé")
        folder = os.path.join(os.path.dirname(os.path.abspath(self.form)), "releves-terrain", rid)
        if os.path.exists(folder):
            return {"already": True, "folder": folder}
        photos = []
        for i, ph in enumerate(lists["photos"], 1):
            m = PHOTO_DATA.match(str(ph.get("img", "")))
            if not m:
                raise InputError(f"photo {i} illisible")
            photos.append((f"photo-{i:03d}.{'jpg' if m.group(1) == 'jpeg' else 'png'}", base64.b64decode(m.group(2))))
        carnet, journal = [], []          # lot G143 : images du carnet en fichiers « carnet-<observation>-<image> », jamais dans releve.json
        for i, ob in enumerate(lists["journal"], 1):
            imgs = ob.get("imgs") if ob.get("imgs") is not None else []
            if not isinstance(imgs, list) or len(imgs) > 20:
                raise InputError(f"observation {i} du carnet : photos illisibles (20 au plus)")
            names = []
            for j, im in enumerate(imgs, 1):
                m = PHOTO_DATA.match(im) if isinstance(im, str) else None
                if not m:
                    raise InputError(f"observation {i} du carnet : photo {j} illisible")
                raw = base64.b64decode(m.group(2))
                if not (raw[:3] == b"\xff\xd8\xff" or raw[:8] == b"\x89PNG\r\n\x1a\n"):      # même contrôle que carnet_photo_put
                    raise InputError(f"observation {i} du carnet : photo {j} illisible")
                names.append(f"carnet-{i:03d}-{j:02d}.{'jpg' if m.group(1) == 'jpeg' else 'png'}")
                carnet.append((names[-1], raw))
            journal.append(dict({k: v for k, v in ob.items() if k != "imgs"}, files=names))
        tmp = folder + ".partiel"
        if os.path.exists(tmp):
            raise InputError(f"un import précédent de ce relevé s'est arrêté en route : dossier {tmp} à vérifier puis à retirer")
        os.makedirs(tmp)
        for name, data in photos + carnet:
            with open(os.path.join(tmp, name), "wb") as fh:
                fh.write(data)
        kept = dict(rel, photos=[dict({k: v for k, v in ph.items() if k != "img"}, file=name)
                                 for ph, (name, _) in zip(lists["photos"], photos)])
        if "journal" in rel:
            kept["journal"] = journal
        with open(os.path.join(tmp, "releve.json"), "w", encoding="utf-8", newline="\n") as fh:
            json.dump(kept, fh, ensure_ascii=False, indent=1)
        cell = lambda v: str(v if v is not None else "")      # noqa: E731
        any_dead = any(isinstance(m, dict) and m for p in lists["placettes"] if isinstance(p.get("dead"), dict) for m in p["dead"].values())
        with open(os.path.join(tmp, "placettes.csv"), "w", encoding="utf-8-sig", newline="") as fh:
            w = csv.writer(fh, delimiter=";")
            w.writerow(["placette", "date", "observateur", "unité", "strate", "pente (%)", "longueur tendue (m)", "essence",
                        "classe (cm)", "nombre de tiges", "GPS X (Lambert-93)", "GPS Y (Lambert-93)", "précision GPS (m)", "observations",
                        "réf. téléphone", "placette prévue (plan d'inventaire)", "surface conservée (fraction, « Perte de surface »)",
                        "rayon (m)"] + ["état (vert ou sec)"] * any_dead)   # lot G145 : colonne seulement quand du bois sec est relevé
            for p in lists["placettes"]:
                g = p.get("gps") or {}
                head = [cell(p.get(k)) for k in ("n", "date", "observer", "unit", "stratum", "slope", "tendue")]
                tail = [cell(g.get("x")), cell(g.get("y")), cell(g.get("acc")), cell(p.get("obs")), cell(p.get("id")), cell(p.get("plan")), cell(p.get("fraction")), cell(p.get("radius"))]
                counts = p.get("counts") if isinstance(p.get("counts"), dict) else {}
                rows = [(e, c, n) for e, m in counts.items() if isinstance(m, dict) for c, n in m.items()]
                dry = any_dead and isinstance(p.get("dead"), dict) and any(isinstance(m, dict) and m for m in p["dead"].values())
                for e, c, n in rows or ([] if dry else [("", "", "")]):       # ligne vide (placette sans tige) : pas d'état
                    w.writerow(head + [cell(e), cell(c), cell(n)] + tail + ["vert" if e else ""] * any_dead)
                for e, m in (p["dead"].items() if any_dead and isinstance(p.get("dead"), dict) else []):   # lot G145 : bois sec, lignes à part
                    for c, n in (m.items() if isinstance(m, dict) else []):
                        w.writerow(head + [cell(e), cell(c), cell(n)] + tail + ["sec"])
        with open(os.path.join(tmp, "hauteurs.csv"), "w", encoding="utf-8-sig", newline="") as fh:
            w = csv.writer(fh, delimiter=";")
            w.writerow(["placette", "unité", "essence", "classe (cm)", "hauteur totale (m)"])
            for p in lists["placettes"]:
                for r in p.get("heights") or []:
                    if isinstance(r, dict):
                        w.writerow([cell(p.get("n")), cell(p.get("unit")), cell(r.get("species")), cell(r.get("cls")), cell(r.get("h"))])
        os.rename(tmp, folder)
        return {"already": False, "folder": folder, "photos": len(photos), "placettes": len(lists["placettes"]),
                "flora": len(lists["flora"]), "soil": len(lists["soil"]), "journal": len(journal), "marks": len(lists["marks"])}

    def open_doc(self, ident) -> dict:
        """Ouvre un document de la dernière liste montrée (jamais un chemin envoyé par la page)."""
        if not isinstance(ident, int) or isinstance(ident, bool) or not 0 <= ident < len(self.doc_index):
            raise InputError("document inconnu : rechargez la page")
        path = self.doc_index[ident]
        if not os.path.exists(path):
            raise InputError(f"{os.path.basename(path)} n'existe plus")
        if not hasattr(os, "startfile"):
            raise InputError(f"ouverture automatique impossible sur ce système ; fichier : {path}")
        os.startfile(path)  # noqa: S606 — fichier de la liste calculée par ce serveur
        return {"opened": os.path.basename(path)}


class Handler(BaseHTTPRequestHandler):
    server_version = "PSG-saisie"
    sys_version = ""

    def log_message(self, fmt: str, *args) -> None:  # journal discret : méthode et chemin seulement
        sys.stderr.write(f"{self.command} {self.path.split('?')[0]} {args[1] if len(args) > 1 else ''}\n")

    def _send(self, code: int, body: bytes, ctype: str) -> None:
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.send_header("X-Content-Type-Options", "nosniff")
        self.send_header("Referrer-Policy", "no-referrer")
        if ctype.startswith("text/html"):
            self.send_header("Content-Security-Policy", "default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; "
                             "connect-src 'self'; img-src 'self' data:; base-uri 'none'; form-action 'none'; frame-ancestors 'none'")
        self.end_headers()
        self.wfile.write(body)

    def _json(self, code: int, obj: dict) -> None:
        self._send(code, json.dumps(obj, ensure_ascii=False).encode("utf-8"), "application/json; charset=utf-8")

    def _allowed(self, api: bool) -> bool:
        port = self.server.server_address[1]
        if self.headers.get("Host", "") not in (f"127.0.0.1:{port}", f"localhost:{port}"):
            self._json(403, {"error": "hôte refusé"})
            return False
        if api and not secrets.compare_digest(self.headers.get("X-Saisie-Jeton", ""), self.server.token):
            self._json(403, {"error": "jeton absent ou faux : rechargez la page"})
            return False
        return True

    def do_GET(self) -> None:  # noqa: N802
        if self.path.split("?")[0] == "/api/fond":     # tuiles : en parallèle des autres demandes (réseau lent)
            self._do_GET()
            return
        with self.server.lock:                          # le reste, une demande à la fois, comme avant
            self._do_GET()

    def _do_GET(self) -> None:
        path = self.path.split("?")[0]
        if path == "/":
            if self._allowed(False):
                page = open(PAGE, encoding="utf-8").read().replace("__JETON__", self.server.token)
                self._send(200, page.encode("utf-8"), "text/html; charset=utf-8")
        elif path == "/api/state":
            if self._allowed(True):
                self._run(lambda: self.server.session.state())
        elif path == "/api/fond":
            if self._allowed(True):
                self._fond()
        elif path == "/api/plan":
            if self._allowed(True):
                self._run(lambda: plan_get(self.server))
        elif path == "/api/unites":
            if self._allowed(True):
                self._run(lambda: units_get(self.server))
        elif path == "/api/terrain/reception":          # lot G45 : échanges par le Wi-Fi
            if self._allowed(True):
                self._run(lambda: reception_state(self.server))
        elif path == "/api/nouveau/etapes":
            if self._allowed(True):
                self._run(lambda: steps_get(self.server))
        elif path == "/api/tarifs":
            if self._allowed(True):
                self._run(lambda: tarifs_get(self.server))
        elif path == "/api/economie":
            if self._allowed(True):
                self._run(lambda: eco_get(self.server))
        elif path == "/api/gestion":
            if self._allowed(True):
                self._run(lambda: gestion_get(self.server))
        elif path == "/api/gestion/telephone":
            if self._allowed(True):
                self._run(lambda: gestion_phone_get(self.server))
        elif path == "/api/relecture":
            if self._allowed(True):
                self._run(lambda: relecture_get(self.server))
        elif path == "/api/cle-stations":
            if self._allowed(True):
                self._run(lambda: cle_get(self.server))
        elif path == "/api/inventaire":
            if self._allowed(True):
                self._run(lambda: inventaire_get(self.server))
        elif path == "/api/classeur":
            if self._allowed(True):
                self._run(lambda: classeur_get(self.server))
        elif path == "/api/phases":
            if self._allowed(True):
                self._run(lambda: phases_list(self.server))
        elif path == "/api/sauvegardes":
            if self._allowed(True):
                self._run(lambda: backup_list(self.server))
        elif path == "/api/transition":
            if self._allowed(True):
                self._run(lambda: transition_get(self.server))
        elif path == "/api/suivi":
            if self._allowed(True):
                self._run(lambda: suivi_get(self.server))
        elif path == "/api/terrain/placettes":
            if self._allowed(True):
                self._run(lambda: reception.plots(self.server.session))
        elif path == "/api/terrain/recu":
            if self._allowed(True):
                import urllib.parse
                rid = (urllib.parse.parse_qs(self.path.split("?", 1)[1] if "?" in self.path else "").get("id") or [""])[0]
                self._run(lambda: reception.read_received(self.server.session, rid))
        elif path == "/api/corbeille":                  # lot G80 : PSG, CBPS et RTG supprimés (restaurables)
            if self._allowed(True):
                self._run(lambda: {"items": cb.listing(getattr(self.server, "data_root", os.path.join(nv.ROOT, "data")))})
        elif path == "/api/cbps":                       # lot G78 : RTG / CBPS
            if self._allowed(True):
                self._run(lambda: cbps_state(self.server))
        elif path in ("/api/psg/liste", "/api/nouveau/commune", "/api/nouveau/parcelle", "/api/nouveau/point"):
            if self._allowed(True):
                import urllib.parse
                q = {k: v[0] for k, v in urllib.parse.parse_qs(self.path.split("?", 1)[1] if "?" in self.path else "").items()}
                fetch = getattr(self.server, "fetch", None)
                self._run(lambda: {"/api/psg/liste": lambda: psg_list(self.server),
                                   "/api/nouveau/commune": lambda: {"communes": nv.find_commune(q.get("q", ""), fetch)},
                                   "/api/nouveau/parcelle": lambda: nv.parcel_by_ref(q.get("insee", ""), q.get("section", ""),
                                                                                    q.get("numero", ""), fetch),
                                   "/api/nouveau/point": lambda: nv.parcel_at(float(q.get("x", "nan")), float(q.get("y", "nan")),
                                                                             fetch)}[path]())
        elif path in HOME_IMG:                       # photos des bandeaux de l'accueil (lot G147) : deux fichiers nommés, rien d'autre
            if self._allowed(False):
                f = os.path.join(HERE, "img", HOME_IMG[path])
                if os.path.isfile(f):
                    self._send(200, open(f, "rb").read(), "image/jpeg")
                else:
                    self._json(404, {"error": "introuvable"})
        else:
            self._json(404, {"error": "introuvable"})

    def _fond(self) -> None:
        """Tuiles de fond de carte d'une vue (au plus 80), en images incluses (data:) pour rester dans la politique de
        sécurité de la page ; les tuiles absentes du cache sont demandées en parallèle (8 à la fois)."""
        import base64
        import urllib.parse
        from concurrent.futures import ThreadPoolExecutor
        q = urllib.parse.parse_qs(self.path.split("?", 1)[1] if "?" in self.path else "")
        try:
            kind, z = q["f"][0], int(q["z"][0])
            tiles = [tuple(int(v) for v in t.split("_")) for t in q["t"][0].split(",")]
            if not tiles or len(tiles) > 80 or any(len(t) != 2 for t in tiles):
                raise ValueError("de 1 à 80 tuiles attendues")
            if kind not in FONDS or not -3 <= z <= 7:
                raise ValueError(f"fond « {kind} » ou niveau {z} inconnu")
        except (KeyError, ValueError, IndexError) as e:
            self._json(400, {"error": str(e) or "paramètres attendus : f, z, t"})
            return
        cache = self.server.session.fonds_cache
        if q.get("w", [""])[0] == "nouveau":          # carte de l'écran Nouveau PSG : cache à part, hors des forêts
            cache = os.path.join(getattr(self.server, "data_root", os.path.join(nv.ROOT, "data")), "fonds-nouveau")

        def one(t):
            try:
                data, ctype = fond_tile(kind, z, t[0], t[1], cache)
                return f"{t[0]}_{t[1]}", f"data:{ctype.split(';')[0]};base64," + base64.b64encode(data).decode("ascii"), ""
            except ValueError as e:
                return f"{t[0]}_{t[1]}", None, str(e)
            except OSError as e:                     # réseau absent ou service indisponible : dit tel quel
                return f"{t[0]}_{t[1]}", None, f"fond indisponible : {e}"
        with ThreadPoolExecutor(8) as ex:
            res = list(ex.map(one, tiles))
        errs = sorted({e for _, _, e in res if e})
        self._json(200, {"tiles": {k: v for k, v, _ in res if v}, "error": errs[0] if errs else ""})

    def do_POST(self) -> None:  # noqa: N802
        with self.server.lock:
            self._do_POST()

    def _do_POST(self) -> None:
        path = self.path.split("?")[0]
        se = self.server.session
        routes = {"/api/check": lambda b: se.check(*se.parse(b), **{k: v for k, v in se.parse_extra(b).items()
                                                                    if k in ("stations", "wishes", "wish_lines")}),
                  "/api/save": lambda b: (se.check_base(b), se.save(*se.parse(b), **se.parse_extra(b)))[1],
                  "/api/build": lambda b: se.build(),
                  "/api/make": lambda b: se.make(b.get("kind") if isinstance(b, dict) else None),
                  "/api/refaire": lambda b: se.redo_draft(),           # lot G92
                  "/api/documents": lambda b: se.documents(),
                  "/api/open": lambda b: se.open_doc(b["id"]) if isinstance(b, dict) and "id" in b else se.open_draft(),
                  "/api/terrain/import": lambda b: se.import_releve(b),
                  "/api/terrain/paquet": lambda b: save_phone_package(self.server, b),
                  "/api/psg/ouvrir": lambda b: psg_open(self.server, b.get("config") if isinstance(b, dict) else None),
                  "/api/nouveau/creer": lambda b: new_forest(self.server, b),
                  "/api/nouveau/etape": lambda b: new_step(self.server, b),
                  "/api/nouveau/relancer": lambda b: step_retry(self.server, b),
                  "/api/prediag": lambda b: prediag_refresh(self.server),
                  "/api/rediger": lambda b: rediger(b),
                  "/api/corriger": lambda b: corriger(b),
                  "/api/unites": lambda b: units_save(self.server, b),
                  "/api/souhaits": lambda b: wish_plan(se, b),
                  "/api/doublons": lambda b: {"items": __import__("travaux_doublons").propose(b.get("works") or [])},   # lot G88
                  "/api/plan": lambda b: plan_post(self.server, b),
                  "/api/tarifs": lambda b: tarifs_post(self.server, b),
                  "/api/cadastre-ref": lambda b: cadastre_ref(self.server, b),
                  "/api/equipements": lambda b: equipments_save(self.server, b),
                  "/api/economie": lambda b: eco_save(self.server, b),
                  "/api/suivi": lambda b: suivi_save(self.server, b),
                  "/api/transition": lambda b: transition_save(self.server, b),
                  "/api/gestion": lambda b: gestion_save(self.server, b),
                  "/api/gestion/telephone": lambda b: gestion_phone_add(self.server, b),
                  "/api/carnet/photo": lambda b: carnet_photo_put(self.server, b),
                  "/api/carnet/voir": lambda b: carnet_photo_get(self.server, b),
                  "/api/martelage/calcul": lambda b: martelage_calc(self.server, b),
                  "/api/classeur": lambda b: classeur_save(self.server, b),
                  "/api/classeur/fichier": lambda b: classeur_file_put(self.server, b),
                  "/api/classeur/voir": lambda b: classeur_file_see(self.server, b),
                  "/api/classeur/ouvrir": lambda b: classeur_file_open(self.server, b),
                  "/api/bilan": lambda b: bilan_calc(self.server, b),
                  "/api/bilan/annuel": lambda b: bilan_annuel_calc(self.server, b),
                  "/api/calendrier": lambda b: calendrier_calc(self.server, b),
                  "/api/cle-stations": lambda b: cle_save(self.server, b),
                  "/api/relecture": lambda b: relecture_save(self.server, b),
                  "/api/relecture/page": lambda b: relecture_page(self.server, b),
                  "/api/flore-etat": lambda b: flore_etat_get(self.server, b),
                  "/api/sauvegarder": lambda b: backup_make(self.server, b),
                  "/api/changements": lambda b: changes_since(self.server, b),
                  "/api/sauvegardes/ouvrir": lambda b: backup_open(self.server, b),
                  "/api/sauvegardes/restaurer": lambda b: backup_restore(self.server, b),
                  "/api/cbps/nouveau": lambda b: cbps_new(self.server, b),
                  "/api/cbps/ouvrir": lambda b: cbps_open(self.server, b),
                  "/api/cbps/enregistrer": lambda b: cbps_save(self.server, b),
                  "/api/cbps/controler": lambda b: cbps_check(self.server, b),
                  "/api/cbps/depuis-psg": lambda b: cbps_from_psg(self.server, b),
                  "/api/cbps/formulaire": lambda b: cbps_form(self.server, b),
                  "/api/cbps/verifier-regle": lambda b: cbps_verif(self.server, b),
                  "/api/cbps/word": lambda b: cbps_word(self.server, b),
                  "/api/cbps/suivi/lire": lambda b: cbps_suivi_get(self.server, b),
                  "/api/cbps/suivi": lambda b: cbps_suivi_save(self.server, b),
                  "/api/corbeille/supprimer": lambda b: trash_put(self.server, b),
                  "/api/corbeille/restaurer": lambda b: trash_restore(self.server, b)}
        try:
            n = int(self.headers.get("Content-Length", "0"))
        except ValueError:
            n = -1
        # la grande limite (photos du téléphone) ne vaut que pour l'import, et seulement avec le bon jeton
        big = path in ("/api/terrain/import", "/api/terrain/paquet") and secrets.compare_digest(self.headers.get("X-Saisie-Jeton", ""), self.server.token)
        doc = path == "/api/classeur/fichier" and secrets.compare_digest(self.headers.get("X-Saisie-Jeton", ""), self.server.token)   # lot G137
        if not 0 <= n <= (MAX_RELEVE if big else MAX_DOC_BODY if doc else MAX_BODY):
            self.close_connection = True
            self._json(413, {"error": "requête trop grosse"})
            return
        raw = self.rfile.read(n)          # corps lu avant toute réponse : un refus ne coupe pas la connexion sous Windows
        if path not in routes:
            self._json(404, {"error": "introuvable"})
            return
        if not self._allowed(True):
            return
        if not self.headers.get("Content-Type", "").startswith("application/json"):
            self._json(415, {"error": "JSON attendu"})
            return
        try:
            body = json.loads(raw.decode("utf-8") or "{}")
        except (UnicodeDecodeError, json.JSONDecodeError):
            self._json(400, {"error": "JSON illisible"})
            return
        if not isinstance(body, dict):               # lot G168 : un texte ou un nombre seul finissait en « erreur interne »
            self._json(400, {"error": "requête illisible"})
            return
        self._run(lambda: routes[path](body))

    def _run(self, fn) -> None:
        try:
            self._json(200, fn())
        except InputError as e:
            self._json(400, {"error": str(e)})
        except (SystemExit, nv.NouveauError, cbps.DossierError, cb.CorbeilleError) as e:   # fiche illisible, refus du Nouveau PSG ou du dossier CBPS
            self._json(400, {"error": str(e)})
        except FileNotFoundError as e:                # lot G168 : un fichier de la forêt manque sur ce PC, ce n'est pas un service en panne
            self._json(500, {"error": "un fichier ou un dossier attendu manque dans le dossier de cette forêt : "
                                      + (os.path.basename(str(e.filename or "")) or "nom inconnu")})
        except OSError as e:                          # réseau absent ou service public indisponible : dit tel quel
            self._json(502, {"error": f"service indisponible : {e}"})
        except Exception as e:  # noqa: BLE001 — le serveur reste debout et dit ce qui a échoué
            self._json(500, {"error": f"erreur interne : {type(e).__name__} : {e}"})


def reception_state(server) -> dict:
    """Réception par le Wi-Fi (lot G45) : adresse(s) et code à donner au téléphone, relevés gardés pour la forêt ouverte."""
    rl = getattr(server, "relais", None)
    return {"active": bool(rl), "port": rl["port"] if rl else None, "code": rl["code"] if rl else "",
            "addresses": (ads := reception.local_addresses() if rl else []), "urls": [f"http://{x}:{rl['port']}" for x in ads] if rl else [], "seq": getattr(server, "inbox_seq", 0),
            "received": reception.received(server.session),
            "folder": getattr(server, "folder", ""), "folder_log": getattr(server, "folder_log", [])[:8],
            "paquet": os.path.isfile(os.path.join(os.path.dirname(os.path.abspath(server.session.form)), reception.PAQUET))}


def tarifs_get(server) -> dict:
    """Écran « Tarifs de cubage » (lot G105) : tarifs du gestionnaire, choix par unité et essence, volumes obtenus."""
    import tarifs as tf
    se = server.session
    folder = os.path.dirname(os.path.abspath(se.form))
    plots = reception.plots(se)["plots"]
    ess: dict[str, set] = {}
    for p in plots:
        for sp, cls in (p.get("counts") or {}).items():
            if any(str(v).strip() not in ("", "0") for v in (cls or {}).values()):
                ess.setdefault(p.get("unit") or "", set()).add(sp)
    syn = se.placettes_synthesis() or {}
    return {"tarifs": tf.load(), "origins": tf.ORIGINS, "choice": tf.load_choice(folder),
            "units": [{"code": u["code"], "label": u.get("stand_type_label") or "",
                       "plots": ((syn.get("units") or {}).get(u["code"]) or {}).get("plots")} for u in se.units],
            "essences": {u: sorted(v) for u, v in ess.items() if u},
            "volumes": {u: x.get("v_ha") for u, x in (syn.get("units") or {}).items()}}


def tarifs_post(server, b) -> dict:
    import tarifs as tf
    if not isinstance(b, dict):
        raise InputError("requête illisible")
    try:
        tl = tf.save(b["tarifs"]) if "tarifs" in b else tf.load()
        if "choice" in b:
            tf.save_choice(os.path.dirname(os.path.abspath(server.session.form)), b["choice"],
                           [u["code"] for u in server.session.units], tl)
    except tf.TarifError as e:
        raise InputError(str(e))
    return tarifs_get(server)


def save_phone_package(server, pk) -> dict:
    """Garde le dernier paquet préparé pour le téléphone (repris par le Wi-Fi) dans le dossier de la forêt."""
    if not isinstance(pk, dict) or pk.get("format") != "psg-terrain-paquet/1" or pk.get("property") != server.session.recon["property"]["name"]:
        raise InputError("paquet du téléphone mal formé ou d'une autre forêt")
    p = os.path.join(os.path.dirname(os.path.abspath(server.session.form)), reception.PAQUET)
    with open(p + ".partiel", "w", encoding="utf-8", newline="\n") as fh:
        json.dump(pk, fh, ensure_ascii=False)
    os.replace(p + ".partiel", p)
    return {"saved": True}


def make_server(session: Session, port: int = 8765, config: str | None = None, data_root: str | None = None) -> HTTPServer:
    httpd = ThreadingHTTPServer(("127.0.0.1", port), Handler)
    httpd.daemon_threads = True
    httpd.lock = threading.Lock()
    httpd.session, httpd.token = session, secrets.token_urlsafe(24)
    httpd.config = (config or "").replace("\\", "/")
    httpd.data_root = data_root or os.path.join(nv.ROOT, "data")
    return httpd


def open_config(path: str) -> Session:
    """Session d'une forêt d'après sa configuration (JSON) ; chemins relatifs à la racine du dépôt (dossier courant)."""
    cfg = json.load(open(path, encoding="utf-8"))
    cfg["build"] = rg.build_defaults(cfg.get("build") or {})      # lot G186 : relevé de stations de la région, s'il y en a un
    paths = [cfg.get("form", ""), cfg.get("manifest", "")] + list((cfg.get("build") or {}).values())
    absent = [p for p in paths if not p or not os.path.exists(p)]
    if absent:
        raise SystemExit("chemins introuvables (lancer depuis la racine du dépôt) : " + ", ".join(absent or ["form/manifest"]))
    docs = cfg.get("documents") or {}
    paths2 = [v for k in ("tableaux", "terrain") for v in (docs.get(k) or {}).values()] + ([cfg["manifest_form"]] if cfg.get("manifest_form") else [])
    absent = [p for p in paths2 if not os.path.exists(p)]
    if absent:
        raise SystemExit("chemins introuvables dans « documents » ou « manifest_form » : " + ", ".join(absent))
    if cfg.get("carte") and not os.path.exists(cfg["carte"]):
        raise SystemExit("chemin introuvable dans « carte » : " + cfg["carte"])
    props = cfg.get("peuplements_propositions") or os.path.join(os.path.dirname(path), "propositions-peuplements.json")
    se = Session(cfg["form"], cfg["manifest"], cfg.get("build") or {}, docs, cfg.get("manifest_form"), cfg.get("flore"),
                 props if os.path.exists(props) else None, cfg.get("carte"))
    se.created_in_app = bool(cfg.get("nouveau"))          # forêt créée par l'écran Nouveau PSG : découpage modifiable
    return se


# ---------- plusieurs PSG sur le PC et écran « Nouveau PSG » (lot G32) ----------
def _list_file(server) -> str:
    return os.path.join(server.data_root, "psg-liste.json")


def psg_list(server) -> dict:
    """PSG du PC (data/psg-liste.json) avec, pour chacun, ce que l'accueil montre ; la forêt ouverte en premier."""
    out = []
    for x in nv.load_list(_list_file(server)):
        e = {"config": x["config"], "property": x.get("property", ""), "training": bool(x.get("training")),
             "current": x["config"] == server.config, "error": ""}
        try:
            cfg = json.load(open(x["config"], encoding="utf-8"))
            rec = json.load(open(cfg["build"]["--reconstruction"], encoding="utf-8"))
            p = rec["property"]
            e.update({"property": p["name"], "period": [int(p["psg_start"][:4]), int(p["psg_end"][:4])],
                      "area": p.get("area_psg_declared_ha"), "units": len(rec.get("units") or []),
                      "form": os.path.basename(latest_version(cfg["form"]) if os.path.exists(cfg["form"]) else cfg["form"])})
        except (OSError, KeyError, ValueError, TypeError) as err:
            e["error"] = f"configuration illisible : {err}"
        out.append(e)
    out.sort(key=lambda e: (not e["current"], e["property"]))
    return {"psg": out}


def _json_or_empty(p: str) -> dict:
    try:
        with open(p, encoding="utf-8") as fh:
            return json.load(fh)
    except (OSError, ValueError):
        return {}


# ---------- relecture des lectures IA du guide (lot G135) : la page du livre à côté de ce que l'assistant en a tiré ----------
RLX_STATUS = ("", "ok", "corriger")


def _rlx_sources(server):
    """Fichiers relevés du guide de la forêt (groupes, clé des niveaux trophiques, clé des stations) et leur relecture."""
    gp = (server.session.build_args or {}).get("--groupes-indicateurs")
    if not gp or not os.path.exists(gp):
        return None
    g = json.load(open(gp, encoding="utf-8"))
    kp = gp.replace("-groupes-indicateurs.json", "-cle-stations.json")
    k = json.load(open(kp, encoding="utf-8")) if kp != gp and os.path.exists(kp) else None
    return {"groups_path": gp, "groups": g, "key": k, "review_path": gp.replace(".json", ".relecture.json")}


def _rlx_items(src: dict) -> list[dict]:
    g, k = src["groups"], src["key"]
    off = 3                                     # page imprimée + 3 = page du fichier (p. 48 imprimée = page 51 du fichier)
    items = []
    for i, gr in enumerate(g.get("groups") or []):
        lat = gr.get("latin_as_printed") or []
        names = (gr.get("frequent") or []) + (gr.get("other") or [])
        items.append({"id": f"GR{i + 1}", "page": int(gr.get("printed_page") or 0) + off, "printed": gr.get("printed_page"), "kind": "Groupe d'espèces",
                      "title": gr.get("label", ""), "lines": [gr.get("description", "")] + [n + (f" ({lat[j]})" if j < len(lat) else "") for j, n in enumerate(names)]})
    tk = g.get("trophic_key") or {}
    res = tk.get("results") or {}
    nm = lambda x: res.get(x) or ("question " + x)   # noqa: E731
    for st in tk.get("steps") or []:
        items.append({"id": "TK_" + st["id"], "page": 50 + off, "printed": 50, "kind": "Clé des niveaux trophiques", "title": st["id"],
                      "lines": [st.get("text", ""), "Oui → " + nm(st.get("yes", "")), "Non → " + nm(st.get("no", ""))]})
    for gk, gv in (tk.get("groups") or {}).items():
        items.append({"id": "TKG_" + gk, "page": 50 + off, "printed": 50, "kind": "Clé des niveaux trophiques, encadré", "title": gk + " (" + gv.get("label", "") + ")",
                      "lines": [", ".join(gv.get("species") or [])]})
    if k:
        types = k.get("types") or {}
        by = {x["id"]: x for x in k.get("steps") or []}
        def to(x):
            if x in types:
                return "TYPE " + types[x]["code"] + " (" + types[x]["page"] + ")"
            if x == "NONE":
                return "fin de la clé (aucune sortie)"
            return "question " + x + (" : " + by[x]["text"][:60] + "…" if x in by else "")
        for st in k.get("steps") or []:
            m = re.search(r"p\. (\d+)", st.get("series", ""))
            p = int(m.group(1)) if m else 0
            lines = [st.get("text", "")]
            if st.get("trophic"):
                lines += [res.get(lv, lv) + " → " + to(t) for lv, t in st["trophic"]]
            else:
                lines += ["Oui → " + to(st.get("yes", "")), "Non → " + to(st.get("no", ""))]
            items.append({"id": "CK_" + st["id"], "page": p + off, "printed": p, "kind": st.get("series", ""), "title": st["id"], "lines": lines})
        for lk, lv in (k.get("lists") or {}).items():
            m = re.search(r"p\. (\d+)", lv.get("label", ""))
            p = int(m.group(1)) if m else 0
            items.append({"id": "CKL_" + lk, "page": p + off, "printed": p, "kind": "Encadré d'espèces", "title": lv.get("label", ""), "lines": [", ".join(lv.get("species") or [])]})
    return items


# ---------- relectures IA à l'aveugle du relevé du guide (lot G157) : montrées à côté de chaque élément, jamais une coche ----------
RLX2_SCHEMA = "psg-relectures-ia@2"
RLX2_NATURES = ("faute", "coquille_livre", "tournure", "ajout", "remarque")
RLX2_CHECKS = ("confirme", "appui", "livre", "doute", "corrige")
RLX2_ABSENT = {"available": False, "reason": ""}
RLX2_UNREADABLE = "Le fichier des relectures IA est illisible : rien n'en est montré."
RLX2_SHAPE = "Le fichier des relectures IA n'a pas la forme attendue : rien n'en est montré."
RLX2_STALE = "Le relevé ou la clé ont changé depuis les relectures IA : elles ne sont pas montrées."


def _sha256_file(path: str) -> str:
    import hashlib
    h = hashlib.sha256()
    with open(path, "rb") as fh:
        for chunk in iter(lambda: fh.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def _rlx_second(src: dict, items: list[dict]) -> dict:
    """Relectures IA à l'aveugle du relevé du guide, gardées à côté de lui (…relectures-ia.json) : ce que d'autres lectures IA
    ont lu autrement, élément par élément (`items` : les éléments de l'écran de relecture). Lecture seule. Ce ne sont pas des
    vérifications : rien n'est coché ici, et les coches du rédacteur ne sont ni lues ni touchées. Elles ne sont montrées que
    si elles portent sur le relevé et la clé tels qu'ils sont aujourd'hui (empreintes) ; sinon la raison est dite et rien
    n'est montré. Un élément n'est dit « sans écart » que si le fichier le dit lui-même ; ce qui n'est pas compris est dit
    tel (« unclear »), jamais pris pour un accord."""
    gp = src["groups_path"]
    if not gp.endswith(".json"):
        return dict(RLX2_ABSENT)
    p = gp[:-len(".json")] + ".relectures-ia.json"
    if not os.path.exists(p):
        return dict(RLX2_ABSENT)
    try:
        with open(p, encoding="utf-8") as fh:
            d = json.load(fh)
    except (OSError, ValueError, RecursionError):
        return {"available": False, "reason": RLX2_UNREADABLE}
    if not isinstance(d, dict) or d.get("schema") != RLX2_SCHEMA or not isinstance(d.get("items"), dict) or d.get("verified_by_user") is not False:
        return {"available": False, "reason": RLX2_SHAPE}
    kp = gp.replace("-groupes-indicateurs.json", "-cle-stations.json")
    try:      # la clé qui n'existe plus n'a pas d'empreinte : des relectures faites avec une clé ne sont alors plus montrées
        key_sha = _sha256_file(kp) if kp != gp and os.path.exists(kp) else None
        same = d.get("of_sha256") == _sha256_file(gp) and d.get("key_sha256") == key_sha
    except OSError:
        same = False
    if not same:
        return {"available": False, "reason": RLX2_STALE}

    def txt(v, n=700) -> str:
        if not isinstance(v, str):
            return ""
        v = re.sub(r"[\ud800-\udfff]", "", v).strip()           # un demi-caractère isolé ne peut pas être envoyé à la page
        return v if len(v) <= n else v[:n - 1].rstrip() + "…"  # un texte coupé le montre

    def rows(v, key) -> list:
        return [q for q in (v.get(key) if isinstance(v.get(key), list) else []) if isinstance(q, dict)]

    ids = [x["id"] for x in items]
    known, out = set(ids), {}
    for i, v in d["items"].items():
        if i not in known or not isinstance(v, dict):
            continue
        pts = [{"where": txt(q.get("where"), 80), "first": txt(q.get("first")), "book": txt(q.get("book")), "nature": q["nature"], "note": txt(q.get("note"))}
               for q in rows(v, "points") if isinstance(q.get("nature"), str) and q["nature"] in RLX2_NATURES and (txt(q.get("first")) or txt(q.get("book")))][:20]
        cks = [{"kind": c["kind"], "text": txt(c.get("text"), 900)}
               for c in rows(v, "checks") if isinstance(c.get("kind"), str) and c["kind"] in RLX2_CHECKS and txt(c.get("text"))][:20]
        # l'écart se juge sur les points lisibles ; « sans écart » demande que le fichier le dise et ne donne aucun point
        verdict = "differ" if pts else "same" if v.get("verdict") == "same" and not v.get("points") else "unclear"
        out[i] = {"verdict": verdict, "points": pts, "checks": cks}
    day = txt(d.get("read_at"), 10)
    try:
        day = datetime.date.fromisoformat(day).isoformat() if re.fullmatch(r"[0-9]{4}-[0-9]{2}-[0-9]{2}", day) else ""
    except ValueError:
        day = ""

    def count(test) -> int:
        return sum(1 for v in out.values() if test(v))
    return {"available": True, "reason": "", "read_at": day, "outside": txt(d.get("outside_items"), 600), "items": out,
            "counts": {"total": len(ids), "read": len(out), "same": count(lambda v: v["verdict"] == "same"), "differ": count(lambda v: v["verdict"] == "differ"),
                       "unclear": count(lambda v: v["verdict"] == "unclear"),
                       "faute": count(lambda v: any(q["nature"] == "faute" for q in v["points"])),
                       "doute": count(lambda v: any(c["kind"] == "doute" for c in v["checks"])),
                       "livre": count(lambda v: any(c["kind"] == "livre" for c in v["checks"])),
                       "corrige": count(lambda v: any(c["kind"] == "corrige" for c in v["checks"]))}}


def relecture_get(server, second: bool = True) -> dict:
    """Écran de relecture du guide. `second` : joindre les relectures IA à l'aveugle (l'état de la flore n'en a pas besoin)."""
    src = _rlx_sources(server)
    if not src:
        return {"available": False, "reason": "aucun guide relevé pour cette forêt (clé --groupes-indicateurs absente)"}
    pdf = src["groups"].get("file", "")
    ok = os.path.exists(pdf)
    sha_ok = None
    if ok:
        import hashlib
        h = hashlib.sha256()
        with open(pdf, "rb") as fh:
            for chunk in iter(lambda: fh.read(1 << 20), b""):
                h.update(chunk)
        sha_ok = h.hexdigest() == src["groups"].get("file_sha256")
    items = _rlx_items(src)
    out = {"available": True, "source": src["groups"].get("source", ""), "key_source": (src["key"] or {}).get("source", ""),
           "pdf": os.path.basename(pdf), "pdf_ok": ok, "sha_ok": sha_ok, "items": items,
           "reviews": _json_or_empty(src["review_path"]).get("reviews") or {},
           "notes": (src["key"] or {}).get("reading_notes") or []}
    if second:                         # lot G157 : relectures IA à l'aveugle ; leur panne ne doit jamais fermer l'écran de relecture
        try:
            out["second"] = _rlx_second(src, items)
        except Exception:              # noqa: BLE001  (fichier voisin imprévisible : dit illisible, rien n'en est montré)
            out["second"] = {"available": False, "reason": RLX2_UNREADABLE}
    return out


def relecture_page(server, b) -> dict:
    """Image d'une page du livre (rendue à la demande, jamais enregistrée) ; seulement les pages des éléments relevés."""
    import base64
    src = _rlx_sources(server)
    if not src:
        raise InputError("aucun guide relevé")
    pages = {x["page"] for x in _rlx_items(src)}
    p = (b or {}).get("page")
    if not isinstance(p, int) or isinstance(p, bool) or p not in pages:
        raise InputError("page non relevée")
    import pymupdf
    doc = pymupdf.open(src["groups"]["file"])
    png = doc[p - 1].get_pixmap(dpi=int((b or {}).get("dpi") or 110) if (b or {}).get("dpi") in (110, 170) else 110).tobytes("png")
    return {"page": p, "data": "data:image/png;base64," + base64.b64encode(png).decode("ascii")}


def relecture_save(server, b) -> dict:
    """Ce que le rédacteur a relu, élément par élément : conforme au livre, ou à corriger avec sa note. Le fichier relevé
    n'est jamais modifié ici ; la relecture est gardée à côté (…relecture.json), datée."""
    src = _rlx_sources(server)
    if not src:
        raise InputError("aucun guide relevé")
    rv = (b or {}).get("reviews") if isinstance(b, dict) else None
    if not isinstance(rv, dict):
        raise InputError("relecture illisible")
    ids = {x["id"] for x in _rlx_items(src)}
    old = _json_or_empty(src["review_path"]).get("reviews") or {}
    out = {}
    for i, v in rv.items():
        if i not in ids or not isinstance(v, dict):
            raise InputError(f"élément inconnu : {i}")
        st, note = str(v.get("status") or ""), _g_txt(v.get("note"), f"{i}, note", 1000)
        if st not in RLX_STATUS:
            raise InputError(f"{i} : état « {st} » illisible")
        if st or note:
            same = old.get(i) and old[i].get("status") == st and old[i].get("note") == note
            out[i] = {"status": st, "note": note, "date": old[i]["date"] if same else datetime.date.today().isoformat()}
    p = src["review_path"]
    with open(p + ".partiel", "w", encoding="utf-8", newline="\n") as fh:
        json.dump({"schema": "psg-relecture-lecture-ia@1", "of": os.path.basename(src["groups_path"]), "reviews": out}, fh, ensure_ascii=False, indent=1)
    os.replace(p + ".partiel", p)
    return {"ok": True, "reviews": out}


def _why_unreadable(e: Exception) -> str:
    """Raison, en clair, pour laquelle un fichier n'a pas pu être lu (écran « Flore : où en est-on ») : jamais un nom
    technique d'erreur. Trois cas, ceux que Python distingue : fichier qui ne s'ouvre pas, contenu qui n'est pas du JSON
    lisible, contenu lisible mais sans la forme attendue."""
    if isinstance(e, OSError):
        return "il ne peut pas être ouvert"
    if isinstance(e, ValueError):                      # json.JSONDecodeError et UnicodeDecodeError en sont
        return "son contenu ne peut pas être lu"
    return "son contenu n'a pas la forme attendue"


def _answers_problem(path: str) -> str:
    """"" si le fichier des réponses à la clé des types de stations est absent ou lisible ; sinon la raison, en clair.
    La forme attendue est celle qu'écrit cle_save : {"answers": {unité: {question: réponse}}}."""
    if not os.path.exists(path):
        return ""
    try:
        with open(path, encoding="utf-8") as fh:
            doc = json.load(fh)
    except (OSError, ValueError) as e:
        return _why_unreadable(e)
    ans = doc.get("answers") if isinstance(doc, dict) else None
    if not isinstance(doc, dict) or not isinstance(ans or {}, dict) or not all(isinstance(v, dict) for v in (ans or {}).values()):
        return _why_unreadable(TypeError())
    return ""


def flore_etat_get(server, b) -> dict:
    """Écran « Flore : où en est-on » : comptes de ce que l'application détient déjà (module flore_etat, fonctions pures).
    Lecture seule : rien n'est écrit, rien n'est coché. `flora` : lignes de l'écran, enregistrées ou non ; à défaut,
    celles de la fiche. Le module flore n'est pas terminé."""
    import flore_etat
    se = server.session
    rows = (b or {}).get("flora") if isinstance(b, dict) else None
    if rows is None:
        rows = getattr(se, "flora", None) or []
    if not isinstance(rows, list) or len(rows) > 20000 or not all(isinstance(r, dict) for r in rows):
        raise InputError("lignes de flore illisibles")
    try:
        rlx = relecture_get(server, second=False)      # seules les coches du rédacteur comptent ici
        if not rlx.get("available"):                # la raison de relecture_get nomme un réglage du programme : dite ici en clair
            rlx = dict(rlx, reason="aucun guide relevé pour cette forêt")
    except (OSError, ValueError, KeyError, TypeError, AttributeError) as e:   # relevé du guide illisible : dit, jamais remplacé par un compte nul
        rlx = {"available": False, "reason": "le relevé du guide est illisible : " + _why_unreadable(e)}
    gp = (getattr(se, "build_args", None) or {}).get("--groupes-indicateurs") or ""
    kp = gp.replace("-groupes-indicateurs.json", "-cle-stations.json")
    key_loaded = bool(gp) and kp != gp and os.path.exists(gp) and os.path.exists(kp)
    # une clé présente mais illisible n'est pas une clé absente : la raison est dite, fichier par fichier (réponses, puis clé)
    walks, walk_error = {}, ""
    if key_loaded:
        why = _answers_problem(cle_path(se))
        if why:
            walk_error = "le fichier de vos réponses est illisible (" + why + ")"
        else:
            try:
                walks = fref.station_key_walk(gp, cle_path(se))
            except (OSError, ValueError, KeyError, TypeError, AttributeError) as e:
                walks, walk_error = {}, "un fichier du guide (sa clé ou sa lecture) est illisible (" + _why_unreadable(e) + ")"
    return flore_etat.state(rows, [u["code"] for u in getattr(se, "units", None) or []], getattr(se, "flore", None), rlx, walks, key_loaded,
                            walk_error)


CLE_ANS = re.compile(r"^(oui|non|R_[A-Z]{2,4})$")


def cle_path(se) -> str:
    return os.path.join(os.path.dirname(os.path.abspath(se.form)), "cle_stations.json")


def cle_get(server) -> dict:
    """Réponses du rédacteur à la clé des types de stations du guide (lot G134), par unité : {unité: {question: réponse}}."""
    return {"answers": _json_or_empty(cle_path(server.session)).get("answers") or {}}


def cle_save(server, b) -> dict:
    """Chaque réponse est celle du rédacteur (oui, non, ou un niveau trophique de la clé) ; rien n'est déduit ici."""
    ans = (b or {}).get("answers") if isinstance(b, dict) else None
    if not isinstance(ans, dict) or len(ans) > 500:
        raise InputError("réponses illisibles")
    units = {u["code"] for u in server.session.units}
    out = {}
    for u, m in ans.items():
        if u not in units:
            raise InputError(f"unité inconnue : {u}")
        if not isinstance(m, dict) or len(m) > 80:
            raise InputError(f"{u} : réponses illisibles")
        for q, v in m.items():
            if not re.fullmatch(r"[A-Z0-9_]{1,12}", str(q)) or not CLE_ANS.match(str(v)):
                raise InputError(f"{u} : réponse « {q} = {v} » illisible")
        if m:
            out[u] = {str(q): str(v) for q, v in m.items()}
    p = cle_path(server.session)
    with open(p + ".partiel", "w", encoding="utf-8", newline="\n") as fh:
        json.dump({"schema": "psg-cle-stations-reponses@1", "answers": out}, fh, ensure_ascii=False, indent=1)
    os.replace(p + ".partiel", p)
    return {"ok": True, "answers": out}


def _prog_due(y, v: dict) -> tuple:
    """Règle des rappels (« en retard », « cette année ») pour une ligne du programme : (année où elle est attendue, état
    qui compte). Une ligne reportée est attendue à son année de report et redevient sans réponse ; les autres gardent leur
    année de programme et leur état déclaré. Est en retard une ligne sans réponse attendue avant l'année de référence.
    L'année de report n'est retenue que si elle s'écrit comme une année (quatre chiffres, le motif de _prog_line et de
    _bilan) : toute autre valeur vaut « année de report non écrite », jamais une erreur."""
    if v.get("state") == "reporte" and re.fullmatch(r"[1-9][0-9]{3}", str(v.get("to_year") or "")):
        y = int(str(v["to_year"]))
    return y, (v.get("state", "") if v.get("state") != "reporte" else "")


def _prog_status(y, v: dict, ref: int) -> tuple:
    """Où en est une ligne du programme à l'année de référence, d'après la règle des rappels (_prog_due) et rien d'autre :
    (année où elle est attendue, statut). « fait » et « abandonne » : ce qui est déclaré ; sinon, pour une ligne sans
    réponse (ou reportée, qui redevient sans réponse à son année de report) : « retard » si elle est attendue avant
    l'année de référence, « annee » si elle est attendue cette année-là, « plus_tard » après, « sans_annee » quand aucune
    année n'est écrite. « autre » : état déclaré que l'application ne connaît pas (jamais compté en retard, comme les rappels).
    Partagé par le bilan annuel et le calendrier de gestion, pour que les deux disent toujours la même chose."""
    due, st = _prog_due(y, v)
    if st:
        return due, st if st in ("fait", "abandonne") else "autre"
    if not due:
        return due, "sans_annee"
    return due, "retard" if due < ref else "annee" if due == ref else "plus_tard"


def _phase_prog(prog: list, items: dict) -> dict:
    """Pages d'entrée (16/12, « il n'y a pas d'informations ») : prochaines interventions, retards, cette année, d'après
    les lignes du programme et ce que le propriétaire a déclaré (mêmes clés que la page du PSG : type|unité|année|nature|rang)."""
    now, seen, out = datetime.date.today().year, {}, []
    for r in prog:
        if not any(v for k, v in r.items() if k != "row"):
            continue
        t = "cuts" if "cut" in r else "works"
        nat = str(r.get("cut" if t == "cuts" else "work") or "").strip()
        base = "|".join([t, r.get("unit") or "", r.get("year") or "", nat.lower()])
        seen[base] = seen.get(base, 0) + 1
        v = items.get(base + "|" + str(seen[base])) or {}
        try:
            y = int(str(r.get("year") or "").strip())
        except ValueError:
            y = None
        y, st = _prog_due(y, v)
        out.append({"t": t, "unit": r.get("unit") or "", "y": y, "nat": nat, "ha": r.get("cut_ha" if t == "cuts" else "work_ha") or "",
                    "state": st})
    todo = sorted((x for x in out if not x["state"] and x["y"]), key=lambda x: (x["y"], x["unit"]))
    return {"late": sum(1 for x in todo if x["y"] < now), "this_year": sum(1 for x in todo if x["y"] == now),
            "cuts": sum(1 for x in out if x["t"] == "cuts"), "works": sum(1 for x in out if x["t"] == "works"),
            "next": [x for x in todo if x["y"] >= now][:4], "late_list": [x for x in todo if x["y"] < now][:4], "year": now}


def _phase_gestion(g: dict) -> dict:
    now = str(datetime.date.today().year)

    def num(v):
        try:
            return float(str(v).replace(",", ".").replace(" ", ""))
        except ValueError:
            return None
    def tot(l, year=None):
        out = 0.0
        for r in l:
            a = num(r.get("amount"))
            if a is not None and (year is None or str(r.get("date") or "").startswith(year)):
                out += float(a)
        return out
    sales, exps = g.get("sales") or [], [e for e in (g.get("expenses") or []) if e.get("status") != "devis"]
    jn = sorted(g.get("journal") or [], key=lambda r: str(r.get("date") or ""), reverse=True)
    mk = sorted(g.get("marks") or [], key=lambda r: str(r.get("date") or ""), reverse=True)
    # lot G144 : devis restés en « devis » (ni facture ni payé), pour les rappels de l'accueil ; aucun délai n'est jugé ici
    devis = [e for e in (g.get("expenses") or []) if isinstance(e, dict) and e.get("status") == "devis"]
    dated = sorted(str(e.get("date")) for e in devis if e.get("date"))
    return {"n_devis": len(devis), "devis": tot(devis), "devis_no_amount": sum(1 for e in devis if num(e.get("amount")) is None),
            "devis_oldest": dated[0] if dated else "",
            "sales": tot(sales), "sales_year": tot(sales, now), "n_sales": len(sales), "exp": tot(exps), "exp_year": tot(exps, now),
            "n_obs": len(jn), "last_obs": (jn or None) and {k: (str(jn[0].get(k) or "")[:160]) for k in ("date", "unit", "kind", "text")},
            "n_photos": sum(len(r.get("photos") or []) for r in jn), "n_marks": len(mk), "last_mark": mk[0].get("date", "") if mk else "",
            "marked": sum(int(x.get("n") or 0) for m in mk for x in (m.get("rows") or [])),     # tiges martelées, vertes et sèches
            "marked_dead": sum(int(x.get("n") or 0) for m in mk for x in (m.get("rows") or []) if x.get("dead") is True)}   # lot G145 : dont sèches


def phases_list(server) -> dict:
    """Demande de Loumaye (16/12) : pour chaque PSG du PC, où il en est après la rédaction (envoi, décision) et son suivi
    (lignes du programme, déclarées faites, reportées, abandonnées). Lecture seule ; rien n'est déduit."""
    out = []
    for e in psg_list(server)["psg"]:
        x = dict(e, transition={}, suivi={})
        if not e["error"]:
            try:
                cfg = _json_or_empty(e["config"])
                form = latest_version(cfg["form"]) if os.path.exists(cfg.get("form", "")) else cfg["form"]
                folder = os.path.dirname(os.path.abspath(form))
                t = _json_or_empty(os.path.join(folder, "transition.json"))
                reqs = t.get("requests") or []
                x["transition"] = {"sent": t.get("sent", ""), "decision": t.get("decision", ""), "decision_date": t.get("decision_date", ""),
                                   "open": sum(1 for r in reqs if r.get("date") and not r.get("answered")), "requests": len(reqs),
                                   "mode": t.get("mode", ""), "to": t.get("to", ""), "receipt": t.get("receipt", ""), "council": t.get("council", ""),
                                   "approval_ref": t.get("approval_ref", ""), "checked": sum(1 for v in (t.get("checked") or {}).values() if v),
                                   "open_list": [{"date": r.get("date", ""), "what": str(r.get("what", ""))[:160]} for r in reqs if r.get("date") and not r.get("answered")][:4]}
                items = (_json_or_empty(os.path.join(folder, "suivi.json")).get("items") or {})
                st = [v.get("state", "") for v in items.values()]
                prog = f.read_programme(form) if os.path.exists(form) else None
                x["suivi"] = {"planned": len([r for r in (prog or []) if any(v for k, v in r.items() if k not in ("row",))]),
                              "fait": st.count("fait"), "reporte": st.count("reporte"), "abandonne": st.count("abandonne")}
                x["suivi"].update(_phase_prog(prog or [], items))
                x["gestion"] = _phase_gestion(_json_or_empty(os.path.join(folder, "gestion.json")))
                if e.get("current") and getattr(server, "session", None) is not None:      # lot G144 : reçu du téléphone, pas encore repris
                    _, pj, pm = _phone_pending(server)
                    x["phone"] = {"journal": len(pj), "marks": len(pm)}
            except (OSError, KeyError, ValueError, TypeError, SystemExit) as err:
                x["error"] = f"dossier illisible : {err}"
        out.append(x)
    root = getattr(server, "data_root", os.path.join(nv.ROOT, "data"))
    return {"psg": out, "today": datetime.date.today().isoformat(), "dossiers": cbps.phases(root)}   # lot G181 : CBPS et RTG


def cbps_suivi_get(server, b) -> dict:
    """Lot G181 : suivi d'un CBPS ou d'un RTG après la rédaction (lecture) ; le dossier lui-même n'est pas touché."""
    root = getattr(server, "data_root", os.path.join(nv.ROOT, "data"))
    ident = str(_cbps_body(b).get("id", ""))
    d, n = cbps.load(root, ident)
    s = cbps.load_suivi(root, ident)
    return {"id": ident, "version": n, "data": s, "phase": cbps.phase(d, s), "today": datetime.date.today().isoformat()}


def cbps_suivi_save(server, b) -> dict:
    root = getattr(server, "data_root", os.path.join(nv.ROOT, "data"))
    b = _cbps_body(b)
    ident = str(b.get("id", ""))
    d, _ = cbps.load(root, ident)
    s = cbps.save_suivi(root, ident, b.get("data"))
    return {"id": ident, "data": s, "phase": cbps.phase(d, s)}


# ---------- RTG / CBPS (lot G78) ----------
def _cbps_ref(server):
    return cbps.load_ref(getattr(server, "data_root", os.path.join(nv.ROOT, "data")))


def cbps_state(server) -> dict:
    """Règles du CBPS relevées (ou leur absence, dite), dossiers du PC, PSG dont on peut reprendre les parcelles."""
    root = getattr(server, "data_root", os.path.join(nv.ROOT, "data"))
    ref = _cbps_ref(server)
    psgs = [{"config": p["config"], "property": p["property"], "area": p.get("area")} for p in psg_list(server)["psg"] if not p["error"]]
    return {"ref": ref, "ref_missing": "" if ref else "règles du CBPS absentes de ce PC",
            "dossiers": cbps.listing(root, ref), "psgs": psgs,
            "rules": cbps.rule_list(ref) if ref else [], "verif": cbps.load_verif(root) if ref else {}}


def _cbps_body(b) -> dict:
    if not isinstance(b, dict):
        raise InputError("requête mal formée")
    return b


def cbps_new(server, b) -> dict:
    b = _cbps_body(b)
    root = getattr(server, "data_root", os.path.join(nv.ROOT, "data"))
    name = str(b.get("name", "")).strip()
    if not name or len(name) > 80:
        raise InputError("nom du dossier : de 1 à 80 caractères")
    d = cbps.blank(name, b.get("kind", "cbps"))
    cfg = b.get("psg")
    if cfg:
        known = {x["config"] for x in nv.load_list(_list_file(server))}
        if cfg not in known:
            raise InputError("PSG inconnu de la liste du PC")
        c = json.load(open(cfg, encoding="utf-8"))
        rec = json.load(open(c["build"]["--reconstruction"], encoding="utf-8"))
        d["parcels"], d["source_psg"] = cbps.parcels_from_recon(rec), rec["property"]["name"]
        d["source_psg_config"] = cfg
        folder = os.path.dirname(os.path.abspath(cfg))
        if os.path.isdir(os.path.join(folder, "parcelles")):   # contours du cadastre gardés par le Nouveau PSG (lot G80)
            try:
                cbps.attach_geom(d["parcels"], nv.parcel_polys(folder))
            except (OSError, ValueError, KeyError, nv.NouveauError):
                pass                                            # pas de carte : le dossier reste utilisable
        got = _cbps_from_psg(server, d, c, rec)
    ident = cbps.create(root, d)
    out = {"id": ident, "dossier": d, "version": 1, "checks": cbps.check(d, _cbps_ref(server))}
    if cfg:
        out["from_psg"] = got
    return out


def _cbps_from_psg(server, d: dict, c: dict, rec: dict) -> dict:
    """Lot G118 : types de peuplement, objectifs et programme repris de la dernière fiche du PSG (à relire)."""
    prog = wishes = itins = None
    form = c.get("form")
    if form and os.path.isfile(latest_version(form)):
        from psg_form import read_itineraries, read_programme, read_wishes
        try:
            f = latest_version(form)
            prog, wishes, itins = read_programme(f), read_wishes(f), read_itineraries(f)   # lot G182 : itinéraires
        except (OSError, ValueError, KeyError, SystemExit):
            prog = wishes = itins = None                       # fiche illisible : seules les parcelles sont reprises
    enj = (c.get("build") or {}).get("--enjeux")                # lot G180 : sites Natura 2000 trouvés par le PSG
    enjeux = _json_or_empty(enj) if enj and os.path.isfile(enj) else None
    return cbps.from_psg(d, rec, prog, wishes, _cbps_ref(server), enjeux, itins)


def cbps_from_psg(server, b) -> dict:
    """Reprendre du PSG dans un dossier ouvert (bouton de l'écran) ; renvoie le dossier complété, non enregistré."""
    b = _cbps_body(b)
    d = cbps.validate(b.get("dossier"))
    cfg = d.get("source_psg_config") or b.get("psg") or ""
    if cfg not in {x["config"] for x in nv.load_list(_list_file(server))}:
        raise InputError("PSG inconnu de la liste du PC")
    c = json.load(open(cfg, encoding="utf-8"))
    rec = json.load(open(c["build"]["--reconstruction"], encoding="utf-8"))
    d["source_psg_config"], d["source_psg"] = cfg, d.get("source_psg") or rec["property"]["name"]
    if not d.get("parcels"):
        d["parcels"] = cbps.parcels_from_recon(rec)
    got = _cbps_from_psg(server, d, c, rec)
    return {"dossier": d, "from_psg": got, "checks": cbps.check(d, _cbps_ref(server))}


def cbps_open(server, b) -> dict:
    root = getattr(server, "data_root", os.path.join(nv.ROOT, "data"))
    d, n = cbps.load(root, str(_cbps_body(b).get("id", "")))
    return {"id": b["id"], "dossier": d, "version": n, "checks": cbps.check(d, _cbps_ref(server))}


def cbps_save(server, b) -> dict:
    b = _cbps_body(b)
    root = getattr(server, "data_root", os.path.join(nv.ROOT, "data"))
    d = cbps.validate(b.get("dossier"))
    n = cbps.save(root, str(b.get("id", "")), d, auto=bool(b.get("auto")))
    return {"id": b["id"], "version": n, "checks": cbps.check(d, _cbps_ref(server))}


def cbps_check(server, b) -> dict:
    return {"checks": cbps.check(cbps.validate(_cbps_body(b).get("dossier")), _cbps_ref(server))}


def trash_put(server, b) -> dict:
    """« Supprimer » (lot G80) : un PSG de la liste (sauf celui qui est ouvert) ou un dossier CBPS / RTG part dans la corbeille."""
    b = _cbps_body(b)
    root = getattr(server, "data_root", os.path.join(nv.ROOT, "data"))
    kind = b.get("kind")
    if kind == "psg":
        lf = _list_file(server)
        lst = nv.load_list(lf)
        e = next((x for x in lst if x.get("config") == b.get("config")), None)
        if not e:
            raise InputError("PSG inconnu de la liste du PC")
        if e["config"] == server.config:
            raise InputError("ce PSG est ouvert : ouvrez-en un autre avant de le supprimer")
        src = os.path.dirname(os.path.abspath(os.path.join(nv.ROOT, e["config"]) if not os.path.isabs(e["config"]) else e["config"]))
        ident = cb.put(root, src, "psg", e.get("property") or os.path.basename(src), e)
        with open(lf, "w", encoding="utf-8") as f:
            json.dump([x for x in lst if x is not e], f, ensure_ascii=False, indent=1)
        return {"id": ident}
    if kind == "cbps":
        d, _ = cbps.load(root, str(b.get("id", "")))
        return {"id": cb.put(root, os.path.join(cbps.root(root), b["id"]), d.get("kind", "cbps"), d.get("name", b["id"]))}
    raise InputError("type à supprimer inconnu")


def trash_restore(server, b) -> dict:
    b = _cbps_body(b)
    return cb.restore(getattr(server, "data_root", os.path.join(nv.ROOT, "data")), str(b.get("id", "")), _list_file(server))


def cbps_word(server, b) -> dict:
    """Word du dernier enregistrement, écrit dans le dossier puis ouvert (chemin calculé ici, jamais envoyé par la page)."""
    b = _cbps_body(b)
    ref = _cbps_ref(server)
    if not ref:
        raise InputError("règles du CBPS absentes de ce PC : Word non produit")
    root = getattr(server, "data_root", os.path.join(nv.ROOT, "data"))
    r = cbps.word(root, str(b.get("id", "")), ref)
    opened = False
    if b.get("open") and hasattr(os, "startfile"):
        os.startfile(r["out"])  # noqa: S606 — fichier écrit à l'instant par ce serveur
        opened = True
    return {"name": r["name"], "folder": os.path.dirname(r["out"]), "counts": r["counts"], "opened": opened}


def cbps_form(server, b) -> dict:
    """Lot G118 : formulaire officiel du CNPF rempli (PDF), écrit dans le dossier puis ouvert."""
    b = _cbps_body(b)
    ref = _cbps_ref(server)
    if not ref:
        raise InputError("règles du CBPS absentes de ce PC : formulaire non produit")
    root = getattr(server, "data_root", os.path.join(nv.ROOT, "data"))
    try:
        r = cbps.form(root, str(b.get("id", "")), ref)
    except ImportError:
        raise InputError("pymupdf absent de ce PC : utilisez le Word") from None
    opened = False
    if b.get("open") and hasattr(os, "startfile"):
        os.startfile(r["out"])  # noqa: S606 — fichier écrit à l'instant par ce serveur
        opened = True
    return {"name": r["name"], "folder": os.path.dirname(r["out"]), "opened": opened,
            "parcels_over": r["parcels_over"], "lines_over": r["lines_over"]}


def cbps_verif(server, b) -> dict:
    b = _cbps_body(b)
    ref = _cbps_ref(server)
    if not ref:
        raise InputError("règles du CBPS absentes de ce PC")
    root = getattr(server, "data_root", os.path.join(nv.ROOT, "data"))
    return {"verif": cbps.set_verif(root, ref, str(b.get("rule", "")), str(b.get("state", "")), str(b.get("note", "") or ""))}


def psg_open(server, config: str | None) -> dict:
    """Ouvre un autre PSG de la liste ; la page se recharge ensuite (ce qui n'est pas enregistré est perdu : la page demande)."""
    known = {x["config"] for x in nv.load_list(_list_file(server))}
    if not config or config not in known:
        raise InputError("PSG inconnu de la liste du PC")
    server.session = open_config(config)
    server.config = config
    return {"opened": server.session.recon["property"]["name"]}


def _units_cfg(server) -> tuple[dict, str]:
    """Configuration de la forêt ouverte, si elle a été créée dans l'appli (seul cas où le découpage est modifiable)."""
    cfg = json.load(open(server.config, encoding="utf-8")) if server.config and os.path.exists(server.config) else {}
    if not cfg.get("nouveau"):
        raise InputError("découpage modifiable seulement pour une forêt créée dans l'appli (Nouveau PSG)")
    return cfg, os.path.dirname(os.path.abspath(server.config))


def rediger(b) -> dict:
    """Rédaction automatique de réponses (lot G49) : {"answers": {clé: réponse}} → {"texts": {clé: texte}}."""
    raw = (b or {}).get("answers") if isinstance(b, dict) else None
    if not isinstance(raw, dict) or not all(isinstance(v, str) for v in raw.values()) or len(raw) > 200:
        raise InputError("réponses illisibles")
    return {"texts": {k: rd.write(k, v) for k, v in raw.items()}}


def corriger(b) -> dict:
    """Correcteur hors ligne (lot G50, Grammalecte) : {"text"} → corrections proposées, rien n'est modifié ici."""
    t = (b or {}).get("text") if isinstance(b, dict) else None
    if not isinstance(t, str) or len(t) > 20000:
        raise InputError("texte illisible ou trop long")
    return correcteur.check(t)


PREDIAG_V = re.compile(r"^prediag(?:_v(\d+))?\.json$")


def _find_reference(data_root: str, name: str) -> str | None:
    for dp, _, fs in os.walk(os.path.join(data_root, "reference")):
        if name in fs:
            return os.path.join(dp, name)
    return None


# lot G112 : équipements dessinés par le rédacteur sur la carte de l'application (Lambert-93), repris en annexe 3
EQ_TYPES = {"point": ["Place de dépôt", "Place de retournement", "Barrière", "Mare", "Point d'eau", "Cabane, abri", "Pont, passage busé",
                      "Autre équipement"],
            "line": ["Piste", "Route forestière", "Chemin", "Cloisonnement d'exploitation", "Fossé", "Clôture", "Autre tracé"]}


def read_equipments(path: str) -> list:
    if not os.path.exists(path):
        return []
    return list((json.load(open(path, encoding="utf-8")) or {}).get("items") or [])


def check_equipments(items) -> list:
    if not isinstance(items, list) or len(items) > 200:
        raise InputError("équipements : liste de 200 éléments au plus")
    out = []
    for n, it in enumerate(items, 1):
        if not isinstance(it, dict) or it.get("geom") not in EQ_TYPES:
            raise InputError(f"équipement {n} : forme inconnue")
        if it.get("type") not in EQ_TYPES[it["geom"]]:
            raise InputError(f"équipement {n} : type inconnu")
        pts = it.get("l93")
        need = 1 if it["geom"] == "point" else 2
        if not isinstance(pts, list) or len(pts) < need or (it["geom"] == "point" and len(pts) != 1) or len(pts) > 500:
            raise InputError(f"équipement {n} : {'un point' if need == 1 else 'au moins deux points'} attendu(s)")
        clean = []
        for p in pts:
            if not (isinstance(p, list) and len(p) == 2 and all(isinstance(v, (int, float)) for v in p)
                    and 1e5 < p[0] < 1.3e6 and 6e6 < p[1] < 7.2e6):
                raise InputError(f"équipement {n} : coordonnées hors de France métropolitaine (Lambert-93)")
            clean.append([round(float(p[0]), 1), round(float(p[1]), 1)])
        note = str(it.get("note") or "").strip()
        if len(note) > 120:
            raise InputError(f"équipement {n} : précision de 120 caractères au plus")
        out.append({"type": it["type"], "geom": it["geom"], "note": note, "unit": str(it.get("unit") or "")[:20], "l93": clean})
    return out


def equipments_save(server, b: dict) -> dict:
    se = server.session
    items = check_equipments((b or {}).get("items"))
    path = se.equip_path()
    nv._backup(path)
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        json.dump({"note": "équipements dessinés dans l'application (Lambert-93), lot G112", "items": items}, fh, ensure_ascii=False, indent=1)
    return {"ok": True, "items": items}


# lot G112 : écran « Économie ». Seulement ce que le rédacteur saisit : volume vendu et prix par coupe, coût à l'hectare par
# nature de travaux. L'application multiplie et additionne ; aucun prix, aucun barème, aucune conversion n'est fourni.
def eco_path(se) -> str:
    return os.path.join(os.path.dirname(os.path.abspath(se.form)), "economie.json")


def eco_get(server) -> dict:
    se = server.session
    p = eco_path(se)
    data = json.load(open(p, encoding="utf-8")) if os.path.exists(p) else {}
    syn = se.placettes_synthesis() or {}
    return {"cuts": data.get("cuts") or {}, "works": data.get("works") or {},
            "volumes": {u: x.get("v_ha") for u, x in (syn.get("units") or {}).items()}}


def _eco_num(v, what: str) -> str:
    t = str(v if v is not None else "").strip().replace(" ", "").replace(",", ".")
    if t == "":
        return ""
    try:
        x = float(t)
    except ValueError:
        raise InputError(f"{what} : nombre attendu (« {v} »)")
    if not (0 <= x <= 1e7):
        raise InputError(f"{what} : entre 0 et 10 000 000")
    return t


def eco_save(server, b: dict) -> dict:
    se = server.session
    if not isinstance(b, dict) or not isinstance(b.get("cuts", {}), dict) or not isinstance(b.get("works", {}), dict):
        raise InputError("requête illisible")
    cuts = {}
    for k, v in b.get("cuts", {}).items():
        if not isinstance(v, dict) or len(str(k)) > 200:
            raise InputError("coupe illisible")
        rec = {"volume": _eco_num(v.get("volume"), f"volume vendu ({k})"), "price": _eco_num(v.get("price"), f"prix ({k})")}
        if any(rec.values()):
            cuts[str(k)] = rec
    works = {}
    for k, v in b.get("works", {}).items():
        if len(str(k)) > 120:
            raise InputError("nature de travaux trop longue")
        n = _eco_num(v, f"coût à l'hectare ({k})")
        if n:
            works[str(k)] = n
    p = eco_path(se)
    nv._backup(p)
    with open(p, "w", encoding="utf-8", newline="\n") as fh:
        json.dump({"note": "prix saisis par le rédacteur (€), lot G112", "cuts": cuts, "works": works}, fh, ensure_ascii=False, indent=1)
    return {"ok": True, "cuts": cuts, "works": works}


# ----- lot G120 (demande de Loumaye, 16/12) : « En application », suivi des coupes et travaux réalisés -----
SUIVI_STATES = ("", "fait", "reporte", "abandonne")


def suivi_path(se) -> str:
    return os.path.join(os.path.dirname(os.path.abspath(se.form)), "suivi.json")


def suivi_get(server) -> dict:
    p = suivi_path(server.session)
    data = {}
    if os.path.exists(p):
        with open(p, encoding="utf-8") as fh:
            data = json.load(fh)
    return {"items": data.get("items") or {}, "today": datetime.date.today().isoformat()}


def suivi_save(server, b: dict) -> dict:
    """Ce que le propriétaire déclare réalisé (aucune déduction) : état, date, surface réalisée, année de report, note.
    Clé d'une ligne : « type|unité|année|nature|rang » (calculée par la page)."""
    if not isinstance(b, dict) or not isinstance(b.get("items"), dict) or len(b["items"]) > 2000:
        raise InputError("requête illisible")
    out = {}
    for k, v in b["items"].items():
        if not isinstance(v, dict) or len(str(k)) > 260:
            raise InputError("ligne de suivi illisible")
        st = str(v.get("state") or "")
        if st not in SUIVI_STATES:
            raise InputError(f"état inconnu : {st}")
        date = str(v.get("date") or "").strip()
        if date and not re.fullmatch(r"\d{4}-\d{2}-\d{2}", date):
            raise InputError(f"date illisible : {date}")
        to = str(v.get("to_year") or "").strip()
        if to and not re.fullmatch(r"\d{4}", to):
            raise InputError(f"année de report illisible : {to}")
        note = str(v.get("note") or "")
        if len(note) > 400:
            raise InputError("note trop longue (400 caractères au plus)")
        rec = {"state": st, "date": date, "ha": _eco_num(v.get("ha"), "surface réalisée"), "to_year": to, "note": note}
        if any(rec.values()):
            out[str(k)] = rec
    p = suivi_path(server.session)
    if not getattr(server.session, "_suivi_backed", False):   # une copie de l'état d'avant par séance, pas une par clic
        nv._backup(p)
        server.session._suivi_backed = True
    with open(p + ".partiel", "w", encoding="utf-8", newline="\n") as fh:
        json.dump({"note": "suivi déclaré par le propriétaire, lot G120", "items": out}, fh, ensure_ascii=False, indent=1)
    os.replace(p + ".partiel", p)
    return {"ok": True, "items": out}


# ----- lot G130 (demande de Loumaye, 16/12) : pôle de gestion « En application », ventes de bois et dépenses réelles -----
# Registres tenus par le propriétaire (gestion.json, à côté de la fiche) : l'application ne fait qu'additionner et comparer.
SALE_MODES = ("", "sur pied", "façonné bord de route", "autre")
VOL_UNITS = ("", "m³", "stère", "tonne")
EXP_KINDS = ("", "travaux", "entretien", "frais de gestion", "autre")
EXP_STATES = ("", "devis", "facture", "payé")
JOURNAL_KINDS = ("", "visite", "dégâts de gibier", "état sanitaire", "tempête ou chablis", "travaux observés", "autre")   # lot G131
PHOTO_NAME = re.compile(r"^[0-9a-z]{6,40}\.(jpg|png)$")


def gestion_path(se) -> str:
    return os.path.join(os.path.dirname(os.path.abspath(se.form)), "gestion.json")


def gestion_get(server) -> dict:
    data = _json_or_empty(gestion_path(server.session))
    return {"sales": data.get("sales") or [], "expenses": data.get("expenses") or [], "journal": data.get("journal") or [],
            "marks": data.get("marks") or [], "today": datetime.date.today().isoformat()}


def _g_txt(v, what: str, n: int) -> str:
    t = str(v or "").strip()
    if len(t) > n:
        raise InputError(f"{what} : {n} caractères au plus")
    return t


def _g_date(v, what: str) -> str:
    t = str(v or "").strip()
    if t and not re.fullmatch(r"\d{4}-\d{2}-\d{2}", t):
        raise InputError(f"{what} : date illisible ({t})")
    if t:                                            # lot G168 : une date qui n'existe pas au calendrier (2026-13-45) passait
        try:
            datetime.date.fromisoformat(t)
        except ValueError:
            raise InputError(f"{what} : cette date n'existe pas ({t})") from None
    return t


def _g_choice(v, allowed, what: str) -> str:
    t = str(v or "")
    if t not in allowed:
        raise InputError(f"{what} inconnu : {t}")
    return t


def gestion_save(server, b: dict) -> dict:
    """Ventes de bois et dépenses déclarées. Rien n'est calculé ici ; montants en euros tels que saisis."""
    if not isinstance(b, dict) or not isinstance(b.get("sales", []), list) or not isinstance(b.get("expenses", []), list):
        raise InputError("requête illisible")
    if not isinstance(b.get("journal", []), list) or not isinstance(b.get("marks", []), list) or len(b.get("marks", [])) > 1000:
        raise InputError("carnet ou martelages illisibles")
    if len(b.get("sales", [])) > 2000 or len(b.get("expenses", [])) > 2000 or len(b.get("journal", [])) > 5000:
        raise InputError("trop de lignes (2000 au plus)")
    sales, exps = [], []
    for i, v in enumerate(b.get("sales", [])):
        if not isinstance(v, dict):
            raise InputError("vente illisible")
        w = f"vente {i + 1}"
        rec = {"id": _g_txt(v.get("id"), w + ", identifiant", 40), "date": _g_date(v.get("date"), w), "unit": _g_txt(v.get("unit"), w + ", unité", 60),
               "lot": _g_txt(v.get("lot"), w + ", lot", 200), "buyer": _g_txt(v.get("buyer"), w + ", acheteur", 200),
               "species": _g_txt(v.get("species"), w + ", essence", 120),   # lot G167 : telle que déclarée, aucune liste imposée
               "mode": _g_choice(v.get("mode"), SALE_MODES, "mode de vente"), "volume": _eco_num(v.get("volume"), w + ", volume"),
               "vol_unit": _g_choice(v.get("vol_unit"), VOL_UNITS, "unité de volume"), "amount": _eco_num(v.get("amount"), w + ", montant"),
               "link": _g_txt(v.get("link"), w + ", intervention", 260), "note": _g_txt(v.get("note"), w + ", note", 600)}
        if any(x for k, x in rec.items() if k != "id"):
            sales.append(rec)
    for i, v in enumerate(b.get("expenses", [])):
        if not isinstance(v, dict):
            raise InputError("dépense illisible")
        w = f"dépense {i + 1}"
        rec = {"id": _g_txt(v.get("id"), w + ", identifiant", 40), "date": _g_date(v.get("date"), w), "kind": _g_choice(v.get("kind"), EXP_KINDS, "type de dépense"),
               "unit": _g_txt(v.get("unit"), w + ", unité", 60), "what": _g_txt(v.get("what"), w + ", objet", 200),
               "company": _g_txt(v.get("company"), w + ", entreprise", 200), "amount": _eco_num(v.get("amount"), w + ", montant"),
               "status": _g_choice(v.get("status"), EXP_STATES, "état de la dépense"), "link": _g_txt(v.get("link"), w + ", intervention", 260),
               "note": _g_txt(v.get("note"), w + ", note", 600)}
        if any(x for k, x in rec.items() if k != "id"):
            exps.append(rec)
    journal = []
    for i, v in enumerate(b.get("journal", [])):
        if not isinstance(v, dict) or not isinstance(v.get("photos", []), list) or len(v.get("photos", [])) > 20:
            raise InputError("observation illisible")
        w = f"observation {i + 1}"
        photos = [str(x) for x in v.get("photos", [])]
        if not all(PHOTO_NAME.match(x) for x in photos):
            raise InputError(w + " : nom de photo illisible")
        rec = {"id": _g_txt(v.get("id"), w + ", identifiant", 40), "date": _g_date(v.get("date"), w), "unit": _g_txt(v.get("unit"), w + ", unité", 60),
               "kind": _g_choice(v.get("kind"), JOURNAL_KINDS, "type d'observation"), "text": _g_txt(v.get("text"), w + ", texte", 4000), "photos": photos}
        if rec["text"] or rec["photos"] or rec["kind"]:
            journal.append(rec)
    marks = [_mark_check(v, i) for i, v in enumerate(b.get("marks", []))]
    p = gestion_path(server.session)
    seen = _json_or_empty(p).get("phone_seen")      # lot G143 : saisies du téléphone déjà reprises ou écartées, à garder (lu avant la copie)
    if not getattr(server.session, "_gestion_backed", False):   # une copie de l'état d'avant par séance
        nv._backup(p)
        server.session._gestion_backed = True
    out = {"note": "registres déclarés par le propriétaire, lot G130 ; montants en euros", "sales": sales, "expenses": exps,
           "journal": journal, "marks": marks}
    if isinstance(seen, list) and seen:
        out["phone_seen"] = seen
    fp = _json_or_empty(p).get("phone_fp")
    if isinstance(fp, dict) and fp:
        out["phone_fp"] = fp
    with open(p + ".partiel", "w", encoding="utf-8", newline="\n") as fh:
        json.dump(out, fh, ensure_ascii=False, indent=1)
    os.replace(p + ".partiel", p)
    return {"ok": True, "sales": sales, "expenses": exps, "journal": journal, "marks": marks}


# ----- lot G143 : observations et martelages notés au téléphone, repris dans gestion.json à la demande du propriétaire -----
CARNET_FILE = re.compile(r"^carnet-\d{3}-\d{2}\.(jpg|png)$")


PHONE_ID = re.compile(r"^[0-9a-z]{1,40}$")


def _phone_fp(x: dict) -> str:
    """Empreinte d'une saisie du téléphone (sans les images, avec leur nombre) : sert à voir qu'elle a été modifiée au
    téléphone après avoir été reprise ou écartée sur le PC."""
    import hashlib
    files = x.get("files") if isinstance(x.get("files"), list) else []
    lean = {k: v for k, v in x.items() if k not in ("files", "imgs")}
    return hashlib.sha1((json.dumps(lean, ensure_ascii=False, sort_keys=True, default=str) + "|" + str(len(files))).encode("utf-8")).hexdigest()


def _phone_scan(server):
    """Observations et martelages des relevés gardés (le plus récent d'abord, une seule fois par identifiant) qui ne sont
    ni dans gestion.json ni dans sa liste « phone_seen ». Une saisie déjà reprise ou écartée mais modifiée depuis au
    téléphone (empreinte « phone_fp » différente) est proposée de nouveau, marquée « _changed ». Un identifiant qui n'a
    pas la forme de ceux de l'appli terrain n'est jamais proposé. Lot G146 : les saisies écartées (identifiant dans
    « phone_seen », absent de gestion.json, pas modifiées depuis) sont rendues à part, pour pouvoir être reproposées.
    Rend (contenu de gestion.json, {"journal", "marks"} en attente, {"journal", "marks"} écartées)."""
    se = server.session
    data = _json_or_empty(gestion_path(se))
    seen = {str(x) for x in data.get("phone_seen") or []} if isinstance(data.get("phone_seen") or [], list) else set()
    fps = data.get("phone_fp") if isinstance(data.get("phone_fp"), dict) else {}
    out, ign = {}, {}
    for k in ("journal", "marks"):
        here = {str(x.get("id")) for x in data.get(k) or [] if isinstance(x, dict)}
        known = seen | here
        out[k], ign[k], done_ids = [], [], set()
        for r in reception.received(se):
            try:
                rel = reception._read(os.path.join(r["folder"], "releve.json"))
            except (OSError, ValueError):
                continue
            for x in rel.get(k) or [] if isinstance(rel.get(k) or [], list) else []:
                if not isinstance(x, dict) or not isinstance(x.get("id"), str) or not PHONE_ID.match(x["id"]) or x["id"] in done_ids:
                    continue
                done_ids.add(x["id"])                    # le relevé le plus récent fait foi pour cet identifiant
                if x["id"] not in known:
                    out[k].append((x, r))
                elif x["id"] in fps and fps[x["id"]] != _phone_fp(x):
                    out[k].append((dict(x, _changed=True), r))
                elif x["id"] not in here:                # écartée (jamais reprise, ou reprise puis retirée du registre)
                    ign[k].append((x, r))
    return data, out, ign


def _phone_pending(server):
    """Ce qui attend la décision du propriétaire : (contenu de gestion.json, observations, martelages)."""
    data, out, _ = _phone_scan(server)
    return data, out["journal"], out["marks"]


def gestion_phone_get(server) -> dict:
    """Ce que le téléphone a envoyé pour le carnet et les martelages et qui attend la décision du propriétaire.
    Lot G146 : « ignored » donne, sous la même forme, ce qu'il a écarté (« Ne pas reprendre ») et peut faire reproposer."""
    _, out, ign = _phone_scan(server)
    stems = lambda x: sum(r["n"] for r in x.get("rows") or [] if isinstance(r, dict) and isinstance(r.get("n"), int) and not isinstance(r.get("n"), bool))   # noqa: E731
    s = lambda v: str(v if v is not None else "")     # noqa: E731
    dead = lambda x: stems({"rows": [r for r in x.get("rows") or [] if isinstance(r, dict) and r.get("dead") is True]})   # noqa: E731 — lot G145 : dont sèches
    shape = lambda journal, marks: {      # noqa: E731
            "journal": [{"id": str(x["id"]), "date": s(x.get("date")), "unit": s(x.get("unit")), "kind": s(x.get("kind")), "text": s(x.get("text")),
                         "n_photos": len(x.get("files") or []) if isinstance(x.get("files") or [], list) else 0, "releve": r["id"], "changed": bool(x.get("_changed"))} for x, r in journal],
            "marks": [{"id": str(x["id"]), "date": s(x.get("date")), "unit": s(x.get("unit")), "who": s(x.get("who")), "note": s(x.get("note")),
                       "rows": x.get("rows") if isinstance(x.get("rows"), list) else [], "stems": stems(x), "dead": dead(x) if isinstance(x.get("rows"), list) else 0, "releve": r["id"], "changed": bool(x.get("_changed"))} for x, r in marks]}
    return dict(shape(out["journal"], out["marks"]), ignored=shape(ign["journal"], ign["marks"]))


def gestion_phone_add(server, b: dict) -> dict:
    """Reprend dans gestion.json les observations et martelages du téléphone demandés (mêmes contrôles que gestion_save) et
    note ceux que le propriétaire écarte. Une saisie qui ne passe pas les contrôles est refusée en la nommant : rien n'est
    alors écrit, et rien n'est corrigé ni raccourci en silence. Lot G146 : « restore » liste des identifiants écartés à
    reproposer : ils sortent de « phone_seen » et de « phone_fp » ; un identifiant qui n'est pas écarté est passé sans rien dire."""
    import shutil
    if not isinstance(b, dict) or not all(isinstance(b.get(k, []), list) and all(isinstance(x, str) for x in b.get(k, [])) for k in ("journal", "marks", "ignore", "restore")):
        raise InputError("requête illisible")
    se = server.session
    data, pend, ign = _phone_scan(server)
    pj, pm = pend["journal"], pend["marks"]
    back = {str(x["id"]) for x, _ in ign["journal"] + ign["marks"]} & set(b.get("restore", []))
    want_j, want_m, ignore = set(b.get("journal", [])), set(b.get("marks", [])), set(b.get("ignore", []))
    journal, marks, copies, taken = [], [], [], set()
    d = _carnet_dir(se)
    for x, r in pj:
        if str(x["id"]) not in want_j:
            continue
        w = f"observation du téléphone du {x.get('date') or '(sans date)'} (relevé {r['id']})"
        files = x.get("files") if x.get("files") is not None else []
        if not isinstance(files, list) or len(files) > 20:
            raise InputError(w + " : photos illisibles")
        photos = []
        for fn in files:
            src = os.path.join(r["folder"], str(fn))
            if not CARNET_FILE.match(str(fn)) or not os.path.isfile(src):
                raise InputError(f"{w} : photo {fn} introuvable dans le dossier du relevé")
            while True:           # même forme de nom que carnet_photo_put, unique pour chaque photo
                name = time.strftime("%Y%m%d%H%M%S").lower() + secrets.token_hex(3) + os.path.splitext(str(fn))[1]
                if name not in taken and not os.path.exists(os.path.join(d, name)):
                    break
            taken.add(name)
            photos.append(name)
            copies.append((src, name))
        try:
            rec = {"id": _g_txt(x.get("id"), "identifiant", 40), "date": _g_date(x.get("date"), "date"), "unit": _g_txt(x.get("unit"), "unité", 60),
                   "kind": _g_choice(x.get("kind"), JOURNAL_KINDS, "type d'observation"), "text": _g_txt(x.get("text"), "texte", 4000), "photos": photos}
        except InputError as e:
            raise InputError(f"{w} : {e}") from None
        if not (rec["text"] or rec["photos"] or rec["kind"]):
            raise InputError(w + " : elle est vide (ni texte, ni type, ni photo), rien à ajouter au carnet")
        journal.append(rec)
    for x, r in pm:
        if str(x["id"]) not in want_m:
            continue
        w = f"martelage du téléphone du {x.get('date') or '(sans date)'} (relevé {r['id']})"
        try:
            rec = _mark_check(x, 0)
        except InputError as e:
            raise InputError(f"{w} : {e}") from None
        if len(rec["rows"]) != len(x.get("rows") or []):       # _mark_check écarte les lignes sans essence ou à 0 tige : ici on refuse
            raise InputError(w + " : une ligne n'a pas d'essence ou pas de tige, rien n'est repris")
        marks.append(rec)
    if len(data.get("journal") or []) + len(journal) > 5000 or len(data.get("marks") or []) + len(marks) > 1000:
        raise InputError("trop de lignes dans le carnet ou les martelages")
    pending = {str(x["id"]) for x, _ in pj + pm}
    done = [r["id"] for r in journal + marks] + sorted(i for i in ignore if i in pending)
    clean = lambda x: {k: v for k, v in x.items() if k != "_changed"}       # noqa: E731
    new_fp = {str(x["id"]): _phone_fp(clean(x)) for x, _ in pj + pm if str(x["id"]) in set(done)}
    if done or back:
        if copies:
            os.makedirs(d, exist_ok=True)
        for src, name in copies:
            shutil.copyfile(src, os.path.join(d, name))
        p = gestion_path(se)
        if not getattr(se, "_gestion_backed", False):   # une copie de l'état d'avant par séance (le contenu est déjà lu)
            nv._backup(p)
            se._gestion_backed = True
        out = dict(data)
        out.setdefault("note", "registres déclarés par le propriétaire, lot G130 ; montants en euros")
        for k in ("sales", "expenses"):
            out[k] = data.get(k) or []
        # une saisie modifiée au téléphone puis reprise de nouveau remplace celle du même identifiant, à sa place
        for k, new in (("journal", journal), ("marks", marks)):
            by_id = {r["id"]: r for r in new}
            keep = lambda old, new: dict(new, link=old.get("link") or "") if k == "marks" else new      # noqa: E731 — le lien posé sur le PC reste
            kept = [keep(x, by_id.pop(x["id"])) if isinstance(x, dict) and x.get("id") in by_id else x for x in data.get(k) or []]
            out[k] = kept + [r for r in new if r["id"] in by_id]
        out["phone_fp"] = dict({k: v for k, v in (data.get("phone_fp") if isinstance(data.get("phone_fp"), dict) else {}).items() if k not in back}, **new_fp)
        old = [str(x) for x in data.get("phone_seen") or [] if str(x) not in back] if isinstance(data.get("phone_seen") or [], list) else []
        out["phone_seen"] = old + [i for i in dict.fromkeys(done) if i not in set(old)]
        with open(p + ".partiel", "w", encoding="utf-8", newline="\n") as fh:
            json.dump(out, fh, ensure_ascii=False, indent=1)
        os.replace(p + ".partiel", p)
    return dict(gestion_get(server), pending=gestion_phone_get(server), added={"journal": len(journal), "marks": len(marks)}, restored=len(back))


def _mark_check(v, i: int) -> dict:
    """Martelage (lot G132) : arbres désignés, comptés par essence et classe de diamètre de 5 cm (comme au téléphone).
    Lot G145 : une ligne peut porter « dead » (vrai booléen) pour des arbres secs ; gardé seulement quand il est vrai."""
    w = f"martelage {i + 1}"
    if not isinstance(v, dict) or not isinstance(v.get("rows", []), list) or len(v.get("rows", [])) > 600:
        raise InputError(w + " illisible")
    rows = []
    for r in v.get("rows", []):
        if not isinstance(r, dict):
            raise InputError(w + " : ligne illisible")
        sp = _g_txt(r.get("sp"), w + ", essence", 60)
        d, n = r.get("d"), r.get("n")
        if not isinstance(d, int) or isinstance(d, bool) or d % 5 or not 5 <= d <= 150:
            raise InputError(f"{w} : classe de diamètre « {d} » illisible (5 à 150 cm, de 5 en 5)")
        if not isinstance(n, int) or isinstance(n, bool) or not 0 <= n <= 100000:
            raise InputError(f"{w} : nombre de tiges « {n} » illisible")
        if "dead" in r and not isinstance(r["dead"], bool):
            raise InputError(f"{w} : état vert ou sec « {r['dead']} » illisible (vrai ou faux attendu)")
        if sp and n:
            rows.append(dict({"sp": sp, "d": d, "n": n}, **({"dead": True} if r.get("dead") else {})))
    return {"id": _g_txt(v.get("id"), w + ", identifiant", 40), "date": _g_date(v.get("date"), w), "unit": _g_txt(v.get("unit"), w + ", unité", 60),
            "link": _g_txt(v.get("link"), w + ", coupe", 200), "who": _g_txt(v.get("who"), w + ", marteleur", 120),
            "note": _g_txt(v.get("note"), w + ", note", 2000), "rows": rows}


def martelage_calc(server, b: dict) -> dict:
    """Résultat d'un martelage, calculs explicites comme la synthèse des placettes (lot G51) :
    tiges par essence ; G = Σ n × π × (d / 200)² (m², d centre de classe en cm) ; part de G par catégorie de grosseur du
    SRGS ; volume total = Σ n × v(classe) avec les seuls tarifs que le gestionnaire a saisis et choisis pour l'unité
    (tarifs.plot_volume sur 1 ha), sinon NON_EVALUABLE avec le motif.
    Lot G145 : ces résultats ne portent que sur les arbres verts. Les lignes « dead » (arbres secs) sont rendues à part
    dans « dead » : tiges par essence, total, G avec la même formule, volume NON_EVALUABLE (aucun tarif validé pour le bois
    sec). « marked » = tiges martelées, vertes et sèches ensemble."""
    import math
    import placettes_synthese as psy
    import tarifs as tf
    m = _mark_check((b or {}).get("mark"), 0)
    se = server.session
    folder = os.path.dirname(os.path.abspath(se.form))
    choice, tl = tf.load_choice(folder), tf.load()
    stems, g, cat_g, small, counts = {}, 0.0, {c: 0.0 for c, *_ in psy.CATS}, 0, {}
    d_stems, d_g = {}, 0.0
    for r in m["rows"]:
        gi = r["n"] * math.pi * (r["d"] / 200) ** 2
        if r.get("dead"):
            d_stems[r["sp"]] = d_stems.get(r["sp"], 0) + r["n"]
            d_g += gi
            continue
        stems[r["sp"]] = stems.get(r["sp"], 0) + r["n"]
        g += gi
        cat = next((c for c, _, lo, hi in psy.CATS if lo <= r["d"] <= hi), None)
        if cat:
            cat_g[cat] += gi
        else:
            small += r["n"]
        counts.setdefault(r["sp"], {})
        counts[r["sp"]][str(r["d"])] = counts[r["sp"]].get(str(r["d"]), 0) + r["n"]
    if not m["rows"]:
        vol = {"status": "NON_EVALUABLE", "reason": "aucun arbre compté"}
    elif not stems:
        vol = {"status": "NON_EVALUABLE", "reason": "aucun arbre vert compté"}
    elif not m["unit"]:
        vol = {"status": "NON_EVALUABLE", "reason": "unité de gestion à choisir (les tarifs sont choisis par unité)"}
    elif not (choice and tl):
        vol = {"status": "NON_EVALUABLE", "reason": "aucun tarif de cubage choisi (écran Tarifs de cubage)"}
    else:
        x = tf.plot_volume(m["unit"], counts, 1.0, tf.chooser(choice, tl))
        if "reason" in x:
            vol = {"status": "NON_EVALUABLE", "reason": x["reason"]}
        elif len(x["natures"]) > 1:
            vol = {"status": "NON_EVALUABLE", "reason": "natures de volume différentes (" + " ; ".join(x["natures"]) + ")"}
        else:
            vol = {"status": "COMPUTED", "m3": x["v_ha"], "nature": (x["natures"] or [""])[0], "tarifs": x["tarifs"], "below": x["below"]}
    out = {"id": m["id"], "stems": stems, "total": sum(stems.values()), "g_m2": g, "cat_g": cat_g, "small_stems": small, "volume": vol,
           "categories": [{"code": c, "label": lab} for c, lab, *_ in psy.CATS], "categories_source": psy.SRGS_CATS,
           "marked": sum(stems.values()) + sum(d_stems.values())}
    if d_stems:
        out["dead"] = {"stems": d_stems, "total": sum(d_stems.values()), "g_m2": d_g,
                       "volume": {"status": "NON_EVALUABLE", "reason": psy.DEAD_NO_VOLUME}}
    return out


def inventaire_get(server) -> dict:
    """Onglet Inventaire du pôle En application (lot G132) : synthèse des placettes déjà calculée par l'application."""
    import placettes_synthese as psy
    se = server.session
    syn = se.placettes_synthesis() or {}
    ess = set()
    for p in reception.plots(se)["plots"]:
        ess.update(sp for sp, cls in (p.get("counts") or {}).items() if any(str(v).strip() not in ("", "0") for v in (cls or {}).values()))
        ess.update(sp for sp, _, _ in psy.dead_rows(p))        # lot G145 : essences relevées en bois sec aussi
    return {"units": syn.get("units") or {}, "categories": syn.get("categories") or [], "categories_source": syn.get("categories_source") or "",
            "labels": {u["code"]: u.get("stand_type_label") or "" for u in se.units}, "essences": sorted(ess)}


def _carnet_dir(se) -> str:
    return os.path.join(os.path.dirname(os.path.abspath(se.form)), "carnet")


def carnet_photo_put(server, b: dict) -> dict:
    """Photo d'une observation (lot G131) : image JPEG ou PNG envoyée par la page, gardée dans carnet/ à côté de la fiche."""
    import base64
    m = re.match(r"^data:image/(jpeg|png);base64,([A-Za-z0-9+/=]+)$", str((b or {}).get("data") or ""))
    if not m:
        raise InputError("photo illisible (JPEG ou PNG attendu)")
    raw = base64.b64decode(m.group(2))
    if not (raw[:3] == b"\xff\xd8\xff" or raw[:8] == b"\x89PNG\r\n\x1a\n"):
        raise InputError("photo illisible")
    d = _carnet_dir(server.session)
    os.makedirs(d, exist_ok=True)
    name = time.strftime("%Y%m%d%H%M%S").lower() + secrets.token_hex(3) + (".jpg" if m.group(1) == "jpeg" else ".png")
    with open(os.path.join(d, name), "wb") as fh:
        fh.write(raw)
    return {"ok": True, "name": name}


def carnet_photo_get(server, b: dict) -> dict:
    import base64
    name = str((b or {}).get("name") or "")
    if not PHOTO_NAME.match(name):
        raise InputError("nom de photo illisible")
    path = os.path.join(_carnet_dir(server.session), name)
    if not os.path.exists(path):
        raise InputError("photo introuvable")
    with open(path, "rb") as fh:
        raw = fh.read()
    return {"data": "data:image/" + ("jpeg" if name.endswith(".jpg") else "png") + ";base64," + base64.b64encode(raw).decode("ascii")}


# ----- lot G137 (suite du pôle de gestion, 29/12) : classeur de documents et bilans annuels -----
# Classeur : les pièces du propriétaire (PDF, JPEG, PNG) rangées dans classeur/ à côté de la fiche, registre dans classeur.json.
CLASSEUR_KINDS = ("", "PSG et agrément", "vente de bois", "devis ou facture", "titre et cadastre", "assurance", "aide ou subvention", "courrier", "autre")
DOC_FILE = re.compile(r"^[0-9a-z]{6,40}\.(pdf|jpg|png)$")
DOC_MAGIC = {"pdf": b"%PDF-", "jpg": b"\xff\xd8\xff", "png": b"\x89PNG\r\n\x1a\n"}
DOC_MIME = {"application/pdf": "pdf", "image/jpeg": "jpg", "image/png": "png"}
MAX_DOC_BODY = 30_000_000    # un document du classeur (PDF scanné), envoyé en base64 : environ 22 Mo de fichier


def _classeur_dir(se) -> str:
    return os.path.join(os.path.dirname(os.path.abspath(se.form)), "classeur")


def classeur_path(se) -> str:
    return os.path.join(os.path.dirname(os.path.abspath(se.form)), "classeur.json")


def classeur_get(server) -> dict:
    se = server.session
    docs = [d for d in (_json_or_empty(classeur_path(se)).get("docs") or []) if isinstance(d, dict)]
    d = _classeur_dir(se)
    return {"docs": [dict(x, missing=bool(x.get("file")) and not os.path.exists(os.path.join(d, str(x.get("file"))))) for x in docs],
            "kinds": [k for k in CLASSEUR_KINDS if k], "today": datetime.date.today().isoformat()}


def classeur_save(server, b: dict) -> dict:
    """Registre du classeur : ce que le propriétaire écrit sur chaque pièce. Retirer une ligne n'efface aucun fichier."""
    if not isinstance(b, dict) or not isinstance(b.get("docs"), list) or len(b["docs"]) > 2000:
        raise InputError("requête illisible")
    docs = []
    for i, v in enumerate(b["docs"]):
        if not isinstance(v, dict):
            raise InputError("document illisible")
        w = f"document {i + 1}"
        name, size = str(v.get("file") or ""), v.get("size") or 0
        if name and not DOC_FILE.match(name):
            raise InputError(w + " : nom de fichier illisible")
        if not isinstance(size, int) or isinstance(size, bool) or not 0 <= size <= 10 ** 9:
            raise InputError(w + " : taille illisible")
        rec = {"id": _g_txt(v.get("id"), w + ", identifiant", 40), "date": _g_date(v.get("date"), w), "kind": _g_choice(v.get("kind"), CLASSEUR_KINDS, "type de document"),
               "title": _g_txt(v.get("title"), w + ", titre", 200), "unit": _g_txt(v.get("unit"), w + ", unité", 60),
               "link": _g_txt(v.get("link"), w + ", rattachement", 300), "note": _g_txt(v.get("note"), w + ", note", 600),
               "file": name, "orig": _g_txt(v.get("orig"), w + ", nom d'origine", 200), "size": size}
        if rec["file"] or rec["title"] or rec["note"]:
            docs.append(rec)
    p = classeur_path(server.session)
    try:                                                         # le nouveau registre est écrit en entier avant de toucher à l'ancien
        with open(p + ".partiel", "w", encoding="utf-8", newline="\n") as fh:
            json.dump({"note": "classeur de la forêt, lot G137 ; fichiers dans classeur/", "docs": docs}, fh, ensure_ascii=False, indent=1)
    except UnicodeEncodeError:
        os.remove(p + ".partiel")
        raise InputError("texte illisible dans le classeur (caractère incomplet)")
    if not getattr(server.session, "_classeur_backed", False):   # une copie de l'état d'avant par séance
        nv._backup(p)
        server.session._classeur_backed = True
    os.replace(p + ".partiel", p)
    return {"ok": True, "docs": docs}


def classeur_file_put(server, b: dict) -> dict:
    """Pièce envoyée par la page (PDF, JPEG ou PNG, vérifiée à ses premiers octets), gardée dans classeur/ sous un nom neutre."""
    import base64
    import binascii
    m = re.match(r"^data:(application/pdf|image/jpeg|image/png);base64,([A-Za-z0-9+/=]+)$", str((b or {}).get("data") or "") if isinstance(b, dict) else "")
    if not m:
        raise InputError("document illisible (PDF, JPEG ou PNG attendu)")
    try:
        raw = base64.b64decode(m.group(2), validate=True)
    except (binascii.Error, ValueError):
        raise InputError("document illisible (envoi abîmé)")
    ext = DOC_MIME[m.group(1)]
    if not raw.startswith(DOC_MAGIC[ext]):
        raise InputError("document illisible : le contenu n'est pas un " + {"pdf": "PDF", "jpg": "JPEG", "png": "PNG"}[ext])
    d = _classeur_dir(server.session)
    os.makedirs(d, exist_ok=True)
    name = time.strftime("%Y%m%d%H%M%S") + secrets.token_hex(3) + "." + ext
    with open(os.path.join(d, name), "wb") as fh:
        fh.write(raw)
    return {"ok": True, "name": name, "size": len(raw)}


def _classeur_file(se, name) -> str:
    """Chemin d'une pièce du classeur : nom neutre seulement (jamais un chemin), fichier présent et du type annoncé."""
    name = str(name or "")
    if not DOC_FILE.match(name):
        raise InputError("nom de document illisible")
    path = os.path.join(_classeur_dir(se), name)
    if not os.path.isfile(path):
        raise InputError("document introuvable dans le dossier classeur")
    with open(path, "rb") as fh:
        head = fh.read(8)
    if not head.startswith(DOC_MAGIC[name.rsplit(".", 1)[1]]):
        raise InputError("document illisible : son contenu ne correspond pas à son nom")
    return path


def classeur_file_see(server, b: dict) -> dict:
    """Aperçu d'une image du classeur (les PDF s'ouvrent sur le PC, voir classeur_file_open)."""
    import base64
    path = _classeur_file(server.session, (b or {}).get("name") if isinstance(b, dict) else "")
    if path.endswith(".pdf"):
        raise InputError("pas d'aperçu pour un PDF : ouvrez-le")
    with open(path, "rb") as fh:
        raw = fh.read()
    return {"data": "data:image/" + ("jpeg" if path.endswith(".jpg") else "png") + ";base64," + base64.b64encode(raw).decode("ascii")}


def classeur_file_open(server, b: dict) -> dict:
    """Ouvre une pièce du classeur avec le lecteur du PC (comme les documents du PSG, open_doc)."""
    path = _classeur_file(server.session, (b or {}).get("name") if isinstance(b, dict) else "")
    if not hasattr(os, "startfile"):
        raise InputError(f"ouverture automatique impossible sur ce système ; fichier : {path}")
    os.startfile(path)  # noqa: S606 — pièce du dossier classeur, nom et type vérifiés ci-dessus
    return {"opened": os.path.basename(path)}


# Bilans : uniquement des additions de ce que le propriétaire a déclaré (suivi, ventes, dépenses, carnet, martelages).
def _b_num(v):
    try:
        x = float(str(v if v is not None else "").strip().replace(" ", "").replace("\u202f", "").replace("\xa0", "").replace(",", "."))
    except ValueError:
        return None
    return x if x == x and abs(x) != float("inf") else None


def _b_year(v) -> str:
    m = re.fullmatch(r"([0-9]{4})-[0-9]{2}-[0-9]{2}", str(v or "").strip())
    return m.group(1) if m and m.group(1) >= "1000" else ""      # année de 1000 à 9999, comme pour les lignes du programme


def _b_new() -> dict:
    return {"prog": {"n": 0, "cuts": 0, "works": 0, "fait": 0, "reporte": 0, "abandonne": 0, "attente": 0, "ha_cuts": 0.0, "ha_works": 0.0, "ha_unknown": 0},
            "done": {"n": 0, "cuts": 0, "works": 0, "ha_cuts": 0.0, "ha_works": 0.0, "ha_missing": 0, "list": []}, "reporte_in": 0,
            "sales": {"n": 0, "amount": 0.0, "no_amount": 0, "volumes": {}, "priced": {}, "by_unit": {}, "by_mode": {}, "by_buyer": {}, "by_species": {}},
            "exp": {"n": 0, "amount": 0.0, "no_amount": 0, "by_kind": {}, "by_unit": {}, "by_status": {}, "devis_n": 0, "devis": 0.0, "devis_no_amount": 0},
            "journal": {"n": 0, "photos": 0, "by_kind": {}}, "marks": {"n": 0, "stems": 0, "dead": 0, "g_m2": 0.0, "dead_g_m2": 0.0, "_vol": []}}   # lot G145 : stems = vertes et sèches ; g_m2 et volume = vertes


def _b_add(d: dict, k, x: float) -> None:
    d[str(k or "")] = d.get(str(k or ""), 0.0) + x


def _bilan(lines: list, items: dict, g: dict, mark_calc) -> dict:
    """Bilan par année civile et sur l'ensemble : comptes et sommes de ce qui est déclaré, rien d'estimé.
    Programme : lignes rangées à leur année de programme (prévu, fait, reporté, abandonné, sans réponse) ; réalisé :
    lignes déclarées faites, rangées à l'année de la date « fait le » ; surfaces = celles écrites (jamais la surface
    prévue à la place de la surface réalisée). Ventes et dépenses : à l'année de leur date ; un devis n'est pas une
    dépense réelle (même règle que le tableau de bord, lot G130). Volumes additionnés par unité de volume, sans conversion.
    Solde = ventes − dépenses réelles. Une ligne sans date va dans « sans date » (clé vide)."""
    years, total, units = {}, _b_new(), {}

    def at(y):
        return [years.setdefault(str(y or ""), _b_new()), total]

    def unit(u):
        return units.setdefault(str(u or ""), {"prog": 0, "fait": 0, "sales": 0.0, "exp": 0.0, "obs": 0, "stems": 0, "dead": 0})

    for x in lines:
        t, v = ("cuts" if x.get("t") == "cuts" else "works"), items.get(str(x.get("key") or "")) or {}
        if not isinstance(v, dict):
            v = {}
        st, ha = str(v.get("state") or ""), _b_num(x.get("ha"))
        y = x.get("y") if isinstance(x.get("y"), int) and not isinstance(x.get("y"), bool) and 1000 <= x.get("y") <= 9999 else ""
        u = unit(x.get("unit"))
        u["prog"] += 1
        for b in at(y):
            p = b["prog"]
            p["n"] += 1
            p[t] += 1
            p[st if st in ("fait", "reporte", "abandonne") else "attente"] += 1
            if ha is None:
                p["ha_unknown"] += 1
            else:
                p["ha_" + t] += ha
        if st == "reporte" and re.fullmatch(r"[1-9][0-9]{3}", str(v.get("to_year") or "")):
            years.setdefault(str(v["to_year"]), _b_new())["reporte_in"] += 1
            total["reporte_in"] += 1
        if st == "fait":
            u["fait"] += 1
            done_ha = _b_num(v.get("ha"))
            for b in at(_b_year(v.get("date"))):
                d = b["done"]
                d["n"] += 1
                d[t] += 1
                if done_ha is None:
                    d["ha_missing"] += 1
                else:
                    d["ha_" + t] += done_ha
                d["list"].append({"t": t, "unit": str(x.get("unit") or ""), "nat": str(x.get("nat") or "")[:200], "date": str(v.get("date") or ""),
                                  "ha": done_ha, "ha_planned": ha, "prog_year": y})
    for r in g.get("sales") or []:
        a, vol, vu = _b_num(r.get("amount")), _b_num(r.get("volume")), str(r.get("vol_unit") or "m³")
        if a is not None:
            unit(r.get("unit"))["sales"] += a
        for b in at(_b_year(r.get("date"))):
            s = b["sales"]
            s["n"] += 1
            if a is None:
                s["no_amount"] += 1
            else:
                s["amount"] += a
                _b_add(s["by_unit"], r.get("unit"), a)
                _b_add(s["by_mode"], r.get("mode"), a)
                _b_add(s["by_buyer"], str(r.get("buyer") or "").strip(), a)
                _b_add(s["by_species"], str(r.get("species") or "").strip(), a)
            if vol is not None:
                _b_add(s["volumes"], vu, vol)
                if a is not None and vol > 0:
                    pr_ = s["priced"].setdefault(vu, {"amount": 0.0, "volume": 0.0, "n": 0})
                    pr_["amount"] += a
                    pr_["volume"] += vol
                    pr_["n"] += 1
    for r in g.get("expenses") or []:
        a, devis = _b_num(r.get("amount")), r.get("status") == "devis"
        if a is not None and not devis:
            unit(r.get("unit"))["exp"] += a
        for b in at(_b_year(r.get("date"))):
            e = b["exp"]
            if devis:
                e["devis_n"] += 1
                if a is None:
                    e["devis_no_amount"] += 1
                else:
                    e["devis"] += a
                continue
            e["n"] += 1
            if a is None:
                e["no_amount"] += 1
            else:
                e["amount"] += a
                _b_add(e["by_kind"], r.get("kind"), a)
                _b_add(e["by_unit"], r.get("unit"), a)
                _b_add(e["by_status"], r.get("status"), a)
    for r in g.get("journal") or []:
        n_ph = r.get("photos")
        n_ph = len(n_ph) if isinstance(n_ph, list) else n_ph if isinstance(n_ph, int) and not isinstance(n_ph, bool) and n_ph >= 0 else 0
        unit(r.get("unit"))["obs"] += 1
        for b in at(_b_year(r.get("date"))):
            j = b["journal"]
            j["n"] += 1
            j["photos"] += n_ph
            j["by_kind"][str(r.get("kind") or "")] = j["by_kind"].get(str(r.get("kind") or ""), 0) + 1
    for m in g.get("marks") or []:
        c = mark_calc(m)
        cd = c.get("dead") or {}                   # lot G145 : arbres secs, comptés dans les tiges martelées et dits à part
        marked = c["total"] + int(cd.get("total") or 0)
        u = unit(m.get("unit"))
        u["stems"] += marked
        u["dead"] += int(cd.get("total") or 0)       # lot G146 : dont secs, par unité
        for b in at(_b_year(m.get("date"))):
            k = b["marks"]
            k["n"] += 1
            k["stems"] += marked
            k["dead"] += int(cd.get("total") or 0)
            k["g_m2"] += c["g_m2"]
            k["dead_g_m2"] += float(cd.get("g_m2") or 0)
            if c["total"] or not cd.get("total"):      # un martelage de bois sec seul n'a rien à cuber en vert : il ne rend pas le volume des verts non évaluable
                k["_vol"].append(c["volume"])

    def close(b):
        vols = b["marks"].pop("_vol")
        ok = [v for v in vols if v.get("status") == "COMPUTED"]
        nat = sorted({v["nature"] for v in ok if v.get("nature")})   # un martelage à 0 m³ (tout sous le tarif) n'a pas de nature
        if not vols:
            b["marks"]["volume"] = None
        elif len(ok) < len(vols):
            why = sorted({str(v.get("reason") or "motif non donné") for v in vols if v.get("status") != "COMPUTED"})
            b["marks"]["volume"] = {"status": "NON_EVALUABLE", "reason": f"{_pl(len(vols) - len(ok), 'martelage')} sur {len(vols)} sans volume calculé : " + " ; ".join(why)}
        elif len(nat) > 1:
            b["marks"]["volume"] = {"status": "NON_EVALUABLE", "reason": "natures de volume différentes (" + " ; ".join(nat) + ")"}
        else:
            b["marks"]["volume"] = {"status": "COMPUTED", "m3": sum(v["m3"] for v in ok), "nature": nat[0] if nat else "",
                                    "below": sum(int(v.get("below") or 0) for v in ok)}   # tiges sous le tarif : non cubées, dites à côté du volume
        b["balance"] = b["sales"]["amount"] - b["exp"]["amount"]
        b["done"]["list"].sort(key=lambda r: (r["date"], r["unit"], r["nat"]))
        return b

    return {"years": {y: close(b) for y, b in sorted(years.items())}, "total": close(total),
            "units": [dict(v, unit=u) for u, v in sorted(units.items())], "empty": close(_b_new()), "today": datetime.date.today().isoformat()}


def bilan_calc(server, b: dict) -> dict:
    """Bilans de l'onglet « Bilans » : calculés sur ce que la page montre (aucune écriture)."""
    keys = ("lines", "sales", "expenses", "journal", "marks")
    if not isinstance(b, dict) or any(not isinstance(b.get(k, []), list) or len(b.get(k, [])) > 5000 for k in keys) or not isinstance(b.get("items", {}), dict):
        raise InputError("requête illisible")
    if any(not isinstance(r, dict) for k in keys for r in b.get(k, [])):
        raise InputError("ligne illisible")
    marks = [_mark_check(v, i) for i, v in enumerate(b.get("marks", []))]
    return _bilan(b.get("lines", []), b.get("items", {}), {"sales": b.get("sales", []), "expenses": b.get("expenses", []), "journal": b.get("journal", []), "marks": marks},
                  lambda m: martelage_calc(server, {"mark": m}))


# ----- Bilan annuel de la forêt (30/12) : une page par année civile, faite pour être imprimée et classée -----
# Rien de nouveau n'est calculé : les additions sont celles de _bilan, la règle « en retard » celle des rappels (_prog_due).
def _ba_total(n: int, amount: float, no_amount: int) -> dict:
    """Somme de montants saisis, dite avec ce qui lui manque : aucune ligne (« EMPTY »), tous les montants écrits
    (« COMPUTED »), une partie seulement (« PARTIAL » : somme des montants écrits, à présenter comme telle), aucun montant
    écrit (« NON_EVALUABLE » : jamais 0 € à la place d'un montant absent)."""
    if not n:
        return {"status": "EMPTY", "n": 0, "no_amount": 0}
    if no_amount >= n:
        return {"status": "NON_EVALUABLE", "n": n, "no_amount": no_amount, "reason": "aucun montant écrit" if n > 1 else "montant non écrit"}
    return {"status": "PARTIAL" if no_amount else "COMPUTED", "n": n, "no_amount": no_amount, "amount": amount}


def _ba_int_year(v):
    return v if isinstance(v, int) and not isinstance(v, bool) and 1000 <= v <= 9999 else None


def _prog_line(x: dict, v: dict) -> dict:
    """Une ligne du programme avec ce que le registre des interventions en dit, sans rien déduire : « fait » garde sa
    date et sa surface réalisée, « reporte » son année de report, tout autre état reste vide (rien de noté)."""
    st = str(v.get("state") or "")
    return {"t": "cuts" if x.get("t") == "cuts" else "works", "unit": str(x.get("unit") or ""), "nat": str(x.get("nat") or "")[:200],
            "prog_year": _ba_int_year(x.get("y")), "ha_planned": _b_num(x.get("ha")),
            "state": st if st in ("fait", "reporte", "abandonne") else "", "date": str(v.get("date") or "") if st == "fait" else "",
            "ha_done": _b_num(v.get("ha")) if st == "fait" else None,
            "to_year": str(v.get("to_year") or "") if st == "reporte" and re.fullmatch(r"[1-9][0-9]{3}", str(v.get("to_year") or "")) else "",
            "note": str(v.get("note") or "")[:400]}


def _calendrier(lines: list, items: dict, period=None, today=None) -> dict:
    """Calendrier de gestion : chaque ligne du programme avec son état déclaré (_prog_line) et son statut à l'année en
    cours (_prog_status, la règle des rappels, celle du bilan annuel). Aucune écriture, aucun chiffre nouveau : seulement
    des comptages de lignes. « counts » porte sur l'année en cours :
    planned = lignes écrites au programme pour cette année ; moved_in = lignes d'une autre année reportées vers elle ;
    fait, reporte, abandonne, attente = ce qui est noté pour les lignes « planned » ; todo = lignes attendues cette année
    et sans réponse (reports compris) ; late = lignes en retard ; done_in_year = lignes déclarées faites à une date de
    cette année, quelle que soit leur année de programme ; total, fait_total = toutes les lignes, toutes celles déclarées faites.
    « done_year » d'une ligne faite = année de sa date « fait le » (None si la date n'est pas écrite)."""
    today = today or datetime.date.today()
    now, out = today.year, []
    c = {k: 0 for k in ("planned", "moved_in", "fait", "reporte", "abandonne", "attente", "todo", "late", "done_in_year", "total", "fait_total")}
    for x in lines:
        v = items.get(str(x.get("key") or "")) or {}
        if not isinstance(v, dict):
            v = {}
        r = _prog_line(x, v)
        due, status = _prog_status(r["prog_year"], v, now)
        dy = _b_year(r["date"]) if r["state"] == "fait" else ""
        r.update(key=str(x.get("key") or "")[:400], due=due if isinstance(due, int) else None, status=status, done_year=int(dy) if dy else None)
        out.append(r)
        c["total"] += 1
        if r["prog_year"] == now:
            c["planned"] += 1
            c[r["state"] or "attente"] += 1
        elif r["state"] == "reporte" and r["to_year"] == str(now):
            c["moved_in"] += 1
        c["todo"] += status == "annee"
        c["late"] += status == "retard"
        c["fait_total"] += r["state"] == "fait"
        c["done_in_year"] += r["done_year"] == now
    out.sort(key=lambda r: (r["prog_year"] or 0, r["unit"], r["t"], r["nat"], r["key"]))
    p = [_ba_int_year(v) for v in period] if isinstance(period, (list, tuple)) and len(period) == 2 else []
    if not (len(p) == 2 and None not in p and p[0] <= p[1] and p[1] - p[0] <= 40):
        p = None
    return {"today": today.isoformat(), "year": now, "period": p, "lines": out, "counts": c}


def calendrier_calc(server, b: dict) -> dict:
    """Calendrier de gestion : calculé sur ce que la page montre, comme les bilans (aucune écriture, aucun fichier lu)."""
    if not isinstance(b, dict) or not isinstance(b.get("lines", []), list) or len(b.get("lines", [])) > 5000 or not isinstance(b.get("items", {}), dict):
        raise InputError("requête illisible")
    if any(not isinstance(r, dict) for r in b.get("lines", [])):
        raise InputError("ligne illisible")
    return _calendrier(b.get("lines", []), b.get("items", {}), b.get("period"))


def _bilan_annuel(year: int, lines: list, items: dict, g: dict, mark_calc, inventory=None, period=None, today=None) -> dict:
    """Bilan annuel de la forêt pour une année civile, d'après les registres tels qu'ils sont (aucune écriture).
    a) « planned » : lignes du programme de l'année avec l'état déclaré (fait et sa date, reporté, abandonné, rien de noté),
       et « moved_in » : lignes d'une autre année reportées vers celle-ci (toujours « reporté » : rien d'autre n'est su) ;
    b) « extra » : lignes déclarées faites dans l'année (date « fait le ») mais prévues une autre année ou sans année ;
    c) d) ventes, dépenses réelles, devis en attente : lignes de l'année et sommes de _bilan, dites par _ba_total ;
       solde = ventes − dépenses réelles seulement quand aucun montant ne manque, sinon NON_EVALUABLE ;
    e) martelages de l'année (tiges vertes et tiges sèches à part, volume tel que martelage_calc le rend) et unités dont
       des placettes d'inventaire portent une date de l'année (chiffres de la synthèse existante, non recalculés) ;
    f) observations du carnet de l'année ;
    g) « late » : lignes en retard selon la règle des rappels (_prog_due), avec pour année de référence l'année du bilan
       (l'année en cours si le bilan porte sur une année à venir), d'après ce qui est noté aujourd'hui."""
    today = today or datetime.date.today()
    ys = str(year)
    marks = [m for m in (g.get("marks") or [])]
    calcs = {}

    def calc(m):                                    # un seul calcul par martelage, partagé avec _bilan
        if id(m) not in calcs:
            calcs[id(m)] = mark_calc(m)
        return calcs[id(m)]

    full = _bilan(lines, items, {"sales": g.get("sales") or [], "expenses": g.get("expenses") or [], "journal": g.get("journal") or [], "marks": marks}, calc)
    B, und = full["years"].get(ys) or full["empty"], full["years"].get("")

    def item(x):
        v = items.get(str(x.get("key") or "")) or {}
        return v if isinstance(v, dict) else {}

    order = lambda r: (r["unit"], r["t"], r["nat"])   # noqa: E731
    planned, moved_in, late = [], [], []
    ref = min(year, today.year)
    for x in lines:
        v = item(x)
        r = _prog_line(x, v)
        if r["prog_year"] == year:
            planned.append(r)
        elif r["state"] == "reporte" and r["to_year"] == ys:
            moved_in.append(r)
        due, status = _prog_status(r["prog_year"], v, ref)   # même statut que le calendrier de gestion
        if status == "retard":
            late.append(dict(r, due=due))
    planned.sort(key=order)
    moved_in.sort(key=order)
    late.sort(key=lambda r: (r["due"],) + order(r))
    extra = [r for r in B["done"]["list"] if r["prog_year"] != year]

    def in_year(r):
        return _b_year(r.get("date")) == ys

    by_date = lambda r: (str(r.get("date") or ""), str(r.get("unit") or ""))   # noqa: E731
    sales = [{"date": str(r.get("date") or ""), "unit": str(r.get("unit") or ""), "lot": str(r.get("lot") or "")[:200], "buyer": str(r.get("buyer") or "").strip()[:200],
              "mode": str(r.get("mode") or ""), "volume": _b_num(r.get("volume")), "vol_unit": str(r.get("vol_unit") or "m³"), "amount": _b_num(r.get("amount"))}
             for r in sorted((r for r in g.get("sales") or [] if in_year(r)), key=by_date)]

    def exp(r):
        return {"date": str(r.get("date") or ""), "unit": str(r.get("unit") or ""), "kind": str(r.get("kind") or ""), "what": str(r.get("what") or "")[:200],
                "company": str(r.get("company") or "")[:200], "status": str(r.get("status") or ""), "amount": _b_num(r.get("amount"))}

    exps = [exp(r) for r in sorted((r for r in g.get("expenses") or [] if in_year(r) and r.get("status") != "devis"), key=by_date)]
    quotes = [exp(r) for r in sorted((r for r in g.get("expenses") or [] if in_year(r) and r.get("status") == "devis"), key=by_date)]
    # devis plus anciens (ou sans date) toujours à l'état « devis » : dits à part, comme les rappels de l'accueil (aucun délai jugé)
    older = [exp(r) for r in sorted((r for r in g.get("expenses") or [] if r.get("status") == "devis" and (_b_year(r.get("date")) or "0") < ys), key=by_date)]
    o_amt = [x["amount"] for x in older]
    s_tot = _ba_total(B["sales"]["n"], B["sales"]["amount"], B["sales"]["no_amount"])
    e_tot = _ba_total(B["exp"]["n"], B["exp"]["amount"], B["exp"]["no_amount"])
    missing = [t for t, x in (("vente", s_tot), ("dépense", e_tot)) if x["no_amount"]]
    if not B["sales"]["n"] and not B["exp"]["n"]:
        balance = {"status": "EMPTY"}
    elif missing:
        balance = {"status": "NON_EVALUABLE", "reason": "montant non écrit pour " + " et ".join(
            f"{x['no_amount']} {t}{'s' if x['no_amount'] > 1 else ''}" for t, x in (("vente", s_tot), ("dépense", e_tot)) if x["no_amount"])}
    else:
        balance = {"status": "COMPUTED", "amount": B["balance"]}

    mk = []
    for m in sorted((m for m in marks if in_year(m)), key=by_date):
        c = calc(m)
        cd = c.get("dead") or {}
        mk.append({"date": str(m.get("date") or ""), "unit": str(m.get("unit") or ""), "who": str(m.get("who") or "")[:120], "link": str(m.get("link") or "")[:200],
                   "green": c["total"], "dry": int(cd.get("total") or 0), "g_m2": c["g_m2"], "dry_g_m2": float(cd.get("g_m2") or 0), "volume": c["volume"]})
    M = B["marks"]
    inv = []
    for x in inventory or []:
        dates = sorted(d for d in (x.get("dates") or []) if _b_year(d) == ys)
        if dates:
            inv.append({"unit": str(x.get("unit") or ""), "dates": dates, "other_years": any(_b_year(d) != ys for d in (x.get("dates") or [])),
                        "plots": x.get("plots"), "green_n_ha": x.get("green_n_ha"), "dry_stems": x.get("dry_stems"), "volume": x.get("volume")})
    inv.sort(key=lambda r: r["unit"])

    def photos(r):
        n = r.get("photos")
        return len(n) if isinstance(n, list) else n if isinstance(n, int) and not isinstance(n, bool) and n >= 0 else 0

    jn = [{"date": str(r.get("date") or ""), "unit": str(r.get("unit") or ""), "kind": str(r.get("kind") or ""), "text": str(r.get("text") or "")[:160],
           "photos": photos(r)} for r in sorted((r for r in g.get("journal") or [] if in_year(r)), key=by_date)]

    years = {int(y) for y in full["years"] if y} | {today.year, year}
    p = [_ba_int_year(v) for v in period] if isinstance(period, (list, tuple)) and len(period) == 2 else []
    if len(p) == 2 and None not in p and p[0] <= p[1] and p[1] - p[0] <= 40:
        years |= set(range(p[0], p[1] + 1))
    else:
        p = None
    return {"year": year, "today": today.isoformat(), "years": sorted(years), "period": p,
            "planned": {"lines": planned, "moved_in": moved_in, "counts": B["prog"]},
            "extra": {"lines": extra},
            "done": {k: v for k, v in B["done"].items() if k != "list"},
            "sales": {"lines": sales, "total": s_tot, "volumes": B["sales"]["volumes"]},
            "expenses": {"lines": exps, "total": e_tot,
                         "quotes": {"lines": quotes, "total": _ba_total(B["exp"]["devis_n"], B["exp"]["devis"], B["exp"]["devis_no_amount"]),
                                    "older": older, "older_total": _ba_total(len(older), sum(a for a in o_amt if a is not None), sum(1 for a in o_amt if a is None))}},
            "balance": balance,
            "marks": {"lines": mk, "n": M["n"], "green": M["stems"] - M["dead"], "dry": M["dead"], "g_m2": M["g_m2"], "dry_g_m2": M["dead_g_m2"], "volume": M["volume"]},
            "inventory": {"units": inv},
            "journal": {"lines": jn, "n": B["journal"]["n"], "photos": B["journal"]["photos"], "by_kind": B["journal"]["by_kind"]},
            "late": {"ref_year": ref, "lines": late},
            # sans date : « expenses » = dépenses réelles seulement ; les devis sans date sont comptés à part (« quotes »),
            # parce qu'ils sont déjà listés dans chaque bilan annuel avec les devis plus anciens (quotes.older)
            "undated": {"sales": und["sales"]["n"], "expenses": und["exp"]["n"], "quotes": und["exp"]["devis_n"], "journal": und["journal"]["n"], "marks": und["marks"]["n"],
                        "done": und["done"]["n"]} if und else {"sales": 0, "expenses": 0, "quotes": 0, "journal": 0, "marks": 0, "done": 0}}


def bilan_annuel_calc(server, b: dict) -> dict:
    """Bilan annuel de la forêt : calculé sur ce que la page montre, comme les bilans (aucune écriture, aucun fichier lu
    en dehors des tarifs de cubage que martelage_calc consulte déjà)."""
    keys = ("lines", "sales", "expenses", "journal", "marks", "inventory")
    if not isinstance(b, dict) or any(not isinstance(b.get(k, []), list) or len(b.get(k, [])) > 5000 for k in keys) or not isinstance(b.get("items", {}), dict):
        raise InputError("requête illisible")
    if any(not isinstance(r, dict) for k in keys for r in b.get(k, [])):
        raise InputError("ligne illisible")
    year = _ba_int_year(b.get("year"))
    if year is None:
        raise InputError("année du bilan illisible")
    inv = []
    for x in b.get("inventory", []):               # chiffres de la synthèse des placettes (/api/inventaire), repris tels quels
        dates, vol = x.get("dates", []), x.get("volume")
        num = lambda v: v if isinstance(v, (int, float)) and not isinstance(v, bool) and v == v and abs(v) != float("inf") else None   # noqa: E731
        if not isinstance(dates, list) or len(dates) > 2000 or (vol is not None and not isinstance(vol, dict)):
            raise InputError("inventaire illisible")
        inv.append({"unit": _g_txt(x.get("unit"), "inventaire, unité", 60), "dates": [d for d in (str(d) for d in dates) if _b_year(d)],
                    "plots": num(x.get("plots")), "green_n_ha": num(x.get("green_n_ha")), "dry_stems": num(x.get("dry_stems")),
                    "volume": None if vol is None else {"status": "COMPUTED", "m3_ha": num(vol.get("m3_ha")), "nature": str(vol.get("nature") or "")[:80]}
                    if vol.get("status") == "COMPUTED" and num(vol.get("m3_ha")) is not None else {"status": "NON_EVALUABLE", "reason": str(vol.get("reason") or "")[:300]}})
    marks = [_mark_check(v, i) for i, v in enumerate(b.get("marks", []))]
    return _bilan_annuel(year, b.get("lines", []), b.get("items", {}),
                         {"sales": b.get("sales", []), "expenses": b.get("expenses", []), "journal": b.get("journal", []), "marks": marks},
                         lambda m: martelage_calc(server, {"mark": m}), inv, b.get("period"))


# ----- lot G124 (demande de Loumaye, 16/12) : ce qui a changé dans la fiche depuis le dernier PSG fait -----
def _sheet_names(path: str) -> list:
    import zipfile
    with zipfile.ZipFile(path) as z:
        wb = z.read("xl/workbook.xml").decode("utf-8")
    return [html.unescape(n) for n in re.findall(r'<sheet [^>]*name="([^"]*)"', wb)]


def _sheet_records(path: str, name: str):
    """(en-têtes, [(n° de ligne, {en-tête: texte})]) : l'en-tête est la première ligne d'au moins trois cellules remplies."""
    rows = f._read_sheet(path, name, required=False) or []
    head, out = None, []
    for rn, cells in rows:
        if head is None:
            if sum(1 for v in cells.values() if str(v).strip()) >= 3:
                head = {c: str(v).strip() for c, v in cells.items() if str(v).strip()}
            continue
        rec = {head[c]: str(v).strip() for c, v in cells.items() if c in head and str(v).strip()}
        if rec:
            out.append((rn, rec))
    return list((head or {}).values()), out


def _clip(t: str, n: int = 160) -> str:
    t = " ".join(str(t).split())
    return t if len(t) <= n else t[:n - 1] + "…"


def fiche_changes(old: str, new: str) -> list:
    """Différences lisibles entre deux versions de la fiche, feuille par feuille. Saisie : par clé de question ;
    autres feuilles : lignes retirées, ajoutées ou modifiées (une ligne modifiée garde sa première colonne)."""
    out = []
    olds, news = _sheet_names(old), _sheet_names(new)
    for sh in news + [n for n in olds if n not in news]:
        if sh not in olds or sh not in news:
            out.append({"sheet": sh, "items": [{"what": "feuille " + ("ajoutée" if sh in news else "retirée")}]})
            continue
        h0, a = _sheet_records(old, sh)
        h1, b = _sheet_records(new, sh)
        items = []
        if sh == "Saisie":
            key = h1[0] if h1 else None
            A = {r.get(key, ""): r for _, r in a if r.get(key)}
            for _, r in b:
                k = r.get(key, "")
                o = A.pop(k, None) if k else None
                for col in h1[3:]:
                    v0, v1 = (o or {}).get(col, ""), r.get(col, "")
                    if v0 != v1:
                        items.append({"what": "modifié" if v0 and v1 else "ajouté" if v1 else "effacé", "label": k + " · " + _clip(r.get(h1[2], "") if len(h1) > 2 else "", 90),
                                      "field": col, "old": _clip(v0), "new": _clip(v1)})
        else:
            sig = lambda r: tuple(sorted(r.items()))
            ca = {}
            for _, r in a:
                ca[sig(r)] = ca.get(sig(r), 0) + 1
            added = []
            for rn, r in b:
                if ca.get(sig(r)):
                    ca[sig(r)] -= 1
                else:
                    added.append((rn, r))
            removed = [r for _, r in a if ca.get(sig(r), 0) > 0 and not ca.__setitem__(sig(r), ca[sig(r)] - 1)]
            first = (h1 or h0 or [""])[0]
            for rn, r in added:
                twin = next((x for x in removed if x.get(first) and x.get(first) == r.get(first)), None)
                if twin is not None:
                    removed.remove(twin)
                    ch = [{"field": c, "old": _clip(twin.get(c, "")), "new": _clip(r.get(c, ""))} for c in h1 if twin.get(c, "") != r.get(c, "")]
                    items.append({"what": "modifié", "label": f"ligne {rn} · " + " · ".join(r.get(c, "") for c in h1[:2] if r.get(c)), "changes": ch})
                else:
                    items.append({"what": "ajouté", "label": f"ligne {rn} · " + _clip(" · ".join(r.values()), 140)})
            for r in removed:
                items.append({"what": "retiré", "label": _clip(" · ".join(r.values()), 140)})
        if items:
            out.append({"sheet": sh, "items": items})
    return out


def changes_since(server, b: dict) -> dict:
    se = server.session
    cur = latest_version(se.form)
    m = VERSION_RE.match(os.path.basename(cur))
    v = str((b or {}).get("from") or "")
    if not m or not re.fullmatch(r"\d{1,4}", v):
        raise InputError("version de départ illisible")
    old = os.path.join(os.path.dirname(cur), m.group(1) + v + ".xlsx")
    if not os.path.exists(old):
        raise InputError("fiche v" + v + " introuvable")
    return {"from": "v" + v, "to": "v" + m.group(2), "sheets": fiche_changes(old, cur)}


# ----- lot G123 (demande de Loumaye, 16/12) : sauvegarde du dossier d'une forêt dans un seul fichier .zip -----
# Rien n'est effacé ni remplacé : chaque sauvegarde est un nouveau fichier dans data/sauvegardes (hors Git).
BK_OLD = re.compile(r"(_avant-|\.partiel$|\.\d+\.json$|~\$)")


def _bk_dir(server) -> str:
    return os.path.join(server.data_root, "sauvegardes")


def _cfg_paths(config: str) -> set:
    """Fichiers nommés par la configuration de la forêt (fiche de départ, manifestes, documents) : toujours gardés."""
    try:
        with open(config, encoding="utf-8") as fh:
            cfg = json.load(fh)
    except (OSError, ValueError):
        return set()
    vals = [cfg.get(k) for k in ("form", "manifest", "manifest_form", "carte", "nouveau")]
    vals += list((cfg.get("build") or {}).values())
    docs = cfg.get("documents") or {}
    vals += [v for k in ("tableaux", "terrain") for v in (docs.get(k) or {}).values()]
    return {os.path.abspath(v) for v in vals if isinstance(v, str) and v}


def backup_files(se, full: bool, keep: set | None = None) -> list:
    """(chemin sur le disque, nom dans le .zip). « essentiel » : la fiche en cours et ses documents, tous les autres
    fichiers du dossier, sans les anciennes versions ni les copies de sécurité ; « complet » : tout le dossier."""
    folder = os.path.dirname(os.path.abspath(se.form))
    cur = VERSION_RE.match(os.path.basename(se.form))
    prefix, n = (cur.group(1), cur.group(2)) if cur else (None, None)
    out = []
    for root, dirs, files in os.walk(folder):
        dirs.sort()
        for name in sorted(files):
            if not full and os.path.abspath(os.path.join(root, name)) not in (keep or set()):
                if BK_OLD.search(name):
                    continue
                m = re.match(re.escape(prefix) + r"(\d+)(?:[_.])", name) if prefix else None
                if m and m.group(1) != n:
                    continue
            path = os.path.join(root, name)
            top = os.path.join(os.path.basename(os.path.dirname(folder)), os.path.basename(folder))   # forêt/dossier du PSG
            out.append((path, os.path.join(top, os.path.relpath(path, folder)).replace(os.sep, "/")))
    ext = set()   # fichiers de référence lus par le PSG hors du dossier (stations, règles) : copiés à part
    for v in (getattr(se, "build_args", None) or {}).values():
        if isinstance(v, str) and os.path.isfile(v) and not os.path.abspath(v).startswith(folder + os.sep):
            ext.add(os.path.abspath(v))
    out += [(p, "_references/" + os.path.basename(p)) for p in sorted(ext)]
    return out


def backup_make(server, b: dict) -> dict:
    import zipfile
    se = server.session
    full = (b or {}).get("mode") == "complet"
    files = backup_files(se, full, _cfg_paths(server.config) if server.config else set())
    folder = os.path.dirname(os.path.abspath(se.form))
    stem = re.sub(r"[^\w.-]+", "-", os.path.basename(os.path.dirname(folder)) + "_" + os.path.basename(folder))
    os.makedirs(_bk_dir(server), exist_ok=True)
    base = os.path.join(_bk_dir(server), f"{stem}_{time.strftime('%Y%m%d-%H%M')}{'_complet' if full else ''}")
    out, k = base + ".zip", 2
    while os.path.exists(out):
        out, k = f"{base}-{k}.zip", k + 1
    with zipfile.ZipFile(out + ".partiel", "w", zipfile.ZIP_DEFLATED) as z:
        for path, arc in files:
            z.write(path, arc)
        z.writestr("LISEZMOI.txt", "Sauvegarde du dossier " + os.path.basename(folder) + " faite le " + time.strftime("%d/%m/%Y à %H:%M")
                   + (" (complète : toutes les versions)" if full else " (fiche en cours et ses documents, sans les anciennes versions)")
                   + ".\nFiche en cours : " + os.path.basename(se.form)
                   + "\nPour la remettre : dans l'appli, écran Mon PSG, « Sauvegarder mon dossier », bouton « Restaurer » en face de cette sauvegarde"
                   + "\n(sur un autre PC : copier d'abord ce fichier .zip dans le dossier data/sauvegardes de l'appli)."
                   + "\nÀ la main : décompresser dans le dossier data de l'appli (un dossier du même nom ne doit pas déjà s'y trouver)."
                   + "\n_references : copies des fichiers de référence lus par le PSG (stations, règles), pour mémoire.\n")
    os.replace(out + ".partiel", out)
    return {"ok": True, "name": os.path.basename(out), "files": len(files), "size": os.path.getsize(out), "list": backup_list(server)["list"]}


def backup_list(server) -> dict:
    d = _bk_dir(server)
    names = sorted((n for n in os.listdir(d) if n.endswith(".zip")), key=lambda n: -os.path.getmtime(os.path.join(d, n))) if os.path.isdir(d) else []
    return {"folder": d, "list": [{"name": n, "size": os.path.getsize(os.path.join(d, n)),
                                    "date": time.strftime("%d/%m/%Y %H:%M", time.localtime(os.path.getmtime(os.path.join(d, n))))} for n in names[:30]]}


BK_NAME = re.compile(r"[\w.-]{1,200}\.zip")
BK_PART = re.compile(r"[\w.'’ ()-]{1,120}")


def backup_restore(server, b: dict) -> dict:
    """Lot G174 : remet en place le dossier d'une sauvegarde, à son emplacement d'origine (data/<forêt>/<dossier>).
    Rien n'est effacé : le dossier qui s'y trouve part d'abord dans la corbeille de l'appli (restaurable). La sauvegarde
    est relue en entier et décompressée à côté avant tout déplacement ; seuls les fichiers du dossier de la forêt sont repris."""
    import shutil
    import zipfile
    name = str((b or {}).get("name") or "")
    src = os.path.join(_bk_dir(server), name)
    if not BK_NAME.fullmatch(name) or not os.path.isfile(src):
        raise InputError("sauvegarde inconnue")
    root = os.path.abspath(server.data_root)
    refus = "ce fichier n'est pas une sauvegarde faite par l'appli : rien n'est changé"
    try:
        with zipfile.ZipFile(src) as z:
            names = [n for n in z.namelist() if not n.endswith("/") and n != "LISEZMOI.txt" and not n.startswith("_references/")]
            tops = {tuple(n.split("/")[:2]) for n in names}
            if len(tops) != 1 or any(len(n.split("/")) < 3 for n in names):
                raise InputError(refus)
            forest, sub = next(iter(tops))
            if (not BK_PART.fullmatch(forest) or not BK_PART.fullmatch(sub) or forest in ("corbeille", "sauvegardes")
                    or {forest, sub} & {".", ".."}):
                raise InputError(refus)
            prefix = forest + "/" + sub + "/"
            if prefix + "saisie.json" not in names:
                raise InputError("sauvegarde sans la configuration de la forêt (saisie.json) : rien n'est changé")
            if any(".." in n.split("/") or "\\" in n or ":" in n for n in names):
                raise InputError("sauvegarde illisible (noms de fichiers inattendus) : rien n'est changé")
            if z.testzip() is not None:
                raise InputError("sauvegarde abîmée (un fichier ne se relit pas) : rien n'est changé")
            dest = os.path.join(root, forest, sub)
            tmp = dest + ".restauration"
            if os.path.exists(tmp):
                raise InputError("une restauration précédente est restée en cours, rien n'est changé : " + tmp)
            try:
                for n in names:
                    out = os.path.join(tmp, *n[len(prefix):].split("/"))
                    os.makedirs(os.path.dirname(out), exist_ok=True)
                    with z.open(n) as fi, open(out, "wb") as fo:
                        shutil.copyfileobj(fi, fo)
                    t = time.mktime(z.getinfo(n).date_time + (0, 0, -1))     # date du fichier d'origine, gardée
                    os.utime(out, (t, t))
            except OSError as e:
                shutil.rmtree(tmp, ignore_errors=True)     # copie de travail de cette restauration seulement
                raise InputError(f"décompression impossible ({e.strerror or e}) : rien n'est changé") from None
    except zipfile.BadZipFile:
        raise InputError("sauvegarde illisible (fichier .zip abîmé) : rien n'est changé") from None
    cfg_path = os.path.join(dest, "saisie.json")
    config = os.path.relpath(cfg_path, nv.ROOT).replace("\\", "/")
    lf = _list_file(server)
    entry = next((x for x in nv.load_list(lf) if x.get("config") == config), None)
    current = bool(server.config) and os.path.abspath(server.config) == os.path.abspath(cfg_path)
    trashed = ""
    if os.path.exists(dest):
        try:
            trashed = cb.put(root, dest, "psg", (entry or {}).get("property") or forest, entry)
        except cb.CorbeilleError as e:
            shutil.rmtree(tmp, ignore_errors=True)         # copie de travail de cette restauration seulement
            raise InputError("le dossier actuel n'a pas pu être mis de côté, rien n'est changé : " + str(e)) from None
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    os.replace(tmp, dest)
    prop, training = (entry or {}).get("property") or forest, bool((entry or {}).get("training"))
    try:
        with open(cfg_path, encoding="utf-8") as fh:
            rp = json.load(fh)["build"]["--reconstruction"]
        with open(rp if os.path.isabs(rp) else os.path.join(nv.ROOT, rp), encoding="utf-8") as fh:
            prop = json.load(fh)["property"]["name"]
        if not entry:
            training = bool(_json_or_empty(os.path.join(dest, "nouveau.json")).get("training"))
    except (OSError, KeyError, ValueError, TypeError):
        pass
    if not entry:
        nv.register(config, prop, training, lf)
    reopened, warn = False, ""
    if current:
        try:
            server.session = open_config(server.config)
            reopened = True
        except (SystemExit, OSError, ValueError, KeyError) as e:
            warn = "le dossier est remis en place, mais la forêt ne s'ouvre pas : " + str(e)
    return {"ok": True, "property": prop, "folder": os.path.relpath(dest, root).replace("\\", "/"), "files": len(names),
            "trashed": trashed, "current": current, "reopened": reopened, "warning": warn, "config": config}


def backup_open(server, b: dict) -> dict:
    d = _bk_dir(server)
    os.makedirs(d, exist_ok=True)
    if sys.platform != "win32":
        raise InputError("ouverture du dossier possible seulement sous Windows : " + d)
    os.startfile(d)  # noqa: S606 — dossier des sauvegardes de ce serveur
    return {"ok": True}


# ----- lot G121 (demande de Loumaye, 16/12) : « En transition », du PSG fini à l'agrément (ce que le propriétaire note) -----
TR_DECISIONS = ("", "agree", "ajourne", "refuse")
TR_MODES = ("", "en ligne", "courrier", "remis en main propre")


def transition_path(se) -> str:
    return os.path.join(os.path.dirname(os.path.abspath(se.form)), "transition.json")


def transition_get(server) -> dict:
    p = transition_path(server.session)
    data = {}
    if os.path.exists(p):
        with open(p, encoding="utf-8") as fh:
            data = json.load(fh)
    return {"data": data, "today": datetime.date.today().isoformat()}


def _tr_date(v, what: str) -> str:
    t = str(v or "").strip()
    if t and not re.fullmatch(r"\d{4}-\d{2}-\d{2}", t):
        raise InputError(f"{what} : date illisible ({t})")
    return t


def _tr_text(v, what: str, n: int = 600) -> str:
    t = str(v or "")
    if len(t) > n:
        raise InputError(f"{what} : {n} caractères au plus")
    return t


def transition_save(server, b: dict) -> dict:
    """Dates et décisions déclarées par le propriétaire ; l'application ne transmet rien et ne suppose aucun délai."""
    d = (b or {}).get("data") if isinstance(b, dict) else None
    if not isinstance(d, dict):
        raise InputError("requête illisible")
    mode, dec = str(d.get("mode") or ""), str(d.get("decision") or "")
    if mode not in TR_MODES or dec not in TR_DECISIONS:
        raise InputError("mode d'envoi ou décision inconnus")
    reqs = d.get("requests") or []
    if not isinstance(reqs, list) or len(reqs) > 50 or not all(isinstance(r, dict) for r in reqs):
        raise InputError("demandes de compléments illisibles")
    out = {"sent": _tr_date(d.get("sent"), "date d'envoi"), "mode": mode, "to": _tr_text(d.get("to"), "destinataire", 200),
           "receipt": _tr_date(d.get("receipt"), "accusé de réception"), "ref": _tr_text(d.get("ref"), "référence du dossier", 120),
           "requests": [{"date": _tr_date(r.get("date"), "date de la demande"), "what": _tr_text(r.get("what"), "demande"),
                         "answered": _tr_date(r.get("answered"), "date de la réponse"), "answer": _tr_text(r.get("answer"), "réponse")}
                        for r in reqs],
           "council": _tr_date(d.get("council"), "date du conseil"), "decision": dec,
           "decision_date": _tr_date(d.get("decision_date"), "date de la décision"),
           "approval_ref": _tr_text(d.get("approval_ref"), "référence de l'agrément", 120),
           "notes": _tr_text(d.get("notes"), "notes", 2000), "checked": {}}
    ck = d.get("checked") or {}
    if not isinstance(ck, dict) or len(ck) > 40:
        raise InputError("liste d'envoi illisible")
    for k, v in ck.items():
        out["checked"][_tr_text(k, "élément de la liste", 120)] = bool(v)
    p = transition_path(server.session)
    if not getattr(server.session, "_tr_backed", False):
        nv._backup(p)
        server.session._tr_backed = True
    with open(p + ".partiel", "w", encoding="utf-8", newline="\n") as fh:
        json.dump(out, fh, ensure_ascii=False, indent=1)
    os.replace(p + ".partiel", p)
    return {"ok": True, "data": out}


def cadastre_ref(server, b: dict) -> dict:
    """Lot G112 : référence cadastrale (section, numéro, lieu-dit) déclarée par le rédacteur pour une parcelle dessinée sur
    la carte. Le contour dessiné reste la géométrie ; la référence n'est pas vérifiée auprès du cadastre (dit dans le PSG)."""
    path = json.load(open(server.config, encoding="utf-8"))["build"]["--reconstruction"]
    lab = str((b or {}).get("label") or "")
    sec = str((b or {}).get("section") or "").strip().upper()
    num = str((b or {}).get("numero") or "").strip()
    ld = str((b or {}).get("lieu_dit") or "").strip()
    if (sec or num) and not (re.fullmatch(r"[0-9]{0,3}[A-Z]{1,2}", sec) and re.fullmatch(r"[0-9]{1,4}", num)):
        raise InputError("section : une ou deux lettres (ex. A, ZB) ; numéro : 1 à 4 chiffres (ex. 682)")
    if len(ld) > 80:
        raise InputError("lieu-dit : 80 caractères au plus")
    rec = json.load(open(path, encoding="utf-8"))
    hit = [c for c in rec.get("cadastral", []) if not c.get("section") and c.get("number") == lab]
    if len(hit) != 1:
        raise InputError(f"parcelle dessinée « {lab} » introuvable")
    c = hit[0]
    for k, v in (("declared_section", sec), ("declared_number", num)):
        if v:
            c[k] = v
        else:
            c.pop(k, None)
    c["lieu_dit"] = ld or None
    nv._backup(path)
    with open(path, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(rec, fh, ensure_ascii=False, indent=1)
    server.session = open_config(server.config)
    return {"ok": True, "label": lab, "section": sec, "numero": num, "lieu_dit": ld}


def wish_plan(se: "Session", body: dict) -> dict:
    """Lot G60 : calendrier des coupes et travaux souhaités (lignes structurées), calculé par psg_form.wish_schedule."""
    lines = se.parse_extra({"wish_lines": (body or {}).get("wish_lines", [])}).get("wish_lines", [])
    prog = [r for r in (body or {}).get("cuts", []) if isinstance(r, dict)]
    cuts, works, errs = f.wish_schedule(lines, int(se.start), int(se.end), prog)
    return {"cuts": cuts, "works": works, "errors": errs}


def prediag_refresh(server) -> dict:
    """Refait le pré-diagnostic des stations (lot G48) avec la fiche actuelle (feuilles Sol et Flore) et les mêmes
    propositions de l'assistant (lecture IA, à relire) : les faits sont recalculés et les propositions recontrôlées ;
    une proposition que les nouvelles observations contredisent est refusée et dite telle quelle. Nouvelle version des
    fichiers (rien n'est écrasé) ; la configuration pointe ensuite vers elle (ancienne configuration gardée)."""
    cfg = json.load(open(server.config, encoding="utf-8")) if server.config and os.path.exists(server.config) else {}
    terrain = (cfg.get("documents") or {}).get("terrain") or {}
    pj = terrain.get("--prediag")
    if not pj or not os.path.exists(pj):
        raise InputError("pas de pré-diagnostic pour cette forêt")
    d = os.path.dirname(pj)
    props = os.path.join(d, "propositions.json")
    if not os.path.exists(props):
        raise InputError("propositions de l'assistant introuvables (propositions.json à côté du pré-diagnostic)")
    old = json.load(open(pj, encoding="utf-8"))
    build = cfg.get("build") or {}
    geo_name = str((old.get("sources") or {}).get("géologie (couche)", "")).split(",")[0].strip()
    geo = _find_reference(server.data_root, geo_name) if geo_name else None
    rel = build.get("--relief")
    args = {"--manifest": cfg.get("manifest"), "--unites": cfg.get("carte"), "--relief": rel,
            "--relief-grid": os.path.join(os.path.dirname(rel), "relief-grid.json") if rel else None,
            "--geologie-layer": geo[:-4] if geo and geo.endswith(".shp") else None, "--guide": build.get("--station-guide"),
            "--propositions": props}
    missing = [k for k, v in args.items() if not v or not os.path.exists(v if k != "--geologie-layer" else v + ".shp")]
    if missing:
        raise InputError("pré-diagnostic impossible, fichiers absents : " + ", ".join(missing))
    if build.get("--hauteurs") and os.path.exists(build["--hauteurs"]):
        args["--hauteurs"] = build["--hauteurs"]
    args["--answers"] = server.session.form
    n = max([int(m.group(1) or 1) for f in os.listdir(d) if (m := PREDIAG_V.match(f))] or [1]) + 1
    out_json = os.path.join(d, f"prediag_v{n}.json")
    out_docx = os.path.join(d, f"Prediagnostic_stations_v{n}.docx")
    cmd = [sys.executable, "-X", "utf8", os.path.join(HERE, "prediag.py"), "--out", out_docx, "--out-json", out_json]
    for k, v in args.items():
        cmd += [k, v]
    p = subprocess.run(cmd, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=MAKE_TIMEOUT)
    if p.returncode != 0:
        lines = (p.stderr or p.stdout or "échec").strip().splitlines()
        raise InputError("pré-diagnostic non refait : " + " ".join(lines[-15:]))
    nv._backup(server.config)
    cfg.setdefault("documents", {}).setdefault("terrain", {})["--prediag"] = os.path.relpath(out_json, os.getcwd()).replace("\\", "/")
    json.dump(cfg, open(server.config, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    server.session = open_config(server.config)
    try:
        summary = json.loads(p.stdout.strip().splitlines()[-1])
    except (ValueError, IndexError):
        summary = {}
    return {"json": os.path.basename(out_json), "docx": os.path.basename(out_docx), "folder": d, "form": os.path.basename(args["--answers"]),
            **summary}


def steps_get(server) -> dict:
    """Étapes de préparation d'une forêt créée dans l'appli (lot G47), avec leur état noté dans nouveau.json."""
    cfg = json.load(open(server.config, encoding="utf-8")) if server.config and os.path.exists(server.config) else {}
    if not cfg.get("nouveau") or not os.path.exists(cfg["nouveau"]):
        return {"steps": []}
    st = (json.load(open(cfg["nouveau"], encoding="utf-8")).get("steps") or {})
    return {"steps": [dict({"id": k, "label": t, "status": "a_faire", "detail": ""}, **(st.get(k) or {})) for k, t in nv.STEPS]}


def step_retry(server, b) -> dict:
    """Relance une étape de préparation restée « à compléter » ou « à faire » (jamais une étape faite : rien n'est
    écrasé ; jamais la fiche, qui a ses propres versions). Les fichiers produits entrent dans la configuration."""
    cfg, folder = _units_cfg(server)
    step = (b or {}).get("step") if isinstance(b, dict) else None
    cur = {x["id"]: x for x in steps_get(server)["steps"]}
    if step not in cur or step == "fiche":
        raise InputError("étape inconnue ou non relançable")
    if cur[step]["status"] == "fait":
        raise InputError("étape déjà faite : rien n'est refait")
    res = nv.run_step(folder, step)
    added = []
    # lot G169 : la région forestière « à compléter » a quand même écrit son fichier (texte partiel de la rubrique 2.1)
    if res["status"] == "fait" or step == "region":
        build = dict(cfg.get("build") or {})
        for k, v in nv.build_args(folder).items():
            if k not in build and (res["status"] == "fait" or k == "--region"):
                build[k] = v
                added.append(k)
        if added:
            nv._backup(server.config)
            cfg["build"] = build
            json.dump(cfg, open(server.config, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
            server.session = open_config(server.config)
    return dict(res, added=added)


def units_get(server) -> dict:
    """Écran Unités (lot G33) : contours de la forêt et des unités en Lambert-93, types existants."""
    cfg, folder = _units_cfg(server)
    g = json.load(open(cfg["carte"], encoding="utf-8"))
    rec = server.session.recon
    info = {u["code"]: u for u in rec["units"]}
    units = []
    for ft in g.get("features") or []:
        code = (ft.get("properties") or {}).get("unite")
        geo = ft.get("geometry") or {}
        polys = geo["coordinates"] if geo.get("type") == "MultiPolygon" else [geo.get("coordinates")]
        u = info.get(code) or {}
        units.append({"code": code, "fp": u.get("fp") or "1", "type": u.get("stand_type_code") or "",
                      "label": u.get("stand_type_label") or "", "polys": polys})
    return {"property": rec["property"]["name"], "forest": nv.forest_polys(folder), "units": units,
            "parcels": nv.parcel_polys(folder),
            "form": os.path.basename(server.session.form)}


def units_save(server, b) -> dict:
    """Enregistre le découpage, puis une nouvelle version de la fiche (réponses reprises) ; la forêt est rouverte."""
    cfg, folder = _units_cfg(server)
    r = nv.save_units(folder, (b or {}).get("units") if isinstance(b, dict) else None)
    cur = latest_version(cfg["form"])
    new = next_version(cur)
    p = subprocess.run([sys.executable, "-X", "utf8", os.path.join(HERE, "psg_form.py"), "--manifest", r["manifest"], "--out", new,
                        "--prefill", cur], capture_output=True, text=True, encoding="utf-8", errors="replace")
    if p.returncode != 0:
        raise InputError("fiche non refaite : " + ((p.stderr or p.stdout).strip().splitlines() or ["échec"])[-1])
    rel = lambda x: os.path.relpath(x, os.getcwd()).replace("\\", "/")
    nv._backup(server.config)
    cfg["manifest"] = rel(r["manifest"])
    json.dump(cfg, open(server.config, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    server.session = open_config(server.config)
    return {"form": os.path.basename(new), "units": r["units"], "heights": r["heights"]}


def _plan_units(server) -> tuple[list[dict], str]:
    """Unités de la forêt ouverte avec leur contour Lambert-93 et leur type (plan d'inventaire, lot G36)."""
    cfg = json.load(open(server.config, encoding="utf-8")) if server.config and os.path.exists(server.config) else {}
    if not cfg.get("carte") or not os.path.exists(cfg["carte"]):
        raise InputError("pas de contours des unités en Lambert-93 (clé « carte » de la configuration) : plan impossible")
    info = {u["code"]: u for u in server.session.recon["units"]}
    out = []
    for ft in json.load(open(cfg["carte"], encoding="utf-8")).get("features") or []:
        code = (ft.get("properties") or {}).get("unite")
        geo = ft.get("geometry") or {}
        if not code or geo.get("type") not in ("Polygon", "MultiPolygon"):
            continue
        u = info.get(code) or {}
        out.append({"code": code, "type": u.get("stand_type_code") or "", "label": u.get("stand_type_label") or "",
                    "polys": geo["coordinates"] if geo["type"] == "MultiPolygon" else [geo["coordinates"]]})
    return out, os.path.dirname(os.path.abspath(server.config))


def plan_get(server) -> dict:
    units, folder = _plan_units(server)
    plan = pi.load(folder)
    strata = pi.strata_of(units)
    obs = pi.observed(server.session.build_args.get("--inventory"))           # CV mesuré (lot G37)
    links = {c: (r.get("stratum") or "").strip() for c, r in (server.session.stands or {}).items() if (r.get("stratum") or "").strip()}
    hit = pi.match_observed(strata, obs, links)
    return {"units": units, "strata": [{"id": st["id"], "label": st["label"], "units": [u["code"] for u in st["units"]],
                                        "area_ha": round(sum(pi.polys_area(u["polys"]) for u in st["units"]) / 10000, 4),
                                        "obs_link": hit[st["id"]] or ""} for st in strata],
            "observed": obs, "references": pi.references(),                   # repères (lot G39)
            "other_forests": pi.other_forests(nv.load_list(_list_file(server)), server.config),
            "radius_m": tr.PLOT_RADIUS_M, "method": pi.METHOD, "plan": plan,
            "done": pi.done_plots(os.path.join(os.path.dirname(os.path.abspath(server.session.form)), "releves-terrain"), plan)}


def plan_post(server, b) -> dict:
    """Calcule le plan (CV et précision donnés par l'utilisateur) ; l'enregistre si « save »."""
    b = b if isinstance(b, dict) else {}
    units, folder = _plan_units(server)
    try:
        plan = pi.compute(units, b.get("params") or {}, tr.PLOT_RADIUS_M, b.get("seed"), inner=b.get("inner", True) is not False,
                          min_r=b.get("min_radius_m") if b.get("min_radius_m") not in (None, "") else None)
    except pi.PlanError as e:
        raise InputError(str(e))
    if b.get("save"):
        pi.save(folder, plan)
        plan["saved_to"] = os.path.relpath(os.path.join(folder, "inventaire", "plan_placettes.json"), os.getcwd()).replace("\\", "/")
    return plan


def _new_folder(server, rel: str | None) -> str:
    """Dossier d'une forêt en cours de création : sous data/, avec son nouveau.json ; rien d'autre."""
    root = os.path.realpath(server.data_root)
    p = os.path.realpath(os.path.join(nv.ROOT, rel or ""))
    if not p.startswith(root + os.sep) or not os.path.exists(os.path.join(p, "nouveau.json")):
        raise InputError("dossier de création inconnu")
    return p


def new_forest(server, spec) -> dict:
    if not isinstance(spec, dict):
        raise InputError("déclarations attendues")
    r = nv.create(spec, root=server.data_root)
    return {"folder": os.path.relpath(r["folder"], nv.ROOT).replace("\\", "/"), "steps": r["steps"], "departments": r["departments"]}


def new_step(server, b) -> dict:
    folder = _new_folder(server, (b or {}).get("folder") if isinstance(b, dict) else None)
    res = nv.run_step(folder, b.get("step"))
    if b.get("step") == "fiche" and res["status"] == "fait":
        res["config"] = os.path.relpath(os.path.join(folder, "saisie.json"), nv.ROOT).replace("\\", "/")
    return res


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--config", required=True, help="configuration de la forêt (JSON)")
    ap.add_argument("--port", type=int, default=8765)
    ap.add_argument("--no-browser", action="store_true", help="ne pas ouvrir le navigateur")
    ap.add_argument("--sans-telephone", action="store_true", help="ne pas recevoir les relevés du téléphone par le Wi-Fi (lot G45)")
    ap.add_argument("--port-telephone", type=int, default=reception.PORT)
    ap.add_argument("--dossier-releves", default="", help="dossier surveillé où le téléphone dépose ses relevés (défaut : "
                    "OneDrive\\Relevés PSG ; « aucun » pour ne rien surveiller)")
    a = ap.parse_args(argv)
    session = open_config(a.config)
    config = os.path.relpath(os.path.abspath(a.config), os.getcwd()).replace("\\", "/")
    lst = os.path.join(os.getcwd(), "data", "psg-liste.json")
    if config not in {x.get("config") for x in nv.load_list(lst)}:      # la forêt ouverte au lancement entre dans la liste
        nv.register(config, session.recon["property"]["name"], False, lst)
    try:
        httpd = make_server(session, a.port, config, os.path.join(os.getcwd(), "data"))
    except OSError:
        httpd = make_server(session, 0, config, os.path.join(os.getcwd(), "data"))              # port occupé : un port libre au hasard
    url = f"http://127.0.0.1:{httpd.server_address[1]}/"
    print(f"Fiche ouverte : {session.form}\nÉcrans de saisie : {url}  (Ctrl+C pour arrêter ; les écrans ne sont accessibles que depuis ce PC)",
          flush=True)
    if not a.sans_telephone:
        try:
            r = reception.start(httpd, os.path.join(os.getcwd(), "data"), a.port_telephone)
            print(f"Réception du téléphone par le Wi-Fi : port {r.server_address[1]} (envoi de la forêt et réception des relevés seulement, avec le code "
                  "d'appairage ; --sans-telephone pour la couper)", flush=True)
        except OSError as e:
            print(f"Réception du téléphone impossible ({e}) : import par fichier seulement", flush=True)
    folder = None if (a.dossier_releves or "").lower() == "aucun" else (a.dossier_releves or reception.default_folder())
    if folder:
        try:
            reception.start_watch(httpd, folder)
            print(f"Relevés du téléphone repris automatiquement depuis le dossier : {folder}", flush=True)
        except OSError as e:
            print(f"Dossier des relevés inutilisable ({e})", flush=True)
    if not a.no_browser:
        import webbrowser
        webbrowser.open(url)
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        httpd.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
