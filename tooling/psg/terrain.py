#!/usr/bin/env python3
"""Fiche de terrain imprimable (lot PSG-G12) : une page par unité de gestion, pour relever le sol à la tarière et la flore,
puis reporter les observations dans les feuilles « Flore » et « Sol » de la fiche de saisie (psg_form.py).

L'application ne détermine pas la station et n'interprète pas la flore : la fiche ne fait que préparer l'observation.
La liste d'espèces à cocher vient d'un fichier fourni (--especes), chaque liste avec sa source ; sans ce fichier, seules des
lignes libres sont imprimées. Bibliothèque standard uniquement.

  python tooling/psg/terrain.py --manifest MANIFEST.json --out FICHE_TERRAIN.docx [--hauteurs HAUTEURS.json]
         [--cartes DOSSIER_CARTES] [--especes ESPECES.json] [--answers FICHE_SAISIE.xlsx] [--prediag PREDIAG.json]
         [--inventory DOSSIER_INVENTAIRE] [--placettes N]

PREDIAG.json : sortie de prediag.py (lot G13) ; rappelle sur chaque page les unités du guide possibles et les observations
à faire en priorité, marquées « lecture IA, non vérifiée ».

ANSWERS (fiche de saisie) : rappelle aussi la feuille « Peuplements » sur une page par type de peuplement (lot G21), avec
les mesures de l'inventaire (--inventory, dossier lu par build_psg_docx.load_inventory) et la hauteur LiDAR de ses unités,
pour décrire le type sur le terrain (rubrique 4.3) puis le reporter dans l'écran « Peuplements ».

PLACETTES (--placettes N, 1 par défaut) : N fiches de placette d'inventaire vierges, à photocopier, sur le modèle des fiches
des Combes de 2024 (comptage par essence et classe de diamètre de 5 cm, décision D4 ; placette de 17,84 m tendue en ovale
selon la pente, décision D6, lot 4C-D7), plus quelques arbres mesurés en hauteur. Aucune règle de hauteur dominante n'est
choisie : les hauteurs notées ne sont pas calculées par l'application (la hauteur LiDAR reste la référence).

ESPECES.json : {"lists": [{"source": "…", "names": ["…", …]}, …]} ; noms imprimés tels qu'écrits, sans regroupement.
"""
from __future__ import annotations

import argparse
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import build_psg_docx as g  # noqa: E402
import psg_form as f  # noqa: E402

N_SOUNDINGS = 3
N_FREE_SPECIES = 3
CHECK_COLS = 3
# Lignes du tableau des sondages : champ de la feuille « Sol », libellé, valeurs proposées (rappel)
SOIL_ROWS = [
    ("topo", "Position topographique", f.SO_TOPO),
    ("slope", "Pente (%)", None),
    ("aspect", "Exposition", f.SO_ASPECT[:-1]),
    ("depth", "Profondeur atteinte (cm)", None),
    ("stop", "Cause de l'arrêt", f.SO_STOP),
    ("stones", "Charge en cailloux", f.SO_STONES),
    ("litter", "Litière et humus (épaisseur, aspect)", None),
    ("tex_top", "Texture en surface (au toucher)", None),
    ("tex_deep", "Texture en profondeur (au toucher)", None),
    ("rust_cm", "Taches ocre-rouille dès (cm)", None),
    ("grey_cm", "Teinte gris-bleu ou noirâtre dès (cm)", None),
    ("hcl", "Effervescence à l'acide", f.SO_HCL),
    ("obs", "Observations", None),
]
assert {k for k, _, _ in SOIL_ROWS} <= {k for _, _, k in f.SO_COLS}
# Cases de la feuille « Peuplements » décrites sur le terrain (rubrique 4.3), dans l'ordre de PE_COLS
PE_FIELDS = ["species", "companion", "structure", "age", "quality", "vigour", "health", "regen", "understorey", "obs"]
PE_LABEL = {k: lab for lab, _, k in f.PE_COLS}
assert set(PE_FIELDS) <= set(PE_LABEL)


# Fiche de placette : colonnes d'essence des fiches d'inventaire des Combes de 2024 (orthographe rétablie), plus une libre
INV_SPECIES = ["Douglas", "Douglas sec", "Chêne", "Châtaignier", "Merisier", "Hêtre", "Charme", "Frêne", "Bouleau", "Robinier",
               "Aulne", "Feuillus divers", "........"]
