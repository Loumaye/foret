# Lot G150 (30/12/2026) : même police dans le menu sur tous les écrans — exécution LOCALE, PAS Docker

Remarque de Loumaye (30/12) : les polices du menu (Accueil, Gestion forestière, …, Terrain) différaient d'un écran à l'autre.
- Cause : sur la carte, le pôle de gestion, la transition, le nouveau PSG, RTG / CBPS et le plan d'inventaire, la règle « .hm:not(#app-frame) button { font:inherit } » l'emportait sur la taille et la graisse du menu (16 px normal au lieu de 16,5 px demi-gras).
- Correctif : taille et graisse du menu imposées (CSS seulement, quatre déclarations).
- Mesuré dans le navigateur sur une copie, à 1440 px : police, taille, graisse, interligne, position et hauteur de la première entrée, de la marque et du bouton de la forêt sont identiques sur l'accueil et sur dix écrans (tableau de bord, carte, programme, terrain, documents, En application, En transition, nouveau PSG, RTG / CBPS, plan d'inventaire).
- Tests : `tests-unitaires.txt`, 363 tests OK sur le PC de l'utilisateur. Ce n'est pas une validation Docker.
- Non essayé : le découpage en unités ; la colonne étroite (761 à 1100 px) n'a pas été remesurée.
- Empreintes : `empreintes.sha256`.
