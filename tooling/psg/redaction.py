"""Rédaction des réponses des rubriques pour le brouillon du PSG (lot G49, demande de François du 12/12/2026).

Trois modes par réponse, choisis dans l'écran Rubriques et gardés dans la fiche (feuille « Saisie », colonnes E et F) :
- « automatique » (par défaut) : l'application met la réponse en forme, sans rien ajouter qui n'y soit pas : phrases
  commençant par une majuscule et finies par un point, espaces de la typographie française, tirets et retours à la ligne
  transformés en phrases ou en liste, unités écrites (« ha »), et, pour une réponse courte, une phrase d'introduction
  tirée de la question (« Plan de chasse : … ») ; une réponse négative (« aucun », « sans objet »…) devient la phrase
  négative prévue pour cette question. Aucune information n'est inventée, aucun mot de la réponse n'est retiré ;
- « manuel » : la réponse va dans le PSG telle qu'elle est écrite ;
- « corrigé » : le texte écrit par l'utilisateur dans « Texte pour le PSG » remplace la rédaction automatique.

Pas de reformulation par intelligence artificielle ici : tout est déterministe, hors ligne, bibliothèque standard.
"""
from __future__ import annotations

import re

MODES = ("automatique", "manuel", "corrigé")

# Phrase d'introduction de chaque question (nos mots, tirés de l'intitulé de la question) et phrase prévue pour une
# réponse négative. Absente : la réponse est seulement mise en forme.
LEADS = {
    "COUV-1": ("Surface pour agrément", None),
    "COUV-2": ("Plan simple de gestion établi par", None),
    "1.1-1": ("Propriétaire", None),
    "1.2-1": ("Gestion", "La forêt n'a ni gérant, ni mandataire, ni représentant."),
    "1.3-1": ("Canton", None),
    "2.1-1": ("Sylvoécorégion et région forestière", None),
    "2.1-2": ("Guide des stations retenu", "Aucun guide des stations n'est retenu."),
    "2.2-1": ("Station météorologique de référence", None),
    "2.2-2": ("Éléments défavorables du climat", "Aucun élément défavorable du climat n'est signalé."),
    "2.3-1": ("Sols", None),
    "2.4-1": ("Végétation caractéristique", None),
    "3.1-1": ("Commercialisation des bois", None),
    "3.1-2": ("Main-d'œuvre et autres ressources", "La forêt ne procure pas d'autre ressource que le bois."),
    "3.1-3": ("Accès et desserte", None),
    "3.2-1": ("Accueil du public", "La forêt ne fait pas l'objet d'un accueil du public."),
    "3.3-1": ("Protections réglementaires", "La forêt n'est concernée par aucune de ces protections."),
    "3.3-2": ("Prise en compte dans la gestion", "Aucun engagement particulier (charte, contrat Natura 2000, certification) n'est souscrit."),
    "3.4-1": ("Plan de chasse", "La forêt n'est soumise à aucun plan de chasse."),
    "3.4-2": ("Dégâts de gibier", "Aucun dégât de gibier n'est constaté."),
    "3.4-3": ("Mesures de prévention et de protection", "Aucune mesure de prévention ou de protection contre le gibier n'est prévue."),
    "3.5-1": ("Risque d'incendie", "Le massif n'est pas classé à risque d'incendie."),
    "3.5-2": ("Équipements de défense contre les incendies", "Aucun équipement de défense contre les incendies n'est référencé."),
    "3.5-3": ("Obligations de débroussaillement", "Le propriétaire n'est soumis à aucune obligation légale de débroussaillement."),
    "4.1-1": ("PSG précédent", "La forêt n'a pas eu de plan simple de gestion auparavant."),
    "4.1-2": ("Application du PSG précédent", "Toutes les coupes et tous les travaux prévus ont été réalisés."),
    "4.2-1": ("Objectifs de gestion", None),
    "4.3-1": ("Strates d'inventaire et types de peuplement", None),
    "4.3-2": ("Description des peuplements", None),
    "4.4-1": ("Écarts de surface", "Il n'y a pas d'écart de surface à expliquer."),
    "4.4-2": ("Nomenclature des types de peuplement", None),
    "5.1-1": ("Traitements retenus", None),
    "5.1-2": ("Caractéristiques des traitements", None),
    "5.3-1": ("Autres travaux d'amélioration", "Aucun autre travail d'amélioration n'est prévu."),
    "5.4-1": ("Libre évolution", "Aucune parcelle n'est laissée en libre évolution."),
    "5.4-2": ("Annexes forestières", "La forêt ne comporte pas d'annexe forestière."),
    "A1-1": ("Tableau établi le", None),
    "A1-2": ("Dernier engagement DEFI", "Aucun engagement DEFI n'a été souscrit."),
    "A1-3": ("Engagements fiscaux", "Aucun engagement fiscal n'est en cours."),
    "A3-1": ("Plan particulier", None),
    "A4-1": ("Pièces jointes", "Aucune pièce n'est à joindre."),
}
NEGATIVE = re.compile(r"^\s*(aucun|aucune|néant|neant|non|rien|sans objet|pas de|pas d'|nul|nulle|/|-)\s*[.!]?\s*$", re.I)
SHORT = 120          # au-delà, la réponse est considérée comme rédigée : pas de phrase d'introduction


