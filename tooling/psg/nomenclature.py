#!/usr/bin/env python3
"""Classement des unités de gestion dans la nomenclature du formulaire de PSG du CNPF (lot PSG-G14, rubrique 4.4).

Le formulaire (version 2026, classeur PSG-IFC-tableaux-2026.xlsx, feuilles « page 10-1 » à « page 10-3 ») répartit la
surface par parcelle dans une liste fermée de types. Côté agent, l'assistant écrit un fichier de classement (une ligne du
formulaire par unité, avec ses sources, marqué « lecture IA ») ; côté application, ce module le contrôle :

- chaque unité de gestion classée une fois, dans une ligne de la liste fermée ;
- ligne cohérente avec la classe SRGS du peuplement actuel déclarée par le propriétaire (feuille « Itinéraires ») :
  correspondance de libellés entre la matrice du SRGS (p. 72-73) et le formulaire, qui refuse un classement incohérent
  mais ne produit aucune valeur ;
- « exploitable » ou non donné pour le taillis simple et le mélange futaie taillis (pendant la durée du PSG) ;
- la classe de hauteur totale de la futaie régulière n'est jamais saisie : elle est lue sur la hauteur dominante
  approchée LiDAR de l'unité (lot G10) ;
- validation : seulement avec la personne, la date et la référence de son accord écrit.

Bibliothèque standard uniquement.
"""
from __future__ import annotations

SCHEMA = "nomenclature-formulaire-v1"
FORM = {"file": "PSG-IFC-tableaux-2026.xlsx", "sheet": "page 10-1",
        "sha256": "2310381996b974655c676938ec4bde20047c17eb8607a7534b92607935289f49"}
# Lignes du tableau de la page 10-1, dans l'ordre du formulaire : clé, libellé, sous-lignes
#   "exploit" : exploitable / non exploitable pendant la durée du PSG ; "height" : classe de hauteur totale (LiDAR)
ROWS = [
    ("taillis_simple", "Taillis simple", "exploit"),
    ("mft", "Mélange futaie taillis", "exploit"),
    ("conv_reg", "Peuplement en conversion vers la futaie régulière", None),
    ("conv_irr", "Peuplement en conversion vers la futaie irrégulière", None),
    ("ff_irr", "Futaie feuillue irrégulière (sans classe de grosseur dominante)", None),
    ("ff_reg", "Futaie feuillue régulière", "height"),
    ("fr_reg", "Futaie résineuse régulière", "height"),
    ("fr_irr", "Futaie résineuse irrégulière", None),
    ("mixte", "Peuplement mixte", None),
    ("peupleraie", "Peupleraie", None),
    ("noyeraie", "Noyeraie", None),
    ("accrus", "Accrus", None),
    ("etang", "Étang, mares etc.", None),
    ("gibier", "Cultures à gibier", None),
    ("chemins", "Chemins", None),
    ("landes", "Landes, tourbières, …", None),
]
ROW = {k: (lab, sub) for k, lab, sub in ROWS}
# Correspondance de libellés : classe SRGS du peuplement actuel (SRGS BFC 2023, p. 72-73) → lignes possibles du formulaire
CLASS_ROWS = {
    "FRE": {"ff_reg", "fr_reg", "mixte"},
    "FIR": {"ff_irr", "fr_irr", "mixte"},
    "MFT": {"mft", "conv_reg", "conv_irr"},
    "TAS/TAF": {"taillis_simple", "conv_reg"},
    "PEU": {"peupleraie"},
    "ACC": {"accrus"},
    "TNU": {"landes"},
}
EXPLOIT = {True: "exploitable", False: "non exploitable"}


def check(cls: dict, units: list[dict], itins: dict[str, dict]) -> list[str]:
    """Erreurs du fichier de classement (liste vide : conforme)."""
    err = []
    if cls.get("schema") != SCHEMA:
        err.append(f"schéma « {cls.get('schema')} » (attendu {SCHEMA})")
    if "lecture IA" not in (cls.get("read_mode") or ""):
        err.append("le fichier doit être marqué « lecture IA » (proposition de l'assistant)")
    if cls.get("form_sha256") != FORM["sha256"]:
        err.append("empreinte du formulaire différente de celle du classeur de référence")
    val = cls.get("validation")
    if val is not None and not all((val or {}).get(k) for k in ("by", "at", "ref")):
        err.append("validation incomplète : personne, date et référence de l'accord écrit obligatoires")
    props = cls.get("units") or {}
    codes = [u["code"] for u in units]
    for c in codes:
        if c not in props:
            err.append(f"{c} : unité de gestion absente du classement")
    for c in props:
        if c not in codes:
            err.append(f"{c} : unité de gestion inconnue")
    for c in codes:
        p = props.get(c)
        if p is None:
            continue
        row = p.get("row")
        if row not in ROW:
            err.append(f"{c} : ligne « {row} » hors de la liste du formulaire")
            continue
        srgs = ((itins or {}).get(c) or {}).get("classe", "")
        if srgs not in CLASS_ROWS:
            err.append(f"{c} : classe SRGS du peuplement actuel absente ou inconnue dans la feuille Itinéraires (« {srgs} »)")
        elif row not in CLASS_ROWS[srgs]:
            err.append(f"{c} : « {ROW[row][0]} » incohérent avec la classe SRGS déclarée {srgs} "
                       f"(possibles : {', '.join(ROW[k][0] for k, _, _ in ROWS if k in CLASS_ROWS[srgs])})")
        sub = ROW[row][1]
        if sub == "exploit" and not isinstance(p.get("exploitable"), bool):
            err.append(f"{c} : taillis exploitable ou non pendant la durée du PSG à indiquer (true ou false)")
        if sub != "exploit" and "exploitable" in p:
            err.append(f"{c} : « exploitable » sans objet pour « {ROW[row][0]} »")
        if "height" in p or "classe_hauteur" in p:
            err.append(f"{c} : la classe de hauteur n'est pas saisie, elle est lue sur le LiDAR")
        if not p.get("sources") or not all(isinstance(s, str) and s.strip() for s in p["sources"]):
            err.append(f"{c} : source du classement absente")
    return err


def classify(cls: dict, units: list[dict], heights: dict | None, height_class) -> list[dict]:
    """Une entrée par unité : ligne, sous-ligne (exploitabilité ou classe de hauteur lue sur le LiDAR), motif si non
    évaluable. `height_class` : fonction hauteur (m) → classe du formulaire (celle du générateur, lot G10)."""
    meas = {r["unite"]: r for r in (heights or {}).get("unites", [])}
    out = []
    for u in units:
        p = cls["units"][u["code"]]
        lab, sub = ROW[p["row"]]
        e = {"code": u["code"], "row": p["row"], "label": lab, "sub": "", "motif": "", "sources": p["sources"],
             "note": p.get("note", "")}
        if sub == "exploit":
            e["sub"] = ("taillis " if p["row"] == "mft" else "") + EXPLOIT[p["exploitable"]]
        elif sub == "height":
            r = meas.get(u["code"])
            if r and r.get("status") == "COMPUTED" and r.get("hdom_lidar") is not None:
                e["sub"] = height_class(r["hdom_lidar"]) + " de hauteur totale"
                e["hdom"] = r["hdom_lidar"]
            else:
                e["motif"] = "classe de hauteur non évaluable (pas de hauteur LiDAR mesurée)"
        out.append(e)
    return out
