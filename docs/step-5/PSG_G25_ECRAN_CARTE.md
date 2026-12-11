# PSG-G25 — Écran Carte (2026-12-11, nuit)

Demande : François aime aussi l'organisation « par la carte » (maquette n° 3) et demande de s'en inspirer avec le style
clair de l'accueil. Maquette fusionnée montrée (ordinateur et téléphone) ; réponse : « vasy ». Exécution **locale**, PAS
une validation Docker.

## 1. Données

- Nouvelle clé facultative `carte` dans la configuration de la forêt : un GeoJSON des unités en coordonnées projetées
  (mètres), propriété `unite`. Pour les Combes : `data/combes/peuplements-lidar-2026-12-11/peuplements_L93.geojson`
  (contours tirés de la carte du propriétaire, calée en Lambert-93, lot G10), hors git.
- `saisie.py` `map_shapes()` : mise à l'échelle d'un cadre de 1 000 de large, nord en haut, sans autre transformation ;
  étiquette au centre de la plus grande partie de l'unité. Rien d'inventé :
  - unité du PSG sans contour : listée (« missing ») et non dessinée ;
  - contour d'une unité inconnue du PSG : listé (« unknown ») et ignoré ;
  - fichier en degrés (longitude, latitude) ou sans aucune unité du PSG : carte refusée avec motif.
- Sans clé `carte`, l'écran dit qu'aucun fichier de contours n'est configuré.

## 2. Écran

- Adresse `#carte` ; bouton « Carte » dans le menu actuel, dans la carte « PSG en rédaction » de l'accueil et dans la
  barre du bas sur téléphone (Accueil, Carte, Rédaction, Documents).
- Bande verte de l'accueil, recherche d'unité (la vue se centre dessus), « Enregistrer » s'il y a des changements non
  enregistrés (ouvre le tableau de bord pour voir le message).
- Colonne d'icônes : Accueil, Carte, Rédaction, Programme, Terrain, Documents.
- Couleurs : peuplements (type de l'unité), stations (telles que saisies ; « non attribuée » sinon), programme (coupes
  et travaux saisis sur la période). Légende repliable avec le nombre d'unités et le nom du fichier de contours.
- Zoom (molette, deux doigts, boutons + et −, « voir toute la forêt ») et déplacement en glissant ; étiquettes de taille
  constante à l'écran.
- Fiche de l'unité :
  - parcelle, type, surface, station, objectif, itinéraire ;
  - inventaire de la strate choisie pour le type (dit « du type, pas de l'unité seule »), hauteur dominante LiDAR ;
  - contrôles de cohérence de l'unité et de son type ;
  - coupes et travaux par année ;
  - flore et sondages notés ;
  - boutons vers Coupes et travaux, Itinéraire, Relevé de flore, Peuplements (filtrés sur l'unité ou le type).
- Téléphone (moins de 760 px) : carte plein écran, fiche en bas avec Placette (à venir), Flore, Sol, Photo (à venir).
  L'appli ne tourne toujours que sur le PC ; pas de position GPS dans ce lot.

## 3. Vérifications (locales)

- Tests `tooling/psg` : 125/125, dont `MapTests` (2 tests sur données inventées) ([preuves](evidence/local-psg-g25-2026-12-11/README.md)).
- Essai sur une copie de la fiche v41 (port 8799) : 27 unités dessinées, aucune manquante ni inconnue ; légendes
  stations (1, 9, 10, 12) et programme (19 coupes et travaux, 3 coupes seulement, 1 travaux seulement, 4 sans
  intervention) ; recherche « 8-t7 » centre la vue ; glisser déplace sans choisir d'unité ; Flore et Sol ouvrent les
  écrans filtrés ; captures 1280 px et 390 px.

## 4. Plus tard (noté, pas fait)

Position GPS et usage au téléphone hors du PC (mode hors ligne) ; saisie des placettes ; photos et notes ; contours des
parcelles cadastrales ; restyler Rédaction, Programme et Documents dans ce style.
