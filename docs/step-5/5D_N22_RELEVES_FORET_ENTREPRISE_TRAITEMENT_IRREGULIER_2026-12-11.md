# 5D-N22 — Relevés : repères du traitement irrégulier dans Forêt-entreprise n°189 (2009) et n°195 (2010)

## Décision

Deux numéros de la revue Forêt-entreprise (CNPF-IDF) téléchargés la nuit du 11/12 (lot 5D-N1b), relevés tels
qu'écrits et limités aux repères de capital, d'accroissement et de prélèvement : UNREVIEWED, activation NONE ; aucune
valeur appliquée aux Combes ; prix, coûts et données économiques non relevés.

| Fichier (`sources/corpus/inventory/`) | Document | Énoncés | Ambiguïtés |
|---|---|---|---|
| `fr-web-cnpf-fe189-traitement-irregulier-2009.statements.json` | n°189, « Traitement irrégulier : pourquoi s'y intéresser » | 11 | 4 |
| `fr-web-cnpf-fe195-traitement-irregulier-2010.statements.json` | n°195, « Traitement irrégulier : connaître, prévoir, agir » | 6 | 4 |

- **n°189** : les tableaux « Quelques repères pour les peuplements résineux / feuillus » (surface terrière optimale
  après coupe et maximale, accroissements, par type de peuplement), repris d'un guide de Lorraine, du Luxembourg et de
  Wallonie (2008). L'ordre des lignes et des colonnes a été vérifié sur le rendu de la page 24.
- **n°195** : l'article d'un ingénieur du CRPF de Bourgogne sur les chênaies bourguignonnes (15 m²/ha en moyenne,
  par exemple 17 avant et 13 après coupe ; couvert de 6/10 à 7/10 ; accroissement 0,25 à 0,5 m²/ha/an ; 5 m²/ha au plus
  par coupe), source la plus proche du contexte des Combes parmi celles relevées cette nuit, sans que rien n'y soit
  appliqué.
- **n°254** (2020, itinéraires du douglas) n'est pas relevé : son dossier reprend les itinéraires déjà relevés dans
  `fr-cnpf-brochure-douglas-itineraires.statements.json`.

Les capitaux conseillés des chênaies irrégulières divergent selon les sources (12 à 15, 15, 17 à 23 m²/ha), de même que
les accroissements (0,25 à 1 m²/ha/an) et la surface du taillis d'accompagnement : AMB-G, AMB-A et AMB-T, non tranchés.

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n22-2026-12-11/controles-locaux.txt`](evidence/local-5d-n22-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les deux relevés (14/14) ; auto-contrôle 18/18 sur chacun. Non exécuté dans `run-5da` (N1-Q4).
