#!/usr/bin/env python3
"""Propositions de coupes et contrôles d'après les règles du SRGS (lot PSG-G8).

Seules les règles au statut « validated » (validées par le propriétaire) sont appliquées ; une règle « candidate » ne
produit ni proposition ni alerte. Une donnée manquante rend le calcul NON_EVALUABLE avec son motif ; rien n'est inventé.

Entrées par unité de gestion (feuille « Itinéraires » de la fiche de saisie) : classe SRGS du peuplement actuel,
itinéraire choisi (numéro de fiche), groupe d'essences (pour les rotations de la futaie régulière), année de la dernière
coupe, tiges d'avenir par hectare, surface terrière (m²/ha).

Choix de calcul (décrit dans le PSG) : chaque passage est placé « au plus tôt », dès que la rotation minimale de la fiche
est atteinte ; la fenêtre [rotation minimale, rotation maximale] est donnée avec chaque passage.

Travaux (lot PSG-G8h) : rappel des travaux de la fiche, visites diagnostic à inscrire au programme, renouvellement après une
coupe rase ou définitive, travaux « à préciser par le rédacteur ». Les natures de coupes et de travaux sont du texte libre :
elles sont reconnues par des mots (listes ci-dessous), et chaque alerte cite les mots cherchés.
"""
from __future__ import annotations

import json
import re
import unicodedata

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
    "3.1": "coupe jardinatoire", "6.2": "coupe de balivage ou d'amélioration", "6.5": "coupe de taillis (rase ou furetage)",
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
CLASSES = ["FRE", "PEU", "FIR", "MFT", "TAS/TAF", "ACC", "TNU"]
TIMING_KINDS = ("thinning", "irregular_conversion", "irregular", "conversion_prep", "tsf", "mft", "coppice_selection", "coppice")
# Renvois « voir fiche … » qui ne donnent pas de passages périodiques au peuplement en place (intitulé de la fiche d'origine)
SEQUENCES = {
    "transformation": "récolte par coupe rase puis renouvellement par plantation ou semis artificiel",
    "populiculture": "récolte du peuplement en place par coupe rase puis plantation de peupliers",
    "conversion par régénération naturelle": "coupes de conversion (régénération), progressives, par bandes ou unique",
}
# Mots reconnus dans les natures saisies (texte libre), sans accent ni majuscule
VISIT_WORDS = ("visite", "diagnostic")
RENEWAL_WORDS = ("plantation", "reboisement", "regarni", "semis", "regeneration", "enrichissement", "reconstitution")
FINAL_CUT_WORDS = ("rase", "definitive", "unique")   # annexe 8, p. 2 : « coupe unique (rase) », « coupe définitive »
IRREGULAR_WORDS = ("irreguli", "irregularis", "jardin")           # « futaie irrégulière », « irrégularisation », « jardinatoire »
RENEWAL_CUT_WORDS = FINAL_CUT_WORDS + ("regeneration", "ensemencement", "secondaire", "transformation")   # lot G65
FIRST_RE = re.compile(r"\b(1re|1ere|1er|premiere|premier)\b")   # « 1re intervention », « première éclaircie »…
# Lot G177 : coupes de régénération naturelle de la fiche 1.1 (tableau p. 76) : mot reconnu, clé de la règle SRGS-F11, libellé
REGEN_STEPS = (("ensemencement", "ensemencement", "d'ensemencement"), ("secondaire", "secondaires", "secondaire"),
               ("definitive", "definitive", "définitive"))


def load_rules(path: str) -> dict:
    return json.load(open(path, encoding="utf-8"))


def validated(doc: dict) -> dict[str, dict]:
    return {r["id"]: r for r in doc.get("rules", []) if r.get("status") == "validated"}


def by_role(rules: dict[str, dict], rid: str, role: str) -> dict | None:
    """Lot G186 : la règle qui tient un rôle dans le moteur. En Bourgogne-Franche-Comté, elle est connue par son numéro
    (« SRGS-F12r ») ; dans le lot d'une autre région, par son champ « role »."""
    return rules.get(rid) or next((r for r in rules.values() if r.get("role") == role), None)


def num(x) -> float | None:
    if x is None:
        return None
    s = str(x).replace(" ", "").replace(" ", "").replace(",", ".").rstrip("%")
    try:
        return float(s)
    except ValueError:
        return None


LAST_MAX_RE = re.compile(r"^(?:≤|<=)\s*(\d{4})$|^(\d{4})\s+au plus tard$|^au plus tard(?:\s+en)?\s+(\d{4})$")


def last_cuts(x) -> list[tuple[str, int]]:
    """Lot G178 : « grumes 1980 ; chauffage 2024 » → [(« grumes », 1980), (« chauffage », 2024)]. Au moins deux coupes, chacune
    avec UNE année et un nom, séparées par « ; », « , » ou « et » ; sinon liste vide (la case se lit alors comme avant)."""
    out = []
    for part in re.split(r"\s*[;,]\s*|\s+et\s+", re.sub(r"\s+", " ", str(x or "")).strip()):
        years = re.findall(r"(?<!\d)(\d{4})(?!\d)", part)
        name = re.sub(r"\s+", " ", re.sub(r"\d{4}|[():]|\ben\b", " ", part)).strip()
        if len(years) != 1 or not 1800 <= int(years[0]) <= 2200 or not re.search(r"[^\W\d_]{3}", name):
            return []
        out.append((name, int(years[0])))
    return out if len(out) >= 2 else []


def last_cut(x) -> tuple[int | None, str]:
    """Année de la dernière coupe saisie : (année, « exact ») ; (année, « max ») pour une borne (« 2015 au plus tard », « ≤ 2015 ») ;
    (None, « never ») pour « jamais » ou « aucune » ; (None, « bad ») si illisible ; (None, « ») si vide ; lot G178 : (année la
    plus récente, « multi ») pour plusieurs coupes de natures différentes (« grumes 1980 ; chauffage 2024 »)."""
    s = re.sub(r"\s+", " ", plain(x or "")).strip()
    if not s:
        return None, ""
    if s.split()[0] in ("jamais", "aucune"):
        return None, "never"
    m = LAST_MAX_RE.match(s)
    if m:
        return int(next(g for g in m.groups() if g)), "max"
    v = num(s)
    if v is not None and v == int(v) and 1800 <= v <= 2200:
        return int(v), "exact"
    several = last_cuts(x)
    return (max(y for _, y in several), "multi") if several else (None, "bad")


