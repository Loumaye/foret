# Lot G162 : premiers défauts de la visite des écrans (31/12/2026), essai LOCAL, PAS Docker

Visite en lecture seule de l'appli d'essai sur ordinateur, défauts contre-vérifiés un par un : 196 confirmés (2 graves, 41 gênants, 153 mineurs). Ce lot en corrige 7 :

- **grave** : la mention « enregistré tout seul » revenait après un enregistrement raté. L'état est maintenant gardé par registre (suivi, gestion, classeur, transition) ; un échec reste affiché jusqu'à un envoi réussi, et quitter la page avec une modification non enregistrée demande confirmation.
- **grave** : dans la relecture du guide, les notes de fin de liste, dont « lecture IA, non vérifiée », avaient une hauteur nulle.
- gênant : la raison d'un enregistrement raté était écrite dans une zone cachée ; un bandeau rouge avec « Réessayer » la montre. Les autres messages des écrans pleine page s'affichent aussi.
- gênant : couche choisie et bouton « Coupes et travaux » de la carte illisibles (texte foncé sur vert foncé).
- gênant : l'onglet Dépenses additionnait les devis aux dépenses réelles ; les devis en attente sont dits à part.
- gênant : plan d'inventaire, un changement d'option ne laisse plus enregistrer un plan différent de celui affiché.

Contrôles : essais dans un navigateur Edge sur données d'essai (échec provoqué, changement d'onglet, « Réessayer », second registre en échec), sans erreur de page ; 430 tests locaux OK, dont 5 nouveaux (`test_g162.py`). Le nom du compte Windows est masqué dans `tests-unitaires.txt`.

Non modifié : l'écran du téléphone (bandeau et messages nouveaux limités aux fenêtres de plus de 900 px). Le module flore n'est pas terminé.
