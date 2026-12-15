#!/usr/bin/env python3
"""Tarifs de cubage du gestionnaire (lot G105) : saisis par lui-même, gardés sur son PC, jamais dans Git.

Décision du 15/12/2026 (question R-08) : le gestionnaire saisit lui-même ses tarifs (Chaudé 11 à 14, ouvrage protégé, usage
interne, non diffusable). L'application ne contient aucun chiffre de tarif ; elle ne fait que lire ce qu'il a tapé.

Un tarif = un volume unitaire (m³ par tige) pour chaque classe de diamètre de 5 cm (centre de classe à 1,30 m, en cm), comme
les comptages du téléphone. Il porte la nature du volume telle que l'ouvrage l'écrit (déclarée, jamais devinée), la source
(ouvrage, page) et son origine. Statut : BROUILLON, non validé.

Calcul, placette par placette : volume/ha = Σ n × v(classe) / surface de la placette (ha).
- une tige d'une classe plus petite que la première classe du tarif n'est pas cubée (comptée à part : « sous le tarif ») ;
- une tige d'une classe absente du tarif (au-delà de la dernière, ou trou) : volume NON_EVALUABLE pour l'unité, avec motif ;
- une essence sans tarif choisi : volume NON_EVALUABLE pour l'unité, avec motif ;
- deux natures de volume différentes dans une même unité : NON_EVALUABLE (on n'additionne pas des volumes différents).
Aucune interpolation, aucun coefficient, aucune correction.

Tarif Chaudé du gestionnaire (« chaude », 15/12/2026, à sa demande : « mets-la dedans directement ») : table de
décroissance (cm par m) par circonférence à 1,30 m, lue dans SA fiche Excel (feuille « Tarif Chaudé », colonnes
« Circonf » et « Chaudé 7 » à « Chaudé 17 », plage nommée CHAUDE), jamais recopiée dans Git. Calcul repris de SA fiche
(formule de la colonne J de la feuille « CHENE sain ») :
    V (m³) = H × (C − dec × (H/2 − 1))² / (π × 40 000)
avec C la circonférence à 1,30 m (cm), H la hauteur (m) que le gestionnaire saisit pour l'unité, dec la décroissance de
la ligne dont la circonférence est la plus grande inférieure ou égale à C (comme RECHERCHEV(…; VRAI) dans sa fiche).
Les comptages du téléphone sont par classe de diamètre : C = π × d (centre de classe), arrondie au cm comme dans sa fiche
(colonne B : ARRONDI(diamètre × PI(); 0)). Une tige dont C est inférieure à
la première ligne de la table n'est pas cubée (sa fiche renvoie #N/A).
"""
from __future__ import annotations

import datetime as dt
import json
import math
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.abspath(os.path.join(HERE, "..", ".."))
STORE = os.path.join(ROOT, "data", "tarifs-gestionnaire", "tarifs.json")
CHOICE = "tarifs_choisis.json"            # dans le dossier « inventaire » de chaque forêt
ORIGINS = {"ouvrage": "ouvrage protégé acquis (usage interne, non diffusable)",
           "mesures": "mesures du gestionnaire",
           "public": "source publique (droits à établir)"}
ALL = "*"                                  # « toutes les essences » de l'unité


class TarifError(ValueError):
    pass


def _num(x) -> float | None:
    try:
        v = float(str(x).replace(",", ".").strip())
        return v if math.isfinite(v) else None
    except ValueError:
        return None


