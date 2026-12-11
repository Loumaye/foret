# PSG-G10 — Hauteurs du couvert par unité d'après le LiDAR HD de l'IGN (2026-12-11)

## 1. Décision

La rubrique 4.4 du brouillon reste partielle tant que les types ne sont pas rangés dans la nomenclature du formulaire de
PSG, qui classe la futaie régulière par hauteur **totale** (moins de 10 m, 10 à 15 m, plus de 15 m ; voir G1, § 3). Aucune
hauteur n'est mesurée par l'inventaire (`NO_HEIGHT_DATA`). Le 11/12 (0 h 10, heure de Paris), la mesure des hauteurs par le
LiDAR HD de l'IGN est proposée au propriétaire, qui fournit la carte des peuplements de son PSG (PDF exporté de QGIS,
1:6 000). Le choix de la statistique de classement lui est soumis ; en vertu de sa consigne permanente du 10/12 (« prends
toujours les meilleures décisions et prends-les tout seul »), rappelée par le coordinateur, la **hauteur dominante
approchée** est retenue, la médiane restant affichée en information. Le propriétaire demande ensuite si la moyenne ne
serait pas meilleure ; après explication (la moyenne du couvert compte trouées, sol et branches sans feuilles, et ferait
descendre 17 unités sur 27 d'une classe), il confirme le 11/12 (1 h 09) : « garde dominante ».

## 2. Périmètre

- `tooling/psg/hauteurs_lidar.py` (bibliothèque standard de Python) :
  - `fetch` : emprise des unités + 30 m, grille calée sur les dalles IGN (pixels de 0,5 m, bords en x,25 / x,75), MNH
    demandé au WMS-R de la Géoplateforme (couche `IGNF_LIDAR-HD_MNH_ELEVATION.ELEVATIONGRIDCOVERAGE.LAMB93`, format
    `image/x-bil;bits=32`) ; métadonnées des dalles (dates de vol, procédé de classement) lues au WFS ; empreinte SHA-256
    du MNH enregistrée ;
  - `summarize` : chaque pixel est rattaché à l'unité dont le polygone contient son centre (premier polygone en cas de
    recouvrement, recouvrements comptés) ; par unité : moyenne, centiles 10/50/75/95 (interpolation linéaire), maximum,
    hauteur dominante approchée, parts de surface sous 10 m, de 10 à 15 m et au-dessus de 15 m ; refus si le MNH ne
    correspond plus à son empreinte ou si une unité touche le bord de la grille ; unité sans pixel : `NON_EVALUABLE` avec
    motif ; réserves rédigées par une personne reprises telles quelles (`--reserve`).
- Hauteur dominante approchée : moyenne, sur les carrés de 10 m × 10 m calés sur la grille dont au moins 75 % des pixels
  sont dans l'unité, de la hauteur maximale du carré (un arbre par are, soit 100 par hectare comme la hauteur dominante
  usuelle). Ce n'est pas une hauteur dominante d'inventaire ; aucune n'est simulée. Non calculée sans carré retenu (motif).
- `build_psg_docx.py --hauteurs` : en 4.4, tableau par unité (surface PSG, surface mesurée, hauteur dominante approchée,
  nombre de carrés, médiane, classe de hauteur du formulaire lue sur la hauteur dominante arrondie au décimètre : < 10 m ;
  10 à 15 m bornes comprises ; > 15 m), réserves, source (produit, date de vol, procédé de classement, empreinte des
  contours) ; unités sans contour signalées « non mesurée (contour absent) », contours sans unité signalés ; renvoi en 4.3 ;
  la question de nomenclature devient « classement des types dans la nomenclature (taillis simple, mélange futaie-taillis,
  conversion, futaie régulière) ; pour la futaie régulière, classe de hauteur totale à confirmer ». La classe affichée ne
  vaut que pour les unités classées en futaie régulière ; le classement des types reste à faire. Sans `--hauteurs`, le
  brouillon est identique octet pour octet (vérifié sur les Combes v13).

## 3. Hors périmètre

Classement des types dans la nomenclature ; hauteur dominante, volume ou âge par l'inventaire ; carte des peuplements dans
le brouillon (la couche existe désormais, voir § 4) ; correction de la hauteur des feuillus pour un vol hors feuillaison.

## 4. Données des Combes (hors git, `data/combes/peuplements-lidar-2026-12-11/`)

Contours des unités tirés de la carte du propriétaire (scripts conservés dans `scripts/`, numpy et PyMuPDF, propres à cette
carte) : parcelles forestières lues en vecteurs dans le PDF ; peuplements, image de la couche à 300 dpi, découpés par
couleur, transparence (T8 et T12 sont opaques) et direction des hachures (bandes entre hachures, points de T2) ; recalage
sur le cadastre IGN par les parcelles 4, 10A, 10B et 10C, formées de parcelles cadastrales entièrement boisées : rotation
nulle, échelle 1,0005, IoU 0,995 ; vectorisation en Lambert-93 (`peuplements_L93.geojson`, 27 unités ;
`parcelles_forestieres_L93.geojson`, 12 parcelles). Surfaces : 25 unités sur 27 à 0,05 ha au plus de celles du PSG ;
parcelle 6, la carte donne 0,35 ha de robinier (T8) et 1,05 ha de friche contre 0,26 et 1,13 dans le PSG (surfaces du PSG
conservées). MNH : vol du 7 mars 2025 (mission 24LHDNJ, 6 dalles), classement automatique `IGN_AUTO_V5`.

## 5. Résultat (exécution locale, PAS une validation Docker)

- Tests : 12 nouveaux (`test_hauteurs_lidar.py`, PH01 à PH12) et PG41 dans `test_build_psg_docx.py` ; 63/63 en local.
- Combes, fiche v14 (hors git ; seule la réponse SIG-2 change : forêt de protection et arrêtés de biotope vérifiés en G7b,
  reste la réglementation des boisements) : brouillon conforme (PSG-G1), 21 rubriques remplies, 4 partielles, 2 à
  compléter ; 27 unités mesurées ; classes lues sur la hauteur dominante approchée : 1 sous 10 m (4-T4, gaulis de douglas),
  4 de 10 à 15 m, 22 au-dessus de 15 m.
- Réserves écrites dans le brouillon : vol hors feuillaison (médiane des feuillus probablement un peu basse), unités étroites
  10A à 10C (houppiers voisins), contours tirés de la carte du propriétaire et classement automatique des points.
- Preuves : `evidence/local-psg-g10-2026-12-11/`.
