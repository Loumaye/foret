# Lot PSG-G110 (15/12/2026) : thème de l'écran Tarifs étendu à toute l'appli — local, PAS Docker

Demande de François le 15/12/2026 : « je veux que toute l'appli ait ce thème ».

- Une couche CSS commune en fin de feuille de style (aucune logique changée) : cartes arrondies avec ombre douce,
  chiffres et titres en Georgia vert, champs et listes à fond clair avec contour au focus, boutons principaux ombrés,
  bandeaux en dégradé, en-têtes de tableaux en petites capitales ; accueil (cartes, chiffres) aligné.
- Vérifié à l'œil dans le navigateur : accueil, tableau de bord, rubriques, peuplements, coupes, tarifs, Mon PSG.
- Tests : 300 OK (`tests-unitaires.txt`), exécution locale, PAS Docker.
