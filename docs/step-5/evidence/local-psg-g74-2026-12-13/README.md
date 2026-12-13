# Lot G74 — guide de stations du V2 : catalogue de la Plaine de Saône (Bailly, 1995) — exécution LOCALE

Exécution locale du 2026-12-13 (pas une validation Docker).

- Le guide « Le choix des essences en plaine de Saône » (SFFC, 1998) couvre la partie franc-comtoise de la plaine :
  pas la Saône-et-Loire. Le « Catalogue des types de stations forestières de la Plaine de Saône » (G. Bailly, Cetef de
  Côte-d'Or, Engref, octobre 1995 ; base des typologies de l'IGN) couvre une partie de la Côte-d'Or et de la
  Saône-et-Loire (secteur chalonnais).
- Relevé hors Git (`data/stations-lecture-ia/plaine-saone-bailly-1995-choix-essences.json`, schéma
  stations-species-choice-v0) : rubrique « Choix des essences » de 31 types, lecture IA non vérifiée
  (`verified_by_user: false`). Le type 1150 n'a pas de rubrique (renvoi au catalogue des plateaux haut-saônois).
  Feuille de vérification hors Git : `data/stations-lecture-ia/Releve_essences_PlaineSaone_a_verifier.docx`.
- Code : guide sans liste « valeur patrimoniale » (build_psg_docx 5.5, coherence) ; guide chargé sans station
  attribuée : le texte 5.5 des essences en place et des souhaits est conservé (auto_texte.essences, guide_loaded),
  l'intro du guide et l'avertissement d'aire vont dans les notes pour le rédacteur.
- Aucune station n'est attribuée par l'application ; l'appartenance de la forêt à l'aire du catalogue reste à vérifier.

Tests : `tests-unitaires.txt` (232 tests, OK). Brouillon V2 : PSG-G1 conforme ; brouillon Combes inchangé.
