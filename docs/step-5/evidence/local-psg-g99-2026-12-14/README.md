# Lot G99 — retouches du PSG (exécution LOCALE, PAS Docker)

Demande de François (14/12/2026) : « Qu'est-ce qu'on peut encore améliorer pour la partie PSG ? ».

- 5.1 : la liste à puces (5.1-1) n'est plus imprimée quand les paragraphes rédigés par unité (5.1-2) existent : elle
  répétait mot pour mot leur en-tête ; la question 5.1-1 est alors tenue pour remplie par ces paragraphes.
- 4.3 : la phrase « Chaque strate d'inventaire correspond à un type de peuplement » passe avant la description des types.
- 2.2 : noms des stations Météo-France en minuscules (`auto_texte.station_label`) : « CHALON-CHAMPFO » → « Chalon-Champfo »,
  « ST-MAURICE-LES-COUCHES_SAPC » → « St-Maurice-les-Couches (SAPC) » ; les sources gardent l'identifiant de la fiche.

Aucune règle ni valeur ajoutée. Tests : `tests-unitaires.txt` (290 tests, OK, local).
