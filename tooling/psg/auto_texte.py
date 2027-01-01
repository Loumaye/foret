"""Propositions de texte rédigées par l'application à partir des données (lot G51, recadrage de Loumaye du 12/12/2026 :
« que l'application elle-même rédige la totalité du PSG à partir des données que je lui fournis »).

Chaque proposition remplace une question restée sans réponse ; elle est imprimée dans le brouillon comme « proposition
rédigée par l'application, à valider » avec ses sources, et l'écran Rubriques permet de la valider (elle devient alors la
réponse) ou de la corriger. Une réponse écrite par l'utilisateur passe toujours avant.

Règles : on décrit et on résume les données (chiffres repris tels quels, arrondis indiqués) ; aucune classe, aucun seuil,
aucune conclusion qu'une source ne donne pas ; une donnée absente → pas de proposition (la question reste « À COMPLÉTER »).
Bibliothèque standard uniquement.
"""
from __future__ import annotations

import datetime
import re
from collections import Counter


def fr(x: float, nd: int = 0) -> str:
    s = f"{x:,.{nd}f}".replace(",", " ").replace(".", ",")
    return s


def _alt_mean(relief: dict | None) -> float | None:
    if not relief:
        return None
    a = (relief.get("all") or {}).get("alt_mean")
    return float(a) if isinstance(a, (int, float)) else None


def station_label(name: str) -> str:
    """Lot G99 : nom d'une station Météo-France écrit en minuscules accentuables, sans rien changer d'autre :
    « ST-MAURICE-LES-COUCHES_SAPC » → « St-Maurice-les-Couches (SAPC) ». Un nom déjà en casse mixte est gardé."""
    n = (name or "").strip()
    if not n or not n.isupper():
        return n
    base, _, suffix = n.partition("_")
    small = {"LES", "LA", "LE", "DE", "DU", "DES", "SUR", "SOUS", "EN", "ET", "AU", "AUX"}
    out, first = [], True
    for tok in re.split(r"([- ])", base):
        if tok in ("-", " ") or not tok:
            out.append(tok)
            continue
        out.append({"ST": "St", "STE": "Ste"}.get(tok) or (tok.lower() if tok in small and not first else tok.capitalize()))
        first = False
    return "".join(out) + (f" ({suffix})" if suffix else "")


def climate(climat: dict | None, relief: dict | None) -> dict[str, tuple[str, str]]:
    """2.2-1 station de référence (règle écrite : la plus proche des stations listées) ; 2.2-2 éléments du climat chiffrés."""
    sts = (climat or {}).get("stations") or []
    if not sts:
        return {}
    st = min(sts, key=lambda s: s.get("distance_km", 1e9))
    alt = climat.get("forest_alt_mean")
    alt = alt if isinstance(alt, (int, float)) else _alt_mean(relief)
    gap = (st["alt"] - alt) if alt is not None and isinstance(st.get("alt"), (int, float)) else None
    src = (f"Météo-France, fiche climatologique {st['id']} ({st.get('period') or '?'}, éditée le {st.get('edited') or '?'}) ; "
           "choix de la station par l'application : la plus proche du centre de la forêt parmi les stations ayant une fiche"
           + (" ; altitude de la forêt : IGN, RGE ALTI" if gap is not None else ""))
    t1 = (f"Station de référence : {station_label(st['name'])}, à {fr(st['distance_km'])} km du centre de la forêt"
          + (f", à {st['alt']} m d'altitude, soit {fr(abs(gap))} m {'plus haut' if gap > 0 else 'plus bas'} que la forêt "
             f"(altitude moyenne {fr(alt)} m)" if gap is not None else "")
          + ".")          # lot G93 : température, pluie, gelées et jours chauds sont dans le tableau qui précède

    out = {"2.2-1": (t1, src)}
    parts = []
    tm, pm = st.get("t_months") or [], st.get("p_months") or []
    if len(tm) == 12 and len(pm) == 12:
        months = ["janvier", "février", "mars", "avril", "mai", "juin", "juillet", "août", "septembre", "octobre", "novembre",
                  "décembre"]
        dry = min(range(12), key=lambda i: pm[i])
        parts.append(f"le mois le moins arrosé est {months[dry]} ({fr(pm[dry], 1)} mm)")
        parts.append(f"le plus chaud {months[max(range(12), key=lambda i: tm[i])]} ({fr(max(tm), 1)} °C en moyenne)")
    out["2.2-2"] = ((f"À {station_label(st['name'])}, " + " et ".join(parts) + ". " if parts else "")
                    + ("Jours de gelée et jours chauds : voir le tableau. " if not parts and (st.get("frost_days") is not None
                       or st.get("hot_days") is not None) else "")
                    + "Vents violents et gelées tardives : non décrits par la fiche Météo-France.", src)
    return out


