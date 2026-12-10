#!/usr/bin/env python3
"""Écrit les manifestes de lots SRGS des autres régions et épingle les empreintes observées (statut observed)."""
import hashlib, json, re, sys, unicodedata
from pathlib import Path
import fitz
ROOT = Path(sys.argv[1]); DATA = ROOT / "data/corpus"; LOTS = ROOT / "sources/corpus/lots"
TODAY = "2026-12-10"
MIN = "Ministre de l'agriculture et de la souveraineté alimentaire"
def norm(s): return re.sub(r"\s+", " ", unicodedata.normalize("NFKC", s).replace("’", "'")).strip().lower()
# (lot, région COG, éditeur, page, [(clé, nom, url, note)], [documents], [citations (doc, texte, page)])
R = []
def srgs_doc(code, region, file, issuer, edition, appr, ref, status="in_force", verif="verified_official_source", note=None, **kw):
    d = {"key": "srgs", "file": file, "rule_family": "regulatory", "issuer": issuer, "document_code": code, "document_type": "srgs",
         "title": f"Schéma régional de gestion sylvicole {region}", "edition_as_written": edition, "approval_date": appr,
         "approval_act_ref": ref, "legal_status": status, "source_verification": verif,
         "source_verification_note": note or "Fichier diffusé par l'organisme public (CNPF ou DRAAF) sur sa page SRGS, téléchargé le " + TODAY + " ; mention d'approbation relevée dans le fichier (citation)."}
    d.update(kw); return d
CN = "Centre national de la propriété forestière — délégation régionale "
def std(lot, region, short, deleg, url, landing, fname, edition, appr, ref, cit, page, **kw):
    R.append(dict(lot=lot, region=region, files=[dict(key=f"{short}-srgs", url=url, landing_page=landing, file_name=fname, publisher=CN + deleg)],
                  documents=[srgs_doc(f"FR-{short.upper()}.SRGS.{lot[-4:]}", region, f"{short}-srgs", CN + deleg, edition, appr, ref, **kw)],
                  citations=[("srgs", cit, page)]))
J23 = "JORF n° 0289 du 14 décembre 2023"
std("fr-ara-srgs-2023", "Auvergne-Rhône-Alpes", "ara", "Auvergne-Rhône-Alpes",
    "https://auvergnerhonealpes.cnpf.fr/sites/auvergnerhonealpes/files/2023-12/Aura_SRGS_VF.pdf",
    "https://auvergnerhonealpes.cnpf.fr/gestion-durable-des-forets-privees/la-reglementation/les-documents-de-gestion-durable-srgs-psg-cbps",
    "srgs-ara-vf.pdf", "fichier « Aura_SRGS_VF.pdf » ; « Arrêté du Ministère de l'Agriculture et de la Souveraineté Alimentaire paru au Journal Officiel du 14 décembre 2023 »",
    None, "arrêté paru au JORF du 14 décembre 2023 (date de l'arrêté non écrite dans le fichier)", "paru au Journal Officiel du 14 décembre 2023", 4)
std("fr-bre-srgs-2023", "Bretagne", "bre", "Bretagne - Pays de la Loire",
    "https://bretagne-paysdelaloire.cnpf.fr/sites/bretagne-paysdelaloire/files/2025-12/SRGS_CNPF_BZH_VF_web.pdf",
    "https://bretagne-paysdelaloire.cnpf.fr/gestion-durable-des-forets/la-reglementation/le-schema-regional-de-gestion-sylvicole-srgs",
    "srgs-bretagne-vf-web.pdf", "© 2024 ; « Approuvé par arrêté du Ministre de l'agriculture et de la souveraineté alimentaire le 04/11/2023 » ; fichier mis en ligne en 2025-12",
    "2023-11-04", "arrêté du 4 novembre 2023 (référence JORF non écrite dans le fichier)", "souveraineté alimentaire le 04/11/2023", 2)
