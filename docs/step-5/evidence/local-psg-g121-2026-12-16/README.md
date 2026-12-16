# Lot G121 : « En transition », du PSG fini à l'agrément (demande de François, 16/12)

Exécution **locale** sur le PC, **PAS Docker**.

- Nouvel écran « En transition » (accueil et menu Programme) en trois étapes : envoi (documents joints cochés, date, moyen, destinataire, accusé de réception, référence), demandes de compléments (date, objet, date et contenu de la réponse), décision (date du conseil, agréé / ajourné / refusé, date, référence de l'agrément).
- L'application n'envoie rien et ne suppose aucun délai ni aucune pièce obligatoire : la liste à cocher reprend seulement les documents produits par l'appli ; les notes du rédacteur sont barrées (à ne pas déposer).
- Enregistré tout seul dans transition.json à côté de la fiche (hors Git) ; une copie de l'état d'avant par séance.
- Essais de l'écran sur un serveur de test avec l'enregistrement coupé (aucun fichier écrit dans le dossier de la forêt).

Tests : `tests-unitaires.txt` (322 tests, OK).