def soils(geologie: dict | None, soil_ok: list[dict] | None, relief: dict | None) -> dict[str, tuple[str, str]]:
    """2.3-1 : roche-mère (BRGM), relief (IGN) et sondages résumés, sans classer les sols."""
    txt, src = [], []
    forms = (geologie or {}).get("formations") or []
    geo_txt, geo_src = [], []
    if forms:
        main = forms[0]
        geo_txt.append(("D'après la carte géologique du BRGM, la forêt repose entièrement sur la formation suivante : "
                    if main["share"] >= 0.999 else
                    f"D'après la carte géologique du BRGM, la forêt repose pour {fr(100 * main['share'])} % de son emprise sur "
                    "la formation suivante : ")
                   + main["descr"][0].lower() + main["descr"][1:]
                   + ("" if len(forms) == 1 else ", et pour le reste sur " + " ; ".join(
                       f"{f['descr'][0].lower() + f['descr'][1:]} ({fr(100 * f['share'])} %)" for f in forms[1:3])) + ".")
        geo_src.append("BRGM, BD Charm-50 (carte géologique harmonisée au 1/50 000)")
    allr = (relief or {}).get("all") or {}
    if isinstance(allr.get("slope_mean_pct"), (int, float)):
        txt.append(f"Le terrain est en pente moyenne de {fr(allr['slope_mean_pct'])} % (au plus {fr(allr.get('slope_max_pct', 0))} %), "
                   f"entre {fr(allr.get('alt_min', 0))} et {fr(allr.get('alt_max', 0))} m d'altitude.")
        src.append("IGN, RGE ALTI, calcul de l'application")
    rows = soil_ok or []
    if rows:
        depths = [float(r["depth"]) for r in rows if str(r.get("depth", "")).replace(",", ".").replace(".", "", 1).isdigit()]
        def fold(t: str) -> str:                     # lot G98 : « Grumeleuses » et « Grumeleux » comptés ensemble
            if re.fullmatch(r"[A-Z]{1,5}", t.strip()):       # code de texture (« LSA », « AL ») : gardé tel quel
                return t.strip()
            t = re.sub(r"\s+", " ", t.strip().lower())
            t = re.sub(r"euses?$", "eux", t)
            t = re.sub(r"(ées|ée|és)$", "é", t)
            return re.sub(r"(?<=[^s])s$", "", t)
        tex = Counter(fold(x) for r in rows for x in (r.get("tex_top"), r.get("tex_deep")) if x and x.strip())
        wet = [r for r in rows if r.get("rust_cm") or r.get("grey_cm")]
        n = len(rows)                                 # lot G86 : accord au lieu de « sondage(s) »
        s = f"{n} sondage{'s' if n > 1 else ''} à la tarière {'ont été faits' if n > 1 else 'a été fait'}"
        if depths:
            s += f" ; ils atteignent {fr(min(depths))} à {fr(max(depths))} cm"
        if tex:
            s += " ; textures notées : " + ", ".join(f"{t} ({n})" for t, n in tex.most_common(4))
        s += (f" ; des taches d'excès d'eau apparaissent dans {len(wet)} sondage{'s' if len(wet) > 1 else ''}, dès "
              f"{min(int(float(r.get('rust_cm') or r.get('grey_cm'))) for r in wet)} cm" if wet else " ; aucune tache d'excès d'eau notée")
        txt.append(s + ".")
        src.append("sondages de la visite de terrain, tels qu'écrits par l'observateur")
    # lot G84 : la rubrique 2.3 imprime déjà le tableau du BRGM ; la phrase n'est gardée que s'il n'y a rien d'autre à dire
    if geo_txt and (not txt or not geologie.get("table_printed", True)):
        txt, src = geo_txt + txt, geo_src + src
    if not txt:
        return {}
    return {"2.3-1": (" ".join(txt), " ; ".join(src) + " ; l'application décrit ces données sans classer les sols")}


