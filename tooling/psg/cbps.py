#!/usr/bin/env python3
"""RTG / CBPS (lot G78, demande de Loumaye du 13/12/2026) : dossier d'adhésion au Code des bonnes pratiques sylvicoles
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
import regions as rg  # noqa: E402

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
                    # lot G118 : contour dessiné dont l'utilisateur a donné la référence cadastrale
                    "section": c.get("section") or c.get("declared_section") or "",
                    "numero": str(c.get("declared_number") or c.get("number", "")) if not c.get("section") else str(c.get("number", "")),
                    "surface_ha": f"{round(wooded if wooded is not None else (c.get('area_cadastral_m2') or 0) / 10000, 4):g}".replace(".", ","),
                    "stand_type": "", "fiche": "", "essence": "", "stade": "", "commentaire": "; ".join(types),
                    "natura2000": False, "option_rtg": "", "milieux": "", "region_forestiere": ""}
                   | ({"trace": str(c.get("number", ""))} if not c.get("section") else {}))
    return out


# lot G118 (demande de Loumaye, 15/12) : passer d'un PSG à un CBPS en un clic. Rien n'est déduit : les types de peuplement
# sont rapprochés par les mots du libellé saisi dans le PSG, les objectifs par les mots des souhaits du propriétaire, et les
# coupes et travaux sont recopiés tels quels ; tout est marqué « repris du PSG, à relire ».
TYPE_WORDS = (("peupl", "PEU"), ("futaie irr", "FI"), ("jardin", "FI"), ("futaie r", "FR"), ("sous futaie", "MFT"),
              ("avec r", "MFT"), ("mélange", "MFT"), ("taillis", "T"))
OBJ_WORDS = (("production", "Production de bois"), ("bois d", "Production de bois"), ("chass", "Chasse"),
             ("biodiv", "Protection - Biodiversité"), ("protection", "Protection - Biodiversité"),
             ("libre évolution", "Protection - Biodiversité"), ("agrément", "Agrément - Accueil du public"),
             ("accueil", "Agrément - Accueil du public"), ("paysage", "Agrément - Accueil du public"))


# Lot G182 : classes du peuplement actuel du SRGS (matrice p. 72-73) → types du CBPS de même nom ; ACC et TNU n'ont pas de
# type au CBPS.
CLASS_TYPES = {"FRE": "FR", "FIR": "FI", "PEU": "PEU", "MFT": "MFT", "TAS/TAF": "T", "TAS": "T", "TAF": "T"}


def _type_of(label: str) -> str:
    low = (label or "").lower()
    return next((t for w, t in TYPE_WORDS if w in low), "")


def _units_by_parcel(recon: dict) -> dict[str, list[dict]]:
    """Unités de gestion de chaque parcelle cadastrale, par le numéro de parcelle forestière (« fp »)."""
    out: dict[str, list[dict]] = {}
    units = recon.get("units") or []
    for c in recon.get("cadastral") or []:
        fps = {x.strip() for x in str(c.get("forest_parcels") or "").replace(";", ",").split(",") if x.strip()}
        ref = (f"{c.get('section', '')} {c.get('number', '')}" if c.get("section")
               else f"{c.get('declared_section') or ''} {c.get('declared_number') or c.get('number', '')}").strip()
        out[ref] = [u for u in units if str(u.get("fp", "")).strip() in fps
                    or ref in [x.strip() for x in str(u.get("cadastral") or "").split(",")]]
    return out


def natura_codes(enjeux: dict | None) -> set[str]:
    """Lot G180 : parcelles (« 71225-0A-0682 ») qu'un site Natura 2000 touche d'après les enjeux du PSG (IGN API Carto)."""
    return {c for z in (enjeux or {}).get("zones") or [] if str(z.get("kind", "")).startswith("natura")
            for c in z.get("parcels") or []}


def parcel_code(p: dict) -> str:
    """Code des enjeux du PSG : INSEE, section sur 2 caractères, numéro sur 4 chiffres."""
    sec, num = str(p.get("section", "")).strip().upper(), str(p.get("numero", "")).strip()
    return f"{p.get('insee', '')}-{sec.rjust(2, '0')}-{num.rjust(4, '0')}" if p.get("insee") and sec and num else ""


def from_psg(d: dict, recon: dict, programme: list[dict] | None, wishes: dict | None, ref: dict | None,
             enjeux: dict | None = None, itins: dict | None = None) -> dict:
    """Complète un dossier avec ce que le PSG contient déjà ; renvoie un résumé de ce qui a été repris.
    Lot G182 : `itins` = feuille « Itinéraires » du PSG ({unité: {itineraire, …}}) ; quand toutes les unités d'une parcelle
    suivent la même fiche du SRGS et que cette fiche est une fiche du CBPS pour le type de la parcelle, elle est reprise."""
    codes = (recon.get("property") or {}).get("department_code", "")
    if d.get("kind", "cbps") == "cbps" and not rg.covered(codes):        # lot G185 : le formulaire est celui de la région
        raise DossierError("le formulaire et les fiches CBPS de l'application sont ceux de Bourgogne-Franche-Comté : ils ne "
                        f"valent pas pour une forêt de {' et '.join(rg.names(codes))}")
    by_parcel = _units_by_parcel(recon)
    n2k, natura = natura_codes(enjeux), 0
    for p in d.get("parcels") or []:             # lot G180 : un site Natura 2000 trouvé par le PSG coche la case (jamais décochée)
        if parcel_code(p) in n2k and not p.get("natura2000"):
            p["natura2000"] = True
            natura += 1
    stypes = {s["id"]: s for s in (ref or {}).get("stand_types", [])}
    n_types = n_fiches = 0
    for p in d.get("parcels") or []:
        us = by_parcel.get(f"{p.get('section', '')} {p.get('numero', '')}".strip(), [])
        if not us:
            continue
        labels = sorted({u.get("stand_type_label") or "" for u in us} - {""})
        types = {_type_of(x) for x in labels}
        cls = {CLASS_TYPES.get(str(((itins or {}).get(u["code"]) or {}).get("classe") or "").strip().upper(), "") for u in us}
        if len(cls) == 1 and "" not in cls:        # lot G182 : classe SRGS du peuplement actuel, plus sûre que le nom du type
            types = cls
        p["unites_psg"] = ", ".join(u["code"] for u in us)
        p["commentaire"] = "; ".join(labels)
        if len(types) == 1 and "" not in types and not p.get("stand_type"):
            t = types.pop()
            p["stand_type"] = t
            fs = (stypes.get(t) or {}).get("fiches") or []
            if len(fs) == 1 and not p.get("fiche"):
                p["fiche"] = fs[0]
            n_types += 1
        its = {str(((itins or {}).get(u["code"]) or {}).get("itineraire") or "").strip() for u in us}
        if len(its) == 1 and "" not in its and not p.get("fiche"):       # lot G182 : fiche reprise de l'itinéraire du PSG
            it = next(iter(its))
            if it in ((stypes.get(p.get("stand_type")) or {}).get("fiches") or []):
                p["fiche"] = it
                n_fiches += 1
            elif it == "7.0" and "7.0" not in (p.get("commentaire") or ""):
                p["commentaire"] = ((p.get("commentaire") or "") + " ; moindre intervention au PSG (fiche 7.0 du SRGS), "
                                    "sans fiche équivalente au CBPS").strip(" ;")
    objs, said = [], []
    for w in (wishes or {}).values():
        txt = str(w.get("objective", "")).strip()
        if txt:
            said.append(f"{w.get('unit', '')} : {txt}")
        for word, o in OBJ_WORDS:
            if word in txt.lower() and o not in objs:
                objs.append(o)
    if objs and d.get("kind") != "rtg":
        d["objectives"] = [o for o in ((ref or {}).get("objectives") or [o for _, o in OBJ_WORDS]) if o in objs]
    unit_parcels: dict[str, list[str]] = {}
    for pr, us in by_parcel.items():
        for u in us:
            unit_parcels.setdefault(u["code"], []).append(pr)
    y0 = int(_num(d.get("start_year")) or datetime.date.today().year)
    rows, outside = [], 0
    if d.get("kind") == "rtg":                  # lot G119 : le tableau d'un RTG n'a ni objectifs ni programme
        programme, objs = [], []
    for r in programme or []:
        y = _num(r.get("year"))
        if y is None or not y0 <= y <= y0 + 9:
            outside += 1
            continue
        unit = str(r.get("unit", "")).strip()
        prs = unit_parcels.get(unit) or [x for x in by_parcel if x == unit]
        cut = "cut" in r and r.get("cut")
        row = {"kind": "coupe" if cut else "travaux", "year": str(int(y)), "parcel": " ou ".join(prs) or unit,
               "nature": (r.get("cut") if cut else r.get("work")) or "",
               "assiette_ha": str(r.get("cut_ha" if cut else "work_ha") or "").replace(".", ","), "unite_psg": unit,
               "obs": str(r.get("obs") or "")[:300]}
        if cut:
            rate = re.sub(r"[^0-9,.]", "", str(r.get("rate") or ""))
            row["rate"], row["rate_base"] = rate, ""
        rows.append(row)
    if rows:
        d["programme"] = rows
    if said:
        note = "Objectifs écrits dans le PSG (repris du PSG, à relire) : " + " ; ".join(said)
        d["notes"] = (note + ("\n" + d["notes"] if d.get("notes") else ""))[:2000]
    d["from_psg"] = datetime.date.today().isoformat()
    return {"types": n_types, "fiches": n_fiches, "objectives": objs, "rows": len(rows), "outside": outside, "natura": natura}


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


from seuils_psg import PSG_SEUIL  # noqa: E402  (lot G182)


def psg_seuil_note(total: float) -> tuple[str, str]:
    """(niveau, texte) : la surface du dossier face au seuil du PSG obligatoire (PSG_SEUIL). Jamais bloquant : la propriété
    entière et ses îlots ne sont pas connus de l'application."""
    s = PSG_SEUIL
    ilots = (f"seuls comptent les îlots boisés d'au moins {s['ilot_min_ha']} ha de la même commune ou des communes "
             "limitrophes")
    if total > s["ha"]:
        return ("a_verifier", f"{fr(total)} ha dans ce dossier, plus que le seuil de {s['ha']} ha du plan simple de gestion "
                f"obligatoire ({ilots}) : si la propriété y est soumise, un CBPS ou un RTG ne suffit pas ; source : {s['source']}")
    if total == s["ha"]:
        return ("a_verifier", f"{fr(total)} ha dans ce dossier, exactement le seuil de {s['ha']} ha du plan simple de gestion "
                f"obligatoire, que la source écrit tantôt « plus de », tantôt « ou plus » : à vérifier auprès du CNPF ; "
                f"source : {s['source']}")
    return ("info", f"{fr(total)} ha dans ce dossier, sous le seuil de {s['ha']} ha du plan simple de gestion obligatoire : "
            f"vérifier que la propriété entière reste sous ce seuil ({ilots}) ; source : {s['source']}")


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
    if small and not rtg:                        # lot G180 : note 2 du formulaire du CBPS, rien de tel n'est publié pour un RTG
        add("info", "moins d'un hectare : " + ", ".join(small) + " ; isolée, une telle parcelle peut être exclue (note 2 du formulaire)")
    if total:
        add(*psg_seuil_note(total))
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
    # lot G118 : écart entre deux coupes d'une parcelle comparé à la rotation ÉCRITE dans la fiche (aucune rotation supposée)
    for par, p in pf.items():
        f = fiches.get(str(p.get("fiche", "")))
        rot = rotation(f)
        if not rot:
            continue
        ys = sorted((int(_num(r.get("year")) or 0), i) for i, r in enumerate(prog) if r.get("kind") == "coupe"
                    and str(r.get("parcel", "")).strip() == par and _num(r.get("year")) and not NOT_ROTATION.search(str(r.get("nature", ""))))
        for (ya, _), (yb, ib) in zip(ys, ys[1:]):
            if yb - ya < rot[0]:
                ctx["key"] = ib
                add("a_verifier", f"programme, ligne {ib + 1} : coupe {yb - ya} an{'s' if yb - ya > 1 else ''} après la précédente sur {par}, "
                    f"la fiche {f['code']} écrit une rotation de {rot[0]} à {rot[1]} ans", f["page"])
    ctx["key"] = None
    if total > ref["diversification"]["from_ha"] and any(w[2] in ("Reboisement = plantation", "Boisement de terres") for w in works):
        add("a_verifier", f"plantation sur plus de {ref['diversification']['from_ha']} ha : diversification d'au moins "
            f"{int(ref['diversification']['min_share'] * 100)} % de la surface", ref["diversification"]["page"])
    return out