# Classes de 5 cm (libellé ± 2,5 cm, décision D4 du 2026-12-10) : grilles imprimées 5 → 85 et 10 → 90, et 100, 110, 120
# « exceptionnellement » ; 95, 105 et 115 ajoutées par décision de l'utilisateur du 2026-12-15 (lot G101) : 5 → 120 sans trou
INV_CLASSES = [str(c) for c in range(5, 125, 5)]
PLOT_RADIUS_M = 17.84        # rayon des fiches de septembre 2024 (lot 4C-D7)
N_HEIGHT_ROWS = 5


def _plot_pages(d: g.Doc, n: int) -> None:
    """Mode d'emploi de l'inventaire puis `n` fiches de placette vierges."""
    d.heading(1, "Inventaire par placettes", page_break=True)
    for t in ("Même méthode que l'inventaire de 2024 : placettes circulaires de 17,84 m de rayon (10 ares à plat), un "
              "comptage par essence et par classe de diamètre de 5 cm. La classe 10 va de 7,5 à 12,5 cm, la classe 15 de 12,5 "
              "à 17,5 cm, et ainsi de suite (décision du 10/12/2026) ; les classes 100, 110 et 120 sont exceptionnelles.",
              "En pente, le rayon reste de 17,84 m en travers de la pente et s'allonge dans le sens de la pente : longueur = "
              "17,84 m × (1 + pente en décimale), selon ta fiche « Classification » (décision du 10/12/2026). La placette "
              "devient un ovale ; l'application calcule la surface réellement parcourue à partir de la pente notée.",
              "Dans chaque case, noter les tiges au bâton (|||| ) puis le total. Une colonne libre sert pour une autre essence.",
              "Hauteurs : facultatives. Noter quelques arbres avec leur essence, leur classe de diamètre et leur hauteur totale. "
              "Aucune règle de calcul de la hauteur dominante n'est choisie : l'application ne calcule rien avec ces hauteurs "
              "pour l'instant, et la hauteur mesurée par LiDAR reste la référence.",
              "Reporter ensuite chaque fiche dans le classeur d'inventaire (une feuille par strate), comme les fiches de 2024."):
        d.bullet(t)
    rows = [[str(pct), g.fr(PLOT_RADIUS_M * (1 + pct / 100), 2), g.fr(PLOT_RADIUS_M * pct / 100, 2)] for pct in range(0, 55, 5)]
    d.table(["Pente (%)", "Longueur à tendre dans le sens de la pente (m)", "Allongement (m)"], rows, [1800, 4200, 2400],
            num_cols={0, 1, 2})
    d.source("rayon de 17,84 m des fiches des Combes de septembre 2024 ; allongement = rayon × pente, d'après la fiche "
             "« Classification » du propriétaire (décision D6, lot 4C-D7 ; calcul de l'application)")
    for i in range(1, n + 1):
        d.heading(2, f"Fiche de placette{'' if n == 1 else f' {i}'}", page_break=True)
        d.p("N° de placette : .........   Date : ..................   Observateur : ......................   Commune : "
            "......................   Section et n° : ...........", size=18)
        d.p("Unité de gestion : ............   Strate (type de peuplement) : ......................................   "
            "Pente (%) : ..........   Longueur tendue (m) : ..........", size=18)
        d.table(["Diam. (cm)"] + INV_SPECIES, [[c + ("\n" if int(c) <= 90 else "")] + [""] * len(INV_SPECIES) for c in INV_CLASSES],   # place pour les bâtons
                [760] + [680] * len(INV_SPECIES), total=["Total"] + [""] * len(INV_SPECIES))
        d.table(["Hauteur : essence", "Classe de diamètre", "Hauteur totale (m)", "Remarque (dominant, sec…)"],
                [["", "", "", ""] for _ in range(N_HEIGHT_ROWS)], [2600, 1900, 1900, 3200])
        d.table(["Remarques (régénération, concurrence, arbres secs, dégâts)"], [["\n"]], [9600])


def _tnum(code: str) -> tuple:
    """Tri des codes de type : T2 avant T10."""
    tail = code.lstrip("Tt")
    return (0, int(tail)) if tail.isdigit() else (1, code)


