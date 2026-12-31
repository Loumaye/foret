# Lot G159 (31/12/2026) : impression du calendrier de gestion corrigée : exécution LOCALE, PAS Docker

Suite du lot G158 (bilan annuel). Même demande de Loumaye : vérifier ce qui sort sur le papier pour les documents imprimables livrés sans tirage regardé.
Ce lot ne porte que sur le calendrier de gestion. L'état de la flore vient dans un lot à part.

## Ce que la recherche avait trouvé (14 défauts)

- CG-1 (grave) : 22 colonnes égales de 12 mm ; mots, dates et noms de peuplement hachés toutes les 3 à 5 lettres.
- CG-2 (gênant) : une à trois unités par page et grands blancs ; 30 pages pour 30 unités.
- CG-3 (gênant) : ligne d'unité plus haute que la page, coupée ; la suite arrivait sans le nom de l'unité.
- CG-4 (grave) : une intervention plus haute que la page était tranchée et imprimée sur l'en-tête répété.
- CG-5 (mineur) : en-tête de la grille seul en bas de page.
- CG-6 (gênant) : légende placée après la grille, parfois coupée entre deux pages.
- CG-7 (gênant) : titres séparés de ce qu'ils annoncent.
- CG-8 (grave) : liste « Cette année », nature longue tronquée par « … ».
- CG-9 (gênant) : nature et état en toutes lettres dans chaque case, tous deux en gras.
- CG-10 (gênant) : dernière feuille presque vide.
- CG-11 (mineur) : consigne d'écran imprimée (« Cliquez sur une intervention … »).
- CG-12 (mineur) : filtre du tirage écrit une seule fois, en petit.
- CG-13 (mineur) : bordures de couleur et traits arrondis de l'écran.
- CG-14 (mineur) : tailles de texte à l'envers, petits tableaux « Fait en N » dépareillés.

## Le choix de mise en page (à dire au propriétaire : le papier n'est plus la copie exacte de l'écran)

Sur 21 années en A4 paysage, une colonne d'année fait 11 mm : aucun texte n'y tient sans être haché. Sur le papier seulement :

- la grille devient une vue d'ensemble : dans chaque case, un signe par intervention (le même qu'à l'écran), suivi de C pour une coupe ou de T pour des travaux ;
  la colonne des unités fait 42 mm, avec le code et le peuplement sur la même ligne ;
- la légende est imprimée avant la grille, avec C et T ;
- le texte entier (« Coupe : … » ou « Travaux : … », l'état, l'unité) est imprimé juste après, année par année, trois années par rangée. C'est la liste que l'écran étroit montre déjà.
  Si rien n'est à placer dans la grille, ce détail n'est pas imprimé.

L'écran ne change pas. Rien n'est calculé de plus : mêmes lignes, mêmes états, mêmes mots.

## Le reste des corrections (impression seulement)

- En-tête de la grille gardé avec sa première ligne ; légende, sous-titres et « Fait en N » gardés avec ce qu'ils annoncent ; une carte qui ne contient qu'un encadré « rien » ne se coupe pas.
- Liste « Cette année » : une nature longue passe à la ligne au lieu d'être tronquée.
- La consigne « Cliquez sur une intervention … » n'est plus imprimée ; le papier a sa propre phrase.
- Filtre du tirage redit en clair : sous le titre, dans « Cette année », dans la pastille de la grille, dans le titre du détail, dans le pied de document et au bas de chaque feuille.
- Les deux remarques sur la grille (année en cours hors de la période, ligne qui vise plusieurs unités) passent juste sous la grille.
- Bordures en noir, coins droits, tailles de texte remises dans l'ordre, tableaux « Fait en N » aux colonnes alignées, pastilles des cartes imprimées.
- Au bas de chaque feuille : « Calendrier de gestion · <forêt> » (et le filtre) à gauche, « page N sur M » à droite.
- Ce qui n'est écrit que pour le papier porte la classe `cg-po`, cachée à l'écran ; ce qui ne sert qu'à l'écran porte `cg-so`. Toutes les règles ajoutées sont dans le bloc `@media print` du calendrier et commencent par `html.cg-printing`.
- `tooling/psg/test_calendrier.py` : un test de plus, `test_impression_sur_papier`.

## Contrôles faits (locaux)

- 15 cas tirés en PDF et regardés page par page : données d'essai (bouton et Ctrl+P), forêt de 30 unités sur 21 ans, PSG de 10 ans chargé, filtres (une unité, coupes, unité et coupes, une unité de la forêt chargée),
  natures de 164 à 200 caractères, sous-titres en bas de page, lignes hors période, programme vide, nom de forêt très long.
  Aucun texte hors de la feuille, aucun mot suspect, corps de 7 à 17 pt, 0 écriture demandée au serveur d'essai, 0 erreur de page.
- Nombre de feuilles : données d'essai, 3 avant et 3 après (mais lisibles) ; forêt de 30 unités, 30 avant et 14 après.
- Un défaut du moteur d'impression a été trouvé et contourné : dans le détail, le cadre d'un signe poussé à la page suivante restait dessiné seul dans la marge du bas.
  Un programme cherche ces restes dans chaque PDF : 0 dans les 15 cas (les seuls traits signalés sont les bordures de la dernière ligne d'un tableau qui remplit exactement sa page).
- Écrans comparés avec et sans la correction, dans le même navigateur : bilan annuel, calendrier et état de la flore à 1440 px, calendrier et bilan annuel à 390 px (téléphone) : identiques au pixel près.
  Une première version coupait en deux la phrase d'introduction de l'écran : elle se décalait d'une fraction de pixel ; la comparaison l'a vue, la phrase est restée entière.
- Impressions du bilan annuel (3 pages) et de l'état de la flore (5 pages) : identiques au pixel près avec et sans la correction.
- Après un tirage, la page retrouve son état : plus de classe `cg-printing`, plus de feuille `cg-page`.
- `node --check` sur le script de la page : OK. Suite complète dans le dépôt : `tests-unitaires.txt`, 423 tests OK. Ce n'est PAS une validation Docker.

## Limites connues

- Une année qui porte plus d'une trentaine d'interventions dépasse une feuille : son bloc se poursuit sur la feuille suivante sans que l'année y soit redite.
- La note « D'où viennent ces états » peut passer seule en haut de la feuille suivante (retenue de force, elle se coupait après sa première ligne).
- Pour une petite forêt, le bas de la première feuille reste blanc quand la première rangée d'années n'y tient pas : le détail commence alors en haut de la feuille suivante.
- Les zones de marge (« page N sur M ») ne sont imprimées que par les navigateurs qui les connaissent.
- Tirages faits avec Edge sans fenêtre sur ce poste ; aucune imprimante réelle ni autre navigateur n'a été essayé.

## Journal des tests

Le journal local `tests-unitaires.txt` passe par le filtre qui remplace le nom du dossier de compte Windows par `<compte>` (0 ligne restante).