NOT_ROTATION = re.compile(r"sanitaire|cloisonnement", re.I)


def rotation(f: dict | None) -> tuple[int, int] | None:
    """Rotation écrite dans les règles de la fiche (« rotation de 6 à 15 ans ») ; None si la fiche n'en écrit pas."""
    for t in (f or {}).get("rules") or []:
        m = re.search(r"rotation de (\d+) à (\d+) ans", t, re.I)
        if m:
            return int(m.group(1)), int(m.group(2))
    return None


def calendar(d: dict) -> list[dict]:
    """Lot G118 : les 10 ans de l'engagement, année par année (interventions du programme, fin de l'engagement)."""
    y0 = int(_num(d.get("start_year")) or datetime.date.today().year)
    out = []
    for y in range(y0, y0 + 10):
        rows = [r for r in d.get("programme") or [] if int(_num(r.get("year")) or 0) == y]
        out.append({"year": y, "items": [{"kind": r.get("kind"), "parcel": r.get("parcel", ""), "nature": r.get("nature", ""),
                                          "assiette_ha": r.get("assiette_ha", ""), "rate": r.get("rate", "")} for r in rows],
                    "end": y == y0 + 9})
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
        key = key if key in by else str(p.get("trace", "")).strip()     # lot G118 : contour dessiné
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
        # lot G180 : la page du CNPF BFC ne donne pas les pièces d'une adhésion à un RTG ; l'application n'en invente pas
        doc.p("Pièces à joindre et signatures : celles que demande la coopérative ou l'expert. La page du CNPF BFC sur le RTG "
              "n'en donne pas la liste.", italic=True)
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
                        r.get("nature", ""), fr(_num(r.get("assiette_ha")) or 0, 4), (fr(_num(r.get("rate")), 0) + " % " + (r.get("rate_base") or "du volume"))
                        if _num(r.get("rate")) is not None else ""] for r in cuts],
                      [700, 1500, 900, 800, 2600, 1000, 1700], num_cols={5})
        else:
            doc.p("Aucune coupe prévue.")
        doc.p("Programme des travaux", bold=True)
        if works:
            doc.table(["Année", "Commune (dép.)", "Parcelle", "Nature de l'intervention", "Assiette (ha)"],
                      [[str(r.get("year", "")), com.get(r.get("parcel", ""), ""), r.get("parcel", ""), r.get("nature", ""),
                        fr(_num(r.get("assiette_ha")) or 0, 4)] for r in works], [700, 1800, 1000, 3800, 1200], num_cols={4})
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
        if d.get("kind") == "rtg":
            doc.p("Contrôles de forme de l'application. Les options sylvicoles et les règles du RTG sont celles de l'organisme qui "
                  "l'a rédigé (documents non publics) : l'application ne les connaît pas et ne contrôle pas le respect du RTG.",
                  italic=True)
        else:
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
# ----- lot G118 : formulaire officiel du CNPF rempli (PDF du corpus, non remplissable : texte posé sur les cases) -----
# Positions relevées sur le formulaire d'avril 2023 (4 pages) ; si le PDF n'a pas cette forme, rien n'est écrit.
F_PARCEL_COLS = (51, 119, 178, 237, 296, 355, 414, 472, 549)          # page 1 (3°), colonnes du tableau des parcelles
F_PARCEL_ROWS = (569, 580.6, 592.2, 603.8, 615.4, 627, 638.6, 650.2, 661.8, 673.4, 685, 696.6, 708.2)
F_PROG_ROWS = tuple(144 + 12 * i for i in range(25))                  # page 2 (5°), vue à plat : 24 lignes
F_PROG_COLS = {"year": (45, 92), "commune": (92, 205), "section": (205, 243), "numero": (243, 299), "n2000": (299, 354),
               "cut": (356, 469), "cut_ha": (469, 544), "rate": (544, 618), "work": (620, 695), "work_ha": (695, 771)}


