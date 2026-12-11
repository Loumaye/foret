# 5D-N16 — Relevés contrôlés : fiches Douglas 2023 du CRPF Bourgogne-Franche-Comté et plantation de résineux 2011 (nuit du 11/12/2026)

## Décision

Copies remises par l'utilisateur (dossier « douglas doc mix », lots 5D-D3), jusqu'ici seulement verrouillées au corpus.
**UNREVIEWED, activation NONE** ; extraits courts ; aucun coût, prix, recette ni taux de rentabilité relevé (la
plaquette 2011 en contient) ; obligations citées sans conclusion juridique.

| Fichier (`sources/corpus/inventory/`) | Document | Énoncés | Ambiguïtés |
|---|---|---|---|
| `fr-cnpf-brochure-douglas-fiche-3-climat-2023.statements.json` | Fiche 3, douglas et changement climatique | 9 | 2 |
| `fr-cnpf-brochure-douglas-fiche-2-regeneration-2023.statements.json` | Fiche 2, régénération naturelle du douglas | 5 | 2 |
| `fr-cnpf-brochure-douglas-fiche-4-sols-2023.statements.json` | Fiche 4, sols et biodiversité | 3 | 1 |
| `fr-cnpf-brochure-douglas-fiche-1-melange-2023.statements.json` | Fiche 1, mélange à la plantation | 3 | 1 |
| `fr-cnpf-brochure-resineux-plantation-2011.statements.json` | Raisonner et réussir sa plantation de résineux (CRPF Bourgogne, 2011) | 15, dont 1 lu sur le rendu | 3 |

Le relevé le plus utile pour les Combes est la **grille de vigilance de la fiche 3** (situation défavorable, limite ou
favorable au douglas selon l'altitude, la réserve utile en eau du sol et l'indice BioClimSol). Elle est relevée telle
qu'écrite (AMB-RU : bornes qui se chevauchent ou laissent des trous ; indice BioClimSol non calculé par l'application) ;
**aucune situation n'est attribuée aux parcelles des Combes.**

La fiche 5 (réseau de parcelles de référence) ne contient pas de repère sylvicole chiffré : non relevée. Dans la
plaquette 2011, la température minimale supportée par le cèdre est lue sur le rendu (« - 25 °C ») car la couche texte
perd le signe moins.

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n16-2026-12-11/controles-locaux.txt`](evidence/local-5d-n16-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les cinq relevés (35/35) ; auto-contrôles complets (18/18, 19/19 pour la plaquette 2011). Non exécuté
dans `run-5da` (N1-Q4).
