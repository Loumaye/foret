# Lot G163 : défauts gênants de la visite des écrans (31/12/2026), essai LOCAL, PAS Docker

Suite du lot G162 : les 36 autres défauts gênants confirmés sont repris (tableaux qui débordent, colonnes écrasées, filtres sans effet ou trompeurs, comptes contradictoires, messages manquants).

- Rédaction : compte des rubriques unique (27, couverture à part), avertissement « brouillon plus ancien » aussi sur l'écran Rubriques, clic sur un numéro qui mène à la rubrique, station de chaque unité lisible, travaux répétés écrits année par année, itinéraires 8.1 et 8.2 nommés avec leur avis de la matrice (même colonne « 8.1/8.2 » que `propositions.py`), filtres des coupes et travaux.
- Terrain : relevés reçus listés même quand le Wi-Fi est coupé, « recherche non faite » au lieu de « 0 nom retrouvé » sans liste, colonnes des tableaux Flore et Sol.
- Gestion et carte : tuiles, bande des années, choix du fond hors de la carte, tableaux des bilans.
- Tarifs : un tarif choisi mais absent du PC est dit ; le choix enregistré n'est pas effacé.
- Plan d'inventaire et Nouveau PSG : tableaux dans leur carte, champs visibles.

Contrôles : écrans changés tirés avec Edge à 1440 et 1280 px sur données d'essai et regardés, sauf le tableau des parcelles de « Nouveau PSG », modifié sans avoir été retiré. 433 tests locaux OK, un processus par fichier de tests, dont 3 nouveaux (`test_g163.py`, avec un contrôle de syntaxe du script de la page). Le nom du compte Windows est masqué.

## Reste

- À 1440 et 1280 px, les tableaux Flore et Sol (en mode tableau) défilent encore de côté : colonnes lisibles, mais pas toutes visibles à la fois.
- À 1280 px, le tableau « Unités de ce type » (Peuplements), la grille du programme et un tableau des bilans défilent encore un peu.
- Les réglages de mise en page des écrans de gestion et de la carte sont limités aux fenêtres de plus de 900 px. Les textes corrigés valent partout.
- Le module flore n'est pas terminé.