def _put(page, rect, text: str, size: float = 7.0) -> None:
    """Texte dans une case donnée dans le sens de lecture de la page (pages tournées comprises), réduit s'il déborde."""
    import pymupdf
    r = pymupdf.Rect(rect) * page.derotation_matrix
    for sz in (size, size - 1, size - 2, size - 3):
        if page.insert_textbox(r, text, fontsize=sz, fontname="helv", rotate=page.rotation, color=(0, 0, 0.55)) >= 0:
            return
    page.insert_textbox(r, text[:40] + "…", fontsize=size - 3, fontname="helv", rotate=page.rotation, color=(0, 0, 0.55))


def _tick(page, label: str, nth: int = 0) -> bool:
    """Croix dans la case (glyphe Wingdings) la plus proche à gauche de l'étiquette, sur la même ligne."""
    hits = page.search_for(label)
    if len(hits) <= nth:
        return False
    h = hits[nth]
    boxes = [ch["bbox"] for b in page.get_text("rawdict")["blocks"] for ln in b.get("lines", []) for sp in ln["spans"]
             if "ingdings" in sp["font"] for ch in sp["chars"] if ch["c"] == "\uf0a8"]
    near = [bx for bx in boxes if abs(bx[1] - h.y0) < 5 and bx[2] <= h.x0 + 1]
    bx = max(near, key=lambda b: b[0]) if near else (h.x0 - 10, h.y0, h.x0 - 2, h.y1)
    w = bx[2] - bx[0]
    _put(page, (bx[0] + w * 0.12, bx[1] - 1.2, bx[2] + 3, bx[3] + 2), "X", 8)
    return True