def check_tarif(t: dict) -> dict:
    """Contrôle un tarif envoyé par l'écran ; renvoie le tarif propre ou lève TarifError avec le motif."""
    if not isinstance(t, dict):
        raise TarifError("tarif illisible")
    if t.get("kind") == "chaude":
        return check_chaude(t)
    name = str(t.get("name") or "").strip()
    if not name or len(name) > 80:
        raise TarifError("nom du tarif à remplir (80 caractères au plus)")
    tid = re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-") or "tarif"
    nature = str(t.get("nature") or "").strip()
    if not nature:
        raise TarifError(f"{name} : nature du volume à recopier de l'ouvrage (ex. bois fort tige, volume total…)")
    source = str(t.get("source") or "").strip()
    if not source:
        raise TarifError(f"{name} : source à remplir (ouvrage, édition, page)")
    origin = str(t.get("origin") or "")
    if origin not in ORIGINS:
        raise TarifError(f"{name} : origine à choisir")
    raw = t.get("classes")
    if not isinstance(raw, dict):
        raise TarifError(f"{name} : volumes illisibles")
    classes = {}
    for k, v in raw.items():
        if str(v).strip() == "":
            continue
        d, vol = _num(k), _num(v)
        if d is None or d <= 0 or d % 5 or d > 300:
            raise TarifError(f"{name} : classe « {k} » : un multiple de 5 cm est attendu")
        if vol is None or vol < 0:
            raise TarifError(f"{name} : classe {int(d)} cm : volume « {v} » illisible (un nombre en m³, sans unité)")
        classes[str(int(d))] = vol
    if not classes:
        raise TarifError(f"{name} : aucun volume saisi")
    ds = sorted(int(k) for k in classes)
    holes = [d for d in range(ds[0], ds[-1], 5) if d not in ds]
    if holes:
        raise TarifError(f"{name} : classe(s) {', '.join(map(str, holes))} cm sans volume entre {ds[0]} et {ds[-1]} cm : "
                         "remplissez-les (l'application n'interpole jamais)")
    bad = [f"{a}→{b} cm" for a, b in zip(ds, ds[1:]) if classes[str(b)] < classes[str(a)]]
    return {"id": tid, "name": name, "nature": nature, "source": source, "origin": origin,
            "classes": {str(d): classes[str(d)] for d in ds}, "status": "BROUILLON",
            "warnings": [f"volume qui baisse quand le diamètre augmente ({', '.join(bad)}) : vérifiez la saisie"] if bad else [],
            "saved": t.get("saved") or dt.date.today().isoformat()}


def check_chaude(t: dict) -> dict:
    name = str(t.get("name") or "").strip()
    if not name or len(name) > 80:
        raise TarifError("nom du tarif à remplir (80 caractères au plus)")
    for k, what in (("nature", "nature du volume"), ("source", "source")):
        if not str(t.get(k) or "").strip():
            raise TarifError(f"{name} : {what} à remplir")
    if t.get("origin") not in ORIGINS:
        raise TarifError(f"{name} : origine à choisir")
    nums, table = t.get("numbers"), t.get("table")
    if not isinstance(nums, list) or not nums or not isinstance(table, list) or not table:
        raise TarifError(f"{name} : table de décroissance illisible")
    rows, last = [], None
    for r in table:
        c = _num(r[0]) if isinstance(r, list) and len(r) == 2 else None
        decs = [_num(x) for x in r[1]] if c is not None and isinstance(r[1], list) and len(r[1]) == len(nums) else None
        if decs is None or any(x is None or x < 0 for x in decs) or c <= 0 or (last is not None and c <= last):
            raise TarifError(f"{name} : ligne de la table illisible ou circonférences non croissantes")
        rows.append([c, decs])
        last = c
    tid = re.sub(r"[^a-z0-9]+", "-", name.lower()).strip("-") or "chaude"
    return {"id": tid, "kind": "chaude", "name": name, "nature": str(t["nature"]).strip(), "source": str(t["source"]).strip(),
            "origin": t["origin"], "numbers": [int(n) for n in nums], "table": rows, "status": "BROUILLON", "warnings": [],
            "saved": t.get("saved") or dt.date.today().isoformat()}


def read_chaude_xlsx(path: str) -> dict:
    """Table de décroissance Chaudé de la fiche Excel du gestionnaire (feuille « Tarif Chaudé »), sans rien recopier ailleurs."""
    import zipfile
    import xml.etree.ElementTree as ET
    ns = {"m": "http://schemas.openxmlformats.org/spreadsheetml/2006/main",
          "r": "http://schemas.openxmlformats.org/officeDocument/2006/relationships"}
    z = zipfile.ZipFile(path)
    wb = ET.fromstring(z.read("xl/workbook.xml"))
    sheet = next((s for s in wb.iter(f"{{{ns['m']}}}sheet") if s.get("name") == "Tarif Chaudé"), None)
    if sheet is None:
        raise TarifError("feuille « Tarif Chaudé » absente du fichier")
    rid = sheet.get(f"{{{ns['r']}}}id")
    rels = ET.fromstring(z.read("xl/_rels/workbook.xml.rels"))
    target = next(r.get("Target") for r in rels if r.get("Id") == rid)
    xml = ET.fromstring(z.read("xl/" + target.lstrip("/").removeprefix("xl/")))
    shared = []
    if "xl/sharedStrings.xml" in z.namelist():
        shared = ["".join(t.text or "" for t in si.iter(f"{{{ns['m']}}}t")) for si in ET.fromstring(z.read("xl/sharedStrings.xml"))]
    grid: dict[int, dict[str, str]] = {}
    for c in xml.iter(f"{{{ns['m']}}}c"):
        m = re.fullmatch(r"([A-Z]+)(\d+)", c.get("r") or "")
        v = c.find("m:v", ns)
        if not m or v is None or v.text is None:
            continue
        grid.setdefault(int(m.group(2)), {})[m.group(1)] = shared[int(v.text)] if c.get("t") == "s" else v.text
    head = grid.get(1, {})
    cols = sorted((k for k, v in head.items() if re.fullmatch(r"Chaudé \d+", v.strip())), key=lambda k: (len(k), k))
    if head.get("A", "").strip() != "Circonf" or not cols:
        raise TarifError("en-têtes attendus : « Circonf », « Chaudé 7 »…")
    nums = [int(head[k].split()[1]) for k in cols]
    table = [[grid[r]["A"], [grid[r].get(k, "") for k in cols]] for r in sorted(grid) if r > 1 and grid[r].get("A")]
    return {"kind": "chaude", "numbers": nums, "table": table}