def _several(x) -> str:
    return ", ".join(f"{n} {y}" for n, y in last_cuts(x))


AT_LEAST_RE = re.compile(r"^(?:au moins|≥|>=)\s*(\d+(?:[.,]\d+)?)$|^(\d+(?:[.,]\d+)?)\s+au moins$")


def at_least(x) -> tuple[float | None, bool]:
    """Nombre saisi (valeur, False), ou borne basse « au moins 30 », « ≥ 30 », « 30 au moins » (valeur, True) ; « /ha » toléré."""
    s = re.sub(r"\s*(?:tiges?)?\s*/\s*ha$", "", re.sub(r"\s+", " ", plain(x or "")).strip())
    m = AT_LEAST_RE.match(s)
    if m:
        return num(next(g for g in m.groups() if g)), True
    return num(s), False


def plain(text: str) -> str:
    """Minuscules sans accents, pour reconnaître un mot dans une nature saisie."""
    return "".join(c for c in unicodedata.normalize("NFD", str(text).lower()) if unicodedata.category(c) != "Mn")


def referral(doc: dict, itin: str, table: str = "regles") -> dict:
    """Renvoi validé de la fiche vers d'autres fiches, ou {}. Tables : « regles » (toutes les règles de la fiche citée),
    « coupes » (une famille de coupes seulement), « travaux » (renouvellement et travaux seulement)."""
    rv = doc.get("renvois") or {}
    return ((rv.get(table) or {}).get(itin) or {}) if rv.get("status") == "validated" else {}


def cited_for_cuts(doc: dict, itin: str) -> list[str]:
    """Fiches dont l'itinéraire suit les règles de coupe périodique : renvoi entier, ou renvoi limité aux éclaircies."""
    part = referral(doc, itin, "coupes")
    return list(referral(doc, itin).get("fiches") or []) + (list(part.get("fiches") or []) if part.get("passages") else [])


def _rule_for(rules: dict[str, dict], itin: str | list[str], kinds: tuple[str, ...], group: str = "") -> dict | None:
    """Règle validée de l'itinéraire (ou, à défaut, de la première fiche citée qui en a une) ; si plusieurs (feuillus,
    résineux), celle dont les rotations citent le groupe d'essences."""
    for i in ([itin] if isinstance(itin, str) else itin):
        found = [r for r in rules.values() if r["kind"] in kinds and i in (r["applies_to"].get("itineraire") or [])]
        for r in found:
            rot = r["values"].get("rotation_ans")
            if group and isinstance(rot, dict) and group in rot:
                return r
        if found:
            return found[0]
    return None


def timing_rule(rules: dict[str, dict], itin: str | list[str], group: str) -> tuple[dict | None, list | None, float | None, str]:
    """(règle, [rotation min, max], prélèvement maximal %, motif si non évaluable). itin : la fiche, puis celles qu'elle cite."""
    r = _rule_for(rules, itin, TIMING_KINDS, group)
    if r is None:
        itin = itin if isinstance(itin, str) else itin[0]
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
    if rate is None and "suivantes_max_pct" in v:                    # fiche 5.3 : interventions suivant la première (p. 90)
        return v["suivantes_max_pct"], bool(v.get("suivantes_strict")), v.get("base", "")
    return rate, False, v.get("base", "")


def _alternatives(v: dict) -> list[tuple[float, bool, str]]:
    """Limites propres à la 1re intervention (« ≤ 45 % », p. 77 ; « jusqu'à 50 % », p. 90) ou aux coupes avec cloisonnements
    (« < 50 % », p. 89) : [(pct, strict, cas)]. Celles qui portent sur le seul taillis (fiches 4.1 et 4.2) n'y sont pas."""
    out = []
    if "premiere_intervention_max_pct" in v:
        out.append((v["premiere_intervention_max_pct"], False, "1re intervention"))
    if "avec_cloisonnements_max_pct" in v:
        out.append((v["avec_cloisonnements_max_pct"], bool(v.get("avec_cloisonnements_strict")), "avec cloisonnements"))
    return out


def cut_limit(r: dict, label: str) -> tuple[float | None, bool, str, list[tuple[float, bool, str]]]:
    """Limite applicable à une coupe saisie, d'après sa nature (texte libre) : (pct, strict, cas, autres limites de la règle).
    « 1re », « 1ère », « première »… : limite de la 1re intervention ; « cloisonnement » : limite avec cloisonnements."""
    rate, strict, _ = _rate(r["values"])
    alts = _alternatives(r["values"])
    t = plain(label)
    for pct, st, case in alts:
        if (case == "1re intervention" and FIRST_RE.search(t)) or (case == "avec cloisonnements" and "cloisonnement" in t):
            return pct, st, case, []
    return rate, strict, "", alts


def _within(val: float, pct: float, strict: bool) -> bool:
    return val < pct if strict else val <= pct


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
    if itin in ("8.1", "8.2"):                  # une seule colonne « vocation mixte » dans la matrice
        itin = "8.1/8.2"
    return (m.get("itineraries", {}).get(cls) or {}).get(itin, "non prévu par la matrice pour cette classe")


def matrix_choices(doc: dict, cls: str, exclude: str = "") -> str:
    """Itinéraires « conseillé » ou « possible » de la matrice validée pour une classe (texte, vide si rien)."""
    m = doc.get("matrix") or {}
    opts = (m.get("itineraries", {}).get(cls) or {}) if m.get("status") == "validated" else {}
    return ", ".join(f"{k} {TRAITEMENT.get(k, '')} ({v})" for k, v in opts.items()
                     if v in ("conseillé", "possible") and not k.startswith("(") and k != exclude)


def same_treatment(doc: dict, cls: str, itin: str) -> str:
    """Lot G177 : suite d'une alerte « non prévu par la matrice » : la fiche du même traitement pour la classe saisie (les
    fiches sont numérotées par classe : 6.1 et 1.2 sont toutes deux « (re)boisement et transformation »), sinon les
    itinéraires conseillés ou possibles de la classe."""
    m = doc.get("matrix") or {}
    opts = (m.get("itineraries", {}).get(cls) or {}) if m.get("status") == "validated" else {}
    tr = TRAITEMENT.get(itin)
    twin = [k for k in opts if tr and TRAITEMENT.get(k) == tr and not k.startswith("(")]
    if twin:
        return f" ; pour la classe {cls}, le même traitement ({tr}) est la fiche {' ou '.join(twin)}"
    good = matrix_choices(doc, cls)
    return f" ; itinéraires de la matrice pour la classe {cls} : {good}" if good else ""