def _after(page, label: str, text: str, width: float = 260, nth: int = 0) -> None:
    hits = page.search_for(label)
    if text and len(hits) > nth:
        h = hits[nth]
        _put(page, (h.x1 + 4, h.y0 - 1.5, min(h.x1 + 4 + width, page.rect.width - 45), h.y1 + 2), text, 8)


def _boxes(page, label: str, value: str) -> None:
    """Chiffres écrits un par case dans la suite de cases « l_l_l » qui suit l'étiquette (code postal, téléphone)."""
    hits = page.search_for(label)
    digits = re.sub(r"\D", "", value or "")
    if not hits or not digits:
        return
    h = hits[0]
    runs = [w for w in page.get_text("words") if "_" in w[4] and w[0] >= h.x1 - 1 and abs(w[1] - h.y0) < 4]
    if not runs:
        return _after(page, label, value, 100)
    x0, y0, x1, y1 = min(runs, key=lambda w: w[0])[:4]
    n = min(runs, key=lambda w: w[0])[4].count("_")
    step = (x1 - x0) / n
    for i, c in enumerate(digits[:n]):
        _put(page, (x0 + i * step + step * 0.32, y0 - 0.8, x0 + (i + 1) * step + 3, y1 + 1), c, 8)


def prog_lines(d: dict) -> list[dict]:
    """Lignes du 5° : une coupe et des travaux de la même parcelle la même année partagent une ligne."""
    groups: dict[tuple, dict] = {}
    for r in d.get("programme") or []:
        k = (int(_num(r.get("year")) or 0), str(r.get("parcel", "")).strip())
        groups.setdefault(k, {"coupe": [], "travaux": []})[r.get("kind", "travaux")].append(r)
    out = []
    for (y, par), g in sorted(groups.items()):
        for i in range(max(len(g["coupe"]), len(g["travaux"]))):
            c = g["coupe"][i] if i < len(g["coupe"]) else None
            w = g["travaux"][i] if i < len(g["travaux"]) else None
            out.append({"year": y, "parcel": par, "cut": c, "work": w})
    return out


STAND_SHORT = {"FR": "Futaie régulière", "PEU": "Peupleraie", "FI": "Futaie irrégulière", "MFT": "Futaie-taillis", "T": "Taillis"}