def flora(flora_ok: list[dict] | None, n_units: int) -> dict[str, tuple[str, str]]:
    rows = flora_ok or []
    if not rows:
        return {}
    by = Counter()
    name = {}
    seen = set()                                    # lot G166 : ordre du relevé, pas celui d'un ensemble (il changeait à chaque production)
    for r in rows:
        ref = r.get("ref") or r["species"]
        name.setdefault(ref, r["species"])
        if (r["unit"], ref) not in seen:
            seen.add((r["unit"], ref))
            by[ref] += 1
    # lot G86 : noms français (le latin est dans le tableau), seulement les espèces vues dans plusieurs unités
    common = [name[ref] for ref, n in by.most_common() if n > 1][:10]
    return {"2.4-1": (f"{len(by)} espèces ont été notées lors de la visite de terrain"
                      + (". Présentes dans plusieurs unités : " + ", ".join(x[0].lower() + x[1:] for x in common) if common and n_units > 1 else "")
                      + ".",
                      "relevés de flore de la visite de terrain, tels qu'écrits par l'observateur ; liste issue des relevés, sans "
                      "interprétation : le module flore est très loin d'être terminé")}


def guide(station_guide: dict | None) -> dict[str, tuple[str, str]]:
    if not station_guide or not station_guide.get("citation"):
        return {}
    if station_guide.get("indicative"):           # lot G77 : guide gardé à titre indicatif (forêt hors de son aire probable)
        why = station_guide.get("indicative_reason", "")
        return {"2.1-2": (f"Guide de stations retenu à titre indicatif seulement : {station_guide['citation']}.",          # lot G89 : le motif détaillé va dans la source
                          "configuration de la forêt (guide chargé dans l'application)" + (f" ; {why}" if why else ""))}
    return {"2.1-2": (f"Guide de stations retenu : {station_guide['citation']}.",
                      "configuration de la forêt (guide chargé dans l'application)")}


def dates(today: datetime.date | None = None) -> dict[str, tuple[str, str]]:
    d = today or datetime.date.today()
    return {"A1-1": (f"Tableau établi le {'1er' if d.day == 1 else d.day} {['janvier', 'février', 'mars', 'avril', 'mai', 'juin', 'juillet', 'août', 'septembre', 'octobre', 'novembre', 'décembre'][d.month - 1]} {d.year}.",
                     "date de production du brouillon")}


