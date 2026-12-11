# 5D-N18 — Relevés visuels : vers la futaie irrégulière de douglas, élagage du douglas (plaquettes scannées, nuit du 11/12/2026)

## Décision

Deux plaquettes scannées remises par l'utilisateur (lots 5D-D3), sans couche texte : `text_layer: scan`, **tous les
énoncés sont des lectures visuelles de l'assistant, à relire sur le scan**. UNREVIEWED, activation NONE ; aucune
valeur appliquée aux Combes. Avec 5D-N17, les quatre plaquettes scannées du dossier sont relevées.

| Fichier (`sources/corpus/inventory/`) | Document | Énoncés | Ambiguïtés |
|---|---|---|---|
| `fr-cnpf-brochure-douglas-futaie-irreguliere-2013.statements.json` | Vers la futaie irrégulière de douglas (CRPF de Bourgogne, septembre 2013) | 12 | 3 |
| `fr-cnpf-brochure-douglas-elagage.statements.json` | L'élagage du douglas : prenez de la hauteur ! (CNPF, vers 2016-2017) | 7 | 2 |

Exclusions volontaires : dans la brochure élagage, les prix de matériel et d'élagage, la TVA, les calculs de taux de
rentabilité et les volumes lus dans le tarif Chaudé n°17 (pages 4 et 5) ne sont pas relevés, ni le tableau de
classement des bois ronds adapté d'une norme (page 2). Deux énoncés écrits en lettres, sans chiffre, ne sont cités
qu'en note : l'approximation « volume sur pied ≈ surface terrière × tiers de la hauteur des dominants » (plaquette
2013, page 3 ; ni tarif ni formule de l'application) et « diamètre de récolte au moins trois fois le diamètre élagué ».

Le capital conseillé du douglas irrégulier varie selon les sources (30 à 35 m²/ha ici, 35 à 40 m²/ha en Morvan vers
2008, 25 à 35 m²/ha dans la fiche BFC de 2023) et les catégories de grosseur sont données par centres de classe (bois
moyen 30 à 40 cm, gros bois 45 à 65 cm, très gros bois 70 cm et plus) : AMB-G et AMB-C, non tranchés.

## Contrôles (locaux, **pas Docker**)

[`evidence/local-5d-n18-2026-12-11/controles-locaux.txt`](evidence/local-5d-n18-2026-12-11/controles-locaux.txt) :
B01–B07 PASS sur les deux relevés (14/14) ; auto-contrôle 18/18 sur chacun. Non exécuté dans `run-5da` (N1-Q4).