std("fr-pdl-srgs-2023", "Pays de la Loire", "pdl", "Bretagne - Pays de la Loire",
    "https://bretagne-paysdelaloire.cnpf.fr/sites/bretagne-paysdelaloire/files/2025-12/SRGS_CNPF_PDL_VF_web.pdf",
    "https://bretagne-paysdelaloire.cnpf.fr/gestion-durable-des-forets/la-reglementation/le-schema-regional-de-gestion-sylvicole-srgs",
    "srgs-pays-de-la-loire-vf-web.pdf", "© 2024 ; « Approuvé par arrêté du Ministre de l'agriculture et de la souveraineté alimentaire le 04/11/2023 » ; fichier mis en ligne en 2025-12",
    "2023-11-04", "arrêté du 4 novembre 2023 (référence JORF non écrite dans le fichier)", "souveraineté alimentaire le 04/11/2023", 2)
std("fr-cvl-srgs-2023", "Centre-Val de Loire", "cvl", "Île-de-France - Centre-Val de Loire",
    "https://ifc.cnpf.fr/sites/ifc/files/2024-01/SRGS%20CVdL%20version%20approuv%C3%A9e.pdf",
    "https://ifc.cnpf.fr/document/nouveau-srgs-centre-val-de-loire", "srgs-cvl-version-approuvee.pdf",
    "« Version approuvée par arrêté ministériel du 04 novembre 2023 publié au JORF n°0289 du 14 décembre 2023 »",
    "2023-11-04", "arrêté ministériel du 4 novembre 2023, " + J23, "Version approuvée par arrêté ministériel du 04 novembre 2023", 2)
std("fr-idf-srgs-2023", "Île-de-France", "idf", "Île-de-France - Centre-Val de Loire",
    "https://ifc.cnpf.fr/sites/ifc/files/2024-01/SRGS%20IdF%20version%20approuv%C3%A9e.pdf",
    "https://ifc.cnpf.fr/gestion-durable-des-forets/les-documents-de-gestion-durable/schema-regional-de-gestion-sylvicole", "srgs-idf-version-approuvee.pdf",
    "« Version approuvée par arrêté ministériel du 04 novembre 2023 publié au JORF n°0289 du 14 décembre 2023 »",
    "2023-11-04", "arrêté ministériel du 4 novembre 2023, " + J23, "Version approuvée par arrêté ministériel du 04 novembre 2023", 2)
std("fr-ges-srgs-2024", "Grand Est", "ges", "Grand Est",
    "https://grandest.cnpf.fr/sites/grandest/files/2024-07/01_SRGS%20GE_%20version%20approuvee.pdf",
    "https://grandest.cnpf.fr/la-gestion-durable/la-reglementation/le-schema-regional-de-gestion-sylvicole-srgs", "srgs-grand-est-version-approuvee.pdf",
    "« Version approuvée par arrêté ministériel du 14 juin 2024 publié au JORF n°0146 du 22 juin 2024 »",
    "2024-06-14", "arrêté ministériel du 14 juin 2024, JORF n° 0146 du 22 juin 2024", "Version approuvée par arrêté ministériel du 14 juin 2024", 3)
std("fr-hdf-srgs-2023", "Hauts-de-France", "hdf", "Hauts-de-France - Normandie",
    "https://hautsdefrance-normandie.cnpf.fr/sites/hautsdefrance-normandie/files/2025-06/SRGS_Hauts_de_France_Valide_14_12_2023_chart%C3%A93.pdf",
    "https://hautsdefrance-normandie.cnpf.fr/les-schemas-regionaux-de-gestion-sylvicole", "srgs-hauts-de-france-valide.pdf",
    "« Arrêté du 4 novembre 2023 (paru au Journal Officiel n°0289 du 14 décembre 2023) Entrée en vigueur le 15 avril 2024 » ; version mise en forme (fichier 2025-06)",
    "2023-11-04", "arrêté du 4 novembre 2023, " + J23, "Entrée en vigueur le 15 avril 2024", 4, in_force_from="2024-04-15")
