#!/usr/bin/env python3
"""RTG / CBPS (lot G78, demande de François du 13/12/2026) : dossier d'adhésion au Code des bonnes pratiques sylvicoles
(CBPS) de Bourgogne-Franche-Comté et tableau des parcelles pour une adhésion à un règlement type de gestion (RTG).

Ce que fait l'application :
- un dossier par forêt, gardé sur ce PC (`data/cbps/<dossier>/dossier_vN.json`, une version par enregistrement) ;
- les parcelles peuvent être reprises d'un PSG du PC (cadastre et surfaces boisées déclarées) ;
- des contrôles d'après les règles ÉCRITES du CBPS (relevé hors Git `data/reglementaire-lecture-ia/cbps-bfc-2026.json`,
  lecture IA, non vérifiée) : rien n'est conclu au-delà de ce que le texte dit ; ce qui dépend du terrain (pente, capital
  sur pied…) est signalé « à vérifier » ;
- le Word de la demande, dans l'ordre du formulaire du CNPF (1° à 7°), à joindre au formulaire ou à recopier.

Le formulaire officiel du CNPF BFC reste celui qui se dépose ; l'adhésion n'est jamais déposée par l'application.

  python tooling/psg/cbps.py --reference REF.json --dossier DOSSIER.json --out DEMANDE.docx [--rtg]
"""
from __future__ import annotations

import argparse
import datetime
import json
import os
import re
import sys
import unicodedata

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import build_psg_docx as bd  # noqa: E402

REF_REL = os.path.join("reglementaire-lecture-ia", "cbps-bfc-2026.json")
SCHEMA = "cbps-dossier@1"
LEVELS = ("bloquant", "a_verifier", "info")
CLEAR = "Coupe rase (et coupe par bandes)"
RECONST = ("Reboisement = plantation", "Enrichissement", "Dégagement de semis", "Boisement de terres", "Regarni",
           "Complément de régénération", "Semis artificiel", "Plantation de plançons (peupleraie)")
STAND_COLORS = {"FR": "#2f6b4f", "PEU": "#3f7fb3", "FI": "#6f8f2a", "MFT": "#b0701f", "T": "#8a5a9e"}   # mêmes couleurs que l'écran


def all_works(ref: dict) -> list[str]:
    """Nomenclature du formulaire, puis les travaux ajoutés par familles (relevé, lot G80), sans doublon."""
    out = list(ref["works"])
    for g in ref.get("works_groups") or []:
        out += [x[0] for x in g["items"] if x[0] not in out]
    return out


class DossierError(ValueError):
    pass


def _read(path: str):
    with open(path, encoding="utf-8") as fh:
        return json.load(fh)


def load_ref(data_root: str) -> dict | None:
    p = os.path.join(data_root, REF_REL)
    if not os.path.isfile(p):
        return None
    ref = _read(p)
    return ref if ref.get("schema") == "cbps-reference@1" else None


def _num(v) -> float | None:
    if v in (None, ""):
        return None
    try:
        x = float(str(v).replace(",", ".").replace(" ", ""))
    except ValueError:
        return None
    return x if x == x and abs(x) != float("inf") else None


def fr(x: float, n: int = 2) -> str:
    return f"{x:.{n}f}".replace(".", ",")


def pref(p: dict) -> str:
    """Référence courte d'une parcelle : « Granges A 677 »."""
    return " ".join(x for x in (p.get("commune", ""), p.get("section", ""), str(p.get("numero", ""))) if x).strip()


def blank(name: str, kind: str = "cbps", year: int | None = None) -> dict:
    return {"schema": SCHEMA, "kind": kind if kind in ("cbps", "rtg") else "cbps", "name": name.strip(),
            "created": datetime.date.today().isoformat(), "source_psg": "", "start_year": year or datetime.date.today().year,
            "already": "", "adherent": {k: "" for k in ("nom", "prenoms", "adresse", "complement", "cp", "commune", "tel_fixe",
                                                        "tel_mobile", "mel")},
            "acting": "propre", "mandant": "", "co_owners": "", "real_right": "",
            "parcels": [], "objectives": ["Production de bois"], "objective_other": "", "programme": [], "rtg_org": "", "notes": ""}


