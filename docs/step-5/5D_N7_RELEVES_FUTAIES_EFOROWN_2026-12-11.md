# 5D-N7 — Relevés contrôlés : futaie régulière, futaie irrégulière et types de peuplements (eforOwn, nuit du 11/12/2026)

## Décision

Fin de la série eforOwn (lot `fr-web-other-copy-eforown-2019`) commencée en 5D-N2 et 5D-N3 : modules 13c (futaie
régulière), 13d (futaie irrégulière) et 13e (types de peuplements). Repères pédagogiques transfrontaliers, utiles pour
décrire les peuplements de l'inventaire : facteur d'élancement H/D, facteur d'espacement, nombre d'arbres
objectifs, catégories de grosseur PB/BM/GB/TGB, définitions du gaulis, du perchis et du bouquet, taux et rotations
d'éclaircie et de coupe jardinatoire. **UNREVIEWED, activation NONE.**

| Fichier (`sources/corpus/inventory/`) | Module | Énoncés | Ambiguïtés |
|---|---|---|---|
| `fr-web-eforown-futaie-reguliere.statements.json` | 13c | 13 | 2 |
| `fr-web-eforown-futaie-irreguliere.statements.json` | 13d | 14 | 2 |
| `fr-web-eforown-types-peuplements.statements.json` | 13e | 2 | 2 |

Point d'attention : le module 13e définit la hauteur dominante d'un peuplement régulier comme la hauteur moyenne des
100 plus gros arbres par hectare. La « hauteur dominante approchée » LiDAR des Combes (G10) est la moyenne des hauteurs
maximales de carrés de 10 m × 10 m ; une ambiguïté (AMB-H) rappelle que la correspondance n'est pas établie.

## Non retenu cette nuit

Un relevé de la clé ARCHI « Chênes et Hêtre » (une seule page) a été préparé mais **pas versé** : l'altération M12 de
l'auto-contrôle déplace un énoncé vers une autre page du PDF, ce qui est impossible sur un document d'une page ;
`run-5da` compterait l'altération comme non détectée et échouerait. Il faudrait adapter l'auto-contrôle (décision à
prendre), le relevé attend dans le bloc-notes de travail.

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n7-2026-12-11/controles-locaux.txt`](evidence/local-5d-n7-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les trois relevés (21/21) ; auto-contrôle 18/18 sur chacun. Non exécuté dans `run-5da` (N1-Q4).