def programme(itins: dict | None, units: list[dict], rules_doc: dict | None, checks: dict | None,
              placettes: dict | None = None, wishes: dict | None = None,
              wish_lines: list | None = None, prog_rows: list | None = None, heights: dict | None = None,
              stands: dict | None = None) -> dict[str, tuple[str, str]]:
    """5.1-1 / 5.1-2 (traitement par unité d'après la fiche SRGS choisie et les règles validées) et 5.3-1 (travaux des
    fiches). Lot G52. Rien sans itinéraire saisi ; une valeur que la règle ne donne pas n'est pas écrite."""
    import propositions as pr
    import regions as rg
    if not itins or not rules_doc:
        return {}
    rules = pr.validated(rules_doc)
    wd = rg.words(rules_doc)                          # lot G186 : règles validées (Bourgogne) ou relevées et non relues
    area = {u["code"]: u["area_declared_ha"] for u in units}
    label = {u["code"]: u.get("stand_type_label") or "" for u in units}
    tot = sum(area.values()) or 0
    comp = (placettes or {}).get("units") or {}
    wishes = wishes or {}
    t1, t2, pages, alerts = [], [], set(), []
    hts = {r["unite"]: r for r in (heights or {}).get("unites", [])}
    for code in sorted(itins, key=lambda c: (len(c), c)):
        it = (itins[code].get("itineraire") or "").strip()
        if not it:
            continue
        grp = (itins[code].get("groupe") or "").strip()
        head = f"{code}{' (' + label[code] + ')' if label.get(code) else ''}, {fr(area.get(code, 0), 2)} ha"
        trt = pr.TRAITEMENT.get(it)
        nat = pr.NATURE.get(it) or next((p["nature"] for p in ((checks or {}).get("res") or {}).get("proposals", [])
                                         if p["unit"] == code), None)
        wi = wishes.get(code) or {}
        if not rg.known(it):                          # lot G186 : traitement écrit librement, hors des itinéraires du schéma
            t1.append(f"{head} : {it.rstrip('.')}.")
        elif prog_rows is not None:                   # lot G86 : liste courte, l'objectif et les raisons sont dans l'argumentaire
            t1.append(f"{head} : {trt or 'traitement'} (fiche {rg.fiche(it)} du SRGS).")
        else:
            t1.append(f"{head} : {trt or 'traitement'} selon la fiche {rg.fiche(it)} du SRGS" + (f", par {nat}" if nat else "")
                      + (f" ; objectif : {wi['objective'].strip().rstrip('.')}" if (wi.get("objective") or "").strip() else "") + ".")
        bits = []
        if comp.get(code, {}).get("composition_g"):
            bits.append("essences en place : " + ", ".join(                       # lot G72 : phrases courtes
                f"{sp.lower()} {fr(100 * v)} %" for sp, v in comp[code]["composition_g"].items() if v >= 0.05))
        r, rot, rate, why = pr.timing_for(rules_doc, rules, it, grp)
        if r is not None:
            pages.add(r["page"])
            # rotation : paragraphe « Rotation » des règles de culture (lot G72)
            if rate is not None:
                base = r["values"].get("base")
                bits.append(f"prélèvement d'au plus {fr(rate)} %" + (" du volume" if base == "V" else f" ({base})" if base else "")
                            + (f", {fr(r['values']['premiere_intervention_max_pct'])} % à la première intervention"
                               if r["values"].get("premiere_intervention_max_pct") else ""))
            if r["values"].get("g_objectif_m2_ha"):
                g = r["values"]["g_objectif_m2_ha"].get("feuillus")
                if g:
                    bits.append(f"surface terrière visée de {g[0]} à {g[1]} m²/ha pour les feuillus")
                    gm = ((comp.get(code) or {}).get("g_ha") or {}).get("mean")  # lot G59 : peuplement mesuré face à la cible
                    if gm is not None:
                        bits.append(f"elle est aujourd'hui de {fr(gm, 1)} m²/ha")
        cg = (comp.get(code) or {}).get("categories_g") or {}
        big = sum(v for k, v in cg.items() if k in ("GB", "TGB"))
        if cg:
            bits.append(f"gros et très gros bois : {fr(100 * big)} % de la surface terrière")
        for key, lab in (("cuts", "modalités des coupes"), ("avoid", "précautions")):
            if (wi.get(key) or "").strip():
                bits.append(f"{lab} : {wi[key].strip().rstrip('.')}")
        lr = rules.get("SRGS-F70") if it == "7.0" else None
        if lr:
            pages.add(lr["page"])
            bits.append("aucune intervention sylvicole (moindre intervention)")   # dépassement des 10 % : contrôles du SRGS
        if prog_rows is not None:                     # lot G85 : argumentaire rédigé à la place de la liste
            import argumentaire as ag
            u = next((x for x in units if x["code"] == code), {})
            txt, al, pg = ag.unit_text(code, label.get(code, ""), area.get(code, 0), itins[code], rules_doc, rules,
                                       comp.get(code), hts.get(code), (stands or {}).get(u.get("stand_type_code") or ""),
                                       wi, [r for r in prog_rows if r["unit"] == code], tot)
            t2.append(txt)
            alerts += al
            pages |= pg
        elif bits:
            t2.append(f"{code} : " + " ; ".join(bits) + ".")
    out = {}
    src = (f"itinéraires choisis dans la fiche de saisie et règles du {wd['srgs']} {wd['validees']} "
           f"(p. {', '.join(map(str, sorted(pages)))})" if pages else
           "itinéraires choisis dans la fiche de saisie, fiches du SRGS Bourgogne-Franche-Comté 2023 (p. 72-73)"
           if not rules_doc.get("applied") else f"itinéraires choisis dans la fiche de saisie, {wd['srgs']}")
    if t1 and not (t2 and prog_rows is not None):  # lot G99 : la liste répétait l'en-tête de chaque paragraphe d'unité
        out["5.1-1"] = ("\n".join("– " + x for x in t1), src)
    if t2 and prog_rows is not None:
        out["5.1-2"] = ("\n\n".join(t2), src + " ; inventaire par placettes, hauteurs LiDAR, description des types et "
                        "décisions du gestionnaire (fiche de saisie) ; argumentaire rédigé par l'application, sans règle ajoutée")
    elif t2:
        out["5.1-2"] = ("\n".join("– " + x for x in t2), src)
    from seuils_psg import PSG_SEUIL                 # lot G182 : note du rédacteur, jamais dans le texte du PSG
    if tot and tot < PSG_SEUIL["volontaire_min_ha"]:
        alerts.append(f"Forêt de {fr(tot, 2)} ha : le CNPF prévoit un {PSG_SEUIL['volontaire_source']} ; en dessous, vérifier auprès du "
                      f"CNPF que ce PSG pourra être agréé (un CBPS ou un RTG est peut-être plus adapté) ; source : "
                      f"{PSG_SEUIL['source']}.")
    if alerts:
        out["_alertes"] = ("\n".join(alerts), "")
    rem = ((checks or {}).get("wk") or {}).get("reminders") or []
    dated = {r.get("unit") for r in (prog_rows or []) if r.get("work")}   # lot G98 : rappel inutile si les travaux sont datés
    w = [f"{', '.join(us)} (fiche {rg.fiche(x['itineraire'])}, p. {x['page']}) : " + " ; ".join(x["travaux"]) for x in rem
         if x.get("travaux") for us in [[u for u in x["units"] if u not in dated]] if us]
    def when(r: dict) -> str:                       # lot G60 : lignes structurées, décrites sans interprétation
        n, ev = (r.get("years") or "").strip(), (r.get("every") or "").strip()
        t = (f"en {r['start']}" if (r.get("start") or "").strip() else
             "l'année de chaque coupe" if (r.get("after_cut") or "").strip() == "0" else
             f"{r['after_cut']} an{'s' if r['after_cut'] != '1' else ''} après chaque coupe" if (r.get("after_cut") or "").strip() else
             "(date non précisée)")
        return t + (f", pendant {n} ans" if n and n != "1" else "") + (f", puis tous les {ev} ans" if ev else "")
    # lot G90 : un souhait déjà inscrit au tableau 5.2 (même unité, même nature) n'est pas répété en 5.3
    import travaux_doublons as td
    in_52 = {(r.get("unit"), td.words(r.get("work") or "")) for r in (prog_rows or []) if r.get("work")}
    ww = [f"{r['unit']} : {r['nature'].strip()[0].lower() + r['nature'].strip()[1:]} {when(r)}"
          for r in sorted(wish_lines or [], key=lambda r: (len(r["unit"]), r["unit"])) if r.get("kind") == "travaux"
          and not any(u == r["unit"] and ws and (ws <= td.words(r["nature"]) or td.words(r["nature"]) <= ws)
                      for u, ws in in_52)]
    if prog_rows is not None and ww:     # lot G98 : les souhaits ne s'impriment pas (Loumaye, 13/12) : notes du rédacteur
        out["_souhaits"] = ("\n".join(ww), "")
        ww = []
    if w or ww:
        out["5.3-1"] = (("Travaux prévus par les fiches du SRGS pour les itinéraires choisis, à dater lors des visites :\n"
                         + "\n".join("– " + x for x in w) if w else "")
                        + (("\n" if w else "") + "Autres travaux retenus :\n" + "\n".join("– " + x for x in ww) if ww else "")
                        + "\nAucune desserte, aucun fossé ni aucun aménagement cynégétique n'est prévu dans la fiche de saisie.",
                        f"règles de travaux du {wd['srgs']} {wd['validees']}"
                        + (" ; travaux décidés par le gestionnaire (fiche de saisie)" if ww else ""))
    return out