def parcels_from_recon(recon: dict) -> list[dict]:
    """Parcelles cadastrales d'un PSG du PC (cadastre IGN, surfaces boisées déclarées) ; peuplement et fiche à choisir."""
    units = recon.get("units") or []
    out = []
    for c in recon.get("cadastral") or []:
        ref = f"{c.get('section', '')} {c.get('number', '')}".strip()
        types = sorted({u.get("stand_type_label") or "" for u in units if ref in [x.strip() for x in str(u.get("cadastral", "")).split(",")]} - {""})
        wooded = c.get("area_wooded_declared_ha")
        out.append({"commune": c.get("commune_name", ""), "dept": str(c.get("insee_code", ""))[:2], "insee": c.get("insee_code", ""),
                    "section": c.get("section", ""), "numero": str(c.get("number", "")),
                    "surface_ha": f"{round(wooded if wooded is not None else (c.get('area_cadastral_m2') or 0) / 10000, 4):g}".replace(".", ","),
                    "stand_type": "", "fiche": "", "essence": "", "stade": "", "commentaire": "; ".join(types),
                    "natura2000": False, "option_rtg": "", "milieux": "", "region_forestiere": ""})
    return out


def validate(d: dict) -> dict:
    """Forme du dossier envoyé par la page (types, longueurs) ; le fond est vu par check()."""
    if not isinstance(d, dict) or d.get("schema") != SCHEMA:
        raise DossierError("dossier mal formé : rechargez la page")
    if not str(d.get("name", "")).strip():
        raise DossierError("nom du dossier vide")
    for k in ("parcels", "programme", "objectives"):
        if not isinstance(d.get(k), list) or len(d[k]) > 500:
            raise DossierError(f"{k} : liste attendue (500 lignes au plus)")
    if not isinstance(d.get("adherent"), dict):
        raise DossierError("adhérent : objet attendu")

    def short(v, n=400):
        s = "" if v is None else str(v)
        if len(s) > n:
            raise DossierError("texte trop long")
        return s
    pts = 0
    for p in d["parcels"]:
        if not isinstance(p, dict):
            raise DossierError("parcelle mal formée")
        for k, v in p.items():
            if k == "geom":                       # contours Lambert-93 repris du PSG (lot G80)
                pts += _check_geom(v)
            elif k != "natura2000":
                short(v)
    if pts > 50000:
        raise DossierError("contours des parcelles trop détaillés")
    for r in d["programme"]:
        if not isinstance(r, dict) or r.get("kind") not in ("coupe", "travaux"):
            raise DossierError("ligne du programme mal formée (coupe ou travaux)")
        for v in r.values():
            short(v)
    for v in list(d["adherent"].values()) + [d.get("notes"), d.get("objective_other"), d.get("co_owners"), d.get("mandant")]:
        short(v, 2000)
    return d


def _check_geom(g) -> int:
    """[[anneau extérieur, trous…], …], anneaux de points [x, y] ; renvoie le nombre de points."""
    n = 0
    if not isinstance(g, list):
        raise DossierError("contour de parcelle mal formé")
    for poly in g:
        if not isinstance(poly, list):
            raise DossierError("contour de parcelle mal formé")
        for ring in poly:
            if not isinstance(ring, list) or not all(isinstance(pt, list) and len(pt) == 2 and all(isinstance(v, (int, float)) for v in pt)
                                                     for pt in ring):
                raise DossierError("contour de parcelle mal formé")
            n += len(ring)
    return n