def regen_rule(doc: dict, rules: dict[str, dict], itin: str) -> dict | None:
    """Lot G177 : règle validée des coupes de régénération naturelle (fiche 1.1, p. 76) si l'itinéraire est cette fiche ou y
    renvoie pour ses coupes de régénération (2.3, 4.1, 5.1, 6.2) ; un renvoi limité aux éclaircies (3.2) ne compte pas."""
    part = referral(doc, itin, "coupes")
    fiches = {itin, *(referral(doc, itin).get("fiches") or []), *([] if part.get("passages") else part.get("fiches") or [])}
    return next((r for r in rules.values() if r["kind"] == "regeneration_cuts"
                 and fiches & set(r["applies_to"].get("itineraire") or [])), None)


def regen_step(label: str) -> tuple[str, str] | None:
    """(clé de la règle SRGS-F11, libellé) si la nature saisie nomme une coupe progressive de régénération."""
    t = plain(label)
    return next(((key, name) for word, key, name in REGEN_STEPS if word in t), None)


def keeps_reserves(p: dict) -> bool:
    """Lot G179 : la justification de l'itinéraire dit que des arbres sont gardés en réserves (« réserves », « sur-réserves »)."""
    return "reserve" in plain((p or {}).get("justif") or "")


def timing_for(doc: dict, rules: dict[str, dict], itin: str, group: str) -> tuple[dict | None, list | None, float | None, str]:
    """Comme timing_rule, en suivant un renvoi validé vers une autre fiche. Motif « sequence » : l'itinéraire (transformation,
    populiculture…) ne donne pas de passages périodiques au peuplement en place."""
    if referral(doc, itin).get("objet") in SEQUENCES or _rule_for(rules, itin, ("poplar",)):
        return None, None, None, "sequence"
    return timing_rule(rules, [itin] + cited_for_cuts(doc, itin), group)


def _why(doc: dict, itin: str, why: str) -> str:
    """Lot G186 : motif « non évaluable » dans une région dont les règles sont relevées et non validées ; un traitement écrit
    librement y est dit tel."""
    if not why or why == "sequence" or not doc.get("applied"):
        return why
    if itin not in (doc.get("itineraires") or []):
        return (f"« {itin} » est un traitement écrit librement : il ne correspond à aucun itinéraire relevé dans le schéma, "
                "aucune règle de rotation n'est donc contrôlée ; choisir un itinéraire de la liste pour que les coupes le soient")
    return why.replace("aucune règle validée de rotation", "aucune règle de rotation relevée dans le schéma")


def _ha(x: float) -> str:
    return f"{x:.2f}".replace(".", ",")


