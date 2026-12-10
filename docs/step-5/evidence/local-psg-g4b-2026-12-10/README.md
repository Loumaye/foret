# Preuves locales PSG-G4b (2026-12-10) — exécution locale sur le PC, PAS une validation Docker

- `sources-brgm.sha256` : BD Charm-50 du département 71 (BRGM, `infoterre.brgm.fr/telechargements/BDCharm50/GEO050K_HARM_071.zip`,
  61,7 Mo, téléchargée le 2026-12-10, licence ouverte) et couche polygonale S_FGEOL extraite. Hors git : `data/reference/brgm-bdcharm50-071/`.
- Projection Lambert-93 (paramètres lus dans le .prj de la couche) contrôlée contre les coordonnées EPSG:2154 publiées par le
  service WFS de l'IGN pour la parcelle 71426 0H 0013 : écart maximal 5 mm sur les 32 sommets (constante reprise dans PG18).
- `combes-geologie.json` : grille de 10 m, 4 190 points dans les parcelles, tous dans une formation cartographiée :
  leucogranites à 2 micas de type Mesvres 70,6 % ; paragneiss feldspathiques à 2 micas (unité inférieure des gneiss) 29,4 %.
- `unit-tests.txt` : PG01–PG20 (PG18 projection ; PG19 lecture shapefile/dBASE synthétique avec trou ; PG20 rubrique 2.3) : 20/20.
- `combes-check.txt`, `combes-manifest.json` : brouillon des Combes : conforme (1 remplie, 8 partielles, 17 à compléter).
Les notations BRGM (symboles géologiques) sont conservées telles que lues mais non imprimées (police de symboles) ; seule la
description est reprise. La carte géologique décrit le sous-sol, pas le sol.