def area_gap(recon: dict, area: float) -> dict[str, tuple[str, str]]:
    """4.4-1 (lot G53) : explication de l'écart entre la surface de la forêt et celle des unités, quand toutes les unités
    sont dessinées dans l'application (seule cause écrite dans les données)."""
    units = recon.get("units") or []
    tot_mu = sum(u["area_declared_ha"] for u in units)
    if not units or abs(tot_mu - area) < 0.00005 or not all(u.get("geometry_status") == "dessin_utilisateur" for u in units):
        return {}
    cad = recon.get("cadastral") or []
    parts = []
    with_cont = [f"{c['section']} {c['number']}".strip() for c in cad if c.get("area_cadastral_m2")]
    drawn = [str(c["number"]) for c in cad if not c.get("area_cadastral_m2") and c.get("area_drawn_m2")]
    if with_cont:
        parts.append("les contenances cadastrales de " + ", ".join(with_cont))
    if drawn:
        parts.append("la surface dessinée de " + ", ".join(drawn))
    dv = abs(tot_mu - area)
    return {"4.4-1": (                                   # lot G84 : une phrase ; le détail du calcul va dans les sources
        f"Surfaces des types mesurées sur le plan des unités ({fr(tot_mu, 2)} ha) ; surfaces cadastrales en annexe 1 "
        f"({fr(area, 4)} ha).",
        "contours des unités dessinés dans l'application ; la surface de la forêt additionne " + " et ".join(parts or ["les "
        "surfaces déclarées"]) + f" ; écart de {fr(dv, 4)} ha ({fr(dv * 10000)} m², {fr(100 * dv / area, 1)} %) dû à cette "
        "différence de mesure ; l'annexe 1 garde les surfaces déclarées")}


