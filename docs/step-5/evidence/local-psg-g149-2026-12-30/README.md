# Lot G149 (30/12/2026) : le cadre des autres écrans aligné sur l'accueil — exécution LOCALE, PAS Docker

Remarque de Loumaye (30/12) : « il y a une différence d'affichage entre accueil et les autres pages ».
- Au-dessus de 1100 px de large, tous les écrans ont le cadre de l'accueil : menu vert sur toute la hauteur avec « Appli PSG » en tête, même largeur (288 px, 236 px sous 1340 px), mêmes tailles et mêmes positions des entrées, forêt ouverte en bouton en bas, et bande claire en haut.
- Mesuré dans le navigateur : la colonne et les huit entrées sont aux mêmes positions, au pixel près, sur l'accueil et sur le tableau de bord (1672 px).
- Entre 761 et 1100 px : colonne étroite d'icônes sous une bande verte, comme au lot G148 ; sous 760 px, rien ne change.
- Reste différent, exprès : sur l'accueil la bande du haut porte la recherche et la cloche ; ailleurs elle porte la forêt ouverte et « Aller à une unité ».
- Un seul fichier touché : `saisie.html` (une fonction, un bloc CSS).
- Tests : `tests-unitaires.txt`, 363 tests OK sur le PC de l'utilisateur. Ce n'est pas une validation Docker.
- Vu dans le navigateur sur une copie, données TEST : tableau de bord, En application, carte, programme, à 1672, 1280 et 1000 px ; présence du menu sur Nouveau PSG, RTG / CBPS et le plan d'inventaire.
- Non essayé : le découpage en unités.
- Empreintes : `empreintes.sha256`.
