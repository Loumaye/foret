# PSG-G44 — Téléphone v8 : guidage vers les placettes, moyenne GPS (2026-12-12)

Demande de François (14 h 10, heure de Paris) : « améliore l'application téléphone, améliore tout seul, prends toutes
les décisions ». Exécution **locale**, PAS Docker ; essai dans un navigateur au format téléphone avec un paquet d'essai
et des positions simulées (aucun essai en forêt).

- **Guidage** (nouvel écran « Aller à une placette ») : grande flèche, distance, direction et cap vers une placette
  prévue (la plus proche non faite, ou celle choisie) ; liste des placettes à faire triées par distance. On y arrive
  en touchant l'encadré de position de la carte, un cercle de placette prévue, ou « Guider vers la plus proche » dans
  Relevés. Boussole du téléphone si elle existe (bouton « Activer la boussole », autorisation demandée sur iPhone) ;
  sinon flèche nord en haut. Dans le cercle de la placette : « Vous y êtes », vibration, bouton « Commencer la
  placette » qui lie la placette à la placette prévue (unité, strate et rayon réduit repris). Écran gardé allumé.
  Limite affichée : direction sur le quadrillage Lambert-93 et boussole du téléphone, quelques degrés d'écart ; finir
  à vue ; avertissement quand la distance est plus petite que la précision GPS.
- **Moyenne GPS du centre** : bouton « Moyenne sur 30 s » ; garde x, y moyens, le nombre de positions, la précision
  annoncée médiane et la dispersion (écart quadratique moyen au point moyen). Aucune précision « améliorée »
  n'est calculée ni affichée. Moins de 3 positions : centre inchangé.
- **Comptage** : petite vibration à chaque + (double à chaque −) si le téléphone le permet.
- **Fiche placette** : rayon, surface conservée, observateur et strate repliés sous un titre qui résume leurs
  valeurs (ouverts si un rayon ou une fraction est saisi) ; le comptage remonte à l'écran.

Complément (même après-midi, version 9 : le cache du téléphone garde la v8, il fallait changer de version) :

- « Terminer la placette » ouvre directement le guidage vers la placette prévue suivante la plus proche (s'il en
  reste) ; le guidage affiche « k placette(s) prévue(s) faite(s) sur n ».
- **Trace du parcours** : un point tous les 10 m au moins (précision annoncée de 30 m ou mieux, 5000 points au plus),
  ligne pointillée bleue sur la carte, bouton « Trace » pour la cacher ; gardée sur le téléphone seulement, jamais
  dans le fichier de relevé ; « Effacer la trace » dans Vers le PC ; effacée avec la forêt.

Vérifications locales : tests `tooling/psg` 166/166 ([preuves](evidence/local-psg-g44-2026-12-12/README.md)).
