# Lot G131 : pôle « En application », carnet de la forêt (demande de François, 16/12)

Exécution **locale** sur le PC, **PAS Docker**.

- Nouvel onglet « Carnet de la forêt » : observations datées, par unité de gestion (ou toute la forêt), avec un type (visite, dégâts de gibier, état sanitaire, tempête ou chablis, travaux observés, autre), un texte et des photos ; filtres par unité et par type ; les trois dernières observations sur le tableau de bord.
- Photos : réduites dans la page à 1600 px au plus (JPEG), gardées dans carnet/ à côté de la fiche (hors Git) ; noms générés par le serveur et contrôlés ; retirer une photo d'une observation ne supprime pas le fichier.
- Observations dans gestion.json (champ journal), mêmes contrôles et même copie de sécurité par séance que les registres.
- Essai à l'écran sur un serveur de test, sans envoi de photo (aucun fichier écrit dans le dossier de la forêt) ; envoi et relecture de photo vérifiés par les tests dans un dossier temporaire.

Tests : `tests-unitaires.txt` (329 tests, OK).
