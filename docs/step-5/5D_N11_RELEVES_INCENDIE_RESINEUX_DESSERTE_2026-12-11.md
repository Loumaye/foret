# 5D-N11 — Relevés contrôlés : incendies, résineux, desserte (fiches de gestion CNPF IFC, nuit du 11/12/2026)

## Décision

Fiches techniques Gestion 14 (incendies), 17 (éclaircir et élaguer les résineux) et 12 (desserte) du CNPF
Île-de-France Centre-Val de Loire (2023). **UNREVIEWED, activation NONE** ; aucun prix relevé (la fiche 17 donne un coût
d'élagage, non relevé).

| Fichier (`sources/corpus/inventory/`) | Fiche | Énoncés | Ambiguïtés |
|---|---|---|---|
| `fr-web-ifc-incendies.statements.json` | 14, les incendies en forêt | 9 | 2 |
| `fr-web-ifc-resineux-eclaircie-elagage.statements.json` | 17, résineux : éclaircir et élaguer | 13 | 1 |
| `fr-web-ifc-desserte.statements.json` | 12, la desserte forestière | 6 | 2 |

La fiche 14 résume des **obligations légales** (débroussaillement dans un rayon de 50 m et sur 3 m le long des voies à
moins de 200 m d'une forêt classée à risque ; reconstitution de l'état boisé dans les 5 ans) : elles sont relevées
telles qu'écrites avec l'ambiguïté AMB-O (texte en vigueur et périmètre non vérifiés, aucune conclusion juridique pour
les Combes ; le classement incendie des Combes relève de PSG-G7b). Les normes de desserte sont écrites « en forêt de
plaine » (AMB-P).

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n11-2026-12-11/controles-locaux.txt`](evidence/local-5d-n11-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les trois relevés (21/21) ; auto-contrôle 18/18 sur chacun. Non exécuté dans `run-5da` (N1-Q4).
