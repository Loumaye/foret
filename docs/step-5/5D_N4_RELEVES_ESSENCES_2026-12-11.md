# 5D-N4 — Relevés contrôlés : robinier, chênes, éclaircie des jeunes feuillus (nuit du 11/12/2026)

## Décision

Suite de 5D-N2 et 5D-N3, même format et mêmes contrôles. Documents choisis pour les essences des Combes : robinier
(unités T8 et T9, dépérissantes) et chênes, plus l'éclaircie des jeunes peuplements feuillus. **Relevés UNREVIEWED,
activation NONE** ; aucun prix relevé (aucun tarif) ; les choix déjà validés pour les Combes (robiniers replantés à la
récolte, fiche 1.2 ; chêne non précisé `quercus_spp`) ne sont pas touchés.

## Relevés

| Fichier (`sources/corpus/inventory/`) | Document (lot) | Énoncés | Ambiguïtés ouvertes |
|---|---|---|---|
| `fr-web-bfc-robinier-2014.statements.json` | « Le robinier faux-acacia : un arbre à redécouvrir », CRPF de Bourgogne, 2014 (`fr-web-cnpf-essences-bfc-fiches`) | 25 | 3 |
| `fr-web-ifc-essence-robinier.statements.json` | Fiche Essence 6 du CNPF IFC, le robinier (`fr-web-cnpf-essences-ifc-fiches-2023`) | 14 | 4 |
| `fr-web-ifc-essence-chenes.statements.json` | Fiche Essence 1 du CNPF IFC, chênes pédonculé, sessile, pubescent (même lot) | 4 | 2 |
| `fr-web-ifc-eclaircie-jeunes-feuillus.statements.json` | Fiche Gestion 15 du CNPF IFC, éclaircir les jeunes peuplements feuillus (`fr-web-cnpf-pub-ifc-fiches-gestion-2023`) | 10 | 2 |

Points utiles : la plaquette bourguignonne relie la fertilité à la hauteur dominante d'un taillis de robinier de 10 ans
(14, 11 et 6 m en légende ; « plus de 10 mètres » requis pour viser le bois d'œuvre), donne 150 à 300 tiges/ha à
détourer selon le sol, l'itinéraire de rattrapage des taillis de 25 à 35 ans et le balivage ; les densités de plantation
diffèrent entre les deux documents (2000 à 2500 plants/ha en Bourgogne, 1200 à 1700 tiges/ha au CNPF IFC), ambiguïté
déclarée. Le prix écrit dans la plaquette (2014) n'est pas relevé.

Conventions de saisie (le contrôle B06 lit le premier nombre de `raw`, sans signe ni séparateur de milliers, et compare
`raw` à l'extrait sans les espaces) : « -23°C » est relevé avec le nombre 23 et l'unité « °C sous zéro » ; « 2 500 » et
« 1 100 » sont saisis « 2500 » et « 1100 » dans `raw`, avec une note dans l'unité.

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n4-2026-12-11/controles-locaux.txt`](evidence/local-5d-n4-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les quatre relevés (28/28) ; auto-contrôle 18/18 sur chacun. Non exécuté dans `run-5da` (N1-Q4).
