#!/usr/bin/env python3
"""Propositions de coupes et contrôles d'après les règles du SRGS (lot PSG-G8).

Seules les règles au statut « validated » (validées par le propriétaire) sont appliquées ; une règle « candidate » ne
produit ni proposition ni alerte. Une donnée manquante rend le calcul NON_EVALUABLE avec son motif ; rien n'est inventé.

Entrées par unité de gestion (feuille « Itinéraires » de la fiche de saisie) : classe SRGS du peuplement actuel,
itinéraire choisi (numéro de fiche), groupe d'essences (pour les rotations de la futaie régulière), année de la dernière
coupe, tiges d'avenir par hectare, surface terrière (m²/ha).

Choix de calcul (décrit dans le PSG) : chaque passage est placé « au plus tôt », dès que la rotation minimale de la fiche
est atteinte ; la fenêtre [rotation minimale, rotation maximale] est donnée avec chaque passage.
"""
from __future__ import annotations

import json
import re

# Nature de la coupe selon la fiche itinéraire (libellés résumés des fiches du SRGS BFC 2023, p. 76-92)
NATURE = {
    "1.1": "éclaircie (amélioration)", "1.2": "éclaircie (amélioration)",
    "1.3": "coupe d'amélioration ou jardinatoire (conversion en futaie irrégulière)",
    "4.1": "coupe de préparation à la conversion (balivage, détourage, furetage du taillis)",
    "4.2": "coupe d'amélioration dans la futaie et furetage du taillis",
    "4.3.1": "coupe de taillis sous futaie (taillis et amélioration-récolte dans la futaie)",
    "4.3.2": "coupe de mélange futaie-taillis", "5.4": "coupe de mélange futaie-taillis (conversion du taillis)",
    "5.1": "coupe de détourage ou balivage, puis amélioration",
    "5.3": "coupe d'amélioration au profit des tiges d'avenir (et furetage)",
    "5.5.1": "furetage (éclaircie de taillis)", "5.5.2": "coupe rase de taillis (rajeunissement)",
}
# Traitement visé par chaque fiche : en-têtes de colonne de la matrice des possibilités (SRGS BFC 2023, p. 72-73)
TRAITEMENT = {**{k: "futaie régulière, (re)boisement et transformation" for k in ("1.2", "2.2", "3.3", "4.4", "5.2", "6.1")},
              "1.1": "futaie régulière, régénération naturelle",
              **{k: "conversion en futaie régulière" for k in ("2.3", "3.2", "4.1", "5.1", "6.2")},
              **{k: "populiculture" for k in ("1.4", "2.1", "3.4", "4.5", "5.6", "6.6")},
              **{k: "futaie irrégulière" for k in ("3.1",)},
              **{k: "conversion en futaie irrégulière" for k in ("1.3", "2.4", "4.2", "5.3", "6.3")},
              **{k: "mélange futaie-taillis" for k in ("4.3.1", "4.3.2", "5.4", "6.4")},
              **{k: "taillis simple ou fureté" for k in ("5.5.1", "5.5.2", "6.5")},
              "7.0": "moindre intervention", "8.1/8.2": "vocation mixte", "9.0": "expérimentation"}
TRANSFORMATION = {"1.2", "4.4", "5.2", "6.1"}
CLASSES = ["FRE", "PEU", "FIR", "MFT", "TAS/TAF", "ACC", "TNU"]


def load_rules(path: str) -> dict:
    return json.load(open(path, encoding="utf-8"))


def validated(doc: dict) -> dict[str, dict]:
    return {r["id"]: r for r in doc.get("rules", []) if r.get("status") == "validated"}


def num(x) -> float | None:
    if x is None:
        return None
    s = str(x).replace(" ", "").replace(" ", "").replace(",", ".").rstrip("%")
    try:
        return float(s)
    except ValueError:
        return None


def _rule_for(rules: dict[str, dict], itin: str, kinds: tuple[str, ...], group: str = "") -> dict | None:
    """Règle validée de l'itinéraire ; si plusieurs (feuillus, résineux), celle dont les rotations citent le groupe d'essences."""
    found = [r for r in rules.values() if r["kind"] in kinds and itin in (r["applies_to"].get("itineraire") or [])]
    for r in found:
        rot = r["values"].get("rotation_ans")
        if group and isinstance(rot, dict) and group in rot:
            return r
    return found[0] if found else None


def timing_rule(rules: dict[str, dict], itin: str, group: str) -> tuple[dict | None, list | None, float | None, str]:
    """(règle, [rotation min, max], prélèvement maximal %, motif si non évaluable)."""
    r = _rule_for(rules, itin, ("thinning", "irregular_conversion", "conversion_prep", "tsf", "mft", "coppice_selection", "coppice"), group)
    if r is None:
        return None, None, None, f"aucune règle validée de rotation pour l'itinéraire {itin}"
    v = r["values"]
    rot = v.get("rotation_ans") or v.get("taillis_rotation_ans") or (v.get("futaie") or {}).get("rotation_ans")
    if isinstance(rot, dict):
        if not group:
            return r, None, None, "groupe d'essences non saisi (rotation selon l'essence)"
        rot = rot.get(group)
        if rot is None:
            return r, None, None, f"groupe d'essences « {group} » absent de la règle {r['id']}"
    return r, rot, _rate(v)[0], ""


