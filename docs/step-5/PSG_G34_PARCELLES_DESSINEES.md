# PSG-G34 — Découper une parcelle, tracer une parcelle à la main (2026-12-12, matin)

Demande de François le 12/12 à 10 h 48 (heure de Paris) : le cadastre est parfois faux, et une parcelle peut regrouper
les biens de plusieurs propriétaires ; il veut découper des morceaux de parcelles et tracer des parcelles à la main.
Maquette 9 envoyée à 10 h 55 ; construite ensuite, selon la règle de François de décider seul (rappelée le matin :
« améliore l'appli, continue, je te fais confiance »). Exécution **locale**, PAS Docker.

## Changements

- **Étape Parcelles de « Nouveau PSG »**, deux boutons sous la carte :
  - « Découper une parcelle » : limite cliquée d'un bord à l'autre (si elle déborde sur une voisine, la parcelle retenue
    est celle qu'elle traverse de part en part, ou qui en contient la plus grande part), puis clic sur la partie à
    garder ; la parcelle garde sa référence, avec la mention « partie gardée, découpée à la main » ;
  - « Tracer une parcelle à la main » : coins cliqués sur la carte, « Fermer le tracé » (tracé qui se croise refusé) ;
    nom modifiable (« Tracé 1 » au départ), sans référence cadastrale.
- **Serveur** (`nouveau.check_spec`, `create`) : contour dessiné vérifié et **mesuré par le serveur** (jamais repris de la
  page) ; partie gardée au plus égale à la parcelle du cadastre ; surface boisée au plus égale à la surface dessinée ;
  contour dessiné écrit dans `parcelles/` (lu par tous les outils de préparation), contour IGN d'origine gardé dans
  `parcelles-ign/` ; lignes du cadastre marquées `decoupe_utilisateur` ou `trace_utilisateur`, avec la surface du
  dessin ; la contenance du cadastre reste notée (aucune pour une parcelle tracée) ; constat
  `PARCELS_DRAWN_BY_USER`.

## Limites connues

- Découpe d'une parcelle à enclave non prise en charge (message clair).
- Les surfaces dessinées sont des surfaces cartographiques ; elles ne remplacent pas un document d'arpentage.

## Vérifications (locales)

- Tests `tooling/psg` : 150/150 ([preuves](evidence/local-psg-g34-2026-12-12/README.md)), dont 2 nouveaux.
- Essai à l'écran (serveur et dossier d'essai) : A 12 et A 11 de Sainte-Hélène, A 11 découpée (0,3963 ha gardés sur
  1,4441), « Tracé 1 » de 1,44 ha ; forêt créée, relief, géologie, climat, hauteurs LiDAR et fiche faits.
