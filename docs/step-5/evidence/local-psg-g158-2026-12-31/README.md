# Lot G158 (31/12/2026) : impression du bilan annuel corrigée : exécution LOCALE, PAS Docker

Suite de la demande de Loumaye (30/12, « mtn on fauis quoi », option 1) : vérifier ce qui sort sur le papier pour les trois documents imprimables livrés sans tirage regardé
(bilan annuel, calendrier de gestion, état de la flore). Ce lot ne porte que sur le bilan annuel. Le calendrier et l'état de la flore viennent dans des lots à part.

## Ce que la recherche avait trouvé

Trois relecteurs puis trois vérificateurs ont tiré les documents en PDF et regardé les pages : 36 défauts retenus, dont 9 pour le bilan annuel.

- BA-1 (grave) : martelages et inventaires, la colonne de volume ne revenait pas à la ligne et écrasait les autres.
- BA-2 (grave) : tout le document rapetissait dès qu'un tableau dépassait la feuille ; un motif très long était coupé au bord droit.
- BA-3 (grave) : colonnes courtes écrasées, mots et dates coupés au milieu.
- BA-4 (gênant) : pastilles d'état écrasées en gros ovales.
- BA-5 (gênant) : total général répété en bas de chaque page d'un long tableau.
- BA-6 (gênant) : note « D'où viennent ces chiffres » ou phrase de synthèse seule en haut de la page suivante.
- BA-7 (gênant) : dernière feuille presque vide, jusqu'à une feuille pour le seul pied de document.
- BA-8 (mineur) : pastilles de comptage des cartes absentes du papier.
- BA-9 (mineur) : ni numéro de page ni rappel de la forêt et de l'année sur les feuilles suivantes.

## Ce que fait le lot

- Seule l'impression change. Toutes les règles ajoutées commencent par `html.ba-printing` et sont dans le bloc `@media print` du bilan annuel ; aucune règle de page ne reste en dehors du tirage.
- Tableaux en largeur fixe à l'impression, avec une largeur par colonne donnée par la vue (11 tableaux, 12 listes de largeurs dont la somme fait 100) : les colonnes courtes (date, unité, nombres) ne se coupent plus, les textes longs passent à la ligne.
- Total écrit une seule fois, sous le tableau. En-tête jamais seul en bas de page ; note « D'où viennent ces chiffres », phrase de synthèse et pied de document retenus avec ce qui précède.
- Pastilles à coins de 3 pt ; pastilles de comptage imprimées.
- Au bas de chaque feuille : « Bilan annuel <année> · <forêt> » à gauche, « page N sur M » à droite (zones de marge de la règle de page temporaire, retirées avec elle).
- `tooling/psg/test_bilan_annuel.py` : un test de plus, `test_impression_sur_papier`.

## Contrôles faits (locaux)

- Corrections écrites par un correcteur dans une copie de travail hors dépôt, puis fusionnées avec le lot G157 (fusion à trois sources, sans conflit).
- Contrôles du correcteur (programme qui cherche, dans chaque PDF, un élément resté seul en haut ou en bas d'une page) : données d'essai avec 0 à 39 ventes de plus, 40 tirages sur 40 sans coupure malheureuse ; 26 cas de fin de tableau sur 26 sans coupure suspecte ; fins de document sans l'encadré « Sans date », 16 cas sur 16 ; avec l'encadré, 13 cas sur 16 (les 3 autres sont la limite décrite plus bas).
- Contrôles refaits par l'assistant sur la copie fusionnée :
  - les trois écrans (bilan annuel, calendrier, état de la flore) sont identiques au pixel près avec et sans les corrections, dans le même navigateur ;
  - les impressions du calendrier (3 pages) et de l'état de la flore (5 pages) sont identiques au pixel près avec et sans les corrections ;
  - bilan annuel des données d'essai : 3 pages A4 portrait, regardées une à une ; rien hors de la feuille, corps de 8 à 20 pt ;
  - bilan annuel chargé (données fabriquées en mémoire, rien d'enregistré) : 16 pages regardées, total écrit une fois, pied « page N sur 16 » sur chaque feuille ;
  - `node --check` sur le script de la page : OK.
- Suite complète dans le dépôt : `tests-unitaires.txt`, 422 tests OK. Ce n'est PAS une validation Docker.

## Limites connues

- BA-7 : le pied de document ne part plus seul. Mais quand la dernière carte remplit sa page, l'encadré « Sans date » et le pied de document sortent ensemble sur une dernière feuille presque vide (vu sur le tirage chargé, page 16).
- Les zones de marge (« page N sur M ») ne sont imprimées que par les navigateurs qui les connaissent ; les autres n'impriment rien de plus.
- Tirages faits avec Edge sans fenêtre sur ce poste ; aucune imprimante réelle n'a été essayée.

## Journal des tests

À partir de ce lot, le journal local `tests-unitaires.txt` passe par un filtre qui remplace le nom du dossier de compte Windows par `<compte>` (978 lignes concernées, 0 restante).
Les journaux des lots précédents ne sont pas modifiés.