def _rate(v: dict) -> tuple[float | None, bool, str]:
    """(prélèvement maximal %, strict, base) d'une règle. strict : le SRGS écrit « < » ou « moins de », la limite est exclue."""
    fut = v.get("futaie") or {}
    if "prelevement_max_pct" in v:
        return v["prelevement_max_pct"], bool(v.get("prelevement_strict")), v.get("base", "")
    rate = v.get("prelevement_pct")
    if rate is None and "prelevement_max_pct" in fut:                 # fiche 4.2 : la limite porte sur la futaie (p. 86)
        return fut["prelevement_max_pct"], bool(fut.get("prelevement_strict")), f"{fut['base']} de la futaie" if fut.get("base") else ""
    if isinstance(rate, list):
        rate = rate[1]
    if rate is None and isinstance(v.get("futaie_prelevement_pct"), list):
        rate = v["futaie_prelevement_pct"][1]
    return rate, False, v.get("base", "")


def rate_strict(r: dict | None) -> bool:
    """Vrai si le prélèvement retenu pour la règle doit rester strictement inférieur à la limite."""
    return bool(r) and _rate(r["values"])[1]


def matrix_opinion(doc: dict, cls: str, itin: str) -> str | None:
    m = doc.get("matrix") or {}
    if m.get("status") != "validated":
        return None
    if itin == "7.0":                           # moindre intervention, dans la limite de 10 % de la surface (p. 73)
        own = (m.get("itineraries", {}).get(cls) or {}).get("7.0")
        return own or m.get("moindre_intervention_avis") or "avis de la matrice non relevé"
    return (m.get("itineraries", {}).get(cls) or {}).get(itin, "non prévu par la matrice pour cette classe")


def propose(plan: dict[str, dict], doc: dict, start: int, end: int) -> dict:
    """plan : {unité : {classe, itineraire, groupe, derniere_coupe, tiges_avenir, g}}."""
    rules = validated(doc)
    out = {"n_rules_validated": len(rules), "proposals": [], "alerts": [], "non_evaluable": [], "choices": []}
    if not rules:
        out["non_evaluable"].append(("*", "aucune règle du SRGS n'est encore validée par le propriétaire"))
        return out
    for unit, p in plan.items():
        itin = (p.get("itineraire") or "").strip()
        cls = (p.get("classe") or "").strip().upper()
        if not itin:
            m = doc.get("matrix") or {}
            opts = (m.get("itineraries", {}).get(cls) or {}) if m.get("status") == "validated" else {}
            good = [f"{k} {TRAITEMENT.get(k, '')} ({v})" for k, v in opts.items() if v in ("conseillé", "possible") and not k.startswith("(")]
            if good:
                out["choices"].append((unit, ", ".join(good)))
            continue
        op = matrix_opinion(doc, cls, itin)
        if op and op not in ("conseillé", "possible"):
            out["alerts"].append((unit, f"itinéraire {itin} pour la classe {cls or '?'} : {op}", "SRGS-M", "72-73"))
        g = num(p.get("g"))
        ta = num(p.get("tiges_avenir"))
        gs = f"{g:g}" if g is not None else "?"
        for rid, cond, msg in (
            ("SRGS-G03", g is not None and g <= rules.get("SRGS-G03", {}).get("values", {}).get("g_futaie_max_m2_ha", -1),
             f"G saisi {gs} m²/ha ≤ 5 : peuplement ruiné si c'est le G de la futaie ; préciser les méthodes de régénération"),
            ("SRGS-G04", g is not None and "SRGS-G04" in rules
             and rules["SRGS-G04"]["values"]["g_qualite_m2_ha"][0] < g <= rules["SRGS-G04"]["values"]["g_qualite_m2_ha"][1],
             f"G saisi {gs} m²/ha entre 5 et 10 : peuplement améliorable si c'est le capital de qualité ; prélèvements inférieurs à 10 %"),
            ("SRGS-G02", g is not None and itin in TRANSFORMATION and "SRGS-G02" in rules
             and g > rules["SRGS-G02"]["values"]["g_qualite_max_m2_ha"],
             f"transformation (itinéraire {itin}) impossible au-delà de 10 m²/ha de capital de qualité (G saisi {gs}), sauf cas particulier argumenté"),
        ):
            if rid in rules and cond:
                out["alerts"].append((unit, msg, rid, str(rules[rid]["page"])))
        tr = _rule_for(rules, itin, ("conversion_prep", "mft_capital", "transformation_condition"))
        if tr:
            v = tr["values"]
            if "tiges_avenir_min_ha" in v or "ou_tiges_avenir_min_ha" in v:
                mn = v.get("tiges_avenir_min_ha", v.get("ou_tiges_avenir_min_ha"))
                if ta is None:
                    out["non_evaluable"].append((unit, f"tiges d'avenir/ha non saisies (minimum {mn} pour l'itinéraire {itin}, {tr['id']})"))
                elif ta < mn:
                    out["alerts"].append((unit, f"{ta:g} tiges d'avenir/ha : moins que le minimum de {mn} de l'itinéraire {itin}", tr["id"], str(tr["page"])))
            if "tiges_avenir_max_ha" in v and ta is not None and ta >= v["tiges_avenir_max_ha"]:
                out["alerts"].append((unit, f"{ta:g} tiges d'avenir/ha : la transformation (5.2) vise les taillis pauvres (moins de "
                                            f"{v['tiges_avenir_max_ha']} tiges d'avenir/ha), de qualité médiocre ou mal adaptés à la station", tr["id"], str(tr["page"])))
        if itin == "7.0":
            continue                                   # moindre intervention : aucune coupe à proposer
        r, rot, rate, why = timing_rule(rules, itin, (p.get("groupe") or "").strip())
        if why:
            out["non_evaluable"].append((unit, why))
            continue
        last = num(p.get("derniere_coupe"))
        if last is None:
            out["non_evaluable"].append((unit, f"année de la dernière coupe non saisie (rotation {rot[0]}-{rot[1]} ans, {r['id']})"))
            continue
        prev, k = int(last), 0
        while True:
            lo, hi = prev + rot[0], prev + rot[1]
            year = max(lo, start) if k == 0 else lo
            if year > end:
                break
            out["proposals"].append({"unit": unit, "year": year, "window": [lo, hi], "late": lo < start and k == 0,
                                     "nature": NATURE.get(itin, f"coupe de l'itinéraire {itin}"), "rate_max_pct": rate,
                                     "rate_strict": rate_strict(r),
                                     "base": _rate(r["values"])[2], "rule": r["id"], "page": r["page"], "itineraire": itin})
            prev, k = year, k + 1
    return out


