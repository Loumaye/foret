# 5D-N8 — Relevés contrôlés : fiches de gestion 6, 7, 13 et 16 du CNPF Île-de-France Centre (nuit du 11/12/2026)

## Décision

Suite des fiches techniques Gestion du CNPF Île-de-France Centre-Val de Loire (2e édition, 2023 ; lot
`fr-web-cnpf-pub-ifc-fiches-gestion-2023`), choisies pour l'inventaire et les travaux des Combes : description des
peuplements (6), régénération des chênes en futaie régulière (7), cloisonnements (13), taille et élagage des feuillus
(16). **UNREVIEWED, activation NONE** ; repères d'une autre région que celle du SRGS applicable aux Combes ; aucun prix
relevé.

| Fichier (`sources/corpus/inventory/`) | Fiche | Énoncés | Ambiguïtés |
|---|---|---|---|
| `fr-web-ifc-description-orientations.statements.json` | 6, description et orientations sylvicoles | 12 | 3 |
| `fr-web-ifc-regeneration-chenes.statements.json` | 7, régénération des chênes | 18 | 1 |
| `fr-web-ifc-cloisonnements.statements.json` | 13, cloisonnements | 11 | 2 |
| `fr-web-ifc-taille-elagage.statements.json` | 16, taille et élagage des feuillus | 15 | 1 |

Points d'attention déclarés en ambiguïté :
- **Catégories de grosseur** : la fiche 6 donne les mêmes limites pour les résineux et les feuillus (BM jusqu'à
  47,5 cm, TGB à partir de 57,5 cm, lecture visuelle de la figure) alors que le module eforOwn 13d (5D-N7) écrit 42,5 cm
  pour les résineux et 67,5 ou 62,5 cm pour les TGB ; la limite à retenir pour les Combes n'est pas tranchée.
- Fiche 13 : l'intervalle « 12 à 25 m » est présenté sous « largeur recommandée » sans dire s'il s'agit d'un espacement.

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n8-2026-12-11/controles-locaux.txt`](evidence/local-5d-n8-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les quatre relevés (28/28) ; auto-contrôles 19/19 (fiche 6, qui porte un énoncé VISUAL) et 18/18.
Non exécuté dans `run-5da` (N1-Q4).