def check(d: dict, ref: dict | None) -> list[dict]:
    """Contrôles d'après les règles écrites du CBPS. Niveaux : bloquant (la demande ne peut pas partir ainsi),
    a_verifier (dépend d'une donnée que l'application n'a pas, ou dépasse un seuil écrit), info."""
    out: list[dict] = []
    ctx = {"step": "general", "key": None}       # étape de l'écran et élément (parcelle, ligne du programme) concernés

    def add(level, text, page=None):
        out.append({"level": level, "text": text + (f" (CBPS, page {page})" if page else ""), "step": ctx["step"], "key": ctx["key"]})
    if not ref:
        add("bloquant", "règles du CBPS absentes de ce PC (relevé data/reglementaire-lecture-ia/cbps-bfc-2026.json) : contrôles non évaluables")
        return out
    fiches = {f["code"]: f for f in ref["fiches"]}
    stypes = {s["id"]: s for s in ref["stand_types"]}
    rtg = d.get("kind") == "rtg"
    ps = d.get("parcels") or []
    ctx["step"] = "parcelles"
    if not ps:
        add("bloquant", "aucune parcelle cadastrale")
    refs = set()
    total = 0.0
    for p in ps:
        r = pref(p) or "parcelle sans référence"
        ctx["key"] = f"{p.get('section', '')} {p.get('numero', '')}".strip()
        refs.add(f"{p.get('section', '')} {p.get('numero', '')}".strip())
        s = _num(p.get("surface_ha"))
        if not (p.get("section") and p.get("numero")):
            add("bloquant", f"{r} : section et numéro cadastraux à remplir")
        if s is None or s <= 0:
            add("bloquant", f"{r} : surface (ha) à remplir")
        else:
            total += s
        if rtg:
            if not str(p.get("option_rtg", "")).strip():
                add("a_verifier", f"{r} : option sylvicole du RTG à choisir avec la coopérative ou l'expert")
            continue
        f = str(p.get("fiche", "")).strip()
        if not f:
            add("bloquant", f"{r} : fiche du CBPS à choisir pour le type de peuplement")
        elif f not in fiches:
            add("a_verifier", f"{r} : « {f} » n'est pas une fiche du CBPS (itinéraire du SRGS possible, avec argumentaire)", 4)
        elif p.get("stand_type") in stypes and f not in stypes[p["stand_type"]]["fiches"]:
            add("a_verifier", f"{r} : la fiche {f} n'est pas parmi celles du type « {stypes[p['stand_type']]['label']} » "
                f"({', '.join(stypes[p['stand_type']]['fiches'])})", 4)
        if not p.get("stand_type"):
            add("bloquant", f"{r} : type de peuplement à choisir")
        if p.get("natura2000"):
            add("a_verifier", f"{r} : site Natura 2000, signer aussi une charte Natura 2000 ou un contrat", 2)
    ctx["key"] = None
    small = [f"{p.get('section', '')} {p.get('numero', '')}".strip() for p in ps if 0 < (_num(p.get("surface_ha")) or 0) < 1]
    if small:
        add("info", "moins d'un hectare : " + ", ".join(small) + " ; isolée, une telle parcelle peut être exclue (note 2 du formulaire)")
    if total:
        add("info", f"{fr(total)} ha au total : vérifier que la propriété entière n'est pas soumise à un plan simple de gestion obligatoire")
    if rtg:
        ctx["step"] = "organisme"
        if not str(d.get("rtg_org", "")).strip():
            add("a_verifier", "organisme du RTG à choisir (en BFC : " + ", ".join(ref["rtg"]["coops"]) + ", ou un expert)")
        return out
    ctx["step"] = "objectifs"
    objs = d.get("objectives") or []
    if not objs:
        add("bloquant", "objectifs pour la forêt à cocher (4° du formulaire)")
    elif "Production de bois" not in objs:
        add("a_verifier", "« Production de bois » non cochée : le SRGS la veut toujours présente", 12)
    if "Autre" in objs and not str(d.get("objective_other", "")).strip():
        add("bloquant", "objectif « Autre » coché sans précision")
    ctx["step"] = "adhesion"
    y0 = int(_num(d.get("start_year")) or 0)
    if not 2000 <= y0 <= 2100:
        add("bloquant", "année de signature à remplir")
    ctx["step"] = "programme"
    prog = d.get("programme") or []
    if not prog:
        add("a_verifier", "programme de coupes et travaux vide (5° du formulaire)")
    cut_set, work_set = set(ref["cuts"]), set(all_works(ref))
    works = [(int(_num(w.get("year")) or 0), str(w.get("parcel", "")).strip(), w.get("nature")) for w in prog if w.get("kind") == "travaux"]
    pf = {f"{p.get('section', '')} {p.get('numero', '')}".strip(): p for p in ps}
    for i, r in enumerate(prog, 1):
        lab = f"programme, ligne {i}"
        ctx["key"] = i - 1
        y = _num(r.get("year"))
        par = str(r.get("parcel", "")).strip()
        nat = r.get("nature", "")
        a = _num(r.get("assiette_ha"))
        if y is None:
            add("bloquant", f"{lab} : année à remplir")
        elif y0 and not y0 <= y <= y0 + 9:
            add("bloquant", f"{lab} : {int(y)} hors des 10 ans de l'engagement ({y0} à {y0 + 9})")
        if par not in refs:
            add("bloquant", f"{lab} : parcelle « {par} » absente des parcelles")
        if not nat:
            add("bloquant", f"{lab} : nature de l'intervention à choisir")
        elif nat not in (cut_set if r["kind"] == "coupe" else work_set):
            add("a_verifier", f"{lab} : « {nat} » hors de la liste des interventions, à décrire précisément")
        if a is None or a <= 0:
            add("bloquant", f"{lab} : assiette (ha) à remplir")
        elif par in pf and (_num(pf[par].get("surface_ha")) or 0) and a > (_num(pf[par].get("surface_ha")) or 0) + 1e-6:
            add("bloquant", f"{lab} : assiette de {fr(a)} ha, plus que la parcelle ({fr(_num(pf[par]['surface_ha']))} ha)")
        if r["kind"] != "coupe":
            continue
        if nat == CLEAR and a:
            cc = ref["clear_cut"]
            if a > cc["max_ha_any"]:
                add("bloquant", f"{lab} : coupe rase de {fr(a)} ha, au-delà du plafond de {cc['max_ha_any']} ha d'un seul tenant", cc["page"])
            elif a > cc["max_ha_slope_over_30"]:
                add("a_verifier", f"{lab} : coupe rase de {fr(a)} ha, pente à vérifier ({cc['max_ha_slope_over_30']} ha au plus au-delà de "
                    f"30 %, {cc['max_ha_slope_10_30']} ha de 10 à 30 %)", cc["page"])
        if nat in (CLEAR, "Coupe définitive") and y is not None:
            ok = [w for w in works if w[1] == par and w[2] in RECONST and y <= w[0] <= y + 5]
            if not ok:
                add("a_verifier", f"{lab} : {nat.lower()} sans travaux de reconstitution dans les 5 ans sur {par}", 6)
        t = _num(r.get("rate"))
        f = fiches.get(str(pf.get(par, {}).get("fiche", "")))
        if t is not None and nat != CLEAR and f and f.get("max_rate"):
            caps = f["max_rate"]
            hi = max(caps.values())
            if t > hi:
                add("a_verifier", f"{lab} : {fr(t, 0)} %, au-delà du plus haut plafond de la fiche {f['code']} ({hi} %)", f["page"])
            elif t > min(caps.values()):
                add("a_verifier", f"{lab} : {fr(t, 0)} %, permis par la fiche {f['code']} dans certains cas seulement "
                    f"(plafonds {', '.join(str(v) + ' %' for v in sorted(set(caps.values())))})", f["page"])
    ctx["key"] = None
    if total > ref["diversification"]["from_ha"] and any(w[2] in ("Reboisement = plantation", "Boisement de terres") for w in works):
        add("a_verifier", f"plantation sur plus de {ref['diversification']['from_ha']} ha : diversification d'au moins "
            f"{int(ref['diversification']['min_share'] * 100)} % de la surface", ref["diversification"]["page"])
    return out


