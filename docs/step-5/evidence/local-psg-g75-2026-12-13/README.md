# Lot G75 — flore : groupes d'espèces indicatrices du guide de la forêt — exécution LOCALE

Exécution locale du 2026-12-13 (pas une validation Docker). Le module flore n'est pas terminé.

- Relevé hors Git `data/stations-lecture-ia/plaine-saone-bailly-1995-groupes-indicateurs.json` : § 2.4 « Composition des
  groupes d'espèces indicatrices » du catalogue de la Plaine de Saône (Bailly, 1995), p. 43 à 47 ; 24 groupes,
  169 espèces, noms latins tels qu'imprimés ; lecture IA, non vérifiée. Le catalogue ne marque pas d'espèces en gras.
- flore_ref : `binomial()` et repli sur le nom latin imprimé pour retrouver l'espèce dans la liste de référence
  (156 sur 169) ; `group_profile()` : par unité, groupes du guide dont une espèce a été notée (rapprochement exact).
- Écran « Relevé de terrain » : liste à cocher et aide au choix de la station du guide de la forêt (clé de build
  `--groupes-indicateurs`), libellés non plus figés sur l'Autunois ; sans espèces en gras, toutes sont montrées.
- Word : en note pour le rédacteur (2.4), groupes du guide représentés par les espèces notées, « pas un diagnostic ».
- Aucune station n'est déduite ; aucun seuil n'est appliqué (le guide n'en donne pas).

Tests : `tests-unitaires.txt` (236 tests, OK). Brouillon V2 : PSG-G1 conforme.