def fill_form(d: dict, form_pdf: str, out: str) -> dict:
    """Écrit le dossier sur le formulaire officiel ; renvoie ce qui n'a pas tenu (lignes en trop) pour le dire à l'écran.
    La date et la signature restent à la main ; rien n'est coché que le dossier ne dise."""
    import pymupdf
    doc = pymupdf.open(form_pdf)
    if doc.page_count != 4 or doc[1].rotation != 90 or not doc[0].search_for("PARCELLES CADASTRALES"):
        raise DossierError("formulaire du CNPF d'une autre forme que celle d'avril 2023 : utilisez le Word")
    a = d.get("adherent") or {}
    p0, p1, p3 = doc[0], doc[1], doc[3]
    if d.get("already"):
        _tick(p0, "J'ai déjà adhéré")
        _after(p0, "sous le", str(d["already"]), 120)
    else:
        _tick(p0, "J'adhère")
    _after(p0, "NOM (ou raison sociale) :", a.get("nom", ""))
    _after(p0, "Prénoms (le cas échéant) :", a.get("prenoms", ""))
    _after(p0, "Adresse :", a.get("adresse", ""), 380)
    _after(p0, "Compléments :", a.get("complement", ""), 380)
    _boxes(p0, "Code postal :", a.get("cp", ""))
    _after(p0, "Commune :", a.get("commune", ""), 240)
    _boxes(p0, "fixe :", a.get("tel_fixe", ""))
    _boxes(p0, "mobile :", a.get("tel_mobile", ""))
    _after(p0, "Mél :", a.get("mel", ""), 300)
    ps = [p for p in d.get("parcels") or [] if p.get("section") or p.get("numero")]
    for i, p in enumerate(ps[:12]):
        y0, y1 = F_PARCEL_ROWS[i], F_PARCEL_ROWS[i + 1]
        st = p.get("stand_type", "")
        cells = [f"{p.get('commune', '')} ({p.get('dept', '')})" if p.get("dept") else p.get("commune", ""), p.get("section", ""),
                 p.get("numero", ""), fr(_num(p.get("surface_ha")) or 0, 4).rstrip("0").rstrip(","),
                 ", ".join(x for x in (STAND_SHORT.get(st, st), ("fiche " + p["fiche"]) if p.get("fiche") else "") if x),  # lot G180
                 p.get("essence", ""),
                 p.get("stade", ""), p.get("commentaire", "")]
        for j, txt in enumerate(cells):
            _put(p0, (F_PARCEL_COLS[j] + 1.5, y0 + 1.2, F_PARCEL_COLS[j + 1] - 1, y1 + 1), str(txt or ""), 6.5)
    for o, lab in (("Production de bois", "Production de bois"), ("Chasse", "Chasse"), ("Protection - Biodiversité", "Protection"),
                   ("Agrément - Accueil du public", "Agrément"), ("Autre", "Autre")):
        if o in (d.get("objectives") or []):
            _tick(p0, lab)
    if "Autre" in (d.get("objectives") or []):
        _after(p0, "à préciser :", d.get("objective_other", ""), 120)
    pf = {f"{p.get('section', '')} {p.get('numero', '')}".strip(): p for p in d.get("parcels") or []}
    lines = prog_lines(d)
    for i, ln in enumerate(lines[:24]):
        Y0, Y1 = F_PROG_ROWS[i], F_PROG_ROWS[i + 1]
        par = pf.get(ln["parcel"], {})
        sec, num = (ln["parcel"].split(" ", 1) + [""])[:2] if ln["parcel"] else ("", "")
        cell = lambda k, t, sz=6.5: _put(p1, (F_PROG_COLS[k][0] + 1.5, Y0 + 1.6, F_PROG_COLS[k][1] - 1, Y1 + 1), t, sz)  # noqa: E731
        p1.draw_rect(pymupdf.Rect(F_PROG_COLS["year"][0] + 1, Y0 + 1, F_PROG_COLS["year"][1] - 1, Y1 - 0.3) * p1.derotation_matrix,
                     color=None, fill=(1, 1, 1))                 # « 20_ _ » imprimé : remplacé par l'année entière
        cell("year", str(ln["year"]), 7)
        cell("commune", f"{par.get('commune', '')} ({par.get('dept', '')})" if par.get("dept") else par.get("commune", ""))
        cell("section", sec)
        cell("numero", num)
        if par.get("natura2000"):
            _put(p1, (F_PROG_COLS["n2000"][0] + 20.2, Y0 + 0.5, F_PROG_COLS["n2000"][0] + 30, Y1 + 1), "X", 8)   # lot G180 : dans la case
        if ln["cut"]:
            c = ln["cut"]
            cell("cut", c.get("nature", ""))
            cell("cut_ha", str(c.get("assiette_ha", "")))
            if str(c.get("rate", "")).strip():
                cell("rate", f"{c['rate']} % {c.get('rate_base') or 'du volume'}")
        if ln["work"]:
            cell("work", ln["work"].get("nature", ""))
            cell("work_ha", str(ln["work"].get("assiette_ha", "")))
    acting = d.get("acting", "propre")
    if acting == "mandataire":
        _tick(p3, "agissant en qualité")
        _after(p3, "pour le compte de :", d.get("mandant", ""), 160)
        _tick(p3, "appartenant au mandant")
    else:
        _tick(p3, "agissant pour mon compte")
        _tick(p3, "m'appartenant")
    _after(p3, "NOM du titulaire des droits :", d.get("real_right", ""), 300)
    for i, nm in enumerate([x.strip() for x in re.split(r"[;,\n]", d.get("co_owners") or "") if x.strip()][:4]):
        _after(p3, "NOM :", nm, 190, i)
    doc.save(out, garbage=3, deflate=True)
    return {"parcels_over": max(0, len(ps) - 12), "lines_over": max(0, len(lines) - 24), "lines": len(lines)}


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
                    "rtg_org": d.get("rtg_org", ""), "programme": len(d.get("programme") or []),
                    "this_year": sum(1 for x in d.get("programme") or [] if int(_num(x.get("year")) or 0) == datetime.date.today().year)})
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


