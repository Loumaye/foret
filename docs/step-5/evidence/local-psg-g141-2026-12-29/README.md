# Lot G141 (29/12/2026) : fond de carte sur la carte de la gestion — exécution LOCALE, PAS Docker

Demande de Loumaye (29/12, « il manque un fond de carte ») : la carte de la rubrique « Carte » de « En application » reçoit les mêmes fonds que l'écran Carte (photo aérienne, infrarouge, plan IGN, relief, hauteur des arbres), par la route existante `/api/fond`.
- La photo aérienne est affichée d'office à la première ouverture ; un menu sur la carte permet de changer de fond ou de l'enlever.
- Page seulement : aucune route ni donnée nouvelle, mêmes tuiles et même cache que l'écran Carte.
- Tests : `tests-unitaires.txt`, 342 tests OK sur le PC de l'utilisateur. Ce n'est pas une validation Docker.
- Vu dans le navigateur sur une copie du dossier de la forêt : photo aérienne et plan IGN affichés, « aucun » enlève le fond. Pas de relecture croisée pour ce petit lot.
- Empreintes : `empreintes.sha256`.
