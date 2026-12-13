# Lot G80 — travaux du CBPS, corbeille, carte des parcelles — exécution LOCALE

Exécution locale du 2026-12-13 (pas une validation Docker). Demande de François : « il manque une liste plus exhaustive
de travaux pour les CBPS ; il manque un bouton pour supprimer n'importe quel projet (PSG, CBPS ou RTG) ; tu peux encore
améliorer la partie CBPS ».

- Travaux : 26 libellés en 5 familles, ajoutés au relevé du CBPS (hors Git, `works_groups`, lecture IA non vérifiée),
  chacun avec sa source : nomenclature du formulaire, texte du CBPS (page citée), liste des travaux du PSG de l'appli,
  ou usage courant hors nomenclature. Choix par familles à l'écran, plus « Autre, à préciser » (signalé à vérifier).
  Regarni, complément de régénération, semis artificiel et plantation de plançons comptent comme travaux de
  reconstitution après une coupe rase ou définitive.
- Corbeille (`tooling/psg/corbeille.py`) : « Supprimer » déplace un PSG de la liste (sauf l'ouvert), un dossier CBPS ou
  un dossier RTG dans `data/corbeille/` ; rien n'est effacé ; « Restaurer » le remet à sa place (refusé si la place est
  reprise) et remet le PSG dans la liste. Vider la corbeille reste un geste manuel.
- CBPS : contours cadastraux repris du PSG à la création (`cbps.attach_geom`), carte des parcelles colorée par
  peuplement dans l'étape Parcelles et dans le Word (`cbps.map_png`, échelle et nord) ; plafonds de la fiche choisie en
  étiquettes ; « Surface parcourue (ha) » à l'écran pour l'assiette du formulaire.
- Tests : `test_corbeille.py` (5) et `test_saisie.HttpTests.test_corbeille_routes_g80`.

Tests : `tests-unitaires.txt` (253 tests, OK).
