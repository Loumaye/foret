# PSG-G61 — Formulaire guidé des coupes et travaux souhaités (2026-12-13)

Retour du propriétaire sur G60 : contrôle en échec à la création, tableau peu clair, « dégagement de plantation » absent.

- Cause du « contrôles en échec » : une ligne commencée sans nature était refusée à chaque contrôle (réponse 400) ;
  s'y ajoutait un jeton périmé (403) après le redémarrage de l'appli, la page n'ayant pas été rechargée. Les lignes sans
  nature sont maintenant ignorées (ni erreur, ni enregistrement).
- Écran : chaque souhait se lit en une phrase (« Dégagement de plantation 1 an après chaque coupe, pendant 3 ans de
  suite. ») avec « modifier » et « supprimer ». Ajout par un formulaire guidé, une question par case (« Quelle coupe ? »,
  « En quelle année ? », « Quand ? une année précise / après chaque coupe de cette unité », « Pendant combien d'années de
  suite ? », « Se répètent-ils ? »), avec la phrase relue en direct. Sous chaque unité : « Ce que ça donnera dans le
  programme », calculé par le serveur.
- « Après chaque coupe » : sans coupe souhaitée sur l'unité, les coupes déjà au programme servent de repère.
- Liste des travaux : ajout de « Dégagement de plantation » (demande du propriétaire ; une autre nature reste acceptée).

Essai sans enregistrement sur la fiche V2 v25 : 2027 coupe de régénération (60 %) ; 2028 à 2030 dégagement de
plantation ; 2032 taille de formation. 224 tests unitaires OK, en local (pas Docker) :
[evidence/local-psg-g61-2026-12-13/](evidence/local-psg-g61-2026-12-13/README.md).
