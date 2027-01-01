# Lot G168, suite : boutons qui enregistrent et saisies absurdes (LOCAL, PAS Docker)

Fait le 01/01/2027. Ceci est une exécution locale : ce n'est pas une validation Docker.

## Ce qui a été fait

- Les 36 écrans de l'appli PC recliqués sur une copie jetable, cette fois avec l'enregistrement permis : 2 601 clics aboutis,
  aucune erreur de page, aucune réponse 500 ou 502 du serveur. Rien ne s'ouvrait sur le PC (ouverture de fichiers neutralisée
  dans le banc d'essai).
- 324 requêtes malformées envoyées à 36 routes d'écriture (corps vide, cassé, texte seul, nombre seul, types faux).
- 455 valeurs absurdes mises une à une dans les champs des ventes, dépenses, carnet et martelages.
- Les trois boutons jamais cliqués au premier tour : « Revoir toutes les lignes » (flore), « Voir aussi / Masquer les passages
  déjà au programme » et « Ajouter les 3 visites prévues » (contrôles des coupes). Les trois marchent.

## Défauts trouvés et corrigés

1. 18 requêtes dont le corps était un texte ou un nombre seul finissaient en « erreur interne » au lieu d'un refus clair.
   La page n'envoie jamais cela : défaut de robustesse, sans effet visible. Refus propre maintenant (400, « requête illisible »).
2. Une date qui n'existe pas au calendrier (2026-13-45) était acceptée dans une vente, une dépense, le carnet ou un martelage.
   Les champs de date de la page ne permettent pas de la saisir. Elle est maintenant refusée avec un message.

## Constat sans correction

- « Ajouter au carnet » a refusé une observation du téléphone de type « gibier » : c'est une donnée d'essai mal écrite
  (l'appli envoie « dégâts de gibier »), le refus est correct.

## Vérifications

- `tests-unitaires.txt` : 447 tests dans 32 fichiers, aucun échec (2 tests nouveaux dans `G168Tests`).
- Les 64 fichiers Python sont lus sans erreur de syntaxe par le Python 3.11 du conteneur (lecture seule, pas une validation).
- Après correction : les 324 requêtes malformées sont toutes refusées sans erreur interne.

## Reste (limites, dites honnêtement)

- Non envoyés au serveur pendant ce passage, volontairement : « Faire mon PSG », la production du Word, la sauvegarde,
  l'assistant « Nouveau PSG » après sa première étape, le cadastre, le prédiagnostic, la correction et la rédaction
  automatiques, l'import du téléphone (services extérieurs, longs traitements ou écriture hors de la copie).
- Les demandes de confirmation étaient refusées : les suppressions confirmées n'ont pas été menées jusqu'au bout.
- Écrans à longues listes plafonnés (6 à 8 boutons de chaque sorte).
- Les valeurs absurdes n'ont été essayées que sur les données de gestion, pas sur la fiche du PSG ni sur les autres écrans.
- Une seule largeur (1440 px), données d'essai et non la vraie forêt, appli téléphone non touchée.
- Validation Docker à faire.
