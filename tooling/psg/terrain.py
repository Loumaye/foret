#!/usr/bin/env python3
"""Fiche de terrain imprimable (lot PSG-G12) : une page par unité de gestion, pour relever le sol à la tarière et la flore,
puis reporter les observations dans les feuilles « Flore » et « Sol » de la fiche de saisie (psg_form.py).

L'application ne détermine pas la station et n'interprète pas la flore : la fiche ne fait que préparer l'observation.
La liste d'espèces à cocher vient d'un fichier fourni (--especes), chaque liste avec sa source ; sans ce fichier, seules des
lignes libres sont imprimées. Bibliothèque standard uniquement.

  python tooling/psg/terrain.py --manifest MANIFEST.json --out FICHE_TERRAIN.docx [--hauteurs HAUTEURS.json]
         [--cartes DOSSIER_CARTES] [--especes ESPECES.json] [--answers FICHE_SAISIE.xlsx] [--prediag PREDIAG.json]

PREDIAG.json : sortie de prediag.py (lot G13) ; rappelle sur chaque page les unités du guide possibles et les observations
à faire en priorité, marquées « lecture IA, non vérifiée ».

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


def _and(nums) -> str:
    """« 10 et 11 », « 1, 2 et 3 »."""
    n = [str(x) for x in nums]
    return n[0] if len(n) == 1 else ", ".join(n[:-1]) + " et " + n[-1]


def build_sheets(man: dict, heights: dict | None = None, maps: dict | None = None, species: dict | None = None,
                 stations: dict | None = None, prediag: dict | None = None) -> tuple[g.Doc, dict]:
    """Document et résumé (unités, espèces, sources). `stations` : feuille « Stations » déjà saisie (rappel seulement) ;
    `prediag` : sortie de prediag.py (pré-diagnostic à distance, lecture IA)."""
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
    d.p(f"{len(units)} unités de gestion, une page chacune. À reporter ensuite dans les feuilles « Sol » et « Flore » de la fiche "
        "de saisie : le brouillon reprend les observations telles qu'écrites, sans les interpréter.", align="center", italic=True)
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
    summary = {"units": [u["code"] for u in units], "species": len(names), "species_sources": [x["source"] for x in lists],
               "heights": sum(1 for u in units if u["code"] in hmap), "map": bool(mp and mp.get("png")),
               "stations_reminded": sum(1 for u in units if (stations or {}).get(u["code"], {}).get("station")),
               "prediag_units": sum(1 for u in units if u["code"] in pd_units)}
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
    doc, summary = build_sheets(man, heights, maps, species, stations, prediag)
    g.write_docx(doc, a.out)
    print(json.dumps(summary, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
