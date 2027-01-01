"""Argumentaire des choix sylvicoles, unité par unité (lot G85, demande de Loumaye du 14/12/2026 : « tu peux en tirer
une grosse partie à partir des documents que je fournis à l'application »).

Le PSG des Combes explique en phrases pourquoi chaque peuplement reçoit tel traitement, telle coupe, tels travaux.
Ici l'application écrit ces phrases à partir de ce qu'elle a déjà, sans rien ajouter :
- l'état du peuplement : synthèse des placettes (tiges/ha, surface terrière, essences, gros bois), hauteurs LiDAR,
  description des types écrite par le gestionnaire (qualité, état sanitaire, régénération) ;
- le choix : objectif et itinéraire saisis, fiche du SRGS et renvois validés ;
- les règles écrites des fiches validées par le propriétaire (surface terrière visée et règle du capital, prélèvement
  maximal, rotation, travaux obligatoires, visites diagnostic, densités de renouvellement), comparées aux chiffres
  mesurés et au programme saisi ;
- les souhaits du gestionnaire (essences à favoriser, à introduire, modalités, précautions).

Aucune règle, aucun seuil, aucune équivalence n'est inventé : une comparaison n'est écrite que si la règle validée et
la mesure existent toutes les deux. Ce qui ne colle pas (taux au-dessus du maximum, rotation hors fourchette, matrice
qui ne prévoit pas l'itinéraire, condition non mesurée) n'est pas écrit dans le PSG : il est rendu à part (`alerts`)
pour les notes du rédacteur.
"""
from __future__ import annotations

import re

NONE_WORDS = {"", "aucune", "aucun", "non", "rien", "néant", "-", "/"}


def fr(x: float, nd: int = 0) -> str:
    return f"{x:,.{nd}f}".replace(",", " ").replace(".", ",")


def _clean(t: str | None) -> str:
    t = re.sub(r"\s+", " ", (t or "").strip()).strip(" .;")
    return "" if t.lower() in NONE_WORDS else t


def _low(t: str) -> str:
    return t[:1].lower() + t[1:] if t[:2] != t[:2].upper() else t


def _list(t: str) -> str:
    parts = [_low(_clean(x)) for x in re.split(r"[;\n]", t or "") if _clean(x)]
    return ", ".join(parts[:-1]) + " et " + parts[-1] if len(parts) > 1 else (parts[0] if parts else "")


def _num(x) -> float | None:
    m = re.search(r"\d+(?:[.,]\d+)?", str(x or ""))
    return float(m.group(0).replace(",", ".")) if m else None


def _span(ys: list[int]) -> str:
    """[2029, 2030, 2031, 2045] → « 2029-2031, 2045 » (comme le tableau 5.2)."""
    ys, out, i = sorted(set(ys)), [], 0
    while i < len(ys):
        j = i
        while j + 1 < len(ys) and ys[j + 1] == ys[j] + 1:
            j += 1
        out.append(str(ys[i]) if i == j else f"{ys[i]}-{ys[j]}")
        i = j + 1
    return ", ".join(out)


def works_sentence(rows: list[dict]) -> str:
    """Lot G97 (Loumaye, 14/12 : « ressembler au PSG des Combes », dont la règle de culture raconte les travaux de
    chaque peuplement année par année) : les travaux saisis pour l'unité, dans l'ordre où ils commencent."""
    by: dict[str, list[int]] = {}
    for r in rows:
        w = _clean(r.get("work"))
        if w and r.get("year"):
            by.setdefault(w, []).append(int(r["year"]))
    if not by:
        return ""
    items = [f"{_low(w)} ({_span(ys)})" for w, ys in sorted(by.items(), key=lambda kv: (min(kv[1]), kv[0]))]
    if len(items) == 1:
        return f"Un seul travail est prévu : {items[0]}."
    return "Les travaux s'enchaîneront ainsi : " + ", ".join(items[:-1]) + " et " + items[-1] + "."