COG_DIR = ("data", "reference", "insee-cog-2025")      # Code officiel géographique INSEE 2025 (hors Git)


def cantons(recon: dict, cog_dir: str | None) -> dict[str, str]:
    """Lot G94 : {nom de commune : « canton de X »} pour le tableau de 1.3 ; {} si une commune manque."""
    p = canton(recon, cog_dir)
    if not p:
        return {}
    txt = p["1.3-1"][0]
    pairs = re.findall(r"([^–\n]+?), ((?:canton|canton-ville) de [^\n.]+)", txt.replace("Commune de ", ""))
    return {a.strip(): b.strip() for a, b in pairs}


def canton(recon: dict, cog_dir: str | None) -> dict[str, tuple[str, str]]:
    """1.3-1 (lot G53b) : canton de chaque commune, lu dans le Code officiel géographique de l'INSEE (communes et cantons).
    Commune absente ou rattachée à aucun canton : pas de proposition."""
    import csv
    import os
    if not cog_dir or not os.path.isdir(cog_dir):
        return {}
    try:
        com = {r["COM"]: r for r in csv.DictReader(open(os.path.join(cog_dir, "v_commune_2025.csv"), encoding="utf-8"))
               if r["TYPECOM"] == "COM"}
        can = {r["CAN"]: r for r in csv.DictReader(open(os.path.join(cog_dir, "v_canton_2025.csv"), encoding="utf-8"))}
    except (OSError, KeyError):
        return {}
    codes = sorted({c["insee_code"] for c in recon.get("cadastral", []) if c.get("insee_code")})
    parts = []
    for code in codes:
        c = com.get(code)
        k = can.get((c or {}).get("CAN") or "")
        if not c or not k:
            return {}
        kind = "canton" if k.get("TYPECT") == "C" else "canton-ville" if k.get("TYPECT") == "V" else "canton"
        parts.append(f"{c['LIBELLE']}, {kind} de {k['LIBELLE']}")          # lot G86 : sans les codes INSEE
    if not parts:
        return {}
    return {"1.3-1": (("Commune de " if len(parts) == 1 else "Communes et cantons :\n– ")
                      + "\n– ".join(parts) + ("." if len(parts) == 1 else ""),
                      "INSEE, Code officiel géographique 2025 (v_commune_2025.csv, v_canton_2025.csv)")}


def _rg():
    import regions
    return regions