def save(data_root: str, ident: str, d: dict, auto: bool = False) -> int:
    """Nouvelle version (dossier_vN.json) ; les précédentes restent intactes. Lot G118 : un enregistrement automatique
    remplace la dernière version si elle était elle-même automatique (une version par séance, pas une par minute) ;
    un enregistrement demandé fige la version."""
    validate(d)
    folder = _dir(data_root, ident)
    vs = _versions(folder)
    n = (vs[-1][0] if vs else 0) + 1
    if auto and vs:
        try:
            if _read(vs[-1][1]).get("_auto"):
                n = vs[-1][0]
        except (OSError, ValueError):
            pass
    d = dict(d)
    d.pop("_auto", None)
    if auto:
        d["_auto"] = True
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


def form(data_root: str, ident: str, ref: dict) -> dict:
    """Lot G118 : formulaire officiel du CNPF rempli d'après le dernier enregistrement, écrit dans le dossier."""
    if (load(data_root, ident)[0]).get("kind") == "rtg":
        raise DossierError("le formulaire du CNPF est celui de l'adhésion au CBPS, pas d'un RTG")
    src = ref.get("form_file") or ""
    src = src if os.path.isabs(src) else os.path.join(os.path.dirname(os.path.abspath(data_root)), src)
    if not os.path.isfile(src):
        raise DossierError("formulaire du CNPF absent de ce PC (" + (ref.get("form_file") or "?") + ")")
    d, n = load(data_root, ident)
    name = "Formulaire_CNPF_CBPS_" + ident + f"_v{n}.pdf"
    out = os.path.join(_dir(data_root, ident), name)
    res = fill_form(d, src, out + ".partiel.pdf")
    os.replace(out + ".partiel.pdf", out)
    return dict(res, name=name, out=out)


# ----- lot G118 : relecture des règles relevées par l'utilisateur (l'application ne valide rien elle-même) -----
# ----- lot G181 (demande du 01/01/2027) : un CBPS ou un RTG dans « En transition » et « En application » -----
# Ce que le propriétaire note après la rédaction, dans suivi.json à côté des versions du dossier (jamais dans dossier_vN.json).
# Étapes et durées d'après les sources déjà relevées : formulaire du CNPF (1° : 10 ans à partir de la date de signature ;
# titre : demande d'approbation du programme de coupes et travaux), CBPS BFC 2026 page 2 (le conseil de centre accepte ou
# refuse le programme), page du CNPF BFC sur le RTG (adhésion à un OGEC ou contrat avec un expert, parcelles enregistrées
# au CNPF BFC ; aucune durée donnée : la fin du contrat est celle que le propriétaire note).
SUIVI_SCHEMA = "cbps-suivi@1"
SUIVI_STATES = ("fait", "reporte", "abandonne")
SUIVI_DECISIONS = ("", "approuve", "refuse")
SUIVI_MODES = ("", "en ligne", "courrier", "remis en main propre")
SUIVI_CONTRACTS = ("", "adhésion à un organisme de gestion en commun", "contrat avec un expert forestier")
SUIVI_DATES = ("signed", "sent", "receipt", "decision_date", "handed", "contract", "registered", "end")
SUIVI_TEXTS = (("to", 200), ("ref", 120), ("notes", 2000))


def suivi_path(data_root: str, ident: str) -> str:
    return os.path.join(_dir(data_root, ident), "suivi.json")


def load_suivi(data_root: str, ident: str) -> dict:
    p = suivi_path(data_root, ident)
    try:
        s = _read(p) if os.path.isfile(p) else {}
    except (OSError, ValueError):
        raise DossierError("suivi du dossier illisible (suivi.json)")
    return s if isinstance(s, dict) else {}


def _date(v, what: str) -> str:
    t = str(v or "").strip()
    if not t:
        return ""
    try:
        datetime.date.fromisoformat(t)
    except ValueError:
        raise DossierError(f"{what} : date illisible ({t[:20]})")
    return t


