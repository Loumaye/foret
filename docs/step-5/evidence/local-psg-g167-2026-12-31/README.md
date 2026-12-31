# Lot G167 : sept améliorations choisies par le propriétaire (31/12/2026), essai LOCAL, PAS Docker

Demande : « vas y go tout » sur la liste de sept points proposée après la visite des écrans.

1. Rubriques : une rubrique ouverte, les cartes de chapitre tiennent sur une bande (numéros colorés, compte par chapitre) ; un lien « Voir l'avancement par chapitre » rend les cartes. Fenêtres de plus de 900 px seulement.
2. Coupes : les cases « Soumis à OLD » et « Infrastructure OLD » sont dans les cartes par unité (mêmes cases que le tableau).
3. Accueil : la tuile de la carte « Gestion forestière » s'appelle « Calendrier de gestion » et ouvre l'onglet Calendrier du PSG en application.
4. Accueil : les quatre chiffres de la carte « PSG en rédaction » remontent à côté de la petite carte (plus de 900 px). Liste « En application » : avec une seule forêt, « À faire prochainement » se place à droite de sa carte.
5. Menu : l'entrée « Documents » s'appelle « Mon PSG », comme l'écran qu'elle ouvre. Choix fait par l'assistant et annoncé au propriétaire ; l'onglet « Documents » de la gestion (agrément, contrats, factures) garde son nom.
6. Flore : vue en cartes par unité, une ligne par plante, sans défilement de côté ; c'est la vue par défaut, le tableau reste derrière « Voir en tableau ». Mêmes cases, mêmes filtres, même rappel « module flore pas terminé ». Le Sol avait déjà ses cartes.
7. Ventes de bois : case « Essence », libre, telle que le propriétaire l'écrit ; les bilans donnent les ventes « Par essence » (somme des montants déclarés, « essence non écrite » pour le reste). Aucune liste imposée, aucun calcul nouveau. Le « rappel des interventions de l'année » existait déjà sur l'accueil (« Rappels de gestion ») : rien d'ajouté.

Contrôles : écrans tirés avec Edge sur données d'essai et regardés en planche réduite, sans erreur de page ni défilement de côté : accueil, rubriques, coupes, flore, liste des forêts, ventes, bilans à 1440 px ; flore, haut des rubriques et carte de l'accueil aussi à 1280 px. 441 tests locaux OK, dont 2 nouveaux ; un compte attendu de `test_flore_etat.py` passe de 7 à 8 (le rappel flore est aussi posé sur les cartes). Fichiers Python relus sans erreur de syntaxe par le Python 3.11 du conteneur (analyse seule, pas une validation Docker).

## Reste

- Non essayé à la main : saisir une essence puis relire le bilan dans l'application (couvert par le test du calcul) ; l'export tableur des ventes par essence ; les cartes Flore avec le filtre « lignes incomplètes ».
- Les cartes Flore prennent deux rangées par plante à 1440 px.
- Le module flore n'est pas terminé.
