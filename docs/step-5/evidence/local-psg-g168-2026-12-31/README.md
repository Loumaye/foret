# Lot G168 : recherche des boutons qui ne marchent pas (LOCAL, PAS Docker)

Travail commencé le 31/12/2026 et terminé le 01/01/2027. Ceci est une exécution locale : ce n'est pas une validation Docker.

## Ce qui a été fait

Un passage automatique ouvre chaque écran de l'appli PC (largeur 1440 px) sur des données d'essai, clique chaque bouton et note
les erreurs de page, les messages d'erreur et les boutons sans effet. Les enregistrements étaient bloqués pendant ce passage.

- Routes : chaque chemin `/api/…` appelé par la page existe côté serveur.
- Premier passage : 36 écrans, 3 109 clics aboutis.
- Deuxième passage : 50 boutons non retrouvés au premier, repris un par un sur une page neuve (40 retrouvés et cliqués) ;
  plus les entrées « Nouveau PSG », « Découper en unités », plan d'inventaire, CBPS et Stations.
- Troisième passage : fiche d'une unité, panneau des contrôles, lignes de flore incomplètes, suivi de l'envoi.
- Trois parcours de bout en bout sur une copie jetable, enregistrements permis : vente avec essence, « Valider cette
  proposition », case « Soumis à OLD » relue après rechargement.

## Défauts trouvés et corrigés

1. Rubriques, « Valider cette proposition » : le clic plantait (« meta is not defined », ligne venue du lot G163).
2. Découpage en unités, « Ajouter » (nouveau type) : avec le champ vide le bouton ne faisait rien sans le dire. Il dit
   maintenant d'écrire le nom et place le curseur dans le champ.
3. Stations, « Relire mes lectures du guide avec le livre » : le bouton n'était affiché que si la clé des stations du guide
   existait, alors que la relecture existe dès que les groupes sont relevés et que l'accueil renvoie à ce bouton. Il suit
   maintenant la même règle que la relecture elle-même.
4. Message d'erreur : un fichier manquant dans le dossier de la forêt était annoncé « service indisponible » avec le chemin
   complet du PC. Le message dit maintenant qu'un fichier manque et donne son seul nom.

## Vérifications

- `tests-unitaires.txt` : 445 tests dans 32 fichiers, aucun échec (4 tests nouveaux, classe `G168Tests`).
- Les 64 fichiers Python sont lus sans erreur de syntaxe par le Python 3.11 du conteneur (lecture seule, pas une validation).
- Les trois corrections de page ont été revues dans la page réelle après correction, sans erreur de page.

## Reste (limites, dites honnêtement)

- 10 boutons n'ont pas été retrouvés seuls au deuxième passage ; le troisième en a couvert une partie par un autre chemin.
  N'ont jamais été cliqués : « Revoir toutes les lignes » (flore), « Masquer les passages déjà au programme » (coupes),
  « Ajouter les 3 visites » et quelques lignes répétées.
- Écrans à longues listes plafonnés : au plus 6 à 8 boutons de chaque sorte y sont cliqués.
- La plupart des boutons qui enregistrent, calculent ou ouvrent un fichier ont été cliqués avec l'écriture bloquée : leur
  effet côté serveur n'est prouvé que pour les trois parcours de bout en bout.
- L'assistant « Nouveau PSG » n'a été cliqué qu'à sa première étape (la suite appelle des services extérieurs).
- La saisie de texte et ses contrôles n'ont pas été essayés de façon systématique.
- Une seule largeur (1440 px), données d'essai et non la vraie forêt, appli téléphone non touchée.
- Validation Docker à faire.
