# Lot G113 : Coupes et Travaux en cartes, écran Économie, équipements dessinés (annexe 3)

Exécution **locale** sur le PC (Python 3.13), **PAS Docker**. La validation Docker reste à faire.

- Coupes et Travaux : une carte par unité (le tableau reste accessible par « Voir en tableau »).
- Économie : volume vendu et prix par coupe, coût à l'hectare par nature de travaux, tous saisis par le rédacteur (fichier `economie.json` du dossier de la forêt, hors Git). L'application multiplie et additionne seulement ; une ligne sans prix est dite non évaluable et n'est pas comptée. Rien ne va dans le PSG.
- Équipements : points (place de dépôt, barrière…) et tracés (piste, route…) dessinés sur la carte, enregistrés en Lambert-93 (`equipements.json`, hors Git), listés en annexe 3 avec la longueur des tracés ; non reportés sur les plans PNG (dit dans le PSG).
- Essai de bout en bout sur une copie (dossier temporaire) : brouillon produit avec deux équipements fictifs, contrôle PSG-G1 conforme.

Tests : `tests-unitaires.txt` (308 tests, OK).
