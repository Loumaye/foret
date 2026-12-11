# PSG-G26 — Fonds de carte et accueil dans le cadre de la carte (2026-12-11, nuit)

Demande de François après l'écran Carte (G25) : « l'interface de carte est top ; j'aimerais juste avoir la possibilité
d'avoir différents fonds de carte ; de plus l'interface de carte, j'aimerais que tu l'appliques à la page d'accueil ».
Lecture retenue pour le second point : l'accueil prend le cadre de la carte (bande verte avec recherche, colonne
d'icônes) et montre un aperçu de la carte ; son contenu (quatre boutons, PSG en rédaction, « À faire ») est gardé.
Exécution **locale**, PAS une validation Docker.

## 1. Fonds de carte

- Service : WMS de la Géoplateforme IGN (`data.geopf.fr/wms-r/wms`), images demandées directement en Lambert-93
  (EPSG:2154) : elles se calent sur les contours (même repère) sans aucune conversion de coordonnées.
- Fonds proposés (couches vérifiées dans GetCapabilities le 11/12/2026 et essayées sur l'emprise de la forêt) :

| Fond | Couche | Style |
|---|---|---|
| Photo aérienne | ORTHOIMAGERY.ORTHOPHOTOS | défaut |
| Infrarouge | ORTHOIMAGERY.ORTHOPHOTOS.IRC | défaut |
| Plan IGN | GEOGRAPHICALGRIDSYSTEMS.PLANIGNV2 | défaut |
| Relief LiDAR | IGNF_LIDAR-HD_MNT_ELEVATION.ELEVATIONGRIDCOVERAGE.SHADOW | normal |
| Hauteur des arbres | IGNF_LIDAR-HD_MNH_ELEVATION.ELEVATIONGRIDCOVERAGE.LAMB93 | hypso_mnh |
| Cadastre | CADASTRALPARCELS.PARCELLAIRE_EXPRESS | défaut |
| État-major 1820-1866 | GEOGRAPHICALGRIDSYSTEMS.ETATMAJOR40 | défaut |

- « Hauteur des arbres » : teinte hypsométrique de l'IGN ; l'IGN ne fournit pas d'échelle de couleurs (légende
  générique) : aucune valeur n'est lue sur ce fond, la hauteur de référence reste celle de `hauteurs_lidar.json`.
- Grille de tuiles propre à l'appli : niveau z = 2^z m par pixel (z de -3 à 7), tuiles de 256 px alignées sur
  l'origine du Lambert-93, au plus 80 tuiles par vue, emprise limitée à la France métropolitaine.
- Cache : chaque tuile est enregistrée dans `fonds-carte/` à côté de la fiche (hors git) et n'est plus redemandée.
- Route `GET /api/fond?f=&z=&t=x_y,…` (jeton exigé) : tuiles en images incluses (data:), demandées en parallèle
  (8 à la fois). Paramètre faux : 400. Réseau absent : la carte reste utilisable, le motif s'affiche dans la légende.
- Confidentialité : l'emprise affichée est envoyée à l'IGN seulement quand un fond est choisi ; « Fond : aucun » par
  défaut.
- Couleur « Contours » : unités non remplies, traits seuls, pour voir le fond. Avec un fond, la carte occupe toute la
  zone et la légende se replie.

## 2. Accueil

- Même bande que la carte (logo vers l'accueil, forêt vers le tableau de bord, recherche d'unité qui ouvre la carte
  centrée dessus, état d'enregistrement) et même colonne d'icônes ; téléphone : barre du bas inchangée.
- Carte « PSG en rédaction » : aperçu des unités colorées par type, un clic ouvre l'écran Carte.

## 3. Vérifications (locales)

- Tests `tooling/psg` : 128/128, dont 2 nouveaux tests de tuiles (cache, bornes, réponse non image refusée) et la
  route `/api/fond` ([preuves](evidence/local-psg-g26-2026-12-11/README.md)).
- Essai sur une copie de la fiche v41 (port 8799) : photo aérienne, hauteur des arbres et relief affichés sous les
  contours, bien calés ; 42 tuiles par vue, environ 0,5 s une fois en cache ; accueil à 1280 px et 390 px ; recherche
  « 5-t9 » depuis l'accueil ouvre la carte sur l'unité.