def _spaces(t: str) -> str:
    """Espaces de la typographie française (espace avant ; : ? ! », après « ; pas d'espace avant , .)."""
    t = re.sub(r"[ \t]+", " ", t)
    t = re.sub(r"\s+([,.])(?!\d)", r"\1", t)
    t = re.sub(r"(?<!\d)([,;])(?=\S)", r"\1 ", t)
    t = re.sub(r"(?<=[^\s:/])([;:?!])", r" \1", t)            # espace avant ; : ? !
    t = re.sub(r"(?<!https)(?<!http) : //", "://", t)          # adresses internet laissées intactes
    t = re.sub(r"«\s*", "« ", t)
    t = re.sub(r"\s*»", " »", t)
    t = re.sub(r"(\d)\s*ha\b", r"\1 ha", t)
    t = re.sub(r"\bHa\b", "ha", t)
    t = re.sub(r"(\d)\s*%", "\\1 %", t)
    t = re.sub(r"(?<![\w'’])([dDlLjJnNsS]|[qQ]u) (?=[aeiouyhéèêâîôœAEIOUYHÉ])", r"\1'", t)   # « d oeuvre » → « d'oeuvre »
    t = re.sub(r"\b([oO])euvre", lambda m: ("œ" if m.group(1) == "o" else "Œ") + "uvre", t)
    return t.strip()


def _cap(t: str) -> str:
    return t[:1].upper() + t[1:] if t else t


def _end(t: str) -> str:
    t = t.rstrip()
    return t if not t or t[-1] in ".!?…»):" else t + "."


def _sentences(t: str) -> str:
    """Majuscule en début de chaque phrase (après . ! ? suivi d'une espace)."""
    return re.sub(r"([.!?]\s+)([a-zàâäéèêëîïôöùûüç])", lambda m: m.group(1) + m.group(2).upper(), _cap(t))


def write(key: str, answer: str) -> str:
    """Rédaction automatique d'une réponse (paragraphes séparés par une ligne vide ; « - » en début de ligne : liste)."""
    a = (answer or "").replace("\r\n", "\n").strip()
    if not a:
        return ""
    lead, neg = LEADS.get(key, (None, None))
    if neg and NEGATIVE.match(a):
        return neg
    lines = [ln.strip() for ln in a.split("\n")]
    items = [re.sub(r"^[-•*]\s*", "", ln) for ln in lines if ln]
    bullets = sum(1 for ln in lines if re.match(r"^[-•*]\s", ln)) >= 2
    if bullets or (len(items) > 1 and all(len(x) < SHORT for x in items) and not any(x.endswith(".") for x in items)):
        head = ""
        if items[0].endswith(":") and len(items) > 1:      # la réponse a son propre titre : il remplace l'introduction
            head, items, lead = _sentences(_spaces(items[0])), items[1:], None
        body = "\n".join("– " + _end(_sentences(_spaces(x))) for x in items)
        return (lead + " :\n" + body) if lead else ((head + "\n" + body) if head else body)
    paras = [_end(_sentences(_spaces(p.replace("\n", " ")))) for p in re.split(r"\n\s*\n", a) if p.strip()]
    text = "\n\n".join(paras)
    if lead and len(a) < SHORT and "\n" not in a:
        body = _sentences(_spaces(a))
        body = a.strip()[:1] + body[1:]           # première lettre gardée telle quelle (nom propre ou non)
        return lead + " : " + _end(body)
    return text


def final_text(key: str, answer: str, mode: str = "", corrected: str = "") -> str:
    """Texte qui va dans le PSG selon le mode de la réponse."""
    if mode == "manuel":
        return (answer or "").strip()
    if mode == "corrigé" and (corrected or "").strip():
        return corrected.strip()
    return phones(write(key, answer))


def phones(text: str) -> str:
    """Lot G86 : numéro de téléphone français collé à un nom (« Nom 0600000000 ») mis en forme
    (« Nom, tél. 06 00 00 00 00 ») ; tout autre nombre reste tel quel."""
    def fmt(m: re.Match) -> str:
        d = m.group(2)
        return m.group(1) + ", tél. " + " ".join(d[i:i + 2] for i in range(0, 10, 2))
    return re.sub(r"([A-Za-zÀ-ÿ])\s+(0[1-9]\d{8})(?!\d)", fmt, text)
