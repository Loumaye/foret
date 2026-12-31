# Lot G160 (31/12/2026) : impression de l'état de la flore corrigée : exécution LOCALE, PAS Docker

Troisième et dernier lot de la vérification des impressions (après G158, bilan annuel, et G159, calendrier).
Il ne porte que sur ce qui sort sur le papier pour l'écran « Flore : où en est-on ». Aucun compte, aucun texte, aucune règle de la flore n'est changé.
Le module flore n'est pas terminé : la feuille continue de le dire, en tête de la première page et maintenant au bas de chaque page.

## Ce que la recherche avait trouvé (13 défauts)

- FL-1 (grave) : tableaux coupés net au bord droit, dernière colonne perdue.
- FL-2 (grave) : barres de défilement imprimées, dont une en travers d'une ligne de texte.
- FL-3 (grave) : un nom long d'un seul tenant chassait deux colonnes hors du cadre.
- FL-4 (gênant) : dernière feuille presque vide (le seul bas du cadre).
- FL-5 (gênant) : sous-titre coupé en deux entre deux pages.
- FL-6 (gênant) : en-tête de tableau seul en bas de page, ligne isolée.
- FL-7 (gênant) : à partir de la page 2, ni forêt, ni date, ni numéro de page.
- FL-8 (gênant) : codes d'unité coupés au trait d'union, guillemet seul sur sa ligne.
- FL-9 (gênant) : noms « tels qu'écrits » imprimés en capitales (« HOUX », « Houx » et « houx » ne se distinguaient plus).
- FL-10 (mineur) : avec Ctrl+P, quand l'état n'a pas pu être lu, l'écran brut sortait avec le menu.
- FL-11 (mineur) : titres des cartes à tableau décalés.
- FL-12 (mineur) : filets pâles des avertissements et des encadrés « vide ».
- FL-13 (mineur) : une règle d'impression sans effet sur les légendes des tableaux.

## Ce qui est corrigé (impression seulement)

- La copie imprimée perd ce qui ne vaut que pour l'écran : boîtes à défilement (donc plus de barre imprimée ni de colonne coupée), largeurs minimales des tableaux,
  marges de la page d'écran (donc plus de dernière feuille vide), retrait des titres des cartes à tableau.
- Tableaux à la largeur de la feuille, une largeur par colonne (donnée par la vue dans `--fl-w`, lue par la feuille d'impression seulement) ; tout texte passe à la ligne ;
  un nom d'un seul tenant se coupe dans sa colonne ; la colonne « Relire », qui ne contient que des boutons, n'est pas imprimée ; nombres alignés à droite comme à l'écran.
- En-tête de tableau répété et gardé avec sa première ligne ; titres et sous-titres jamais coupés ni laissés seuls ; avertissements et encadrés gardés entiers, filets noirs.
- Le nom est imprimé tel qu'écrit, et non en capitales.
- Dans la copie seulement : l'espace des guillemets devient insécable ; un code à trait d'union qui contient un chiffre (« 12-T12 », « 2026-12 ») ne se coupe plus à son trait d'union.
  Aucun autre caractère n'est changé, et l'écran garde ses textes tels quels.
- Au bas de chaque feuille : « État de la flore au <date> · <forêt> · module flore non terminé » à gauche, « page N sur M » à droite (dans la règle de page posée le temps d'imprimer, retirée ensuite).
- Avec Ctrl+P, les états « lecture en cours » et « n'a pas pu être lu » sortent comme une feuille (ligne d'en-tête, rappel, message), sans menu ni bouton.
- La règle sans effet sur les légendes est retirée : les légendes restent cachées comme à l'écran, le titre de chaque carte nomme déjà son tableau.
- `tooling/psg/test_flore_etat.py` : un test de plus, `test_impression_sur_papier`.

## Contrôles faits (locaux)

- 19 cas tirés en PDF et regardés : données d'essai (bouton et Ctrl+P, identiques au pixel près), 170 lignes sur 12 unités (bouton et Ctrl+P), 300 lignes sur 27 unités avec textes longs et 60 pages de relecture,
  noms de 60 lettres sans espace, textes longs, aucune ligne de flore, relecture non évaluable, aucune unité, état illisible, lecture en cours, relecture ouverte par-dessus, nom de forêt très long,
  dates écrites autrement, 121 à 124 noms.
  Aucun texte hors de la feuille, aucun mot suspect, corps de 8 à 18 pt, aucune feuille presque vide, 0 erreur de page.
  Les seuls traits signalés au bas d'une feuille sont les bordures de la dernière ligne d'un tableau qui remplit exactement sa page.
- Nombre de feuilles : données d'essai, 5 avant et 4 après ; 170 lignes sur 12 unités, 8 et 8 ; cas le plus chargé, 15 avant et 16 après (les colonnes qui étaient coupées sont maintenant imprimées).
- Recherche dans les PDF d'une ligne finissant par un trait d'union : plus aucun code d'unité coupé ; restent des mots composés sans chiffre (« mi-avril »), coupés comme le veut l'usage.
- Écrans comparés avec et sans la correction, dans le même navigateur : état de la flore à 1440 px et à 390 px, état chargé, état aux textes longs, état illisible,
  bilan annuel et calendrier à 1440 px et à 390 px : neuf écrans identiques au pixel près. L'état de la flore est aussi identique à l'image de référence prise avant les trois lots.
- Impressions du bilan annuel (3 pages) et du calendrier (3 pages) : identiques au pixel près avec et sans la correction.
- Après un tirage, la page retrouve son état : plus de classe `fl-printing`, plus de copie `#fl-print`, plus de feuille `ba-page`.
- `node --check` sur le script de la page : OK. Suite complète dans le dépôt : `tests-unitaires.txt`, 424 tests OK. Ce n'est PAS une validation Docker.

## Ce qui n'est pas dans ce lot

- À l'écran, les noms « tels qu'écrits » restent affichés en capitales et les codes d'unité se coupent encore au trait d'union : ce lot ne touche pas à l'écran. À proposer au propriétaire.
- Avec l'écran de relecture ouvert par-dessus l'état de la flore, Ctrl+P imprime l'état de la flore et non la relecture : comportement d'avant, non changé.

## Limites connues

- Un en-tête de tableau peut être suivi d'une seule ligne au bas d'une page.
- Au bas des feuilles, le nom de la forêt est coupé à 60 caractères.
- Les zones de marge (« page N sur M ») ne sont imprimées que par les navigateurs qui les connaissent.
- Tirages faits avec Edge sans fenêtre sur ce poste ; aucune imprimante réelle ni autre navigateur n'a été essayé.
- Les scénarios chargés sont fabriqués dans la mémoire de la page d'essai (noms d'essai sans valeur botanique) ; rien n'a été enregistré. La seule requête refusée par le banc est la lecture d'une page du livre
  par l'écran de relecture du scénario « relecture ouverte par-dessus ».

## Journal des tests

Le journal local `tests-unitaires.txt` passe par le filtre qui remplace le nom du dossier de compte Windows par `<compte>` (0 ligne restante).
