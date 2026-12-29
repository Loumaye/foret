# Lot G144 (29/12/2026) : rappels de gestion sur la page d'accueil — exécution LOCALE, PAS Docker

Accord de Loumaye (29/12, « vasy ») sur la suite proposée.
- Une carte « Rappels de gestion » sur l'accueil, pour chaque PSG du PC : interventions en retard, interventions prévues cette année, devis restés en « devis », observations et martelages reçus du téléphone et pas encore repris (forêt ouverte seulement).
- Tout vient des registres déjà tenus (programme, suivi, gestion.json, relevés gardés), par la route `/api/phases` existante. Aucun délai, aucun seuil : un devis est rappelé tant que son état est « devis », avec sa date telle qu'écrite.
- Chaque ligne ouvre la page concernée ; la carte n'apparaît pas quand il n'y a rien à rappeler.
- Tests : `tests-unitaires.txt`, 355 tests OK sur le PC de l'utilisateur. Ce n'est pas une validation Docker.
- Vu dans le navigateur sur une copie, données TEST : devis en attente, reçus du téléphone, ouverture de la page Dépenses. Les lignes « en retard » et « cette année » ont été vues avec des valeurs mises à la main dans la page (la copie n'a pas d'intervention avant 2027). Autre PSG que la forêt ouverte : non essayé. Pas de relecture croisée pour ce petit lot.
- Empreintes : `empreintes.sha256`.
