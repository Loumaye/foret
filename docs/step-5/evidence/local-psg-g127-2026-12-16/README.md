# Lot G127 : « En transition » et « En application » commencent par la liste de tous les PSG (demande de François, 16/12)

Exécution **locale** sur le PC, **PAS Docker**.

- Chaque tuile de l'accueil ouvre d'abord « … · tous mes PSG » : une carte par PSG du PC, rangée par état (transition : à envoyer, envoyés en attente, décidés ; application : agréés, pas encore agréés). On y lit la date d'envoi, les demandes sans réponse, la décision, et pour le suivi « x faits sur N prévus ».
- « Ouvrir » ouvre ce PSG (en changeant de forêt si besoin, comme l'accueil) puis sa page ; « ‹ » en haut ramène à la liste.
- Nouvelle lecture GET /api/phases (lecture seule ; états tels que déclarés, rien n'est déduit).
- Essai sur un serveur de test : listes des 3 PSG, ouverture du PSG en cours, retour à la liste, ouverture d'un autre PSG (Domaine des Combes) ; aucun fichier de data/ modifié.

Tests : `tests-unitaires.txt` (325 tests, OK).