std("fr-pac-srgs-2023", "Provence-Alpes-Côte d'Azur", "pac", "Provence-Alpes-Côte d'Azur",
    "https://paca.cnpf.fr/sites/paca/files/2024-02/SRGS_PACA_2023_VF_hors-annexes_HD_1.pdf",
    "https://paca.cnpf.fr/document/srgs-paca-2023-vf-hors-annexes-hd-1-pdf", "srgs-paca-2023-vf-hors-annexes.pdf",
    "« validé par arrêté ministériel et publié au JORF n°0289 du 14 décembre 2023 » ; version hors annexes (annexes non téléchargées)",
    None, "arrêté ministériel publié au " + J23 + " (date de l'arrêté non écrite dans le fichier)", "publié au JORF n°0289 du 14 décembre 2023", 2)
# Normandie : SRGS + arrêté (copie Légifrance diffusée par la DRAAF)
R.append(dict(lot="fr-nor-srgs-2023", region="Normandie", files=[
    dict(key="nor-srgs", url="https://draaf.normandie.agriculture.gouv.fr/IMG/pdf/srgs_ndie_approuve-2.pdf",
         landing_page="https://draaf.normandie.agriculture.gouv.fr/forets-privees-nouveau-schema-regional-de-gestion-sylvicole-srgs-de-normandie-a3098.html",
         file_name="srgs-normandie-approuve-draaf.pdf", publisher="DRAAF Normandie (fichier du CNPF Hauts-de-France - Normandie)",
         note="Fichier identique octet pour octet à celui diffusé par le CNPF Hauts-de-France - Normandie (« SRGS_Ndie_VF4_consolidée_sept_2023 »)."),
    dict(key="nor-arrete-2023", url="https://draaf.normandie.agriculture.gouv.fr/IMG/pdf/arrete_4_novembre_2023_approbation_srgs-2.pdf",
         landing_page="https://draaf.normandie.agriculture.gouv.fr/forets-privees-nouveau-schema-regional-de-gestion-sylvicole-srgs-de-normandie-a3098.html",
         file_name="arrete-srgs-normandie-2023-11-04.pdf", publisher="DRAAF Normandie (impression de la page Légifrance du 30/05/2024)")],
  documents=[
    {"key": "arrete-2023", "file": "nor-arrete-2023", "rule_family": "regulatory", "issuer": MIN, "document_code": "FR-NOR.SRGS.2023.ARRETE",
     "document_type": "approval_act", "title": "Arrêté du 4 novembre 2023 portant approbation du schéma régional de gestion sylvicole de la région Normandie",
     "edition_as_written": "NOR : AGRT2326591A ; JORF n°0289 du 14 décembre 2023, texte n° 39 ; impression Légifrance JORFTEXT000048560358 du 30/05/2024",
     "publication_date": "2023-12-14", "approval_date": "2023-11-04", "approval_act_ref": "NOR AGRT2326591A ; JORFTEXT000048560358",
     "legal_status": "in_force", "source_verification": "official_copy",
     "source_verification_note": "Impression de la page Légifrance diffusée par la DRAAF Normandie ; texte relevé dans le fichier (citation)."},
    srgs_doc("FR-NOR.SRGS.2023", "Normandie", "nor-srgs", CN + "Hauts-de-France - Normandie",
             "fichier « srgs_ndie_approuve » (DRAAF Normandie)", "2023-11-04", "Arrêté du 4 novembre 2023, NOR AGRT2326591A",
             links=[{"kind": "approved_by", "to": "arrete-2023"}],
             source_verification_note=None)],
  citations=[("arrete-2023", "NOR : AGRT2326591A", 1)]))
