# Lot G128 : « En transition » et « En application » redessinés sur le modèle RTG / CBPS (demande de François, 16/12)

Exécution **locale** sur le PC, **PAS Docker**.

- Liste des PSG : cartes comme « Mes dossiers » de RTG / CBPS (icône d'état, nom, période et surface, pastilles d'état, petite barre du suivi), rangées par état.
- Page d'un PSG, transition : retour « Tous mes PSG », bandeau d'état coloré avec l'action utile (Mon PSG ou Passer au suivi), frise Envoi → Accusé de réception → Compléments → Décision, sections repliables numérotées (Envoi, Demandes de compléments, Décision, Notes) ; la section à faire s'ouvre seule.
- Page d'un PSG, application : bandeau avec anneau de progression et années en retard, section « En retard », frise des années avec points d'état, une ligne par intervention (icône coupe ou travaux, ce qui était prévu, boutons Fait / Reporté / Abandonné à droite, champs utiles seulement après le choix), bilan par unité replié.
- État d'enregistrement affiché dans le bandeau (« enregistré tout seul »). Données et règles inchangées.
- Essai sur un serveur de test, enregistrement coupé : liste, page transition avec un envoi et une demande, page application avec un fait et un report.

Tests : `tests-unitaires.txt` (325 tests, OK).
