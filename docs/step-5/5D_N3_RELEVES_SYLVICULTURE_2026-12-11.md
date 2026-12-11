# 5D-N3 — Relevés contrôlés : taillis, mélanges futaie-taillis, conversion, dégâts de gibier (nuit du 11/12/2026)

## Décision

Suite de 5D-N2, même format et mêmes contrôles (`inventory_brochures.py`, B01–B07 et auto-contrôle). Documents choisis
parce qu'ils décrivent les peuplements dominants des Combes (taillis, mélanges futaie-taillis de chêne, robinier) et le
renouvellement sous pression du gibier. **Relevés UNREVIEWED, activation NONE** : aucun repère n'est transformé en seuil,
en règle ou en proposition de coupe ; les règles validées du moteur de propositions (SRGS BFC 2023) ne sont pas touchées.

## Relevés

| Fichier (`sources/corpus/inventory/`) | Document (lot) | Énoncés | Ambiguïtés ouvertes |
|---|---|---|---|
| `fr-web-ifc-amelioration-taillis.statements.json` | Fiche Gestion 18 du CNPF IFC, l'amélioration des taillis (`fr-web-cnpf-pub-ifc-fiches-gestion-2023`) | 10 | 3 |
| `fr-web-ifc-melanges-futaie-taillis.statements.json` | Fiche Gestion 19, que faire dans les mélanges futaie taillis ? (même lot) | 16 | 2 |
| `fr-web-ifc-conversion-futaie-irreguliere.statements.json` | Fiche Gestion 20, convertir son mélange futaie-taillis en futaie irrégulière (même lot) | 15 | 2 |
| `fr-web-eforown-taillis.statements.json` | eforOwn 13a, le taillis : diagnostic et gestions envisagées (`fr-web-other-copy-eforown-2019`) | 13 | 3 |
| `fr-web-eforown-melange-futaie-taillis.statements.json` | eforOwn 13b, le mélange futaie-taillis (même lot) | 12 | 3 |
| `fr-web-efg-inventaire-couvert-continu.statements.json` | Fiche et notice d'inventaire des dégâts du grand gibier en couvert continu (`fr-web-other-demarche-equilibre-foret-gibier`) | 12 | 2 |

Contenu, en bref : taillis améliorable (50 belles tiges/ha), désignation de 50 à 80 tiges d'avenir/ha, première éclaircie
de taillis (hauteurs, 20 à 30 % du volume, 40 à 70 stères/ha), rotations des éclaircies ; repères de surface terrière des
mélanges futaie-taillis (4, 8, 15, 18 à 25, 20 m²/ha), prélèvements et rotations en conversion régulière ou irrégulière,
sous-étage de 1 à 3 m²/ha, accroissement écrit de 0,3 m²/ha/an pour un peuplement de chênes ; catégories de grosseur et
facteur d'élancement H/D d'eforOwn ; protocole gibier en couvert continu (30 placettes, rayons 2, 4 et 10 m, classes de
hauteur H1 et H2, 25 m de la bordure). Le coût écrit dans la fiche 20 n'est pas relevé (aucun tarif).

Les fiches IFC renvoient au SRGS du Centre-Val de Loire et de l'Île-de-France (ambiguïté AMB-R de chaque relevé) : leur
transposition en Bourgogne-Franche-Comté n'est pas écrite et reste une décision de l'utilisateur.

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n3-2026-12-11/controles-locaux.txt`](evidence/local-5d-n3-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les six relevés (42/42) ; auto-contrôle 18/18 altérations détectées sur chacun. Les relevés sont pris
par la boucle `fr-web-*.statements.json` de `run-5da.sh` (5D-N2), non exécutée tant que N1-Q4 n'est pas tranchée.
