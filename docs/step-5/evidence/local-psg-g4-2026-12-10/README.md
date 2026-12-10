# Preuves locales PSG-G4a (2026-12-10) — exécution locale sur le PC, PAS une validation Docker

- `sources-ign.sha256` : empreintes des 27 géométries cadastrales (IGN, API Carto cadastre, `apicarto.ign.fr/api/cadastre/parcelle`,
  téléchargées le 2026-12-10, contenances identiques au PSG) et de la grille d'altitudes brute (service d'altimétrie de la
  Géoplateforme, RGE ALTI®, `ign_rge_alti_wld`, maille 25 m, 2 805 points). Fichiers hors git : `data/combes/milieu-2026-12-10/`.
- `combes-relief.json` : résumé calculé (`relief.py summarize`) : 669 points dans les parcelles, altitude 401–497 m (moyenne 456 m),
  pente moyenne 18 %, maximale 54 % à l'échelle de la grille ; expositions S 28 %, O 23 %, SE 20 %, SO 20 %.
- `unit-tests.txt` : PG01–PG17 (PG16 relief sur plan incliné synthétique, trou, point sans donnée ; PG17 relief dans le PSG) : 17/17.
- `combes-check.txt`, `combes-manifest.json` : brouillon des Combes avec relief : conforme (1 remplie, 7 partielles, 18 à compléter).
Géologie : la couche vectorielle 1/50 000 n'est pas interrogeable sur le service WMS du BRGM (cartes scannées non interrogeables,
catalogue et lithologie 1/1 000 000 sans réponse au point testé) ; non intégrée. Climat : non intégré.