R[-1]["documents"][1]["source_verification_note"] = "Fichier diffusé par la DRAAF Normandie comme SRGS approuvé, téléchargé le " + TODAY + " ; aucune mention d'approbation dans le fichier : approbation portée par l'arrêté du même lot."
# Occitanie : arrêté (JORF) + 6 parties
OC = "https://occitanie.cnpf.fr/sites/occitanie/files/2024-06/"; OL = "https://occitanie.cnpf.fr/schema-regional-de-gestion-sylvicole-occitanie-2024"
parts = [("partie0", "srgs-occ-partie0-contexte.pdf", "SRGS_Partie0_ContexteR%C3%A9gional_2024-06.pdf", "Présentation du contexte régional"),
         ("partie1-mediterranee", "srgs-occ-partie1-mediterranee.pdf", "SRGS_Partie1_M%C3%A9diterran%C3%A9e_2024-06.pdf", "Partie 1 : Diagnostic des aptitudes sylvicoles — Méditerranée"),
         ("partie1-massif-central", "srgs-occ-partie1-massif-central.pdf", "SRGS_Partie1_Massif-Central_2024-06.pdf", "Partie 1 : Diagnostic des aptitudes sylvicoles — Massif central"),
         ("partie1-pyrenees", "srgs-occ-partie1-pyrenees.pdf", "SRGS_Partie1_Pyr%C3%A9n%C3%A9es_2024-06.pdf", "Partie 1 : Diagnostic des aptitudes sylvicoles — Pyrénées"),
         ("partie1-soo", "srgs-occ-partie1-sud-ouest-oceanique.pdf", "SRGS_Partie1_SOO_2024-06.pdf", "Partie 1 : Diagnostic des aptitudes sylvicoles — Sud-ouest océanique"),
         ("partie2", "srgs-occ-partie2-methodes.pdf", "SRGS_Partie2_2024-06.pdf", "Partie 2 : Objectifs et méthodes de gestion")]
occ = dict(lot="fr-occ-srgs-2024", region="Occitanie", files=[dict(key="occ-arrete-2024", url=OC + "joe_20240622_0146_0014.pdf", landing_page=OL,
           file_name="arrete-srgs-occitanie-joe-2024-06-22.pdf", publisher="CNPF Occitanie (copie du JORF du 22 juin 2024)")], documents=[
    {"key": "arrete-2024", "file": "occ-arrete-2024", "rule_family": "regulatory", "issuer": MIN, "document_code": "FR-OCC.SRGS.2024.ARRETE",
     "document_type": "approval_act", "title": "Arrêté du 14 juin 2024 portant approbation du schéma régional de gestion sylvicole de la région Occitanie",
     "edition_as_written": "NOR : AGRT2326594A ; JORF du 22 juin 2024, texte 14 sur 123 ; « Fait le 14 juin 2024. MARC FESNEAU »",
     "publication_date": "2024-06-22", "approval_date": "2024-06-14", "approval_act_ref": "NOR AGRT2326594A",
     "legal_status": "in_force", "source_verification": "official_copy",
     "source_verification_note": "Copie du JORF diffusée par le CNPF Occitanie ; texte relevé dans le fichier (citation). Art. 3 : entrée en vigueur 4 mois après la publication (date non calculée ici)."},
    srgs_doc("FR-OCC.SRGS.2024", "Occitanie", None, CN + "Occitanie", "SRGS en 6 fichiers « Version approuvée (juin 2024) »", "2024-06-14",
             "Arrêté du 14 juin 2024, NOR AGRT2326594A", links=[{"kind": "approved_by", "to": "arrete-2024"}], verif="metadata_only",
             note="Document chapeau sans fichier : le texte est dans les 6 parties (documents enfants), chacune avec son fichier.")],
    citations=[("arrete-2024", "NOR : AGRT2326594A", 1)])
for k, fn, srv, title in parts:
    occ["files"].append(dict(key=f"occ-{k}", url=OC + srv, landing_page=OL, file_name=fn, publisher=CN + "Occitanie"))
    occ["documents"].append({"key": k, "file": f"occ-{k}", "parent": "srgs", "rule_family": "regulatory", "issuer": CN + "Occitanie",
        "document_code": f"FR-OCC.SRGS.2024.{k.upper()}", "document_type": "annex", "title": f"SRGS Occitanie — {title}",
        "edition_as_written": "« Version approuvée (juin 2024) »", "legal_status": "in_force", "source_verification": "verified_official_source",
        "source_verification_note": "Fichier diffusé par le CNPF Occitanie (page du SRGS approuvé), téléchargé le " + TODAY + " ; mention relevée p. 1 (citation)."})
    occ["citations"].append((k, "Version approuvée (juin 2024)", 1))
