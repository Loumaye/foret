# PSG-G5 — Cartes du PSG (localisation, parcellaire cadastral) — 2026-12-10

**Statut : LOCAL UNIQUEMENT (non intégré à une campagne Docker), brouillon NON VALIDÉ.**

Étape 5 de l'ordre validé par François le 2026-12-10.

- `tooling/psg/cartes.py` : fonds WMTS de la Géoplateforme IGN (Plan IGN v2, BD ORTHO®), tuiles conservées en cache local pour un
  rendu reproductible ; contours cadastraux IGN (API Carto) ; composition SVG (bibliothèque standard), rendu PNG par PyMuPDF ;
  échelle graphique et flèche du nord ; échelle calculée sur la grille Web Mercator au centre de la carte.
- Générateur : images intégrées au .docx (sans bibliothèque) ; annexe 2 « Plan de localisation » remplie (communes, routes et
  contour de la propriété visibles) ; annexe 3 « Plan particulier » partielle : parcellaire cadastral sur orthophoto
  (≈ 1/8 700 sur 17 cm, la notice demande au moins 1/10 000) ; restent les parcelles forestières, les unités, les peuplements
  et les équipements, dont les contours ne sont pas enregistrés.
- Contrôles : PG01–PG24, 24/24 en local ; brouillon ouvert par Word. Preuves : `evidence/local-psg-g5-2026-12-10/`.