def propose(plan: dict[str, dict], doc: dict, start: int, end: int, areas: dict[str, float] | None = None,
            rotations: dict[str, str] | None = None, first_planned: dict[str, int] | None = None,
            regen_planned: dict[str, tuple[int, str]] | None = None) -> dict:
    """plan : {unité : {classe, itineraire, groupe, derniere_coupe, tiges_avenir, g}} ; areas : surface (ha) de TOUTES les unités.
    Lot G177 : rotations = {unité : rotation souhaitée par le gestionnaire, en années} (elle espace les passages proposés si
    elle est dans la fourchette de la fiche) ; first_planned = {unité : année} des unités dont la première coupe du programme
    est annoncée comme une 1re intervention (la « dernière coupe » saisie n'est alors pas une coupe de même nature)."""
    rules = validated(doc)
    out = {"n_rules_validated": len(rules), "proposals": [], "alerts": [], "non_evaluable": [], "choices": [], "notes": []}
    if not rules:
        out["non_evaluable"].append(("*", "aucune règle du SRGS n'est encore validée par le propriétaire"))
        return out
    for unit, p in plan.items():
        itin = (p.get("itineraire") or "").strip()
        cls = (p.get("classe") or "").strip().upper()
        if not itin:
            good = matrix_choices(doc, cls)
            if good:
                out["choices"].append((unit, good))
            continue
        op = matrix_opinion(doc, cls, itin)
        if op and op not in ("conseillé", "possible"):
            out["alerts"].append((unit, f"itinéraire {itin} pour la classe {cls or '?'} : {op}"
                                        + (same_treatment(doc, cls, itin) if cls and op.startswith("non prévu") else ""), "SRGS-M", "72-73"))
        g = num(p.get("g"))
        ta, ta_min = at_least(p.get("tiges_avenir"))
        tas = f"{'au moins ' if ta_min else ''}{ta:g}" if ta is not None else "?"
        gs = f"{g:g}" if g is not None else "?"
        for rid, cond, msg in (
            ("SRGS-G03", g is not None and g <= rules.get("SRGS-G03", {}).get("values", {}).get("g_futaie_max_m2_ha", -1),
             f"G saisi {gs} m²/ha ≤ 5 : peuplement ruiné si c'est le G de la futaie ; préciser les méthodes de régénération"),
            ("SRGS-G04", g is not None and "SRGS-G04" in rules
             and rules["SRGS-G04"]["values"]["g_qualite_m2_ha"][0] < g <= rules["SRGS-G04"]["values"]["g_qualite_m2_ha"][1],
             f"G saisi {gs} m²/ha entre 5 et 10 : peuplement améliorable si c'est le capital de qualité ; prélèvements inférieurs à 10 %"),
            ("SRGS-G02", g is not None and "SRGS-G02" in rules and itin in rules["SRGS-G02"]["applies_to"]["itineraire"]
             and g > rules["SRGS-G02"]["values"]["g_qualite_max_m2_ha"],
             f"transformation (itinéraire {itin}) impossible au-delà de 10 m²/ha de capital de qualité (G saisi {gs})"
             + (" si le reboisement change d'essence" if itin in rules.get("SRGS-G02", {}).get("values", {}).get(
                 "transformation_si_changement_essence", []) else "") + ", sauf cas particulier argumenté"),
        ):
            if rid in rules and cond:
                out["alerts"].append((unit, msg, rid, str(rules[rid]["page"])))
        g02 = rules.get("SRGS-G02")                  # lot G177 : condition de la transformation non vérifiable sans donnée
        if g02 and g is None and itin in g02["applies_to"]["itineraire"] and referral(doc, itin).get("objet") == "transformation":
            poor = rules.get("SRGS-F52", {}).get("values", {}).get("tiges_avenir_max_ha")
            if not (poor is not None and ta is not None and not ta_min and ta < poor):
                out["non_evaluable"].append((unit, f"surface terrière des arbres de qualité non saisie : la transformation (itinéraire "
                                                   f"{itin}) n'est possible que dans un peuplement pauvre, jusqu'à "
                                                   f"{g02['values']['g_qualite_max_m2_ha']:g} m²/ha de capital de qualité"
                                                   + (f" ou moins de {poor:g} tiges d'avenir/ha" if poor is not None else "")
                                                   + f" (SRGS-G02, p. {g02['page']}) ; saisir cette surface terrière, même nulle, "
                                                   "ou le nombre de tiges d'avenir"))
        tr = _rule_for(rules, itin, ("conversion_prep", "mft_capital", "transformation_condition"))
        if tr:
            v = tr["values"]
            if "tiges_avenir_min_ha" in v or "ou_tiges_avenir_min_ha" in v:
                mn = v.get("tiges_avenir_min_ha", v.get("ou_tiges_avenir_min_ha"))
                if ta is None:
                    out["non_evaluable"].append((unit, f"tiges d'avenir/ha non saisies (minimum {mn} pour l'itinéraire {itin}, {tr['id']})"))
                elif ta < mn and ta_min:                 # borne basse sous le minimum : rien ne permet de conclure
                    out["non_evaluable"].append((unit, f"{tas} tiges d'avenir/ha saisies : à préciser (minimum {mn} pour l'itinéraire "
                                                       f"{itin}, {tr['id']})"))
                elif ta < mn:
                    out["alerts"].append((unit, f"{ta:g} tiges d'avenir/ha : moins que le minimum de {mn} de l'itinéraire {itin}", tr["id"], str(tr["page"])))
            if "tiges_avenir_max_ha" in v and ta is not None and ta >= v["tiges_avenir_max_ha"]:
                out["alerts"].append((unit, f"{tas} tiges d'avenir/ha : la transformation (5.2) vise les taillis pauvres (moins de "
                                            f"{v['tiges_avenir_max_ha']} tiges d'avenir/ha), de qualité médiocre ou mal adaptés à la station", tr["id"], str(tr["page"])))
        for cy in rules.values():                      # lot G186 : calendrier de l'itinéraire, rappelé sans contrôle (âge inconnu)
            if cy["kind"] == "cycle" and itin in (cy["applies_to"].get("itineraire") or []):
                out["notes"].append((unit, f"{cy['title'].split(' : ')[0]} : {cy['values']['resume']} ; l'application ne relève pas "
                                           "l'âge du peuplement : calendrier à vérifier par le rédacteur", cy["id"], str(cy["page"])))
        if itin == "7.0":
            continue                                   # moindre intervention : aucune coupe à proposer
        ref = referral(doc, itin)
        r, rot, rate, why = timing_for(doc, rules, itin, (p.get("groupe") or "").strip())
        why = _why(doc, itin, why)
        if why == "sequence":                          # pas de passage périodique : la suite d'opérations de la fiche
            pop = _rule_for(rules, itin, ("poplar",))
            if pop:
                age = pop["values"]["recolte_age_le_plus_souvent_ans"]
                out["notes"].append((unit, f"populiculture (fiche {itin}) : éclaircies {pop['values']['eclaircies']} ; récolte par "
                                           f"{pop['values']['recolte']}, le plus souvent entre {age[0]} et {age[1]} ans", pop["id"], str(pop["page"])))
            else:
                out["notes"].append((unit, f"{ref['objet']} (fiche {itin}) : {SEQUENCES[ref['objet']]} ; règles de la fiche "
                                           f"{' ou '.join(ref['fiches'])} ; aucun passage périodique à proposer", "SRGS-R", str(ref["page"])))
            continue
        if why:
            out["non_evaluable"].append((unit, why))
            continue
        last, how = last_cut(p.get("derniere_coupe"))
        started = (regen_planned or {}).get(unit)      # lot G178 : régénération naturelle engagée au programme
        f11 = regen_rule(doc, rules, itin) if started else None
        if f11:
            v = f11["values"]
            out["notes"].append((unit, f"régénération naturelle engagée au programme (coupe {started[1]} en {started[0]}) : plus "
                                       "d'éclaircie à proposer ; suite de la fiche : coupes secondaires puis coupe définitive, "
                                       f"{v['secondaires']['rotation_ans'][0]} à {v['secondaires']['rotation_ans'][1]} ans entre deux "
                                       f"coupes ({v['secondaires']['rotation_conditions_defavorables_ans'][0]} à "
                                       f"{v['secondaires']['rotation_conditions_defavorables_ans'][1]} ans en conditions défavorables)",
                                 f11["id"], str(f11["page"])))
            if keeps_reserves(p):                      # lot G179 : choix écrit du gestionnaire, pas de coupe définitive réclamée
                out["notes"].append((unit, "arbres gardés en réserves d'après la justification saisie : aucune coupe définitive "
                                           "n'est réclamée ; le tableau de la fiche n'excepte de la coupe définitive que "
                                           "d'« éventuelles sur-réserves ou arbres bios » : choix à argumenter dans le PSG",
                                     f11["id"], str(f11["page"])))
            continue
        step, wished = rot[0], num((rotations or {}).get(unit))
        if wished:
            if rot[0] <= wished <= rot[1] and wished == int(wished):
                step = int(wished)
            else:
                out["alerts"].append((unit, f"rotation souhaitée de {wished:g} ans hors de la fourchette de {rot[0]} à {rot[1]} ans de "
                                            f"l'itinéraire {itin} : à justifier dans le PSG, ou à revoir", r["id"], str(r["page"])))
        first = (first_planned or {}).get(unit)
        if first and how in ("exact", "max"):
            out["non_evaluable"].append((unit, f"le programme annonce une 1re intervention en {first} : la coupe de {last} saisie comme "
                                               "dernière coupe n'est donc pas une coupe de même nature (origine du peuplement, par "
                                               "exemple) et ne fixe pas de rotation ; la 1re intervention se date d'après le stade du "
                                               f"peuplement, que l'application ne relève pas ; rotation de {rot[0]}-{rot[1]} ans ensuite ({r['id']})"))
            continue
        if how == "multi":                             # lot G178 : « grumes 1980 ; chauffage 2024 »
            out["non_evaluable"].append((unit, f"dernières coupes de natures différentes ({_several(p.get('derniere_coupe'))}) : la "
                                               "rotation sépare deux coupes de même nature (glossaire du SRGS, annexe 9), aucun retard "
                                               "n'est donc calculé ; la date de la prochaine coupe se juge sur le peuplement, que "
                                               f"l'application ne relève pas ; rotation de {rot[0]}-{rot[1]} ans ensuite ({r['id']})"))
            continue
        if how == "never":
            out["non_evaluable"].append((unit, f"aucune coupe passée (« jamais ») : la 1re intervention se date d'après le stade du "
                                               f"peuplement, que l'application ne relève pas ; rotation de {rot[0]}-{rot[1]} ans ensuite ({r['id']})"))
            continue
        if last is None:
            what = (f"année de la dernière coupe illisible (« {p.get('derniere_coupe')} » ; une année, « 2015 au plus tard » ou « jamais »)"
                    if how == "bad" else "année de la dernière coupe non saisie")
            out["non_evaluable"].append((unit, f"{what} (rotation {rot[0]}-{rot[1]} ans, {r['id']})"))
            continue
        prev, k = last, 0
        while True:
            lo, hi = prev + rot[0], prev + rot[1]
            year = max(lo, start) if k == 0 else prev + step
            if year > end:
                break
            nature = next((NATURE[i] for i in [itin] + cited_for_cuts(doc, itin) if i in NATURE), f"coupe de l'itinéraire {itin}")
            out["proposals"].append({"unit": unit, "year": year, "window": [lo, hi], "late": lo < start and k == 0,
                                     "overdue": hi < start and k == 0,
                                     "nature": nature, "rate_max_pct": rate,
                                     "rate_strict": rate_strict(r),
                                     "rate_alternatives": _alternatives(r["values"]) if k == 0 else [],
                                     "base": _rate(r["values"])[2], "rule": r["id"], "page": r["page"], "itineraire": itin,
                                     "last_max": last if how == "max" and k == 0 else None,
                                     "step_wished": step if step != rot[0] or wished == rot[0] else None})
            prev, k = year, k + 1
    # Moindre intervention : part de la surface (fiche 7.0)
    f70 = rules.get("SRGS-F70")
    low = [u for u, p in plan.items() if (p.get("itineraire") or "").strip() == "7.0"]
    if f70 and low:
        if not areas or any(u not in areas for u in low) or not sum(areas.values()):
            out["non_evaluable"].append((", ".join(low), f"part de la surface en moindre intervention : surface des unités inconnue "
                                                           f"(limite de {f70['values']['surface_max_pct']} %, SRGS-F70)"))
        else:
            got, lim = sum(areas[u] for u in low), f70["values"]["surface_max_pct"]
            share = 100 * got / sum(areas.values())
            txt = f"moindre intervention sur {_ha(got)} ha, soit {share:.1f} % de la surface forestière".replace(".", ",")
            if share > lim + 1e-9:
                out["alerts"].append((", ".join(low), f"{txt} : au-delà de la limite de {lim} % (elle ne s'applique pas en aire de "
                                                       "protection forte ni sous convention de suivi)", "SRGS-F70", str(f70["page"])))
            else:
                out["notes"].append((", ".join(low), f"{txt} (limite : {lim} %)", "SRGS-F70", str(f70["page"])))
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
        r, rot, rate, _ = timing_for(doc, rules, itin, (p.get("groupe") or "").strip()) if itin else (None, None, None, "")
        cs = sorted(cs, key=lambda c: c["year"])
        last, how = last_cut(p.get("derniere_coupe"))
        last = last if how == "exact" else None          # une borne (« au plus tard ») ne donne pas la coupe précédente
        # Rotation = « temps séparant deux coupes de même nature » (glossaire du SRGS, annexe 9) : comparaison par nature.
        prev_by_nature: dict[str, int] = {}
        f11 = regen_rule(doc, rules, itin) if itin else None
        regen: list[tuple[int, str]] = []                 # lot G177 : coupes progressives de régénération (fiche 1.1)
        # lot G177 : coupes de natures différentes trop rapprochées ; pas pour les fiches qui limitent à part futaie et taillis
        apart = bool(r) and any(k in r["values"] for k in ("taillis", "futaie", "premiere_intervention_taillis_max_pct",
                                                           "taillis_rotation_ans", "futaie_prelevement_pct"))
        before, close = None, []
        for c in cs:
            nature = re.sub(r"\s+", " ", c["cut"].strip().lower())
            prev = prev_by_nature.get(nature, int(last) if last is not None else None)
            m = re.search(r"(\d+(?:[.,]\d+)?)\s*%", c.get("rate", ""))
            stepn = regen_step(c["cut"]) if f11 else None
            if stepn:                                     # fourchettes propres à la coupe, pas la limite des éclaircies
                key, name = stepn
                spec, sec = f11["values"].get(key) or {}, f11["values"].get("secondaires") or {}
                rng, rr = spec.get("prelevement_pct"), spec.get("rotation_ans")
                if isinstance(rng, list) and m and not rng[0] <= num(m.group(1)) <= rng[1]:
                    alerts.append((c["row"], f"{unit} {c['year']} : taux {m.group(1)} % hors de la fourchette de {rng[0]} à {rng[1]} % "
                                             f"d'une coupe {name} (coupes de régénération de la fiche 1.1)", f11["id"], str(f11["page"])))
                if regen and isinstance(rr, list):
                    gap, slow = c["year"] - regen[-1][0], sec.get("rotation_conditions_defavorables_ans") or rr
                    if not rr[0] <= gap <= max(rr[1], slow[1]):
                        alerts.append((c["row"], f"{unit} {c['year']} : coupe {name} {gap} an{'s' if gap > 1 else ''} après la coupe de "
                                                 f"régénération de {regen[-1][0]} ; la fiche 1.1 donne {rr[0]} à {rr[1]} ans"
                                                 + (f", {slow[0]} à {slow[1]} ans en conditions défavorables" if slow != rr else ""),
                                       f11["id"], str(f11["page"])))
                regen.append((c["year"], key))
                continue
            lim, strict, case, alts = cut_limit(r, c["cut"]) if r else (None, False, "", [])
            if r and r["values"].get("recolte_par_coupe_rase") and _has(c["cut"], FINAL_CUT_WORDS, whole=True):
                lim = None                                # lot G186 : la récolte finale de l'itinéraire n'est pas une éclaircie
            if lim is not None and m and not _within(num(m.group(1)), lim, strict):
                val, how = num(m.group(1)), f" ({case})" if case else ""
                msg = (f"{unit} {c['year']} : taux {m.group(1)} %, alors que l'itinéraire {itin} demande moins de {lim:g} %{how}" if strict
                       else f"{unit} {c['year']} : taux {m.group(1)} % supérieur au maximum de {lim:g} % de l'itinéraire {itin}{how}")
                for pct, st, alt in alts:
                    if _within(val, pct, st):
                        msg += (f" ; si c'est la 1re intervention, la limite est de {pct:g} % : l'écrire dans la nature de la coupe "
                                "(mots reconnus : 1re, 1ère, première)" if alt == "1re intervention" else
                                f" ; avec cloisonnements, la limite est de moins de {pct:g} % : les citer dans la nature de la coupe")
                if any(w in plain(c["cut"]) for w in RENEWAL_CUT_WORDS):      # lot G65 : l'écart vient de l'itinéraire, pas du taux
                    cls = (p.get("classe") or "").strip().upper()
                    opts = matrix_choices(doc, cls, exclude=itin)
                    msg += (f". « {c['cut'].strip()} » est une coupe de renouvellement : la limite de {lim:g} % est celle des passages "
                            f"périodiques de l'itinéraire {itin}. Si ce renouvellement est voulu, c'est l'itinéraire de l'unité qu'il faut "
                            "revoir (feuille « Itinéraires »)" + (f" ; autres itinéraires de la matrice du SRGS pour la classe {cls} : {opts}" if opts else ""))
                alerts.append((c["row"], msg, r["id"], str(r["page"])))
            if r and rot and prev is not None and c["year"] - prev < rot[0] and "rase" not in c["cut"].lower():
                alerts.append((c["row"], f"{unit} {c['year']} : {c['year'] - prev} ans après la coupe précédente de même nature, "
                                         f"rotation minimale {rot[0]} ans", r["id"], str(r["page"])))
            prev_by_nature[nature] = c["year"]
            final, val = _has(c["cut"], FINAL_CUT_WORDS, whole=True), num(m.group(1)) if m else None
            if (r and rot and lim is not None and not apart and not final and before and val is not None and before[1] is not None
                    and before[2] != nature and c["year"] - before[0] < rot[0] and before[1] + val > max(lim, before[3])):
                close.append((before[4], f"{before[0]} et {c['year']} ({before[1]:g} % + {val:g} %)", max(lim, before[3])))
            if not final:
                before = (c["year"], val, nature, lim if lim is not None else 0, c["row"])
            g01 = rules.get("SRGS-G01")
            if g01 and "rase" in c["cut"].lower() and c.get("cut_ha", 0) > g01["values"]["plafond_un_seul_tenant"]:
                alerts.append((c["row"], f"{unit} {c['year']} : coupe rase de {c['cut_ha']:g} ha, au-delà du plafond de "
                                         f"{g01['values']['plafond_un_seul_tenant']} ha d'un seul tenant", "SRGS-G01", str(g01["page"])))
        if close:
            alerts.append((close[0][0], f"{unit} : coupes de natures différentes plus rapprochées que la rotation minimale de {rot[0]} ans "
                                        f"de l'itinéraire {itin} : {' ; '.join(x for _, x, _ in close)}, pour une limite de "
                                        f"{max(x for _, _, x in close):g} % par passage. Le SRGS compte la rotation entre coupes de même "
                                        "nature (glossaire, annexe 9) : à vérifier, et écrire dans le PSG si ces coupes portent sur "
                                        "des arbres différents", r["id"], str(r["page"])))
        # régénération engagée sans coupe définitive au programme ; lot G179 : sauf réserves écrites en justification
        if regen and regen[-1][1] != "definitive" and not keeps_reserves(p):
            sec = f11["values"].get("secondaires") or {}
            wait = (sec.get("rotation_conditions_defavorables_ans") or sec.get("rotation_ans") or [0, 0])[1]
            row = next(c["row"] for c in cs if c["year"] == regen[-1][0] and regen_step(c["cut"]))
            alerts.append((row, f"{unit} : régénération engagée en {regen[0][0]}, sans coupe définitive au programme après la coupe de "
                                f"{regen[-1][0]} ; la fiche 1.1 place la coupe suivante dans les {wait} ans au plus : l'inscrire, ou "
                                "écrire dans le PSG pourquoi le peuplement reste en l'état", f11["id"], str(f11["page"])))
    return alerts