def save_suivi(data_root: str, ident: str, s: dict) -> dict:
    """Dates et décisions déclarées par le propriétaire ; l'application ne transmet rien et ne suppose aucun délai."""
    if not isinstance(s, dict):
        raise DossierError("suivi mal formé : rechargez la page")
    out = {"schema": SUIVI_SCHEMA}
    for k in SUIVI_DATES:
        out[k] = _date(s.get(k), "date")
    for k, n in SUIVI_TEXTS:
        t = str(s.get(k) or "")
        if len(t) > n:
            raise DossierError(f"texte trop long ({n} caractères au plus)")
        out[k] = t
    out["mode"], out["decision"], out["contract_kind"] = str(s.get("mode") or ""), str(s.get("decision") or ""), str(s.get("contract_kind") or "")
    if out["mode"] not in SUIVI_MODES or out["decision"] not in SUIVI_DECISIONS or out["contract_kind"] not in SUIVI_CONTRACTS:
        raise DossierError("mode d'envoi, décision ou type de contrat inconnus")
    items = {} if s.get("items") is None else s["items"]
    if not isinstance(items, dict) or len(items) > 600:
        raise DossierError("suivi des interventions mal formé")
    out["items"] = {}
    for k, v in items.items():
        if not isinstance(v, dict) or v.get("state") not in SUIVI_STATES or len(str(k)) > 400 or len(str(v.get("note") or "")) > 400:
            raise DossierError("suivi d'une intervention mal formé")
        out["items"][str(k)] = {"state": v["state"], "date": _date(v.get("date"), "date de l'intervention"), "note": str(v.get("note") or "")}
    p = suivi_path(data_root, ident)
    with open(p + ".partiel", "w", encoding="utf-8", newline="\n") as fh:
        json.dump(out, fh, ensure_ascii=False, indent=1)
    os.replace(p + ".partiel", p)
    return out


def suivi_lines(d: dict) -> list[dict]:
    """Lignes du programme avec une clé stable (type|parcelle|année|nature|rang), dans l'ordre des années."""
    out, seen = [], {}
    for r in d.get("programme") or []:
        y = int(_num(r.get("year")) or 0)
        base = "|".join([str(r.get("kind", "")), str(r.get("parcel", "")).strip(), str(y), str(r.get("nature", "")).strip().lower()])
        seen[base] = seen.get(base, 0) + 1
        out.append({"key": f"{base}|{seen[base]}", "kind": r.get("kind", ""), "year": y, "parcel": str(r.get("parcel", "")).strip(),
                    "nature": r.get("nature", ""), "ha": r.get("assiette_ha", ""), "rate": r.get("rate", "")})
    return sorted(out, key=lambda x: (x["year"], x["parcel"], x["kind"]))


def _plus_years(iso: str, n: int) -> str:
    d = datetime.date.fromisoformat(iso)
    try:
        return d.replace(year=d.year + n).isoformat()
    except ValueError:                           # 29 février
        return d.replace(year=d.year + n, day=28).isoformat()


def phase(d: dict, s: dict | None, today: datetime.date | None = None) -> dict:
    """Où en est un dossier après la rédaction : étapes (d'après ce que le propriétaire a noté), durée de l'engagement,
    suivi du programme. Rien n'est déduit : une étape sans date est « pas encore »."""
    s = s or {}
    today = today or datetime.date.today()
    rtg = d.get("kind") == "rtg"
    out = {"kind": "rtg" if rtg else "cbps", "name": d.get("name", ""), "rtg_org": d.get("rtg_org", ""),
           "parcels": len(d.get("parcels") or []), "area": round(sum(_num(p.get("surface_ha")) or 0 for p in d.get("parcels") or []), 4)}
    if rtg:
        out["steps"] = [{"id": "handed", "label": "Tableau remis", "date": s.get("handed", "")},
                        {"id": "contract", "label": "Contrat signé", "date": s.get("contract", "")},
                        {"id": "registered", "label": "Parcelles enregistrées au CNPF", "date": s.get("registered", "")}]
        out["start"], out["end"] = s.get("contract", ""), s.get("end", "")
        out["end_rule"] = ("fin du contrat que vous avez notée" if s.get("end") else "fin du contrat à noter") \
            + " ; la page du CNPF BFC sur le RTG ne donne pas de durée"
        out["active"] = bool(s.get("contract")) and not (s.get("end") and s["end"] < today.isoformat())
        out["status"] = ("engagé" if s.get("registered") else "contrat signé") if s.get("contract") else "tableau remis" if s.get("handed") else "à remettre"
        out["lines"], out["suivi"] = [], None
    else:
        dec = s.get("decision", "")
        out["steps"] = [{"id": "signed", "label": "Signature", "date": s.get("signed", "")},
                        {"id": "sent", "label": "Dépôt au CNPF", "date": s.get("sent", "")},
                        {"id": "receipt", "label": "Accusé de réception", "date": s.get("receipt", "")},
                        {"id": "decision", "label": "Décision du CNPF", "date": s.get("decision_date", "") if dec else "",
                         "text": {"approuve": "Programme approuvé", "refuse": "Programme refusé"}.get(dec, "")}]
        y0 = int(_num(d.get("start_year")) or 0)
        if s.get("signed"):
            out["start"], out["end"] = s["signed"], _plus_years(s["signed"], 10)
            out["end_rule"] = "10 ans à partir de la date de signature (1° du formulaire du CNPF)"
        else:
            out["start"], out["end"] = "", ""
            out["end_rule"] = (f"date de signature à noter ; années du programme : {y0} à {y0 + 9}" if y0 else "date de signature à noter")
        out["decision"] = dec
        out["active"] = dec == "approuve" and not (out["end"] and out["end"] < today.isoformat())
        out["status"] = {"approuve": "approuvé", "refuse": "refusé"}.get(dec) or ("déposé" if s.get("sent") else "à déposer")
        items = s.get("items") or {}
        lines = suivi_lines(d)
        for ln in lines:
            it = items.get(ln["key"]) or {}
            ln.update(state=it.get("state", ""), date=it.get("date", ""), note=it.get("note", ""))
        todo = [ln for ln in lines if not ln["state"] or ln["state"] == "reporte"]
        st = [ln["state"] for ln in lines]
        out["lines"] = lines
        out["suivi"] = {"planned": len(lines), "fait": st.count("fait"), "reporte": st.count("reporte"), "abandonne": st.count("abandonne"),
                        "late": sum(1 for ln in todo if ln["year"] and ln["year"] < today.year),
                        "this_year": sum(1 for ln in lines if ln["year"] == today.year),
                        "next": [ln for ln in todo if ln["year"] >= today.year][:3],
                        "late_list": [ln for ln in todo if ln["year"] and ln["year"] < today.year][:3]}
    for x in out["steps"]:
        x["done"] = bool(x["date"])
    out["expired"] = bool(out["end"]) and out["end"] < today.isoformat()
    return out