def chaude_volume(t: dict, num: int, d_cm: float, h_m: float) -> float | None:
    """Volume d'une tige (m³) selon la formule de la fiche du gestionnaire ; None sous la première ligne de la table."""
    c = math.floor(math.pi * d_cm + 0.5)           # ARRONDI(C×PI();0) de sa fiche : circonférence en cm entiers
    row = None
    for circ, decs in t["table"]:
        if circ <= c:
            row = decs
    if row is None:
        return None
    dec = row[t["numbers"].index(num)]
    return h_m * (c - dec * (h_m / 2 - 1)) ** 2 / (math.pi * 40000)


def load(path: str = STORE) -> list[dict]:
    if not os.path.exists(path):
        return []
    return json.load(open(path, encoding="utf-8")).get("tarifs", [])


def save(tarifs: list, path: str = STORE) -> list[dict]:
    if not isinstance(tarifs, list) or len(tarifs) > 100:
        raise TarifError("liste de tarifs illisible")
    out = [check_tarif(t) for t in tarifs]
    ids = [t["id"] for t in out]
    dup = sorted({i for i in ids if ids.count(i) > 1})
    if dup:
        raise TarifError(f"deux tarifs portent le même nom ({', '.join(dup)})")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if os.path.exists(path):                       # version précédente gardée
        n = 1
        while os.path.exists(f"{path[:-5]}.{n}.json"):
            n += 1
        os.replace(path, f"{path[:-5]}.{n}.json")
    json.dump({"schema": "psg-tarifs-gestionnaire@1", "note": "saisis par le gestionnaire ; hors Git ; usage interne",
               "tarifs": out}, open(path, "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    return out


def load_choice(folder: str) -> dict[str, dict[str, str]]:
    p = os.path.join(folder, "inventaire", CHOICE)
    return json.load(open(p, encoding="utf-8")).get("units", {}) if os.path.exists(p) else {}


def save_choice(folder: str, choice, units: list[str], tarifs: list[dict]) -> dict:
    if not isinstance(choice, dict):
        raise TarifError("choix des tarifs illisible")
    ids = {t["id"] for t in tarifs}
    out: dict[str, dict[str, str]] = {}
    for u, m in choice.items():
        if u not in units:
            raise TarifError(f"unité inconnue : {u}")
        if not isinstance(m, dict):
            raise TarifError(f"{u} : choix illisible")
        for sp, tid in m.items():
            if not str(tid).strip():
                continue
            if sp in ("_num", "_h"):                 # tarif Chaudé : numéro et hauteur (m) de l'unité
                v = _num(tid)
                if v is None or v <= 0 or (sp == "_h" and v > 60):
                    raise TarifError(f"{u} : {'numéro Chaudé' if sp == '_num' else 'hauteur'} « {tid} » illisible")
                out.setdefault(u, {})[sp] = str(tid).strip()
                continue
            if tid not in ids:
                raise TarifError(f"{u}, {sp} : tarif inconnu « {tid} »")
            out.setdefault(u, {})[str(sp)] = tid
    d = os.path.join(folder, "inventaire")
    os.makedirs(d, exist_ok=True)
    json.dump({"schema": "psg-tarifs-choisis@1", "units": out}, open(os.path.join(d, CHOICE), "w", encoding="utf-8"),
              ensure_ascii=False, indent=1)
    return out


def chooser(choice: dict[str, dict[str, str]], tarifs: list[dict]):
    """Fonction (unité, essence) → tarif ou None : tarif de l'essence, sinon celui de « toutes les essences »."""
    by = {t["id"]: t for t in tarifs}

    def pick(unit: str, sp: str) -> dict | None:
        m = choice.get(unit) or {}
        t = by.get(m.get(sp) or m.get(ALL) or "")
        if t and t.get("kind") == "chaude":
            t = dict(t, _num=_num(m.get("_num")), _h=_num(m.get("_h")))
        return t
    return pick


def plot_volume(unit: str, counts: dict, area_ha: float, pick) -> dict:
    """Volume à l'hectare d'une placette. Renvoie {"v_ha", "below", "tarifs", "natures"} ou {"reason"} (NON_EVALUABLE)."""
    v, below, used, natures = 0.0, 0, set(), set()
    for sp, cls in counts.items():
        for c, n in cls.items():
            d, k = _num(c), _num(n)
            if d is None or not k:
                continue
            t = pick(unit, sp)
            if not t:
                return {"reason": f"{sp} : aucun tarif choisi"}
            if t.get("kind") == "chaude":
                if not t.get("_num") or int(t["_num"]) not in t["numbers"]:
                    return {"reason": f"numéro Chaudé de l'unité à choisir ({t['numbers'][0]} à {t['numbers'][-1]})"}
                if not t.get("_h"):
                    return {"reason": "hauteur de l'unité à saisir (tarif Chaudé)"}
                vol = chaude_volume(t, int(t["_num"]), d, t["_h"])
                if vol is None:
                    below += int(k)
                    continue
                v += k * vol / area_ha
                used.add(f"{t['name']}, Chaudé {int(t['_num'])}, hauteur {fr_cm(t['_h'])} m")
                natures.add(t["nature"])
                continue
            ds = sorted(int(x) for x in t["classes"])
            if d < ds[0]:
                below += int(k)
                continue
            vol = t["classes"].get(str(int(d))) if d == int(d) else None
            if vol is None:
                return {"reason": f"{sp} {fr_cm(d)} cm : classe hors du tarif {t['name']} ({ds[0]} à {ds[-1]} cm)"}
            v += k * vol / area_ha
            used.add(t["name"])
            natures.add(t["nature"])
    return {"v_ha": v, "below": below, "tarifs": sorted(used), "natures": sorted(natures)}


def fr_cm(d: float) -> str:
    return str(int(d)) if d == int(d) else str(d).replace(".", ",")


def unit_volume(vols: list[dict]) -> dict:
    """Moyenne des placettes d'une unité, erreur type (n ≥ 2), ou NON_EVALUABLE avec le premier motif."""
    bad = next((x["reason"] for x in vols if "reason" in x), None)
    if bad:
        return {"status": "NON_EVALUABLE", "reason": bad}
    natures = sorted({n for x in vols for n in x["natures"]})
    if len(natures) > 1:
        return {"status": "NON_EVALUABLE", "reason": "natures de volume différentes dans l'unité (" + " ; ".join(natures) + ")"}
    k = len(vols)
    vals = [x["v_ha"] for x in vols]
    m = sum(vals) / k
    se = math.sqrt(sum((x - m) ** 2 for x in vals) / (k - 1)) / math.sqrt(k) if k >= 2 else None
    return {"status": "COMPUTED", "mean": m, "se": se, "nature": natures[0] if natures else "",
            "tarifs": sorted({n for x in vols for n in x["tarifs"]}), "below": sum(x["below"] for x in vols)}


def main(argv: list[str]) -> int:
    """python tooling/psg/tarifs.py import-chaude FICHIER.xlsx --nom NOM --nature NATURE --source SOURCE"""
    import argparse
    ap = argparse.ArgumentParser(description=main.__doc__)
    ap.add_argument("action", choices=["import-chaude"])
    ap.add_argument("fichier")
    ap.add_argument("--nom", required=True)
    ap.add_argument("--nature", required=True)
    ap.add_argument("--source", required=True)
    ap.add_argument("--store", default=STORE)
    a = ap.parse_args(argv)
    t = dict(read_chaude_xlsx(a.fichier), name=a.nom, nature=a.nature, source=a.source, origin="ouvrage")
    cur = [x for x in load(a.store) if x["id"] != check_tarif(t)["id"]]
    out = save(cur + [t], a.store)
    print(json.dumps({"tarifs": [x["name"] for x in out], "lignes": len(t["table"]), "numeros": t["numbers"]}, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    import sys
    raise SystemExit(main(sys.argv[1:]))