def irregular_target(itin: str) -> bool:
    """Vrai si l'itinéraire vise la futaie irrégulière (en-têtes de colonne de la matrice, p. 72-73 ; pré-bois 8.2 : fiche 3.1)."""
    return "irrégulière" in TRAITEMENT.get(itin, "") or itin == "8.2"


def check_consistency(rows: list[dict], plan: dict[str, dict], doc: dict) -> list[tuple[str, str, str, str]]:
    """Coupes et travaux saisis sur une unité dont la nature cite la futaie irrégulière, alors que l'itinéraire de l'unité vise
    un autre traitement (matrice validée) : (ligne, message, règle, page). C'est une incohérence à vérifier, pas une règle du SRGS."""
    m = doc.get("matrix") or {}
    if m.get("status") != "validated":
        return []
    out = []
    for r in sorted(rows, key=lambda r: (r["year"], r["unit"])):
        itin = ((plan.get(r["unit"]) or {}).get("itineraire") or "").strip()
        if not itin or itin not in TRAITEMENT or irregular_target(itin) or itin in ("7.0", "9.0"):
            continue
        for kind in ("cut", "work"):
            label = r.get(kind) or ""
            if label and _has(label, IRREGULAR_WORDS):
                out.append((r["row"], f"{r['unit']} {r['year']} : « {label} » cite la futaie irrégulière, alors que l'itinéraire {itin} "
                                      f"vise : {TRAITEMENT[itin]} ; à vérifier (itinéraire de l'unité ou nature saisie)",
                            "SRGS-M", "72-73"))
    return out


