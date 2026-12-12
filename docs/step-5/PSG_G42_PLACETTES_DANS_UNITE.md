# PSG-G42 — Toutes les placettes dans leur unité (2026-12-12)

Demande de François (13 h 47, heure de Paris) : « à chaque fois, il y en a en bordure, des placettes qui sont à moitié
hors de la parcelle, et je veux que toutes les placettes soient dans la parcelle. » Exécution **locale**, PAS Docker.

- Option « Placettes entièrement dans leur unité », **cochée par défaut** (c'est sa décision) : un centre de la grille
  n'est gardé que si le bord de son unité est à au moins un rayon (17,84 m) ; le cercle tient donc dans l'unité.
  Conséquence dite à l'écran : les bandes de lisière ne sont pas échantillonnées et une unité trop étroite peut n'avoir
  aucune placette.
- Dans tous les cas, deux placettes ne se chevauchent plus : l'écart de la grille n'est jamais sous deux rayons
  (35,68 m). Avant, une petite forêt pouvait recevoir des cercles qui se recouvrent.
- Grille toujours régulière ; avec l'option, 8 calages tirés avec la graine, et l'appli retient celui qui atteint le
  nombre calculé au plus près (sinon celui qui en donne le plus).
- Quand la place manque : message, avec la précision réellement obtenue avec les placettes posées (même formule
  retournée : E = t × CV / √k × √(1 − k / N)).

Bois d'entraînement V2 (2,34 ha, unités de 0,39, 0,63 et 1,32 ha), CV 25 %, ± 15 % : 9 placettes calculées, 6 ou 7
tiennent entièrement dans les unités (aucune dans 1-T1), précision obtenue ± 19,4 % avec 7.

Vérifications locales : tests `tooling/psg` 165/165 ([preuves](evidence/local-psg-g42-2026-12-12/README.md)).