def counts(items: list[dict]) -> dict:
    return {lv: sum(1 for x in items if x["level"] == lv) for lv in LEVELS}


# ---------- Word ----------
def _line(v: str, n: int = 30) -> str:
    return v.strip() if v and str(v).strip() else "…" * n


def map_png(d: dict, ref: dict, width: int = 1800) -> bytes | None:
    """Carte des parcelles qui ont un contour (repris du PSG), colorées par type de peuplement, avec échelle et nord ; None sinon."""
    ps = [p for p in d.get("parcels") or [] if p.get("geom")]
    if not ps:
        return None
    try:
        from PIL import Image, ImageDraw, ImageFont
    except ImportError:                            # Pillow absent (conteneur Docker) : pas de carte, le Word le dit
        return None
    xs = [pt[0] for p in ps for poly in p["geom"] for ring in poly for pt in ring]
    ys = [pt[1] for p in ps for poly in p["geom"] for ring in poly for pt in ring]
    x0, x1, y0, y1 = min(xs), max(xs), min(ys), max(ys)
    span = max(x1 - x0, y1 - y0, 1.0)
    m, legend_w = 70, 560
    k = (width - legend_w - 2 * m) / span
    w_map, h_map = (x1 - x0) * k, (y1 - y0) * k
    height = int(max(h_map + 2 * m + 60, 520))
    img = Image.new("RGB", (width, height), "white")
    dr = ImageDraw.Draw(img)
    def ttf(size):                                # police avec accents (Windows, puis Linux du conteneur), sinon celle de Pillow
        for f in ("C:/Windows/Fonts/segoeui.ttf", "C:/Windows/Fonts/arial.ttf", "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"):
            if os.path.isfile(f):
                return ImageFont.truetype(f, size)
        return ImageFont.load_default(size=size)
    font, small = ttf(30), ttf(26)
    ox, oy = m + (width - legend_w - 2 * m - w_map) / 2, m + (height - 2 * m - 60 - h_map) / 2
    tr = lambda pt: (ox + (pt[0] - x0) * k, oy + (y1 - pt[1]) * k)   # noqa: E731
    labels = {"FR": "Futaie régulière", "PEU": "Peupleraie", "FI": "Futaie irrégulière", "MFT": "Mélange futaie-taillis", "T": "Taillis"}
    for p in ps:
        col = STAND_COLORS.get(p.get("stand_type"), "#cfd4cc")
        for poly in p["geom"]:
            dr.polygon([tr(pt) for pt in poly[0]], fill=col, outline="white")
            for hole in poly[1:]:
                dr.polygon([tr(pt) for pt in hole], fill="white")
            dr.line([tr(pt) for pt in poly[0]], fill="white", width=4)
    for p in ps:
        ring = max((poly[0] for poly in p["geom"]), key=len)
        cx = sum(tr(pt)[0] for pt in ring) / len(ring)
        cy = sum(tr(pt)[1] for pt in ring) / len(ring)
        t = f"{p.get('section', '')} {p.get('numero', '')}".strip() + (f"\nfiche {p['fiche']}" if p.get("fiche") else "")
        dr.multiline_text((cx, cy), t, fill="#0f1f17", font=font, anchor="mm", align="center", stroke_width=4, stroke_fill="white")
    lx = width - legend_w + 20                    # légende
    dr.text((lx, m), "Type de peuplement", fill="#0f1f17", font=font)
    used = [t for t in STAND_COLORS if any(p.get("stand_type") == t for p in ps)] + (["?"] if any(not p.get("stand_type") for p in ps) else [])
    for i, t in enumerate(used):
        yy = m + 60 + i * 50
        dr.rectangle([lx, yy, lx + 36, yy + 36], fill=STAND_COLORS.get(t, "#cfd4cc"))
        dr.text((lx + 52, yy + 4), labels.get(t, "type à choisir"), fill="#0f1f17", font=small)
    nice = [10, 20, 25, 50, 100, 200, 250, 500, 1000, 2000]   # barre d'échelle : environ un quart de la largeur de la carte
    L = min(nice, key=lambda v: abs(v * k - w_map / 4)) if w_map else 100
    bx, by = ox, height - 50
    dr.rectangle([bx, by, bx + L * k, by + 12], fill="#0f1f17")
    dr.text((bx + L * k + 14, by - 10), f"{L} m", fill="#0f1f17", font=small)
    nx, ny = width - legend_w - 40, m                   # nord (Lambert-93, nord en haut)
    dr.polygon([(nx, ny), (nx - 16, ny + 46), (nx + 16, ny + 46)], fill="#0f1f17")
    dr.text((nx, ny + 70), "N", fill="#0f1f17", font=font, anchor="mm")
    import io
    buf = io.BytesIO()
    img.save(buf, "PNG", optimize=True)
    return buf.getvalue()