def check_coverage(rows: list[dict], plan: dict[str, dict], doc: dict, start: int, end: int,
                   parcel_of: dict[str, str] | None = None, first_planned: dict[str, int] | None = None
                   ) -> tuple[list[tuple[str, str, str, str]], dict[str, tuple[str, list[int], str]]]:
    """Coupes saisies au regard de la rotation MAXIMALE de la fiche de chaque unité : aucune unité ne doit rester plus longtemps
    sans coupe pendant la période du PSG. Toute coupe saisie sur l'unité ou sur sa parcelle forestière compte comme un passage.
    Retourne (alertes [(unité, message, règle, page)], bilan {unité : (fiche, années des coupes, constat)})."""
    rules = validated(doc)
    alerts: list[tuple[str, str, str, str]] = []
    summary: dict[str, tuple[str, list[int], str]] = {}
    if not rules:
        return alerts, summary
    parcel_of = parcel_of or {}
    for unit, p in plan.items():
        itin = (p.get("itineraire") or "").strip()
        if not itin:
            continue
        years = sorted({int(c["year"]) for c in rows if c.get("cut") and c.get("unit") in (unit, parcel_of.get(unit))})
        if itin == "7.0":
            summary[unit] = (itin, years, "moindre intervention : aucune coupe attendue")
            continue
        r, rot, _, why = timing_for(doc, rules, itin, (p.get("groupe") or "").strip())
        why = _why(doc, itin, why)
        if why == "sequence":
            summary[unit] = (itin, years, "suite d'opérations de la fiche : pas de rotation à contrôler")
            continue
        if why or not rot:
            summary[unit] = (itin, years, f"non évaluable : {why}")
            continue
        mx, n0 = rot[1], len(alerts)
        last, how = last_cut(p.get("derniere_coupe"))

        def add(msg: str) -> None:
            alerts.append((unit, msg, r["id"], str(r["page"])))
        opening = unit in (first_planned or {})          # lot G177 : 1re intervention annoncée, rotation sans point de départ
        if how in ("exact", "max") and not opening:
            due, lt = last + mx, f"dernière coupe {'au plus tard en ' if how == 'max' else 'en '}{last}"
            first = years[0] if years else None
            if due < start and (first is None or first > start):
                add(f"rotation maximale de {mx} ans dépassée depuis {due} ({lt}) ; "
                    + (f"première coupe saisie en {first}" if first else "aucune coupe saisie pendant le PSG"))
            elif start <= due <= end and (first is None or first > due):
                add(f"coupe due au plus tard en {due} ({lt}, rotation maximale {mx} ans) ; "
                    + (f"première coupe saisie en {first}" if first else "aucune coupe saisie pendant le PSG"))
        for y1, y2 in zip(years, years[1:]):
            if y2 - y1 > mx:
                add(f"{y2 - y1} ans sans coupe entre {y1} et {y2}, au-delà de la rotation maximale de {mx} ans")
        ended = years and any(_has(c["cut"], FINAL_CUT_WORDS, whole=True) for c in rows if c.get("cut")
                              and c.get("unit") in (unit, parcel_of.get(unit)) and int(c["year"]) == years[-1])
        if years and years[-1] + mx < end and not ended:   # lot G177 : après une coupe rase ou définitive, un peuplement neuf
            add(f"aucune coupe saisie après {years[-1]} : la suivante est due au plus tard en {years[-1] + mx}, avant la fin du PSG ({end})")
        if len(alerts) > n0:
            constat = f"à revoir ({len(alerts) - n0} écart{'s' if len(alerts) - n0 > 1 else ''})"
        elif opening:
            constat = ("aucun écart entre les coupes saisies ; 1re intervention annoncée au programme : début à juger d'après le "
                       "stade du peuplement, pas d'après une rotation")
        elif how == "never" and not years:
            constat = "aucune coupe saisie ; 1re intervention à dater d'après le stade du peuplement"
        elif how == "multi":                           # lot G178
            constat = ("aucun écart entre les coupes saisies ; dernières coupes de natures différentes "
                       f"({_several(p.get('derniere_coupe'))}) : pas de retard calculé")
        elif how not in ("exact", "max", "never"):
            constat = "aucun écart entre les coupes saisies ; dernière coupe inconnue, début non contrôlé"
        else:
            constat = "aucun écart relevé"
        summary[unit] = (itin, years, constat)
    return alerts, summary


