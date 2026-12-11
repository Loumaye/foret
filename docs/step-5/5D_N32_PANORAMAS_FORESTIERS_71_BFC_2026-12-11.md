# 5D-N32 — Panoramas forestiers Saône-et-Loire et Bourgogne-Franche-Comté : verrou et relevés (nuit du 11/12/2026)

Recherches complémentaires demandées par l'utilisateur (nuit du 11/12, heure de Paris) : repères de peuplement
(production, récolte, volume sur pied, structure) à l'échelle du département des Combes et de la région.

## Lot `fr-web-other-panoramas-forestiers-saone-et-loire-bfc` (règles de 5D-N1b)

| Fichier | Contenu | Citations |
|---|---|---|
| `ddt71_foret_en_saone_et_loire_panorama_2014.pdf` | DDT de Saône-et-Loire, « La forêt en Saône-et-Loire : panorama », juin 2014 | 2 |
| `ddt71_foret_de_saone_et_loire_2023.pdf` | DDT de Saône-et-Loire, « La forêt de Saône-et-Loire : un espace aux multiples enjeux », étude DDT mai 2023 (la couverture porte aussi « DÉCEMBRE 2020 ») | 3 |
| `draaf_bfc_presentation_foret_2017.pdf` | DRAAF BFC, « Présentation de la forêt », Filière forêt-bois, édition 2017 (IGN, campagne 2008-2014) | 3 |

## Relevés

| Relevé | Énoncés | Contenu |
|---|---|---|
| `fr-web-ddt71-foret-panorama-2014` | 4 (PAN71-01..04) | 67 % de chênes parmi les peuplements feuillus ; forêt publique : taillis avec réserve 57 % du volume sur pied, production 6,3 m3/ha/an ; forêt privée : 8,3 m3/ha/an |
| `fr-web-draaf-bfc-presentation-foret-2017` | 4 (PRB-01..04) | Région : production 7,2 m3/ha/an, récolte 4,2 m3/ha/an, volume sur pied 217 m3/ha (moyenne nationale vers 170), chêne 40 % des surfaces |

Ambiguïté AMB-R : moyennes départementales ou régionales, qui ne décrivent aucun peuplement des Combes. Le document
2023 est verrouillé sans relevé (surtout des surfaces écrites avec une espace de milliers et des enjeux). Lecture IA,
`UNREVIEWED`, `activation NONE`.

## Contrôles

[`evidence/local-5d-n32-2026-12-11/controles.txt`](evidence/local-5d-n32-2026-12-11/controles.txt) : 8 citations
retrouvées, lint local 0 erreur ; les deux relevés passés au vrai `inventory_brochures.py` dans le conteneur
`runner` (contrôle de l'assistant, **pas** une validation Docker de l'utilisateur) : 7/7 PASS et 18/18 chacun.
