# Lot G99 — retouches du PSG (exécution LOCALE, PAS Docker)

Demande de François (14/12/2026) : « Qu'est-ce qu'on peut encore améliorer pour la partie PSG ? ».

- 5.1 : la liste à puces (5.1-1) n'est plus imprimée quand les paragraphes rédigés par unité (5.1-2) existent : elle
  répétait mot pour mot leur en-tête ; la question 5.1-1 est alors tenue pour remplie par ces paragraphes.
- 4.3 : la phrase « Chaque strate d'inventaire correspond à un type de peuplement » passe avant la description des types.
- 2.2 : noms des stations Météo-France en minuscules (`auto_texte.station_label`) : « CHALON-CHAMPFO » → « Chalon-Champfo »,
  « ST-MAURICE-LES-COUCHES_SAPC » → « St-Maurice-les-Couches (SAPC) » ; les sources gardent l'identifiant de la fiche.

Aucune règle ni valeur ajoutée. Tests : `tests-unitaires.txt` (290 tests, OK, local).

## Correctifs du même soir

- Enregistrement : une page de l'appli ouverte sur une version antérieure de la fiche a enregistré plusieurs versions
  par-dessus des retouches faites entre-temps depuis une autre page. Désormais la page envoie la version qu'elle a
  chargée (`base`) et le serveur refuse d'enregistrer si la fiche en cours a changé depuis (`Session.check_base`) :
  rien n'est écrit, la page demande de recharger. Effectif au prochain démarrage de l'appli.
- Correcteur : la majuscule accentuée en tête d'élément (« Erable » → « Érable ») n'est appliquée que si le mot en
  minuscules est un nom commun connu ; un prénom n'est plus modifié.
- Deux exemples de docstring (`build_psg_docx.py`, `redaction.py`) remplacés par des valeurs fictives.

Tests : `tests-unitaires-2.txt` (291, OK) avant ces exemples fictifs ; `tests-unitaires-3.txt` (291, OK) après.

- 2.3 : codes de texture en capitales gardés tels quels (« LSA », « AL »), au lieu de « lsa », « al ». Tests : `tests-unitaires-4.txt` (291, OK).