def _sources(text: str) -> dict[str, str]:
    """« species : ancien PSG ; obs : propriétaire » -> {champ : source}."""
    out = {}
    for item in (text or "").split(";"):
        k, sep, v = item.partition(":")
        if sep and k.strip() and v.strip():
            out[k.strip()] = v.strip()
    return out


def _inv_line(st: dict) -> str:
    """Mesures d'une strate d'inventaire, telles que calculées (rien n'est complété)."""
    def val(key: str, nd: int, unit: str) -> str | None:
        m = st.get(key) or {}
        return f"{g.fr(m['value'], nd)} {unit}" if m.get("status") == "COMPUTED" and m.get("value") is not None else None
    n = (st.get("n_ha") or {}).get("n_plots", "")
    parts = [f"{n} placette(s)" if n else None, val("n_ha", 0, "tiges/ha"), val("g_ha", 1, "m²/ha de surface terrière"),
             val("dg", 0, "cm de diamètre quadratique")]
    comp = sorted(((lab, m["share_g"]["value"]) for lab, m in (st.get("species") or {}).items()
                   if (m.get("share_g") or {}).get("status") == "COMPUTED" and m["share_g"]["value"] is not None),
                  key=lambda x: -x[1])
    main = [f"{lab} {g.fr(100 * v, 0)} %" for lab, v in comp if v >= 0.05]
    txt = ", ".join(x for x in parts if x)
    return txt + (f" ; composition en surface terrière : {', '.join(main)}" if main else "")


def _and(nums) -> str:
    """« 10 et 11 », « 1, 2 et 3 »."""
    n = [str(x) for x in nums]
    return n[0] if len(n) == 1 else ", ".join(n[:-1]) + " et " + n[-1]


