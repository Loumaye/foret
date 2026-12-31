# Lot G161 (31/12/2026) : écran « Flore : où en est-on », noms affichés tels qu'écrits : exécution LOCALE, PAS Docker

Petit lot d'écran, né de la vérification des impressions (G158 à G160). Cette fois c'est l'écran qui change, pas le papier.
Aucun compte, aucun texte, aucune règle de la flore n'est changé. Le module flore n'est pas terminé, l'écran continue de le dire.

## Ce qui était vu à l'écran

- La colonne « Nom tel qu'écrit » s'affichait en capitales (règle générale des en-têtes de tableau, appliquée aussi aux en-têtes de ligne) :
  « HOUX », « Houx » et « houx », que l'application compte pourtant comme trois écritures, s'affichaient de la même façon. Le nom n'était donc pas montré tel qu'écrit.
- Un code d'unité se coupait à son trait d'union (« 1-T1, 2- » puis « T2 »).
- Sur un écran d'ordinateur, les en-têtes tenus sur une seule ligne rendaient les tableaux plus larges que leur carte : la dernière colonne demandait de faire défiler.

## Ce qui est corrigé

- Le nom s'affiche tel qu'écrit, à toutes les largeurs (la page l'écrivait déjà tel quel : seule la mise en capitales à l'affichage est retirée).
- Dans la colonne « Unités » du tableau des noms, un code court (14 caractères au plus) reste sur une ligne.
- À partir de 1100 px de large : les en-têtes passent à la ligne entre deux mots et les tableaux tiennent dans leur carte.
  En dessous de 1100 px rien d'autre ne change : les tableaux défilent comme avant.
- `tooling/psg/test_flore_etat.py` : un test de plus, `test_ecran_noms_tels_qu_ecrits`.

## Contrôles faits (locaux)

- Mesure dans la page, à 1440, 1280, 1100, 1000 et 390 px, dans quatre cas (données d'essai ; 300 lignes sur 27 unités ; textes longs ; cas le plus chargé) :
  à 1100 px et plus, aucun tableau plus large que sa carte ; en dessous, les trois mêmes tableaux qu'avant défilent ; aucun nom en capitales dans aucun cas ; 0 erreur de page.
- Images de l'écran regardées à 1440 px et à 1100 px (données d'essai et cas chargé) : les quatre tableaux entiers, « ALISIER TORMINAL », « Alisier torminal » et « Alisier-torminal » distincts, codes entiers.
  Une première version laissait la colonne « Page imprimée » se réduire à une lettre par ligne : vue sur l'image, corrigée (un mot ne se coupe que s'il ne tient pas).
- Impressions de l'état de la flore, 8 cas retirés : identiques au pixel près à celles du lot G160.
- Écrans du bilan annuel, du calendrier (1440 et 390 px) et de l'état illisible de la flore : identiques au pixel près.
- `node --check` sur le script de la page : OK. Suite complète dans le dépôt : `tests-unitaires.txt`, 425 tests OK. Ce n'est PAS une validation Docker.

## Limites connues

- Entre 800 et 1100 px de large, les tableaux défilent encore de côté, comme avant.
- Un nom d'un seul tenant plus long que sa colonne élargit le tableau, qui défile alors (comme avant) ; sur le papier il se coupe dans sa colonne.
- Les autres tableaux de l'application gardent leurs en-têtes de ligne en capitales : ce lot ne touche que l'écran de la flore.
- Contrôlé avec Edge sans fenêtre sur ce poste, pas sur un téléphone réel.

## Journal des tests

Le journal local `tests-unitaires.txt` passe par le filtre qui remplace le nom du dossier de compte Windows par `<compte>` (0 ligne restante).