def state(code: str, comp: dict | None, height: dict | None, stand: dict | None) -> list[str]:
    """Phrases sur l'état du peuplement, chiffres mesurés seulement."""
    out = []
    if comp and comp.get("plots"):
        n, g = (comp.get("n_ha") or {}).get("mean"), (comp.get("g_ha") or {}).get("mean")
        s = (f"L'inventaire ({comp['plots']} placette{'s' if comp['plots'] > 1 else ''}) donne "
             + " et ".join(x for x in (f"{fr(n)} tiges/ha" if n is not None else "",
                                      f"{fr(g, 1)} m²/ha de surface terrière" if g is not None else "") if x))
        sp = [(k, v) for k, v in (comp.get("composition_g") or {}).items() if v >= 0.05]
        if sp:
            s += " ; " + ", ".join(f"{k.lower()} {fr(100 * v)} %" for k, v in sp) + " de la surface terrière"
        cg = comp.get("categories_g") or {}
        if cg:
            s += f" ; gros et très gros bois : {fr(100 * sum(v for k, v in cg.items() if k in ('GB', 'TGB')))} %"
        out.append(s + ".")
    if height and height.get("status") == "COMPUTED" and height.get("hdom_lidar") is not None:
        out.append(f"Sa hauteur dominante mesurée par LiDAR est d'environ {fr(height['hdom_lidar'])} m.")
    if stand:
        bits = [f"{lab} {_low(_clean(stand.get(k)))}" for k, lab in
                (("quality", "qualité"), ("health", "état sanitaire"), ("regen", "régénération")) if _clean(stand.get(k))]
        if bits:
            out.append("Le gestionnaire note : " + ", ".join(bits) + ".")
    return out