R.append(occ)
# Anciens SRGS : statut en vigueur NON vérifié (unknown)
NA = "https://nouvelle-aquitaine.cnpf.fr/sites/nouvelle-aquitaine/files/2022-02/"; NL = "https://nouvelle-aquitaine.cnpf.fr/gestion-durable-des-forets/documents-de-gestion-durable/le-schema-regional-de-gestion-sylvicole"
UNK = ("Fichier diffusé par le CNPF Nouvelle-Aquitaine (page SRGS), téléchargé le " + TODAY + ". Ancien SRGS de l'ex-région ; le nouveau SRGS "
       "Nouvelle-Aquitaine (projet de mai 2022, consultation publique fin 2022) n'a pas d'arrêté d'approbation trouvé : statut en vigueur NON vérifié.")
R.append(dict(lot="fr-naq-srgs-anciens", region=None, files=[
    dict(key="naq-aquitaine-2005", url=NA + "srgs_annexes_totalite_hd.pdf", landing_page=NL, file_name="srgs-aquitaine-2005.pdf", publisher=CN + "Nouvelle-Aquitaine",
         note="Nom serveur « srgs_annexes_totalite_hd.pdf » ; contenu : « Schéma Régional de Gestion Sylvicole SRGS Aquitaine 2005 » (134 p.)."),
    dict(key="naq-limousin", url=NA + "srgs_limousin.pdf", landing_page=NL, file_name="srgs-limousin.pdf", publisher=CN + "Nouvelle-Aquitaine"),
    dict(key="naq-poitou-charentes", url=NA + "srgs_poitou_charentes.pdf", landing_page=NL, file_name="srgs-poitou-charentes.pdf", publisher=CN + "Nouvelle-Aquitaine")],
  documents=[srgs_doc(f"FR-{c}.SRGS", t, f, CN + "Nouvelle-Aquitaine (diffusion)", e, None, None, status="unknown", verif="verified_official_source", note=UNK, territories=[])
             for c, t, f, e in (("AQUITAINE", "de la région Aquitaine", "naq-aquitaine-2005", "« SRGS Aquitaine 2005 »"),
                                ("LIMOUSIN", "du Limousin", "naq-limousin", "« Schéma régional de gestion sylvicole du Limousin »"),
                                ("POITOU-CHARENTES", "de Poitou-Charentes", "naq-poitou-charentes", "CRPF de Poitou-Charentes"))],
  citations=[]))
for i, k in enumerate(("aquitaine", "limousin", "poitou-charentes")):
    R[-1]["documents"][i]["key"] = "srgs-" + k
CO = "https://corse.cnpf.fr/sites/corse/files/2021-12/"; CL = "https://corse.cnpf.fr/gestion-durable-des-forets/la-reglementation/le-schema-regional-de-gestion-sylvicole-de-corse-1"
cor = dict(lot="fr-cor-srgs-2006", region="Corse", files=[dict(key="cor-srgs", url=CO + "SRGS.pdf", landing_page=CL, file_name="srgs-corse.pdf", publisher=CN + "Corse")],
  documents=[srgs_doc("FR-COR.SRGS.2006", "de Corse", "cor-srgs", CN + "Corse", "« APPROBATION MINISTERIELLE DU 6 JUILLET 2006 » ; fichier de tête (4 p.), chapitres en fichiers séparés",
             "2006-07-06", "approbation ministérielle du 6 juillet 2006 (acte non consulté)", status="unknown", verif="verified_official_source",
             note="Fichier diffusé par le CNPF Corse, téléchargé le " + TODAY + ". La page du CNPF indique « Le SRGS de Corse est en cours de révision » : en vigueur probable, NON vérifié (legal_status unknown).")],
  citations=[("srgs", "APPROBATION MINISTERIELLE DU 6 JUILLET 2006", 1)])