def attach_geom(parcels: list[dict], polys: list[dict]) -> int:
    """Ajoute aux parcelles le contour Lambert-93 du PSG (nouveau.parcel_polys : « A 677 ») ; renvoie le nombre de parcelles placées."""
    by = {x["label"].strip(): x["polys"] for x in polys}
    n = 0
    for p in parcels:
        key = f"{str(p.get('section', '')).lstrip('0')} {str(p.get('numero', '')).lstrip('0')}".strip()
        if key in by:
            p["geom"] = [[[[round(v, 1) for v in pt] for pt in ring] for ring in poly] for poly in by[key]]
            n += 1
    return n


def build_docx(d: dict, ref: dict, out: str) -> dict:
    """Word de la demande d'adhésion au CBPS (ordre du formulaire) ou tableau des parcelles pour un RTG."""
    doc = bd.Doc()
    items = check(d, ref)
    ps = d.get("parcels") or []
    total = sum(_num(p.get("surface_ha")) or 0 for p in ps)
    rows = [[p.get("commune", "") + (f" ({p['dept']})" if p.get("dept") else ""), p.get("section", ""), str(p.get("numero", "")),
             fr(_num(p.get("surface_ha")) or 0, 4)] for p in ps]
    labels = {x["id"]: x["label"] for x in ref["stand_types"]}
    if d.get("kind") == "rtg":
        doc.p("Adhésion à un règlement type de gestion (RTG)", style="Title")
        doc.p(f"Tableau des parcelles cadastrales de « {d['name']} » à remettre à la coopérative ou à l'expert"
              + (f" ({d['rtg_org']})" if d.get("rtg_org") else ""), italic=True)
        for t in ref["rtg"]["text"]:
            doc.p(t)
        doc.source(ref["rtg"]["citation"])
        doc.heading(2, "Tableau des parcelles")
        doc.table(["Commune (dép.)", "Section", "N°", "Surface (ha)", "Type de peuplement", "Essence dominante", "Option sylvicole du RTG",
                   "Milieux remarquables"],
                  [r + [labels.get(p.get("stand_type")) or p.get("commentaire", ""), p.get("essence", ""), p.get("option_rtg", ""), p.get("milieux", "")]
                   for r, p in zip(rows, ps)], [1500, 700, 600, 900, 1700, 1300, 1700, 1300],
                  total=["Total", "", "", fr(total, 4), "", "", "", ""], num_cols={3})
        doc.p(ref["rtg"]["annex_example"], italic=True, size=18)
        doc.p("Joindre un extrait de matrice cadastrale récent ou un justificatif de propriété. Signature de tous les ayants droit "
              "le cas échéant.", italic=True)
    else:
        a = d.get("adherent") or {}
        doc.p("Demande d'adhésion au Code des bonnes pratiques sylvicoles", style="Title")
        doc.p(f"Bourgogne-Franche-Comté · {d['name']} · pièce jointe au formulaire du CNPF (listes complètes sur papier libre)",
              italic=True)
        doc.source(ref["citation"])
        doc.source(ref["form_citation"])
        doc.heading(2, "1° Adhésion au Code de bonnes pratiques sylvicoles")
        if d.get("already"):
            doc.p(f"Déjà adhérent au CBPS, enregistré au CNPF sous le n° {d['already']}.")
        else:
            doc.p(f"J'adhère, pour une période de 10 ans à partir de la date de signature ({d.get('start_year', '')}), aux principes du "
                  "CBPS de Bourgogne-Franche-Comté. Je respecterai les principes généraux de gestion durable et appliquerai à mes "
                  "parcelles boisées les recommandations des fiches les mieux adaptées à mes peuplements.")
        doc.heading(2, "2° Identification de l'adhérent")
        for lab, k in (("Nom (ou raison sociale)", "nom"), ("Prénoms", "prenoms"), ("Adresse", "adresse"), ("Compléments", "complement"),
                       ("Code postal", "cp"), ("Commune", "commune"), ("Téléphone fixe", "tel_fixe"), ("Téléphone mobile", "tel_mobile"),
                       ("Mél", "mel")):
            doc.p(f"{lab} : {_line(a.get(k, ''))}")
        doc.heading(2, "3° Parcelles cadastrales concernées")
        st = {s["id"]: s["label"] for s in ref["stand_types"]}
        fi = {f["code"]: f["title"] for f in ref["fiches"]}
        doc.table(["Commune (dép.)", "Section", "N°", "Surface (ha)", "Type de peuplement, fiche du CBPS", "Essence principale ou objectif",
                   "Stade de développement", "Commentaires"],
                  [r + [(st.get(p.get("stand_type"), "") + (f" ; fiche {p['fiche']}" + (f" ({fi[p['fiche']]})" if p.get("fiche") in fi else "")
                                                             if p.get("fiche") else "")).strip(" ;"),
                        p.get("essence", ""), p.get("stade", ""), p.get("commentaire", "") + (" ; Natura 2000" if p.get("natura2000") else "")]
                   for r, p in zip(rows, ps)], [1400, 650, 550, 850, 2300, 1300, 1200, 1400],
                  total=["Total", "", "", fr(total, 4), "", "", "", ""], num_cols={3})
        doc.heading(2, "4° Choix des objectifs pour la forêt")
        for o in ref["objectives"]:
            on = o in (d.get("objectives") or [])
            doc.p(("☒ " if on else "☐ ") + o + (f" : {d.get('objective_other', '')}" if o == "Autre" and on else ""))
        doc.heading(2, "5° Programme des coupes et travaux sylvicoles")
        prog = sorted(d.get("programme") or [], key=lambda r: (_num(r.get("year")) or 0, r.get("parcel", "")))
        n2k = {f"{p.get('section', '')} {p.get('numero', '')}".strip(): p.get("natura2000") for p in ps}
        com = {f"{p.get('section', '')} {p.get('numero', '')}".strip(): p.get("commune", "") + (f" ({p['dept']})" if p.get("dept") else "") for p in ps}
        cuts = [r for r in prog if r["kind"] == "coupe"]
        works = [r for r in prog if r["kind"] == "travaux"]
        doc.p("Programme des coupes", bold=True)
        if cuts:
            doc.table(["Année", "Commune (dép.)", "Parcelle", "Natura 2000", "Nature de la coupe", "Assiette (ha)", "Taux de prélèvement"],
                      [[str(r.get("year", "")), com.get(r.get("parcel", ""), ""), r.get("parcel", ""), "oui" if n2k.get(r.get("parcel")) else "",
                        r.get("nature", ""), fr(_num(r.get("assiette_ha")) or 0), (fr(_num(r.get("rate")), 0) + " % " + (r.get("rate_base") or "du volume"))
                        if _num(r.get("rate")) is not None else ""] for r in cuts],
                      [700, 1500, 900, 800, 2600, 1000, 1700], num_cols={5})
        else:
            doc.p("Aucune coupe prévue.")
        doc.p("Programme des travaux", bold=True)
        if works:
            doc.table(["Année", "Commune (dép.)", "Parcelle", "Nature de l'intervention", "Assiette (ha)"],
                      [[str(r.get("year", "")), com.get(r.get("parcel", ""), ""), r.get("parcel", ""), r.get("nature", ""),
                        fr(_num(r.get("assiette_ha")) or 0)] for r in works], [700, 1800, 1000, 3800, 1200], num_cols={4})
        else:
            doc.p("Aucun travail prévu.")
        for n in ref["form_notes"][2:4]:
            doc.p(n, italic=True, size=18)
        png = map_png(d, ref)
        if not png and any(p.get("geom") for p in ps):
            doc.p("Carte des parcelles non produite sur ce poste (module Pillow absent).", italic=True, size=18)
        if png:
            doc.heading(2, "Carte des parcelles et des fiches du CBPS")
            doc.image(png, 16, "Parcelles cadastrales colorées par type de peuplement, avec la fiche du CBPS choisie")
            doc.p("Aide au plan particulier demandé en pièce jointe : chemins, cours d'eau, places de dépôt et limites d'assiette des "
                  "coupes restent à ajouter. Contours : cadastre de l'IGN repris du PSG.", italic=True, size=18)
        doc.heading(2, "6° Pièces justificatives à joindre")
        for x in ref["pieces"]:
            doc.bullet(x)
        doc.heading(2, "7° Engagements et signature")
        who = {"propre": "agissant pour mon compte personnel, pour les parcelles m'appartenant",
               "mandataire": "agissant en qualité de mandataire pour le compte de : " + _line(d.get("mandant", ""))}
        doc.p("Je soussigné(e) " + _line(a.get("nom", "") + " " + a.get("prenoms", ""), 20) + ", " + who.get(d.get("acting"), who["propre"])
              + ", déclare avoir l'intention de réaliser le programme de coupes et travaux du CBPS répondant aux caractéristiques "
              "ci-dessus, et certifie l'exactitude de l'ensemble des informations fournies dans cette demande et ses pièces jointes.")
        if d.get("real_right"):
            doc.p("Titulaire d'un droit réel de jouissance (signature conjointe) : " + d["real_right"])
        if d.get("co_owners"):
            doc.p("Co-indivisaires (noms et signatures) : " + d["co_owners"])
        doc.p("Fait le " + "…" * 12 + "        Signature :")
    if True:                                       # notes en fin de document, hors de la demande
        doc.p("NOTES POUR LE RÉDACTEUR (ne font pas partie de la demande ; à retirer avant le dépôt)", style="Heading1", page_break=True)
        doc.p("Contrôles de l'application d'après les règles écrites du CBPS (relevé : lecture IA, non vérifiée). "
              "Ils ne remplacent pas l'instruction du CNPF, qui peut émettre un avis défavorable argumenté même si les limites ne "
              "sont pas franchies.", italic=True)
        lab = {"bloquant": "À corriger", "a_verifier": "À vérifier", "info": "Pour information"}
        for lv in LEVELS:
            xs = [x["text"] for x in items if x["level"] == lv]
            if xs:
                doc.p(lab[lv], bold=True)
                for x in xs:
                    doc.bullet(x)
        if d.get("kind") != "rtg":
            used = sorted({p.get("fiche") for p in ps if p.get("fiche")} & {f["code"] for f in ref["fiches"]})
            for f in ref["fiches"]:
                if f["code"] in used:
                    doc.p(f"Fiche {f['code']} : {f['title']} (page {f['page']})", bold=True)
                    for r in f["rules"]:
                        doc.bullet(r)
            doc.p("Limites du SRGS rappelées par le CBPS", bold=True)
            for t, pg in ref["limits"]:
                doc.bullet(f"{t} (page {pg})")
    bd.write_docx(doc, out)
    return {"out": out, "counts": counts(items)}


