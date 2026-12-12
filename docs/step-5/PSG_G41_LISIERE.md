# PSG-G41 — Placettes en lisière (2026-12-12)

Pendant l'absence de François (« améliore l'appli un maximum »). Limite connue depuis G36 : une placette posée au bord
d'une unité déborde. Exécution **locale**, PAS Docker.

- Pour chaque placette prévue : part du cercle (rayon de la fiche, vu à plat sur la carte) dans son unité et dans la
  forêt (toutes les unités) ; calcul court quand le bord est à plus d'un rayon du centre, sinon comptage sur une
  grille de points. Information seulement : aucune correction de lisière (miroir, déplacement…) n'est choisie ni
  appliquée.
- PC : cercles en pointillé pour les placettes à cheval, infobulle avec les deux parts, ligne « Lisière : k débordent
  de la forêt, m sont à cheval sur deux unités ».
- Téléphone (version 6) : dans la fiche d'une placette reliée à une placette prévue en lisière, rappel des deux parts
  (« à vérifier sur place ») ; nouveau champ « Surface conservée (fraction, « Perte de surface » du classeur) », comme
  la colonne de son classeur (décision D2, sens `retained_fraction` ; question D-26 toujours ouverte) ; colonne
  ajoutée **en fin** du CSV d'import.

Combes (lecture seule, CV 45,9 %, ± 15 %) : 34 placettes, 18 débordent de la forêt et 7 sont à cheval sur deux unités :
les unités des Combes sont petites et découpées.

Vérifications locales : tests `tooling/psg` 164/164 ([preuves](evidence/local-psg-g41-2026-12-12/README.md)).
