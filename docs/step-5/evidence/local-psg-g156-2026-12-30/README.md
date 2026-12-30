# Lot G156 (30/12/2026) : écran de découpage en unités guidé, et état de la flore — exécution LOCALE, PAS Docker

Demande de Loumaye (30/12) : « Vas-y, fais tout » sur les six pistes proposées. Ce lot couvre les deux dernières.

## Découpage en unités

- L'écran est reconstruit autour de la carte : carte d'en-tête avec des comptes simples (unités dessinées, sans type, parcelle à corriger, somme des surfaces), guide « Comment faire » en quatre étapes dont l'état vient de l'écran lui-même, carte « Outils » où chaque bouton dit ce qu'il fait et quoi cliquer ensuite, ligne d'instruction sous la carte, liste des unités, carte « Avant d'enregistrer » qui dit pourquoi le bouton est grisé et ce que fera l'enregistrement.
- La géométrie, la coupe, la fusion, l'annulation, l'enregistrement et ce qui est envoyé au serveur ne changent pas : même parcours joué sur la page d'avant et sur la page refaite, états intermédiaires et envoi identiques.
- L'écran annonce un refus probable de l'application (parcelle forestière mal écrite, plus de 200 unités, plus de 26 unités d'un même type dans une parcelle) sans griser le bouton : c'est l'application qui contrôle et refuse à l'enregistrement, comme avant.

## Flore : où en est-on

- Nouvel écran de la rédaction, sous « Flore ». Il dit que le module flore n'est PAS terminé et ne fait que compter ce que l'application détient : lignes notées, noms tels qu'écrits, écritures multiples d'un même nom (regroupement mécanique, sans dire laquelle est la bonne), présence de chaque nom dans les lectures chargées (recherche exacte existante, « lecture IA, non vérifiée »), coches de relecture posées par le propriétaire, état par unité, et ce qui reste à faire et par qui. Impression et export pour tableur.
- Aucune connaissance botanique ajoutée : aucun nom, synonyme, correction, suggestion ni détermination. Rien n'est coché ni validé à la place du propriétaire. La question ouverte DC3-01 n'est pas tranchée.
- Serveur : une route en lecture seule, `/api/flore-etat`, calculée par des fonctions pures (`flore_etat.py`) qui réutilisent les règles existantes (rattachement d'une ligne à une unité, lecture d'une date, recherche d'un nom) sans les modifier.
- Dans le tableau de la flore : filtre « lignes incomplètes » (unité, date ou nom vide, les trois cases que le contrôle existant demande) ; une strate vide est donnée comme information, pas comme un manque.

## Vérifications

- Relecture croisée (trois relecteurs, un vérificateur chacun) : 19 défauts confirmés, tous corrigés, puis contrôle indépendant (19 sur 19) qui en a relevé six autres, corrigés aussi. Le plus gênant : les listes « Type de peuplement » de l'écran de découpage ne proposaient aucun type (défaut introduit par ce lot, vu avant livraison).
- Correction au passage, valable pour les écrans des lots G154 à G156 : des textes réservés aux lecteurs d'écran allongeaient la page entière et ajoutaient une deuxième barre de défilement.
- Essai dans le navigateur sur une copie et des données d'essai, à 1440 px : écran de la flore ouvert sur la forêt d'entraînement ; écran de découpage ouvert sur un découpage fabriqué pour l'essai (trois carrés), parce que la forêt d'entraînement n'a pas de fichier de parcelles : carte dessinée, listes de types remplies, messages justes, aucun enregistrement fait. L'écran de découpage n'a donc PAS été essayé sur une vraie forêt, ni la coupe à la souris, ni l'impression de l'état de la flore.
- Tests : `tests-unitaires.txt`, 410 tests OK sur le PC de l'utilisateur (23 nouveaux). Ce n'est pas une validation Docker.
- Empreintes : `empreintes.sha256`.
