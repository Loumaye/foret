# Lot G151 (30/12/2026) : dernier décalage entre le menu de l'accueil et celui des autres écrans — exécution LOCALE, PAS Docker

Remarque de Loumaye (30/12) : « il y a encore un décalage entre accueil et les autres ».
- Trouvé en comparant les deux menus élément par élément : les icônes faisaient 22 px ailleurs contre 24 px sur l'accueil, donc le texte était 2 px plus à gauche et l'icône 1 px plus bas ; et sous 1340 px de large, « Gestion forestière » passait sur deux lignes sur l'accueil seulement, ce qui décalait tout le bas du menu de 18 px.
- Correctif : icônes de 24 px partout ; dans le menu de 236 px (fenêtre de 1340 px ou moins), mêmes marges et même taille sur l'accueil et ailleurs, libellés sur une ligne.
- Mesuré dans le navigateur sur une copie : 42 mesures (colonne, marque, huit entrées avec icône, texte et police, séparateur, pied) identiques entre l'accueil et huit écrans (tableau de bord, carte, programme, terrain, documents, En application, En transition, plan d'inventaire), à 1280, 1366 et 1920 px de large.
- Reste différent, exprès : entre 901 et 1100 px de large, l'accueil garde le menu large et les autres écrans passent à la colonne étroite d'icônes, parce que la carte et les tableaux n'ont plus la place.
- Un seul fichier touché : `saisie.html`.
- Tests : `tests-unitaires.txt`, 363 tests OK sur le PC de l'utilisateur. Ce n'est pas une validation Docker.
- Empreintes : `empreintes.sha256`.
