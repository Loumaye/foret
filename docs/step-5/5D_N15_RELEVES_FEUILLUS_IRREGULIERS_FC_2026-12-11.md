# 5D-N15 — Relevés contrôlés : feuillus irréguliers de Franche-Comté (guide 2017 et typologie, nuit du 11/12/2026)

## Décision

Deux ouvrages remis par l'utilisateur (dossier « Chenes doc mix », lots 5D-D3, ouvrages protégés à usage personnel :
extraits courts) et jusqu'ici seulement verrouillés au corpus :

| Fichier (`sources/corpus/inventory/`) | Document | Énoncés | Ambiguïtés |
|---|---|---|---|
| `fr-cnpf-brochure-sylviculture-feuillus-irreguliers-2017.statements.json` | La sylviculture des peuplements feuillus irréguliers (SFFC, CRPF, ONF, 2017) | 29, dont 1 lu sur le rendu | 4 |
| `fr-cnpf-brochure-typologie-feuillus-irreguliers-fc-2003.statements.json` | Typologie des peuplements feuillus irréguliers de Franche-Comté (2003, rééd. 2012) | 24, dont 4 lus sur le rendu | 5 |

**UNREVIEWED, activation NONE.** Portée écrite : Franche-Comté (AMB-FC) ; aucun type n'est attribué aux Combes.

Ce que ces relevés apportent au module peuplement, sans rien activer :

- la **clé de détermination en structure** (types RUI, GB, BM-GB, BM, PB-BM, IR, PB-GB, PB), avec ses seuils en
  pourcentage de tiges de plus de 17,5 cm des essences objectifs, lue sur le rendu de la page 11 (VISUAL, à relire) ;
  une coquille probable (« 25 % ≤ GB ≥ 50 % ») est signalée, pas corrigée (AMB-E) ;
- les **chiffres moyens et la structure moyenne de chaque type** ;
- les **classes de richesse** de 5 en 5 m²/ha et les **surfaces terrières cibles après coupe** par essence (chênes
  sessile et pédonculé, hêtre) et par compartiment (futaie, taillis et sous-étage, perches) ;
- les repères de **coupe jardinatoire** (15 à 20 % du volume, 25 % au plus, 5 m² au plus) et les **rotations** par type.

Les catégories de grosseur concordent avec la fiche IFC n°6 pour PB, BM et GB ; le seuil des très gros bois diffère
selon les sources (57,5 cm à l'IFC, 67,5 cm ici et chez eforOwn pour les feuillus) : AMB-C, non tranché, comme en 5D-N8.

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n15-2026-12-11/controles-locaux.txt`](evidence/local-5d-n15-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les deux relevés (14/14) ; auto-contrôle 19/19 sur chacun (lectures visuelles comprises). Non
exécuté dans `run-5da` (N1-Q4).