def check_cuts(cuts: list[dict], plan: dict[str, dict], doc: dict) -> list[tuple[str, str, str, str]]:
    """Contrôle des coupes saisies (feuille « Coupes ») au regard des règles validées : (ligne, message, règle, page)."""
    rules = validated(doc)
    alerts = []
    by_unit: dict[str, list[dict]] = {}
    for c in cuts:
        if c.get("cut"):
            by_unit.setdefault(c["unit"], []).append(c)
    for unit, cs in by_unit.items():
        p = plan.get(unit) or {}
        itin = (p.get("itineraire") or "").strip()
        r, rot, rate, _ = timing_rule(rules, itin, (p.get("groupe") or "").strip()) if itin else (None, None, None, "")
        strict = rate_strict(r)
        cs = sorted(cs, key=lambda c: c["year"])
        last = num(p.get("derniere_coupe"))
        # Rotation = « temps séparant deux coupes de même nature » (glossaire du SRGS, annexe 9) : comparaison par nature.
        prev_by_nature: dict[str, int] = {}
        for c in cs:
            nature = re.sub(r"\s+", " ", c["cut"].strip().lower())
            prev = prev_by_nature.get(nature, int(last) if last is not None else None)
            m = re.search(r"(\d+(?:[.,]\d+)?)\s*%", c.get("rate", ""))
            if r and rate is not None and m and strict and num(m.group(1)) >= rate:
                alerts.append((c["row"], f"{unit} {c['year']} : taux {m.group(1)} %, alors que l'itinéraire {itin} demande "
                                         f"moins de {rate:g} %", r["id"], str(r["page"])))
            elif r and rate is not None and m and num(m.group(1)) > rate:
                alerts.append((c["row"], f"{unit} {c['year']} : taux {m.group(1)} % supérieur au maximum de {rate:g} % "
                                         f"de l'itinéraire {itin}", r["id"], str(r["page"])))
            if r and rot and prev is not None and c["year"] - prev < rot[0] and "rase" not in c["cut"].lower():
                alerts.append((c["row"], f"{unit} {c['year']} : {c['year'] - prev} ans après la coupe précédente de même nature, "
                                         f"rotation minimale {rot[0]} ans", r["id"], str(r["page"])))
            prev_by_nature[nature] = c["year"]
            g01 = rules.get("SRGS-G01")
            if g01 and "rase" in c["cut"].lower() and c.get("cut_ha", 0) > g01["values"]["plafond_un_seul_tenant"]:
                alerts.append((c["row"], f"{unit} {c['year']} : coupe rase de {c['cut_ha']:g} ha, au-delà du plafond de "
                                         f"{g01['values']['plafond_un_seul_tenant']} ha d'un seul tenant", "SRGS-G01", str(g01["page"])))
    return alerts
