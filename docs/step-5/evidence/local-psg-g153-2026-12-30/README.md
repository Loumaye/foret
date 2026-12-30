# Lot G153 (30/12/2026) : écrans de rédaction du PSG refaits dans le style de l'accueil — exécution LOCALE, PAS Docker

Choix de Loumaye (30/12) parmi six pistes : « 3 », refaire les écrans de rédaction du PSG, restés dans leur ancienne présentation sous le nouveau menu vert.

- Cadre de la rédaction : fond clair de l'accueil, menu blanc intérieur en colonne arrondie (icône, libellé, compteur en pastille, entrée courante en vert doux), fil d'Ariane sur une ligne, bouton « Enregistrer » vert. Plus de titres en Georgia sur les écrans de rédaction.
- Tableau de bord : en-tête avec la forêt et la période, quatre tuiles avec icône (l'anneau d'avancement est gardé), « Prochaines étapes » en lignes cliquables, types de peuplement, coupes par année, « Mon parcours » (la même carte que l'accueil, mêmes critères), contrôles de cohérence, avancement par chapitre, validations. Aucun nombre nouveau : tout vient de données déjà présentes dans la fiche.
- Rubriques : avancement par chapitre en tuiles, liste des rubriques en colonne blanche à côté de la rubrique choisie (deux colonnes dès 1280 px), état en pastille.
- Rien ne change dans ce qui est enregistré, dans les contrôles ni dans les appels au serveur. Un seul fichier touché : `saisie.html`.
- Relecture croisée (trois relecteurs, un vérificateur chacun) : 16 constats, dont deux doublons, 14 corrigés (compte des rubriques qui contredisait le tableau de bord, titre affiché deux fois, pluriels, couleur « à compléter », rubrique choisie absente de la liste, carte des coupes vide, tuiles trop étroites vers 1536 px, etc.).
- Essai dans le navigateur sur une copie, à 1100, 1280, 1366, 1536, 1920 px et 375 px : seize écrans de rédaction ouverts, aucun titre en Georgia, aucun débordement en largeur, aucune erreur dans la console.
- Tests : `tests-unitaires.txt`, 363 tests OK sur le PC de l'utilisateur. Ce n'est pas une validation Docker.
- Empreintes : `empreintes.sha256`.