def works_rules(doc: dict, wr: dict[str, dict], itin: str) -> list[tuple[dict, str]]:
    """Règles de travaux validées de la fiche, puis des fiches qu'elle cite : [(règle, fiche citée ou "")].
    « Voir fiche A ou fiche B » : la première des deux qui mène à une règle de travaux."""
    out, seen, todo = [], set(), [(itin, "")]
    while todo:
        i, via = todo.pop(0)
        if i in seen:
            continue
        seen.add(i)
        out += [(r, via) for r in wr.values() if i in r["applies_to"]["itineraire"]]
        for fiches in (referral(doc, i, t).get("fiches") for t in ("regles", "travaux")):
            if not fiches:
                continue
            f = next((f for f in fiches if f not in seen and (any(f in r["applies_to"]["itineraire"] for r in wr.values())
                                                               or referral(doc, f) or referral(doc, f, "travaux"))), None)
            if f:
                todo.append((f, f))
    return out


def _has(text: str, words: tuple[str, ...], whole: bool = False) -> bool:
    t = plain(text)
    return any(re.search(rf"\b{w}s?\b", t) if whole else w in t for w in words)


def works(plan: dict[str, dict], rows: list[dict], doc: dict, start: int, end: int, proposals: list[dict] | None = None,
          parcel_of: dict[str, str] | None = None) -> dict:
    """Travaux d'après les fiches du SRGS. rows : lignes valides du programme (coupes et travaux) ; proposals : passages
    proposés par propose() ; parcel_of : {unité : parcelle}, une ligne saisie sur la parcelle valant pour ses unités."""
    rules = validated(doc)
    wr = {i: r for i, r in rules.items() if r["kind"] == "works"}
    out = {"n_rules_validated": len(wr), "n_rules": sum(1 for r in doc.get("rules", []) if r.get("kind") == "works"),
           "reminders": [], "visits": [], "renewals": [], "alerts": [], "non_evaluable": []}
    if not wr:
        return out
    by_unit: dict[str, list[dict]] = {}
    for r in rows:
        by_unit.setdefault(r["unit"], []).append(r)
    f12r = by_role(rules, "SRGS-F12r", "renewal_delay")
    wait = by_role(rules, "", "renewal_wait")           # lot G186 : délai minimal avant de reboiser (hylobe)
    grouped: dict[tuple[str, str, str], list[str]] = {}
    for unit, p in plan.items():
        itin = (p.get("itineraire") or "").strip()
        mine = works_rules(doc, wr, itin) if itin else []
        if not mine:
            continue
        parcel = (parcel_of or {}).get(unit)
        ur = by_unit.get(unit, []) + (by_unit.get(parcel, []) if parcel and parcel != unit else [])
        cuts = sorted((r for r in ur if r.get("cut")), key=lambda r: r["year"])
        wks = sorted((r for r in ur if r.get("work")), key=lambda r: r["year"])
        for r, via in mine:
            grouped.setdefault((r["id"], itin, via), []).append(unit)
        own = next((r for r, via in mine if not via), None)
        if own and own["values"].get("a_preciser_par_le_redacteur") and not wks:
            out["alerts"].append((unit, f"aucun travail au programme, alors que la fiche {itin} demande au rédacteur de préciser "
                                        "les travaux", own["id"], str(own["page"])))
        # Visites diagnostic (futaie irrégulière) et passage à mi-période (taillis sous futaie)
        vis = next((r for r, _ in mine if r["values"].get("visites_diagnostic")), None)
        mid = next((r for r, _ in mine if r["values"].get("passage_mi_periode")), None)
        if vis or mid:
            seq, basis = [(c["year"], re.sub(r"\s+", " ", c["cut"].strip().lower())) for c in cuts], "programme des coupes"
            if not seq and proposals:
                seq, basis = [(x["year"], x["nature"]) for x in proposals if x["unit"] == unit], "passages proposés"
            if not seq:
                out["non_evaluable"].append((unit, f"dates des {'visites diagnostic' if vis else 'passages à mi-période'} : aucune "
                                                   "coupe au programme ni passage proposé pour cette unité"))
            else:
                mids, last = [], {}
                for y, nature in sorted(seq):                     # mi-rotation : entre deux coupes de même nature
                    if nature in last and y > last[nature]:
                        m = (last[nature] + y) / 2
                        mids.append(str(int(m)) if m == int(m) else f"{int(m)}-{int(m) + 1}")
                    last[nature] = y
                rule = vis or mid
                out["visits"].append({"unit": unit, "kind": "visites diagnostic" if vis else "passage à mi-période",
                                      "after": sorted({y for y, _ in seq}) if vis else [], "mid": mids, "basis": basis,
                                      "rule": rule["id"], "page": rule["page"]})
            if vis and not any(_has(w["work"], VISIT_WORDS) for w in wks):
                out["alerts"].append((unit, "aucune visite diagnostic au programme des travaux, alors que la fiche demande de les y "
                                            f"planifier, après chaque coupe et à mi-rotation (mots cherchés : {', '.join(VISIT_WORDS)})",
                                      vis["id"], str(vis["page"])))
        # Renouvellement après une coupe rase ou définitive (futaie régulière : fiches de la règle SRGS-F12r)
        rec = next((r for r, _ in mine if (r["values"].get("reconstitution_obligatoire") or r["values"].get("reconstitution_a_prevoir")) and f12r
                    and set(r["applies_to"]["itineraire"]) & set(f12r["applies_to"]["itineraire"])), None)
        if rec:
            delay = f12r["values"]["delai_renouvellement_ans"]
            for c in cuts:
                if not _has(c["cut"], FINAL_CUT_WORDS, whole=True):
                    continue
                # lot G178 : en régénération naturelle, le renouvellement s'installe AVANT la coupe définitive, dès la
                # première coupe progressive (ensemencement, secondaire) ; les travaux comptent depuis cette coupe
                since = min([x["year"] for x in cuts if regen_step(x["cut"]) and x["year"] <= c["year"]]
                            if (regen_step(c["cut"]) or ("", ""))[0] == "definitive" else [c["year"]])
                found = [w for w in wks if since <= w["year"] <= c["year"] + delay and _has(w["work"], RENEWAL_WORDS)]
                if found:
                    out["renewals"].append({"unit": unit, "cut_year": c["year"], "cut": c["cut"], "work_year": found[0]["year"],
                                            "work": found[0]["work"], "rule": f12r["id"], "page": f12r["page"]})
                    if wait and itin in wait["applies_to"]["itineraire"]:
                        planted = [w for w in found if _has(w["work"], ("plantation", "reboisement", "semis"))]
                        n = wait["values"]["delai_min_hivers"]
                        if planted and planted[0]["year"] - c["year"] < n:
                            gap = planted[0]["year"] - c["year"]
                            out["alerts"].append((unit, f"{planted[0]['work'].lower()} de {planted[0]['year']} (ligne {planted[0]['row']}) "
                                                        f"{gap} an{'s' if gap > 1 else ''} après la {c['cut'].lower()} de {c['year']} : le "
                                                        f"schéma recommande d'observer au moins {n} hivers entre la récolte et la "
                                                        f"reconstitution des résineux ({wait['values'].get('motif', 'risque sanitaire')}) ; "
                                                        "à vérifier d'après les mois prévus, ou à justifier dans le PSG",
                                                  wait["id"], str(wait["page"])))
                else:
                    limit = c["year"] + delay
                    when = f"d'ici {limit}" if limit <= end else f"d'ici la fin du PSG ({end}) ; à prévoir au plus tard en {limit}"
                    out["alerts"].append((unit, f"{c['cut'].lower()} de {c['year']} (ligne {c['row']}) sans travaux de renouvellement "
                                                f"repérés au programme {when} (délai de {delay} ans ; mots cherchés : "
                                                f"{', '.join(RENEWAL_WORDS)})", f12r["id"], str(f12r["page"])))
    for (rid, itin, via), units in grouped.items():
        r = wr[rid]
        v = r["values"]
        out["reminders"].append({"rule": rid, "page": r["page"], "itineraire": itin, "via": via, "units": units,
                                 "travaux": list(v.get("travaux") or []), "recommandes": list(v.get("travaux_recommandes") or []),
                                 "objectif": v.get("objectif", ""), "condition": v.get("condition", ""),
                                 "a_preciser": bool(v.get("a_preciser_par_le_redacteur")),
                                 "reconstitution": bool(v.get("reconstitution_obligatoire")),
                                 **({"a_prevoir": f12r["values"]["delai_renouvellement_ans"]}
                                    if v.get("reconstitution_a_prevoir") and f12r else {}),
                                 "visites": bool(v.get("visites_diagnostic"))})
    return out