def essences(units: list[dict], placettes: dict | None, itins: dict | None, ser: str = "",
             wishes: dict | None = None, guide_loaded: bool = False,
             regional: bool = True) -> dict[str, tuple[str, str]]:
    """5.5 sans guide de stations chargé (lot G56), ou guide chargé mais aucune station encore attribuée (lot G74) : garder les essences en place. Règle écrite : essence objectif =
    l'essence qui a la plus grande part de la surface terrière des placettes de l'unité ; accompagnement = les autres
    essences d'au moins 5 % (même seuil d'affichage que la composition de la rubrique 4.3). La station n'est pas déterminée.
    Clé « 5.5-auto » (pas une question de la fiche) ; rien sans placette."""
    comp = ((placettes or {}).get("units") or {})
    lines = []
    for u in units:
        c = comp.get(u["code"], {}).get("composition_g") or {}
        wi = (wishes or {}).get(u["code"]) or {}
        lst = lambda t: ", ".join(x.strip() for x in re.split(r"[;,]", t or "") if x.strip()).rstrip(".")  # noqa: E731
        fav, intro = lst(wi.get("favour")), lst(wi.get("introduce"))
        if not c and not (fav or intro):
            continue
        it = ((itins or {}).get(u["code"]) or {}).get("itineraire", "")
        if fav:                                    # lot G59 : essences décidées par le gestionnaire
            head = f"{u['code']} : essences à favoriser {fav.lower()}"     # lot G91 : composition déjà en 4.3
        elif c:
            sp = sorted(c.items(), key=lambda kv: (-kv[1], kv[0]))   # lot G170 : ex aequo par nom
            main, rest = sp[0], [x for x in sp[1:] if x[1] >= 0.05]
            head = (f"{u['code']} : essence objectif {main[0].lower()} ({fr(100 * main[1])} % de la surface terrière des "
                    "placettes)" + (", accompagnée " + ("d'" if rest[0][0][:1].lower() in "aâeéèêiîoôuû" else "de ")
                    + ", ".join(f"{s.lower()} ({fr(100 * v)} %)" for s, v in rest) if rest else ""))
        else:
            head = f"{u['code']} : essences en place non mesurées"
        lines.append(head + (f" ; essences à introduire (plantation ou enrichissement) : {intro.lower()}" if intro else "")
                     + (f" ; traitement retenu : {it.rstrip('.')}" if it and (not regional or not _rg().known(it)) else   # lot G185 : pas de fiche
                        f" ; renouvellement selon la fiche {_rg().fiche(it)} du SRGS" if it and it != "7.0" else
                        " ; pas d'intervention prévue (fiche 7.0)" if it == "7.0" else "") + ".")
    if not lines:
        return {}
    miss = [u["code"] for u in units if u["code"] not in comp and not ((wishes or {}).get(u["code"]) or {}).get("favour")]
    used_w = any(((wishes or {}).get(u["code"]) or {}).get(k) for u in units for k in ("favour", "introduce"))
    return {"5.5-auto": (                         # lot G84 : le PSG dit ce qui est choisi ; la méthode va dans les sources
        ("Choix des essences d'après les essences en place et les décisions du gestionnaire :\n" if used_w else
         "Choix des essences : garder les essences en place :\n")
        + "\n".join("– " + x for x in lines)
        + (f"\nUnités sans placette, non traitées : {', '.join(miss)}." if miss else ""),
        ("aucune unité stationnelle encore attribuée (guide de stations chargé)" if guide_loaded else
         "aucun guide de stations chargé pour cette forêt" + (f" (sylvoécorégion {ser})" if ser else ""))
        + " : l'application ne détermine pas la station ; "
        "placettes relevées au téléphone (composition en surface terrière) et itinéraires choisis ; règle de l'application : "
        "essence objectif = essence principale en place" + (" ; essences décidées par le gestionnaire (fiche de saisie)" if used_w else ""))}


def guide_absent(ser: str, present: list[str] | None = None) -> dict[str, tuple[str, str]]:
    """2.1-2 quand aucun guide de stations n'est chargé (lot G56) : le dire, avec les documents présents non exploités."""
    t = ("Aucun guide de stations n'est retenu : l'application n'en a pas de chargé pour cette forêt"
         + (f" (sylvoécorégion {ser})" if ser else "") + ".")
    if present:
        t += " Document présent mais non encore exploité par l'application : " + " ; ".join(present) + "."
    return {"2.1-2": (t, "guides de stations chargés dans l'application (configuration de la forêt)")}
