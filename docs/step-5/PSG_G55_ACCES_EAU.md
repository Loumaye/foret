# PSG-G55 — Accès et cours d'eau de l'annexe 3 écrits par l'application (2026-12-12, soir)

- `acces_eau.py` (nouveau) : `fetch` lit dans la BD TOPO de l'IGN (WFS public de la Géoplateforme, couches
  `troncon_de_route`, `troncon_hydrographique`, `plan_d_eau`) les objets dans l'emprise des parcelles agrandie de
  150 m ; `summarize` calcule la distance au contour des parcelles (Lambert-93, projection exacte) et la longueur dans
  la forêt ; objets fictifs ou hors service écartés ; attributs repris tels que publiés.
- `text_a3()` : proposition A3-1 (accès, cours d'eau, plans d'eau à moins de 50 m, seuil d'affichage de l'application
  écrit dans la source) ; « équipements non recensés dans ces données ».
- Nouvelle étape de création « Accès et cours d'eau » (`nouveau.py`, écran Nouveau PSG) et argument `--acces` du
  brouillon ; même proposition dans l'écran Rubriques.

Essai V2 : « Accès : route empierrée à 23 m de la limite. Cours d'eau : aucun à moins de 50 m… ». Brouillon d'essai :
rempli 22, partiel 2, à compléter 3. Configuration V2 : `--acces` ajouté (sauvegarde `saisie.3.json`).

216 tests unitaires OK, en local (pas Docker) : [evidence/local-psg-g55-2026-12-12/](evidence/local-psg-g55-2026-12-12/README.md).
