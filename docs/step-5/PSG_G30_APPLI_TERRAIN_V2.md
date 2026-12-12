# PSG-G30 — Appli terrain, version 2 (2026-12-12, nuit)

Demande de François le 12/12 vers 1 h 30 : « améliore l'appli » (lue comme l'appli terrain du téléphone, publiée la
veille). Pas de nouvel écran : améliorations dans les écrans de la maquette 6. Exécution **locale**, PAS Docker.

## Changements

- **Carte** : les relevés du téléphone y sont placés à leur position GPS (placette : rond vert numéroté ; sondage :
  carré S ; photo : point violet) ; un appui sur un repère l'ouvre. Bouton « Plan » / « Photo » pour cacher ou
  remettre la photo aérienne (contours seuls, plus lisibles au soleil).
- **Placette** : « Prendre la position ici » enregistre le centre de la placette à l'endroit où l'on se tient (demande
  confirmation si la nouvelle position est moins précise) ; l'écran reste allumé pendant le comptage quand le
  téléphone le permet (Wake Lock), et s'éteint de nouveau normalement en quittant la placette.
- **Corrections** : dans Relevés, un appui sur une ligne de flore, un sondage ou une photo l'ouvre pour la corriger
  (les placettes l'étaient déjà).
- **Flore** : les espèces déjà écrites dans la fiche pour l'unité sont proposées en boutons (un appui reprend le nom) ;
  le fichier « Préparer le téléphone » porte désormais cette liste par unité (`flora_units`). Un ancien fichier sans
  cette liste reste lisible. Aucune détermination : le module flore n'est pas terminé.
- **Mise à jour** : nouvelle version mise en cache (`psg-terrain-v2`) ; le téléphone la prend tout seul à l'ouverture
  suivante avec du réseau ; si rien n'est en cours de saisie, l'appli se recharge, sinon un message l'annonce. Le
  numéro de version est affiché dans Vers le PC.

## Vérifications (locales)

- Tests `tooling/psg` : 134/134 ([preuves](evidence/local-psg-g30-2026-12-12/README.md)).
- Essais à l'écran (taille iPhone, position simulée) : repères sur la carte, appui sur la placette 2 qui l'ouvre,
  mode Plan, correction d'une espèce (abondance changée, pas de doublon), boutons des espèces de la fiche pour 1-T3.
- Pas encore essayé sur un vrai téléphone (maintien de l'écran allumé, mise à jour de la version 1 installée).
