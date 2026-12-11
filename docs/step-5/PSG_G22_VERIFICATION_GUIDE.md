# PSG-G22 — Vérification du relevé du guide depuis la rubrique 5.5 (2026-12-11, soirée)

Demande : François, « je ne comprends pas pourquoi la rubrique 5.5 ne se valide pas », puis « faut-il le faire pour les 5
ou bien les 13 ? » et, sur la maquette, « vasy ». Exécution **locale**, PAS une validation Docker.

## 1. Cause

La 5.5 restait partielle tant que la feuille « Vérification guide » n'était pas cochée « oui » pour les 13 unités du
guide du Morvan (relevé par lecture IA). Cette feuille ne se remplissait que dans Excel. De plus, l'appli ne calculait pas
l'empreinte du relevé : elle ne pouvait pas reconnaître une feuille cochée comme portant sur le bon relevé.

## 2. Règle

Seules les lignes des unités stationnelles attribuées sont recopiées dans le PSG : seules elles sont à vérifier
(`build_psg_docx.guide_verification(..., used)`). Aucune unité attribuée : rien n'est vérifié. Une nouvelle station
attribuée doit être vérifiée à son tour. La source de la 5.5 dit « vérifié par le rédacteur pour les unités stationnelles
attribuées ». Aucune validation n'est écrite par l'appli : les coches sont celles du rédacteur.

## 3. Écran

- Rubrique 5.5 (écran Rubriques), sous le tableau des stations : une fiche par unité stationnelle attribuée (page du guide,
  unités de gestion concernées, colonnes relevées, notes), boutons « Conforme au guide » (oui) et « À corriger » (non +
  correction écrite) ; autres unités du guide repliées, facultatives ; compteur « n / N vérifiée(s) ».
- Enregistrement par le bouton habituel : colonnes « Vérifié » et « Correction » de la feuille « Vérification guide ».

## 4. Code

- `tooling/psg/build_psg_docx.py` : `guide_verification(guide, check, used)`, `_num_key` ; 5.5 limitée aux stations
  attribuées ; manifeste `station_guide.verified_units`.
- `tooling/psg/saisie.py` : empreinte du relevé calculée comme le brouillon ; `gcheck_block()`, `guide_status()` ;
  `parse_extra` lit « gcheck » (oui, non ou vide ; unité connue) ; `save(..., gcheck=)` écrit et relit la feuille ;
  validation « Relevé du guide des stations » du tableau de bord selon la même règle.
- `tooling/psg/saisie.html` : `guideCheckCard()`, `gvUsed()`, `gvState()` ; carte rafraîchie quand une station change.
- Tests : `test_guide_check_screen` (saisie), cas « unités attribuées » de `test_pg47` (brouillon).

## 5. Vérifications (locales)

- Tests `tooling/psg` : 108/108 ([preuves](evidence/local-psg-g22-2026-12-11/README.md)).
- Essai sur copie : 5.5 « rempli » une fois les 5 stations attribuées marquées conformes.
