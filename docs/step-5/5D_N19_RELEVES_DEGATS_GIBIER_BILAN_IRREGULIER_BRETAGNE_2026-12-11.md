# 5D-N19 — Relevés : évaluation des dégâts de cervidés (Cemagref 2009), bilan du traitement irrégulier en Bretagne (CNPF 2022)

## Décision

Deux documents publics téléchargés la nuit du 11/12 (lots 5D-N1b), relevés tels qu'écrits : UNREVIEWED, activation
NONE ; aucun diagnostic de dégâts ni seuil appliqué aux Combes.

| Fichier (`sources/corpus/inventory/`) | Document | Énoncés | Ambiguïtés |
|---|---|---|---|
| `fr-web-cemagref-degats-gibier-2009.statements.json` | Guide pratique d'évaluation des dégâts en milieu forestier (Cemagref, octobre 2009) | 17 | 3 |
| `fr-web-cnpf-bretagne-bilan-irregulier-2022.statements.json` | Bilan 2022 du traitement irrégulier en Bretagne (CNPF) | 6 | 2 |

Le guide du Cemagref apporte le tableau des périodes de sensibilité aux dégâts de cervidés par essence et par type de
dommage (abroutissement, frottis, écorçage ; sept lignes relevées, l'ordre des colonnes vérifié sur le rendu de la
page 9), les hauteurs d'abroutissement par espèce et les règles d'échantillonnage de ses protocoles. Le seuil de
5 000 tiges/ha y est un paramètre de ses simulations, pas un seuil de réussite retenu (AMB-S). Les tables de
simulation (pages 32 et 33), les exemples de fiches et l'addenda ne sont pas relevés.

Le bilan breton apporte des repères de capital, de rotation et de prélèvement qui recoupent ceux de Franche-Comté
(15 à 20 % du volume, 25 % au maximum, 5 m²/ha au plus) ; les mesures de placettes individuelles ne sont pas relevées.
Le capital résineux irrégulier varie toujours selon les sources (AMB-G, non tranché).

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n19-2026-12-11/controles-locaux.txt`](evidence/local-5d-n19-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les deux relevés (14/14) ; auto-contrôle 18/18 sur chacun. Non exécuté dans `run-5da` (N1-Q4).
