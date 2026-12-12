# PSG-G46 — Écran « Placettes relevées » sur le PC (2026-12-12, fin d'après-midi)

Demande de François : « Il n'y a pas d'endroit où je vois les relevés de placettes que je fais sur l'application, sur
ordinateur. »

- Nouvel écran du menu Terrain, « Placettes relevées » (`#placettes`), aussi ouvert par le bouton « Voir les placettes
  relevées » de l'écran Terrain. Il lit tous les relevés du téléphone gardés sur le PC (Wi-Fi ou fichier,
  `releves-terrain/*/releve.json`, hors `.anciens/`) par `reception.plots` et `GET /api/terrain/placettes`.
- Liste : n°, date, unité, strate, placette prévue, nombre de tiges comptées, essences, précision GPS ; filtre par
  unité. Un clic ouvre le détail : tableau essence × classe de diamètre tel que saisi, hauteurs, pente, longueur
  tendue, rayon, position GPS, observations, relevé d'origine.
- Une placette présente dans deux relevés (même référence téléphone) n'est montrée qu'une fois, depuis le plus récent.
- Aucun calcul : pas de surface terrière, de volume ni de moyenne ; seul le total de tiges comptées par placette et par
  essence est affiché (somme des comptages saisis). L'écran se met à jour quand un relevé arrive par le Wi-Fi.

Preuves (locales, PAS Docker) : tests `tooling/psg` 176/176 ; écran vérifié sur les 4 placettes réelles du V2 (P5 : 14
chênes, 1 frêne, 7 charmes, 22 tiges, conforme au relevé collé), sans erreur JavaScript.
