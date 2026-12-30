# Lot G148 (30/12/2026) : le menu vert de l'accueil sur tous les écrans — exécution LOCALE, PAS Docker

Suite du lot G147 (Loumaye veut le même style dans toute l'appli ; proposé dans le fil, écrit pendant son passage Docker dans une copie hors du dépôt).
- La colonne d'icônes de gauche (`frameRail`) devient le menu vert de l'accueil, avec les mêmes entrées dans le même ordre : Accueil, Gestion forestière, Création des PSG, Cartographie, Inventaires, Documents, Programme, Terrain, et le nom de la forêt ouverte en bas. L'entrée de l'écran affiché est surlignée.
- La bande du haut prend le même vert foncé. Entre 761 et 1100 px le menu redevient une colonne étroite d'icônes ; sous 760 px rien ne change (barre du bas du téléphone).
- Une fonction et un bloc CSS touchés dans `saisie.html` ; aucun autre fichier.
- Tests : `tests-unitaires.txt`, 363 tests OK sur le PC de l'utilisateur. Ce n'est pas une validation Docker.
- Vu dans le navigateur sur une copie, données TEST : rédaction, carte, programme, terrain, documents, En application (vue d'ensemble et inventaire), En transition, à 1440, 1280, 1000 et 375 px. Aucune erreur en console.
- Non essayé : nouveau PSG, découpage en unités, plan d'inventaire, RTG / CBPS.
- Empreintes : `empreintes.sha256`.
