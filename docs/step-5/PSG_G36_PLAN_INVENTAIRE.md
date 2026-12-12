# PSG-G36 — Plan d'inventaire statistique (2026-12-12, midi)

Demande de François le 12/12 à 12 h 11 (heure de Paris) : inventaire statistique avec un nombre de placettes proposé
par l'appli au vu de la forêt. Méthode proposée dans le fil, **acceptée par François à 12 h 17 (« vasy »)**. Exécution
**locale**, PAS Docker.

## Méthode (acceptée)

- n = (t × CV / E)² par strate ; **CV (variabilité attendue, %) et E (précision visée, ± % de la moyenne, à 95 %)
  donnés par l'utilisateur** pour chaque strate ; l'appli n'en propose aucun.
- t : quantile de Student à 95 % (bilatéral), n − 1 degrés de liberté, calcul itératif (fonction bêta incomplète,
  vérifiée sur la table usuelle : 12,706 ; 4,303 ; 2,571 ; 2,262 ; 2,045 ; 1,962).
- Correction de population finie n = n0 / (1 + n0 / N), N = surface de la strate / surface d'une placette (rayon de la
  fiche, 17,84 m).
- Strates : types de peuplement des unités ; sans type, toute la forêt.
- Placettes sur une grille carrée d'écart √(surface / n), décalée au hasard (graine enregistrée), centres dans les
  unités de la strate ; écart réduit de 3 % par pas si la grille en donne moins que n (nombre de pas noté).

## Changements

- `tooling/psg/plan_inventaire.py` (nouveau) : loi de Student, nombre de placettes, grille, enregistrement
  `inventaire/plan_placettes.json` (version précédente gardée) et `inventaire/placettes_L93.geojson`.
- PC : écran « Plan d'inventaire » (accueil et écran Terrain) : tableau des strates, CV et précision à saisir,
  placettes et écart calculés, carte des placettes ; « Calculer », « Nouveau tirage », « Enregistrer le plan ».
- « Préparer le téléphone » : le plan enregistré part avec le fichier du téléphone (`plots`).
- Téléphone (version 4) : placettes prévues sur la carte (cercle à la taille réelle), distance et direction de la
  plus proche non faite ; une placette créée dans le cercle d'une placette prévue y est reliée (choix modifiable dans
  la fiche de la placette) ; colonne « placette prévue » ajoutée **en fin** du CSV d'import.

## Limites connues

- Effet de lisière non corrigé : une placette au bord d'une unité peut déborder.
- Le recalcul du CV réel après les premières placettes n'est pas encore fait (étape suivante).

## Vérifications (locales)

- Tests `tooling/psg` : 156/156 ([preuves](evidence/local-psg-g36-2026-12-12/README.md)), dont 7 nouveaux ; un test
  d'import mis à jour pour la nouvelle colonne en fin de ligne.
- Écran du PC sur la forêt d'essai (T1 1,95 ha, CV 35 %, ± 15 % : 12 placettes ; T2 1,46 ha, CV 50 %, ± 20 % :
  10 placettes) ; plan enregistré tel qu'affiché (même graine).
- Téléphone (copie locale, fichier d'essai des Combes avec 25 placettes prévues) : « Placette prévue P13 : 50 m vers le
  nord-ouest (307°) » ; dans le cercle, « Vous êtes dans la placette prévue P13 » et la nouvelle placette reliée à P13.
