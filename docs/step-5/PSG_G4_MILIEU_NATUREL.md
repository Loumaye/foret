# PSG-G4 — Milieu naturel sourcé (relief, géologie, climat : faits) — 2026-12-10

**Statut : LOCAL UNIQUEMENT (non intégré à une campagne Docker), brouillon NON VALIDÉ.**

Étape 4 de l'ordre validé par François le 2026-12-10. Téléchargements autorisés par François le 2026-12-09.

## 1. Relief (G4a, fait)

- Contours des 27 parcelles cadastrales : IGN, API Carto cadastre (contenances identiques au PSG).
- Altitudes : service d'altimétrie de la Géoplateforme IGN (RGE ALTI®), grille de 25 m sur l'emprise ; réponses brutes conservées.
- `tooling/psg/relief.py` : `fetch` (réseau) puis `summarize` (rejouable hors ligne) : altitudes, pente par différences finies
  centrées, exposition en 8 secteurs de 45° (sens de la descente). Conventions de calcul, pas des seuils de gestion.
- PSG : rubrique **2.5 « Relief (complément au formulaire) »** (la notice CNPF autorise les compléments), avec les pentes des
  placettes d'inventaire (déplacées de la rubrique 2.3). Sur les Combes : 401–497 m (moyenne 456 m) sur l'emprise cadastrale
  complète, parties non boisées comprises (le PSG 2026-2045 indiquait 413–494 m, moyenne 450 m).
- Correctif : les questions de la page de couverture n'affichent plus d'encadré « À COMPLÉTER » sur cette page (défaut de PSG-G2).

## 2. Géologie (G4b, fait)

- Source : BRGM, BD Charm-50 du département 71 (carte géologique harmonisée au 1/50 000, licence ouverte), couche polygonale
  `S_FGEOL` ; le service WMS du BRGM n'étant pas interrogeable pour cette couche, la base est téléchargée.
- `tooling/psg/geologie.py` (bibliothèque standard) : lecture du shapefile et de la table dBASE ; projection des parcelles en
  Lambert-93 avec les paramètres du .prj de la couche, contrôlée à 5 mm près contre l'IGN ; grille de 10 m ; part de chaque formation.
- PSG : tableau « Roche-mère » dans la rubrique 2.3, avec l'avertissement que la carte géologique ne remplace pas les relevés de sol.
  Les Combes : leucogranites à 2 micas de type Mesvres 71 %, paragneiss feldspathiques 29 % (emprise cadastrale complète).

## 3. Climat (G4c, fait)

- Source : fiches climatologiques Météo-France (data.gouv.fr), 19 stations de Saône-et-Loire, statistiques 1991-2020.
- `tooling/psg/climat.py` : lecture des fiches, stations précipitations-températures les plus proches du centre des parcelles ;
  température moyenne, précipitations annuelles, jours de gelée et jours chauds tels que publiés ; distance et écart d'altitude
  affichés ; **aucune correction d'altitude** (ce serait une formule non validée) ; choix de la station laissé au rédacteur.
- Les Combes : St-Maurice-lès-Couches à 12 km (11,5 °C ; 804 mm), Chalon 16 km, Mont-Saint-Vincent 20 km, Saint-Marcel 21 km.
- Limite : seules les stations de Saône-et-Loire sont lues.

## 4. Contrôles

PG01–PG22 : 22/22 en local. Preuves : `evidence/local-psg-g4-2026-12-10/` (relief), `local-psg-g4b-2026-12-10/` (géologie),
`local-psg-g4c-2026-12-10/` (climat).
