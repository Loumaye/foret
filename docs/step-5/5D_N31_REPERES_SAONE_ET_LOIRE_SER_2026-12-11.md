# 5D-N31 — Repères Saône-et-Loire et carte des sylvoécorégions : verrou et relevé (nuit du 11/12/2026)

Recherches complémentaires demandées par l'utilisateur (nuit du 11/12, heure de Paris), autour du département des
Combes (Saône-et-Loire).

## Lot `fr-web-other-saone-et-loire-foret-sylvoecoregions` (règles de 5D-N1b)

| Fichier | Contenu | Citations |
|---|---|---|
| `ddaf71_foret_en_saone_et_loire_2008.pdf` | DDAF de Saône-et-Loire, « La forêt en Saône-et-Loire : éléments de diagnostic pour un développement durable », étude n° 3, février 2008 (chiffres de l'IFN 2002) | 2 |
| `draaf_bfc_carte_sylvoecoregions_regions_ifn_2017.pdf` | DRAAF BFC, carte « Sylvoécorégions et régions naturelles IFN », annexe 4, septembre 2017 ; liste « 719 - Clunisois », « G23 - Morvan et Autunois », « G41 - Bordure Nord-Est du Massif central » | 4 |

La carte est versée comme repère pour la question, **non tranchée**, du rattachement des Combes (région forestière
Clunisois et SER G23 écrites dans le PSG existant d'après les notes du projet). Non verrouillés : une annexe d'un
ancien arrêté régional sur les matériels forestiers de reproduction (abrogé, voir 5D-N1d) et un PDF sans couche texte.

## Relevé `fr-web-ddaf71-foret-saone-et-loire-2008`

3 énoncés (SL-02..04, thème `structure`) : taillis sans futaie environ 16 % de la superficie en feuillus, futaies
pures 6 %, forêt feuillue de production à 80 % de chêne. Non relevés : surfaces écrites avec une espace de milliers
(limite connue du contrôle B06) et la part « 2/3 » du taillis mélangé à la futaie. Ambiguïté AMB-D (repères
départementaux anciens). Lecture IA, `UNREVIEWED`, `activation NONE`.

## Contrôles

[`evidence/local-5d-n31-2026-12-11/controles.txt`](evidence/local-5d-n31-2026-12-11/controles.txt) : 6 citations
retrouvées, lint local 0 erreur ; relevé passé au vrai `inventory_brochures.py` dans le conteneur `runner`
(contrôle de l'assistant, **pas** une validation Docker de l'utilisateur) : 7/7 PASS, autotest 18/18.