# ---------- dossiers sur le PC ----------
def _slug(name: str) -> str:
    s = unicodedata.normalize("NFKD", name).encode("ascii", "ignore").decode("ascii").lower()
    return (re.sub(r"[^a-z0-9]+", "-", s).strip("-") or "dossier")[:50]


def root(data_root: str) -> str:
    return os.path.join(data_root, "cbps")


def _dir(data_root: str, ident: str) -> str:
    if not re.fullmatch(r"[a-z0-9-]{1,60}", ident or ""):
        raise DossierError("dossier inconnu")
    p = os.path.join(root(data_root), ident)
    if not os.path.isdir(p):
        raise DossierError("dossier inconnu : rechargez la page")
    return p


def _versions(folder: str) -> list[tuple[int, str]]:
    vs = []
    for f in os.listdir(folder):
        m = re.fullmatch(r"dossier_v(\d+)\.json", f)
        if m:
            vs.append((int(m.group(1)), os.path.join(folder, f)))
    return sorted(vs)


def listing(data_root: str, ref: dict | None = None) -> list[dict]:
    """Dossiers du PC, avec le décompte des contrôles quand le relevé des règles est là (pour les cartes de l'écran)."""
    out = []
    r = root(data_root)
    for ident in sorted(os.listdir(r)) if os.path.isdir(r) else []:
        vs = _versions(os.path.join(r, ident))
        if not vs:
            continue
        try:
            d = _read(vs[-1][1])
        except (OSError, ValueError):
            continue
        out.append({"id": ident, "name": d.get("name", ident), "kind": d.get("kind", "cbps"), "version": vs[-1][0],
                    "parcels": len(d.get("parcels") or []), "area": round(sum(_num(p.get("surface_ha")) or 0 for p in d.get("parcels") or []), 4),
                    "counts": counts(check(d, ref)) if ref else None, "start_year": d.get("start_year", ""),
                    "rtg_org": d.get("rtg_org", ""), "programme": len(d.get("programme") or [])})
    return out


