# 5D-N21 — Relevés : diagnostic de station et relevé floristique du guide des habitats de la région Centre (2023)

## Décision

Première partie du guide « Valorisation des stations et des habitats forestiers » de la région Centre (CNPF,
2e édition, septembre 2023), copie remise par l'utilisateur (lot 5D-N1) : 9 énoncés courts relevés tels qu'écrits,
limités au protocole de diagnostic (choix de l'emplacement, tarière, cas particuliers, hydromorphie), aux conditions
du relevé floristique (400 m² environ, rayon de 11 m) et aux exigences pluviométriques citées pour le douglas et le
hêtre. UNREVIEWED, activation NONE. Les fiches d'habitats, les listes d'espèces et la seconde partie du guide ne sont
pas relevées ; aucune station ni aucun habitat n'est attribué aux Combes ; le module flore reste très loin d'être
terminé et rien n'y est adopté (AMB-F).

| Fichier (`sources/corpus/inventory/`) | Énoncés | Ambiguïtés |
|---|---|---|
| `fr-cnpf-pub-guide-habitats-centre-2023.statements.json` | 9 | 3 |

Les exigences pluviométriques divergent selon les sources (douglas : plus de 700 mm ici, 700 à 1 000 mm en 2011,
800 mm en Morvan) : AMB-P, non tranché.

## Outillage

Les inventaires de publications remises par l'utilisateur portent le préfixe `fr-cnpf-pub-` (celui de leur lot) ;
`tooling/corpus/run-5da.sh` contrôle désormais aussi `fr-cnpf-pub-*.statements.json` avec les mêmes contrôles
(B01–B07 et auto-contrôle), sans autre changement.

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n21-2026-12-11/controles-locaux.txt`](evidence/local-5d-n21-2026-12-11/controles-locaux.txt) :
B01–B07 PASS (7/7) ; auto-contrôle 18/18 ; syntaxe de `run-5da.sh` vérifiée (`bash -n`). Non exécuté dans `run-5da`
(N1-Q4).
