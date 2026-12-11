# 5D-N20 — Relevés : pression des cervidés sur la flore (ICE), équilibre forêt-gibier, marteloscopes du Centre

## Décision

Trois documents publics téléchargés la nuit du 11/12 (lots 5D-N1b), relevés tels qu'écrits : UNREVIEWED, activation
NONE ; aucun indice calculé, aucun diagnostic ni seuil appliqué aux Combes.

| Fichier (`sources/corpus/inventory/`) | Document | Énoncés | Ambiguïtés |
|---|---|---|---|
| `fr-web-oncfs-ice-pression-flore-2015.statements.json` | Fiches techniques ICE (ONCFS, 2015), fiches n°13 et n°14 | 10 | 2 |
| `fr-web-fdc22-equilibre-foret-gibier-2016.statements.json` | Guide pratique de l'équilibre forêt-gibier (FDC 22, 2016) | 8 | 2 |
| `fr-web-crpf-marteloscopes-centre-2014.statements.json` | Bilan des marteloscopes Centre et Île-de-France (CRPF, 2014) | 8 | 3 |

- **ICE** : seules les deux fiches de pression sur la flore sont relevées (indice de consommation sur placettes de
  1 m², 150 placettes au moins ; indice d'abroutissement du chêne sur placettes de 12,5 m², 50 placettes par parcelle
  au moins). La formule de l'indice de consommation est citée telle qu'écrite et n'est pas activée (AMB-F) ; ces
  indicateurs sont prévus pour un massif, leur usage à l'échelle des Combes n'est pas établi (AMB-M). Ils pourront
  nourrir le module flore, qui reste très loin d'être terminé.
- **Équilibre forêt-gibier** : durées de sensibilité des plants, protocole de diagnostic des plantations. Le guide
  écrit « Plan Simple de Gestion obligatoire pour les propriétés supérieures à 25 ha » : c'est probablement l'ancien
  seuil, alors que la fiche CNPF relevée en 5D-N14 écrit 20 ha (AMB-S, non tranché, rien d'applicable).
- **Marteloscopes** : repères sur le passage des perches à la futaie, la surface terrière totale (taillis compris)
  limitante au-delà d'environ 20 m²/ha et les accroissements en surface terrière (0,4 à 0,5 m²/ha/an) en chênaies et
  mélanges futaie-taillis. « t/ha/an » est lu comme tiges par hectare et par an (AMB-U, lecture de l'assistant).

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n20-2026-12-11/controles-locaux.txt`](evidence/local-5d-n20-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les trois relevés (21/21) ; auto-contrôle 18/18 sur chacun. Non exécuté dans `run-5da` (N1-Q4).