def create(data_root: str, d: dict) -> str:
    validate(d)
    base = _slug(d["name"])
    if d["kind"] == "rtg" and not base.endswith("rtg"):
        base += "-rtg"
    ident, k = base, 1
    while os.path.exists(os.path.join(root(data_root), ident)):
        k += 1
        ident = f"{base}-{k}"
    os.makedirs(os.path.join(root(data_root), ident))
    save(data_root, ident, d)
    return ident


def load(data_root: str, ident: str) -> tuple[dict, int]:
    vs = _versions(_dir(data_root, ident))
    if not vs:
        raise DossierError("dossier vide")
    return _read(vs[-1][1]), vs[-1][0]


def save(data_root: str, ident: str, d: dict) -> int:
    """Nouvelle version (dossier_vN.json) ; les précédentes restent intactes."""
    validate(d)
    folder = _dir(data_root, ident)
    n = (_versions(folder)[-1][0] if _versions(folder) else 0) + 1
    p = os.path.join(folder, f"dossier_v{n}.json")
    with open(p + ".partiel", "w", encoding="utf-8", newline="\n") as fh:
        json.dump(d, fh, ensure_ascii=False, indent=1)
    os.replace(p + ".partiel", p)
    return n


def word(data_root: str, ident: str, ref: dict) -> dict:
    d, n = load(data_root, ident)
    name = ("Tableau_parcelles_RTG_" if d.get("kind") == "rtg" else "Demande_adhesion_CBPS_") + ident + f"_v{n}.docx"
    out = os.path.join(_dir(data_root, ident), name)
    res = build_docx(d, ref, out)
    return dict(res, name=name)


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--reference", required=True)
    ap.add_argument("--dossier", required=True)
    ap.add_argument("--out", required=True)
    a = ap.parse_args(argv)
    ref = _read(a.reference)
    d = validate(_read(a.dossier))
    r = build_docx(d, ref, a.out)
    print(f"{a.out} : {r['counts']['bloquant']} à corriger, {r['counts']['a_verifier']} à vérifier, {r['counts']['info']} pour information")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
