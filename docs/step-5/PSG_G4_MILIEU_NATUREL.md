# PSG-G4 — Milieu naturel sourcé (relief : fait ; géologie, climat : à faire) — 2026-12-10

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

## 2. Géologie et climat (à faire)

- Géologie : la carte vectorielle harmonisée au 1/50 000 n'est pas interrogeable par le service WMS du BRGM ; piste : télécharger
  la BD Charm-50 du département 71 (licence ouverte) et la lire sans bibliothèque externe.
- Climat : normales ou séries Météo-France (données publiques) à choisir et citer ; aucune valeur saisie d'ici là.

## 3. Contrôles

PG01–PG17 : 17/17 en local. Preuves : `evidence/local-psg-g4-2026-12-10/`.