def build_sheets(man: dict, heights: dict | None = None, maps: dict | None = None, species: dict | None = None,
                 stations: dict | None = None, prediag: dict | None = None, stands: dict | None = None,
                 inventory: dict | None = None, plots: int = 0) -> tuple[g.Doc, dict]:
    """Document et résumé (unités, espèces, sources). `stations` : feuille « Stations » déjà saisie (rappel seulement) ;
    `prediag` : sortie de prediag.py (pré-diagnostic à distance, lecture IA) ; `stands` : feuille « Peuplements »
    (psg_form.read_stands), rappelée sur une page par type ; `inventory` : strates de build_psg_docx.load_inventory."""
    pd_units = ((prediag or {}).get("propositions") or {}).get("units", {})
    d = g.Doc()
    units = man.get("units_list", [])
    if not units:
        raise SystemExit("manifeste sans liste d'unités de gestion (units_list) : construire d'abord le brouillon")
    hmap = {r["unite"]: r for r in (heights or {}).get("unites", []) if r.get("status") == "COMPUTED"}
    lists = [x for x in (species or {}).get("lists", []) if x.get("names")]
    for x in lists:
        if not x.get("source"):
            raise SystemExit("liste d'espèces sans source")
    names: list[str] = []
    for x in lists:
        names += [n for n in x["names"] if n not in names]

    # ---- page de garde
    d.p("Fiche de terrain", style="Title")
    d.p(f"{man['property']} — PSG {man['period']}", align="center", size=32, bold=True, color="2E4A1F")
    types = sorted({u["code"].rsplit("-", 1)[-1] for u in units if "-" in u["code"]} | set(stands or {}), key=_tnum)
    d.p(f"{len(units)} unités de gestion, une page chacune. À reporter ensuite dans les feuilles « Sol » et « Flore » de la fiche "
        "de saisie : le brouillon reprend les observations telles qu'écrites, sans les interpréter."
        + (f" Puis {len(types)} types de peuplement, une page chacun, à reporter dans l'écran « Peuplements »." if stands is not None
           else ""), align="center", italic=True)
    d.heading(2, "Mode d'emploi")
    for t in ("Sonder dans une partie homogène de l'unité (même peuplement, même relief, même flore), loin des chemins, talus, "
              "places de dépôt et places à feu ; un à trois sondages par unité selon son homogénéité.",
              "Sol : noter la profondeur atteinte par la tarière et la cause de l'arrêt, la charge en cailloux, la litière, la "
              "texture au toucher en surface et en profondeur, et la profondeur d'apparition des taches ocre-rouille ou d'une "
              "teinte gris-bleu ou noirâtre (laisser vide si absentes).",
              "Flore : cocher les espèces vues dans l'unité et noter leur abondance (rare, présente, abondante, dominante) ; "
              "ajouter les autres espèces reconnues sur les lignes libres. Un nom incertain se note avec un point d'interrogation.",
              "Entre novembre et février, une grande partie des herbacées n'est pas visible : le relevé sera incomplet et le "
              "brouillon le signalera ; un passage au printemps le complétera.",
              "La station de chaque unité se choisit ensuite avec la clé du guide de stations ; l'application ne la détermine pas."):
        d.bullet(t)
    if stands is not None:
        d.bullet("Peuplements : une page par type, à remplir en parcourant ses unités. La colonne « Déjà saisi » rappelle ce qui "
                 "est dans la fiche de saisie, avec sa source (ancien PSG, relevé de terrain…) : confirmer, corriger ou compléter "
                 "dans la colonne « Sur le terrain ». Les mesures de l'inventaire et du LiDAR rappelées en tête de page ne sont "
                 "pas à recopier : le brouillon les reprend déjà.")
    if pd_units:
        d.bullet("Chaque page rappelle le pré-diagnostic à distance (lecture IA, non vérifiée) : unités du guide les plus "
                 "probables, unités écartées et observation à faire en priorité. Il oriente la visite, il ne choisit pas la "
                 "station ; le détail est dans le document « Pré-diagnostic des stations à distance ».")
    for x in lists:
        d.source(f"liste d'espèces à cocher : {x['source']} ({len(x['names'])} noms, imprimés sans regroupement)")
    if not lists:
        d.p("Aucune liste d'espèces fournie : seules des lignes libres sont imprimées.", italic=True)
    mp = (maps or {}).get("maps", {}).get("peuplements")
    if mp and mp.get("png"):
        d.heading(2, "Carte des peuplements")
        d.image(mp["png"], 16.0, mp.get("source", ""))
        d.source(f"carte des peuplements de l'annexe 3 du brouillon (cartes.py, composition du {(maps.get('generated') or '?')[:10]})")

    # ---- une page par unité
    for u in units:
        code = u["code"]
        d.heading(1, f"Unité {code} — {u.get('stand') or 'type non renseigné'}", page_break=True)
        info = [f"Surface déclarée : {u.get('area') or '?'} ha"]
        h = hmap.get(code)
        if h and h.get("hdom_lidar") is not None:
            info.append(f"hauteur dominante approchée (LiDAR) : {g.fr(h['hdom_lidar'], 1)} m")
        st = (stations or {}).get(code, {}).get("station")
        info.append(f"station attribuée : {st}" if st else "station : à attribuer après la visite")
        pu = pd_units.get(code)
        if pu:
            ex = sorted({n for e in pu.get("excluded", []) for n in e["units"]})
            info.append("pré-diagnostic à distance (lecture IA, non vérifiée) : "
                        + (f"plus probables {_and(pu['probable'])}" if pu.get("probable") else "aucune unité plus probable")
                        + (f", écartées {_and(ex)}" if ex else ""))
        d.p(" ; ".join(info) + ".")
        if pu:      # une ligne : la page de l'unité garde sa taille (une ligne libre « Autre espèce » en moins)
            d.p(f"À observer en priorité : {pu['priority']}.", italic=True, size=18, color="9C5700")
        d.p("Date : ................................   Observateur : ................................................",
            size=20)
        d.table(["Sol"] + [f"Sondage {i}" for i in range(1, N_SOUNDINGS + 1)],
                [[lab + (f"\n({' / '.join(vals)})" if vals else "\n")] + [""] * N_SOUNDINGS for _, lab, vals in SOIL_ROWS],
                [3700] + [1950] * N_SOUNDINGS)
        if names:
            rows = []
            per = -(-len(names) // CHECK_COLS)
            for i in range(per):
                rows.append([("☐ " + names[i + j * per] + "   ......") if i + j * per < len(names) else ""
                             for j in range(CHECK_COLS)])
            d.table(["Flore : cocher, noter l'abondance"] + [""] * (CHECK_COLS - 1), rows, [3200] * CHECK_COLS)
        d.table(["Autre espèce (nom tel que reconnu)", "Strate", "Abondance"],
                [["\n", "", ""] for _ in range(N_FREE_SPECIES - (1 if pu else 0))],
                [5000, 2300, 2300])
    # ---- une page par type de peuplement (lot G21)
    inv = (inventory or {}).get("strata", {})
    if stands is not None:
        for t in types:
            r = stands.get(t, {})
            mine = [u for u in units if u["code"].rsplit("-", 1)[-1] == t]
            label = r.get("label") or (mine[0].get("stand") if mine else "") or "type non renseigné"
            d.heading(1, f"Peuplement {t} — {label}", page_break=True)
            info = []
            if mine:
                parts = []
                for u in mine:
                    h = hmap.get(u["code"])
                    hl = f", LiDAR {g.fr(h['hdom_lidar'], 1)} m" if h and h.get("hdom_lidar") is not None else ""
                    parts.append(f"{u['code']} ({u.get('area') or '?'} ha{hl})")
                info.append(f"Unités : {', '.join(parts)}")
            stratum = r.get("stratum", "")
            if stratum and stratum in inv:
                info.append(f"inventaire, strate « {stratum} » : {_inv_line(inv[stratum])}")
            elif stratum:
                info.append(f"strate « {stratum} » : mesures non fournies à cette fiche")
            else:
                info.append("non inventorié")
            d.p(" ; ".join(info) + ".", size=20)
            d.p("Date : ................................   Observateur : ................................................",
                size=20)
            src = _sources(r.get("sources", ""))
            rows = []
            for k in PE_FIELDS:
                v = r.get(k, "")
                rows.append([PE_LABEL[k], (v + (f"\n({src[k]})" if k in src else "")) if v else "", "\n\n\n"])
            d.table(["Case", "Déjà saisi (source)", "Sur le terrain"], rows, [2000, 4100, 3600])
    if plots < 0:
        raise SystemExit("nombre de fiches de placette négatif")
    if plots:
        _plot_pages(d, plots)
    summary = {"units": [u["code"] for u in units], "species": len(names), "species_sources": [x["source"] for x in lists],
               "heights": sum(1 for u in units if u["code"] in hmap), "map": bool(mp and mp.get("png")),
               "stations_reminded": sum(1 for u in units if (stations or {}).get(u["code"], {}).get("station")),
               "prediag_units": sum(1 for u in units if u["code"] in pd_units),
               "stand_pages": len(types) if stands is not None else 0, "plot_sheets": plots}
    return d, summary


def main(argv: list[str]) -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ap.add_argument("--manifest", required=True, help="manifeste produit par build_psg_docx.py")
    ap.add_argument("--out", required=True)
    ap.add_argument("--hauteurs", help="hauteurs LiDAR par unité (hauteurs_lidar.py summarize)")
    ap.add_argument("--cartes", help="dossier produit par cartes.py (carte des peuplements)")
    ap.add_argument("--especes", help="listes d'espèces à cocher, chacune avec sa source (JSON)")
    ap.add_argument("--answers", help="fiche de saisie : stations déjà attribuées rappelées sur chaque page")
    ap.add_argument("--prediag", help="sortie de prediag.py : pré-diagnostic à distance rappelé sur chaque page")
    ap.add_argument("--inventory", help="dossier d'inventaire (db4c_runs.csv, db4c_results.csv) : mesures par strate rappelées "
                                        "sur les pages des peuplements")
    ap.add_argument("--placettes", type=int, default=1, help="nombre de fiches de placette d'inventaire vierges (1 par défaut)")
    a = ap.parse_args(argv)
    man = json.load(open(a.manifest, encoding="utf-8"))
    heights = json.load(open(a.hauteurs, encoding="utf-8")) if a.hauteurs else None
    maps = None
    if a.cartes:
        maps = json.load(open(os.path.join(a.cartes, "cartes.json"), encoding="utf-8"))
        for m in maps["maps"].values():
            m["png"] = open(os.path.join(a.cartes, m["file"]), "rb").read()
    species = json.load(open(a.especes, encoding="utf-8")) if a.especes else None
    stations = (f.read_stations(a.answers) or {}) if a.answers else None
    prediag = json.load(open(a.prediag, encoding="utf-8")) if a.prediag else None
    stands = (f.read_stands(a.answers) or {}) if a.answers else None
    inventory = g.load_inventory(a.inventory) if a.inventory else None
    doc, summary = build_sheets(man, heights, maps, species, stations, prediag, stands, inventory, a.placettes)
    g.write_docx(doc, a.out)
    print(json.dumps(summary, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
