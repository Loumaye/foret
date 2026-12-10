# Preuves locales PSG-G5 (2026-12-10) — exécution locale sur le PC, PAS une validation Docker

- `sources-ign-tuiles-et-cartes.sha256` : tuiles WMTS de la Géoplateforme IGN (Plan IGN v2 niveau 12, BD ORTHO® niveau 16),
  conservées hors git dans `data/combes/milieu-2026-12-10/tuiles-ign/`, et les deux cartes PNG produites (`cartes/`).
- `combes-cartes.json` : métadonnées (couche, niveau, tuiles, mètres par pixel, échelle graphique).
- Brouillon ouvert par Word (automatisation COM) : 14 pages, 2 images ; annexe 2 page 12, annexe 3 page 13 ; rendu vérifié à l'œil.
  Plan particulier : environ 1/8 700 sur 17 cm (la notice CNPF demande au moins 1/10 000).
- `unit-tests.txt` : PG01–PG24 (PG23 images dans le .docx et statuts A2/A3 ; PG24 projection Web Mercator et échelle) : 24/24.
- `combes-check.txt`, `combes-manifest.json` : conforme (2 remplies, 10 partielles, 14 à compléter).
Limites : étiquettes superposées sur les très petites parcelles (H 17-19, A 71/72/188) ; pas de parcelles forestières, d'unités ni de
peuplements (contours non enregistrés) ; voies d'accès et chefs-lieux visibles sur le fond IGN mais non tracés par l'application.
