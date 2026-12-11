# PSG-G21 — Fiche de terrain : pages peuplement et fiches de placette d'inventaire (2026-12-11, soirée)

Demande : François, à la lecture de la fiche de terrain : « il n'y a pas les fiches peuplements », puis « il manque les
feuilles pour pouvoir faire des relevés sur le terrain, des relevés d'inventaire : nombre d'arbres avec diamètre, hauteur ».
Maquette montrée avant le commit. Exécution **locale**, PAS une validation Docker.

## 1. Pages peuplement (une par type)

- En tête : unités du type (surface déclarée, hauteur dominante approchée LiDAR) et, si le type a une strate d'inventaire,
  ses mesures telles que calculées (placettes, tiges/ha, surface terrière, Dg, composition ≥ 5 % de G) ; sinon « non
  inventorié » ; une strate nommée sans mesures fournies est signalée, rien n'est complété.
- Tableau des 10 cases de la feuille « Peuplements » (rubrique 4.3) : « Déjà saisi (source) » rappelle la fiche de saisie
  avec la source de chaque case (ancien PSG, relevé de terrain…), « Sur le terrain » reste vide pour écrire. Report
  ensuite dans l'écran Peuplements.

## 2. Inventaire par placettes

- Mode d'emploi : même méthode que l'inventaire de 2024 (placette de 17,84 m, classes de 5 cm, libellé ± 2,5 cm, décision
  D4, lot 4C-D5) ; longueur à tendre dans le sens de la pente = 17,84 × (1 + pente), d'après la fiche « Classification »
  de François (décision D6, lot 4C-D7), tableau de 0 à 50 %.
- Fiche de placette vierge, à photocopier (`--placettes N`, 1 par défaut) : en-tête (placette, date, commune, parcelle,
  unité, strate, pente, longueur tendue), comptage sur 12 colonnes d'essence des fiches de 2024 (orthographe rétablie) plus
  une libre, classes 5 à 90 et 100, 110, 120 ; arbres mesurés en hauteur ; remarques.
- Hauteurs : notées seulement. Aucune règle de hauteur dominante n'est choisie ; l'application n'en calcule rien et la
  hauteur LiDAR reste la référence (décision « garde dominante »).

## 3. Code

- `tooling/psg/terrain.py` : `build_sheets(..., stands=, inventory=, plots=)`, `_plot_pages`, `_inv_line`, `_sources` ;
  options `--inventory` et `--placettes`.
- `tooling/psg/saisie.py` : la production de la fiche de terrain passe `--inventory` de la configuration.
- `tooling/psg/test_build_psg_docx.py` : `test_g21_pages_peuplements`, `test_g21_fiches_de_placette` ; résumé de G12
  complété.

## 4. Vérifications (locales)

- Tests `tooling/psg` : 107/107 ([preuves](evidence/local-psg-g21-2026-12-11/README.md)).

## 5. Reste ouvert

- Choix de la méthode d'inventaire (placettes, en plein, relascope…) : à faire plus tard sur une page « nouveau PSG »
  (demande de François, 2026-12-11) ; pas dans ce lot.
- Saisie des fiches de placette : par le classeur d'inventaire, comme en 2024 ; pas d'écran dans l'appli.
