# 5D-N13 — Relevés contrôlés : peupliers, pin laricio de Corse, pin maritime (fiches essences CNPF IFC, nuit du 11/12/2026)

## Décision

Dernières fiches Essences du CNPF Île-de-France Centre-Val de Loire (2023) : les douze fiches de la série sont désormais
relevées. **UNREVIEWED, activation NONE** ; aucun prix relevé ; aucune présence d'essence aux Combes n'en est déduite.

| Fichier (`sources/corpus/inventory/`) | Fiche | Énoncés | Ambiguïtés |
|---|---|---|---|
| `fr-web-ifc-essence-peupliers.statements.json` | 3, les peupliers | 12 | 2 |
| `fr-web-ifc-essence-pin-laricio.statements.json` | 8, le pin laricio de Corse | 12 | 1 |
| `fr-web-ifc-essence-pin-maritime.statements.json` | 10, le pin maritime | 9 | 2 |

Le relevé peupliers complète celui de la brochure Bourgogne 2014 (5D-N6) sans le remplacer ; la distance aux voisins
citée comme « légale » est relevée sans conclusion juridique (AMB-O). Le stock de CO2 du pin maritime est cité sans
méthode : il n'est pas utilisable comme facteur de conversion (AMB-C).

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n13-2026-12-11/controles-locaux.txt`](evidence/local-5d-n13-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les trois relevés (21/21) ; auto-contrôle 18/18 sur chacun. Non exécuté dans `run-5da` (N1-Q4).
