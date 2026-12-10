# Preuves locales PSG-G4c (2026-12-10) — exécution locale sur le PC, PAS une validation Docker

- `sources-meteofrance.sha256` : les 19 fiches climatologiques « .data » de Saône-et-Loire publiées par Météo-France sur
  data.gouv.fr (jeu « Fiches climatologiques », URL dans `urls.txt`, éditées le 06/12/2026, téléchargées le 2026-12-10).
  Hors git : `data/reference/meteofrance-fiches-71/`.
- `combes-climat.json` : 4 stations les plus proches du centre des parcelles ayant températures et précipitations :
  St-Maurice-lès-Couches 12 km (300 m, 11,5 °C, 804 mm), Chalon-Champforgeuil 16 km (187 m, 11,4 °C, 736 mm),
  Mont-Saint-Vincent 20 km (601 m, 10,4 °C, 891 mm), Saint-Marcel 21 km (187 m, 12,3 °C, 818 mm) ; statistiques 1991-2020
  (exceptions déclarées par les fiches : ETP, rayonnement, insolation, non utilisés).
- Aucune correction d'altitude ni interpolation ; la station de référence est demandée au rédacteur (question 2.2-1).
- `unit-tests.txt` : PG01–PG22 (PG21 lecture de fiches synthétiques, fiche sans température écartée, distance ; PG22 rubrique 2.2) : 22/22.
- `combes-check.txt`, `combes-manifest.json` : brouillon des Combes conforme (1 remplie, 9 partielles, 16 à compléter).
- Limite : seules les stations de Saône-et-Loire sont lues ; une station plus proche dans un département voisin (Côte-d'Or
  notamment) n'est pas recherchée.