def phases(data_root: str, today: datetime.date | None = None) -> list[dict]:
    """Tous les CBPS et RTG du PC pour les pages « En transition » et « En application » (lecture seule)."""
    out = []
    r = root(data_root)
    for ident in sorted(os.listdir(r)) if os.path.isdir(r) else []:
        try:
            d, n = load(data_root, ident)
            out.append(dict(phase(d, load_suivi(data_root, ident), today), id=ident, version=n))
        except (DossierError, OSError, ValueError, TypeError, KeyError) as e:
            out.append({"id": ident, "name": ident, "error": f"dossier illisible : {e}"})
    return out


VERIF_REL = os.path.join("reglementaire-lecture-ia", "cbps-bfc-2026-verifications.json")
VERIF_STATES = ("ok", "faux", "")


def rule_list(ref: dict) -> list[dict]:
    """Chaque règle relevée, avec un identifiant stable (groupe et rang) et sa page du CBPS."""
    out = [{"id": f"general/{i}", "group": "Principes généraux", "text": t, "page": pg} for i, (t, pg) in enumerate(ref.get("general") or [])]
    out += [{"id": f"limits/{i}", "group": "Limites et vigilances", "text": t, "page": pg} for i, (t, pg) in enumerate(ref.get("limits") or [])]
    cc = ref.get("clear_cut") or {}
    if cc:
        out.append({"id": "clear_cut", "group": "Coupes rases", "page": cc.get("page"),
                    "text": f"Plafonds relevés : {cc.get('max_ha_any')} ha d'un seul tenant, {cc.get('max_ha_slope_over_30')} ha au-delà de 30 % "
                            f"de pente, {cc.get('max_ha_slope_10_30')} ha de 10 à 30 %."})
    dv = ref.get("diversification") or {}
    if dv:
        out.append({"id": "diversification", "group": "Coupes rases", "page": dv.get("page"),
                    "text": f"Diversification d'au moins {int(dv.get('min_share', 0) * 100)} % de la surface au-delà de {dv.get('from_ha')} ha."})
    for f in ref.get("fiches") or []:
        for i, t in enumerate(f.get("rules") or []):
            out.append({"id": f"fiche/{f['code']}/{i}", "group": f"Fiche {f['code']} : {f['title']}", "text": t, "page": f.get("page")})
        if f.get("max_rate"):
            out.append({"id": f"fiche/{f['code']}/plafonds", "group": f"Fiche {f['code']} : {f['title']}", "page": f.get("page"),
                        "text": "Plafonds de prélèvement relevés : " + ", ".join(f"{k} {v} %" for k, v in f["max_rate"].items()) + "."})
    return out


def load_verif(data_root: str) -> dict:
    p = os.path.join(data_root, VERIF_REL)
    try:
        return _read(p) if os.path.isfile(p) else {}
    except (OSError, ValueError):
        return {}


def set_verif(data_root: str, ref: dict, rule_id: str, state: str, note: str = "") -> dict:
    """Ce que l'utilisateur a dit d'une règle (« ok » : conforme au CBPS ; « faux » : à corriger, avec une note)."""
    if rule_id not in {r["id"] for r in rule_list(ref)}:
        raise DossierError("règle inconnue")
    if state not in VERIF_STATES:
        raise DossierError("état attendu : ok, faux ou vide")
    if len(note or "") > 600:
        raise DossierError("note trop longue (600 caractères au plus)")
    v = load_verif(data_root)
    v.setdefault("_source_sha256", ref.get("source_sha256", ""))
    if state:
        v[rule_id] = {"state": state, "note": note or "", "date": datetime.date.today().isoformat()}
    else:
        v.pop(rule_id, None)
    p = os.path.join(data_root, VERIF_REL)
    with open(p + ".partiel", "w", encoding="utf-8", newline="\n") as fh:
        json.dump(v, fh, ensure_ascii=False, indent=1)
    os.replace(p + ".partiel", p)
    return v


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
