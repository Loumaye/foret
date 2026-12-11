# 5D-N17 — Relevés visuels : régénération du douglas en Morvan, futaie irrégulière en Bourgogne (plaquettes scannées, nuit du 11/12/2026)

## Décision

Deux plaquettes scannées du CRPF de Bourgogne remises par l'utilisateur (lots 5D-D3), sans couche texte :
`text_layer: scan`, **tous les énoncés sont des lectures visuelles de l'assistant, à relire sur le scan**.
UNREVIEWED, activation NONE ; aucune valeur appliquée aux Combes ; aucune déduction fiscale relevée.

| Fichier (`sources/corpus/inventory/`) | Document | Énoncés | Ambiguïtés |
|---|---|---|---|
| `fr-cnpf-brochure-douglas-regeneration-morvan.statements.json` | La régénération naturelle du douglas en Morvan (charte forestière du Morvan, vers 2008) | 12 | 3 |
| `fr-cnpf-brochure-futaie-irreguliere-bourgogne.statements.json` | La futaie irrégulière (CRPF de Bourgogne, mars 2006) | 10 | 3 |

Points à relire :

- les deux plaquettes donnent des **surfaces terrières et couverts** différents de ceux des fiches Douglas BFC 2023
  (AMB-G, AMB-C) : relevés, pas rapprochés ;
- la plaquette futaie irrégulière écrit, pour les résineux, un **ordre de grandeur du volume de bois d'œuvre égal à
  10 fois la hauteur dominante** : relevé tel qu'écrit, non activé ; ce n'est ni un tarif ni une formule de l'application,
  et sa hauteur dominante n'est pas celle du LiDAR (AMB-H) ;
- l'énoncé « la part des gros bois doit représenter entre un quart et un tiers de l'effectif de la futaie » (page 2) est
  écrit en lettres, sans chiffre : il n'entre pas dans le format du relevé (valeur écrite exigée) et n'est cité qu'ici.

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n17-2026-12-11/controles-locaux.txt`](evidence/local-5d-n17-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les deux relevés (14/14) ; auto-contrôle 18/18 sur chacun (le contrôle B05 ne s'applique pas à une
lecture visuelle). Non exécuté dans `run-5da` (N1-Q4).