for n, srv in (("1", "CHAPITRE%201_0"), ("2", "CHAPITRE%202"), ("3", "CHAPITRE%203"), ("4-1", "CHAPITRE%204%201"), ("4-2", "CHAPITRE%204%202"), ("4-3", "CHAPITRE%204%203"), ("4-4", "CHAPITRE%204%204")):
    cor["files"].append(dict(key=f"cor-chapitre-{n}", url=CO + f"SRGS%20{srv}.pdf", landing_page=CL, file_name=f"srgs-corse-chapitre-{n}.pdf", publisher=CN + "Corse"))
    cor["documents"].append({"key": f"chapitre-{n}", "file": f"cor-chapitre-{n}", "parent": "srgs", "rule_family": "regulatory", "issuer": CN + "Corse",
        "document_code": f"FR-COR.SRGS.2006.CHAPITRE-{n}", "document_type": "annex", "title": f"SRGS de Corse — chapitre {n.replace('-', '.')}",
        "edition_as_written": f"fichier « SRGS CHAPITRE {n.replace('-', ' ')} »", "legal_status": "unknown", "source_verification": "verified_official_source",
        "source_verification_note": "Fichier diffusé par le CNPF Corse (page SRGS), téléchargé le " + TODAY + " ; statut en vigueur non vérifié (SRGS en révision)."})
R.append(cor)
# ---- écriture
lock_p = ROOT / "sources/corpus/sources.lock.json"; lock = json.load(open(lock_p, encoding="utf-8"))
ok = True
for L in R:
    d = DATA / L["lot"]
    for f in L["files"]:
        f.setdefault("media_type", "application/pdf"); f.setdefault("note", "Téléchargé le " + TODAY + " par l'assistant (curl).")
        b = (d / f["file_name"]).read_bytes()
        lock["files"].setdefault(f["key"], {"sha256": hashlib.sha256(b).hexdigest(), "bytes": len(b), "status": "observed",
                                            "observations": [{"by": "curl (assistant)", "at": TODAY}]})
    cits = []
    files = {f["key"]: f for f in L["files"]}; docs = {x["key"]: x for x in L["documents"]}
    for i, (doc, txt, page) in enumerate(L["citations"]):
        pdf = fitz.open(d / files[docs[doc]["file"]]["file_name"])
        hit = [p + 1 for p in range(len(pdf)) if norm(txt) in norm(pdf[p].get_text())]
        if page not in hit:
            print("CITATION INTROUVABLE", L["lot"], doc, txt, page, hit); ok = False
        cits.append({"key": f"{doc}-approbation" if i == 0 or doc != "srgs" else f"{doc}-{i}", "document": doc, "expect_text": txt,
                     "file_page": page, "section": "couverture ou page de garde", "purpose": "métadonnées : approbation"})
    lot = {"lot": L["lot"], "schema": "corpus-lot-v1",
           "description": f"SRGS {L['region'] or 'des ex-régions Aquitaine, Limousin et Poitou-Charentes'} : fichiers officiels et métadonnées d'approbation telles qu'écrites (lot ajouté le {TODAY} à la demande du propriétaire). Aucune règle n'est transcrite.",
           "is_synthetic": False, "depends_on": ["fr-cog-2026"], "requires_file_page": True,
           "default_territories": [{"kind": "region", "cog_lot": "fr-cog-2026", "match": {"name": L["region"]}}] if L["region"] else [],
           "files": L["files"], "documents": L["documents"], "citations": cits, "notice_citations": []}
    json.dump(lot, open(LOTS / f"{L['lot']}.json", "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1)
pass  # verrou : ajout seul, fait à part (entrées existantes jamais réécrites)
print("lots :", [L["lot"] for L in R], "citations ok" if ok else "PROBLÈME")