def unit_text(code: str, label: str, area: float, itin: dict, rules_doc: dict, rules: dict, comp: dict | None,
              height: dict | None, stand: dict | None, wish: dict | None, rows: list[dict], total_area: float
              ) -> tuple[str, list[str], set]:
    """(texte de l'unité, alertes pour le rédacteur, pages du SRGS citées)."""
    import propositions as pr
    it = (itin.get("itineraire") or "").strip()
    grp = (itin.get("groupe") or "").strip()
    wish = wish or {}
    alerts, pages, para = [], set(), []
    # lot G86 : l'état mesuré est décrit en 4.3 et 4.4 ; ici seulement les choix et leurs raisons
    # --- le choix
    trt = pr.TRAITEMENT.get(it)
    obj = _clean(wish.get("objective"))
    import regions as rgn                                # lot G186 : itinéraires nommés d'une autre région
    s = (f"Objectif retenu : {_low(obj)}. " if obj else "") + (
        f"Le traitement choisi est {trt}, selon la fiche {rgn.fiche(it)} du SRGS" if trt else
        f"L'itinéraire choisi suit la fiche {it} du SRGS" if rgn.known(it) else
        f"Traitement retenu par le gestionnaire : {_low(it.rstrip('.'))} ; il ne correspond à aucun itinéraire relevé dans le schéma")
    ref = pr.referral(rules_doc, it)
    if ref.get("fiches"):
        s += f", qui renvoie pour la conduite des coupes à la fiche {' ou '.join(ref['fiches'])}"
        if ref.get("page"):
            pages.add(ref["page"])
    para.append(s + ".")
    cls = (itin.get("classe") or "").strip()
    op = pr.matrix_opinion(rules_doc, cls, it) if cls else None
    if op and op.startswith("conseillé"):
        para.append(f"La matrice du SRGS donne cet itinéraire comme conseillé pour ce peuplement ({cls}).")
        pages.update((72, 73))
    elif op:
        alerts.append(f"{code} : la matrice du SRGS (p. 72-73) dit « {op} » pour la classe {cls} et la fiche {it} : "
                      + ("justification saisie, reprise dans le PSG : à relire." if _clean(itin.get("justif"))
                         else "argumenter le choix dans le PSG, ou changer l'itinéraire."))
    if _clean(itin.get("justif")):                       # lot G112 : écrite par le rédacteur, reprise telle quelle
        j = _clean(itin.get("justif"))
        para.append("Justification du choix : " + _low(j) + ("" if j.endswith(".") else "."))
    # --- règles chiffrées de la fiche, face aux mesures
    g = ((comp or {}).get("g_ha") or {}).get("mean")
    r, rot, rate, why = pr.timing_for(rules_doc, rules, it, grp) if it else (None, None, None, "")
    if r is not None:
        pages.add(r["page"])
        v = r["values"]
        tgt = (v.get("g_objectif_m2_ha") or {}).get("feuillus" if "résineux" not in grp else "résineux")
        if tgt and g is not None:
            pos = "en dessous de" if g < tgt[0] else "au-dessus de" if g > tgt[1] else "dans"
            s = (f"La fiche {r['fiche'].split(' ')[0]} vise une surface terrière de {tgt[0]} à {tgt[1]} m²/ha ; avec "
                 f"{fr(g, 1)} m²/ha, le peuplement est {pos} cette fourchette")
            cap = v.get("regle_capital") or ""
            want = {"en dessous de": "moins que l'accroissement", "au-dessus de": "plus que l'accroissement",
                    "dans": "l'équivalent de l'accroissement"}[pos]
            s += (f" : les coupes prélèveront donc {want}, comme le demande la fiche" if "accroissement" in cap else "")
            para.append(s + ".")
    cut_rows = sorted((x for x in rows if x.get("cut")), key=lambda x: x["year"])
    rg = pr.regen_rule(rules_doc, rules, it) if it else None
    vol = (comp or {}).get("v_ha") or {}
    inv_year = max((d[:4] for d in (comp or {}).get("dates") or [] if str(d)[:4].isdigit()), default="")
    for i, c in enumerate(cut_rows):
        rt = _num(c.get("rate"))
        s = f"La {_low(c['cut'].strip())} de {c['year']}"
        step = pr.regen_step(c["cut"]) if rg else None
        base = ""
        if rt is not None:
            s += f" prélèvera {fr(rt)} %"
        if step:                                 # lot G182 : coupe progressive de régénération = règle de la fiche 1.1
            key, name = step                     # (p. 76), pas le maximum des éclaircies (fausse alerte avant ce lot)
            vv = rg["values"].get(key) or {}
            f1 = rg["fiche"].split(" ")[0]
            pages.add(rg["page"])
            base = vv.get("base") or ""
            rng = vv.get("prelevement_pct")
            if rt is not None and isinstance(rng, list) and len(rng) == 2:
                if rng[0] <= rt <= rng[1]:
                    s += f", dans la fourchette de {rng[0]} à {rng[1]} % de la fiche {f1} pour une coupe {name}"
                else:
                    alerts.append(f"{code} {c['year']} : coupe {name} de {fr(rt)} %, hors de la fourchette de {rng[0]} à "
                                  f"{rng[1]} % de la fiche {rg['fiche']} (p. {rg['page']}).")
            elif vv.get("prelevement") == "reliquat":
                s += f" ; la fiche {f1} lui fait prendre le reliquat du peuplement"
        elif rt is not None:
            base = (r["values"].get("base") or "") if r is not None else ""
            if rate is not None:
                fn = r.get("fiche_nom") or r["fiche"].split(" ")[0]
                if r["values"].get("recolte_par_coupe_rase") and pr._has(c["cut"], pr.FINAL_CUT_WORDS, whole=True):
                    s += ", récolte finale de l'itinéraire"     # lot G186 : pas une éclaircie
                elif abs(rt - rate) < 0.01:
                    s += f", le maximum permis par la fiche {fn}"
                elif rt < rate:
                    s += f", en deçà du maximum de {fr(rate)} % de la fiche {fn}"
                else:
                    alerts.append(f"{code} {c['year']} : prélèvement de {fr(rt)} % au-dessus du maximum de {fr(rate)} % "
                                  f"de la fiche {r['fiche']} (p. {r['page']}).")
        # lot G182 : ordre de grandeur de la récolte, seulement pour la première coupe (les suivantes porteront sur un
        # peuplement qui aura poussé : aucun accroissement n'est mesuré), si la fiche compte le taux en volume
        if (i == 0 and rt is not None and 0 < rt <= 100 and re.search(r"\bV\b", base) and vol.get("status") == "COMPUTED"
                and vol.get("mean") and area):
            tot = vol["mean"] * area
            s += (f", soit environ {fr(tot * rt / 100)} m³ sur les {fr(tot)} m³ estimés pour l'unité"
                  + (f" à l'inventaire de {inv_year}" if inv_year else " à l'inventaire")
                  + (" (taux appliqué au volume)" if "G" in base else ""))
        para.append(s + ".")
    if rot and len(cut_rows) > 1:
        gaps = [b["year"] - a["year"] for a, b in zip(cut_rows, cut_rows[1:])]
        if all(rot[0] <= x <= rot[1] for x in gaps):
            para.append(f"L'écart entre les coupes ({', '.join(f'{x} ans' for x in gaps)}) respecte la rotation de "
                        f"{rot[0]} à {rot[1]} ans de la fiche.")
        else:
            alerts.append(f"{code} : écart entre coupes de {', '.join(map(str, gaps))} ans, hors de la rotation de "
                          f"{rot[0]} à {rot[1]} ans de la fiche {r['fiche']} (p. {r['page']}).")
    for rr in rules.values():                            # conditions écrites de la fiche que l'inventaire ne mesure pas
        if rr["kind"] == "transformation_max_g" and it in (rr["applies_to"].get("itineraire") or []):
            pages.add(rr["page"])
            para.append(f"La fiche ne permet la transformation que d'un peuplement pauvre : au plus "
                        f"{rr['values']['g_qualite_max_m2_ha']} m²/ha de surface terrière en tiges de qualité.")
            alerts.append(f"{code} : la condition de transformation (au plus {rr['values']['g_qualite_max_m2_ha']} m²/ha "
                          "en tiges de qualité, SRGS p. " + str(rr["page"]) + ") n'est pas mesurée par l'inventaire "
                          "(surface terrière totale seulement) : à justifier.")
        if rr["kind"] == "low_intervention" and it in (rr["applies_to"].get("itineraire") or []) and total_area:
            pages.add(rr["page"])
            share = 100 * area / total_area
            mx = rr["values"].get("surface_max_pct")
            if mx is not None and share <= mx:
                para.append(f"La fiche limite la moindre intervention à {mx} % de la surface ; cette unité en représente "
                            f"{fr(share)} %.")
            elif mx is not None:
                alerts.append(f"{code} : moindre intervention sur {fr(share)} % de la surface, au-delà des {mx} % de la "
                              f"fiche 7.0 (p. {rr['page']}).")
    # --- travaux
    wr = {k: v for k, v in rules.items() if v["kind"] == "works"}
    done = set()
    for rr, via in pr.works_rules(rules_doc, wr, it) if it else []:
        v = rr["values"]
        pages.add(rr["page"])
        f = rr["fiche"].split(" ")[0]
        if v.get("reconstitution_a_prevoir") and "recon" not in done:     # lot G186 : recommandation, pas obligation
            dl = pr.by_role(rules, "", "renewal_delay")
            para.append("Le schéma recommande de prévoir la reconstitution après la coupe définitive"
                        + (f", dans un délai de {dl['values']['delai_renouvellement_ans']} ans" if dl else "")
                        + f" (fiche {rr.get('fiche_nom') or f})." )
            if dl:
                pages.add(dl["page"])
            done.add("recon")
        if v.get("reconstitution_obligatoire") and "recon" not in done:
            para.append(f"Le renouvellement doit être assuré : dans un PSG, les travaux de reconstitution sont obligatoires "
                        f"(fiche {f}).")
            done.add("recon")
        if v.get("visites_diagnostic") and "visites" not in done:
            para.append("Des visites diagnostic, après chaque coupe et à mi-rotation, décideront des soins à apporter aux "
                        f"semis (fiche {f}).")
            done.add("visites")
    for rr in rules.values():
        if rr["kind"] == "renewal_density" and "recon" in done and "dens" not in done and any(
                f in (rr["applies_to"].get("itineraire") or []) for f in [it] + (ref.get("fiches") or [])):
            v = rr["values"]
            pages.add(rr["page"])
            para.append(f"Objectif de renouvellement : au moins {v['tiges_avenir_fin_fourre_gaulis_min_ha']} tiges d'avenir/ha en "
                        f"fin de fourré ou au stade gaulis, dans un délai de {v['delai_renouvellement_ans']} ans.")
            done.add("dens")
    ws = works_sentence(rows)                          # lot G97
    if ws:
        para.append(ws)
    aims = _list(wish.get("aims"))
    if aims:
        para.append(f"Les interventions viseront à {aims}.")
    # lot G86 : essences à favoriser et à introduire : rubrique 5.5, pas répétées ici
    how = [x for x in (_low(_clean(wish.get("cuts"))), _low(_clean(wish.get("avoid")))) if x]
    if how:
        para.append("Modalités : " + " ; ".join(how) + ".")
    head = f"{code}" + (f" ({label})" if label else "") + f", {fr(area, 2)} ha :"
    return head + "\n" + " ".join(para), alerts, pages
