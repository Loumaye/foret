# Lot G133 : pages d'entrée « En application » et « En transition » refaites (demande de François, 16/12)

Exécution **locale** sur le PC, **PAS Docker**.

Retour de François : « c'est moche, il n'y a presque rien, ça donne pas envie, il n'y a pas d'informations ».

- En application : bandeau avec les chiffres de toutes les forêts (nombre, surface, interventions de l'année, retards, ventes et dépenses de l'année) ; une grande carte par forêt (avancement, prévues / faites / en retard / cette année, prochaine intervention, coupes, travaux, ventes, dépenses, observations, martelages, dernière observation) ; liste « À faire prochainement » toutes forêts confondues.
- En transition : bandeau (à envoyer, en attente, demandes sans réponse, agréés), schéma des étapes avec le nombre de PSG à chacune, une carte par PSG avec ses étapes (envoi, accusé de réception, compléments, décision) et la prochaine chose à faire.
- /api/phases enrichi en lecture seule (_phase_prog, _phase_gestion) : uniquement ce qui est saisi dans le programme et déclaré par le propriétaire ; aucun délai réglementaire ni règle ajoutés.
- Essai à l'écran sur un serveur de test ; données de transition d'exemple seulement en mémoire de la page.

Tests : `tests-unitaires.txt` (333 tests, OK).
