# 5D-N36 — Méthodes d'inventaire (aménagement, surface terrière) : verrou et relevé (nuit du 11/12/2026)

Recherches complémentaires demandées par l'utilisateur (nuit du 11/12, heure de Paris), volet inventaire, y compris
hors de Bourgogne-Franche-Comté.

## Lot `fr-web-other-copy-inventaire-amenagement-surface-terriere` (règles de 5D-N1b)

| Fichier | Contenu | Citations |
|---|---|---|
| `foret_nature_144_inventaires_amenagement_2017.pdf` | « Inventaires forestiers d'aménagement : retour de formation », Forêt.Nature n° 144, juillet-août-septembre 2017 (Gembloux Agro-Bio Tech et Forêt Wallonne asbl), tiré à part du dépôt ORBi ; fourni « à usage personnel » : copie locale de référence, non rediffusée | 2 |
| `fiche_g_surface_terriere_typologie_feuillus.pdf` | « Qu'est-ce que la surface terrière ? », fiche G d'une typologie des peuplements feuillus (émetteur non écrit, diffusée par la DREAL Grand Est), une page | 2 |

## Relevé `fr-web-foret-nature-144-inventaires-amenagement-2017`

5 énoncés (IFA-01..05) : formule de dimensionnement n = 4 × cv² / e² (citée, ni calculée ni implémentée) ; coefficient
de variation de la surface terrière d'environ 40 à 50 % en futaie feuillue ardennaise et vers 25 % en jeune
plantation résineuse ; placette de 18 m de rayon (10 ares) ; maille d'un point par hectare à un point tous les
16 hectares, effort de moins de 10 % de la surface ; 8 à 15 placettes par jour pour une équipe de deux. Ambiguïtés
AMB-W (contexte wallon, grandes propriétés ; pour quelques dizaines d'hectares l'article renvoie à des inventaires
typologiques ou complets) et AMB-F (formule citée). Lecture IA, `UNREVIEWED`, `activation NONE`.

La fiche G (une page) est verrouillée **sans relevé** : l'autotest de l'outil a besoin d'au moins deux pages pour
déplacer un énoncé ; son énoncé relascopique (arbre compté 1 m2/ha, tangent 0,5 m2/ha, facteur de jauge non écrit)
reste consultable dans la copie.

## Contrôles

[`evidence/local-5d-n36-2026-12-11/controles.txt`](evidence/local-5d-n36-2026-12-11/controles.txt) : 4 citations
retrouvées, lint local 0 erreur ; relevé passé au vrai `inventory_brochures.py` dans le conteneur `runner`
(contrôle de l'assistant, **pas** une validation Docker de l'utilisateur) : 7/7 PASS, autotest 18/18.
